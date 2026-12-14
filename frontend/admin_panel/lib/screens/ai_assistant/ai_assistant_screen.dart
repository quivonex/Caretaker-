import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/ai_assistant/chat_models.dart';
import '../../models/request/ai_assistant_requests.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_bars/page_header.dart';
import '../../widgets/cards/admin_card.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';

/// Chat with the backend assistant (keyword based replies).
class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final TextEditingController _input = TextEditingController();
  List<ChatSessionModel>? _sessions;
  List<ChatMessageModel> _messages = [];
  ChatSessionModel? _selected;
  String? _error;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSessions());
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _loadSessions() async {
    if (!mounted) return;
    final api = context.services.ai;
    try {
      final sessions = await api.sessions();
      if (!mounted) return;
      setState(() {
        _error = null;
        _sessions = sessions;
        final id = _selected?.id;
        _selected = null;
        for (final s in sessions) {
          if (s.id == id) _selected = s;
        }
        if (_selected == null) _messages = [];
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _open(ChatSessionModel session) async {
    final api = context.services.ai;
    setState(() {
      _selected = session;
      _messages = [];
    });
    try {
      final messages = await api.history(session.id);
      if (mounted && _selected?.id == session.id) {
        setState(() => _messages = messages);
      }
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    }
  }

  Future<void> _newSession() async {
    final api = context.services.ai;
    ChatSessionModel? created;
    final ok = await showAppForm(
      context,
      title: 'New chat',
      submitLabel: 'Create',
      fields: const [FormFieldSpec('title', 'Title')],
      onSubmit: (values, _) async {
        created = await api.createSession(values['title'] as String?);
        return '';
      },
    );
    if (!ok || !mounted) return;
    await _loadSessions();
    final session = created;
    if (session != null && mounted) await _open(session);
  }

  Future<void> _send() async {
    final session = _selected;
    final text = _input.text.trim();
    if (session == null || text.isEmpty || _sending) return;
    final api = context.services.ai;
    setState(() => _sending = true);
    try {
      await api.sendMessage(
          ChatSendRequest(sessionId: session.id, message: text));
      _input.clear();
      if (mounted) await _open(session);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _feedback(ChatMessageModel message, String value) async {
    final api = context.services.ai;
    final session = _selected;
    final ok = await runAction(
        context,
        () => api.feedback(
            ChatFeedbackRequest(messageId: message.id, feedback: value)));
    if (ok && session != null && mounted) await _open(session);
  }

  Future<void> _menu(String action, ChatSessionModel session) async {
    final api = context.services.ai;
    var changed = false;
    if (action == 'rename') {
      changed = await showAppForm(
        context,
        title: 'Rename chat',
        fields: [
          FormFieldSpec('title', 'Title',
              required: true, initial: session.title),
        ],
        onSubmit: (values, _) => api.rename(session.id, '${values['title']}'),
      );
    } else if (action == 'close') {
      changed = await runAction(context, () => api.close(session.id));
    } else {
      changed = await confirmAndRun(context,
          title: 'Delete',
          message: 'Delete this chat?',
          danger: true,
          action: () => api.delete(session.id));
    }
    if (changed && mounted) await _loadSessions();
  }

  Widget _sessionList() {
    final sessions = _sessions!;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            icon: const Icon(Icons.add_comment_outlined),
            label: const Text('New chat'),
            onPressed: _newSession,
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              for (final s in sessions)
                ListTile(
                  selected: s.id == _selected?.id,
                  title: Text(s.title ?? 'Chat',
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Align(
                    alignment: Alignment.centerLeft,
                    child: StatusChip(s.status),
                  ),
                  onTap: () => _open(s),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) => _menu(action, s),
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                          value: 'rename', child: Text('Rename')),
                      if (s.status == 'ACTIVE')
                        const PopupMenuItem(
                            value: 'close', child: Text('Close')),
                      const PopupMenuItem(
                          value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bubble(ChatMessageModel m) {
    final mine = m.sender == 'USER';
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: mine ? AppColors.tonal : AppColors.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: mine ? AppColors.tonalBorder : AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(m.message),
            if (!mine)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Helpful',
                    icon: Icon(
                        m.feedback == 'LIKE'
                            ? Icons.thumb_up
                            : Icons.thumb_up_outlined,
                        size: 16),
                    onPressed: () => _feedback(m, 'LIKE'),
                  ),
                  IconButton(
                    tooltip: 'Not helpful',
                    icon: Icon(
                        m.feedback == 'DISLIKE'
                            ? Icons.thumb_down
                            : Icons.thumb_down_outlined,
                        size: 16),
                    onPressed: () => _feedback(m, 'DISLIKE'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _chat() {
    final session = _selected;
    if (session == null) {
      return const MessageView(
          icon: Icons.smart_toy_outlined,
          message: 'Choose a chat or start a new one.');
    }
    return Column(
      children: [
        Expanded(
          child: ListView(
            reverse: true,
            padding: const EdgeInsets.all(16),
            children: [for (final m in _messages.reversed) _bubble(m)],
          ),
        ),
        if (session.status == 'ACTIVE')
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    maxLength: 5000,
                    decoration: const InputDecoration(
                        hintText: 'Type a message', counterText: ''),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  icon: const Icon(Icons.send),
                  onPressed: _sending ? null : _send,
                ),
              ],
            ),
          )
        else
          const Padding(
              padding: EdgeInsets.all(16), child: Text('This chat is closed.')),
      ],
    );
  }

  Widget _body() {
    final error = _error;
    if (error != null) {
      return MessageView(
          icon: Icons.cloud_off_outlined,
          message: error,
          onAction: _loadSessions);
    }
    if (_sessions == null) return const LoadingView();
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 700) {
          return Row(
            children: [
              SizedBox(width: 300, child: _sessionList()),
              const VerticalDivider(width: 1),
              Expanded(child: _chat()),
            ],
          );
        }
        if (_selected == null) return _sessionList();
        return Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.arrow_back),
                label: const Text('All chats'),
                onPressed: () => setState(() => _selected = null),
              ),
            ),
            Expanded(child: _chat()),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Short screens give the whole height to the chat.
          if (MediaQuery.sizeOf(context).height >= 640)
            const SectionPageHeader(),
          Expanded(
            child: AdminCard(padding: EdgeInsets.zero, child: _body()),
          ),
        ],
      ),
    );
  }
}
