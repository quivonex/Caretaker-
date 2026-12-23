import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/performance/performance_model.dart';
import '../../models/request/performance_requests.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/simple/motion.dart';
import '../../widgets/simple/simple_design.dart' show IconTile;
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'prompts.dart';

ResourceConfig<PerformanceModel> performanceConfig(
  BuildContext context, {
  Widget Function(BuildContext, PerformanceModel)? detailBuilder,
}) {
  final api = context.services.performance;
  final lookup = context.lookup;
  final isAdmin = context.isAdmin;
  return ResourceConfig<PerformanceModel>(
    title: 'Performance',
    icon: Icons.insights_outlined,
    detailBuilder: detailBuilder,
    load: isAdmin ? api.all : api.mine,
    emptyMessage: 'No performance reports yet.',
    titleOf: (p) => 'Score ${p.performanceScore}',
    subtitleOf: (p) =>
    '${Fmt.date(p.periodStart)} to ${Fmt.date(p.periodEnd)}${isAdmin ? '\n${p.caretakerEmail}' : ''}',
    statusOf: (p) => p.performanceStatus,
    fields: [
      InfoField('Caretaker', (p) => p.caretakerEmail, column: isAdmin),
      InfoField('From', (p) => Fmt.date(p.periodStart), column: true),
      InfoField('To', (p) => Fmt.date(p.periodEnd), column: true),
      InfoField('Assignments', (p) => '${p.totalAssignments}'),
      InfoField('Completed', (p) => '${p.completedAssignments}', column: true),
      InfoField('Cancelled', (p) => '${p.cancelledAssignments}'),
      InfoField('Attendance days', (p) => '${p.totalAttendanceDays}'),
      InfoField('Working hours', (p) => p.totalWorkingHours),
      InfoField('Average rating', (p) => p.averageRating, column: true),
      InfoField('Ratings', (p) => '${p.totalRatings}'),
      InfoField('Strengths', (p) => p.strengths),
      InfoField('Improvement areas', (p) => p.improvementAreas),
      InfoField('Admin remarks', (p) => p.adminRemarks),
    ],
    actions: !isAdmin
        ? const []
        : [
      ItemAction(
        label: 'Edit remarks',
        icon: Icons.edit_outlined,
        run: (context, p) => _showRemarksDialog(
          context,
          p,
              (values) => api.update(PerformanceUpdateRequest.fromForm(
            <String, dynamic>{...values, 'report_id': p.id},
          )),
        ),
      ),
      ItemAction(
        label: 'Recalculate',
        icon: Icons.autorenew,
        run: (context, p) => runAction(
            context,
                () => api.generate(PerformanceGenerateRequest(
              caretakerId: p.caretaker,
              periodStart: p.periodStart,
              periodEnd: p.periodEnd,
            ))),
      ),
      ItemAction(
        label: 'Delete',
        icon: Icons.delete_outline,
        danger: true,
        run: (context, p) => confirmAndRun(context,
            title: 'Delete',
            message: 'Delete this report?',
            danger: true,
            action: () => api.delete(p.id)),
      ),
    ],
    listActions: [
      if (isAdmin)
        ListAction(
          'Generate',
          Icons.add_chart,
              (context) => _showGenerateReportDialog(
            context,
            loadCaretakers: () => lookup.caretakerUsers(<String, dynamic>{}),
            submit: (values) =>
                api.generate(PerformanceGenerateRequest.fromForm(values)),
          ),
        ),
    ],
    filters: !isAdmin
        ? const []
        : [
      choiceFilter('Status', Choices.performanceStatus, api.byStatus),
      dateRangeFilter('Period', api.byDate),
      valueFilter(
        'Caretaker',
        FormFieldSpec('caretaker', 'Caretaker',
            type: FieldType.dropdown,
            required: true,
            loadOptions: lookup.caretakerUsers),
            (value) => api.byCaretaker(asInt(value)),
      ),
    ],
  );
}

const _remarksNavy = Color(0xFF0A4F49);
const _remarksBlue = Color(0xFF0D726A);

Future<bool> _showRemarksDialog(
    BuildContext context,
    PerformanceModel report,
    Future<String> Function(Map<String, dynamic>) submit,
    ) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _RemarksDialog(report: report, submit: submit),
  );
  if (message == null) return false;
  if (message.isNotEmpty && messenger.mounted) showSnack(messenger, message);
  return true;
}

class _RemarksDialog extends StatefulWidget {
  const _RemarksDialog({required this.report, required this.submit});
  final PerformanceModel report;
  final Future<String> Function(Map<String, dynamic>) submit;

  @override
  State<_RemarksDialog> createState() => _RemarksDialogState();
}

class _RemarksDialogState extends State<_RemarksDialog> {
  late final _initial = <String, String?>{
    'strengths': widget.report.strengths,
    'improvement_areas': widget.report.improvementAreas,
    'admin_remarks': widget.report.adminRemarks,
  };
  late final _controllers = {
    for (final entry in _initial.entries)
      entry.key: TextEditingController(text: entry.value),
  };
  bool _busy = false;
  String? _error;
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() { _busy = true; _error = null; _fieldErrors = {}; });
    final values = <String, dynamic>{};
    for (final entry in _controllers.entries) {
      final value = entry.value.text.trim();
      if (value.isNotEmpty || (_initial[entry.key]?.isNotEmpty ?? false)) {
        values[entry.key] = value;
      }
    }
    try {
      final message = await widget.submit(values);
      if (!mounted) return;
      Navigator.of(context).pop(message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
        _fieldErrors = Map.of(error.fieldErrors);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() { _busy = false; _error = 'Something went wrong.'; });
    }
  }

  Widget _field(String key, String label, String hint, IconData icon, Color color) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        IconTile(icon, size: 26, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(color: AppColors.text, fontSize: 14, fontWeight: FontWeight.w600))),
      ]),
      const SizedBox(height: 6),
      TextField(
        controller: _controllers[key], enabled: !_busy,
        minLines: 2, maxLines: 4,
        keyboardType: TextInputType.multiline,
        textInputAction: TextInputAction.newline,
        onChanged: (_) { if (_fieldErrors.containsKey(key)) setState(() => _fieldErrors.remove(key)); },
        decoration: InputDecoration(
          hintText: tr(hint),
          errorText: tr(_fieldErrors[key]), errorMaxLines: 3,
          isDense: true,
          contentPadding: const EdgeInsets.all(12),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        clipBehavior: Clip.antiAlias,
        elevation: 14,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const _RemarksHeader(),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _field('strengths', 'Strengths', 'Highlight positive performance...', Icons.thumb_up_alt_outlined, Accents.green),
                  const SizedBox(height: 10),
                  _field('improvement_areas', 'Improvement areas', 'Identify areas for improvement...', Icons.trending_up_rounded, Accents.orange),
                  const SizedBox(height: 10),
                  _field('admin_remarks', 'Admin remarks', 'Add additional observations...', Icons.chat_bubble_outline_rounded, Accents.blue),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(color: Color(0xFF844D48), fontSize: 13)),
                  ],
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: OutlinedButton(
                      onPressed: _busy ? null : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                      child: const Text('Cancel'),
                    )),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: FilledButton.icon(
                      onPressed: _busy ? null : _save,
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                      icon: _busy ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save_outlined, size: 18),
                      label: Text(_busy ? 'Saving...' : 'Save Changes', textAlign: TextAlign.center),
                    )),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _RemarksHeader extends StatelessWidget {
  const _RemarksHeader();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
        child: Row(children: [
          const IconTile(Icons.rate_review_outlined, size: 40, color: Accents.violet),
          const SizedBox(width: 12),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Edit Remarks', style: TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.w700)),
            Text('Feedback to improve care quality', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ])),
          IconButton(tooltip: tr('Close'), onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
        ]),
      );
}

// Design B: only the Generate action uses this dialog.
Future<bool> _showGenerateReportDialog(
    BuildContext context, {
      required Future<List<Option>> Function() loadCaretakers,
      required Future<String> Function(Map<String, dynamic>) submit,
    }) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _GenerateReportDialog(
      loadCaretakers: loadCaretakers,
      submit: submit,
    ),
  );
  if (message == null) return false;
  if (message.isNotEmpty && messenger.mounted) showSnack(messenger, message);
  return true;
}

class _GenerateReportDialog extends StatefulWidget {
  const _GenerateReportDialog({required this.loadCaretakers, required this.submit});
  final Future<List<Option>> Function() loadCaretakers;
  final Future<String> Function(Map<String, dynamic>) submit;

  @override
  State<_GenerateReportDialog> createState() => _GenerateReportDialogState();
}

class _GenerateReportDialogState extends State<_GenerateReportDialog> {
  Option? _caretaker;
  DateTime? _from;
  DateTime? _to;
  bool _busy = false;
  String? _error;
  Map<String, String> _errors = {};

  Future<void> _pickCaretaker() async {
    final selected = await showDialog<Option>(
      context: context,
      builder: (_) => _GenerateCaretakerPicker(
        load: widget.loadCaretakers,
        selected: _caretaker?.value,
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      _caretaker = selected;
      _errors.remove('caretaker_id');
      _error = null;
    });
  }

  Future<void> _pickDate(bool from) async {
    final first = DateTime(1900);
    final last = DateTime(2100, 12, 31);
    final min = from ? first : (_from ?? first);
    var initial = (from ? _from : _to) ?? _from ?? DateTime.now();
    if (initial.isBefore(min)) initial = min;
    if (initial.isAfter(last)) initial = last;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: min,
      lastDate: last,
      helpText: tr(from ? 'Select start date' : 'Select end date'),
      confirmText: tr('Apply'),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _remarksNavy,
            onPrimary: Colors.white,
            surface: Color(0xFFEDF6F5),
            onSurface: _remarksNavy,
          ),
          datePickerTheme: DatePickerThemeData(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            headerBackgroundColor: _remarksNavy,
            headerForegroundColor: Colors.white,
            dayBackgroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? _remarksBlue : null),
            dayForegroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? Colors.white : null),
          ),
        ),
        child: child!,
      ),
    );
    if (!mounted || date == null) return;
    setState(() {
      if (from) {
        _from = date;
        _errors.remove('period_start');
        if (_to != null && _to!.isBefore(date)) {
          _to = null;
          _errors.remove('period_end');
        }
      } else {
        _to = date;
        _errors.remove('period_end');
      }
      _error = null;
    });
  }

  Future<void> _generate() async {
    if (_busy) return;
    final errors = <String, String>{};
    if (_caretaker == null) errors['caretaker_id'] = 'Select a caretaker.';
    if (_from == null) errors['period_start'] = 'Select a start date.';
    if (_to == null) errors['period_end'] = 'Select an end date.';
    if (_from != null && _to != null && _to!.isBefore(_from!)) {
      errors['period_end'] = 'End date must be on or after start date.';
    }
    setState(() { _errors = errors; _error = null; });
    if (errors.isNotEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final message = await widget.submit(<String, dynamic>{
        'caretaker_id': _caretaker!.value,
        'period_start': Fmt.apiDate(_from!),
        'period_end': Fmt.apiDate(_to!),
      });
      if (!mounted) return;
      Navigator.of(context).pop(message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
        _errors = Map.of(error.fieldErrors);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() { _busy = false; _error = 'Something went wrong. Please try again.'; });
    }
  }

  Widget _input({required String label, required String keyName,
    required IconData icon, required IconData trailing, required String? value,
    required Color color, required VoidCallback onTap}) {
    final error = _errors[keyName];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
              color: error == null ? AppColors.border : AppColors.danger),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(children: [
              IconTile(icon, size: 34, color: color),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w500, fontSize: 12)),
                const SizedBox(height: 1),
                Text(value ?? (keyName == 'caretaker_id' ? 'Select caretaker' : 'Select date'),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: value == null ? AppColors.textSubtle : AppColors.text, fontWeight: value == null ? FontWeight.w400 : FontWeight.w600, fontSize: 14)),
              ])),
              Icon(trailing, color: AppColors.textSubtle, size: 20),
            ]),
          ),
        ),
      ),
      if (error != null) Padding(padding: const EdgeInsets.only(left: 6, top: 4), child: Text(error, style: const TextStyle(color: AppColors.danger, fontSize: 12))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final local = MaterialLocalizations.of(context);
    return PopScope(
      canPop: !_busy,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const IconTile(Icons.insights_rounded, size: 40, color: Accents.violet),
                const SizedBox(width: 12),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Generate Report', style: TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.w700)),
                  Text('Pick a caretaker and the dates', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ])),
                IconButton(tooltip: tr('Close'), onPressed: _busy ? null : () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
              ]),
              const SizedBox(height: 14),
              _input(label: 'Caretaker *', keyName: 'caretaker_id', icon: Icons.person_outline_rounded, color: Accents.blue, trailing: Icons.keyboard_arrow_down_rounded, value: _caretaker?.label, onTap: _pickCaretaker),
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _input(label: 'From *', keyName: 'period_start', icon: Icons.event_rounded, color: Accents.green, trailing: Icons.expand_more_rounded, value: _from == null ? null : local.formatMediumDate(_from!), onTap: () => _pickDate(true))),
                const SizedBox(width: 8),
                Expanded(child: _input(label: 'To *', keyName: 'period_end', icon: Icons.event_available_rounded, color: Accents.orange, trailing: Icons.expand_more_rounded, value: _to == null ? null : local.formatMediumDate(_to!), onTap: () => _pickDate(false))),
              ]),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _generate,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.insights_rounded, size: 20),
                label: Text(_busy ? 'Generating...' : 'Generate Report'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _GenerateCaretakerPicker extends StatefulWidget {
  const _GenerateCaretakerPicker({required this.load, this.selected});
  final Future<List<Option>> Function() load;
  final Object? selected;
  @override
  State<_GenerateCaretakerPicker> createState() => _GenerateCaretakerPickerState();
}

class _GenerateCaretakerPickerState extends State<_GenerateCaretakerPicker> {
  late Future<List<Option>> _pending = widget.load();
  String _query = '';
  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    clipBehavior: Clip.antiAlias,
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 410), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(padding: const EdgeInsets.fromLTRB(16, 12, 8, 12), decoration: const BoxDecoration(gradient: LinearGradient(colors: [_remarksBlue, _remarksNavy])), child: Row(children: [
        const Icon(Icons.person_search_rounded, color: Colors.white),
        const SizedBox(width: 10),
        const Expanded(child: Text('Select caretaker', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18))),
        IconButton(tooltip: tr('Close'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white)),
      ])),
      Flexible(child: SingleChildScrollView(padding: const EdgeInsets.all(14), child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
          decoration: InputDecoration(hintText: tr('Search caretaker...'), prefixIcon: const Icon(Icons.search_rounded, color: _remarksBlue), filled: true, fillColor: const Color(0xFFF5F9F8), border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFFC5D6D4)))),
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<Option>>(
          future: _pending,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(22), child: CircularProgressIndicator(color: _remarksBlue));
            if (snapshot.hasError) return Column(children: [
              const Text('Could not load caretakers.'),
              TextButton.icon(onPressed: () => setState(() => _pending = widget.load()), icon: const Icon(Icons.refresh), label: const Text('Try again')),
            ]);
            final items = (snapshot.data ?? const <Option>[]).where((item) => item.label.toLowerCase().contains(_query)).toList();
            if (items.isEmpty) return const Padding(padding: EdgeInsets.all(18), child: Text('No caretakers found.'));
            return ConstrainedBox(constraints: const BoxConstraints(maxHeight: 300), child: ListView.separated(
              shrinkWrap: true,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 7),
              itemBuilder: (context, index) {
                final item = items[index];
                final selected = item.value == widget.selected;
                return Material(color: selected ? const Color(0xFFDCEFEC) : const Color(0xFFEDF6F5), borderRadius: BorderRadius.circular(12), child: ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0xFFDCEFEC), child: Icon(Icons.person_outline_rounded, color: _remarksNavy)),
                  title: Text(item.label, style: const TextStyle(color: _remarksNavy, fontWeight: FontWeight.w600)),
                  trailing: Icon(selected ? Icons.check_circle_rounded : Icons.chevron_right_rounded, color: _remarksBlue),
                  onTap: () => Navigator.pop(context, item),
                ));
              },
            ));
          },
        ),
      ]))),
    ])),
  );
}
