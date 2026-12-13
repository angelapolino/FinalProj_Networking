import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/dorsu_widgets.dart';
import '../../../core/widgets/profile_avatar_widget.dart';
import '../../../providers/supabase_providers.dart';

class InstructorDashboardScreen extends ConsumerStatefulWidget {
  const InstructorDashboardScreen({super.key});

  @override
  ConsumerState<InstructorDashboardScreen> createState() =>
      _InstructorDashboardScreenState();
}

class _InstructorDashboardScreenState
    extends ConsumerState<InstructorDashboardScreen> {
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
                        initials: profile?.initials ?? 'MS',
                        radius: 22,
                        showEditBadge: true,
                        onTap: () => showProfileImageManagerSheet(context),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile?.instructorDetails?.department ?? 'Faculty Portal',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          Text(
                            profile?.fullName ?? 'Prof. Marco Santos',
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
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Expanded(
                      flex: 6,
                      child: DorsuCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Live Session Rate',
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                            ),
                            SizedBox(height: 10),
                            SegmentedAttendanceGauge(
                              percentage: 0.88,
                              centerSubtitle: '37 / 42 Present',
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
                                  Text('Late', style: Theme.of(context).textTheme.labelSmall),
                                  const SizedBox(height: 4),
                                  Text('3 Students', style: Theme.of(context).textTheme.titleMedium),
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
                                  Text('Absent', style: Theme.of(context).textTheme.labelSmall),
                                  const SizedBox(height: 4),
                                  Text('2 Students', style: Theme.of(context).textTheme.titleMedium),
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
              const SizedBox(height: 16),
              DorsuCard(
                onTap: () => showProfileImageManagerSheet(context),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.photo_camera_outlined, color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Instructor Profile Photo', style: Theme.of(context).textTheme.titleSmall),
                          Text(
                            'Upload, replace, or remove your faculty profile image',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              DorsuCard(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryTileGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.qr_code_2_rounded, color: Colors.white),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Backup QR Session', style: Theme.of(context).textTheme.titleSmall),
                          Text(
                            'Generate expiring class QR code for iOS / offline check-in',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text('Assigned Classes Today', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              DorsuCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CS 304 · 8:00 AM - 10:00 AM', style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: 6),
                    Text('Mobile Application Development', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 10),
                    const Wrap(
                      spacing: 8,
                      children: [
                        SubtleTagChip(text: 'IT Laboratory 1'),
                        SubtleTagChip(text: '42 Enrolled'),
                        SubtleTagChip(
                          text: 'Live Monitoring',
                          backgroundColor: AppColors.successSoft,
                          textColor: AppColors.success,
                        ),
                      ],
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
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.class_outlined), label: 'Classes'),
          NavigationDestination(icon: Icon(Icons.qr_code_rounded), label: 'QR Code'),
          NavigationDestination(icon: Icon(Icons.campaign_outlined), label: 'Notices'),
        ],
      ),
    );
  }
}
