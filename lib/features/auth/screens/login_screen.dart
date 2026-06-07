import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';

// ── Auth provider (handles login logic) ───────────────────────────────────────
final _loginProvider =
    StateNotifierProvider.autoDispose<_LoginNotifier, _LoginState>(
  (ref) => _LoginNotifier(),
);

class _LoginState {
  final bool isLoading;
  final String? errorMessage;
  const _LoginState({this.isLoading = false, this.errorMessage});
  _LoginState copyWith({bool? isLoading, String? errorMessage}) => _LoginState(
        isLoading: isLoading ?? this.isLoading,
        errorMessage: errorMessage,
      );
}

class _LoginNotifier extends StateNotifier<_LoginState> {
  _LoginNotifier() : super(const _LoginState());

  Future<bool> signInWithEmail(String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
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

  Future<void> sendPasswordReset(String email) async {
    if (email.trim().isEmpty) return;
    await FirebaseAuth.instance
        .sendPasswordResetEmail(email: email.trim());
  }

  String _friendlyError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return 'Login failed. Please try again.';
    }
  }
}

// ── Screen ─────────────────────────────────────────────────────────────────────
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {

  final _formKey = GlobalKey<FormState>();
  final _emailController    = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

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
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));

    // Slight delay so the page transition finishes first
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _fadeController.forward();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ── Actions ────────────────────────────────────────────────────────────────
  Future<void> _onLogin() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final success = await ref
        .read(_loginProvider.notifier)
        .signInWithEmail(_emailController.text, _passwordController.text);
    if (success && mounted) context.go(AppRoutes.home);
  }

  void _onForgotPassword() {
    final email = _emailController.text.trim();
    showDialog(
      context: context,
      builder: (_) => _ForgotPasswordDialog(prefillEmail: email),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(_loginProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          _AmbientBlobs(),
          SafeArea(
            child: Column(
              children: [
                _TopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.marginMobile,
                    ),
                    child: FadeTransition(
                      opacity: _fadeAnim,
                      child: SlideTransition(
                        position: _slideAnim,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: AppTheme.spaceLg),

                            // Hero image card
                            _HeroCard(),

                            const SizedBox(height: AppTheme.spaceLg),

                            // Welcome text
                            _WelcomeText(),

                            const SizedBox(height: AppTheme.spaceXl),

                            // Form
                            Form(
                              key: _formKey,
                              child: Column(
                                children: [
                                  // Email field
                                  _InputField(
                                    controller: _emailController,
                                    label: 'Email address',
                                    hint: 'you@example.com',
                                    prefixIcon: Icons.mail_outline_rounded,
                                    keyboardType: TextInputType.emailAddress,
                                    validator: (v) {
                                      if (v == null || v.trim().isEmpty) {
                                        return 'Email is required';
                                      }
                                      if (!v.contains('@')) {
                                        return 'Enter a valid email';
                                      }
                                      return null;
                                    },
                                  ),

                                  const SizedBox(height: AppTheme.spaceMd),

                                  // Password field
                                  _InputField(
                                    controller: _passwordController,
                                    label: 'Password',
                                    hint: '••••••••',
                                    prefixIcon: Icons.lock_outline_rounded,
                                    obscureText: _obscurePassword,
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        color: AppTheme.onSurfaceVariant,
                                        size: 20,
                                      ),
                                      onPressed: () => setState(
                                          () => _obscurePassword = !_obscurePassword),
                                    ),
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

                                  // Forgot password
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: _onForgotPassword,
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: AppTheme.spaceXs,
                                        ),
                                        foregroundColor: AppTheme.primary,
                                      ),
                                      child: Text(
                                        'Forgot Password?',
                                        style: AppTheme.labelLg.copyWith(
                                            color: AppTheme.primary),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: AppTheme.spaceSm),

                                  // Error message
                                  if (loginState.errorMessage != null)
                                    _ErrorBanner(
                                        message: loginState.errorMessage!),

                                  // Login button
                                  _LoginButton(
                                    isLoading: loginState.isLoading,
                                    onPressed: _onLogin,
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: AppTheme.spaceXl),

                            // Social divider
                            _OrDivider(),

                            const SizedBox(height: AppTheme.spaceLg),

                            // Social buttons
                            _SocialButtons(),

                            const SizedBox(height: AppTheme.spaceXl),

                            // Sign up link
                            _SignUpLink(),

                            const SizedBox(height: AppTheme.spaceXl),
                          ],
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

// ── Top bar: Crave wordmark + icon ─────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.marginMobile,
        vertical: AppTheme.spaceMd,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Crave',
            style: AppTheme.headlineLgMobile.copyWith(
              color: AppTheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Icon(Icons.restaurant_rounded, color: AppTheme.primary, size: 24),
        ],
      ),
    );
  }
}

// ── Hero food image card ───────────────────────────────────────────────────────
class _HeroCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        color: AppTheme.surfaceContainer,
        boxShadow: AppTheme.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Gradient placeholder (replace with real image later)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFF8C42), Color(0xFFA04100)],
              ),
            ),
          ),
          // Overlay icons to suggest food imagery
          Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.local_pizza_rounded,
                    size: 48, color: Colors.white54),
                SizedBox(width: 16),
                Icon(Icons.ramen_dining_rounded,
                    size: 56, color: Colors.white70),
                SizedBox(width: 16),
                Icon(Icons.lunch_dining_rounded,
                    size: 48, color: Colors.white54),
              ],
            ),
          ),
          // Subtle dark gradient at bottom
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              height: 60,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0x66000000), Colors.transparent],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Welcome text ───────────────────────────────────────────────────────────────
class _WelcomeText extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Welcome Back',
          textAlign: TextAlign.center,
          style: AppTheme.headlineLgMobile.copyWith(
            color: AppTheme.onSurface,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: AppTheme.spaceXs),
        Text(
          'Log in to satisfy your cravings today.',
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
  final String label;
  final String hint;
  final IconData prefixIcon;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;

  const _InputField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.prefixIcon,
    this.obscureText = false,
    this.suffixIcon,
    this.keyboardType = TextInputType.text,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      style: AppTheme.bodyLg.copyWith(color: AppTheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(prefixIcon, size: 20),
        suffixIcon: suffixIcon,
        labelStyle: AppTheme.bodyMd.copyWith(
          color: AppTheme.onSurfaceVariant,
        ),
      ),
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
            child: Text(
              message,
              style: AppTheme.bodyMd.copyWith(color: AppTheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Login button ───────────────────────────────────────────────────────────────
class _LoginButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPressed;
  const _LoginButton({required this.isLoading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppTheme.onPrimary,
                ),
              )
            : Text(
                'Login',
                style: AppTheme.titleMd.copyWith(color: AppTheme.onPrimary),
              ),
      ),
    );
  }
}

// ── OR divider ─────────────────────────────────────────────────────────────────
class _OrDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppTheme.outlineVariant)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceMd),
          child: Text(
            'OR CONTINUE WITH',
            style: AppTheme.labelSm.copyWith(
              color: AppTheme.onSurfaceVariant,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const Expanded(child: Divider(color: AppTheme.outlineVariant)),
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
        Expanded(child: _SocialButton(label: 'Google', icon: Icons.g_mobiledata_rounded, iconColor: const Color(0xFFEA4335))),
        const SizedBox(width: AppTheme.spaceMd),
        Expanded(child: _SocialButton(label: 'Facebook', icon: Icons.facebook_rounded, iconColor: const Color(0xFF1877F2))),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  const _SocialButton({required this.label, required this.icon, required this.iconColor});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () {},
      icon: Icon(icon, color: iconColor, size: 22),
      label: Text(label,
          style: AppTheme.labelLg.copyWith(color: AppTheme.onSurface)),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        ),
        side: const BorderSide(color: AppTheme.outlineVariant),
      ),
    );
  }
}

// ── Sign up link ───────────────────────────────────────────────────────────────
class _SignUpLink extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'New to Crave? ',
          style: AppTheme.bodyMd.copyWith(color: AppTheme.onSurfaceVariant),
        ),
        GestureDetector(
          onTap: () => context.go(AppRoutes.signup),
          child: Text(
            'Sign Up',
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

// ── Forgot password dialog ─────────────────────────────────────────────────────
class _ForgotPasswordDialog extends ConsumerStatefulWidget {
  final String prefillEmail;
  const _ForgotPasswordDialog({required this.prefillEmail});

  @override
  ConsumerState<_ForgotPasswordDialog> createState() =>
      _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState
    extends ConsumerState<_ForgotPasswordDialog> {
  late final TextEditingController _ctrl;
  bool _sent = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.prefillEmail);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_ctrl.text.trim().isEmpty) return;
    setState(() => _loading = true);
    await ref
        .read(_loginProvider.notifier)
        .sendPasswordReset(_ctrl.text);
    setState(() { _loading = false; _sent = true; });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
      title: Text('Reset Password',
          style: AppTheme.titleLg.copyWith(color: AppTheme.onSurface)),
      content: _sent
          ? Row(children: [
              const Icon(Icons.check_circle_rounded,
                  color: AppTheme.tertiary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Reset link sent! Check your inbox.',
                    style: AppTheme.bodyMd),
              ),
            ])
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Enter your email and we\'ll send a reset link.',
                  style: AppTheme.bodyMd
                      .copyWith(color: AppTheme.onSurfaceVariant),
                ),
                const SizedBox(height: AppTheme.spaceMd),
                TextFormField(
                  controller: _ctrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    prefixIcon:
                        Icon(Icons.mail_outline_rounded, size: 20),
                  ),
                ),
              ],
            ),
      actions: _sent
          ? [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              )
            ]
          : [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel',
                    style: AppTheme.labelLg
                        .copyWith(color: AppTheme.secondary)),
              ),
              ElevatedButton(
                onPressed: _loading ? null : _send,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(80, 40),
                ),
                child: _loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppTheme.onPrimary),
                      )
                    : const Text('Send Link'),
              ),
            ],
    );
  }
}

// ── Ambient blobs ──────────────────────────────────────────────────────────────
class _AmbientBlobs extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(children: [
        Positioned(
          bottom: -80, left: -80,
          child: Container(
            width: 240, height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.primary.withAlpha(13),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.of(context).size.height * 0.25, right: -60,
          child: Container(
            width: 180, height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.primary.withAlpha(13),
            ),
          ),
        ),
      ]),
    );
  }
}