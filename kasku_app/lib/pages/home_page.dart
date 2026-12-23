import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/report_model.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';
import '../widgets/mandiri_logo.dart';
import '../widgets/report_photo_picker.dart';
import '../widgets/report_status_badge.dart';
import 'add_report_page.dart';
import 'login_page.dart';
import 'report_detail_page.dart';

enum _ReportTimeFilter {
  all('Semua Waktu'),
  today('Hari Ini'),
  last7Days('7 Hari Terakhir'),
  last30Days('30 Hari Terakhir');

  const _ReportTimeFilter(this.label);

  final String label;
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _service = SupabaseService();
  final _dateFormat = DateFormat('dd/MM/yyyy • HH:mm');
  final _searchController = TextEditingController();
  UserProfile? _profile;
  List<ReportModel> _reports = [];
  String _searchQuery = '';
  String? _selectedStatus;
  _ReportTimeFilter _selectedTimeFilter = _ReportTimeFilter.all;
  String _selectedLocation = '';
  bool _isLoading = true;
  String? _error;

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _selectedStatus != null ||
      _selectedTimeFilter != _ReportTimeFilter.all ||
      _selectedLocation.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ReportModel> _getFilteredReports() {
    final query = _searchQuery.toLowerCase();
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final sevenDayCutoff = now.subtract(const Duration(days: 7));
    final thirtyDayCutoff = now.subtract(const Duration(days: 30));

    return _reports.where((report) {
      if (_selectedStatus != null &&
          report.status.toLowerCase() != _selectedStatus) {
        return false;
      }

      if (_selectedLocation.isNotEmpty &&
          report.lokasi.trim() != _selectedLocation) {
        return false;
      }

      if (query.isNotEmpty &&
          !'${report.judul}\n${report.lokasi}\n${report.deskripsi}'
              .toLowerCase()
              .contains(query)) {
        return false;
      }

      final createdAt = report.createdAt.toLocal();
      if (_selectedTimeFilter == _ReportTimeFilter.today &&
          (createdAt.isBefore(todayStart) ||
              !createdAt.isBefore(todayStart.add(const Duration(days: 1))))) {
        return false;
      }
      if (_selectedTimeFilter == _ReportTimeFilter.last7Days &&
          (createdAt.isBefore(sevenDayCutoff) || createdAt.isAfter(now))) {
        return false;
      }
      if (_selectedTimeFilter == _ReportTimeFilter.last30Days &&
          (createdAt.isBefore(thirtyDayCutoff) || createdAt.isAfter(now))) {
        return false;
      }

      return true;
    }).toList();
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _selectedStatus = null;
      _selectedTimeFilter = _ReportTimeFilter.all;
      _selectedLocation = '';
    });
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final profile = await _service.getCurrentProfile();
      final reports = await _service.fetchReports();
      if (mounted) {
        setState(() {
          _profile = profile;
          _reports = reports;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat laporan: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    try {
      await _service.logout();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
          (_) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal keluar: $e')),
        );
      }
    }
  }

  Future<void> _openReport(ReportModel report) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ReportDetailPage(
          report: report,
          role: _profile!.role,
        ),
      ),
    );
    if (changed == true) _loadData();
  }

  Future<void> _updateStatus(ReportModel report, String status) async {
    final completionSelection =
        status == 'selesai' ? await showCompletionPhotoDialog(context) : null;
    if (status == 'selesai' && completionSelection == null) return;
    if (!mounted) return;

    try {
      final photo = completionSelection?.photo;
      final fotoSelesaiUrl = photo == null
          ? null
          : await _service.uploadReportPhoto(photo, 'after');
      await _service.updateReportStatus(
        reportId: report.id,
        status: status,
        fotoSelesaiUrl: fotoSelesaiUrl,
      );
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status laporan diubah menjadi $status.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengubah status: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPetugas = _profile?.role == UserRole.petugas;
    final colors = Theme.of(context).colorScheme;
    final filteredReports = _getFilteredReports();
    final locations = _reports
        .map((report) => report.lokasi.trim())
        .where((location) => location.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    if (_selectedLocation.isNotEmpty &&
        !locations.contains(_selectedLocation)) {
      locations.add(_selectedLocation);
      locations.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    }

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
            const Text('Laporin'),
            Text(
              _profile == null
                  ? 'Area Samarinda'
                  : 'Area Samarinda • ${_profile!.role.label}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.white70,
                  ),
            ),
          ],
        ),
        backgroundColor: colors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _logout,
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 80),
                      const Icon(
                        Icons.cloud_off_outlined,
                        size: 52,
                        color: Colors.blueGrey,
                      ),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      Center(
                        child: FilledButton.icon(
                          onPressed: _loadData,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba lagi'),
                        ),
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_profile != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Selamat datang, ${_profile!.namaLengkap}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      _WelcomeCard(
                        isPetugas: isPetugas,
                        totalReports: _reports.length,
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Laporan fasilitas',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(
                          () => _searchQuery = value.trim(),
                        ),
                        decoration: InputDecoration(
                          hintText: 'Cari judul, lokasi, atau deskripsi...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Hapus pencarian',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                  icon: const Icon(Icons.clear),
                                )
                              : null,
                          filled: true,
                          fillColor: colors.surfaceContainerHighest,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: const Text('Semua'),
                              selected: _selectedStatus == null,
                              onSelected: (_) =>
                                  setState(() => _selectedStatus = null),
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Menunggu'),
                              selected: _selectedStatus == 'menunggu',
                              onSelected: (_) => setState(
                                () => _selectedStatus = 'menunggu',
                              ),
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Diproses'),
                              selected: _selectedStatus == 'diproses',
                              onSelected: (_) => setState(
                                () => _selectedStatus = 'diproses',
                              ),
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Selesai'),
                              selected: _selectedStatus == 'selesai',
                              onSelected: (_) => setState(
                                () => _selectedStatus = 'selesai',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Waktu',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<_ReportTimeFilter>(
                                  value: _selectedTimeFilter,
                                  isExpanded: true,
                                  items: _ReportTimeFilter.values
                                      .map(
                                        (filter) =>
                                            DropdownMenuItem<_ReportTimeFilter>(
                                          value: filter,
                                          child: Text(
                                            filter.label,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(
                                        () => _selectedTimeFilter = value,
                                      );
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Lokasi',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedLocation,
                                  isExpanded: true,
                                  items: [
                                    const DropdownMenuItem<String>(
                                      value: '',
                                      child: Text('Semua Lokasi'),
                                    ),
                                    ...locations.map(
                                      (location) => DropdownMenuItem<String>(
                                        value: location,
                                        child: Text(
                                          location,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                  onChanged: (value) => setState(
                                    () => _selectedLocation = value ?? '',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_hasActiveFilters)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _resetFilters,
                            icon: const Icon(Icons.restart_alt),
                            label: const Text('Reset Filter'),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Menampilkan ${filteredReports.length} dari '
                          '${_reports.length} laporan',
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      ),
                      if (_reports.isEmpty && !_hasActiveFilters)
                        const _EmptyReports()
                      else if (filteredReports.isEmpty)
                        _NoMatchingReports(onReset: _resetFilters)
                      else
                        ...filteredReports.map(
                          (report) => _ReportCard(
                            report: report,
                            dateLabel:
                                _dateFormat.format(report.createdAt.toLocal()),
                            isPetugas: isPetugas,
                            onTap: () => _openReport(report),
                            onStatusChanged: (status) =>
                                _updateStatus(report, status),
                          ),
                        ),
                    ],
                  ),
      ),
      floatingActionButton: _profile?.role == UserRole.pelapor
          ? FloatingActionButton.extended(
              onPressed: () async {
                final created = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const AddReportPage()),
                );
                if (created == true) _loadData();
              },
              icon: const Icon(Icons.add),
              label: const Text('Buat Laporan'),
            )
          : null,
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({
    required this.isPetugas,
    required this.totalReports,
  });

  final bool isPetugas;
  final int totalReports;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [colors.primary, const Color(0xFF18A6A6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPetugas ? 'Pusat penanganan' : 'Suara Anda berarti',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(
                  isPetugas
                      ? 'Tindak lanjuti laporan fasilitas.'
                      : 'Laporkan fasilitas yang perlu perhatian.',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '$totalReports laporan tercatat',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.apartment_rounded, color: Colors.white, size: 56),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.dateLabel,
    required this.isPetugas,
    required this.onTap,
    required this.onStatusChanged,
  });

  final ReportModel report;
  final String dateLabel;
  final bool isPetugas;
  final VoidCallback onTap;
  final ValueChanged<String> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final hasDamagePhoto = report.fotoUrl?.trim().isNotEmpty ?? false;
    final hasCompletionPhoto =
        report.fotoSelesaiUrl?.trim().isNotEmpty ?? false;
    final nextStatus = switch (report.status) {
      'menunggu' => 'diproses',
      'diproses' => 'selesai',
      _ => null,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      report.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right, color: Colors.blueGrey),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 18),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      report.lokasi,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                report.deskripsi,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.blueGrey.shade700),
              ),
              if (hasDamagePhoto || hasCompletionPhoto) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (hasDamagePhoto)
                      const Tooltip(
                        message: 'Memiliki foto kerusakan',
                        child: Icon(
                          Icons.image_outlined,
                          size: 18,
                          color: Color(0xFF003D79),
                        ),
                      ),
                    if (hasDamagePhoto && hasCompletionPhoto)
                      const SizedBox(width: 8),
                    if (hasCompletionPhoto)
                      const Tooltip(
                        message: 'Memiliki foto bukti selesai',
                        child: Icon(
                          Icons.task_alt_outlined,
                          size: 18,
                          color: Color(0xFFF3B200),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  ReportStatusBadge(status: report.status),
                  const Spacer(),
                  if (isPetugas && nextStatus != null)
                    TextButton.icon(
                      onPressed: () => onStatusChanged(nextStatus),
                      icon: const Icon(Icons.sync_alt, size: 18),
                      label: Text(
                        nextStatus == 'diproses'
                            ? 'Proses laporan'
                            : 'Tandai selesai',
                      ),
                    )
                  else
                    Text(
                      dateLabel,
                      style: TextStyle(
                        color: Colors.blueGrey.shade500,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyReports extends StatelessWidget {
  const _EmptyReports();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
        child: Column(
          children: [
            Icon(
              Icons.fact_check_outlined,
              size: 48,
              color: Colors.blueGrey.shade300,
            ),
            const SizedBox(height: 12),
            const Text(
              'Belum ada laporan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              'Laporan baru akan muncul di sini.',
              style: TextStyle(color: Colors.blueGrey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoMatchingReports extends StatelessWidget {
  const _NoMatchingReports({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
        child: Column(
          children: [
            Icon(
              Icons.filter_alt_off_outlined,
              size: 44,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            const Text(
              'Tidak ada laporan yang sesuai dengan filter.',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset Filter'),
            ),
          ],
        ),
      ),
    );
  }
}
