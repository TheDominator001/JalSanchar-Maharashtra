import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';

import '../../app/theme/app_theme.dart';
import '../../shared/services/selected_area_storage.dart';
import '../../shared/widgets/jal_ui.dart';
import '../citizen/presentation/citizen_sign_in.dart';
import '../privacy/privacy_screen.dart';
import 'citizen_profile_repository.dart';

/// The citizen's account (module 29). Sign-in is by mobile number and OTP
/// only. The app does not ask for a name or other personal details, and
/// the selected area stays on this phone.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tx('My Account'))),
      body: CitizenAuthGate(
        purpose: 'use your account',
        builder: (context, user) =>
            AccountView(phoneNumber: user.phoneNumber, uid: user.uid),
      ),
    );
  }
}

class AccountView extends StatefulWidget {
  final String? phoneNumber;
  final String uid;

  /// Tests pass false to skip the Firestore lookup.
  final bool checkStoredProfile;

  const AccountView({
    super.key,
    required this.phoneNumber,
    required this.uid,
    this.checkStoredProfile = true,
  });

  @override
  State<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends State<AccountView> {
  Map<String, String?> _area = {};
  bool _hasOldProfile = false;

  @override
  void initState() {
    super.initState();
    SelectedAreaStorage.getSavedArea().then((area) {
      if (mounted) setState(() => _area = area);
    });
    if (widget.checkStoredProfile) {
      CitizenProfileRepository()
          .hasStoredProfile(widget.uid)
          .then((exists) {
            if (mounted) setState(() => _hasOldProfile = exists);
          })
          .catchError((Object _) {});
    }
  }

  String get _areaText {
    final parts = _area['type'] == 'Urban'
        ? [_area['wardName'], _area['urbanBodyName'], _area['districtName']]
        : [_area['villageName'], _area['talukaName'], _area['districtName']];
    final text = parts.whereType<String>().join(', ');
    return text.isEmpty ? tx('Not chosen yet') : text;
  }

  Future<void> _deleteOldProfile() async {
    await CitizenProfileRepository().delete(widget.uid);
    if (!mounted) return;
    setState(() => _hasOldProfile = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tx('Your old saved profile was deleted.'))),
    );
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final phone = widget.phoneNumber;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.fill(AppTheme.primary),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppTheme.fill(Colors.white),
                child: Icon(
                  Icons.phone_iphone_rounded,
                  color: AppTheme.ink(AppTheme.primary),
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx('Signed in with mobile OTP'),
                      style: TextStyle(color: Colors.white, fontSize: 15),
                    ),
                    Text(
                      phone ?? tx('Signed in'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.fill(AppTheme.light),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.verified_user_rounded,
                color: AppTheme.ink(AppTheme.green),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  tx(
                    'Jal Sanchar does not ask for your name or other personal '
                    'details. Your mobile number is used only to sign you in, '
                    'and your area is saved only on this phone.',
                  ),
                  style: TextStyle(fontSize: 15, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        SectionTitle(tx('My area'), icon: Icons.location_on_rounded),
        _tile(
          icon: Icons.holiday_village_rounded,
          color: AppTheme.teal,
          title: _areaText,
          subtitle: tx('Used for water timing, notices and complaints'),
          action: 'Change',
          onTap: () {
            Navigator.of(context).pop();
            context.go('/my-area');
          },
        ),
        SectionTitle(tx('Privacy'), icon: Icons.shield_outlined),
        _tile(
          icon: Icons.privacy_tip_rounded,
          color: AppTheme.purple,
          title: tx('Privacy and my data'),
          subtitle: tx('See what is stored and request a copy or deletion'),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const PrivacyScreen()),
          ),
        ),
        if (_hasOldProfile)
          _tile(
            icon: Icons.delete_sweep_rounded,
            color: AppTheme.red,
            title: tx('Delete my old saved profile'),
            subtitle: tx(
              'An earlier version saved your name and address. '
              'You can delete it now.',
            ),
            onTap: _deleteOldProfile,
          ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.ink(AppTheme.red),
            side: BorderSide(color: AppTheme.line(AppTheme.red)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: _signOut,
          icon: const Icon(Icons.logout_rounded),
          label: Text(tx('Sign out')),
        ),
      ],
    );
  }

  Widget _tile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    String? action,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.fill(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.line(color.withValues(alpha: 0.35))),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: CircleAvatar(
          backgroundColor: AppTheme.fill(color.withValues(alpha: 0.12)),
          child: Icon(icon, color: AppTheme.ink(color)),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 15)),
        trailing: action == null
            ? const Icon(Icons.chevron_right_rounded)
            : Text(
                action,
                style: TextStyle(
                  color: AppTheme.ink(color),
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}
