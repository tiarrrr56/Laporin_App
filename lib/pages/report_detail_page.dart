import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/report_model.dart';
import '../models/report_status_log_model.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';
import '../widgets/mandiri_logo.dart';
import '../widgets/report_photo_picker.dart';
import '../widgets/report_status_badge.dart';
import 'add_report_page.dart';

class ReportDetailPage extends StatefulWidget {
  const ReportDetailPage({
    super.key,
    required this.report,
    required this.role,
  });

  final ReportModel report;
  final UserRole role;

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  final _service = SupabaseService();
  List<ReportStatusLogModel> _statusLogs = [];
  bool _isLoadingStatusLogs = true;
  String? _statusLogsError;
  bool _isUpdating = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _loadStatusLogs();
  }

  Future<void> _loadStatusLogs() async {
    if (!_isLoadingStatusLogs) {
      setState(() {
        _isLoadingStatusLogs = true;
        _statusLogsError = null;
      });
    }

    try {
      final logs = await _service.fetchStatusLogs(widget.report.id);
      if (mounted) {
        setState(() {
          _statusLogs = logs;
          _statusLogsError = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _statusLogsError = '$e');
    } finally {
      if (mounted) setState(() => _isLoadingStatusLogs = false);
    }
  }

  Future<void> _editReport() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddReportPage(existingReport: widget.report),
      ),
    );
    if (updated == true && mounted) Navigator.pop(context, true);
  }

  Future<void> _confirmDelete() async {
    final isPetugasDelete = widget.role == UserRole.petugas;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          isPetugasDelete ? 'Hapus Laporan Selesai?' : 'Hapus Laporan?',
        ),
        content: Text(
          isPetugasDelete
              ? 'Laporan selesai ini akan dihapus secara permanen oleh Petugas. Tindakan ini tidak dapat dibatalkan.'
              : 'Laporan ini akan dihapus secara permanen. Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await _service.deleteReport(widget.report.id);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus laporan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<void> _updateStatus(String status) async {
    final completionSelection =
        status == 'selesai' ? await showCompletionPhotoDialog(context) : null;
    if (status == 'selesai' && completionSelection == null) return;
    if (!mounted) return;

    setState(() => _isUpdating = true);
    try {
      final photo = completionSelection?.photo;
      final fotoSelesaiUrl = photo == null
          ? null
          : await _service.uploadReportPhoto(photo, 'after');
      await _service.updateReportStatus(
        reportId: widget.report.id,
        status: status,
        fotoSelesaiUrl: fotoSelesaiUrl,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengubah status: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  String? get _nextStatus => switch (widget.report.status) {
        'menunggu' => 'diproses',
        'diproses' => 'selesai',
        _ => null,
      };

  String get _nextStatusLabel => _nextStatus == 'diproses'
      ? 'Mulai proses laporan'
      : 'Tandai laporan selesai';

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final isOwnerPendingReport = widget.role == UserRole.pelapor &&
        report.userId == _service.currentUser?.id &&
        report.status == 'menunggu';
    final isPetugasCompletedReport =
        widget.role == UserRole.petugas && report.status == 'selesai';
    final date =
        DateFormat('dd/MM/yyyy • HH:mm').format(report.createdAt.toLocal());

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 56,
        leading: const Padding(
          padding: EdgeInsets.only(left: 8),
          child: Center(
            child: MandiriLogo(
              width: 42,
              height: 38,
              onDarkBackground: true,
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Detail Laporan'),
            Text(
              'Area Samarinda',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.white70,
                  ),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: isOwnerPendingReport || isPetugasCompletedReport
            ? [
                if (isOwnerPendingReport)
                  IconButton(
                    onPressed: _isDeleting ? null : _editReport,
                    tooltip: 'Edit laporan',
                    icon: const Icon(Icons.edit_outlined),
                  ),
                IconButton(
                  onPressed: _isDeleting ? null : _confirmDelete,
                  tooltip: 'Hapus laporan',
                  icon: _isDeleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_outline),
                ),
              ]
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ReportStatusBadge(status: report.status),
                  const SizedBox(height: 18),
                  Text(
                    report.judul,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 18),
                  _DetailRow(
                    icon: Icons.location_on_outlined,
                    label: 'Lokasi',
                    value: report.lokasi,
                  ),
                  const SizedBox(height: 14),
                  _DetailRow(
                    icon: Icons.schedule_outlined,
                    label: 'Dikirim',
                    value: date,
                  ),
                  const Divider(height: 32),
                  Text(
                    'Deskripsi',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    report.deskripsi,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
          if (report.fotoUrl != null && report.fotoUrl!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            _ReportPhotoCard(
              title: 'Foto Kerusakan',
              imageUrl: report.fotoUrl!,
            ),
          ],
          if (report.fotoSelesaiUrl != null &&
              report.fotoSelesaiUrl!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            _ReportPhotoCard(
              title: 'Foto Bukti Selesai',
              imageUrl: report.fotoSelesaiUrl!,
            ),
          ],
          const SizedBox(height: 12),
          _StatusHistoryCard(
            logs: _statusLogs,
            isLoading: _isLoadingStatusLogs,
            error: _statusLogsError,
            onRetry: _loadStatusLogs,
          ),
          if (widget.role == UserRole.petugas && _nextStatus != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isUpdating ? null : () => _updateStatus(_nextStatus!),
              icon: _isUpdating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_alt),
              label: Text(_isUpdating ? 'Menyimpan...' : _nextStatusLabel),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12),
              ),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportPhotoCard extends StatelessWidget {
  const _ReportPhotoCard({
    required this.title,
    required this.imageUrl,
  });

  final String title;
  final String imageUrl;

  void _showLargeImage(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(
          width: MediaQuery.sizeOf(dialogContext).width * 0.9,
          height: MediaQuery.sizeOf(dialogContext).height * 0.75,
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white,
                        size: 48,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: IconButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  tooltip: 'Tutup foto',
                  color: Colors.white,
                  icon: const Icon(Icons.close),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showLargeImage(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imageUrl,
                  width: double.infinity,
                  height: 220,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 220,
                    color: colors.surfaceContainerHighest,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: colors.onSurfaceVariant,
                      size: 40,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Ketuk foto untuk memperbesar',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusHistoryCard extends StatelessWidget {
  const _StatusHistoryCard({
    required this.logs,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  final List<ReportStatusLogModel> logs;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Riwayat Status',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (error != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gagal memuat riwayat status: $error',
                    style: TextStyle(color: colors.error),
                  ),
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba lagi'),
                  ),
                ],
              )
            else if (logs.isEmpty)
              Text(
                'Belum ada riwayat status.',
                style: TextStyle(color: colors.onSurfaceVariant),
              )
            else
              Column(
                children: [
                  for (var index = 0; index < logs.length; index++)
                    _StatusTimelineItem(
                      log: logs[index],
                      isLast: index == logs.length - 1,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusTimelineItem extends StatelessWidget {
  const _StatusTimelineItem({
    required this.log,
    required this.isLast,
  });

  final ReportStatusLogModel log;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final changedAt =
        DateFormat('dd MMM yyyy, HH:mm').format(log.changedAt.toLocal());
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                Icon(Icons.circle, size: 12, color: colors.primary),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 54,
                    color: colors.primaryContainer,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ReportStatusBadge(status: log.statusBaru),
                const SizedBox(height: 6),
                Text(
                  log.changedByName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  changedAt,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
