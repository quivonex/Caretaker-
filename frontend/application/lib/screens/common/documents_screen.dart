import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/documents/document_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/filter_pill.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/cards/premium_card.dart';
import '../../widgets/common/design_variant.dart';
import '../../widgets/common/icon_badge.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/document_resources.dart';
import '../shared/context_ext.dart';

class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});

  static const _identityTypes = {'AADHAAR', 'PAN', 'ADDRESS_PROOF'};
  static const _identity = 'Identity';
  static const _certificates = 'Certificates';

  @override
  Widget build(BuildContext context) {
    if (useCaretakerDesign(context)) {
      return _DocumentsList(
        config: documentConfig(context, showUploadAction: false),
      );
    }
    if (!context.isAdmin) {
      return ResourcePage<DocumentModel>(config: documentConfig(context));
    }
    return const _AdminDocumentsScreen();
  }
}

class _AdminDocumentsScreen extends StatefulWidget {
  const _AdminDocumentsScreen({super.key});

  @override
  State<_AdminDocumentsScreen> createState() => _AdminDocumentsScreenState();
}

class _AdminDocumentsScreenState extends State<_AdminDocumentsScreen> {
  static const _navy = Color(0xFF0A4F49);
  static const _blue = Color(0xFF2BAE9F);
  static const _gold = Color(0xFFB7AA8E);
  late final ResourceConfig<DocumentModel> _config;
  late Loader<DocumentModel> _loader;
  final _search = TextEditingController();
  List<DocumentModel>? _items;
  String? _error;
  String? _filter;
  String? _value;
  int? _total;
  int _request = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _config = documentConfig(context);
    _loader = _config.load;
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final request = ++_request;
    setState(() { _items = null; _error = null; });
    try {
      final items = await _loader();
      if (!mounted || request != _request) return;
      setState(() {
        _items = items;
        if (_filter == null) _total = items.length;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() => _error = e is ApiException ? e.message : 'Something went wrong.');
    }
  }

  List<DocumentModel> get _filtered {
    final query = _search.text.trim().toLowerCase();
    return (_items ?? <DocumentModel>[]).where((c) {
      return <String>['${c.id}', _config.titleOf(c), _config.subtitleOf?.call(c) ?? '',
        Fmt.label(c.status), for (final f in _config.fields) f.value(c) ?? '']
          .join(' ').toLowerCase().contains(query);
    }).toList();
  }

  void _clear() {
    _filter = null; _value = null; _loader = _config.load;
    _reload();
  }

  Future<void> _pick(String filter) async {
    final values = filter == 'Status' ? Choices.documentStatus : Choices.documentType;
    final selected = await showDialog<String>(
      context: context,
      builder: (dialog) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF388178), _navy])),
              child: Row(children: [
                Icon(filter == 'Status' ? Icons.fact_check_outlined : Icons.flag_outlined, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Select $filter', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700))),
                IconButton(onPressed: () => Navigator.pop(dialog), icon: const Icon(Icons.close, color: Colors.white)),
              ]),
            ),
            Flexible(child: SingleChildScrollView(padding: const EdgeInsets.all(14), child: Column(children: [
              for (final v in values)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: Material(
                  color: _filter == filter && _value == v ? const Color(0xFFDCEFEC) : const Color(0xFFEDF6F5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFBFE2DD))),
                  child: ListTile(
                    leading: Icon(_filter == filter && _value == v ? Icons.check_circle_rounded : Icons.radio_button_unchecked, color: _blue),
                    title: Text(Fmt.label(v), style: const TextStyle(color: _navy, fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.chevron_right, color: _navy),
                    onTap: () => Navigator.pop(dialog, v),
                  ),
                )),
            ]))),
          ]),
        ),
      ),
    );
    if (!mounted || selected == null) return;
    final api = context.services.documents;
    _filter = filter;
    _value = selected;
    _loader = filter == 'Status' ? () => api.byStatus(selected) : () => api.byType(selected);
    _reload();
  }

  Future<void> _open(DocumentModel item) async {
    final changedBefore = await _config.onOpen?.call(item) ?? false;
    if (!mounted) return;
    final changed = await Navigator.push<bool>(context, MaterialPageRoute<bool>(builder: (_) => ResourceDetailScreen<DocumentModel>(config: _config, item: item)));
    if (mounted && (changed == true || changedBefore)) _reload();
  }

  Widget _banner() => Container(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: _blue, width: 1.5), boxShadow: const [BoxShadow(color: Color(0x330A4F49), blurRadius: 18, offset: Offset(0, 8)), BoxShadow(color: Color(0x180D726A), blurRadius: 5, offset: Offset(0, 2))]),
    child: ClipRRect(borderRadius: BorderRadius.circular(18), child: Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _DocumentBannerPainter())),
      Padding(padding: const EdgeInsets.fromLTRB(14, 12, 10, 12), child: Row(children: [
        Expanded(flex: 6, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFB9CCC9))), child: const Text('SECURE RECORDS', style: TextStyle(color: _navy, fontSize: 10, fontWeight: FontWeight.w800))),
          const SizedBox(height: 6),
          const FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('Documents', style: TextStyle(color: _navy, fontSize: 26, fontWeight: FontWeight.w800))),
          const SizedBox(height: 4),
          Container(width: 36, height: 3, decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 5),
          const Text('Organize, verify and manage\nyour important documents.', style: TextStyle(color: Color(0xFF556966), fontSize: 12, height: 1.3)),
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Color(0x220A4F49), blurRadius: 6, offset: Offset(0, 3))]), child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.description_outlined, size: 17, color: _navy), const SizedBox(width: 5),
            const Text('Total Documents', style: TextStyle(color: _navy, fontSize: 11, fontWeight: FontWeight.w700)), const SizedBox(width: 7),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), gradient: const LinearGradient(colors: [Color(0xFFE3DBC2), _gold])), child: Text(_total?.toString() ?? '—', style: const TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.w800))),
          ]))),
        ])),
        const Expanded(flex: 4, child: SizedBox(height: 125, child: CustomPaint(painter: _DocumentArtPainter()))),
      ])),
      Positioned.fill(child: IgnorePointer(child: Container(margin: const EdgeInsets.all(2), decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white, width: 1.5))))),
    ])),
  );

  Widget _searchBar() => SearchFilterBar(
    controller: _search, hintText: 'Search documents...',
    onChanged: (_) => setState(() {}), onRefresh: _reload,
    options: [
    SearchFilterOption(label: 'All', activeLabel: 'All', selected: _filter == null, onTap: _clear),
    SearchFilterOption(label: 'Type', activeLabel: _filter == 'Type' ? Fmt.label(_value) : 'Type', selected: _filter == 'Type', onTap: () => _pick('Type')),
    SearchFilterOption(label: 'Status', activeLabel: _filter == 'Status' ? Fmt.label(_value) : 'Status', selected: _filter == 'Status', onTap: () => _pick('Status')),
    ],
  );

  Color _statusColor(String status) {
    switch (status) {
      case 'APPROVED':
        return const Color(0xFF416762);
      case 'REJECTED':
        return const Color(0xFF875057);
      default:
        return const Color(0xFF6F5F42);
    }
  }

  Widget _button(String label, IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF388178), _navy],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _blue, width: 1.5),
          boxShadow: const [
            BoxShadow(color: Color(0x330A4F49), blurRadius: 7,
                offset: Offset(0, 3)),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.all(2),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: Colors.white),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 17),
                const SizedBox(width: 6),
                Text(label, style: const TextStyle(color: Colors.white,
                    fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(label, style: TextStyle(color: color,
        fontSize: 11, fontWeight: FontWeight.w700)),
  );

  Widget _card(DocumentModel item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFBFE2DD)),
        boxShadow: const [BoxShadow(color: Color(0x180A4F49),
            blurRadius: 10, offset: Offset(0, 5))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: Color(0xFF0D726A), width: 5)),
          ),
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F1F0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFB9D0CD)),
                    ),
                    child: const Icon(Icons.description_outlined, color: _navy),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title, style: const TextStyle(color: _navy,
                          fontSize: 17, fontWeight: FontWeight.w800)),
                    ],
                  )),
                  _badge(Fmt.label(item.status), _statusColor(item.status)),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFEDF6F5),
                    borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  const Icon(Icons.person_outline, color: _blue, size: 19),
                  const SizedBox(width: 8),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Document owner', style: TextStyle(
                          color: Color(0xFF728482), fontSize: 11)),
                      Text(item.userEmail, style: const TextStyle(
                          color: _navy, fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  )),
                ]),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  _badge(Fmt.label(item.documentType), _blue),
                  _button('View details', Icons.chevron_right, () => _open(item)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _upload() async {
    final changed = await _config.listActions.first.run(context);
    if (mounted && changed) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Stack(children: [Positioned.fill(child: RefreshIndicator(onRefresh: _reload, child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      children: [
        _banner(), const SizedBox(height: 16),
        _searchBar(), const SizedBox(height: 15),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFEBF2F1), borderRadius: BorderRadius.circular(12), border: Border.all(color: _blue)), child: Row(children: [const Icon(Icons.description_outlined, color: _navy), const SizedBox(width: 8), const Expanded(child: Text('Document Records', style: TextStyle(color: _navy, fontWeight: FontWeight.w700))), if (_items != null) Text('${items.length} ${items.length == 1 ? 'record' : 'records'}', style: const TextStyle(color: _navy, fontSize: 12))])),
        const SizedBox(height: 12),
        if (_error != null) StateCard(icon: Icons.wifi_off_rounded, title: 'Documents could not load', message: _error, onAction: _reload, isError: true)
        else if (_items == null) const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: LoadingView())
        else if (items.isEmpty) StateCard(icon: Icons.description_outlined, title: _search.text.trim().isEmpty ? 'No documents.' : 'No matching documents.')
          else ...items.map(_card),
      ],
    ))), Positioned(right: 16, bottom: 12, child: _button('Upload', Icons.upload_file, _upload)),]);
  }
}

class _DocumentBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(colors: [Colors.white, Color(0xFFBFE2DD)]).createShader(rect));
    final w = size.width, h = size.height;
    final edge = Path()..moveTo(w * .69, 0)..quadraticBezierTo(w * .54, h * .55, w * .60, h);
    final right = Path.from(edge)..lineTo(w, h)..lineTo(w, 0)..close();
    canvas.drawPath(right, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF468078), Color(0xFF1A3431)]).createShader(rect));
    canvas.drawPath(edge, Paint()..color = const Color(0xFFB7AA8E)..style = PaintingStyle.stroke..strokeWidth = 4);
    final wave = Path()..moveTo(w * .49, h)..quadraticBezierTo(w * .77, h * .72, w, h * .84)..lineTo(w, h)..close();
    canvas.drawPath(wave, Paint()..color = const Color(0xFF528982));
    final shine = Path()..moveTo(w * .72, 0)..lineTo(w * .87, 0)
      ..lineTo(w * .64, h)..lineTo(w * .51, h)..close();
    canvas.save();
    canvas.clipPath(right);
    canvas.drawPath(shine, Paint()..color = const Color(0x22FFFFFF));
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _DocumentBannerPainter oldDelegate) => false;
}

class _DocumentArtPainter extends CustomPainter {
  const _DocumentArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final scale = size.width / 110 < size.height / 125
        ? size.width / 110 : size.height / 125;
    canvas.translate((size.width - 110 * scale) / 2,
        (size.height - 125 * scale) / 2);
    canvas.scale(scale);
    final folder = Path()
      ..moveTo(8, 95)..lineTo(8, 43)..quadraticBezierTo(8, 35, 16, 35)
      ..lineTo(36, 35)..lineTo(47, 46)..lineTo(92, 46)
      ..quadraticBezierTo(100, 46, 100, 54)..lineTo(100, 95)..close();
    canvas.drawPath(folder.shift(const Offset(3, 5)), Paint()..color = const Color(0x55152B28));
    canvas.drawPath(folder, Paint()..color = const Color(0xFFB0CCC8));
    final paper = RRect.fromRectAndRadius(const Rect.fromLTWH(30, 15, 53, 78), const Radius.circular(6));
    canvas.drawRRect(paper, Paint()..color = Colors.white);
    for (final y in [33.0, 45.0, 57.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(40, y, 33, 5), const Radius.circular(2)), Paint()..color = const Color(0xFF95B7B2));
    }
    final front = Path()..moveTo(5, 65)..lineTo(104, 65)..lineTo(94, 106)..lineTo(15, 106)..close();
    canvas.drawPath(front, Paint()..shader = const LinearGradient(colors: [Color(0xFFBFE2DD), Color(0xFF739E98)]).createShader(const Rect.fromLTWH(5, 65, 99, 41)));
    canvas.drawCircle(const Offset(91, 35), 17, Paint()..color = const Color(0xFF0A4F49));
    canvas.drawCircle(const Offset(91, 35), 17, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
    final shield = Path()..moveTo(91, 24)..lineTo(100, 28)..lineTo(100, 36)..quadraticBezierTo(99, 43, 91, 47)..quadraticBezierTo(83, 43, 82, 36)..lineTo(82, 28)..close();
    canvas.drawPath(shield, Paint()..color = const Color(0xFFB7AA8E));
    canvas.drawPath(Path()..moveTo(86, 35)..lineTo(90, 39)..lineTo(96, 31), Paint()..color = const Color(0xFF0A4F49)..style = PaintingStyle.stroke..strokeWidth = 2..strokeCap = StrokeCap.round);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DocumentArtPainter oldDelegate) => false;
}

class _DocumentsList extends StatefulWidget {
  const _DocumentsList({required this.config});

  final ResourceConfig<DocumentModel> config;

  @override
  State<_DocumentsList> createState() => _DocumentsListState();
}

class _DocumentsListState extends State<_DocumentsList> {
  Future<void> Function()? _refresh;
  bool _openingUpload = false;

  Future<void> _upload() async {
    if (_openingUpload) return;
    _openingUpload = true;
    try {
      final uploaded = await showDocumentUpload(context);
      if (uploaded && mounted) await _refresh?.call();
    } finally {
      _openingUpload = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResourcePage<DocumentModel>(
      config: widget.config,
      inlineFilters: {
        DocumentsScreen._identity: (items) => items
            .where((item) => DocumentsScreen._identityTypes.contains(item.documentType))
            .toList(),
        DocumentsScreen._certificates: (items) =>
            items.where((item) => item.documentType == 'CERTIFICATE').toList(),
        for (final type in Choices.documentType)
          if (type != 'CERTIFICATE')
            Fmt.label(type): (items) =>
                items.where((item) => item.documentType == type).toList(),
      },
      inlineFiltersBuilder: (_, labels, selected, onSelected) =>
          CaretakerFilterMenu(
            label: 'Document type',
            options: labels,
            selected: selected,
            onSelected: onSelected,
            displayLabels: const {'All': 'All documents', 'Pan': 'PAN'},
            optionIcons: const {
              'All': Icons.description_outlined,
              DocumentsScreen._identity: Icons.badge_outlined,
              DocumentsScreen._certificates: Icons.workspace_premium_outlined,
              'Aadhaar': Icons.fingerprint,
              'Pan': Icons.credit_card_outlined,
              'Address proof': Icons.home_outlined,
              'Medical report': Icons.medical_services_outlined,
              'Police verification': Icons.verified_user_outlined,
              'Other': Icons.folder_outlined,
            },
          ),
      headerBuilder: (context, search, onSearch, refresh, _, visible, filters) {
        _refresh = refresh;
        final theme = Theme.of(context).textTheme;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DocumentsBanner(onUpload: _upload),
            const SizedBox(height: 9),
            CaretakerSearchToolbar(
              filter: filters,
              controller: search,
              searchHint: 'Search documents...',
              onSearchChanged: onSearch,
              refreshLabel: 'Refresh documents',
              onRefresh: refresh,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.description_outlined, color: AppColors.primary, size: 19),
                const SizedBox(width: 6),
                Expanded(child: Text('Documents', style: theme.titleMedium)),
                if (visible != null)
                  TonalPill('$visible ${visible == 1 ? 'record' : 'records'}'),
              ],
            ),
            const SizedBox(height: 10),
          ],
        );
      },
      recordBuilder: (_, document, onOpen) =>
          _DocumentStatusCard(document: document, onOpen: onOpen),
      emptyBuilder: (context, query, filter, total) {
        final theme = Theme.of(context).textTheme;
        final hasNoDocuments = total == 0 && query.isEmpty && filter == null;
        return PremiumCard(
          radius: 18,
          child: Column(
            children: [
              const CircleAvatar(
                radius: 29,
                backgroundColor: AppColors.tonal,
                child: Icon(Icons.upload_file_rounded, size: 30, color: AppColors.primary),
              ),
              const SizedBox(height: 12),
              Text(
                hasNoDocuments ? 'No documents uploaded yet.' : 'No matching documents.',
                textAlign: TextAlign.center,
                style: theme.titleMedium,
              ),
              if (hasNoDocuments) ...[
                const SizedBox(height: 6),
                Text(
                  'Upload your first document to keep your records in one place.',
                  textAlign: TextAlign.center,
                  style: theme.bodyMedium?.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: 'Upload Document',
                  leadingIcon: Icons.upload_rounded,
                  showArrow: false,
                  onPressed: _upload,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DocumentsBanner extends StatelessWidget {
  const _DocumentsBanner({required this.onUpload});

  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(18));
    final theme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: AppColors.heroShadow,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [Color(0xFF53406D), Color(0xFF7D67A3), Color(0xFF9E8ABD)],
                  ),
                ),
              ),
            ),
            const PositionedDirectional(
              end: -34,
              bottom: -94,
              child: DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0x25FFFFFF)),
                child: SizedBox.square(dimension: 170),
              ),
            ),
            const PositionedDirectional(
              end: 49,
              top: -100,
              child: DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0x18FFFFFF)),
                child: SizedBox.square(dimension: 155),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              foregroundDecoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: const Color(0x52FFFFFF)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0x24FFFFFF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0x38FFFFFF)),
                    ),
                    child: const Icon(Icons.folder_copy_rounded, color: Color(0xFFD4C69E), size: 27),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Documents',
                          style: theme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'View, upload and manage your documents.',
                          style: theme.bodySmall?.copyWith(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 7),
                  FilledButton.icon(
                    onPressed: onUpload,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryDark,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.upload_rounded, size: 17),
                    label: const Text('Upload'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocumentStatusCard extends StatelessWidget {
  const _DocumentStatusCard({required this.document, required this.onOpen});

  final DocumentModel document;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final status = document.status.trim().toUpperCase();
    final statusColor = AppColors.status(status);
    final uploadedAt = DateTime.tryParse(document.createdAt)?.toLocal();
    final date = Fmt.text(
      Fmt.date(uploadedAt?.toIso8601String() ?? document.createdAt),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: AppColors.tonalBorder),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: Colors.white,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Ink(
            decoration: BoxDecoration(
              border: BorderDirectional(start: BorderSide(color: statusColor, width: 4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(13, 10, 11, 10),
                  child: Row(
                    children: [
                      const IconBadge(
                        Icons.description_outlined,
                        color: AppColors.primary,
                        size: 39,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              document.title,
                              style: theme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              Fmt.label(document.documentType),
                              style: theme.bodySmall?.copyWith(color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.primaryDark),
                    ],
                  ),
                ),
                Ink(
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.09),
                    border: Border(top: BorderSide(color: statusColor.withValues(alpha: 0.13))),
                  ),
                  padding: const EdgeInsets.fromLTRB(13, 6, 11, 6),
                  child: Row(
                    children: [
                      Flexible(child: StatusChip(status)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          date,
                          textAlign: TextAlign.end,
                          style: theme.labelMedium?.copyWith(color: AppColors.text),
                        ),
                      ),
                    ],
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
