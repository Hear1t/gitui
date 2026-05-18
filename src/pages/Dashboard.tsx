import { useState, useEffect } from "react";
import { GitBranch, FilePlus, FileEdit, FileX, CheckCircle2, AlertCircle, Loader2 } from "lucide-react";
import { RepoInfo, Branch, Language } from "../types";

interface Props {
  repoInfo: RepoInfo | null;
  branches: Branch[];
  checkoutBranch: (branch: string) => Promise<string>;
  onSwitch: () => void;
  getLanguages: () => Promise<Language[]>;
}

export default function Dashboard({ repoInfo, branches, checkoutBranch, onSwitch, getLanguages }: Props) {
  const [switching, setSwitching] = useState<string | null>(null);
  const [switchError, setSwitchError] = useState<string | null>(null);
  const [languages, setLanguages] = useState<Language[]>([]);
  const [langLoading, setLangLoading] = useState(false);

  useEffect(() => {
    if (!repoInfo) return;
    setLangLoading(true);
    getLanguages()
      .then((langs) => setLanguages(langs))
      .catch(() => setLanguages([]))
      .finally(() => setLangLoading(false));
  }, [repoInfo, getLanguages]);

  const handleSwitch = async (branchName: string) => {
    if (switching) return;
    setSwitching(branchName);
    setSwitchError(null);
    try {
      await checkoutBranch(branchName);
      onSwitch();
    } catch (e) {
      setSwitchError(String(e));
    } finally {
      setSwitching(null);
    }
  };

  if (!repoInfo) {
    return (
      <div className="flex flex-col items-center justify-center h-full gap-4" style={{ color: 'var(--text-dim)' }}>
        <div className="w-16 h-16 rounded flex items-center justify-center" style={{ background: 'var(--bg-card)', border: '1px dashed var(--border-dim)' }}>
          <FolderGitIcon className="w-7 h-7 opacity-30" />
        </div>
        <p className="text-[10px] uppercase tracking-[0.2em]">请输入仓库路径以查看仪表盘</p>
      </div>
    );
  }

  return (
    <div className="p-6 space-y-5 max-w-5xl">
      {/* Header */}
      <div className="flex items-center justify-between pb-4" style={{ borderBottom: '1px solid var(--border-dim)' }}>
        <div>
          <h2 className="font-display text-2xl font-bold uppercase tracking-[0.1em]" style={{ color: 'var(--accent-yellow)' }}>
            Git Command Dashboard
          </h2>
          <p className="text-[11px] mt-1" style={{ color: 'var(--text-secondary)' }}>
            Repository status monitor for {repoInfo.branch} branch.
          </p>
        </div>
        <div className={`flex items-center gap-2 px-3 py-1.5 rounded text-[10px] font-bold uppercase tracking-wider border ${
          repoInfo.is_clean
            ? 'text-[var(--accent-green)]'
            : 'text-[var(--accent-yellow)]'
        }`}
        style={repoInfo.is_clean
          ? { background: 'rgba(0,255,136,0.06)', borderColor: 'rgba(0,255,136,0.2)' }
          : { background: 'rgba(245,230,66,0.06)', borderColor: 'rgba(245,230,66,0.2)' }
        }>
          {repoInfo.is_clean ? <CheckCircle2 className="w-3 h-3" /> : <AlertCircle className="w-3 h-3" />}
          {repoInfo.is_clean ? "CLEAN" : "DIRTY"}
        </div>
      </div>

      {/* Accent line */}
      <div className="h-0.5 rounded" style={{
        background: 'linear-gradient(90deg, var(--accent-yellow) 0%, var(--accent-green) 60%, transparent 100%)'
      }} />

      {/* Stat Grid */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-0">
        <StatCell label="当前分支" value={repoInfo.branch} icon={GitBranch} color="cyan" />
        <StatCell label="已暂存" value={String(repoInfo.staged_count)} icon={FilePlus} color="green" />
        <StatCell label="未暂存" value={String(repoInfo.unstaged_count)} icon={FileEdit} color="yellow" />
        <StatCell label="未跟踪" value={String(repoInfo.untracked_count)} icon={FileX} color="red" />
      </div>

      {/* Languages */}
      {languages.length > 0 && (
        <div className="card p-0">
          <div className="flex items-center gap-2 px-4 py-3" style={{ borderBottom: '1px solid var(--border-dim)' }}>
            <span className="text-[8px] font-bold uppercase tracking-[0.2em]" style={{ color: 'var(--text-dim)' }}>语言占比</span>
            <span className="text-[10px] font-mono-tech ml-auto" style={{ color: 'var(--text-dim)' }}>{languages.length} LANGUAGES</span>
          </div>
          <div className="p-4 space-y-3">
            {/* Bar */}
            <div className="flex h-2 rounded-full overflow-hidden">
              {languages.map((l) => (
                <div
                  key={l.name}
                  className="h-full transition-all"
                  style={{ width: `${l.percentage}%`, background: l.color }}
                  title={`${l.name}: ${l.percentage}%`}
                />
              ))}
            </div>
            {/* Legend */}
            <div className="flex flex-wrap gap-x-4 gap-y-2">
              {languages.map((l) => (
                <div key={l.name} className="flex items-center gap-1.5">
                  <div className="w-2.5 h-2.5 rounded-full shrink-0" style={{ background: l.color }} />
                  <span className="text-[11px] font-mono-tech" style={{ color: 'var(--text-secondary)' }}>
                    {l.name}
                  </span>
                  <span className="text-[10px] font-mono-tech" style={{ color: 'var(--text-dim)' }}>
                    {l.percentage}%
                  </span>
                </div>
              ))}
            </div>
          </div>
        </div>
      )}

      {langLoading && (
        <div className="card p-4 flex items-center justify-center gap-2">
          <Loader2 className="w-4 h-4 animate-spin" style={{ color: 'var(--accent-cyan)' }} />
          <span className="text-[10px] uppercase tracking-wider" style={{ color: 'var(--text-dim)' }}>分析语言中...</span>
        </div>
      )}

      {/* Branch Section */}
      <div className="card p-0">
        <div className="flex items-center gap-2 px-4 py-3" style={{ borderBottom: '1px solid var(--border-dim)' }}>
          <GitBranch className="w-4 h-4" style={{ color: 'var(--text-dim)' }} />
          <span className="text-[8px] font-bold uppercase tracking-[0.2em]" style={{ color: 'var(--text-dim)' }}>分支列表</span>
          <span className="text-[10px] font-mono-tech ml-auto" style={{ color: 'var(--text-dim)' }}>{branches.length} BRANCHES</span>
        </div>
        {switchError && (
          <div className="mx-2 mb-2 px-3 py-2 rounded text-[10px]" style={{ background: 'rgba(255,59,92,0.08)', color: 'var(--accent-red)', border: '1px solid rgba(255,59,92,0.15)' }}>
            切换失败: {switchError}
          </div>
        )}
        <div className="max-h-64 overflow-y-auto p-2 space-y-1">
          {branches.length === 0 && (
            <div className="text-center py-8 text-[10px] uppercase tracking-wider" style={{ color: 'var(--text-dim)' }}>
              暂无分支信息
            </div>
          )}
          {branches.map((b) => (
            <button
              key={b.name}
              onClick={() => !b.is_current && handleSwitch(b.name)}
              disabled={!!switching}
              className="w-full text-left flex items-center gap-3 px-3 py-2 rounded transition-all group"
              style={b.is_current
                ? { background: 'rgba(0,255,136,0.06)', border: '1px solid rgba(0,255,136,0.15)' }
                : { border: '1px solid transparent', cursor: switching ? 'not-allowed' : 'pointer' }
              }
              onMouseEnter={(e) => {
                if (!b.is_current && !switching) {
                  e.currentTarget.style.background = 'var(--bg-elevated)';
                  e.currentTarget.style.borderColor = 'var(--border-mid)';
                }
              }}
              onMouseLeave={(e) => {
                if (!b.is_current) {
                  e.currentTarget.style.background = 'transparent';
                  e.currentTarget.style.borderColor = 'transparent';
                }
              }}
            >
              {switching === b.name ? (
                <Loader2 className="w-3.5 h-3.5 animate-spin shrink-0" style={{ color: 'var(--accent-cyan)' }} />
              ) : (
                <div className="w-1.5 h-1.5 rounded-full shrink-0"
                  style={b.is_current
                    ? { background: 'var(--accent-green)', boxShadow: '0 0 6px rgba(0,255,136,0.5)' }
                    : { background: 'var(--text-dim)' }
                  }
                />
              )}
              <span className={`font-mono-tech text-sm ${b.is_current ? 'font-semibold' : ''}`}
                style={b.is_current ? { color: 'var(--accent-green)' } : { color: 'var(--text-secondary)' }}
              >
                {b.name}
              </span>
              {b.is_current && (
                <span className="ml-auto text-[9px] font-bold px-2 py-0.5 rounded uppercase tracking-wider"
                  style={{ background: 'rgba(0,255,136,0.1)', color: 'var(--accent-green)', border: '1px solid rgba(0,255,136,0.2)' }}
                >
                  HEAD
                </span>
              )}
              {!b.is_current && switching !== b.name && (
                <span className="ml-auto text-[9px] font-medium uppercase tracking-wider opacity-0 group-hover:opacity-100 transition-opacity"
                  style={{ color: 'var(--text-dim)' }}
                >
                  切换
                </span>
              )}
            </button>
          ))}
        </div>
      </div>
    </div>
  );
}

function StatCell({ label, value, icon: Icon, color }: {
  label: string; value: string; icon: React.ElementType; color: string;
}) {
  const colorMap: Record<string, { text: string; glow: string }> = {
    cyan: { text: 'var(--accent-cyan)', glow: 'rgba(0,212,255,0.5)' },
    green: { text: 'var(--accent-green)', glow: 'rgba(0,255,136,0.5)' },
    yellow: { text: 'var(--accent-yellow)', glow: 'rgba(245,230,66,0.5)' },
    red: { text: 'var(--accent-red)', glow: 'rgba(255,59,92,0.5)' },
  };
  const c = colorMap[color] || colorMap.green;

  return (
    <div className="p-4" style={{ borderRight: '1px solid var(--border-dim)', borderBottom: '1px solid var(--border-dim)' }}>
      <div className="flex items-center gap-2 mb-2">
        <Icon className="w-3.5 h-3.5" style={{ color: c.text }} />
        <span className="stat-label">{label}</span>
      </div>
      <div className="stat-value" style={{ color: c.text, textShadow: `0 0 12px ${c.glow}` }}>
        {value}
      </div>
    </div>
  );
}

function FolderGitIcon({ className }: { className?: string }) {
  return (
    <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round" className={className}>
      <path d="M6 14l1.5-2.9A2 2 0 019.24 10H20a2 2 0 011.94 2.5l-1.54 6a2 2 0 01-1.95 1.5H4a2 2 0 01-2-2V5a2 2 0 012-2h3.9a2 2 0 011.69.9l.81 1.2a2 2 0 001.67.9H18a2 2 0 012 2v2" />
      <circle cx="14" cy="16" r="2" />
      <path d="M14 16v-4" />
      <path d="M16 12h-4" />
    </svg>
  );
}
