import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/strings.dart';

import '../../../core/scope/district_scope.dart';
import '../../../shared/services/selected_area_storage.dart';

/// The citizen's saved home area, used to pre-fill requests and complaints.
class CitizenArea {
  final String? district;
  final String areaType;
  final String locationText;

  const CitizenArea({
    required this.district,
    required this.areaType,
    required this.locationText,
  });

  static Future<CitizenArea> load() async {
    final saved = await SelectedAreaStorage.getSavedArea();
    final isUrban = saved['type'] == 'Urban';
    final parts = isUrban
        ? [saved['wardName'], saved['urbanBodyName']?.split(' - ').first]
        : [
            saved['villageName'],
            saved['gramPanchayatName'],
            saved['talukaName'],
          ];
    return CitizenArea(
      district: DistrictScope.fromName(saved['districtName']),
      areaType: isUrban ? 'urban' : 'rural',
      locationText: parts
          .whereType<String>()
          .where((p) => p.trim().isNotEmpty)
          .toSet()
          .join(', '),
    );
  }
}

/// Shows [builder] for a signed-in user, otherwise a +91 mobile number OTP
/// sign-in form (module 9, citizen sign-in).
class CitizenAuthGate extends StatelessWidget {
  final String purpose;
  final Widget Function(BuildContext context, User user) builder;

  const CitizenAuthGate({
    super.key,
    required this.purpose,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final user = snapshot.data;
        if (user == null) return _PhoneSignIn(purpose: purpose);
        return builder(context, user);
      },
    );
  }
}

class _PhoneSignIn extends StatefulWidget {
  final String purpose;

  const _PhoneSignIn({required this.purpose});

  @override
  State<_PhoneSignIn> createState() => _PhoneSignInState();
}

class _PhoneSignInState extends State<_PhoneSignIn> {
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  String? _verificationId;
  int? _resendToken;
  ConfirmationResult? _webConfirmation;
  bool _loading = false;
  String? _error;

  bool get _otpSent => _verificationId != null || _webConfirmation != null;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _error = message;
      _loading = false;
    });
  }

  Future<void> _send() async {
    final mobile = _phone.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(mobile)) {
      _fail(tx('Enter a valid 10-digit Indian mobile number.'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final number = '+91$mobile';
    try {
      if (kIsWeb) {
        final confirmation = await FirebaseAuth.instance.signInWithPhoneNumber(
          number,
        );
        if (mounted) {
          setState(() {
            _webConfirmation = confirmation;
            _loading = false;
          });
        }
        return;
      }
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: number,
        forceResendingToken: _resendToken,
        verificationCompleted: (credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
        },
        verificationFailed: (e) =>
            _fail(e.message ?? tx('Could not send OTP.')),
        codeSent: (id, token) {
          if (!mounted) return;
          setState(() {
            _verificationId = id;
            _resendToken = token;
            _loading = false;
          });
        },
        codeAutoRetrievalTimeout: (id) => _verificationId = id,
      );
    } on FirebaseAuthException catch (e) {
      _fail(e.message ?? e.code);
    }
  }

  Future<void> _verify() async {
    final code = _otp.text.trim();
    if (code.length != 6) {
      _fail(tx('Enter the 6-digit OTP.'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_webConfirmation != null) {
        await _webConfirmation!.confirm(code);
      } else {
        await FirebaseAuth.instance.signInWithCredential(
          PhoneAuthProvider.credential(
            verificationId: _verificationId!,
            smsCode: code,
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      _fail(
        e.code == 'invalid-verification-code'
            ? tx('The OTP is incorrect.')
            : e.message ?? e.code,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.phone_android, size: 48),
            const SizedBox(height: 12),
            Text(
              tx('Sign in with your mobile number'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'You need to sign in to ${widget.purpose}.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _phone,
              enabled: !_otpSent && !_loading,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: InputDecoration(
                labelText: tx('Mobile number'),
                prefixText: '+91 ',
                border: OutlineInputBorder(),
              ),
            ),
            if (_otpSent)
              TextField(
                controller: _otp,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: tx('OTP'),
                  border: OutlineInputBorder(),
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            FilledButton(
              onPressed: _loading ? null : (_otpSent ? _verify : _send),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_otpSent ? tx('Verify OTP') : tx('Send OTP')),
            ),
            if (_otpSent)
              TextButton(
                onPressed: _loading ? null : _send,
                child: Text(tx('Resend OTP')),
              ),
          ],
        ),
      ),
    );
  }
}
