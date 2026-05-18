export interface FileStatus {
  path: string;
  status: string;
  staged: boolean;
}

export interface Commit {
  hash: string;
  short_hash: string;
  author: string;
  email: string;
  date: string;
  message: string;
  parents: string[];
}

export interface Branch {
  name: string;
  is_current: boolean;
}

export interface CommitFile {
  path: string;
  status: string;
}

export interface RepoInfo {
  branch: string;
  is_clean: boolean;
  staged_count: number;
  unstaged_count: number;
  untracked_count: number;
}

export interface ScannedRepo {
  path: string;
  name: string;
}

export interface Language {
  name: string;
  bytes: number;
  percentage: number;
  color: string;
}

export type Page = "dashboard" | "history" | "changes" | "diff";
