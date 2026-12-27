import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import 'identity.dart';

typedef VerifyTvRelease = Future<bool> Function(String payload, String signature);

/// Mirrors only receive fixed public release URLs, never a profile or token.
class TvRelease {
  static const repository = 'AsukaYaka/MallowBox-TV';
  static const apk = 'MallowBox-TV-armeabi-v7a.apk';
  static const arm64Apk = 'MallowBox-TV-arm64-v8a.apk';
  static const feed = 'latest/download/tv-update.json';
  static const _prefixes = [
    'https://gh-proxy.com/',
    'https://gh-proxy.org/',
    '',
  ];

  final String version;
  final int build;
  final int size;
  final String digest;
  final String filename;

  const TvRelease._(this.version, this.build, this.size, this.digest, this.filename);

  String get tag => 'tv-v$version';
  String get asset => 'download/$tag/$filename';

  static Iterable<String> urls(String path) => _prefixes.map(
    (prefix) => '${prefix}https://github.com/$repository/releases/$path',
  );

  static Future<TvRelease> parse(
    String text,
    VerifyTvRelease verify, {
    bool arm64 = false,
  }) async {
    final envelope = jsonDecode(text) as Map<String, dynamic>;
    final payload = envelope['payload'] as String;
    final signature = envelope['signature'] as String;
    if (!await verify(payload, signature)) {
      throw const FormatException('Invalid TV release signature');
    }
    final data = jsonDecode(payload) as Map<String, dynamic>;
    final version = data['version'] as String;
    final build = data['build'] as int;
    // The top-level fields stay compatible with ARMv7-only installations.
    final useArm64 = arm64 && data.containsKey('arm64');
    final asset = useArm64
        ? data['arm64'] as Map<String, dynamic>?
        : data;
    final filename = useArm64 ? arm64Apk : apk;
    if (asset == null || asset['apk'] != filename) {
      throw const FormatException('Missing TV APK for this architecture');
    }
    final size = asset['size'] as int;
    final digest = asset['sha256'] as String;
    if (data['repository'] != repository ||
        data['package'] != AppIdentity.tvPackageId ||
        data['apk'] != apk ||
        !RegExp(r'^\d{1,5}\.\d{1,5}\.\d{1,5}$').hasMatch(version) ||
        build <= 0 ||
        build > 2100000000 ||
        size <= 0 ||
        size > 256 * 1024 * 1024 ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(digest)) {
      throw const FormatException('Invalid TV release');
    }
    return TvRelease._(version, build, size, digest, filename);
  }

  static Future<T> _trySources<T>(
    String path,
    Future<T> Function(String url) fetch, {
    CancelToken? cancelToken,
  }) async {
    final sources = urls(path).iterator;
    if (!sources.moveNext()) throw StateError('No TV release source');
    while (true) {
      try {
        return await fetch(sources.current);
      } catch (_) {
        if (cancelToken?.isCancelled == true || !sources.moveNext()) rethrow;
      }
    }
  }

  static Future<TvRelease?> check(
    Dio dio,
    int installedBuild,
    VerifyTvRelease verify, {
    bool arm64 = false,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 60000;
    // A cached mirror may advertise an intermediate release. Compare all
    // signed feeds within one timeout window, keeping APK downloads serial.
    Future<TvRelease?> readFeed(String url) async {
      final token = CancelToken();
      final timer = Timer(const Duration(seconds: 10), token.cancel);
      try {
        final response = await dio.get<ResponseBody>(
          url,
          cancelToken: token,
          options: Options(responseType: ResponseType.stream),
        );
        final bytes = <int>[];
        await for (final chunk in response.data!.stream) {
          if (bytes.length + chunk.length > 16384) {
            throw const FormatException('Oversized TV release metadata');
          }
          bytes.addAll(chunk);
        }
        final result = await parse(utf8.decode(bytes), verify, arm64: arm64);
        if (arm64 &&
            result.build > installedBuild &&
            result.filename != arm64Apk) {
          return null;
        }
        return result;
      } catch (_) {
        return null;
      } finally {
        timer.cancel();
        token.cancel();
      }
    }

    final feeds = await Future.wait(urls('$feed?t=$timestamp').map(readFeed));
    TvRelease? latest;
    for (final release in feeds.nonNulls) {
      if (latest == null || release.build > latest.build) latest = release;
    }
    if (latest == null) throw const FormatException('No valid TV release source');
    return latest.build > installedBuild ? latest : null;
  }

  Future<bool> matches(File file) async {
    if (!await file.exists() || await file.length() != size) return false;
    return (await sha256.bind(file.openRead()).first).toString() == digest;
  }

  Future<File> download(
    Dio dio,
    File target,
    CancelToken cancelToken,
    void Function(double) onProgress,
  ) async {
    if (await matches(target)) return target;
    if (await target.exists()) await target.delete();
    final part = File('${target.path}.part');
    return _trySources(asset, (url) async {
      onProgress(0);
      try {
        final response = await dio.get<ResponseBody>(
          url,
          cancelToken: cancelToken,
          options: Options(responseType: ResponseType.stream),
        );
        var count = 0;
        final stream = response.data!.stream.timeout(const Duration(seconds: 30));
        final sink = part.openWrite();
        try {
          await sink.addStream(
            stream.map((chunk) {
              count += chunk.length;
              if (count > size) throw const FormatException('TV APK too large');
              onProgress(count / size);
              return chunk;
            }),
          );
        } finally {
          await sink.close();
        }
        if (!await matches(part)) {
          throw const FormatException('TV APK checksum mismatch');
        }
        return await part.rename(target.path);
      } finally {
        if (await part.exists()) await part.delete();
      }
    }, cancelToken: cancelToken);
  }
}
