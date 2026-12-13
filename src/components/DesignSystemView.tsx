import React from 'react';
import { COLOR_TOKENS } from '../data/phase1Data';
import { SegmentedGauge } from './SegmentedGauge';

export const DesignSystemView: React.FC = () => {
  return (
    <div className="space-y-8">
      <section className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-stretch">
        <div className="lg:col-span-7 bg-white border border-[#ECEEF2] rounded-2xl p-6 sm:p-8 flex flex-col justify-between">
          <div>
            <p className="text-xs font-medium text-[#FA6423] mb-2">
              Reference Image Analysis · Phase 1
            </p>
            <h2 className="text-2xl font-bold tracking-tight text-[#14151A] mb-3">
              Warm Atmospheric Clarity Meets High-Precision Attendance Telemetry
            </h2>
            <p className="text-[15px] text-[#6B7280] leading-relaxed">
              The uploaded UI reference relies on a soft peach-blush header gradient fading into a crisp cool-neutral canvas, allowing pure white rounded-2xl cards and high-intent coral-orange (#FA6423) actions to stand out without heavy drop shadows.
            </p>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 mt-6 pt-6 border-t border-[#ECEEF2]">
            <div>
              <p className="text-xs text-[#6B7280]">60% Neutral Canvas</p>
              <p className="text-sm font-semibold text-[#14151A] mt-1">#F7F8FA &amp; #FFFFFF</p>
            </div>
            <div>
              <p className="text-xs text-[#6B7280]">30% Atmospheric Wash</p>
              <p className="text-sm font-semibold text-[#14151A] mt-1">#FDE2D2 → #FEF2EA</p>
            </div>
            <div>
              <p className="text-xs text-[#6B7280]">10% Semantic Accents</p>
              <p className="text-sm font-semibold text-[#14151A] mt-1">#FA6423 &amp; #22C55E</p>
            </div>
          </div>
        </div>

        <div className="lg:col-span-5 bg-white border border-[#ECEEF2] rounded-2xl p-6 flex flex-col justify-between">
          <div className="flex items-center justify-between mb-3">
            <span className="text-sm font-semibold text-[#14151A]">Signature Component</span>
            <span className="text-xs text-[#6B7280]">SegmentedAttendanceGauge</span>
          </div>
          <div className="bg-[#F7F8FA] rounded-2xl p-5 flex items-center justify-center">
            <div className="w-full max-w-[230px] bg-white border border-[#ECEEF2] rounded-2xl p-4">
              <div className="text-xs font-semibold text-[#14151A] mb-2">Overview</div>
              <div className="inline-block bg-[#FFF1EA] text-[#FA6423] text-[11px] font-semibold px-2.5 py-1 rounded-lg mb-2">
                On-Time Streak: 12d
              </div>
              <SegmentedGauge percentage={92} subtitle="Attendance Rate" />
            </div>
          </div>
          <p className="text-xs text-[#6B7280] mt-3">
            Implemented in Flutter with a custom <code className="text-[#14151A]">CustomPainter</code> arc renderer using 16 discrete radial segments.
          </p>
        </div>
      </section>

      <section>
        <div className="mb-4">
          <h3 className="text-lg font-bold text-[#14151A]">Color System Tokens</h3>
          <p className="text-sm text-[#6B7280]">
            Defined in <code className="text-[#14151A]">flutter_app/lib/core/theme/app_colors.dart</code>
          </p>
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
          {COLOR_TOKENS.map((token) => (
            <div
              key={token.name}
              className="bg-white border border-[#ECEEF2] rounded-2xl p-4 flex items-start gap-4"
            >
              <div
                className="w-12 h-12 rounded-xl border border-black/5 shrink-0"
                style={{ backgroundColor: token.hex }}
              />
              <div className="min-w-0">
                <div className="flex items-center gap-2">
                  <span className="text-sm font-semibold text-[#14151A] truncate">{token.name}</span>
                </div>
                <p className="text-xs font-mono text-[#FA6423] mt-0.5">{token.hex} · {token.token}</p>
                <p className="text-xs text-[#6B7280] mt-1.5 leading-relaxed">{token.role}</p>
              </div>
            </div>
          ))}
        </div>
      </section>

      <section className="bg-white border border-[#ECEEF2] rounded-2xl p-6">
        <h3 className="text-lg font-bold text-[#14151A] mb-4">Typography &amp; Surface Hierarchy</h3>
        <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
          <div className="space-y-4">
            <div className="pb-3 border-b border-[#ECEEF2]">
              <p className="text-xs text-[#6B7280] mb-1">Display Metric · Plus Jakarta Sans 28px Bold Tabular</p>
              <p className="text-[28px] font-bold tracking-tight text-[#14151A] tabular-nums">
                92% · 18 / 20 Sessions
              </p>
            </div>
            <div className="pb-3 border-b border-[#ECEEF2]">
              <p className="text-xs text-[#6B7280] mb-1">Screen Title · 22px Bold</p>
              <p className="text-[22px] font-bold tracking-tight text-[#14151A]">
                Mobile Application Development
              </p>
            </div>
            <div>
              <p className="text-xs text-[#6B7280] mb-1">Body &amp; Metadata · 14px Regular / 12px Medium</p>
              <p className="text-sm text-[#6B7280]">
                IT Laboratory 1 · 8:00 AM - 10:00 AM · Verified via DORSU-ITLab1
              </p>
            </div>
          </div>

          <div className="bg-[#F7F8FA] rounded-2xl p-5 space-y-3 text-sm text-[#14151A]">
            <h4 className="font-semibold">Reference Alignment Checklist</h4>
            <ul className="space-y-2 text-[13px] text-[#6B7280]">
              <li>• <strong className="text-[#14151A]">Header Wash:</strong> Top 220px peach linear gradient fading to scaffold gray.</li>
              <li>• <strong className="text-[#14151A]">Card Geometry:</strong> 20px border radius, 1px #ECEEF2 hairline border, zero stacked shadows.</li>
              <li>• <strong className="text-[#14151A]">Quick Categories:</strong> 54×54px rounded-16px tiles with orange gradient on active selection.</li>
              <li>• <strong className="text-[#14151A]">Underline Tabs:</strong> Minimal horizontal filter tabs with a 2px coral active bottom bar.</li>
              <li>• <strong className="text-[#14151A]">Bottom Navigation:</strong> 4-tab thumb-zone bar with outline inactive and coral filled active icons.</li>
            </ul>
          </div>
        </div>
      </section>
    </div>
  );
};
