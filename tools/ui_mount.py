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

PRE = r"""
local function mkEvent()
	return { Connect = function(_, fn) return { Disconnect = function() end, Connected = true } end }
end
local MADE = {}
local function mkInstance(class)
	local o = { ClassName = class, _children = {} }
	MADE[#MADE + 1] = o
	local events = { MouseButton1Click = true, MouseButton1Down = true, MouseButton1Up = true, InputBegan = true, InputChanged = true, InputEnded = true, MouseEnter = true, MouseLeave = true, Activated = true, Changed = true }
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
env._clearMade = function()
	for i = #MADE, 1, -1 do
		MADE[i] = nil
	end
end
env.Instance = { new = mkInstance }
env.UDim = { new = function(a, b) return { a, b } end }
env.UDim2 = { new = function(a, b, c, d) return { a, b, c, d } end, fromScale = function(a, b) return { a, b } end, fromOffset = function(a, b) return { a, b } end }
env.Vector2 = { new = function(x, y) return { X = x or 0, Y = y or 0 } end }
env.Color3 = { fromRGB = function(r, g, b) return { R = r, G = g, B = b } end, new = function(r, g, b) return { R = r, G = g, B = b } end, fromHex = function(h)
	h = tostring(h or ""):gsub("#", "")
	local r = tonumber(string.sub(h, 1, 2), 16) or 0
	local g = tonumber(string.sub(h, 3, 4), 16) or 0
	local b = tonumber(string.sub(h, 5, 6), 16) or 0
	return { R = r / 255, G = g / 255, B = b / 255 }
end }
env.ColorSequence = { new = function(...) return { ... } end }
env.ColorSequenceKeypoint = { new = function(...) return { ... } end }
env.NumberSequence = { new = function(...) return { ... } end }
env.NumberSequenceKeypoint = { new = function(...) return { ... } end }
env.TweenInfo = { new = function(...) return { ... } end }
env.Enum = setmetatable({}, { __index = function(self, k) return setmetatable({}, { __index = function(_, k2) return k2 end }) end })
env.TweenService = { Create = function(_, inst, info, props) return { Play = function() end, Cancel = function() end } end }
env.task = { spawn = function(f) local ok, e = pcall(f); if not ok then error("spawn: " .. tostring(e), 0) end end, delay = function(t, f) end, wait = function() end }
env.workspace = { CurrentCamera = { ViewportSize = { X = 1920, Y = 1080 } } }
env.LocalPlayer = { DisplayName = "tester", Name = "tester", WaitForChild = function(self, n) return mkInstance(n) end }
env.ClientState = { arenaId = "hoops", roster = {}, interp = 0.085 }
env.UserInputService = setmetatable({ TouchEnabled = false }, { __index = function(self, k)
	if k == "InputChanged" or k == "InputBegan" or k == "InputEnded" then return mkEvent() end
	return nil
end })
env.CONFIG = { keyHide = "RightShift", keyAutoPlay = "LeftShift", keyMini = "F2", keyWarmup = "F3", autoPlay = true, autoKeeper = true, aiBrain = false, agent = false, aimPost = false, learn = false, humanizer = false, groundOnly = false, defenseOnly = false, sound = false, soundVolume = 0.6, training = false, shotTrainer = false, shot = "FLIP SHOT", shotAutoNext = false, queueMode = "soccar", queueSize = 2, queueType = "casual", rankPreset = "Safe", rankGoal = "None", profile = "Safe", stickPower = 0.85, stickSpeed = 0.5, humanizerLevel = "normal", drill = "free", autoQueue = false, autoQueueMax = 0, dailyGoal = 0, uiScale = 1, rotateModes = false, accent = "Blue" }
env.todayKey = function() return "2026-12-27" end
env.dayStreak = function(days, nowT) return 2 end
env.dailyGoalProgress = function(wins, goal)
	local g = tonumber(goal) or 0
	if g <= 0 then return 0, false end
	local w = tonumber(wins) or 0
	local pct = math.floor((w / g) * 100 + 0.5)
	if pct > 100 then pct = 100 end
	return pct, w >= g
end
env.milestones = function(total) return {} end
env.milestoneText = function(total) return "100 Wins 0/100  ·  Veteran 0/100  ·  Goal Machine 0/250  ·  Win Streak 0/10  ·  Wall 0/100" end
env.milestoneReached = function(before, after) return {} end
env.badgeText = function(modes, hatTrick) return "Hoops Win 0/1  ·  Heatseeker Win 0/1  ·  Volleyball Win 0/1  ·  Hat Trick 0/1" end
env.weekReport = function(days, nowT) return "No matches in the last 7 days" end
env.nextMode = function(cur)
	local list = { "soccar", "hoops", "heatseeker", "volleyball", "mutators" }
	for i = 1, #list do
		if list[i] == cur then return list[i % #list + 1] end
	end
	return list[1]
end
env.MODE_SIZES = { soccar = { 1, 2, 3 }, hoops = { 1, 2 }, heatseeker = { 1, 2 }, volleyball = { 1, 2 }, mutators = { 1, 2 } }
env.sanitizeMode = function(mode)
	local m = tostring(mode or "")
	if env.MODE_SIZES[m] then return m end
	return "soccar"
end
env.modeAllowsSize = function(mode, size)
	local list = env.MODE_SIZES[env.sanitizeMode(mode)]
	local n = tonumber(size)
	if not list or not n then return false end
	for i = 1, #list do
		if list[i] == n then return true end
	end
	return false
end
env.clampSize = function(mode, size)
	local list = env.MODE_SIZES[env.sanitizeMode(mode)]
	if not list then return 2 end
	local n = tonumber(size)
	if n and env.modeAllowsSize(mode, n) then return n end
	if n and n >= 3 then return list[#list] end
	if n and n <= 1 then return list[1] end
	return list[#list] >= 2 and 2 or list[1]
end
env.queueModeFor = function(mode, typ)
	if tostring(typ or "casual") == "ranked" then return "soccar" end
	return env.sanitizeMode(mode)
end
env.sizeValues = function(mode)
	local list = env.MODE_SIZES[env.sanitizeMode(mode)] or { 1, 2 }
	local out = {}
	for i = 1, #list do out[i] = tostring(list[i]) end
	return out
end
env.durText = function(secs)
	local s = math.max(0, math.floor((tonumber(secs) or 0) + 0.5))
	if s >= 86400 then return string.format("%dd %dh", s // 86400, (s % 86400) // 3600)
	elseif s >= 3600 then return string.format("%dh %dm", s // 3600, (s % 3600) // 60)
	elseif s >= 60 then return string.format("%dm", s // 60) end
	return string.format("%ds", s)
end
env.boostText = function(progress, nowT)
	local p = type(progress) == "table" and progress or {}
	local now = tonumber(nowT) or os.time()
	local parts = {}
	local xpUntil = tonumber(p.xpBoostUntil) or 0
	if xpUntil > now then parts[#parts + 1] = "XP Boost " .. env.durText(xpUntil - now) end
	local boostUntil = tonumber(p.boostUntil) or 0
	if boostUntil > now then parts[#parts + 1] = "Boost " .. env.durText(boostUntil - now) end
	return table.concat(parts, "  ·  ")
end
env.cratesText = function(progress)
	local p = type(progress) == "table" and progress or {}
	local n = tonumber(p.crates) or 0
	if n > 0 then return "Toolboxes " .. tostring(n) end
	return ""
end
env.clockText = function(secs)
	local s = math.max(0, math.floor(tonumber(secs) or 0))
	return string.format("%d:%02d", s // 60, s % 60)
end
env.queuePopulationText = function(pop, mode, size, typ)
	if type(pop) ~= "table" or pop.off then return "" end
	local effMode = env.queueModeFor(mode, typ)
	local effSize = env.clampSize(effMode, size)
	local parts = {}
	if tostring(typ or "casual") == "ranked" then
		parts[#parts + 1] = string.format("%d playing", tonumber(pop["r" .. tostring(effSize)]) or 0)
		local searching = tonumber(pop["sr" .. tostring(effSize)]) or 0
		if searching > 0 then parts[#parts + 1] = string.format("%d searching", searching) end
	else
		parts[#parts + 1] = string.format("%d playing", tonumber(pop["c" .. tostring(effSize) .. "_" .. effMode]) or 0)
	end
	return table.concat(parts, "  ·  ")
end
env.modeTip = function(mode)
	local m = env.sanitizeMode(mode)
	if m == "hoops" then return "Heavy ball. Pop it over the rim and drop it in."
	elseif m == "heatseeker" then return "After you hit it, the ball flies at their goal."
	elseif m == "volleyball" then return "Drop the ball on their side of the net."
	elseif m == "mutators" then return "Random rules every match. Casual only." end
	return "Classic 1v1, 2v2 or 3v3. Push the ball into their goal."
end
env.queueStatusText = function(queue, elapsed, pop, mode, size, typ)
	local effMode = env.queueModeFor(mode, typ)
	local effSize = env.clampSize(effMode, size)
	local head
	if type(queue) == "table" then
		local waited = (tonumber(queue.waited) or 0) + (tonumber(elapsed) or 0)
		local name
		if queue.state == "teleporting" then
			name = "MATCH FOUND"
		elseif queue.ranked then
			local sizes = type(queue.sizes) == "table" and queue.sizes or { queue.size }
			local parts = {}
			for i = 1, #sizes do parts[#parts + 1] = tostring(sizes[i]) .. "V" .. tostring(sizes[i]) end
			name = "RANKED " .. (#parts > 0 and table.concat(parts, "/") or (tostring(effSize) .. "V" .. tostring(effSize)))
		else
			local qm = env.sanitizeMode(queue.mode or effMode)
			local qs = tonumber(queue.size) or effSize
			name = string.upper(qm) .. " " .. tostring(qs) .. "V" .. tostring(qs)
		end
		if (tonumber(queue.party) or 0) > 1 then
			name = "PARTY OF " .. tostring(tonumber(queue.party)) .. "  ·  " .. name
		end
		head = name .. "  ·  " .. env.clockText(waited)
		if queue.state == "teleporting" then
			head = head .. (queue.waiting and "  ·  waiting for players" or "  ·  joining the match server")
		elseif queue.ranked then
			head = head .. string.format("  ·  %d searching  ·  ±%d", tonumber(queue.here) or 1, tonumber(queue.window) or 0)
		else
			local here = tonumber(queue.here) or 0
			local left = math.ceil((tonumber(queue.botFillAfter) or 0) - waited)
			if here > 1 then head = head .. string.format("  ·  %d waiting on this server", here)
			elseif queue.cross then head = head .. "  ·  looking on all servers" end
			if left > 0 then head = head .. string.format("  ·  starts in %ds", left)
			else head = head .. "  ·  starting match" end
		end
	else
		head = string.format("Not in queue  ·  %s %dV%d", string.upper(effMode), effSize, effSize)
		local popIdle = env.queuePopulationText(pop, effMode, effSize, typ)
		if popIdle ~= "" then head = head .. "  ·  " .. popIdle end
		return head .. "\n" .. env.modeTip(effMode)
	end
	local popTxt = env.queuePopulationText(pop, effMode, effSize, typ)
	if popTxt == "" then return head end
	return head .. "\n" .. popTxt
end
env.accentColor = function(name)
	local map = { Blue = "#4D9FFF", Orange = "#FF7A3D", Green = "#2BD576", Purple = "#B06CFF" }
	return map[tostring(name or "")] or map.Blue
end
env.xpProgress = function(xp, xpThis, xpNext)
	local a, b, x = tonumber(xpThis) or 0, tonumber(xpNext) or 0, tonumber(xp) or 0
	if b <= a then return 0 end
	local pct = math.floor(((x - a) / (b - a)) * 100 + 0.5)
	if pct < 0 then pct = 0 elseif pct > 100 then pct = 100 end
	return pct
end
env.challengeText = function(ch) return "Daily 1/2  ·  Weekly 0/3" end
env.earningsText = function(rewards, lastReward)
	local r = type(rewards) == "table" and rewards or {}
	local line = "Total: 1240 XP  ·  380 Bolts  ·  620 Pass XP  ·  12 matches\nLast: XP +120  ·  BOLTS +45  ·  PASS +60"
	local drops = {}
	if (tonumber(r.crates) or 0) > 0 then drops[#drops + 1] = "Toolboxes " .. tostring(tonumber(r.crates) or 0) end
	if (tonumber(r.blueprints) or 0) > 0 then drops[#drops + 1] = "Blueprints " .. tostring(tonumber(r.blueprints) or 0) end
	if (tonumber(r.challenges) or 0) > 0 then drops[#drops + 1] = "Challenges " .. tostring(tonumber(r.challenges) or 0) end
	if #drops > 0 then line = line .. "\nDrops: " .. table.concat(drops, "  ·  ") end
	return line
end
env.progressText = function(p) return "Level 10 10/10 done  ·  Level 25 12/25  ·  Level 50 12/50  ·  Season Pass Tier 20 8/20  ·  Season Pass Tier 40 8/40" end
env.profileStatsText = function(p)
	local p = type(p) == "table" and p or {}
	local w, l, m = tonumber(p.winStreak) or 0, tonumber(p.lostStreak) or 0, tonumber(p.matches) or 0
	local wins, goals, assists, saves, shots = tonumber(p.wins) or 0, tonumber(p.goals) or 0, tonumber(p.assists) or 0, tonumber(p.saves) or 0, tonumber(p.shots) or 0
	if w <= 0 and l <= 0 and m <= 0 and wins <= 0 and goals <= 0 and assists <= 0 and saves <= 0 and shots <= 0 then return "No game profile data yet" end
	local parts = {}
	if w > 0 then parts[#parts + 1] = "Win streak " .. tostring(w) elseif l > 0 then parts[#parts + 1] = "Lost streak " .. tostring(l) end
	if m > 0 then parts[#parts + 1] = tostring(m) .. " matches" end
	if wins > 0 then
		local wtxt = tostring(wins) .. " wins"
		if m > 0 then wtxt = wtxt .. " (" .. tostring(math.floor(wins / m * 100 + 0.5)) .. "%)" end
		parts[#parts + 1] = wtxt
	end
	if goals > 0 then parts[#parts + 1] = tostring(goals) .. " goals" end
	if assists > 0 then parts[#parts + 1] = tostring(assists) .. " assists" end
	if saves > 0 then parts[#parts + 1] = tostring(saves) .. " saves" end
	if shots > 0 then parts[#parts + 1] = tostring(shots) .. " shots" end
	return table.concat(parts, "  ·  ")
end
env.mapLabel = function(arenaId, customMap)
	if type(customMap) == "table" then return "custom" end
	if type(arenaId) ~= "string" or arenaId == "" then return "" end
	return string.lower(arenaId)
end
env.netWarnMs = function(netLive, netRtt)
	local rtt = tonumber(netRtt) or 0
	if netLive and rtt > 0.3 then
		return math.floor(rtt * 1000 + 0.5)
	end
	return nil
end
env.pingText = function(ms, netLive, netRtt)
	local w = env.netWarnMs(netLive, netRtt)
	if w then
		return string.format("%d ms  ·  Too high to play", w)
	end
	if ms then
		return tostring(ms) .. " ms"
	end
	return "-"
end
env.modesText = function(modes)
	if type(modes) ~= "table" then return "No mode data yet" end
	local parts = {}
	for _, mode in ipairs({ "soccar", "hoops", "heatseeker", "volleyball", "mutators" }) do
		local w, l, m = 0, 0, 0
		for k, v in pairs(modes) do
			if type(k) == "string" and string.sub(k, 1, #mode + 1) == mode .. ":" and type(v) == "table" then
				w = w + (tonumber(v.w) or 0); l = l + (tonumber(v.l) or 0); m = m + (tonumber(v.m) or 0)
			end
		end
		if m > 0 then parts[#parts + 1] = string.upper(mode) .. " " .. tostring(w) .. "W " .. tostring(l) .. "L" end
	end
	if #parts == 0 then return "No mode data yet" end
	return table.concat(parts, "  ·  ")
end
env.sessionsText = function(list)
	if type(list) ~= "table" or #list == 0 then return "No sessions yet" end
	local out = {}
	for i = #list, 1, -1 do
		local s = list[i]
		if type(s) == "table" then out[#out + 1] = string.format("%s  W %d  L %d  ·  %d min  ·  XP +%d", "12-27 21:04", tonumber(s.w) or 0, tonumber(s.l) or 0, tonumber(s.mins) or 0, tonumber(s.xp) or 0) end
	end
	if #out == 0 then return "No sessions yet" end
	return table.concat(out, "\n")
end
env.sessionCopyText = function(ls, total)
	if type(ls) ~= "table" then return "No session saved yet" end
	local txt = string.format("W %d  L %d  ·  stalls %d (best chain x%d)  goals %d  saves %d  shots %d  |  %d min", tonumber(ls.w) or 0, tonumber(ls.l) or 0, tonumber(ls.stalls) or 0, tonumber(ls.bestChain) or 0, tonumber(ls.goals) or 0, tonumber(ls.saves) or 0, tonumber(ls.shots) or 0, tonumber(ls.mins) or 0)
	if (tonumber(ls.xp) or 0) > 0 then txt = txt .. "\nXP +" .. tostring(tonumber(ls.xp) or 0) end
	if (tonumber(total) or 0) > 0 then txt = txt .. "\nSessions saved: " .. tostring(tonumber(total) or 0) end
	return txt
end
env.queueWaitKey = function(mode, size, typ)
	local effMode = env.queueModeFor(mode, typ)
	return effMode .. ":" .. tostring(env.clampSize(effMode, size)) .. ":" .. tostring(typ or "casual")
end
env.queueWaitAdd = function(waits, key, secs)
	local out = {}
	if type(waits) == "table" then for k, v in pairs(waits) do if type(v) == "table" then out[k] = { n = tonumber(v.n) or 0, t = tonumber(v.t) or 0 } end end end
	local s = tonumber(secs) or 0
	if type(key) == "string" and key ~= "" and s > 0 then local rec = out[key] or { n = 0, t = 0 }; rec.n = rec.n + 1; rec.t = rec.t + s; out[key] = rec end
	return out
end
env.queueWaitText = function(waits, mode, size, typ)
	if type(waits) ~= "table" then return "" end
	local rec = waits[env.queueWaitKey(mode, size, typ)]
	if type(rec) ~= "table" then return "" end
	local n, t = tonumber(rec.n) or 0, tonumber(rec.t) or 0
	if n <= 0 or t <= 0 then return "" end
	return string.format("Avg wait %s (%d)", env.clockText(t / n), n)
end
env.queueStatusLine = function(queue, elapsed, pop, mode, size, typ, waits)
	local txt = env.queueStatusText(queue, elapsed, pop, mode, size, typ)
	local wtxt = env.queueWaitText(waits, mode, size, typ)
	if wtxt == "" then return txt end
	local nl = string.find(txt, "\n", 1, true)
	if nl then return string.sub(txt, 1, nl - 1) .. "  ·  " .. wtxt .. string.sub(txt, nl) end
	return txt .. "  ·  " .. wtxt
end
env.claimReadyText = function(ch)
	local n = 0
	if type(ch) == "table" then
		for _, name in ipairs({ "daily", "weekly" }) do
			local g = ch[name]
			for _, it in ipairs(type(g) == "table" and g.list or {}) do
				if type(it) == "table" and it.done and not it.claimed then n = n + 1 end
			end
		end
	end
	if n <= 0 then return "" end
	if n == 1 then return "CHALLENGE READY TO CLAIM" end
	return tostring(n) .. " CHALLENGES READY TO CLAIM"
end
env.actsText = function(acts)
	if type(acts) ~= "table" then return "No action stats yet" end
	local parts = {}
	local shot, power, flip, aerial, assist = tonumber(acts.shot) or 0, tonumber(acts.powershot) or 0, tonumber(acts.fliphit) or 0, tonumber(acts.aerial) or 0, tonumber(acts.assist) or 0
	if shot > 0 then parts[#parts + 1] = "Shots " .. tostring(shot) end
	if power > 0 then parts[#parts + 1] = "Power shots " .. tostring(power) end
	if flip > 0 then parts[#parts + 1] = "Flip hits " .. tostring(flip) end
	if aerial > 0 then parts[#parts + 1] = "Aerials " .. tostring(aerial) end
	if assist > 0 then parts[#parts + 1] = "Assists " .. tostring(assist) end
	if #parts == 0 then return "No action stats yet" end
	return table.concat(parts, "  ·  ")
end
env.matchTimeText = function(m)
	if type(m) ~= "table" then return "" end
	local parts = {}
	if m.ot == 1 or m.ot == true then parts[#parts + 1] = "OT" end
	local dur = tonumber(m.dur) or 0
	if dur > 0 then parts[#parts + 1] = env.clockText(dur) end
	return table.concat(parts, "  ·  ")
end
env.goalBox = function(g, goalLine)
	if type(g) ~= "table" then return nil end
	local x1, x2 = (tonumber(g.minX) or 0) / 100, (tonumber(g.maxX) or 0) / 100
	local y1, y2 = (tonumber(g.minZ) or 0) / 100, (tonumber(g.maxZ) or 0) / 100
	local sign = ((x1 + x2) < 0) and -1 or 1
	local line = sign == 1 and x1 or x2
	if tonumber(goalLine) then line = sign * (tonumber(goalLine) / 100) end
	return { x1 = x1, x2 = x2, y1 = y1, y2 = y2, sign = sign, line = line }
end
env.modeAim = function(mode, goal, wantX, wantY)
	local m = env.sanitizeMode(mode)
	local x, y = tonumber(wantX) or 0, tonumber(wantY) or 0
	if type(goal) ~= "table" then return x, y end
	local x1, x2, y2 = tonumber(goal.x1) or 0, tonumber(goal.x2) or 0, tonumber(goal.y2) or 0
	if m == "hoops" then return (x1 + x2) / 2, y2 - 0.3 + 1.5 elseif m == "volleyball" then return (x1 + x2) / 2, env.clamp(y, 0.9, 1.6) end
	return x, y
end
env.VERSION = "test"
env.MODES = { "soccar", "hoops", "heatseeker", "volleyball", "mutators" }
env.SIZES = { 1, 2, 3 }
env.KEYS = { "LeftShift", "RightShift", "T", "F", "G", "H", "M", "K", "F2", "F3" }
env.DRILLS = { "free", "aerial", "keeper", "stall" }
env.RANKS = { "Safe", "Unranked", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend" }
env.RANK_GOALS = { "None", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend" }
env.LADDER = { "Unranked", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend" }
env.rankInfo = function() return { label = "-", mmr = nil, raw = "-" } end
env.ladderIndex = function() return 0 end
env.rankedRanksText = function(r) return "1V1 APEX I  ·  2V2 HYPERDRIVE III  ·  3V3 -  ·  MUTATORS -" end
env.gameSettingsText = function(s)
	if type(s) ~= "table" then return "No game settings yet" end
	return "Camera auto  ·  Zoom 1.0  ·  Smooth normal  ·  Side left\nAim stick  ·  Roll hold  ·  Stick roll on  ·  Jump boost off\nEffects high  ·  Low fx off  ·  Shake on  ·  Goal fx all  ·  Music on\nQuick chat on  ·  Popups on  ·  Trades on  ·  Help on\nAudio 100%  ·  Music 100%  ·  Goal 100%  ·  Pin 100%  ·  Match music on\nGoal flashes on  ·  Freeplay music off  ·  Lock stick off  ·  Air roll off  ·  Touch off"
end
env.freeplayText = function(localSim, unlimited, goalsOn)
	if localSim ~= true then return "Not in freeplay" end
	return "Freeplay  ·  " .. ((unlimited == true) and "Infinite boost" or "Normal boost") .. "  ·  " .. ((goalsOn == false) and "Goals off" or "Goals on") .. "  ·  No clock  ·  No score"
end
env.interpText = function(interp)
	local v = tonumber(interp)
	if not v or v <= 0 then return "-" end
	return string.format("%d ms", math.floor(v * 1000 + 0.5))
end
env.cratePickText = function(p)
	if type(p) ~= "table" or p.ok ~= true then return "" end
	if p.kind == "item" then return (p.dupe == true) and "TOOLBOX  duplicate" or "TOOLBOX  new item" end
	if p.kind == "crate" then return "TOOLBOX  crate" end
	return "TOOLBOX  item"
end
env.youExtraText = function(titleLabel, persistent, vip)
	local parts = {}
	local t = tostring(titleLabel or "")
	if t ~= "" then parts[#parts + 1] = "Title " .. t end
	if persistent == false then parts[#parts + 1] = "Not saved" end
	if vip == true then parts[#parts + 1] = "VIP +25% XP" end
	if #parts == 0 then return "" end
	return "  ·  " .. table.concat(parts, "  ·  ")
end
env.joinGiftText = function(gift, itemName)
	if type(gift) ~= "string" or gift == "" then return "" end
	local nm = tostring(itemName or "")
	if nm ~= "" then return "JOIN GIFT  " .. nm end
	return "JOIN GIFT  ready"
end
env.partyNames = function(party)
	if type(party) ~= "table" or type(party.members) ~= "table" then return "" end
	local names = {}
	for i = 1, #party.members do
		local m = party.members[i]
		local nm = type(m) == "table" and tostring(m.name or "") or ""
		if nm ~= "" and #names < 4 then names[#names + 1] = nm end
	end
	return table.concat(names, ", ")
end
env.lostStreakText = function(lost, price)
	local n = tonumber(lost) or 0
	if n < 2 then return "" end
	local p = tonumber(price) or 0
	if p > 0 then return string.format("STREAK LOST  %d wins  ·  restore %d", math.floor(n + 0.5), math.floor(p + 0.5)) end
	return string.format("STREAK LOST  %d wins", math.floor(n + 0.5))
end
env.ownedText = function(owned, equipped)
	local nOwned, nEquipped = 0, 0
	if type(owned) == "table" then for _, v in pairs(owned) do if v == true then nOwned = nOwned + 1 end end end
	if type(equipped) == "table" then for _, v in pairs(equipped) do if v ~= nil and v ~= false and v ~= "" then nEquipped = nEquipped + 1 end end end
	local parts = {}
	if nOwned > 0 then parts[#parts + 1] = tostring(nOwned) .. " owned" end
	if nEquipped > 0 then parts[#parts + 1] = tostring(nEquipped) .. " equipped" end
	if #parts == 0 then return "" end
	return "  ·  " .. table.concat(parts, "  ·  ")
end
env.starterHintText = function(tutorialDone, openedToolbox, drawTier, crates)
	if tutorialDone ~= true then return "TUTORIAL  not done yet" end
	if openedToolbox == false then
		local has = drawTier ~= nil and drawTier ~= false
		if not has and type(crates) == "table" then for _, v in pairs(crates) do if (tonumber(v) or 0) > 0 then has = true break end end end
		if has then return "TOOLBOX  first one waiting" end
	end
	return ""
end
env.doubleBoltsText = function(count, price)
	local n = tonumber(count) or 0
	if n <= 0 then return "" end
	local p = tonumber(price) or 0
	if p > 0 then return string.format("DOUBLE BOLTS  ready  ·  %d", math.floor(p + 0.5)) end
	return "DOUBLE BOLTS  ready"
end
env.seasonEndText = function(endsAt, now, running)
	if running == false then return "Season ended" end
	local e = tonumber(endsAt) or 0
	if e <= 0 then return "" end
	local n = tonumber(now) or os.time()
	if e <= n then return "Season ended" end
	return "Season ends in " .. durText(e - n)
end
env.premiumPassText = function(premium, running, tier)
	if premium == true or running == false then return "" end
	local t = tonumber(tier) or 0
	if t <= 0 then return "" end
	return string.format("PREMIUM PASS  tier %d rewards waiting", math.floor(t + 0.5))
end
env.STATS_FILE = "sidestrike-wraith-stats-1.json"
env.diagText = function() return "diag" end
env.SHOTS = {
	{ name = "FLIP SHOT", actions = { "FLIP SHOT" }, timing = "jump + flip at 2.8 m", keys = "A + direction", hint = "jump, then flip into the ball" },
	{ name = "DASH", actions = { "DASH" }, timing = "far ball, 9.5 m", keys = "A + direction", hint = "jump and flip forward to move fast" },
}
env.SHOT_NAMES = { "FLIP SHOT", "DASH" }
env.SHOT_DEF = { ["FLIP SHOT"] = env.SHOTS[1], ["DASH"] = env.SHOTS[2] }
env.shotPeek = function(name) local s = type(env.Stats) == "table" and type(env.Stats.data.shots) == "table" and env.Stats.data.shots[name] or nil; if type(s) == "table" then return s end; return { a = 0, h = 0, best = 0 } end
env.shotRec = function(name) return { a = 0, h = 0, best = 0 } end
env.state = { status = "LOBBY", action = "IDLE", running = true, startedAt = 0, stall = { chain = 0, best = 0, lastMs = 0, feedback = "HOLD JUMP ~0.2 s, THEN LT" }, shot = { name = "", on = false, active = false, hit = false, streak = 0, feedback = "PICK A SHOT AND PRESS PLAY" }, session = { stalls = 0, bestChain = 0, goals = 0, saves = 0, shots = {}, startedAt = 0 }, warmup = { active = false, summary = "" } }
env.Stats = { data = { total = { m = 3 }, days = {}, progress = { level = 12, xp = 340, xpThis = 0, xpNext = 500, coins = 1250, passTier = 8, winStreak = 3, lostStreak = 0, matches = 48, wins = 30, goals = 120, assists = 40, saves = 25, shots = 210 }, modes = { ["soccar:2:casual"] = { w = 5, l = 3, m = 8 } }, acts = { shot = 12, powershot = 2, fliphit = 5, aerial = 3, assist = 1 }, sessionList = { { w = 3, l = 1, mins = 14, xp = 240, at = 1 } }, waits = { ["soccar:2:casual"] = { n = 3, t = 126 } }, rewards = { xp = 1240, coins = 380, passXp = 620, matches = 12 }, lastReward = { xp = 120, coins = 45, passXp = 60 }, react = { avg = 120, last = 100, log = { 100, 120 } }, speed = { best = 96, last = 61, badges = { rocket = true, thunder = true, barrier = false } }, matches = { { w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, mmr0 = 1200, mmr1 = 1218, t = 1 } } }, save = function() end, reset = function() end, clipText = function() return nil end, lastMatchText = function() return "W 3-1  G2 S1 ST3  +18 MMR  soccar" end, aerialText = function() return "hits 5/9  ·  low 2/4  mid 3/4  high 0/1\nbest lead +0.08 s  ·  games 3" end, kickText = function() return "goals 7/10 (70%)  ·  fake 4/5  gold 2/3  simple 1/2\nbest fake  ·  the bot picks it 2 of 3 kickoffs" end, kickData = function(d) return d or { w = 0, l = 0, by = {}, best = "", tries = 0 } end, kickAutoDesc = function() return "Auto uses fake (75% in 4 kickoffs). Or force one kickoff." end, boostText = function() return "touches 12  ·  kept 30% 10 (83%)  ·  empty 2\ngood reserve, keep it" end, boostData = function(d) return d or { n = 0, keep = 0, empty = 0 } end, dailyText = function(w, l, g, t) local txt = string.format("W %d  ·  L %d  ·  Goals %d", tonumber(w) or 0, tonumber(l) or 0, tonumber(g) or 0); if (tonumber(t) or 0) > 0 then txt = txt .. string.format("  ·  Tilts %d", tonumber(t)) end; return txt end, saveSession = function(s) env._savedSession = s; return {} end, blankSession = function() return { stalls = 0, bestChain = 0, goals = 0, saves = 0, shots = {}, xp = 0, coins = 0, passXp = 0, mvps = 0, w = 0, l = 0, startedAt = 123 } end, summary = function() return { vals = {}, hist = {} } end, exportText = function() return "{}" end, importText = function() return true end }
env.Learn = { count = function() return 4, 20 end, avgs = function() return { ground = 0.58, aerial = 0.51 } end, summary = function() return "LEARNED 4 of 40 cells  ·  ground 58%  aerial 51%" end }
env.Stats.setupLine = function(c) return "profile SAFE  rank SAFE  brain off  humanizer off  kickoff AUTO  autoQueue off  groundOnly off  defenseOnly off" end
env.Stats.warmupLastText = function(lw) if type(lw) ~= "table" then return "" end return "WARMUP DONE  2m30s  shots 8/14  goals 2  stalls 5 (best chain x2)" end
env.Stats.sessionLive = function(s, m) return "W 0  L 0  ·  goals 0  ·  saves 0  ·  " .. tostring(m) .. " min" end
env.Stats.tiltCopy = function(g, r, l, t, tot) local s = "TILT  guard off  loss run 0  paused 0:00  tilts 0"; if (tonumber(tot) or 0) > 0 then s = s .. "  ·  total " .. tostring(tot) end; return s end
env.Stats.agentLine = function(on, a) local mem = type(a) == "table" and a or {}; local n = tonumber(mem.n) or 0; local w = tonumber(mem.wins) or 0; local sum = n > 0 and ("decisions " .. n .. "  ·  wins " .. w) or "no decisions yet"; if on ~= true then return "Agent: OFF  ·  turn on in Toggles" end; if type(mem.last) == "table" and mem.last.act then return "Agent: ON  ·  last: " .. tostring(mem.last.act) .. "  ·  why: " .. tostring(mem.last.why) .. "  ·  " .. sum end; return "Agent: ON  ·  watching  " .. sum end
env.Stats.data.lastWarmup = { secs = 150, hits = 8, attempts = 14, goals = 2, stalls = 5, stallBest = 2 }
env.Stats.data.tilts = 5
env.Stats.data.progress.joined = true
env.Stats.data.rankBadge = 2
env._otTxt = ""
env.Stats.starterBadgeText = function(p)
	if type(p) ~= "table" or p.joined ~= true then return "" end
	return "STARTER BADGES  Welcome done  ·  Tutorial Graduate 0/1  ·  First Goal 0/1  ·  First Win 0/1  ·  First Save 0/1  ·  Toolbox Opener 0/1"
end
env.Stats.rankBadgeText = function(level)
	local n = tonumber(level) or 0
	local names = { "Nitro Rank", "Velocity Rank", "Overdrive Rank", "Hyperdrive Rank" }
	local parts = {}
	for i = 1, 4 do parts[i] = names[i] .. (i <= n and " done" or " 0/1") end
	return "RANK BADGES  " .. table.concat(parts, "  ·  ")
end
env.Stats.otText = function(list)
	return env._otTxt or ""
end
env.progressReport = function(p, ch, rw, lr, rb)
	local sb = env.Stats.starterBadgeText(p)
	return "Level 12  ·  XP 340 / 500  ·  Bolts 1250  ·  Pass Tier 8\nChallenges: Daily 1/2\n" .. (sb ~= "" and (sb .. "\n") or "") .. env.Stats.rankBadgeText(rb)
end
table.insert(env.Stats.data.matches, { w = 0, d = 0, my = 1, op = 2, g = 0, s = 1, a = 1, st = 1, t = 2 })
env.Stats.recentMatches = function(list, n)
	local out = {}
	if type(list) ~= "table" then return out end
	for i = 1, math.max(0, math.floor(tonumber(n) or 6)) do
		local e = list[#list - i + 1]
		if e ~= nil then out[i] = e end
	end
	return out
end
env.Stats.matchLine = function(e)
	if type(e) ~= "table" then return "" end
	local tag = e.w == 1 and "W" or ((e.d == 1) and "D" or "L")
	local delta = ""
	if tonumber(e.mmr0) and tonumber(e.mmr1) then
		local d = tonumber(e.mmr1) - tonumber(e.mmr0)
		delta = string.format(" %s%d", d >= 0 and "+" or "", math.floor(d + 0.5))
	end
	local tt = ""
	if e.ot == 1 then
		tt = string.format("OT  ·  %d:%02d", math.floor((tonumber(e.dur) or 0) / 60), math.floor((tonumber(e.dur) or 0) % 60))
	elseif (tonumber(e.dur) or 0) > 0 then
		tt = string.format("%d:%02d", math.floor((tonumber(e.dur) or 0) / 60), math.floor((tonumber(e.dur) or 0) % 60))
	end
	local aTxt = (tonumber(e.a) or 0) > 0 and (" A" .. tostring(tonumber(e.a) or 0)) or ""
	return string.format("%s %d-%d%s  G%d S%d ST%d%s%s%s", tag, tonumber(e.my) or 0, tonumber(e.op) or 0, tt ~= "" and ("  " .. tt) or "", tonumber(e.g) or 0, tonumber(e.s) or 0, tonumber(e.st) or 0, aTxt, delta, (tonumber(e.mvp) == 1 and " MVP" or ""))
end
env.Stats.reactText = function(avg, last, log)
	local parts = {}
	if type(log) == "table" then
		for i = 1, math.min(#log, 8) do parts[i] = tostring(math.floor(tonumber(log[i]) or 0)) end
	end
	return string.format("avg %d ms  ·  last %d ms  ·  log %s", math.floor((tonumber(avg) or 0) + 0.5), math.floor((tonumber(last) or 0) + 0.5), #parts > 0 and table.concat(parts, "  ") or "-")
end
env.Stats.bestWin = function(list)
	if type(list) ~= "table" then return nil end
	local best, bestGap, bestMy = nil, 0, 0
	for i = 1, math.min(#list, 200) do
		local e = list[i]
		if type(e) == "table" and (e.w == 1 or e.w == true) then
			local my = tonumber(e.my) or 0
			local op = tonumber(e.op) or 0
			local gap = my - op
			if best == nil or gap > bestGap or (gap == bestGap and my > bestMy) then best, bestGap, bestMy = e, gap, my end
		end
	end
	return best
end
env.Stats.bestWinText = function(list)
	local e = env.Stats.bestWin(list)
	if e == nil then return "No wins yet" end
	local my = math.floor((tonumber(e.my) or 0) + 0.5)
	local op = math.floor((tonumber(e.op) or 0) + 0.5)
	local gap = my - op
	if gap < 0 then gap = 0 end
	local mvpTxt = (tonumber(e.mvp) == 1) and "  MVP" or ""
	return string.format("%d-%d  ·  +%d  ·  G%d S%d%s", my, op, gap, math.floor((tonumber(e.g) or 0) + 0.5), math.floor((tonumber(e.s) or 0) + 0.5), mvpTxt)
end
env.Stats.speedText = function(sp)
	sp = type(sp) == "table" and sp or {}
	local flags = type(sp.badges) == "table" and sp.badges or {}
	local function badge(name, key) return name .. (flags[key] and " done" or " 0/1") end
	return string.format("best %d km/h  ·  last %d km/h  ·  %s  ·  %s  ·  %s", math.floor((tonumber(sp.best) or 0) + 0.5), math.floor((tonumber(sp.last) or 0) + 0.5), badge("Rocket Shot", "rocket"), badge("Thunderbolt", "thunder"), badge("Sound Barrier", "barrier"))
end
env.setclipboard = function(t) env._clip = t end
env.applyRankPreset = function() end
env.applyProfile = function() end
env.stop = function() end
env.clamp = function(v, a, b) if v < a then return a elseif v > b then return b end return v end
env.UI = nil
env.warn = function(...) print("WARN", ...) end

-- WindUI mock: same shape as the real library (CreateWindow, Tab, Section,
-- Toggle, Slider, Dropdown, Keybind, Paragraph, Button, Notify, AddTheme,
-- SetTheme). Toggle:Set(v) fires the callback unless the 2nd arg is false,
-- like the real library; Slider/Keybind Set never fires it.
local function mkEl(kind, opts)
	local el = { __type = kind, opts = opts or {}, Value = (opts and opts.Value) or nil }
	if kind == "Paragraph" then
		el.ParagraphFrame = { UIElements = { Title = {}, Desc = {} } }
	end
	function el:Set(v, cb)
		self.Value = v
		if kind == "Toggle" and cb ~= false and self.opts.Callback then
			self.opts.Callback(v)
		end
	end
	function el:Select(v)
		self.Value = v
	end
	function el:Refresh(v)
		self.opts.Values = v
	end
	function el:SetTitle(v)
		self.opts.Title = v
	end
	function el:SetDesc(v)
		self.opts.Desc = v
	end
	return el
end
local function isAgentPurple(c)
	return type(c) == "table"
		and math.abs((c.R or 0) - (176 / 255)) < 0.02
		and math.abs((c.G or 0) - (108 / 255)) < 0.02
		and math.abs((c.B or 0) - (255 / 255)) < 0.02
end
local function mkTab(opts)
	local tab = { __type = "Tab", opts = opts, elements = {} }
	for _, kind in ipairs({ "Toggle", "Slider", "Dropdown", "Keybind", "Paragraph", "Button", "Input", "Section", "Group", "Space", "ProgressBar" }) do
		tab[kind] = function(self, o)
			local e = mkEl(kind, o)
			table.insert(self.elements, e)
			return e
		end
	end
	return tab
end
env.WINDUI_MOCK = {
	Version = "mock",
	themes = {},
	notifies = {},
	AddTheme = function(self, t)
		self.themes[t.Name] = t
		return t
	end,
	SetTheme = function(self, name)
		self.theme = name
		return self.themes[name]
	end,
	Notify = function(self, o)
		table.insert(self.notifies, o)
	end,
	CreateWindow = function(self, o)
		local w = { __type = "Window", opts = o, Closed = false, tabs = {}, destroyed = false }
		function w:Tab(t)
			local tb = mkTab(t)
			table.insert(self.tabs, tb)
			return tb
		end
		function w:Section(s)
			return mkEl("Section", s)
		end
		function w:SetToggleKey(k)
			self.toggleKey = k
		end
		function w:Toggle()
			self.Closed = not self.Closed
		end
		function w:Open()
			self.Closed = false
			if self.onOpen then
				self.onOpen()
			end
		end
		function w:Close()
			self.Closed = true
			if self.onClose then
				self.onClose()
			end
		end
		function w:OnOpen(f)
			self.onOpen = f
		end
		function w:OnClose(f)
			self.onClose = f
		end
		function w:OnDestroy(f)
			self.onDestroy = f
		end
		function w:Destroy()
			self.destroyed = true
		end
		function w:SelectTab(i)
			self.selected = i
		end
		function w:SetTitle(t)
			self.title = t
		end
		function w:SetAuthor(a)
			self.author = a
		end
		function w:SetSize(s)
			self.size = s
		end
		function w:SetUIScale(s)
			self.uiScale = s
		end
		function w:Tag(t)
			self.tag = t
		end
		function w:Dialog(d)
			local dlg = { opts = d, opened = false, closed = false }
			function dlg:Open()
				self.opened = true
			end
			function dlg:Close()
				self.closed = true
			end
			self.dialog = dlg
			return dlg
		end
		function w:LockAll() end
		function w:UnlockAll() end
		function w:ToggleTransparency() end
		function w:SetPanelBackground() end
		function w:EditOpenButton() end
		self.window = w
		return w
	end,
}
env.loadstring = function(src, name)
	return function()
		return env.WINDUI_MOCK
	end
end
env.game = {
	HttpGet = function(self, url)
		if env.WINDUI_FAIL then
			error("offline")
		end
		return string.rep("-- windui mock\n", 1000)
	end,
}

local function RUN(...)
"""

POST = r"""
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
local function nearv(a, b)
	return type(a) == "number" and math.abs(a - b) < 0.002
end
local function isCol(c, hex)
	local h = tostring(hex):gsub("#", "")
	local r = tonumber(string.sub(h, 1, 2), 16)
	local g = tonumber(string.sub(h, 3, 4), 16)
	local b = tonumber(string.sub(h, 5, 6), 16)
	return type(c) == "table" and nearv(c.R, r / 255) and nearv(c.G, g / 255) and nearv(c.B, b / 255)
end
local function findMade(pred)
	for _, o in ipairs(env._made) do
		if pred(o) then return o end
	end
	return nil
end
local function firstKid(p, pred)
	for _, k in ipairs(rawget(p, "_children") or {}) do
		if pred(k) then return k end
	end
	return nil
end
local function findGrad(root, holderName)
	for _, k in ipairs(rawget(root, "_children") or {}) do
		if holderName == nil or k.Name == holderName then
			for _, c in ipairs(rawget(k, "_children") or {}) do
				if c.ClassName == "UIGradient" then
					return c, k
				end
			end
		end
	end
	return nil
end
local function gradEnds(g, aHex, bHex)
	local seq = g and g.Color
	return type(seq) == "table" and #seq == 2 and isCol(seq[1][2], aHex) and isCol(seq[2][2], bHex)
end
local hud = findMade(function(o) return o.Name == "MiniHud" end)
if not hud then
	print("FAIL: mini HUD not found")
	error("FAIL", 0)
end
if not isCol(hud.BackgroundColor3, "#F3EEE3") then
	print("FAIL: mini HUD background is not paper")
	error("FAIL", 0)
end
local hudCorner = firstKid(hud, function(k) return k.ClassName == "UICorner" end)
if not (hudCorner and type(hudCorner.CornerRadius) == "table" and hudCorner.CornerRadius[2] == 0) then
	print("FAIL: mini HUD corner radius")
	error("FAIL", 0)
end
local hudStroke = firstKid(hud, function(k) return k.ClassName == "UIStroke" end)
if not (hudStroke and isCol(hudStroke.Color, "#191712")) then
	print("FAIL: mini HUD outline is not ink")
	error("FAIL", 0)
end
local barHolder, logoHolder
for _, k in ipairs(rawget(hud, "_children") or {}) do
	if k.Name == "AccentBar" then barHolder = k end
	if k.Name == "BrandTile" then logoHolder = k end
end
if not (barHolder and isCol(barHolder.BackgroundColor3, "#4D9FFF")) then
	print("FAIL: mini HUD accent block")
	error("FAIL", 0)
end
if not (logoHolder and isCol(logoHolder.BackgroundColor3, "#191712")) then
	print("FAIL: mini HUD brand tile is not ink")
	error("FAIL", 0)
end
local hudGrad = 0
for _, k in ipairs(rawget(hud, "_children") or {}) do
	for _, c in ipairs(rawget(k, "_children") or {}) do
		if c.ClassName == "UIGradient" then
			hudGrad = hudGrad + 1
		end
	end
end
if hudGrad ~= 0 then
	print("FAIL: mini HUD still has gradients: " .. tostring(hudGrad))
	error("FAIL", 0)
end
local hudSep = 0
for _, k in ipairs(rawget(hud, "_children") or {}) do
	if k.ClassName == "Frame" and k ~= barHolder and k ~= logoHolder and type(k.Size) == "table" and k.Size[2] == 1 then
		hudSep = hudSep + 1
	end
end
if hudSep ~= 2 then
	print("FAIL: mini HUD separators: " .. tostring(hudSep))
	error("FAIL", 0)
end
local ok2, err2 = pcall(function()
	env.UI.setStatus("MATCH")
	env.UI.setAction("ATTACK")
	env.UI.setPing(40, 60, 58, 18)
	env.UI.setClock("1:12")
	env.UI.setReact(120, 100, { 100, 120 })
	env.UI.setHeat({ 1, 2, 3, 4, 5, 6 })
	env.UI.setStall(2, 3, 210, "PERFECT", 12, 7, 2)
	env.UI.setStall(0, 3, 0, "HOLD JUMP ~0.2 s, THEN LT", 12, 7, 2)
	env.UI.setShot("FLIP SHOT", "jump + flip at 2.8 m", "A + direction", "jump, then flip into the ball", "HIT!  FLIP SHOT  STREAK x2", 3, 5, 2, 2, true)
	env.UI.setShot("DASH", "far ball, 9.5 m", "A + direction", "jump and flip forward to move fast", "MISS  DASH  TRY AGAIN", 0, 1, 0, 0, false)
	env.UI.setShotList({ { name = "FLIP SHOT", a = 5, h = 3, b = 2 }, { name = "DASH", a = 1, h = 0, b = 0 } })
	env.UI.setShot("FLIP SHOT", "jump + flip at 2.8 m", "A + direction", "jump, then flip into the ball", "GOAL!  FLIP SHOT  STREAK x3", 4, 5, 3, 3, true)
	env.UI.setShot("DASH", "far ball, 9.5 m", "A + direction", "jump and flip forward to move fast", "GO!  DASH", 0, 1, 0, 0, true)
	env.UI.setWarmup("WARMUP 1:23  2/3  SHOTS  FLIP SHOT", "")
	env.UI.setWarmup(nil, "WARMUP DONE  2m30s  shots 8/14  goals 2  stalls 5 (best chain x2)")
	env.UI.setRankGoal("Apex II", "Apex I", 1320, 0.5, "NOW APEX I 1320  |  1 of 2 tiers")
	env.UI.setRankGoal("None", "-", nil, 0, "SET A GOAL IN QUEUE")
	env.UI.playShot("hit")
	env.UI.playShot("goal")
	env.UI.playShot("miss")
	env.UI.syncShot()
	env.UI.setRankGoal("Apex II", "Apex I", 1320, 1, "RANK GOAL REACHED")
	env.UI.setRankGoal("None", "-", nil, 0, "SET A GOAL IN QUEUE")
	env.UI.setBoost(18, 50)
	env.UI.setClip("clip")
	env.UI.setRival("RIVAL x")
	env.UI.setCoach("COACH x")
	env.UI.updateStats({ vals = { "1", "2", "50%", "3", "4", "5", "1.0", "6" }, hist = { 1, 2, 3, 4, 5, 6, 7, 8 }, all = "ALL", rank = "Apex II", matches = { { w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, mmr0 = 1200, mmr1 = 1218, t = 1 }, { w = 0, d = 0, my = 1, op = 2, g = 0, s = 2, st = 1, mmr0 = 1218, mmr1 = 1204, t = 2 } } })
env.UI.setStatus("LOBBY")
env.UI.setPing(nil, nil, nil, nil)
env.UI.setPing(42, 60, 58, 18)
env.UI.updateStats({ vals = { "2", "3", "40%", "0", "5", "6", "1.2", "7" }, hist = {}, all = "ALL 2", rank = "-", matches = { { w = 1, d = 0, my = 3, op = 2, g = 2, s = 1, a = 1, st = 3, ot = 1, dur = 272, t = 3 } } })
	env.UI.notify("HI", true)
	env.UI.notify("FORFEIT VOTE  1/2  ·  leaving counts as a loss  ·  open the menu to vote", false)
	env.UI.notify(string.rep("x", 200), false)
	env.UI.updateProgress({ level = 12, xp = 340, xpThis = 0, xpNext = 500, coins = 1250, passTier = 8 }, { daily = { list = { { done = true }, { done = false } } } }, { xp = 1240, coins = 380, passXp = 620, matches = 12 }, { xp = 120, coins = 45, passXp = 60 }, { sessionXp = 120 })
	env.UI.updateProgress({ level = 12, xp = 340, xpThis = 0, xpNext = 500, coins = 1250, passTier = 8, premium = true, crates = 3, xpBoostUntil = os.time() + 3600, winStreak = 4, lostStreak = 0, matches = 49, wins = 31, goals = 121, assists = 41, saves = 26, shots = 211 }, { daily = { list = { { done = true }, { done = false } } } }, { xp = 1240, coins = 380, passXp = 620, matches = 12, crates = 2, blueprints = 1, challenges = 4 }, { xp = 120, coins = 45, passXp = 60 }, { sessionXp = 120 })
	-- v5.8.0: Badges paragraph (starter + rank badges) and overtime line
	local statsT0 = env.WINDUI_MOCK.window.tabs[6]
	local badgesPara
	for _, e in ipairs(statsT0.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Badges" then badgesPara = e end
	end
	if not badgesPara then error("Badges paragraph missing") end
	if not tostring(badgesPara.opts.Desc):find("STARTER BADGES  Welcome done", 1, true) then
		error("Badges starter line: " .. tostring(badgesPara.opts.Desc))
	end
	if not tostring(badgesPara.opts.Desc):find("RANK BADGES  Nitro Rank done  ·  Velocity Rank done  ·  Overdrive Rank 0/1  ·  Hyperdrive Rank 0/1", 1, true) then
		error("Badges rank line: " .. tostring(badgesPara.opts.Desc))
	end
	env.UI.setUpdate("9.9.9")
	local statsTab = env.WINDUI_MOCK.window.tabs[6]
	local resetBtn
	for _, e in ipairs(statsTab.elements) do
		if e.__type == "Button" and e.opts.Title == "Reset Stats" then
			resetBtn = e
		end
	end
	if not resetBtn then
		error("Reset Stats button missing")
	end
	resetBtn.opts.Callback()
	local dlg = env.WINDUI_MOCK.window.dialog
	if not (dlg and dlg.opened) then
		error("reset dialog not opened")
	end
	dlg.opts.Buttons[2].Callback()
	if not dlg.closed then
		error("reset dialog not closed")
	end
	local resetAgentBtn
	for _, e in ipairs(statsTab.elements) do
		if e.__type == "Button" and e.opts.Title == "Reset Agent" then
			resetAgentBtn = e
		end
	end
	if not resetAgentBtn then
		error("Reset Agent button missing")
	end
	if not isAgentPurple(resetAgentBtn.opts.Color) then
		error("Reset Agent button must use agent purple")
	end
	env.Stats.data.agent = { n = 4, wins = 3, pol = {}, hist = {}, last = { act = "safe", ctx = "slump", why = "form 1W 3L" } }
	env.state.agentCtx = "slump"
	env.state.agentHoldUntil = 99
	resetAgentBtn.opts.Callback()
	if env.Stats.data.agent ~= nil then
		error("Reset Agent did not clear agent memory")
	end
	if env.state.agentCtx ~= nil or env.state.agentHoldUntil ~= 0 then
		error("Reset Agent did not clear agent state")
	end
	local agentPara2
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[1].elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Agent" then
			agentPara2 = e
		end
	end
	if not agentPara2 or agentPara2.opts.Desc ~= "Agent: OFF  ·  turn on in Toggles" then
		error("Reset Agent desc: " .. tostring(agentPara2 and agentPara2.opts.Desc))
	end
	local resetParts = agentPara2.ParagraphFrame and agentPara2.ParagraphFrame.UIElements
	if not resetParts or not isAgentPurple(resetParts.Title.TextColor3) then
		error("Reset Agent title lost agent purple")
	end
	if not resetParts.Desc.TextColor3 or not (math.abs(resetParts.Desc.TextColor3.R - (108 / 255)) < 0.02 and math.abs(resetParts.Desc.TextColor3.G - (101 / 255)) < 0.02 and math.abs(resetParts.Desc.TextColor3.B - (87 / 255)) < 0.02) then
		error("Reset Agent OFF desc must use muted state color")
	end
	local lastResetToast
	for _, n in ipairs(env.WINDUI_MOCK.notifies) do
		if n.Content == "AGENT RESET" then
			lastResetToast = n
		end
	end
	if not lastResetToast then
		error("AGENT RESET toast missing")
	end
	if not tostring(lastResetToast.Title):find("Agent", 1, true) or lastResetToast.Icon ~= "bot" or (tonumber(lastResetToast.Duration) or 0) < 3 then
		error("AGENT RESET toast not styled as agent toast: " .. tostring(lastResetToast.Title) .. " / " .. tostring(lastResetToast.Icon))
	end
	env.UI.notify("AGENT  hold  ·  ping 240 ms", true)
	local actToast = env.WINDUI_MOCK.notifies[#env.WINDUI_MOCK.notifies]
	if not actToast or actToast.Content ~= "AGENT  hold  ·  ping 240 ms" or not tostring(actToast.Title):find("Agent", 1, true) or actToast.Icon ~= "bot" then
		error("AGENT action toast not styled: " .. tostring(actToast and actToast.Content))
	end
	env.UI.notify("PLAIN NOTICE", true)
	local plainToast = env.WINDUI_MOCK.notifies[#env.WINDUI_MOCK.notifies]
	if not plainToast or plainToast.Icon ~= "check" or plainToast.Title ~= "Sidestrike Wraith" then
		error("Plain toast styling changed")
	end
	local tuneTab = env.WINDUI_MOCK.window.tabs[4]
	local accentDrop
	for _, e in ipairs(tuneTab.elements) do
		if e.__type == "Dropdown" and e.opts.Title == "Accent" then
			accentDrop = e
		end
	end
	if not accentDrop then
		error("Accent dropdown missing")
	end
	accentDrop.opts.Callback("Orange")
	local th = env.WINDUI_MOCK.themes.Wraith
	if not (th and th.Accent and th.Accent.R == 1 and th.Accent.G < 0.5) then
		error("accent theme not updated")
	end
	local gameSetPara
	for _, e in ipairs(tuneTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Game settings" then
			gameSetPara = e
		end
	end
	if not gameSetPara or gameSetPara.opts.Desc ~= "No game settings yet" then
		error("Game settings paragraph: " .. tostring(gameSetPara and gameSetPara.opts.Desc))
	end
	env.UI.setGameSettings("Camera auto  ·  Zoom 1.0")
	if gameSetPara.opts.Desc ~= "Camera auto  ·  Zoom 1.0" then
		error("Game settings setter: " .. tostring(gameSetPara.opts.Desc))
	end
	env.UI.setGameSettings("")
	if gameSetPara.opts.Desc ~= "No game settings yet" then
		error("Game settings reset: " .. tostring(gameSetPara.opts.Desc))
	end
	local queueTab = env.WINDUI_MOCK.window.tabs[3]
	local rotToggle
	for _, e in ipairs(queueTab.elements) do
		if e.__type == "Toggle" and e.opts.Title == "Rotate Modes" then
			rotToggle = e
		end
	end
	if not rotToggle then
		error("Rotate Modes toggle missing")
	end
	local autoPlayToggle
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[2].elements) do
		if e.__type == "Toggle" and e.opts.Title == "Auto Play" then
			autoPlayToggle = e
		end
	end
	if not autoPlayToggle or autoPlayToggle.opts.Desc ~= "Drives to the ball and shoots. On by default." then
		error("Auto Play desc: " .. tostring(autoPlayToggle and autoPlayToggle.opts.Desc))
	end
	local homeGitHub
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[1].elements) do
		if e.__type == "Button" and e.opts.Title == "GitHub" then
			homeGitHub = e
		end
	end
	if not homeGitHub or homeGitHub.opts.Desc ~= "Copy the repo link to the clipboard." then
		error("Home GitHub desc: " .. tostring(homeGitHub and homeGitHub.opts.Desc))
	end
	local rankedPara
	for _, e in ipairs(queueTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Ranked ranks" then
			rankedPara = e
		end
	end
	if not rankedPara or not tostring(rankedPara.opts.Desc):find("1V1 APEX I", 1, true) then
		error("Ranked ranks paragraph missing")
	end
	local weekBtn
	for _, e in ipairs(statsTab.elements) do
		if e.__type == "Button" and e.opts.Title == "Copy Week Report" then
			weekBtn = e
		end
	end
	if not weekBtn then
		error("Copy Week Report button missing")
	end
	local progBtn
	for _, e in ipairs(statsTab.elements) do
		if e.__type == "Button" and e.opts.Title == "Copy Progress" then
			progBtn = e
		end
	end
	if not progBtn then
		error("Copy Progress button missing")
	end
	local copyStatsBtn
	for _, e in ipairs(statsTab.elements) do
		if e.__type == "Button" and e.opts.Title == "Copy Stats" then
			copyStatsBtn = e
		end
	end
	if not copyStatsBtn then
		error("Copy Stats button missing")
	end
	env._clip = nil
	env._otTxt = "OVERTIME  2W 1L  ·  3 games"
	env.state.lastCoachTxt = "COACH W 3-1  goals 2\nTIP  keep this preset"
	copyStatsBtn.opts.Callback()
	local clipStats = tostring(env._clip or "")
	if not clipStats:find("SETUP  profile SAFE", 1, true) then
		error("Copy Stats SETUP line: " .. clipStats)
	end
	if not clipStats:find("WARMUP  WARMUP DONE  2m30s", 1, true) then
		error("Copy Stats WARMUP line: " .. clipStats)
	end
	if not clipStats:find("COACH  COACH W 3-1  goals 2  |  TIP  keep this preset", 1, true) then
		error("Copy Stats COACH line: " .. clipStats)
	end
	if not clipStats:find("SESSION  W 0  L 0", 1, true) then
		error("Copy Stats SESSION line: " .. clipStats)
	end
	if not clipStats:find("TILT  guard off  loss run 0  paused 0:00  tilts 0  ·  total 5", 1, true) then
		error("Copy Stats TILT line: " .. clipStats)
	end
	if not clipStats:find("Agent: OFF  ·  turn on in Toggles", 1, true) then
		error("Copy Stats AGENT line: " .. clipStats)
	end
	if not clipStats:find("REACTION  avg 120 ms  ·  last 100 ms  ·  log 100  120", 1, true) then
		error("Copy Stats REACTION line: " .. clipStats)
	end
	if not clipStats:find("SPEED  best 96 km/h  ·  last 61 km/h  ·  Rocket Shot done  ·  Thunderbolt done  ·  Sound Barrier 0/1", 1, true) then
		error("Copy Stats SPEED line: " .. clipStats)
	end
	if not clipStats:find("HISTORY  L 1-2  G0 S1 ST1 A1  |  W 3-1  G2 S1 ST3 +18", 1, true) then
		error("Copy Stats HISTORY line: " .. clipStats)
	end
	if not clipStats:find("BEST WIN  3-1  ·  +2  ·  G2 S1", 1, true) then
		error("Copy Stats BEST WIN line: " .. clipStats)
	end
	if not clipStats:find("RANK BADGES  Nitro Rank done  ·  Velocity Rank done  ·  Overdrive Rank 0/1  ·  Hyperdrive Rank 0/1", 1, true) then
		error("Copy Stats RANK BADGES line: " .. clipStats)
	end
	if not clipStats:find("STARTER BADGES  Welcome done", 1, true) then
		error("Copy Stats STARTER BADGES line: " .. clipStats)
	end
	if not clipStats:find("OVERTIME  2W 1L  ·  3 games", 1, true) then
		error("Copy Stats OVERTIME line: " .. clipStats)
	end
	env._otTxt = ""
	local copyBadgesBtn
	for _, e in ipairs(statsTab.elements) do
		if e.__type == "Button" and e.opts.Title == "Copy Badges" then copyBadgesBtn = e end
	end
	if not copyBadgesBtn then
		error("Copy Badges button missing")
	end
	env._otTxt = "OVERTIME  2W 1L  ·  3 games"
	env._clip = nil
	copyBadgesBtn.opts.Callback()
	local clipBadges = tostring(env._clip or "")
	if not clipBadges:find("STARTER BADGES  Welcome done", 1, true) then
		error("Copy Badges starter line: " .. clipBadges)
	end
	if not clipBadges:find("RANK BADGES  Nitro Rank done", 1, true) then
		error("Copy Badges rank line: " .. clipBadges)
	end
	if not clipBadges:find("SPEED  best 96 km/h", 1, true) then
		error("Copy Badges speed line: " .. clipBadges)
	end
	if not clipBadges:find("OVERTIME  2W 1L  ·  3 games", 1, true) then
		error("Copy Badges overtime line: " .. clipBadges)
	end
	env._otTxt = ""
	env._clip = nil
	progBtn.opts.Callback()
	local clipProg = tostring(env._clip or "")
	if not clipProg:find("STARTER BADGES  Welcome done", 1, true) then
		error("Copy Progress starter line: " .. clipProg)
	end
	if not clipProg:find("RANK BADGES  Nitro Rank done  ·  Velocity Rank done", 1, true) then
		error("Copy Progress rank badges line: " .. clipProg)
	end
	local trainTab = env.WINDUI_MOCK.window.tabs[5]
	local resetShotBtn
	for _, e in ipairs(trainTab.elements) do
		if e.__type == "Button" and e.opts.Title == "Reset Shot Stats" then
			resetShotBtn = e
		end
	end
	if not resetShotBtn then
		error("Reset Shot Stats button missing")
	end
	env.Stats.data.shots = { ["FLIP SHOT"] = { a = 5, h = 3, best = 2 } }
	env.state.shot.streak = 2
	resetShotBtn.opts.Callback()
	if env.Stats.data.shots ~= nil then
		error("Reset Shot Stats did not clear shots")
	end
	if env.state.shot.streak ~= 0 then
		error("Reset Shot Stats did not clear streak: " .. tostring(env.state.shot.streak))
	end
	local shotListPara
	for _, e in ipairs(trainTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Shot list" then
			shotListPara = e
		end
	end
	if not shotListPara or shotListPara.opts.Desc ~= "FLIP SHOT 0/0  ·  DASH 0/0" then
		error("Shot list after reset: " .. tostring(shotListPara and shotListPara.opts.Desc))
	end
	local copySetupBtn
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[2].elements) do
		if e.__type == "Button" and e.opts.Title == "Copy Setup" then
			copySetupBtn = e
		end
	end
	if not copySetupBtn then
		error("Copy Setup button missing")
	end
	env._clip = nil
	copySetupBtn.opts.Callback()
	if tostring(env._clip or "") ~= "profile SAFE  rank SAFE  brain off  humanizer off  kickoff AUTO  autoQueue off  groundOnly off  defenseOnly off" then
		error("Copy Setup clip: " .. tostring(env._clip))
	end
	local homeTab = env.WINDUI_MOCK.window.tabs[1]
	local homeProgBar
	for _, e in ipairs(homeTab.elements) do
		if e.__type == "ProgressBar" and tostring(e.opts.Title or ""):find("Level", 1, true) == 1 then
			homeProgBar = e
		end
	end
	if not homeProgBar then
		error("Home progress bar missing")
	end
	if not tostring(homeProgBar.opts.Title):find("XP Boost", 1, true) then
		error("Progress title missing XP Boost: " .. tostring(homeProgBar.opts.Title))
	end
	if not tostring(homeProgBar.opts.Desc):find("Toolboxes 3", 1, true) then
		error("Progress desc missing Toolboxes: " .. tostring(homeProgBar.opts.Desc))
	end
	if not tostring(homeProgBar.opts.Desc):find("Pass Tier 8 Premium", 1, true) then
		error("Progress desc missing Premium: " .. tostring(homeProgBar.opts.Desc))
	end
	local earnPara
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[7].elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Earnings" then
			earnPara = e
		end
	end
	if not earnPara or not tostring(earnPara.opts.Desc):find("Drops: Toolboxes 2", 1, true) then
		error("Earnings drops line missing")
	end
	env._otTxt = "OVERTIME  2W 1L  ·  3 games"
	env.UI.updateStats({ vals = { "2", "3", "40%", "0", "5", "6", "1.2", "7" }, hist = {}, all = "ALL 2", rank = "-", matches = env.Stats.data.matches })
	local winBarEl
	for _, e in ipairs(statsT0.elements) do
		if e.__type == "ProgressBar" and e.opts.Title == "Win rate" then winBarEl = e end
	end
	if not winBarEl or not tostring(winBarEl.opts.Desc):find("OVERTIME  2W 1L  ·  3 games", 1, true) then
		error("Win rate bar overtime line: " .. tostring(winBarEl and winBarEl.opts.Desc))
	end
	env._otTxt = ""
	local homeProfilePara
	for _, e in ipairs(homeTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Game profile" then
			homeProfilePara = e
		end
	end
	if not homeProfilePara then
		error("Game profile paragraph missing")
	end
	if not tostring(homeProfilePara.opts.Desc):find("Win streak", 1, true) or not tostring(homeProfilePara.opts.Desc):find("matches", 1, true) then
		error("Game profile desc: " .. tostring(homeProfilePara.opts.Desc))
	end
	if not tostring(homeProfilePara.opts.Desc):find("Win streak 4", 1, true) or not tostring(homeProfilePara.opts.Desc):find("49 matches", 1, true) then
		error("Game profile did not update: " .. tostring(homeProfilePara.opts.Desc))
	end
	if not tostring(homeProfilePara.opts.Desc):find("121 goals", 1, true) or not tostring(homeProfilePara.opts.Desc):find("211 shots", 1, true) then
		error("Game profile stats missing: " .. tostring(homeProfilePara.opts.Desc))
	end
	if not tostring(homeProfilePara.opts.Desc):find("31 wins (63%)", 1, true) then
		error("Game profile win rate missing: " .. tostring(homeProfilePara.opts.Desc))
	end
	local homeServerPara
	for _, e in ipairs(homeTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Server" then
			homeServerPara = e
		end
	end
	if not homeServerPara then
		error("Server paragraph missing")
	end
	if not tostring(homeServerPara.opts.Desc):find("Jitter 18 ms", 1, true) then
		error("Server jitter missing: " .. tostring(homeServerPara.opts.Desc))
	end
	if not tostring(homeServerPara.opts.Desc):find("Ping 42 ms  ·  Jitter 18 ms", 1, true) then
		error("Server ping missing: " .. tostring(homeServerPara.opts.Desc))
	end
	env.ClientState.netLive = true
	env.ClientState.netRtt = 0.32
	env.UI.setPing(42, 60, 58, 18)
	if not tostring(homeServerPara.opts.Desc):find("Ping 320 ms  ·  Too high to play", 1, true) then
		error("Server ping warning missing: " .. tostring(homeServerPara.opts.Desc))
	end
	env.ClientState.netLive = false
	env.ClientState.netRtt = nil
	env.UI.setPing(42, 60, 58, 18)
	if not tostring(homeServerPara.opts.Desc):find("Ping 42 ms  ·  Jitter 18 ms", 1, true) then
		error("Server ping reset missing: " .. tostring(homeServerPara.opts.Desc))
	end
	if not tostring(homeServerPara.opts.Desc):find("Interp 85 ms", 1, true) then
		error("Server interp missing: " .. tostring(homeServerPara.opts.Desc))
	end
	local homeYouPara
	for _, e in ipairs(homeTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "TESTER" then
			homeYouPara = e
		end
	end
	if not homeYouPara then
		error("You paragraph missing")
	end
	if not tostring(homeYouPara.opts.Desc):find("Map HOOPS", 1, true) then
		error("You map missing: " .. tostring(homeYouPara.opts.Desc))
	end
	env.ClientState.session = { phase = "match", mode = "volleyball" }
	env.UI.updateStats({ vals = { "2", "3", "40%", "0", "5", "6", "1.2", "7" }, hist = {}, all = "ALL 2", rank = "-", matches = { { w = 1, d = 0, my = 3, op = 2, g = 2, s = 1, a = 1, st = 3, ot = 1, dur = 272, t = 3 } } })
	if not tostring(homeYouPara.opts.Desc):find("Mode VOLLEYBALL", 1, true) then
		error("You live mode missing: " .. tostring(homeYouPara.opts.Desc))
	end
	env.ClientState.session = nil
	env.UI.updateStats({ vals = { "2", "3", "40%", "0", "5", "6", "1.2", "7" }, hist = {}, all = "ALL 2", rank = "-", matches = { { w = 1, d = 0, my = 3, op = 2, g = 2, s = 1, a = 1, st = 3, ot = 1, dur = 272, t = 3 } } })
	if not tostring(homeYouPara.opts.Desc):find("Mode SOCCAR", 1, true) then
		error("You queued mode missing: " .. tostring(homeYouPara.opts.Desc))
	end
	local mutPara
	for _, e in ipairs(homeTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Mutators" then
			mutPara = e
		end
	end
	if not mutPara or mutPara.opts.Desc ~= "Standard rules" then
		error("Mutators paragraph: " .. tostring(mutPara and mutPara.opts.Desc))
	end
	env.UI.setMutators("Gravity 0.5  ·  Car 1.2")
	if mutPara.opts.Desc ~= "Gravity 0.5  ·  Car 1.2" then
		error("Mutators setter: " .. tostring(mutPara.opts.Desc))
	end
	env.UI.setMutators("")
	if mutPara.opts.Desc ~= "Standard rules" then
		error("Mutators reset: " .. tostring(mutPara.opts.Desc))
	end
	local freePara
	for _, e in ipairs(homeTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Freeplay" then
			freePara = e
		end
	end
	if not freePara or freePara.opts.Desc ~= "Not in freeplay" then
		error("Freeplay paragraph: " .. tostring(freePara and freePara.opts.Desc))
	end
	env.UI.setFreeplay("Freeplay  ·  Infinite boost  ·  Goals on  ·  No clock  ·  No score")
	if freePara.opts.Desc ~= "Freeplay  ·  Infinite boost  ·  Goals on  ·  No clock  ·  No score" then
		error("Freeplay setter: " .. tostring(freePara.opts.Desc))
	end
	env.UI.setFreeplay("")
	if freePara.opts.Desc ~= "Not in freeplay" then
		error("Freeplay reset: " .. tostring(freePara.opts.Desc))
	end
	local modesPara
	for _, e in ipairs(statsTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Mode records" then
			modesPara = e
		end
	end
	if not modesPara or not tostring(modesPara.opts.Desc):find("SOCCAR 5W 3L", 1, true) then
		error("Mode records desc: " .. tostring(modesPara and modesPara.opts.Desc))
	end
	local actsPara
	for _, e in ipairs(statsTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Action stats" then
			actsPara = e
		end
	end
	if not actsPara or not tostring(actsPara.opts.Desc):find("Shots 12", 1, true) or not tostring(actsPara.opts.Desc):find("Power shots 2", 1, true) then
		error("Action stats desc: " .. tostring(actsPara and actsPara.opts.Desc))
	end
	local histPara
	for _, e in ipairs(statsTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Match history" then
			histPara = e
		end
	end
	if not histPara or not tostring(histPara.opts.Desc):find("OT  ·  4:32", 1, true) then
		error("Match history overtime: " .. tostring(histPara and histPara.opts.Desc))
	end
	local histFirst = string.match(tostring(histPara.opts.Desc), "^([^\n]*)")
	if histFirst ~= "W 3-2  OT  ·  4:32  G2 S1 ST3 A1" then
		error("Match history first line: " .. tostring(histFirst))
	end
	local reactPara
	for _, e in ipairs(statsTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Reaction time" then
			reactPara = e
		end
	end
	if not reactPara or reactPara.opts.Desc ~= "avg 120 ms  ·  last 100 ms  ·  log 100  120" then
		error("Reaction time desc: " .. tostring(reactPara and reactPara.opts.Desc))
	end
	local sessionsPara
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[7].elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Recent sessions" then
			sessionsPara = e
		end
	end
	if not sessionsPara or not tostring(sessionsPara.opts.Desc):find("W 3  L 1", 1, true) then
		error("Recent sessions desc: " .. tostring(sessionsPara and sessionsPara.opts.Desc))
	end
	local copySessBtn
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[7].elements) do
		if e.__type == "Button" and e.opts.Title == "Copy Session" then
			copySessBtn = e
		end
	end
	if not copySessBtn then
		error("Copy Session button missing")
	end
	local tiltToggle
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[2].elements) do
		if e.__type == "Toggle" and e.opts.Title == "Tilt Guard" then
			tiltToggle = e
		end
	end
	if not tiltToggle then
		error("Tilt Guard toggle missing")
	end
	env.UI.setTilt("Queue paused 9:30. Losses in a row: 3.")
	if tiltToggle.opts.Desc ~= "Queue paused 9:30. Losses in a row: 3." then
		error("Tilt Guard desc: " .. tostring(tiltToggle.opts.Desc))
	end
	local setupPara
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[2].elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Setup" then
			setupPara = e
		end
	end
	if not setupPara or not tostring(setupPara.opts.Desc):find("Auto Queue OFF", 1, true) then
		error("Setup desc: " .. tostring(setupPara and setupPara.opts.Desc))
	end
	if not tostring(setupPara.opts.Desc):find("Ground Only OFF  ·  Defense Only OFF", 1, true) then
		error("Setup desc ground/defense: " .. tostring(setupPara.opts.Desc))
	end
	local sessPara
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[1].elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Session" then
			sessPara = e
		end
	end
	if not sessPara then
		error("Home Session paragraph missing")
	end
	env.UI.setSession("W 2  L 1  ·  goals 3  ·  saves 2  ·  stalls 4  ·  landings 4/5  ·  tilts 1  ·  12 min")
	if sessPara.opts.Desc ~= "W 2  L 1  ·  goals 3  ·  saves 2  ·  stalls 4  ·  landings 4/5  ·  tilts 1  ·  12 min" then
		error("Home Session desc: " .. tostring(sessPara.opts.Desc))
	end
	local agentPara
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[1].elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Agent" then
			agentPara = e
		end
	end
	if not agentPara then
		error("Home Agent paragraph missing")
	end
	if agentPara.opts.Desc ~= "Agent: OFF  ·  turn on in Toggles" then
		error("Home Agent initial desc: " .. tostring(agentPara.opts.Desc))
	end
	local agentTag = agentPara.opts.Tags and agentPara.opts.Tags[1]
	if not agentTag or agentTag.Title ~= "AGENT" or not isAgentPurple(agentTag.Color) then
		error("Home Agent card missing agent purple tag")
	end
	local homeParts = agentPara.ParagraphFrame and agentPara.ParagraphFrame.UIElements
	if not homeParts or not isAgentPurple(homeParts.Title.TextColor3) then
		error("Home Agent title must use agent purple")
	end
	if not homeParts.Desc.TextColor3 or not (math.abs(homeParts.Desc.TextColor3.R - (108 / 255)) < 0.02 and math.abs(homeParts.Desc.TextColor3.G - (101 / 255)) < 0.02 and math.abs(homeParts.Desc.TextColor3.B - (87 / 255)) < 0.02) then
		error("Home Agent OFF desc must use muted state color")
	end
	env.UI.setAgent("Agent: ON  ·  last: profile Safe  ·  why: all normal  ·  decisions 2  ·  wins 2 (100%)")
	if agentPara.opts.Desc ~= "Agent: ON  ·  last: profile Safe  ·  why: all normal  ·  decisions 2  ·  wins 2 (100%)" then
		error("Home Agent desc: " .. tostring(agentPara.opts.Desc))
	end
	if not isAgentPurple(homeParts.Desc.TextColor3) then
		error("Home Agent ON desc must use agent purple")
	end
	local agentToggle
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[2].elements) do
		if e.__type == "Toggle" and e.opts.Title == "Agent" then
			agentToggle = e
		end
	end
	if not agentToggle then
		error("Agent toggle missing")
	end
	if env.CONFIG.agent ~= false then
		error("Agent toggle must default off")
	end
	local toggleTag = agentToggle.opts.Tags and agentToggle.opts.Tags[1]
	if not toggleTag or toggleTag.Title ~= "AGENT" or not isAgentPurple(toggleTag.Color) then
		error("Agent toggle missing agent purple tag")
	end
	agentToggle:Set(true)
	if env.CONFIG.agent ~= true or not isAgentPurple(homeParts.Desc.TextColor3) then
		error("Agent toggle ON must paint Home Agent card purple")
	end
	agentToggle:Set(false)
	if env.CONFIG.agent ~= false or isAgentPurple(homeParts.Desc.TextColor3) then
		error("Agent toggle OFF must return Home Agent desc to muted")
	end
	local newSessBtn
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[7].elements) do
		if e.__type == "Button" and e.opts.Title == "New Session" then
			newSessBtn = e
		end
	end
	if not newSessBtn then
		error("New Session button missing")
	end
	env.state.session.stalls = 4
	env.Stats.sessionW = 3
	env.Stats.sessionL = 1
	newSessBtn.opts.Callback()
	if not env._savedSession or env._savedSession.stalls ~= 4 then
		error("New Session did not save the old session")
	end
	if not env.state.session or env.state.session.stalls ~= 0 or env.state.session.startedAt ~= 123 then
		error("New Session did not start a new session")
	end
	if env.Stats.sessionW ~= 0 or env.Stats.sessionL ~= 0 then
		error("New Session did not clear session W/L: " .. tostring(env.Stats.sessionW) .. "/" .. tostring(env.Stats.sessionL))
	end
	local queueStatusPara
	for _, e in ipairs(env.WINDUI_MOCK.window.tabs[3].elements) do
		if e.__type == "Paragraph" and e.opts.Title == "Queue status" then
			queueStatusPara = e
		end
	end
	if not queueStatusPara then
		error("Queue status paragraph missing")
	end
	if not tostring(queueStatusPara.opts.Desc):find("Not in queue", 1, true) then
		error("Queue status initial text: " .. tostring(queueStatusPara.opts.Desc))
	end
	env.UI.setQueueStatus("SOCCAR 2V2  ·  0:12  ·  3 waiting on this server  ·  starts in 8s")
	if queueStatusPara.opts.Desc ~= "SOCCAR 2V2  ·  0:12  ·  3 waiting on this server  ·  starts in 8s" then
		error("Queue status setter failed: " .. tostring(queueStatusPara.opts.Desc))
	end
	local queueParts = queueStatusPara.ParagraphFrame and queueStatusPara.ParagraphFrame.UIElements
	if not queueParts then
		error("Queue status paragraph has no frame parts")
	end
	if isAgentPurple(queueParts.Title.TextColor3) or not (queueParts.Title.TextColor3 and math.abs(queueParts.Title.TextColor3.R - (25 / 255)) < 0.02 and math.abs(queueParts.Title.TextColor3.G - (23 / 255)) < 0.02 and math.abs(queueParts.Title.TextColor3.B - (18 / 255)) < 0.02) then
		error("Queue status normal title must use text color")
	end
	if not queueParts.Desc.TextColor3 or not (math.abs(queueParts.Desc.TextColor3.R - (108 / 255)) < 0.02 and math.abs(queueParts.Desc.TextColor3.G - (101 / 255)) < 0.02 and math.abs(queueParts.Desc.TextColor3.B - (87 / 255)) < 0.02) then
		error("Queue status normal desc must use muted state color")
	end
	env.UI.setQueueStatus("SOCCAR 2V2  ·  0:12  ·  3 waiting on this server  ·  starts in 8s\n12 playing  ·  AGENT HOLD 1:30")
	if queueStatusPara.opts.Desc ~= "SOCCAR 2V2  ·  0:12  ·  3 waiting on this server  ·  starts in 8s\n12 playing  ·  AGENT HOLD 1:30" then
		error("Queue status HOLD desc changed: " .. tostring(queueStatusPara.opts.Desc))
	end
	if not isAgentPurple(queueParts.Title.TextColor3) or not isAgentPurple(queueParts.Desc.TextColor3) then
		error("Queue AGENT HOLD strip must use agent purple")
	end
	env.UI.setQueueStatus("SOCCAR 2V2  ·  0:12  ·  3 waiting on this server  ·  starts in 8s")
	if isAgentPurple(queueParts.Title.TextColor3) or isAgentPurple(queueParts.Desc.TextColor3) then
		error("Queue status must clear agent purple after AGENT HOLD ends")
	end
	local homeLivePara
	for _, e in ipairs(homeTab.elements) do
		if e.__type == "Paragraph" and e.opts.Title == "LOBBY" then
			homeLivePara = e
		end
	end
	if not homeLivePara then
		error("Home Live paragraph missing")
	end
	env.UI.setStatus("QUEUE")
	env.UI.setQueueStatus("SOCCAR 2V2  ·  0:12  ·  3 waiting on this server  ·  starts in 8s\n12 playing")
	if homeLivePara.opts.Title ~= "QUEUE" then
		error("Live title not QUEUE: " .. tostring(homeLivePara.opts.Title))
	end
	if not tostring(homeLivePara.opts.Desc):find("SOCCAR 2V2  ·  0:12", 1, true) then
		error("Live desc missing queue line: " .. tostring(homeLivePara.opts.Desc))
	end
	if tostring(homeLivePara.opts.Desc):find("IDLE", 1, true) then
		error("Live desc still shows IDLE while queueing")
	end
	env.UI.setStatus("LOBBY")
	if not tostring(homeLivePara.opts.Desc):find("ATTACK", 1, true) or tostring(homeLivePara.opts.Desc):find("SOCCAR 2V2", 1, true) then
		error("Live desc did not return to the action: " .. tostring(homeLivePara.opts.Desc))
	end
	env.UI.setStatus("MATCH  2 - 1  1:12")
	if not tostring(homeLivePara.opts.Desc):find("ATTACK", 1, true) then
		error("Live desc missing action with clock in title: " .. tostring(homeLivePara.opts.Desc))
	end
	if tostring(homeLivePara.opts.Desc):find("1:12", 1, true) then
		error("Live desc repeats the clock from the title: " .. tostring(homeLivePara.opts.Desc))
	end
	env.UI.setStatus("KICKOFF  4  ·  0 - 0")
	if not tostring(homeLivePara.opts.Desc):find("1:12", 1, true) then
		error("Live desc missing clock when title has none: " .. tostring(homeLivePara.opts.Desc))
	end
	env.UI.setStatus("LOBBY")
	local homeModeDrop
	for _, e in ipairs(homeTab.elements) do
		if e.__type == "Dropdown" and e.opts.Title == "Game Mode" then
			homeModeDrop = e
		end
	end
	if not homeModeDrop then
		error("Home Game Mode dropdown missing")
	end
	local queueModeDrop, sizeDrop, typeDrop
	for _, e in ipairs(queueTab.elements) do
		if e.__type == "Dropdown" then
			if e.opts.Title == "Mode" then
				queueModeDrop = e
			elseif e.opts.Title == "Team Size" then
				sizeDrop = e
			elseif e.opts.Title == "Type" then
				typeDrop = e
			end
		end
	end
	if not (queueModeDrop and sizeDrop and typeDrop) then
		error("Queue dropdowns missing")
	end
	if #sizeDrop.opts.Values ~= 3 then
		error("Team Size values for soccar: " .. tostring(#sizeDrop.opts.Values))
	end
	env.CONFIG.queueSize = 3
	queueModeDrop.opts.Callback("hoops")
	if env.CONFIG.queueMode ~= "hoops" or env.CONFIG.queueSize ~= 2 then
		error("mode change did not clamp size: " .. tostring(env.CONFIG.queueMode) .. " " .. tostring(env.CONFIG.queueSize))
	end
	if #sizeDrop.opts.Values ~= 2 or sizeDrop.opts.Values[1] ~= "1" or sizeDrop.opts.Values[2] ~= "2" then
		error("Team Size values not refreshed for hoops")
	end
	if sizeDrop.Value ~= "2" then
		error("Team Size value not synced: " .. tostring(sizeDrop.Value))
	end
	if homeModeDrop.Value ~= "hoops" then
		error("Home mode dropdown not synced: " .. tostring(homeModeDrop.Value))
	end
	local sawSize = false
	for _, n in ipairs(env.WINDUI_MOCK.notifies) do
		if n.Content == "TEAM SIZE 2" then
			sawSize = true
		end
	end
	if not sawSize then
		error("TEAM SIZE toast missing")
	end
	homeModeDrop.opts.Callback("soccar")
	if env.CONFIG.queueMode ~= "soccar" or #sizeDrop.opts.Values ~= 3 then
		error("Home mode change did not restore soccar sizes")
	end
	env.CONFIG.queueSize = 3
	typeDrop.opts.Callback("ranked")
	if env.CONFIG.queueType ~= "ranked" or #sizeDrop.opts.Values ~= 3 or env.CONFIG.queueSize ~= 3 then
		error("ranked type did not use soccar sizes")
	end
	queueModeDrop.opts.Callback("hoops")
	if env.CONFIG.queueSize ~= 3 or #sizeDrop.opts.Values ~= 3 then
		error("ranked mode change should keep soccar sizes")
	end
	typeDrop.opts.Callback("casual")
	if #sizeDrop.opts.Values ~= 2 or env.CONFIG.queueSize ~= 2 then
		error("casual type did not clamp hoops size")
	end
	env.CONFIG.queueSize = 2
	queueModeDrop.opts.Callback("snowday")
	if env.CONFIG.queueMode ~= "soccar" then
		error("retired mode not sanitized")
	end
	env.UI.destroy()
end)
if not ok2 then
	print("FAIL setters: " .. tostring(err2))
	error("FAIL", 0)
end
local W = env.WINDUI_MOCK
if not W.themes.Wraith then
	print("FAIL: Wraith theme not added")
	error("FAIL", 0)
end
if W.theme ~= "Wraith" then
	print("FAIL: theme not set")
	error("FAIL", 0)
end
if not W.window or #W.window.tabs ~= 7 then
	print("FAIL: window tabs: " .. tostring(W.window and #W.window.tabs))
	error("FAIL", 0)
end
if #W.notifies == 0 then
	print("FAIL: no notifications sent")
	error("FAIL", 0)
end
if not W.window.destroyed then
	print("FAIL: window not destroyed on unload")
	error("FAIL", 0)
end
if not W.window.tag then
	print("FAIL: version tag not set")
	error("FAIL", 0)
end
if W.window.uiScale ~= 1 then
	print("FAIL: ui scale not set: " .. tostring(W.window.uiScale))
	error("FAIL", 0)
end
local pbCount = 0
for _, tb in ipairs(W.window.tabs) do
	for _, e in ipairs(tb.elements) do
		if e.__type == "ProgressBar" then
			pbCount = pbCount + 1
		end
	end
end
if pbCount ~= 5 then
	print("FAIL: progress bars: " .. tostring(pbCount))
	error("FAIL", 0)
end
local barHolder2
for _, k in ipairs(rawget(hud, "_children") or {}) do
	if k.Name == "AccentBar" then barHolder2 = k end
end
if not (barHolder2 and isCol(barHolder2.BackgroundColor3, "#FF7A3D")) then
	print("FAIL: mini HUD accent block did not follow the accent change")
	error("FAIL", 0)
end
local streakLbl
for _, k in ipairs(rawget(hud, "_children") or {}) do
	if k.ClassName == "TextLabel" and isCol(k.TextColor3, "#FF7A3D") then streakLbl = k end
end
if not streakLbl then
	print("FAIL: mini HUD streak did not follow the accent change")
	error("FAIL", 0)
end
local shortDur, longDur, capDur
for _, n in ipairs(W.notifies) do
	if n.Content == "HI" then shortDur = n.Duration end
	if n.Content == "FORFEIT VOTE  1/2  ·  leaving counts as a loss  ·  open the menu to vote" then longDur = n.Duration end
	if n.Content == string.rep("x", 200) then capDur = n.Duration end
end
if not (nearv(shortDur, 2.2) and longDur and longDur > 3.0 and longDur <= 4.2 and nearv(capDur, 4.2)) then
	print("FAIL: toast durations: " .. tostring(shortDur) .. " / " .. tostring(longDur) .. " / " .. tostring(capDur))
	error("FAIL", 0)
end
env.WINDUI_FAIL = true
env.UI = nil
env._clearMade()
env.CONFIG.accent = "Blue"
local ok3, err3 = pcall(RUN)
if not ok3 then
	print("FAIL fallback: " .. tostring(err3))
	error("FAIL", 0)
end
if type(env.UI) ~= "table" or env.UI.fallback ~= true then
	print("FAIL: fallback UI not created")
	error("FAIL", 0)
end
local fgui = findMade(function(o) return o.ClassName == "ScreenGui" and o.Name == "SidestrikeWraith" end)
local card = fgui and firstKid(fgui, function(k) return k.Name == "FallbackCard" end)
if not card then
	print("FAIL: fallback card missing")
	error("FAIL", 0)
end
if not isCol(card.BackgroundColor3, "#F3EEE3") then
	print("FAIL: fallback card is not paper")
	error("FAIL", 0)
end
local cardCorner = firstKid(card, function(k) return k.ClassName == "UICorner" end)
if not (cardCorner and type(cardCorner.CornerRadius) == "table" and cardCorner.CornerRadius[2] == 0) then
	print("FAIL: fallback card corner radius")
	error("FAIL", 0)
end
local cardStroke = firstKid(card, function(k) return k.ClassName == "UIStroke" end)
if not (cardStroke and isCol(cardStroke.Color, "#191712")) then
	print("FAIL: fallback card outline is not ink")
	error("FAIL", 0)
end
local cardBar
for _, k in ipairs(rawget(card, "_children") or {}) do
	if k.Name == "AccentBar" then cardBar = k end
end
if not (cardBar and isCol(cardBar.BackgroundColor3, "#4D9FFF")) then
	print("FAIL: fallback accent block")
	error("FAIL", 0)
end
local cardGrad = findGrad(card, "AccentBar")
if cardGrad then
	print("FAIL: fallback accent bar still has a gradient")
	error("FAIL", 0)
end
local cardTile
for _, k in ipairs(rawget(card, "_children") or {}) do
	if k.Name == "BrandTile" then cardTile = k end
end
if not (cardTile and isCol(cardTile.BackgroundColor3, "#191712")) then
	print("FAIL: fallback brand tile is not ink")
	error("FAIL", 0)
end
local unloadBtn = firstKid(card, function(k) return k.ClassName == "TextButton" end)
if not (unloadBtn and unloadBtn.Text == "UNLOAD" and isCol(unloadBtn.BackgroundColor3, "#C63A1F")) then
	print("FAIL: fallback UNLOAD button")
	error("FAIL", 0)
end
local noteLbl = firstKid(card, function(k) return k.ClassName == "TextLabel" and tostring(k.Text):find("UI library failed to load", 1, true) ~= nil end)
if not (noteLbl and isCol(noteLbl.TextColor3, "#6C6557")) then
	print("FAIL: fallback note label")
	error("FAIL", 0)
end
local toastLbl = firstKid(card, function(k) return k.Name == "ToastLine" end)
if not (toastLbl and toastLbl.Text == "") then
	print("FAIL: fallback toast line missing")
	error("FAIL", 0)
end
env.UI.setStatus("MATCH")
env.UI.notify("TEST", true)
if tostring(noteLbl.Text):find("UI library failed to load", 1, true) == nil then
	print("FAIL: fallback note was overwritten by a toast")
	error("FAIL", 0)
end
if toastLbl.Text ~= "TEST" or not isCol(toastLbl.TextColor3, "#1F8A4C") then
	print("FAIL: fallback toast good: " .. tostring(toastLbl.Text))
	error("FAIL", 0)
end
env.UI.notify("bad  thing\nsecond line", false)
if toastLbl.Text ~= "bad thing second line" or not isCol(toastLbl.TextColor3, "#C63A1F") then
	print("FAIL: fallback toast bad: " .. tostring(toastLbl.Text))
	error("FAIL", 0)
end
env.UI.notify(string.rep("X", 80), true)
if #toastLbl.Text ~= 59 or string.sub(toastLbl.Text, -3) ~= "..." then
	print("FAIL: fallback toast cap: " .. tostring(#toastLbl.Text))
	error("FAIL", 0)
end
env.UI.destroy()
print("UI mount OK")
"""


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


def main():
    luau = find_luau()
    if not luau:
        print("skip: luau.exe not found (set LUAU_BIN)")
        return 0
    src = open(os.path.join(ROOT, "sidestrike.luau"), encoding="utf-8").read()
    # ACCENTS and its toast/gradient helpers live above makeUI; keep the real ones
    hi = src.index("local ACCENTS = {")
    hj = src.index("\n-- Progress from the game profile", hi)
    helper_src = src[hi:hj]
    start = src.index("local function makeUI()")
    end = src.index(
        "-- ======================= hook Controls.sample ======================="
    )
    ui = helper_src + "\n" + src[start:end]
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
