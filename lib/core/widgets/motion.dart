import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/pulse_colors.dart';

// ---------------------------------------------------------------- 3. GlideTabs

/// Tabs with one rounded pill that glides to the selected tab.
class GlideTabs extends StatelessWidget {
  const GlideTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onTap,
    this.height = 34,
    this.fontSize = 11.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onTap;
  final double height;
  final double fontSize;
  final EdgeInsets padding;

  List<double> _widths(BuildContext context) {
    return labels.map((String label) {
      final TextPainter painter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      return painter.width + padding.horizontal + 8;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    final List<double> widths = _widths(context);
    double left = 0;
    final List<double> starts = <double>[];
    for (final double w in widths) {
      starts.add(left);
      left += w;
    }

    return SizedBox(
      height: height,
      child: Stack(
        children: <Widget>[
          AnimatedPositioned(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            left: starts[index],
            width: widths[index],
            top: 0,
            height: height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.solid,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: c.solidBorder, width: 1),
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int i = 0; i < labels.length; i++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: Container(
                    width: widths[i],
                    height: height,
                    alignment: Alignment.center,
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: fontSize,
                        fontWeight:
                            i == index ? FontWeight.w600 : FontWeight.w500,
                        color: i == index ? c.onSolid : c.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- 4. SquashSwitch

/// A switch that squashes down when it is flipped.
class SquashSwitch extends StatefulWidget {
  const SquashSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  State<SquashSwitch> createState() => _SquashSwitchState();
}

class _SquashSwitchState extends State<SquashSwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );

  late final Animation<double> _scale = TweenSequence<double>(
    <TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1, end: 0.82).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 35,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.82, end: 1.06).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 35,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.06, end: 1).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 30,
      ),
    ],
  ).animate(_controller);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return ScaleTransition(
      scale: _scale,
      child: Switch(
        value: widget.value,
        onChanged: (bool value) {
          _controller.forward(from: 0);
          widget.onChanged(value);
        },
        thumbColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? Colors.white
              : c.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? c.accent : c.border,
        ),
        trackOutlineColor: WidgetStateProperty.all<Color>(Colors.transparent),
      ),
    );
  }
}

// --------------------------------------------------------------- 10. LiquidHeart

/// A heart that wobbles like liquid when it is tapped.
class LiquidHeart extends StatefulWidget {
  const LiquidHeart({
    super.key,
    required this.selected,
    required this.onTap,
    this.size = 24,
  });

  final bool selected;
  final VoidCallback onTap;
  final double size;

  @override
  State<LiquidHeart> createState() => _LiquidHeartState();
}

class _LiquidHeartState extends State<LiquidHeart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void didUpdateWidget(covariant LiquidHeart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          final double t = _controller.value;
          final double wave = t == 0 ? 0 : math.sin(math.pi * t);
          final double scale = 1 + 0.45 * wave * (1 - t * 0.3);
          final double angle = 0.16 * math.sin(math.pi * 2 * t) * (1 - t);
          final double drop = (1 - t) * wave;

          return SizedBox(
            width: widget.size + 22,
            height: widget.size + 22,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                if (t > 0 && t < 1)
                  Transform.scale(
                    scale: 0.5 + t * 1.1,
                    child: Container(
                      width: widget.size,
                      height: widget.size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.accent.withValues(alpha: 0.28 * drop),
                      ),
                    ),
                  ),
                Transform.rotate(
                  angle: angle,
                  child: Transform.scale(scale: scale, child: child),
                ),
              ],
            ),
          );
        },
        child: Icon(
          widget.selected
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          size: widget.size,
          color: widget.selected ? c.accent : c.textSecondary,
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ 9. HoldToConfirm

/// A button that fills while you hold it, then runs [onConfirmed].
class HoldToConfirmButton extends StatefulWidget {
  const HoldToConfirmButton({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.duration = const Duration(milliseconds: 1100),
    this.height = 46,
  });

  final String label;
  final VoidCallback onConfirmed;
  final Duration duration;
  final double height;

  @override
  State<HoldToConfirmButton> createState() => _HoldToConfirmButtonState();
}

class _HoldToConfirmButtonState extends State<HoldToConfirmButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        widget.onConfirmed();
      }
    });

  bool _holding = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _start() {
    setState(() => _holding = true);
    _controller.forward(from: 0);
  }

  void _cancel() {
    if (!_holding) return;
    setState(() => _holding = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return Listener(
      onPointerDown: (_) => _start(),
      onPointerUp: (_) => _cancel(),
      onPointerCancel: (_) => _cancel(),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          return Container(
            height: widget.height,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.height / 2),
              border: Border.all(color: c.accent, width: 1.2),
              color: c.solid,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: _controller.value,
                      heightFactor: 1,
                      child: ColoredBox(color: c.accent.withValues(alpha: 0.45)),
                    ),
                  ),
                ),
                Text(
                  _holding ? 'Keep holding...' : widget.label,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                    color: c.onSolid,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// --------------------------------------------------------------- 5. OriginMenu

/// Opens a menu that grows out of the point the user tapped.
Future<T?> showOriginMenu<T>({
  required BuildContext context,
  required Offset origin,
  required WidgetBuilder builder,
  Color? barrierColor,
}) {
  final Size size = MediaQuery.of(context).size;
  final Alignment alignment = Alignment(
    (origin.dx / size.width) * 2 - 1,
    (origin.dy / size.height) * 2 - 1,
  );
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close menu',
    barrierColor: barrierColor ?? Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (BuildContext dialogContext, _, __) => builder(dialogContext),
    transitionBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondary,
      Widget child,
    ) {
      final CurvedAnimation curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          alignment: alignment,
          scale: Tween<double>(begin: 0.86, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

// ------------------------------------------------------------ 8. VelocityTilt

/// Watches a scrollable's velocity and hands it to [builder] so items can tilt.
class VelocityTilt extends StatefulWidget {
  const VelocityTilt({super.key, required this.builder});

  final Widget Function(BuildContext context, ValueListenable<double> tilt)
      builder;

  @override
  State<VelocityTilt> createState() => _VelocityTiltState();
}

class _VelocityTiltState extends State<VelocityTilt> {
  final ValueNotifier<double> _tilt = ValueNotifier<double>(0);
  Timer? _restTimer;

  bool _onNotification(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      final double delta = notification.scrollDelta ?? 0;
      _tilt.value = (_tilt.value * 0.55 + (delta / 26).clamp(-1.0, 1.0) * 0.45)
          .clamp(-1.0, 1.0);
      _restTimer?.cancel();
      _restTimer = Timer(const Duration(milliseconds: 110), () {
        if (mounted) _tilt.value = 0;
      });
    }
    return false;
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    _tilt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onNotification,
      child: Builder(
        builder: (BuildContext context) => widget.builder(context, _tilt),
      ),
    );
  }
}

/// One item that tilts with the scroll velocity.
class TiltItem extends StatelessWidget {
  const TiltItem({super.key, required this.tilt, required this.child});

  final ValueListenable<double> tilt;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: tilt,
      builder: (BuildContext context, double value, Widget? _) {
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0015)
            ..rotateY(value * 0.16),
          child: child,
        );
      },
    );
  }
}

// ------------------------------------------------------------- 2. SkeletonHandoff

/// A softly pulsing placeholder block.
class PulseSkeletonBox extends StatefulWidget {
  const PulseSkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<PulseSkeletonBox> createState() => _PulseSkeletonBoxState();
}

class _PulseSkeletonBoxState extends State<PulseSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        return Opacity(
          opacity: 0.45 + 0.35 * _controller.value,
          child: child,
        );
      },
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// A column of song-shaped skeletons, shown while the first scan runs.
class PulseSkeletonList extends StatelessWidget {
  const PulseSkeletonList({super.key, this.count = 8});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: count,
      itemBuilder: (BuildContext context, int index) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: <Widget>[
            const PulseSkeletonBox(width: 46, height: 46, radius: 12),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  PulseSkeletonBox(
                    width: 110 + (index % 3) * 34.0,
                    height: 12,
                  ),
                  const SizedBox(height: 8),
                  const PulseSkeletonBox(width: 70, height: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
