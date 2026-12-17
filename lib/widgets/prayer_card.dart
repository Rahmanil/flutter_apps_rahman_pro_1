import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/prayer_times.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// "Waktu Solat & Arah Qiblat" card on the Home page: today's five prayer
/// times for the chosen city, the next prayer highlighted, and a compass
/// dial pointing to the qibla.
class PrayerCard extends StatefulWidget {
  const PrayerCard({super.key});

  @override
  State<PrayerCard> createState() => _PrayerCardState();
}

class _PrayerCardState extends State<PrayerCard> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Keeps the "next prayer" countdown current.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  static String _hm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  void _pickCity() {
    final s = AppScope.read(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.creamLight,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text('Choose your city', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            ),
            for (final c in prayerCities)
              ListTile(
                leading: Icon(
                  c.name == s.prayerCity ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  color: AppColors.goldDeep,
                ),
                title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                trailing: Text('${qiblaBearing(c).round()}°', style: const TextStyle(color: AppColors.inkSoft)),
                onTap: () {
                  s.setPrayerCity(c.name);
                  Navigator.of(sheet).pop();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final city = prayerCityNamed(s.prayerCity);
    final now = s.now;
    final times = prayerTimesFor(city, now);
    final (next, at) = nextPrayer(city, now);
    final left = at.difference(now);
    final bearing = qiblaBearing(city);

    return CreamCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.mosque_rounded, color: AppColors.goldDeep, size: 22),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Waktu Solat & Arah Qiblat',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              InkWell(
                key: const ValueKey('prayer-city'),
                borderRadius: BorderRadius.circular(12),
                onTap: _pickCity,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.parchment,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.place_rounded, size: 14, color: AppColors.goldDeep),
                      const SizedBox(width: 2),
                      Text(city.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      const Icon(Icons.arrow_drop_down_rounded, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  children: [
                    for (final p in Prayer.values)
                      Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: p == next ? AppColors.cocoaLight : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                p.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: p == next ? AppColors.goldLight : AppColors.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _hm(times[p]!),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [FontFeature.tabularFigures()],
                                color: p == next ? AppColors.goldLight : AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      '${next.label} in ${left.inHours > 0 ? '${left.inHours}h ' : ''}${left.inMinutes % 60}m',
                      style: const TextStyle(color: AppColors.inkSoft, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Column(
                children: [
                  SizedBox(
                    width: 104,
                    height: 104,
                    child: CustomPaint(painter: _CompassPainter(bearing)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${bearing.round()}° ${compassPoint(bearing)}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const Text('Makkah', style: TextStyle(color: AppColors.inkSoft, fontSize: 12.5)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Estimated times (JAKIM method). Check e-Solat for official times.',
            style: TextStyle(color: AppColors.inkSoft, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// A compass rose with a gold needle at [bearing] degrees from north.
class _CompassPainter extends CustomPainter {
  _CompassPainter(this.bearing);
  final double bearing;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFCF4E4), Color(0xFFEBD8B6)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r - 1.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = AppColors.gold,
    );
    final tick = Paint()
      ..color = AppColors.inkSoft.withValues(alpha: 0.5)
      ..strokeWidth = 1.2;
    for (var i = 0; i < 36; i++) {
      final a = i * 10 * math.pi / 180;
      final len = i % 9 == 0 ? 8.0 : 4.0;
      final dir = Offset(math.sin(a), -math.cos(a));
      canvas.drawLine(c + dir * (r - 4), c + dir * (r - 4 - len), tick);
    }
    const labels = {'N': 0.0, 'E': 90.0, 'S': 180.0, 'W': 270.0};
    labels.forEach((t, deg) {
      final a = deg * math.pi / 180;
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: t == 'N' ? AppColors.wrong : AppColors.ink,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = c + Offset(math.sin(a), -math.cos(a)) * (r - 19);
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    });

    // Needle toward the qibla.
    final a = bearing * math.pi / 180;
    final dir = Offset(math.sin(a), -math.cos(a));
    final side = Offset(-dir.dy, dir.dx);
    final tip = c + dir * (r - 10);
    final tail = c - dir * (r * 0.35);
    final needle = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo((c + side * 6).dx, (c + side * 6).dy)
      ..lineTo(tail.dx, tail.dy)
      ..lineTo((c - side * 6).dx, (c - side * 6).dy)
      ..close();
    canvas.drawPath(needle, Paint()..color = AppColors.goldDeep);
    canvas.drawCircle(c, 5, Paint()..color = AppColors.cocoa);
    // A small Kaaba marker at the needle tip.
    final k = Rect.fromCenter(center: tip - dir * 2, width: 9, height: 9);
    canvas.drawRect(k, Paint()..color = AppColors.cocoa);
    canvas.drawLine(k.topLeft + const Offset(0, 3), k.topRight + const Offset(0, 3),
        Paint()..color = AppColors.gold..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(_CompassPainter old) => old.bearing != bearing;
}
