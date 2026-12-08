import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';
import '../admin/admin_dashboard_screen.dart';
import '../contributions/contribute_place_screen.dart';
import '../contributions/my_contributions_screen.dart';
import 'auth_provider.dart';
import 'edit_profile_screen.dart';
import 'leaderboard_screen.dart';
import 'legal_screen.dart';
import 'login_screen.dart';

class AccountTabScreen extends ConsumerWidget {
  const AccountTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authAsync = ref.watch(authProvider);
    final user = authAsync.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (user == null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Khám phá Huế cùng HueDiMo',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Đăng nhập để lưu lịch trình, check-in nhận điểm và đóng góp địa điểm mới.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        ),
                        child: const Text('Đăng nhập'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _MenuCard(
                children: [
                  _MenuItem(
                    icon: Icons.emoji_events_outlined,
                    title: 'Bảng xếp hạng',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const LeaderboardScreen(),
                      ),
                    ),
                  ),
                  const Divider(),
                  _MenuItem(
                    icon: Icons.description_outlined,
                    title: 'Điều khoản sử dụng',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LegalInfoScreen.terms(),
                      ),
                    ),
                  ),
                  const Divider(),
                  _MenuItem(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Quyền riêng tư',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LegalInfoScreen.privacy(),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          ClipOval(
                            child: HueNetworkImage(
                              url: user.avatarUrl,
                              width: 64,
                              height: 64,
                              borderRadius: 32,
                              placeholderIcon: Icons.person,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(user.name, style: theme.textTheme.titleLarge),
                                Text(
                                  user.email,
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    StatusBadge.neutral('${user.points} điểm'),
                                    StatusBadge.success(
                                      '${user.checkinCount} check-in',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _MenuCard(
                children: [
                  _MenuItem(
                    icon: Icons.edit_outlined,
                    title: 'Chỉnh sửa hồ sơ',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EditProfileScreen(user: user),
                      ),
                    ),
                  ),
                  const Divider(),
                  _MenuItem(
                    icon: Icons.add_location_alt_outlined,
                    title: 'Đóng góp địa điểm mới',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ContributePlaceScreen(),
                      ),
                    ),
                  ),
                  const Divider(),
                  _MenuItem(
                    icon: Icons.place_outlined,
                    title: 'Địa điểm đã đóng góp',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MyContributionsScreen(),
                      ),
                    ),
                  ),
                  const Divider(),
                  _MenuItem(
                    icon: Icons.emoji_events_outlined,
                    title: 'Bảng xếp hạng',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const LeaderboardScreen(),
                      ),
                    ),
                  ),
                  if (user.isAdmin) ...[
                    const Divider(),
                    _MenuItem(
                      icon: Icons.admin_panel_settings_outlined,
                      title: 'Quản trị hệ thống (Admin)',
                      iconColor: AppColors.primary,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminDashboardScreen(),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              _MenuCard(
                children: [
                  _MenuItem(
                    icon: Icons.description_outlined,
                    title: 'Điều khoản sử dụng',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LegalInfoScreen.terms(),
                      ),
                    ),
                  ),
                  const Divider(),
                  _MenuItem(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Quyền riêng tư',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LegalInfoScreen.privacy(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => ref.read(authProvider.notifier).logout(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.errorText,
                  side: const BorderSide(color: AppColors.errorText),
                ),
                icon: const Icon(Icons.logout),
                label: const Text('Đăng xuất'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(children: children),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: iconColor ?? AppColors.textPrimary),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
