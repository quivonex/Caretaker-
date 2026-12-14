import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../common/status_chip.dart';
import 'premium_card.dart';

class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    required this.title,
    required this.reference,
    required this.onTap,
    this.subtitle,
    this.status,
    this.pills = const <String>[],
    this.modernSplit = false,
  });

  final String title;
  final String reference;
  final VoidCallback onTap;
  final String? subtitle;
  final String? status;
  final List<String> pills;

  // Enable only for Admin Requests page.
  final bool modernSplit;

  static const _navy = Color(0xFF264852);
  static const _teal = Color(0xFF30666B);
  static const _orange = Color(0xFFB9906E);
  static const _darkText = Color(0xFF1E3439);
  static const _mutedText = Color(0xFF627175);

  static String _initials(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return '#';

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  // =====================================================
  // MODERN SPLIT CARD - ADMIN REQUESTS
  // =====================================================

  Widget _buildModernSplit(BuildContext context) {
    final titleParts = title.split(' - ');

    final serviceName = titleParts.first.trim();

    final patientName = titleParts.length > 1
        ? titleParts.skip(1).join(' - ').trim()
        : '';

    const requestReference = 'Care request';

    final radius = BorderRadius.circular(18);

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.only(bottom: 3),

      decoration: BoxDecoration(
        color: const Color(0xFFC1CED0),
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x26264852),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),

      child: Material(
        color: Colors.white,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,

        child: InkWell(
          onTap: onTap,

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [

              // =========================================
              // NAVY BLUE + TEAL HEADER
              // =========================================

              Ink(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color(0xFF1F3A41),
                      _navy,
                      _teal,
                    ],
                  ),
                ),

                child: Stack(
                  children: [

                    Positioned(
                      right: -24,
                      top: -48,
                      child: IgnorePointer(
                        child: Container(
                          width: 115,
                          height: 115,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0x18FFFFFF),
                          ),
                        ),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 11,
                      ),

                      child: Row(
                        children: [
                          const Icon(
                            Icons.assignment_outlined,
                            color: Colors.white,
                            size: 19,
                          ),

                          const SizedBox(width: 7),

                          Expanded(
                            child: Text(
                              requestReference,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),

                          if (status != null &&
                              status!.trim().isNotEmpty)
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: StatusChip(status!),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // =========================================
              // WHITE CARD BODY + ORANGE ACCENT
              // =========================================

              Ink(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    left: BorderSide(
                      color: _orange,
                      width: 4,
                    ),
                  ),
                ),

                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    12, 14, 13, 6,
                  ),

                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.stretch,

                    children: [

                      // Service name and patient name

                      Row(
                        crossAxisAlignment:
                        CrossAxisAlignment.center,

                        children: [

                          Container(
                            width: 46,
                            height: 46,
                            alignment: Alignment.center,

                            decoration: BoxDecoration(
                              gradient:
                              const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFFF3F7F7),
                                  Color(0xFFD7E2E3),
                                ],
                              ),

                              borderRadius:
                              BorderRadius.circular(12),

                              border: Border.all(
                                color:
                                const Color(0xFFC3D3D4),
                              ),
                            ),

                            child: Text(
                              _initials(serviceName),
                              style: const TextStyle(
                                color: _teal,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),

                          const SizedBox(width: 11),

                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,

                              children: [
                                Text(
                                  serviceName,
                                  style: const TextStyle(
                                    color: _darkText,
                                    fontSize: 15,
                                    height: 1.3,
                                    fontWeight:
                                    FontWeight.w800,
                                  ),
                                ),

                                if (patientName.isNotEmpty)
                                  ...[
                                    const SizedBox(height: 4),

                                    Text(
                                      patientName,
                                      style: const TextStyle(
                                        color: _mutedText,
                                        fontSize: 13,
                                        fontWeight:
                                        FontWeight.w500,
                                      ),
                                    ),
                                  ],
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 13),

                      // Dynamic customer and date information

                      for (final pill in pills) ...[
                        _buildRequestInfo(pill),
                        const SizedBox(height: 7),
                      ],

                      // Preserve additional subtitle information.
                      if (subtitle != null &&
                          subtitle!.trim().isNotEmpty &&
                          pills.isEmpty) ...[
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            color: _mutedText,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],

                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFE1E6E7),
                      ),

                      // =====================================
                      // CARD FOOTER
                      // =====================================

                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Care request',
                              style: TextStyle(
                                color: _mutedText,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),

                          TextButton(
                            onPressed: onTap,

                            style: TextButton.styleFrom(
                              foregroundColor:
                              const Color(0xFF2C5C61),

                              minimumSize: const Size(0, 44),

                              padding:
                              const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                            ),

                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'View details',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight:
                                    FontWeight.w800,
                                  ),
                                ),

                                SizedBox(width: 5),

                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 17,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // CUSTOMER EMAIL / PREFERRED DATE
  // =====================================================

  Widget _buildRequestInfo(String value) {
    final lower = value.toLowerCase();

    final isDate = lower.contains('date') ||
        lower.startsWith('preferred');

    final isCustomer = lower.startsWith('customer:') ||
        lower.startsWith('email:');

    final displayValue = isCustomer
        ? value.substring(value.indexOf(':') + 1).trim()
        : value;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDate ? 10 : 2,
        vertical: isDate ? 8 : 3,
      ),

      decoration: BoxDecoration(
        color: isDate
            ? const Color(0xFFF5F0E9)
            : Colors.transparent,

        borderRadius: BorderRadius.circular(8),

        border: isDate
            ? Border.all(
          color: const Color(0xFFE9DDCE),
        )
            : null,
      ),

      child: Row(
        children: [
          Icon(
            isDate
                ? Icons.calendar_month_outlined
                : isCustomer
                ? Icons.mail_outline_rounded
                : Icons.info_outline_rounded,

            size: 17,

            color: isDate
                ? const Color(0xFF85694C)
                : _teal,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              displayValue,

              style: TextStyle(
                color: isDate
                    ? const Color(0xFF7B6145)
                    : _mutedText,

                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // EXISTING CARD DESIGN - OTHER PAGES
  // =====================================================

  @override
  Widget build(BuildContext context) {

    if (modernSplit) {
      return _buildModernSplit(context);
    }

    final textTheme = Theme.of(context).textTheme;
    final description = subtitle;
    final state = status;

    return PremiumCard(
      onTap: onTap,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [
          if (pills.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 6,

              children: [
                for (var i = 0; i < pills.length; i++)
                  TonalPill(
                    pills[i],
                    dot: i == 0,

                    icon: i == 0
                        ? null
                        : Icons.info_outline_rounded,

                    background: i == 0
                        ? AppColors.tonal
                        : AppColors.warningBg,

                    foreground: i == 0
                        ? AppColors.primary
                        : AppColors.warning,
                  ),
              ],
            ),

            const SizedBox(height: 12),
          ],

          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,

            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),

          if (description != null &&
              description.isNotEmpty) ...[
            const SizedBox(height: 6),

            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,

              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],

          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),

          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primaryDark,

                child: Text(
                  _initials(title),

                  style: textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,

                  children: [
                    if (state != null) ...[
                      StatusChip(state),
                      const SizedBox(height: 3),
                    ],

                    if (reference.trim().isNotEmpty)
                      Text(reference, style: textTheme.bodySmall),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),

                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),

                  shape: const StadiumBorder(),
                ),

                onPressed: onTap,
                child: const Text('View details'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
