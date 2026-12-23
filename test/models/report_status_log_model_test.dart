import 'package:flutter_test/flutter_test.dart';
import 'package:laporin/models/report_status_log_model.dart';

void main() {
  test('parses a report status log returned by Supabase', () {
    final log = ReportStatusLogModel.fromMap({
      'id': 'log-1',
      'report_id': 'report-1',
      'changed_by': 'user-1',
      'changed_by_name': 'Petugas Area',
      'status_lama': 'menunggu',
      'status_baru': 'diproses',
      'changed_at': '2026-12-21T10:00:00.000Z',
    });

    expect(log.id, 'log-1');
    expect(log.reportId, 'report-1');
    expect(log.changedBy, 'user-1');
    expect(log.changedByName, 'Petugas Area');
    expect(log.statusLama, 'menunggu');
    expect(log.statusBaru, 'diproses');
    expect(log.changedAt.toUtc(), DateTime.utc(2026, 12, 21, 10));
  });

  test('accepts a null previous status for the initial log', () {
    final log = ReportStatusLogModel.fromMap({
      'id': 'log-1',
      'report_id': 'report-1',
      'changed_by': 'user-1',
      'changed_by_name': 'Pelapor Area',
      'status_lama': null,
      'status_baru': 'menunggu',
      'changed_at': '2026-12-21T10:00:00.000Z',
    });

    expect(log.statusLama, isNull);
  });
}
