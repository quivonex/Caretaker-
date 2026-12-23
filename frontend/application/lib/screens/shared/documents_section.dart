import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/documents/document_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../widgets/tables/resource_detail.dart';
import 'context_ext.dart';
import 'document_resources.dart';

/// Documents inside a profile. [userId] null = my own documents (with an
/// upload button); otherwise an admin sees that user's documents and can
/// approve / reject them.
class DocumentsSection extends StatefulWidget {
  const DocumentsSection({super.key, this.userId});

  final int? userId;

  @override
  State<DocumentsSection> createState() => _DocumentsSectionState();
}

class _DocumentsSectionState extends State<DocumentsSection> {
  int _version = 0;

  void _reload() => setState(() => _version++);

  Future<void> _open(DocumentModel d) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<DocumentModel>(
          config: documentConfig(context, showUploadAction: false),
          item: d,
        ),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final api = context.services.documents;
    final t = Theme.of(context).textTheme;
    final own = widget.userId == null;
    return SimpleCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: AsyncView<List<DocumentModel>>(
        key: ValueKey(_version),
        load: own ? api.mine : () => api.forUser(widget.userId!),
        builder: (context, docs, reload) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.folder_open_outlined,
                    color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(child: Text('Documents', style: t.titleSmall)),
                Text('${docs.length}', style: t.bodySmall),
              ],
            ),
            const SizedBox(height: 6),
            if (docs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                    own
                        ? 'No documents yet. Upload Aadhaar, PAN, certificates ...'
                        : 'No documents uploaded yet.',
                    style: t.bodySmall),
              ),
            for (final d in docs)
              InkWell(
                onTap: () => _open(d),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.tonal,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.description_outlined,
                            size: 20, color: AppColors.primary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600)),
                            Text(
                                '${Fmt.label(d.documentType)} - ${Fmt.date(d.createdAt) ?? ''}',
                                style: t.bodySmall),
                          ],
                        ),
                      ),
                      StatusChip(d.status),
                    ],
                  ),
                ),
              ),
            ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  if (await showDocumentUpload(context,
                      forUserId: widget.userId)) {
                    _reload();
                  }
                },
                icon: const Icon(Icons.upload_file_rounded),
                label: const Text('Upload document'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
