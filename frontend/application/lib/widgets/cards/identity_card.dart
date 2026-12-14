import 'package:flutter/material.dart';

import '../common/design_variant.dart';
import 'identity_card_admin.dart' as admin;
import 'identity_card_caretaker.dart' as caretaker;

/// Profile identity card; see [useCaretakerDesign] for which design is shown.
class IdentityCard extends StatelessWidget {
  const IdentityCard({
    super.key,
    required this.avatar,
    required this.title,
    this.subtitle,
    this.badge,
    this.verified = false,
    this.subtitleIcon,
  });

  final Widget avatar;
  final String title;
  final String? subtitle;
  final Widget? badge;
  final bool verified;
  final IconData? subtitleIcon;

  @override
  Widget build(BuildContext context) => useCaretakerDesign(context)
      ? caretaker.IdentityCard(
          avatar: avatar,
          title: title,
          subtitle: subtitle,
          badge: badge,
          verified: verified,
          subtitleIcon: subtitleIcon,
        )
      : admin.IdentityCard(
          avatar: avatar,
          title: title,
          subtitle: subtitle,
          badge: badge,
          verified: verified,
          subtitleIcon: subtitleIcon,
        );
}
