# Omarchy Workspace Mover

Build a compact, icon-first workspace overview for Omarchy. The repository is
`naman1402/omarchy-workspace-mover` and stays private until the owner requests
publication. The plugin ID is `io.github.naman1402.workspace-mover`.

## First version

- A new bar icon opens an overlay on the focused display. Group numbered
  workspace cards by connected screen and highlight each screen's current slot.
- Show one app icon per window, with its title available on hover and keyboard
  focus. Drag an icon to any workspace card, including an empty slot, or select
  the icon and choose a destination with the keyboard.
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
