import 'dart:convert';

import 'package:flutter/material.dart';

import '../../models/audit_logs/audit_log_model.dart';
import '../../models/request/audit_log_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/cards/info_card.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';
import '../shared/options.dart';
import '../shared/prompts.dart';

class AuditLogsScreen extends StatelessWidget {
  const AuditLogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.services.auditLogs;
    return ResourcePage<AuditLogModel>(
      config: ResourceConfig<AuditLogModel>(
        title: 'Audit Logs',
        icon: Icons.history,
        load: api.all,
        emptyMessage: 'No audit entries.',
        notice:
            'The backend does not log actions automatically. Only entries added through the API appear here.',
        titleOf: (l) => l.description,
        subtitleOf: (l) =>
            '${Fmt.label(l.action)} - ${Fmt.label(l.module)}',
        fields: [
          InfoField('Action', (l) => Fmt.label(l.action), column: true),
          InfoField('Module', (l) => Fmt.label(l.module), column: true),
          InfoField('User', (l) => l.userEmail, column: true),
          InfoField('IP address', (l) => l.ipAddress),
          InfoField('Method', (l) => l.requestMethod),
          InfoField('Endpoint', (l) => l.endpoint),
          InfoField('User agent', (l) => l.userAgent),
          InfoField('Time', (l) => Fmt.dateTime(l.createdAt), column: true),
        ],
        extra: (context, l) => InfoCard(title: 'Data', rows: [
          MapEntry('Old', l.oldData == null ? '-' : jsonEncode(l.oldData)),
          MapEntry('New', l.newData == null ? '-' : jsonEncode(l.newData)),
        ]),
        listActions: [
          ListAction(
            'Add entry',
            Icons.add,
            (context) => showAppForm(
              context,
              title: 'New audit entry',
              fields: [
                FormFieldSpec('action', 'Action',
                    type: FieldType.dropdown,
                    required: true,
                    options: choiceOptions(Choices.auditAction)),
                FormFieldSpec('module', 'Module',
                    type: FieldType.dropdown,
                    required: true,
                    options: choiceOptions(Choices.auditModule)),
                const FormFieldSpec('description', 'Description',
                    type: FieldType.multiline, required: true),
                const FormFieldSpec('object_id', 'Object ID'),
              ],
              onSubmit: (values, _) =>
                  api.create(AuditLogCreateRequest.fromForm(values)),
            ),
          ),
        ],
        filters: [
          choiceFilter('Module', Choices.auditModule, api.byModule),
          choiceFilter('Action', Choices.auditAction, api.byAction),
          dateRangeFilter('Date range', api.byDate),
          valueFilter(
            'User',
            const FormFieldSpec('user_id', 'User ID',
                type: FieldType.integer, required: true),
            (value) => api.byUser(asInt(value)),
          ),
          valueFilter(
            'Server search',
            const FormFieldSpec('search', 'Search text', required: true),
            (value) => api.search('$value'),
          ),
        ],
      ),
    );
  }
}
