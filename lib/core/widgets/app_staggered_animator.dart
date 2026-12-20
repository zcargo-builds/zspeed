import 'dart:async';
import 'package:flutter/material.dart';

/// Entrance animation direction for [AppStaggeredItemAnimator].
enum SlideEntranceDirection {
  bottomToTop,
  startToEnd,
  topToBottom,
}

/// A premium, hardware-accelerated staggered entrance animator
/// for list items, cards, tiles, and navigation items.
///
/// Features:
/// - Staggered entrance timing (capped to keep deep lists instantaneous)
/// - Fade-in opacity
/// - Smooth translation (vertical or directional horizontal)
/// - Subtle tactile scale expansion (0.95 -> 1.0)
/// - Smooth Apple-style deceleration curve (`Cubic(0.2, 0.9, 0.25, 1.0)`)
/// - Scroll keep-alive via [AutomaticKeepAliveClientMixin]
/// - Native accessibility respect for `disableAnimations`
class AppStaggeredItemAnimator extends StatefulWidget {
  final int index;
  final Widget child;
  final Duration staggerDelay;
  final Duration animationDuration;
  final int maxStaggerCount;
  final double slideOffset;
  final double initialScale;
  final SlideEntranceDirection direction;
  final Curve curve;

  const AppStaggeredItemAnimator({
    super.key,
    required this.index,
    required this.child,
    this.staggerDelay = const Duration(milliseconds: 45),
    this.animationDuration = const Duration(milliseconds: 440),
    this.maxStaggerCount = 10,
    this.slideOffset = 20.0,
    this.initialScale = 0.95,
    this.direction = SlideEntranceDirection.bottomToTop,
    this.curve = const Cubic(0.2, 0.9, 0.25, 1.0),
  });

  @override
  State<AppStaggeredItemAnimator> createState() =>
      _AppStaggeredItemAnimatorState();
}

class _AppStaggeredItemAnimatorState extends State<AppStaggeredItemAnimator>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;
  Timer? _staggerTimer;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    );

    final effectiveIndex = widget.index.clamp(0, widget.maxStaggerCount);
    final delay = widget.staggerDelay * effectiveIndex;

    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      _staggerTimer = Timer(delay, () {
        if (mounted) {
          _controller.forward();
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _staggerTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final isRtl = Directionality.maybeOf(context) == TextDirection.rtl;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final progress = _animation.value;
        final currentScale =
            widget.initialScale + ((1.0 - widget.initialScale) * progress);
        final remainingOffset = widget.slideOffset * (1.0 - progress);

        Offset translation;
        switch (widget.direction) {
          case SlideEntranceDirection.bottomToTop:
            translation = Offset(0, remainingOffset);
            break;
          case SlideEntranceDirection.topToBottom:
            translation = Offset(0, -remainingOffset);
            break;
          case SlideEntranceDirection.startToEnd:
            translation = Offset(
              isRtl ? remainingOffset : -remainingOffset,
              0,
            );
            break;
        }

        return Opacity(
          opacity: progress.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: translation,
            child: Transform.scale(
              scale: currentScale,
              alignment: Alignment.center,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}
