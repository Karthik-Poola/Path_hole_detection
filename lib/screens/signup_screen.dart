import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import '../models/demo_account_preset.dart';
import '../services/auth_service.dart';
import 'admin_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'owner_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  bool _showPass = false;
  bool _showConfirm = false;
  String? _error;
  String _selectedRole = 'user';
  Uint8List? _photoBytes;

  @override
  void initState() {
    super.initState();
    _applyPreset(demoAccountForRole(_selectedRole), shouldRefresh: false);
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() => _photoBytes = bytes);
    }
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;
    if (_passCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'Passwords do not match');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService().register(
        name: _nameCtrl.text.trim(),
        age: int.tryParse(_ageCtrl.text) ?? 0,
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        password: _passCtrl.text.trim(),
        role: _selectedRole,
      );
      if (!mounted) return;
      await _openRoleHome();
    } catch (e) {
      final message = e.toString().toLowerCase();
      setState(() {
        _error = message.contains('email-already-in-use')
            ? 'Email already registered'
            : 'Registration failed. Try again.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openRoleHome() async {
    final role = await AuthService().getCurrentUserRole();
    if (!mounted) {
      return;
    }

    final Widget home;
    switch (role) {
      case 'owner':
        home = const OwnerHome();
        break;
      case 'admin':
        home = const AdminHome();
        break;
      default:
        home = const UserHome();
        break;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => home),
      (route) => false,
    );
  }

  void _applyPreset(
    DemoAccountPreset preset, {
    bool shouldRefresh = true,
  }) {
    final update = () {
      _selectedRole = preset.role;
      _nameCtrl.text = preset.name;
      _ageCtrl.text = preset.age.toString();
      _emailCtrl.text = preset.email;
      _phoneCtrl.text = preset.phone;
      _addressCtrl.text = preset.address;
      _passCtrl.text = preset.password;
      _confirmCtrl.text = preset.password;
      _error = null;
    };
    if (shouldRefresh) {
      setState(update);
    } else {
      update();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050D1A),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                _buildHeader(),
                const SizedBox(height: 24),
                _buildRolePresetPanel(),
                const SizedBox(height: 32),
                _buildPhotoUpload(),
                const SizedBox(height: 24),
                _field('Full Name', _nameCtrl, Icons.person_outline_rounded,
                    validator: (v) => v!.isEmpty ? 'Name is required' : null),
                const SizedBox(height: 14),
                _field('Age', _ageCtrl, Icons.cake_outlined,
                    keyboardType: TextInputType.number,
                    validator: (v) => v!.isEmpty ? 'Age is required' : null),
                const SizedBox(height: 14),
                _field('Email Address', _emailCtrl, Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => v!.isEmpty
                        ? 'Email required'
                        : !v.contains('@')
                            ? 'Invalid email'
                            : null),
                const SizedBox(height: 14),
                _field('Phone Number', _phoneCtrl, Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: (v) => v!.isEmpty
                        ? 'Phone required'
                        : v.length < 10
                            ? 'Invalid phone'
                            : null),
                const SizedBox(height: 14),
                _field('Address', _addressCtrl, Icons.location_on_outlined,
                    maxLines: 2,
                    validator: (v) => v!.isEmpty ? 'Address required' : null),
                const SizedBox(height: 14),
                _field('Password', _passCtrl, Icons.lock_outline_rounded,
                    obscure: !_showPass,
                    suffixIcon: GestureDetector(
                      onTap: () => setState(() => _showPass = !_showPass),
                      child: Icon(
                          _showPass
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                          color: const Color(0xFF4A6699),
                          size: 20),
                    ),
                    validator: (v) =>
                        v!.length < 6 ? 'Min 6 characters' : null),
                const SizedBox(height: 14),
                _field(
                    'Confirm Password', _confirmCtrl, Icons.lock_reset_rounded,
                    obscure: !_showConfirm,
                    suffixIcon: GestureDetector(
                      onTap: () => setState(() => _showConfirm = !_showConfirm),
                      child: Icon(
                          _showConfirm
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                          color: const Color(0xFF4A6699),
                          size: 20),
                    ),
                    validator: (v) =>
                        v!.isEmpty ? 'Please confirm password' : null),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF4444).withValues(alpha: 0.1),
                      border: Border.all(
                          color:
                              const Color(0xFFFF4444).withValues(alpha: 0.5)),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(children: [
                      const Icon(Icons.error_outline_rounded,
                          color: Color(0xFFFF4444), size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(_error!,
                              style: const TextStyle(
                                  color: Color(0xFFFF4444), fontSize: 12))),
                    ]),
                  ),
                ],
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: _loading ? null : _signup,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4A9EFF),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF4A9EFF).withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Center(
                      child: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : Text(
                              'CREATE ${demoAccountForRole(_selectedRole).label.toUpperCase()} ACCOUNT',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.5)),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Already have an account?  ',
                        style:
                            TextStyle(color: Color(0xFF8899AA), fontSize: 13)),
                    GestureDetector(
                      onTap: () => Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const LoginScreen())),
                      child: const Text('Login',
                          style: TextStyle(
                              color: Color(0xFF4A9EFF),
                              fontSize: 13,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRolePresetPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF071428),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1A3A6E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Role Setup',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap any role to fill the demo details for that account and create it faster.',
            style: TextStyle(
              color: Color(0xFF8899AA),
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          ...demoAccountPresets.map(_buildRolePresetButton),
        ],
      ),
    );
  }

  Widget _buildRolePresetButton(DemoAccountPreset preset) {
    final selected = preset.role == _selectedRole;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: _loading ? null : () => _applyPreset(preset),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? preset.accent.withValues(alpha: 0.12)
                : const Color(0xFF0A172B),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? preset.accent.withValues(alpha: 0.7)
                  : const Color(0xFF1A3A6E),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: preset.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(preset.icon, color: preset.accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${preset.label} Account',
                          style: TextStyle(
                            color: selected ? preset.accent : Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          selected ? 'SELECTED' : 'TAP TO USE',
                          style: TextStyle(
                            color: preset.accent,
                            fontSize: 10,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      preset.email,
                      style: const TextStyle(
                        color: Color(0xFFB8C7D8),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Password: ${preset.password}',
                      style: const TextStyle(
                        color: Color(0xFF8899AA),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF071428),
              border: Border.all(color: const Color(0xFF1A3A6E)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Color(0xFF4A9EFF), size: 16),
          ),
        ),
        const SizedBox(height: 24),
        const Text('Create Account',
            style: TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('Join Pothole Guard AI today',
            style: TextStyle(color: Color(0xFF8899AA), fontSize: 14)),
      ],
    );
  }

  Widget _buildPhotoUpload() {
    return Center(
      child: GestureDetector(
        onTap: _pickPhoto,
        child: Stack(
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: const Color(0xFF071428),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF4A9EFF), width: 2),
                image: _photoBytes != null
                    ? DecorationImage(
                        image: MemoryImage(_photoBytes!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: _photoBytes == null
                  ? const Icon(Icons.person_rounded,
                      color: Color(0xFF4A6699), size: 40)
                  : null,
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Color(0xFF4A9EFF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.camera_alt_rounded,
                    color: Colors.white, size: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool obscure = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: Color(0xFF8899AA), fontSize: 12, letterSpacing: 0.5)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color(0xFF4A6699), size: 20),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: const Color(0xFF071428),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF1A3A6E)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF1A3A6E)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: Color(0xFF4A9EFF), width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFFF4444)),
            ),
            contentPadding: const EdgeInsets.all(14),
          ),
        ),
      ],
    );
  }
}
