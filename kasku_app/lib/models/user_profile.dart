enum UserRole {
  petugas('petugas', 'Petugas (General Affairs)'),
  pelapor('pelapor', 'Pelapor (Karyawan)');

  const UserRole(this.supabaseValue, this.label);

  final String supabaseValue;
  final String label;

  static UserRole fromSupabase(Object? value) {
    if (value is! String) {
      throw const FormatException('Role profil Supabase harus berupa teks.');
    }

    switch (value.trim().toLowerCase()) {
      case 'petugas':
        return UserRole.petugas;
      case 'pelapor':
        return UserRole.pelapor;
      default:
        throw FormatException(
          'Role Supabase "$value" tidak dikenal. Gunakan "petugas" atau "pelapor".',
        );
    }
  }
}

class UserProfile {
  const UserProfile({
    required this.namaLengkap,
    required this.role,
  });

  final String namaLengkap;
  final UserRole role;
}
