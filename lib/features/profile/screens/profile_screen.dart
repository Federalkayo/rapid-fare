import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _TopBar(),
            Expanded(
              child: profileAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                      color: AppTheme.primary)),
                error: (_, __) => const Center(
                    child: Text('Could not load profile')),
                data: (profile) => SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    AppTheme.marginMobile,
                    AppTheme.spaceLg,
                    AppTheme.marginMobile,
                    32 + MediaQuery.of(context).padding.bottom,
                  ),
                  child: Column(
                    children: [
                      // Avatar + name + email
                      _AvatarSection(
                        initials: profile?.initials ?? '?',
                        name:     profile?.fullName  ?? '',
                        email:    profile?.email     ?? '',
                      ),

                      const SizedBox(height: AppTheme.spaceXl),

                      // Stats: total orders + crave points
                      _StatsRow(
                        totalOrders:  profile?.totalOrders  ?? 0,
                        cravePoints:  profile?.formattedPoints ?? '0',
                      ),

                      const SizedBox(height: AppTheme.spaceXl),

                      // Settings list
                      _SettingsList(),

                      const SizedBox(height: AppTheme.spaceLg),

                      // Logout
                      _LogoutButton(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Top bar ────────────────────────────────────────────────────────────────────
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
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_outlined,
                color: AppTheme.primary, size: 22),
          ),
        ],
      ),
    );
  }
}

// ── Avatar + name + email ──────────────────────────────────────────────────────
class _AvatarSection extends StatelessWidget {
  final String initials;
  final String name;
  final String email;
  const _AvatarSection(
      {required this.initials,
      required this.name,
      required this.email});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.secondaryContainer,
                border: Border.all(
                    color: AppTheme.surfaceContainer, width: 4),
              ),
              child: Center(
                child: Text(
                  initials,
                  style: AppTheme.headlineLgMobile.copyWith(
                    color: AppTheme.onSecondaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            // Edit button
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppTheme.primaryContainer,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppTheme.background, width: 2),
                ),
                child: const Icon(Icons.edit_rounded,
                    size: 16, color: AppTheme.onPrimary),
              ),
            ),
          ],
        ),

        const SizedBox(height: AppTheme.spaceMd),

        Text(
          name,
          style: AppTheme.headlineLgMobile
              .copyWith(color: AppTheme.onSurface),
        ),

        const SizedBox(height: AppTheme.spaceXs),

        Text(
          email,
          style: AppTheme.bodyMd
              .copyWith(color: AppTheme.secondary),
        ),
      ],
    );
  }
}

// ── Stats row ──────────────────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final int totalOrders;
  final String cravePoints;
  const _StatsRow(
      {required this.totalOrders, required this.cravePoints});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Total Orders',
            value: '$totalOrders',
            valueColor: AppTheme.primary,
          ),
        ),
        const SizedBox(width: AppTheme.gutterMobile),
        Expanded(
          child: _StatCard(
            label: 'Crave Points',
            value: cravePoints,
            valueColor: AppTheme.tertiary,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  const _StatCard(
      {required this.label,
      required this.value,
      required this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius:
            BorderRadius.circular(AppTheme.radiusLg),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppTheme.labelSm.copyWith(
              color: AppTheme.secondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: AppTheme.spaceXs),
          Text(
            value,
            style: AppTheme.titleLg.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Settings list ──────────────────────────────────────────────────────────────
class _SettingsList extends StatelessWidget {
  final _items = const [
    _SettingsItem(
      icon:  Icons.receipt_long_rounded,
      label: 'Order History',
    ),
    _SettingsItem(
      icon:  Icons.location_on_rounded,
      label: 'Saved Addresses',
    ),
    _SettingsItem(
      icon:  Icons.settings_rounded,
      label: 'Settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
              left: 4, bottom: AppTheme.spaceSm),
          child: Text(
            'Account Settings',
            style: AppTheme.labelLg
                .copyWith(color: AppTheme.secondary),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.cardSurface,
            borderRadius:
                BorderRadius.circular(AppTheme.radiusLg),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            children: _items.asMap().entries.map((entry) {
              final i    = entry.key;
              final item = entry.value;
              return Column(
                children: [
                  if (i > 0)
                    const Divider(
                        height: 1,
                        indent: 56,
                        color: AppTheme.surfaceContainerHigh),
                  _SettingsRow(item: item),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _SettingsItem {
  final IconData icon;
  final String label;
  const _SettingsItem({required this.icon, required this.label});
}

class _SettingsRow extends StatelessWidget {
  final _SettingsItem item;
  const _SettingsRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceMd,
          vertical: AppTheme.spaceMd,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainer,
                borderRadius:
                    BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Icon(item.icon,
                  size: 20,
                  color: AppTheme.onSurfaceVariant),
            ),
            const SizedBox(width: AppTheme.spaceMd),
            Expanded(
              child: Text(item.label,
                  style: AppTheme.titleMd
                      .copyWith(color: AppTheme.onSurface)),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppTheme.outlineVariant, size: 22),
          ],
        ),
      ),
    );
  }
}

// ── Logout button ──────────────────────────────────────────────────────────────
class _LogoutButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () async {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (_) => AlertDialog(
              backgroundColor: AppTheme.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                      AppTheme.radiusLg)),
              title: Text('Log out?',
                  style: AppTheme.titleLg
                      .copyWith(color: AppTheme.onSurface)),
              content: Text(
                'You\'ll need to sign in again to place orders.',
                style: AppTheme.bodyMd
                    .copyWith(color: AppTheme.onSurfaceVariant),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(context, false),
                  child: Text('Cancel',
                      style: AppTheme.labelLg
                          .copyWith(color: AppTheme.secondary)),
                ),
                ElevatedButton(
                  onPressed: () =>
                      Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.error,
                    foregroundColor: AppTheme.onError,
                    minimumSize: const Size(80, 40),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Log out'),
                ),
              ],
            ),
          );
          if (confirmed == true) {
            await ref
                .read(authActionsProvider.notifier)
                .signOut();
            if (context.mounted) {
              context.go(AppRoutes.login);
            }
          }
        },
        icon: const Icon(Icons.logout_rounded,
            color: AppTheme.error, size: 20),
        label: Text('Logout',
            style: AppTheme.titleMd
                .copyWith(color: AppTheme.error)),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
          side: BorderSide(
              color: AppTheme.error.withAlpha(76), width: 1),
          shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(AppTheme.radiusLg)),
          backgroundColor:
              AppTheme.errorContainer.withAlpha(76),
        ),
      ),
    );
  }
}