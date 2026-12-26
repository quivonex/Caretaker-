import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../api/upload_file.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../utils/upload_picker.dart';
import '../app_bars/page_header.dart';
import '../app_bars/section_header.dart';
import '../buttons/primary_button.dart';
import '../cards/availability_card.dart';
import '../cards/premium_card.dart';
import '../cards/service_banner.dart';
import '../cards/profile_photo.dart';
import '../text_fields/form_field_spec.dart';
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
      bool checkInStyle = false,
      bool documentUploadStyle = false,
      bool serviceStartStyle = false,
      bool availabilityStyle = false,
      bool profileStyle = false,
      bool accountProfileStyle = false,
      bool caretakerProfileStyle = false,
      String? successTitle,
      String? profilePhotoPath,
    }) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = await Navigator.push<String>(
    context,
    MaterialPageRoute<String>(
      fullscreenDialog: true,
      builder: (_) => AppForm(
        title: title,
        fields: fields,
        onSubmit: onSubmit,
        submitLabel: submitLabel,
        checkInStyle: checkInStyle,
        documentUploadStyle: documentUploadStyle,
        serviceStartStyle: serviceStartStyle,
        availabilityStyle: availabilityStyle,
        profileStyle: profileStyle,
        accountProfileStyle: accountProfileStyle,
        caretakerProfileStyle: caretakerProfileStyle,
        profilePhotoPath: profilePhotoPath,
      ),
    ),
  );
  if (message == null) return false;
  if (!messenger.mounted) return true;
  if (availabilityStyle) {
    showAvailabilitySuccess(
      messenger,
      message.trim().isEmpty ? 'Time slot saved successfully.' : message,
    );
  } else if (successTitle != null && context.mounted) {
    await _showSaveConfirmation(context, successTitle);
  } else if (message.isNotEmpty) {
    showSnack(messenger, message);
  }
  return true;
}

Future<void> _showSaveConfirmation(BuildContext context, String title) {
  return showDialog<void>(
    context: context,
    builder: (dialog) => CaretakerProfileDialog(
      title: title,
      message: 'Your changes have been saved.',
      icon: Icons.check_rounded,
      iconGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF8FAF7E), Color(0xFF446D4D)],
      ),
      iconColor: Colors.white,
      actions: ProfileActionButton(
        label: 'OK',
        onPressed: () => Navigator.of(dialog).pop(),
      ),
    ),
  );
}

/// Palette shared by My Profile and its subpages.
class CaretakerProfileColors {
  CaretakerProfileColors._();

  static const Color primary = Color(0xFF765A98);
  static const Color primaryDark = Color(0xFF503B68);
  static const Color primaryLight = Color(0xFF9A7FB6);
  static const Color tonal = Color(0xFFF1EDF5);
  static const Color tonalBorder = Color(0xFFDCD3E5);
  static const Color background = Color(0xFFF3F1F6);
  static const Color surface = Color(0xFFF7FCFB);
  static const Color fieldFill = Color(0xFFF7F4F9);
  static const Color border = Color(0xFFE3DDE9);
  static const Color accentBorder = Color(0xFFA592B9);
  static const Color text = Color(0xFF272132);
  static const Color textMuted = Color(0xFF595262);
  static const Color success = Color(0xFF32523B);
  static const Color danger = Color(0xFF894F58);
  static const Color successBg = Color(0xFFE6EEE5);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryLight, primary, primaryDark],
  );

  static const LinearGradient bannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8C71A9), Color(0xFF6E548E), Color(0xFF8E73A9)],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF9275AF), primary, primaryDark],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFAF8FC), background, Color(0xFFEDE8F2)],
  );

  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x12503C63), blurRadius: 4, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x16503C63), blurRadius: 13, offset: Offset(0, 5)),
  ];

  static const List<BoxShadow> heroShadow = [
    BoxShadow(color: Color(0x32765A98), blurRadius: 14, offset: Offset(0, 5)),
  ];
}

class CaretakerProfileDialog extends StatelessWidget {
  const CaretakerProfileDialog({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    required this.iconGradient,
    required this.iconColor,
    required this.actions,
  });

  final String title;
  final String message;
  final IconData icon;
  final Gradient iconGradient;
  final Color iconColor;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: CaretakerProfileColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: CaretakerProfileColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 19),
                  color: CaretakerProfileColors.textMuted,
                ),
              ),
              Center(
                child: Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: iconGradient,
                  ),
                  child: Icon(icon, size: 34, color: iconColor),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: CaretakerProfileColors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: CaretakerProfileColors.textMuted),
              ),
              const SizedBox(height: 18),
              actions,
            ],
          ),
        ),
      ),
    );
  }
}

/// A soft lavender background shared by the profile forms and details.
class CaretakerProfileBackdrop extends StatelessWidget {
  const CaretakerProfileBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: CaretakerProfileColors.backgroundGradient,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const IgnorePointer(child: CustomPaint(painter: _ProfileWaves())),
          child,
        ],
      ),
    );
  }
}

class CaretakerProfileAppBar extends CompactPageHeader {
  const CaretakerProfileAppBar(
      super.title, {
        super.key,
        required super.icon,
        super.busy,
        super.appTitle,
        super.onBack,
        super.onMenu,
        super.onNotifications,
        super.hasUnread,
        super.showProfile,
      });
}

class CaretakerProfileSectionHeading extends StatelessWidget {
  const CaretakerProfileSectionHeading({
    super.key,
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            CaretakerProfileColors.tonalBorder,
            CaretakerProfileColors.tonal,
          ],
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              gradient: CaretakerProfileColors.headerGradient,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 17),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: CaretakerProfileColors.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileActionButton extends StatefulWidget {
  const ProfileActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final bool busy;

  @override
  State<ProfileActionButton> createState() => _ProfileActionButtonState();
}

class _ProfileActionButtonState extends State<ProfileActionButton> {
  bool _pressed = false;

  void _setPressed(bool pressed) {
    if (pressed != _pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final enabled = !widget.busy && widget.onPressed != null;
    final pressed = enabled && _pressed;
    final radius = BorderRadius.circular(13);

    return Listener(
      onPointerDown: enabled ? (_) => _setPressed(true) : null,
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: pressed && !reduceMotion ? .985 : 1,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: CaretakerProfileColors.heroShadow,
            border: Border.all(color: Colors.white70),
            gradient: CaretakerProfileColors.buttonGradient,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: [
                if (!reduceMotion)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedAlign(
                        alignment: pressed
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOut,
                        child: const SizedBox(
                          width: 58,
                          height: double.infinity,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Color(0x22FFFFFF),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                FilledButton(
                  onPressed: enabled ? widget.onPressed : null,
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white,
                    backgroundColor: Colors.transparent,
                    disabledBackgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    overlayColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: radius),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.busy) ...[
                        const ExcludeSemantics(
                          child: SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ] else if (widget.leadingIcon case final icon?) ...[
                        Icon(icon, size: 19),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          widget.busy ? 'Saving…' : widget.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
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

class AppForm extends StatefulWidget {
  const AppForm({
    super.key,
    required this.title,
    required this.fields,
    required this.onSubmit,
    required this.submitLabel,
    this.checkInStyle = false,
    this.documentUploadStyle = false,
    this.serviceStartStyle = false,
    this.availabilityStyle = false,
    this.profileStyle = false,
    this.accountProfileStyle = false,
    this.caretakerProfileStyle = false,
    this.profilePhotoPath,
  });

  final String title;
  final List<FormFieldSpec> fields;
  final FormSubmit onSubmit;
  final String submitLabel;
  final bool checkInStyle;
  final bool documentUploadStyle;
  final bool serviceStartStyle;
  final bool availabilityStyle;
  final bool profileStyle;
  final bool accountProfileStyle;
  final bool caretakerProfileStyle;
  final String? profilePhotoPath;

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
  Map<String, String> _serverErrors = {};
  String? _error;
  UploadFile? _file;
  bool _busy = false;
  bool _pickingAttachment = false;
  final Set<String> _visiblePasswords = {};

  bool _isReadOnlyAccountEmail(FormFieldSpec field) =>
      widget.accountProfileStyle && field.name == 'email';

  bool get _isPasswordForm =>
      widget.fields.any((field) => field.type == FieldType.password);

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
          _text[field.name] = TextEditingController(
            text: _display(field.type, initial),
          );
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
    if (parent != null && parentValue == null) {
      setState(() => _options[field.name] = <Option>[]);
      return;
    }
    try {
      final options = await field.loadOptions!(
        Map<String, dynamic>.of(_values),
      );
      // Ignore a late answer for an older parent value.
      if (!mounted || (parent != null && _values[parent] != parentValue))
        return;
      setState(() => _options[field.name] = options);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _options[field.name] = <Option>[];
        _optionErrors[field.name] = error is ApiException
            ? error.message
            : 'Could not load the list.';
      });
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
      if (_isReadOnlyAccountEmail(field)) continue;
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
          final lines = _text[name]!.text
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
          final hadValue =
              field.initial != null && '${field.initial}'.isNotEmpty;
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
    if (_busy || _pickingAttachment) return;
    setState(() {
      _serverErrors = {};
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;
    final needsFile = widget.fields.any(
          (f) =>
      (f.type == FieldType.file || f.type == FieldType.image) && f.required,
    );
    if (needsFile && _file == null) {
      setState(() => _error = 'Please choose a file.');
      return;
    }
    setState(() => _busy = true);
    try {
      final message = await widget.onSubmit(_collect(), _file);
      if (mounted) Navigator.pop(context, message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _serverErrors = error.fieldErrors;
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
      minute: int.tryParse(parts[1]) ?? 0,
    )
        : const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null && mounted) {
      _text[field.name]!.text =
      '${Fmt.two(picked.hour)}:${Fmt.two(picked.minute)}';
      if (widget.availabilityStyle) setState(() {});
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
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null) return;
    // UTC keeps the moment correct whatever the server time zone is.
    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    ).toUtc().toIso8601String();
    _values[field.name] = value;
    _text[field.name]!.text = Fmt.dateTime(value) ?? '';
  }

  InputDecoration _decoration(FormFieldSpec field, {Widget? suffix}) {
    final label = field.required ? '${field.label} *' : field.label;
    final decoration = InputDecoration(
      labelText:
      tr(_usesProfileEditor ||
          widget.profileStyle ||
          widget.accountProfileStyle ||
          widget.serviceStartStyle ||
          widget.availabilityStyle
          ? null
          : label),
      helperText: tr(field.helper),
      helperMaxLines: 3,
      errorText: tr(_serverErrors[field.name]),
      errorMaxLines: 4,
      suffixIcon: suffix,
    );
    if (widget.profileStyle || widget.accountProfileStyle) {
      final outline = OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: CaretakerProfileColors.tonalBorder),
      );
      return decoration.copyWith(
        hintText: tr(field.label),
        filled: true,
        fillColor: CaretakerProfileColors.fieldFill,
        prefixIcon: Container(
          width: 44,
          height: 44,
          margin: const EdgeInsetsDirectional.only(end: 10),
          decoration: const BoxDecoration(
            border: BorderDirectional(
              end: BorderSide(color: CaretakerProfileColors.tonalBorder),
            ),
          ),
          child: Icon(switch (field.name) {
            'first_name' || 'last_name' => Icons.person_outline_rounded,
            'phone' => Icons.call_outlined,
            'email' => Icons.mail_outline_rounded,
            _ => Icons.lock_outline_rounded,
          }, color: CaretakerProfileColors.primaryDark),
        ),
        border: outline,
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: const BorderSide(
            color: CaretakerProfileColors.primary,
            width: 1.6,
          ),
        ),
        errorBorder: outline.copyWith(
          borderSide: const BorderSide(color: CaretakerProfileColors.danger),
        ),
        focusedErrorBorder: outline.copyWith(
          borderSide: const BorderSide(
            color: CaretakerProfileColors.danger,
            width: 1.6,
          ),
        ),
      );
    }
    if (widget.availabilityStyle) {
      final outline = OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.tonalBorder),
      );
      return decoration.copyWith(
        hintText: tr(field.type == FieldType.time ? 'HH:mm' : 'Select day'),
        filled: true,
        fillColor: const Color(0xFFFAF9FC),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
        prefixIcon: field.type == FieldType.dropdown
            ? const Icon(Icons.calendar_month_outlined, color: AppColors.primaryDark, size: 20)
            : null,
        border: outline,
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        errorBorder: outline.copyWith(
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: outline.copyWith(
          borderSide: const BorderSide(color: AppColors.danger, width: 1.4),
        ),
      );
    }
    if (widget.serviceStartStyle) {
      final outline = OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDDD5E5)),
      );
      return decoration.copyWith(
        filled: true,
        fillColor: const Color(0xFFFBFAFD),
        contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
        border: outline,
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        errorBorder: outline.copyWith(
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: outline.copyWith(
          borderSide: const BorderSide(color: AppColors.danger, width: 1.4),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        hintText: tr(switch (field.name) {
          'assignment_id' => 'Select accepted assignment',
          'start_location' => 'Enter location (optional)',
          'notes' => 'Add notes (optional)…',
          _ => null,
        }),
        prefixIcon: Icon(
          switch (field.name) {
            'assignment_id' => Icons.assignment_outlined,
            'start_location' => Icons.location_on_outlined,
            _ => Icons.notes_rounded,
          },
          color: AppColors.primary,
        ),
      );
    }
    if (widget.documentUploadStyle) {
      return decoration.copyWith(
        labelText: null,
        hintText: tr(switch (field.name) {
          'document_type' => 'Select document type',
          'title' => 'Enter document title',
          'description' => 'Add a short description (optional)',
          _ => field.label,
        }),
        filled: true,
        fillColor: AppColors.surface,
      );
    }
    if (!widget.checkInStyle) return decoration;

    final isLocation = field.name == 'check_in_location';
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: AppColors.tonalBorder),
    );
    return InputDecoration(
      hintText: tr(switch (field.name) {
        'check_in_location' => 'Enter location',
        'remarks' => 'Add a note (optional)',
        _ => null,
      }),
      helperText: decoration.helperText,
      helperMaxLines: decoration.helperMaxLines,
      errorText: decoration.errorText,
      errorMaxLines: decoration.errorMaxLines,
      suffixIcon: suffix,
      fillColor: field.type == FieldType.dropdown
          ? AppColors.fieldFill
          : AppColors.surface,
      filled: true,
      prefixIcon: isLocation
          ? const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 14),
          Icon(
            Icons.location_on_outlined,
            color: AppColors.text,
            size: 23,
          ),
          SizedBox(width: 11),
          SizedBox(
            width: 1,
            height: 22,
            child: ColoredBox(color: AppColors.tonalBorder),
          ),
          SizedBox(width: 10),
        ],
      )
          : null,
      alignLabelWithHint: field.type == FieldType.multiline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: outline.copyWith(
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: outline.copyWith(
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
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
        final isCaretakerPhoto =
            widget.caretakerProfileStyle && field.type == FieldType.image;
        final label = field.required ? '${field.label} *' : field.label;
        return OutlinedButton.icon(
          icon: Icon(
            isCaretakerPhoto ? Icons.add_a_photo_outlined : Icons.upload_file,
          ),
          label: Text(
            isCaretakerPhoto
                ? 'Choose Photo'
                : _file?.toString() ?? '$label (max 2.5 MB)',
            overflow: TextOverflow.ellipsis,
          ),
          onPressed: () async {
            final file = await pickUpload(
              context,
              imageOnly: field.type == FieldType.image,
            );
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
            suffix: Icon(
              field.type == FieldType.time
                  ? Icons.schedule
                  : Icons.calendar_today_outlined,
            ),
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
        final multi =
            field.type == FieldType.multiline || field.type == FieldType.tags;
        return TextFormField(
          controller: _text[field.name],
          readOnly: _isReadOnlyAccountEmail(field),
          obscureText:
          field.type == FieldType.password &&
              (!widget.profileStyle || !_visiblePasswords.contains(field.name)),
          minLines: multi ? 3 : 1,
          maxLines: multi ? 6 : 1,
          inputFormatters: field.formatters,
          maxLength: field.maxLength,
          keyboardType: switch (field.type) {
            FieldType.email => TextInputType.emailAddress,
            FieldType.phone => TextInputType.phone,
            FieldType.integer => TextInputType.number,
            FieldType.decimal => const TextInputType.numberWithOptions(
              decimal: true,
            ),
            FieldType.multiline || FieldType.tags => TextInputType.multiline,
            _ => TextInputType.text,
          },
          decoration: _decoration(
            field,
            suffix: widget.profileStyle && field.type == FieldType.password
                ? IconButton(
              tooltip: tr(_visiblePasswords.contains(field.name)
                  ? 'Hide password'
                  : 'Show password'),
              icon: Icon(
                _visiblePasswords.contains(field.name)
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: CaretakerProfileColors.primaryDark,
              ),
              onPressed: () => setState(() {
                if (!_visiblePasswords.remove(field.name))
                  _visiblePasswords.add(field.name);
              }),
            )
                : null,
          ),
          validator: trValidator((v) =>
          _isReadOnlyAccountEmail(field) ? null : _validate(field, v)),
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
        Option(
          value,
          value is int &&
                  (field.name == 'assignment' || field.name == 'assignment_id')
              ? Fmt.assignmentLabel(value)
              : 'Selected option',
        ),
    ];
    if (widget.availabilityStyle && field.name == 'day') {
      return _availabilityDayDropdown(field, items, value);
    }
    if (widget.documentUploadStyle && field.name == 'document_type') {
      return _documentTypeDropdown(field, items, value);
    }
    return DropdownButtonFormField<Object>(
      key: ValueKey<String>(
        '${field.name}-${_generation[field.name] ?? 0}-${items.length}',
      ),
      initialValue: value,
      isExpanded: true,
      hint: widget.checkInStyle ? const Text('Choose an assignment') : null,
      decoration:
      _decoration(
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
        errorText: tr(_serverErrors[field.name] ?? _optionErrors[field.name]),
      ),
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

  Widget _availabilityDayDropdown(
      FormFieldSpec field,
      List<Option> options,
      Object? initialValue,
      ) {
    return FormField<Object>(
      key: ValueKey<String>(
        '${field.name}-${_generation[field.name] ?? 0}-${options.length}',
      ),
      initialValue: initialValue,
      forceErrorText: _serverErrors[field.name] ?? _optionErrors[field.name],
      validator: trValidator((value) =>
      field.required && value == null ? '${field.label} is required' : null),
      builder: (state) {
        final selected = state.value;
        final label = options
            .where((option) => option.value == selected)
            .firstOrNull
            ?.label;
        final enabled = !_busy && options.isNotEmpty;
        final theme = Theme.of(state.context).textTheme;

        return LayoutBuilder(
          builder: (context, constraints) => PopupMenuButton<Object>(
            tooltip: tr('Select Day'),
            enabled: enabled,
            position: PopupMenuPosition.under,
            offset: const Offset(0, 6),
            color: const Color(0xFFFAF9FC),
            surfaceTintColor: Colors.transparent,
            elevation: 12,
            shadowColor: const Color(0x558168A6),
            constraints: constraints.hasBoundedWidth
                ? BoxConstraints.tightFor(width: constraints.maxWidth)
                : null,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFCBBEDC), width: 1.2),
            ),
            onSelected: (value) {
              if (!state.mounted) return;
              state.didChange(value);
              _serverErrors = {..._serverErrors}..remove(field.name);
              _select(field.name, value);
            },
            itemBuilder: (context) => [
              PopupMenuItem<Object>(
                enabled: false,
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF9E83BC), Color(0xFF5D497C)],
                    ),
                    borderRadius: BorderRadius.all(Radius.circular(11)),
                    border: Border(bottom: BorderSide(color: Color(0xFFD6C7A3), width: 2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month_outlined, color: Colors.white, size: 20),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Select Day',
                          style: theme.titleSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              for (final option in options)
                PopupMenuItem<Object>(
                  value: option.value,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: Semantics(
                    selected: option.value == selected,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: option.value == selected
                              ? const [Color(0xFF9C7FBA), Color(0xFF694F89)]
                              : const [Color(0xFFF7F5FA), Color(0xFFEEEAF3)],
                        ),
                        border: Border.all(
                          color: option.value == selected
                              ? const Color(0xFFB19DCA)
                              : const Color(0xFFE7E1EE),
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: option.value == selected
                                  ? const Color(0x33FFFFFF)
                                  : const Color(0xFFE6DFEE),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                Icons.calendar_month_outlined,
                                color: option.value == selected
                                    ? Colors.white
                                    : AppColors.primaryDark,
                                size: 17,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              option.label,
                              style: theme.bodyMedium?.copyWith(
                                color: option.value == selected ? Colors.white : AppColors.text,
                                fontWeight: option.value == selected ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (option.value == selected) ...[
                            const SizedBox(width: 5),
                            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
            child: InputDecorator(
              isEmpty: selected == null,
              decoration: _decoration(field).copyWith(
                enabled: enabled,
                filled: true,
                fillColor: const Color(0xFFF1EEF5),
                prefixIcon: const Icon(Icons.calendar_month_outlined,
                    color: Color(0xFF8168A6), size: 21),
                suffixIcon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.primaryDark,
                  size: 22,
                ),
                errorText: tr(state.errorText),
              ),
              child: Text(
                label ?? 'Select day',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.bodyMedium?.copyWith(
                  color: AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _documentTypeDropdown(
      FormFieldSpec field,
      List<Option> options,
      Object? initialValue,
      ) {
    return FormField<Object>(
      key: ValueKey<String>(
        '${field.name}-${_generation[field.name] ?? 0}-${options.length}',
      ),
      initialValue: initialValue,
      forceErrorText: _serverErrors[field.name] ?? _optionErrors[field.name],
      validator: trValidator((value) =>
      field.required && value == null ? '${field.label} is required' : null),
      builder: (state) {
        final selected = state.value;
        final label = selected == null
            ? 'Select document type'
            : options.firstWhere((option) => option.value == selected).label;
        return PopupMenuButton<Object>(
          tooltip: tr('Select document type'),
          enabled: !_busy && options.isNotEmpty,
          position: PopupMenuPosition.under,
          offset: const Offset(0, 5),
          constraints: const BoxConstraints(minWidth: 190, maxWidth: 244),
          color: const Color(0xFFF7FCFB),
          surfaceTintColor: Colors.transparent,
          elevation: 7,
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: AppColors.tonalBorder),
            borderRadius: BorderRadius.circular(15),
          ),
          onSelected: (value) {
            state.didChange(value);
            _serverErrors = {..._serverErrors}..remove(field.name);
            _select(field.name, value);
          },
          itemBuilder: (context) => [
            for (final option in options)
              PopupMenuItem<Object>(
                value: option.value,
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Semantics(
                  selected: option.value == selected,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: option.value == selected
                          ? AppColors.tonal
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.description_outlined,
                          color: AppColors.primary,
                          size: 17,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            option.label,
                            style: TextStyle(
                              color: option.value == selected
                                  ? AppColors.primaryDark
                                  : AppColors.text,
                              fontWeight: option.value == selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (option.value == selected)
                          const Icon(
                            Icons.check_rounded,
                            color: AppColors.primaryDark,
                            size: 17,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
          child: InputDecorator(
            decoration: _decoration(field).copyWith(
              enabled: !_busy && options.isNotEmpty,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              errorText: tr(state.errorText),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected == null
                          ? AppColors.textMuted
                          : AppColors.text,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.primaryDark,
                  size: 19,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _profileContent(BuildContext context) {
    final password = _isPasswordForm;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: CaretakerProfileColors.bannerGradient,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white70, width: 1.5),
                  boxShadow: CaretakerProfileColors.heroShadow,
                ),
                child: CustomPaint(
                  painter: const _ProfileWaves(banner: true),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .19),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white54),
                          ),
                          child: Icon(
                            password
                                ? Icons.lock_outline_rounded
                                : Icons.edit_outlined,
                            color: Colors.white,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                password
                                    ? 'Secure Your Account'
                                    : 'Update Your Profile',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                password
                                    ? 'Update your password to keep your account safe.'
                                    : 'Keep your personal information up to date.',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: CaretakerProfileColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: CaretakerProfileColors.border),
                  boxShadow: CaretakerProfileColors.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final field in widget.fields) ...[
                      Text(
                        field.required ? '${field.label} *' : field.label,
                        style: const TextStyle(
                          color: CaretakerProfileColors.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Semantics(label: tr(field.label), child: _build(field)),
                      const SizedBox(height: 15),
                    ],
                    if (password) ...[
                      Container(
                        decoration: BoxDecoration(
                          color: CaretakerProfileColors.tonal,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        padding: const EdgeInsets.all(11),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: CaretakerProfileColors.primaryDark,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Use at least 8 characters.',
                                style: TextStyle(
                                  color: CaretakerProfileColors.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: CaretakerProfileColors.danger,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    ProfileActionButton(
                      label: widget.submitLabel,
                      leadingIcon: Icons.check_rounded,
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
    );
  }

  Widget _checkInContent(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleSmall?.copyWith(
      color: AppColors.text,
      fontWeight: FontWeight.w800,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CheckInBanner(),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.tonalBorder),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final field in widget.fields) ...[
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.tonal,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        switch (field.name) {
                          'assignment' => Icons.work_outline_rounded,
                          'check_in_location' => Icons.location_on_outlined,
                          _ => Icons.chat_bubble_outline_rounded,
                        },
                        color: AppColors.primaryDark,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: field.label,
                          children: [
                            if (field.required)
                              const TextSpan(
                                text: ' *',
                                style: TextStyle(color: AppColors.danger),
                              ),
                          ],
                        ),
                        style: titleStyle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Semantics(label: tr(field.label), child: _build(field)),
                const SizedBox(height: 16),
              ],
              if (_error case final message?) ...[
                Text(message, style: const TextStyle(color: AppColors.danger)),
                const SizedBox(height: 10),
              ],
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: AppColors.heroShadow,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(1),
                  child: PrimaryButton(
                    label: widget.submitLabel,
                    busy: _busy,
                    onPressed: _submit,
                    leadingIcon: Icons.check_circle_outline_rounded,
                    showArrow: false,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  bool get _usesProfileEditor => widget.caretakerProfileStyle;

  Widget _profileEditorContent() {
    const sections = {
      'Profile photo': Icons.photo_camera_outlined,
      'Personal details': Icons.person_outline_rounded,
      'Professional details': Icons.work_outline_rounded,
      'Contact details': Icons.location_on_outlined,
    };
    final fieldsBySection = <String, List<FormFieldSpec>>{};
    for (final field in widget.fields) {
      final section = switch (field.name) {
        'profile_photo' => 'Profile photo',
        'date_of_birth' || 'gender' => 'Personal details',
        'qualification' ||
        'experience_years' ||
        'skills' ||
        'languages' ||
        'joining_date' => 'Professional details',
        _ => 'Contact details',
      };
      (fieldsBySection[section] ??= <FormFieldSpec>[]).add(field);
    }

    final theme = Theme.of(context);
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: CaretakerProfileColors.tonalBorder),
    );
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: CaretakerProfileColors.primary,
          onSurface: CaretakerProfileColors.text,
        ),
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          fillColor: CaretakerProfileColors.fieldFill,
          border: outline,
          enabledBorder: outline,
          focusedBorder: outline.copyWith(
            borderSide: const BorderSide(
              color: CaretakerProfileColors.primary,
              width: 1.5,
            ),
          ),
          errorBorder: outline.copyWith(
            borderSide: const BorderSide(color: CaretakerProfileColors.danger),
          ),
          focusedErrorBorder: outline.copyWith(
            borderSide: const BorderSide(
              color: CaretakerProfileColors.danger,
              width: 1.5,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 46),
            backgroundColor: CaretakerProfileColors.fieldFill,
            foregroundColor: CaretakerProfileColors.primaryDark,
            side: const BorderSide(color: CaretakerProfileColors.tonalBorder),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
        ),
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final MapEntry(key: title, value: icon) in sections.entries)
              if (fieldsBySection[title] case final fields?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    margin: EdgeInsets.zero,
                    color: CaretakerProfileColors.surface,
                    surfaceTintColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(
                        color: CaretakerProfileColors.tonalBorder,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(11),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (title == 'Profile photo')
                            _profilePhotoEditor(fields.first)
                          else ...[
                            CaretakerProfileSectionHeading(
                              title: title,
                              icon: icon,
                            ),
                            for (final field in fields) ...[
                              const SizedBox(height: 8),
                              _profileEditorField(field),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _profilePhotoEditor(FormFieldSpec field) {
    final file = _file;
    final photo = Container(
      width: 76,
      height: 76,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: CaretakerProfileColors.tonalBorder),
      ),
      child: file == null
          ? ProfilePhoto(path: widget.profilePhotoPath, radius: 34)
          : ClipOval(
        child: Image.memory(
          file.bytes,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(Icons.person_outline),
        ),
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Update Profile Photo',
          style: TextStyle(
            color: CaretakerProfileColors.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Choose a clear photo (max 2.5 MB).',
          style: TextStyle(
            color: CaretakerProfileColors.textMuted,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        _build(field),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 225 ||
            MediaQuery.textScalerOf(context).scale(14) > 19) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [photo, const SizedBox(height: 10), details],
          );
        }
        return Row(
          children: [
            photo,
            const SizedBox(width: 12),
            Expanded(child: details),
          ],
        );
      },
    );
  }

  Widget _profileGenderField(FormFieldSpec field) {
    final options = field.options ?? const <Option>[];
    final value = _values[field.name];
    if (options.isEmpty ||
        (value != null && !options.any((option) => option.value == value))) {
      return _dropdown(field);
    }
    return FormField<Object>(
      initialValue: value,
      validator: trValidator((value) =>
      field.required && value == null ? '${field.label} is required' : null),
      builder: (state) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final option in options)
                ChoiceChip(
                  label: Text(option.label),
                  selected: value == option.value,
                  selectedColor: CaretakerProfileColors.tonalBorder,
                  backgroundColor: CaretakerProfileColors.fieldFill,
                  side: const BorderSide(color: CaretakerProfileColors.border),
                  onSelected: (selected) {
                    final next = selected ? option.value : null;
                    if (next == null && field.required) return;
                    state.didChange(next);
                    _select(field.name, next);
                  },
                ),
            ],
          ),
          if ((_serverErrors[field.name] ?? state.errorText) case final error?)
            Text(
              error,
              style: const TextStyle(color: CaretakerProfileColors.danger),
            ),
        ],
      ),
    );
  }

  Widget _profileTagsField(FormFieldSpec field) {
    final controller = _text[field.name]!;
    final tags = controller.text
        .split(RegExp(r'[,\n]+'))
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList();

    return FormField<String>(
      initialValue: controller.text,
      validator: trValidator((value) => _validate(field, value)),
      builder: (state) {
        void updateTags() {
          controller.text = tags.join(', ');
          state.didChange(controller.text);
          setState(() {});
        }

        return InputDecorator(
          decoration: _decoration(
            field,
          ).copyWith(errorText: tr(_serverErrors[field.name] ?? state.errorText)),
          child: Wrap(
            spacing: 5,
            runSpacing: 3,
            children: [
              for (final (index, tag) in tags.indexed)
                InputChip(
                  label: Text(tag),
                  backgroundColor: CaretakerProfileColors.tonal,
                  deleteButtonTooltipMessage: 'Remove $tag',
                  onDeleted: () {
                    tags.removeAt(index);
                    updateTags();
                  },
                ),
              ActionChip(
                avatar: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add'),
                onPressed: () async {
                  final label = field.name == 'skills' ? 'skill' : 'language';
                  final value = await _addProfileTag(label);
                  if (value == null || !mounted || !state.mounted) return;
                  final added = value
                      .split(RegExp(r'[,\n]+'))
                      .map((tag) => tag.trim())
                      .where((tag) => tag.isNotEmpty && !tags.contains(tag));
                  tags.addAll(added.toList());
                  updateTags();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<String?> _addProfileTag(String label) {
    return showDialog<String>(
      context: context,
      builder: (dialog) {
        var value = '';
        return AlertDialog(
          backgroundColor: CaretakerProfileColors.surface,
          title: Text('Add $label'),
          content: TextField(
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(labelText: tr('Enter $label')),
            onChanged: (next) => value = next.trim(),
            onSubmitted: (next) => Navigator.of(dialog).pop(next.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: CaretakerProfileColors.primary,
              ),
              onPressed: () => Navigator.of(dialog).pop(value),
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  Widget _profileEditorField(FormFieldSpec field) {
    if (field.type == FieldType.image ||
        field.type == FieldType.file ||
        field.type == FieldType.toggle) {
      return _build(field);
    }

    final label = field.required ? '${field.label} *' : field.label;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: CaretakerProfileColors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Semantics(
          label: tr(label),
          child: switch (field.name) {
            'gender' => _profileGenderField(field),
            'skills' || 'languages' => _profileTagsField(field),
            _ => _build(field),
          },
        ),
      ],
    );
  }

  Widget _profileEditor() {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: CaretakerProfileColors.background,
        appBar: CaretakerProfileAppBar(
          widget.title,
          busy: _busy,
          icon: Icons.badge_outlined,
        ),
        body: CaretakerProfileBackdrop(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _profileEditorContent()),
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        color: CaretakerProfileColors.background,
                        border: Border(
                          top: BorderSide(
                            color: CaretakerProfileColors.tonalBorder,
                          ),
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_error case final message?) ...[
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 90,
                                ),
                                child: SingleChildScrollView(
                                  child: Text(
                                    message,
                                    style: const TextStyle(
                                      color: CaretakerProfileColors.danger,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            ProfileActionButton(
                              label: widget.submitLabel,
                              leadingIcon: Icons.check_rounded,
                              busy: _busy,
                              onPressed: _submit,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _serviceStartContent(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ServiceBanner(
          titlePrefix: 'Start',
          message: 'Begin a new service for your accepted assignment.',
          artwork: ServiceBannerArt.start,
        ),
        const SizedBox(height: 10),
        PremiumCard(
          radius: 17,
          padding: const EdgeInsets.all(11),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFFCFAFD)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < widget.fields.length; index++) ...[
                if (index > 0) const SizedBox(height: 9),
                Text(
                  widget.fields[index].required
                      ? '${widget.fields[index].label} *'
                      : widget.fields[index].label,
                  style: theme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                _build(widget.fields[index]),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        PremiumCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(11, 10, 11, 12),
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFFEEE4F3), Color(0xFFFCFAFD)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFA585BC), AppColors.primaryDark],
                      ),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(Icons.verified_user_rounded, size: 17, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Before You Start',
                      style: theme.titleSmall?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              for (final message in const [
                'Select the correct accepted assignment.',
                'Make sure today’s check-in is open.',
                'Add location or notes if needed.',
              ])
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 17),
                      const SizedBox(width: 8),
                      Expanded(child: Text(message, style: theme.bodyMedium)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _documentUploadContent(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final attachment = _file;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PremiumCard(
          radius: 18,
          padding: const EdgeInsets.all(14),
          gradient: const LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: [Color(0xFF2BAE9F), Color(0xFF6DA8A0), Color(0xFF6F9A94)],
          ),
          child: Row(
            children: [
              const Icon(Icons.cloud_upload_rounded, size: 42, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title, style: theme.titleLarge?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w800,
                    )),
                    const SizedBox(height: 4),
                    Text('Add a new document to your profile.',
                      style: theme.bodySmall?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PremiumCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader('Document Details', icon: Icons.description_outlined),
              for (final field in widget.fields)
                if (field.type != FieldType.file)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: _documentDetailField(context, field),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PremiumCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader('Attachment', icon: Icons.attach_file_rounded),
              const SizedBox(height: 6),
              Material(
                color: AppColors.tonal,
                borderRadius: BorderRadius.circular(13),
                clipBehavior: Clip.antiAlias,
                child: CustomPaint(
                  foregroundPainter: const _DocumentAttachmentOutline(),
                  child: InkWell(
                    onTap: _busy || _pickingAttachment ? null : _pickDocumentAttachment,
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.cloud_upload_outlined,
                            color: AppColors.primary,
                            size: 29,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            attachment == null ? 'Choose a file *' : attachment.name,
                            textAlign: TextAlign.center,
                            style: theme.labelLarge?.copyWith(color: AppColors.primaryDark),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            attachment == null
                                ? 'Max size: 2.5 MB'
                                : '${(attachment.size / 1024).toStringAsFixed(0)} KB · Tap to replace',
                            textAlign: TextAlign.center,
                            style: theme.bodySmall?.copyWith(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_serverErrors['document_file'] case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error, style: const TextStyle(color: AppColors.danger)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _documentDetailField(BuildContext context, FormFieldSpec field) {
    final label = Text(
      field.required ? '${field.label} *' : field.label,
      style: Theme.of(context).textTheme.labelLarge,
    );
    final input = _build(field);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 265 ||
            MediaQuery.textScalerOf(context).scale(14) > 17) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [label, const SizedBox(height: 5), input],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 86,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: label,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: input),
          ],
        );
      },
    );
  }

  Future<void> _pickDocumentAttachment() async {
    if (_pickingAttachment || _busy) return;
    setState(() => _pickingAttachment = true);
    try {
      final file = await pickUpload(context);
      if (file == null || !mounted) return;
      setState(() {
        _file = file;
        _serverErrors = {..._serverErrors}..remove('document_file');
        _error = null;
      });
    } finally {
      if (mounted) setState(() => _pickingAttachment = false);
    }
  }

  Widget _availabilityPage(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final day = widget.fields.firstWhere((field) => field.name == 'day');
    final start = widget.fields.firstWhere((field) => field.name == 'start_time');
    final end = widget.fields.firstWhere((field) => field.name == 'end_time');
    final available = _values['is_available'] == true;
    final duration = availabilityDuration(_text[start.name]?.text, _text[end.name]?.text);
    final editing = day.initial != null;

    Widget labeled(FormFieldSpec field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          field.required ? '${field.label} *' : field.label,
          style: theme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        _build(field),
      ],
    );

    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: CompactPageHeader(
          widget.title,
          icon: Icons.calendar_month_outlined,
          busy: _busy,
        ),
        body: SafeArea(
          child: AvailabilityBackdrop(
            child: AbsorbPointer(
              absorbing: _busy,
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AvailabilityBanner(
                        title: editing ? 'Update Your Schedule' : 'Set Your Schedule',
                        subtitle: editing
                            ? 'Modify your availability for the selected day.'
                            : 'Choose your working hours for the selected day.',
                        showLeaves: true,
                      ),
                      const SizedBox(height: 11),
                      PremiumCard(
                        radius: 16,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            labeled(day),
                            const SizedBox(height: 10),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                if (constraints.maxWidth < 235 ||
                                    MediaQuery.textScalerOf(context).scale(14) > 20) {
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      labeled(start),
                                      const SizedBox(height: 10),
                                      labeled(end),
                                    ],
                                  );
                                }
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: labeled(start)),
                                    const SizedBox(width: 10),
                                    Expanded(child: labeled(end)),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 9),
                      PremiumCard(
                        radius: 16,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        child: Material(
                          type: MaterialType.transparency,
                          child: SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                            secondary: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: available ? AppColors.successBg : AppColors.dangerBg,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(7),
                                child: Icon(
                                  available ? Icons.event_available_rounded : Icons.event_busy_rounded,
                                  color: available ? AppColors.success : AppColors.danger,
                                  size: 21,
                                ),
                              ),
                            ),
                            title: Text(
                              available ? 'Available' : 'Unavailable',
                              style: theme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            subtitle: Text(
                              available
                                  ? 'Accept work during this time slot.'
                                  : 'Unavailable for work during this time slot.',
                              style: theme.bodySmall,
                            ),
                            value: available,
                            onChanged: _busy ? null : (value) => _select('is_available', value),
                          ),
                        ),
                      ),
                      const SizedBox(height: 9),
                      PremiumCard(
                        radius: 15,
                        padding: const EdgeInsets.all(11),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF8F5FB), Color(0xFFEAE3F0)],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.hourglass_bottom_rounded, color: AppColors.primaryDark),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Duration', style: theme.labelMedium),
                                  Text(
                                    duration ?? '—',
                                    style: theme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_error case final error?) ...[
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 90),
                          child: SingleChildScrollView(
                            child: Text(error, style: const TextStyle(color: AppColors.danger)),
                          ),
                        ),
                        const SizedBox(height: 7),
                      ],
                      AvailabilityButton(
                        label: _busy ? 'Saving…' : widget.submitLabel,
                        icon: Icons.check_rounded,
                        onPressed: _busy ? null : _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.availabilityStyle) return _availabilityPage(context);
    if (_usesProfileEditor) return _profileEditor();

    if (widget.profileStyle || widget.accountProfileStyle) {
      final icon = _isPasswordForm
          ? Icons.lock_outline_rounded
          : Icons.edit_outlined;
      return PopScope(
        canPop: !_busy,
        child: Scaffold(
          backgroundColor: CaretakerProfileColors.background,
          appBar: CaretakerProfileAppBar(
            _isPasswordForm ? 'Change Password' : 'Edit Profile',
            icon: icon,
            busy: _busy,
          ),
          body: CaretakerProfileBackdrop(
            child: SafeArea(
              child: Form(key: _formKey, child: _profileContent(context)),
            ),
          ),
        ),
      );
    }
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        // Going back is ignored while the form is being sent.
        appBar: PageAppBar(
          widget.title,
          useCaretakerStyle: widget.checkInStyle,
          icon: widget.serviceStartStyle
              ? Icons.play_arrow_rounded
              : widget.documentUploadStyle
              ? Icons.upload_file_rounded
              : Icons.article_outlined,
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: widget.checkInStyle
                ? Stack(
              fit: StackFit.expand,
              children: [
                const IgnorePointer(
                  child: CustomPaint(painter: _CheckInBackdrop()),
                ),
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
                  child: _checkInContent(context),
                ),
              ],
            )
                : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: widget.documentUploadStyle || widget.serviceStartStyle
                        ? const EdgeInsets.fromLTRB(16, 12, 16, 8)
                        : const EdgeInsets.fromLTRB(20, 12, 20, 8),
                    child: widget.serviceStartStyle
                        ? _serviceStartContent(context)
                        : widget.documentUploadStyle
                        ? _documentUploadContent(context)
                        : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final field in widget.fields) ...[
                          _build(field),
                          const SizedBox(height: 16),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error != null) ...[
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxHeight: 90,
                          ),
                          child: SingleChildScrollView(
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (widget.serviceStartStyle)
                        ServiceStartButton(
                          label: widget.submitLabel,
                          busy: _busy,
                          onPressed: _pickingAttachment ? null : _submit,
                        )
                      else
                        PrimaryButton(
                          label: widget.submitLabel,
                          busy: _busy,
                          leadingIcon: widget.documentUploadStyle
                              ? Icons.upload_rounded
                              : null,
                          showArrow: !widget.documentUploadStyle,
                          onPressed: _pickingAttachment ? null : _submit,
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

class _DocumentAttachmentOutline extends CustomPainter {
  const _DocumentAttachmentOutline();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 1 || size.height <= 1) return;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1),
        const Radius.circular(12.5),
      ));
    final paint = Paint()
      ..color = AppColors.primaryLight
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final metric = path.computeMetrics().first;
    for (var start = 0.0; start < metric.length; start += 8) {
      final end = (start + 4).clamp(start, metric.length).toDouble();
      canvas.drawPath(metric.extractPath(start, end), paint);
    }
  }

  @override
  bool shouldRepaint(_DocumentAttachmentOutline oldDelegate) => false;
}

class _CheckInBanner extends StatelessWidget {
  const _CheckInBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF6F3FA), Color(0xFFEAE4F2)],
        ),
        border: Border.all(color: Colors.white, width: 1.5),
        borderRadius: BorderRadius.circular(21),
        boxShadow: AppColors.heroShadow,
      ),
      child: Row(
        children: [
          const ExcludeSemantics(
            child: SizedBox(
              width: 106,
              height: 79,
              child: CustomPaint(painter: _CheckInMapArt()),
            ),
          ),
          const SizedBox(width: 10),
          const SizedBox(
            width: 1,
            height: 62,
            child: ColoredBox(color: Color(0xFFBFB1D4)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Let’s Check In',
                  style: theme.titleLarge?.copyWith(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Select your assignment, share your location and add remarks to check in.',
                  style: theme.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Path _checkInPin() => Path()
  ..moveTo(0, 30)
  ..cubicTo(-6, 23, -21, 6, -21, -5)
  ..cubicTo(-21, -17, -12, -26, 0, -26)
  ..cubicTo(12, -26, 21, -17, 21, -5)
  ..cubicTo(21, 6, 6, 23, 0, 30)
  ..close();

class _CheckInMapArt extends CustomPainter {
  const _CheckInMapArt();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 106, size.height / 79);

    final map = Path()
      ..moveTo(4, 70)
      ..lineTo(15, 47)
      ..lineTo(32, 43)
      ..lineTo(52, 49)
      ..lineTo(73, 43)
      ..lineTo(91, 47)
      ..lineTo(102, 70)
      ..lineTo(78, 66)
      ..lineTo(53, 74)
      ..lineTo(27, 67)
      ..close();
    canvas.drawShadow(map, AppColors.primary, 5, false);
    canvas.drawPath(
      map.shift(const Offset(0, 2)),
      Paint()..color = AppColors.primaryLight,
    );
    const mapBounds = Rect.fromLTWH(4, 43, 98, 31);
    canvas.drawPath(
      map,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEBE4F3), Color(0xFFC3B5D8)],
        ).createShader(mapBounds),
    );
    canvas.save();
    canvas.clipPath(map);
    final roads = Path()
      ..moveTo(4, 59)
      ..lineTo(29, 53)
      ..lineTo(53, 59)
      ..lineTo(76, 53)
      ..lineTo(102, 59)
      ..moveTo(33, 42)
      ..lineTo(27, 68)
      ..moveTo(53, 48)
      ..lineTo(53, 73)
      ..moveTo(72, 42)
      ..lineTo(79, 67);
    canvas.drawPath(
      roads,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();

    final rays = Path()
      ..moveTo(70, 12)
      ..lineTo(72, 5)
      ..moveTo(77, 17)
      ..lineTo(83, 11)
      ..moveTo(80, 24)
      ..lineTo(88, 23);
    canvas.drawPath(
      rays,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2,
    );

    canvas.save();
    canvas.translate(53, 31);
    canvas.scale(.85);
    final pin = _checkInPin();
    canvas.drawShadow(pin, AppColors.primaryDark, 4, false);
    canvas.drawPath(
      pin,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB396CC), AppColors.primary, AppColors.primaryDark],
        ).createShader(const Rect.fromLTWH(-21, -26, 42, 56)),
    );
    canvas.drawCircle(const Offset(0, -5), 11, Paint()..color = Colors.white);
    canvas.drawPath(
      Path()
        ..moveTo(-5.5, -5)
        ..lineTo(-1.4, -.8)
        ..lineTo(5.5, -8.3),
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2.8,
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CheckInMapArt oldDelegate) => false;
}

class _CheckInBackdrop extends CustomPainter {
  const _CheckInBackdrop();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final page = Offset.zero & size;
    canvas.drawRect(
      page,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF0EDF5), Color(0xFFF9F7FB), Color(0xFFEEEAF4)],
        ).createShader(page),
    );

    final artHeight = size.height < 155 ? size.height : 155.0;
    canvas.save();
    canvas.translate(0, size.height - artHeight);
    canvas.scale(size.width / 400, artHeight / 155);
    final wave = Path()
      ..moveTo(0, 85)
      ..cubicTo(78, 48, 139, 134, 241, 115)
      ..cubicTo(299, 104, 352, 125, 400, 52)
      ..lineTo(400, 155)
      ..lineTo(0, 155)
      ..close();
    canvas.drawPath(wave, Paint()..color = const Color(0xFFBFE2DD));
    final lowerWave = Path()
      ..moveTo(0, 117)
      ..cubicTo(99, 79, 199, 154, 301, 132)
      ..cubicTo(345, 121, 376, 98, 400, 78)
      ..lineTo(400, 155)
      ..lineTo(0, 155)
      ..close();
    canvas.drawPath(lowerWave, Paint()..color = const Color(0xFFD2C7E1));

    final route = Path()
      ..moveTo(196, 118)
      ..cubicTo(237, 114, 250, 64, 284, 75)
      ..cubicTo(304, 79, 327, 103, 352, 79);
    final routePaint = Paint()
      ..color = const Color(0xFFB29ECA)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;
    for (final metric in route.computeMetrics()) {
      for (var offset = 0.0; offset < metric.length; offset += 9) {
        final end = offset + 4.5;
        canvas.drawPath(
          metric.extractPath(offset, end < metric.length ? end : metric.length),
          routePaint,
        );
      }
    }

    canvas.translate(353, 53);
    canvas.scale(.78);
    canvas.drawPath(
      _checkInPin(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD7CCE6), Color(0xFFAF9CC6)],
        ).createShader(const Rect.fromLTWH(-21, -26, 42, 56)),
    );
    canvas.drawCircle(
      const Offset(0, -6),
      9,
      Paint()..color = const Color(0xFFF7F4FA),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CheckInBackdrop oldDelegate) => false;
}

class _ProfileWaves extends CustomPainter {
  const _ProfileWaves({this.banner = false});

  final bool banner;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final bottom = size.height;
    final height = banner ? 28.0 : 68.0;
    final wave = Path()
      ..moveTo(0, bottom - height * .4)
      ..cubicTo(
        width * .30,
        bottom - height * 1.20,
        width * .44,
        bottom + height * .40,
        width * .70,
        bottom - height * .30,
      )
      ..quadraticBezierTo(
        width * .89,
        bottom - height * .90,
        width,
        bottom - height,
      )
      ..lineTo(width, bottom)
      ..lineTo(0, bottom)
      ..close();
    canvas.drawPath(
      wave,
      Paint()
        ..color = banner ? const Color(0x32FFFFFF) : const Color(0x38A893BF),
    );
    if (banner) return;
    final lowerWave = Path()
      ..moveTo(0, bottom - height * .22)
      ..cubicTo(
        width * .24,
        bottom - height * .85,
        width * .39,
        bottom + height * .38,
        width * .68,
        bottom - height * .18,
      )
      ..quadraticBezierTo(
        width * .86,
        bottom - height * .50,
        width,
        bottom - height * .55,
      )
      ..lineTo(width, bottom)
      ..lineTo(0, bottom)
      ..close();
    canvas.drawPath(lowerWave, Paint()..color = const Color(0x3283689F));
  }

  @override
  bool shouldRepaint(covariant _ProfileWaves oldDelegate) =>
      oldDelegate.banner != banner;
}
