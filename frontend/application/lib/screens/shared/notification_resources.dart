import 'package:flutter/material.dart';

import '../../models/notifications/notification_model.dart';
import '../../models/request/notification_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../api/api_exception.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import 'context_ext.dart';
import 'rating_resources.dart';

/// Administrators send a notification to one user.
Future<bool> sendNotificationForm(BuildContext context, {int? recipientId}) async {
  final api = context.services.notifications;
  final result = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SendNotificationDialog(
      recipientId: recipientId,
      onSubmit: api.sendTo,
    ),
  );
  if (result == null) return false;
  if (context.mounted && result.isNotEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(result)),
    );
  }
  return true;
}

ResourceConfig<NotificationModel> notificationConfig(BuildContext context) {
  final api = context.services.notifications;
  final isAdmin = context.isAdmin;
  final isCustomer = context.isCustomer;
  return ResourceConfig<NotificationModel>(
    title: 'Notifications',
    icon: Icons.notifications_outlined,
    load: api.mine,
    emptyMessage: 'You have no notifications.',
    titleOf: (n) => n.title,
    subtitleOf: (n) => n.message,
    statusOf: (n) => n.isRead ? 'READ' : 'UNREAD',
    onOpen: (n) async {
      if (n.isRead) return false;
      await api.markRead(n.id);
      return true;
    },
    inbox: Inbox<NotificationModel>(
      isRead: (n) => n.isRead,
      typeLabel: (n) => Fmt.label(n.notificationType),
      dateLabel: (n) => Fmt.dateTime(n.createdAt) ?? '-',
      unread: api.unread,
      byType: (type) => () => api.byType(type),
      types: {
        for (final type in Choices.notificationType) type: Fmt.label(type),
      },
      markRead: (context, n) =>
          runAction(context, () async {
            await api.markRead(n.id);
            return 'Marked as read.';
          }),
      markAllRead: (context) => runAction(context, api.markAllRead),
    ),
    fields: [
      InfoField('Message', (n) => n.message, column: true),
      InfoField('Type', (n) => Fmt.label(n.notificationType), column: true),
      InfoField('From', (n) => n.sentByEmail),
      InfoField('Received', (n) => Fmt.dateTime(n.createdAt), column: true),
    ],
    actions: [
      if (isCustomer)
        ItemAction(
          label: 'Rate this service',
          icon: Icons.star_outline,
          visible: (n) =>
          n.notificationType == 'RATING' && n.referenceId != null,
          run: (context, n) =>
              createRatingForm(context, assignmentId: n.referenceId),
        ),
      ItemAction(
        label: 'Delete',
        icon: Icons.delete_outline,
        danger: true,
        run: (context, n) => confirmAndRun(context,
            title: 'Delete',
            message: 'Delete this notification?',
            danger: true,
            action: () => api.delete(n.id)),
      ),
    ],
    listActions: [
      if (isAdmin)
        ListAction('Send', Icons.send_outlined, sendNotificationForm),
      ListAction(
        'Delete all',
        Icons.delete_sweep_outlined,
            (context) => confirmAndRun(context,
            title: 'Delete all',
            message: 'Delete all of your notifications?',
            danger: true,
            action: api.deleteAll),
      ),
    ],
  );
}

class _SendNotificationDialog extends StatefulWidget {
  const _SendNotificationDialog({
    required this.recipientId,
    required this.onSubmit,
  });

  final int? recipientId;
  final Future<String> Function(NotificationSendRequest) onSubmit;

  @override
  State<_SendNotificationDialog> createState() => _SendNotificationDialogState();
}

class _SendNotificationDialogState extends State<_SendNotificationDialog> {
  static const _navy = Color(0xFF0A4F49);
  static const _blue = Color(0xFF0D726A);
  static const _gold = Color(0xFFB7AA8E);
  static const _border = Color(0xFFBDD0CD);
  final _form = GlobalKey<FormState>();
  late final TextEditingController _recipient;
  final _title = TextEditingController();
  final _message = TextEditingController();
  final _reference = TextEditingController();
  String? _type = 'GENERAL';
  bool _saving = false;
  String? _error;
  Map<String, String> _errors = const {};

  @override
  void initState() {
    super.initState();
    _recipient = TextEditingController(text: widget.recipientId?.toString() ?? '');
  }

  @override
  void dispose() {
    _recipient.dispose();
    _title.dispose();
    _message.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
      _errors = const {};
    });
    try {
      final result = await widget.onSubmit(
        NotificationSendRequest.fromForm(<String, dynamic>{
          'recipient_id': int.parse(_recipient.text.trim()),
          'title': _title.text.trim(),
          'message': _message.text.trim(),
          'notification_type': _type == '' ? null : _type,
          'reference_id': int.tryParse(_reference.text.trim()),
        }),
      );
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
        _errors = error.fieldErrors;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Unable to send notification. Please try again.';
      });
    }
  }

  InputDecoration _decoration(String hint, String key) => InputDecoration(
    hintText: hint,
    errorText: _errors[key],
    errorMaxLines: 3,
    hintStyle: const TextStyle(color: Color(0xFF869795), fontSize: 13),
    filled: true,
    fillColor: const Color(0xFFF6F9F9),
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _blue, width: 1.5),
    ),
  );

  Widget _label(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Icon(icon, color: _blue, size: 18),
        const SizedBox(width: 7),
        Expanded(child: Text(text, style: const TextStyle(
          color: _navy, fontWeight: FontWeight.w700, fontSize: 13,
        ))),
      ],
    ),
  );

  Widget _field({
    required IconData icon,
    required String label,
    required String hint,
    required String keyName,
    required TextEditingController controller,
    bool requiredField = false,
    bool numeric = false,
    bool multiline = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _label(icon, label),
      TextFormField(
        controller: controller,
        enabled: !_saving,
        keyboardType: numeric ? TextInputType.number : multiline
            ? TextInputType.multiline : TextInputType.text,
        minLines: multiline ? 3 : 1,
        maxLines: multiline ? 5 : 1,
        style: const TextStyle(color: _navy, fontSize: 14),
        decoration: _decoration(hint, keyName),
        onChanged: (_) => setState(() => _errors = Map.of(_errors)..remove(keyName)),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (requiredField && text.isEmpty) return 'Required';
          if (numeric && text.isNotEmpty && int.tryParse(text) == null) {
            return 'Enter a valid integer';
          }
          return null;
        },
      ),
    ],
  );

  Widget _header() => ClipRRect(
    borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
    child: CustomPaint(
      painter: _SendHeaderPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 14, 10, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('CARE CONNECT', style: TextStyle(
                    color: _blue, fontSize: 10, fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  )),
                  const SizedBox(height: 6),
                  const Text('Send Notification', style: TextStyle(
                    color: _navy, fontSize: 21, fontWeight: FontWeight.w800,
                  )),
                  const SizedBox(height: 5),
                  Container(width: 36, height: 3, color: _gold),
                  const SizedBox(height: 6),
                  const Text('Deliver important updates.', style: TextStyle(
                    color: Color(0xFF657775), fontSize: 11,
                  )),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Icon(Icons.send_rounded, color: Colors.white, size: 36),
            IconButton(
              tooltip: 'Close',
              visualDensity: VisualDensity.compact,
              onPressed: _saving ? null : () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close, color: Colors.white, size: 19),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _typeField() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _label(Icons.local_offer_outlined, 'Type'),
      DropdownButtonFormField<String>(
        value: _type,
        isExpanded: true,
        dropdownColor: Colors.white,
        style: const TextStyle(color: _navy, fontSize: 13),
        decoration: _decoration('Select type', 'notification_type'),
        items: [
          const DropdownMenuItem<String>(value: '', child: Text('None')),
          for (final type in Choices.notificationType)
            DropdownMenuItem<String>(value: type, child: Text(
              Fmt.label(type), overflow: TextOverflow.ellipsis,
            )),
        ],
        onChanged: _saving ? null : (value) => setState(() {
          _type = value;
          _errors = Map.of(_errors)..remove('notification_type');
        }),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: _border)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _header(),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _field(icon: Icons.person_outline, label: 'Recipient user ID *',
                            hint: 'Enter recipient user ID', keyName: 'recipient_id',
                            controller: _recipient, numeric: true, requiredField: true),
                        const SizedBox(height: 12),
                        _field(icon: Icons.description_outlined, label: 'Notification Title *',
                            hint: 'Enter notification title', keyName: 'title',
                            controller: _title, requiredField: true),
                        const SizedBox(height: 12),
                        _field(icon: Icons.chat_bubble_outline, label: 'Message *',
                            hint: 'Write your message here...', keyName: 'message',
                            controller: _message, multiline: true, requiredField: true),
                        Align(alignment: Alignment.centerRight, child: Text(
                          '${_message.text.characters.length} characters',
                          style: const TextStyle(color: Color(0xFF869795), fontSize: 11),
                        )),
                        const SizedBox(height: 12),
                        LayoutBuilder(builder: (context, constraints) {
                          final reference = _field(icon: Icons.tag, label: 'Reference ID',
                              hint: 'Optional', keyName: 'reference_id',
                              controller: _reference, numeric: true);
                          if (constraints.maxWidth < 260) {
                            return Column(children: [_typeField(), const SizedBox(height: 10), reference]);
                          }
                          return Row(crossAxisAlignment: CrossAxisAlignment.start,
                              children: [Expanded(child: _typeField()),
                                const SizedBox(width: 10), Expanded(child: reference)]);
                        }),
                        if (_error != null) ...[
                          const SizedBox(height: 10),
                          Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                        ],
                        const SizedBox(height: 12),
                        const Divider(color: _border),
                        const SizedBox(height: 6),
                        Row(children: [
                          Expanded(child: OutlinedButton(
                            onPressed: _saving ? null : () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(foregroundColor: _navy,
                                backgroundColor: const Color(0xFFF1F6F5),
                                side: const BorderSide(color: _border),
                                minimumSize: const Size(0, 44),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                            child: const Text('Cancel'),
                          )),
                          const SizedBox(width: 10),
                          Expanded(flex: 2, child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [_blue, _navy]),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: const Color(0xFF2BAE9F), width: 2),
                              boxShadow: const [BoxShadow(color: Color(0x330A4F49),
                                  blurRadius: 6, offset: Offset(0, 3))],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(9),
                                onTap: _saving ? null : _send,
                                child: Container(
                                  constraints: const BoxConstraints(minHeight: 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(9),
                                    border: Border.all(color: Colors.white),
                                  ),
                                  alignment: Alignment.center,
                                  child: _saving
                                      ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                      : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.send_outlined,
                                        size: 17,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'Send Notification',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          )),
                        ]),
                      ],
                    ),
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

class _SendHeaderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(
      colors: [Colors.white, Color(0xFFCCDEDC)],
    ).createShader(rect));
    final curve = Path()
      ..moveTo(size.width * .78, 0)
      ..quadraticBezierTo(size.width * .62, size.height * .5, size.width * .71, size.height);
    final panel = Path.from(curve)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(panel, Paint()..shader = const LinearGradient(
      colors: [Color(0xFF0B9586), Color(0xFF0A4F49)],
      begin: Alignment.topLeft, end: Alignment.bottomRight,
    ).createShader(rect));
    canvas.drawPath(curve, Paint()..color = const Color(0xFFB7AA8E)
      ..strokeWidth = 3..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(covariant _SendHeaderPainter oldDelegate) => false;
}
