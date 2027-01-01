import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/features/admin/presentation/screens/admin_login_screen.dart';

void main() {
  test('a rejected password points to the reset, not to "expired"', () {
    final message = emailLoginError(
      FirebaseAuthException(
        code: 'invalid-credential',
        message: 'The supplied auth credential is incorrect or has expired.',
      ),
    );
    expect(message, contains('Forgot password?'));
    expect(message, isNot(contains('expired')));
  });

  test('other login errors keep their own message', () {
    final error = FirebaseAuthException(code: 'x', message: 'No network.');
    expect(emailLoginError(error), 'No network.');
  });

  testWidgets('forgot password asks for the email first', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AdminLoginScreen()));
    await tester.ensureVisible(find.text('Forgot password?'));
    await tester.tap(find.text('Forgot password?'));
    await tester.pump();
    expect(find.text('Enter your email address first.'), findsOneWidget);
  });
}
