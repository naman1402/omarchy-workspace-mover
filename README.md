# Workspace Mover

An icon-first overview for moving windows across Omarchy's per-monitor
workspaces and its shared scratchpad.

Click the Workspace Mover icon next to the workspace indicator. Click a
numbered workspace card to switch to it while the overview and pointer stay
on the display where you opened it.
Each display shows slots 1–5 by default. Choose **Show all** for slots 6–0
and **Show fewer** to return to the compact view.

Drag a window icon to a numbered workspace card or the Scratchpad strip. Hover
over an icon to see its window title. For keyboard use, use Tab to reach a
window icon, press Enter or Space to select it, then activate a workspace
card. **Ctrl+Z** undoes the last window move in the current shell session,
including moves into and out of Scratchpad. **Esc** closes the overview.
The scratchpad is the same one used by Super+S and Super+Alt+S.

## Install from the checkout

Requires Omarchy 4.5 with Quickshell and Lua-configured Hyprland. Run from
this repository on the desktop where you want the widget.

```bash
id=io.github.naman1402.workspace-mover
plugin="$HOME/.config/omarchy/plugins/$id"
omarchy plugin validate "$PWD" &&
  install -d "$plugin" &&
  install -m 644 manifest.json BarWidget.qml WorkspaceOverlay.qml Workspaces.js "$plugin/" &&
  omarchy-shell shell rescanPlugins

# Enable after Workspace Mover appears in the plugin list.
omarchy plugin list
omarchy plugin enable "$id" --section left --after omarchy.workspaces
```

### Keyboard shortcut

Add this to `~/.config/hypr/bindings.lua` for **Super+Alt+W**. Choose another
key if this one is already taken.

```lua
o.bind("SUPER + ALT + W", "Toggle Workspace Mover", "omarchy-shell shell toggle io.github.naman1402.workspace-mover")
```

Run `hyprctl reload` and `hyprctl configerrors`.

## Remove

Remove it with `omarchy plugin remove io.github.naman1402.workspace-mover`.
The plugin keeps no copy of your window list on disk.
Remove the matching line from `bindings.lua` if you added the shortcut.

Omarchy can suppress bar clicks on a workspace with a fullscreen window.
Open the overview from a workspace where the bar accepts input. Run
`node --test tests/workspaces.test.cjs` for the model and move validation tests.
