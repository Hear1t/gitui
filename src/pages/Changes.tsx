import { useState } from "react";
import { FilePlus, FileEdit, FileX, CircleDot, ChevronDown, ChevronRight } from "lucide-react";
import { FileStatus } from "../types";
import DiffContent from "../components/DiffContent";

interface Props {
  files: FileStatus[];
  getFileDiff: (filePath: string, staged: boolean) => Promise<string>;
}

export default function Changes({ files, getFileDiff }: Props) {
  const staged = files.filter((f) => f.staged);
  const unstaged = files.filter((f) => !f.staged);

  return (
    <div className="p-6 h-full overflow-y-auto">
      <div className="flex items-center justify-between pb-4 mb-4" style={{ borderBottom: '1px solid var(--border-dim)' }}>
        <div>
          <h2 className="font-display text-2xl font-bold uppercase tracking-[0.1em]" style={{ color: 'var(--accent-yellow)' }}>
            Working Changes
          </h2>
          <p className="text-[11px] mt-1" style={{ color: 'var(--text-secondary)' }}>
            Staged and unstaged file modifications.
          </p>
        </div>
        {files.length > 0 && (
          <span className="text-[10px] font-mono-tech px-2.5 py-1 rounded" style={{ color: 'var(--text-dim)', background: 'var(--bg-elevated)', border: '1px solid var(--border-dim)' }}>
            {files.length} FILES
          </span>
        )}
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        <FileSection title="STAGED" files={staged} accent="green" getFileDiff={getFileDiff} />
        <FileSection title="UNSTAGED" files={unstaged} accent="yellow" getFileDiff={getFileDiff} />
      </div>
    </div>
  );
}

function FileSection({ title, files, accent, getFileDiff }: {
  title: string; files: FileStatus[]; accent: "green" | "yellow";
  getFileDiff: (filePath: string, staged: boolean) => Promise<string>;
}) {
  const [expandedFile, setExpandedFile] = useState<string | null>(null);
  const [fileDiff, setFileDiff] = useState<string>("");
  const [loadingDiff, setLoadingDiff] = useState(false);

  const handleToggle = async (file: FileStatus) => {
    if (expandedFile === file.path) { setExpandedFile(null); return; }
    setExpandedFile(file.path);
    setLoadingDiff(true);
    try { const diff = await getFileDiff(file.path, file.staged); setFileDiff(diff); }
    catch { setFileDiff(""); }
    finally { setLoadingDiff(false); }
  };

  const accentColor = accent === "green" ? 'var(--accent-green)' : 'var(--accent-yellow)';
  const accentBg = accent === "green" ? 'rgba(0,255,136,0.06)' : 'rgba(245,230,66,0.06)';

  return (
    <div className="card p-0">
      <div className="flex items-center gap-2 px-4 py-3" style={{ borderBottom: '1px solid var(--border-dim)', background: accentBg }}>
        <div className="w-1.5 h-1.5 rounded-full" style={{ background: accentColor, boxShadow: `0 0 6px ${accentColor}` }} />
        <span className="text-[8px] font-bold uppercase tracking-[0.2em]" style={{ color: accentColor }}>{title}</span>
        <span className="text-[10px] font-mono-tech ml-auto" style={{ color: 'var(--text-dim)' }}>{files.length}</span>
      </div>
      <div>
        {files.length === 0 && (
          <div className="flex flex-col items-center justify-center py-10" style={{ color: 'var(--text-dim)' }}>
            <CircleDot className="w-8 h-8 mb-2 opacity-30" />
            <p className="text-[10px] uppercase tracking-[0.2em]">无文件</p>
          </div>
        )}
        {files.map((f) => (
          <div key={f.path}>
            <div onClick={() => handleToggle(f)}
              className="flex items-center gap-3 px-4 py-3 cursor-pointer transition-colors"
              style={{ borderBottom: '1px solid var(--border-dim)' }}
              onMouseEnter={(e) => { e.currentTarget.style.background = 'var(--bg-elevated)'; }}
              onMouseLeave={(e) => { e.currentTarget.style.background = 'transparent'; }}
            >
              <FileIcon status={f.status} />
              <span className="text-xs font-mono-tech truncate flex-1" style={{ color: 'var(--text-primary)' }}>{f.path}</span>
              <StatusTag status={f.status} />
              {expandedFile === f.path ? (
                <ChevronDown className="w-3.5 h-3.5" style={{ color: 'var(--text-dim)' }} />
              ) : (
                <ChevronRight className="w-3.5 h-3.5" style={{ color: 'var(--text-dim)' }} />
              )}
            </div>
            {expandedFile === f.path && (
              <div style={{ borderBottom: '1px solid var(--border-dim)' }}>
                {loadingDiff ? (
                  <div className="flex items-center justify-center py-6">
                    <div className="w-5 h-5 border-2 border-[var(--accent-green)] border-t-transparent rounded-full animate-spin" />
                  </div>
                ) : fileDiff ? (
                  <div className="p-1" style={{ background: 'var(--bg-void)' }}>
                    <DiffContent text={fileDiff} />
                  </div>
                ) : (
                  <div className="py-6 text-center text-[10px] uppercase tracking-wider" style={{ color: 'var(--text-dim)' }}>无差异内容</div>
                )}
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
}

function FileIcon({ status }: { status: string }) {
  if (status.includes("Added")) return <FilePlus className="w-4 h-4 shrink-0" style={{ color: 'var(--accent-green)' }} />;
  if (status.includes("Deleted")) return <FileX className="w-4 h-4 shrink-0" style={{ color: 'var(--accent-red)' }} />;
  return <FileEdit className="w-4 h-4 shrink-0" style={{ color: 'var(--accent-yellow)' }} />;
}

function StatusTag({ status }: { status: string }) {
  let style: React.CSSProperties = { background: 'rgba(245,230,66,0.1)', color: 'var(--accent-yellow)', border: '1px solid rgba(245,230,66,0.2)' };
  let label = "M";
  if (status.includes("Added")) {
    style = { background: 'rgba(0,255,136,0.1)', color: 'var(--accent-green)', border: '1px solid rgba(0,255,136,0.2)' };
    label = "A";
  } else if (status.includes("Deleted")) {
    style = { background: 'rgba(255,59,92,0.1)', color: 'var(--accent-red)', border: '1px solid rgba(255,59,92,0.2)' };
    label = "D";
  } else if (status.includes("Untracked")) {
    style = { background: 'rgba(226,234,216,0.05)', color: 'var(--text-dim)', border: '1px solid rgba(226,234,216,0.1)' };
    label = "?";
  }
  return <span className="text-[10px] font-bold px-1.5 py-0.5 rounded shrink-0" style={style}>{label}</span>;
}
