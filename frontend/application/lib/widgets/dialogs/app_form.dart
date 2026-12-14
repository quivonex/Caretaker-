import 'package:flutter/material.dart';

import '../../api/upload_file.dart';
import '../../utils/json.dart';
import '../common/design_variant.dart';
import '../text_fields/form_field_spec.dart';
import 'app_form_admin.dart' as admin;
import 'app_form_caretaker.dart' as caretaker;

typedef FormSubmit = Future<String> Function(Json values, UploadFile? file);

/// Opens a full screen form; see [useCaretakerDesign] for which design is
/// shown. Returns true when it was submitted successfully.
Future<bool> showAppForm(
  BuildContext context, {
  required String title,
  required List<FormFieldSpec> fields,
  required FormSubmit onSubmit,
  String submitLabel = 'Save',
  bool checkInStyle = false,
}) =>
    useCaretakerDesign(context)
        ? caretaker.showAppForm(
            context,
            title: title,
            fields: fields,
            onSubmit: onSubmit,
            submitLabel: submitLabel,
            checkInStyle: checkInStyle,
          )
        : admin.showAppForm(
            context,
            title: title,
            fields: fields,
            onSubmit: onSubmit,
            submitLabel: submitLabel,
          );
