import { useState } from "react";
import { Search, FileDiff, GitCommit } from "lucide-react";
import { Commit } from "../types";
import DiffContent from "../components/DiffContent";

interface Props {
  commits: Commit[];
  getDiff: (target: string, staged: boolean) => Promise<string>;
}

export default function DiffViewer({ commits, getDiff }: Props) {
  const [diffText, setDiffText] = useState<string>("");
  const [loading, setLoading] = useState(false);
  const [mode, setMode] = useState<"unstaged" | "staged" | "commit">("unstaged");
  const [selectedCommit, setSelectedCommit] = useState("");

  const loadDiff = async () => {
    setLoading(true);
    try {
      let text = "";
      if (mode === "unstaged") text = await getDiff("", false);
      else if (mode === "staged") text = await getDiff("", true);
      else if (mode === "commit" && selectedCommit) text = await getDiff(selectedCommit, false);
      setDiffText(text);
    } catch (e) { setDiffText(`Error: ${e}`); }
    finally { setLoading(false); }
  };

  return (
    <div className="p-6 h-full flex flex-col">
      <div className="flex items-center justify-between pb-4 mb-4" style={{ borderBottom: '1px solid var(--border-dim)' }}>
        <div>
          <h2 className="font-display text-2xl font-bold uppercase tracking-[0.1em]" style={{ color: 'var(--accent-yellow)' }}>
            Diff Viewer
          </h2>
          <p className="text-[11px] mt-1" style={{ color: 'var(--text-secondary)' }}>
            Code change comparison and analysis.
          </p>
        </div>
      </div>

      <div className="flex items-center gap-3 mb-4">
        <div className="flex p-0.5 rounded" style={{ background: 'var(--bg-panel)', border: '1px solid var(--border-dim)' }}>
          {[
            { value: "unstaged" as const, label: "未暂存" },
            { value: "staged" as const, label: "已暂存" },
            { value: "commit" as const, label: "提交" },
          ].map((opt) => (
            <button
              key={opt.value}
              onClick={() => { setMode(opt.value); setDiffText(""); }}
              className="px-4 py-1.5 rounded text-[10px] font-bold uppercase tracking-wider transition-all"
              style={mode === opt.value
                ? { background: 'var(--bg-elevated)', color: 'var(--accent-green)', border: '1px solid var(--border-mid)' }
                : { color: 'var(--text-dim)' }
              }
            >
              {opt.label}
            </button>
          ))}
        </div>

        {mode === "commit" && (
          <div className="relative flex-1 max-w-md">
            <GitCommit className="absolute left-3 top-1/2 -translate-y-1/2 w-3.5 h-3.5" style={{ color: 'var(--text-dim)' }} />
            <select
              value={selectedCommit}
              onChange={(e) => setSelectedCommit(e.target.value)}
              className="w-full rounded pl-9 pr-3 py-2 text-xs font-mono-tech focus:outline-none"
              style={{ background: 'var(--bg-panel)', border: '1px solid var(--border-dim)', color: 'var(--text-primary)' }}
            >
              <option value="">选择提交...</option>
              {commits.map((c) => (
                <option key={c.hash} value={c.hash}>{c.short_hash} — {c.message.slice(0, 50)}</option>
              ))}
            </select>
          </div>
        )}

        <button
          onClick={loadDiff}
          disabled={mode === "commit" && !selectedCommit}
          className="flex items-center gap-2 px-4 py-2 rounded text-[10px] font-bold uppercase tracking-wider transition-all"
          style={mode === "commit" && !selectedCommit
            ? { background: 'var(--bg-elevated)', color: 'var(--text-dim)', border: '1px solid var(--border-dim)' }
            : { background: 'rgba(0,255,136,0.08)', color: 'var(--accent-green)', border: '1px solid var(--border-mid)' }
          }
        >
          <Search className="w-3.5 h-3.5" />
          查看差异
        </button>
      </div>

      <div className="flex-1 overflow-auto card p-0">
        {loading ? (
          <div className="flex items-center justify-center h-full" style={{ color: 'var(--text-dim)' }}>
            <div className="w-6 h-6 border-2 border-[var(--accent-green)] border-t-transparent rounded-full animate-spin mr-3" />
            <span className="text-[10px] uppercase tracking-wider">加载中...</span>
          </div>
        ) : diffText ? (
          <div className="p-1" style={{ background: 'var(--bg-void)' }}>
            <DiffContent text={diffText} />
          </div>
        ) : (
          <div className="flex flex-col items-center justify-center h-full" style={{ color: 'var(--text-dim)' }}>
            <FileDiff className="w-12 h-12 mb-3 opacity-20" />
            <p className="text-[10px] uppercase tracking-[0.2em]">选择类型后点击「查看差异」</p>
          </div>
        )}
      </div>
    </div>
  );
}

