# Workspace Mover

Move windows between displays, workspaces, and the shared Omarchy Scratchpad
from one overview.

The demo shows the preview transition, a cross-display Scratchpad move, and Undo.

https://github.com/user-attachments/assets/24ac6f8b-5243-4f17-a7ba-5e5282147446

![Compact overview with two displays and two Scratchpad windows](assets/icons.png)

## Usage

- Open the overview from the bar icon next to the workspace indicator or with
  **Super+Alt+W** after setting up the shortcut below.
- Click a workspace card to switch to it. Each display highlights its active
  workspace. The overview and pointer stay on the display where you opened it.
- Drag a window to any numbered card, including an empty workspace, or into
  **Scratchpad**. Move multiple windows with one drag per window. The Scratchpad
  is shared across displays and matches Omarchy's **Super+S** and
  **Super+Alt+S** shortcuts.
- Hold a window near the top or bottom edge of the list to scroll while dragging.
- Each display defaults to slots 1–5. **Show all** adds slots 6–0. The display
  label shows the active slot number when that slot is hidden.
- **Icons only** is on by default. Turn it off for a wider popup with window
  snapshots. The popup fits its workspace rows and scrolls when it runs out of
  room. Up to four visible tiles share a capture budget, with priority for the
  tile under the pointer or keyboard focus. Other windows use app icons. Hover
  over any icon or snapshot to read its window title.
- The overview remembers both toggles when you reopen it or restart Omarchy Shell.

![Preview mode showing snapshots in workspaces and Scratchpad](assets/previews.png)

| Shortcut | Action |
| --- | --- |
| **Super+Alt+W** | Open or close the overview after adding the binding below. |
| **Tab**, **Shift+Tab** | Move focus between controls, workspaces, and windows. |
| **Enter**, **Space** | Select a focused window or activate a focused card. With a window selected, activating a card moves it there. |
| **Ctrl+Z** | Undo the last successful window move in this shell session. |
| **Esc** | Close the overview or cancel the current drag. |

## Install from the checkout

Requires Omarchy 4.5 or later with its bundled Quickshell and Lua-configured
Hyprland. Run from this repository on the desktop where you want the widget.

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

Run `hyprctl reload` and `hyprctl configerrors`. Use the shortcut to open the
overview if a fullscreen window intercepts clicks on the bar.

## Remove

Remove it with `omarchy plugin remove io.github.naman1402.workspace-mover`.
Remove the matching line from `bindings.lua` if you added the shortcut.

## Development

Run `node --test tests/workspaces.test.cjs` for the workspace model and its
move validation. The screenshots and videos use disposable demo windows.

Licensed under the [MIT License](LICENSE).
