import 'package:flutter/material.dart';

import '../../models/ratings/rating_model.dart';
import '../../models/request/rating_requests.dart';
import '../../utils/helpers.dart';
import '../../widgets/cards/info_card.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';

const List<Option> _stars = [
  Option(5, '5 - Excellent'),
  Option(4, '4 - Good'),
  Option(3, '3 - Average'),
  Option(2, '2 - Poor'),
  Option(1, '1 - Very poor'),
];

Future<bool> createRatingForm(BuildContext context, {int? assignmentId}) {
  final services = context.services;
  return showAppForm(
    context,
    title: 'Rate service',
    submitLabel: 'Submit',
    fields: [
      FormFieldSpec('assignment_id', 'Caretaker visit',
          type: FieldType.dropdown,
          required: true,
          initial: assignmentId,
          loadOptions: context.lookup.ratableAssignments,
          helper: 'Choose the caretaker you want to rate.'),
      const FormFieldSpec('rating', 'Rating',
          type: FieldType.dropdown, required: true, options: _stars),
      const FormFieldSpec('review', 'Review', type: FieldType.multiline),
    ],
    onSubmit: (values, _) =>
        services.ratings.create(RatingCreateRequest.fromForm(values)),
  );
}

Future<void> showRatingSummary(BuildContext context, int caretakerUserId) {
  final services = context.services;
  return showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Rating summary'),
      content: SizedBox(
        width: 360,
        height: 180,
        child: AsyncView(
          load: () => services.ratings.caretakerSummary(caretakerUserId),
          builder: (_, summary, __) => SingleChildScrollView(
            child: InfoCard(rows: [
              MapEntry('Caretaker', summary.caretakerEmail),
              MapEntry('Average', summary.averageRating),
              MapEntry('Ratings', '${summary.totalRatings}'),
            ]),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Close')),
      ],
    ),
  );
}

String ratingStatus(RatingModel r) => r.isApproved
    ? 'APPROVED'
    : (r.moderatedAt != null ? 'REJECTED' : 'PENDING');

ResourceConfig<RatingModel> ratingConfig(BuildContext context) {
  final api = context.services.ratings;
  final isAdmin = context.isAdmin;
  final isCustomer = context.isCustomer;

  Future<bool> moderate(BuildContext context, RatingModel r, bool approve) =>
      showAppForm(
        context,
        title: approve ? 'Approve rating' : 'Reject rating',
        submitLabel: approve ? 'Approve' : 'Reject',
        fields: const [
          FormFieldSpec('admin_response', 'Response', type: FieldType.multiline),
        ],
        onSubmit: (values, _) {
          final request = RatingModerateRequest.fromForm(
              <String, dynamic>{...values, 'rating_id': r.id});
          return approve ? api.approve(request) : api.reject(request);
        },
      );

  return ResourceConfig<RatingModel>(
    title: 'Ratings & Reviews',
    icon: Icons.star_outline,
    load: isAdmin ? api.all : (isCustomer ? api.mine : api.receivedByMe),
    emptyMessage: 'No ratings yet.',
    titleOf: (r) => '${'★' * r.rating.clamp(0, 5).toInt()}  ${r.rating}/5',
    subtitleOf: (r) => Fmt.text(r.review),
    statusOf: ratingStatus,
    fields: [
      InfoField('Customer', (r) => r.customerEmail, column: isAdmin),
      InfoField('Caretaker', (r) => r.caretakerEmail, column: true),
      if (!context.isCaretaker)
        InfoField('Assignment', (r) => '#${r.assignment}', column: true),
      InfoField('Review', (r) => r.review, column: true),
      InfoField('Admin response', (r) => r.adminResponse),
      InfoField('Created', (r) => Fmt.dateTime(r.createdAt)),
    ],
    actions: [
      if (isCustomer)
        ItemAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          visible: (r) => !r.isApproved,
          run: (context, r) => showAppForm(
            context,
            title: 'Edit rating',
            fields: [
              FormFieldSpec('rating', 'Rating',
                  type: FieldType.dropdown,
                  required: true,
                  initial: r.rating,
                  options: _stars),
              FormFieldSpec('review', 'Review',
                  type: FieldType.multiline, initial: r.review),
            ],
            onSubmit: (values, _) => api.update(RatingUpdateRequest.fromForm(
                <String, dynamic>{...values, 'rating_id': r.id})),
          ),
        ),
      if (isAdmin) ...[
        ItemAction(
          label: 'Approve',
          icon: Icons.check_circle_outline,
          visible: (r) => !r.isApproved,
          run: (context, r) => moderate(context, r, true),
        ),
        ItemAction(
          label: 'Reject',
          icon: Icons.block,
          visible: (r) => ratingStatus(r) != 'REJECTED',
          run: (context, r) => moderate(context, r, false),
        ),
        ItemAction(
          label: 'Caretaker summary',
          icon: Icons.insights_outlined,
          run: (context, r) async {
            await showRatingSummary(context, r.caretaker);
            return false;
          },
        ),
      ],
      if (isAdmin || isCustomer)
        ItemAction(
          label: 'Delete',
          icon: Icons.delete_outline,
          danger: true,
          run: (context, r) => confirmAndRun(context,
              title: 'Delete',
              message: 'Delete this rating?',
              danger: true,
              action: () => api.delete(r.id)),
        ),
    ],
    listActions: [
      if (isCustomer)
        ListAction('Rate a service', Icons.add, createRatingForm),
    ],
  );
}
