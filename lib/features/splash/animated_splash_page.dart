import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// In-app splash shown after the native one: same glow as the home header,
/// D symbol (fade + scale) then the word "Drillvy" revealed per letter.
/// Calls [onDone] once, when [ready] finished (value or error) and at least
/// [_minMs] elapsed, or on tap. With disableAnimations it shows the final
/// frame for 300 ms.
class AnimatedSplashPage extends StatefulWidget {
  const AnimatedSplashPage({
    required this.ready,
    required this.onDone,
    super.key,
  });

  final Future<void> ready;
  final VoidCallback onDone;

  @override
  State<AnimatedSplashPage> createState() => _AnimatedSplashPageState();
}

const _word = 'Drillvy';
const _totalMs = 1000;
const _minMs = 700;
const _symbolMs = 400;
const _letterStaggerMs = 40;
const _letterMs = 360;

class _AnimatedSplashPageState extends State<AnimatedSplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _totalMs),
  );
  bool _ready = false;
  bool _done = false;
  bool _started = false;
  Timer? _reducedTimer;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_check);
    widget.ready.catchError((Object _) {}).whenComplete(() {
      _ready = true;
      _check();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      _reducedTimer = Timer(
        const Duration(milliseconds: 300),
        _finishWhenReady,
      );
    } else {
      _controller.forward();
    }
  }

  bool _reducedElapsed = false;

  void _finishWhenReady() {
    _reducedElapsed = true;
    _check();
  }

  void _check() {
    if (!_ready) return;
    final elapsedMs = _controller.value * _totalMs;
    final reduced = _reducedTimer != null;
    if (reduced ? _reducedElapsed : elapsedMs >= _minMs) _finish();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _reducedTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  double _span(int startMs, int lengthMs) => Interval(
    startMs / _totalMs,
    (startMs + lengthMs) / _totalMs,
    curve: Curves.easeOut,
  ).transform(_controller.value);

  @override
  Widget build(BuildContext context) {
    // Brand splash is always black, so use the dark tokens in both themes.
    return Theme(
      data: AppTheme.dark(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: ColoredBox(
          color: Colors.black,
          child: _FullScreenGlow(
            child: Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final s = _span(0, _symbolMs);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: s,
                        child: Transform.scale(
                          scale: 0.9 + 0.1 * s,
                          child: Image.asset(
                            'assets/brand/logo.png',
                            width: 240,
                            height: 240,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                      Semantics(
                        label: _word,
                        excludeSemantics: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < _word.length; i++) _letter(i),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _letter(int i) {
    final t = _span(_symbolMs + i * _letterStaggerMs, _letterMs);
    return Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, 10 * (1 - t)),
        child: Text(
          _word[i],
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 34,
            color: Colors.white,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}

/// Full-screen brand glow over black: orange from the top-left corner that
/// fades out near the far corner, and a softer glow at the bottom-right.
class _FullScreenGlow extends StatelessWidget {
  const _FullScreenGlow({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topLeft,
              // Radius is a multiple of the shortest side: 2.0 reaches
              // about 85% of the screen diagonal on phone sizes.
              radius: 2.0,
              colors: [AppColors.splashGlowTop, AppColors.splashGlowClear],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.bottomRight,
              radius: 1.1,
              colors: [AppColors.splashGlowBottom, AppColors.splashGlowClear],
            ),
          ),
        ),
        child,
      ],
    );
  }
}
