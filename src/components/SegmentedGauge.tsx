import React from 'react';

interface SegmentedGaugeProps {
  percentage: number; // 0 to 100
  subtitle?: string;
  segments?: number;
}

/**
 * 16-segment semi-circular emerald arc gauge matching the Dashboard Overview widget
 * in the uploaded UI reference image.
 */
export const SegmentedGauge: React.FC<SegmentedGaugeProps> = ({
  percentage,
  subtitle = 'Attendance Rate',
  segments = 16,
}) => {
  const clamped = Math.max(0, Math.min(100, percentage));
  const activeCount = Math.round((clamped / 100) * segments);

  const cx = 100;
  const cy = 96;
  const radius = 72;
  const totalDeg = 194;
  const startDeg = 180 - (totalDeg - 180) / 2;
  const gapDeg = 3.6;
  const segDeg = (totalDeg - gapDeg * (segments - 1)) / segments;

  const toRad = (deg: number) => (deg * Math.PI) / 180;

  const arcPath = (startAngleDeg: number, endAngleDeg: number) => {
    const startRad = toRad(startAngleDeg);
    const endRad = toRad(endAngleDeg);
    // In SVG y-axis points down, so angles from left (180deg) clockwise across top (270deg) to right (360deg)
    const x1 = cx + radius * Math.cos(startRad);
    const y1 = cy + radius * Math.sin(startRad);
    const x2 = cx + radius * Math.cos(endRad);
    const y2 = cy + radius * Math.sin(endRad);
    return `M ${x1.toFixed(2)} ${y1.toFixed(2)} A ${radius} ${radius} 0 0 1 ${x2.toFixed(2)} ${y2.toFixed(2)}`;
  };

  return (
    <div className="relative w-full flex flex-col items-center justify-center pt-1">
      <svg viewBox="0 0 200 112" className="w-full max-w-[185px] overflow-visible" aria-label={`${clamped}% ${subtitle}`}>
        {Array.from({ length: segments }).map((_, i) => {
          const s = startDeg + i * (segDeg + gapDeg);
          const e = s + segDeg;
          const isActive = i < activeCount;
          return (
            <path
              key={i}
              d={arcPath(s, e)}
              fill="none"
              stroke={isActive ? '#22C55E' : '#C4F3D5'}
              strokeWidth={14}
              strokeLinecap="butt"
            />
          );
        })}
      </svg>
      <div className="absolute bottom-1 flex flex-col items-center text-center">
        <span className="text-[24px] font-bold leading-none tracking-tight text-[#14151A] tabular-nums">
          {clamped}%
        </span>
        <span className="text-[10.5px] font-medium text-[#6B7280] mt-1">
          {subtitle}
        </span>
      </div>
    </div>
  );
};
