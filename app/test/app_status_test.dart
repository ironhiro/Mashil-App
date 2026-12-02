import 'package:flutter_test/flutter_test.dart';
import 'package:mashil/services/app_status.dart';

void main() {
  test('상태 응답을 읽는다 (빈 안내는 null, 시각은 기기 시간대로)', () {
    final s = AppStatus.fromJson({
      'maintenance': true,
      'readOnly': false,
      'message': '  ',
      'until': '2026-11-17T05:00:00+09:00',
    });
    expect(s.maintenance, isTrue);
    expect(s.message, isNull);
    expect(s.until, DateTime.parse('2026-11-16T20:00:00Z').toLocal());
  });

  test('until 은 엄격한 ISO 8601 만 읽고, 틀리면 null (e-app-static-03)', () {
    DateTime? until(Object? v) => AppStatus.fromJson({'maintenance': true, 'until': v}).until;
    for (final bad in ['2026-13-45T99:00:00Z', '1764662400', '2026-02-30T05:00:00Z', '2026-12-03T24:00:00Z',
        '2026-12-03', '20261203T050000Z', '2026-12-03 05:00:00', '2026-12-03T05:00:00+25:00', '내일 5시', '', 'null']) {
      expect(until(bad), isNull, reason: bad);
    }
    expect(until('2026-12-03T05:00:00Z'), DateTime.utc(2026, 12, 3, 5).toLocal());
    expect(until('2026-12-03T05:00:00.1234567+09:00'), DateTime.parse('2026-12-02T20:00:00.123456Z').toLocal());
    expect(until('2026-12-03T05:00'), DateTime(2026, 12, 3, 5));
    expect(until('2028-02-29T00:00:00Z'), DateTime.utc(2028, 2, 29).toLocal());
  });

  test('until, message 의 형이 틀려도 점검 여부는 살린다', () {
    final s = AppStatus.fromJson({'maintenance': true, 'readOnly': true, 'message': 42, 'until': 1764662400});
    expect((s.maintenance, s.readOnly, s.message, s.until), (true, true, null, null));
    final t = AppStatus.fromJson({'maintenance': true, 'message': '배포 중', 'until': ['x']});
    expect((t.maintenance, t.message, t.until), (true, '배포 중', null));
  });

  test('점검 화면은 서버가 점검이라고 하거나, 상태를 모르는데 503 일 때만', () {
    const on = AppStatus(maintenance: true, message: '배포 중');
    const off = AppStatus(maintenance: false, readOnly: true);
    expect(AppStatus.maintenanceFor(on, 502), same(on));
    expect(AppStatus.maintenanceFor(off, 503), isNull); // 서버가 아니라고 하면 일반 오류 화면
    expect(AppStatus.maintenanceFor(null, 503), same(AppStatus.unavailable));
    expect(AppStatus.maintenanceFor(null, 500), isNull);
    expect(AppStatus.maintenanceFor(null, null), isNull); // 연결 자체 실패
  });
}
