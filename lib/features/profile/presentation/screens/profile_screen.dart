import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_speed_bag_mark.dart';
import '../../../../core/widgets/uploaded_photo_preview.dart';
import '../../../auth/data/models/rider_auth_models.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';
import '../../../dashboard/presentation/providers/delivery_dashboard_provider.dart';
import '../../../earnings/presentation/providers/delivery_earnings_provider.dart';
import '../../../notifications/presentation/providers/delivery_notifications_provider.dart';
import '../../../orders/presentation/providers/delivery_orders_provider.dart';
import '../providers/delivery_profile_provider.dart';

/// My Profile Screen matching ModaRappid's modern lavender/purple card design.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  String _formatPhone(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) {
      final last10 = digits.substring(digits.length - 10);
      return '+91 ${last10.substring(0, 5)} ${last10.substring(5)}';
    }
    return rawPhone.isEmpty ? '+91 98765 43210' : rawPhone;
  }

  void _openQuickMenu(BuildContext context, WidgetRef ref) {
    final dashState = ref.read(deliveryDashboardProvider);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Rider Quick Menu',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: Icon(
                  dashState.isOnline
                      ? Icons.power_settings_new_rounded
                      : Icons.flash_on_rounded,
                  color: dashState.isOnline ? AppColors.online : AppColors.primary,
                ),
                title: Text(dashState.isOnline ? 'Go Offline' : 'Go Online'),
                onTap: () {
                  Navigator.pop(ctx);
                  ref
                      .read(deliveryDashboardProvider.notifier)
                      .toggleDutyStatus(!dashState.isOnline);
                },
              ),
              ListTile(
                leading: const Icon(Icons.home_outlined, color: AppColors.primary),
                title: const Text('Duty Dashboard'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.go(RoutePaths.dashboard);
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.badge_outlined, color: AppColors.primary),
                title: const Text('Documents & Verification'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(RoutePaths.vehicleKyc);
                },
              ),
              ListTile(
                leading: const Icon(Icons.headset_mic_outlined,
                    color: AppColors.primary),
                title: const Text('Help & Support'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(RoutePaths.support);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openEditProfileSheet(
    BuildContext context,
    WidgetRef ref,
    RiderProfile? currentProfile,
  ) {
    final nameController = TextEditingController(
      text: currentProfile?.name.trim().isNotEmpty == true
          ? currentProfile!.name
          : 'Saif Alam',
    );
    final zoneController = TextEditingController(
      text: currentProfile?.cityZone.isNotEmpty == true
          ? currentProfile!.cityZone
          : 'Ranchi',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 18,
          right: 18,
          top: 18,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Edit Profile',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                hintText: 'Enter rider full name',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: zoneController,
              decoration: const InputDecoration(
                labelText: 'Working City / Zone',
                hintText: 'e.g. Ranchi',
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () async {
                final trimmedName = nameController.text.trim();
                final trimmedZone = zoneController.text.trim();
                if (trimmedName.isEmpty) return;

                final base = currentProfile ??
                    const RiderProfile(
                      id: 'rider_demo',
                      name: 'Saif Alam',
                      phone: '9876543210',
                      cityZone: 'Ranchi',
                      vehicleNumber: 'JH01AB1234',
                      kycStatus: RiderKycStatus.verified,
                    );
                final updated = base.copyWith(
                  name: trimmedName,
                  cityZone: trimmedZone.isEmpty ? base.cityZone : trimmedZone,
                );
                ref
                    .read(riderAuthProvider.notifier)
                    .applyExternalProfile(updated);
                await ref
                    .read(deliveryProfileProvider.notifier)
                    .updatePayoutAndZone(
                      cityZone: updated.cityZone,
                      upiId: updated.upiId,
                      bankAccountNumber: updated.bankAccountNumber,
                      ifscCode: updated.ifscCode,
                    );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Profile updated successfully'),
                    backgroundColor: AppColors.online,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('Save Profile'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Log Out',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        content: const Text(
          'Are you sure you want to log out from ModaRappid Delivery Partner?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13.5,
            color: AppColors.textMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(96, 40),
              backgroundColor: AppColors.danger,
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await ref.read(riderAuthProvider.notifier).logout();
    if (context.mounted) {
      context.go(RoutePaths.login);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(riderAuthProvider).profile;
    final dashState = ref.watch(deliveryDashboardProvider);
    final earningsState = ref.watch(deliveryEarningsProvider);
    final cancelledCount =
        ref.watch(deliveryOrdersProvider).cancelledOrders.length;
    final unreadCount = ref
        .watch(deliveryNotificationsProvider)
        .where((n) => !n.isRead)
        .length;

    final name = profile?.name.trim().isNotEmpty == true
        ? profile!.name.trim()
        : 'Saif Alam';
    final phone = profile?.phone.trim().isNotEmpty == true
        ? _formatPhone(profile!.phone)
        : '+91 98765 43210';
    final vehicleLine = profile != null && profile.vehicleNumber.isNotEmpty
        ? '${profile.vehicleType.label} • ${profile.vehicleNumber}'
        : 'Bike • JH01AB1234';
    final rating = profile?.rating ?? 4.8;
    final totalOrders = earningsState.weekTrips + cancelledCount;
    final kycVerified = profile?.kycStatus == RiderKycStatus.verified;
    final kycLabel = profile?.kycStatus.label ?? 'Verified';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FC),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopHeader(
              context: context,
              ref: ref,
              unreadCount: unreadCount,
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'My Profile',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildProfileHeroCard(
                      context: context,
                      ref: ref,
                      profile: profile,
                      name: name,
                      phone: phone,
                      isOnline: dashState.isOnline,
                      isVerified: kycVerified,
                    ),
                    const SizedBox(height: 12),
                    _buildStatsStripCard(
                      totalOrders: totalOrders,
                      rating: rating,
                      acceptanceRate: dashState.acceptanceRate,
                      daysActive: 12,
                    ),
                    const SizedBox(height: 14),
                    _ProfileOptionCard(
                      icon: Icons.person_outline_rounded,
                      title: 'Personal Information',
                      subtitle: 'Name, mobile, email',
                      onTap: () => _openEditProfileSheet(context, ref, profile),
                    ),
                    const SizedBox(height: 10),
                    _ProfileOptionCard(
                      icon: Icons.badge_outlined,
                      title: 'Documents & Verification',
                      subtitle: 'Aadhaar, PAN, Driving License',
                      badge: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: kycVerified
                              ? const Color(0xFF22C55E)
                              : const Color(0xFFF59E0B),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              kycVerified
                                  ? Icons.check_rounded
                                  : Icons.schedule_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              kycLabel,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      onTap: () => context.push(RoutePaths.vehicleKyc),
                    ),
                    const SizedBox(height: 10),
                    _ProfileOptionCard(
                      icon: Icons.two_wheeler_outlined,
                      title: 'Vehicle Information',
                      subtitle: vehicleLine,
                      onTap: () => context.push(RoutePaths.vehicleKyc),
                    ),
                    const SizedBox(height: 10),
                    _ProfileOptionCard(
                      icon: Icons.account_balance_outlined,
                      title: 'Bank & Payout',
                      subtitle: 'Bank account, UPI, withdraw',
                      onTap: () => context.go(RoutePaths.earnings),
                    ),
                    const SizedBox(height: 10),
                    _ProfileOptionCard(
                      icon: Icons.location_on_outlined,
                      title: 'Service Area',
                      subtitle: 'Set your working location & radius',
                      onTap: () => context.push(RoutePaths.vehicleKyc),
                    ),
                    const SizedBox(height: 10),
                    _ProfileOptionCard(
                      icon: Icons.notifications_none_rounded,
                      title: 'Notification Settings',
                      subtitle: 'Manage order, earning & app alerts',
                      onTap: () => context.push(RoutePaths.notifications),
                    ),
                    const SizedBox(height: 10),
                    _ProfileOptionCard(
                      icon: Icons.help_outline_rounded,
                      title: 'Help & Support',
                      subtitle: 'Get help, contact support',
                      onTap: () => context.push(RoutePaths.support),
                    ),
                    const SizedBox(height: 10),
                    _ProfileOptionCard(
                      icon: Icons.logout_rounded,
                      title: 'Logout',
                      subtitle: 'Sign out from your account',
                      isDestructive: true,
                      onTap: () => _confirmLogout(context, ref),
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

  Widget _buildTopHeader({
    required BuildContext context,
    required WidgetRef ref,
    required int unreadCount,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Row(
        children: [
          _HeaderIconCircle(
            onTap: () => _openQuickMenu(context, ref),
            child: const Icon(
              Icons.menu_rounded,
              color: AppColors.textPrimary,
              size: 20,
            ),
          ),
          const Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ModaCompactPartnerBrand(useScooterMark: true),
              ),
            ),
          ),
          _HeaderIconCircle(
            onTap: () => context.push(RoutePaths.notifications),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.textPrimary,
                  size: 20,
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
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

  Widget _buildProfileHeroCard({
    required BuildContext context,
    required WidgetRef ref,
    required RiderProfile? profile,
    required String name,
    required String phone,
    required bool isOnline,
    required bool isVerified,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF6B1FA8),
            Color(0xFF7C3AED),
            Color(0xFF9333EA),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            Positioned(
              right: -28,
              top: -36,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              right: 40,
              bottom: -48,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFF3EEFF),
                          border: Border.all(color: Colors.white, width: 2.5),
                        ),
                        child: UploadedPhotoThumbnail(
                          imagePath: profile?.avatar ?? '',
                          width: 70,
                          height: 70,
                          isCircular: true,
                          fallback: const CustomPaint(
                            painter: _RiderAvatarPortraitPainter(),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 1,
                        child: Container(
                          width: 17,
                          height: 17,
                          decoration: BoxDecoration(
                            color: isOnline
                                ? const Color(0xFF22C55E)
                                : const Color(0xFF9CA3AF),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.2),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 17.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  if (isVerified) ...[
                                    const SizedBox(width: 5),
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: 17,
                                      color: Colors.white,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () =>
                                    _openEditProfileSheet(context, ref, profile),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.edit_outlined,
                                        size: 13,
                                        color: AppColors.primaryDark,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Edit Profile',
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Delivery Partner',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.90),
                          ),
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.call_rounded,
                                  size: 13,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                phone,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsStripCard({
    required int totalOrders,
    required double rating,
    required int acceptanceRate,
    required int daysActive,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAE6F4)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A1626).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _ProfileStatCell(
            icon: Icons.inventory_2_outlined,
            value: '$totalOrders',
            label: 'Total Orders',
          ),
          _verticalDivider(),
          _ProfileStatCell(
            icon: Icons.star_border_rounded,
            value: rating.toStringAsFixed(1),
            label: 'Rating',
          ),
          _verticalDivider(),
          _ProfileStatCell(
            icon: Icons.bolt_rounded,
            value: '$acceptanceRate%',
            label: 'Acceptance',
          ),
          _verticalDivider(),
          _ProfileStatCell(
            icon: Icons.workspace_premium_outlined,
            value: '$daysActive',
            label: 'Days Active',
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 44,
      color: const Color(0xFFEDE9F6),
    );
  }
}

class _HeaderIconCircle extends StatelessWidget {
  const _HeaderIconCircle({
    required this.onTap,
    required this.child,
  });

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1A1626).withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _ProfileStatCell extends StatelessWidget {
  const _ProfileStatCell({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: AppColors.primary),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10.5,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileOptionCard extends StatelessWidget {
  const _ProfileOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? badge;
  final bool isDestructive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEAE6F4)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1A1626).withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isDestructive
                      ? const Color(0xFFFEE2E2)
                      : AppColors.lavenderSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 19.5,
                  color: isDestructive ? AppColors.danger : AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isDestructive
                            ? AppColors.danger
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 8),
                badge!,
              ],
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RiderAvatarPortraitPainter extends CustomPainter {
  const _RiderAvatarPortraitPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft pale lavender backdrop
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFFEDE7FB),
    );

    // Purple partner polo shoulders
    final shirtPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7E22CE), Color(0xFF581C87)],
      ).createShader(Rect.fromLTWH(w * 0.14, h * 0.68, w * 0.72, h * 0.34));
    final shirtPath = Path()
      ..moveTo(w * 0.12, h)
      ..quadraticBezierTo(w * 0.18, h * 0.70, w * 0.50, h * 0.70)
      ..quadraticBezierTo(w * 0.82, h * 0.70, w * 0.88, h)
      ..close();
    canvas.drawPath(shirtPath, shirtPaint);

    // Polo collar highlight
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.39, h * 0.70)
        ..lineTo(w * 0.50, h * 0.80)
        ..lineTo(w * 0.61, h * 0.70),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // Neck
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.50, h * 0.64), width: w * 0.18, height: h * 0.16),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFE7B690),
    );

    // Face oval
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.45), width: w * 0.40, height: h * 0.42),
      Paint()..color = const Color(0xFFF3C6A2),
    );

    // Subtle beard & facial features
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.47), width: w * 0.35, height: h * 0.34),
      0.25,
      2.64,
      false,
      Paint()
        ..color = const Color(0xFF2D223A).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    final eyePaint = Paint()..color = const Color(0xFF1E172B);
    canvas.drawCircle(Offset(w * 0.42, h * 0.43), 2.1, eyePaint);
    canvas.drawCircle(Offset(w * 0.58, h * 0.43), 2.1, eyePaint);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.51), width: w * 0.12, height: h * 0.06),
      0.2,
      2.7,
      false,
      Paint()
        ..color = const Color(0xFF7A4535)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );

    // Purple cap crown & visor
    final capPath = Path()
      ..moveTo(w * 0.28, h * 0.36)
      ..quadraticBezierTo(w * 0.30, h * 0.14, w * 0.50, h * 0.14)
      ..quadraticBezierTo(w * 0.70, h * 0.14, w * 0.72, h * 0.36)
      ..close();
    canvas.drawPath(
      capPath,
      Paint()..color = const Color(0xFF6D28D9),
    );
    // Cap brim
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.26, h * 0.36)
        ..quadraticBezierTo(w * 0.52, h * 0.28, w * 0.76, h * 0.35)
        ..quadraticBezierTo(w * 0.52, h * 0.38, w * 0.26, h * 0.36),
      Paint()..color = const Color(0xFF581C87),
    );
    // Tiny white emblem dot on cap
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.24),
      3.0,
      Paint()..color = Colors.white.withValues(alpha: 0.90),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
