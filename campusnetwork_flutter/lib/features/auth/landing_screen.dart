import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/motion/liquid_motion.dart';
import '../../core/motion/motion.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/university/university_provider.dart';
import '../../core/widgets/action_button.dart';
import '../../core/widgets/cn_avatar.dart';
import '../../core/widgets/form_templates.dart';
import '../../core/widgets/morphism_widgets.dart';
import 'auth_provider.dart';

const _heroSlides = [
  'assets/images/bg.webp',
  'assets/images/bgg.webp',
  'assets/images/bggg.webp',
  'assets/images/bgggg.webp',
];

/// Website-Faithful Mobile Landing Screen (shown ONLY to unauthenticated users).
class LandingScreen extends ConsumerStatefulWidget {
  const LandingScreen({super.key});

  @override
  ConsumerState<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends ConsumerState<LandingScreen> {
  int _idx = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() => _idx = (_idx + 1) % _heroSlides.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cn = context.cn;
    final uni = ref.watch(activeUniversityProvider);
    final isAtbu = uni.code == 'atbu';
    final overlayColor = switch (uni.code) {
      'fuhsa' => const Color(0xB83E3239),
      'sazu' => const Color(0xB8051F20),
      _ => const Color(0x990A0D16),
    };

    return Scaffold(
      backgroundColor: cn.bg,
      body: Column(
        children: [
          // Top cross-fading campus hero
          Expanded(
            flex: 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 650),
                  child: Image.asset(
                    _heroSlides[_idx],
                    key: ValueKey(_idx),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                ),
                Container(
                  color: overlayColor,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.only(bottom: 24, left: 20, right: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const BrandMark(size: 66),
                      const SizedBox(height: 12),
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, letterSpacing: -0.4),
                          children: [
                            const TextSpan(text: 'Campus', style: TextStyle(color: Colors.white)),
                            TextSpan(
                              text: 'Network',
                              style: TextStyle(color: isAtbu ? cn.success : uni.accentLight),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.34),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                        ),
                        child: Text(
                          uni.name,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Switch University pill at top-right
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 10,
                  right: 14,
                  child: LiquidTap(
                    onTap: () => context.go('/choose-university'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.42),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.swap_horiz_rounded, size: 15, color: isAtbu ? Colors.white : uni.accentLight),
                          const SizedBox(width: 5),
                          Text(
                            '${uni.shortName} · Switch',
                            style: const TextStyle(color: Colors.white, fontSize: 11.8, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Curved Theme-Aware Sheet
          Expanded(
            flex: 6,
            child: Transform.translate(
              offset: const Offset(0, -28),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(26, 28, 26, 16),
                decoration: BoxDecoration(
                  color: cn.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
                  border: Border(top: BorderSide(color: cn.borderBright)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      children: [
                        Text(
                          'Your Campus.\nYour Community.\nYour Connection.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900, height: 1.18, color: cn.textPrimary),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          uni.tagline,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: cn.textMuted, fontSize: 14, height: 1.5),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        if (isAtbu)
                          ForestPillButton(
                            label: 'Log In',
                            onTap: () => showAuthSheet(context, initialRegister: false),
                          )
                        else
                          LiquidTap(
                            onTap: () => showAuthSheet(context, initialRegister: false),
                            child: Container(
                              width: double.infinity,
                              height: 52,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [uni.primary, uni.accent],
                                ),
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: [
                                  BoxShadow(
                                    color: uni.accent.withValues(alpha: 0.36),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'Log In',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15.5),
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        LiquidTap(
                          onTap: () => showAuthSheet(context, initialRegister: true),
                          child: Container(
                            width: double.infinity,
                            height: 50,
                            decoration: BoxDecoration(
                              color: cn.surfaceHigh,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: cn.borderBright),
                            ),
                            alignment: Alignment.center,
                            child: Text('Sign Up', style: TextStyle(color: cn.textPrimary, fontWeight: FontWeight.w800, fontSize: 15)),
                          ),
                        ),
                        const SizedBox(height: 8),
                        LiquidTap(
                          onTap: () {
                            ref.read(authProvider.notifier).enterAsGuest();
                            context.go('/feed');
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Continue as Guest',
                                  style: TextStyle(color: isAtbu ? cn.success : cn.accent, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(width: 4),
                                Icon(Icons.chevron_right_rounded, size: 18, color: isAtbu ? cn.success : cn.accent),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Curved Organic Green Login, Sign Up & 3-Step Forgot Password Sheet
/// matching the user's "Welcome Back" botanical green reference.
Future<void> showAuthSheet(BuildContext context, {bool initialRegister = false}) {
  return showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AuthModalSheet(initialRegister: initialRegister),
  );
}

enum _AuthMode { login, register, forgotEmail, forgotCode, forgotReset }

class _AuthModalSheet extends ConsumerStatefulWidget {
  const _AuthModalSheet({required this.initialRegister});
  final bool initialRegister;

  @override
  ConsumerState<_AuthModalSheet> createState() => _AuthModalSheetState();
}

class _AuthModalSheetState extends ConsumerState<_AuthModalSheet> {
  late _AuthMode _mode;
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _user = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirmPass = TextEditingController();
  final _code = TextEditingController();
  String _resetToken = '';

  bool _rememberMe = true;
  bool _obscure = true;
  bool _busy = false;
  String? _error;
  String? _userError;
  String? _passError;
  int _shakeTrigger = 0;
  String? _info;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialRegister ? _AuthMode.register : _AuthMode.login;
  }

  @override
  void dispose() {
    for (final c in [_first, _last, _user, _email, _pass, _confirmPass, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _userError = null;
      _passError = null;
      _info = null;
      _busy = true;
    });
    try {
      final auth = ref.read(authProvider.notifier);
      final api = ref.read(apiClientProvider);

      if (_mode == _AuthMode.register) {
        if (_first.text.trim().isEmpty ||
            _last.text.trim().isEmpty ||
            _user.text.trim().isEmpty ||
            _email.text.trim().isEmpty ||
            _pass.text.length < 8) {
          throw Exception('Fill in all fields (password min 8 characters).');
        }
        if (_pass.text != _confirmPass.text) {
          throw Exception('Passwords do not match.');
        }
        await auth.register(
          firstName: _first.text.trim(),
          lastName: _last.text.trim(),
          username: _user.text.trim().replaceFirst('@', ''),
          email: _email.text.trim(),
          password: _pass.text,
          confirmPassword: _confirmPass.text,
        );
        if (mounted) {
          Navigator.of(context).pop();
          context.go('/feed');
        }
      } else if (_mode == _AuthMode.login) {
        if (_user.text.trim().isEmpty) {
          setState(() {
            _userError = 'Please enter your username, email, or phone number.';
            _shakeTrigger++;
          });
          return;
        }
        if (_pass.text.isEmpty) {
          setState(() {
            _passError = 'Please enter your password.';
            _shakeTrigger++;
          });
          return;
        }
        await auth.login(_user.text.trim(), _pass.text);
        if (mounted) {
          Navigator.of(context).pop();
          context.go('/feed');
        }
      } else if (_mode == _AuthMode.forgotEmail) {
        if (_email.text.trim().isEmpty) throw Exception('Enter your registered email address.');
        final res = await api.dio.post('/auth/forgot-password/', data: {'email': _email.text.trim()});
        setState(() {
          _info = (res.data['detail'] ?? 'Check your email for the 6-digit reset code.').toString();
          _mode = _AuthMode.forgotCode;
        });
      } else if (_mode == _AuthMode.forgotCode) {
        if (_code.text.trim().length < 4) throw Exception('Enter the 6-digit code sent to your email.');
        final res = await api.dio.post('/auth/verify-reset-code/', data: {
          'email': _email.text.trim(),
          'code': _code.text.trim(),
        });
        _resetToken = (res.data['token'] ?? '').toString();
        setState(() {
          _pass.clear();
          _confirmPass.clear();
          _info = 'Code verified! Choose your new password.';
          _mode = _AuthMode.forgotReset;
        });
      } else if (_mode == _AuthMode.forgotReset) {
        if (_pass.text.length < 8) throw Exception('Password must be at least 8 characters.');
        if (_pass.text != _confirmPass.text) throw Exception('Passwords do not match.');
        await api.dio.post('/auth/reset-password/', data: {
          'token': _resetToken,
          'new_password': _pass.text,
          'confirm_password': _confirmPass.text,
        });
        setState(() {
          _pass.clear();
          _confirmPass.clear();
          _info = 'Password reset! Sign in with your new password.';
          _mode = _AuthMode.login;
        });
      }
    } catch (e) {
      final parsed = parseDetailedApiError(e);
      setState(() {
        _shakeTrigger++;
        if (_mode == _AuthMode.login && parsed.field == 'username') {
          _userError = parsed.message;
        } else if (_mode == _AuthMode.login && parsed.field == 'password') {
          _passError = parsed.message;
        } else {
          _error = parsed.message;
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cn = context.cn;
    final uni = ref.watch(activeUniversityProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final title = switch (_mode) {
      _AuthMode.login => 'Welcome Back',
      _AuthMode.register => 'Create Account',
      _AuthMode.forgotEmail => 'Forgot Password',
      _AuthMode.forgotCode => 'Verify Code',
      _AuthMode.forgotReset => 'New Password',
    };
    final subtitle = switch (_mode) {
      _AuthMode.login => 'Login to your ${uni.shortName} account',
      _AuthMode.register => 'Join ${uni.shortName} students on CampusNetwork',
      _AuthMode.forgotEmail => 'Enter your email for a 6-digit reset code',
      _AuthMode.forgotCode => 'Enter the code sent to ${_email.text.trim()}',
      _AuthMode.forgotReset => 'Choose and confirm your new password',
    };
    final ctaLabel = switch (_mode) {
      _AuthMode.login => 'Sign In',
      _AuthMode.register => 'Sign Up',
      _AuthMode.forgotEmail => 'Send Reset Code',
      _AuthMode.forgotCode => 'Verify Code',
      _AuthMode.forgotReset => 'Reset Password',
    };

    // §4 Sign-In redesign (matches "Sign In" reference: dark avatar header + scooped notch sheet)
    if (_mode == _AuthMode.login) {
      return _buildSignInNotchedSheet(context, cn: cn, uni: uni, bottomInset: bottomInset);
    }

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: CurvedGreenFormSheet(
        title: title,
        subtitle: subtitle,
        headerHeight: _mode == _AuthMode.register ? 116 : 144,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: cn.dangerSoft, borderRadius: BorderRadius.circular(12)),
                child: Text(_error!, style: TextStyle(color: cn.danger, fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            if (_info != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: cn.successSoft, borderRadius: BorderRadius.circular(12)),
                child: Text(_info!, style: TextStyle(color: cn.success, fontWeight: FontWeight.w700, fontSize: 13)),
              ),

            if (_mode == _AuthMode.register) ...[
              Row(
                children: [
                  Expanded(child: SageInputField(controller: _first, hint: 'First Name', icon: Icons.person_outline_rounded)),
                  const SizedBox(width: 10),
                  Expanded(child: SageInputField(controller: _last, hint: 'Last Name', icon: Icons.person_outline_rounded)),
                ],
              ),
              const SizedBox(height: 11),
              SageInputField(controller: _user, hint: 'Username', icon: Icons.alternate_email_rounded),
              const SizedBox(height: 11),
              SageInputField(
                controller: _email,
                hint: 'Email Address',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 11),
              SageInputField(
                controller: _pass,
                hint: 'Password (min 8 chars)',
                icon: Icons.lock_outline_rounded,
                obscureText: _obscure,
                suffix: IconButton(
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              const SizedBox(height: 11),
              SageInputField(
                controller: _confirmPass,
                hint: 'Confirm Password',
                icon: Icons.lock_outline_rounded,
                obscureText: _obscure,
              ),
            ] else if (_mode == _AuthMode.login) ...[
              CnShake(
                trigger: _shakeTrigger,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SageInputField(
                      controller: _user,
                      hint: 'Username, Email or Phone',
                      icon: Icons.person_rounded,
                    ),
                    CnExpand(
                      expanded: _userError != null,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6, left: 6),
                        child: Text(
                          _userError ?? '',
                          style: TextStyle(color: cn.danger, fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SageInputField(
                      controller: _pass,
                      hint: 'Password',
                      icon: Icons.lock_rounded,
                      obscureText: _obscure,
                      suffix: IconButton(
                        icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    CnExpand(
                      expanded: _passError != null,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6, left: 6),
                        child: Text(
                          _passError ?? '',
                          style: TextStyle(color: cn.danger, fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _rememberMe = !_rememberMe),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _rememberMe ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          size: 18,
                          color: const Color(0xFF2E6B47),
                        ),
                        const SizedBox(width: 6),
                        Text('Remember Me', style: TextStyle(color: cn.textMuted, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() {
                      _error = null;
                      _info = null;
                      _mode = _AuthMode.forgotEmail;
                    }),
                    child: const Text(
                      'Forgot Password ?',
                      style: TextStyle(color: Color(0xFF2E6B47), fontWeight: FontWeight.w800, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ] else if (_mode == _AuthMode.forgotEmail) ...[
              SageInputField(
                controller: _email,
                hint: 'Registered Email',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
              ),
            ] else if (_mode == _AuthMode.forgotCode) ...[
              SageInputField(
                controller: _code,
                hint: '6-digit verification code',
                icon: Icons.pin_outlined,
                keyboardType: TextInputType.number,
              ),
            ] else if (_mode == _AuthMode.forgotReset) ...[
              SageInputField(controller: _pass, hint: 'New Password (min 8 chars)', icon: Icons.lock_outline_rounded, obscureText: _obscure),
              const SizedBox(height: 11),
              SageInputField(controller: _confirmPass, hint: 'Confirm New Password', icon: Icons.lock_outline_rounded, obscureText: _obscure),
            ],

            const SizedBox(height: 20),
            ForestPillButton(
              label: _busy ? 'Please wait...' : ctaLabel,
              onTap: _busy ? null : _submit,
            ),

            if (_mode == _AuthMode.register) ...[
              const SizedBox(height: 12),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: TextStyle(color: cn.textMuted, fontSize: 11.5, height: 1.5),
                  children: [
                    const TextSpan(text: 'By signing up, you agree to our '),
                    TextSpan(
                      text: 'Privacy Policy',
                      style: const TextStyle(color: Color(0xFF2E6B47), decoration: TextDecoration.underline, fontWeight: FontWeight.w700),
                      recognizer: TapGestureRecognizer()
                        ..onTap = () {
                          Navigator.of(context).pop();
                          context.push('/about');
                        },
                    ),
                    const TextSpan(text: ' & '),
                    TextSpan(
                      text: 'Terms',
                      style: const TextStyle(color: Color(0xFF2E6B47), decoration: TextDecoration.underline, fontWeight: FontWeight.w700),
                      recognizer: TapGestureRecognizer()
                        ..onTap = () {
                          Navigator.of(context).pop();
                          context.push('/about');
                        },
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            LiquidTap(
              onTap: () => setState(() {
                _error = null;
                _info = null;
                _mode = _mode == _AuthMode.login ? _AuthMode.register : _AuthMode.login;
              }),
              child: Text.rich(
                TextSpan(
                  style: TextStyle(color: cn.textMuted, fontSize: 13.5),
                  children: [
                    TextSpan(
                      text: _mode == _AuthMode.login
                          ? "Don't have account? "
                          : (_mode == _AuthMode.register ? 'Already have an account? ' : 'Remembered password? '),
                    ),
                    TextSpan(
                      text: _mode == _AuthMode.login ? 'Sign up' : 'Login',
                      style: const TextStyle(color: Color(0xFF2E6B47), fontWeight: FontWeight.w900, decoration: TextDecoration.underline),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignInNotchedSheet(
    BuildContext context, {
    required CampusColors cn,
    required UniversityConfig uni,
    required double bottomInset,
  }) {
    final isDark = context.isDark;
    final sheetBg = isDark ? const Color(0xFF161C28) : Colors.white;
    final txt = isDark ? Colors.white : const Color(0xFF0F172A);
    final mut = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0B0E14),
            borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dark upper avatar cluster + floating campus pill + decorative dots
                Stack(
                  children: [
                    Positioned(
                      top: 24,
                      left: 22,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: const BoxDecoration(color: Color(0xFFFBCFE8), shape: BoxShape.circle),
                      ),
                    ),
                    Positioned(
                      top: 16,
                      right: 68,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(color: Color(0xFFBBF7D0), shape: BoxShape.circle),
                      ),
                    ),
                    Positioned(
                      top: 112,
                      left: 34,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      ),
                    ),
                    Positioned(
                      bottom: 58,
                      right: 26,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(color: Color(0xFFFEF08A), shape: BoxShape.circle),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: CnPressable(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 18),
                      child: Column(
                        children: [
                          SizedBox(
                            width: 220,
                            height: 148,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const Positioned(
                                  top: 6,
                                  left: 16,
                                  child: CnIllustratedAvatar(
                                    assetPath: CnSceneAvatars.wave,
                                    size: 86,
                                    discColor: Color(0xFFFCE7F3),
                                  ),
                                ),
                                const Positioned(
                                  top: 4,
                                  right: 12,
                                  child: CnIllustratedAvatar(
                                    assetPath: CnSceneAvatars.glasses,
                                    size: 68,
                                    discColor: Color(0xFFDBEAFE),
                                  ),
                                ),
                                const Positioned(
                                  bottom: 0,
                                  left: 76,
                                  child: CnIllustratedAvatar(
                                    assetPath: CnSceneAvatars.female,
                                    size: 72,
                                    discColor: Color(0xFFD1FAE5),
                                  ),
                                ),
                                Positioned(
                                  top: 56,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1E2430).withValues(alpha: 0.88),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.4),
                                          blurRadius: 18,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      uni.shortName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            "Let's get you\nsigned in!",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // White/dark sheet with scooped bottom notch seating centered Sign In button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    clipBehavior: Clip.none,
                    children: [
                      ClipPath(
                        clipper: _ScoopedNotchClipper(),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(18, 20, 18, 68),
                          decoration: BoxDecoration(
                            color: sheetBg,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "Don't have an account?",
                                style: TextStyle(color: mut, fontSize: 12.5, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              GestureDetector(
                                onTap: () => setState(() {
                                  _error = null;
                                  _userError = null;
                                  _passError = null;
                                  _info = null;
                                  _mode = _AuthMode.register;
                                }),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  child: Text(
                                    'Sign up',
                                    style: TextStyle(color: txt, fontSize: 14, fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              if (_error != null)
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(color: cn.dangerSoft, borderRadius: BorderRadius.circular(12)),
                                  child: Text(_error!, style: TextStyle(color: cn.danger, fontWeight: FontWeight.w700, fontSize: 13)),
                                ),
                              if (_info != null)
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(color: cn.successSoft, borderRadius: BorderRadius.circular(12)),
                                  child: Text(_info!, style: TextStyle(color: cn.success, fontWeight: FontWeight.w700, fontSize: 13)),
                                ),
                              CnShake(
                                trigger: _shakeTrigger,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SageInputField(
                                      controller: _user,
                                      hint: 'Username or email',
                                      icon: Icons.person_rounded,
                                    ),
                                    CnExpand(
                                      expanded: _userError != null,
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 6, left: 6),
                                        child: Text(
                                          _userError ?? '',
                                          style: TextStyle(color: cn.danger, fontSize: 12.5, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    SageInputField(
                                      controller: _pass,
                                      hint: 'Password',
                                      icon: Icons.lock_rounded,
                                      obscureText: _obscure,
                                      suffix: IconButton(
                                        icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19),
                                        onPressed: () => setState(() => _obscure = !_obscure),
                                      ),
                                    ),
                                    CnExpand(
                                      expanded: _passError != null,
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 6, left: 6),
                                        child: Text(
                                          _passError ?? '',
                                          style: TextStyle(color: cn.danger, fontSize: 12.5, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: () => setState(() {
                                  _error = null;
                                  _userError = null;
                                  _passError = null;
                                  _info = null;
                                  _mode = _AuthMode.forgotEmail;
                                }),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  child: Text(
                                    'Forgot password?',
                                    style: TextStyle(color: txt, fontWeight: FontWeight.w800, fontSize: 13),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Centered transparent borderless Sign In text seated inside the curved bottom notch
                      Positioned(
                        bottom: 0,
                        child: SizedBox(
                          width: 156,
                          child: CnActionButton(
                            label: 'Sign In',
                            loadingLabel: 'Signing in…',
                            successLabel: 'Welcome!',
                            loading: _busy,
                            height: 46,
                            backgroundColor: Colors.transparent,
                            onPressed: _busy
                                ? null
                                : () async {
                                    await _submit();
                                    return null;
                                  },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Scooped bottom-center notch clipper for §4 Sign-In sheet.
class _ScoopedNotchClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    const r = 28.0;
    const notchHalfW = 86.0;
    const notchDepth = 48.0;
    final cx = w / 2;

    final p = Path()
      ..moveTo(r, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(cx + notchHalfW, h)
      ..cubicTo(
        cx + notchHalfW - 22,
        h,
        cx + notchHalfW - 28,
        h - notchDepth,
        cx,
        h - notchDepth,
      )
      ..cubicTo(
        cx - notchHalfW + 28,
        h - notchDepth,
        cx - notchHalfW + 22,
        h,
        cx - notchHalfW,
        h,
      )
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..close();
    return p;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
