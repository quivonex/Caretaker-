import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/performance/performance_model.dart';
import '../../models/request/performance_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/dialogs/dialogs.dart';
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

const _remarksNavy = Color(0xFF0B4F4B);
const _remarksBlue = Color(0xFF00807A);
const _remarksGold = Color(0xFFB7AA8E);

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
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFC4E8E5)),
        boxShadow: const [BoxShadow(color: Color(0x160B4F4B), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(color: color.withValues(alpha: .10), borderRadius: BorderRadius.circular(9)),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 9),
          Expanded(child: Text(label, style: const TextStyle(color: _remarksNavy, fontSize: 14, fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 8),
        TextField(
          controller: _controllers[key], enabled: !_busy,
          minLines: 2, maxLines: 4,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          style: const TextStyle(fontSize: 14, color: _remarksNavy),
          onChanged: (_) { if (_fieldErrors.containsKey(key)) setState(() => _fieldErrors.remove(key)); },
          decoration: InputDecoration(
            hintText: hint, hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF6F7E82)),
            errorText: _fieldErrors[key], errorMaxLines: 3,
            filled: true, fillColor: const Color(0xFFF0FAF8),
            contentPadding: const EdgeInsets.all(11),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFDEE6E8))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFDEE6E8))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _remarksBlue, width: 1.5)),
          ),
        ),
      ]),
    );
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
                  _field('strengths', 'Strengths', 'Highlight positive performance...', Icons.thumb_up_alt_outlined, const Color(0xFF386260)),
                  const SizedBox(height: 10),
                  _field('improvement_areas', 'Improvement areas', 'Identify areas for improvement...', Icons.trending_up_rounded, const Color(0xFF867150)),
                  const SizedBox(height: 10),
                  _field('admin_remarks', 'Admin remarks', 'Add additional observations...', Icons.chat_bubble_outline_rounded, _remarksBlue),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(color: Color(0xFF844D48), fontSize: 13)),
                  ],
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: OutlinedButton(
                      onPressed: _busy ? null : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), foregroundColor: _remarksNavy, side: const BorderSide(color: _remarksBlue), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: const Text('Cancel'),
                    )),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF3C737E), _remarksNavy]),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: const Color(0xFF2BB3AC), width: 1.5),
                        boxShadow: const [BoxShadow(color: Color(0x400B4F4B), blurRadius: 8, offset: Offset(0, 4))],
                      ),
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _save,
                        style: FilledButton.styleFrom(backgroundColor: Colors.transparent, disabledBackgroundColor: Colors.transparent, foregroundColor: Colors.white, disabledForegroundColor: Colors.white70, minimumSize: const Size(0, 42), padding: const EdgeInsets.symmetric(horizontal: 6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Colors.white))),
                        icon: _busy ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save_outlined, size: 18),
                        label: Text(_busy ? 'Saving...' : 'Save Changes', textAlign: TextAlign.center),
                      ),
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
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [Colors.white, Color(0xFFE1EBED)])),
      child: Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: _RemarksSplitPainter())),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
              const Expanded(flex: 7, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('PERFORMANCE REVIEW', style: TextStyle(color: _remarksBlue, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: .3)),
                SizedBox(height: 6),
                Text('Edit Remarks', style: TextStyle(color: _remarksNavy, fontSize: 23, fontWeight: FontWeight.w800)),
                SizedBox(height: 5),
                SizedBox(width: 36, height: 3, child: ColoredBox(color: _remarksGold)),
                SizedBox(height: 7),
                Text('Share constructive feedback to improve care quality.', style: TextStyle(color: Color(0xFF58666A), fontSize: 12, height: 1.35)),
              ])),
          const SizedBox(width: 10),
          Expanded(flex: 3, child: ExcludeSemantics(child: SizedBox(height: 100, child: FittedBox(child: SizedBox(width: 86, height: 100, child: Stack(children: [
            Positioned(left: 7, top: 13, right: 8, bottom: 6, child: Container(
              padding: const EdgeInsets.fromLTRB(9, 14, 9, 8),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [Colors.white, Color(0xFFC4E8E5)]), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF9CB6BC), width: 2), boxShadow: const [BoxShadow(color: Color(0x660D181C), blurRadius: 8, offset: Offset(3, 5))]),
              child: Column(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                for (var i = 0; i < 3; i++) Row(children: [const Icon(Icons.check_box_rounded, size: 15, color: _remarksBlue), const SizedBox(width: 4), Expanded(child: Container(height: 4, decoration: BoxDecoration(color: const Color(0xFFA0B5BA), borderRadius: BorderRadius.circular(3))))]),
              ]),
            )),
            Positioned(left: 23, right: 23, top: 7, height: 14, child: Container(decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFE3DBC2), _remarksGold, Color(0xFF827053)]), borderRadius: BorderRadius.circular(5)))),
            Positioned(right: 0, bottom: 0, child: Container(width: 32, height: 32, decoration: BoxDecoration(color: _remarksBlue, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)), child: const Icon(Icons.edit_rounded, color: Colors.white, size: 17))),
          ]))))),
          )]),
        ),
      ]),
    );
  }
}

class _RemarksSplitPainter extends CustomPainter {
  const _RemarksSplitPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final edge = Path()..moveTo(w * .73, 0)..quadraticBezierTo(w * .59, h * .50, w * .65, h);
    final area = Path.from(edge)..lineTo(w, h)..lineTo(w, 0)..close();
    canvas.drawPath(area, Paint()..shader = const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF3D727D), _remarksNavy, Color(0xFF16252B)]).createShader(Offset.zero & size));
    canvas.drawPath(edge, Paint()..color = _remarksGold..style = PaintingStyle.stroke..strokeWidth = 3);
  }
  @override
  bool shouldRepaint(covariant _RemarksSplitPainter oldDelegate) => false;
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
      helpText: from ? 'Select start date' : 'Select end date',
      confirmText: 'Apply',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _remarksNavy,
            onPrimary: Colors.white,
            surface: Color(0xFFF0FAF8),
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

  Widget _step(String number, String label) => Row(children: [
    Container(
      width: 35, height: 35,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF3C727D), _remarksNavy]),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.2),
        boxShadow: const [BoxShadow(color: Color(0x300B4F4B), blurRadius: 7, offset: Offset(0, 3))],
      ),
      child: Text(number, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
    ),
    const SizedBox(width: 10),
    Expanded(child: Text(label, style: const TextStyle(color: _remarksNavy, fontWeight: FontWeight.w800, fontSize: 15))),
  ]);

  Widget _input({required String label, required String keyName,
    required IconData icon, required IconData trailing, required String? value,
    required VoidCallback onTap}) {
    final error = _errors[keyName];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFEEF3F4)]),
          border: Border.all(color: error == null ? const Color(0xFFC5D3D6) : const Color(0xFF844D48), width: 1.2),
          boxShadow: const [BoxShadow(color: Color(0x180B4F4B), blurRadius: 7, offset: Offset(0, 3))],
        ),
        child: Material(color: Colors.transparent, borderRadius: BorderRadius.circular(14), child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: _busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            child: Row(children: [
              Container(width: 35, height: 35, decoration: BoxDecoration(color: const Color(0xFFE1EAEC), borderRadius: BorderRadius.circular(9)), child: Icon(icon, color: _remarksBlue, size: 20)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: const TextStyle(color: Color(0xFF56666B), fontWeight: FontWeight.w600, fontSize: 12)),
                const SizedBox(height: 3),
                Text(value ?? (keyName == 'caretaker_id' ? 'Select caretaker' : 'Select date'),
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: value == null ? const Color(0xFF6F7E82) : _remarksNavy, fontWeight: value == null ? FontWeight.w400 : FontWeight.w700, fontSize: 14)),
              ])),
              Icon(trailing, color: _remarksBlue, size: 20),
            ]),
          ),
        )),
      ),
      if (error != null) Padding(padding: const EdgeInsets.only(left: 6, top: 5), child: Text(error, style: const TextStyle(color: Color(0xFF844D48), fontSize: 12))),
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
        elevation: 16,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 18, 8, 16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF325C66), _remarksNavy, Color(0xFF192D34)]),
                ),
                child: Column(children: [
                  Row(children: [
                    Container(width: 51, height: 51, decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Colors.white, Color(0xFFE2EBED)]),
                      borderRadius: BorderRadius.circular(13), border: Border.all(color: Colors.white),
                      boxShadow: const [BoxShadow(color: Color(0x66122227), blurRadius: 10, offset: Offset(0, 5))],
                    ), child: const Icon(Icons.insert_chart_outlined_rounded, size: 29, color: _remarksBlue)),
                    const SizedBox(width: 12),
                    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Generate Report', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      SizedBox(height: 4),
                      Text('Performance evaluation', style: TextStyle(color: Color(0xFFD1DEE2), fontSize: 12)),
                    ])),
                    IconButton(tooltip: 'Close', onPressed: _busy ? null : () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white)),
                  ]),
                  const SizedBox(height: 13),
                  Container(height: 2, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), gradient: const LinearGradient(colors: [Color(0xFF827256), Color(0xFFE2D8BF), _remarksGold]))),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _step('01', 'Choose caretaker'),
                  const SizedBox(height: 10),
                  _input(label: 'Caretaker *', keyName: 'caretaker_id', icon: Icons.person_outline_rounded, trailing: Icons.keyboard_arrow_down_rounded, value: _caretaker?.label, onTap: _pickCaretaker),
                  const SizedBox(height: 20),
                  _step('02', 'Select date range'),
                  const SizedBox(height: 10),
                  _input(label: 'From Date *', keyName: 'period_start', icon: Icons.calendar_today_outlined, trailing: Icons.date_range_rounded, value: _from == null ? null : local.formatMediumDate(_from!), onTap: () => _pickDate(true)),
                  const SizedBox(height: 11),
                  _input(label: 'To Date *', keyName: 'period_end', icon: Icons.event_outlined, trailing: Icons.date_range_rounded, value: _to == null ? null : local.formatMediumDate(_to!), onTap: () => _pickDate(false)),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: Color(0xFF844D48), fontSize: 13)),
                  ],
                  const SizedBox(height: 21),
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF3C727D), _remarksNavy]),
                      borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF2BB3AC), width: 1.5),
                      boxShadow: const [BoxShadow(color: Color(0x400B4F4B), blurRadius: 10, offset: Offset(0, 5))],
                    ),
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _generate,
                      style: FilledButton.styleFrom(backgroundColor: Colors.transparent, disabledBackgroundColor: Colors.transparent, foregroundColor: Colors.white, disabledForegroundColor: Colors.white70, minimumSize: const Size(0, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11), side: const BorderSide(color: Colors.white, width: 1.2))),
                      icon: _busy ? const SizedBox(width: 19, height: 19, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.insights_rounded, size: 22),
                      label: Text(_busy ? 'Generating...' : 'Generate Report', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ]),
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
        IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white)),
      ])),
      Flexible(child: SingleChildScrollView(padding: const EdgeInsets.all(14), child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
          decoration: InputDecoration(hintText: 'Search caretaker...', prefixIcon: const Icon(Icons.search_rounded, color: _remarksBlue), filled: true, fillColor: const Color(0xFFF5F8F9), border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFFC5D3D6)))),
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
                return Material(color: selected ? const Color(0xFFDDF3F1) : const Color(0xFFF0FAF8), borderRadius: BorderRadius.circular(12), child: ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0xFFDDF3F1), child: Icon(Icons.person_outline_rounded, color: _remarksNavy)),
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
