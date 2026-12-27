import 'dart:convert';
import 'dart:io';

import 'package:bett_box/common/identity.dart';
import 'package:bett_box/common/tv_update.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

const contents = 'test APK';

String feed([Map<String, Object> change = const {}]) {
  final payload = jsonEncode({
    'repository': TvRelease.repository,
    'package': AppIdentity.tvPackageId,
    'version': '1.1.0',
    'build': 2,
    'apk': TvRelease.apk,
    'size': contents.length,
    'sha256': sha256.convert(utf8.encode(contents)).toString(),
    ...change,
  });
  return jsonEncode({'payload': payload, 'signature': 'fixture'});
}

Future<bool> verify(String payload, String signature) async =>
    signature == 'fixture';

Dio sources(List<String> replies, List<Uri> requests) {
  final dio = Dio();
  addTearDown(() => dio.close(force: true));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        requests.add(options.uri);
        handler.resolve(
          Response<ResponseBody>(
            requestOptions: options,
            statusCode: 200,
            data: ResponseBody.fromString(replies.removeAt(0), 200),
          ),
        );
      },
    ),
  );
  return dio;
}

void main() {
  test('reject an invalid signature and incompatible release fields', () async {
    await expectLater(
      TvRelease.parse(feed(), (_, _) async => false),
      throwsFormatException,
    );
    for (final change in <Map<String, Object>>[
      {'repository': 'appshubcc/Bettbox'},
      {'package': 'com.appshub.bettbox'},
      {'version': '../../file'},
      {'version': '1.1.0-pre.1'},
      {'apk': 'arm64.apk'},
      {'build': 0},
      {'size': 300 * 1024 * 1024},
      {'sha256': 'short'},
    ]) {
      await expectLater(TvRelease.parse(feed(change), verify), throwsFormatException);
    }
  });

  test('use mirrors before GitHub and only offer a newer Android build', () async {
    final urls = <Uri>[];
    final dio = sources([
      'x' * 16385, '<html>', feed(),
      feed(), feed(), feed(),
    ], urls);
    final release = await TvRelease.check(dio, 1, verify);
    expect(release?.tag, 'tv-v1.1.0');
    expect(urls.map((url) => url.host), [
      'gh-proxy.com',
      'gh-proxy.org',
      'github.com',
    ]);
    expect(await TvRelease.check(dio, 2, verify), isNull);
  });

  test('ARM64 uses its signed asset and never upgrades to an ARMv7 APK', () async {
    final arm64 = {
      'apk': TvRelease.arm64Apk,
      'size': 42,
      'sha256': 'a' * 64,
    };
    final dual = feed({'arm64': arm64});
    final release = await TvRelease.check(
      sources([feed(), dual, feed()], []), 1, verify, arm64: true,
    );
    expect(release?.asset, 'download/tv-v1.1.0/MallowBox-TV-arm64-v8a.apk');
    expect(release?.size, 42);
    expect(release?.digest, 'a' * 64);
    expect((await TvRelease.parse(dual, verify)).filename, TvRelease.apk);
    expect(await TvRelease.check(
      sources([feed(), feed(), feed()], []), 3, verify, arm64: true,
    ), isNull);
    await expectLater(
      TvRelease.check(sources([feed(), feed(), feed()], []), 1, verify, arm64: true),
      throwsFormatException,
    );
    await expectLater(
      TvRelease.parse(feed({'arm64': {...arm64, 'apk': TvRelease.apk}}), verify, arm64: true),
      throwsFormatException,
    );
  });

  test('a stale mirror cannot trigger a downgrade', () async {
    final dio = sources([feed(), feed(), feed({'build': 3})], []);
    expect(await TvRelease.check(dio, 3, verify), isNull);
  });

  test('a cached current build does not hide a newer release', () async {
    final urls = <Uri>[];
    final dio = sources([feed(), feed({'build': 3, 'version': '1.1.1'}), '<html>'], urls);
    expect((await TvRelease.check(dio, 2, verify))?.build, 3);
    expect(urls, hasLength(3));
  });

  test('an intermediate mirror release does not hide the latest build', () async {
    final dio = sources([
      feed(),
      feed({'build': 5, 'version': '1.1.3'}),
      feed({'build': 3, 'version': '1.1.1'}),
    ], []);
    expect((await TvRelease.check(dio, 1, verify))?.build, 5);
  });

  test('a preview newer than stable has no update, even with a bad mirror', () async {
    final urls = <Uri>[];
    final dio = sources([feed(), '<html>', feed()], urls);
    expect(await TvRelease.check(dio, 3, verify), isNull);
    expect(urls, hasLength(3));
  });

  test('all sources failing verification is a failed check', () async {
    final dio = sources([feed(), feed(), feed()], []);
    await expectLater(
      TvRelease.check(dio, 1, (_, _) async => false),
      throwsFormatException,
    );
  });

  test('reject corrupt cache and mirrors before committing an APK', () async {
    final dir = await Directory.systemTemp.createTemp('tv-update-test');
    addTearDown(() => dir.delete(recursive: true));
    final target = File('${dir.path}/update.apk');
    await target.writeAsString('bad data');
    final release = await TvRelease.parse(feed(), verify);
    final urls = <Uri>[];
    final dio = sources(['bad data', 'oversized', contents], urls);
    final file = await release.download(dio, target, CancelToken(), (_) {});
    expect(await file.readAsString(), contents);
    expect(urls.last.toString(), 'https://github.com/AsukaYaka/MallowBox-TV/'
        'releases/download/tv-v1.1.0/MallowBox-TV-armeabi-v7a.apk');
    expect(await File('${target.path}.part').exists(), isFalse);
    expect(await release.matches(target), isTrue);
    await target.writeAsString('bad data');
    expect(await release.matches(target), isFalse);
  });
}
