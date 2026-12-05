# Controller Safe Menu

A context menu your addon can open without breaking World of Warcraft's controller UI (the game's **Gamepad UI** setting).

## The problem

With the controller UI on ("Enable Gamepad UI" in WoW Forever's settings), the game's menus join its controller focus system. A menu that an **addon** opens with `MenuUtil.CreateContextMenu` taints that system when it opens and closes. The game then blocks a protected call:

```
[ADDON_ACTION_FORBIDDEN] AddOn 'YourAddon' tried to call the protected function 'SetPreferredGamepadInteractTarget()'.
```

Players see "Interface action failed because of an AddOn", and the controller's buttons (and the chat after it) stop working until a `/reload`. No code in your addon is wrong: it's how the game's menu and controller code fit together. Only Blizzard can fix it there.

## The fix

`ControllerSafeMenu.CreateContextMenu(owner, generator)` takes the same arguments as `MenuUtil.CreateContextMenu`:

- **Controller UI off:** it calls `MenuUtil.CreateContextMenu`. Nothing changes for mouse players.
- **Controller UI on:** it draws a small menu of its own from the same generator, outside the controller system. Nothing of the game's is replaced or hooked.

Your generator can use `CreateTitle`, `CreateButton`, `CreateCheckbox`, `CreateRadio`, `CreateDivider` and `CreateSpacer`, and `SetEnabled`, `SetTooltip` and `SetResponse` on an element. A submenu's entries are listed under it, indented. Other element methods are accepted and do nothing.

The menu is used with the mouse: it stays out of the controller system on purpose.

## Use

Either way, change one call:

```lua
-- before
MenuUtil.CreateContextMenu(owner, function(owner, rootDescription) ... end)
-- after
ControllerSafeMenu.CreateContextMenu(owner, function(owner, rootDescription) ... end)
```

**Embedded** (no dependency): copy `ControllerSafeMenu.lua` into your addon and list it in your `.toc` before the files that use it. It puts itself on your addon table:

```lua
local _, addonTable = ...
local ControllerSafeMenu = addonTable.ControllerSafeMenu
```

**As an addon:** add `## Dependencies: ControllerSafeMenu` to your `.toc` and use the global `ControllerSafeMenu`.

## Tests

`tests/run.sh` runs them on LuaJIT and on elune (needs `luajit`, and elune built in `ThirdParty/elune` of the WoW folder, or `ELUNE` set to its `lua5.1`).

## License

MIT
