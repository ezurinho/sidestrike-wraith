"""Mount wraith-ui.luau in a mock Roblox sandbox (no game needed).

It builds a window with three tabs and every widget, fires the callbacks
(toggle, slider, dropdown, keybind, buttons, dialog) and checks the values.
This catches runtime errors in the hand-made panel before it reaches a game.

Run: python tools/ui_lib_test.py
      (uses luau.exe from LUAU_BIN, tools/luau.exe, or ~/.capy/work/luau_cli)
"""

import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def find_luau():
    cands = [
        os.environ.get("LUAU_BIN"),
        os.path.join(ROOT, "tools", "luau.exe"),
        os.path.expanduser("~/.capy/work/luau_cli/luau.exe"),
    ]
    for c in cands:
        if c and os.path.isfile(c):
            return c
    return shutil.which("luau")


PRE = r"""
local function mkEvent()
	local ev = { fns = {} }
	function ev:Connect(fn)
		table.insert(self.fns, fn)
		return { Disconnect = function() end, Connected = true }
	end
	function ev:Fire(...)
		for i = 1, #self.fns do
			self.fns[i](...)
		end
	end
	return ev
end
local MADE = {}
local EVENTS = { MouseButton1Click = true, MouseButton1Down = true, MouseButton1Up = true, InputBegan = true, InputChanged = true, InputEnded = true, MouseEnter = true, MouseLeave = true, Activated = true, Changed = true }
local function mkInstance(class)
	local o = { ClassName = class, _children = {} }
	MADE[#MADE + 1] = o
	setmetatable(o, {
		__index = function(self, k)
			if EVENTS[k] then
				local ev = mkEvent()
				rawset(self, k, ev)
				return ev
			end
			if k == "IsA" then
				return function(_, c)
					return c == class or c == "Instance"
				end
			end
			if k == "GetChildren" then
				return function(self2)
					local out = {}
					for i, c in ipairs(self2._children) do
						out[i] = c
					end
					return out
				end
			end
			if k == "Destroy" then
				return function(self2)
					self2._destroyed = true
					local p = rawget(self2, "Parent")
					local list = type(p) == "table" and rawget(p, "_children")
					if list then
						for i = #list, 1, -1 do
							if list[i] == self2 then
								table.remove(list, i)
							end
						end
					end
				end
			end
			return rawget(self, k)
		end,
		__newindex = function(self, k, v)
			if k == "Parent" and type(v) == "table" and rawget(v, "_children") then
				table.insert(rawget(v, "_children"), self)
			end
			rawset(self, k, v)
		end,
	})
	return o
end

local env = {}
for k, v in pairs(_G) do env[k] = v end
env._G = env
env._made = MADE
env.Instance = { new = mkInstance }
env.UDim = { new = function(a, b) return { a, b } end }
env.UDim2 = { new = function(a, b, c, d) return { a, b, c, d } end, fromScale = function(a, b) return { a, b } end, fromOffset = function(a, b) return { a, b } end }
env.Vector2 = { new = function(x, y) return { X = x or 0, Y = y or 0 } end }
env.Color3 = {
	new = function(r, g, b) return { R = r, G = g, B = b } end,
	fromRGB = function(r, g, b) return { R = r, G = g, B = b } end,
	fromHex = function(h)
		h = tostring(h or ""):gsub("#", "")
		return {
			R = (tonumber(string.sub(h, 1, 2), 16) or 0) / 255,
			G = (tonumber(string.sub(h, 3, 4), 16) or 0) / 255,
			B = (tonumber(string.sub(h, 5, 6), 16) or 0) / 255,
		}
	end,
}
env.Enum = setmetatable({}, { __index = function(self, k) return setmetatable({}, { __index = function(_, k2) return k2 end }) end })
env.task = { delay = function(t, f) end, spawn = function(f) end, wait = function() end }
env.warn = function(...) end
local players = { LocalPlayer = { WaitForChild = function(self, n) return mkInstance(n) end } }
local uis = mkInstance("UserInputService")
env.game = {
	GetService = function(self, name)
		if name == "Players" then return players end
		return uis
	end,
}
env._uis = uis
env._players = players
env._mkInstance = mkInstance
env._mkEvent = mkEvent
"""

RUN = r"""
local lib = __LIB__
if type(lib) ~= "table" or type(lib.CreateWindow) ~= "function" then
	print("FAIL: library did not return a table with CreateWindow")
	error("FAIL", 0)
end
local checks = 0
local function ok(c, msg)
	if not c then
		error("FAIL: " .. msg, 0)
	end
	checks = checks + 1
end
local function findKid(root, name)
	for _, c in ipairs(root._children or {}) do
		if c.Name == name then
			return c
		end
		local got = findKid(c, name)
		if got then
			return got
		end
	end
	return nil
end
local function countName(root, name, n)
	for _, c in ipairs(root._children or {}) do
		if c.Name == name then
			n = n + 1
		end
		n = countName(c, name, n)
	end
	return n
end

lib:AddTheme({ Name = "Wraith", Accent = Color3.fromHex("#FF7A3D") })
lib:SetTheme("Wraith")

local win = lib:CreateWindow({ Title = "Sidestrike Wraith", Author = "v5.7.0 free no key", Folder = "SidestrikeWraith", Size = UDim2.fromOffset(660, 560) })
ok(type(win) == "table", "window table")
ok(win.Closed == false, "window starts open")
win:SetUIScale(1.1)
ok(win.Scale.Scale == 1.1, "ui scale")
win:Tag({ Title = "v5.8.0" })
ok(win.TagChip.Visible == true, "tag chip visible")
local cropN = countName(win.Root, "Crop", 0)
ok(cropN == 8, "corner crop marks")
ok(findKid(win.Root, "Ledger") ~= nil, "ledger margin rule")
local topBar = findKid(win.Root, "Top")
local brand = topBar and findKid(topBar, "Mark")
ok(brand ~= nil and findKid(brand, "MarkBar") ~= nil, "brand accent strip")

local home = win:Tab({ Title = "Home", Desc = "Live status" })
local toggles = win:Tab({ Title = "Toggles" })
local stats = win:Tab({ Title = "Stats" })
ok(#win.Tabs == 3, "three tabs")
ok(home.Page.Visible == true and toggles.Page.Visible == false, "first tab visible")
ok(home.Btn.Position[2] == 0, "tab 1 at left")
ok(toggles.Btn.Position[2] > home.Btn.Position[2], "tab 2 right of tab 1")
ok(stats.Btn.Position[2] > toggles.Btn.Position[2], "tab 3 right of tab 2")
ok(home.Num.Text == "01" and toggles.Num.Text == "02" and stats.Num.Text == "03", "tab index numbers")
ok(win.FootPage.Text == "01 / 03  ·  LIVE STATUS", "foot page 1: " .. tostring(win.FootPage.Text))
win:SelectTab(2)
ok(toggles.Page.Visible == true and home.Page.Visible == false, "select tab 2")
ok(toggles.Btn.BackgroundTransparency == 0 and home.Btn.BackgroundTransparency == 1, "active tab ink block")
ok(toggles.Bar.Visible == true and home.Bar.Visible == false, "active tab bar")
ok(win.FootPage.Text == "02 / 03", "foot page 2: " .. tostring(win.FootPage.Text))
win:SelectTab(1)
ok(win.FootPage.Text == "01 / 03  ·  LIVE STATUS", "foot page back")

local sec = home:Section({ Title = "Live" })
local secMark = findKid(sec.Frame, "Mark")
ok(secMark ~= nil and secMark.Size[2] == 4, "section accent square")
local para = home:Paragraph({ Title = "RANKED 2-1", Desc = "ATTACK", Tags = { { Title = "AGENT" } } })
ok(para.ParagraphFrame.UIElements.Title.Text == "RANKED 2-1", "paragraph title label")
para:SetTitle("LOBBY")
para:SetDesc("IDLE")
ok(para.ParagraphFrame.UIElements.Title.Text == "LOBBY", "set title")
ok(para.ParagraphFrame.UIElements.Desc.Text == "IDLE", "set desc")
local paraBtnHit = 0
local para2 = home:Paragraph({ Title = "Warmup", Desc = "Pick a shot", Buttons = { { Title = "Start", Callback = function() paraBtnHit = paraBtnHit + 1 end } } })
ok(para2.Frame ~= nil, "paragraph frame")
-- find the inline button and click it
local inner
for _, c in ipairs(para2.Frame._children) do
	if c.Name == "Inner" then inner = c end
end
ok(inner ~= nil, "paragraph inner frame")
local brow
for _, c in ipairs(inner._children) do
	if c.Name == "Buttons" then brow = c end
end
ok(brow ~= nil, "inline button row")
brow._children[1].MouseButton1Click:Fire()
ok(paraBtnHit == 1, "inline button callback")

local bar = home:ProgressBar({ Title = "Daily goal", Desc = "W 1 L 0", Value = { Min = 0, Max = 100, Default = 0 }, DisplayMode = "Percent" })
bar:Set(60)
ok(bar.Pct.Text == "60%", "progress percent")
bar:SetTitle("Daily goal 3/5")
ok(bar.opts.Title == "Daily goal 3/5", "progress title")
bar:SetDesc("W 3")
ok(bar.opts.Desc == "W 3", "progress desc")
ok(countName(bar.Frame, "Tick", 0) == 5, "progress ruler ticks")

local clicks = 0
local btn = home:Button({ Title = "Copy Stats", Desc = "Copy the summary", Callback = function() clicks = clicks + 1 end })
btn.Frame.MouseButton1Click:Fire()
ok(clicks == 1, "button callback")

local togglesSeen = {}
local tog = toggles:Toggle({ Title = "Auto Play", Desc = "Plays matches", Value = false, Callback = function(on) table.insert(togglesSeen, on) end })
ok(tog.Value == false, "toggle starts off")
ok(tog.State.Text == "OFF", "toggle state label off")
ok(tog.Knob.Position[1] == 0 and tog.Knob.Position[2] == 2, "toggle knob off position")
tog:Set(true)
ok(tog.Value == true and tog.State.Text == "ON", "toggle set true")
ok(#togglesSeen == 1 and togglesSeen[1] == true, "toggle callback on")
ok(tog.Knob.Position[1] == 1 and tog.Knob.Position[2] == -18, "toggle knob on position")
tog:Set(false, false)
ok(tog.Value == false and #togglesSeen == 1 and tog.State.Text == "OFF", "toggle silent set")
-- click the hit layer flips it back on
tog.Frame._children[#tog.Frame._children].MouseButton1Click:Fire()
ok(tog.Value == true and #togglesSeen == 2 and tog.State.Text == "ON", "toggle click flips")

local sliderVals = {}
local sl = toggles:Slider({ Title = "Stick Power", Desc = "Power", Step = 0.05, Value = { Min = 0.5, Max = 1, Default = 0.85 }, Callback = function(v) table.insert(sliderVals, v) end })
sl:Set(0.9)
ok(sl.Value == 0.9, "slider set")
ok(sl.Readout.Text == "0.90", "slider readout")
ok(#sliderVals == 0, "slider set does not fire callback")
ok(countName(sl.Track, "Tick", 0) == 5, "slider ruler ticks")
local slInt = toggles:Slider({ Title = "Limit", Desc = "Whole numbers", Step = 1, Value = { Min = 0, Max = 10, Default = 3 } })
ok(slInt.Readout.Text == "3", "slider integer readout")
slInt:Set(7)
ok(slInt.Value == 7 and slInt.Readout.Text == "7", "slider integer set")

local dropVals = {}
local drop = toggles:Dropdown({ Title = "Accent", Desc = "Color", Values = { "Blue", "Orange", "Green" }, Value = "Blue", Callback = function(v) table.insert(dropVals, v) end })
ok(drop.opts.Values[2] == "Orange", "dropdown values")
local pickBtn = findKid(drop.Frame, "Pick")
ok(pickBtn ~= nil and pickBtn.Text == "Blue  ▾", "dropdown arrow closed")
drop:Select("Orange")
ok(drop.Value == "Orange", "dropdown select")
ok(pickBtn.Text == "Orange  ▾", "dropdown select label")
drop:Refresh({ "Blue", "Orange", "Green", "Purple" })
ok(#drop.opts.Values == 4, "dropdown refresh")
pickBtn.MouseButton1Click:Fire()
ok(drop.List.Visible == true and pickBtn.Text == "Orange  ▴", "dropdown arrow open")
pickBtn.MouseButton1Click:Fire()
ok(drop.List.Visible == false and pickBtn.Text == "Orange  ▾", "dropdown arrow closed again")
-- open the list and click an option
drop.List.Visible = true
local opts = {}
for _, c in ipairs(drop.List._children) do
	if c.ClassName == "TextButton" then table.insert(opts, c) end
end
ok(#opts == 4, "dropdown options built")
ok(opts[2].Text == "▸ Orange" and opts[1].Text == "  Blue", "dropdown selected marker")
opts[4].MouseButton1Click:Fire()
ok(drop.Value == "Purple" and dropVals[1] == "Purple", "dropdown click fires callback")
ok(opts[4].Text == "▸ Purple" and opts[2].Text == "  Orange", "dropdown marker moves")

local keyCb = nil
local kb = toggles:Keybind({ Title = "Auto Play key", Desc = "Press a key", Value = "LeftShift", Callback = function(v) keyCb = v end })
kb:Set("F")
ok(kb.Value == "F" and kb.Chip.Text == "F", "keybind set")
kb.Chip.MouseButton1Click:Fire()
ok(kb.Chip.Text == "PRESS KEY", "keybind listening")
ok(kb.Chip.BackgroundColor3 ~= nil, "keybind listening chip color")
_G._uis.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.G })
ok(keyCb == "G" and kb.Value == "G" and kb.Chip.Text == "G", "keybind captures key")

local statsBtn = stats:Button({ Title = "Reset Stats", Desc = "Clear stats", Variant = "Primary", Callback = function() end })
ok(statsBtn.Frame.BackgroundColor3 ~= nil, "primary button color")

local dlgClosed = false
local dlg = win:Dialog({ Title = "Reset", Content = "This clears saved data.", Buttons = {
	{ Title = "Cancel", Variant = "Secondary", Callback = function() dlg:Close() end },
	{ Title = "Reset", Variant = "Primary", Callback = function() dlg:Close(); dlgClosed = true end },
} })
dlg:Open()
ok(dlg.Opened == true, "dialog opens")
local dlgCard = findKid(dlg.Frame, "Card")
ok(dlgCard ~= nil and findKid(dlgCard, "TopBar") ~= nil, "dialog accent bar")
ok(dlgCard ~= nil and dlgCard.Position[4] == 0, "dialog card settles")
dlg:Close()
ok(dlg.Closed == true, "dialog closes")

lib:Notify({ Title = "Sidestrike Wraith", Content = "COPIED", Icon = "check", Duration = 3 })
lib:Notify({ Title = "Sidestrike Wraith", Content = "AGENT  hold", Icon = "bot", Duration = 3.5 })
local toastN, toastRule = 0, 0
for _, o in ipairs(_G._made) do
	if o.Name == "Toast" then
		toastN = toastN + 1
		if findKid(o, "Rule") then
			toastRule = toastRule + 1
		end
	end
end
ok(toastN == 2 and toastRule == 2, "toast slip rule")

local closedCalls, openCalls = 0, 0
win:OnClose(function() closedCalls = closedCalls + 1 end)
win:OnOpen(function() openCalls = openCalls + 1 end)
win:Close()
ok(win.Closed == true and closedCalls == 1, "window close")
win:Open()
ok(win.Closed == false and openCalls == 1, "window open")

-- accent theme change repaints without errors
lib:AddTheme({ Name = "Wraith", Accent = Color3.fromHex("#2BD576") })
lib:SetTheme("Wraith")
ok(true, "theme repaint")
local markCol = secMark and secMark.BackgroundColor3
ok(type(markCol) == "table" and math.abs(markCol.R - 43 / 255) < 0.01 and math.abs(markCol.G - 213 / 255) < 0.01 and math.abs(markCol.B - 118 / 255) < 0.01, "section square follows theme")
ok(tog.State.Text == "ON", "toggle state survives repaint")

print("UI LIB OK " .. checks .. " checks")
"""


def main():
    luau = find_luau()
    if not luau:
        print("FAIL: luau.exe not found (set LUAU_BIN)")
        return 1
    lib_src = open(os.path.join(ROOT, "wraith-ui.luau"), encoding="utf-8").read()
    if "]====]" in lib_src:
        print("FAIL: library contains the long string delimiter")
        return 1
    body = (
        PRE
        + "\nlocal function RUN()\n"
        + RUN.replace(
            "__LIB__",
            "(function() local fn = loadstring([====[\n"
            + lib_src
            + "\n]====], \"wraith-ui\") setfenv(fn, _G) return fn() end)()",
        )
        + "\nend\nsetfenv(RUN, env)\nRUN()\n"
    )
    fd, path = tempfile.mkstemp(suffix=".luau")
    os.close(fd)
    try:
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(body)
        res = subprocess.run([luau, path], capture_output=True, text=True, timeout=120)
        out = ((res.stdout or "") + (res.stderr or "")).strip()
        print(out)
        return 0 if res.returncode == 0 and "UI LIB OK" in out else 1
    finally:
        try:
            os.remove(path)
        except OSError:
            pass


if __name__ == "__main__":
    sys.exit(main())
