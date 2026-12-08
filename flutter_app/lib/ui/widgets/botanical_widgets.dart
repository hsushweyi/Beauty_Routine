import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';

/// Hero banner card from Figma 1: organic wavy sage panel on the left over
/// a warm skincare flat-lay photograph on the right.
class BotanicalHeroBanner extends StatelessWidget {
  const BotanicalHeroBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sageFill = isDark ? AppColors.darkSageCard : const Color(0xFFD9E3C3);
    final headlineColor =
        isDark ? AppColors.darkPrimary : const Color(0xFF5D7238);
    final bodyColor =
        isDark ? AppColors.darkTextPrimary : const Color(0xFF151A11);
    final borderColor =
        isDark ? AppColors.darkOutline : const Color(0xFFA9BA8E);

    return Container(
      constraints: const BoxConstraints(minHeight: 196),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Stack(
          children: [
            // Right-side flatlay photo
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.72,
                  heightFactor: 1.0,
                  child: Image.asset(
                    'assets/images/skincare_banner.jpg',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    errorBuilder: (_, __, ___) => Container(color: sageFill),
                  ),
                ),
              ),
            ),
            if (isDark)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.22),
                ),
              ),
            // Organic wavy sage overlay on the left
            ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: double.infinity,
                minHeight: 196,
              ),
              child: CustomPaint(
                painter: _WavyHeroOverlayPainter(color: sageFill),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Lets',
                        style: TextStyle(
                          fontFamily: 'serif',
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: headlineColor,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'GLOW and GO !',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                          color: headlineColor,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FractionallySizedBox(
                        widthFactor: 0.56,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Healthy skin needs consistency.',
                              style: TextStyle(
                                fontFamily: 'serif',
                                fontSize: 12.5,
                                color: bodyColor,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Simple steps. Real results.',
                              style: TextStyle(
                                fontFamily: 'serif',
                                fontSize: 12.5,
                                color: bodyColor,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WavyHeroOverlayPainter extends CustomPainter {
  final Color color;

  const _WavyHeroOverlayPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.41, 0)
      ..cubicTo(
        w * 0.44,
        h * 0.14,
        w * 0.48,
        h * 0.24,
        w * 0.54,
        h * 0.30,
      )
      ..cubicTo(
        w * 0.60,
        h * 0.36,
        w * 0.55,
        h * 0.45,
        w * 0.52,
        h * 0.50,
      )
      ..cubicTo(
        w * 0.48,
        h * 0.56,
        w * 0.57,
        h * 0.66,
        w * 0.54,
        h * 0.74,
      )
      ..cubicTo(
        w * 0.51,
        h * 0.80,
        w * 0.41,
        h * 0.78,
        w * 0.39,
        h * 0.87,
      )
      ..cubicTo(
        w * 0.37,
        h * 0.93,
        w * 0.34,
        h * 0.98,
        w * 0.30,
        h,
      )
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WavyHeroOverlayPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Custom calendar + flame icon matching the Streak card in Figma 1.
class CalendarStreakIcon extends StatelessWidget {
  final Color color;
  final double size;

  const CalendarStreakIcon({
    super.key,
    required this.color,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CalendarStreakPainter(color),
    );
  }
}

class _CalendarStreakPainter extends CustomPainter {
  final Color color;

  _CalendarStreakPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Calendar body
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.14, s * 0.22, s * 0.72, s * 0.66),
      Radius.circular(s * 0.10),
    );
    canvas.drawRRect(rect, stroke);

    // Top divider
    canvas.drawLine(
      Offset(s * 0.14, s * 0.40),
      Offset(s * 0.86, s * 0.40),
      stroke,
    );

    // Binding rings
    canvas.drawLine(
      Offset(s * 0.33, s * 0.12),
      Offset(s * 0.33, s * 0.25),
      stroke,
    );
    canvas.drawLine(
      Offset(s * 0.67, s * 0.12),
      Offset(s * 0.67, s * 0.25),
      stroke,
    );

    // Flame/droplet inside calendar
    final flame = Path()
      ..moveTo(s * 0.50, s * 0.49)
      ..cubicTo(s * 0.62, s * 0.60, s * 0.62, s * 0.77, s * 0.50, s * 0.79)
      ..cubicTo(s * 0.38, s * 0.77, s * 0.38, s * 0.60, s * 0.50, s * 0.49)
      ..close();
    canvas.drawPath(flame, stroke);
  }

  @override
  bool shouldRepaint(covariant _CalendarStreakPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Custom cleanser tube icon matching the Products tab in Figma bottom bar.
class SkincareTubeIcon extends StatelessWidget {
  final Color color;
  final double size;

  const SkincareTubeIcon({
    super.key,
    required this.color,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SkincareTubePainter(color),
    );
  }
}

class _SkincareTubePainter extends CustomPainter {
  final Color color;

  _SkincareTubePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Tapered tube body
    final body = Path()
      ..moveTo(s * 0.28, s * 0.14)
      ..lineTo(s * 0.72, s * 0.14)
      ..lineTo(s * 0.63, s * 0.74)
      ..lineTo(s * 0.37, s * 0.74)
      ..close();
    canvas.drawPath(body, stroke);

    // Cap
    final cap = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.38, s * 0.74, s * 0.24, s * 0.14),
      Radius.circular(s * 0.04),
    );
    canvas.drawRRect(cap, stroke);

    // Small wave inside tube
    final wave = Path()
      ..moveTo(s * 0.41, s * 0.42)
      ..quadraticBezierTo(s * 0.46, s * 0.36, s * 0.50, s * 0.42)
      ..quadraticBezierTo(s * 0.54, s * 0.48, s * 0.59, s * 0.42);
    canvas.drawPath(wave, stroke);
  }

  @override
  bool shouldRepaint(covariant _SkincareTubePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Custom calendar-with-check icon matching the Progress tab in Figma bottom bar.
class CalendarCheckIcon extends StatelessWidget {
  final Color color;
  final double size;

  const CalendarCheckIcon({
    super.key,
    required this.color,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CalendarCheckPainter(color),
    );
  }
}

class _CalendarCheckPainter extends CustomPainter {
  final Color color;

  _CalendarCheckPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Calendar frame (leaving bottom-right open for check)
    final path = Path()
      ..moveTo(s * 0.52, s * 0.84)
      ..lineTo(s * 0.22, s * 0.84)
      ..quadraticBezierTo(s * 0.15, s * 0.84, s * 0.15, s * 0.76)
      ..lineTo(s * 0.15, s * 0.30)
      ..quadraticBezierTo(s * 0.15, s * 0.22, s * 0.22, s * 0.22)
      ..lineTo(s * 0.78, s * 0.22)
      ..quadraticBezierTo(s * 0.85, s * 0.22, s * 0.85, s * 0.30)
      ..lineTo(s * 0.85, s * 0.56);
    canvas.drawPath(path, stroke);

    // Header line & rings
    canvas.drawLine(
        Offset(s * 0.15, s * 0.40), Offset(s * 0.85, s * 0.40), stroke);
    canvas.drawLine(
        Offset(s * 0.34, s * 0.13), Offset(s * 0.34, s * 0.25), stroke);
    canvas.drawLine(
        Offset(s * 0.66, s * 0.13), Offset(s * 0.66, s * 0.25), stroke);

    // Checkmark at bottom-right
    final check = Path()
      ..moveTo(s * 0.58, s * 0.74)
      ..lineTo(s * 0.68, s * 0.85)
      ..lineTo(s * 0.88, s * 0.64);
    canvas.drawPath(check, stroke);
  }

  @override
  bool shouldRepaint(covariant _CalendarCheckPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Custom Bottom Navigation Bar matching Figma 1, 3, 4, 6, 7, 9:
/// Rounded top corners, thin olive border, and soft sage pill around active item.
class BotanicalBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const BotanicalBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkNavBar : AppColors.lightNavBar;
    final borderColor =
        isDark ? AppColors.darkNavBorder : AppColors.lightNavBorder;
    final pillColor = isDark ? AppColors.darkNavPill : AppColors.lightNavPill;
    final activeColor =
        isDark ? AppColors.darkPrimary : AppColors.lightSecondary;
    final inactiveColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightSecondary;
    final activeLabelColor =
        isDark ? AppColors.darkTextPrimary : const Color(0xFF7B8E55);

    const labels = ['Home', 'Progress', 'Products', 'Settings'];

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(
          top: BorderSide(color: borderColor, width: 1.1),
          left: BorderSide(color: borderColor, width: 0.6),
          right: BorderSide(color: borderColor, width: 0.6),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(4, (index) {
              final isSelected = selectedIndex == index;
              final iconColor = isSelected ? activeColor : inactiveColor;
              final textColor = isSelected ? activeLabelColor : inactiveColor;

              Widget icon;
              switch (index) {
                case 0:
                  icon = Icon(
                    Icons.home_outlined,
                    size: 25,
                    color: iconColor,
                  );
                case 1:
                  icon = CalendarCheckIcon(color: iconColor, size: 23);
                case 2:
                  icon = SkincareTubeIcon(color: iconColor, size: 23);
                default:
                  icon = Icon(
                    Icons.settings_outlined,
                    size: 24,
                    color: iconColor,
                  );
              }

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    onTap: () => onTap(index),
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? pillColor : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          icon,
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              labels[index],
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: textColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Square rounded step number badge `[1]`, `[2]` from Figma 4.
class BotanicalStepBadge extends StatelessWidget {
  final int number;

  const BotanicalStepBadge({super.key, required this.number});

  @override
  Widget build(BuildContext context) {
    final borderColor = AppColors.outlineOlive(context);
    final textColor = AppColors.textSecondary(context);

    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 1.4),
      ),
      child: Text(
        '$number',
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
