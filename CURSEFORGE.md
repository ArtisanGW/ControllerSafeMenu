# Summary

For addon authors: context menus that never break the controller. A drop-in for MenuUtil.CreateContextMenu that keeps Gamepad UI players in the game.

# Categories

- Libraries
- Development Tools

# License

MIT License

# Description

With the controller on ("Enable Gamepad UI"), the game's menus join its controller system. A menu that an addon opens with `MenuUtil.CreateContextMenu` breaks it when it opens and closes:

`[ADDON_ACTION_FORBIDDEN] AddOn 'YourAddon' tried to call the protected function 'SetPreferredGamepadInteractTarget()'.`

Players see "Interface action failed because of an AddOn", and the controller's buttons and the chat stop working until a /reload.

Controller Safe Menu fixes that with one call:
- `ControllerSafeMenu.CreateContextMenu(owner, generator)` takes the same arguments as `MenuUtil.CreateContextMenu`
- With the mouse, it opens the game's own menu: nothing changes
- With the Gamepad UI on, it draws a small menu of its own, outside the controller system
- Titles, buttons, checkboxes, radios, dividers, tooltips and submenus all work

Use it either way:
- Embedded: copy `ControllerSafeMenu.lua` into your addon, no dependency
- As an addon: `## Dependencies: ControllerSafeMenu`, then the global `ControllerSafeMenu`

Source, tests and docs: https://github.com/ArtisanGW/ControllerSafeMenu

The code is free to use (MIT license).
