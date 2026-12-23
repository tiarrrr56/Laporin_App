import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../models/report_model.dart';
import '../services/supabase_service.dart';
import '../widgets/report_photo_picker.dart';

class AddReportPage extends StatefulWidget {
  const AddReportPage({
    super.key,
    this.existingReport,
  });

  final ReportModel? existingReport;

  @override
  State<AddReportPage> createState() => _AddReportPageState();
}

class _AddReportPageState extends State<AddReportPage> {
  final _service = SupabaseService();
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  XFile? _selectedPhoto;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final report = widget.existingReport;
    if (report != null) {
      _titleController.text = report.judul;
      _locationController.text = report.lokasi;
      _descriptionController.text = report.deskripsi;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final selectedPhoto = _selectedPhoto;
      final fotoUrl = selectedPhoto != null
          ? await _service.uploadReportPhoto(selectedPhoto, 'before')
          : widget.existingReport?.fotoUrl;
      final existingReport = widget.existingReport;
      if (existingReport == null) {
        await _service.addReport(
          judul: _titleController.text,
          lokasi: _locationController.text,
          deskripsi: _descriptionController.text,
          fotoUrl: fotoUrl,
        );
      } else {
        await _service.updateReport(
          id: existingReport.id,
          judul: _titleController.text,
          lokasi: _locationController.text,
          deskripsi: _descriptionController.text,
          fotoUrl: fotoUrl,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan laporan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String? _requiredField(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final existingPhotoUrl = widget.existingReport?.fotoUrl;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingReport == null ? 'Buat Laporan' : 'Edit Laporan',
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Jelaskan fasilitas yang bermasalah dan lokasi agar petugas mudah menindaklanjuti.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Judul laporan',
                  hintText: 'Contoh: AC ruang rapat tidak dingin',
                  prefixIcon: Icon(Icons.title),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => _requiredField(value, 'Judul'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _locationController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Lokasi',
                  hintText: 'Contoh: Ruang Rapat Utama, Lantai 2',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => _requiredField(value, 'Lokasi'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 5,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  hintText:
                      'Contoh: Suhu AC terasa panas sejak pagi dan air menetes dari unit.',
                  alignLabelWithHint: true,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 76),
                    child: Icon(Icons.notes_outlined),
                  ),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => _requiredField(value, 'Deskripsi'),
              ),
              if (existingPhotoUrl != null &&
                  existingPhotoUrl.trim().isNotEmpty &&
                  _selectedPhoto == null) ...[
                const SizedBox(height: 20),
                Text(
                  'Foto Kerusakan Saat Ini',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    existingPhotoUrl,
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 180,
                      color:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              ReportPhotoPicker(
                buttonLabel: 'Pilih Foto Kerusakan',
                onChanged: (photo) => setState(() => _selectedPhoto = photo),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(
                  _isSubmitting
                      ? 'Menyimpan...'
                      : widget.existingReport == null
                          ? 'Kirim laporan'
                          : 'Simpan Perubahan',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
