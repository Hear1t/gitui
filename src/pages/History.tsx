import { useState } from "react";
import { Clock, User, FileCode2, GitBranch, ChevronRight } from "lucide-react";
import { Commit, CommitFile } from "../types";

interface Props {
  commits: Commit[];
  getCommitFiles: (hash: string) => Promise<CommitFile[]>;
}

export default function History({ commits, getCommitFiles }: Props) {
  const [selectedHash, setSelectedHash] = useState<string | null>(null);
  const [files, setFiles] = useState<CommitFile[]>([]);
  const [loading, setLoading] = useState(false);

  const handleSelect = async (hash: string) => {
    if (selectedHash === hash) { setSelectedHash(null); return; }
    setSelectedHash(hash);
    setLoading(true);
    try { const f = await getCommitFiles(hash); setFiles(f); }
    catch { setFiles([]); }
    finally { setLoading(false); }
  };

  const selectedCommit = commits.find((c) => c.hash === selectedHash);

  return (
    <div className="p-6 h-full flex flex-col">
      <div className="flex items-center justify-between pb-4 mb-4" style={{ borderBottom: '1px solid var(--border-dim)' }}>
        <div>
          <h2 className="font-display text-2xl font-bold uppercase tracking-[0.1em]" style={{ color: 'var(--accent-yellow)' }}>
            Commit History
          </h2>
          <p className="text-[11px] mt-1" style={{ color: 'var(--text-secondary)' }}>
            Recent commit records and change tracking.
          </p>
        </div>
        <span className="text-[10px] font-mono-tech px-2.5 py-1 rounded" style={{ color: 'var(--text-dim)', background: 'var(--bg-elevated)', border: '1px solid var(--border-dim)' }}>
          {commits.length} RECORDS
        </span>
      </div>

      <div className="flex-1 flex gap-5 min-h-0">
        <div className="flex-1 overflow-y-auto pr-2">
          <div className="space-y-0">
            {commits.map((c, index) => (
              <div key={c.hash} className="flex group">
                <div className="flex flex-col items-center mr-4 pt-3">
                  {/* Color by commit type */}
                  {(() => {
                    const isMerge = c.parents.length > 1;
                    const isSelected = selectedHash === c.hash;
                    const dotColor = isSelected
                      ? 'var(--accent-green)'
                      : isMerge
                        ? 'var(--accent-cyan)'
                        : 'var(--accent-yellow)';
                    const dotBg = isSelected
                      ? 'var(--accent-green)'
                      : isMerge
                        ? 'rgba(0,212,255,0.15)'
                        : 'rgba(245,230,66,0.15)';
                    const dotShadow = isSelected
                      ? '0 0 8px rgba(0,255,136,0.6)'
                      : isMerge
                        ? '0 0 6px rgba(0,212,255,0.4)'
                        : '0 0 6px rgba(245,230,66,0.3)';
                    const lineColor = isMerge
                      ? 'rgba(0,212,255,0.25)'
                      : 'rgba(245,230,66,0.2)';
                    return (
                      <>
                        <div className="w-2 h-2 rounded-full border z-10 transition-all"
                          style={{
                            background: dotBg,
                            borderColor: dotColor,
                            boxShadow: dotShadow,
                          }}
                        />
                        {index < commits.length - 1 && (
                          <div className="w-px flex-1 mt-1 transition-colors" style={{ background: lineColor }} />
                        )}
                      </>
                    );
                  })()}
                </div>
                <div onClick={() => handleSelect(c.hash)} className="flex-1 pb-5 cursor-pointer">
                  <div className="card p-4 transition-all duration-200"
                    style={selectedHash === c.hash
                      ? { borderColor: 'var(--border-bright)' }
                      : {}
                    }
                  >
                    <div className="flex items-start justify-between gap-3">
                      <div className="flex-1 min-w-0">
                        <p className="text-sm font-medium mb-1.5 line-clamp-2" style={{ color: 'var(--text-primary)' }}>
                          {c.message}
                        </p>
                        <div className="flex items-center gap-3 text-[10px] uppercase tracking-wider" style={{ color: 'var(--text-dim)' }}>
                          <span className="flex items-center gap-1"><User className="w-3 h-3" />{c.author}</span>
                          <span className="flex items-center gap-1"><Clock className="w-3 h-3" />{c.date.slice(0,16).replace("T"," ")}</span>
                        </div>
                      </div>
                      <div className="flex items-center gap-2 shrink-0">
                        <code className="text-[10px] font-mono-tech px-2 py-1 rounded" style={{ background: 'var(--bg-void)', color: 'var(--text-dim)', border: '1px solid var(--border-dim)' }}>
                          {c.short_hash}
                        </code>
                        <ChevronRight className="w-4 h-4 transition-transform"
                          style={selectedHash === c.hash ? { color: 'var(--accent-green)', transform: 'rotate(90deg)' } : { color: 'var(--text-dim)' }}
                        />
                      </div>
                    </div>
                    {c.parents.length > 1 && (
                      <div className="mt-2 flex items-center gap-1.5">
                        <GitBranch className="w-3 h-3" style={{ color: 'var(--accent-cyan)' }} />
                        <span className="tag tag-cyan text-[9px]">Merge {c.parents.length} parents</span>
                      </div>
                    )}
                  </div>
                </div>
              </div>
            ))}
          </div>
        </div>

        {selectedHash && selectedCommit && (
          <div className="w-80 card flex flex-col overflow-hidden">
            <div className="p-4" style={{ borderBottom: '1px solid var(--border-dim)' }}>
              <div className="flex items-center gap-2 mb-2">
                <code className="text-sm font-mono-tech font-bold" style={{ color: 'var(--accent-green)' }}>{selectedCommit.short_hash}</code>
                <span className="text-[10px] font-mono-tech" style={{ color: 'var(--text-dim)' }}>{selectedCommit.hash.slice(0,14)}...</span>
              </div>
              <p className="text-sm font-medium mb-2" style={{ color: 'var(--text-primary)' }}>{selectedCommit.message}</p>
              <div className="flex items-center gap-2 text-[10px] uppercase tracking-wider" style={{ color: 'var(--text-dim)' }}>
                <User className="w-3 h-3" />{selectedCommit.author}
              </div>
            </div>
            <div className="flex-1 overflow-y-auto p-3">
              <div className="flex items-center gap-2 mb-3">
                <FileCode2 className="w-3.5 h-3.5" style={{ color: 'var(--text-dim)' }} />
                <span className="text-[8px] font-bold uppercase tracking-[0.2em]" style={{ color: 'var(--text-dim)' }}>更改的文件 ({files.length})</span>
              </div>
              {loading ? (
                <div className="flex items-center justify-center py-8">
                  <div className="w-5 h-5 border-2 border-[var(--accent-green)] border-t-transparent rounded-full animate-spin" />
                </div>
              ) : files.length === 0 ? (
                <p className="text-center py-4 text-[10px] uppercase tracking-wider" style={{ color: 'var(--text-dim)' }}>无文件更改</p>
              ) : (
                <div className="space-y-1">
                  {files.map((f) => (
                    <div key={f.path} className="flex items-center justify-between text-sm px-2.5 py-2 rounded transition-colors"
                      style={{ background: 'var(--bg-void)', border: '1px solid var(--border-dim)' }}
                    >
                      <span className="truncate text-xs font-mono-tech" style={{ color: 'var(--text-secondary)' }}>{f.path}</span>
                      <StatusBadge status={f.status} />
                    </div>
                  ))}
                </div>
              )}
            </div>
          </div>
        )}
      </div>
    </div>
  );
}

function StatusBadge({ status }: { status: string }) {
  const config: Record<string, { style: React.CSSProperties; label: string }> = {
    Added: { style: { background: 'rgba(0,255,136,0.1)', color: 'var(--accent-green)', border: '1px solid rgba(0,255,136,0.2)' }, label: "A" },
    Modified: { style: { background: 'rgba(245,230,66,0.1)', color: 'var(--accent-yellow)', border: '1px solid rgba(245,230,66,0.2)' }, label: "M" },
    Deleted: { style: { background: 'rgba(255,59,92,0.1)', color: 'var(--accent-red)', border: '1px solid rgba(255,59,92,0.2)' }, label: "D" },
    Renamed: { style: { background: 'rgba(0,212,255,0.1)', color: 'var(--accent-cyan)', border: '1px solid rgba(0,212,255,0.2)' }, label: "R" },
    Changed: { style: { background: 'rgba(226,234,216,0.05)', color: 'var(--text-dim)', border: '1px solid rgba(226,234,216,0.1)' }, label: "C" },
  };
  const c = config[status] || config.Changed;
  return <span className="text-[10px] font-bold px-1.5 py-0.5 rounded shrink-0" style={c.style}>{c.label}</span>;
}
