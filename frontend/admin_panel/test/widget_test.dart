import 'package:flutter_test/flutter_test.dart';
import 'package:caretaker_admin_panel/api/api_endpoints.dart';
import 'package:caretaker_admin_panel/api/api_exception.dart';
import 'package:caretaker_admin_panel/models/care_requests/care_request_model.dart';
import 'package:caretaker_admin_panel/models/request/care_request_requests.dart';
import 'package:caretaker_admin_panel/utils/helpers.dart';
import 'package:caretaker_admin_panel/utils/validators.dart';

void main() {
  test('validation errors from the backend become field errors', () {
    final error = ApiException.fromResponse(400, <String, dynamic>{
      'success': false,
      'errors': <String, dynamic>{
        'email': <String>['This email is already registered.'],
      },
    });
    expect(error.fieldErrors['email'], 'This email is already registered.');
    expect(error.statusCode, 400);
  });

  test('response model reads backend keys', () {
    final request = CareRequestModel.fromJson(<String, dynamic>{
      'id': 5,
      'patient_name': 'Asha',
      'service_name': 'Nursing',
      'status': 'PENDING',
    });
    expect(request.id, 5);
    expect(request.patientName, 'Asha');
    expect(request.status, 'PENDING');
  });

  test('request model omits missing values', () {
    const request =
        CareRequestStatusRequest(requestId: 5, status: 'APPROVED');
    expect(request.toJson(),
        <String, dynamic>{'request_id': 5, 'status': 'APPROVED'});
  });

  test('public endpoints do not send a token', () {
    expect(Endpoints.accountsLogin.requiresAuth, isFalse);
    expect(Endpoints.accountsProfile.requiresAuth, isTrue);
  });

  test('helpers and validators', () {
    expect(Fmt.label('IN_PROGRESS'), 'In progress');
    expect(Fmt.time('09:30:00'), '09:30');
    expect(Validators.pincode('41100'), isNotNull);
    expect(Validators.pincode('411001'), isNull);
  });
}
