import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/assignments/caretaker_candidate.dart';
import '../../models/request/assignment_requests.dart';
import '../../utils/app_colors.dart';
import '../../widgets/dialogs/dialogs.dart';
import 'context_ext.dart';

/// Admin: send a care request to one or more caretakers at once.
///
/// The list comes nearest to the request's location first. Caretakers
/// who already accepted another request at the same date and time, or who
/// already have this request, are shown greyed out and cannot be ticked.
/// Returns true when the request was sent.
Future<bool> showAssignCaretakersSheet(BuildContext context,
    {required int requestId}) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (_) => _AssignCaretakersSheet(requestId: requestId),
  );
  if (message == null) return false;
  if (messenger.mounted && message.isNotEmpty) showSnack(messenger, message);
  return true;
}

class _AssignCaretakersSheet extends StatefulWidget {
  const _AssignCaretakersSheet({required this.requestId});

  final int requestId;

  @override
  State<_AssignCaretakersSheet> createState() => _AssignCaretakersSheetState();
}

class _AssignCaretakersSheetState extends State<_AssignCaretakersSheet> {
  final _notes = TextEditingController();
  final _picked = <int>{};
  late Future<CaretakerCandidates> _load;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load = context.services.assignments.candidates(widget.requestId);
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _reload() => setState(() {
        _picked.clear();
        _load = context.services.assignments.candidates(widget.requestId);
      });

  Future<void> _assign() async {
    if (_saving || _picked.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final notes = _notes.text.trim();
    try {
      final message = await context.services.assignments.create(
        AssignmentCreateRequest.many(
          careRequest: widget.requestId,
          caretakers: _picked.toList(),
          adminNotes: notes.isEmpty ? null : notes,
        ),
      );
      if (mounted) Navigator.of(context).pop(message);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException ? error.message : 'Something went wrong.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PopScope(
      canPop: !_saving,
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.85,
          child: FutureBuilder<CaretakerCandidates>(
            future: _load,
            builder: (context, snap) {
              final data = snap.data;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
                    child: Row(
                      children: [
                        const Icon(Icons.group_add_outlined,
                            color: AppColors.primaryDark),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('Assign caretakers',
                              style: t.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800)),
                        ),
                        IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .closeButtonTooltip,
                          onPressed:
                              _saving ? null : () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Text(
                      'Tick one or more caretakers. Nearest to '
                      '${(data?.place ?? '').isEmpty ? 'the request' : data!.place} '
                      'are on top. The first one who accepts gets the job.',
                      style: t.bodySmall?.copyWith(color: AppColors.textMuted),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(child: _body(context, snap)),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _notes,
                          enabled: !_saving,
                          minLines: 1,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: tr('Note for caretakers (optional)'),
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Semantics(
                            liveRegion: true,
                            child: Text(_error!,
                                style: t.bodySmall
                                    ?.copyWith(color: AppColors.danger)),
                          ),
                        ],
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: _saving ||
                                  _picked.isEmpty ||
                                  data?.startError != null
                              ? null
                              : _assign,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.send_outlined, size: 18),
                          label: Text(_picked.length <= 1
                              ? 'Assign caretaker'
                              : 'Assign ${_picked.length} caretakers'),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AsyncSnapshot<CaretakerCandidates> snap) {
    final t = Theme.of(context).textTheme;
    if (snap.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snap.hasError || snap.data == null) {
      final e = snap.error;
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(e is ApiException ? e.message : 'Could not load caretakers.'),
            TextButton(onPressed: _reload, child: const Text('Retry')),
          ],
        ),
      );
    }
    final data = snap.data!;
    final list = data.caretakers;
    final free = list.where((c) => c.selectable).toList();
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 6),
      children: [
        if (data.startError != null)
          _Notice(
            '${data.startError} Ask the customer to change the date '
            'before assigning.',
          ),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No active caretakers in your team. '
                'Register caretakers in Team.'),
          )
        else if (free.length > 1 && data.startError == null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _saving
                  ? null
                  : () => setState(() {
                        final all = free.every(
                            (c) => _picked.contains(c.caretakerId));
                        if (all) {
                          _picked.clear();
                        } else {
                          _picked.addAll(free.map((c) => c.caretakerId));
                        }
                      }),
              child: Text(free.every((c) => _picked.contains(c.caretakerId))
                  ? 'Clear all'
                  : 'Select all available (${free.length})'),
            ),
          ),
        for (final c in list)
          Opacity(
            opacity: c.selectable ? 1 : 0.55,
            child: CheckboxListTile(
              value: c.selectable ? _picked.contains(c.caretakerId) : false,
              enabled: c.selectable && !_saving && data.startError == null,
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (v) => setState(() {
                _error = null;
                if (v == true) {
                  _picked.add(c.caretakerId);
                } else {
                  _picked.remove(c.caretakerId);
                }
              }),
              title: Row(
                children: [
                  Expanded(
                    child: Text(c.name,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall),
                  ),
                  const SizedBox(width: 8),
                  _Pill(
                    c.distanceLabel,
                    color: c.distanceKm == null
                        ? AppColors.neutral
                        : AppColors.primaryDark,
                  ),
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (c.place.isNotEmpty)
                    Text(c.place,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall),
                  if (c.reason != null)
                    Text(c.reason!,
                        style: t.bodySmall?.copyWith(
                            color: c.busy
                                ? AppColors.danger
                                : AppColors.textMuted,
                            fontWeight: FontWeight.w600))
                  else if (c.activeJobs > 0)
                    Text('${c.activeJobs} running job(s) at other times',
                        style: t.bodySmall
                            ?.copyWith(color: AppColors.textMuted)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.w700)),
      );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.dangerBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text,
            style: const TextStyle(
                color: AppColors.danger, fontWeight: FontWeight.w600)),
      );
}
