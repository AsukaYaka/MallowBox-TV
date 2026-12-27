import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:bett_box/common/print.dart';
import 'package:bett_box/common/system.dart';
import 'package:bett_box/state.dart';

class BettboxHttpOverrides extends HttpOverrides {
  static SecurityContext? _tvContext;

  static Future<void> loadTvTrustedRoots() async {
    if (!system.isAndroid) return;
    try {
      final data = await rootBundle.load('assets/certs/ca-certificates.crt');
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final pem = String.fromCharCodes(bytes);
      final context = SecurityContext(withTrustedRoots: true);
      var accepted = 0;
      var rejected = 0;
      for (final part in pem.split('-----END CERTIFICATE-----')) {
        final start = part.indexOf('-----BEGIN CERTIFICATE-----');
        if (start < 0) continue;
        final root = '${part.substring(start)}-----END CERTIFICATE-----\n';
        try {
          context.setTrustedCertificatesBytes(
            Uint8List.fromList(root.codeUnits),
          );
          accepted++;
        } on TlsException {
          // Some system stores already contain individual bundled roots.
          rejected++;
        }
      }
      if (accepted > 0) _tvContext = context;
      if (rejected > 0 || accepted == 0) {
        commonPrint.warn(
          'Bundled CA roots: $accepted added, $rejected rejected',
          module: 'HTTP',
        );
      }
    } catch (error) {
      commonPrint.warn('Bundled CA roots unavailable: $error', module: 'HTTP');
    }
  }

  static HttpClient createTrustedClient() =>
      HttpClient(context: _tvContext);

  static bool _isLoopback(String host) {
    if (host.isEmpty || host.toLowerCase() == 'localhost') return true;
    return InternetAddress.tryParse(host)?.isLoopback ?? false;
  }

  static String handleFindProxy(Uri url) {
    if (_isLoopback(url.host)) {
      return 'DIRECT';
    }
    final port = globalState.config.patchClashConfig.mixedPort;
    final isStart = globalState.appState.runTime != null;
    if (!isStart || port == 0) return 'DIRECT';
    return 'PROXY localhost:$port';
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context ?? _tvContext);
    client.findProxy = handleFindProxy;
    return client;
  }
}
