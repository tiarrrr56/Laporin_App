import 'package:flutter_test/flutter_test.dart';
import 'package:laporin/models/report_model.dart';

void main() {
  test('parses a report returned by Supabase', () {
    final report = ReportModel.fromMap({
      'id': 'report-1',
      'user_id': 'user-1',
      'judul': 'Lampu mati',
      'lokasi': 'Gedung A',
      'deskripsi': 'Lampu koridor lantai dua tidak menyala.',
      'status': 'menunggu',
      'created_at': '2026-12-21T10:00:00.000Z',
      'foto_url': 'https://example.com/before.jpg',
      'foto_selesai_url': 'https://example.com/after.jpg',
    });

    expect(report.id, 'report-1');
    expect(report.judul, 'Lampu mati');
    expect(report.status, 'menunggu');
    expect(report.createdAt.toUtc(), DateTime.utc(2026, 12, 21, 10));
    expect(report.fotoUrl, 'https://example.com/before.jpg');
    expect(report.fotoSelesaiUrl, 'https://example.com/after.jpg');
  });

  test('rejects reports with an invalid creation timestamp', () {
    expect(
      () => ReportModel.fromMap({
        'id': 'report-1',
        'user_id': 'user-1',
        'judul': 'Lampu mati',
        'lokasi': 'Gedung A',
        'deskripsi': 'Lampu koridor lantai dua tidak menyala.',
        'status': 'menunggu',
        'created_at': null,
      }),
      throwsFormatException,
    );
  });
}
