import 'package:flutter/material.dart';

import 'dialogs.dart';

/// Asks before signing out.
Future<bool> confirmLogout(BuildContext context) => confirm(
      context,
      title: 'Log out?',
      message: 'You will need to sign in again to use the panel.',
      confirmLabel: 'Log out',
      danger: true,
      icon: Icons.logout_rounded,
    );
