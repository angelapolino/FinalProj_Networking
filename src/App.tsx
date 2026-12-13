/**
 * @license
 * SPDX-License-Identifier: Apache-2.0
 */

import { useState } from 'react';
import { ArchitectureView } from './components/ArchitectureView';
import { DesignSystemView } from './components/DesignSystemView';
import { MobilePreview } from './components/MobilePreview';
import { RoadmapView } from './components/RoadmapView';
import {
  SAMPLE_ALERTS,
  SAMPLE_SESSIONS,
  type CampusAlert,
  type ClassSession,
  type MobileScreenId,
  type PlatformMode,
  type PreviewRole,
} from './data/phase1Data';

type StudioTab = 'preview' | 'design' | 'architecture' | 'roadmap';

const SCREEN_LINKS: { id: MobileScreenId; label: string; group: string }[] = [
  { id: 'splash', label: 'Splash Screen', group: 'Auth' },
  { id: 'login', label: 'Login Screen', group: 'Auth' },
  { id: 'register', label: 'Student Registration', group: 'Auth' },
  { id: 'student-home', label: 'Student Home', group: 'Student' },
  { id: 'student-dashboard', label: 'Student Dashboard', group: 'Student' },
  { id: 'wifi-verify', label: 'Wi-Fi Attendance', group: 'Student' },
  { id: 'qr-scan', label: 'QR Backup Scanner', group: 'Student' },
  { id: 'student-alerts', label: 'Campus Alerts', group: 'Student' },
  { id: 'student-profile', label: 'Profile & Settings', group: 'Student' },
  { id: 'instructor-dashboard', label: 'Instructor Dashboard', group: 'Instructor' },
  { id: 'admin-dashboard', label: 'Admin Dashboard', group: 'Admin' },
];

export default function App() {
  const [activeTab, setActiveTab] = useState<StudioTab>('preview');
  const [screen, setScreen] = useState<MobileScreenId>('student-home');
  const [role, setRole] = useState<PreviewRole>('student');
  const [platform, setPlatform] = useState<PlatformMode>('android');
  const [sessions, setSessions] = useState<ClassSession[]>(SAMPLE_SESSIONS);
  const [alerts, setAlerts] = useState<CampusAlert[]>(SAMPLE_ALERTS);

  const handleVerifyAttendance = (sessionId: string, method: 'Campus Wi-Fi' | 'QR Backup') => {
    const nowTime = new Date().toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' });
    setSessions((prev) =>
      prev.map((s) =>
        s.id === sessionId
          ? { ...s, status: 'Present', verifiedVia: method, timeIn: nowTime }
          : s,
      ),
    );
    const verifiedSession = sessions.find((s) => s.id === sessionId);
    if (verifiedSession) {
      setAlerts((prev) => [
        {
          id: `verify-${Date.now()}`,
          category: 'Attendance',
          title: `${verifiedSession.code} attendance recorded at ${nowTime}`,
          message: `Verified via ${method} for ${verifiedSession.room} (${verifiedSession.title}).`,
          timestamp: `Today · ${nowTime}`,
          priority: false,
          read: false,
        },
        ...prev,
      ]);
    }
  };

  const handleMarkAlertRead = (alertId: string) => {
    setAlerts((prev) => prev.map((a) => (a.id === alertId ? { ...a, read: true } : a)));
  };

  const handleResetDemo = () => {
    setSessions(SAMPLE_SESSIONS);
    setAlerts(SAMPLE_ALERTS);
    setRole('student');
    setScreen('splash');
    setActiveTab('preview');
  };

  return (
    <div className="min-h-screen flex flex-col bg-[#F6F7F9] text-[#14151A]">
      {/* Strict 3-Zone Top Bar Contract */}
      <header className="sticky top-0 z-30 bg-white/90 backdrop-blur-md border-b border-[#ECEEF2]">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 h-16 flex items-center justify-between gap-8">
          <button
            type="button"
            onClick={() => setActiveTab('preview')}
            className="text-lg font-bold tracking-tight text-[#14151A] whitespace-nowrap shrink-0"
          >
            DORSU SmartConnect
          </button>

          <nav className="hidden md:flex items-center gap-7 text-sm font-medium">
            {[
              { id: 'preview' as const, label: 'Interactive App' },
              { id: 'design' as const, label: 'Design System' },
              { id: 'architecture' as const, label: 'Architecture' },
              { id: 'roadmap' as const, label: 'Phase Roadmap' },
            ].map((item) => (
              <button
                key={item.id}
                type="button"
                onClick={() => setActiveTab(item.id)}
                className={`whitespace-nowrap shrink-0 py-1 transition-colors border-b-2 ${
                  activeTab === item.id
                    ? 'border-[#FA6423] text-[#14151A] font-semibold'
                    : 'border-transparent text-[#6B7280] hover:text-[#14151A]'
                }`}
              >
                {item.label}
              </button>
            ))}
          </nav>

          <div className="shrink-0">
            <button
              type="button"
              onClick={handleResetDemo}
              className="px-4 py-2 text-xs font-semibold text-white bg-[#FA6423] rounded-xl hover:bg-[#E04D0F] transition-colors whitespace-nowrap shrink-0"
            >
              Restart Flow
            </button>
          </div>
        </div>

        {/* Mobile sub-navigation */}
        <div className="md:hidden border-t border-[#ECEEF2] px-4 py-2 flex items-center gap-4 overflow-x-auto no-scrollbar text-xs font-medium">
          {[
            { id: 'preview' as const, label: 'Interactive App' },
            { id: 'design' as const, label: 'Design System' },
            { id: 'architecture' as const, label: 'Architecture' },
            { id: 'roadmap' as const, label: 'Phase Roadmap' },
          ].map((item) => (
            <button
              key={item.id}
              type="button"
              onClick={() => setActiveTab(item.id)}
              className={`whitespace-nowrap shrink-0 py-1 ${
                activeTab === item.id ? 'text-[#FA6423] font-semibold' : 'text-[#6B7280]'
              }`}
            >
              {item.label}
            </button>
          ))}
        </div>
      </header>

      <main className="flex-1 max-w-7xl w-full mx-auto px-4 sm:px-6 py-8">
        {activeTab === 'preview' && (
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
            {/* Left / Desktop Screen & Platform Controls */}
            <div className="lg:col-span-5 space-y-6">
              <div className="bg-white border border-[#ECEEF2] rounded-2xl p-6 space-y-4">
                <div>
                  <p className="text-xs font-medium text-[#FA6423]">
                    Phase 2 · Supabase Backend &amp; Davao Oriental State University
                  </p>
                  <h1 className="text-2xl font-bold tracking-tight text-[#14151A] mt-1">
                    Cross-Platform Flutter UI &amp; Supabase Prototype
                  </h1>
                  <p className="text-sm text-[#6B7280] mt-2 leading-relaxed">
                    Inspect and interact with the Phase 2 Flutter screens wired to Supabase Auth, PostgreSQL RLS, and profile-images storage. Tap any role avatar to test image validation, preview, replacement, and removal.
                  </p>
                </div>

                {/* Android vs iOS Platform Toggle */}
                <div className="pt-2">
                  <p className="text-xs font-semibold text-[#14151A] mb-2">
                    Target Device Behavior
                  </p>
                  <div className="grid grid-cols-2 gap-2 p-1 bg-[#F7F8FA] rounded-xl">
                    <button
                      type="button"
                      onClick={() => setPlatform('android')}
                      className={`py-2 px-3 rounded-lg text-xs font-semibold transition-colors ${
                        platform === 'android'
                          ? 'bg-white text-[#14151A] shadow-sm'
                          : 'text-[#6B7280]'
                      }`}
                    >
                      Android (Wi-Fi + QR)
                    </button>
                    <button
                      type="button"
                      onClick={() => setPlatform('ios')}
                      className={`py-2 px-3 rounded-lg text-xs font-semibold transition-colors ${
                        platform === 'ios'
                          ? 'bg-white text-[#14151A] shadow-sm'
                          : 'text-[#6B7280]'
                      }`}
                    >
                      iOS (Router / QR Backup)
                    </button>
                  </div>
                </div>
              </div>

              {/* Screen Jump Navigator */}
              <div className="bg-white border border-[#ECEEF2] rounded-2xl p-6">
                <div className="flex items-center justify-between mb-3">
                  <h2 className="text-sm font-bold text-[#14151A]">Phase 1 Screen Navigator</h2>
                  <span className="text-xs text-[#6B7280] tabular-nums">11 Screens</span>
                </div>
                <div className="grid grid-cols-2 gap-2">
                  {SCREEN_LINKS.map((item) => {
                    const active = screen === item.id;
                    return (
                      <button
                        key={item.id}
                        type="button"
                        onClick={() => {
                          setScreen(item.id);
                          if (item.group === 'Instructor') setRole('instructor');
                          else if (item.group === 'Admin') setRole('admin');
                          else if (item.group === 'Student') setRole('student');
                        }}
                        className={`text-left px-3 py-2.5 rounded-xl border text-xs transition-colors ${
                          active
                            ? 'bg-[#FFF1EA] border-[#FA6423]/40 text-[#FA6423] font-semibold'
                            : 'bg-[#F7F8FA] border-transparent text-[#14151A] hover:bg-[#ECEEF2]'
                        }`}
                      >
                        <div className="truncate">{item.label}</div>
                        <div className="text-[10px] text-[#6B7280] font-normal mt-0.5">
                          {item.group}
                        </div>
                      </button>
                    );
                  })}
                </div>
              </div>
            </div>

            {/* Right Interactive Phone Canvas */}
            <div className="lg:col-span-7 flex flex-col items-center">
              <MobilePreview
                screen={screen}
                onNavigate={setScreen}
                role={role}
                onRoleChange={setRole}
                platform={platform}
                sessions={sessions}
                alerts={alerts}
                onVerifyAttendance={handleVerifyAttendance}
                onMarkAlertRead={handleMarkAlertRead}
              />
            </div>
          </div>
        )}

        {activeTab === 'design' && <DesignSystemView />}
        {activeTab === 'architecture' && <ArchitectureView />}
        {activeTab === 'roadmap' && <RoadmapView />}
      </main>
    </div>
  );
}
