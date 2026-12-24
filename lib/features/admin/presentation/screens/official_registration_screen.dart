import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../shared/widgets/jal_ui.dart';

import '../../../../core/l10n/strings.dart';

import '../../data/models/official_account_model.dart';
import '../widgets/official_area_picker.dart';
import 'official_application_status_screen.dart';

class OfficialRegistrationScreen extends StatefulWidget {
  const OfficialRegistrationScreen({super.key});

  @override
  State<OfficialRegistrationScreen> createState() =>
      _OfficialRegistrationScreenState();
}

class _OfficialRegistrationScreenState
    extends State<OfficialRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  // Account fields
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Official information fields
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _departmentController = TextEditingController();
  final _designationController = TextEditingController();
  final _employeeIdController = TextEditingController();
  final _additionalInfoController = TextEditingController();

  AdminRole? _selectedRole;
  OfficialPlace _place = const OfficialPlace();
  String _scopeType = 'District';

  bool _isCreatingAccount = false;
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  User? get _user => FirebaseAuth.instance.currentUser;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    _nameController.dispose();
    _phoneController.dispose();
    _departmentController.dispose();
    _designationController.dispose();
    _employeeIdController.dispose();
    _additionalInfoController.dispose();

    super.dispose();
  }

  // ------------------------------------------------------------
  // CREATE FIREBASE ACCOUNT
  // ------------------------------------------------------------

  Future<void> _createAccount() async {
    if (_nameController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty ||
        _confirmPasswordController.text.isEmpty) {
      _showMessage(tx('Please complete all account information fields.'));
      return;
    }

    if (_passwordController.text.length < 6) {
      _showMessage(tx('Password must contain at least 6 characters.'));
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      _showMessage(tx('Passwords do not match.'));
      return;
    }

    setState(() {
      _isCreatingAccount = true;
    });

    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

      await credential.user?.updateDisplayName(_nameController.text.trim());

      if (!mounted) return;

      setState(() {});

      _showMessage(
        tx('Account created successfully. Complete your official details.'),
      );
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = 'This email is already registered. Use another email.';
          break;
        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;
        case 'weak-password':
          message = 'Please choose a stronger password.';
          break;
        default:
          message = e.message ?? 'Account creation failed.';
      }

      _showMessage(message);
    } catch (e) {
      _showMessage(tx('Something went wrong while creating your account.'));
    } finally {
      if (mounted) {
        setState(() => _isCreatingAccount = false);
      }
    }
  }

  // ------------------------------------------------------------
  // SUBMIT OFFICIAL APPLICATION
  // ------------------------------------------------------------

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) return;

    final user = _user;

    if (user == null) {
      _showMessage(tx('Please create your account first.'));
      return;
    }

    if (_selectedRole == null) {
      _showMessage(tx('Please select your requested role.'));
      return;
    }

    if (!_place.completeFor(_selectedRole)) {
      _showMessage(
        tx('Please choose your district and, for your role, your area.'),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final applicationRef = FirebaseFirestore.instance
          .collection('official_applications')
          .doc(user.uid);

      final existingApplication = await applicationRef.get();

      if (existingApplication.exists) {
        final status = existingApplication.data()?['status']?.toString() ?? '';

        if (status == 'pending') {
          _showMessage(tx('Your application is already pending.'));
          return;
        }

        if (status == 'approved') {
          _showMessage(tx('Your application has already been approved.'));
          return;
        }

        if (status == 'rejected') {
          _showMessage(
            tx(
              'Your previous application was rejected. Contact the administrator.',
            ),
          );
          return;
        }
      }

      // These fields match the currently deployed Firestore rules.
      await applicationRef.set({
        'displayName': _nameController.text.trim(),
        'email': user.email,
        'phoneNumber': _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        'department': _departmentController.text.trim(),
        'designation': _designationController.text.trim(),
        'employeeId': _employeeIdController.text.trim(),
        'requestedRole': _selectedRole!.code,
        'scopeType': _scopeType,
        'district': _place.district,
        'scopeId': _place.district,
        'talukaOrMunicipalArea': _place.area?.name ?? '',
        'requestedArea': _place.area?.toJson(),
        'parentAreaCode': _place.parentCode,
        'additionalInfo': _additionalInfoController.text.trim(),
        'status': 'pending',
        'submittedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: Icon(
            Icons.check_circle_rounded,
            color: AppTheme.ink(Colors.green),
            size: 48,
          ),
          title: Text(tx('Application Submitted')),
          content: Text(
            tx(
              'Your official registration application has been submitted. '
              'You can access the administrator portal after your application '
              'is approved by the office above yours (for example the taluka '
              'office for a Gram Panchayat officer) or by the State '
              'Administrator.',
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tx('Continue')),
            ),
          ],
        ),
      );

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const OfficialApplicationStatusScreen(),
        ),
      );
    } on FirebaseException catch (e) {
      _showMessage('Submission failed: ${e.message ?? e.code}');
    } catch (e) {
      _showMessage(tx('Something went wrong. Please try again.'));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  // ------------------------------------------------------------
  // COMMON UI HELPERS
  // ------------------------------------------------------------

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    String? hint,
    bool required = true,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: required
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter $label';
                }
                return null;
              }
            : null,
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, top: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppTheme.ink(Color(0xFF17351F)),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // ACCOUNT CREATION FORM
  // ------------------------------------------------------------

  Widget _buildAccountCreationForm() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Center(child: AppLogo(size: 84)),
        const SizedBox(height: 12),
        Text(
          tx('JAL SANCHAR'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.bold,
            color: AppTheme.ink(Color(0xFF17351F)),
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tx('Create your Government Official Account'),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),

        _sectionTitle('Account Information'),

        _buildTextField(
          label: tx('Full Name'),
          controller: _nameController,
          icon: Icons.person_outline,
        ),

        _buildTextField(
          label: tx('Email Address'),
          controller: _emailController,
          icon: Icons.email_outlined,
          hint: tx('Enter your email address'),
        ),

        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: TextField(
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
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: TextField(
            controller: _confirmPasswordController,
            obscureText: _obscureConfirmPassword,
            decoration: InputDecoration(
              labelText: tx('Confirm Password'),
              prefixIcon: const Icon(Icons.lock_reset),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    _obscureConfirmPassword = !_obscureConfirmPassword;
                  });
                },
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),

        SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: _isCreatingAccount ? null : _createAccount,
            icon: _isCreatingAccount
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.person_add_alt_1),
            label: Text(
              _isCreatingAccount
                  ? tx('Creating Account...')
                  : tx('Create Account'),
            ),
          ),
        ),

        const SizedBox(height: 20),

        Text(
          tx(
            'Creating an account does not grant administrator access. '
            'You must submit an application and receive approval.',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.ink(AppTheme.muted), fontSize: 15),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // OFFICIAL APPLICATION FORM
  // ------------------------------------------------------------

  Widget _buildApplicationForm(User user) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Icon(
            Icons.account_balance_rounded,
            size: 54,
            color: AppTheme.ink(Color(0xFF1E5B34)),
          ),
          const SizedBox(height: 12),
          Text(
            tx('Government Official Registration'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            tx(
              'Submit your details for verification by the Jal Sanchar '
              'State Administrator.',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          _sectionTitle('Account Information'),

          Card(
            child: ListTile(
              leading: const Icon(Icons.email_outlined),
              title: Text(tx('Registered Email')),
              subtitle: Text(user.email ?? tx('Not available')),
            ),
          ),

          const SizedBox(height: 8),

          _buildTextField(
            label: tx('Contact Phone Number'),
            controller: _phoneController,
            icon: Icons.phone_outlined,
            required: false,
          ),

          _sectionTitle('Department Information'),

          _buildTextField(
            label: tx('Department'),
            controller: _departmentController,
            icon: Icons.account_balance_outlined,
            hint: tx('Example: Water Resources Department'),
          ),

          _buildTextField(
            label: tx('Designation'),
            controller: _designationController,
            icon: Icons.badge_outlined,
            hint: tx('Example: Executive Engineer'),
          ),

          _buildTextField(
            label: tx('Employee ID'),
            controller: _employeeIdController,
            icon: Icons.credit_card_outlined,
            required: false,
          ),

          _sectionTitle('Requested Administrative Role'),

          DropdownButtonFormField<AdminRole>(
            value: _selectedRole,
            decoration: InputDecoration(
              labelText: tx('Select requested role'),
              prefixIcon: const Icon(Icons.admin_panel_settings),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: AdminRole.values
                .where(
                  (role) => !OfficialAccountModel.reservedRoles.contains(role),
                )
                .map(
                  (role) =>
                      DropdownMenuItem(value: role, child: Text(role.label)),
                )
                .toList(),
            onChanged: (value) {
              setState(() => _selectedRole = value);
            },
            validator: (value) {
              if (value == null) {
                return 'Please select a requested role';
              }
              return null;
            },
          ),

          const SizedBox(height: 24),

          _sectionTitle('Administrative Jurisdiction'),

          DropdownButtonFormField<String>(
            value: _scopeType,
            decoration: InputDecoration(
              labelText: tx('Jurisdiction type'),
              prefixIcon: const Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: [
              DropdownMenuItem(value: 'District', child: Text(tx('District'))),
              DropdownMenuItem(value: 'Taluka', child: Text(tx('Taluka'))),
              DropdownMenuItem(
                value: 'Municipal Corporation',
                child: Text(tx('Municipal Corporation')),
              ),
              DropdownMenuItem(
                value: 'Municipal Council',
                child: Text(tx('Municipal Council')),
              ),
              DropdownMenuItem(
                value: 'Dam',
                child: Text(tx('Dam / Reservoir')),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _scopeType = value);
              }
            },
          ),

          const SizedBox(height: 16),

          OfficialAreaPicker(
            role: _selectedRole,
            onChanged: (place) => _place = place,
          ),

          _buildTextField(
            label: tx('Additional Information'),
            controller: _additionalInfoController,
            icon: Icons.description_outlined,
            hint: tx('Additional information for verification'),
            required: false,
            maxLines: 3,
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.fill(Colors.orange.withValues(alpha: 0.10)),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.line(Colors.orange.withValues(alpha: 0.4)),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: AppTheme.ink(Colors.orange)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tx(
                      'Submitting this form does not grant administrator '
                      'access. The office above yours, or the State '
                      'Administrator, must approve your application.',
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _isSubmitting ? null : _submitApplication,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(
                _isSubmitting ? tx('Submitting...') : tx('Submit Registration'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // MAIN UI
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final user = _user;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          user == null
              ? tx('Create Official Account')
              : 'Official Registration',
        ),
        backgroundColor: AppTheme.fill(const Color(0xFF17351F)),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: user == null
            ? _buildAccountCreationForm()
            : _buildApplicationForm(user),
      ),
    );
  }
}
