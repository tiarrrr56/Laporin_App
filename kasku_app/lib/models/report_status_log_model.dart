class ReportStatusLogModel {
  const ReportStatusLogModel({
    required this.id,
    required this.reportId,
    required this.changedBy,
    required this.changedByName,
    required this.statusBaru,
    required this.changedAt,
    this.statusLama,
  });

  final String id;
  final String reportId;
  final String changedBy;
  final String changedByName;
  final String? statusLama;
  final String statusBaru;
  final DateTime changedAt;

  factory ReportStatusLogModel.fromMap(Map<String, dynamic> map) {
    final changedAtValue = map['changed_at'];
    final changedAt =
        changedAtValue is String ? DateTime.tryParse(changedAtValue) : null;
    if (changedAt == null) {
      throw const FormatException(
        'Waktu perubahan status Supabase tidak valid.',
      );
    }

    return ReportStatusLogModel(
      id: map['id'] as String,
      reportId: map['report_id'] as String,
      changedBy: map['changed_by'] as String,
      changedByName: map['changed_by_name'] as String,
      statusLama: map['status_lama'] as String?,
      statusBaru: map['status_baru'] as String,
      changedAt: changedAt,
    );
  }
}
