import 'package:flutter/material.dart';

import '../../Shared Widgets/app_theme.dart';
import '../../Shared Widgets/haptics.dart';

/// Large SOS control that only activates after being held for
/// [holdDuration] (FR1.2) to reduce accidental activation. A ring shows the
/// hold progress; releasing early cancels.
class SosHoldButton extends StatefulWidget {
  const SosHoldButton({
    super.key,
    required this.label,
    required this.hint,
    required this.onActivated,
    this.holdDuration = const Duration(seconds: 2),
    this.size = 160,
    this.showHint = true,
  });

  final String label;
  final String hint;
  final VoidCallback onActivated;
  final Duration holdDuration;

  /// Diameter; the header of the home screen uses a compact one.
  final double size;

  /// The hint is shown below the button (the label always says it).
  final bool showHint;

  @override
  State<SosHoldButton> createState() => _SosHoldButtonState();
}

class _SosHoldButtonState extends State<SosHoldButton>
    with SingleTickerProviderStateMixin {
  /// Quarters of the hold already felt as a tick.
  int _ticks = 0;

  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.holdDuration)
        ..addListener(() {
          // A gentle tick at each quarter: the hold can be felt working.
          final quarter = (_controller.value * 4).floor();
          if (_controller.status == AnimationStatus.forward &&
              quarter > _ticks &&
              quarter < 4) {
            _ticks = quarter;
            Haptics.tick();
          }
        })
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            Haptics.alarm();
            widget.onActivated();
            _controller.reset();
            _ticks = 0;
          }
        });

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _cancel() {
    _ticks = 0;
    if (_controller.isAnimating) _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: '${widget.label}. ${widget.hint}',
      // TalkBack's double-tap-and-hold, so screen-reader users can start it
      // too; still a hold, as FR1.2 asks, not a single tap.
      onLongPress: widget.onActivated,
      // The progress ring and texts would otherwise be read as "0, SOS…".
      excludeSemantics: true,
      child: Column(
        children: [
          GestureDetector(
            onTapDown: (_) => _controller.forward(),
            onTapUp: (_) => _cancel(),
            onTapCancel: _cancel,
            child: SizedBox.square(
              dimension: widget.size,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: _controller.value,
                      strokeWidth: widget.size * 0.06,
                      color: Colors.white,
                      backgroundColor: AppTheme.sosRed.withValues(alpha: 0.25),
                    ),
                    Padding(
                      padding: EdgeInsets.all(widget.size * 0.075),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: AppTheme.sosRed,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            widget.label,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: widget.size * 0.25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (widget.showHint) ...[
            const SizedBox(height: 8),
            Text(widget.hint, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}
