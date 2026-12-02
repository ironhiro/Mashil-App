import 'dart:convert';

import 'package:http/http.dart' as http;

/// `GET /api/app/status` 응답 (OPS-05). 웹이 뜨지 못했을 때 앱이 직접 점검 여부를 확인한다.
class AppStatus {
  const AppStatus({required this.maintenance, this.readOnly = false, this.message, this.until});

  final bool maintenance;
  final bool readOnly;

  /// 운영자가 남긴 안내. 비어 있으면 기본 문구
  final String? message;

  /// 다시 여는 시각 (모르면 null)
  final DateTime? until;

  /// 서버가 503 만 주고 상태를 알려 주지 못할 때: 점검으로 본다 (배포 중이거나 서버를 잠시 내린 경우)
  static const unavailable = AppStatus(maintenance: true);

  /// `message`, `until` 의 형이 틀리거나 읽을 수 없으면 그 필드만 null 로 둔다 (점검 여부까지 잃지 않도록).
  static AppStatus fromJson(Map<String, dynamic> j) {
    final rawMessage = j['message'], rawUntil = j['until'];
    final message = rawMessage is String ? rawMessage.trim() : null;
    return AppStatus(
      maintenance: j['maintenance'] == true,
      readOnly: j['readOnly'] == true,
      message: (message == null || message.isEmpty) ? null : message,
      until: rawUntil is String ? parseUntil(rawUntil) : null,
    );
  }

  // 날짜T시:분[:초[.소수]] 와 선택 시간대(Z, ±hh:mm). 서버(ASP.NET)가 주는 ISO 8601 형태만 받는다
  static final _iso = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})[Tt](\d{2}):(\d{2})(?::(\d{2})(?:\.\d{1,9})?)?(?:[Zz]|[+-](\d{2}):?(\d{2}))?$',
  );

  /// ISO 8601 시각만 읽는다. [DateTime.tryParse] 는 "1764662400" 을 연도로, 13월 45일 99시를 넘겨서 다른 날로 읽으므로
  /// 형식과 각 자리의 범위를 먼저 본다. 읽을 수 없으면 null (화면은 시각 없이 안내한다).
  static DateTime? parseUntil(String raw) {
    final m = _iso.firstMatch(raw.trim());
    if (m == null) return null;
    int n(int g) => int.parse(m.group(g) ?? '0');
    final year = n(1), month = n(2), day = n(3);
    if (month < 1 || month > 12 || day < 1 || day > DateTime.utc(year, month + 1, 0).day) return null;
    if (n(4) > 23 || n(5) > 59 || n(6) > 59 || n(7) > 23 || n(8) > 59) return null;
    return DateTime.tryParse(raw.trim())?.toLocal();
  }

  /// 웹을 불러오지 못했을 때 점검 화면을 보여 줄지.
  /// [status] 상태 API 결과 (실패하면 null), [httpCode] 문서 요청의 HTTP 코드 (모르면 null).
  static AppStatus? maintenanceFor(AppStatus? status, int? httpCode) {
    if (status != null) return status.maintenance ? status : null;
    return httpCode == 503 ? unavailable : null;
  }
}

class AppStatusClient {
  AppStatusClient(this.apiBaseUrl, {http.Client? client}) : _client = client ?? http.Client();

  final Uri apiBaseUrl;
  final http.Client _client;

  /// 실패하면 null (서버가 아예 내려갔거나 네트워크 오류)
  Future<AppStatus?> fetch() async {
    try {
      final res = await _client
          .get(apiBaseUrl.resolve('/api/app/status'), headers: const {'Cache-Control': 'no-cache'})
          .timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return null;
      return AppStatus.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
