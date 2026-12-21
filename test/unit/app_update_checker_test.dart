import 'package:ali_pos_app/core/update/app_update_checker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

AppUpdateChecker _checker(http.Response Function() answer) => AppUpdateChecker(
      client: MockClient((_) async => answer()),
      buildId: 'abc123',
      buildIdUrl: Uri.parse('https://pos.example/build_id.txt'),
      enabled: false,
    );

void main() {
  test('stays quiet while the published version is this one', () async {
    final checker = _checker(() => http.Response('abc123\n', 200));
    await checker.check();
    expect(checker.state, isFalse);
  });

  test('reports a new version once a different one is published', () async {
    final checker = _checker(() => http.Response('def456', 200));
    await checker.check();
    expect(checker.state, isTrue);
  });

  test('ignores error pages and pages that are not a build id', () async {
    final missing = _checker(() => http.Response('Not found', 404));
    await missing.check();
    expect(missing.state, isFalse);

    final html = _checker(() => http.Response('<!DOCTYPE html><html></html>', 200));
    await html.check();
    expect(html.state, isFalse);
  });

  test('asks the server, not the browser cache', () async {
    Uri? asked;
    final checker = AppUpdateChecker(
      client: MockClient((request) async {
        asked = request.url;
        return http.Response('abc123', 200);
      }),
      buildId: 'abc123',
      buildIdUrl: Uri.parse('https://pos.example/build_id.txt'),
      enabled: false,
    );
    await checker.check();
    expect(asked!.path, '/build_id.txt');
    expect(asked!.queryParameters['t'], isNotNull);
  });
}
