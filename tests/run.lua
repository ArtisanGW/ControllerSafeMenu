-- Controller Safe Menu with stand-ins for the game. From the repo root: luajit tests/run.lua
local failures = 0
local function check(condition, message)
    if condition then print("ok   " .. message) else failures = failures + 1; print("FAIL " .. message) end
end

-- ── A small fake game ──
local function newRegion()
    local region = { shown = true, points = {}, scripts = {} }
    local methods = {}
    function methods:Show() self.shown = true end
    function methods:Hide() self.shown = false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
    function methods:SetShown(shown) if shown then self:Show() else self:Hide() end end
    function methods:IsShown() return self.shown end
    function methods:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function methods:ClearAllPoints() self.points = {} end
    function methods:SetSize(width, height) self.width, self.height = width, height end
    function methods:SetHeight(height) self.height = height end
    function methods:SetScript(name, handler) self.scripts[name] = handler end
    function methods:HookScript(name, handler)
        local before = self.scripts[name]
        self.scripts[name] = function(...) if before then before(...) end; handler(...) end
    end
    function methods:SetText(text) rawset(self, "label", text) end
    function methods:GetStringWidth() return #(rawget(self, "label") or "") * 6 end
    function methods:SetEnabled(enabled) self.enabled = enabled end
    function methods:IsMouseOver() return rawget(self, "mouseOver") == true end
    function methods:CreateFontString() return newRegion() end
    function methods:CreateTexture() return newRegion() end
    function methods:SetTexture(texture) self.texture = texture end
    setmetatable(methods, { __index = function() return function() end end })
    return setmetatable(region, { __index = methods })
end

local framesByTemplate = {}
CreateFrame = function(_, _, _, template)
    local frame = newRegion()
    if template then framesByTemplate[template] = frame end
    return frame
end
CreateFramePool = function(_, parent, _, resetter)
    local pool = { active = {}, inactive = {} }
    function pool:Acquire()
        local frame, isNew = table.remove(self.inactive), false
        if not frame then frame, isNew = newRegion(), true end
        self.active[#self.active + 1] = frame
        return frame, isNew
    end
    function pool:ReleaseAll()
        for _, frame in ipairs(self.active) do resetter(self, frame); self.inactive[#self.inactive + 1] = frame end
        self.active = {}
    end
    return pool
end
UIParent = newRegion()
function UIParent:GetEffectiveScale() return 1 end
GetCursorPosition = function() return 100, 200 end
MenuResponse = { Open = 1, Refresh = 2, Close = 3, CloseAll = 4 }

local gameMenuCalls = 0
MenuUtil = { CreateContextMenu = function() gameMenuCalls = gameMenuCalls + 1 end }
local controllerUI = false
InputUtil = { IsGamepadUIEnabled = function() return controllerUI end }

local addonTable = {}
assert(loadfile("Code/ControllerSafeMenu.lua"))("SomeAddon", addonTable)
local ControllerSafeMenu = addonTable.ControllerSafeMenu
check(ControllerSafeMenu ~= nil, "embedded, it sits on the addon's table")
check(_G.ControllerSafeMenu == nil, "embedded, it makes no global")

-- ── A generator like an addon's ──
local filterOn, style, pressed = false, "round", 0
local function generator(_, root)
    root:CreateTitle("Options")
    root:CreateCheckbox("Only story quests", function() return filterOn end, function() filterOn = not filterOn end)
    root:CreateRadio("Round", function() return style == "round" end, function() style = "round" end)
    root:CreateRadio("Square", function() return style == "square" end, function() style = "square" end)
    root:CreateDivider()
    local more = root:CreateButton("More")
    more:CreateButton("Inside", function() pressed = pressed + 1 end)
    local hide = root:CreateButton("Hide", function() pressed = pressed + 10 end)
    hide:SetTooltip(function() end)
    hide:SetUnknownThing(true) -- a method of the game's menu it doesn't draw
    local off = root:CreateButton("Off", function() pressed = pressed + 100 end)
    off:SetEnabled(false)
end

-- ── Controller UI off: the game's own menu ──
local owner = newRegion()
ControllerSafeMenu.CreateContextMenu(owner, generator)
check(gameMenuCalls == 1, "controller UI off: the game's menu opens")
check(not ControllerSafeMenu.IsOpen(), "...and ours doesn't")

-- ── The description ──
local rows = ControllerSafeMenu.Flatten(ControllerSafeMenu.Describe(owner, generator))
local kinds = {}
for _, row in ipairs(rows) do kinds[#kinds + 1] = row.element.kind .. row.depth end
check(table.concat(kinds, " ") == "title0 checkbox0 radio0 radio0 divider0 button0 button1 button0 button0",
    "the rows come in order, a submenu's indented")

check(rows[5].element.text == nil and rows[5].element.callback == nil, "a missing field stays nil (a divider has no text)")

local function find(text)
    for _, row in ipairs(rows) do if row.element.text == text then return row.element end end
end
check(ControllerSafeMenu.Activate(find("Only story quests")) == true and filterOn, "a checkbox toggles and stays open")
check(ControllerSafeMenu.Activate(find("Square")) == true and style == "square", "a radio picks and stays open")
check(ControllerSafeMenu.Activate(find("Inside")) == false and pressed == 1, "a button runs and closes")
check(ControllerSafeMenu.Activate(find("Off")) == true and pressed == 1, "a disabled button does nothing")

local keepOpen = ControllerSafeMenu.Describe(owner, function(_, root)
    root:CreateButton("Stay", function() return MenuResponse.Refresh end)
end).children[1]
check(ControllerSafeMenu.Activate(keepOpen) == true, "a button answering Refresh keeps it open")

-- ── Controller UI on: our own menu ──
controllerUI = true
ControllerSafeMenu.CreateContextMenu(owner, generator)
check(gameMenuCalls == 1, "controller UI on: the game's menu stays closed")
check(ControllerSafeMenu.IsOpen(), "...and ours opens")

ControllerSafeMenu.CreateContextMenu(owner, generator)
check(not ControllerSafeMenu.IsOpen(), "a second open from the same owner closes it")

-- A mouse click on the owner: GLOBAL_MOUSE_DOWN on the press, the owner's OnClick on the release.
local menuFrame = framesByTemplate.TooltipBackdropTemplate
local function clickWithMouse(region, onClick)
    region.mouseOver = true
    menuFrame.scripts.OnEvent(menuFrame, "GLOBAL_MOUSE_DOWN", "LeftButton")
    if onClick then onClick() end
    region.mouseOver = false
end
local function openFromOwner() ControllerSafeMenu.CreateContextMenu(owner, generator) end
openFromOwner()
clickWithMouse(owner, openFromOwner)
check(not ControllerSafeMenu.IsOpen(), "a second mouse click on the owner closes it")
clickWithMouse(owner, openFromOwner)
check(ControllerSafeMenu.IsOpen(), "...and the next click opens it again")
local elsewhere = newRegion()
clickWithMouse(elsewhere)
check(not ControllerSafeMenu.IsOpen(), "a click outside it closes it")
clickWithMouse(owner, openFromOwner)
check(ControllerSafeMenu.IsOpen(), "...and a click on the owner after that opens it")
owner.mouseOver = true
menuFrame.scripts.OnEvent(menuFrame, "GLOBAL_MOUSE_DOWN", "LeftButton")
owner.mouseOver = false
clickWithMouse(owner, openFromOwner)
check(ControllerSafeMenu.IsOpen(), "a press on the owner released elsewhere doesn't swallow the next click")

ControllerSafeMenu.CreateContextMenu(owner, generator)
ControllerSafeMenu.CreateContextMenu(owner, generator)
owner:Hide()
check(not ControllerSafeMenu.IsOpen(), "it closes with its owner")
check(rawget(owner, "controllerSafeMenuHooked") == nil, "nothing is written on the owner")

-- ── As its own addon: a global ──
local ownTable = {}
assert(loadfile("Code/ControllerSafeMenu.lua"))("ControllerSafeMenu", ownTable)
check(_G.ControllerSafeMenu == ownTable.ControllerSafeMenu, "as its own addon, it's the global ControllerSafeMenu")

-- ── Vanilla: no other addon ──
local toc = io.open("ControllerSafeMenu.toc"):read("*a")
check(not toc:find("Dependencies") and not toc:find("OptionalDeps"), "no other addon in the toc")

if failures > 0 then print(failures .. " failed"); os.exit(1) end
print("all tests passed")
