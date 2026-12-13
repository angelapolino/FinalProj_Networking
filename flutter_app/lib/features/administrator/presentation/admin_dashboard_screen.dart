import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/dorsu_widgets.dart';
import '../../../core/widgets/profile_avatar_widget.dart';
import '../../../providers/supabase_providers.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;

    return Scaffold(
      body: PeachHeaderBackdrop(
        height: 200,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      ProfileAvatar(
                        imageUrl: profile?.avatarSignedUrl,
                        initials: profile?.initials ?? 'AD',
                        radius: 22,
                        showEditBadge: true,
                        onTap: () => showProfileImageManagerSheet(context),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('System Administration', style: Theme.of(context).textTheme.labelSmall),
                          Text(
                            profile?.fullName ?? 'DORSU ICT Office',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    tooltip: 'Sign Out',
                    onPressed: () async {
                      await ref.read(currentUserProfileProvider.notifier).signOut();
                      if (context.mounted) context.go('/login');
                    },
                    icon: const Icon(Icons.logout_rounded, color: AppColors.textPrimary),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: DorsuCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Registered APs', style: Theme.of(context).textTheme.labelSmall),
                          const SizedBox(height: 6),
                          Text('24 Networks', style: Theme.of(context).textTheme.titleLarge),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DorsuCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Campus Rate', style: Theme.of(context).textTheme.labelSmall),
                          const SizedBox(height: 6),
                          Text('91.4% Today', style: Theme.of(context).textTheme.titleLarge),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Management Modules', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              DorsuCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _AdminActionTile(
                      icon: Icons.photo_camera_outlined,
                      title: 'Administrator Profile Photo',
                      subtitle: 'Upload, replace, or remove your Supabase avatar',
                      onTap: () => showProfileImageManagerSheet(context),
                    ),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    _AdminActionTile(
                      icon: Icons.wifi_tethering_rounded,
                      title: 'Classroom Wi-Fi Networks',
                      subtitle: 'Assign SSID/BSSID access points to rooms',
                      onTap: () {},
                    ),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    _AdminActionTile(
                      icon: Icons.timer_outlined,
                      title: 'Attendance Windows & Grace Periods',
                      subtitle: 'Present: 0-15 mins · Late: 16-30 mins',
                      onTap: () {},
                    ),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    _AdminActionTile(
                      icon: Icons.campaign_outlined,
                      title: 'Publish Campus-Wide Alert',
                      subtitle: 'Broadcast push alerts to students & faculty',
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        backgroundColor: AppColors.surface,
        elevation: 0,
        indicatorColor: Colors.transparent,
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.admin_panel_settings_outlined), label: 'Overview'),
          NavigationDestination(icon: Icon(Icons.router_outlined), label: 'Networks'),
          NavigationDestination(icon: Icon(Icons.analytics_outlined), label: 'Analytics'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
        ],
      ),
    );
  }
}

class _AdminActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AdminActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(title, style: Theme.of(context).textTheme.titleSmall),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.labelSmall),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
      onTap: onTap,
    );
  }
}
