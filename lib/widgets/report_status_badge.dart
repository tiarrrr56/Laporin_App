import 'package:material_ui/material_ui.dart';

class ReportStatusBadge extends StatelessWidget {
  const ReportStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, foreground, background) = switch (status) {
      'diproses' => (
          'Diproses',
          Colors.blue.shade800,
          Colors.blue.shade50,
        ),
      'selesai' => (
          'Selesai',
          Colors.green.shade800,
          Colors.green.shade50,
        ),
      _ => (
          'Menunggu',
          Colors.deepOrange.shade800,
          Colors.deepOrange.shade50,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
