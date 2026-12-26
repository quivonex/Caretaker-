import 'package:flutter/material.dart' hide Text;

import '../../../l10n/tr_text.dart';
import '../../../api/api_exception.dart';
import '../../../api/upload_file.dart';
import '../../../config/app_config.dart';
import '../../../models/centers/care_center_model.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/helpers.dart';
import '../../../utils/input_formatters.dart';
import '../../../utils/upload_picker.dart';
import '../../../utils/validators.dart';
import '../../../widgets/common/async_view.dart';
import '../../../widgets/simple/simple_design.dart'
    show SimpleCard, SimpleSectionTitle;
import '../../shared/context_ext.dart';
import '../../shared/payout_pay.dart';

/// Caretaker admin: "Do you run a caretaker center?" If yes: its
/// facilities, rates and the UPI QR customers pay to. Customers see this.
class CareCenterScreen extends StatelessWidget {
  const CareCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AsyncView<CareCenterModel>(
      load: context.services.centers.mine,
      builder: (context, center, reload) =>
          _CenterForm(center: center, onSaved: reload),
    );
  }
}

class _CenterForm extends StatefulWidget {
  const _CenterForm({required this.center, required this.onSaved});

  final CareCenterModel center;
  final Future<void> Function() onSaved;

  @override
  State<_CenterForm> createState() => _CenterFormState();
}

class _CenterFormState extends State<_CenterForm> {
  final _formKey = GlobalKey<FormState>();
  late bool _hasCenter = widget.center.hasCenter;
  late final _name = TextEditingController(text: widget.center.name);
  late final _address = TextEditingController(text: widget.center.address);
  late final _phone = TextEditingController(text: widget.center.phone);
  late final _daily = TextEditingController(text: widget.center.dailyRate);
  late final _monthly = TextEditingController(text: widget.center.monthlyRate);
  late final _about = TextEditingController(text: widget.center.description);
  late final _upi = TextEditingController(text: widget.center.upiId);
  late final _other = TextEditingController(
      text: widget.center.facilities
          .where((f) => !centerFacilityChoices.contains(f))
          .join('\n'));
  late final Set<String> _facilities = {
    ...widget.center.facilities.where(centerFacilityChoices.contains)
  };
  UploadFile? _qr;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _address, _phone, _daily, _monthly, _about, _upi, _other]) {
      c.dispose();
    }
    super.dispose();
  }

  List<dynamic> get _allFacilities {
    final stringItems = [
      ..._facilities,
      ..._other.text
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty),
    ];

    final result = <dynamic>[];
    for (final s in stringItems) {
      dynamic matchedRaw;
      for (final raw in widget.center.rawFacilities) {
        final formatted = CareCenterModel.formatFacilityItem(raw);
        if (formatted == s) {
          matchedRaw = raw;
          break;
        }
        if (raw is Map) {
          final name = raw['name']?.toString().trim() ?? '';
          if (name.isNotEmpty && (s == name || s.startsWith('$name - '))) {
            matchedRaw = raw;
            break;
          }
        }
      }
      result.add(matchedRaw ?? s);
    }
    return result;
  }

  Future<void> _pickQr() async {
    final f = await pickUpload(context, imageOnly: true);
    if (f != null && mounted) setState(() => _qr = f);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final msg = await context.services.centers.save({
        'has_center': _hasCenter,
        'name': _name.text.trim(),
        'address': _address.text.trim(),
        'phone': _phone.text.trim(),
        'facilities': _hasCenter ? _allFacilities : <String>[],
        if (_daily.text.trim().isNotEmpty) 'daily_rate': _daily.text.trim(),
        if (_monthly.text.trim().isNotEmpty)
          'monthly_rate': _monthly.text.trim(),
        'description': _about.text.trim(),
        'upi_id': _upi.text.trim(),
      }, _qr);
      messenger.showSnackBar(SnackBar(content: Text(msg)));
      await widget.onSaved();
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    String? required(String? v) =>
        _hasCenter && (v ?? '').trim().isEmpty ? 'Required' : null;
    String? money(String? v) => (v ?? '').trim().isEmpty
        ? null
        : Validators.decimal(v!.trim());
    final existingQr = widget.center.upiQr;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SimpleCard(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _hasCenter,
              onChanged: (v) => setState(() => _hasCenter = v),
              title: const Text('I run a caretaker center'),
              subtitle: const Text(
                  'Patients can stay at your center instead of at home.'),
            ),
          ),
          if (_hasCenter) ...[
            const SimpleSectionTitle('Center details'),
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: tr('Center name *')),
              validator: trValidator(required),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              maxLines: 2,
              decoration: InputDecoration(labelText: tr('Center address *')),
              validator: trValidator(required),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: tr('Center phone')),
              validator: trValidator((v) => (v ?? '').trim().isEmpty
                  ? null
                  : Validators.phone(v!.trim())),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _about,
              maxLines: 3,
              decoration:
                  InputDecoration(labelText: tr('About the center')),
            ),
            const SimpleSectionTitle('Facilities you provide'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final f in centerFacilityChoices)
                  FilterChip(
                    label: Text(f),
                    selected: _facilities.contains(f),
                    onSelected: (on) => setState(() =>
                        on ? _facilities.add(f) : _facilities.remove(f)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _other,
              minLines: 2,
              maxLines: 5,
              decoration: InputDecoration(
                  labelText: tr('Other facilities'),
                  helperText: tr('One per line')),
            ),
            const SimpleSectionTitle('Rates (customers see these)'),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _daily,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                      labelText: tr('Per day (₹)'), prefixText: '₹ '),
                  validator: trValidator((v) => (v ?? '').trim().isEmpty &&
                          _monthly.text.trim().isEmpty
                      ? 'Give a daily or monthly rate'
                      : money(v)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _monthly,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                      labelText: tr('Per month (₹)'), prefixText: '₹ '),
                  validator: trValidator(money),
                ),
              ),
            ]),
          ],
          const SimpleSectionTitle('Where customers pay you'),
          Text(
              'Customers pay for home care and center stay straight to this '
              'UPI. 2% (set by the super admin) is your commission to the '
              'platform, paid from Payments > Commission.',
              style: t.bodySmall),
          const SizedBox(height: 10),
          TextFormField(
            controller: _upi,
            inputFormatters: [UpiFormatter()],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
                labelText: tr('UPI ID *'), helperText: tr('e.g. 9876543210@ybl')),
            validator: trValidator((v) => (v ?? '').trim().isEmpty
                ? 'UPI ID is required'
                : Validators.upi(v!.trim())),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickQr,
            icon: const Icon(Icons.qr_code_scanner_rounded),
            label: Text(_qr != null
                ? 'QR selected: ${_qr!.name}'
                : (existingQr ?? '').isEmpty
                    ? 'Upload UPI QR (optional)'
                    : 'Replace UPI QR image'),
          ),
          const SizedBox(height: 4),
          Text(
              'Without an image, a QR is made from your UPI ID automatically.',
              style: t.bodySmall),
          const SizedBox(height: 12),
          if ((existingQr ?? '').isNotEmpty && _qr == null)
            SimpleCard(
              child: Image.network(AppConfig.mediaUrl(existingQr!),
                  height: 200,
                  errorBuilder: (_, __, ___) =>
                      const Text('QR image could not load.')),
            )
          else if (_upi.text.trim().isNotEmpty &&
              Validators.upi(_upi.text.trim()) == null)
            UpiQrCard(
              title: 'Customers will scan this',
              link: upiPayLink(_upi.text.trim(),
                  _name.text.trim().isEmpty ? 'Caretaker admin' : _name.text.trim()),
              upiId: _upi.text.trim(),
              size: 170,
            ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(_busy ? 'Saving…' : 'Save'),
          ),
          if (_hasCenter && _allFacilities.isNotEmpty) ...[
            const SimpleSectionTitle('Preview for customers'),
            CenterCard(
              center: CareCenterModel(
                hasCenter: true,
                name: _name.text,
                address: _address.text,
                phone: _phone.text,
                facilities: [
                  for (final x in _allFacilities)
                    CareCenterModel.formatFacilityItem(x)
                ],
                rawFacilities: _allFacilities,
                dailyRate: _daily.text.trim().isEmpty ? null : _daily.text.trim(),
                monthlyRate:
                    _monthly.text.trim().isEmpty ? null : _monthly.text.trim(),
                description: _about.text,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A center as customers see it: facilities and rates.
class CenterCard extends StatelessWidget {
  const CenterCard({super.key, required this.center, this.onRequest});

  final CareCenterModel center;
  final VoidCallback? onRequest;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = center;
    return SimpleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const Icon(Icons.home_work_rounded, color: AppColors.primaryDark),
            const SizedBox(width: 8),
            Expanded(
              child: Text(c.name.isEmpty ? c.adminName : c.name,
                  style: t.titleMedium),
            ),
          ]),
          if (c.adminName.isNotEmpty && c.name.isNotEmpty)
            Text(trArgs('By {0}', [c.adminName]), style: t.bodySmall),
          if (c.address.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(c.address, style: t.bodySmall),
            ),
          if (c.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(c.description, style: t.bodyMedium),
            ),
          const SizedBox(height: 10),
          Row(children: [
            if (c.dailyRate != null)
              _Rate('Per day', Fmt.money(c.dailyRate) ?? ''),
            if (c.dailyRate != null && c.monthlyRate != null)
              const SizedBox(width: 8),
            if (c.monthlyRate != null)
              _Rate('Per month', Fmt.money(c.monthlyRate) ?? ''),
          ]),
          if (c.facilities.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Facilities', style: t.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final f in c.facilities)
                  Chip(
                    avatar: const Icon(Icons.check_rounded, size: 16),
                    label: Text(f),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
          if (onRequest != null) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRequest,
              icon: const Icon(Icons.add_task_rounded),
              label: const Text('Request care at this center'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Rate extends StatelessWidget {
  const _Rate(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.tonal,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: t.bodySmall),
            Text(value,
                style: t.titleMedium?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
