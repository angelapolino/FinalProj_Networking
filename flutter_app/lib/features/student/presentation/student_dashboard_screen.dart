import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/dorsu_widgets.dart';
import '../../../core/widgets/profile_avatar_widget.dart';
import '../../../data/models/user_profile.dart';
import '../../../providers/supabase_providers.dart';

class StudentDashboardScreen extends ConsumerStatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  ConsumerState<StudentDashboardScreen> createState() =>
      _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends ConsumerState<StudentDashboardScreen> {
  int _bottomTabIndex = 0; // 0: Home, 1: Overview, 2: Alerts, 3: Profile
  int _selectedQuickCategory = 0;
  int _selectedFilterTab = 0; // 0: All, 1: Present, 2: Late, 3: Absent
  bool _autoWifiEnabled = true;

  final List<String> _filterTabs = const ['All Classes', 'Present', 'Late', 'Absent'];

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;

    return Scaffold(
      body: IndexedStack(
        index: _bottomTabIndex,
        children: [
          _buildHomeTab(context, profile),
          _buildOverviewTab(context),
          _buildAlertsTab(context),
          _buildProfileTab(context, profile),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.borderSubtle)),
        ),
        child: NavigationBar(
          height: 68,
          backgroundColor: AppColors.surface,
          elevation: 0,
          indicatorColor: Colors.transparent,
          selectedIndex: _bottomTabIndex,
          onDestinationSelected: (index) => setState(() => _bottomTabIndex = index),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: AppColors.textSecondary),
              selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view_rounded, color: AppColors.textSecondary),
              selectedIcon: Icon(Icons.grid_view_rounded, color: AppColors.primary),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.notifications_none_rounded, color: AppColors.textSecondary),
              selectedIcon: Icon(Icons.notifications_rounded, color: AppColors.primary),
              label: 'Alerts',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded, color: AppColors.textSecondary),
              selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeTab(BuildContext context, UserProfile? profile) {
    return PeachHeaderBackdrop(
      height: 240,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ProfileAvatar(
                  imageUrl: profile?.avatarSignedUrl,
                  initials: profile?.initials ?? 'JD',
                  radius: 21,
                  onTap: () => setState(() => _bottomTabIndex = 3),
                ),
                Column(
                  children: [
                    Text(
                      'Campus Network',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: 2),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.wifi_rounded, size: 15, color: AppColors.textPrimary),
                        SizedBox(width: 4),
                        Text(
                          'DORSU-ITLab1 · Ready',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                HeaderNotificationButton(
                  unreadCount: 2,
                  onPressed: () => setState(() => _bottomTabIndex = 2),
                ),
              ],
            ),
            const SizedBox(height: 18),

            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white),
              ),
              child: const Row(
                children: [
                  Icon(Icons.search_rounded, color: AppColors.textSecondary, size: 21),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Search subjects, rooms, or alerts',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                    ),
                  ),
                  Icon(Icons.tune_rounded, color: AppColors.textSecondary, size: 20),
                ],
              ),
            ),
            const SizedBox(height: 22),

            Text('Active Class Session', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),

            DorsuCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'CS 304 · Window Open',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const Icon(Icons.verified_rounded, color: AppColors.success, size: 20),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Mobile Application Development',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SubtleTagChip(text: 'IT Laboratory 1'),
                      SubtleTagChip(text: '8:00 AM - 10:00 AM'),
                      SubtleTagChip(
                        text: 'Wi-Fi Ready',
                        backgroundColor: AppColors.successSoft,
                        textColor: AppColors.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Prof. M. Santos · 42 Enrolled',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const Text(
                        'Phase 3 Verification →',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Quick Access', style: Theme.of(context).textTheme.titleMedium),
                Text(
                  'See all',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                QuickCategoryTile(
                  icon: Icons.grid_view_rounded,
                  label: 'All',
                  isActive: _selectedQuickCategory == 0,
                  onTap: () => setState(() => _selectedQuickCategory = 0),
                ),
                QuickCategoryTile(
                  icon: Icons.wifi_rounded,
                  label: 'Wi-Fi',
                  isActive: _selectedQuickCategory == 1,
                  onTap: () => setState(() => _selectedQuickCategory = 1),
                ),
                QuickCategoryTile(
                  icon: Icons.qr_code_scanner_rounded,
                  label: 'QR Scan',
                  isActive: _selectedQuickCategory == 2,
                  onTap: () => setState(() => _selectedQuickCategory = 2),
                ),
                QuickCategoryTile(
                  icon: Icons.calendar_today_rounded,
                  label: 'Schedule',
                  isActive: _selectedQuickCategory == 3,
                  onTap: () => setState(() => _selectedQuickCategory = 3),
                ),
                QuickCategoryTile(
                  icon: Icons.campaign_outlined,
                  label: 'Alerts',
                  isActive: _selectedQuickCategory == 4,
                  onTap: () => setState(() => _bottomTabIndex = 2),
                ),
              ],
            ),
            const SizedBox(height: 22),

            Text('Upcoming Today', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            DorsuCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('IT 312 · 10:30 AM', style: Theme.of(context).textTheme.labelSmall),
                  const SizedBox(height: 6),
                  Text(
                    'Information Assurance & Security',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  const Wrap(
                    spacing: 8,
                    children: [
                      SubtleTagChip(text: 'Academic Bldg 204'),
                      SubtleTagChip(text: '10:30 AM - 12:00 PM'),
                      SubtleTagChip(text: 'QR Backup'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab(BuildContext context) {
    return PeachHeaderBackdrop(
      height: 190,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 44),
                Text('Dashboard', style: Theme.of(context).textTheme.titleLarge),
                HeaderNotificationButton(
                  unreadCount: 2,
                  onPressed: () => setState(() => _bottomTabIndex = 2),
                ),
              ],
            ),
            const SizedBox(height: 20),

            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 6,
                    child: DorsuCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Overview', style: Theme.of(context).textTheme.titleSmall),
                              const Icon(Icons.more_horiz, color: AppColors.textSecondary, size: 18),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'On-Time Streak: 12d',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const SegmentedAttendanceGauge(
                            percentage: 0.92,
                            centerSubtitle: 'Attendance Rate',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 4,
                    child: Column(
                      children: [
                        Expanded(
                          child: DorsuCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primarySoft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    color: AppColors.primary,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  '18 Classes',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  'Present',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: DorsuCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Late Count',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.schedule_rounded,
                                      color: AppColors.warning,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '2',
                                      style: Theme.of(context).textTheme.titleLarge,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            DorsuCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.wifi_rounded, color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Registered Campus Wi-Fi', style: Theme.of(context).textTheme.labelSmall),
                        const SizedBox(height: 2),
                        Text('DORSU-ITLab1 · Verified', style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Row(
              children: List.generate(_filterTabs.length, (i) {
                final active = i == _selectedFilterTab;
                return GestureDetector(
                  onTap: () => setState(() => _selectedFilterTab = i),
                  child: Container(
                    margin: const EdgeInsets.only(right: 22),
                    padding: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: active ? AppColors.primary : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      _filterTabs[i],
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                        color: active ? AppColors.primary : AppColors.textSecondary,
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),

            DorsuCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Today · 8:02 AM via Campus Wi-Fi', style: Theme.of(context).textTheme.labelSmall),
                  const SizedBox(height: 6),
                  Text('Mobile Application Development', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  const Wrap(
                    spacing: 8,
                    children: [
                      SubtleTagChip(
                        text: 'PRESENT',
                        backgroundColor: AppColors.successSoft,
                        textColor: AppColors.success,
                      ),
                      SubtleTagChip(text: 'IT Laboratory 1'),
                      SubtleTagChip(text: 'CS 304'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertsTab(BuildContext context) {
    return PeachHeaderBackdrop(
      height: 170,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            Center(
              child: Text('Campus Alerts', style: Theme.of(context).textTheme.titleLarge),
            ),
            const SizedBox(height: 20),
            DorsuCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SubtleTagChip(
                    text: 'ATTENDANCE CONFIRMED',
                    backgroundColor: AppColors.successSoft,
                    textColor: AppColors.success,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'CS 304 attendance recorded at 8:02 AM',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Verified via IT Laboratory 1 gateway and registered device token.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            DorsuCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SubtleTagChip(
                    text: 'GENERAL ANNOUNCEMENT',
                    backgroundColor: AppColors.primarySoft,
                    textColor: AppColors.primary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'DORSU Foundation Week Assembly',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Morning classes on Friday will hold assembly attendance at the University Gymnasium.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTab(BuildContext context, UserProfile? profile) {
    return PeachHeaderBackdrop(
      height: 240,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 44),
                Text('Profile', style: Theme.of(context).textTheme.titleLarge),
                HeaderNotificationButton(
                  onPressed: () => setState(() => _bottomTabIndex = 2),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: ProfileAvatar(
                imageUrl: profile?.avatarSignedUrl,
                initials: profile?.initials ?? 'JD',
                radius: 42,
                showEditBadge: true,
                onTap: () => showProfileImageManagerSheet(context),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                profile?.fullName ?? 'Juan Dela Cruz',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                profile?.subtitle ?? 'BS Information Technology · 2024-01482',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 18),

            Row(
              children: [
                Expanded(
                  child: DorsuCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Attendance', style: Theme.of(context).textTheme.labelSmall),
                        const SizedBox(height: 4),
                        Text('92%', style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DorsuCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('On-Time', style: Theme.of(context).textTheme.labelSmall),
                        const SizedBox(height: 4),
                        Text('18', style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DorsuCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Subjects', style: Theme.of(context).textTheme.labelSmall),
                        const SizedBox(height: 4),
                        Text('6', style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            DorsuCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.wifi_find_rounded, size: 22, color: AppColors.textPrimary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Auto Wi-Fi Check-in',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  Switch(
                    value: _autoWifiEnabled,
                    onChanged: (val) => setState(() => _autoWifiEnabled = val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text('General', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 10),
            DorsuCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _ProfileListTile(
                    icon: Icons.photo_camera_outlined,
                    label: 'Manage Profile Photo',
                    onTap: () => showProfileImageManagerSheet(context),
                  ),
                  const Divider(height: 1, color: AppColors.borderSubtle),
                  _ProfileListTile(
                    icon: Icons.devices_rounded,
                    label: 'Registered Device & Permissions',
                    onTap: () {},
                  ),
                  const Divider(height: 1, color: AppColors.borderSubtle),
                  _ProfileListTile(
                    icon: Icons.logout_rounded,
                    label: 'Sign Out',
                    onTap: () async {
                      await ref.read(currentUserProfileProvider.notifier).signOut();
                      if (context.mounted) context.go('/login');
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileListTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ProfileListTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, size: 21, color: AppColors.textPrimary),
      title: Text(label, style: Theme.of(context).textTheme.titleSmall),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
      onTap: onTap,
    );
  }
}
