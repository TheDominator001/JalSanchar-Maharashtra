import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/jal_ui.dart';

import '../../../../core/l10n/strings.dart';

import '../../../../core/firebase/firebase_service.dart';
import '../../data/models/official_account_model.dart';
import '../admin_dashboard_screen.dart';
import 'official_registration_screen.dart';
import 'official_application_status_screen.dart';

/// Firebase sends one code for a wrong password, an unknown email and an
/// account without a password, and its own text wrongly suggests "expired".
@visibleForTesting
String emailLoginError(FirebaseAuthException e) => switch (e.code) {
  'invalid-credential' ||
  'wrong-password' ||
  'user-not-found' => tx(
    'Email or password is not correct. '
    'Tap "Forgot password?" to set a new one.',
  ),
  _ => e.message ?? tx('Email login failed.'),
};

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  bool _phoneMode = false;
  bool _loading = false;
  bool _otpSent = false;
  bool _obscurePassword = true;

  String? _verificationId;
  ConfirmationResult? _confirmationResult;
  int? _resendToken;
  String? _error;

  // ------------------------------------------------------------
  // OPEN OFFICIAL REGISTRATION
  // ------------------------------------------------------------

  Future<void> _openRegistration() async {
    if (_loading) return;

    // Registration is a separate flow. Do not retain an unrelated
    // signed-in Firebase account while starting a new application.
    if (FirebaseService.auth.currentUser != null) {
      await FirebaseService.auth.signOut();
    }

    if (!mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const OfficialRegistrationScreen()),
    );
  }

  // ------------------------------------------------------------
  // VERIFY OFFICIAL AND ROUTE TO THE CORRECT SCREEN
  // ------------------------------------------------------------

  Future<void> _verifyOfficial(User? user) async {
    if (user == null) {
      throw Exception('Authentication failed.');
    }

    final officialSnapshot = await FirebaseService.officialAccounts
        .doc(user.uid)
        .get();

    if (officialSnapshot.exists) {
      final data = officialSnapshot.data();

      if (data == null) {
        await FirebaseService.auth.signOut();
        throw Exception('Official account information is unavailable.');
      }

      final account = OfficialAccountModel.fromJson(user.uid, data);

      if (!account.isActive) {
        await FirebaseService.auth.signOut();
        throw Exception(
          'Your official account is not active. '
          'Please contact the State Administrator.',
        );
      }

      if (!account.hasOfficialRole) {
        await FirebaseService.auth.signOut();
        throw Exception(
          'No administrator role has been assigned to your account.',
        );
      }

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => AdminDashboardScreen(account: account),
        ),
      );

      return;
    }

    final applicationSnapshot = await FirebaseFirestore.instance
        .collection('official_applications')
        .doc(user.uid)
        .get();

    if (!mounted) return;

    if (applicationSnapshot.exists) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const OfficialApplicationStatusScreen(),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const OfficialRegistrationScreen()),
      );
    }
  }

  // ------------------------------------------------------------
  // EMAIL LOGIN
  // ------------------------------------------------------------

  Future<void> _emailLogin() async {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      _showError(tx('Enter your email address and password.'));
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await FirebaseService.auth.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      await _verifyOfficial(result.user);
    } on FirebaseAuthException catch (e) {
      _showError(emailLoginError(e));
    } on FirebaseException catch (e) {
      _showError('Verification failed: ${e.message ?? e.code}');
    } catch (e) {
      _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // ------------------------------------------------------------
  // FORGOT PASSWORD
  // ------------------------------------------------------------

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      _showError(tx('Enter your email address first.'));
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    // Same words whether or not the account exists, so that this screen
    // does not reveal which emails belong to officials.
    final sent = tx(
      'If this email has an account, a password reset link has been sent. '
      'Check your inbox and spam folder.',
    );

    try {
      await FirebaseService.auth.sendPasswordResetEmail(email: email);
      _showNotice(sent);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        _showNotice(sent);
      } else {
        _showError(e.message ?? tx('Could not send the reset email.'));
      }
    } catch (_) {
      _showError(tx('Could not send the reset email.'));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _showNotice(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // ------------------------------------------------------------
  // SEND MOBILE OTP
  // ------------------------------------------------------------

  Future<void> _sendOtp() async {
    final mobile = _phoneController.text.trim();

    if (!RegExp(r'^[0-9]{10}$').hasMatch(mobile)) {
      _showError(tx('Enter a valid 10-digit mobile number.'));
      return;
    }

    final phone = '+91$mobile';

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (kIsWeb) {
        _confirmationResult = await FirebaseService.auth.signInWithPhoneNumber(
          phone,
        );
      } else {
        await FirebaseService.auth.verifyPhoneNumber(
          phoneNumber: phone,
          forceResendingToken: _resendToken,
          verificationCompleted: (credential) async {
            try {
              final result = await FirebaseService.auth.signInWithCredential(
                credential,
              );

              await _verifyOfficial(result.user);
            } catch (e) {
              _showError(e.toString());
            }
          },
          verificationFailed: (exception) {
            _showError(exception.message ?? tx('OTP sending failed.'));
          },
          codeSent: (verificationId, resendToken) {
            if (!mounted) return;

            setState(() {
              _verificationId = verificationId;
              _resendToken = resendToken;
              _otpSent = true;
            });
          },
          codeAutoRetrievalTimeout: (verificationId) {
            _verificationId = verificationId;
          },
        );
      }

      if (kIsWeb && mounted) {
        setState(() => _otpSent = true);
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // ------------------------------------------------------------
  // VERIFY MOBILE OTP
  // ------------------------------------------------------------

  Future<void> _verifyOtp() async {
    if (_otpController.text.trim().length != 6) {
      _showError(tx('Enter the six-digit OTP.'));
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      UserCredential result;

      if (kIsWeb) {
        final confirmation = _confirmationResult;

        if (confirmation == null) {
          throw Exception('Please request an OTP first.');
        }

        result = await confirmation.confirm(_otpController.text.trim());
      } else {
        final verificationId = _verificationId;

        if (verificationId == null) {
          throw Exception('Please request an OTP first.');
        }

        final credential = PhoneAuthProvider.credential(
          verificationId: verificationId,
          smsCode: _otpController.text.trim(),
        );

        result = await FirebaseService.auth.signInWithCredential(credential);
      }

      await _verifyOfficial(result.user);
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? tx('OTP verification failed.'));
    } on FirebaseException catch (e) {
      _showError('Verification failed: ${e.message ?? e.code}');
    } catch (e) {
      _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // ------------------------------------------------------------
  // ERROR HANDLING
  // ------------------------------------------------------------

  void _showError(String message) {
    if (!mounted) return;

    setState(() {
      _error = message;
    });
  }

  // ------------------------------------------------------------
  // DISPOSE
  // ------------------------------------------------------------

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _otpController.dispose();

    super.dispose();
  }

  // ------------------------------------------------------------
  // MAIN UI
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tx('Official Administrator')),
        backgroundColor: AppTheme.fill(const Color(0xFF17351F)),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              elevation: 5,
              color: AppTheme.fill(Colors.white),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: AppLogo(size: 84)),
                    const SizedBox(height: 12),
                    Text(
                      tx('JAL SANCHAR'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.ink(Color(0xFF17351F)),
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tx('Official Administration Portal'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.ink(AppTheme.muted)),
                    ),
                    const SizedBox(height: 30),
                    Text(
                      tx('Official Login'),
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: _tabButton(
                            'Email Login',
                            !_phoneMode,
                            () => setState(() {
                              _phoneMode = false;
                              _error = null;
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _tabButton(
                            'Mobile Login',
                            _phoneMode,
                            () => setState(() {
                              _phoneMode = true;
                              _error = null;
                            }),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    if (!_phoneMode) ...[
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: tx('Official Email'),
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: tx('Password'),
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _loading ? null : _resetPassword,
                          child: Text(tx('Forgot password?')),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _primaryButton('Sign In Securely', _emailLogin),
                    ] else ...[
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        decoration: InputDecoration(
                          labelText: tx('Mobile Number'),
                          prefixText: '+91  ',
                          prefixIcon: Icon(Icons.phone_android),
                          border: OutlineInputBorder(),
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (_otpSent)
                        TextField(
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tx('Enter SMS OTP'),
                            prefixIcon: Icon(Icons.password),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      const SizedBox(height: 18),
                      _primaryButton(
                        _otpSent ? tx('Verify OTP & Sign In') : tx('Send OTP'),
                        _otpSent ? _verifyOtp : _sendOtp,
                      ),
                    ],

                    if (_loading) ...[
                      const SizedBox(height: 16),
                      const Center(child: CircularProgressIndicator()),
                    ],

                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.ink(Colors.red)),
                      ),
                    ],

                    const SizedBox(height: 24),

                    const Divider(),

                    const SizedBox(height: 12),

                    Text(
                      tx('Are you a government official?'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.ink(Color(0xFF17351F)),
                      ),
                    ),

                    const SizedBox(height: 10),

                    OutlinedButton.icon(
                      onPressed: _loading ? null : _openRegistration,
                      icon: const Icon(Icons.person_add_alt_1),
                      label: Text(tx('Register as Government Official')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.ink(const Color(0xFF1E5B34)),
                        side: BorderSide(
                          color: AppTheme.line(Color(0xFF1E5B34)),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    Text(
                      tx(
                        'Restricted access for authorized government '
                        'officials only.',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.ink(AppTheme.muted),
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // LOGIN TAB BUTTON
  // ------------------------------------------------------------

  Widget _tabButton(String title, bool selected, VoidCallback onTap) {
    return OutlinedButton(
      onPressed: _loading ? null : onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppTheme.fill(
          selected ? const Color(0xFFE9F4E4) : Colors.white,
        ),
        foregroundColor: AppTheme.ink(const Color(0xFF1E5B34)),
        side: BorderSide(
          color: AppTheme.line(
            selected ? const Color(0xFF1E5B34) : Colors.grey.shade300,
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 15),
      ),
      child: Text(title),
    );
  }

  // ------------------------------------------------------------
  // PRIMARY BUTTON
  // ------------------------------------------------------------

  Widget _primaryButton(String title, Future<void> Function() action) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: _loading ? null : action,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.fill(const Color(0xFF1E5B34)),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
    );
  }
}
