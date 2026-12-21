import 'package:material_ui/material_ui.dart';

import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';

class SleepDetailTimeline extends StatelessWidget {
  const SleepDetailTimeline({
    super.key,
    required this.segments,
    required this.bedtime,
    required this.wakeTime,
  });

  final List<SleepStageSegment> segments;
  final DateTime? bedtime;
  final DateTime? wakeTime;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _SleepDetailTimelinePainter(
          segments: segments,
          bedtime: bedtime,
          wakeTime: wakeTime,
          lineColor: context.appLine,
          textColor: context.appMutedText,
        ),
        child: const SizedBox.expand(),
      );
}

class SleepTimeline extends StatelessWidget {
  const SleepTimeline({
    super.key,
    required this.play,
    required this.segments,
    required this.bedtime,
    required this.wakeTime,
  });

  final bool play;
  final List<SleepStageSegment> segments;
  final DateTime? bedtime;
  final DateTime? wakeTime;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: play ? 1 : 0),
        duration: const Duration(milliseconds: 1250),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) => CustomPaint(
          painter: _SleepTimelinePainter(
              progress: progress,
              textColor: context.appMutedText,
              lineColor: context.appLine,
              segments: segments,
              bedtime: bedtime,
              wakeTime: wakeTime),
          child: const SizedBox.expand(),
        ),
      );
}

class _SleepTimelinePainter extends CustomPainter {
  const _SleepTimelinePainter({
    required this.progress,
    required this.textColor,
    required this.lineColor,
    required this.segments,
    required this.bedtime,
    required this.wakeTime,
  });

  final double progress;
  final Color textColor;
  final Color lineColor;
  final List<SleepStageSegment> segments;
  final DateTime? bedtime;
  final DateTime? wakeTime;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 58.0;
    const top = 13.0;
    const rowHeight = 35.0;
    final width = size.width - left - 5;
    const labels = ['Awake', 'REM', 'Light', 'Deep'];
    final colors = [
      AppColors.red,
      AppColors.purple,
      AppColors.blue,
      AppColors.ink,
    ];
    final start = bedtime;
    final end = wakeTime;
    final totalMinutes = start == null || end == null
        ? 1.0
        : end.difference(start).inMinutes.clamp(1, 24 * 60).toDouble();

    for (var row = 0; row < labels.length; row++) {
      final y = top + row * rowHeight;
      final label = TextPainter(
        text: TextSpan(
            text: labels[row],
            style: TextStyle(color: textColor, fontSize: 10)),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(left - label.width - 10, y + 3));
      canvas.drawLine(
          Offset(left, y + 9),
          Offset(left + width, y + 9),
          Paint()
            ..color = lineColor
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round);
      for (final segment in segments.where((segment) =>
          _rowForStage(segment.stage) == row && start != null && end != null)) {
        if (start == null || end == null) continue;
        final segmentStart =
            segment.start.difference(start).inMinutes / totalMinutes;
        final segmentEnd =
            segment.end.difference(start).inMinutes / totalMinutes;
        final revealedEnd =
            (segmentStart + (segmentEnd - segmentStart) * progress)
                .clamp(segmentStart, segmentEnd)
                .toDouble();
        canvas.drawLine(
            Offset(left + width * segmentStart.clamp(0, 1).toDouble(), y + 9),
            Offset(left + width * revealedEnd, y + 9),
            Paint()
              ..color = colors[row]
              ..strokeWidth = 8
              ..strokeCap = StrokeCap.round);
      }
    }

    final startLabel = TextPainter(
      text: TextSpan(
          text: _timelineClock(bedtime),
          style: TextStyle(color: textColor, fontSize: 10)),
      textDirection: TextDirection.ltr,
    )..layout();
    startLabel.paint(canvas, Offset(left, size.height - 16));
    final endLabel = TextPainter(
      text: TextSpan(
          text: _timelineClock(wakeTime),
          style: TextStyle(color: textColor, fontSize: 10)),
      textDirection: TextDirection.ltr,
    )..layout();
    endLabel.paint(
        canvas, Offset(left + width - endLabel.width, size.height - 16));
  }

  @override
  bool shouldRepaint(covariant _SleepTimelinePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.textColor != textColor ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.segments != segments ||
      oldDelegate.bedtime != bedtime ||
      oldDelegate.wakeTime != wakeTime;
}

int _rowForStage(SleepStageKind stage) => switch (stage) {
      SleepStageKind.awake => 0,
      SleepStageKind.rem => 1,
      SleepStageKind.light => 2,
      SleepStageKind.deep => 3,
    };

String _timelineClock(DateTime? time) =>
    time == null ? '—' : sleepClockLabel(time);

class _SleepDetailTimelinePainter extends CustomPainter {
  const _SleepDetailTimelinePainter({
    required this.segments,
    required this.bedtime,
    required this.wakeTime,
    required this.lineColor,
    required this.textColor,
  });

  final List<SleepStageSegment> segments;
  final DateTime? bedtime;
  final DateTime? wakeTime;
  final Color lineColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final start = bedtime;
    final end = wakeTime;
    if (start == null || end == null || !end.isAfter(start)) return;
    final minutes = end.difference(start).inMinutes.toDouble();
    const timelineTop = 26.0;
    const timelineHeight = 52.0;
    final timeline = Rect.fromLTWH(0, timelineTop, size.width, timelineHeight);
    canvas.drawRRect(
      RRect.fromRectAndRadius(timeline, const Radius.circular(16)),
      Paint()..color = lineColor,
    );
    for (final segment in segments) {
      final startFraction =
          (segment.start.difference(start).inMinutes / minutes)
              .clamp(0.0, 1.0)
              .toDouble();
      final endFraction = (segment.end.difference(start).inMinutes / minutes)
          .clamp(0.0, 1.0)
          .toDouble();
      final rect = Rect.fromLTWH(
        size.width * startFraction,
        timelineTop,
        (size.width * (endFraction - startFraction)).clamp(3.0, size.width),
        timelineHeight,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(10)),
        Paint()..color = sleepStageColor(segment.stage),
      );
    }
    for (var index = 0; index < 5; index++) {
      final fraction = index / 4;
      final time = start.add(Duration(minutes: (minutes * fraction).round()));
      final label = TextPainter(
        text: TextSpan(
          text: sleepClockLabel(time),
          style: TextStyle(color: textColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (size.width * fraction - label.width / 2)
          .clamp(0.0, size.width - label.width)
          .toDouble();
      canvas.drawLine(
          Offset(size.width * fraction, timelineTop + timelineHeight),
          Offset(size.width * fraction, timelineTop + timelineHeight + 6),
          Paint()..color = lineColor);
      label.paint(canvas, Offset(x, timelineTop + timelineHeight + 12));
    }
  }

  @override
  bool shouldRepaint(covariant _SleepDetailTimelinePainter oldDelegate) =>
      oldDelegate.segments != segments ||
      oldDelegate.bedtime != bedtime ||
      oldDelegate.wakeTime != wakeTime ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.textColor != textColor;
}

Color sleepStageColor(SleepStageKind stage) => switch (stage) {
      SleepStageKind.awake => AppColors.red,
      SleepStageKind.rem => AppColors.purple,
      SleepStageKind.light => AppColors.blue,
      SleepStageKind.deep => AppColors.ink,
    };

String sleepClockLabel(DateTime? time) => time == null
    ? '—'
    : '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
