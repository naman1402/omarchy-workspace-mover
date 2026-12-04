# Workspace Mover

An icon-first overview for moving windows across Omarchy's per-monitor
workspaces and its shared scratchpad.

Click the Workspace Mover icon next to the workspace indicator. Drag a
window icon to a numbered workspace card or the Scratchpad strip. Hover
over an icon to see its window title. For keyboard use, use Tab to reach a
window icon, press Enter or Space to select it, then activate a workspace
card. Escape closes the overview. The scratchpad is the same one used by
Super+S and Super+Alt+S.

## Install from the checkout

Requires Omarchy 4.5 with Quickshell and Lua-configured Hyprland. Run from
this repository on the desktop where you want the widget.

```sh
plugin="$HOME/.config/omarchy/plugins/io.github.naman1402.workspace-mover"
omarchy plugin validate "$PWD" &&
  install -d "$plugin" &&
  install -m 644 manifest.json BarWidget.qml WorkspaceOverlay.qml Workspaces.js "$plugin/" &&
  omarchy-shell shell rescanPlugins &&
  omarchy plugin enable io.github.naman1402.workspace-mover --section left --after omarchy.workspaces
```

Remove it with `omarchy plugin remove io.github.naman1402.workspace-mover`.
The plugin keeps no copy of your window list on disk.
