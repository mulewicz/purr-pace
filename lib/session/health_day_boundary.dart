import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../providers/health/health_provider.dart';

/// Owns the midnight timer and lifecycle observation, outside the data provider.
class HealthDayBoundary extends StatefulWidget {
  const HealthDayBoundary({required this.child, super.key});
  final Widget child;
  @override
  State<HealthDayBoundary> createState() => _HealthDayBoundaryState();
}

class _HealthDayBoundaryState extends State<HealthDayBoundary>
    with WidgetsBindingObserver {
  HealthProvider? _health;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final health = Provider.of<HealthProvider>(context);
    if (identical(health, _health)) return;
    _health = health;
    _schedule();
  }

  void _schedule() {
    _midnight?.cancel();
    if (!mounted) return;
    final interval = _health!.timeUntilNextDay;
    _midnight = Timer(
        interval.isNegative || interval == Duration.zero
            ? const Duration(seconds: 1)
            : interval, () {
      if (!mounted) return;
      _refresh();
      _schedule();
    });
  }

  void _refresh() {
    final health = _health!;
    health.refreshDay();
    // This only refreshes an already connected source, never requests consent.
    unawaited(health.refreshAppleHealth());
    unawaited(health.refreshHealthySync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _midnight?.cancel();
    if (state == AppLifecycleState.resumed) {
      _refresh();
      _schedule();
    }
  }

  @override
  void dispose() {
    _midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
