import { LayoutDashboard, GitCommit, FileDiff, Search } from "lucide-react";
import { Page } from "../types";

interface Props {
  current: Page;
  onChange: (page: Page) => void;
}

interface NavItem {
  id: Page;
  label: string;
  icon: React.ElementType;
}

const navItems: NavItem[] = [
  { id: "dashboard", label: "仪表盘", icon: LayoutDashboard },
  { id: "history", label: "提交历史", icon: GitCommit },
  { id: "changes", label: "未提交更改", icon: FileDiff },
  { id: "diff", label: "差异对比", icon: Search },
];

export default function Sidebar({ current, onChange }: Props) {
  return (
    <nav className="w-60 flex flex-col relative" style={{ background: 'var(--bg-panel)', borderRight: '1px solid var(--border-dim)' }}>
      {/* Lucy Image Area */}
      <div className="relative overflow-hidden" style={{ height: '160px', background: 'linear-gradient(160deg, #1a1f2e 0%, #0a0e18 100%)' }}>
        <img
          src="/lucy.jpg"
          alt="Lucy"
          className="w-full h-full object-cover opacity-80"
          style={{ objectPosition: 'center top' }}
        />
        <div style={{
          position: 'absolute', inset: 0,
          background: 'linear-gradient(to bottom, transparent 40%, var(--bg-panel) 100%)'
        }} />
        {/* Grid overlay */}
        <div style={{
          position: 'absolute', inset: 0,
          background: 'repeating-linear-gradient(0deg, transparent, transparent 20px, rgba(0,255,136,0.03) 20px, rgba(0,255,136,0.03) 21px), repeating-linear-gradient(90deg, transparent, transparent 20px, rgba(0,255,136,0.03) 20px, rgba(0,255,136,0.03) 21px)'
        }} />
        <div className="absolute bottom-3 left-4">
          <div className="font-display text-2xl font-bold text-white tracking-[0.15em] uppercase" style={{ textShadow: '0 0 20px rgba(0,255,136,0.3)' }}>
            LUCY
          </div>
          <div className="text-[11px] tracking-[0.15em] uppercase mt-0.5" style={{ color: 'var(--text-secondary)' }}>
            Git Visualizer
          </div>
        </div>
        <div className="idle-badge absolute bottom-3 right-3">
          IDLE
        </div>
      </div>

      {/* Section Title */}
      <div className="px-4 pt-5 pb-2">
        <span className="text-[10px] font-bold uppercase tracking-[0.2em]" style={{ color: 'var(--text-dim)' }}>
          Workspace
        </span>
      </div>

      {/* Navigation */}
      <div className="flex-1 px-2 pb-2 space-y-0.5">
        {navItems.map((item) => {
          const Icon = item.icon;
          const isActive = current === item.id;
          return (
            <button
              key={item.id}
              onClick={() => onChange(item.id)}
              className="w-full flex items-center gap-3 px-3 py-2.5 rounded-md text-sm font-medium transition-all duration-150"
              style={isActive ? {
                background: 'rgba(0,255,136,0.06)',
                color: 'var(--accent-green)',
                border: '1px solid rgba(0,255,136,0.15)',
              } : {
                color: 'var(--text-secondary)',
                border: '1px solid transparent',
              }}
              onMouseEnter={(e) => {
                if (!isActive) {
                  e.currentTarget.style.background = 'var(--bg-elevated)';
                  e.currentTarget.style.color = 'var(--text-primary)';
                }
              }}
              onMouseLeave={(e) => {
                if (!isActive) {
                  e.currentTarget.style.background = 'transparent';
                  e.currentTarget.style.color = 'var(--text-secondary)';
                }
              }}
            >
              <Icon className="w-[18px] h-[18px] shrink-0" />
              {item.label}
            </button>
          );
        })}
      </div>

      {/* Bottom Status */}
      <div className="p-3 mx-2 mb-2 rounded-md" style={{ borderTop: '1px solid var(--border-dim)' }}>
        <div className="connected-badge text-[10px] w-full justify-center">
          CONNECTED
        </div>
      </div>
    </nav>
  );
}
