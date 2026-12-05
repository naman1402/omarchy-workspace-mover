# Omarchy Workspace Mover

Build a compact, icon-first workspace overview for Omarchy. The repository is
`naman1402/omarchy-workspace-mover` and stays private until the owner requests
publication. The plugin ID is `io.github.naman1402.workspace-mover`.

## First version

- A new bar icon opens an overlay on the focused display. Group numbered
  workspace cards by connected screen and highlight each screen's current slot.
- Activating a workspace card switches to it while the overview stays open.
  When a window is selected, activating a card moves that window instead.
- The compact view shows five slots per monitor. Show all reveals the remaining
  slots. If an active slot is hidden, its number appears next to the display.
- Super+Alt+W is the keyboard shortcut on the development machine. Ctrl+Z
  undoes the last successful window move in the current shell session.
- Default to app icons. Turn off Icons only for a wider popup with compositor
  snapshots. Fit its height to the workspace rows and scroll if they exceed the
  display. Use four reusable capture views for visible tiles within a shared
  source-pixel budget. Clear their sources in icon mode or when the popup
  closes. Window titles appear on hover and focus.
- Persist Icons only and Show all through QtCore.Settings in a plugin-specific
  file under the Omarchy state directory.
- Drag one window at a time to any workspace card, including an empty slot, or
  select the window and choose a destination with the keyboard.
- Pause new drags while a workspace command is running. Scroll to reveal
  keyboard focus and scroll at the list edges during a drag.
- Show the shared Omarchy scratchpad as a drop target. Windows parked with the
  usual Omarchy keybindings are visible and can be moved back to a normal slot.
- Keep the overview open after moves and let Escape dismiss it. Let Hyprland
  place the window in its destination layout.

## Development

- Check the installed Omarchy shell APIs and use native components and theme
  tokens. Keep the plugin in the running shell, and keep the installed copy
  under the user plugin directory.
- Use the actual workspace IDs and validate window and monitor identities at
  drop time. Test with disposable windows. Keep title text plain and treat
  compositor-supplied strings as data.
- Commit at meaningful milestones. Update this file with verified behavior.
- CI checks the manifest schema version, verifies that entry points exist, and
  runs `node --test tests/workspaces.test.cjs`. Test QML and compositor behavior
  in Omarchy. Capture README media using disposable windows.

## Prototype checks

- `node --test tests/workspaces.test.cjs` covers per-monitor slot mapping,
  workspaces on another output, and move-input validation.
- Tested in the running Omarchy 4.5.0 shell with two displays and a disposable
  terminal. Verified the bar click, a drag into an empty workspace on the other
  display, drop cancellation, moving into and out of Scratchpad, selecting a
  window then clicking a destination, and Escape. The visible workspaces stayed
  selected during the moves.
- Verified that workspace cards switch slots on either display and update both
  highlights while the overlay stays open. Clicking laptop slots 3 and 1 from
  the external display kept the cursor at each click location.
- Verified Show all and Show fewer, the indicator for a hidden active slot,
  and Ctrl+Z after reopening the overview and moving into or out of Scratchpad.
- In a two-display demo on Omarchy 4.5, verified the icon and preview views and
  two consecutive Scratchpad drops into workspace 3 in each view. Confirmed
  both windows' final workspace IDs through Hyprland.
