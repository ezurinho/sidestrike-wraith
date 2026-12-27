"""Mount the in-game panel in a mock Roblox sandbox (no game needed).

It pulls `makeUI()` out of sidestrike.luau, fakes the Roblox API (Instance,
TweenService, signals, UDim2 ...) and builds the panel. It catches runtime
errors like calling an Instance as a function (v4.8.0 bug: a slider bar named
`track` shadowed the `track` connection helper).

Run: python tools/ui_mount.py
      (uses luau.exe from LUAU_BIN, tools/luau.exe, or ~/.capy/work/luau_cli)
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

PRE = r'''
local function mkEvent()
	return { Connect = function(_, fn) return { Disconnect = function() end, Connected = true } end }
end
local function mkInstance(class)
	local o = { ClassName = class, _children = {} }
	local events = { MouseButton1Click = true, InputBegan = true, InputChanged = true, InputEnded = true, MouseEnter = true, MouseLeave = true, Activated = true, Changed = true }
	setmetatable(o, {
		__index = function(self, k)
			if events[k] then
				return mkEvent()
			end
			if k == "IsA" then
				return function() return true end
			end
			if k == "GetChildren" then
				return function(self2) return self2._children end
			end
			if k == "Destroy" or k == "ClearAllChildren" then
				return function() end
			end
			return rawget(self, k)
		end,
		__newindex = function(self, k, v) rawset(self, k, v) end,
	})
	return o
end

local env = {}
for k, v in pairs(_G) do env[k] = v end
env._G = env
env.Instance = { new = mkInstance }
env.UDim = { new = function(a, b) return { a, b } end }
env.UDim2 = { new = function(a, b, c, d) return { a, b, c, d } end, fromScale = function(a, b) return { a, b } end, fromOffset = function(a, b) return { a, b } end }
env.Vector2 = { new = function(x, y) return { X = x or 0, Y = y or 0 } end }
env.Color3 = { fromRGB = function(r, g, b) return { R = r, G = g, B = b } end, new = function(r, g, b) return { R = r, G = g, B = b } end }
env.ColorSequence = { new = function(...) return { ... } end }
env.NumberSequence = { new = function(...) return { ... } end }
env.NumberSequenceKeypoint = { new = function(...) return { ... } end }
env.TweenInfo = { new = function(...) return { ... } end }
env.Enum = setmetatable({}, { __index = function(self, k) return setmetatable({}, { __index = function(_, k2) return k2 end }) end })
env.TweenService = { Create = function(_, inst, info, props) return { Play = function() end, Cancel = function() end } end }
env.task = { spawn = function(f) local ok, e = pcall(f); if not ok then error("spawn: " .. tostring(e), 0) end end, delay = function(t, f) end, wait = function() end }
env.workspace = { CurrentCamera = { ViewportSize = { X = 1920, Y = 1080 } } }
env.LocalPlayer = { DisplayName = "tester", Name = "tester", WaitForChild = function(self, n) return mkInstance(n) end }
env.UserInputService = setmetatable({ TouchEnabled = false }, { __index = function(self, k)
	if k == "InputChanged" or k == "InputBegan" or k == "InputEnded" then return mkEvent() end
	return nil
end })
env.CONFIG = { keyHide = "RightShift", keyAutoPlay = "LeftShift", autoPlay = true, autoKeeper = true, aiBrain = false, aimPost = false, learn = false, humanizer = false, groundOnly = false, defenseOnly = false, sound = false, training = false, queueMode = "soccar", queueSize = 2, queueType = "casual", rankPreset = "Safe", profile = "Safe", stickPower = 0.85, stickSpeed = 0.5, humanizerLevel = "normal", drill = "free" }
env.VERSION = "test"
env.MODES = { "soccar", "hoops", "heatseeker", "volleyball", "snowday" }
env.SIZES = { 1, 2, 3 }
env.KEYS = { "LeftShift", "RightShift", "T", "F", "G", "H" }
env.DRILLS = { "free", "aerial", "keeper", "stall" }
env.RANKS = { "Safe", "Unranked", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend" }
env.state = { status = "LOBBY", action = "IDLE", running = true, startedAt = 0, stall = { chain = 0, best = 0, lastMs = 0, feedback = "HOLD JUMP ~0.2 s, THEN LT" } }
env.Stats = { data = { total = { m = 3 }, react = { avg = 120, last = 100, log = { 100, 120 } } }, save = function() end, reset = function() end, clipText = function() return nil end, summary = function() return { vals = {}, hist = {} } end }
env.applyRankPreset = function() end
env.applyProfile = function() end
env.stop = function() end
env.clamp = function(v, a, b) if v < a then return a elseif v > b then return b end return v end
env.UI = nil
env.warn = function(...) print("WARN", ...) end

local function RUN(...)
'''

POST = r'''
end
setfenv(RUN, env)
local ok, err = pcall(RUN)
if not ok then
	print("FAIL mount: " .. tostring(err))
	error("FAIL", 0)
end
if type(env.UI) ~= "table" then
	print("FAIL: UI was not created")
	error("FAIL", 0)
end
local ok2, err2 = pcall(function()
	env.UI.setStatus("MATCH")
	env.UI.setAction("ATTACK")
	env.UI.setPing(40, 60)
	env.UI.setClock("2 - 1  1:12")
	env.UI.setReact(120, 100, { 100, 120 })
	env.UI.setHeat({ 1, 2, 3, 4, 5, 6 })
	env.UI.setStall(2, 3, 210, "PERFECT", 12, 7, 2)
	env.UI.setStall(0, 3, 0, "HOLD JUMP ~0.2 s, THEN LT", 12, 7, 2)
	env.UI.setBoost(18, 50)
	env.UI.setClip("clip")
	env.UI.setRival("RIVAL x")
	env.UI.setCoach("COACH x")
	env.UI.updateStats({ vals = { "1", "2", "50%", "3", "4", "5", "1.0", "6" }, hist = { 1, 2, 3, 4, 5, 6, 7, 8 }, all = "ALL", rank = "Apex II" })
	env.UI.notify("HI", true)
	env.UI.setUpdate("9.9.9")
	env.UI.destroy()
end)
if not ok2 then
	print("FAIL setters: " .. tostring(err2))
	error("FAIL", 0)
end
print("UI mount OK")
'''


def find_luau():
    cands = [os.environ.get("LUAU_BIN"), os.path.join(ROOT, "tools", "luau.exe"),
             os.path.expanduser("~/.capy/work/luau_cli/luau.exe")]
    for c in cands:
        if c and os.path.isfile(c):
            return c
    return shutil.which("luau")


def main():
    luau = find_luau()
    if not luau:
        print("skip: luau.exe not found (set LUAU_BIN)")
        return 0
    src = open(os.path.join(ROOT, "sidestrike.luau"), encoding="utf-8").read()
    start = src.index("local function makeUI()")
    end = src.index("-- ======================= hook Controls.sample =======================")
    ui = src[start:end]
    body = PRE + ui + "\npcall(makeUI)\n" + POST
    fd, path = tempfile.mkstemp(suffix=".lua")
    os.close(fd)
    try:
        open(path, "w", encoding="utf-8").write(body)
        res = subprocess.run([luau, path], capture_output=True, text=True, timeout=60)
        out = (res.stdout or "") + (res.stderr or "")
        print(out.strip())
        return 0 if "UI mount OK" in out else 1
    finally:
        try:
            os.remove(path)
        except OSError:
            pass


if __name__ == "__main__":
    sys.exit(main())
