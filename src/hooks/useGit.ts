import { useState, useEffect, useCallback } from "react";
import { invoke } from "@tauri-apps/api/core";
import { RepoInfo, FileStatus, Commit, Branch, CommitFile, ScannedRepo, Language } from "../types";

export function useGit(repoPath: string) {
  const [repoInfo, setRepoInfo] = useState<RepoInfo | null>(null);
  const [status, setStatus] = useState<FileStatus[]>([]);
  const [commits, setCommits] = useState<Commit[]>([]);
  const [branches, setBranches] = useState<Branch[]>([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [isRepo, setIsRepo] = useState(false);

  const checkRepo = useCallback(async () => {
    if (!repoPath) {
      setIsRepo(false);
      return;
    }
    try {
      const result = await invoke<boolean>("is_git_repo", { path: repoPath });
      setIsRepo(result);
      setError(null);
    } catch (e) {
      setIsRepo(false);
      setError(String(e));
    }
  }, [repoPath]);

  const refresh = useCallback(async () => {
    if (!repoPath || !isRepo) return;
    setLoading(true);
    setError(null);
    try {
      const [info, st, log, br] = await Promise.all([
        invoke<RepoInfo>("get_repo_info", { path: repoPath }),
        invoke<FileStatus[]>("get_status", { path: repoPath }),
        invoke<Commit[]>("get_log", { path: repoPath, limit: 50 }),
        invoke<Branch[]>("get_branches", { path: repoPath }),
      ]);
      setRepoInfo(info);
      setStatus(st);
      setCommits(log);
      setBranches(br);
    } catch (e) {
      setError(String(e));
    } finally {
      setLoading(false);
    }
  }, [repoPath, isRepo]);

  const getDiff = useCallback(
    async (target: string, staged: boolean) => {
      if (!repoPath || !isRepo) return "";
      return invoke<string>("get_diff", { path: repoPath, target, staged });
    },
    [repoPath, isRepo]
  );

  const getFileDiff = useCallback(
    async (filePath: string, staged: boolean) => {
      if (!repoPath || !isRepo) return "";
      return invoke<string>("get_file_diff", { path: repoPath, filePath, staged });
    },
    [repoPath, isRepo]
  );

  const getCommitFiles = useCallback(
    async (hash: string) => {
      if (!repoPath || !isRepo) return [];
      return invoke<CommitFile[]>("get_commit_files", { path: repoPath, hash });
    },
    [repoPath, isRepo]
  );

  const scanRepos = useCallback(
    async (root: string, maxDepth: number) => {
      return invoke<ScannedRepo[]>("scan_repos", { root, maxDepth });
    },
    []
  );

  const checkoutBranch = useCallback(
    async (branch: string) => {
      if (!repoPath || !isRepo) return "";
      return invoke<string>("checkout_branch", { path: repoPath, branch });
    },
    [repoPath, isRepo]
  );

  const getLanguages = useCallback(
    async () => {
      if (!repoPath || !isRepo) return [];
      return invoke<Language[]>("get_languages", { path: repoPath });
    },
    [repoPath, isRepo]
  );

  useEffect(() => {
    checkRepo();
  }, [checkRepo]);

  useEffect(() => {
    if (isRepo) {
      refresh();
    }
  }, [isRepo, refresh]);

  return {
    repoInfo,
    status,
    commits,
    branches,
    loading,
    error,
    isRepo,
    refresh,
    getDiff,
    getFileDiff,
    getCommitFiles,
    scanRepos,
    checkoutBranch,
    getLanguages,
  };
}
