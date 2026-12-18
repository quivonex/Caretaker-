import 'package:flutter/services.dart';

import '../../utils/json.dart';
import '../../utils/validators.dart';

enum FieldType {
  text,
  multiline,
  email,
  password,
  phone,
  integer,
  decimal,
  date,
  time,
  dateTime,
  dropdown,
  toggle,
  tags,
  file,
  image,
}

class Option {
  const Option(this.value, this.label);

  final Object value;
  final String label;
}

/// Description of one input of an [AppForm]. [name] is the backend field name.
class FormFieldSpec {
  const FormFieldSpec(
    this.name,
    this.label, {
    this.type = FieldType.text,
    this.required = false,
    this.initial,
    this.options,
    this.loadOptions,
    this.dependsOn,
    this.validator,
    this.helper,
    this.formatters,
    this.maxLength,
  });

  /// Formats text while typing (e.g. IFSC in capitals).
  final List<TextInputFormatter>? formatters;
  final int? maxLength;

  final String name;
  final String label;
  final FieldType type;
  final bool required;
  final Object? initial;

  /// Fixed dropdown options.
  final List<Option>? options;

  /// Dropdown options loaded from the backend.
  final Future<List<Option>> Function(Json values)? loadOptions;

  /// Name of a field whose change reloads [loadOptions].
  final String? dependsOn;

  final Validator? validator;
  final String? helper;
}
