import 'package:flutter/material.dart';
import 'package:arise_application/core/theme/app_colors.dart';

/// The blue ARISE logo, softly flashing. Used wherever the app is loading.
class FlashingLogo extends StatefulWidget {
  const FlashingLogo({super.key, this.size = 72, this.color});

  final double size;
  /// null = the app's cyan for the current theme (lighter in dark mode)
  final Color? color;

  @override
  State<FlashingLogo> createState() => _FlashingLogoState();
}

class _FlashingLogoState extends State<FlashingLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? AppColors.accent(context);
    return Center(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.25, end: 1.0)
            .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          child: Image.asset(
            'assets/icons/icon_white.png',
            width: widget.size,
            height: widget.size,
            errorBuilder: (_, _, _) =>
                Icon(Icons.shield_outlined, size: widget.size, color: color),
          ),
        ),
      ),
    );
  }
}
