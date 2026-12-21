import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/care_requests/care_request_model.dart';
import '../../models/payments/payment_model.dart';
import '../../models/request/assignment_requests.dart';
import '../../models/request/care_request_requests.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/cards/care_status_timeline.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'options.dart';
import 'notification_resources.dart';
import 'upi_pay.dart';
import 'assigned_caretakers.dart';
import 'prompts.dart';

/// Create (or edit [existing]) a care request as a customer.
Future<bool> careRequestForm(BuildContext context,
    {CareRequestModel? existing, int? serviceId, int? centerId}) {
  final services = context.services;
  final lookup = context.lookup;
  return showAppForm(
    context,
    title: existing == null ? 'New care request' : 'Edit care request',
    submitLabel: existing == null ? 'Submit request' : 'Save',
    fields: [
      FormFieldSpec('patient', 'Patient',
          type: FieldType.dropdown,
          required: true,
          initial: existing?.patient,
          loadOptions: lookup.patients,
          helper: 'Name, ladies/gents, age and doctor come from the patient. '
              'Edit them in Patients.'),
      FormFieldSpec('service', 'Service',
          type: FieldType.dropdown,
          required: true,
          initial: existing?.service ?? serviceId,
          loadOptions: lookup.careServices),
      FormFieldSpec('care_basis', 'Caretaker needed on',
          type: FieldType.dropdown,
          required: true,
          initial: existing?.careBasis ?? 'DAILY',
          options: careBasisOptions,
          helper: 'Weekly and monthly caretakers mark attendance every day.'),
      FormFieldSpec('care_location', 'Where will the patient stay?',
          type: FieldType.dropdown,
          required: true,
          initial: existing?.careLocation ??
              (centerId != null ? 'CENTER' : 'HOME'),
          options: careLocationOptions),
      FormFieldSpec('care_center', 'Caretaker center',
          type: FieldType.dropdown,
          dependsOn: 'care_location',
          initial: existing?.careCenter ?? centerId,
          loadOptions: lookup.careCenters,
          helper: 'Only for center stay. See Care Centers in the menu for '
              'facilities and rates.'),
      FormFieldSpec('preferred_date', 'Start date',
          type: FieldType.date,
          required: true,
          initial: existing?.preferredDate),
      FormFieldSpec('time_from', 'Time from',
          type: FieldType.time,
          initial: existing?.timeFrom ?? existing?.preferredTime),
      FormFieldSpec('time_to', 'Time to',
          type: FieldType.time, initial: existing?.timeTo),
      FormFieldSpec('duration_days', 'Number of days',
          type: FieldType.integer,
          required: true,
          initial: existing?.durationDays ?? 1,
          helper: 'Weekly = 7, monthly = 30. Total = service price x days.'),
      FormFieldSpec('meals_by', 'Caretaker food (jevan) given by',
          type: FieldType.dropdown,
          initial: existing?.mealsBy,
          options: providedByOptions),
      FormFieldSpec('accommodation_by', 'Caretaker stay (rahane) given by',
          type: FieldType.dropdown,
          initial: existing?.accommodationBy,
          options: providedByOptions),
      FormFieldSpec('medical_condition', 'Disease / medical condition',
          type: FieldType.multiline, initial: existing?.medicalCondition),
      FormFieldSpec('injury_details', 'Injury details',
          type: FieldType.multiline, initial: existing?.injuryDetails),
      FormFieldSpec('additional_requirements', 'Additional requirements',
          type: FieldType.multiline,
          initial: existing?.additionalRequirements),
    ],
    onSubmit: (values, _) async {
      final v = <String, dynamic>{
        ...values,
        // Older servers read the start time from preferred_time.
        'preferred_time': values['time_from'],
        if (values['care_location'] != 'CENTER') 'care_center': null,
      };
      final from = '${values['time_from'] ?? ''}';
      final to = '${values['time_to'] ?? ''}';
      if (from.isNotEmpty && to.isNotEmpty && from == to) {
        throw const ApiException('Time from and time to cannot be the same.');
      }
      if (values['care_location'] == 'CENTER' &&
          '${values['care_center'] ?? ''}'.isEmpty) {
        throw const ApiException('Choose a caretaker center.');
      }
      return existing == null
          ? services.careRequests.create(CareRequestCreateRequest.fromForm(v))
          : services.careRequests.update(CareRequestUpdateRequest.fromForm(
              <String, dynamic>{...v, 'request_id': existing.id}));
    },
  );
}

ResourceConfig<CareRequestModel> careRequestConfig(BuildContext context) {
  final services = context.services;
  final api = services.careRequests;
  final lookup = context.lookup;
  final isAdmin = context.isAdmin;

  // Requests that already have a pending or successful payment.
  final paid = <int>{};
  Future<List<CareRequestModel>> loadMine() async {
    final items = await api.mine();
    var payments = const <PaymentModel>[];
    try {
      payments = await services.payments.mine();
    } catch (_) {
      // Pay stays visible; the backend still blocks a second payment.
    }
    paid
      ..clear()
      ..addAll([
        for (final p in payments)
          if ((p.careRequestId ?? p.careRequest) != null &&
              (p.status == 'PENDING' || p.status == 'SUCCESS'))
            (p.careRequestId ?? p.careRequest)!,
      ]);
    return items;
  }
  final isCustomer = context.isCustomer;

  Future<bool> changeStatus(
      BuildContext context, CareRequestModel r, String status,
      {List<FormFieldSpec> fields = const []}) =>
      showAppForm(
        context,
        title: 'Set status: ${Fmt.label(status)}',
        submitLabel: 'Confirm',
        fields: fields,
        onSubmit: (values, _) => api.updateStatus(
            CareRequestStatusRequest.fromForm(<String, dynamic>{
              ...values,
              'request_id': r.id,
              'status': status,
            })),
      );

  return ResourceConfig<CareRequestModel>(
    title: isCustomer ? 'My Care Requests' : 'Care Requests',
    icon: Icons.assignment_outlined,
    load: isAdmin ? api.all : (isCustomer ? loadMine : api.mine),
    emptyMessage: 'No care requests yet.',
    titleOf: (r) => '${r.serviceName} - ${r.patientName}',
    subtitleOf: (r) =>
    'Preferred ${Fmt.date(r.preferredDate)}'
        '${isAdmin ? '\n${r.customerEmail}' : ''}',
    statusOf: (r) => r.status,
    fields: [
      InfoField('Customer', (r) => r.customerEmail, column: isAdmin),
      InfoField('Patient', (r) => r.patientName),
      InfoField('Ladies / gents',
          (r) => r.patientGender == null ? null : genderLabel(r.patientGender)),
      InfoField('Patient age',
          (r) => r.patientAge == null ? null : '${r.patientAge} yrs'),
      InfoField('Doctor', (r) => r.doctorName),
      InfoField('Service', (r) => r.serviceName),
      InfoField('Care basis', (r) => r.careBasis == null
          ? null : careBasisLabel(r.careBasis), column: true),
      InfoField('Patient stays', (r) => r.careLocation == null
          ? null
          : r.careLocation == 'CENTER'
              ? 'Center: ${r.careCenterName ?? '-'}'
              : careLocationLabel(r.careLocation)),
      InfoField('Address', (r) => r.addressDetails),
      InfoField('Start date', (r) => Fmt.date(r.preferredDate),
          column: true),
      InfoField('Time', (r) => r.timeFrom == null
          ? Fmt.time(r.preferredTime)
          : '${Fmt.time(r.timeFrom)} to ${Fmt.time(r.timeTo) ?? '-'}'),
      InfoField('Days', (r) => '${r.durationDays}', column: true),
      InfoField('Caretaker food by', (r) => r.mealsBy == null
          ? null : providedByLabel(r.mealsBy)),
      InfoField('Caretaker stay by', (r) => r.accommodationBy == null
          ? null : providedByLabel(r.accommodationBy)),
      InfoField('Amount', (r) => Fmt.money(r.estimatedAmount), column: true),
      InfoField('Payment', (r) => r.paymentStatus == null
          ? (paid.contains(r.id) ? 'Paid / waiting check' : 'Not paid')
          : paymentStatusLabel(r.paymentStatus), column: true),
      InfoField('Medical condition', (r) => r.medicalCondition),
      InfoField('Injury details', (r) => r.injuryDetails),
      InfoField('Requirements', (r) => r.additionalRequirements),
      InfoField('Admin notes', (r) => r.adminNotes),
      InfoField('Rejection reason', (r) => r.rejectionReason),
      InfoField('Created', (r) => Fmt.dateTime(r.createdAt), column: true),
    ],
    extra: (context, r) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CareStatusTimeline(status: r.status),
        if (isCustomer && r.caretakers.isNotEmpty)
          AssignedCaretakersCard(request: r),
      ],
    ),
    actions: [
      if (isCustomer) ...[
        ItemAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          visible: (r) => r.status == 'PENDING',
          run: (context, r) => careRequestForm(context, existing: r),
        ),
        ItemAction(
          label: 'Pay',
          icon: Icons.payments_outlined,
          visible: (r) =>
              r.status != 'CANCELLED' &&
              r.status != 'REJECTED' &&
              !paid.contains(r.id),
          run: (context, r) => showUpiPaySheet(context,
              careRequestId: r.id,
              amount: r.estimatedAmount,
              title: '${r.serviceName} - ${r.patientName}'),
        ),
        ItemAction(
          label: 'Cancel request',
          icon: Icons.cancel_outlined,
          danger: true,
          visible: (r) => r.status == 'PENDING' || r.status == 'REVIEWING',
          run: (context, r) => confirmAndRun(context,
              title: 'Cancel request',
              message: 'Cancel this care request?',
              danger: true,
              action: () => api.cancel(r.id)),
        ),
      ],
      if (isAdmin) ...[
        ItemAction(
          label: 'Mark reviewing',
          icon: Icons.visibility_outlined,
          visible: (r) => r.status == 'PENDING',
          run: (context, r) => runAction(
              context,
                  () => api.updateStatus(CareRequestStatusRequest(
                  requestId: r.id, status: 'REVIEWING'))),
        ),
        ItemAction(
          label: 'Approve',
          icon: Icons.check_circle_outline,
          visible: (r) => r.status == 'PENDING' || r.status == 'REVIEWING',
          run: (context, r) => changeStatus(context, r, 'APPROVED', fields: [
            FormFieldSpec('admin_notes', 'Admin notes',
                type: FieldType.multiline,
                initial: r.adminNotes.isEmpty ? null : r.adminNotes),
          ]),
        ),
        ItemAction(
          label: 'Reject',
          icon: Icons.block,
          danger: true,
          visible: (r) =>
              const ['PENDING', 'REVIEWING', 'APPROVED'].contains(r.status),
          run: (context, r) =>
              changeStatus(context, r, 'REJECTED', fields: const [
                FormFieldSpec('rejection_reason', 'Reason',
                    type: FieldType.multiline, required: true),
              ]),
        ),
        ItemAction(
          label: 'Assign caretaker',
          icon: Icons.person_add_alt,
          visible: (r) => r.status == 'APPROVED',
          run: (context, r) => _showAssignCaretaker(
            context,
            requestId: r.id,
            loadCaretakers: () => lookup.caretakerUsers(<String, dynamic>{}),
            submit: services.assignments.create,
          ),
        ),
        ItemAction(
          label: 'Change status',
          icon: Icons.swap_horiz,
          run: (context, r) => _showChangeCareRequestStatus(
            context,
            request: r,
            submit: api.updateStatus,
          ),
        ),
        ItemAction(
          label: 'Notify customer',
          icon: Icons.send_outlined,
          run: (context, r) =>
              sendNotificationForm(context, recipientId: r.customer),
        ),
      ],
    ],
    listActions: [
      if (isCustomer) ListAction('New request', Icons.add, careRequestForm),
    ],
    filters: !isAdmin
        ? const []
        : [
      ListFilter<CareRequestModel>('Status', (context) async {
        final status = await showCareRequestStatusSheet(context);
        if (status == null) return null;
        return () => api.byStatus(status);
      }),
      dateRangeFilter('Created between', api.byDate),
      valueFilter(
        'Server search',
        const FormFieldSpec('search', 'Search text', required: true),
            (value) => api.search('$value'),
      ),
    ],
  );
}

Future<bool> _showAssignCaretaker(
    BuildContext context, {
      required int requestId,
      required Future<List<Option>> Function() loadCaretakers,
      required Future<String> Function(AssignmentCreateRequest) submit,
    }) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AssignCaretakerDialog(
      loadCaretakers: loadCaretakers,
      onAssign: (caretaker, notes) => submit(
        AssignmentCreateRequest.fromForm(<String, dynamic>{
          'care_request': requestId,
          'caretaker': caretaker,
          if (notes.isNotEmpty) 'admin_notes': notes,
        }),
      ),
    ),
  );
  if (message == null) return false;
  if (messenger.mounted && message.isNotEmpty) {
    showSnack(messenger, message);
  }
  return true;
}

class _AssignCaretakerDialog extends StatefulWidget {
  const _AssignCaretakerDialog({
    required this.loadCaretakers,
    required this.onAssign,
  });

  final Future<List<Option>> Function() loadCaretakers;
  final Future<String> Function(Object caretaker, String notes) onAssign;

  @override
  State<_AssignCaretakerDialog> createState() => _AssignCaretakerDialogState();
}

class _AssignCaretakerDialogState extends State<_AssignCaretakerDialog> {
  static const _navy = Color(0xFF24544F);
  static const _teal = Color(0xFF22534D);

  final _notes = TextEditingController();
  late Future<List<Option>> _caretakers;
  Object? _caretaker;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _caretakers = widget.loadCaretakers();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _assign() async {
    final caretaker = _caretaker;
    if (_saving || caretaker == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final message = await widget.onAssign(caretaker, _notes.text.trim());
      if (mounted) Navigator.of(context).pop(message);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException ? error.message : 'Something went wrong.';
      });
    }
  }

  void _close() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        alignment: Alignment.center,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        constraints: const BoxConstraints(maxWidth: 460),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        scrollable: true,
        title: Row(
          children: [
            const Icon(Icons.person_add_alt_rounded, color: _teal),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('Assign caretaker', style: TextStyle(color: _navy)),
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: _saving ? null : _close,
              icon: const Icon(Icons.close_rounded, color: _navy),
            ),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FutureBuilder<List<Option>>(
                future: _caretakers,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Loading caretakers…'),
                        SizedBox(height: 8),
                        LinearProgressIndicator(),
                      ],
                    );
                  }
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(error is ApiException ? error.message : 'Could not load caretakers.'),
                        TextButton(
                          onPressed: () => setState(() {
                            _caretaker = null;
                            _caretakers = widget.loadCaretakers();
                          }),
                          child: const Text('Retry'),
                        ),
                      ],
                    );
                  }
                  final caretakers = snapshot.data ?? const <Option>[];
                  if (caretakers.isEmpty) {
                    return const Text('No active caretakers found.');
                  }

                  return DropdownButtonFormField<Object>(
                    initialValue: _caretaker,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Caretaker *',
                      border: OutlineInputBorder(),
                    ),
                    hint: const Text('Select caretaker'),
                    items: [
                      for (final option in caretakers)
                        DropdownMenuItem<Object>(
                          value: option.value,
                          child: Text(option.label, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => setState(() {
                      _caretaker = value;
                      _error = null;
                    }),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _notes,
                enabled: !_saving,
                minLines: 2,
                maxLines: 4,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  labelText: 'Admin notes (optional)',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: _saving ? null : _close,
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _teal),
            onPressed: _saving || _caretaker == null ? null : _assign,
            child: _saving
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Text('Assign caretaker'),
          ),
        ],
      ),
    );
  }
}

Future<bool> _showChangeCareRequestStatus(
    BuildContext context, {
      required CareRequestModel request,
      required Future<String> Function(CareRequestStatusRequest) submit,
    }) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 520),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (_) => _ChangeCareRequestStatusSheet(
      currentStatus: request.status,
      onSave: (status, notes) => submit(
        CareRequestStatusRequest.fromForm(<String, dynamic>{
          'request_id': request.id,
          'status': status,
          if (notes.isNotEmpty) 'admin_notes': notes,
        }),
      ),
    ),
  );
  if (message == null) return false;
  if (messenger.mounted && message.isNotEmpty) {
    showSnack(messenger, message);
  }
  return true;
}

class _ChangeCareRequestStatusSheet extends StatefulWidget {
  const _ChangeCareRequestStatusSheet({
    required this.currentStatus,
    required this.onSave,
  });

  final String currentStatus;
  final Future<String> Function(String status, String notes) onSave;

  @override
  State<_ChangeCareRequestStatusSheet> createState() =>
      _ChangeCareRequestStatusSheetState();
}

class _ChangeCareRequestStatusSheetState
    extends State<_ChangeCareRequestStatusSheet> {
  static const _navy = Color(0xFF24544F);
  static const _teal = Color(0xFF22534D);
  static const _orange = Color(0xFF856146);

  final _formKey = GlobalKey<FormState>();
  final _notes = TextEditingController();
  String? _status;
  String? _statusError;
  String? _notesError;
  String? _saveError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (Choices.careRequestStatus.contains(widget.currentStatus)) {
      _status = widget.currentStatus;
    }
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
      _statusError = null;
      _notesError = null;
      _saveError = null;
    });

    try {
      final message = await widget.onSave(_status!, _notes.text.trim());
      if (mounted) Navigator.of(context).pop(message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _statusError = error.fieldErrors['status'];
        _notesError = error.fieldErrors['admin_notes'];
        _saveError = error.fieldErrors.keys.any(
              (key) => key != 'status' && key != 'admin_notes',
        ) || error.fieldErrors.isEmpty
            ? error.message
            : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = 'Something went wrong.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return PopScope(
      canPop: !_saving,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 12),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Change status',
                          style: textTheme.titleLarge?.copyWith(
                            color: _navy,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                        onPressed: _saving ? null : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, color: _navy),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Current status', style: textTheme.titleSmall),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: StatusChip(widget.currentStatus),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  DropdownButtonFormField<String>(
                    initialValue: _status,
                    isExpanded: true,
                    decoration: InputDecoration(
                      label: const Text.rich(
                        TextSpan(children: [
                          TextSpan(text: 'New status'),
                          TextSpan(text: ' *', style: TextStyle(color: _orange)),
                        ]),
                      ),
                      border: const OutlineInputBorder(),
                      errorText: _statusError,
                    ),
                    items: [
                      for (final status in Choices.careRequestStatus)
                        DropdownMenuItem(
                          value: status,
                          child: Text(Fmt.label(status)),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => setState(() {
                      _status = value;
                      _statusError = null;
                      _saveError = null;
                    }),
                    validator: (value) => value == null ? 'Select a status.' : null,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This updates the request status only. '
                        'The related assignment is unchanged.',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _notes,
                    enabled: !_saving,
                    minLines: 2,
                    maxLines: 3,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      labelText: 'Admin notes (optional)',
                      alignLabelWithHint: true,
                      border: const OutlineInputBorder(),
                      errorText: _notesError,
                    ),
                    onChanged: (_) {
                      if (_notesError != null || _saveError != null) {
                        setState(() {
                          _notesError = null;
                          _saveError = null;
                        });
                      }
                    },
                  ),
                  if (_saveError != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _saveError!,
                        style: textTheme.bodySmall?.copyWith(color: Colors.red.shade800),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _saving ? null : () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: _teal),
                          onPressed: _saving ? null : _save,
                          child: _saving
                              ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                              : const Text('Save status', textAlign: TextAlign.center),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<String?> showCareRequestStatusSheet(
    BuildContext context, {
      String? selectedStatus,
    }) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    constraints: BoxConstraints(
      maxWidth: 480,
      maxHeight: MediaQuery.sizeOf(context).height * .86,
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _CareStatusSheet(selectedStatus: selectedStatus),
  );
}

class _CareStatusSheet extends StatelessWidget {
  const _CareStatusSheet({required this.selectedStatus});

  final String? selectedStatus;

  static const _appearance = <String, (IconData, Color)>{
    'PENDING': (Icons.schedule_rounded, Color(0xFF81633C)),
    'REVIEWING': (Icons.search_rounded, AppColors.primaryDark),
    'APPROVED': (Icons.verified_outlined, AppColors.success),
    'ASSIGNED': (Icons.person_outline_rounded, AppColors.primaryDark),
    'IN_PROGRESS': (Icons.timelapse_rounded, Color(0xFF62AEA4)),
    'COMPLETED': (Icons.done_all_rounded, AppColors.success),
    'CANCELLED': (Icons.remove_circle_outline, AppColors.textMuted),
    'REJECTED': (Icons.cancel_outlined, AppColors.danger),
  };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: Text(
                      'Filter by status',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final status in Choices.careRequestStatus) ...[
              _statusTile(context, status),
              if (status != Choices.careRequestStatus.last)
                const Divider(height: 1, color: AppColors.tonal),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusTile(BuildContext context, String status) {
    final selected = status == selectedStatus;
    final (icon, color) =
        _appearance[status] ?? (Icons.flag_outlined, AppColors.primaryDark);

    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      minTileHeight: 52,
      selected: selected,
      selectedTileColor: AppColors.tonal,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .11),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: color),
      ),
      title: Text(
        Fmt.label(status),
        style: const TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: selected
          ? const Icon(Icons.check_rounded, color: AppColors.primaryDark)
          : null,
      onTap: () => Navigator.pop(context, status),
    );
  }
}

