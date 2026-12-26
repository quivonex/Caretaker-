import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'services/push_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SuperAdminApp());
  unawaited(PushService.initFirebase());
}

