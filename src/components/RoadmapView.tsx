import React from 'react';

const PHASES = [
  {
    phase: 'Phase 1 · UI/UX Design & Shell',
    status: 'Completed',
    summary:
      'Reference image analysis, design system tokens, Riverpod + GoRouter navigation, and initial Flutter screens for Authentication, Student, Instructor, and Admin modules.',
  },
  {
    phase: 'Phase 2 · Supabase Auth, PostgreSQL & Storage',
    status: 'Completed in Current Deliverable',
    summary:
      'Supabase Flutter SDK setup, PKCE persistent sessions, role-locked signup triggers, 13 PostgreSQL tables with RLS, private profile-images bucket (5MB + MIME checks), and avatar upload/preview/replace/remove for all 3 roles.',
  },
  {
    phase: 'Phase 3 · Wi-Fi & QR Attendance Engine',
    status: 'Next Step',
    summary:
      'Implement Android foreground/app-resume Wi-Fi BSSID capture, iOS router-event/QR fallback, expiring QR generation, and Supabase Edge Function attendance verification.',
  },
  {
    phase: 'Phase 4 · Real-Time Alerts & FCM',
    status: 'Upcoming',
    summary:
      'Configure Firebase Cloud Messaging (FCM) delivery tokens in Supabase devices table and trigger push alerts for attendance confirmations and campus announcements.',
  },
  {
    phase: 'Phase 5 · Physical Device Testing & Release',
    status: 'Upcoming',
    summary:
      'Test Android & iOS permissions on real smartphones against test access points, audit duplicate-prevention constraints, and prepare Play Store & App Store builds.',
  },
];

export const RoadmapView: React.FC = () => {
  return (
    <div className="space-y-8">
      <section className="bg-white border border-[#ECEEF2] rounded-2xl p-6">
        <h2 className="text-lg font-bold text-[#14151A] mb-1">Incremental Development Plan</h2>
        <p className="text-sm text-[#6B7280] mb-6">
          Structured progression from Phase 1 UI/UX foundation and Phase 2 Supabase backend to production Android and iOS deployment.
        </p>
        <div className="space-y-3">
          {PHASES.map((item) => (
            <div
              key={item.phase}
              className="bg-[#F7F8FA] rounded-2xl p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
            >
              <div>
                <h3 className="text-sm font-bold text-[#14151A]">{item.phase}</h3>
                <p className="text-xs text-[#6B7280] mt-1 leading-relaxed max-w-3xl">
                  {item.summary}
                </p>
              </div>
              <span
                className={`text-xs font-semibold shrink-0 ${
                  item.status.includes('Completed')
                    ? 'text-[#22C55E]'
                    : item.status === 'Next Step'
                      ? 'text-[#FA6423]'
                      : 'text-[#6B7280]'
                }`}
              >
                {item.status}
              </span>
            </div>
          ))}
        </div>
      </section>

      <section className="grid grid-cols-1 md:grid-cols-2 gap-6">
        <div className="bg-white border border-[#ECEEF2] rounded-2xl p-6 space-y-3">
          <h3 className="text-base font-bold text-[#14151A]">
            Supabase Dashboard Checklist
          </h3>
          <ul className="space-y-2.5 text-xs text-[#6B7280] leading-relaxed">
            <li>
              <strong className="text-[#14151A]">1. Project Keys:</strong> Copy Project URL &amp; Publishable (anon) Key into <code>flutter_app/.env</code> for <code>--dart-define-from-file=.env</code>.
            </li>
            <li>
              <strong className="text-[#14151A]">2. SQL Migrations:</strong> Run <code>001_initial_schema.sql</code>, <code>002_rls_policies.sql</code>, and <code>003_storage_profile_images.sql</code> in order.
            </li>
            <li>
              <strong className="text-[#14151A]">3. Admin Account Seeding:</strong> Create initial admin via Supabase Auth Dashboard, then update <code>profiles.role = &apos;admin&apos;</code> in SQL Editor.
            </li>
          </ul>
        </div>

        <div className="bg-white border border-[#ECEEF2] rounded-2xl p-6 space-y-3">
          <h3 className="text-base font-bold text-[#14151A]">
            Android &amp; iOS Platform Boundaries
          </h3>
          <ul className="space-y-2.5 text-xs text-[#6B7280] leading-relaxed">
            <li>
              <strong className="text-[#14151A]">Profile Photo Permissions:</strong> Add Android camera/gallery permissions in <code>AndroidManifest.xml</code> and <code>NSCameraUsageDescription</code> / <code>NSPhotoLibraryUsageDescription</code> in iOS <code>Info.plist</code>.
            </li>
            <li>
              <strong className="text-[#14151A]">Wi-Fi Attendance (Phase 3):</strong> Android uses foreground/resume BSSID checks; iOS uses authorized campus router events or QR backup.
            </li>
            <li>
              <strong className="text-[#14151A]">Push Notifications (Phase 4):</strong> FCM tokens are stored per device in <code>public.devices</code> for targeted campus alerts.
            </li>
          </ul>
        </div>
      </section>
    </div>
  );
};
