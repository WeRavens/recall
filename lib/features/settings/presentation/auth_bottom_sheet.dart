import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/auth_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/tactile_button.dart';

/// Interactive modal sheet to Login / Register with Google or Email
class AuthBottomSheet extends ConsumerStatefulWidget {
  const AuthBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.mediumImpact();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AuthBottomSheet(),
    );
  }

  @override
  ConsumerState<AuthBottomSheet> createState() => _AuthBottomSheetState();
}

class _AuthBottomSheetState extends ConsumerState<AuthBottomSheet> {
  bool _isRegister = false;
  bool _isLoading = false;
  bool _awaitingVerification = false;
  bool _didCompleteAuth = false;
  String? _pendingEmail;
  String? _errorMessage;
  String? _infoMessage;
  int _resendCooldownSeconds = 0;
  Timer? _cooldownTimer;

  late final AuthService _authService;
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _authService = ref.read(authServiceProvider);
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    if (!_didCompleteAuth) {
      unawaited(_authService.signOutIfUnverified());
    }
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendCooldownSeconds = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _resendCooldownSeconds = 0);
      } else {
        setState(() => _resendCooldownSeconds--);
      }
    });
  }

  Future<void> _handleGoogleSignIn() async {
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final auth = ref.read(authServiceProvider);
      final userCred = await auth.signInWithGoogle();
      if (userCred != null && mounted) {
        _didCompleteAuth = true;
        HapticFeedback.mediumImpact();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.primary,
            content: Text(
              l10n.tr('sp_auth_welcome', {
                'name':
                    userCred.user?.displayName ??
                    l10n.tr('sp_auth_default_user'),
              }),
              style: const TextStyle(
                color: Color(0xFF041E15),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = l10n.tr('sp_auth_google_failed', {
            'err': e.toString().split(']').last.trim(),
          });
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleEmailAuth() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final auth = ref.read(authServiceProvider);
      UserCredential userCred;

      if (_isRegister) {
        userCred = await auth.registerWithEmailPassword(
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          displayName: _nameCtrl.text,
        );
        if (mounted) {
          HapticFeedback.lightImpact();
          setState(() {
            _awaitingVerification = true;
            _pendingEmail = _emailCtrl.text.trim();
            _errorMessage = null;
            _infoMessage = null;
          });
          _startResendCooldown();
        }
        return;
      } else {
        userCred = await auth.signInWithEmailPassword(
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
        final activeUser = auth.currentUser ?? userCred.user;
        if (!AuthService.isUserVerified(activeUser)) {
          if (mounted) {
            setState(() {
              _awaitingVerification = true;
              _pendingEmail = _emailCtrl.text.trim();
              _errorMessage = l10n.tr('auth_verify_not_yet');
              _infoMessage = null;
            });
          }
          return;
        }
      }

      if (mounted) {
        _didCompleteAuth = true;
        HapticFeedback.mediumImpact();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.primary,
            content: Text(
              l10n.tr('sp_auth_login_success', {
                'name':
                    userCred.user?.displayName ??
                    userCred.user?.email ??
                    l10n.tr('sp_auth_default_user'),
              }),
              style: const TextStyle(
                color: Color(0xFF041E15),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        String msg = l10n.tr('sp_auth_error_generic');
        if (e.code == 'user-not-found' ||
            e.code == 'wrong-password' ||
            e.code == 'invalid-credential') {
          msg = l10n.tr('sp_auth_error_invalid_cred');
        } else if (e.code == 'email-already-in-use') {
          msg = l10n.tr('sp_auth_error_email_in_use');
        } else if (e.code == 'weak-password') {
          msg = l10n.tr('sp_auth_error_weak_password');
        }
        setState(() => _errorMessage = msg);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleCheckVerified() async {
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _infoMessage = null;
    });
    try {
      final verified = await _authService.reloadAndCheckEmailVerified();
      if (!mounted) return;
      if (verified) {
        _didCompleteAuth = true;
        ref.invalidate(authStateProvider);
        HapticFeedback.mediumImpact();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.primary,
            content: Text(
              _isRegister
                  ? l10n.tr('sp_auth_register_success')
                  : l10n.tr('sp_auth_login_success', {
                      'name':
                          _authService.verifiedCurrentUser?.displayName ??
                          _pendingEmail ??
                          l10n.tr('sp_auth_default_user'),
                    }),
              style: const TextStyle(
                color: Color(0xFF041E15),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      } else {
        setState(() => _errorMessage = l10n.tr('auth_verify_not_yet'));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleResendVerification() async {
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _infoMessage = null;
    });
    try {
      await _authService.resendVerificationEmail();
      if (!mounted) return;
      _startResendCooldown();
      setState(() {
        _infoMessage = l10n.tr('auth_verify_resent_ok', {
          'email': _pendingEmail ?? _emailCtrl.text.trim(),
        });
      });
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message ?? l10n.tr('sp_auth_error_generic'));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleCancelVerification() async {
    _cooldownTimer?.cancel();
    await _authService.signOutIfUnverified();
    if (!mounted) return;
    setState(() {
      _awaitingVerification = false;
      _pendingEmail = null;
      _errorMessage = null;
      _infoMessage = null;
      _resendCooldownSeconds = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final l10n = AppLocalizations.forCode(
      ref.watch(appLocaleProvider).languageCode,
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      margin: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D171C) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1,
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 44,
                  height: 4.5,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),

              // Title Header
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.flash_on_rounded,
                      color: AppColors.primary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isRegister
                              ? l10n.tr('auth_register_title')
                              : l10n.tr('auth_login_title'),
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.tr('auth_subtitle'),
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Error Message
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.error,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              if (_awaitingVerification) ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF131F26)
                        : const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.mark_email_unread_rounded,
                        size: 46,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.tr('auth_verify_title'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.tr('auth_verify_body', {
                          'email': _pendingEmail ?? _emailCtrl.text.trim(),
                        }),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_infoMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      _infoMessage!,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : TactileButton.emeraldNeon(
                        height: 50,
                        onPressed: _handleCheckVerified,
                        icon: Icons.verified_rounded,
                        text: l10n.tr('auth_verify_check_btn'),
                      ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: (_isLoading || _resendCooldownSeconds > 0)
                      ? null
                      : _handleResendVerification,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    _resendCooldownSeconds > 0
                        ? l10n.tr('auth_verify_resend_wait', {
                            's': _resendCooldownSeconds,
                          })
                        : l10n.tr('auth_verify_resend_btn'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _isLoading ? null : _handleCancelVerification,
                  child: Text(
                    l10n.tr('auth_verify_change_email'),
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ] else ...[

              // Google Sign In Button (1-Tap)
              OutlinedButton(
                onPressed: _isLoading ? null : _handleGoogleSignIn,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  side: BorderSide(
                    color: isDark
                        ? const Color(0xFF2A3A42)
                        : const Color(0xFFCBD5E1),
                    width: 1.2,
                  ),
                  backgroundColor: isDark
                      ? const Color(0xFF131F26)
                      : const Color(0xFFF8FAFC),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.network(
                      'https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg',
                      width: 20,
                      height: 20,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.g_mobiledata_rounded,
                        size: 24,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      l10n.tr('auth_google_btn'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Divider "Atau"
              Row(
                children: [
                  Expanded(
                    child: Divider(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      l10n.tr('auth_or_email'),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: isDark
                            ? AppColors.darkTextMuted
                            : AppColors.lightTextMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Divider(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Form Register: Nama
              if (_isRegister) ...[
                TextFormField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.tr('auth_full_name'),
                    prefixIcon: const Icon(
                      Icons.person_outline_rounded,
                      size: 20,
                    ),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF131F26)
                        : const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (val) {
                    if (_isRegister && (val == null || val.trim().isEmpty)) {
                      return l10n.tr('sp_auth_name_required');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
              ],

              // Email Input
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: l10n.tr('auth_email'),
                  prefixIcon: const Icon(Icons.email_outlined, size: 20),
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xFF131F26)
                      : const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return l10n.tr('sp_auth_email_required');
                  }
                  if (!val.contains('@') || !val.contains('.')) {
                    return l10n.tr('sp_auth_email_invalid');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Password Input
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: l10n.tr('auth_password'),
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xFF131F26)
                      : const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.length < 6) {
                    return l10n.tr('sp_auth_password_min');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 22),

              // Action Submit Button
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : TactileButton.emeraldNeon(
                      height: 50,
                      onPressed: _handleEmailAuth,
                      icon: _isRegister
                          ? Icons.person_add_rounded
                          : Icons.login_rounded,
                      text: _isRegister
                          ? l10n.tr('auth_register_btn')
                          : l10n.tr('auth_login_btn'),
                    ),
              const SizedBox(height: 16),

              // Switch Mode (Masuk <-> Daftar)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isRegister
                        ? l10n.tr('auth_have_account')
                        : l10n.tr('auth_no_account'),
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _isRegister = !_isRegister;
                        _errorMessage = null;
                      });
                    },
                    child: Text(
                      _isRegister
                          ? l10n.tr('auth_login_btn')
                          : l10n.tr('auth_register_now'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              ], // end else !_awaitingVerification
            ],
          ),
        ),
      ),
    );
  }
}
