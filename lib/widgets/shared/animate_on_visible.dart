import 'package:material_ui/material_ui.dart';

class AnimateOnVisible extends StatefulWidget {
  const AnimateOnVisible({
    required this.builder,
    this.visibleFraction = .16,
    super.key,
  });

  final Widget Function(BuildContext context, bool hasBeenVisible) builder;
  final double visibleFraction;

  @override
  State<AnimateOnVisible> createState() => _AnimateOnVisibleState();
}

class _AnimateOnVisibleState extends State<AnimateOnVisible> {
  final GlobalKey _childKey = GlobalKey();
  ScrollPosition? _position;
  bool _hasBeenVisible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextPosition = Scrollable.maybeOf(context)?.position;
    if (_position == nextPosition) return;
    _position?.removeListener(_checkVisibility);
    _position = nextPosition;
    _position?.addListener(_checkVisibility);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  @override
  void dispose() {
    _position?.removeListener(_checkVisibility);
    super.dispose();
  }

  void _checkVisibility() {
    if (!mounted || _hasBeenVisible) return;
    final renderObject = _childKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return;

    final rect = renderObject.localToGlobal(Offset.zero) & renderObject.size;
    final viewport = Offset.zero & MediaQuery.sizeOf(context);
    final visibleHeight = rect.intersect(viewport).height;
    final isVisible = visibleHeight >= rect.height * widget.visibleFraction;

    if (isVisible) setState(() => _hasBeenVisible = true);
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(
        key: _childKey,
        child: widget.builder(context, _hasBeenVisible),
      );
}
