import 'dart:convert';

import 'package:http/http.dart' as http;

enum UpdateKind { none, recommended, required }

class VersionCheckResult {
  const VersionCheckResult(this.kind, {this.storeUrl, this.latest, this.fallbackStoreUrl});
  final UpdateKind kind;
  final String? storeUrl;
  final String? latest;

  /// [storeUrl] 을 열 앱이 없을 때 대신 열 주소 (Play 스토어 앱이 없는 기기의 https 주소)
  final String? fallbackStoreUrl;

  /// 업데이트 단추가 차례로 열어 볼 주소
  List<String> get storeUrls => [?storeUrl, ?fallbackStoreUrl];

  static const none = VersionCheckResult(UpdateKind.none);
}

/// 시작 시 `GET /api/app/version?platform=` (APP-09). 서버가 아직 없거나 실패하면 업데이트 안내 없이 진행한다.
/// 기대 응답: `{ "minimum": "1.0.0", "latest": "1.2.0", "storeUrl": "..." }`
class VersionChecker {
  VersionChecker(this.apiBaseUrl, {http.Client? client}) : _client = client ?? http.Client();

  final Uri apiBaseUrl;
  final http.Client _client;

  Future<VersionCheckResult> check(String platform, String current) async {
    try {
      final res = await _client
          .get(apiBaseUrl.resolve('/api/app/version?platform=$platform'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return VersionCheckResult.none;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      return decide(current, json['minimum'] as String?, json['latest'] as String?, json['storeUrl'] as String?);
    } catch (_) {
      return VersionCheckResult.none;
    }
  }

  static VersionCheckResult decide(String current, String? minimum, String? latest, String? storeUrl) {
    if (minimum != null && compare(current, minimum) < 0) {
      return VersionCheckResult(UpdateKind.required, storeUrl: storeUrl, latest: latest);
    }
    if (latest != null && compare(current, latest) < 0) {
      return VersionCheckResult(UpdateKind.recommended, storeUrl: storeUrl, latest: latest);
    }
    return VersionCheckResult.none;
  }

  /// 서버가 `storeUrl` 을 주지 않았을 때 (없거나, 비었거나, 열 수 없는 주소) 빠져나갈 길을 만든다.
  /// 강제 업데이트는 닫을 수 없으므로 스토어로 갈 수 없으면 막다른 길이 된다.
  /// - Android: 패키지 이름으로 Play 스토어 주소 (`market://`, 열 앱이 없으면 https).
  /// - 그 밖(iOS 는 앱 ID 를 서버만 안다): 강제를 권장으로 낮춰 닫을 수 있게 한다.
  static VersionCheckResult withStoreFallback(
    VersionCheckResult r, {
    required String platform,
    required String packageName,
  }) {
    if (r.kind == UpdateKind.none) return r;
    final scheme = Uri.tryParse(r.storeUrl?.trim() ?? '')?.scheme ?? '';
    if (const {'https', 'http', 'market', 'itms-apps'}.contains(scheme)) return r;
    if (platform == 'android' && packageName.isNotEmpty) {
      final id = Uri.encodeQueryComponent(packageName);
      return VersionCheckResult(
        r.kind,
        latest: r.latest,
        storeUrl: 'market://details?id=$id',
        fallbackStoreUrl: 'https://play.google.com/store/apps/details?id=$id',
      );
    }
    return VersionCheckResult(
      r.kind == UpdateKind.required ? UpdateKind.recommended : r.kind,
      latest: r.latest,
    );
  }

  /// "1.2.10" 같은 점 구분 숫자 비교. 숫자가 아닌 꼬리(-beta, +3)는 무시.
  static int compare(String a, String b) {
    List<int> parts(String v) =>
        v.split(RegExp(r'[-+]')).first.split('.').map((p) => int.tryParse(p) ?? 0).toList();
    final x = parts(a), y = parts(b);
    for (var i = 0; i < 3; i++) {
      final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
      if (d != 0) return d.sign;
    }
    return 0;
  }
}
