import React, { useState } from 'react';
import {
  Bell,
  Calendar,
  Camera,
  CheckCircle2,
  ChevronLeft,
  ChevronRight,
  Clock,
  Image as ImageIcon,
  LayoutGrid,
  Lock,
  LogOut,
  Mail,
  Megaphone,
  MoreHorizontal,
  QrCode,
  Router,
  Search,
  Settings,
  ShieldCheck,
  SlidersHorizontal,
  Smartphone,
  Trash2,
  User,
  Wifi,
  WifiOff,
  X,
} from 'lucide-react';
import {
  CAMPUS_DEFAULT_AP,
  type CampusAlert,
  type ClassSession,
  type MobileScreenId,
  type PlatformMode,
  type PreviewRole,
} from './previewHelpers';
import { SegmentedGauge } from './SegmentedGauge';

interface MobilePreviewProps {
  screen: MobileScreenId;
  onNavigate: (screen: MobileScreenId) => void;
  role: PreviewRole;
  onRoleChange: (role: PreviewRole) => void;
  platform: PlatformMode;
  sessions: ClassSession[];
  alerts: CampusAlert[];
  onVerifyAttendance: (sessionId: string, method: 'Campus Wi-Fi' | 'QR Backup') => void;
  onMarkAlertRead: (alertId: string) => void;
}

export const MobilePreview: React.FC<MobilePreviewProps> = ({
  screen,
  onNavigate,
  role,
  onRoleChange,
  platform,
  sessions,
  alerts,
  onVerifyAttendance,
  onMarkAlertRead,
}) => {
  const [searchQuery, setSearchQuery] = useState('');
  const [activeCategory, setActiveCategory] = useState<'all' | 'wifi' | 'qr' | 'schedule' | 'alerts'>('all');
  const [dashboardFilter, setDashboardFilter] = useState<'All' | 'Present' | 'Late' | 'Absent'>('All');
  const [autoWifiEnabled, setAutoWifiEnabled] = useState(true);
  const [loginEmail, setLoginEmail] = useState('juan.delacruz@dorsu.edu.ph');
  const [loginPassword, setLoginPassword] = useState('••••••••');
  const [carouselIdx, setCarouselIdx] = useState(0);
  const [qrGenerated, setQrGenerated] = useState(true);
  const [adminGraceMins, setAdminGraceMins] = useState(15);
  const [avatars, setAvatars] = useState<Record<PreviewRole, string | null>>({
    student: null,
    instructor: null,
    admin: null,
  });
  const [photoModalRole, setPhotoModalRole] = useState<PreviewRole | null>(null);
  const [pendingPreviewUrl, setPendingPreviewUrl] = useState<string | null>(null);
  const [pendingFileInfo, setPendingFileInfo] = useState<string | null>(null);
  const [photoError, setPhotoError] = useState<string | null>(null);

  const handleSelectPhotoFile = (e: React.ChangeEvent<HTMLInputElement>) => {
    setPhotoError(null);
    const file = e.target.files?.[0];
    if (!file) return;

    const allowedTypes = ['image/jpeg', 'image/png', 'image/webp'];
    const ext = file.name.split('.').pop()?.toLowerCase() ?? '';
    const allowedExt = ['jpg', 'jpeg', 'png', 'webp'].includes(ext);

    if (!allowedTypes.includes(file.type) || !allowedExt) {
      setPhotoError('Unsupported format. Please select a JPG, JPEG, PNG, or WebP image.');
      return;
    }

    if (file.size > 5 * 1024 * 1024) {
      setPhotoError('Image exceeds the 5 MB maximum upload limit.');
      return;
    }

    const reader = new FileReader();
    reader.onload = () => {
      setPendingPreviewUrl(String(reader.result));
      setPendingFileInfo(`${file.name} (${Math.round(file.size / 1024)} KB)`);
    };
    reader.readAsDataURL(file);
  };

  const openPhotoManager = (targetRole: PreviewRole) => {
    setPhotoModalRole(targetRole);
    setPendingPreviewUrl(null);
    setPendingFileInfo(null);
    setPhotoError(null);
  };

  const unreadAlerts = alerts.filter((a) => !a.read).length;
  const presentCount = sessions.filter((s) => s.status === 'Present').length;
  const lateCount = sessions.filter((s) => s.status === 'Late').length;
  const absentCount = sessions.filter((s) => s.status === 'Absent').length;
  const attendancePct = Math.round(((presentCount + lateCount * 0.5) / Math.max(1, sessions.length)) * 100);

  const filteredSessions = sessions.filter((s) => {
    const matchesSearch =
      s.title.toLowerCase().includes(searchQuery.toLowerCase()) ||
      s.code.toLowerCase().includes(searchQuery.toLowerCase()) ||
      s.room.toLowerCase().includes(searchQuery.toLowerCase());
    if (!matchesSearch) return false;
    if (dashboardFilter === 'All') return true;
    return s.status === dashboardFilter;
  });

  const activeSession = sessions[carouselIdx % sessions.length];

  const renderBottomNav = (activeTab: 'home' | 'dashboard' | 'alerts' | 'profile') => (
    <div className="shrink-0 bg-white border-t border-[#ECEEF2] px-3 pt-2 pb-4 grid grid-cols-4 items-center">
      {[
        { id: 'home' as const, label: 'Home', icon: LayoutGrid, target: 'student-home' as MobileScreenId },
        { id: 'dashboard' as const, label: 'Dashboard', icon: CheckCircle2, target: 'student-dashboard' as MobileScreenId },
        { id: 'alerts' as const, label: 'Alerts', icon: Bell, target: 'student-alerts' as MobileScreenId },
        { id: 'profile' as const, label: 'Profile', icon: User, target: 'student-profile' as MobileScreenId },
      ].map((tab) => {
        const Icon = tab.icon;
        const isActive = activeTab === tab.id;
        return (
          <button
            key={tab.id}
            type="button"
            onClick={() => onNavigate(tab.target)}
            className="flex flex-col items-center justify-center gap-1 min-h-[44px] transition-colors"
          >
            <Icon
              size={20}
              strokeWidth={isActive ? 2.2 : 1.75}
              className={isActive ? 'text-[#FA6423]' : 'text-[#6B7280]'}
            />
            <span
              className={`text-[10.5px] leading-none ${
                isActive ? 'font-semibold text-[#FA6423]' : 'font-medium text-[#6B7280]'
              }`}
            >
              {tab.label}
            </span>
          </button>
        );
      })}
    </div>
  );

  return (
    <div className="w-full max-w-[390px] mx-auto bg-[#F7F8FA] rounded-[42px] border-[8px] border-[#18181B] shadow-2xl overflow-hidden flex flex-col h-[780px] relative select-none">
      {/* iOS/Android Top Status Bar */}
      <div className="shrink-0 h-8 px-6 pt-2 flex items-center justify-between text-[11px] font-semibold text-[#14151A] bg-[#FDE2D2]">
        <span className="tabular-nums">9:41</span>
        <div className="w-20 h-4 bg-[#14151A] rounded-full" aria-hidden="true" />
        <div className="flex items-center gap-1.5 text-[10px]">
          <Wifi size={12} />
          <span>100%</span>
        </div>
      </div>

      {/* Screen Content */}
      <div className="flex-1 overflow-y-auto no-scrollbar flex flex-col">
        {screen === 'splash' && (
          <div
            className="flex-1 flex flex-col items-center justify-between p-8 text-center"
            style={{
              background: 'linear-gradient(180deg, #FDE2D2 0%, #FEF2EA 48%, #F7F8FA 100%)',
            }}
          >
            <div />
            <div className="flex flex-col items-center">
              <div
                className="w-20 h-20 rounded-[24px] flex items-center justify-center text-white shadow-lg mb-6"
                style={{
                  background: 'linear-gradient(135deg, #FF844B 0%, #F45618 100%)',
                }}
              >
                <Wifi size={38} />
              </div>
              <h2 className="text-[22px] font-bold tracking-tight text-[#14151A]">
                DORSU SmartConnect
              </h2>
              <p className="text-[13px] text-[#6B7280] mt-2 max-w-[230px]">
                Campus Wi-Fi Attendance &amp; Real-Time Alert System
              </p>
            </div>
            <div className="w-full space-y-4">
              <button
                type="button"
                onClick={() => onNavigate('login')}
                className="w-full h-12 rounded-2xl bg-[#FA6423] text-white text-sm font-semibold hover:bg-[#E04D0F] transition-colors"
              >
                Continue to Sign In
              </button>
              <p className="text-[11px] font-medium text-[#6B7280]">
                Davao Oriental State University
              </p>
            </div>
          </div>
        )}

        {screen === 'login' && (
          <div
            className="flex-1 p-5 flex flex-col"
            style={{
              background: 'linear-gradient(180deg, #FDE2D2 0%, #FEF2EA 35%, #F7F8FA 62%)',
            }}
          >
            <div className="flex items-center gap-3 mt-2 mb-5">
              <div
                className="w-11 h-11 rounded-[14px] flex items-center justify-center text-white shrink-0"
                style={{ background: 'linear-gradient(135deg, #FF844B 0%, #F45618 100%)' }}
              >
                <Wifi size={22} />
              </div>
              <div>
                <h2 className="text-[17px] font-bold text-[#14151A] leading-tight">
                  DORSU SmartConnect
                </h2>
                <p className="text-[12px] text-[#6B7280]">Mati City Main Campus</p>
              </div>
            </div>

            <h3 className="text-[21px] font-bold text-[#14151A]">Welcome back</h3>
            <p className="text-[12.5px] text-[#6B7280] mt-1 mb-4">
              Select a role to preview authentication and role-based routing.
            </p>

            {/* Role Selector */}
            <div className="bg-white border border-[#ECEEF2] rounded-2xl p-1.5 grid grid-cols-3 gap-1 mb-4">
              {(['student', 'instructor', 'admin'] as PreviewRole[]).map((r) => (
                <button
                  key={r}
                  type="button"
                  onClick={() => {
                    onRoleChange(r);
                    setLoginEmail(
                      r === 'student'
                        ? 'juan.delacruz@dorsu.edu.ph'
                        : r === 'instructor'
                          ? 'marco.santos@dorsu.edu.ph'
                          : 'ict.admin@dorsu.edu.ph',
                    );
                  }}
                  className={`py-2 rounded-xl text-[12px] font-semibold capitalize transition-colors ${
                    role === r ? 'bg-[#FA6423] text-white' : 'text-[#6B7280]'
                  }`}
                >
                  {r}
                </button>
              ))}
            </div>

            <div className="bg-white border border-[#ECEEF2] rounded-2xl p-4 space-y-3.5">
              <div>
                <label className="block text-[12px] font-semibold text-[#14151A] mb-1.5">
                  Institutional Email
                </label>
                <div className="flex items-center gap-2.5 h-11 px-3 rounded-xl border border-[#ECEEF2] bg-[#FAF6F4]">
                  <Mail size={16} className="text-[#6B7280]" />
                  <input
                    type="email"
                    value={loginEmail}
                    onChange={(e) => setLoginEmail(e.target.value)}
                    className="w-full bg-transparent text-[13px] text-[#14151A] outline-none"
                  />
                </div>
              </div>
              <div>
                <label className="block text-[12px] font-semibold text-[#14151A] mb-1.5">
                  Password
                </label>
                <div className="flex items-center gap-2.5 h-11 px-3 rounded-xl border border-[#ECEEF2] bg-[#FAF6F4]">
                  <Lock size={16} className="text-[#6B7280]" />
                  <input
                    type="password"
                    value={loginPassword}
                    onChange={(e) => setLoginPassword(e.target.value)}
                    className="w-full bg-transparent text-[13px] text-[#14151A] outline-none"
                  />
                </div>
              </div>
              <button
                type="button"
                onClick={() =>
                  onNavigate(
                    role === 'student'
                      ? 'student-home'
                      : role === 'instructor'
                        ? 'instructor-dashboard'
                        : 'admin-dashboard',
                  )
                }
                className="w-full h-11 rounded-xl bg-[#FA6423] text-white text-[13.5px] font-semibold hover:bg-[#E04D0F] transition-colors capitalize"
              >
                Sign In as {role}
              </button>
            </div>

            <div className="mt-5 text-center text-[12.5px] text-[#6B7280]">
              New DORSU student?{' '}
              <button
                type="button"
                onClick={() => onNavigate('register')}
                className="font-semibold text-[#FA6423]"
              >
                Create Account
              </button>
            </div>
          </div>
        )}

        {screen === 'register' && (
          <div
            className="flex-1 p-5 flex flex-col"
            style={{
              background: 'linear-gradient(180deg, #FDE2D2 0%, #FEF2EA 28%, #F7F8FA 55%)',
            }}
          >
            <div className="flex items-center gap-3 mb-4">
              <button
                type="button"
                onClick={() => onNavigate('login')}
                className="w-9 h-9 rounded-full bg-white/85 flex items-center justify-center text-[#14151A]"
                aria-label="Back to login"
              >
                <ChevronLeft size={18} />
              </button>
              <h2 className="text-[17px] font-bold text-[#14151A]">Student Registration</h2>
            </div>

            <div className="bg-white border border-[#ECEEF2] rounded-2xl p-4 space-y-3">
              {[
                { label: 'Full Name', value: 'Juan Dela Cruz' },
                { label: 'DORSU Student ID', value: '2024-01482' },
                { label: 'Program / Course', value: 'BS Information Technology' },
                { label: 'Year & Section', value: '3rd Year · BSIT-3A' },
                { label: 'Institutional Email', value: 'juan.delacruz@dorsu.edu.ph' },
              ].map((field) => (
                <div key={field.label}>
                  <label className="block text-[11.5px] font-semibold text-[#14151A] mb-1">
                    {field.label}
                  </label>
                  <input
                    type="text"
                    defaultValue={field.value}
                    className="w-full h-10 px-3 rounded-xl border border-[#ECEEF2] text-[12.5px] text-[#14151A] bg-[#FAF6F4] outline-none"
                  />
                </div>
              ))}
              <button
                type="button"
                onClick={() => {
                  onRoleChange('student');
                  onNavigate('student-home');
                }}
                className="w-full h-11 rounded-xl bg-[#FA6423] text-white text-[13.5px] font-semibold mt-2"
              >
                Register Student Account
              </button>
            </div>
          </div>
        )}

        {screen === 'student-home' && (
          <div
            className="flex-1 flex flex-col"
            style={{
              background: 'linear-gradient(180deg, #FDE2D2 0%, #FEF2EA 32%, #F7F8FA 54%)',
            }}
          >
            <div className="p-5 space-y-5 flex-1">
              {/* Top Header matching Left Reference Screen */}
              <div className="flex items-center justify-between">
                <button
                  type="button"
                  onClick={() => onNavigate('student-profile')}
                  className="w-10 h-10 rounded-full bg-[#FFF1EA] border-2 border-white flex items-center justify-center text-[13px] font-bold text-[#FA6423] overflow-hidden"
                >
                  {avatars.student ? (
                    <img src={avatars.student} alt="Juan Dela Cruz" className="w-full h-full object-cover" />
                  ) : (
                    'JD'
                  )}
                </button>
                <div className="text-center">
                  <p className="text-[10.5px] text-[#6B7280]">Campus Network</p>
                  <div className="flex items-center justify-center gap-1 text-[12.5px] font-semibold text-[#14151A]">
                    <Wifi size={13} />
                    <span>{platform === 'android' ? CAMPUS_DEFAULT_AP : 'Router Auth · Lab 1'}</span>
                  </div>
                </div>
                <button
                  type="button"
                  onClick={() => onNavigate('student-alerts')}
                  className="w-10 h-10 rounded-full bg-white/80 flex items-center justify-center relative text-[#14151A]"
                  aria-label="Open alerts"
                >
                  <Bell size={18} />
                  {unreadAlerts > 0 && (
                    <span className="w-2 h-2 rounded-full bg-[#FA6423] absolute top-2.5 right-2.5" />
                  )}
                </button>
              </div>

              {/* Pill Search Bar */}
              <div className="h-11 px-4 rounded-full bg-white/75 border border-white flex items-center gap-2.5">
                <Search size={16} className="text-[#6B7280] shrink-0" />
                <input
                  type="text"
                  value={searchQuery}
                  onChange={(e) => setSearchQuery(e.target.value)}
                  placeholder="Search subjects, rooms, or alerts"
                  className="w-full bg-transparent text-[13px] text-[#14151A] placeholder:text-[#6B7280] outline-none"
                />
                <SlidersHorizontal size={15} className="text-[#6B7280] shrink-0" />
              </div>

              {/* Active Session Carousel */}
              <div>
                <div className="flex items-center justify-between mb-2.5">
                  <h3 className="text-[15px] font-semibold text-[#14151A]">Active Class Session</h3>
                  <button
                    type="button"
                    onClick={() => setCarouselIdx((c) => (c + 1) % sessions.length)}
                    className="text-[11.5px] font-medium text-[#6B7280]"
                  >
                    Next →
                  </button>
                </div>

                <div className="bg-white border border-[#ECEEF2] rounded-2xl p-4">
                  <div className="flex items-center justify-between text-[11.5px] text-[#6B7280]">
                    <span>{activeSession.code} · {activeSession.building}</span>
                    <span className="font-semibold text-[#22C55E]">{activeSession.status}</span>
                  </div>
                  <h4 className="text-[15.5px] font-bold text-[#14151A] mt-1">
                    {activeSession.title}
                  </h4>
                  <div className="flex flex-wrap gap-1.5 mt-3">
                    <span className="bg-[#F3F4F6] text-[#14151A] text-[11px] font-medium px-2.5 py-1 rounded-md">
                      {activeSession.room}
                    </span>
                    <span className="bg-[#F3F4F6] text-[#14151A] text-[11px] font-medium px-2.5 py-1 rounded-md">
                      {activeSession.timeRange}
                    </span>
                  </div>
                  <div className="flex items-center justify-between mt-3.5 pt-3 border-t border-[#F3F4F6]">
                    <span className="text-[11.5px] text-[#6B7280]">
                      {activeSession.instructor}
                    </span>
                    <button
                      type="button"
                      onClick={() => onNavigate('wifi-verify')}
                      className="text-[12px] font-semibold text-[#FA6423]"
                    >
                      Verify Attendance →
                    </button>
                  </div>
                </div>

                {/* Elongated dot carousel indicator from reference */}
                <div className="flex items-center gap-1.5 mt-2.5">
                  {sessions.slice(0, 3).map((s, i) => (
                    <button
                      key={s.id}
                      type="button"
                      onClick={() => setCarouselIdx(i)}
                      aria-label={`Session ${i + 1}`}
                      className={`h-1.5 rounded-full transition-all ${
                        carouselIdx % 3 === i ? 'w-5 bg-[#14151A]' : 'w-1.5 bg-[#D1D5DB]'
                      }`}
                    />
                  ))}
                </div>
              </div>

              {/* Quick Access Category Tiles */}
              <div>
                <div className="flex items-center justify-between mb-3">
                  <h3 className="text-[15px] font-semibold text-[#14151A]">Quick Access</h3>
                  <button
                    type="button"
                    onClick={() => onNavigate('student-dashboard')}
                    className="text-[12px] font-medium text-[#6B7280]"
                  >
                    See all
                  </button>
                </div>
                <div className="grid grid-cols-5 gap-2">
                  {[
                    { id: 'all' as const, label: 'All', icon: LayoutGrid, target: null },
                    { id: 'wifi' as const, label: 'Wi-Fi', icon: Wifi, target: 'wifi-verify' as MobileScreenId },
                    { id: 'qr' as const, label: 'QR Scan', icon: QrCode, target: 'qr-scan' as MobileScreenId },
                    { id: 'schedule' as const, label: 'Schedule', icon: Calendar, target: 'student-dashboard' as MobileScreenId },
                    { id: 'alerts' as const, label: 'Alerts', icon: Megaphone, target: 'student-alerts' as MobileScreenId },
                  ].map((item) => {
                    const Icon = item.icon;
                    const isActive = activeCategory === item.id;
                    return (
                      <button
                        key={item.id}
                        type="button"
                        onClick={() => {
                          setActiveCategory(item.id);
                          if (item.target) onNavigate(item.target);
                        }}
                        className="flex flex-col items-center gap-1.5"
                      >
                        <div
                          className={`w-12 h-12 rounded-2xl flex items-center justify-center transition-all ${
                            isActive
                              ? 'text-white shadow-md'
                              : 'bg-white border border-[#ECEEF2] text-[#14151A]'
                          }`}
                          style={
                            isActive
                              ? { background: 'linear-gradient(135deg, #FF844B 0%, #F45618 100%)' }
                              : undefined
                          }
                        >
                          <Icon size={20} />
                        </div>
                        <span
                          className={`text-[11px] ${
                            isActive ? 'font-semibold text-[#14151A]' : 'font-medium text-[#6B7280]'
                          }`}
                        >
                          {item.label}
                        </span>
                      </button>
                    );
                  })}
                </div>
              </div>

              {/* Upcoming Class List */}
              <div className="space-y-2.5">
                {filteredSessions.slice(0, 2).map((s) => (
                  <div key={s.id} className="bg-white border border-[#ECEEF2] rounded-2xl p-3.5">
                    <div className="flex items-center justify-between text-[11px] text-[#6B7280]">
                      <span>{s.code} · {s.timeRange}</span>
                      <span>{s.wifiSsid}</span>
                    </div>
                    <p className="text-[14px] font-semibold text-[#14151A] mt-0.5">{s.title}</p>
                  </div>
                ))}
              </div>
            </div>
            {renderBottomNav('home')}
          </div>
        )}

        {screen === 'student-dashboard' && (
          <div
            className="flex-1 flex flex-col"
            style={{
              background: 'linear-gradient(180deg, #FDE2D2 0%, #FEF2EA 24%, #F7F8FA 46%)',
            }}
          >
            <div className="p-5 space-y-4 flex-1">
              <div className="flex items-center justify-between">
                <div className="w-10" />
                <h2 className="text-[17px] font-bold text-[#14151A]">Dashboard</h2>
                <button
                  type="button"
                  onClick={() => onNavigate('student-alerts')}
                  className="w-10 h-10 rounded-full bg-white/80 flex items-center justify-center text-[#14151A]"
                >
                  <Bell size={18} />
                </button>
              </div>

              {/* Asymmetric Bento Grid matching Right Reference Screen */}
              <div className="grid grid-cols-12 gap-3 items-stretch">
                <div className="col-span-7 bg-white border border-[#ECEEF2] rounded-2xl p-3.5 flex flex-col justify-between">
                  <div className="flex items-center justify-between">
                    <span className="text-[13px] font-semibold text-[#14151A]">Overview</span>
                    <MoreHorizontal size={16} className="text-[#6B7280]" />
                  </div>
                  <div className="inline-block bg-[#FFF1EA] text-[#FA6423] text-[10.5px] font-semibold px-2 py-1 rounded-lg mt-2 self-start">
                    On-Time Streak: 12d
                  </div>
                  <SegmentedGauge percentage={attendancePct} subtitle="Attendance Rate" />
                </div>

                <div className="col-span-5 flex flex-col gap-3">
                  <div className="flex-1 bg-white border border-[#ECEEF2] rounded-2xl p-3.5 flex flex-col justify-center">
                    <div className="w-8 h-8 rounded-full bg-[#FFF1EA] flex items-center justify-center text-[#FA6423] mb-2">
                      <CheckCircle2 size={16} />
                    </div>
                    <p className="text-[15px] font-bold text-[#14151A] tabular-nums">
                      {presentCount} Present
                    </p>
                    <p className="text-[11px] text-[#6B7280]">Verified Logs</p>
                  </div>
                  <div className="flex-1 bg-white border border-[#ECEEF2] rounded-2xl p-3.5 flex flex-col justify-center">
                    <p className="text-[11px] text-[#6B7280]">Late / Absent</p>
                    <div className="flex items-center gap-1.5 mt-1">
                      <Clock size={16} className="text-[#F59E0B]" />
                      <span className="text-[16px] font-bold text-[#14151A] tabular-nums">
                        {lateCount} / {absentCount}
                      </span>
                    </div>
                  </div>
                </div>
              </div>

              {/* Registered Wi-Fi Strip */}
              <button
                type="button"
                onClick={() => onNavigate('wifi-verify')}
                className="w-full bg-white border border-[#ECEEF2] rounded-2xl p-3.5 flex items-center gap-3 text-left"
              >
                <div className="w-10 h-10 rounded-xl bg-[#FFF1EA] flex items-center justify-center text-[#FA6423] shrink-0">
                  <Wifi size={18} />
                </div>
                <div className="flex-1 min-w-0">
                  <p className="text-[11px] text-[#6B7280]">Registered Campus Wi-Fi</p>
                  <p className="text-[14px] font-bold text-[#14151A] truncate">
                    {CAMPUS_DEFAULT_AP} · Ready
                  </p>
                </div>
                <ChevronRight size={18} className="text-[#6B7280]" />
              </button>

              {/* Underline Tab Switcher */}
              <div className="flex items-center gap-5 border-b border-[#ECEEF2]">
                {(['All', 'Present', 'Late', 'Absent'] as const).map((tab) => {
                  const active = dashboardFilter === tab;
                  return (
                    <button
                      key={tab}
                      type="button"
                      onClick={() => setDashboardFilter(tab)}
                      className={`pb-2 text-[12.5px] border-b-2 transition-colors ${
                        active
                          ? 'border-[#FA6423] text-[#FA6423] font-semibold'
                          : 'border-transparent text-[#6B7280] font-medium'
                      }`}
                    >
                      {tab}
                    </button>
                  );
                })}
              </div>

              {/* Filtered Attendance List */}
              <div className="space-y-2.5">
                {filteredSessions.map((s) => (
                  <div key={s.id} className="bg-white border border-[#ECEEF2] rounded-2xl p-3.5">
                    <div className="flex items-center justify-between text-[11px] text-[#6B7280]">
                      <span>{s.code} · {s.timeIn ?? s.timeRange}</span>
                      <span>{s.verifiedVia ?? 'Scheduled'}</span>
                    </div>
                    <p className="text-[14px] font-semibold text-[#14151A] mt-0.5">{s.title}</p>
                    <div className="flex items-center gap-2 mt-2">
                      <span
                        className={`text-[10.5px] font-semibold px-2 py-0.5 rounded-md ${
                          s.status === 'Present'
                            ? 'bg-[#ECFDF3] text-[#22C55E]'
                            : s.status === 'Late'
                              ? 'bg-[#FFFBEB] text-[#F59E0B]'
                              : s.status === 'Absent'
                                ? 'bg-[#FEF2F2] text-[#EF4444]'
                                : 'bg-[#F3F4F6] text-[#6B7280]'
                        }`}
                      >
                        {s.status.toUpperCase()}
                      </span>
                      <span className="text-[11px] text-[#6B7280]">{s.room}</span>
                    </div>
                  </div>
                ))}
              </div>
            </div>
            {renderBottomNav('dashboard')}
          </div>
        )}

        {screen === 'student-alerts' && (
          <div
            className="flex-1 flex flex-col"
            style={{
              background: 'linear-gradient(180deg, #FDE2D2 0%, #FEF2EA 24%, #F7F8FA 46%)',
            }}
          >
            <div className="p-5 space-y-4 flex-1">
              <div className="text-center">
                <h2 className="text-[17px] font-bold text-[#14151A]">Campus Alerts</h2>
                <p className="text-[11.5px] text-[#6B7280]">
                  Firebase Cloud Messaging · Real-time Notices
                </p>
              </div>
              <div className="space-y-3">
                {alerts.map((alert) => (
                  <button
                    key={alert.id}
                    type="button"
                    onClick={() => onMarkAlertRead(alert.id)}
                    className="w-full text-left bg-white border border-[#ECEEF2] rounded-2xl p-4 space-y-1.5"
                  >
                    <div className="flex items-center justify-between text-[11px]">
                      <span className="font-semibold text-[#FA6423]">{alert.category}</span>
                      <span className="text-[#6B7280]">{alert.timestamp}</span>
                    </div>
                    <h4 className="text-[14px] font-semibold text-[#14151A]">{alert.title}</h4>
                    <p className="text-[12px] text-[#6B7280] leading-relaxed">{alert.message}</p>
                    {!alert.read && (
                      <p className="text-[11px] font-medium text-[#FA6423] pt-1">
                        Unread · Tap to mark read
                      </p>
                    )}
                  </button>
                ))}
              </div>
            </div>
            {renderBottomNav('alerts')}
          </div>
        )}

        {screen === 'student-profile' && (
          <div
            className="flex-1 flex flex-col"
            style={{
              background: 'linear-gradient(180deg, #FDE2D2 0%, #FEF2EA 34%, #F7F8FA 56%)',
            }}
          >
            <div className="p-5 space-y-4 flex-1">
              <div className="flex items-center justify-between">
                <div className="w-10" />
                <h2 className="text-[17px] font-bold text-[#14151A]">Profile</h2>
                <button
                  type="button"
                  onClick={() => onNavigate('student-alerts')}
                  className="w-10 h-10 rounded-full bg-white/80 flex items-center justify-center text-[#14151A]"
                >
                  <Bell size={18} />
                </button>
              </div>

              <div className="flex flex-col items-center text-center pt-1">
                <button
                  type="button"
                  onClick={() => openPhotoManager('student')}
                  className="relative group"
                  aria-label="Manage student profile photo"
                >
                  <div className="w-20 h-20 rounded-full bg-[#FFF1EA] border-4 border-white flex items-center justify-center text-2xl font-bold text-[#FA6423] shadow-sm overflow-hidden">
                    {avatars.student ? (
                      <img src={avatars.student} alt="Juan Dela Cruz" className="w-full h-full object-cover" />
                    ) : (
                      'JD'
                    )}
                  </div>
                  <span className="w-7 h-7 rounded-full bg-[#FA6423] border-2 border-white text-white flex items-center justify-center absolute -right-0.5 -bottom-0.5">
                    <Camera size={13} />
                  </span>
                </button>
                <h3 className="text-[18px] font-bold text-[#14151A] mt-3">Juan Dela Cruz</h3>
                <p className="text-[12px] text-[#6B7280]">
                  BS Information Technology · 2024-01482
                </p>
              </div>

              <div className="grid grid-cols-3 gap-2.5">
                {[
                  { label: 'Attendance', value: `${attendancePct}%` },
                  { label: 'On-Time', value: String(presentCount) },
                  { label: 'Subjects', value: String(sessions.length) },
                ].map((stat) => (
                  <div key={stat.label} className="bg-white border border-[#ECEEF2] rounded-2xl p-3">
                    <p className="text-[10.5px] text-[#6B7280]">{stat.label}</p>
                    <p className="text-[15px] font-bold text-[#14151A] mt-0.5 tabular-nums">
                      {stat.value}
                    </p>
                  </div>
                ))}
              </div>

              <div className="bg-white border border-[#ECEEF2] rounded-2xl px-4 py-3 flex items-center justify-between">
                <div className="flex items-center gap-2.5">
                  <Wifi size={18} className="text-[#14151A]" />
                  <span className="text-[13px] font-semibold text-[#14151A]">
                    Auto Wi-Fi Check-in
                  </span>
                </div>
                <button
                  type="button"
                  onClick={() => setAutoWifiEnabled(!autoWifiEnabled)}
                  aria-label="Toggle auto Wi-Fi check-in"
                  className={`w-11 h-6 rounded-full p-0.5 transition-colors ${
                    autoWifiEnabled ? 'bg-[#FA6423]' : 'bg-[#D1D5DB]'
                  }`}
                >
                  <div
                    className={`w-5 h-5 rounded-full bg-white transition-transform ${
                      autoWifiEnabled ? 'translate-x-5' : 'translate-x-0'
                    }`}
                  />
                </button>
              </div>

              <div>
                <p className="text-[11.5px] text-[#6B7280] mb-2">General</p>
                <div className="bg-white border border-[#ECEEF2] rounded-2xl divide-y divide-[#ECEEF2]">
                  <button
                    type="button"
                    onClick={() => openPhotoManager('student')}
                    className="w-full px-4 py-3.5 flex items-center justify-between text-left"
                  >
                    <span className="flex items-center gap-3 text-[13px] font-semibold text-[#14151A]">
                      <Camera size={17} />
                      Manage Profile Photo (Supabase)
                    </span>
                    <ChevronRight size={16} className="text-[#6B7280]" />
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('wifi-verify')}
                    className="w-full px-4 py-3.5 flex items-center justify-between text-left"
                  >
                    <span className="flex items-center gap-3 text-[13px] font-semibold text-[#14151A]">
                      <Smartphone size={17} />
                      Wi-Fi &amp; Device Permissions
                    </span>
                    <ChevronRight size={16} className="text-[#6B7280]" />
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('qr-scan')}
                    className="w-full px-4 py-3.5 flex items-center justify-between text-left"
                  >
                    <span className="flex items-center gap-3 text-[13px] font-semibold text-[#14151A]">
                      <QrCode size={17} />
                      QR Attendance Backup
                    </span>
                    <ChevronRight size={16} className="text-[#6B7280]" />
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('login')}
                    className="w-full px-4 py-3.5 flex items-center justify-between text-left"
                  >
                    <span className="flex items-center gap-3 text-[13px] font-semibold text-[#EF4444]">
                      <LogOut size={17} />
                      Sign Out
                    </span>
                    <ChevronRight size={16} className="text-[#6B7280]" />
                  </button>
                </div>
              </div>
            </div>
            {renderBottomNav('profile')}
          </div>
        )}

        {screen === 'wifi-verify' && (
          <div
            className="flex-1 flex flex-col p-5"
            style={{
              background: 'linear-gradient(180deg, #FDE2D2 0%, #FEF2EA 28%, #F7F8FA 55%)',
            }}
          >
            <div className="flex items-center gap-3 mb-5">
              <button
                type="button"
                onClick={() => onNavigate('student-home')}
                className="w-9 h-9 rounded-full bg-white/85 flex items-center justify-center"
              >
                <ChevronLeft size={18} />
              </button>
              <h2 className="text-[17px] font-bold text-[#14151A]">Wi-Fi Attendance</h2>
            </div>

            <div className="bg-white border border-[#ECEEF2] rounded-2xl p-4 space-y-3">
              <div className="flex items-center gap-3">
                <div className="w-11 h-11 rounded-2xl bg-[#ECFDF3] text-[#22C55E] flex items-center justify-center shrink-0">
                  {platform === 'android' ? <Wifi size={22} /> : <WifiOff size={22} />}
                </div>
                <div>
                  <p className="text-[11.5px] text-[#6B7280]">
                    {platform === 'android' ? 'Android WifiManager + Foreground Check' : 'iOS Wi-Fi Access Restricted'}
                  </p>
                  <h3 className="text-[14.5px] font-bold text-[#14151A]">
                    {platform === 'android' ? 'DORSU-ITLab1 · BSSID Verified' : 'Use Router Check-in or QR Backup'}
                  </h3>
                </div>
              </div>

              <p className="text-[12px] text-[#6B7280] leading-relaxed">
                {platform === 'android'
                  ? 'Android requires Fine Location / Nearby Wi-Fi Devices permission. SSID is paired with registered AP BSSID and verified server-side via Cloud Functions.'
                  : 'iOS restricts background SSID/BSSID scanning unless NEHotspotConfiguration entitlements are granted. Students verify via authorized campus router event or QR backup.'}
              </p>

              <div className="pt-2 space-y-2">
                {platform === 'android' ? (
                  <button
                    type="button"
                    onClick={() => {
                      onVerifyAttendance('it312', 'Campus Wi-Fi');
                      onNavigate('student-dashboard');
                    }}
                    className="w-full h-11 rounded-xl bg-[#FA6423] text-white text-[13px] font-semibold"
                  >
                    Submit Server-Side Wi-Fi Verification
                  </button>
                ) : (
                  <button
                    type="button"
                    onClick={() => onNavigate('qr-scan')}
                    className="w-full h-11 rounded-xl bg-[#FA6423] text-white text-[13px] font-semibold"
                  >
                    Open QR Backup Scanner
                  </button>
                )}
              </div>
            </div>
          </div>
        )}

        {screen === 'qr-scan' && (
          <div className="flex-1 flex flex-col bg-[#14151A] text-white p-5">
            <div className="flex items-center gap-3 mb-6">
              <button
                type="button"
                onClick={() => onNavigate('student-home')}
                className="w-9 h-9 rounded-full bg-white/10 flex items-center justify-center"
              >
                <ChevronLeft size={18} />
              </button>
              <h2 className="text-[17px] font-bold">QR Attendance Backup</h2>
            </div>

            <div className="flex-1 flex flex-col items-center justify-center text-center">
              <div className="w-56 h-56 rounded-3xl border-2 border-[#FA6423] bg-white/5 flex flex-col items-center justify-center p-6">
                <QrCode size={88} className="text-white/90" />
                <p className="text-[11.5px] text-white/70 mt-3">
                  Align instructor&apos;s expiring session QR code inside frame
                </p>
              </div>
              <p className="text-[12px] text-white/70 mt-5 max-w-[240px]">
                Cross-platform fallback via <code className="text-[#FF844B]">mobile_scanner</code>. Prevents duplicate or expired submissions on Cloud Functions.
              </p>
            </div>

            <button
              type="button"
              onClick={() => {
                onVerifyAttendance('it312', 'QR Backup');
                onNavigate('student-dashboard');
              }}
              className="w-full h-12 rounded-2xl bg-[#FA6423] text-white text-[13.5px] font-semibold"
            >
              Simulate Valid QR Check-in (IT 312)
            </button>
          </div>
        )}

        {screen === 'instructor-dashboard' && (
          <div
            className="flex-1 flex flex-col p-5 space-y-4"
            style={{
              background: 'linear-gradient(180deg, #FDE2D2 0%, #FEF2EA 28%, #F7F8FA 54%)',
            }}
          >
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-3">
                <button
                  type="button"
                  onClick={() => openPhotoManager('instructor')}
                  className="relative"
                  aria-label="Manage instructor profile photo"
                >
                  <div className="w-11 h-11 rounded-full bg-[#FFF1EA] border-2 border-white flex items-center justify-center text-[13px] font-bold text-[#FA6423] overflow-hidden">
                    {avatars.instructor ? (
                      <img src={avatars.instructor} alt="Prof. Marco Santos" className="w-full h-full object-cover" />
                    ) : (
                      'MS'
                    )}
                  </div>
                  <span className="w-4 h-4 rounded-full bg-[#FA6423] border border-white text-white flex items-center justify-center absolute -right-0.5 -bottom-0.5">
                    <Camera size={9} />
                  </span>
                </button>
                <div>
                  <p className="text-[11px] text-[#6B7280]">Faculty Portal</p>
                  <h2 className="text-[17px] font-bold text-[#14151A]">Prof. Marco Santos</h2>
                </div>
              </div>
              <button
                type="button"
                onClick={() => onNavigate('login')}
                className="w-9 h-9 rounded-full bg-white/85 flex items-center justify-center text-[#14151A]"
                aria-label="Back to login"
              >
                <LogOut size={16} />
              </button>
            </div>

            <div className="grid grid-cols-12 gap-3">
              <div className="col-span-7 bg-white border border-[#ECEEF2] rounded-2xl p-3.5">
                <p className="text-[12.5px] font-semibold text-[#14151A] mb-1">Live Session Rate</p>
                <SegmentedGauge percentage={88} subtitle="37 / 42 Present" />
              </div>
              <div className="col-span-5 flex flex-col gap-3">
                <div className="flex-1 bg-white border border-[#ECEEF2] rounded-2xl p-3.5 flex flex-col justify-center">
                  <p className="text-[11px] text-[#6B7280]">Late</p>
                  <p className="text-[16px] font-bold text-[#14151A] tabular-nums">3 Students</p>
                </div>
                <div className="flex-1 bg-white border border-[#ECEEF2] rounded-2xl p-3.5 flex flex-col justify-center">
                  <p className="text-[11px] text-[#6B7280]">Absent</p>
                  <p className="text-[16px] font-bold text-[#14151A] tabular-nums">2 Students</p>
                </div>
              </div>
            </div>

            <div className="bg-white border border-[#ECEEF2] rounded-2xl p-4">
              <div className="flex items-center justify-between">
                <div className="flex items-center gap-3">
                  <div
                    className="w-10 h-10 rounded-xl flex items-center justify-center text-white"
                    style={{ background: 'linear-gradient(135deg, #FF844B 0%, #F45618 100%)' }}
                  >
                    <QrCode size={20} />
                  </div>
                  <div>
                    <p className="text-[13.5px] font-bold text-[#14151A]">Session QR Generator</p>
                    <p className="text-[11px] text-[#6B7280]">Expires in 04:30 · CS 304</p>
                  </div>
                </div>
                <button
                  type="button"
                  onClick={() => setQrGenerated(!qrGenerated)}
                  className="text-[12px] font-semibold text-[#FA6423]"
                >
                  {qrGenerated ? 'Rotate' : 'Generate'}
                </button>
              </div>
            </div>

            <div className="bg-white border border-[#ECEEF2] rounded-2xl p-4 space-y-2">
              <p className="text-[11px] text-[#6B7280]">CS 304 · IT Laboratory 1</p>
              <p className="text-[14px] font-bold text-[#14151A]">Mobile Application Development</p>
              <p className="text-[12px] text-[#6B7280]">
                Enrolled: 42 · Wi-Fi Gateway: DORSU-ITLab1
              </p>
            </div>
          </div>
        )}

        {screen === 'admin-dashboard' && (
          <div
            className="flex-1 flex flex-col p-5 space-y-4"
            style={{
              background: 'linear-gradient(180deg, #FDE2D2 0%, #FEF2EA 28%, #F7F8FA 54%)',
            }}
          >
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-3">
                <button
                  type="button"
                  onClick={() => openPhotoManager('admin')}
                  className="relative"
                  aria-label="Manage admin profile photo"
                >
                  <div className="w-11 h-11 rounded-full bg-[#FFF1EA] border-2 border-white flex items-center justify-center text-[13px] font-bold text-[#FA6423] overflow-hidden">
                    {avatars.admin ? (
                      <img src={avatars.admin} alt="DORSU ICT Office" className="w-full h-full object-cover" />
                    ) : (
                      'AD'
                    )}
                  </div>
                  <span className="w-4 h-4 rounded-full bg-[#FA6423] border border-white text-white flex items-center justify-center absolute -right-0.5 -bottom-0.5">
                    <Camera size={9} />
                  </span>
                </button>
                <div>
                  <p className="text-[11px] text-[#6B7280]">System Administration</p>
                  <h2 className="text-[17px] font-bold text-[#14151A]">DORSU ICT Office</h2>
                </div>
              </div>
              <button
                type="button"
                onClick={() => onNavigate('login')}
                className="w-9 h-9 rounded-full bg-white/85 flex items-center justify-center text-[#14151A]"
              >
                <LogOut size={16} />
              </button>
            </div>

            <div className="grid grid-cols-2 gap-3">
              <div className="bg-white border border-[#ECEEF2] rounded-2xl p-3.5">
                <p className="text-[11px] text-[#6B7280]">Registered APs</p>
                <p className="text-[17px] font-bold text-[#14151A] mt-1 tabular-nums">24 Networks</p>
              </div>
              <div className="bg-white border border-[#ECEEF2] rounded-2xl p-3.5">
                <p className="text-[11px] text-[#6B7280]">Campus Rate</p>
                <p className="text-[17px] font-bold text-[#22C55E] mt-1 tabular-nums">91.4% Today</p>
              </div>
            </div>

            <div className="bg-white border border-[#ECEEF2] rounded-2xl p-4 space-y-3">
              <div className="flex items-center justify-between">
                <span className="flex items-center gap-2 text-[13px] font-semibold text-[#14151A]">
                  <Settings size={16} className="text-[#FA6423]" />
                  Late Grace Period
                </span>
                <span className="text-[12.5px] font-bold text-[#14151A] tabular-nums">
                  {adminGraceMins} mins
                </span>
              </div>
              <input
                type="range"
                min={5}
                max={30}
                step={5}
                value={adminGraceMins}
                onChange={(e) => setAdminGraceMins(Number(e.target.value))}
                className="w-full accent-[#FA6423]"
              />
            </div>

            <div className="bg-white border border-[#ECEEF2] rounded-2xl divide-y divide-[#ECEEF2]">
              <button
                type="button"
                onClick={() => openPhotoManager('admin')}
                className="w-full p-3.5 flex items-center gap-3 text-left"
              >
                <Camera size={18} className="text-[#FA6423]" />
                <div>
                  <p className="text-[13px] font-semibold text-[#14151A]">Admin Profile Photo</p>
                  <p className="text-[11px] text-[#6B7280]">Upload or remove Supabase Storage avatar</p>
                </div>
              </button>
              <div className="p-3.5 flex items-center gap-3">
                <Router size={18} className="text-[#FA6423]" />
                <div>
                  <p className="text-[13px] font-semibold text-[#14151A]">Classroom Wi-Fi Mapping</p>
                  <p className="text-[11px] text-[#6B7280]">SSID + BSSID access point registry</p>
                </div>
              </div>
              <div className="p-3.5 flex items-center gap-3">
                <ShieldCheck size={18} className="text-[#FA6423]" />
                <div>
                  <p className="text-[13px] font-semibold text-[#14151A]">Supabase RLS Policies</p>
                  <p className="text-[11px] text-[#6B7280]">13 PostgreSQL tables + private profile-images</p>
                </div>
              </div>
            </div>
          </div>
        )}
      </div>

      {/* Interactive Supabase Profile Image Manager Sheet */}
      {photoModalRole && (
        <div className="absolute inset-0 bg-black/45 z-50 flex items-end">
          <div className="w-full bg-white rounded-t-[28px] p-5 space-y-4">
            <div className="flex items-center justify-between">
              <div>
                <h3 className="text-[15.5px] font-bold text-[#14151A] capitalize">
                  {photoModalRole} Profile Photo
                </h3>
                <p className="text-[11px] text-[#6B7280]">
                  Supabase bucket: profile-images · JPG, PNG, WebP · Max 5 MB
                </p>
              </div>
              <button
                type="button"
                onClick={() => setPhotoModalRole(null)}
                className="w-8 h-8 rounded-full bg-[#F3F4F6] flex items-center justify-center text-[#14151A]"
              >
                <X size={16} />
              </button>
            </div>

            <div className="flex flex-col items-center py-2">
              <div className="w-24 h-24 rounded-full bg-[#FFF1EA] border-2 border-[#FA6423] flex items-center justify-center text-2xl font-bold text-[#FA6423] overflow-hidden">
                {pendingPreviewUrl ? (
                  <img src={pendingPreviewUrl} alt="Preview" className="w-full h-full object-cover" />
                ) : avatars[photoModalRole] ? (
                  <img src={avatars[photoModalRole]!} alt="Current" className="w-full h-full object-cover" />
                ) : photoModalRole === 'student' ? (
                  'JD'
                ) : photoModalRole === 'instructor' ? (
                  'MS'
                ) : (
                  'AD'
                )}
              </div>
              {pendingFileInfo && (
                <p className="text-[11px] font-semibold text-[#FA6423] mt-2 text-center">
                  Preview: {pendingFileInfo}
                </p>
              )}
            </div>

            {photoError && (
              <div className="bg-[#FEF2F2] text-[#EF4444] text-[12px] font-medium p-3 rounded-xl">
                {photoError}
              </div>
            )}

            <label className="w-full h-11 rounded-xl border border-[#ECEEF2] bg-[#F7F8FA] flex items-center justify-center gap-2 text-[13px] font-semibold text-[#14151A] cursor-pointer">
              <ImageIcon size={16} />
              <span>Choose Image File (Preview &amp; Validate)</span>
              <input
                type="file"
                accept=".jpg,.jpeg,.png,.webp,image/jpeg,image/png,image/webp"
                onChange={handleSelectPhotoFile}
                className="hidden"
              />
            </label>

            {pendingPreviewUrl && (
              <button
                type="button"
                onClick={() => {
                  setAvatars((prev) => ({ ...prev, [photoModalRole]: pendingPreviewUrl }));
                  setPhotoModalRole(null);
                }}
                className="w-full h-11 rounded-xl bg-[#FA6423] text-white text-[13px] font-semibold"
              >
                {avatars[photoModalRole] ? 'Replace Profile Photo' : 'Upload Profile Photo'}
              </button>
            )}

            {avatars[photoModalRole] && !pendingPreviewUrl && (
              <button
                type="button"
                onClick={() => {
                  setAvatars((prev) => ({ ...prev, [photoModalRole]: null }));
                  setPhotoModalRole(null);
                }}
                className="w-full h-10 rounded-xl bg-[#FEF2F2] text-[#EF4444] text-[12.5px] font-semibold flex items-center justify-center gap-1.5"
              >
                <Trash2 size={14} />
                Remove Existing Photo
              </button>
            )}
          </div>
        </div>
      )}
    </div>
  );
};
