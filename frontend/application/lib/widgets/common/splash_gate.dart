import 'dart:async';

import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import 'teal_wave.dart';

/// Shows the CareTaker logo for a moment when the app starts.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child});

  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _done = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          IgnorePointer(
            ignoring: _done,
            child: AnimatedOpacity(
              opacity: _done ? 0 : 1,
              duration: const Duration(milliseconds: 400),
              child: const SplashView(),
            ),
          ),
        ],
      );
}


/// Start screen: teal waves, the logo, the tagline and a care illustration.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Material(
      color: Colors.white,
      child: Stack(
        children: [
          TealWave(height: size.height * 0.20),
          Align(
            alignment: Alignment.bottomCenter,
            child: TealWave(
              height: size.height * 0.24,
              flip: true,
              child: const Padding(
                padding: EdgeInsets.only(top: 56),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Trusted Care\nFor A Better Life',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            height: 1.3)),
                    SizedBox(height: 12),
                    _Dots(),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            top: size.height * 0.12,
            bottom: size.height * 0.24,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/images/logo.png',
                    width: size.width * 0.32, height: size.width * 0.32),
                const SizedBox(height: 8),
                const Text('CareTaker',
                    style: TextStyle(
                        color: AppColors.primaryDeep,
                        fontSize: 34,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('Care Today... Better Tomorrow',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 15)),
                const SizedBox(height: 28),
                Container(
                  width: size.width * 0.46,
                  height: size.width * 0.46,
                  decoration: const BoxDecoration(
                    color: AppColors.tonal,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.volunteer_activism_rounded,
                      color: AppColors.primary, size: size.width * 0.22),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots();

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final on in [true, false, false])
            Container(
              width: on ? 16 : 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: on ? Colors.white : const Color(0x99FFFFFF),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      );
}
