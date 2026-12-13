import React, { useState } from 'react';
import { FLUTTER_TREE, SUPABASE_TABLES } from '../data/phase1Data';

export const ArchitectureView: React.FC = () => {
  const [selectedIdx, setSelectedIdx] = useState(0);
  const selectedFile = FLUTTER_TREE[selectedIdx];

  return (
    <div className="space-y-8">
      <section className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
        <div className="lg:col-span-6 bg-white border border-[#ECEEF2] rounded-2xl p-6">
          <h2 className="text-lg font-bold text-[#14151A] mb-1">Flutter &amp; Supabase Architecture</h2>
          <p className="text-sm text-[#6B7280] mb-4">
            Clean repository &amp; service structure inside <code className="text-[#14151A]">/flutter_app</code>
          </p>
          <div className="divide-y divide-[#ECEEF2]">
            {FLUTTER_TREE.map((node, idx) => {
              const active = idx === selectedIdx;
              return (
                <button
                  key={node.path}
                  type="button"
                  onClick={() => setSelectedIdx(idx)}
                  className={`w-full text-left py-3 px-3 rounded-xl transition-colors flex items-center justify-between gap-3 ${
                    active ? 'bg-[#FFF1EA]' : 'hover:bg-[#F7F8FA]'
                  }`}
                >
                  <span className="font-mono text-xs text-[#14151A] truncate">{node.path}</span>
                  <span className="text-xs font-medium text-[#FA6423] shrink-0">{node.layer}</span>
                </button>
              );
            })}
          </div>
        </div>

        <div className="lg:col-span-6 bg-white border border-[#ECEEF2] rounded-2xl p-6 space-y-5">
          <div>
            <p className="text-xs font-medium text-[#FA6423] mb-1">{selectedFile.layer}</p>
            <h3 className="text-base font-bold font-mono text-[#14151A] break-all">
              {selectedFile.path}
            </h3>
            <p className="text-sm text-[#6B7280] mt-2 leading-relaxed">{selectedFile.summary}</p>
          </div>

          <div className="pt-4 border-t border-[#ECEEF2]">
            <h4 className="text-sm font-semibold text-[#14151A] mb-3">
              Phase 2 Security &amp; Storage Safeguards
            </h4>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 text-xs">
              <div className="bg-[#F7F8FA] rounded-xl p-3.5">
                <p className="font-semibold text-[#14151A]">Trusted Role Resolution</p>
                <p className="text-[#6B7280] mt-1">Sign-up trigger locks role to student; update trigger blocks privilege escalation</p>
              </div>
              <div className="bg-[#F7F8FA] rounded-xl p-3.5">
                <p className="font-semibold text-[#14151A]">Private Storage Bucket</p>
                <p className="text-[#6B7280] mt-1">profile-images scoped by auth.uid() folder, 5MB cap, JPG/PNG/WebP allowlist</p>
              </div>
              <div className="bg-[#F7F8FA] rounded-xl p-3.5">
                <p className="font-semibold text-[#14151A]">Zero Client Secrets</p>
                <p className="text-[#6B7280] mt-1">Only publishable key via --dart-define; service_role stays in Edge Functions</p>
              </div>
              <div className="bg-[#F7F8FA] rounded-xl p-3.5">
                <p className="font-semibold text-[#14151A]">RLS on All 13 Tables</p>
                <p className="text-[#6B7280] mt-1">Students cannot insert/alter attendance rows; admin provisioning via Edge Function</p>
              </div>
            </div>
          </div>
        </div>
      </section>

      <section className="bg-white border border-[#ECEEF2] rounded-2xl p-6">
        <div className="mb-4">
          <h3 className="text-lg font-bold text-[#14151A]">Supabase PostgreSQL Schema (13 Tables)</h3>
          <p className="text-sm text-[#6B7280]">
            Defined in <code className="text-[#14151A]">flutter_app/supabase/migrations/001_initial_schema.sql</code> with UUID PKs, FKs, and RLS policies.
          </p>
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-3">
          {SUPABASE_TABLES.map((tbl) => (
            <div key={tbl.name} className="bg-[#F7F8FA] rounded-xl p-4">
              <p className="font-mono text-sm font-semibold text-[#FA6423]">public.{tbl.name}</p>
              <p className="text-xs text-[#6B7280] mt-1.5 leading-relaxed">{tbl.fields}</p>
            </div>
          ))}
        </div>
      </section>
    </div>
  );
};
