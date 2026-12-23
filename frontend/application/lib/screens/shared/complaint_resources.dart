import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/complaints/complaint_model.dart';
import '../../models/request/complaint_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'notification_resources.dart';
import 'options.dart';
import 'prompts.dart';

ResourceConfig<ComplaintModel> complaintConfig(BuildContext context) {
  final api = context.services.complaints;
  final lookup = context.lookup;
  final isAdmin = context.isAdmin;
  final isSuper = context.isSuperAdmin;
  final myId = context.currentUser?.id;
  return ResourceConfig<ComplaintModel>(
    title: 'Complaints',
    icon: Icons.report_problem_outlined,
    load: isAdmin ? api.all : api.mine,
    emptyMessage: 'No complaints.',
    titleOf: (c) => c.subject,
    subtitleOf: (c) =>
    '${c.complaintNumber} - ${Fmt.label(c.priority)} priority',
    statusOf: (c) => c.status,
    fields: [
      InfoField('Number', (c) => c.complaintNumber, column: true),
      InfoField('Customer', (c) => c.customerEmail, column: isAdmin),
      InfoField('Raised by', (c) => c.raisedByEmail == null
          ? null
          : '${c.raisedByEmail} (${Fmt.label(c.raisedByRole)})'),
      InfoField('Caretaker', (c) => c.caretakerEmail),
      InfoField('Instrument', (c) => c.equipmentName),
      InfoField('Category', (c) => Fmt.label(c.category), column: true),
      InfoField('Priority', (c) => Fmt.label(c.priority), column: true),
      InfoField('Description', (c) => c.description),
      InfoField('Handled by', (c) => c.assignedToEmail, column: isAdmin),
      InfoField('Resolution', (c) => c.resolutionNotes),
      InfoField('Resolved', (c) => Fmt.dateTime(c.resolvedAt)),
      InfoField('Created', (c) => Fmt.dateTime(c.createdAt), column: true),
    ],
    actions: [
      if (!isAdmin)
        ItemAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          visible: (c) => c.status == 'OPEN' || c.status == 'REJECTED',
          run: (context, c) => showAppForm(
            context,
            title: 'Edit complaint',
            fields: [
              FormFieldSpec('subject', 'Subject',
                  required: true, initial: c.subject),
              FormFieldSpec('description', 'Description',
                  type: FieldType.multiline,
                  required: true,
                  initial: c.description),
            ],
            onSubmit: (values, _) => api.update(
                ComplaintUpdateRequest.fromForm(
                    <String, dynamic>{...values, 'complaint_id': c.id})),
          ),
        ),
      if (isAdmin) ...[
        if (isSuper)
          ItemAction(
            label: 'Assign',
            icon: Icons.person_add_alt,
            run: (context, c) => showAppForm(
              context,
              title: 'Assign complaint',
              submitLabel: 'Assign',
              fields: [
                FormFieldSpec('assigned_to', 'Administrator',
                    type: FieldType.dropdown,
                    required: true,
                    loadOptions: lookup.administratorUsers),
              ],
              onSubmit: (values, _) => api.assign(
                  ComplaintAssignRequest.fromForm(
                      <String, dynamic>{...values, 'complaint_id': c.id})),
            ),
          )
        else if (myId != null)
          ItemAction(
            label: 'Assign to me',
            icon: Icons.person_add_alt,
            visible: (c) => c.assignedTo != myId,
            run: (context, c) => runAction(
                context,
                    () => api.assign(ComplaintAssignRequest(
                    complaintId: c.id, assignedTo: myId))),
          ),
        ItemAction(
          label: 'Update status',
          icon: Icons.swap_horiz,
          run: (context, c) => _showComplaintStatusDialog(
            context,
            complaint: c,
            onSubmit: api.updateStatus,
          ),
        ),
        ItemAction(
          label: 'Notify customer',
          icon: Icons.send_outlined,
          run: (context, c) =>
              sendNotificationForm(context, recipientId: c.customer),
        ),
      ],
      ItemAction(
        label: 'Delete',
        icon: Icons.delete_outline,
        danger: true,
        visible: (c) => c.status != 'RESOLVED' && c.status != 'CLOSED',
        run: (context, c) => confirmAndRun(context,
            title: 'Delete',
            message: 'Delete ${c.complaintNumber}?',
            danger: true,
            action: () => api.delete(c.id)),
      ),
    ],
    listActions: [
      if (context.isCaretaker)
        ListAction(
          'New complaint',
          Icons.add,
          (context) => showAppForm(
            context,
            title: 'New complaint',
            submitLabel: 'Submit',
            fields: [
              const FormFieldSpec('subject', 'Subject', required: true),
              const FormFieldSpec('description', 'What happened?',
                  type: FieldType.multiline, required: true),
              FormFieldSpec('category', 'Category',
                  type: FieldType.dropdown,
                  initial: 'OTHER',
                  options: choiceOptions(Choices.caretakerComplaintCategory)),
              FormFieldSpec('priority', 'Priority',
                  type: FieldType.dropdown,
                  initial: 'MEDIUM',
                  options: choiceOptions(Choices.priority)),
              FormFieldSpec('assignment_id', 'About which job (optional)',
                  type: FieldType.dropdown,
                  loadOptions: lookup.caretakerJobs),
            ],
            onSubmit: (values, _) =>
                api.create(ComplaintCreateRequest.fromForm(values)),
          ),
        )
      else if (!isAdmin)
        ListAction(
          'New complaint',
          Icons.add,
              (context) => showAppForm(
            context,
            title: 'New complaint',
            submitLabel: 'Submit',
            fields: [
              const FormFieldSpec('subject', 'Subject', required: true),
              const FormFieldSpec('description', 'Description',
                  type: FieldType.multiline, required: true),
              FormFieldSpec('category', 'Category',
                  type: FieldType.dropdown,
                  initial: 'OTHER',
                  options: choiceOptions(Choices.complaintCategory)),
              FormFieldSpec('priority', 'Priority',
                  type: FieldType.dropdown,
                  initial: 'MEDIUM',
                  options: choiceOptions(Choices.priority)),
              FormFieldSpec('assignment_id', 'Caretaker visit (optional)',
                  type: FieldType.dropdown,
                  loadOptions: lookup.myAssignments,
                  helper: 'Pick the visit if the complaint is about a caretaker.'),
              FormFieldSpec('equipment_request_id', 'Instrument (optional)',
                  type: FieldType.dropdown,
                  loadOptions: lookup.myEquipmentRequests,
                  helper: 'Pick the instrument if it is broken or missing.'),
            ],
            onSubmit: (values, _) =>
                api.create(ComplaintCreateRequest.fromForm(values)),
          ),
        ),
    ],
    filters: !isAdmin
        ? const []
        : [
      choiceFilter('Status', Choices.complaintStatus, api.byStatus),
      choiceFilter('Priority', Choices.priority, api.byPriority),
    ],
  );
}


Future<bool> _showComplaintStatusDialog(
    BuildContext context, {
      required ComplaintModel complaint,
      required Future<String> Function(ComplaintStatusRequest) onSubmit,
    }) async {
  final message = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ComplaintStatusDialog(
      complaint: complaint,
      onSubmit: onSubmit,
    ),
  );
  if (message == null) return false;
  if (context.mounted && message.isNotEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
  return true;
}

class _ComplaintStatusDialog extends StatefulWidget {
  const _ComplaintStatusDialog({
    required this.complaint,
    required this.onSubmit,
  });

  final ComplaintModel complaint;
  final Future<String> Function(ComplaintStatusRequest) onSubmit;

  @override
  State<_ComplaintStatusDialog> createState() => _ComplaintStatusDialogState();
}

class _ComplaintStatusDialogState extends State<_ComplaintStatusDialog> {
  static const _navy = Color(0xFF0A4F49);
  static const _blue = Color(0xFF0D726A);
  static const _border = Color(0xFFC2D4D2);
  static const _gold = Color(0xFFB7AA8E);
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _notes;
  String? _status;
  String? _error;
  Map<String, String> _fieldErrors = const {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _status = Choices.complaintStatus.contains(widget.complaint.status)
        ? widget.complaint.status
        : null;
    _notes = TextEditingController(text: widget.complaint.resolutionNotes ?? '');
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate() || _status == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
      _fieldErrors = const {};
    });
    try {
      final message = await widget.onSubmit(
        ComplaintStatusRequest.fromForm(<String, dynamic>{
          'complaint_id': widget.complaint.id,
          'status': _status!,
          'resolution_notes': _notes.text.trim(),
        }),
      );
      if (!mounted) return;
      Navigator.of(context).pop(message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
        _fieldErrors = error.fieldErrors;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  Widget _label(IconData icon, String label) => Row(
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: const Color(0xFFE7F1F0),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: _blue, size: 19),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          label,
          style: const TextStyle(
            color: _navy,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    ],
  );

  InputDecoration _decoration(String hint, {String? error}) => InputDecoration(
    hintText: tr(hint),
    errorText: tr(error),
    filled: true,
    fillColor: const Color(0xFFF6F9F9),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: _border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: _border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: _blue, width: 1.5),
    ),
  );

  Widget _header() => Container(
    padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF306D66), _navy, Color(0xFF18302D)],
      ),
    ),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFEBF3F2),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: Colors.white),
            boxShadow: const [
              BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 4)),
            ],
          ),
          child: const Icon(Icons.fact_check_outlined, color: _navy, size: 28),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'COMPLAINT MANAGEMENT',
                style: TextStyle(color: Color(0xFFD4E4E2), fontSize: 10, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 5),
              const Text(
                'Update Status',
                style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Manage complaint resolution',
                style: TextStyle(color: Color(0xFFE5EFEE), fontSize: 12),
              ),
              const SizedBox(height: 8),
              Container(width: 42, height: 3, decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(3))),
            ],
          ),
        ),
        IconButton(
          tooltip: tr('Close'),
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded, color: Colors.white),
        ),
      ],
    ),
  );

  Widget _actions() => Row(
    children: [
      Expanded(
        child: OutlinedButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          style: OutlinedButton.styleFrom(
            foregroundColor: _navy,
            backgroundColor: const Color(0xFFEDF6F5),
            side: const BorderSide(color: _border),
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Cancel'),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        flex: 2,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_blue, _navy]),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF2BAE9F), width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0x400A4F49), blurRadius: 8, offset: Offset(0, 4)),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white70,
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                side: const BorderSide(color: Colors.white),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
              ),
              icon: _saving
                  ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
                  : const Icon(Icons.check_circle_outline, size: 19),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(_saving ? 'Saving...' : 'Save Changes'),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _label(Icons.sync_alt_rounded, 'Complaint Status *'),
                      const SizedBox(height: 9),
                      DropdownButtonFormField<String>(
                        initialValue: _status,
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        borderRadius: BorderRadius.circular(13),
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _navy),
                        decoration: _decoration('Select status', error: _fieldErrors['status']),
                        items: [
                          for (final status in Choices.complaintStatus)
                            DropdownMenuItem<String>(
                              value: status,
                              child: Text(Fmt.label(status), style: const TextStyle(color: _navy)),
                            ),
                        ],
                        onChanged: _saving ? null : (value) => setState(() {
                          _status = value;
                          _fieldErrors = const {};
                          _error = null;
                        }),
                        validator: trValidator((value) => value == null ? 'Status is required' : null),
                      ),
                      const SizedBox(height: 18),
                      _label(Icons.comment_outlined, 'Resolution Notes'),
                      const SizedBox(height: 9),
                      TextFormField(
                        controller: _notes,
                        enabled: !_saving,
                        minLines: 4,
                        maxLines: 6,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: _decoration(
                          'Enter resolution details or additional notes...',
                          error: _fieldErrors['resolution_notes'],
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(_error!, style: const TextStyle(color: Color(0xFF854F4C))),
                      ],
                      const SizedBox(height: 16),
                      const Divider(color: Color(0xFFE0E9E8)),
                      const SizedBox(height: 8),
                      _actions(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
