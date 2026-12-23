import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../api/upload_file.dart';
import '../../utils/upload_picker.dart';
import '../../config/app_config.dart';
import '../../models/documents/document_model.dart';
import '../../models/request/document_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/app_form_caretaker.dart' as caretaker;
import '../../widgets/common/design_variant.dart';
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

ResourceConfig<DocumentModel> documentConfig(
  BuildContext context, {
  bool showUploadAction = true,
}) {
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
        run: (context, d) async {
          final result = await showDialog<String>(
            context: context,
            barrierDismissible: false,
            builder: (_) => _DocumentEditDialog(document: d, onSubmit: api.update),
          );
          if (result == null) return false;
          if (context.mounted && result.isNotEmpty) showMessage(context, result);
          return true;
        },
      ),
      if (isAdmin) ...[
        ItemAction(
          label: 'Approve',
          icon: Icons.check_circle_outline,
          visible: (d) => d.status != 'APPROVED',
          run: (context, d) async {
            final result = await showDialog<String>(
              context: context,
              barrierDismissible: false,
              builder: (_) => _DocumentApproveDialog(
                onSubmit: (remarks) => api.approve(
                  DocumentModerateRequest.fromForm(<String, dynamic>{
                    'document_id': d.id,
                    if (remarks.isNotEmpty) 'admin_remarks': remarks,
                  }),
                ),
              ),
            );
            if (result == null) return false;
            if (context.mounted && result.isNotEmpty) showMessage(context, result);
            return true;
          },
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
      if (showUploadAction)
        ListAction('Upload', Icons.upload_file, showDocumentUpload),
    ],
    filters: [
      choiceFilter('Type', Choices.documentType, api.byType),
      if (isAdmin)
        choiceFilter('Status', Choices.documentStatus, api.byStatus),
    ],
  );
}

Future<bool> showDocumentUpload(BuildContext context, {int? forUserId}) async {
  final api = context.services.documents;
  final myId = context.currentUser?.id ?? 0;
  final fields = [
    FormFieldSpec(
      'document_type',
      'Type',
      type: FieldType.dropdown,
      required: true,
      options: choiceOptions(Choices.documentType),
    ),
    const FormFieldSpec('title', 'Title', required: true),
    const FormFieldSpec('description', 'Description', type: FieldType.multiline),
    const FormFieldSpec('document_file', 'File',
        type: FieldType.file, required: true),
  ];
  final FormSubmit submit = (values, file) => api.upload(
    DocumentUploadRequest.fromForm(
      <String, dynamic>{
        ...values,
        'user': forUserId ?? myId,
        if (forUserId != null) 'user_id': forUserId,
      },
    ),
    file!,
  );
  if (useCaretakerDesign(context)) {
    return caretaker.showAppForm(
      context,
      title: 'Upload Document',
      submitLabel: 'Upload Document',
      fields: fields,
      onSubmit: submit,
      documentUploadStyle: true,
    );
  }
  final result = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DocumentUploadDialog(
      isAdmin: context.isAdmin,
      myId: myId,
      onSubmit: api.upload,
    ),
  );
  if (result == null) return false;
  if (context.mounted && result.isNotEmpty) {
    showMessage(context, result);
  }
  return true;
}

class _DocumentUploadDialog extends StatefulWidget {
  const _DocumentUploadDialog({
    required this.isAdmin,
    required this.myId,
    required this.onSubmit,
  });

  final bool isAdmin;
  final int myId;
  final Future<String> Function(DocumentUploadRequest, UploadFile) onSubmit;

  @override
  State<_DocumentUploadDialog> createState() => _DocumentUploadDialogState();
}

class _DocumentUploadDialogState extends State<_DocumentUploadDialog> {
  static const _navy = Color(0xFF0A4F49);
  static const _blue = Color(0xFF0D726A);
  static const _gold = Color(0xFFB7AA8E);
  static const _border = Color(0xFFBACFCC);
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _user = TextEditingController();
  String? _type;
  UploadFile? _file;
  bool _saving = false;
  bool _picking = false;
  String? _fileError;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _user.dispose();
    super.dispose();
  }

  Future<void> _chooseFile() async {
    if (_saving || _picking) return;
    setState(() => _picking = true);
    try {
      final file = await pickUpload(context);
      if (!mounted || file == null) return;
      setState(() {
        _file = file;
        _fileError = null;
      });
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _upload() async {
    if (_saving || _picking) return;
    final valid = _form.currentState?.validate() ?? false;
    setState(() {
      _fileError = _file == null ? 'Please select a document.' : null;
      _error = null;
    });
    if (!valid || _file == null) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final userId = widget.isAdmin ? int.tryParse(_user.text.trim()) : null;
      final message = await widget.onSubmit(
        DocumentUploadRequest.fromForm(<String, dynamic>{
          'document_type': _type,
          'title': _title.text.trim(),
          'description': _description.text.trim(),
          'user_id': userId,
          'user': userId ?? widget.myId,
        }),
        _file!,
      );
      if (mounted) Navigator.of(context).pop(message);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error is ApiException ? error.message : 'Upload failed. Please try again.';
        });
      }
    }
  }

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: tr(hint),
    hintStyle: const TextStyle(color: Color(0xFF788B88), fontSize: 13),
    filled: true,
    fillColor: const Color(0xFFEDF6F5),
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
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
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: [
        Icon(icon, size: 18, color: _blue),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(color: _navy, fontWeight: FontWeight.w600, fontSize: 14))),
      ],
    ),
  );

  Widget _header() => ClipRRect(
    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
    child: Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _UploadHeaderPainter())),
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 15, 10, 15),
          child: Row(
            children: [
              Expanded(
                flex: 7,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('SECURE DOCUMENTS', style: TextStyle(color: _blue, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1)),
                    const SizedBox(height: 7),
                    const Text('Upload Document', style: TextStyle(color: _navy, fontSize: 21, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Container(width: 35, height: 3, color: _gold),
                    const SizedBox(height: 7),
                    const Text('Add and organize your records.', style: TextStyle(color: Color(0xFF556966), fontSize: 12)),
                  ],
                ),
              ),
              const Expanded(flex: 2, child: Icon(Icons.upload_file_rounded, color: Colors.white, size: 39)),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 44),
                onPressed: _saving || _picking ? null : () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white, size: 20),
                tooltip: tr('Close'),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _attachment() {
    final file = _file;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(Icons.attach_file, 'Attach Document *'),
        if (file == null)
          Material(
            color: const Color(0xFFEDF6F5),
            borderRadius: BorderRadius.circular(13),
            child: InkWell(
              borderRadius: BorderRadius.circular(13),
              onTap: _saving || _picking ? null : _chooseFile,
              child: CustomPaint(
                foregroundPainter: _DashedUploadBorder(),
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
                    child: Column(
                      children: [
                        const CircleAvatar(backgroundColor: Color(0xFFDEEBE9), radius: 19, child: Icon(Icons.cloud_upload_outlined, color: _blue)),
                        const SizedBox(height: 7),
                        Text(_picking ? 'Opening picker...' : 'Tap to choose file', style: const TextStyle(color: _navy, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        const Text('Maximum file size: 2.5 MB', style: TextStyle(color: Color(0xFF788B88), fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFEDF6F5), borderRadius: BorderRadius.circular(12), border: Border.all(color: _border)),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.description_outlined, color: _blue, size: 32),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(file.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _navy, fontWeight: FontWeight.w700)),
                      Text('${(file.size / 1024).toStringAsFixed(1)} KB', style: const TextStyle(color: Color(0xFF788B88), fontSize: 12)),
                      const Text('Ready to upload', style: TextStyle(color: Color(0xFF416762), fontSize: 12)),
                    ])),
                    IconButton(tooltip: tr('Remove file'), onPressed: _saving || _picking ? null : () => setState(() => _file = null), icon: const Icon(Icons.close, color: Color(0xFF844955))),
                  ],
                ),
                const Divider(),
                TextButton.icon(onPressed: _saving || _picking ? null : _chooseFile, icon: const Icon(Icons.refresh, color: _blue, size: 17), label: const Text('Change file', style: TextStyle(color: _blue))),
              ],
            ),
          ),
        if (_fileError != null) Padding(padding: const EdgeInsets.only(top: 5), child: Text(_fileError!, style: const TextStyle(color: Colors.red, fontSize: 12))),
      ],
    );
  }

  Widget _footer() => Padding(
    padding: const EdgeInsets.fromLTRB(13, 7, 13, 13),
    child: Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _saving || _picking ? null : () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(foregroundColor: _navy, backgroundColor: const Color(0xFFF1F6F5), minimumSize: const Size(0, 48), side: const BorderSide(color: _border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            child: Ink(
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF2BAE9F), Color(0xFF2B6861), _navy]),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFF2BAE9F), width: 2),
                boxShadow: const [BoxShadow(color: Color(0x440A4F49), blurRadius: 6, offset: Offset(0, 3))],
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: _saving || _picking ? null : _upload,
                child: Container(
                  margin: const EdgeInsets.all(3),
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    if (_saving) const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) else const Icon(Icons.cloud_upload_outlined, color: Colors.white, size: 19),
                    const SizedBox(width: 6),
                    Flexible(child: Text(_saving ? 'Uploading...' : 'Upload Document', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13))),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving && !_picking,
      child: Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(21), side: const BorderSide(color: _border)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _header(),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(15),
                  child: Form(
                    key: _form,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _label(Icons.folder_outlined, 'Document Type *'),
                      DropdownButtonFormField<String>(
                        value: _type,
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        decoration: _decoration('Select document type'),
                        items: [for (final type in Choices.documentType) DropdownMenuItem(value: type, child: Text(Fmt.label(type), overflow: TextOverflow.ellipsis))],
                        onChanged: _saving ? null : (value) => setState(() => _type = value),
                        validator: trValidator((value) => value == null ? 'Please select a type' : null),
                      ),
                      const SizedBox(height: 14),
                      _label(Icons.description_outlined, 'Document Title *'),
                      TextFormField(controller: _title, enabled: !_saving, decoration: _decoration('Enter document title'), validator: trValidator((value) => (value ?? '').trim().isEmpty ? 'Required' : null)),
                      const SizedBox(height: 14),
                      _label(Icons.notes, 'Description'),
                      TextFormField(controller: _description, enabled: !_saving, minLines: 2, maxLines: 3, decoration: _decoration('Enter description (optional)')),
                      if (widget.isAdmin) ...[
                        const SizedBox(height: 14),
                        _label(Icons.person_outline, 'Upload for user (optional)'),
                        TextFormField(controller: _user, enabled: !_saving, keyboardType: TextInputType.number, decoration: _decoration('Enter user ID'), validator: trValidator((value) {
                          final text = (value ?? '').trim();
                          if (text.isEmpty) return null;
                          final number = int.tryParse(text);
                          return number == null || number <= 0 ? 'Enter a valid user ID' : null;
                        })),
                      ],
                      const SizedBox(height: 14),
                      _attachment(),
                      if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13))),
                    ]),
                  ),
                ),
              ),
              const Divider(height: 1, color: _border),
              _footer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _UploadHeaderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(colors: [Colors.white, Color(0xFFBFE2DD)]).createShader(rect));
    final curve = Path()..moveTo(size.width * .75, 0)..quadraticBezierTo(size.width * .61, size.height * .52, size.width * .70, size.height);
    final panel = Path.from(curve)..lineTo(size.width, size.height)..lineTo(size.width, 0)..close();
    canvas.drawPath(panel, Paint()..shader = const LinearGradient(colors: [Color(0xFF48867E), Color(0xFF20403C)]).createShader(rect));
    canvas.drawPath(curve, Paint()..color = const Color(0xFFB7AA8E)..style = PaintingStyle.stroke..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(covariant _UploadHeaderPainter oldDelegate) => false;
}

class _DashedUploadBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(1), const Radius.circular(12)));
    final paint = Paint()..color = const Color(0xFF2BAE9F)..style = PaintingStyle.stroke..strokeWidth = 1.4;
    for (final metric in path.computeMetrics()) {
      for (double distance = 0; distance < metric.length; distance += 10) {
        final end = distance + 6 < metric.length ? distance + 6 : metric.length;
        canvas.drawPath(metric.extractPath(distance, end), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedUploadBorder oldDelegate) => false;
}

class _DocumentEditDialog extends StatefulWidget {
  const _DocumentEditDialog({
    required this.document,
    required this.onSubmit,
  });

  final DocumentModel document;
  final Future<String> Function(DocumentUpdateRequest, UploadFile?) onSubmit;

  @override
  State<_DocumentEditDialog> createState() => _DocumentEditDialogState();
}

class _DocumentEditDialogState extends State<_DocumentEditDialog> {
  static const _navy = Color(0xFF0A4F49);
  static const _blue = Color(0xFF0D726A);
  static const _gold = Color(0xFFB7AA8E);
  static const _border = Color(0xFFBACFCC);
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  String? _type;
  UploadFile? _file;
  bool _saving = false;
  bool _picking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _title.text = widget.document.title;
    _description.text = widget.document.description ?? '';
    _type = Choices.documentType.contains(widget.document.documentType)
        ? widget.document.documentType : null;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _chooseFile() async {
    if (_saving || _picking) return;
    setState(() => _picking = true);
    try {
      final file = await pickUpload(context);
      if (!mounted || file == null) return;
      setState(() {
        _file = file;
      });
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _picking) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() { _saving = true; _error = null; });
    try {
      final description = _description.text.trim();
      final message = await widget.onSubmit(
        DocumentUpdateRequest.fromForm(<String, dynamic>{
          'document_id': widget.document.id,
          'document_type': _type,
          'title': _title.text.trim(),
          if (description.isNotEmpty || (widget.document.description ?? '').isNotEmpty)
            'description': description,
        }),
        _file,
      );
      if (mounted) Navigator.of(context).pop(message);
    } catch (error) {
      if (mounted) setState(() {
        _saving = false;
        _error = error is ApiException ? error.message : 'Something went wrong. Please try again.';
      });
    }
  }

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: tr(hint),
    hintStyle: const TextStyle(color: Color(0xFF788B88), fontSize: 13),
    filled: true,
    fillColor: const Color(0xFFEDF6F5),
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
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
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: [
        Icon(icon, size: 18, color: _blue),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(color: _navy, fontWeight: FontWeight.w600, fontSize: 14))),
      ],
    ),
  );

  Widget _header() => ClipRRect(
    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
    child: Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _UploadHeaderPainter())),
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 15, 10, 15),
          child: Row(
            children: [
              Expanded(
                flex: 7,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('DOCUMENT MANAGEMENT', style: TextStyle(color: _blue, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1)),
                    const SizedBox(height: 7),
                    const Text('Edit Document', style: TextStyle(color: _navy, fontSize: 21, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Container(width: 35, height: 3, color: _gold),
                    const SizedBox(height: 7),
                    const Text('Update document information.', style: TextStyle(color: Color(0xFF556966), fontSize: 12)),
                  ],
                ),
              ),
              const Expanded(flex: 2, child: Icon(Icons.edit_note_rounded, color: Colors.white, size: 39)),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 44),
                onPressed: _saving || _picking ? null : () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white, size: 20),
                tooltip: tr('Close'),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _attachment() {
    final file = _file;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(Icons.attach_file, 'Document Attachment'),
        if (file == null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFEDF6F5), borderRadius: BorderRadius.circular(12), border: Border.all(color: _border)),
            child: Column(children: [
              const Row(children: [
                CircleAvatar(backgroundColor: Color(0xFFDEEBE9), child: Icon(Icons.description_outlined, color: _blue)),
                SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Current document', style: TextStyle(color: _navy, fontWeight: FontWeight.w700)),
                  Text('Keep existing or replace file', style: TextStyle(color: Color(0xFF788B88), fontSize: 12)),
                ])),
              ]),
              const SizedBox(height: 10),
              SizedBox(width: double.infinity, child: OutlinedButton.icon(
                onPressed: _saving || _picking ? null : _chooseFile,
                style: OutlinedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: _navy, side: const BorderSide(color: _border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9))),
                icon: const Icon(Icons.upload_file, size: 19),
                label: Text(_picking ? 'Opening picker...' : 'Replace file'),
              )),
              const Text('Maximum file size: 2.5 MB', style: TextStyle(color: Color(0xFF788B88), fontSize: 11)),
            ]),
          )
        else
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFEDF6F5), borderRadius: BorderRadius.circular(12), border: Border.all(color: _border)),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.description_outlined, color: _blue, size: 32),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(file.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _navy, fontWeight: FontWeight.w700)),
                      Text('${(file.size / 1024).toStringAsFixed(1)} KB', style: const TextStyle(color: Color(0xFF788B88), fontSize: 12)),
                      const Text('Ready to replace', style: TextStyle(color: Color(0xFF416762), fontSize: 12)),
                    ])),
                    IconButton(tooltip: tr('Remove file'), onPressed: _saving || _picking ? null : () => setState(() => _file = null), icon: const Icon(Icons.close, color: Color(0xFF844955))),
                  ],
                ),
                const Divider(),
                TextButton.icon(onPressed: _saving || _picking ? null : _chooseFile, icon: const Icon(Icons.refresh, color: _blue, size: 17), label: const Text('Change file', style: TextStyle(color: _blue))),
              ],
            ),
          ),
      ],
    );
  }

  Widget _footer() => Padding(
    padding: const EdgeInsets.fromLTRB(13, 7, 13, 13),
    child: Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _saving || _picking ? null : () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(foregroundColor: _navy, backgroundColor: const Color(0xFFF1F6F5), minimumSize: const Size(0, 48), side: const BorderSide(color: _border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            child: Ink(
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF2BAE9F), Color(0xFF2B6861), _navy]),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFF2BAE9F), width: 2),
                boxShadow: const [BoxShadow(color: Color(0x440A4F49), blurRadius: 6, offset: Offset(0, 3))],
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: _saving || _picking ? null : _save,
                child: Container(
                  margin: const EdgeInsets.all(3),
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    if (_saving) const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) else const Icon(Icons.check_circle_outline, color: Colors.white, size: 19),
                    const SizedBox(width: 6),
                    Flexible(child: Text(_saving ? 'Saving...' : 'Save Changes', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13))),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving && !_picking,
      child: Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(21), side: const BorderSide(color: _border)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _header(),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(15),
                  child: Form(
                    key: _form,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _label(Icons.description_outlined, 'Document Title *'),
                      TextFormField(controller: _title, enabled: !_saving, decoration: _decoration('Enter document title'), validator: trValidator((value) => (value ?? '').trim().isEmpty ? 'Required' : null)),
                      const SizedBox(height: 14),
                      _label(Icons.folder_outlined, 'Document Type *'),
                      DropdownButtonFormField<String>(
                        value: _type,
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        decoration: _decoration('Select document type'),
                        items: [for (final type in Choices.documentType) DropdownMenuItem(value: type, child: Text(Fmt.label(type), overflow: TextOverflow.ellipsis))],
                        onChanged: _saving ? null : (value) => setState(() => _type = value),
                        validator: trValidator((value) => value == null ? 'Please select a type' : null),
                      ),
                      const SizedBox(height: 14),
                      _label(Icons.notes, 'Description'),
                      TextFormField(controller: _description, enabled: !_saving, minLines: 2, maxLines: 3, decoration: _decoration('Enter description (optional)')),
                      const SizedBox(height: 14),
                      _attachment(),
                      if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13))),
                    ]),
                  ),
                ),
              ),
              const Divider(height: 1, color: _border),
              _footer(),
            ],
          ),
        ),
      ),
    );
  }
}


class _DocumentApproveDialog extends StatefulWidget {
  const _DocumentApproveDialog({required this.onSubmit});
  final Future<String> Function(String remarks) onSubmit;

  @override
  State<_DocumentApproveDialog> createState() => _DocumentApproveDialogState();
}

class _DocumentApproveDialogState extends State<_DocumentApproveDialog> {
  static const _navy = Color(0xFF0A4F49);
  static const _blue = Color(0xFF0D726A);
  static const _border = Color(0xFFBACFCC);
  final _remarks = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() { _saving = true; _error = null; });
    try {
      final message = await widget.onSubmit(_remarks.text.trim());
      if (mounted) Navigator.of(context).pop(message);
    } catch (error) {
      if (mounted) setState(() {
        _saving = false;
        _error = error is ApiException ? error.message : 'Something went wrong. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_saving,
      child: Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(21), side: const BorderSide(color: _border)),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Stack(children: [
                  Positioned.fill(child: CustomPaint(painter: _UploadHeaderPainter())),
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 16, 5, 16),
            child: Row(children: [
              const Expanded(flex: 7, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('DOCUMENT VERIFICATION', style: TextStyle(color: _blue, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: .6)),
                SizedBox(height: 7),
                Text('Approve Document', style: TextStyle(color: _navy, fontSize: 21, fontWeight: FontWeight.w800)),
                SizedBox(height: 7),
                SizedBox(width: 35, height: 3, child: ColoredBox(color: Color(0xFFB7AA8E))),
                SizedBox(height: 8),
                Text('Review and approve the submitted document.', style: TextStyle(color: Color(0xFF556966), fontSize: 12)),
              ])),
              const Expanded(flex: 2, child: Icon(Icons.verified_outlined, color: Colors.white, size: 36)),
              IconButton(tooltip: tr('Close'), padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32, minHeight: 44), onPressed: _saving ? null : () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white, size: 20)),
            ]),
          ),
          ]),
      Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFF1F6F5), borderRadius: BorderRadius.circular(12)), child: const Row(children: [
        Icon(Icons.verified_user_outlined, color: _blue, size: 29), SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Document Approval', style: TextStyle(color: _navy, fontWeight: FontWeight.w700)),
          SizedBox(height: 3), Text('Confirm the document verification.', style: TextStyle(color: Color(0xFF788B88), fontSize: 12)),
        ])),
      ])),
      const SizedBox(height: 16),
      const Row(children: [Icon(Icons.chat_bubble_outline, color: _blue, size: 18), SizedBox(width: 8), Text('Remarks', style: TextStyle(color: _navy, fontWeight: FontWeight.w600)), Spacer(), Text('Optional', style: TextStyle(color: Color(0xFF788B88), fontSize: 12))]),
      const SizedBox(height: 8),
      TextField(controller: _remarks, enabled: !_saving, minLines: 3, maxLines: 5, decoration: InputDecoration(
        hintText: tr('Enter approval remarks...'), filled: true, fillColor: const Color(0xFFF7FAFA),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _blue, width: 1.5)),
      )),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13))),
  const SizedBox(height: 12), const Divider(color: _border), const SizedBox(height: 8),
  Row(children: [
  Expanded(child: OutlinedButton(onPressed: _saving ? null : () => Navigator.pop(context), style: OutlinedButton.styleFrom(foregroundColor: _navy, backgroundColor: const Color(0xFFF1F6F5), minimumSize: const Size(0, 48), side: const BorderSide(color: _border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text('Cancel'))),
  const SizedBox(width: 10),
  Expanded(flex: 2, child: Material(color: Colors.transparent, child: Ink(decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF2BAE9F), _navy]), borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0xFF2BAE9F), width: 2)), child: InkWell(borderRadius: BorderRadius.circular(13), onTap: _saving ? null : _approve, child: Container(margin: const EdgeInsets.all(3), padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9), constraints: const BoxConstraints(minHeight: 40), decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white)), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
  if (_saving) const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) else const Icon(Icons.check_circle_outline, color: Colors.white, size: 19),
  const SizedBox(width: 5), Flexible(child: Text(_saving ? 'Approving...' : 'Approve Document', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13))),
  ]))))),
  )
  ]),
  ])),
  ]),
  ),
  ),
  ),
  );
}
