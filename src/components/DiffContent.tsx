interface Props {
  text: string;
}

export default function DiffContent({ text }: Props) {
  const lines = text.split("\n");
  let lineNumberAdd = 0;
  let lineNumberDel = 0;
  let inHunk = false;

  return (
    <div
      className="font-mono-tech text-[11px] leading-[18px] rounded overflow-hidden"
      style={{ background: "var(--bg-void)" }}
    >
      {lines.map((line, i) => {
        // Hunk header
        const hunkMatch = line.match(
          /^@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@(.*)/
        );
        if (hunkMatch) {
          inHunk = true;
          lineNumberDel = parseInt(hunkMatch[1], 10);
          lineNumberAdd = parseInt(hunkMatch[2], 10);
          return (
            <div
              key={i}
              className="flex items-center px-3 py-0.5 font-bold sticky left-0"
              style={{
                background: "rgba(0, 212, 255, 0.08)",
                color: "var(--accent-cyan)",
                borderTop: "1px solid rgba(0, 212, 255, 0.12)",
                borderBottom: "1px solid rgba(0, 212, 255, 0.12)",
              }}
            >
              <span className="w-3 shrink-0 text-center mr-1 opacity-50">
                @
              </span>
              <span>{hunkMatch[0]}</span>
            </div>
          );
        }

        // File headers
        if (line.startsWith("diff --git")) {
          inHunk = false;
          return (
            <div
              key={i}
              className="px-3 py-1 font-bold text-[10px] sticky left-0"
              style={{
                background: "var(--bg-elevated)",
                color: "var(--text-dim)",
                borderBottom: "1px solid var(--border-dim)",
              }}
            >
              {line}
            </div>
          );
        }
        if (
          line.startsWith("index ") ||
          line.startsWith("--- ") ||
          line.startsWith("+++ ")
        ) {
          return (
            <div
              key={i}
              className="px-3 py-0.5 text-[10px] sticky left-0"
              style={{
                background: "var(--bg-elevated)",
                color: "var(--text-dim)",
              }}
            >
              {line}
            </div>
          );
        }

        if (!inHunk) {
          return (
            <div
              key={i}
              className="px-3 py-0.5 sticky left-0"
              style={{ color: "var(--text-dim)" }}
            >
              {line || " "}
            </div>
          );
        }

        let bg = "";
        let textColor = "var(--text-secondary)";
        let oldNum = "";
        let newNum = "";
        let sign = "";

        if (line.startsWith("+")) {
          bg = "rgba(0, 255, 136, 0.06)";
          textColor = "var(--accent-green)";
          newNum = String(lineNumberAdd);
          lineNumberAdd++;
          sign = "+";
        } else if (line.startsWith("-")) {
          bg = "rgba(255, 59, 92, 0.06)";
          textColor = "var(--accent-red)";
          oldNum = String(lineNumberDel);
          lineNumberDel++;
          sign = "-";
        } else {
          oldNum = String(lineNumberDel);
          newNum = String(lineNumberAdd);
          lineNumberDel++;
          lineNumberAdd++;
        }

        return (
          <div
            key={i}
            className="flex transition-colors"
            style={{ background: bg }}
          >
            {/* Old line number */}
            <div
              className="w-7 shrink-0 text-right pr-1.5 select-none font-mono-tech text-[10px] flex items-center justify-end"
              style={{ color: "var(--text-dim)", borderRight: "1px solid var(--border-dim)" }}
            >
              {oldNum}
            </div>
            {/* New line number */}
            <div
              className="w-7 shrink-0 text-right pr-1.5 select-none font-mono-tech text-[10px] flex items-center justify-end"
              style={{ color: "var(--text-dim)", borderRight: "1px solid var(--border-dim)" }}
            >
              {newNum}
            </div>
            {/* Sign indicator */}
            <div
              className="w-4 shrink-0 text-center select-none flex items-center justify-center"
              style={{ color: sign === "+" ? "var(--accent-green)" : sign === "-" ? "var(--accent-red)" : "var(--text-dim)",
                opacity: sign ? 0.7 : 0.3,
              }}
            >
              {sign}
            </div>
            {/* Content */}
            <div
              className="flex-1 pl-1 pr-3 whitespace-pre"
              style={{ color: textColor }}
            >
              {line.slice(1) || " "}
            </div>
          </div>
        );
      })}
    </div>
  );
}
