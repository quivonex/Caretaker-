import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../utils/app_colors.dart';
import '../../widgets/assistant/robot_avatar.dart';
import '../../widgets/navigation/nav_item.dart';
import '../shared/context_ext.dart';

/// One line of the help chat.
class _Line {
  _Line.user(this.text)
      : fromUser = true,
        actionRoute = null,
        actionLabel = null;
  _Line.bot(this.text, {this.actionRoute, this.actionLabel}) : fromUser = false;

  final String text;
  final bool fromUser;
  final String? actionRoute;
  final String? actionLabel;
}

/// Kept while the app runs, so the chat is still there when reopened.
/// Cleared when another user signs in.
class _Conversation {
  String? owner;
  int? sessionId;
  final List<_Line> lines = <_Line>[];
  List<String> suggestions = const [];
}

/// Help chat opened from the floating robot button. Answers questions
/// about using the app (care request form, instruments, complaints,
/// accepting jobs, attendance ...) for the signed in role.
class AssistantChatScreen extends StatefulWidget {
  const AssistantChatScreen({super.key});

  static final _Conversation _chat = _Conversation();

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AssistantChatScreen()),
      );

  @override
  State<AssistantChatScreen> createState() => _AssistantChatScreenState();
}

class _AssistantChatScreenState extends State<AssistantChatScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _busy = false;

  _Conversation get _chat => AssistantChatScreen._chat;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final owner = '${context.currentUser?.email}/${context.role}';
    if (_chat.owner != owner) {
      _chat
        ..owner = owner
        ..sessionId = null
        ..lines.clear()
        ..suggestions = const [];
    }
    if (_chat.lines.isEmpty && !_busy) _welcome();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _welcome() async {
    setState(() => _busy = true);
    try {
      final hello = await context.services.ai.welcome();
      if (!mounted) return;
      _chat.lines.add(_Line.bot(hello.reply));
      _chat.suggestions = hello.suggestions;
    } catch (_) {
      if (!mounted) return;
      _chat.lines.add(_Line.bot(
          'Hi! I am your Caretaker assistant. Ask me how to use any part of the app.'));
    }
    setState(() => _busy = false);
  }

  Future<void> _send([String? text]) async {
    final message = (text ?? _input.text).trim();
    if (message.isEmpty || _busy) return;
    _input.clear();
    setState(() {
      _chat.lines.add(_Line.user(message));
      _chat.suggestions = const [];
      _busy = true;
    });
    _scrollDown();
    try {
      final answer = await context.services.ai
          .ask(message, sessionId: _chat.sessionId);
      _chat.sessionId = answer.sessionId ?? _chat.sessionId;
      _chat.lines.add(_Line.bot(answer.reply,
          actionRoute: answer.actionRoute, actionLabel: answer.actionLabel));
      _chat.suggestions = answer.suggestions;
    } on ApiException catch (e) {
      _chat.lines.add(_Line.bot('Sorry, I could not answer right now. ${e.message}'));
    } catch (_) {
      _chat.lines.add(_Line.bot(
          'Sorry, I could not reach the server. Check your internet and try again.'));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _scrollDown();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent + 200,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  void _openRoute(String route) {
    final navigator = Navigator.of(context);
    navigator.pop();
    goTo(navigator.context, route);
  }

  void _newChat() {
    setState(() {
      _chat
        ..sessionId = null
        ..lines.clear()
        ..suggestions = const [];
    });
    _welcome();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        title: Row(children: [
          const RobotAvatar(size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Caretaker Assistant', style: t.titleMedium),
                Text(_busy ? 'typing...' : 'Ask how to use the app',
                    style: t.bodySmall?.copyWith(color: AppColors.textMuted)),
              ],
            ),
          ),
        ]),
        actions: [
          IconButton(
            tooltip: tr('New chat'),
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _busy ? null : _newChat,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                itemCount: _chat.lines.length + (_busy ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i >= _chat.lines.length) return const _Typing();
                  final line = _chat.lines[i];
                  return _Bubble(
                    line: line,
                    onAction: line.actionRoute == null
                        ? null
                        : () => _openRoute(line.actionRoute!),
                  );
                },
              ),
            ),
            if (_chat.suggestions.isNotEmpty && !_busy)
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _chat.suggestions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) => ActionChip(
                    label: Text(_chat.suggestions[i]),
                    backgroundColor: AppColors.tonal,
                    side: const BorderSide(color: AppColors.tonalBorder),
                    onPressed: () => _send(_chat.suggestions[i]),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: tr('Type your question...'),
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: tr('Send'),
                  style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                  onPressed: _busy ? null : _send,
                  icon: const Icon(Icons.send_rounded),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.line, this.onAction});

  final _Line line;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final mine = line.fromUser;
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: mine ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(mine ? 16 : 4),
          bottomRight: Radius.circular(mine ? 4 : 16),
        ),
        border: mine ? null : Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SelectableText(
            mine ? line.text : tr(line.text),
            style: TextStyle(
                color: mine ? Colors.white : AppColors.text, height: 1.35, fontSize: 14),
          ),
          if (onAction != null) ...[
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: onAction,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(line.actionLabel ?? 'Open'),
            ),
          ],
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[const RobotAvatar(size: 30), const SizedBox(width: 6)],
          Flexible(child: bubble),
        ],
      ),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: Row(children: [
          RobotAvatar(size: 30),
          SizedBox(width: 8),
          SizedBox(
              width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
        ]),
      );
}
