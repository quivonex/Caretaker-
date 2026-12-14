import 'package:flutter/material.dart';

import '../common/design_variant.dart';
import 'hero_card_admin.dart' as admin;
import 'hero_card_caretaker.dart' as caretaker;
import '../simple/simple_design.dart' as simple;

/// Dashboard hero card; see [useCaretakerDesign] for which design is shown.
class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.chip,
    required this.title,
    required this.message,
    this.useMedicalIllustration = false,
  });

  final String chip;
  final String title;
  final String message;

  /// Caretaker design only.
  final bool useMedicalIllustration;

  @override
  Widget build(BuildContext context) => useSimpleDesign
      ? simple.HeroCard(chip: chip, title: title, message: message)
      : useCaretakerDesign(context)
      ? caretaker.HeroCard(
          chip: chip,
          title: title,
          message: message,
          useMedicalIllustration: useMedicalIllustration,
        )
      : admin.HeroCard(chip: chip, title: title, message: message);
}
