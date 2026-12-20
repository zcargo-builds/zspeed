import 'dart:async';
import 'package:flutter/material.dart';

/// A premium staggered entrance animator for menu items.
///
/// Animates items one by one with a cascade effect consisting of:
/// - Smooth opacity fade-in
/// - Subtle vertical slide-up (translation)
/// - Refined scale expansion (0.94 -> 1.0)
///
/// Uses an Apple-style deceleration curve (`Cubic(0.2, 0.9, 0.25, 1.0)`)
/// and caps the index delay to ensure deep scrolling remains instant and fluid.
class StaggeredMenuItemAnimator extends StatefulWidget {
  final int index;
  final Widget child;
  final Duration staggerDelay;
  final Duration animationDuration;
  final int maxStaggerCount;
  final double verticalOffset;
  final double initialScale;
  final Curve curve;

  const StaggeredMenuItemAnimator({
    super.key,
    required this.index,
    required this.child,
    this.staggerDelay = const Duration(milliseconds: 50),
    this.animationDuration = const Duration(milliseconds: 460),
    this.maxStaggerCount = 10,
    this.verticalOffset = 24.0,
    this.initialScale = 0.94,
    this.curve = const Cubic(0.2, 0.9, 0.25, 1.0),
  });

  @override
  State<StaggeredMenuItemAnimator> createState() =>
      _StaggeredMenuItemAnimatorState();
}

class _StaggeredMenuItemAnimatorState extends State<StaggeredMenuItemAnimator>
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

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final value = _animation.value;
        final currentScale =
            widget.initialScale + ((1.0 - widget.initialScale) * value);
        final currentSlide = widget.verticalOffset * (1.0 - value);

        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, currentSlide),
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

