import 'package:caretaker_mobile/utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BUG-124 Button contrast color', () {
    test('primary color uses primaryDark for accessibility contrast', () {
      expect(AppColors.primary, AppColors.primaryDark);
      expect(AppColors.primary, const Color(0xFF0D726A));
    });
  });
}
