import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/os_integration_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/settings/presentation/auth_bottom_sheet.dart';

/// Modal dialog showing Recall Pro perks, purchase option, and Redeem code
class PremiumUpgradeDialog extends ConsumerStatefulWidget {
  const PremiumUpgradeDialog({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.mediumImpact();
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => const PremiumUpgradeDialog(),
    );
  }

  static String formatExpiryLabel(
    DateTime? expiresAt,
    AppLocalizations l10n,
  ) {
    if (expiresAt == null) {
      return l10n.tr('pro_lifetime_label');
    }
    final local = expiresAt.toLocal();
    String formatted;
    try {
      formatted = DateFormat.yMMMd(
        l10n.languageCode == 'id' ? 'id_ID' : l10n.languageCode,
      ).format(local);
    } catch (_) {
      formatted = DateFormat('d MMM yyyy').format(local);
    }
    return l10n.tr('pro_valid_until', {'date': formatted});
  }

  @override
  ConsumerState<PremiumUpgradeDialog> createState() =>
      _PremiumUpgradeDialogState();
}

class _PremiumUpgradeDialogState extends ConsumerState<PremiumUpgradeDialog>
    with SingleTickerProviderStateMixin {
  static const String monthlyProductId = 'recall_pro_monthly';
  static const String yearlyProductId = 'recall_pro_yearly';

  String _selectedPlanId = yearlyProductId;
  Map<String, ProductDetails> _productsById = {};
  bool _showRedeemField = false;
  bool _isLoading = false;
  bool _showCelebration = false;
  String? _celebrationMessage;
  final TextEditingController _redeemCtrl = TextEditingController();
  String? _redeemError;
  StreamSubscription<List<PurchaseDetails>>? _iapSubscription;
  late final AnimationController _celebrationController;

  @override
  void initState() {
    super.initState();
    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    try {
      _iapSubscription = InAppPurchase.instance.purchaseStream.listen(
        _onPurchaseUpdated,
        onError: (_) {},
      );
      _loadStoreProducts();
    } catch (_) {}
  }

  Future<void> _loadStoreProducts() async {
    try {
      final available = await InAppPurchase.instance.isAvailable();
      if (!available) return;
      final response = await InAppPurchase.instance.queryProductDetails({
        monthlyProductId,
        yearlyProductId,
      });
      if (!mounted || response.productDetails.isEmpty) return;
      setState(() {
        _productsById = {
          for (final product in response.productDetails) product.id: product,
        };
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _celebrationController.dispose();
    _iapSubscription?.cancel();
    _redeemCtrl.dispose();
    super.dispose();
  }

  void _triggerProCelebration(String message) {
    HapticFeedback.heavyImpact();
    OsIntegrationService.instance.playSoundEffect('streak');
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _showCelebration = true;
      _celebrationMessage = message;
    });
    _celebrationController.forward(from: 0);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primary,
        content: Text(
          message,
          style: const TextStyle(
            color: Color(0xFF041E15),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Future<void> _onPurchaseUpdated(List<PurchaseDetails> purchases) async {
    final authUser = ref.read(authStateProvider).asData?.value;
    if (authUser == null) return;
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );

    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        final isEnvSafe =
            await OsIntegrationService.instance.isBillingEnvironmentSafe();
        if (!isEnvSafe) {
          if (mounted) {
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: AppColors.error,
                content: Text(l10n.tr('sp_pro_unsafe_env')),
              ),
            );
          }
          continue;
        }

        String? idToken;
        try {
          idToken = await authUser.getIdToken();
        } catch (_) {}

        final verified = await ref
            .read(premiumServiceProvider)
            .verifyAndActivatePlayPurchase(
              userId: authUser.uid,
              userEmail: authUser.email ?? '',
              productId: purchase.productID,
              source: purchase.verificationData.source,
              serverVerificationData:
                  purchase.verificationData.serverVerificationData,
              localVerificationData:
                  purchase.verificationData.localVerificationData,
              transactionDate: purchase.transactionDate,
              idToken: idToken,
            );

        if (!verified) {
          if (mounted) {
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: AppColors.error,
                content: Text(l10n.tr('sp_pro_verify_failed')),
              ),
            );
          }
          continue;
        }

        if (purchase.pendingCompletePurchase) {
          try {
            await InAppPurchase.instance.completePurchase(purchase);
          } catch (_) {}
        }

        ref.read(isPremiumProvider.notifier).setPremium(true);
        _triggerProCelebration(l10n.tr('sp_pro_activated'));
      } else if (purchase.status == PurchaseStatus.error) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10n.tr('sp_pro_purchase_failed', {
                  'err':
                      purchase.error?.message ??
                      l10n.tr('sp_common_error_unknown'),
                }),
              ),
            ),
          );
        }
      } else if (purchase.status == PurchaseStatus.canceled) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Future<void> _handleGooglePlayPurchase(String userId, String userEmail) async {
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);
    try {
      final isEnvSafe =
          await OsIntegrationService.instance.isBillingEnvironmentSafe();
      if (!isEnvSafe) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.error,
              content: Text(l10n.tr('sp_pro_blocked_patcher')),
            ),
          );
        }
        return;
      }

      final available = await InAppPurchase.instance.isAvailable();
      if (!available) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.tr('sp_pro_billing_unavailable'))),
          );
        }
        return;
      }

      final productIds = {monthlyProductId, yearlyProductId};
      var product = _productsById[_selectedPlanId];
      if (product == null) {
        final response = await InAppPurchase.instance.queryProductDetails(
          productIds,
        );
        if (response.productDetails.isNotEmpty) {
          _productsById = {
            for (final p in response.productDetails) p.id: p,
          };
          product = _productsById[_selectedPlanId];
        }
      }

      if (product == null) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.tr('sp_pro_products_unavailable'))),
          );
        }
        return;
      }

      final param = PurchaseParam(productDetails: product);
      await InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('sp_pro_start_failed', {'err': '$e'}))),
        );
      }
    }
  }

  Future<void> _handleRestorePurchases(String userId) async {
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);
    try {
      final hasCloudPro = await ref
          .read(premiumServiceProvider)
          .checkUserPremiumStatus(userId);
      if (hasCloudPro) {
        ref.read(isPremiumProvider.notifier).setPremium(true);
        _triggerProCelebration(l10n.tr('sp_pro_restored'));
        return;
      }

      final available = await InAppPurchase.instance.isAvailable();
      if (available) {
        await InAppPurchase.instance.restorePurchases();
      }
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('sp_pro_restore_not_found'))),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.tr('sp_pro_restore_failed', {'err': '$e'})),
          ),
        );
      }
    }
  }

  Future<void> _handleRedeemCode(String userId, String userEmail) async {
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    final code = _redeemCtrl.text.trim();
    if (code.isEmpty) {
      setState(() => _redeemError = l10n.tr('sp_pro_enter_code'));
      return;
    }

    setState(() {
      _isLoading = true;
      _redeemError = null;
    });

    try {
      final success = await ref
          .read(premiumServiceProvider)
          .redeemCode(code: code, userId: userId, userEmail: userEmail);

      if (success) {
        ref.read(isPremiumProvider.notifier).setPremium(true);
        _triggerProCelebration(l10n.tr('sp_pro_code_activated'));
      } else {
        setState(() => _redeemError = l10n.tr('sp_pro_code_invalid'));
      }
    } catch (e) {
      setState(
        () => _redeemError = l10n.tr('sp_pro_code_verify_failed', {'err': '$e'}),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authUser = ref.watch(authStateProvider).asData?.value;
    final isPremium = ref.watch(isPremiumProvider);
    final isLoggedIn = authUser != null;
    final l10n = AppLocalizations.forCode(
      ref.watch(appLocaleProvider).languageCode,
    );

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: RadialGradient(
                center: const Alignment(0, -0.6),
                radius: 1.2,
                colors: isDark
                    ? [
                        const Color(0xFF132D24),
                        const Color(0xFF0C161B),
                        const Color(0xFF070D10),
                      ]
                    : [
                        const Color(0xFFE6FFFA),
                        const Color(0xFFF0FDF4),
                        Colors.white,
                      ],
              ),
              border: Border.all(
                color: _showCelebration
                    ? const Color(0xFFFFD54F).withValues(alpha: 0.75)
                    : AppColors.primary.withValues(alpha: 0.4),
                width: _showCelebration ? 2.0 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: (_showCelebration
                          ? const Color(0xFFFFD54F)
                          : AppColors.primary)
                      .withValues(alpha: 0.28),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Pro Crown Icon Header
                  TweenAnimationBuilder<double>(
                    key: ValueKey(_showCelebration),
                    tween: Tween(
                      begin: _showCelebration ? 0.5 : 1.0,
                      end: 1.0,
                    ),
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.elasticOut,
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: Container(
                      width: 68,
                      height: 68,
                      padding: _showCelebration
                          ? const EdgeInsets.all(3)
                          : EdgeInsets.zero,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _showCelebration
                            ? const LinearGradient(
                                colors: [
                                  Color(0xFFFFD54F),
                                  Color(0xFF00E599),
                                ],
                              )
                            : const LinearGradient(
                                colors: [Color(0xFF00E599), Color(0xFF00D2FF)],
                              ),
                        boxShadow: [
                          BoxShadow(
                            color: (_showCelebration
                                    ? const Color(0xFFFFD54F)
                                    : AppColors.primary)
                                .withValues(alpha: 0.48),
                            blurRadius: _showCelebration ? 22 : 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [Color(0xFF00E599), Color(0xFF00D2FF)],
                          ),
                        ),
                        child: const Icon(
                          Icons.workspace_premium_rounded,
                          size: 36,
                          color: Color(0xFF041E15),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'RECALL',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          l10n.tr('common_pro'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF041E15),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.tr('sp_pro_subtitle'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Perks List
                  _buildPerkItem(
                    icon: Icons.auto_awesome_rounded,
                    title: l10n.tr('pro_perk1_title'),
                    subtitle: l10n.tr('pro_perk1_sub'),
                    isDark: isDark,
                    unlocked: _showCelebration,
                  ),
                  _buildPerkItem(
                    icon: Icons.psychology_alt_rounded,
                    title: l10n.tr('pro_perk2_title'),
                    subtitle: l10n.tr('pro_perk2_sub'),
                    isDark: isDark,
                    unlocked: _showCelebration,
                  ),
                  _buildPerkItem(
                    icon: Icons.ac_unit_rounded,
                    title: l10n.tr('pro_perk3_title'),
                    subtitle: l10n.tr('pro_perk3_sub'),
                    isDark: isDark,
                    unlocked: _showCelebration,
                  ),
                  _buildPerkItem(
                    icon: Icons.cloud_sync_rounded,
                    title: l10n.tr('pro_perk4_title'),
                    subtitle: l10n.tr('pro_perk4_sub'),
                    isDark: isDark,
                    unlocked: _showCelebration,
                  ),
                  const SizedBox(height: 20),

                  // If already Pro
                  if (isPremium) ...[
                    if (_showCelebration && _celebrationMessage != null) ...[
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.88, end: 1.0),
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutBack,
                        builder: (context, scale, child) =>
                            Transform.scale(scale: scale, child: child),
                        child: Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF00E599),
                                Color(0xFF00D2FF),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.35),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.celebration_rounded,
                                color: Color(0xFF041E15),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _celebrationMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFF041E15),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.primary,
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  l10n.tr('pro_active_label', {
                                    'email': authUser?.email ?? '',
                                  }),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            PremiumUpgradeDialog.formatExpiryLabel(
                              ref.read(isPremiumProvider.notifier).currentExpiry,
                              l10n,
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_showCelebration)
                      TactileButton.emeraldNeon(
                        height: 48,
                        onPressed: () => Navigator.pop(context),
                        icon: Icons.check_rounded,
                        text: l10n.tr('common_close'),
                      )
                    else
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(l10n.tr('common_close')),
                      ),
                  ] else if (!isLoggedIn) ...[
                // CASE 1: USER IS GUEST (Wajib Login dulu sebelum beli)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF131F26)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.tr('pro_guest_notice'),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TactileButton.emeraldNeon(
                  height: 50,
                  onPressed: () {
                    Navigator.pop(context);
                    AuthBottomSheet.show(context);
                  },
                  icon: Icons.login_rounded,
                  text: l10n.tr('pro_login_to_buy'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    l10n.tr('pro_later'),
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ),
              ] else ...[
                // CASE 2: USER IS LOGGED IN (Pilihan Langganan Google Play & Redeem Code)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.tr('pro_for_account', {
                      'email': authUser.email ?? '-',
                    }),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _buildSubscriptionPlanCard(
                  planId: yearlyProductId,
                  title: l10n.tr('pro_yearly_title'),
                  price: _productsById[yearlyProductId]?.price ?? 'Rp 199.000',
                  periodLabel: l10n.tr('pro_yearly_period'),
                  badge: l10n.tr('pro_yearly_badge'),
                  isDark: isDark,
                ),
                const SizedBox(height: 10),
                _buildSubscriptionPlanCard(
                  planId: monthlyProductId,
                  title: l10n.tr('pro_monthly_title'),
                  price: _productsById[monthlyProductId]?.price ?? 'Rp 25.000',
                  periodLabel: l10n.tr('pro_monthly_period'),
                  isDark: isDark,
                ),
                const SizedBox(height: 16),

                // Tombol Langganan Resmi (Google Play Billing)
                TactileButton.emeraldNeon(
                  height: 50,
                  onPressed: _isLoading
                      ? null
                      : () => _handleGooglePlayPurchase(
                          authUser.uid,
                          authUser.email ?? '',
                        ),
                  icon: Icons.shopping_bag_rounded,
                  text: _selectedPlanId == yearlyProductId
                      ? l10n.tr('pro_subscribe_yearly')
                      : l10n.tr('pro_subscribe_monthly'),
                ),

                const SizedBox(height: 8),

                TextButton.icon(
                  onPressed: _isLoading
                      ? null
                      : () => _handleRestorePurchases(authUser.uid),
                  icon: Icon(
                    Icons.restore_rounded,
                    size: 16,
                    color: AppColors.accent,
                  ),
                  label: Text(
                    l10n.tr('pro_restore_btn'),
                    style: TextStyle(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),

                const SizedBox(height: 4),

                // Redeem Code Form Toggle
                if (!_showRedeemField) ...[
                  TextButton.icon(
                    onPressed: () => setState(() => _showRedeemField = true),
                    icon: Icon(
                      Icons.key_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    label: Text(
                      l10n.tr('pro_have_code_btn'),
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF131F26)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _redeemCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            hintText: l10n.tr('sp_pro_code_hint'),
                            labelText: l10n.tr('sp_pro_code_label'),
                            isDense: true,
                            prefixIcon: const Icon(
                              Icons.vpn_key_rounded,
                              size: 18,
                            ),
                            errorText: _redeemError,
                            filled: true,
                            fillColor: isDark
                                ? const Color(0xFF0F1A1F)
                                : Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: const Color(0xFF041E15),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () => _handleRedeemCode(
                                  authUser.uid,
                                  authUser.email ?? '',
                                ),
                                child: Text(
                                  l10n.tr('sp_pro_activate_code_btn'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    l10n.tr('pro_later'),
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
          if (_showCelebration)
            Positioned.fill(
              child: IgnorePointer(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: AnimatedBuilder(
                    animation: _celebrationController,
                    builder: (context, _) => CustomPaint(
                      painter: _ProConfettiPainter(
                        progress: _celebrationController.value,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionPlanCard({
    required String planId,
    required String title,
    required String price,
    required String periodLabel,
    String? badge,
    required bool isDark,
  }) {
    final isSelected = _selectedPlanId == planId;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedPlanId = planId);
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.1)
              : (isDark ? const Color(0xFF102027) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 20,
              color: isSelected
                  ? AppColors.primary
                  : (isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge,
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF041E15),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    periodLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              price,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerkItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
    bool unlocked = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: unlocked ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 1.5),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          if (unlocked) ...[
            const SizedBox(width: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 420),
              curve: Curves.elasticOut,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 18,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProConfettiPainter extends CustomPainter {
  final double progress;

  const _ProConfettiPainter({required this.progress});

  static const List<Color> _palette = [
    Color(0xFFFFD54F), // gold
    Color(0xFF00E599), // emerald
    Color(0xFF00D2FF), // cyan
    Color(0xFFFF9F43), // orange
    Color(0xFFFFFFFF), // white
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;

    final fade = progress < 0.72
        ? 1.0
        : (1.0 - (progress - 0.72) / 0.28).clamp(0.0, 1.0);
    if (fade <= 0) return;

    final origin = Offset(size.width * 0.5, size.height * 0.16);
    const particleCount = 36;

    for (var i = 0; i < particleCount; i++) {
      final rng = math.Random(104729 + i * 7919);
      final angle = -math.pi + rng.nextDouble() * math.pi * 2;
      final speed = 90.0 + rng.nextDouble() * 210.0;
      final driftX = (rng.nextDouble() - 0.5) * 44.0;
      final gravity = 260.0 + rng.nextDouble() * 140.0;

      final t = progress;
      final dx = origin.dx + math.cos(angle) * speed * t * 0.65 + driftX * t;
      final dy =
          origin.dy + math.sin(angle) * speed * t * 0.45 + 0.5 * gravity * t * t;

      if (dy < -20 || dy > size.height + 20) continue;

      final paint = Paint()
        ..color = _palette[i % _palette.length].withValues(alpha: fade * 0.92);

      final rotation = rng.nextDouble() * math.pi * 2 + progress * (4.0 + i % 4);
      final isSparkle = i % 4 == 0;
      final particleSize = 4.0 + (i % 3) * 2.2;

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(rotation);
      if (isSparkle) {
        _drawSparkle(canvas, paint, particleSize * 1.15);
      } else if (i % 2 == 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: particleSize * 1.4,
              height: particleSize * 0.75,
            ),
            const Radius.circular(1.5),
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, particleSize * 0.45, paint);
      }
      canvas.restore();
    }
  }

  void _drawSparkle(Canvas canvas, Paint paint, double radius) {
    final path = Path()
      ..moveTo(0, -radius)
      ..quadraticBezierTo(0, 0, radius, 0)
      ..quadraticBezierTo(0, 0, 0, radius)
      ..quadraticBezierTo(0, 0, -radius, 0)
      ..quadraticBezierTo(0, 0, 0, -radius)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ProConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
