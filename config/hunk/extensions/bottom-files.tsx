import { useEffect, useRef } from "react";
import type { ScrollBoxRenderable } from "@opentui/core";
import type { ExtensionPaneProps, HunkExtensionAPI } from "hunkdiff/extension";

function marker(changeType: string) {
  if (changeType === "new") return "A";
  if (changeType === "deleted") return "D";
  return "M";
}

function BottomFiles({ files, selectedFileId, theme, actions }: ExtensionPaneProps) {
  const scrollRef = useRef<ScrollBoxRenderable | null>(null);

  useEffect(() => {
    if (selectedFileId !== null) scrollRef.current?.scrollChildIntoView(`bf-${selectedFileId}`);
  }, [selectedFileId]);

  return (
    <scrollbox ref={scrollRef} width="100%" height="100%" scrollY={true} focused={false}>
      {files.map((file) => {
        const selected = file.id === selectedFileId;
        const bg = selected ? theme.panelAlt : theme.panel;
        return (
          <box
            key={file.id}
            id={`bf-${file.id}`}
            style={{ width: "100%", height: 1, flexDirection: "row", backgroundColor: bg }}
            onMouseUp={() => actions.selectFile(file.id)}
          >
            <text fg={selected ? theme.accent : theme.muted} bg={bg} content={selected ? "▌" : " "} />
            <text fg={theme.muted} bg={bg} content={`${marker(file.changeType)} `} />
            <text fg={theme.text} bg={bg} content={file.path} style={{ flexGrow: 1 }} />
            <text fg={theme.badgeAdded} bg={bg} content={` +${file.stats.additions}`} />
            <text fg={theme.badgeRemoved} bg={bg} content={` -${file.stats.deletions} `} />
          </box>
        );
      })}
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
