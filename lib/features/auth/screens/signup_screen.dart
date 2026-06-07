import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';

// ── State ──────────────────────────────────────────────────────────────────────
class _SignUpState {
  final bool isLoading;
  final String? errorMessage;
  const _SignUpState({this.isLoading = false, this.errorMessage});
  _SignUpState copyWith({bool? isLoading, String? errorMessage}) => _SignUpState(
        isLoading: isLoading ?? this.isLoading,
        errorMessage: errorMessage,
      );
}

class _SignUpNotifier extends StateNotifier<_SignUpState> {
  _SignUpNotifier() : super(const _SignUpState());

  Future<bool> createAccount({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      // 1. Create Firebase Auth user
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // 2. Update display name
      await credential.user?.updateDisplayName(fullName.trim());

      // 3. Save extra profile data to Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({
        'uid': credential.user!.uid,
        'fullName': fullName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'cravePoints': 0,
        'totalOrders': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });

      state = state.copyWith(isLoading: false);
      return true;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendlyError(e.code),
      );
      return false;
    }
  }

  String _friendlyError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'operation-not-allowed':
        return 'Email sign-up is not enabled. Contact support.';
      default:
        return 'Sign up failed. Please try again.';
    }
  }
}

final _signUpProvider =
    StateNotifierProvider.autoDispose<_SignUpNotifier, _SignUpState>(
  (ref) => _SignUpNotifier(),
);

// ── Screen ─────────────────────────────────────────────────────────────────────
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen>
    with SingleTickerProviderStateMixin {

  final _formKey              = GlobalKey<FormState>();
  final _nameController       = TextEditingController();
  final _emailController      = TextEditingController();
  final _phoneController      = TextEditingController();
  final _passwordController   = TextEditingController();

  bool _obscurePassword = true;
  bool _agreedToTerms   = false;

  // Focus nodes for keyboard next-action
  final _nameFocus     = FocusNode();
  final _emailFocus    = FocusNode();
  final _phoneFocus    = FocusNode();
  final _passwordFocus = FocusNode();

  late final AnimationController _fadeController;
  late final Animation<double>    _fadeAnim;
  late final Animation<Offset>    _slideAnim;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim  = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));

    Future.delayed(const Duration(milliseconds: 80), () {
      if (mounted) _fadeController.forward();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  // ── Submit ─────────────────────────────────────────────────────────────────
  Future<void> _onCreateAccount() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please agree to the Terms of Service.'),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final success = await ref.read(_signUpProvider.notifier).createAccount(
          fullName: _nameController.text,
          email: _emailController.text,
          phone: _phoneController.text,
          password: _passwordController.text,
        );
    if (success && mounted) context.go(AppRoutes.home);
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final signUpState = ref.watch(_signUpProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          // Ambient blobs
          _AmbientBlobs(),

          // Progress bar at the very top
          const Positioned(top: 0, left: 0, right: 0, child: _TopProgressBar()),

          SafeArea(
            child: Column(
              children: [
                _TopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.marginMobile),
                    child: FadeTransition(
                      opacity: _fadeAnim,
                      child: SlideTransition(
                        position: _slideAnim,
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: AppTheme.spaceXl),

                              // Header
                              _Header(),

                              const SizedBox(height: AppTheme.spaceXl),

                              // Full Name
                              _InputField(
                                controller: _nameController,
                                focusNode: _nameFocus,
                                nextFocus: _emailFocus,
                                label: 'Full Name',
                                hint: 'John Doe',
                                prefixIcon: Icons.person_outline_rounded,
                                keyboardType: TextInputType.name,
                                textCapitalization: TextCapitalization.words,
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Full name is required';
                                  }
                                  if (v.trim().length < 2) {
                                    return 'Name is too short';
                                  }
                                  return null;
                                },
                              ),

                              const SizedBox(height: AppTheme.spaceMd),

                              // Email
                              _InputField(
                                controller: _emailController,
                                focusNode: _emailFocus,
                                nextFocus: _phoneFocus,
                                label: 'Email',
                                hint: 'you@example.com',
                                prefixIcon: Icons.mail_outline_rounded,
                                keyboardType: TextInputType.emailAddress,
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Email is required';
                                  }
                                  final emailRegex = RegExp(
                                      r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$');
                                  if (!emailRegex.hasMatch(v.trim())) {
                                    return 'Enter a valid email address';
                                  }
                                  return null;
                                },
                              ),

                              const SizedBox(height: AppTheme.spaceMd),

                              // Phone
                              _InputField(
                                controller: _phoneController,
                                focusNode: _phoneFocus,
                                nextFocus: _passwordFocus,
                                label: 'Phone Number',
                                hint: '+234 800 000 0000',
                                prefixIcon: Icons.phone_iphone_rounded,
                                keyboardType: TextInputType.phone,
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Phone number is required';
                                  }
                                  if (v.trim().length < 7) {
                                    return 'Enter a valid phone number';
                                  }
                                  return null;
                                },
                              ),

                              const SizedBox(height: AppTheme.spaceMd),

                              // Password
                              _PasswordField(
                                controller: _passwordController,
                                focusNode: _passwordFocus,
                                obscure: _obscurePassword,
                                onToggle: () => setState(
                                    () => _obscurePassword = !_obscurePassword),
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Password is required';
                                  }
                                  if (v.length < 6) {
                                    return 'Minimum 6 characters';
                                  }
                                  return null;
                                },
                              ),

                              const SizedBox(height: AppTheme.spaceMd),

                              // Password strength indicator
                              _PasswordStrength(
                                  password: _passwordController.text),

                              const SizedBox(height: AppTheme.spaceLg),

                              // Terms checkbox
                              _TermsCheckbox(
                                value: _agreedToTerms,
                                onChanged: (v) =>
                                    setState(() => _agreedToTerms = v ?? false),
                              ),

                              const SizedBox(height: AppTheme.spaceLg),

                              // Error banner
                              if (signUpState.errorMessage != null)
                                _ErrorBanner(
                                    message: signUpState.errorMessage!),

                              // Create Account button
                              _CreateAccountButton(
                                isLoading: signUpState.isLoading,
                                onPressed: _onCreateAccount,
                              ),

                              const SizedBox(height: AppTheme.spaceLg),

                              // Already have account
                              _LogInLink(),

                              const SizedBox(height: AppTheme.spaceXl),

                              // Social divider
                              _OrDivider(),

                              const SizedBox(height: AppTheme.spaceLg),

                              // Social buttons
                              _SocialButtons(),

                              const SizedBox(height: AppTheme.spaceXl),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top gradient progress bar ──────────────────────────────────────────────────
class _TopProgressBar extends StatelessWidget {
  const _TopProgressBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 3,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryContainer,
            AppTheme.tertiary,
          ],
        ),
      ),
    );
  }
}

// ── Top bar with back button ───────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceSm,
        vertical: AppTheme.spaceXs,
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            color: AppTheme.onSurface,
            onPressed: () => context.go(AppRoutes.login),
          ),
          const Spacer(),
          Text(
            'Crave',
            style: AppTheme.headlineLgMobile.copyWith(
              color: AppTheme.primaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          // Balancing invisible widget
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

// ── Page header ────────────────────────────────────────────────────────────────
class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Create Account',
          textAlign: TextAlign.center,
          style: AppTheme.headlineLgMobile.copyWith(
            color: AppTheme.onSurface,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: AppTheme.spaceXs),
        Text(
          'Create your account to start ordering',
          textAlign: TextAlign.center,
          style: AppTheme.bodyMd.copyWith(color: AppTheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

// ── Reusable input field ───────────────────────────────────────────────────────
class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final FocusNode? nextFocus;
  final String label;
  final String hint;
  final IconData prefixIcon;
  final TextInputType keyboardType;
  final TextCapitalization textCapitalization;
  final String? Function(String?)? validator;

  const _InputField({
    required this.controller,
    required this.focusNode,
    this.nextFocus,
    required this.label,
    required this.hint,
    required this.prefixIcon,
    this.keyboardType = TextInputType.text,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      textInputAction:
          nextFocus != null ? TextInputAction.next : TextInputAction.done,
      onFieldSubmitted: (_) {
        if (nextFocus != null) {
          FocusScope.of(context).requestFocus(nextFocus);
        }
      },
      validator: validator,
      style: AppTheme.bodyLg.copyWith(color: AppTheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(prefixIcon, size: 20),
        labelStyle:
            AppTheme.bodyMd.copyWith(color: AppTheme.onSurfaceVariant),
      ),
    );
  }
}

// ── Password field with toggle ─────────────────────────────────────────────────
class _PasswordField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool obscure;
  final VoidCallback onToggle;
  final String? Function(String?)? validator;

  const _PasswordField({
    required this.controller,
    required this.focusNode,
    required this.obscure,
    required this.onToggle,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscure,
      textInputAction: TextInputAction.done,
      validator: validator,
      style: AppTheme.bodyLg.copyWith(color: AppTheme.onSurface),
      decoration: InputDecoration(
        labelText: 'Password',
        hintText: '••••••••',
        prefixIcon:
            const Icon(Icons.lock_outline_rounded, size: 20),
        suffixIcon: IconButton(
          icon: Icon(
            obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: AppTheme.onSurfaceVariant,
            size: 20,
          ),
          onPressed: onToggle,
        ),
        labelStyle:
            AppTheme.bodyMd.copyWith(color: AppTheme.onSurfaceVariant),
      ),
    );
  }
}

// ── Password strength bar ──────────────────────────────────────────────────────
class _PasswordStrength extends StatelessWidget {
  final String password;
  const _PasswordStrength({required this.password});

  // Returns 0–3 strength level
  int get _strength {
    if (password.isEmpty) return 0;
    int score = 0;
    if (password.length >= 8) score++;
    if (password.contains(RegExp(r'[A-Z]'))) score++;
    if (password.contains(RegExp(r'[0-9]'))) score++;
    if (password.contains(RegExp(r'[!@#\$%^&*]'))) score++;
    return score.clamp(0, 3);
  }

  Color get _color {
    switch (_strength) {
      case 1: return AppTheme.error;
      case 2: return const Color(0xFFF9A825);
      case 3: return AppTheme.tertiary;
      default: return AppTheme.surfaceContainerHigh;
    }
  }

  String get _label {
    switch (_strength) {
      case 1: return 'Weak';
      case 2: return 'Fair';
      case 3: return 'Strong';
      default: return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 3-segment bar
        Row(
          children: List.generate(3, (i) {
            final filled = i < _strength;
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 4,
                margin: EdgeInsets.only(right: i < 2 ? 4 : 0),
                decoration: BoxDecoration(
                  borderRadius:
                      BorderRadius.circular(AppTheme.radiusFull),
                  color: filled
                      ? _color
                      : AppTheme.surfaceContainerHigh,
                ),
              ),
            );
          }),
        ),
        if (_label.isNotEmpty) ...[
          const SizedBox(height: AppTheme.spaceXs),
          Text(
            _label,
            style: AppTheme.labelSm.copyWith(color: _color),
          ),
        ],
      ],
    );
  }
}

// ── Terms & Privacy checkbox ───────────────────────────────────────────────────
class _TermsCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool?> onChanged;
  const _TermsCheckbox({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: value,
            onChanged: onChanged,
            activeColor: AppTheme.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            side: const BorderSide(color: AppTheme.outline, width: 1.5),
          ),
        ),
        const SizedBox(width: AppTheme.spaceMd),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: AppTheme.bodyMd
                  .copyWith(color: AppTheme.onSurfaceVariant),
              children: [
                const TextSpan(text: 'I agree to the '),
                TextSpan(
                  text: 'Terms of Service',
                  style: AppTheme.bodyMd.copyWith(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                  recognizer: TapGestureRecognizer()
                    ..onTap = () {
                      // TODO: open Terms of Service URL
                    },
                ),
                const TextSpan(text: ' and '),
                TextSpan(
                  text: 'Privacy Policy',
                  style: AppTheme.bodyMd.copyWith(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                  recognizer: TapGestureRecognizer()
                    ..onTap = () {
                      // TODO: open Privacy Policy URL
                    },
                ),
                const TextSpan(text: '.'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Error banner ───────────────────────────────────────────────────────────────
class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceSm,
      ),
      decoration: BoxDecoration(
        color: AppTheme.errorContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppTheme.error, size: 18),
          const SizedBox(width: AppTheme.spaceSm),
          Expanded(
            child: Text(message,
                style: AppTheme.bodyMd
                    .copyWith(color: AppTheme.onErrorContainer)),
          ),
        ],
      ),
    );
  }
}

// ── Create Account button ──────────────────────────────────────────────────────
class _CreateAccountButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPressed;
  const _CreateAccountButton(
      {required this.isLoading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryContainer,
          foregroundColor: AppTheme.onPrimary,
          shape: const StadiumBorder(),
          elevation: 0,
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppTheme.onPrimary,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Create Account',
                    style: AppTheme.titleMd
                        .copyWith(color: AppTheme.onPrimary),
                  ),
                  const SizedBox(width: AppTheme.spaceSm),
                  const Icon(Icons.arrow_forward_rounded,
                      size: 20, color: AppTheme.onPrimary),
                ],
              ),
      ),
    );
  }
}

// ── Already have account link ──────────────────────────────────────────────────
class _LogInLink extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Already have an account? ',
          style: AppTheme.bodyMd.copyWith(color: AppTheme.onSurfaceVariant),
        ),
        GestureDetector(
          onTap: () => context.go(AppRoutes.login),
          child: Text(
            'Log In',
            style: AppTheme.bodyMd.copyWith(
              color: AppTheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

// ── OR divider ─────────────────────────────────────────────────────────────────
class _OrDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Divider(
              color: AppTheme.outlineVariant.withAlpha(76)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spaceMd),
          child: Text(
            'OR SIGN UP WITH',
            style: AppTheme.labelSm.copyWith(
              color: AppTheme.onSurfaceVariant,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Expanded(
          child: Divider(
              color: AppTheme.outlineVariant.withAlpha(76)),
        ),
      ],
    );
  }
}

// ── Social buttons ─────────────────────────────────────────────────────────────
class _SocialButtons extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SocialButton(
            label: 'Google',
            icon: Icons.g_mobiledata_rounded,
            iconColor: const Color(0xFFEA4335),
          ),
        ),
        const SizedBox(width: AppTheme.spaceMd),
        Expanded(
          child: _SocialButton(
            label: 'Facebook',
            icon: Icons.facebook_rounded,
            iconColor: const Color(0xFF1877F2),
          ),
        ),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  const _SocialButton(
      {required this.label,
      required this.icon,
      required this.iconColor});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () {},
      icon: Icon(icon, color: iconColor, size: 22),
      label: Text(label,
          style: AppTheme.labelLg.copyWith(color: AppTheme.onSurface)),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        backgroundColor: AppTheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        ),
        side: const BorderSide(color: AppTheme.outlineVariant),
      ),
    );
  }
}

// ── Ambient blobs ──────────────────────────────────────────────────────────────
class _AmbientBlobs extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(children: [
        // Top-right warm blob
        Positioned(
          top: -60,
          right: -60,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.primaryContainer.withAlpha(20),
            ),
          ),
        ),
        // Bottom-left cool blob
        Positioned(
          bottom: -40,
          left: -40,
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.tertiary.withAlpha(13),
            ),
          ),
        ),
      ]),
    );
  }
}