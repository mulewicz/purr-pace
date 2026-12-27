import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../app/theme.dart';
import '../common.dart';

typedef RateSample = ({DateTime time, double value});

String _label(double value) =>
    value.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');

class NightRateCard extends StatelessWidget {
  const NightRateCard(
      {super.key,
      required this.start,
      required this.end,
      required this.samples,
      required this.breathing,
      this.emptyHint});
  final String? emptyHint;
  final DateTime? start, end;
  final List<RateSample> samples;
  final bool breathing;

  @override
  Widget build(BuildContext context) {
    final color = breathing
        ? (context.isDarkMode
            ? const Color(0xff48d5fa)
            : const Color(0xff0085aa))
        : (context.isDarkMode
            ? const Color(0xffff4973)
            : const Color(0xffdb2350));
    final title = breathing ? 'Respiratory Rate' : 'Heart Rate';
    final unit = breathing ? 'breaths' : 'beats';
    final from = start, to = end;
    final values = samples.map((s) => s.value);
    final range = samples.isEmpty
        ? null
        : (values.reduce(math.min), values.reduce(math.max));
    String clock(DateTime t) => TimeOfDay.fromDateTime(t).format(context);
    return SoftCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(breathing ? Icons.air_rounded : Icons.favorite_rounded,
            color: color, size: 20),
        const SizedBox(width: 6),
        Expanded(
            child: Text('$title: Sleep',
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w700, fontSize: 16))),
      ]),
      const SizedBox(height: 10),
      if (range == null || from == null || to == null || !to.isAfter(from))
        Text(
            emptyHint ??
                'No overnight ${title.toLowerCase()} readings. Check your data source and sleep records.',
            style: const TextStyle(fontSize: 13, color: AppColors.muted))
      else ...[
        Text(
            range.$1 == range.$2
                ? 'Recorded ${_label(range.$1)} $unit per minute during sleep.'
                : 'While you slept, your ${title.toLowerCase()} ranged from ${_label(range.$1)} to ${_label(range.$2)} $unit per minute.',
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w500, height: 1.35)),
        const SizedBox(height: 14),
        SizedBox(
            height: 192,
            width: double.infinity,
            child: CustomPaint(
                painter: _RangePainter(
                    samples,
                    from,
                    to,
                    range.$1,
                    range.$2,
                    color,
                    context.appCard,
                    Theme.of(context).textTheme.bodyMedium?.fontFamily))),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final date in [from, to])
            Flexible(
                child: Text(clock(date),
                    style:
                        const TextStyle(fontSize: 12, color: AppColors.muted))),
        ]),
      ],
    ]));
  }
}

class _RangePainter extends CustomPainter {
  const _RangePainter(this.samples, this.start, this.end, this.low, this.high,
      this.color, this.background, this.family);
  final String? family;
  final List<RateSample> samples;
  final DateTime start, end;
  final double low, high;
  final Color color, background;

  @override
  void paint(Canvas canvas, Size size) {
    final count = (size.width / 16).round().clamp(1, 20);
    final bins = List.generate(count, (_) => <double>[]);
    for (final s in samples) {
      final index = s.time.difference(start).inMicroseconds *
          count ~/
          end.difference(start).inMicroseconds;
      if (index >= 0 && index < count) bins[index].add(s.value);
    }
    final step = size.width / count;
    final paint = Paint()
      ..color = color
      ..strokeWidth = math.min(10, step * .6)
      ..strokeCap = StrokeCap.round;
    final ticks = Paint()
      ..color = AppColors.muted.withValues(alpha: .5)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    double y(double value) =>
        high == low ? 90 : 48 + (high - value) / (high - low) * 83;
    void mark(double x, double value, bool top) {
      final point = Offset(x, y(value));
      canvas.drawCircle(point, 4.8, paint);
      canvas.drawCircle(point, 2.7, Paint()..color = background);
      final label = TextPainter(
          text: TextSpan(
              style: TextStyle(
                  color: color,
                  fontFamily: family,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1.15),
              children: [
                TextSpan(text: top ? 'MAX\n' : 'MIN\n'),
                TextSpan(
                    text: _label(value), style: const TextStyle(fontSize: 18)),
              ]),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center)
        ..layout(maxWidth: size.width);
      label.paint(
          canvas,
          Offset(
              (x - label.width / 2)
                  .clamp(0.0, math.max(0.0, size.width - label.width)),
              point.dy + (top ? -label.height - 9 : 9)));
      label.dispose();
    }

    double? minX, maxX;
    for (var i = 0; i < count; i++) {
      final x = (i + .5) * step;
      canvas.drawLine(Offset(x, i == 0 || i == count - 1 ? 181 : 185),
          Offset(x, 186), ticks);
      if (bins[i].isEmpty) continue;
      final a = bins[i].reduce(math.min), b = bins[i].reduce(math.max);
      if (a == low) minX ??= x;
      if (b == high) maxX ??= x;
      if (a == b) {
        canvas.drawCircle(Offset(x, y(a)), paint.strokeWidth / 2, paint);
      } else {
        canvas.drawLine(Offset(x, y(a)), Offset(x, y(b)), paint);
      }
    }
    if (maxX != null) mark(maxX, high, true);
    if (minX != null) mark(minX, low, false);
  }

  @override
  bool shouldRepaint(_RangePainter oldDelegate) =>
      oldDelegate.samples != samples ||
      oldDelegate.start != start ||
      oldDelegate.end != end ||
      oldDelegate.color != color ||
      oldDelegate.background != background ||
      oldDelegate.family != family;
}
