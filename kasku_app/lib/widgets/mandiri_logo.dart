import 'package:material_ui/material_ui.dart';

class MandiriLogo extends StatelessWidget {
  const MandiriLogo({
    super.key,
    required this.width,
    required this.height,
    this.onDarkBackground = false,
  });

  final double width;
  final double height;
  final bool onDarkBackground;

  @override
  Widget build(BuildContext context) {
    final imageWidth = onDarkBackground ? width - 8 : width;
    final imageHeight = onDarkBackground ? height - 8 : height;
    final logo = Image.asset(
      'assets/images/logo_mandiri.png',
      width: imageWidth,
      height: imageHeight,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => Icon(
        Icons.account_balance_rounded,
        size: imageHeight * 0.65,
        color: Theme.of(context).colorScheme.primary,
      ),
    );

    if (!onDarkBackground) return logo;

    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: logo,
    );
  }
}
