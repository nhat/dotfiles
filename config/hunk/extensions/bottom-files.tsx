import { useEffect, useRef } from "react";
import type { ScrollBoxRenderable } from "@opentui/core";
import type { ExtensionPaneProps, HunkExtensionAPI } from "hunkdiff/extension";

const dirOf = (path: string) => path.slice(0, path.lastIndexOf("/") + 1);

function status(file: ExtensionPaneProps["files"][number], theme: ExtensionPaneProps["theme"]) {
  if (file.isUntracked) return ["?", theme.fileUntracked];
  if (file.changeType === "new") return ["A", theme.fileNew];
  if (file.changeType === "deleted") return ["D", theme.fileDeleted];
  if (file.changeType.startsWith("rename")) return ["R", theme.fileRenamed];
  return ["M", theme.fileModified];
}

function BottomFiles({ files, selectedFileId, theme, actions }: ExtensionPaneProps) {
  const scrollRef = useRef<ScrollBoxRenderable | null>(null);

  useEffect(() => {
    if (selectedFileId !== null) scrollRef.current?.scrollChildIntoView(`bf-${selectedFileId}`);
  }, [selectedFileId]);

  const dirCount = new Map<string, number>();
  for (const file of files) dirCount.set(dirOf(file.path), (dirCount.get(dirOf(file.path)) ?? 0) + 1);

  let lastDir: string | null = null;
  const rows = files.flatMap((file) => {
    const dir = dirOf(file.path);
    const grouped = (dirCount.get(dir) ?? 0) > 1;
    const header = grouped && dir !== lastDir;
    lastDir = grouped ? dir : null;
    const selected = file.id === selectedFileId;
    const bg = selected ? theme.panelAlt : theme.panel;
    const [letter, color] = status(file, theme);
    return [
      header && (
        <box key={`dir-${file.id}`} style={{ width: "100%", height: 1, backgroundColor: theme.panel }}>
          <text fg={theme.muted} bg={theme.panel} content={`  ${dir}`} />
        </box>
      ),
      <box
        key={file.id}
        id={`bf-${file.id}`}
        style={{ width: "100%", height: 1, flexDirection: "row", backgroundColor: bg }}
        onMouseUp={() => actions.selectFile(file.id)}
      >
        <text fg={selected ? theme.accent : theme.muted} bg={bg} content={selected ? "▌" : " "} />
        <text fg={color} bg={bg} content={`${grouped ? "   " : ""}${letter} `} />
        <text fg={theme.text} bg={bg} content={grouped ? file.path.slice(dir.length) : file.path} style={{ flexGrow: 1 }} />
        <text fg={theme.badgeAdded} bg={bg} content={` +${file.stats.additions}`} />
        <text fg={theme.badgeRemoved} bg={bg} content={` -${file.stats.deletions} `} />
      </box>,
    ];
  });

  return (
    <scrollbox ref={scrollRef} width="100%" height="100%" scrollY={true} focused={false}>
      {rows}
    </scrollbox>
  );
}

export default function (hunk: HunkExtensionAPI) {
  hunk.registerPane({
    id: "bottom-files",
    title: "Files",
    placement: "bottom",
    height: { preferred: 8, min: 3, max: 15, fraction: 0.25 },
    replaces: "hunk:files",
    component: BottomFiles,
  });
}
