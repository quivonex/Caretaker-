import 'package:flutter/widgets.dart';


/// The app ships two designs that were built separately:
/// - the caretaker design (files ending in `_caretaker.dart`), used when a
///   caretaker is signed in;
/// - the admin design (files ending in `_admin.dart`), used for every other
///   role (super admin, caretaker admin, customer) and before sign in.
///
/// Shared widgets such as [StatCard] or [ResourcePage] pick their design with
/// this check, so both designs live in one project.
///
/// Every role now uses the admin design, so this always returns false.
/// The caretaker design files are kept in the project but are not shown.
bool useCaretakerDesign(BuildContext context) => false;

/// The simple, sober design (widgets/simple/) replaces the shell,
/// dashboard, stat cards and menu for every role. Set to false to go
/// back to the older admin design.
const bool useSimpleDesign = true;
