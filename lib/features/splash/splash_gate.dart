import 'package:flutter/widgets.dart';

import 'animated_splash_page.dart';

/// Shows [AnimatedSplashPage] over [child], then fades it out in 200 ms.
/// [child] (the router) is already built below, so nothing waits for it.
class SplashGate extends StatefulWidget {
  const SplashGate({required this.ready, required this.child, super.key});

  final Future<void> ready;
  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _done = false;
  bool _gone = false;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_gone)
          IgnorePointer(
            ignoring: _done,
            child: AnimatedOpacity(
              opacity: _done ? 0 : 1,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              onEnd: () => setState(() => _gone = true),
              child: AnimatedSplashPage(
                ready: widget.ready,
                onDone: () => setState(() => _done = true),
              ),
            ),
          ),
      ],
    );
  }
}
