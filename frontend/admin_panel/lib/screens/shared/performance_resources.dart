import 'package:flutter/material.dart';

import '../../models/performance/performance_model.dart';
import '../../models/request/performance_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'prompts.dart';

ResourceConfig<PerformanceModel> performanceConfig(BuildContext context) {
  final api = context.services.performance;
  final lookup = context.lookup;
  final isAdmin = context.isAdmin;
  return ResourceConfig<PerformanceModel>(
    title: 'Performance',
    icon: Icons.insights_outlined,
    load: isAdmin ? api.all : api.mine,
    emptyMessage: 'No performance reports yet.',
    titleOf: (p) => 'Score ${p.performanceScore}',
    subtitleOf: (p) =>
        '${Fmt.date(p.periodStart)} to ${Fmt.date(p.periodEnd)}${isAdmin ? '\n${p.caretakerEmail}' : ''}',
    statusOf: (p) => p.performanceStatus,
    fields: [
      InfoField('Caretaker', (p) => p.caretakerEmail, column: isAdmin),
      InfoField('From', (p) => Fmt.date(p.periodStart), column: true),
      InfoField('To', (p) => Fmt.date(p.periodEnd), column: true),
      InfoField('Assignments', (p) => '${p.totalAssignments}'),
      InfoField('Completed', (p) => '${p.completedAssignments}', column: true),
      InfoField('Cancelled', (p) => '${p.cancelledAssignments}'),
      InfoField('Attendance days', (p) => '${p.totalAttendanceDays}'),
      InfoField('Working hours', (p) => p.totalWorkingHours),
      InfoField('Average rating', (p) => p.averageRating, column: true),
      InfoField('Ratings', (p) => '${p.totalRatings}'),
      InfoField('Strengths', (p) => p.strengths),
      InfoField('Improvement areas', (p) => p.improvementAreas),
      InfoField('Admin remarks', (p) => p.adminRemarks),
    ],
    actions: !isAdmin
        ? const []
        : [
            ItemAction(
              label: 'Edit remarks',
              icon: Icons.edit_outlined,
              run: (context, p) => showAppForm(
                context,
                title: 'Edit remarks',
                fields: [
                  FormFieldSpec('strengths', 'Strengths',
                      type: FieldType.multiline, initial: p.strengths),
                  FormFieldSpec('improvement_areas', 'Improvement areas',
                      type: FieldType.multiline, initial: p.improvementAreas),
                  FormFieldSpec('admin_remarks', 'Admin remarks',
                      type: FieldType.multiline, initial: p.adminRemarks),
                ],
                onSubmit: (values, _) => api.update(
                    PerformanceUpdateRequest.fromForm(
                        <String, dynamic>{...values, 'report_id': p.id})),
              ),
            ),
            ItemAction(
              label: 'Recalculate',
              icon: Icons.autorenew,
              run: (context, p) => runAction(
                  context,
                  () => api.generate(PerformanceGenerateRequest(
                        caretakerId: p.caretaker,
                        periodStart: p.periodStart,
                        periodEnd: p.periodEnd,
                      ))),
            ),
            ItemAction(
              label: 'Delete',
              icon: Icons.delete_outline,
              danger: true,
              run: (context, p) => confirmAndRun(context,
                  title: 'Delete',
                  message: 'Delete this report?',
                  danger: true,
                  action: () => api.delete(p.id)),
            ),
          ],
    listActions: [
      if (isAdmin)
        ListAction(
          'Generate',
          Icons.add_chart,
          (context) => showAppForm(
            context,
            title: 'Generate performance report',
            submitLabel: 'Generate',
            fields: [
              FormFieldSpec('caretaker_id', 'Caretaker',
                  type: FieldType.dropdown,
                  required: true,
                  loadOptions: lookup.caretakerUsers),
              const FormFieldSpec('period_start', 'From',
                  type: FieldType.date, required: true),
              const FormFieldSpec('period_end', 'To',
                  type: FieldType.date, required: true),
            ],
            onSubmit: (values, _) =>
                api.generate(PerformanceGenerateRequest.fromForm(values)),
          ),
        ),
    ],
    filters: !isAdmin
        ? const []
        : [
            choiceFilter('Status', Choices.performanceStatus, api.byStatus),
            dateRangeFilter('Period', api.byDate),
            valueFilter(
              'Caretaker',
              FormFieldSpec('caretaker', 'Caretaker',
                  type: FieldType.dropdown,
                  required: true,
                  loadOptions: lookup.caretakerUsers),
              (value) => api.byCaretaker(asInt(value)),
            ),
          ],
  );
}
