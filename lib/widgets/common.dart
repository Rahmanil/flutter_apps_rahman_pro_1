import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../state/app_scope.dart';
import '../theme/app_theme.dart';

enum TactileStyle { gold, cream, green, red, dark }

/// Duolingo-style 3D button: a raised face over a darker base that sinks
/// when pressed.
class TactileButton extends StatefulWidget {
  const TactileButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = TactileStyle.gold,
    this.expand = true,
    this.height = 54,
    this.fontSize = 18,
    this.radius = 18,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final TactileStyle style;
  final bool expand;
  final double height;
  final double fontSize;
  final double radius;

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  bool _down = false;

  ({Gradient face, Color base, Color text}) get _colors => switch (widget.style) {
    TactileStyle.gold => (
      face: const LinearGradient(
        colors: [Color(0xFFFBEFD3), Color(0xFFE9C987)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      base: AppColors.goldDeep,
      text: AppColors.ink,
    ),
    TactileStyle.cream => (
      face: const LinearGradient(colors: [AppColors.creamLight, AppColors.cream]),
      base: AppColors.line,
      text: AppColors.ink,
    ),
    TactileStyle.green => (
      face: const LinearGradient(colors: [Color(0xFF3BA374), Color(0xFF2F8A62)]),
      base: const Color(0xFF1F6646),
      text: Colors.white,
    ),
    TactileStyle.red => (
      face: const LinearGradient(colors: [Color(0xFFE05A4F), AppColors.wrong]),
      base: const Color(0xFF8E2C25),
      text: Colors.white,
    ),
    TactileStyle.dark => (
      face: const LinearGradient(colors: [AppColors.cocoaLight, AppColors.cocoa]),
      base: const Color(0xFF2E190A),
      text: AppColors.goldLight,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final c = _colors;
    final enabled = widget.onPressed != null;
    const depth = 5.0;
    final offset = _down ? depth - 1 : 0.0;
    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, color: c.text, size: widget.fontSize + 4),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: c.text,
              fontSize: widget.fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: GestureDetector(
          onTapDown: enabled ? (_) => setState(() => _down = true) : null,
          onTapCancel: enabled ? () => setState(() => _down = false) : null,
          onTapUp: enabled
              ? (_) {
                  setState(() => _down = false);
                  HapticFeedback.lightImpact();
                  widget.onPressed!();
                }
              : null,
          child: SizedBox(
            height: widget.height + depth,
            child: Stack(
              children: [
                Positioned.fill(
                  top: depth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.base,
                      borderRadius: BorderRadius.circular(widget.radius),
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 70),
                  left: 0,
                  right: 0,
                  top: offset,
                  height: widget.height,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      gradient: c.face,
                      borderRadius: BorderRadius.circular(widget.radius),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.55),
                        width: 1.2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: content,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Parchment card with a soft gold border and shadow.
class CreamCard extends StatelessWidget {
  const CreamCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.creamLight,
    this.borderColor = AppColors.line,
    this.radius = 22,
    this.onTap,
    this.glow = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double radius;
  final VoidCallback? onTap;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: glow ? 1.6 : 1),
        boxShadow: [
          BoxShadow(
            color: (glow ? AppColors.gold : AppColors.cocoa).withValues(
              alpha: glow ? 0.35 : 0.08,
            ),
            blurRadius: glow ? 18 : 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Translucent taupe "glass" panel used for headers on cream screens.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 26,
    this.opacity = 0.82,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.glass.withValues(alpha: opacity),
            const Color(0xFFA48E78).withValues(alpha: opacity),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: AppColors.cocoa.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Cream screen background with faint arch and lattice line-art, as in the
/// drafts.
class PatternBackground extends StatelessWidget {
  const PatternBackground({super.key, required this.child, this.dark = false});

  final Widget child;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: dark
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF6B4528), AppColors.cocoa],
              )
            : const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFF7EEDD), AppColors.cream],
              ),
      ),
      child: CustomPaint(
        painter: _ArchPainter(
          (dark ? AppColors.gold : AppColors.goldDeep).withValues(
            alpha: dark ? 0.16 : 0.18,
          ),
        ),
        child: child,
      ),
    );
  }
}

class _ArchPainter extends CustomPainter {
  _ArchPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final w = size.width;
    // Twin pillars with an arch at the top centre.
    final cx = w / 2;
    for (final dx in [-w * 0.26, w * 0.26]) {
      canvas.drawLine(Offset(cx + dx, 0), Offset(cx + dx, 180), p);
      canvas.drawLine(Offset(cx + dx + 8, 0), Offset(cx + dx + 8, 180), p);
    }
    for (final r in [w * 0.17, w * 0.14]) {
      final path = Path()
        ..moveTo(cx - r, 150)
        ..lineTo(cx - r, 95)
        ..quadraticBezierTo(cx - r, 40, cx, 18)
        ..quadraticBezierTo(cx + r, 40, cx + r, 95)
        ..lineTo(cx + r, 150);
      canvas.drawPath(path, p);
    }
    // Rosettes at the edges.
    _rosette(canvas, Offset(w + 10, size.height * 0.22), 70, p);
    _rosette(canvas, Offset(-20, size.height * 0.72), 80, p);
  }

  void _rosette(Canvas c, Offset o, double r, Paint p) {
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3;
      c.drawCircle(o + Offset(math.cos(a), math.sin(a)) * r / 2, r / 2, p);
    }
    c.drawCircle(o, r, p);
  }

  @override
  bool shouldRepaint(_ArchPainter old) => old.color != color;
}

/// Rounded gold progress bar.
class GoldProgressBar extends StatelessWidget {
  const GoldProgressBar({
    super.key,
    required this.value,
    this.height = 14,
    this.track = const Color(0x33000000),
    this.label,
    this.color,
  });

  final double value;
  final double height;
  final Color track;
  final String? label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => Container(
        height: height,
        decoration: BoxDecoration(
          color: track,
          borderRadius: BorderRadius.circular(height),
        ),
        child: Stack(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(end: value.clamp(0, 1)),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => Container(
                width: math.max(v * c.maxWidth, v > 0 ? height : 0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(height),
                  gradient: color != null
                      ? LinearGradient(colors: [color!, color!])
                      : const LinearGradient(
                          colors: [Color(0xFFE2B865), Color(0xFFF7DE9C)],
                        ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: 0.5),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ),
            if (label != null)
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      label!,
                      style: TextStyle(
                        fontSize: height * 0.55,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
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

/// Small rounded counter such as XP, streak or hearts.
class StatPill extends StatelessWidget {
  const StatPill({
    super.key,
    required this.icon,
    required this.value,
    required this.color,
    this.tooltip,
    this.onTap,
  });

  final IconData icon;
  final String value;
  final Color color;
  final String? tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = Material(
      color: AppColors.creamLight,
      shape: StadiumBorder(side: BorderSide(color: color.withValues(alpha: 0.35))),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? pill : Tooltip(message: tooltip!, child: pill);
  }
}

/// XP / streak / hearts row shown on top of the Play screen.
class TopStatsBar extends StatelessWidget {
  const TopStatsBar({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        StatPill(
          icon: Icons.local_fire_department_rounded,
          value: '${s.streak}',
          color: AppColors.flame,
          tooltip: '${s.streak}-day streak',
        ),
        StatPill(
          icon: Icons.bolt_rounded,
          value: '${s.xp}',
          color: AppColors.goldDeep,
          tooltip: 'Total XP',
        ),
        StatPill(
          icon: Icons.favorite_rounded,
          value: '${s.hearts}',
          color: AppColors.heart,
          tooltip: s.nextHeartIn == null
              ? 'Hearts full'
              : 'Next heart in ${s.nextHeartIn!.inMinutes + 1} min',
        ),
      ],
    );
  }
}

/// Round character avatar with an optional gold progress ring.
class CharacterAvatar extends StatelessWidget {
  const CharacterAvatar({
    super.key,
    required this.asset,
    this.size = 64,
    this.ring,
  });

  final String asset;
  final double size;
  final double? ring;

  @override
  Widget build(BuildContext context) {
    final inner = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.goldLight, width: size * 0.05),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.45),
            blurRadius: size * 0.2,
          ),
        ],
      ),
      child: ClipOval(
        child: Transform.scale(
          scale: 1.12,
          child: Image.asset(asset, fit: BoxFit.cover),
        ),
      ),
    );
    if (ring == null) return inner;
    return SizedBox(
      width: size * 1.22,
      height: size * 1.22,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: ring!.clamp(0.02, 1),
              strokeWidth: size * 0.06,
              backgroundColor: AppColors.line.withValues(alpha: 0.6),
              color: AppColors.gold,
              strokeCap: StrokeCap.round,
            ),
          ),
          inner,
        ],
      ),
    );
  }
}

/// A pressed-scale wrapper for tappable tiles.
class Bouncy extends StatefulWidget {
  const Bouncy({super.key, required this.child, required this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  State<Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<Bouncy> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap?.call();
      },
      child: AnimatedScale(
        scale: _down ? 0.94 : 1,
        duration: const Duration(milliseconds: 110),
        child: widget.child,
      ),
    );
  }
}

/// Section label with a decorative rule.
class OrnamentLabel extends StatelessWidget {
  const OrnamentLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: AppColors.line)),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.parchment,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.inkSoft,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
        Expanded(child: Container(height: 1, color: AppColors.line)),
      ],
    );
  }
}

String formatDuration(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
