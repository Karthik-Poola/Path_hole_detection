import 'package:flutter/material.dart';
import '../models/demo_account_preset.dart';
import '../services/auth_service.dart';
import 'admin_screen.dart';
import 'home_screen.dart';
import 'owner_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _showPass = false;
  String? _error;
  String _selectedRole = 'user';
  late AnimationController _animCtrl;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..forward();
    _applyPreset(demoAccountForRole(_selectedRole), shouldRefresh: false);
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService().login(_emailCtrl.text, _passCtrl.text);
      if (!mounted) return;
      await _openRoleHome();
    } catch (e) {
      setState(() {
        _error = _loginErrorMessage(e);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _loginErrorMessage(Object error) {
    final message = error.toString().toLowerCase();
    if (message.contains('user-not-found')) {
      return 'Account not found. Create it from Sign Up first.';
    }
    if (message.contains('wrong-password') ||
        message.contains('invalid-credential') ||
        message.contains('invalid')) {
      return 'Invalid email or password';
    }
    return 'Login failed. Please try again.';
  }

  void _applyPreset(
    DemoAccountPreset preset, {
    bool shouldRefresh = true,
  }) {
    final update = () {
      _selectedRole = preset.role;
      _emailCtrl.text = preset.email;
      _passCtrl.text = preset.password;
      _error = null;
    };
    if (shouldRefresh) {
      setState(update);
    } else {
      update();
    }
  }

  Future<void> _loginWithPreset(DemoAccountPreset preset) async {
    _applyPreset(preset);
    await _login();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050D1A),
      body: SafeArea(
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut)),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  _buildHeader(),
                  const SizedBox(height: 40),
                  _buildForm(),
                  const SizedBox(height: 18),
                  _buildQuickLoginPanel(),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    _buildError(),
                  ],
                  const SizedBox(height: 24),
                  _buildLoginButton(),
                  const SizedBox(height: 20),
                  _buildSignupLink(),
                ],
              ),
            ),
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
        const SizedBox(height: 32),
        const Text('Welcome Back',
            style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Sign in to continue patrolling roads',
            style: TextStyle(color: Color(0xFF8899AA), fontSize: 14)),
      ],
    );
  }

  Widget _buildForm() {
    return Column(
      children: [
        _field(
          label: 'Email Address',
          controller: _emailCtrl,
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          validator: (v) => v!.isEmpty
              ? 'Email is required'
              : !v.contains('@')
                  ? 'Invalid email'
                  : null,
        ),
        const SizedBox(height: 16),
        _field(
          label: 'Password',
          controller: _passCtrl,
          icon: Icons.lock_outline_rounded,
          obscure: !_showPass,
          suffixIcon: GestureDetector(
            onTap: () => setState(() => _showPass = !_showPass),
            child: Icon(
              _showPass
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              color: const Color(0xFF4A6699),
              size: 20,
            ),
          ),
          validator: (v) => v!.isEmpty ? 'Password is required' : null,
        ),
      ],
    );
  }

  Widget _buildQuickLoginPanel() {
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
            'Quick Test Login',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Use the role buttons below to auto-fill and sign in instantly.',
            style: TextStyle(
              color: Color(0xFF8899AA),
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          ...demoAccountPresets.map(_buildPresetLoginButton),
        ],
      ),
    );
  }

  Widget _buildPresetLoginButton(DemoAccountPreset preset) {
    final selected = preset.role == _selectedRole;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: _loading ? null : () => _loginWithPreset(preset),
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
                          '${preset.label} Login',
                          style: TextStyle(
                            color: selected ? preset.accent : Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'TAP TO LOGIN',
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

  Widget _field({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool obscure = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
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

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFF4444).withValues(alpha: 0.1),
        border:
            Border.all(color: const Color(0xFFFF4444).withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: Color(0xFFFF4444), size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(_error!,
                style: const TextStyle(color: Color(0xFFFF4444), fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginButton() {
    return GestureDetector(
      onTap: _loading ? null : _login,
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
              : const Text('LOGIN',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3)),
        ),
      ),
    );
  }

  Widget _buildSignupLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text("Don't have an account?  ",
            style: TextStyle(color: Color(0xFF8899AA), fontSize: 13)),
        GestureDetector(
          onTap: () => Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (_) => SignupScreen())),
          child: const Text('Sign Up',
              style: TextStyle(
                  color: Color(0xFF4A9EFF),
                  fontSize: 13,
                  fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
