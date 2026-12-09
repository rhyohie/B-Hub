import 'package:flutter/material.dart';

/// Shows one child at a time like an IndexedStack, but plays a short fade and
/// slide when the index changes. Every child stays alive, so typed text and
/// scroll positions are kept. Moving to a lower index slides in from the left
/// (the same direction as a back gesture); moving to a higher index slides in
/// from the right.
class TabTransitionStack extends StatefulWidget {
  const TabTransitionStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<TabTransitionStack> createState() => _TabTransitionStackState();
}

class _TabTransitionStackState extends State<TabTransitionStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  double _direction = 1;

  @override
  void didUpdateWidget(TabTransitionStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _direction = widget.index > oldWidget.index ? 1 : -1;
      // Skip the motion for people who turned animations off on their device.
      if (MediaQuery.of(context).disableAnimations) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slide = Tween<Offset>(
      begin: Offset(0.06 * _direction, 0),
      end: Offset.zero,
    ).animate(_curve);

    // Every child is wrapped in the same widgets so its state is never lost.
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          Offstage(
            offstage: i != widget.index,
            child: TickerMode(
              enabled: i == widget.index,
              child: FadeTransition(
                opacity: _curve,
                child: SlideTransition(
                  position: slide,
                  child: widget.children[i],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
