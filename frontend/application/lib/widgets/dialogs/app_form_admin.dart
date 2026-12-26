import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../api/upload_file.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../utils/upload_picker.dart';
import '../app_bars/page_header.dart';
import '../buttons/primary_button.dart';
import '../text_fields/form_field_spec.dart';
import '../simple/motion.dart';
import '../simple/simple_design.dart' show IconTile;
import 'dialogs.dart';

typedef FormSubmit = Future<String> Function(Json values, UploadFile? file);

/// Opens a full screen form.
/// Returns true when it was submitted successfully.
Future<bool> showAppForm(
    BuildContext context, {
      required String title,
      required List<FormFieldSpec> fields,
      required FormSubmit onSubmit,
      String submitLabel = 'Save',
    }) async {
  final messenger = ScaffoldMessenger.of(context);
  if (title.trim().toLowerCase() == 'edit assignment') {
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => AppForm(
        title: title,
        fields: fields,
        onSubmit: onSubmit,
        submitLabel: 'Save changes',
      ),
    );
    if (message == null) return false;
    if (message.isNotEmpty) showSnack(messenger, message);
    return true;
  }
  final message = await Navigator.push<String>(
    context,
    MaterialPageRoute<String>(
      fullscreenDialog: true,
      builder: (_) => AppForm(
        title: title,
        fields: fields,
        onSubmit: onSubmit,
        submitLabel: submitLabel,
      ),
    ),
  );
  if (message == null) return false;
  if (message.isNotEmpty) showSnack(messenger, message);
  return true;
}

class AppForm extends StatefulWidget {
  const AppForm({
    super.key,
    required this.title,
    required this.fields,
    required this.onSubmit,
    required this.submitLabel,
  });

  final String title;
  final List<FormFieldSpec> fields;
  final FormSubmit onSubmit;
  final String submitLabel;

  @override
  State<AppForm> createState() => _AppFormState();
}

class _AppFormState extends State<AppForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _text = {};
  final Json _values = <String, dynamic>{};
  final Map<String, List<Option>> _options = {};
  final Map<String, String> _optionErrors = {};
  final Map<String, int> _generation = {};
  final Map<String, AutoFill> _fillNotes = {};
  int _fillToken = 0;
  Map<String, String> _serverErrors = {};
  String? _error;
  UploadFile? _file;
  bool _busy = false;
  bool get _notification => widget.title.trim().toLowerCase() == 'send notification';
  bool get _editCaretaker => widget.title.trim().toLowerCase() == 'edit caretaker';
  final Set<int> _openCaretakerSections = {0};
  Json? _sent;
  String _successMessage = '';
  DateTime? _sentAt;


  @override
  void initState() {
    super.initState();
    for (final field in widget.fields) {
      final initial = field.initial;
      switch (field.type) {
        case FieldType.dropdown:
          _values[field.name] = initial;
          break;
        case FieldType.toggle:
          _values[field.name] = initial == true;
          break;
        case FieldType.file:
        case FieldType.image:
          break;
        default:
          _values[field.name] = initial;
          _text[field.name] =
              TextEditingController(text: _display(field.type, initial));
      }
    }
    for (final field in widget.fields) {
      if (field.loadOptions != null) _loadOptions(field);
    }
  }

  @override
  void dispose() {
    for (final controller in _text.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _display(FieldType type, Object? value) {
    if (value == null) return '';
    if (value is List) return value.join('\n');
    final text = '$value';
    if (type == FieldType.time) return Fmt.time(text) ?? '';
    if (type == FieldType.dateTime) return Fmt.dateTime(text) ?? '';
    return text;
  }

  Future<void> _loadOptions(FormFieldSpec field) async {
    setState(() {
      _options.remove(field.name);
      _optionErrors.remove(field.name);
    });
    final parent = field.dependsOn;
    final parentValue = parent == null ? null : _values[parent];
    if (parent != null && parentValue == null && !field.loadWithoutParent) {
      setState(() => _options[field.name] = <Option>[]);
      return;
    }
    try {
      final options = await field.loadOptions!(<String, dynamic>{
        ..._values,
        for (final e in _text.entries)
          if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim(),
      });
      // Ignore a late answer for an older parent value.
      if (!mounted || (parent != null && _values[parent] != parentValue)) return;
      setState(() => _options[field.name] = options);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _options[field.name] = <Option>[];
        _optionErrors[field.name] =
        error is ApiException ? error.message : 'Could not load the list.';
      });
    }
  }

  /// Runs the field's autofill and puts its answer into the form.
  Future<void> _autofill(FormFieldSpec field, String text) async {
    final token = ++_fillToken;
    final values = <String, dynamic>{
      ..._values,
      for (final e in _text.entries) e.key: e.value.text.trim(),
    };
    AutoFill? fill;
    try {
      fill = await field.autofill!(text.trim(), values);
    } catch (error) {
      fill = AutoFill(
          message: error is ApiException ? error.message : 'Could not look up.',
          error: true);
    }
    if (!mounted || token != _fillToken) return;
    final result = fill;
    setState(() {
      if (result == null) {
        _fillNotes.remove(field.name);
        return;
      }
      if (result.message != null) {
        _fillNotes[field.name] = result;
      } else {
        _fillNotes.remove(field.name);
      }
      result.options.forEach((name, list) {
        _options[name] = list;
        _optionErrors.remove(name);
        _generation[name] = (_generation[name] ?? 0) + 1;
      });
      result.values.forEach((name, value) {
        final controller = _text[name];
        if (controller != null) {
          controller.text = value == null ? '' : '$value';
        } else {
          _generation[name] = (_generation[name] ?? 0) + 1;
        }
        _values[name] = value;
      });
    });
    // Reload the lists of filled dropdowns (e.g. districts of the new
    // state) unless the answer brought its own list.
    for (final f in widget.fields) {
      if (result != null &&
          result.values.containsKey(f.name) &&
          !result.options.containsKey(f.name) &&
          f.loadOptions != null) {
        _loadOptions(f);
      }
    }
  }

  void _select(String name, Object? value) {
    setState(() => _values[name] = value);
    _reloadChildren(name);
  }

  void _reloadChildren(String parent) {
    for (final child in widget.fields.where((f) => f.dependsOn == parent)) {
      setState(() {
        _values[child.name] = null;
        _generation[child.name] = (_generation[child.name] ?? 0) + 1;
      });
      _loadOptions(child);
      _reloadChildren(child.name);
    }
  }

  Json _collect() {
    final result = <String, dynamic>{};
    for (final field in widget.fields) {
      final name = field.name;
      switch (field.type) {
        case FieldType.file:
        case FieldType.image:
          break;
        case FieldType.dropdown:
          if (_values[name] != null) result[name] = _values[name];
          break;
        case FieldType.toggle:
          result[name] = _values[name] == true;
          break;
        case FieldType.date:
        case FieldType.time:
          final text = _text[name]!.text.trim();
          if (text.isNotEmpty) {
            result[name] = field.type == FieldType.time ? '$text:00' : text;
          }
          break;
        case FieldType.dateTime:
        // Holds the API value; the controller only shows it.
          if (_values[name] != null && _text[name]!.text.isNotEmpty) {
            result[name] = _values[name];
          }
          break;
        case FieldType.integer:
          final number = int.tryParse(_text[name]!.text.trim());
          if (number != null) result[name] = number;
          break;
        case FieldType.tags:
          final lines = _text[name]!
              .text
              .split('\n')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (lines.isNotEmpty || field.initial != null) result[name] = lines;
          break;
        case FieldType.password:
          if (_text[name]!.text.isNotEmpty) result[name] = _text[name]!.text;
          break;
        case FieldType.text:
        case FieldType.multiline:
          final text = _text[name]!.text.trim();
          // An emptied optional text is sent as "" so it can be cleared.
          final hadValue = field.initial != null && '${field.initial}'.isNotEmpty;
          if (text.isNotEmpty || hadValue) result[name] = text;
          break;
        case FieldType.email:
        case FieldType.phone:
        case FieldType.decimal:
          final text = _text[name]!.text.trim();
          if (text.isNotEmpty) result[name] = text;
          break;
      }
    }
    return result;
  }

  Future<void> _submit() async {
    setState(() {
      _serverErrors = {};
      _error = null;
    });
    if (!_formKey.currentState!.validate()) {
      if (_editCaretaker) setState(() => _openCaretakerSections.addAll([0, 1, 2, 3, 4]));
      return;
    }
    final needsFile = widget.fields.any((f) =>
    (f.type == FieldType.file || f.type == FieldType.image) && f.required);
    if (needsFile && _file == null) {
      setState(() => _error = 'Please choose a file.');
      return;
    }
    setState(() => _busy = true);
    try {
      final values = _collect();
      final message = await widget.onSubmit(values, _file);
      if (!mounted) return;
      if (_notification) {
        setState(() {
          _sent = values;
          _sentAt = DateTime.now();
          _successMessage = message;
          _busy = false;
        });
      } else {
        Navigator.pop(context, message);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _serverErrors = error.fieldErrors;
        if (_editCaretaker) _openCaretakerSections.addAll([0, 1, 2, 3, 4]);
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Something went wrong.';
      });
    }
  }

  String? _validate(FormFieldSpec field, String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) {
      return field.required ? '${field.label} is required' : null;
    }
    if (field.validator != null) return field.validator!(value);
    switch (field.type) {
      case FieldType.email:
        return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)
            ? null
            : 'Enter a valid email';
      case FieldType.integer:
        return int.tryParse(value) == null ? 'Enter a whole number' : null;
      case FieldType.decimal:
        return double.tryParse(value) == null ? 'Enter a number' : null;
      default:
        return null;
    }
  }

  Future<void> _pickDate(FormFieldSpec field) async {
    final current = DateTime.tryParse(_text[field.name]!.text);
    final today = DateUtils.dateOnly(DateTime.now());
    final first = field.noPast ? today : DateTime(1900);
    var initial = current ?? today;
    if (initial.isBefore(first)) initial = first;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(2100),
    );
    if (picked != null) _text[field.name]!.text = Fmt.apiDate(picked);
  }

  Future<void> _pickTime(FormFieldSpec field) async {
    final parts = _text[field.name]!.text.split(':');
    final initial = parts.length >= 2
        ? TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 9,
        minute: int.tryParse(parts[1]) ?? 0)
        : const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      _text[field.name]!.text = '${Fmt.two(picked.hour)}:${Fmt.two(picked.minute)}';
    }
  }

  Future<void> _pickDateTime(FormFieldSpec field) async {
    final current =
        DateTime.tryParse('${_values[field.name] ?? ''}')?.toLocal() ??
            DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(current));
    if (time == null) return;
    // UTC keeps the moment correct whatever the server time zone is.
    final value =
    DateTime(date.year, date.month, date.day, time.hour, time.minute)
        .toUtc()
        .toIso8601String();
    _values[field.name] = value;
    _text[field.name]!.text = Fmt.dateTime(value) ?? '';
  }

  InputDecoration _decoration(FormFieldSpec field, {Widget? suffix}) =>
      InputDecoration(
        hintText: tr(_notification
            ? (field.name == 'message' ? 'Type your message here...' : field.label)
            : _hint(field)),
        filled: _notification ? true : null,
        fillColor: _notification ? Colors.white : null,
        border: _notification ? OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFD3E8E5))) : null,
        helperText: tr(_fillNotes[field.name] != null &&
                !_fillNotes[field.name]!.error
            ? _fillNotes[field.name]!.message
            : field.helper),
        helperMaxLines: 3,
        errorText: tr(_serverErrors[field.name] ??
            (_fillNotes[field.name]?.error == true
                ? _fillNotes[field.name]!.message
                : null)),
        errorMaxLines: 4,
        suffixIcon: suffix,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      );

  String _hint(FormFieldSpec field) {
    final label = field.label.toLowerCase();
    return switch (field.type) {
      FieldType.dropdown => 'Select $label',
      FieldType.date => 'Select date',
      FieldType.time => 'Select time',
      FieldType.dateTime => 'Select date and time',
      _ => 'Enter $label',
    };
  }

  /// Teal icon for a field, picked from its name and type.
  IconData _iconFor(FormFieldSpec field) {
    final n = field.name.toLowerCase();
    bool has(String part) => n.contains(part);
    if (has('patient')) return Icons.person_rounded;
    if (has('condition') || has('medical') || has('health')) {
      return Icons.monitor_heart_outlined;
    }
    if (has('service') || has('category') || has('plan')) {
      return Icons.medical_services_rounded;
    }
    if (has('address') || has('location') || has('city')) {
      return Icons.home_rounded;
    }
    if (has('email')) return Icons.mail_outline_rounded;
    if (has('phone') || has('mobile')) return Icons.call_outlined;
    if (has('amount') || has('price') || has('fee')) {
      return Icons.currency_rupee_rounded;
    }
    if (has('name')) return Icons.person_outline_rounded;
    if (field.type != FieldType.date &&
        field.type != FieldType.dateTime &&
        field.type != FieldType.time) {
      final guess = iconForLabel('${field.name} ${field.label}');
      if (guess != Icons.label_outline_rounded) return guess;
    }
    return switch (field.type) {
      FieldType.date || FieldType.dateTime => Icons.calendar_month_rounded,
      FieldType.time => Icons.schedule_rounded,
      FieldType.file || FieldType.image => Icons.upload_file_rounded,
      FieldType.multiline || FieldType.tags => Icons.notes_rounded,
      FieldType.dropdown => Icons.list_alt_rounded,
      FieldType.password => Icons.lock_outline_rounded,
      _ => Icons.edit_note_rounded,
    };
  }

  /// A field with its label above it and a small colourful icon before
  /// the label. [index] picks the colour so neighbouring fields differ.
  Widget _labelled(FormFieldSpec field, int index) {
    if (field.type == FieldType.toggle) return _build(field);
    final color = Accents.all[index % Accents.all.length];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconTile(_iconFor(field), size: 26, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: field.label),
                  if (field.required)
                    const TextSpan(
                        text: ' *',
                        style: TextStyle(color: AppColors.danger)),
                ]),
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: AppColors.text),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _build(field),
      ],
    );
  }

  Widget _build(FormFieldSpec field) {
    switch (field.type) {
      case FieldType.toggle:
        return Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(field.label),
            subtitle: field.helper == null ? null : Text(field.helper!),
            value: _values[field.name] == true,
            onChanged: (v) => setState(() => _values[field.name] = v),
          ),
        );
      case FieldType.file:
      case FieldType.image:
        return OutlinedButton.icon(
          icon: const Icon(Icons.upload_file),
          label: Text(
            _file?.toString() ??
                '${field.label}${field.required ? ' *' : ''} (max 2.5 MB)',
            overflow: TextOverflow.ellipsis,
          ),
          onPressed: () async {
            final file = await pickUpload(context,
                imageOnly: field.type == FieldType.image);
            if (file != null && mounted) setState(() => _file = file);
          },
        );
      case FieldType.dropdown:
        return _dropdown(field);
      case FieldType.date:
      case FieldType.time:
      case FieldType.dateTime:
        return TextFormField(
          controller: _text[field.name],
          readOnly: true,
          decoration: _decoration(
            field,
            suffix: Icon(field.type == FieldType.time
                ? Icons.schedule
                : Icons.calendar_today_outlined),
          ),
          validator: trValidator((v) => (v ?? '').isEmpty
              ? (field.required ? '${field.label} is required' : null)
              : field.validator?.call(v!)),
          onTap: () {
            if (field.type == FieldType.date) {
              _pickDate(field);
            } else if (field.type == FieldType.time) {
              _pickTime(field);
            } else {
              _pickDateTime(field);
            }
          },
        );
      default:
        final multi = field.type == FieldType.multiline ||
            field.type == FieldType.tags;
        return TextFormField(
          controller: _text[field.name],
          obscureText: field.type == FieldType.password,
          minLines: multi ? 3 : 1,
          maxLines: multi ? 6 : 1,
          inputFormatters: field.formatters,
          maxLength: field.maxLength,
          keyboardType: switch (field.type) {
            FieldType.email => TextInputType.emailAddress,
            FieldType.phone => TextInputType.phone,
            FieldType.integer => TextInputType.number,
            FieldType.decimal =>
            const TextInputType.numberWithOptions(decimal: true),
            FieldType.multiline || FieldType.tags => TextInputType.multiline,
            _ => TextInputType.text,
          },
          decoration: _decoration(field),
          onChanged: _notification && field.name == 'message'
              ? (_) => setState(() {})
              : field.autofill == null
                  ? null
                  : (v) => _autofill(field, v),
          validator: trValidator((v) => _validate(field, v)),
        );
    }
  }

  Widget _dropdown(FormFieldSpec field) {
    final loaded = field.loadOptions == null
        ? (field.options ?? <Option>[])
        : _options[field.name];
    if (loaded == null) {
      return InputDecorator(
        decoration: _decoration(field),
        child: const Text('Loading...'),
      );
    }
    final value = _values[field.name];
    final items = <Option>[
      ...loaded,
      if (value != null && !loaded.any((o) => o.value == value))
        Option(value, 'Selected'),
    ];
    return DropdownButtonFormField<Object>(
      key: ValueKey<String>(
          '${field.name}-${_generation[field.name] ?? 0}-${items.length}'),
      initialValue: value,
      isExpanded: true,
      decoration: _decoration(
        field,
        suffix: !field.required && value != null
            ? IconButton(
          icon: const Icon(Icons.clear, size: 18),
          onPressed: () {
            _generation[field.name] =
                (_generation[field.name] ?? 0) + 1;
            _select(field.name, null);
          },
        )
            : null,
      ).copyWith(
          errorText: tr(_serverErrors[field.name] ?? _optionErrors[field.name])),
      items: [
        for (final option in items)
          DropdownMenuItem<Object>(
            value: option.value,
            child: Text(option.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      validator: trValidator((v) =>
      field.required && v == null ? '${field.label} is required' : null),
      onChanged: (v) => _select(field.name, v),
    );
  }

  Widget _notificationField(FormFieldSpec field) {
    final icon = switch (field.name) {
      'recipient_id' => Icons.person_outline,
      'title' => Icons.description_outlined,
      'message' => Icons.chat_bubble_outline,
      'notification_type' => Icons.label_outline,
      _ => Icons.tag,
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [Icon(icon, color: AppColors.primary, size: 21),
        const SizedBox(width: 10),
        Expanded(child: Text('${field.label}${field.required ? ' *' : ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))) ]),
      const SizedBox(height: 8),
      _build(field),
      if (field.name == 'message') Padding(padding: const EdgeInsets.only(top: 5), child: Text('${_text[field.name]?.text.length ?? 0} characters', textAlign: TextAlign.end, style: const TextStyle(fontSize: 12))),
      const SizedBox(height: 18),
    ]);
  }

  Widget _successScreen() {
    final values = _sent!;
    final type = values['notification_type'];
    String typeLabel = '${type ?? '-'}';
    for (final field in widget.fields) {
      if (field.name == 'notification_type') {
        for (final option in field.options ?? <Option>[]) {
          if (option.value == type) typeLabel = option.label;
        }
      }
    }
    final details = <String, String>{
      'Recipient User ID': '${values['recipient_id'] ?? '-'}',
      'Title': '${values['title'] ?? '-'}',
      'Message': '${values['message'] ?? '-'}',
      'Type': typeLabel,
      'Reference ID': '${values['reference_id'] ?? '-'}',
      'Sent On': Fmt.dateTime(_sentAt!.toIso8601String()) ?? '-',
    };
    return PopScope<String>(canPop: false, onPopInvokedWithResult: (didPop, result) { if (!didPop) Navigator.pop(context, _successMessage); }, child: Scaffold(
      backgroundColor: const Color(0xFFEDF6F5),
      appBar: PageAppBar('Notification Sent'),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
        const SizedBox(height: 24),
        Center(child: Stack(clipBehavior: Clip.none, children: [
          Container(width: 132, height: 132, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFDCEFEC)), child: const Icon(Icons.send_rounded, size: 76, color: AppColors.primary)),
          const Positioned(right: 0, bottom: 0, child: CircleAvatar(backgroundColor: Color(0xFF55926B), child: Icon(Icons.check, color: Colors.white))),
        ])),
        const SizedBox(height: 24),
        const Text('Notification Sent Successfully!', textAlign: TextAlign.center, style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        const Text('Your message has been sent to the selected recipient.', textAlign: TextAlign.center),
        const SizedBox(height: 24),
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFEFF5F4), borderRadius: BorderRadius.circular(12)), child: const Text('Notification Details', style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w800, fontSize: 17))),
          for (final entry in details.entries) ...[
            Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w600))), const SizedBox(width: 12), Expanded(child: Text(entry.value, textAlign: TextAlign.end))])),
            const Divider(height: 1),
          ],
        ])),
        const SizedBox(height: 24),
        PrimaryButton(label: 'Send Another', busy: false, onPressed: () {
          setState(() {
            _sent = null;
            _error = null;
            _serverErrors = {};
            for (final field in widget.fields) {
              _values[field.name] = field.initial;
              _text[field.name]?.text = _display(field.type, field.initial);
              _generation[field.name] = (_generation[field.name] ?? 0) + 1;
            }
          });
        }),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: () => Navigator.pop(context, _successMessage), icon: const Icon(Icons.arrow_back_rounded), label: const Text('Back to Notifications')),
      ])),
    ));
  }

  Widget _editAssignmentSheet(BuildContext context) {
    const navy = Color(0xFF0A4F49);
    const blue = Color(0xFF0D726A);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return PopScope(
      canPop: !_busy,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.only(bottom: keyboard),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: Container(width: 40, height: 4,
                      decoration: BoxDecoration(color: const Color(0xFFADBBB9),
                          borderRadius: BorderRadius.circular(8)))),
                  const SizedBox(height: 16),
                  Row(children: [
                    Container(width: 48, height: 48,
                        decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [blue, navy],
                                begin: Alignment.topLeft, end: Alignment.bottomRight),
                            borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.edit_outlined, color: Colors.white)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.title, style: const TextStyle(color: navy,
                              fontSize: 19, fontWeight: FontWeight.w700)),
                          const Text('Update assignment information',
                              style: TextStyle(color: Color(0xFF6D7E7C), fontSize: 12)),
                        ])),
                  ]),
                  const SizedBox(height: 24),
                  for (final field in widget.fields) ...[
                    _build(field),
                    const SizedBox(height: 16),
                  ],
                  if (_error != null) ...[
                    Text(_error!, style: const TextStyle(color: AppColors.danger)),
                    const SizedBox(height: 12),
                  ],
                  Row(children: [
                    Expanded(flex: 2, child: OutlinedButton(
                        style: OutlinedButton.styleFrom(foregroundColor: navy,
                            minimumSize: const Size(0, 48),
                            side: const BorderSide(color: Color(0xFFBFE2DD)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        onPressed: _busy ? null : () => Navigator.pop(context),
                        child: const Text('Cancel'))),
                    const SizedBox(width: 10),
                    Expanded(flex: 3, child: DecoratedBox(
                      decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [blue, navy]),
                          borderRadius: BorderRadius.circular(12)),
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        onPressed: _busy ? null : _submit,
                        child: _busy ? const SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text(widget.submitLabel, textAlign: TextAlign.center),
                      ),
                    )),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _careNavy = Color(0xFF0A4F49);
  static const _careBlue = Color(0xFF0D726A);
  static const _careIce = Color(0xFFF0F6F5);
  static const _careGold = Color(0xFFB7AA8E);

  int _caretakerGroup(FormFieldSpec field) {
    final key = '${field.name} ${field.label}'.toLowerCase();
    if (key.contains('emergency')) return 3;
    if (RegExp(r'joining|employment|salary|active|status').hasMatch(key)) return 4;
    if (RegExp(r'address|state|district|taluka|village|pincode|pin_code|postal|city|latitude|longitude').hasMatch(key)) return 2;
    if (RegExp(r'qualification|experience|skill|speciali|certif').hasMatch(key)) return 1;
    return 0;
  }

  String _caretakerSummary(String key, String fallback) {
    for (final f in widget.fields) {
      if (f.name.toLowerCase() == key || f.label.toLowerCase() == key.replaceAll('_', ' ')) {
        final value = _text[f.name]?.text.trim() ?? '${f.initial ?? ''}';
        if (value.isNotEmpty) return value;
      }
    }
    return fallback;
  }

  Widget _caretakerIcon(IconData icon, {double size = 42}) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [_careBlue, _careNavy], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: Colors.white, size: size * .53),
  );

  Widget _caretakerSection(int index, String title, IconData icon, List<FormFieldSpec> fields) {
    final expanded = _openCaretakerSections.contains(index);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBFE2DD)),
        boxShadow: const [BoxShadow(color: Color(0x200A4F49), blurRadius: 12, offset: Offset(0, 5))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Column(children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _busy ? null : () => setState(() {
                if (expanded) { _openCaretakerSections.remove(index); } else { _openCaretakerSections.add(index); }
              }),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [Colors.white, expanded ? const Color(0xFFD5E6E4) : _careIce]),
                  border: const Border(left: BorderSide(color: _careGold, width: 5)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Row(children: [
                    _caretakerIcon(icon), const SizedBox(width: 12),
                    Expanded(child: Text(title, style: const TextStyle(color: _careNavy, fontWeight: FontWeight.w800, fontSize: 16))),
                    Icon(expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: _careNavy),
                  ]),
                ),
              ),
            ),
          ),
          // Keep every field mounted so collapsed sections are validated too.
          Visibility(
            visible: expanded, maintainState: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final field in fields) ...[_build(field), const SizedBox(height: 14)],
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _editCaretakerForm(BuildContext context) {
    const titles = ['Personal Information', 'Professional Details', 'Address Information', 'Emergency Contact', 'Employment Details'];
    const icons = [Icons.person_outline, Icons.school_outlined, Icons.location_on_outlined, Icons.phone_outlined, Icons.calendar_today_outlined];
    final groups = List.generate(5, (i) => widget.fields.where((f) => _caretakerGroup(f) == i).toList());
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: _careIce,
        appBar: PageAppBar(widget.title),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: Column(children: [
              Expanded(child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Colors.white, Color(0xFFE1EDEB)]),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFBFE2DD)),
                      boxShadow: const [BoxShadow(color: Color(0x260A4F49), blurRadius: 14, offset: Offset(0, 6))],
                    ),
                    child: Row(children: [
                      _caretakerIcon(Icons.medical_services_outlined, size: 64),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_caretakerSummary('employee_code', 'Caretaker profile'), style: const TextStyle(color: _careBlue, fontWeight: FontWeight.w700, fontSize: 13)),
                        const SizedBox(height: 5),
                        Text(_caretakerSummary('name', 'Edit caretaker'), style: const TextStyle(color: _careNavy, fontWeight: FontWeight.w800, fontSize: 19)),
                        const SizedBox(height: 4),
                        Text(_caretakerSummary('qualification', 'Update profile information'), style: const TextStyle(color: Color(0xFF566A67), fontSize: 13)),
                        const SizedBox(height: 8),
                        Container(width: 44, height: 3, decoration: BoxDecoration(color: _careGold, borderRadius: BorderRadius.circular(3))),
                      ])),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  for (var i = 0; i < groups.length; i++)
                    if (groups[i].isNotEmpty) _caretakerSection(i, titles[i], icons[i], groups[i]),
                ]),
              )),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(color: _careIce, boxShadow: [BoxShadow(color: Color(0x140A4F49), blurRadius: 10, offset: Offset(0, -3))]),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (_error != null) ...[
                    ConstrainedBox(constraints: const BoxConstraints(maxHeight: 90), child: SingleChildScrollView(child: Text(_error!, style: const TextStyle(color: AppColors.danger)))),
                    const SizedBox(height: 8),
                  ],
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(color: _careBlue, borderRadius: BorderRadius.circular(28), boxShadow: const [BoxShadow(color: Color(0x330A4F49), blurRadius: 10, offset: Offset(0, 4))]),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
                      child: DecoratedBox(
                        decoration: BoxDecoration(gradient: const LinearGradient(colors: [_careBlue, _careNavy]), borderRadius: BorderRadius.circular(24)),
                        child: FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: Colors.transparent, disabledBackgroundColor: Colors.transparent, foregroundColor: Colors.white, minimumSize: const Size(0, 50)),
                          onPressed: _busy ? null : _submit,
                          child: _busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.save_outlined), SizedBox(width: 10), Text('Save Changes', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16))]),
                        ),
                      ),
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

  @override
  Widget build(BuildContext context) {
    if (_editCaretaker) return _editCaretakerForm(context);
    if (widget.title.trim().toLowerCase() == 'edit assignment') {
      return _editAssignmentSheet(context);
    }
    if (_sent != null) return _successScreen();
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        // Going back is ignored while the form is being sent.
        backgroundColor: _notification ? const Color(0xFFEDF6F5) : null,
        appBar: PageAppBar(widget.title),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                    child: _notification ? Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFD9E8E5))),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final field in widget.fields) _notificationField(field)]),
                    ) : Container(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 2),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppColors.border.withValues(alpha: .8)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < widget.fields.length; i++) ...[
                            _labelled(widget.fields[i], i),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                // The error and the button stay visible above the keyboard.
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error != null) ...[
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 90),
                          child: SingleChildScrollView(
                            child: Text(_error!,
                                style: const TextStyle(
                                    color: AppColors.danger)),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (_notification)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF0D726A), Color(0xFF0A4F49)],
                            ),
                            boxShadow: const [
                              BoxShadow(color: Color(0x332BAE9F), blurRadius: 12, offset: Offset(0, 5)),
                            ],
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              disabledBackgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                                : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.send_outlined, size: 23, color: Colors.white),
                                const SizedBox(width: 10),
                                Text(widget.submitLabel, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                              ],
                            ),
                          ),
                        )
                      else
                        PrimaryButton(
                          label: widget.submitLabel,
                          busy: _busy,
                          onPressed: _submit,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
