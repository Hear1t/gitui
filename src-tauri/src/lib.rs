use serde::Serialize;
use std::process::Command;
use std::fs;
use std::path::Path;

#[derive(Serialize, Debug)]
struct FileStatus {
    path: String,
    status: String,
    staged: bool,
}

#[derive(Serialize, Debug)]
struct Commit {
    hash: String,
    short_hash: String,
    author: String,
    email: String,
    date: String,
    message: String,
    parents: Vec<String>,
}

#[derive(Serialize, Debug)]
struct Branch {
    name: String,
    is_current: bool,
}

#[derive(Serialize, Debug)]
struct CommitFile {
    path: String,
    status: String,
}

#[derive(Serialize, Debug)]
struct ScannedRepo {
    path: String,
    name: String,
}

#[derive(Serialize, Debug)]
struct RepoInfo {
    branch: String,
    is_clean: bool,
    staged_count: usize,
    unstaged_count: usize,
    untracked_count: usize,
}

#[derive(Serialize, Debug)]
struct Language {
    name: String,
    bytes: u64,
    percentage: f64,
    color: String,
}

fn run_git(args: &[&str], cwd: &str) -> Result<String, String> {
    let output = Command::new("git")
        .args(args)
        .current_dir(cwd)
        .output()
        .map_err(|e| format!("Failed to execute git: {}", e))?;

    if !output.status.success() {
        let err = String::from_utf8_lossy(&output.stderr);
        return Err(format!("Git error: {}", err));
    }

    Ok(String::from_utf8_lossy(&output.stdout).to_string())
}

#[tauri::command]
fn get_repo_info(path: &str) -> Result<RepoInfo, String> {
    let branch = run_git(&["rev-parse", "--abbrev-ref", "HEAD"], path)?
        .trim()
        .to_string();

    let status_out = run_git(&["status", "--porcelain"], path)?;
    let mut staged = 0;
    let mut unstaged = 0;
    let mut untracked = 0;

    for line in status_out.lines() {
        if line.len() < 2 {
            continue;
        }
        let x = line.chars().next().unwrap();
        let y = line.chars().nth(1).unwrap();
        if x != ' ' && x != '?' {
            staged += 1;
        }
        if y != ' ' && y != '?' {
            unstaged += 1;
        }
        if x == '?' && y == '?' {
            untracked += 1;
        }
    }

    Ok(RepoInfo {
        branch,
        is_clean: status_out.trim().is_empty(),
        staged_count: staged,
        unstaged_count: unstaged,
        untracked_count: untracked,
    })
}

#[tauri::command]
fn get_status(path: &str) -> Result<Vec<FileStatus>, String> {
    let out = run_git(&["status", "--porcelain"], path)?;
    let mut files = Vec::new();

    for line in out.lines() {
        if line.len() < 3 {
            continue;
        }
        let x = line.chars().next().unwrap();
        let y = line.chars().nth(1).unwrap();
        let file_path = line[3..].to_string();

        let status_desc = match (x, y) {
            ('?', '?') => "Untracked",
            ('A', ' ') => "Added",
            ('A', 'M') => "Added (modified)",
            ('M', ' ') => "Modified (staged)",
            ('M', 'M') => "Modified (staged+unstaged)",
            ('R', _) => "Renamed",
            ('D', ' ') => "Deleted (staged)",
            (' ', 'M') => "Modified",
            (' ', 'D') => "Deleted",
            _ => "Changed",
        };

        files.push(FileStatus {
            path: file_path,
            status: status_desc.to_string(),
            staged: x != ' ' && x != '?',
        });
    }

    Ok(files)
}

#[tauri::command]
fn get_log(path: &str, limit: usize) -> Result<Vec<Commit>, String> {
    let format = "%H|%h|%an|%ae|%ai|%s|%P";
    let out = run_git(
        &["log", &format!("--format={}", format), &format!("-n{}", limit)],
        path,
    )?;

    let mut commits = Vec::new();
    for line in out.lines() {
        let parts: Vec<&str> = line.split('|').collect();
        if parts.len() < 6 {
            continue;
        }
        let parents: Vec<String> = if parts[6].is_empty() {
            vec![]
        } else {
            parts[6].split(' ').map(|s| s.to_string()).collect()
        };

        commits.push(Commit {
            hash: parts[0].to_string(),
            short_hash: parts[1].to_string(),
            author: parts[2].to_string(),
            email: parts[3].to_string(),
            date: parts[4].to_string(),
            message: parts[5].to_string(),
            parents,
        });
    }

    Ok(commits)
}

#[tauri::command]
fn get_branches(path: &str) -> Result<Vec<Branch>, String> {
    let out = run_git(&["branch", "-a"], path)?;
    let mut branches = Vec::new();

    for line in out.lines() {
        if line.len() < 2 {
            continue;
        }
        let is_current = line.starts_with('*');
        let name = if is_current {
            line[2..].trim().to_string()
        } else {
            line[2..].trim().to_string()
        };
        branches.push(Branch { name, is_current });
    }

    Ok(branches)
}

#[tauri::command]
fn get_diff(path: &str, target: &str, staged: bool) -> Result<String, String> {
    let mut args = vec!["diff"];
    if staged {
        args.push("--cached");
    }
    if !target.is_empty() && target != "HEAD" {
        args.push(target);
    }
    run_git(&args, path)
}

#[tauri::command]
fn get_file_diff(path: &str, file_path: &str, staged: bool) -> Result<String, String> {
    let mut args = vec!["diff"];
    if staged {
        args.push("--cached");
    }
    args.push("--");
    args.push(file_path);
    run_git(&args, path)
}

#[tauri::command]
fn get_commit_files(path: &str, hash: &str) -> Result<Vec<CommitFile>, String> {
    let out = run_git(&["show", "--name-status", "--format=", hash], path)?;
    let mut files = Vec::new();

    for line in out.lines() {
        if line.is_empty() {
            continue;
        }
        let parts: Vec<&str> = line.splitn(2, '\t').collect();
        if parts.len() < 2 {
            continue;
        }
        let status = parts[0].to_string();
        let file_path = parts[1].to_string();

        let status_desc = match status.as_str() {
            "A" => "Added",
            "M" => "Modified",
            "D" => "Deleted",
            "R" => "Renamed",
            _ => "Changed",
        };

        files.push(CommitFile {
            path: file_path,
            status: status_desc.to_string(),
        });
    }

    Ok(files)
}

#[tauri::command]
fn scan_repos(root: &str, max_depth: usize) -> Result<Vec<ScannedRepo>, String> {
    let mut repos = Vec::new();
    let skip_dirs: &[&str] = &[
        "node_modules", "target", ".cargo", ".rustup", ".npm", "dist", "build",
        ".git", ".cache", ".local", "Library", "Applications", "Downloads",
        "Pictures", "Movies", "Music", "Public", ".Trash", ".vscode", ".idea",
        ".agentflow", ".agents", ".claude", ".codex", ".kimi", ".config",
    ];

    fn scan_dir(
        path: &Path,
        depth: usize,
        max_depth: usize,
        skip_dirs: &[&str],
        repos: &mut Vec<ScannedRepo>,
    ) -> Result<(), String> {
        if depth > max_depth {
            return Ok(());
        }

        let entries = match fs::read_dir(path) {
            Ok(e) => e,
            Err(_) => return Ok(()),
        };

        for entry in entries {
            let entry = match entry {
                Ok(e) => e,
                Err(_) => continue,
            };
            let name = entry.file_name();
            let name_str = name.to_string_lossy();

            if name_str.starts_with('.') && !name_str.starts_with("..") {
                continue;
            }
            if skip_dirs.contains(&name_str.as_ref()) {
                continue;
            }

            let file_type = match entry.file_type() {
                Ok(t) => t,
                Err(_) => continue,
            };

            if !file_type.is_dir() {
                continue;
            }

            let entry_path = entry.path();

            // Check if this dir is a git repo
            let git_dir = entry_path.join(".git");
            if git_dir.is_dir() {
                let full_path = entry_path.to_string_lossy().to_string();
                let repo_name = entry_path.file_name()
                    .map(|n| n.to_string_lossy().to_string())
                    .unwrap_or_else(|| "unknown".to_string());
                repos.push(ScannedRepo {
                    path: full_path,
                    name: repo_name,
                });
            }

            // Recurse deeper
            scan_dir(&entry_path, depth + 1, max_depth, skip_dirs, repos)?;
        }

        Ok(())
    }

    let root_path = Path::new(root);
    scan_dir(root_path, 0, max_depth, skip_dirs, &mut repos)
        .map_err(|e| format!("Scan error: {}", e))?;

    // Sort by name for consistent display
    repos.sort_by(|a, b| a.name.to_lowercase().cmp(&b.name.to_lowercase()));

    Ok(repos)
}

fn get_language_from_ext(ext: &str) -> (&'static str, &'static str) {
    match ext.to_lowercase().as_str() {
        "rs" => ("Rust", "#f43f5e"),
        "js" | "jsx" | "mjs" | "cjs" => ("JavaScript", "#fb923c"),
        "ts" | "tsx" => ("TypeScript", "#facc15"),
        "py" | "pyw" | "pyi" => ("Python", "#4ade80"),
        "go" => ("Go", "#22d3ee"),
        "java" => ("Java", "#3b82f6"),
        "c" => ("C", "#a855f7"),
        "cpp" | "cc" | "cxx" | "hpp" | "hxx" => ("C++", "#ec4899"),
        "h" => ("C Header", "#f472b6"),
        "swift" => ("Swift", "#fb7185"),
        "kt" | "kts" => ("Kotlin", "#c084fc"),
        "rb" => ("Ruby", "#f87171"),
        "php" => ("PHP", "#818cf8"),
        "html" | "htm" => ("HTML", "#fb923c"),
        "css" | "scss" | "sass" | "less" | "styl" => ("CSS", "#38bdf8"),
        "json" => ("JSON", "#a3e635"),
        "md" | "markdown" | "mdx" => ("Markdown", "#f472b6"),
        "yaml" | "yml" => ("YAML", "#fde047"),
        "sh" | "bash" | "zsh" | "fish" | "ksh" => ("Shell", "#5eead4"),
        "vue" => ("Vue", "#34d399"),
        "sql" => ("SQL", "#60a5fa"),
        "dockerfile" => ("Dockerfile", "#818cf8"),
        "toml" => ("TOML", "#f87171"),
        "xml" => ("XML", "#fbbf24"),
        "csv" | "tsv" => ("CSV", "#c084fc"),
        "lock" => ("Lockfile", "#64748b"),
        _ => ("Other", "#475569"),
    }
}

#[tauri::command]
fn get_languages(path: &str) -> Result<Vec<Language>, String> {
    let mut language_bytes: std::collections::HashMap<String, (u64, String)> = std::collections::HashMap::new();
    let skip_dirs = &["node_modules", "target", ".git", ".cargo", ".rustup", "dist", "build", ".cache", ".next", ".nuxt", ".output", "coverage", "vendor"];
    let skip_exts = &["bin", "exe", "dll", "so", "dylib", "o", "a", "lib", "pdb", "dSYM", "zip", "tar", "gz", "rar", "7z", "jpg", "jpeg", "png", "gif", "svg", "ico", "webp", "mp3", "mp4", "avi", "mov", "wmv", "pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "ttf", "otf", "woff", "woff2", "eot"];

    fn collect_files(dir: &Path, skip_dirs: &[&str], skip_exts: &[&str], result: &mut Vec<(String, u64)>) {
        let entries = match fs::read_dir(dir) {
            Ok(e) => e,
            Err(_) => return,
        };
        for entry in entries {
            let entry = match entry {
                Ok(e) => e,
                Err(_) => continue,
            };
            let name = entry.file_name();
            let name_str = name.to_string_lossy();
            if name_str.starts_with('.') && !name_str.starts_with("..") {
                continue;
            }
            if skip_dirs.contains(&name_str.as_ref()) {
                continue;
            }
            let file_type = match entry.file_type() {
                Ok(t) => t,
                Err(_) => continue,
            };
            let entry_path = entry.path();
            if file_type.is_dir() {
                collect_files(&entry_path, skip_dirs, skip_exts, result);
            } else if file_type.is_file() {
                if let Some(ext) = entry_path.extension() {
                    let ext_str = ext.to_string_lossy();
                    if skip_exts.contains(&ext_str.as_ref()) {
                        continue;
                    }
                    if let Ok(meta) = fs::metadata(&entry_path) {
                        result.push((ext_str.to_string(), meta.len()));
                    }
                } else {
                    // Files without extension
                    let file_name = entry_path.file_name().map(|n| n.to_string_lossy().to_string()).unwrap_or_default();
                    if file_name == "Dockerfile" || file_name.starts_with("Dockerfile.") {
                        if let Ok(meta) = fs::metadata(&entry_path) {
                            result.push(("dockerfile".to_string(), meta.len()));
                        }
                    } else if file_name.starts_with("Makefile") || file_name == "makefile" {
                        if let Ok(meta) = fs::metadata(&entry_path) {
                            result.push(("makefile".to_string(), meta.len()));
                        }
                    } else if file_name == "LICENSE" || file_name == "README" || file_name.starts_with("README.") {
                        // Skip docs
                    } else {
                        if let Ok(meta) = fs::metadata(&entry_path) {
                            result.push(("other".to_string(), meta.len()));
                        }
                    }
                }
            }
        }
    }

    let mut files: Vec<(String, u64)> = Vec::new();
    collect_files(Path::new(path), skip_dirs, skip_exts, &mut files);

    for (ext, bytes) in files {
        let (lang_name, color) = get_language_from_ext(&ext);
        let entry = language_bytes.entry(lang_name.to_string()).or_insert((0, color.to_string()));
        entry.0 += bytes;
    }

    let total: u64 = language_bytes.values().map(|v| v.0).sum();
    if total == 0 {
        return Ok(Vec::new());
    }

    let mut languages: Vec<Language> = language_bytes
        .into_iter()
        .map(|(name, (bytes, color))| Language {
            name: name.clone(),
            bytes,
            percentage: ((bytes as f64 / total as f64) * 10000.0).round() / 100.0,
            color,
        })
        .filter(|l| l.percentage >= 0.01)
        .collect();

    languages.sort_by(|a, b| b.bytes.cmp(&a.bytes));

    Ok(languages)
}

#[tauri::command]
fn checkout_branch(path: &str, branch: &str) -> Result<String, String> {
    run_git(&["checkout", branch], path)
}

#[tauri::command]
fn is_git_repo(path: &str) -> Result<bool, String> {
    match run_git(&["rev-parse", "--git-dir"], path) {
        Ok(_) => Ok(true),
        Err(_) => Ok(false),
    }
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .plugin(tauri_plugin_updater::Builder::new().build())
        .invoke_handler(tauri::generate_handler![
            get_repo_info,
            get_status,
            get_log,
            get_branches,
            get_diff,
            get_file_diff,
            get_commit_files,
            scan_repos,
            get_languages,
            checkout_branch,
            is_git_repo,
        ])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
