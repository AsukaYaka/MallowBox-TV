import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:bett_box/common/print.dart';
import 'package:bett_box/common/system.dart';
import 'package:bett_box/state.dart';

class BettboxHttpOverrides extends HttpOverrides {
  static List<Uint8List> _tvTrustedRoots = const [];

  static Future<void> loadTvTrustedRoots() async {
    if (!system.isAndroid) return;
    try {
      final data = await rootBundle.load('assets/certs/ca-certificates.crt');
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final pem = String.fromCharCodes(bytes);
      _tvTrustedRoots = [
        for (final part in pem.split('-----END CERTIFICATE-----'))
          if (part.contains('-----BEGIN CERTIFICATE-----'))
            Uint8List.fromList(
              ('$part-----END CERTIFICATE-----\n').codeUnits,
            ),
      ];
    } catch (error) {
      commonPrint.warn('Bundled CA roots unavailable: $error', module: 'HTTP');
    }
  }

  static SecurityContext? _securityContext() {
    final roots = _tvTrustedRoots;
    if (roots.isEmpty) return null;
    try {
      final context = SecurityContext(withTrustedRoots: true);
      for (final root in roots) {
        context.setTrustedCertificatesBytes(root);
      }
      return context;
    } catch (error) {
      commonPrint.warn('Bundled CA roots rejected: $error', module: 'HTTP');
      return null;
    }
  }

  static HttpClient createTrustedClient() =>
      HttpClient(context: _securityContext());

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
    final client = super.createHttpClient(context ?? _securityContext());
    client.findProxy = handleFindProxy;
    return client;
  }
}
