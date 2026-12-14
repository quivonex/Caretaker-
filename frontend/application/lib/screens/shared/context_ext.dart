import 'package:flutter/widgets.dart';

import '../../models/user_model.dart';
import '../../services/app_services.dart';
import '../../utils/constants.dart';
import '../../widgets/common/app_scope.dart';
import 'options.dart';

/// Short access to app wide objects from screens.
extension AppContext on BuildContext {
  AppServices get services => AppScope.of(this).services;
  Lookup get lookup => Lookup(services, isCaretaker: isCaretaker);
  UserModel? get currentUser => AppScope.of(this).session.user;
  String get role => AppScope.of(this).session.role;
  bool get isAdmin => Roles.admins.contains(role);
  bool get isSuperAdmin => role == Roles.superAdmin;
  bool get isCustomer => role == Roles.customer;
  bool get isCaretaker => role == Roles.caretaker;
}
