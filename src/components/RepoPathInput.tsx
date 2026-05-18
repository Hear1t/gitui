import { useState, useRef } from "react";
import { FolderGit2, ArrowRight, Radar, X, Folder, Download, CheckCircle2, AlertCircle, ExternalLink } from "lucide-react";
import { ScannedRepo } from "../types";
import type { Update } from "@tauri-apps/plugin-updater";

interface Props {
  value: string;
  onChange: (path: string) => void;
  scanRepos: (root: string, maxDepth: number) => Promise<ScannedRepo[]>;
}

type UpdateStatus = "idle" | "checking" | "available" | "downloading" | "installing" | "need-manual" | "not-found" | "error";

export default function RepoPathInput({ value, onChange, scanRepos }: Props) {
  const [input, setInput] = useState(value);
  const [scanning, setScanning] = useState(false);
  const [scanned, setScanned] = useState<ScannedRepo[]>([]);
  const [showScan, setShowScan] = useState(false);
  const [scanError, setScanError] = useState<string | null>(null);
  const [updateStatus, setUpdateStatus] = useState<UpdateStatus>("idle");
  const [updateVersion, setUpdateVersion] = useState("");
  const [updateNotes, setUpdateNotes] = useState("");
  const [showUpdate, setShowUpdate] = useState(false);
  const [downloadProgress, setDownloadProgress] = useState(0);
  const [downloadTotal, setDownloadTotal] = useState(0);
  const updateRef = useRef<Update | null>(null);

  const handleScan = async () => {
    setScanning(true);
    setScanError(null);
    setShowScan(true);
    try {
      const home = import.meta.env.VITE_HOME_DIR || "/Users/zebinli";
      const repos = await scanRepos(home, 3);
      setScanned(repos);
    } catch (e) {
      setScanError(String(e));
    } finally {
      setScanning(false);
    }
  };

  const handleSelectRepo = (path: string) => {
    setInput(path);
    onChange(path);
    setShowScan(false);
  };

  const handleCheckUpdate = async () => {
    setUpdateStatus("checking");
    setShowUpdate(true);
    try {
      const { check } = await import("@tauri-apps/plugin-updater");
      const update = await check();
      updateRef.current = update;
      if (update) {
        setUpdateVersion(update.version);
        setUpdateNotes(update.body || "暂无更新说明");
        setUpdateStatus("available");
      } else {
        setUpdateStatus("not-found");
      }
    } catch (e) {
      const err = String(e);
      if (err.includes("Could not fetch") || err.includes("No updater config") || err.includes("Not Found")) {
        setUpdateStatus("not-found");
      } else {
        setUpdateStatus("error");
        setUpdateNotes(err);
      }
    }
  };



  const handleInstallUpdate = async () => {
    const update = updateRef.current;
    if (!update) {
      setUpdateStatus("error");
      setUpdateNotes("更新对象已失效，请重新检查更新");
      return;
    }
    // macOS unsigned apps cannot auto-replace, guide manual install
    if (/Mac/.test(navigator.platform)) {
      setUpdateStatus("need-manual");
      return;
    }
    try {
      setUpdateStatus("downloading");
      setDownloadProgress(0);
      setDownloadTotal(0);
      await update.downloadAndInstall((event) => {
        switch (event.event) {
          case "Started":
            setDownloadTotal(event.data.contentLength || 0);
            break;
          case "Progress":
            setDownloadProgress((prev) => prev + event.data.chunkLength);
            break;
          case "Finished":
            setUpdateStatus("installing");
            break;
        }
      });
      setUpdateStatus("not-found");
      setShowUpdate(false);
    } catch (e) {
      setUpdateStatus("error");
      setUpdateNotes(String(e));
    }
  };

  const handleOpenDownloadPage = async () => {
    try {
      const { openUrl } = await import("@tauri-apps/plugin-opener");
      await openUrl("https://github.com/Hear1t/gitui/releases/latest");
    } catch {
      window.open("https://github.com/Hear1t/gitui/releases/latest", "_blank");
    }
  };

  return (
    <div className="relative">
      <div className="flex items-center gap-3 px-5 py-3" style={{ background: 'var(--bg-panel)', borderBottom: '1px solid var(--border-dim)' }}>
        <div className="flex items-center gap-2 min-w-fit" style={{ color: 'var(--text-dim)' }}>
          <FolderGit2 className="w-4 h-4" />
          <span className="text-[11px] font-bold uppercase tracking-[0.15em]">仓库路径</span>
        </div>
        <div className="flex-1 relative">
          <input
            type="text"
            value={input}
            onChange={(e) => setInput(e.target.value)}
            onKeyDown={(e) => { if (e.key === "Enter") onChange(input); }}
            placeholder="输入本地 Git 仓库绝对路径..."
            className="w-full rounded px-3 py-2 text-xs font-mono-tech focus:outline-none transition-all"
            style={{
              background: 'var(--bg-void)',
              border: '1px solid var(--border-dim)',
              color: 'var(--text-primary)',
            }}
            onFocus={(e) => { e.target.style.borderColor = 'var(--accent-green)'; }}
            onBlur={(e) => { e.target.style.borderColor = 'var(--border-dim)'; }}
          />
          {input && (
            <button
              onClick={() => onChange(input)}
              className="absolute right-2 top-1/2 -translate-y-1/2 p-1 transition-colors"
              style={{ color: 'var(--text-dim)' }}
              onMouseEnter={(e) => { (e.target as HTMLElement).style.color = 'var(--accent-green)'; }}
              onMouseLeave={(e) => { (e.target as HTMLElement).style.color = 'var(--text-dim)'; }}
            >
              <ArrowRight className="w-4 h-4" />
            </button>
          )}
        </div>
        <button
          onClick={handleScan}
          disabled={scanning}
          className="flex items-center gap-2 px-3 py-2 rounded text-[10px] font-bold uppercase tracking-wider transition-all"
          style={{
            background: 'rgba(0,212,255,0.06)',
            border: '1px solid rgba(0,212,255,0.2)',
            color: 'var(--accent-cyan)',
          }}
          onMouseEnter={(e) => {
            const el = e.currentTarget;
            el.style.borderColor = 'var(--accent-cyan)';
            el.style.boxShadow = '0 0 12px rgba(0,212,255,0.1)';
          }}
          onMouseLeave={(e) => {
            const el = e.currentTarget;
            el.style.borderColor = 'rgba(0,212,255,0.2)';
            el.style.boxShadow = 'none';
          }}
        >
          <Radar className={`w-3 h-3 ${scanning ? 'animate-spin' : ''}`} />
          {scanning ? "扫描中..." : "扫描"}
        </button>
        <button
          onClick={handleCheckUpdate}
          disabled={updateStatus === "checking"}
          className="flex items-center gap-2 px-3 py-2 rounded text-[10px] font-bold uppercase tracking-wider transition-all"
          style={{
            background: 'rgba(0,255,136,0.04)',
            border: '1px solid var(--border-dim)',
            color: 'var(--accent-green)',
          }}
          onMouseEnter={(e) => {
            const el = e.currentTarget;
            el.style.borderColor = 'var(--accent-green)';
            el.style.boxShadow = '0 0 12px rgba(0,255,136,0.08)';
          }}
          onMouseLeave={(e) => {
            const el = e.currentTarget;
            el.style.borderColor = 'var(--border-dim)';
            el.style.boxShadow = 'none';
          }}
        >
          {updateStatus === "checking" ? (
            <div className="w-3 h-3 border-2 border-[var(--accent-green)] border-t-transparent rounded-full animate-spin" />
          ) : (
            <Download className="w-3 h-3" />
          )}
          检查更新
        </button>
      </div>

      {/* Scan Results Dropdown */}
      {showScan && (
        <div className="absolute left-0 right-0 z-50 mx-5 mt-1">
          <div className="card p-0 max-h-80 overflow-hidden flex flex-col" style={{ boxShadow: '0 8px 32px rgba(0,0,0,0.6)' }}>
            <div className="flex items-center justify-between px-4 py-2.5" style={{ borderBottom: '1px solid var(--border-dim)' }}>
              <div className="flex items-center gap-2">
                <Radar className="w-3.5 h-3.5" style={{ color: 'var(--accent-cyan)' }} />
                <span className="text-[10px] font-bold uppercase tracking-wider" style={{ color: 'var(--accent-cyan)' }}>
                  扫描结果
                </span>
                <span className="text-[10px] font-mono-tech" style={{ color: 'var(--text-dim)' }}>
                  {scanned.length} REPOS
                </span>
              </div>
              <button
                onClick={() => setShowScan(false)}
                className="p-1 rounded transition-colors"
                style={{ color: 'var(--text-dim)' }}
                onMouseEnter={(e) => { (e.target as HTMLElement).style.color = 'var(--accent-red)'; }}
                onMouseLeave={(e) => { (e.target as HTMLElement).style.color = 'var(--text-dim)'; }}
              >
                <X className="w-3.5 h-3.5" />
              </button>
            </div>

            <div className="flex-1 overflow-y-auto p-2">
              {scanning && scanned.length === 0 && (
                <div className="flex flex-col items-center justify-center py-8 gap-3">
                  <div className="w-6 h-6 border-2 border-[var(--accent-cyan)] border-t-transparent rounded-full animate-spin" />
                  <p className="text-[10px] uppercase tracking-wider" style={{ color: 'var(--text-dim)' }}>正在扫描本地仓库...</p>
                </div>
              )}

              {scanError && (
                <div className="text-center py-6 text-[10px] uppercase tracking-wider" style={{ color: 'var(--accent-red)' }}>
                  扫描失败: {scanError}
                </div>
              )}

              {!scanning && scanned.length === 0 && !scanError && (
                <div className="text-center py-8">
                  <Folder className="w-8 h-8 mx-auto mb-2 opacity-20" style={{ color: 'var(--text-dim)' }} />
                  <p className="text-[10px] uppercase tracking-wider" style={{ color: 'var(--text-dim)' }}>
                    未找到 Git 仓库
                  </p>
                  <p className="text-[9px] mt-1" style={{ color: 'var(--text-dim)' }}>
                    尝试把项目放在 ~/Projects 或 ~/Code 目录下
                  </p>
                </div>
              )}

              <div className="space-y-1">
                {scanned.map((repo) => (
                  <button
                    key={repo.path}
                    onClick={() => handleSelectRepo(repo.path)}
                    className="w-full text-left px-3 py-2.5 rounded transition-all flex items-center gap-3"
                    style={{ border: '1px solid transparent' }}
                    onMouseEnter={(e) => {
                      e.currentTarget.style.background = 'rgba(0,255,136,0.04)';
                      e.currentTarget.style.borderColor = 'var(--border-mid)';
                    }}
                    onMouseLeave={(e) => {
                      e.currentTarget.style.background = 'transparent';
                      e.currentTarget.style.borderColor = 'transparent';
                    }}
                  >
                    <FolderGit2 className="w-4 h-4 shrink-0" style={{ color: 'var(--accent-green)' }} />
                    <div className="flex-1 min-w-0">
                      <div className="text-xs font-medium truncate" style={{ color: 'var(--text-primary)' }}>
                        {repo.name}
                      </div>
                      <div className="text-[9px] font-mono-tech truncate" style={{ color: 'var(--text-dim)' }}>
                        {repo.path}
                      </div>
                    </div>
                    <ArrowRight className="w-3 h-3 shrink-0" style={{ color: 'var(--text-dim)' }} />
                  </button>
                ))}
              </div>
            </div>
          </div>
        </div>
      )}

      {/* Update Panel */}
      {showUpdate && (
        <div className="absolute right-5 z-50 mt-1" style={{ width: '320px' }}>
          <div className="card p-0 flex flex-col" style={{ boxShadow: '0 8px 32px rgba(0,0,0,0.6)' }}>
            <div className="flex items-center justify-between px-4 py-2.5" style={{ borderBottom: '1px solid var(--border-dim)' }}>
              <div className="flex items-center gap-2">
                <Download className="w-3.5 h-3.5" style={{ color: 'var(--accent-green)' }} />
                <span className="text-[10px] font-bold uppercase tracking-wider" style={{ color: 'var(--accent-green)' }}>
                  检查更新
                </span>
              </div>
              <button
                onClick={() => { setShowUpdate(false); setUpdateStatus("idle"); }}
                className="p-1 rounded transition-colors"
                style={{ color: 'var(--text-dim)' }}
                onMouseEnter={(e) => { (e.target as HTMLElement).style.color = 'var(--accent-red)'; }}
                onMouseLeave={(e) => { (e.target as HTMLElement).style.color = 'var(--text-dim)'; }}
              >
                <X className="w-3.5 h-3.5" />
              </button>
            </div>

            <div className="p-4">
              {updateStatus === "checking" && (
                <div className="flex flex-col items-center justify-center py-4 gap-3">
                  <div className="w-6 h-6 border-2 border-[var(--accent-green)] border-t-transparent rounded-full animate-spin" />
                  <p className="text-[10px] uppercase tracking-wider" style={{ color: 'var(--text-dim)' }}>
                    正在检查最新版本...
                  </p>
                </div>
              )}

              {updateStatus === "available" && (
                <div className="space-y-3">
                  <div className="flex items-center gap-2">
                    <AlertCircle className="w-4 h-4" style={{ color: 'var(--accent-yellow)' }} />
                    <span className="text-xs font-bold" style={{ color: 'var(--accent-yellow)' }}>
                      发现新版本 v{updateVersion}
                    </span>
                  </div>
                  <div className="text-[10px] leading-relaxed max-h-24 overflow-y-auto px-2 py-1.5 rounded"
                    style={{ background: 'var(--bg-void)', color: 'var(--text-secondary)' }}
                  >
                    {updateNotes}
                  </div>
                  <button
                    onClick={handleInstallUpdate}
                    className="w-full flex items-center justify-center gap-2 py-2 rounded text-[10px] font-bold uppercase tracking-wider transition-all"
                    style={{
                      background: 'rgba(0,255,136,0.08)',
                      border: '1px solid var(--border-mid)',
                      color: 'var(--accent-green)',
                    }}
                    onMouseEnter={(e) => {
                      e.currentTarget.style.background = 'rgba(0,255,136,0.12)';
                      e.currentTarget.style.boxShadow = '0 0 16px rgba(0,255,136,0.1)';
                    }}
                    onMouseLeave={(e) => {
                      e.currentTarget.style.background = 'rgba(0,255,136,0.08)';
                      e.currentTarget.style.boxShadow = 'none';
                    }}
                  >
                    <Download className="w-3 h-3" />
                    下载并安装更新
                  </button>
                </div>
              )}

              {(updateStatus === "downloading" || updateStatus === "installing") && (
                <div className="space-y-3">
                  <div className="flex items-center justify-between">
                    <span className="text-[10px] font-bold uppercase tracking-wider" style={{ color: 'var(--accent-green)' }}>
                      {updateStatus === "downloading" ? "正在下载更新..." : "正在安装更新..."}
                    </span>
                    <span className="text-[10px] font-mono-tech" style={{ color: 'var(--text-dim)' }}>
                      {updateStatus === "downloading" && downloadTotal > 0
                        ? `${(downloadProgress / 1024 / 1024).toFixed(1)} / ${(downloadTotal / 1024 / 1024).toFixed(1)} MB`
                        : updateStatus === "downloading"
                        ? `${(downloadProgress / 1024 / 1024).toFixed(1)} MB`
                        : "请稍候..."
                      }
                    </span>
                  </div>
                  <div className="h-1.5 rounded-full overflow-hidden" style={{ background: 'var(--bg-void)' }}>
                    <div
                      className="h-full rounded-full transition-all duration-200"
                      style={{
                        width: `${updateStatus === "installing" ? 100 : downloadTotal > 0 ? Math.min((downloadProgress / downloadTotal) * 100, 100) : 0}%`,
                        background: 'var(--accent-green)',
                        boxShadow: '0 0 8px rgba(0,255,136,0.4)',
                      }}
                    />
                  </div>
                  {updateStatus === "downloading" && (
                    <p className="text-[9px]" style={{ color: 'var(--text-dim)' }}>
                      下载完成后将自动安装并重启应用
                    </p>
                  )}
                  {updateStatus === "installing" && (
                    <div className="flex items-center gap-2">
                      <div className="w-3 h-3 border-2 border-[var(--accent-green)] border-t-transparent rounded-full animate-spin" />
                      <span className="text-[9px]" style={{ color: 'var(--text-dim)' }}>
                        正在替换应用文件，请勿关闭...
                      </span>
                    </div>
                  )}
                </div>
              )}

              {updateStatus === "not-found" && (
                <div className="flex flex-col items-center justify-center py-4 gap-2">
                  <CheckCircle2 className="w-6 h-6" style={{ color: 'var(--accent-green)' }} />
                  <p className="text-xs font-medium" style={{ color: 'var(--text-primary)' }}>
                    已是最新版本
                  </p>
                  <p className="text-[10px]" style={{ color: 'var(--text-dim)' }}>
                    当前版本 v0.1.0
                  </p>
                  <p className="text-[9px] mt-1 text-center" style={{ color: 'var(--text-dim)' }}>
                    发布到 GitHub Releases 后可自动检查更新
                  </p>
                </div>
              )}

              {updateStatus === "need-manual" && (
                <div className="space-y-3">
                  <div className="flex items-center gap-2">
                    <AlertCircle className="w-4 h-4" style={{ color: 'var(--accent-yellow)' }} />
                    <span className="text-xs font-bold" style={{ color: 'var(--accent-yellow)' }}>
                      自动安装失败
                    </span>
                  </div>
                  <p className="text-[10px] leading-relaxed" style={{ color: 'var(--text-secondary)' }}>
                    macOS 安全机制阻止了自动替换应用。请手动下载最新版本并安装。
                  </p>
                  <button
                    onClick={handleOpenDownloadPage}
                    className="w-full flex items-center justify-center gap-2 py-2 rounded text-[10px] font-bold uppercase tracking-wider transition-all"
                    style={{
                      background: 'rgba(0,212,255,0.08)',
                      border: '1px solid rgba(0,212,255,0.3)',
                      color: 'var(--accent-cyan)',
                    }}
                    onMouseEnter={(e) => {
                      e.currentTarget.style.background = 'rgba(0,212,255,0.12)';
                      e.currentTarget.style.boxShadow = '0 0 16px rgba(0,212,255,0.1)';
                    }}
                    onMouseLeave={(e) => {
                      e.currentTarget.style.background = 'rgba(0,212,255,0.08)';
                      e.currentTarget.style.boxShadow = 'none';
                    }}
                  >
                    <ExternalLink className="w-3 h-3" />
                    前往下载页面
                  </button>
                </div>
              )}

              {updateStatus === "error" && (
                <div className="flex flex-col items-center justify-center py-4 gap-2">
                  <AlertCircle className="w-6 h-6" style={{ color: 'var(--accent-red)' }} />
                  <p className="text-xs font-medium" style={{ color: 'var(--accent-red)' }}>
                    检查更新失败
                  </p>
                  <p className="text-[10px] text-center max-h-16 overflow-y-auto px-2" style={{ color: 'var(--text-dim)' }}>
                    {updateNotes}
                  </p>
                </div>
              )}
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
