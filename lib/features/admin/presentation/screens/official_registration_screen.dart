import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/models/official_account_model.dart';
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
  final _districtController = TextEditingController();
  final _talukaController = TextEditingController();
  final _additionalInfoController = TextEditingController();

  AdminRole? _selectedRole;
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
    _districtController.dispose();
    _talukaController.dispose();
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
      _showMessage('Please complete all account information fields.');
      return;
    }

    if (_passwordController.text.length < 6) {
      _showMessage('Password must contain at least 6 characters.');
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      _showMessage('Passwords do not match.');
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
        'Account created successfully. Complete your official details.',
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
      _showMessage('Something went wrong while creating your account.');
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
      _showMessage('Please create your account first.');
      return;
    }

    if (_selectedRole == null) {
      _showMessage('Please select your requested role.');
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
          _showMessage('Your application is already pending.');
          return;
        }

        if (status == 'approved') {
          _showMessage('Your application has already been approved.');
          return;
        }

        if (status == 'rejected') {
          _showMessage(
            'Your previous application was rejected. Contact the administrator.',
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
        'district': _districtController.text.trim(),
        'talukaOrMunicipalArea': _talukaController.text.trim(),
        'additionalInfo': _additionalInfoController.text.trim(),
        'status': 'pending',
        'submittedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(
            Icons.check_circle_rounded,
            color: Colors.green,
            size: 48,
          ),
          title: const Text('Application Submitted'),
          content: const Text(
            'Your official registration application has been submitted. '
            'You can access the administrator portal after your application '
            'is reviewed and approved by the State Administrator.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Continue'),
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
      _showMessage('Something went wrong. Please try again.');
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
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF064B7A),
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
        const Icon(
          Icons.water_drop_rounded,
          size: 55,
          color: Color(0xFF0877C9),
        ),
        const SizedBox(height: 12),
        const Text(
          'JAL SANCHAR',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: Color(0xFF064B7A),
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Create your Government Official Account',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),

        _sectionTitle('Account Information'),

        _buildTextField(
          label: 'Full Name',
          controller: _nameController,
          icon: Icons.person_outline,
        ),

        _buildTextField(
          label: 'Email Address',
          controller: _emailController,
          icon: Icons.email_outlined,
          hint: 'Enter your email address',
        ),

        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: 'Password',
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
              labelText: 'Confirm Password',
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
              _isCreatingAccount ? 'Creating Account...' : 'Create Account',
            ),
          ),
        ),

        const SizedBox(height: 20),

        const Text(
          'Creating an account does not grant administrator access. '
          'You must submit an application and receive approval.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey, fontSize: 12),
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
          const Icon(
            Icons.account_balance_rounded,
            size: 54,
            color: Color(0xFF0877C9),
          ),
          const SizedBox(height: 12),
          const Text(
            'Government Official Registration',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Submit your details for verification by the Jal Sanchar '
            'State Administrator.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          _sectionTitle('Account Information'),

          Card(
            child: ListTile(
              leading: const Icon(Icons.email_outlined),
              title: const Text('Registered Email'),
              subtitle: Text(user.email ?? 'Not available'),
            ),
          ),

          const SizedBox(height: 8),

          _buildTextField(
            label: 'Contact Phone Number',
            controller: _phoneController,
            icon: Icons.phone_outlined,
            required: false,
          ),

          _sectionTitle('Department Information'),

          _buildTextField(
            label: 'Department',
            controller: _departmentController,
            icon: Icons.account_balance_outlined,
            hint: 'Example: Water Resources Department',
          ),

          _buildTextField(
            label: 'Designation',
            controller: _designationController,
            icon: Icons.badge_outlined,
            hint: 'Example: Executive Engineer',
          ),

          _buildTextField(
            label: 'Employee ID',
            controller: _employeeIdController,
            icon: Icons.credit_card_outlined,
            required: false,
          ),

          _sectionTitle('Requested Administrative Role'),

          DropdownButtonFormField<AdminRole>(
            value: _selectedRole,
            decoration: InputDecoration(
              labelText: 'Select requested role',
              prefixIcon: const Icon(Icons.admin_panel_settings),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: AdminRole.values
                .where((role) => !OfficialAccountModel.reservedRoles.contains(role))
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
              labelText: 'Jurisdiction type',
              prefixIcon: const Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: const [
              DropdownMenuItem(value: 'District', child: Text('District')),
              DropdownMenuItem(value: 'Taluka', child: Text('Taluka')),
              DropdownMenuItem(
                value: 'Municipal Corporation',
                child: Text('Municipal Corporation'),
              ),
              DropdownMenuItem(
                value: 'Municipal Council',
                child: Text('Municipal Council'),
              ),
              DropdownMenuItem(value: 'Dam', child: Text('Dam / Reservoir')),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _scopeType = value);
              }
            },
          ),

          const SizedBox(height: 16),

          _buildTextField(
            label: 'District',
            controller: _districtController,
            icon: Icons.map_outlined,
            hint: 'Enter your district',
          ),

          _buildTextField(
            label: 'Taluka / Municipal Area / Dam',
            controller: _talukaController,
            icon: Icons.location_city_outlined,
            hint: 'Enter your administrative area',
            required: false,
          ),

          _buildTextField(
            label: 'Additional Information',
            controller: _additionalInfoController,
            icon: Icons.description_outlined,
            hint: 'Additional information for verification',
            required: false,
            maxLines: 3,
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: Colors.orange),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Submitting this form does not grant administrator '
                    'access. Your application must be reviewed and approved '
                    'by an authorized State Administrator.',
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
                _isSubmitting ? 'Submitting...' : 'Submit Registration',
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
      backgroundColor: const Color(0xFFF1F5FB),
      appBar: AppBar(
        title: Text(
          user == null ? 'Create Official Account' : 'Official Registration',
        ),
        backgroundColor: const Color(0xFF064B7A),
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
