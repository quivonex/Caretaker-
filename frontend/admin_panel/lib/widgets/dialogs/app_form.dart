import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../api/upload_file.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../utils/upload_picker.dart';
import '../app_bars/page_header.dart';
import '../buttons/gradient_button.dart';
import '../buttons/primary_button.dart';
import '../cards/admin_card.dart';
import '../text_fields/form_field_spec.dart';
import 'dialogs.dart';

typedef FormSubmit = Future<String> Function(Json values, UploadFile? file);

/// Opens a form (dialog on wide screens, full page on phones).
/// Returns true when it was submitted successfully.
Future<bool> showAppForm(
  BuildContext context, {
  required String title,
  required List<FormFieldSpec> fields,
  required FormSubmit onSubmit,
  String submitLabel = 'Save',
  bool isEdit = false,
  String? lastUpdatedAt,
  Future<Json?> Function()? onReload,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final wide = MediaQuery.sizeOf(context).width >= 700;
  Widget form(BuildContext _) => AppForm(
        title: title,
        fields: fields,
        onSubmit: onSubmit,
        submitLabel: submitLabel,
        dialog: wide,
        isEdit: isEdit,
        lastUpdatedAt: lastUpdatedAt,
        onReload: onReload,
      );
  final String? message;
  if (wide) {
    message = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => Dialog(
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: fields.length >= 4 ? 720 : 520,
            maxHeight: MediaQuery.sizeOf(dialog).height * 0.9,
          ),
          child: form(dialog),
        ),
      ),
    );
  } else {
    message = await Navigator.push<String>(
      context,
      MaterialPageRoute<String>(builder: form),
    );
  }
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
    this.dialog = false,
    this.isEdit = false,
    this.lastUpdatedAt,
    this.onReload,
  });

  final String title;
  final List<FormFieldSpec> fields;
  final FormSubmit onSubmit;
  final String submitLabel;

  /// Shown as a popup (true) or as a full page.
  final bool dialog;

  final bool isEdit;
  final String? lastUpdatedAt;
  final Future<Json?> Function()? onReload;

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

  late Json _initialValues;
  String? _currentLastUpdatedAt;
  bool _isConflict = false;

  @override
  void initState() {
    super.initState();
    _currentLastUpdatedAt = widget.lastUpdatedAt;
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
    _initialValues = _collect();
    for (final field in widget.fields) {
      if (field.loadOptions != null) _loadOptions(field);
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

  Json _getChangedValues() {
    final current = _collect();
    final changed = <String, dynamic>{};
    for (final field in widget.fields) {
      final name = field.name;
      final curVal = current[name];
      final initVal = _initialValues[name];
      if (!_areValuesEqual(field, curVal, initVal)) {
        if (curVal != null) {
          changed[name] = curVal;
        } else {
          changed[name] = field.type == FieldType.toggle ? false : '';
        }
      }
    }
    return changed;
  }

  bool _areValuesEqual(FormFieldSpec field, Object? a, Object? b) {
    if (a == null && b == null) return true;
    if (a == null && (b == '' || (b is List && b.isEmpty))) return true;
    if (b == null && (a == '' || (a is List && a.isEmpty))) return true;
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if ('${a[i]}'.trim() != '${b[i]}'.trim()) return false;
      }
      return true;
    }
    return '$a'.trim() == '$b'.trim();
  }

  Future<void> _reloadRecord() async {
    if (widget.onReload == null) return;
    setState(() => _busy = true);
    try {
      final fresh = await widget.onReload!();
      if (fresh != null && mounted) {
        final newLastUpdated = fresh['updated_at'] ?? fresh['updatedAt'];
        setState(() {
          _currentLastUpdatedAt = newLastUpdated?.toString();
          _error = null;
          _isConflict = false;
          _serverErrors = {};
          for (final field in widget.fields) {
            final val = fresh[field.name];
            _values[field.name] = val;
            if (_text.containsKey(field.name)) {
              _text[field.name]!.text = _display(field.type, val);
            }
          }
          _initialValues = _collect();
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is ApiException ? error.message : 'Could not reload record.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _serverErrors = {};
      _error = null;
      _isConflict = false;
    });
    if (!_formKey.currentState!.validate()) return;
    final needsFile = widget.fields.any((f) =>
        (f.type == FieldType.file || f.type == FieldType.image) && f.required);
    if (needsFile && _file == null) {
      setState(() => _error = 'Please choose a file.');
      return;
    }

    Json payload;
    if (widget.isEdit) {
      final changes = _getChangedValues();
      if (changes.isEmpty) {
        if (mounted) Navigator.pop(context, '');
        return;
      }
      if (_currentLastUpdatedAt != null && _currentLastUpdatedAt!.isNotEmpty) {
        changes['last_updated_at'] = _currentLastUpdatedAt;
      }
      payload = changes;
    } else {
      payload = _collect();
    }

    setState(() => _busy = true);
    try {
      final message = await widget.onSubmit(payload, _file);
      if (mounted) Navigator.pop(context, message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _serverErrors = error.fieldErrors;
        _error = error.message;
        _isConflict = error.statusCode == 409;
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
        labelText: field.required ? '${field.label} *' : field.label,
        helperText: _fillNotes[field.name] != null &&
                !_fillNotes[field.name]!.error
            ? _fillNotes[field.name]!.message
            : field.helper,
        helperMaxLines: 3,
        errorText: _serverErrors[field.name] ??
            (_fillNotes[field.name]?.error == true
                ? _fillNotes[field.name]!.message
                : null),
        errorMaxLines: 4,
        suffixIcon: suffix,
      );

  Widget _build(FormFieldSpec field) {
    switch (field.type) {
      case FieldType.toggle:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(field.label),
          subtitle: field.helper == null ? null : Text(field.helper!),
          value: _values[field.name] == true,
          onChanged: (v) => setState(() => _values[field.name] = v),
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
          validator: (v) => field.required && (v ?? '').isEmpty
              ? '${field.label} is required'
              : null,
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
          onChanged:
              field.autofill == null ? null : (v) => _autofill(field, v),
          validator: (v) => _validate(field, v),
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
        Option(value, '#$value'),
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
          errorText: _serverErrors[field.name] ?? _optionErrors[field.name]),
      items: [
        for (final option in items)
          DropdownMenuItem<Object>(
            value: option.value,
            child: Text(option.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      validator: (v) =>
          field.required && v == null ? '${field.label} is required' : null,
      onChanged: (v) => _select(field.name, v),
    );
  }

  Widget _errorBox() => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.dangerBg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
            if (_isConflict && widget.onReload != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reload latest record'),
                onPressed: _busy ? null : _reloadRecord,
              ),
            ],
          ],
        ),
      );

  List<Widget> _fieldList() => [
        for (final field in widget.fields) ...[
          _build(field),
          const SizedBox(height: 14),
        ],
        if (_error != null) _errorBox(),
      ];

  bool _fullWidth(FieldType type) =>
      type == FieldType.multiline ||
      type == FieldType.tags ||
      type == FieldType.file ||
      type == FieldType.image;

  /// Short fields sit two in a row when a long form has room for it.
  Widget _fieldGrid() => LayoutBuilder(
        builder: (context, box) {
          final two = widget.fields.length >= 4 && box.maxWidth >= 520;
          final half = (box.maxWidth - 14) / 2;
          return Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final field in widget.fields)
                SizedBox(
                  key: ValueKey<String>(field.name),
                  width: two && !_fullWidth(field.type) ? half : box.maxWidth,
                  child: _build(field),
                ),
            ],
          );
        },
      );

  Widget _dialogHeader() => Container(
        padding: const EdgeInsets.fromLTRB(24, 18, 14, 18),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            const AdminIconTile(Icons.edit_note_rounded, size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title,
                      style: Theme.of(context).dialogTheme.titleTextStyle),
                  const Text('Fields marked * are required',
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close_rounded),
              onPressed: _busy ? null : () => Navigator.pop(context),
            ),
          ],
        ),
      );

  Widget _dialogBody() => Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _dialogHeader(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _fieldGrid(),
                    const SizedBox(height: 14),
                    if (_error != null) _errorBox(),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _busy ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: GradientButton(
                      label: widget.submitLabel,
                      busy: _busy,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _page() => Scaffold(
        backgroundColor: AppColors.surface,
        appBar: PanelAppBar(title: widget.title),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ..._fieldList(),
                  PrimaryButton(
                    label: widget.submitLabel,
                    busy: _busy,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: widget.dialog ? _dialogBody() : _page(),
    );
  }
}
