import { useEffect, useRef } from "react";
import { TextAttributes, type ScrollBoxRenderable } from "@opentui/core";
import type { ExtensionPaneProps, HunkExtensionAPI } from "hunkdiff/extension";

function commonDir(a?: string, b?: string) {
  if (!a || !b) return "";
  const pa = a.split("/");
  const pb = b.split("/");
  let i = 0;
  while (i < pa.length - 1 && i < pb.length - 1 && pa[i] === pb[i]) i++;
  return pa.slice(0, i).map((s) => `${s}/`).join("");
}

function layout<T extends { path: string }>(files: readonly T[]) {
  const groups = files.map((file, i) => {
    const prev = commonDir(files[i - 1]?.path, file.path);
    const next = commonDir(file.path, files[i + 1]?.path);
    return prev.length >= next.length ? prev : next;
  });
  return files.map((file, i) => {
    const dir = groups[i];
    const grouped = dir !== "" && (groups[i - 1] === dir || groups[i + 1] === dir);
    return { file, dir, grouped, header: grouped && groups[i - 1] !== dir };
  });
}

function status(file: ExtensionPaneProps["files"][number], theme: ExtensionPaneProps["theme"]) {
  if (file.isUntracked) return ["?", theme.fileUntracked];
  if (file.changeType === "new") return ["A", theme.fileNew];
  if (file.changeType === "deleted") return ["D", theme.fileDeleted];
  if (file.changeType.startsWith("rename")) return ["R", theme.fileRenamed];
  return ["M", theme.fileModified];
}

const fit = (text: string, max: number) =>
  text.length <= max ? text : `…${text.slice(text.length - Math.max(1, max - 1))}`;

function BottomFiles({ files, selectedFileId, theme, actions, width }: ExtensionPaneProps) {
  const scrollRef = useRef<ScrollBoxRenderable | null>(null);

  useEffect(() => {
    if (selectedFileId !== null) scrollRef.current?.scrollChildIntoView(`bf-${selectedFileId}`);
  }, [selectedFileId]);

  const rows = layout(files).flatMap(({ file, dir, grouped, header }) => {
    const selected = file.id === selectedFileId;
    const bg = selected ? theme.panelAlt : theme.panel;
    const [letter, color] = status(file, theme);
    const lead = `${grouped ? "   " : ""}${letter} `;
    const stats = ` +${file.stats.additions} -${file.stats.deletions} `;
    const name = fit(grouped ? file.path.slice(dir.length) : file.path, width - 1 - lead.length - stats.length);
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
        <text fg={color} bg={bg} content={lead} />
        <text fg={theme.text} bg={bg} content={name.slice(0, name.lastIndexOf("/") + 1)} />
        <text fg={theme.text} bg={bg} attributes={TextAttributes.BOLD} content={name.slice(name.lastIndexOf("/") + 1)} style={{ flexGrow: 1 }} />
        <text fg={theme.badgeAdded} bg={bg} content={` +${file.stats.additions}`} style={{ flexShrink: 0 }} />
        <text fg={theme.badgeRemoved} bg={bg} content={` -${file.stats.deletions} `} style={{ flexShrink: 0 }} />
      </box>,
    ];
  });

  const adds = files.reduce((n, f) => n + f.stats.additions, 0);
  const dels = files.reduce((n, f) => n + f.stats.deletions, 0);

  return (
    <box style={{ width: "100%", height: "100%", flexDirection: "column", backgroundColor: theme.panel }}>
      <box style={{ width: "100%", height: 1, flexDirection: "row", backgroundColor: theme.panel }}>
        <text fg={theme.text} bg={theme.panel} attributes={TextAttributes.BOLD} content={` Files (${files.length})`} />
        <text fg={theme.badgeAdded} bg={theme.panel} content={`  +${adds}`} />
        <text fg={theme.badgeRemoved} bg={theme.panel} content={` -${dels}`} />
      </box>
      <scrollbox ref={scrollRef} width="100%" style={{ flexGrow: 1 }} scrollY={true} focused={false}>
        {rows}
      </scrollbox>
    </box>
  );
}

export default function (hunk: HunkExtensionAPI) {
  hunk.transformChangeset((changeset) => ({
    ...changeset,
    files: [...changeset.files].sort((a, b) => (a.path < b.path ? -1 : a.path > b.path ? 1 : 0)),
  }));
  hunk.registerPane({
    id: "bottom-files",
    title: "Files",
    placement: "bottom",
    height: { preferred: 8, min: 3, max: 16 },
    preferredSize: ({ files }) => 1 + files.length + layout(files).filter((row) => row.header).length,
    replaces: "hunk:files",
    component: BottomFiles,
  });
}
