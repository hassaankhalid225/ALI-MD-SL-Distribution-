import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// Id of this build. build_for_vercel.sh sets it and publishes the same id in
/// build_id.txt next to the app; other builds leave it empty.
const appBuildId = String.fromEnvironment('BUILD_ID');

/// Date and commit of this build, e.g. "2027-01-01_a473ea1" (set by the
/// Windows build). Shown in Ajustes, so it is easy to see which version runs.
const appVersionLabel = String.fromEnvironment('APP_VERSION');

String get appVersionText {
  if (appVersionLabel.isNotEmpty) return appVersionLabel.replaceAll('_', ' · ');
  if (appBuildId.isNotEmpty) return appBuildId.length > 7 ? appBuildId.substring(0, 7) : appBuildId;
  return 'desarrollo';
}

/// In the browser a tab can stay open for days and keep running an old
/// version. This checks now and then whether a newer version was published;
/// the state turns true when one is available.
class AppUpdateChecker extends StateNotifier<bool> {
  AppUpdateChecker({
    http.Client? client,
    this.buildId = appBuildId,
    Uri? buildIdUrl,
    bool? enabled,
    Duration interval = const Duration(minutes: 3),
  })  : _client = client ?? http.Client(),
        _url = buildIdUrl ?? Uri.base.resolve('build_id.txt'),
        super(false) {
    if (enabled ?? (kIsWeb && buildId.isNotEmpty)) {
      _timer = Timer.periodic(interval, (_) => check());
    }
  }

  final http.Client _client;
  final String buildId;
  final Uri _url;
  Timer? _timer;

  Future<void> check() async {
    if (state) return;
    try {
      // The time in the address stops the browser from answering from its cache
      final url = _url.replace(queryParameters: {'t': '${DateTime.now().millisecondsSinceEpoch}'});
      final res = await _client.get(url).timeout(const Duration(seconds: 15));
      final published = res.body.trim();
      // A short plain id; anything else (an error page) is ignored
      final looksLikeId = published.isNotEmpty && published.length <= 64 && !published.contains('<');
      if (res.statusCode == 200 && looksLikeId && published != buildId && mounted) {
        state = true;
      }
    } catch (_) {
      // Offline or the file is missing: try again next time
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final appUpdateProvider = StateNotifierProvider<AppUpdateChecker, bool>((ref) => AppUpdateChecker());
