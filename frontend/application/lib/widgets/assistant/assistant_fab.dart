import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../screens/common/assistant_chat_screen.dart';
import 'robot_avatar.dart';

/// Floating robot button with an "AI" badge, bottom-right of every
/// signed-in screen. Tapping it opens the help chat.
class AssistantFab extends StatefulWidget {
  const AssistantFab({super.key});

  @override
  State<AssistantFab> createState() => _AssistantFabState();
}

class _AssistantFabState extends State<AssistantFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))
        ..repeat();

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tr('Open AI assistant'),
      child: Tooltip(
        message: tr('Ask the assistant'),
        child: GestureDetector(
          onTap: () => AssistantChatScreen.open(context),
          child: AnimatedBuilder(
            animation: _motion,
            builder: (context, _) {
              final t = _motion.value;
              // Gentle float + a quick blink near the end of each cycle.
              final bob = math.sin(t * 2 * math.pi) * 3;
              final blink = t > 0.92 && t < 0.97 ? 1.0 : 0.0;
              return Transform.translate(
                offset: Offset(0, bob),
                child: SizedBox(
                  width: 72,
                  height: 66,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF2F80ED).withValues(alpha: 0.35),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: RobotAvatar(size: 60, blink: blink),
                        ),
                      ),
                      const Positioned(right: 0, top: 0, child: _AiBadge()),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AiBadge extends StatelessWidget {
  const _AiBadge();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF2F80ED), Color(0xFF0B9586)]),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white, width: 1.5),
        ),
        child: const Text('AI',
            style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5)),
      );
}
