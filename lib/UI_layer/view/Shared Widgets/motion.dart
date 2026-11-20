import 'package:flutter/material.dart';

/// The app's motion: short, calm animations that help the eye follow what
/// changed, and none at all when the phone's "Remove animations" setting
/// is on (accessibility).
abstract final class Motion {
  /// Small changes: a status text, a card swap.
  static const Duration short = Duration(milliseconds: 220);

  /// Something arriving: a chat bubble, a card, a tab.
  static const Duration medium = Duration(milliseconds: 320);

  /// Numbers and charts filling in.
  static const Duration long = Duration(milliseconds: 700);

  static const Curve curve = Curves.easeOutCubic;

  /// [duration], or no time when animations are switched off.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false
      ? Duration.zero
      : duration;
}

/// Fades and slides [child] up a little when it first appears (a new chat
/// message, a new card). With [animate] false it simply shows, e.g. for
/// older items when a list is scrolled back into view.
class Appear extends StatefulWidget {
  const Appear({super.key, required this.child, this.animate = true});

  final Widget child;
  final bool animate;

  @override
  State<Appear> createState() => _AppearState();
}

class _AppearState extends State<Appear> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.medium,
    value: widget.animate ? 0 : 1,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Motion.curve,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.value < 1 && !_controller.isAnimating) {
      final duration = Motion.of(context, Motion.medium);
      if (duration == Duration.zero) {
        _controller.value = 1;
      } else {
        _controller
          ..duration = duration
          ..forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _curve,
    child: SlideTransition(
      position: Tween(
        begin: const Offset(0, 0.08),
        end: Offset.zero,
      ).animate(_curve),
      child: widget.child,
    ),
  );
}

/// Like an [IndexedStack] (every tab keeps its place and state), but the
/// tab that comes into view fades in.
class FadeIndexedStack extends StatefulWidget {
  const FadeIndexedStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.short,
    value: 1,
  );

  @override
  void didUpdateWidget(FadeIndexedStack old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    final duration = Motion.of(context, Motion.short);
    if (duration == Duration.zero) return;
    _controller
      ..duration = duration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: CurvedAnimation(parent: _controller, curve: Motion.curve),
    child: IndexedStack(index: widget.index, children: widget.children),
  );
}

/// A whole number that counts up (or down) to [value], e.g. today's steps.
class CountUpText extends StatelessWidget {
  const CountUpText({
    super.key,
    required this.value,
    required this.format,
    this.style,
  });

  final int value;
  final String Function(int value) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: Motion.of(context, Motion.long),
    curve: Motion.curve,
    builder: (context, v, _) => Text(format(v.round()), style: style),
  );
}

/// Crossfades between versions of [child] (different [Key]s or types), so
/// a status or a card changes smoothly instead of snapping.
class SmoothSwitch extends StatelessWidget {
  const SmoothSwitch({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Motion.of(context, Motion.short),
    switchInCurve: Motion.curve,
    switchOutCurve: Curves.easeIn,
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.topCenter,
      children: [...previous, ?current],
    ),
    child: child,
  );
}
