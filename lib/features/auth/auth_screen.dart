import 'package:flutter/material.dart';
import '../../core/models/app_user.dart';
import '../../core/services/emergency_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/shared_widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.service,
    required this.onAuthenticated,
  });

  final EmergencyService service;
  final VoidCallback onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idController = TextEditingController(text: 'FUW/SCI/21/0482');
  final _passwordController = TextEditingController(text: '••••••••');
  final _fullNameController = TextEditingController();
  final _departmentController = TextEditingController();

  bool _showAuthForm = false;
  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  UserRole _selectedRole = UserRole.student;
  String? _errorMessage;

  @override
  void dispose() {
    _idController.dispose();
    _passwordController.dispose();
    _fullNameController.dispose();
    _departmentController.dispose();
    super.dispose();
  }

  Future<void> _handleQuickEmergencyEntry() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await widget.service.signIn(
        idNumber: _idController.text.trim().isEmpty
            ? 'FUW/SCI/21/0482'
            : _idController.text.trim(),
        password: 'quick-sos-session',
      );
      if (mounted) widget.onAuthenticated();
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Unable to start emergency session.');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleSubmitForm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      if (_isRegisterMode) {
        await widget.service.register(
          fullName: _fullNameController.text,
          idNumber: _idController.text,
          department: _departmentController.text,
          role: _selectedRole,
          password: _passwordController.text,
        );
      } else {
        await widget.service.signIn(
          idNumber: _idController.text,
          password: _passwordController.text,
        );
      }
      if (mounted) widget.onAuthenticated();
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Authentication failed. Check your ID and password.');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          child: _showAuthForm ? _buildAuthFormView() : _buildWelcomeHeroView(),
        ),
      ),
    );
  }

  Widget _buildWelcomeHeroView() {
    final palette = AppPalette.of(context);
    return Padding(
      key: const ValueKey('welcome_hero'),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        children: [
          const Spacer(flex: 2),
          const FuwCrestBadge(size: 108),
          const SizedBox(height: 24),
          Text(
            'FEDERAL UNIVERSITY WUKARI',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.2,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'CAMPUS EMERGENCY\nRESPONSE',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w800,
              height: 1.18,
              letterSpacing: -0.4,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Instant SOS dispatch, live security tracking,\nand direct campus medical & fire support.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMd.copyWith(color: palette.textSecondary),
          ),
          const Spacer(flex: 3),
          if (_errorMessage != null) ...[
            Text(
              _errorMessage!,
              style: const TextStyle(color: AppColors.crimson, fontSize: 13),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _handleQuickEmergencyEntry,
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.primaryActionBg,
                foregroundColor: palette.primaryActionFg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isSubmitting
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: palette.primaryActionFg,
                      ),
                    )
                  : const Text(
                      'TAP TO REPORT EMERGENCY',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: _isSubmitting
                ? null
                : () => setState(() {
                      _showAuthForm = true;
                      _isRegisterMode = false;
                    }),
            child: Text(
              'Login with Matric No. / Staff ID',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildAuthFormView() {
    return SingleChildScrollView(
      key: const ValueKey('auth_form'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() {
                  _showAuthForm = false;
                  _errorMessage = null;
                }),
                icon: const Icon(Icons.arrow_back_rounded, color: AppColors.navy),
              ),
              const SizedBox(width: 4),
              Text(
                _isRegisterMode ? 'Campus Account Registration' : 'Campus Sign In',
                style: AppTypography.headlineSm,
              ),
            ],
          ),
          const SizedBox(height: 16),
          FuwCard(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const FuwCrestBadge(size: 46),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'FUW Verified Portal',
                              style: AppTypography.titleLg,
                            ),
                            Text(
                              _isRegisterMode
                                  ? 'Register with your university ID'
                                  : 'Sign in with Matric No. or Staff ID',
                              style: AppTypography.bodySm,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (_isRegisterMode) ...[
                    TextFormField(
                      controller: _fullNameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        hintText: 'e.g. Ejeh Stephen',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Enter your full name' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _departmentController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Department / Unit',
                        hintText: 'e.g. Computer Science',
                        prefixIcon: Icon(Icons.apartment_rounded),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Enter your department' : null,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<UserRole>(
                      initialValue: _selectedRole,
                      decoration: const InputDecoration(
                        labelText: 'Campus Role',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      items: UserRole.values
                          .map((role) => DropdownMenuItem(
                                value: role,
                                child: Text(role.label),
                              ))
                          .toList(),
                      onChanged: (role) {
                        if (role != null) setState(() => _selectedRole = role);
                      },
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextFormField(
                    controller: _idController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Matriculation No. / Staff ID',
                      hintText: 'e.g. FUW/SCI/21/0482',
                      prefixIcon: Icon(Icons.credit_card_rounded),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 4) ? 'Enter a valid FUW ID' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _obscurePassword = !_obscurePassword),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (v) =>
                        (v == null || v.length < 4) ? 'Enter at least 4 characters' : null,
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.crimsonSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: AppColors.crimson,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : _handleSubmitForm,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_isRegisterMode ? 'Create Verified Account' : 'Sign In'),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => setState(() {
                              _isRegisterMode = !_isRegisterMode;
                              _errorMessage = null;
                            }),
                    child: Text(
                      _isRegisterMode
                          ? 'Already registered? Sign In'
                          : 'New student or staff? Register ID',
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
