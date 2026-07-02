import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../services/auth_service.dart';
import '../../services/biometric_service.dart';
import '../../utils/social_rank.dart';
import '../../widgets/social_count_slider.dart';

class SettingsScreen extends StatefulWidget {
  final Map<String, dynamic> profile;

  const SettingsScreen({super.key, this.profile = const {}});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  bool _biometricSupported = false;
  bool _biometricEnabled = false;
  bool _saving = false;
  int _socialCount = 0;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.profile['username']?.toString() ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.profile['contact_info']?.toString() ?? '',
    );
    _emailController = TextEditingController(
      text: widget.profile['email']?.toString() ?? '',
    );
    _socialCount = SocialRank.parseCount(widget.profile['social_count']);
    _loadBiometric();
  }

  Future<void> _loadBiometric() async {
    final supported = await BiometricService.isDeviceSupported();
    final enabled = await BiometricService.isEnabled();
    if (!mounted) return;
    setState(() {
      _biometricSupported = supported;
      _biometricEnabled = enabled;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    setState(() => _saving = true);
    try {
      await AuthService.updateProfile(
        username: _nameController.text.trim(),
        contactInfo: _phoneController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      final ok = await BiometricService.authenticate(
        reason: 'Enable biometric login for SmartUni',
      );
      if (!ok) return;
    }
    await BiometricService.setEnabled(value);
    setState(() => _biometricEnabled = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Edit your info',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Full name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailController,
            readOnly: true,
            decoration: const InputDecoration(labelText: 'Email (read-only)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone number'),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _saving ? null : _saveProfile,
              child: _saving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Save profile'),
            ),
          ),
          const SizedBox(height: 24),
          SocialCountSlider(count: _socialCount),
          const SizedBox(height: 24),
          if (_biometricSupported) ...[
            SwitchListTile(
              title: const Text('Biometric / Face ID login'),
              subtitle: const Text('Use fingerprint or face to unlock the app'),
              value: _biometricEnabled,
              onChanged: _toggleBiometric,
            ),
            const Divider(),
          ],
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Change feeding / transaction PIN'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, AppConstants.changePin),
          ),
        ],
      ),
    );
  }
}
