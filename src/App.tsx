import { useState } from "react";
import { AlertTriangle, FolderOpen } from "lucide-react";
import { Page } from "./types";
import { useGit } from "./hooks/useGit";
import Sidebar from "./components/Sidebar";
import RepoPathInput from "./components/RepoPathInput";
import Dashboard from "./pages/Dashboard";
import History from "./pages/History";
import Changes from "./pages/Changes";
import DiffViewer from "./pages/DiffViewer";

function App() {
  const [page, setPage] = useState<Page>("dashboard");
  const [repoPath, setRepoPath] = useState("");
  const { repoInfo, status, commits, branches, loading, error, isRepo, refresh, getDiff, getFileDiff, getCommitFiles, scanRepos, checkoutBranch, getLanguages } =
    useGit(repoPath);

  const renderPage = () => {
    if (loading) {
      return (
        <div className="flex flex-col items-center justify-center h-full gap-4">
          <div className="w-8 h-8 border-2 border-[var(--accent-green)] border-t-transparent rounded-full animate-spin" />
          <p className="text-[10px] uppercase tracking-[0.2em]" style={{ color: 'var(--text-dim)' }}>正在读取仓库数据...</p>
        </div>
      );
    }
    if (error) {
      return (
        <div className="flex flex-col items-center justify-center h-full gap-3">
          <div className="w-14 h-14 rounded-2xl flex items-center justify-center" style={{ background: 'rgba(255,59,92,0.1)', border: '1px solid rgba(255,59,92,0.2)' }}>
            <AlertTriangle className="w-7 h-7" style={{ color: 'var(--accent-red)' }} />
          </div>
          <p className="text-sm font-bold uppercase tracking-wider" style={{ color: 'var(--accent-red)' }}>Error</p>
          <p className="text-xs max-w-md text-center" style={{ color: 'var(--text-dim)' }}>{error}</p>
        </div>
      );
    }
    if (!isRepo) {
      return (
        <div className="flex flex-col items-center justify-center h-full gap-3">
          <div className="w-14 h-14 rounded-2xl flex items-center justify-center" style={{ background: 'var(--bg-card)', border: '1px dashed var(--border-dim)' }}>
            <FolderOpen className="w-7 h-7" style={{ color: 'var(--text-dim)' }} />
          </div>
          <p className="text-[10px] uppercase tracking-[0.2em]" style={{ color: 'var(--text-dim)' }}>
            {repoPath ? "该路径不是有效的 Git 仓库" : "请输入 Git 仓库路径开始探索"}
          </p>
          {repoPath && (
            <p className="text-[10px] uppercase tracking-wider" style={{ color: 'var(--text-dim)' }}>请检查路径是否正确，或确认该目录已初始化 git</p>
          )}
        </div>
      );
    }

    switch (page) {
      case "dashboard": return <Dashboard repoInfo={repoInfo} branches={branches} checkoutBranch={checkoutBranch} onSwitch={refresh} getLanguages={getLanguages} />;
      case "history": return <History commits={commits} getCommitFiles={getCommitFiles} />;
      case "changes": return <Changes files={status} getFileDiff={getFileDiff} />;
      case "diff": return <DiffViewer commits={commits} getDiff={getDiff} />;
      default: return null;
    }
  };

  return (
    <div className="h-screen w-screen flex overflow-hidden" style={{ background: 'var(--bg-void)', color: 'var(--text-primary)' }}>
      <div className="scanline" />
      <Sidebar current={page} onChange={setPage} />
      <div className="flex-1 flex flex-col min-w-0">
        <RepoPathInput value={repoPath} onChange={setRepoPath} scanRepos={scanRepos} />
        <main className="flex-1 overflow-hidden">{renderPage()}</main>
      </div>
    </div>
  );
}

export default App;
