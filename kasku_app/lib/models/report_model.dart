class ReportModel {
  const ReportModel({
    required this.id,
    required this.userId,
    required this.judul,
    required this.lokasi,
    required this.deskripsi,
    required this.status,
    required this.createdAt,
    this.fotoUrl,
    this.fotoSelesaiUrl,
  });

  final String id;
  final String userId;
  final String judul;
  final String lokasi;
  final String deskripsi;
  final String status;
  final DateTime createdAt;
  final String? fotoUrl;
  final String? fotoSelesaiUrl;

  factory ReportModel.fromMap(Map<String, dynamic> map) {
    final createdAtValue = map['created_at'];
    final createdAt =
        createdAtValue is String ? DateTime.tryParse(createdAtValue) : null;
    if (createdAt == null) {
      throw const FormatException(
        'Waktu pembuatan laporan Supabase tidak valid.',
      );
    }

    return ReportModel(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      judul: map['judul'] as String,
      lokasi: map['lokasi'] as String,
      deskripsi: map['deskripsi'] as String,
      status: map['status'] as String,
      createdAt: createdAt,
      fotoUrl: map['foto_url'] as String?,
      fotoSelesaiUrl: map['foto_selesai_url'] as String?,
    );
  }
}
