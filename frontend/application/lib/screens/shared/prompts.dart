import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';

/// Asks for values without calling the backend. Null when cancelled.
Future<Json?> promptValues(
  BuildContext context,
  String title,
  List<FormFieldSpec> fields,
) async {
  Json? result;
  final ok = await showAppForm(
    context,
    title: title,
    fields: fields,
    submitLabel: 'Apply',
    onSubmit: (values, _) async {
      result = values;
      return '';
    },
  );
  return ok ? result : null;
}

ListFilter<T> choiceFilter<T>(
  String label,
  List<String> values,
  Future<List<T>> Function(String value) load,
) {
  return ListFilter<T>(label, (context) async {
    final value = await showDialog<String>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: Text(label),
        children: [
          for (final v in values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, v),
              child: Text(Fmt.label(v)),
            ),
        ],
      ),
    );
    if (value == null) return null;
    return () => load(value);
  });
}

ListFilter<T> dateFilter<T>(
  String label,
  Future<List<T>> Function(String date) load,
) {
  return ListFilter<T>(label, (context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null) return null;
    final value = Fmt.apiDate(date);
    return () => load(value);
  });
}

ListFilter<T> dateRangeFilter<T>(
  String label,
  Future<List<T>> Function(String start, String end) load,
) {
  return ListFilter<T>(label, (context) async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (range == null) return null;
    final start = Fmt.apiDate(range.start);
    final end = Fmt.apiDate(range.end);
    return () => load(start, end);
  });
}

/// A filter that needs one form value (search text, a record from a list, ...).
ListFilter<T> valueFilter<T>(
  String label,
  FormFieldSpec field,
  Future<List<T>> Function(Object value) load,
) {
  return ListFilter<T>(label, (context) async {
    final values = await promptValues(context, label, [field]);
    final value = values?[field.name];
    if (value == null) return null;
    return () => load(value as Object);
  });
}
