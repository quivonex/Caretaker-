import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_config.dart';
import '../../models/documents/document_model.dart';
import '../../models/request/document_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'options.dart';
import 'prompts.dart';

Future<bool> _openFile(BuildContext context, String path) async {
  var opened = false;
  try {
    opened = await launchUrl(Uri.parse(AppConfig.mediaUrl(path)),
        mode: LaunchMode.externalApplication);
  } catch (_) {
    opened = false;
  }
  if (!opened && context.mounted) {
    showMessage(context, 'Could not open the file.', error: true);
  }
  return false;
}

ResourceConfig<DocumentModel> documentConfig(BuildContext context) {
  final api = context.services.documents;
  final isAdmin = context.isAdmin;
  final myId = context.currentUser?.id ?? 0;

  Future<bool> moderate(BuildContext context, DocumentModel d, bool approve) =>
      showAppForm(
        context,
        title: approve ? 'Approve document' : 'Reject document',
        submitLabel: approve ? 'Approve' : 'Reject',
        fields: [
          FormFieldSpec('admin_remarks', 'Remarks',
              type: FieldType.multiline, required: !approve),
        ],
        onSubmit: (values, _) {
          final request = DocumentModerateRequest.fromForm(
              <String, dynamic>{...values, 'document_id': d.id});
          return approve ? api.approve(request) : api.reject(request);
        },
      );

  return ResourceConfig<DocumentModel>(
    title: 'Documents',
    icon: Icons.description_outlined,
    load: isAdmin ? api.all : api.mine,
    emptyMessage: 'No documents uploaded.',
    titleOf: (d) => d.title,
    subtitleOf: (d) =>
        '${Fmt.label(d.documentType)}${isAdmin ? ' - ${d.userEmail}' : ''}',
    statusOf: (d) => d.status,
    fields: [
      InfoField('Type', (d) => Fmt.label(d.documentType), column: true),
      InfoField('Owner', (d) => d.userEmail, column: isAdmin),
      InfoField('Uploaded by', (d) => d.uploadedByEmail),
      InfoField('Description', (d) => d.description),
      InfoField('Admin remarks', (d) => d.adminRemarks),
      InfoField('Verified by', (d) => d.verifiedByEmail),
      InfoField('Verified at', (d) => Fmt.dateTime(d.verifiedAt)),
      InfoField('Uploaded', (d) => Fmt.dateTime(d.createdAt), column: true),
    ],
    actions: [
      ItemAction(
        label: 'Open file',
        icon: Icons.open_in_new,
        run: (context, d) => _openFile(context, d.documentFile),
      ),
      ItemAction(
        label: 'Edit',
        icon: Icons.edit_outlined,
        run: (context, d) => showAppForm(
          context,
          title: 'Edit document',
          fields: [
            FormFieldSpec('title', 'Title', required: true, initial: d.title),
            FormFieldSpec('document_type', 'Type',
                type: FieldType.dropdown,
                required: true,
                initial: d.documentType,
                options: choiceOptions(Choices.documentType)),
            FormFieldSpec('description', 'Description',
                type: FieldType.multiline, initial: d.description),
            const FormFieldSpec('document_file', 'Replace file',
                type: FieldType.file),
          ],
          onSubmit: (values, file) => api.update(
              DocumentUpdateRequest.fromForm(
                  <String, dynamic>{...values, 'document_id': d.id}),
              file),
        ),
      ),
      if (isAdmin) ...[
        ItemAction(
          label: 'Approve',
          icon: Icons.check_circle_outline,
          visible: (d) => d.status != 'APPROVED',
          run: (context, d) => moderate(context, d, true),
        ),
        ItemAction(
          label: 'Reject',
          icon: Icons.block,
          danger: true,
          visible: (d) => d.status != 'REJECTED',
          run: (context, d) => moderate(context, d, false),
        ),
      ],
      ItemAction(
        label: 'Delete',
        icon: Icons.delete_outline,
        danger: true,
        run: (context, d) => confirmAndRun(context,
            title: 'Delete',
            message: 'Delete ${d.title}?',
            danger: true,
            action: () => api.delete(d.id)),
      ),
    ],
    listActions: [
      ListAction(
        'Upload',
        Icons.upload_file,
        (context) => showAppForm(
          context,
          title: 'Upload document',
          submitLabel: 'Upload',
          fields: [
            FormFieldSpec('document_type', 'Type',
                type: FieldType.dropdown,
                required: true,
                options: choiceOptions(Choices.documentType)),
            const FormFieldSpec('title', 'Title', required: true),
            const FormFieldSpec('description', 'Description',
                type: FieldType.multiline),
            if (isAdmin)
              const FormFieldSpec('user_id', 'Upload for user ID (optional)',
                  type: FieldType.integer),
            const FormFieldSpec('document_file', 'File',
                type: FieldType.file, required: true),
          ],
          onSubmit: (values, file) => api.upload(
              DocumentUploadRequest.fromForm(
                  <String, dynamic>{...values, 'user': values['user_id'] ?? myId}),
              file!),
        ),
      ),
    ],
    filters: [
      choiceFilter('Type', Choices.documentType, api.byType),
      if (isAdmin)
        choiceFilter('Status', Choices.documentStatus, api.byStatus),
    ],
  );
}
