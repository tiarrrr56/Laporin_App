import 'package:flutter_test/flutter_test.dart';
import 'package:laporin/models/user_profile.dart';

void main() {
  group('UserRole.fromSupabase', () {
    test('parses the Laporin roles without case sensitivity', () {
      expect(UserRole.fromSupabase(' PETUGAS '), UserRole.petugas);
      expect(UserRole.fromSupabase('pelapor'), UserRole.pelapor);
    });

    test('rejects unknown roles', () {
      expect(() => UserRole.fromSupabase('admin'), throwsFormatException);
    });
  });
}
