import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

class ReportPhotoPicker extends StatefulWidget {
  const ReportPhotoPicker({
    super.key,
    required this.buttonLabel,
    required this.onChanged,
    this.previewHeight = 180,
  });

  final String buttonLabel;
  final ValueChanged<XFile?> onChanged;
  final double previewHeight;

  @override
  State<ReportPhotoPicker> createState() => _ReportPhotoPickerState();
}

class _ReportPhotoPickerState extends State<ReportPhotoPicker> {
  final _picker = ImagePicker();
  XFile? _file;
  Uint8List? _bytes;
  bool _isPicking = false;

  Future<void> _pickPhoto(ImageSource source) async {
    setState(() => _isPicking = true);
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 75,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;

      setState(() {
        _file = file;
        _bytes = bytes;
      });
      widget.onChanged(file);
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memilih foto: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  void _removePhoto() {
    setState(() {
      _file = null;
      _bytes = null;
    });
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_bytes != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              _bytes!,
              width: double.infinity,
              height: widget.previewHeight,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => SizedBox(
                height: widget.previewHeight,
                child: Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: colors.onSurfaceVariant,
                    size: 40,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    _isPicking ? null : () => _pickPhoto(ImageSource.gallery),
                icon: _isPicking
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.photo_library_outlined),
                label: Text(
                  _isPicking ? 'Memuat foto...' : widget.buttonLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed:
                  _isPicking ? null : () => _pickPhoto(ImageSource.camera),
              tooltip: 'Ambil foto dengan kamera',
              icon: const Icon(Icons.photo_camera_outlined),
            ),
            if (_file != null) ...[
              IconButton(
                onPressed: _removePhoto,
                tooltip: 'Hapus foto',
                icon: const Icon(Icons.delete_outline),
                color: colors.error,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class CompletionPhotoSelection {
  const CompletionPhotoSelection({this.photo});

  final XFile? photo;
}

Future<CompletionPhotoSelection?> showCompletionPhotoDialog(
  BuildContext context,
) {
  return showModalBottomSheet<CompletionPhotoSelection>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _CompletionPhotoDialog(),
  );
}

class _CompletionPhotoDialog extends StatefulWidget {
  const _CompletionPhotoDialog();

  @override
  State<_CompletionPhotoDialog> createState() => _CompletionPhotoDialogState();
}

class _CompletionPhotoDialogState extends State<_CompletionPhotoDialog> {
  XFile? _photo;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, bottomInset + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Selesaikan Laporan',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Tutup',
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Text('Tambahkan foto sebagai bukti penyelesaian.'),
              const SizedBox(height: 16),
              ReportPhotoPicker(
                buttonLabel: 'Upload Foto Bukti Selesai',
                previewHeight: 150,
                onChanged: (photo) => setState(() => _photo = photo),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(
                        context,
                        CompletionPhotoSelection(photo: _photo),
                      ),
                      child: const Text('Tandai Selesai'),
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
