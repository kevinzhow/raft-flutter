import 'package:flutter/widgets.dart';

class BulkModelStepBody extends StatelessWidget {
  const BulkModelStepBody({
    super.key,
    required this.stepKey,
    required this.child,
  });

  final String stepKey;
  final Widget child;

  static const duration = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final step = _StepIn(
      key: ValueKey(stepKey),
      reduced: reduced,
      child: child,
    );
    return ClipRect(
      clipper: const _Grown(4),
      child: reduced
          ? step
          : AnimatedSize(
              duration: duration,
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              clipBehavior: Clip.none,
              child: step,
            ),
    );
  }
}

class _Grown extends CustomClipper<Rect> {
  const _Grown(this.by);
  final double by;
  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-by, -by, size.width + by, size.height + by);
  @override
  bool shouldReclip(_Grown old) => old.by != by;
}

class _StepIn extends StatefulWidget {
  const _StepIn({super.key, required this.reduced, required this.child});
  final bool reduced;
  final Widget child;
  @override
  State<_StepIn> createState() => _StepInState();
}

class _StepInState extends State<_StepIn> with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: BulkModelStepBody.duration,
    value: widget.reduced ? 1 : 0,
  );
  late final CurvedAnimation progress = CurvedAnimation(
    parent: controller,
    curve: Curves.easeOut,
  );

  @override
  void initState() {
    super.initState();
    if (!widget.reduced) controller.forward();
  }

  @override
  void didUpdateWidget(_StepIn old) {
    super.didUpdateWidget(old);
    if (widget.reduced) controller.value = 1;
  }

  @override
  void dispose() {
    progress.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: progress,
    child: widget.child,
    builder: (context, child) => Opacity(
      opacity: progress.value,
      child: Transform.translate(
        offset: Offset(16 * (1 - progress.value), 0),
        child: child,
      ),
    ),
  );
}
