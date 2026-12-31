--[[
	Sidestrike Wraith v5.8.0
	Free auto play bot for Sidestrike Soccer (Roblox).

	- Safe by default: only Auto Play and Auto Keeper are on.
	- Turn on AI Brain for the full plan search (aerials, stalls, pinches).
	- Reads the ball path with the game's own physics to predict the bounce.
	- Auto queue with mode, size and type (casual / ranked).
	- Hand-made Wraith UI panel (match sheet) with toggles, sliders and live stats.
	- Light on the CPU: throttled loop, cached calls, zero per-frame tweens.
]]

local VERSION = "5.8.0"

-- Defaults are safe: basic auto play only. Every advanced feature starts off
-- and the user turns it on by hand. Choices are saved to disk.
local CONFIG = {
	enabled = true,
	autoPlay = true,
	autoKeeper = true,
	aimPost = false,
	autoQueue = false,
	autoQueueMax = 0,
	tiltGuard = false,
	rotateModes = false,
	aiBrain = false,
	agent = false,
	learn = false,
	humanizer = false,
	humanizerLevel = "normal",
	groundOnly = false,
	defenseOnly = false,
	reaction = 0.30,
	failRate = 0.20,
	precision = 0.85,
	mechLevel = 0,
	kickoff = "Auto",
	aggro = 0.5,
	rankPreset = "Safe",
	rankGoal = "None",
	sound = false,
	soundVolume = 0.6,
	training = false,
	shotTrainer = false,
	shot = "FLIP SHOT",
	shotAutoNext = false,
	drill = "free",
	profile = "Safe",
	stickPower = 0.85,
	stickSpeed = 0.5,
	keyAutoPlay = "LeftShift",
	keyHide = "RightShift",
	keyMini = "F2",
	keyWarmup = "F3",
	queueMode = "soccar",
	queueSize = 2,
	queueType = "casual",
	dailyGoal = 0,
	uiScale = 1,
	accent = "Blue",
}

-- Open game modes from Modes.lua: soccar, hoops, heatseeker, volleyball and
-- mutators. Snowday is retired (Christmas only). Mutators is casual only
-- (RANKED_MUTATORS is false in the game).
local MODES = { "soccar", "hoops", "heatseeker", "volleyball", "mutators" }
-- Rank names confirmed by Esteban from the Ranked 2v2 ladder:
-- Rush Legend 1700+, Apex III 1560-1699, Apex II 1440-1559, Apex I 1320-1439,
-- Hyperdrive III 1220-1319, Hyperdrive II 1120-1219. Lower tiers pending.
local LADDER = { "Unranked", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend" }
local RANK_MMR = { { "Rush Legend", 1700 }, { "Apex III", 1560 }, { "Apex II", 1440 }, { "Apex I", 1320 }, { "Hyperdrive III", 1220 }, { "Hyperdrive II", 1120 } }
local WARMUP_T = { free = 45, shots = 60, stall = 45, shot = 15 }
local WARMUP_LIST = { "FLIP SHOT", "PURPLE SHOT", "GOLD SHOT", "AERIAL" }
local RANK_PRESETS = {
	["Safe"] = { reaction = 0.30, failRate = 0.20, precision = 0.85, mechLevel = 0, aggro = 0.50, stickPower = 0.85, stickSpeed = 0.50, aimPost = false },
	["Unranked"] = { reaction = 0.30, failRate = 0.20, precision = 0.45, mechLevel = 0, aggro = 0.30, stickPower = 0.70, stickSpeed = 0.35, aimPost = false },
	["Hyperdrive II"] = { reaction = 0.24, failRate = 0.10, precision = 0.65, mechLevel = 1, aggro = 0.55, stickPower = 0.84, stickSpeed = 0.48, aimPost = true },
	["Hyperdrive III"] = { reaction = 0.22, failRate = 0.07, precision = 0.75, mechLevel = 2, aggro = 0.65, stickPower = 0.88, stickSpeed = 0.52, aimPost = true },
	["Apex I"] = { reaction = 0.19, failRate = 0.04, precision = 0.87, mechLevel = 3, aggro = 0.78, stickPower = 0.92, stickSpeed = 0.58, aimPost = true },
	["Apex II"] = { reaction = 0.18, failRate = 0.03, precision = 0.90, mechLevel = 3, aggro = 0.82, stickPower = 0.94, stickSpeed = 0.60, aimPost = true },
	["Apex III"] = { reaction = 0.17, failRate = 0.025, precision = 0.93, mechLevel = 3, aggro = 0.86, stickPower = 0.96, stickSpeed = 0.62, aimPost = true },
	["Rush Legend"] = { reaction = 0.155, failRate = 0.01, precision = 1.0, mechLevel = 3, aggro = 1.0, stickPower = 1.0, stickSpeed = 0.72, aimPost = true },
}

-- One click profiles. Each one sets a full play style.
local PROFILES = {
	["Safe"] = { aiBrain = false, aimPost = false, learn = false, humanizer = false, autoQueue = false, training = false, shotTrainer = false, shotAutoNext = false, mechLevel = 0, aggro = 0.50, autoKeeper = true, defenseOnly = false, groundOnly = false, stickPower = 0.85, stickSpeed = 0.50 },
	["Aggro"] = { aiBrain = true, aimPost = true, shotTrainer = false, shotAutoNext = false, mechLevel = 3, aggro = 1.0, autoKeeper = true, defenseOnly = false, groundOnly = false, stickPower = 1.0, stickSpeed = 0.72 },
	["Defense"] = { aiBrain = true, aimPost = true, shotTrainer = false, shotAutoNext = false, mechLevel = 2, aggro = 0.35, autoKeeper = true, defenseOnly = true, groundOnly = false, stickPower = 0.90, stickSpeed = 0.55 },
	["Farm"] = { aiBrain = true, aimPost = false, shotTrainer = false, shotAutoNext = false, mechLevel = 1, aggro = 0.60, autoKeeper = true, defenseOnly = false, groundOnly = true, stickPower = 0.90, stickSpeed = 0.55 },
}

local function applyRankPreset(name)
	local p = RANK_PRESETS[name]
	if not p then
		return
	end
	for k, v in pairs(p) do
		CONFIG[k] = v
	end
	CONFIG.rankPreset = name
end

local function applyProfile(name)
	local p = PROFILES[name]
	if not p then
		return
	end
	for k, v in pairs(p) do
		CONFIG[k] = v
	end
	CONFIG.profile = name
end

local genv = (getgenv and getgenv()) or _G
if genv.SidestrikeWraith and genv.SidestrikeWraith.stop then
	pcall(genv.SidestrikeWraith.stop)
end

local Players, ReplicatedStorage, RunService, TweenService, UserInputService
local NetStats = nil
local LocalPlayer, PlayerScripts
local World, ClientState, NetBridge, Controls

local okInit, errInit = pcall(function()
	Players = game:GetService("Players")
	ReplicatedStorage = game:GetService("ReplicatedStorage")
	RunService = game:GetService("RunService")
	TweenService = game:GetService("TweenService")
	UserInputService = game:GetService("UserInputService")
	pcall(function()
		NetStats = game:GetService("Stats")
	end)
	LocalPlayer = Players.LocalPlayer
	PlayerScripts = LocalPlayer:WaitForChild("PlayerScripts", 30)
	local ss2d = ReplicatedStorage:WaitForChild("SS2D", 30)
	World = require(ss2d:WaitForChild("World", 15))
	ClientState = require(PlayerScripts:WaitForChild("ClientState", 15))
	NetBridge = require(PlayerScripts:WaitForChild("NetBridge", 15))
	Controls = require(PlayerScripts:WaitForChild("Controls", 15))
end)

if not okInit then
	warn("[sidestrike-wraith] game not ready: " .. tostring(errInit))
	pcall(function()
		local pg = Players and Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
		if pg then
			local gui = Instance.new("ScreenGui")
			gui.Name = "SidestrikeWraithNotice"
			gui.ResetOnSpawn = false
			gui.DisplayOrder = 999
			local box = Instance.new("Frame")
			box.AnchorPoint = Vector2.new(1, 0)
			box.Position = UDim2.new(1, -18, 0, 18)
			box.Size = UDim2.new(0, 360, 0, 64)
			box.BackgroundColor3 = Color3.fromRGB(17, 21, 26)
			box.BorderSizePixel = 0
			box.Parent = gui
			local lbl = Instance.new("TextLabel")
			lbl.Position = UDim2.new(0, 12, 0, 8)
			lbl.Size = UDim2.new(1, -24, 1, -16)
			lbl.BackgroundTransparency = 1
			lbl.TextWrapped = true
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Font = Enum.Font.Gotham
			lbl.TextSize = 12
			lbl.TextColor3 = Color3.fromRGB(242, 245, 248)
			lbl.Text = "Sidestrike Wraith v" .. VERSION .. "\ngame not ready: " .. tostring(errInit)
			lbl.Parent = box
			gui.Parent = pg
			task.delay(12, function()
				pcall(function()
					gui:Destroy()
				end)
			end)
		end
	end)
	return
end

-- ======================= helpers =======================

local function len(x, y)
	return math.sqrt(x * x + y * y)
end

local function clamp(v, a, b)
	if v < a then
		return a
	elseif v > b then
		return b
	end
	return v
end

local function rand(a, b)
	return a + math.random() * (b - a)
end

-- Car top speed in m/s from the vehicle preset (Tuning.VehicleVariants):
-- standard 1450 UU/s = 14.5 m/s, medpace (hoops, volleyball) 1725 UU/s = 17.25 m/s.
local function carSpeed(mut)
	if type(mut) == "table" and mut.vehicle == "medpace" then
		return 17.25
	end
	return 14.5
end



-- ======================= online learning (bandit) =======================

-- forward declaration: the learning functions read Stats at runtime
local Stats

local Learn = {}

local function brainTable()
	if type(Stats.data.brain) ~= "table" then
		Stats.data.brain = {}
	end
	return Stats.data.brain
end

function Learn.avg(key, action)
	local t = brainTable()[key]
	local a = t and t[action]
	if type(a) ~= "table" then
		return nil
	end
	return (a.s + 0.5) / (a.n + 1)
end

function Learn.record(key, action, reward)
	local t = brainTable()
	if type(t[key]) ~= "table" then
		t[key] = {}
	end
	local a = t[key][action]
	if type(a) ~= "table" then
		a = { n = 0, s = 0 }
		t[key][action] = a
	end
	a.n = a.n + 1
	a.s = a.s + reward
	Stats.dirty = true
end

function Learn.count()
	local t = brainTable()
	local states, cells, seen = 0, 0, 0
	for _, row in pairs(t) do
		if type(row) == "table" then
			states = states + 1
			for _, a in pairs(row) do
				if type(a) == "table" then
					cells = cells + 1
					if (a.n or 0) > 0 then
						seen = seen + 1
					end
				end
			end
		end
	end
	return seen, states
end

function Learn.avgs()
	local t = brainTable()
	local out = {}
	for _, act in ipairs({ "ground", "aerial" }) do
		local sum, n = 0, 0
		for _, row in pairs(t) do
			if type(row) == "table" then
				local a = row[act]
				if type(a) == "table" and (a.n or 0) > 0 then
					sum = sum + ((a.s or 0) + 0.5) / ((a.n or 0) + 1)
					n = n + 1
				end
			end
		end
		out[act] = n > 0 and (sum / n) or nil
	end
	return out
end

function Learn.summary()
	local seen, states = Learn.count()
	local txt = string.format("LEARNED %d of %d cells", seen, states * 2)
	local av = Learn.avgs()
	local parts = {}
	if av.ground then
		parts[#parts + 1] = string.format("ground %d%%", math.floor(av.ground * 100 + 0.5))
	end
	if av.aerial then
		parts[#parts + 1] = string.format("aerial %d%%", math.floor(av.aerial * 100 + 0.5))
	end
	if #parts > 0 then
		txt = txt .. "  ·  " .. table.concat(parts, "  ")
	end
	return txt
end

function Learn.reset()
	Stats.data.brain = {}
	pcall(Stats.save)
end

local function featureKey(zone, heightB, distB, rivalNear, fastB, deepDef)
	return string.format("%d%d%d%s%s%s", zone, heightB, distB, rivalNear and "R" or "N", fastB and "F" or "S", deepDef and "D" or "A")
end

-- ======================= stats =======================

local HttpService = nil
pcall(function()
	HttpService = game:GetService("HttpService")
end)

local USER_ID = tostring((LocalPlayer and LocalPlayer.UserId) or "0")
local STATS_FILE = "sidestrike-wraith-stats-" .. USER_ID .. ".json"
local LEGACY_STATS_FILE = "sidestrike-wraith-stats.json"

-- real ping from the game network stats; falls back to the client net RTT
local function readPing()
	local ms = nil
	pcall(function()
		if NetStats and NetStats.Network then
			local item = NetStats.Network.ServerStatsItem
			if item then
				local ping = item["Data Ping"]
				if ping and type(ping.GetValue) == "function" then
					local v = tonumber(ping:GetValue())
					if v and v > 0 then
						ms = v
					end
				end
			end
		end
	end)
	if not ms then
		pcall(function()
			local v = tonumber(ClientState and ClientState.netRtt)
			if v and v > 0 then
				ms = v * 1000
			end
		end)
	end
	if ms then
		return math.floor(ms + 0.5)
	end
	return nil
end

Stats = {
	data = { v = 1, total = nil, modes = {} },
	lastResult = nil,
	sessionW = 0,
	sessionL = 0,
	dirty = false,
}

local function blankStats()
	return { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }
end

local function addOne(t, goals, saves, assists, points, win, lose)
	if not t then
		return
	end
	t.m = (t.m or 0) + 1
	if win then
		t.w = (t.w or 0) + 1
	elseif lose then
		t.l = (t.l or 0) + 1
	else
		t.d = (t.d or 0) + 1
	end
	t.g = (t.g or 0) + goals
	t.s = (t.s or 0) + saves
	t.a = (t.a or 0) + assists
	t.p = (t.p or 0) + points
	if win then
		t.streak = (t.streak or 0) + 1
		if t.streak > (t.best or 0) then
			t.best = t.streak
		end
	else
		t.streak = 0
	end
end

function Stats.save()
	Stats.dirty = false
	pcall(function()
		local cfg = {}
		for k, v in pairs(CONFIG) do
			if type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
				cfg[k] = v
			end
		end
		Stats.data.config = cfg
		Stats.data.cv = 2
		if HttpService and type(writefile) == "function" then
			Stats.data.user = USER_ID
			writefile(STATS_FILE, HttpService:JSONEncode(Stats.data))
		end
	end)
end

local function todayKey()
	local ok, d = pcall(function()
		return os.date("%Y-%m-%d")
	end)
	return (ok and type(d) == "string") and d or "today"
end

-- Daily goal: wins today vs the goal. Returns percent (0-100) and done flag.
local function dailyGoalProgress(wins, goal)
	local g = tonumber(goal) or 0
	if g <= 0 then
		return 0, false
	end
	local w = tonumber(wins) or 0
	local pct = math.floor((w / g) * 100 + 0.5)
	if pct > 100 then
		pct = 100
	elseif pct < 0 then
		pct = 0
	end
	return pct, w >= g
end

-- Date key for a day, counted back from nowT (0 = today). Noon anchor avoids DST jumps.
local function dayKeyBack(nowT, daysBack)
	local t = tonumber(nowT) or os.time()
	local off = tonumber(daysBack) or 0
	local ok, key = pcall(function()
		local dt = os.date("*t", t)
		dt.hour = 12
		dt.min = 0
		dt.sec = 0
		return os.date("%Y-%m-%d", os.time(dt) - 86400 * off)
	end)
	return (ok and type(key) == "string") and key or ""
end

-- Day streak: days in a row with at least one match, ending today or yesterday.
local function dayStreak(days, nowT)
	if type(days) ~= "table" then
		return 0
	end
	local streak = 0
	for off = 0, 399 do
		local rec = days[dayKeyBack(nowT, off)]
		local n = 0
		if type(rec) == "table" then
			n = (tonumber(rec.w) or 0) + (tonumber(rec.l) or 0)
		end
		if n > 0 then
			streak = streak + 1
		elseif streak > 0 or off > 0 then
			break
		end
	end
	return streak
end

-- Last 7 days report: totals plus one line per day with matches.
local function weekReport(days, nowT)
	if type(days) ~= "table" then
		return "No matches in the last 7 days"
	end
	local lines = {}
	local tw, tl, tg, ttTot = 0, 0, 0, 0
	for off = 0, 6 do
		local key = dayKeyBack(nowT, off)
		local rec = days[key]
		if type(rec) == "table" then
			local w = tonumber(rec.w) or 0
			local l = tonumber(rec.l) or 0
			local g = tonumber(rec.g) or 0
			if w + l > 0 then
				tw = tw + w
				tl = tl + l
				tg = tg + g
				local tt = tonumber(rec.t) or 0
				ttTot = ttTot + tt
				lines[#lines + 1] = string.format("%s  W %d  L %d  G %d", key, w, l, g) .. (tt > 0 and string.format("  T %d", tt) or "")
			end
		end
	end
	if #lines == 0 then
		return "No matches in the last 7 days"
	end
	table.insert(lines, 1, string.format("Last 7 days: %dW %dL %d goals", tw, tl, tg) .. (ttTot > 0 and string.format("  ·  T %d", ttTot) or ""))
	return table.concat(lines, "\n")
end

-- Milestones: real game badges plus a win streak goal, shown in Stats.
local MILESTONES = {
	{ key = "w", name = "10 Wins", goal = 10 },
	{ key = "w", name = "100 Wins", goal = 100 },
	{ key = "m", name = "Regular", goal = 25 },
	{ key = "m", name = "Veteran", goal = 100 },
	{ key = "g", name = "100 Goals", goal = 100 },
	{ key = "g", name = "Goal Machine", goal = 250 },
	{ key = "a", name = "Playmaker", goal = 50 },
	{ key = "s", name = "The Wall", goal = 50 },
	{ key = "best", name = "Win Streak", goal = 10 },
}

local function milestones(total)
	local out = {}
	local t = type(total) == "table" and total or {}
	for i = 1, #MILESTONES do
		local m = MILESTONES[i]
		local cur = tonumber(t[m.key]) or 0
		out[i] = { key = m.key, name = m.name, goal = m.goal, cur = cur, done = cur >= m.goal }
	end
	return out
end

local function milestoneText(total)
	local list = milestones(total)
	local parts = {}
	for i = 1, #list do
		local m = list[i]
		local cur = m.cur
		if cur > m.goal then
			cur = m.goal
		end
		parts[i] = string.format("%s %d/%d%s", m.name, cur, m.goal, m.done and " done" or "")
	end
	return table.concat(parts, "  ·  ")
end

local function milestoneReached(before, after)
	local b = type(before) == "table" and before or {}
	local a = type(after) == "table" and after or {}
	local out = {}
	for i = 1, #MILESTONES do
		local m = MILESTONES[i]
		local bv = tonumber(b[m.key]) or 0
		local av = tonumber(a[m.key]) or 0
		if bv < m.goal and av >= m.goal then
			out[#out + 1] = m.name
		end
	end
	return out
end

-- Mode win badges: Hoops Win, Heatseeker Win, Volleyball Win.
local MODE_BADGES = {
	{ mode = "hoops", name = "Hoops Win" },
	{ mode = "heatseeker", name = "Heatseeker Win" },
	{ mode = "volleyball", name = "Volleyball Win" },
}

local function modeWins(modes, mode)
	if type(modes) ~= "table" then
		return 0
	end
	local prefix = tostring(mode or "") .. ":"
	local total = 0
	for k, v in pairs(modes) do
		if type(k) == "string" and string.sub(k, 1, #prefix) == prefix and type(v) == "table" then
			total = total + (tonumber(v.w) or 0)
		end
	end
	return total
end

local function modeBadgeName(mode)
	for i = 1, #MODE_BADGES do
		if MODE_BADGES[i].mode == mode then
			return MODE_BADGES[i].name
		end
	end
	return nil
end

local function badgeText(modes, hatTrick)
	local parts = {}
	for i = 1, #MODE_BADGES do
		local mb = MODE_BADGES[i]
		parts[#parts + 1] = mb.name .. (modeWins(modes, mb.mode) > 0 and " done" or " 0/1")
	end
	parts[#parts + 1] = "Hat Trick" .. (hatTrick and " done" or " 0/1")
	return table.concat(parts, "  ·  ")
end

-- Next game mode in the rotation list.
local function nextMode(cur)
	local c = tostring(cur or "")
	for i = 1, #MODES do
		if MODES[i] == c then
			return MODES[i % #MODES + 1]
		end
	end
	return MODES[1]
end

-- Team sizes per mode from Modes.lua: soccar allows 1v1, 2v2 and 3v3; the
-- other open modes allow 1v1 and 2v2 only.
local MODE_SIZES = {
	soccar = { 1, 2, 3 },
	hoops = { 1, 2 },
	heatseeker = { 1, 2 },
	volleyball = { 1, 2 },
	mutators = { 1, 2 },
}

local function sanitizeMode(mode)
	local m = tostring(mode or "")
	if MODE_SIZES[m] then
		return m
	end
	return "soccar"
end

local function modeAllowsSize(mode, size)
	local list = MODE_SIZES[sanitizeMode(mode)]
	local n = tonumber(size)
	if not list or not n then
		return false
	end
	for i = 1, #list do
		if list[i] == n then
			return true
		end
	end
	return false
end

local function clampSize(mode, size)
	local list = MODE_SIZES[sanitizeMode(mode)]
	if not list then
		return 2
	end
	local n = tonumber(size)
	if n and modeAllowsSize(mode, n) then
		return n
	end
	if n and n >= 3 then
		return list[#list]
	end
	if n and n <= 1 then
		return list[1]
	end
	return list[#list] >= 2 and 2 or list[1]
end

-- Ranked is soccar only (only soccar has ranked = true in Modes.lua).
local function queueModeFor(mode, typ)
	if tostring(typ or "casual") == "ranked" then
		return "soccar"
	end
	return sanitizeMode(mode)
end

-- Mode and size to queue next: the session's own mode and team size, or the
-- panel choice when there is no session.
local function queueSize(session)
	if session and type(session.teamSize) == "number" then
		return session.teamSize
	end
	return CONFIG.queueSize
end

local function queueMode(session)
	if session and type(session.mode) == "string" and session.mode ~= "" then
		return session.mode
	end
	return CONFIG.queueMode
end

local function sizeValues(mode)
	local list = MODE_SIZES[sanitizeMode(mode)] or { 1, 2 }
	local out = {}
	for i = 1, #list do
		out[i] = tostring(list[i])
	end
	return out
end

-- Panel accent colors.
local ACCENTS = {
	Blue = "#4D9FFF",
	Orange = "#FF7A3D",
	Green = "#2BD576",
	Purple = "#B06CFF",
}

local function accentColor(name)
	return ACCENTS[tostring(name or "")] or ACCENTS.Blue
end

-- UI formatting helpers live on ACCENTS so they add no top-level locals
-- (the main chunk sits at the 200-register limit).
ACCENTS.toastDuration = function(text)
	local n = #tostring(text or "")
	local secs = 2.2 + math.max(0, n - 32) * 0.03
	if secs > 4.2 then
		secs = 4.2
	end
	return secs
end
ACCENTS.toastLine = function(text, max)
	local s = string.gsub(tostring(text or ""), "%s+", " ")
	s = string.match(s, "^%s*(.-)%s*$") or ""
	max = math.max(4, math.floor(tonumber(max) or 56))
	if #s > max then
		s = string.sub(s, 1, max) .. "..."
	end
	return s
end
ACCENTS.seq = function(c)
	return ColorSequence.new(ColorSequenceKeypoint.new(0, c), ColorSequenceKeypoint.new(1, Color3.fromHex("#8B6CFF")))
end

-- Progress from the game profile: level, xp, bolts, season pass tier.
local function progressFromProfile(prof)
	local out = { level = 0, xp = 0, xpThis = 0, xpNext = 0, coins = 0, passTier = 0, passId = "", premium = false, xpBoostUntil = 0, boostUntil = 0, crates = 0, winStreak = 0, lostStreak = 0, matches = 0, wins = 0, goals = 0, assists = 0, saves = 0, shots = 0, joined = false, tutorialDone = false, openedToolbox = false }
	if type(prof) ~= "table" then
		return out
	end
	out.joined = true
	out.tutorialDone = prof.tutorialDone == true
	out.openedToolbox = prof.openedToolbox == true
	out.level = tonumber(prof.level) or 0
	out.xp = tonumber(prof.xp) or 0
	out.xpThis = tonumber(prof.xpThis) or 0
	out.xpNext = tonumber(prof.xpNext) or 0
	out.coins = tonumber(prof.coins) or 0
	out.xpBoostUntil = tonumber(prof.xpBoostUntil) or 0
	out.boostUntil = tonumber(prof.boostUntil) or 0
	if type(prof.crates) == "table" then
		local total = 0
		for _, n in pairs(prof.crates) do
			total = total + (tonumber(n) or 0)
		end
		out.crates = total
	end
	local stats = prof.stats
	if type(stats) == "table" then
		out.winStreak = tonumber(stats.winStreak) or 0
		out.lostStreak = tonumber(stats.lostStreak) or 0
		out.matches = tonumber(stats.matches) or 0
		out.wins = tonumber(stats.wins) or 0
		out.goals = tonumber(stats.goals) or 0
		out.assists = tonumber(stats.assists) or 0
		out.saves = tonumber(stats.saves) or 0
		out.shots = tonumber(stats.shots) or 0
	end
	local season = prof.season
	if type(season) == "table" then
		out.passTier = tonumber(season.tier) or 0
		out.passId = tostring(season.id or "")
		out.premium = season.premium == true
		out.seasonEndsAt = tonumber(season.endsAt) or 0
		out.seasonRunning = season.running
	else
		out.passTier = tonumber(prof.tier) or 0
		out.premium = prof.premium == true
		out.seasonRunning = prof.running
	end
	return out
end

-- XP percent inside the current level (0-100).
local function xpProgress(xp, xpThis, xpNext)
	local a = tonumber(xpThis) or 0
	local b = tonumber(xpNext) or 0
	local x = tonumber(xp) or 0
	if b <= a then
		return 0
	end
	local pct = math.floor(((x - a) / (b - a)) * 100 + 0.5)
	if pct < 0 then
		pct = 0
	elseif pct > 100 then
		pct = 100
	end
	return pct
end

-- Daily and weekly challenge counts from the game profile.
local function challengeCounts(challenges)
	local out = { dailyDone = 0, dailyTotal = 0, dailyClaim = 0, weeklyDone = 0, weeklyTotal = 0, weeklyClaim = 0 }
	if type(challenges) ~= "table" then
		return out
	end
	for _, name in ipairs({ "daily", "weekly" }) do
		local group = challenges[name]
		local list = type(group) == "table" and group.list or nil
		if type(list) == "table" then
			local done, total, claim = 0, 0, 0
			for i = 1, #list do
				local it = list[i]
				if type(it) == "table" then
					total = total + 1
					if it.done then
						done = done + 1
						if not it.claimed then
							claim = claim + 1
						end
					end
				end
			end
			if name == "daily" then
				out.dailyDone, out.dailyTotal, out.dailyClaim = done, total, claim
			else
				out.weeklyDone, out.weeklyTotal, out.weeklyClaim = done, total, claim
			end
		end
	end
	return out
end

local function challengeText(challenges)
	local c = challengeCounts(challenges)
	if c.dailyTotal == 0 and c.weeklyTotal == 0 then
		return "No challenges"
	end
	local parts = {}
	if c.dailyTotal > 0 then
		parts[#parts + 1] = string.format("Daily %d/%d", c.dailyDone, c.dailyTotal)
		if c.dailyClaim > 0 then
			parts[#parts + 1] = tostring(c.dailyClaim) .. " to claim"
		end
	end
	if c.weeklyTotal > 0 then
		parts[#parts + 1] = string.format("Weekly %d/%d", c.weeklyDone, c.weeklyTotal)
		if c.weeklyClaim > 0 then
			parts[#parts + 1] = tostring(c.weeklyClaim) .. " to claim"
		end
	end
	return table.concat(parts, "  ·  ")
end

-- Challenges that are done but not claimed yet (daily and weekly).
local function claimReadyText(challenges)
	local c = challengeCounts(challenges)
	local n = (tonumber(c.dailyClaim) or 0) + (tonumber(c.weeklyClaim) or 0)
	if n <= 0 then
		return ""
	end
	if n == 1 then
		return "CHALLENGE READY TO CLAIM"
	end
	return tostring(n) .. " CHALLENGES READY TO CLAIM"
end

-- Match reward line from the game results (xp, bolts, pass xp, event points,
-- bolt boosts, toolbox, extra toolboxes, blueprint and the new bolt balance
-- from ResultsScreen reward.totalCoins).
local function rewardText(reward, now)
	if type(reward) ~= "table" then
		return ""
	end
	local parts = {}
	local xp = tonumber(reward.xp) or 0
	local bonus = tonumber(reward.bonusXp) or 0
	local passXp = tonumber(reward.passXp) or 0
	local coins = tonumber(reward.coins) or 0
	if xp > 0 then
		parts[#parts + 1] = "XP +" .. tostring(math.floor(xp + 0.5))
	end
	if bonus > 0 then
		parts[#parts + 1] = "BONUS +" .. tostring(math.floor(bonus + 0.5))
	end
	if coins > 0 then
		parts[#parts + 1] = "BOLTS +" .. tostring(math.floor(coins + 0.5))
	end
	if passXp > 0 then
		parts[#parts + 1] = "PASS +" .. tostring(math.floor(passXp + 0.5))
	end
	local event = reward.event
	if type(event) == "table" and (tonumber(event.points) or 0) > 0 then
		parts[#parts + 1] = "EVENT +" .. tostring(math.floor(tonumber(event.points) + 0.5))
	end
	local boost = tonumber(reward.bonusCoins) or 0
	if boost > 0 then
		parts[#parts + 1] = "BOOST +" .. tostring(math.floor(boost + 0.5))
	end
	local crate = type(reward.crate) == "string" and reward.crate or ""
	if crate ~= "" then
		if reward.crateWhy == "cap" then
			local capTxt = "TOOLBOX  daily limit"
			local n = tonumber(now) or 0
			if n > 0 then
				local left = 86400 - (n % 86400)
				local h = math.floor(left / 3600)
				local m = math.floor((left % 3600) / 60)
				capTxt = capTxt .. "  ·  resets in " .. ((h > 0) and string.format("%dh %dm", h, m) or string.format("%dm", m))
			end
			parts[#parts + 1] = capTxt
		elseif reward.crateWhy == "firstWin" then
			parts[#parts + 1] = "TOOLBOX  first win"
		else
			parts[#parts + 1] = "TOOLBOX  match drop"
		end
	end
	local extra = tonumber(reward.extraCrates) or 0
	if extra > 0 then
		parts[#parts + 1] = "TOOLBOXES +" .. tostring(math.floor(extra + 0.5))
	end
	if type(reward.blueprint) == "string" and reward.blueprint ~= "" then
		parts[#parts + 1] = "BLUEPRINT +1"
	end
	local total = tonumber(reward.totalCoins)
	if total and total > 0 then
		parts[#parts + 1] = "Balance " .. tostring(math.floor(total + 0.5))
	end
	return table.concat(parts, "  ·  ")
end

-- Level up / pass tier up / event tier up lines from a match reward.
local function rewardUps(reward)
	local out = {}
	if type(reward) ~= "table" then
		return out
	end
	if reward.leveledUp then
		out[#out + 1] = "LEVEL UP  Lv " .. tostring(tonumber(reward.level) or 0)
	end
	if reward.passTierUp then
		out[#out + 1] = "PASS TIER  " .. tostring(tonumber(reward.passTier) or 0)
	end
	local event = reward.event
	if type(event) == "table" and event.tierUp then
		out[#out + 1] = "EVENT TIER  " .. tostring(tonumber(event.tier) or 0)
	end
	return out
end

-- Lifetime earnings text from saved reward totals and the last reward.
local function earningsText(rewards, lastReward)
	local r = type(rewards) == "table" and rewards or {}
	local xp = tonumber(r.xp) or 0
	local coins = tonumber(r.coins) or 0
	local passXp = tonumber(r.passXp) or 0
	local matches = tonumber(r.matches) or 0
	local line = string.format("Total: %d XP  ·  %d Bolts  ·  %d Pass XP  ·  %d matches", math.floor(xp + 0.5), math.floor(coins + 0.5), math.floor(passXp + 0.5), matches)
	local last = rewardText(lastReward, os.time())
	if last ~= "" then
		line = line .. "\nLast: " .. last
	end
	local drops = {}
	if (tonumber(r.crates) or 0) > 0 then
		drops[#drops + 1] = "Toolboxes " .. tostring(tonumber(r.crates) or 0)
	end
	if (tonumber(r.blueprints) or 0) > 0 then
		drops[#drops + 1] = "Blueprints " .. tostring(tonumber(r.blueprints) or 0)
	end
	if (tonumber(r.challenges) or 0) > 0 then
		drops[#drops + 1] = "Challenges " .. tostring(tonumber(r.challenges) or 0)
	end
	if #drops > 0 then
		line = line .. "\nDrops: " .. table.concat(drops, "  ·  ")
	end
	return line
end

-- Progress milestones: real game badges for level and season pass.
local PROGRESS_MILESTONES = {
	{ key = "level", name = "Level 10", goal = 10 },
	{ key = "level", name = "Level 25", goal = 25 },
	{ key = "level", name = "Level 50", goal = 50 },
	{ key = "passTier", name = "Season Pass Tier 20", goal = 20 },
	{ key = "passTier", name = "Season Pass Tier 40", goal = 40 },
}

local function progressMilestones(progress)
	local out = {}
	local p = type(progress) == "table" and progress or {}
	for i = 1, #PROGRESS_MILESTONES do
		local m = PROGRESS_MILESTONES[i]
		local cur = tonumber(p[m.key]) or 0
		out[i] = { key = m.key, name = m.name, goal = m.goal, cur = cur, done = cur >= m.goal }
	end
	return out
end

local function progressText(progress)
	local list = progressMilestones(progress)
	local parts = {}
	for i = 1, #list do
		local m = list[i]
		local cur = m.cur
		if cur > m.goal then
			cur = m.goal
		end
		parts[i] = string.format("%s %d/%d%s", m.name, cur, m.goal, m.done and " done" or "")
	end
	return table.concat(parts, "  ·  ")
end

local function progressMilestoneReached(before, after)
	local b = type(before) == "table" and before or {}
	local a = type(after) == "table" and after or {}
	local out = {}
	for i = 1, #PROGRESS_MILESTONES do
		local m = PROGRESS_MILESTONES[i]
		local bv = tonumber(b[m.key]) or 0
		local av = tonumber(a[m.key]) or 0
		if bv < m.goal and av >= m.goal then
			out[#out + 1] = m.name
		end
	end
	return out
end

-- Short duration text: 2d 3h, 1h 20m, 12m, 45s.
local function durText(secs)
	local s = math.max(0, math.floor((tonumber(secs) or 0) + 0.5))
	if s >= 86400 then
		return string.format("%dd %dh", s // 86400, (s % 86400) // 3600)
	elseif s >= 3600 then
		return string.format("%dh %dm", s // 3600, (s % 3600) // 60)
	elseif s >= 60 then
		return string.format("%dm", s // 60)
	end
	return string.format("%ds", s)
end

-- Season end text from profile.season.endsAt and profile.season.running
-- (HomeScreen.lua: Seasons.leftText(season.endsAt, now) shows "Ends In
-- {time}" or "Season Ended").
local function seasonEndText(endsAt, now, running)
	if running == false then
		return "Season ended"
	end
	local e = tonumber(endsAt) or 0
	if e <= 0 then
		return ""
	end
	local n = tonumber(now) or os.time()
	if e <= n then
		return "Season ended"
	end
	return "Season ends in " .. durText(e - n)
end

-- Premium pass hint from profile.premium, profile.running and profile.tier
-- (HomeScreen.lua: when the pass is not premium and still running, tiers
-- reached show "Premium Would Have Given You" rewards).
local function premiumPassText(premium, running, tier)
	if premium == true or running == false then
		return ""
	end
	local t = tonumber(tier) or 0
	if t <= 0 then
		return ""
	end
	return string.format("PREMIUM PASS  tier %d rewards waiting", math.floor(t + 0.5))
end

-- Starter badges: the six early game badges that can be read from the
-- profile flags and the saved stats. No guessing, no new game calls.
-- They live on Stats to keep the main chunk under the 200 local limit.
Stats.STARTER_BADGES = {
	{ key = "welcome", name = "Welcome" },
	{ key = "tutorial", name = "Tutorial Graduate" },
	{ key = "goal", name = "First Goal" },
	{ key = "win", name = "First Win" },
	{ key = "save", name = "First Save" },
	{ key = "toolbox", name = "Toolbox Opener" },
}
function Stats.starterBadgeList(p)
	p = type(p) == "table" and p or {}
	local flags = {
		welcome = p.joined == true,
		tutorial = p.tutorialDone == true,
		goal = (tonumber(p.goals) or 0) >= 1,
		win = (tonumber(p.wins) or 0) >= 1,
		save = (tonumber(p.saves) or 0) >= 1,
		toolbox = p.openedToolbox == true,
	}
	local out = {}
	for i = 1, #Stats.STARTER_BADGES do
		local b = Stats.STARTER_BADGES[i]
		out[i] = { name = b.name, done = flags[b.key] == true }
	end
	return out
end
function Stats.starterBadgeText(p)
	if type(p) ~= "table" or p.joined ~= true then
		return ""
	end
	local list = Stats.starterBadgeList(p)
	local parts = {}
	for i = 1, #list do
		parts[i] = list[i].name .. (list[i].done and " done" or " 0/1")
	end
	return "STARTER BADGES  " .. table.concat(parts, "  ·  ")
end

-- One text block with progress, challenges and earnings (COPY PROGRESS).
local function progressReport(progress, challenges, rewards, lastReward, rankBadge)
	local p = type(progress) == "table" and progress or {}
	local xp = tonumber(p.xp) or 0
	local xpThis = tonumber(p.xpThis) or 0
	local xpNext = tonumber(p.xpNext) or 0
	local cur = math.max(0, xp - xpThis)
	local need = math.max(0, xpNext - xpThis)
	local lines = {}
	local passTxt = string.format("Pass Tier %d", tonumber(p.passTier) or 0)
	if p.premium == true then
		passTxt = passTxt .. " Premium"
	end
	local line1 = string.format("Level %d  ·  XP %d / %d  ·  Bolts %d  ·  %s", tonumber(p.level) or 0, cur, need, tonumber(p.coins) or 0, passTxt)
	local sEnd = seasonEndText(p.seasonEndsAt, os.time(), p.seasonRunning)
	if sEnd ~= "" then
		line1 = line1 .. "  ·  " .. sEnd
	end
	lines[#lines + 1] = line1
	lines[#lines + 1] = "Challenges: " .. challengeText(challenges)
	lines[#lines + 1] = earningsText(rewards, lastReward)
	lines[#lines + 1] = "Milestones: " .. progressText(p)
	local sb = Stats.starterBadgeText(p)
	if sb ~= "" then
		lines[#lines + 1] = sb
	end
	if type(rankBadge) == "number" and type(Stats.rankBadgeText) == "function" then
		lines[#lines + 1] = Stats.rankBadgeText(rankBadge)
	end
	return table.concat(lines, "\n")
end


-- Active XP boost and boost timers from the profile (xpBoostUntil, boostUntil).
local function boostText(progress, nowT)
	local p = type(progress) == "table" and progress or {}
	local now = tonumber(nowT) or os.time()
	local parts = {}
	local xpUntil = tonumber(p.xpBoostUntil) or 0
	if xpUntil > now then
		parts[#parts + 1] = "XP Boost " .. durText(xpUntil - now)
	end
	local boostUntil = tonumber(p.boostUntil) or 0
	if boostUntil > now then
		parts[#parts + 1] = "Boost " .. durText(boostUntil - now)
	end
	return table.concat(parts, "  ·  ")
end

local function cratesText(progress)
	local p = type(progress) == "table" and progress or {}
	local n = tonumber(p.crates) or 0
	if n > 0 then
		return "Toolboxes " .. tostring(n)
	end
	return ""
end

-- Game profile record: win streak, lost streak, matches, wins with win rate,
-- goals, assists, saves and shots (profile.stats, ClientMenu.lua stat keys).
local function profileStatsText(progress)
	local p = type(progress) == "table" and progress or {}
	local w = tonumber(p.winStreak) or 0
	local l = tonumber(p.lostStreak) or 0
	local m = tonumber(p.matches) or 0
	local wins = tonumber(p.wins) or 0
	local goals = tonumber(p.goals) or 0
	local assists = tonumber(p.assists) or 0
	local saves = tonumber(p.saves) or 0
	local shots = tonumber(p.shots) or 0
	if w <= 0 and l <= 0 and m <= 0 and wins <= 0 and goals <= 0 and assists <= 0 and saves <= 0 and shots <= 0 then
		return "No game profile data yet"
	end
	local parts = {}
	if w > 0 then
		parts[#parts + 1] = "Win streak " .. tostring(w)
	elseif l > 0 then
		parts[#parts + 1] = "Lost streak " .. tostring(l)
	end
	if m > 0 then
		parts[#parts + 1] = tostring(m) .. " matches"
	end
	if wins > 0 then
		local wtxt = tostring(wins) .. " wins"
		if m > 0 then
			wtxt = wtxt .. " (" .. tostring(math.floor(wins / m * 100 + 0.5)) .. "%)"
		end
		parts[#parts + 1] = wtxt
	end
	if goals > 0 then
		parts[#parts + 1] = tostring(goals) .. " goals"
	end
	if assists > 0 then
		parts[#parts + 1] = tostring(assists) .. " assists"
	end
	if saves > 0 then
		parts[#parts + 1] = tostring(saves) .. " saves"
	end
	if shots > 0 then
		parts[#parts + 1] = tostring(shots) .. " shots"
	end
	return table.concat(parts, "  ·  ")
end

-- Action counts from the results screen (ResultsScreen.lua fillBreakdown):
-- goal, assist, save, powershot, fliphit, aerial and shot. Falls back to
-- the basic player counts when the game does not send acts.
local ACT_KEYS = { "goal", "assist", "save", "powershot", "fliphit", "aerial", "shot" }
local function actsFromResult(res)
	local out = {}
	for i = 1, #ACT_KEYS do
		out[ACT_KEYS[i]] = 0
	end
	if type(res) ~= "table" or type(res.players) ~= "table" or res.mySlot == nil then
		return out
	end
	local me = res.players[res.mySlot]
	if type(me) ~= "table" then
		return out
	end
	local a = type(me.acts) == "table" and me.acts or nil
	if a then
		for i = 1, #ACT_KEYS do
			local k = ACT_KEYS[i]
			out[k] = tonumber(a[k]) or 0
		end
		if out.shot == 0 then
			out.shot = tonumber(me.shots) or 0
		end
	else
		out.goal = tonumber(me.goals) or 0
		out.assist = tonumber(me.assists) or 0
		out.save = tonumber(me.saves) or 0
		out.shot = tonumber(me.shots) or 0
	end
	return out
end

-- Add one match of action counts to the saved totals (new table).
local function actsAdd(total, one)
	local out = {}
	for i = 1, #ACT_KEYS do
		local k = ACT_KEYS[i]
		local a = type(total) == "table" and tonumber(total[k]) or 0
		local b = type(one) == "table" and tonumber(one[k]) or 0
		out[k] = a + b
	end
	return out
end

-- One line of action totals: shots, power shots, flip hits, aerials, assists.
local function actsText(acts)
	if type(acts) ~= "table" then
		return "No action stats yet"
	end
	local parts = {}
	local shot = tonumber(acts.shot) or 0
	local power = tonumber(acts.powershot) or 0
	local flip = tonumber(acts.fliphit) or 0
	local aerial = tonumber(acts.aerial) or 0
	local assist = tonumber(acts.assist) or 0
	if shot > 0 then
		parts[#parts + 1] = "Shots " .. tostring(shot)
	end
	if power > 0 then
		parts[#parts + 1] = "Power shots " .. tostring(power)
	end
	if flip > 0 then
		parts[#parts + 1] = "Flip hits " .. tostring(flip)
	end
	if aerial > 0 then
		parts[#parts + 1] = "Aerials " .. tostring(aerial)
	end
	if assist > 0 then
		parts[#parts + 1] = "Assists " .. tostring(assist)
	end
	if #parts == 0 then
		return "No action stats yet"
	end
	return table.concat(parts, "  ·  ")
end

-- Match notes from the results screen: toolbox drops, blueprints, new items,
-- challenges done and match notes (teammate left, forfeit, ended early).
local function matchNotes(res)
	local out = {}
	if type(res) ~= "table" then
		return out
	end
	local rw = type(res.reward) == "table" and res.reward or nil
	if rw then
		local crate = type(rw.crate) == "string" and rw.crate or ""
		if crate ~= "" and rw.crateWhy ~= "cap" then
			local txt = "TOOLBOX  " .. string.upper(crate)
			if rw.crateWhy == "firstWin" then
				txt = txt .. "  ·  FIRST WIN"
			end
			out[#out + 1] = { text = txt, good = true }
		elseif rw.crateWhy == "cap" then
			out[#out + 1] = { text = "TOOLBOX LIMIT  daily cap reached", good = false }
		end
		local extra = tonumber(rw.extraCrates) or 0
		if extra > 0 then
			out[#out + 1] = { text = "TOOLBOXES  +" .. tostring(extra), good = true }
		end
		if type(rw.blueprint) == "string" and rw.blueprint ~= "" then
			out[#out + 1] = { text = "BLUEPRINT  " .. string.upper(rw.blueprint), good = true }
		end
		if type(rw.unlocked) == "table" and #rw.unlocked > 0 then
			if #rw.unlocked == 1 then
				out[#out + 1] = { text = "NEW ITEM  " .. string.upper(tostring(rw.unlocked[1])), good = true }
			else
				out[#out + 1] = { text = "NEW ITEMS  x" .. tostring(#rw.unlocked), good = true }
			end
		end
		if type(rw.challenges) == "table" and #rw.challenges > 0 then
			if #rw.challenges == 1 then
				out[#out + 1] = { text = "CHALLENGE DONE  " .. tostring(rw.challenges[1]), good = true }
			else
				out[#out + 1] = { text = "CHALLENGES DONE  x" .. tostring(#rw.challenges), good = true }
			end
		end
	end
	local tr = type(res.tourney) == "table" and res.tourney or nil
	if tr and (tonumber(tr.bestOf) or 0) > 1 then
		local wa = (tonumber(tr.winsA) or 0) + ((res.winner == 1) and 1 or 0)
		local wb = (tonumber(tr.winsB) or 0) + ((res.winner == 2) and 1 or 0)
		local won = res.myTeam ~= nil and res.winner ~= nil and res.winner ~= 0 and res.winner == res.myTeam
		out[#out + 1] = { text = string.format("TOURNAMENT  series %d-%d  ·  best of %d", wa, wb, tonumber(tr.bestOf) or 0), good = won }
	end
	local kind = tostring(res.kind or "")
	if kind == "private" then
		if res.challenge then
			out[#out + 1] = { text = "CHALLENGE MATCH", good = true }
		else
			out[#out + 1] = { text = "PRIVATE MATCH", good = true }
		end
	elseif kind == "tournament" and not (type(res.tourney) == "table" and (tonumber(res.tourney.bestOf) or 0) > 1) then
		out[#out + 1] = { text = "TOURNAMENT MATCH", good = true }
	end
	if res.matchServer then
		out[#out + 1] = { text = "MATCH SERVER  next match", good = true }
	end
	if res.partyFollower then
		out[#out + 1] = { text = "PARTY MATCH  leader picks next", good = true }
	end
	if res.teammateLeft then
		out[#out + 1] = { text = "TEAMMATE LEFT", good = false }
	end
	if res.forfeit then
		if res.myTeam ~= nil and res.forfeit == res.myTeam then
			out[#out + 1] = { text = "YOUR TEAM FORFEITED", good = false }
		else
			out[#out + 1] = { text = "OTHER TEAM FORFEITED", good = true }
		end
	end
	if res.endedEarly then
		out[#out + 1] = { text = "ENDED EARLY  no rewards", good = false }
	end
	if res.replaced then
		out[#out + 1] = { text = "BOT FINISHED  no rewards", good = false }
	end
	if rw and rw.custom then
		out[#out + 1] = { text = "CUSTOM MATCH", good = true }
	end
	return out
end

-- One line tip per mode (from the Modes.lua blurbs).
local function modeTip(mode)
	local m = sanitizeMode(mode)
	if m == "hoops" then
		return "Heavy ball. Pop it over the rim and drop it in."
	elseif m == "heatseeker" then
		return "After you hit it, the ball flies at their goal."
	elseif m == "volleyball" then
		return "Drop the ball on their side of the net."
	elseif m == "mutators" then
		return "Random rules every match. Casual only."
	end
	return "Classic 1v1, 2v2 or 3v3. Push the ball into their goal."
end

-- Goal box in bot units (1 unit = 100 UU). line is the signed goal line x:
-- negative for team 1's goal, positive for team 2's goal.
local function goalBox(g, goalLine)
	if type(g) ~= "table" then
		return nil
	end
	local x1, x2 = (tonumber(g.minX) or 0) / 100, (tonumber(g.maxX) or 0) / 100
	local y1, y2 = (tonumber(g.minZ) or 0) / 100, (tonumber(g.maxZ) or 0) / 100
	local sign = ((x1 + x2) < 0) and -1 or 1
	local line = sign == 1 and x1 or x2
	if tonumber(goalLine) then
		line = sign * (tonumber(goalLine) / 100)
	end
	return { x1 = x1, x2 = x2, y1 = y1, y2 = y2, sign = sign, line = line }
end

-- Aim point per mode. Hoops: the rim is a ring at x 25.4, y 6.51 (ArenaProfile
-- rim 2540 UU, 651 UU; hoop box 1950..3400, -7..677 UU), so aim at the rim
-- center one ball radius above the ring. Volleyball: the goal is the floor on
-- their side (score = "touch"), so aim low at the middle of that floor; with
-- attackSign (clearing from our side) aim high over the net instead. Other
-- modes keep the normal goal aim.
local function modeAim(mode, goal, wantX, wantY, attackSign)
	local m = sanitizeMode(mode)
	local x = tonumber(wantX) or 0
	local y = tonumber(wantY) or 0
	if type(goal) ~= "table" then
		return x, y
	end
	local x1 = tonumber(goal.x1) or 0
	local x2 = tonumber(goal.x2) or 0
	local y2 = tonumber(goal.y2) or 0
	if m == "hoops" then
		return (x1 + x2) / 2, y2 - 0.3 + 1.5
	elseif m == "volleyball" then
		if attackSign then
			return (tonumber(attackSign) or 1) * 1.0, 15.5
		end
		return (x1 + x2) / 2, clamp(y, 0.9, 1.6)
	end
	return x, y
end

-- Home spot for Defense Only: 3.5 units in front of the own goal line
-- (goalBox line, not the goal box center, which is inside the goal pocket).
local function defenseHome(ownGoal, sign)
	local gx = ownGoal and ownGoal.line or (-sign * 25.6)
	local gy = ownGoal and ((ownGoal.y1 + ownGoal.y2) / 2) or 12.8
	return gx + sign * 3.5, gy
end

local function clockText(secs)
	local s = math.max(0, math.floor(tonumber(secs) or 0))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- Match length and overtime from the results screen (ResultsScreen.lua show:
-- res.overtime and res.duration in seconds).
local function matchTimeText(m)
	if type(m) ~= "table" then
		return ""
	end
	local parts = {}
	if m.ot == 1 or m.ot == true then
		parts[#parts + 1] = "OT"
	end
	local dur = tonumber(m.dur) or 0
	if dur > 0 then
		parts[#parts + 1] = clockText(dur)
	end
	return table.concat(parts, "  ·  ")
end

-- Heatseeker (World.lua seekStep): the ball flies at the goal of the team
-- that did NOT touch it last. seekTeam is the team that touched it last.
-- Returns "leave" when the ball is flying at their goal (do not block it),
-- "attack" when it is flying at our goal (we must touch it) and "" when
-- there is no seek.
local function seekPlan(seekTeam, team)
	if seekTeam ~= 1 and seekTeam ~= 2 then
		return ""
	end
	if seekTeam == team then
		return "leave"
	end
	return "attack"
end

-- True when the predicted ball path crosses the goal line inside the goal.
local function pathHitsGoal(path, goal)
	if type(path) ~= "table" or type(goal) ~= "table" then
		return false
	end
	local line = tonumber(goal.line)
	if not line then
		return false
	end
	local y1 = tonumber(goal.y1) or 0
	local y2 = tonumber(goal.y2) or 0
	for i = 1, #path do
		local p = path[i]
		if type(p) == "table" and p.y >= y1 and p.y <= y2 then
			if goal.sign == 1 and p.x >= line then
				return true
			elseif goal.sign == -1 and p.x <= line then
				return true
			end
		end
	end
	return false
end

-- Heatseeker: when the ball is flying at the other goal, step out of its
-- line instead of blocking it. Returns a stick direction (0, 0 when the
-- car is not in the way).
local function seekStepAside(bx, by, gx, gy, cx, cy)
	local ux, uy = gx - bx, gy - by
	local ul = len(ux, uy)
	if ul < 1e-3 then
		return 0, 0
	end
	ux, uy = ux / ul, uy / ul
	local vx, vy = cx - bx, cy - by
	local along = vx * ux + vy * uy
	local side = vx * uy - vy * ux
	if along < -1.0 or math.abs(side) > 3.0 then
		return 0, 0
	end
	local dir = side >= 0 and 1 or -1
	return -uy * dir, ux * dir
end

-- Live score line for the Home card: score, clock and OT when the match is
-- in overtime (ClientHUD state.ot).
local function liveScoreText(myScore, opScore, clockTxt, ot)
	local txt = tostring(math.floor(tonumber(myScore) or 0)) .. " - " .. tostring(math.floor(tonumber(opScore) or 0))
	if type(clockTxt) == "string" and clockTxt ~= "" then
		txt = txt .. clockTxt
	end
	if ot then
		txt = txt .. "  OT"
	end
	return txt
end

-- Live match phase text from ClientState.state (ClientWorld/ClientHUD):
-- Countdown (phaseEnd - server time, never below 1 like ClientHUD), Goal
-- (scorer team, or REPLAY while ClientState.replaying is true and the
-- replay is not skipped), End (full time). Returns "" during Play or when
-- there is no state.
local function phaseStatus(st, myTeam, now, replaying)
	if type(st) ~= "table" then
		return ""
	end
	local phase = tostring(st.phase or "")
	local s1 = tonumber(st.s1) or 0
	local s2 = tonumber(st.s2) or 0
	local my = (myTeam == 2) and s2 or s1
	local op = (myTeam == 2) and s1 or s2
	local score = string.format("%d - %d", my, op)
	if phase == "Countdown" then
		local left = 0
		if type(st.phaseEnd) == "number" and type(now) == "number" then
			left = math.max(1, math.ceil(st.phaseEnd - now))
		end
		return string.format("KICKOFF  %d  ·  %s", left, score)
	elseif phase == "Goal" then
		if st.replay and not st.skipped and replaying then
			return "REPLAY  " .. score .. "  ·  Stop Watching skips"
		end
		local scorer = tonumber(st.scorer)
		local who = ""
		if scorer == 1 or scorer == 2 then
			who = (scorer == myTeam) and "  ·  YOUR TEAM" or "  ·  OTHER TEAM"
		end
		return "GOAL  " .. score .. who
	elseif phase == "End" then
		return "FULL TIME  " .. score
	end
	return ""
end

-- Forfeit vote text from the ClientState "forfeit" event: votes / needed
-- while the vote is open and you have not voted yet (ClientHUD toast).
local function forfeitText(p)
	if type(p) ~= "table" or p.voted then
		return ""
	end
	local votes = tonumber(p.votes) or 0
	local needed = tonumber(p.needed) or 0
	if votes <= 0 or needed <= 0 then
		return ""
	end
	return string.format("FORFEIT VOTE  %d/%d  ·  leaving counts as a loss  ·  open the menu to vote", votes, needed)
end

-- Current map name from ClientState.arenaId / customMap (NetBridge applyMods)
-- or the freeplay map id in ClientState.session.map (ClientHUD refreshMapBtn).
local function mapLabel(arenaId, customMap, sessionMap)
	if type(customMap) == "table" then
		return "custom"
	end
	local id = arenaId
	if type(id) ~= "string" or id == "" then
		id = sessionMap
	end
	if type(id) ~= "string" or id == "" then
		return ""
	end
	return string.lower(id)
end

-- Bot level name for private matches (ClientMenu.lua botLevelName):
-- rookie = Easy, allstar = Hard, supersonic = Insane, else Normal.
local function botSkillName(skill)
	local s = tostring(skill or "")
	if s == "rookie" then
		return "Easy"
	elseif s == "allstar" then
		return "Hard"
	elseif s == "supersonic" then
		return "Insane"
	end
	return "Normal"
end

-- Match tag for the live status: private, tournament or practice matches
-- (ClientState.session.kind and ClientState.state.practice, ClientHUD.lua).
-- Private matches add the party code, bots on/off and the bot level
-- (session.code, session.botFill, session.botSkill, ClientMenu.lua).
local function matchTag(kind, practice, session)
	if practice then
		return "PRACTICE"
	end
	if type(session) == "table" and session.ranked == true then
		return "RANKED"
	end
	local k = tostring(kind or "")
	if k == "private" then
		local parts = { "PRIVATE" }
		if type(session) == "table" then
			local code = tostring(session.code or "")
			if code ~= "" then
				parts[#parts + 1] = code
			end
			if session.botFill == true then
				parts[#parts + 1] = "bots on"
				parts[#parts + 1] = botSkillName(session.botSkill)
			else
				parts[#parts + 1] = "bots off"
			end
		end
		return table.concat(parts, "  ·  ")
	elseif k == "tournament" then
		return "TOURNAMENT"
	end
	return ""
end

-- Session state shown when auto play is off: replay, spectating, test drive,
-- tutorial, freeplay or practice (ClientState.session fields, ClientHUD.lua).
local function sessionState(session, practice)
	if type(session) ~= "table" then
		return ""
	end
	if session.replay then
		return "REPLAY"
	end
	if session.spectating then
		return "SPECTATING"
	end
	if session.testDrive then
		return "TEST DRIVE"
	end
	if session.tutorial then
		return "TUTORIAL"
	end
	if session.kind == "freeplay" then
		return "FREEPLAY"
	end
	if practice then
		return "PRACTICE"
	end
	return ""
end

-- Freeplay state from ClientState (NetBridge.lua step and ClientState.lua):
-- localSim is true in freeplay, localUnlimited is the game's infinite boost
-- (freeplayBoost or a shot with infinite boost), freeplayGoals is the
-- "Goals: On/Off" pause toggle. Shown in the Home Freeplay card.
local function freeplayText(localSim, unlimited, goalsOn)
	if localSim ~= true then
		return "Not in freeplay"
	end
	local boost = (unlimited == true) and "Infinite boost" or "Normal boost"
	local goals = (goalsOn == false) and "Goals off" or "Goals on"
	return "Freeplay  ·  " .. boost .. "  ·  " .. goals .. "  ·  No clock  ·  No score"
end

-- Next action on the results screen, same as ResultsScreen.lua setButtons:
-- private: rematch when the host can start one, else wait for the host;
-- tournament: back to bracket (no queue); party follower: wait for the
-- party leader; match server: next match; ranked: playRanked (mutators
-- sends { mutators = true, sizes = {} }, else the team size); else
-- playPublic with the mode and size. Returns act, arg, wait text.
local function nextQueueAction(res, session)
	local r = type(res) == "table" and res or nil
	local s = type(session) == "table" and session or {}
	local kind = tostring((r and r.kind) or s.kind or "")
	if kind == "private" then
		if r and r.canRematch == true then
			return "rematch", nil, ""
		end
		return "", nil, "WAITING FOR HOST"
	end
	if kind == "tournament" then
		return "", nil, "BACK TO BRACKET"
	end
	if r and r.partyFollower then
		return "", nil, "WAITING FOR LEADER"
	end
	if r and r.matchServer then
		return "nextMatch", nil, ""
	end
	if r and r.ranked then
		if r.mode == "mutators" then
			return "playRanked", { mutators = true, sizes = {} }, ""
		end
		return "playRanked", clampSize("soccar", r.teamSize or queueSize(s)), ""
	end
	local rmode = queueModeFor((r and r.mode) or queueMode(s), "casual")
	local rsize = clampSize(rmode, (r and r.teamSize) or queueSize(s))
	return "playPublic", { size = rsize, mode = rmode }, ""
end

-- Goal toast from the game "goal" fx event: ("goal", team, x, y,
-- scorerSlot, speed in m/s). ClientHUD shows km/h only when speed > 0 and
-- the mode is not hoops or volleyball (ClientHUD.lua GoalSpeed.kmh); for
-- hoops and volleyball it shows the mode word instead (Modes.lua word:
-- BASKET! / POINT!, ClientHUD.lua goal phase).
-- CARNET_LocalPlay sets scorerSlot to the local slot when the local player
-- touched the ball last and the local team scored, so the toast says YOU.
-- ClientHUD.lua shows Own Goal when the scorer slot is not in the roster
-- (scorerSlot 0 or nil), so the toast says OWN GOAL then.
local function goalSpeedText(ev, myTeam, mode, mySlot, own, scorer, info)
	if type(ev) ~= "table" then
		return ""
	end
	local m = tostring(mode or "")
	local txt
	if m == "hoops" or m == "volleyball" then
		txt = (m == "hoops") and "BASKET!" or "POINT!"
	else
		local speed = tonumber(ev.speed) or 0
		if speed <= 0 then
			return ""
		end
		txt = string.format("GOAL  %d km/h", math.floor(speed * 3.6 + 0.5))
	end
	local isYou = false
	if own then
		txt = txt .. "  ·  OWN GOAL"
	elseif ev.team == 1 or ev.team == 2 then
		if ev.team == myTeam and mySlot ~= nil and ev.slot ~= nil and ev.slot == mySlot then
			isYou = true
			txt = txt .. "  ·  YOU"
		else
			txt = txt .. ((ev.team == myTeam) and "  ·  YOUR TEAM" or "  ·  OTHER TEAM")
		end
	end
	local sc = tostring(scorer or "")
	if sc ~= "" and not own and not isYou then
		txt = txt .. "  ·  " .. sc
		if type(info) == "table" then
			local stitle = ""
			local rawTitle = info.title
			if type(rawTitle) == "table" and type(rawTitle.text) == "string" then
				stitle = rawTitle.text
			elseif type(rawTitle) == "string" then
				stitle = rawTitle
			end
			if stitle ~= "" then
				txt = txt .. "  ·  " .. stitle
			end
			local sstreak = tonumber(info.streak) or 0
			if sstreak > 0 then
				txt = txt .. "  ·  streak " .. tostring(math.floor(sstreak))
			end
		end
	end
	return txt
end

-- Save toast from the game "save" fx event (ClientWorld.lua u385.save:
-- "save", slot). Says big block for your own save, teammate or rival.
local function saveText(mine, mate)
	if mine then
		return "SAVE  big block"
	end
	if mate then
		return "SAVE  teammate"
	end
	return "SAVE  rival"
end

-- Server notice toast (ClientState "notice" event: text, kind). Badge
-- notices get the BADGE tag, other server text gets NOTICE.
local function noticeText(text, kind)
	local t = tostring(text or "")
	if t == "" then
		return ""
	end
	if kind == "badge" then
		return "BADGE  " .. t
	end
	return "NOTICE  " .. t
end

-- Admin announcement toast (ClientState "announce" event: { text, name }).
local function announceText(p)
	if type(p) ~= "table" then
		return ""
	end
	local t = tostring(p.text or "")
	if t == "" then
		return ""
	end
	local name = tostring(p.name or "")
	if name ~= "" then
		return "ANNOUNCE  " .. name .. ": " .. t
	end
	return "ANNOUNCE  " .. t
end

-- Toolbox pick toast (ClientState "cratePick" event, ClientMenu.lua:
-- { ok, kind, id, dupe }). kind "item" is a new item or a duplicate,
-- kind "crate" is another toolbox.
local function cratePickText(p)
	if type(p) ~= "table" or p.ok ~= true then
		return ""
	end
	if p.kind == "item" then
		if p.dupe == true then
			return "TOOLBOX  duplicate"
		end
		return "TOOLBOX  new item"
	end
	if p.kind == "crate" then
		return "TOOLBOX  crate"
	end
	return "TOOLBOX  item"
end

-- Extra You card text from the game profile: the player title
-- (profile.title via LocData.title, ClientMenu.lua) and the Not Saved
-- warning when profile.persistent is false.
local function youExtraText(titleLabel, persistent, vip)
	local parts = {}
	local t = tostring(titleLabel or "")
	if t ~= "" then
		parts[#parts + 1] = "Title " .. t
	end
	if persistent == false then
		parts[#parts + 1] = "Not saved"
	end
	if vip == true then
		parts[#parts + 1] = "VIP +25% XP"
	end
	if #parts == 0 then
		return ""
	end
	return "  ·  " .. table.concat(parts, "  ·  ")
end

-- Join gift toast from profile.joinGift (item id, HomeScreen.lua showJoinGift)
-- and the item name from LocData.item.
local function joinGiftText(gift, itemName)
	if type(gift) ~= "string" or gift == "" then
		return ""
	end
	local nm = tostring(itemName or "")
	if nm ~= "" then
		return "JOIN GIFT  " .. nm
	end
	return "JOIN GIFT  ready"
end

-- Lost win streak notice from profile.stats.lostStreak and the restore
-- price in profile.shop.prices.streak_restore (HomeScreen.lua
-- offerStreakRestore shows the popup when lostStreak >= 2).
local function lostStreakText(lost, price)
	local n = tonumber(lost) or 0
	if n < 2 then
		return ""
	end
	local p = tonumber(price) or 0
	if p > 0 then
		return string.format("STREAK LOST  %d wins  ·  restore %d", math.floor(n + 0.5), math.floor(p + 0.5))
	end
	return string.format("STREAK LOST  %d wins", math.floor(n + 0.5))
end

-- Inventory line for the You card: owned items (profile.owned[id] == true)
-- and equipped items (profile.equipped[slot] = id), ClientState.lua
-- owned() and equipped().
local function ownedText(owned, equipped)
	local nOwned = 0
	if type(owned) == "table" then
		for _, v in pairs(owned) do
			if v == true then
				nOwned = nOwned + 1
			end
		end
	end
	local nEquipped = 0
	if type(equipped) == "table" then
		for _, v in pairs(equipped) do
			if v ~= nil and v ~= false and v ~= "" then
				nEquipped = nEquipped + 1
			end
		end
	end
	local parts = {}
	if nOwned > 0 then
		parts[#parts + 1] = tostring(nOwned) .. " owned"
	end
	if nEquipped > 0 then
		parts[#parts + 1] = tostring(nEquipped) .. " equipped"
	end
	if #parts == 0 then
		return ""
	end
	return "  ·  " .. table.concat(parts, "  ·  ")
end

-- Starter hint from profile.tutorialDone, profile.openedToolbox,
-- profile.drawTier and profile.crates (ClientMenu.lua firstToolboxWaiting
-- and HomeScreen.lua tutorial pip).
local function starterHintText(tutorialDone, openedToolbox, drawTier, crates)
	if tutorialDone ~= true then
		return "TUTORIAL  not done yet"
	end
	if openedToolbox == false then
		local has = drawTier ~= nil and drawTier ~= false
		if not has and type(crates) == "table" then
			for _, v in pairs(crates) do
				if (tonumber(v) or 0) > 0 then
					has = true
					break
				end
			end
		end
		if has then
			return "TOOLBOX  first one waiting"
		end
	end
	return ""
end

-- Double bolts offer from the results screen (ResultsScreen.lua
-- refreshDouble): profile.stats.doubleBolts > 0 shows the Double button
-- with the price profile.shop.prices.double_bolts.
local function doubleBoltsText(count, price)
	local n = tonumber(count) or 0
	if n <= 0 then
		return ""
	end
	local p = tonumber(price) or 0
	if p > 0 then
		return string.format("DOUBLE BOLTS  ready  ·  %d", math.floor(p + 0.5))
	end
	return "DOUBLE BOLTS  ready"
end

-- Active mutators (Tuning.Mutators): only the values that differ from the
-- default are shown. Empty when the match uses the standard rules.
local function mutatorsText(mut)
	if type(mut) ~= "table" then
		return ""
	end
	local parts = {}
	local function addMut(label, key, def)
		local v = tonumber(mut[key])
		if v and math.abs(v - def) > 1e-6 then
			local t = string.format("%.2f", v)
			t = string.gsub(t, "%.?0+$", "")
			parts[#parts + 1] = label .. " " .. t
		end
	end
	addMut("Gravity", "gravityScale", 1)
	addMut("Car", "vehicleScale", 1)
	addMut("Ball", "ballScale", 1)
	addMut("Ball gravity", "ballGravityScale", 1)
	addMut("Jumps", "maxJumps", 1)
	addMut("Boost", "maxBoostScale", 1)
	addMut("Boost power", "boostStrengthScale", 1)
	addMut("Boost regen", "boostRegenScale", 1)
	addMut("Ball bounce", "ballBounceScale", 1)
	addMut("Ball speed", "ballSpeedCapScale", 1)
	addMut("Ground grip", "groundControlScaler", 1)
	addMut("Air grip", "airControlScaler", 1)
	if mut.carCollision == true then
		parts[#parts + 1] = "Car bumps"
	end
	if mut.ball == "cube" then
		parts[#parts + 1] = "Ball cube"
	elseif mut.ball == "puck" then
		parts[#parts + 1] = "Ball puck"
	end
	if mut.seek == true then
		parts[#parts + 1] = "Seek"
	end
	if mut.goaltend == "noBoostAndJump" then
		parts[#parts + 1] = "Goal lock"
	end
	if mut.starterHelp == true or mut.starterHelp == 1 or mut.starterHelp == 2 then
		parts[#parts + 1] = "Starter help"
	end
	if #parts == 0 then
		return ""
	end
	return table.concat(parts, "  ·  ")
end

-- Game settings from ClientState.settings (ClientState.lua defaults):
-- camera, aim, roll, effects, music and social toggles. Shown in the Tune
-- page Game settings card.
local function gameSettingsText(s)
	if type(s) ~= "table" then
		return "No game settings yet"
	end
	local camMode = type(s.camMode) == "string" and s.camMode or "auto"
	local camSmooth = type(s.camSmooth) == "string" and s.camSmooth or "normal"
	local attackSide = type(s.attackSide) == "string" and s.attackSide or "left"
	local zoom = tonumber(s.camZoom) or 1
	if zoom < 0.8 then
		zoom = 0.8
	elseif zoom > 1.4 then
		zoom = 1.4
	end
	local gfx = type(s.gfx) == "string" and s.gfx or "high"
	local goalFx = type(s.goalFx) == "string" and s.goalFx or "all"
	local function onOff(v, def)
		if v == nil then
			v = def
		end
		return v and "on" or "off"
	end
	local l1 = string.format("Camera %s  ·  Zoom %.1f  ·  Smooth %s  ·  Side %s", camMode, zoom, camSmooth, attackSide)
	local l2 = string.format("Aim %s  ·  Roll %s  ·  Stick roll %s  ·  Jump boost %s", (s.mouseAim == true) and "mouse" or "stick", (s.rollToggle == true) and "toggle" or "hold", onOff(s.stickRoll, true), onOff(s.jumpBoostButton, false))
	local l3 = string.format("Effects %s  ·  Low fx %s  ·  Shake %s  ·  Goal fx %s  ·  Music %s", gfx, onOff(s.lowEffects, false), (s.reducedShake == true) and "reduced" or "on", goalFx, onOff(s.music, true))
	local l4 = string.format("Quick chat %s  ·  Popups %s  ·  Trades %s  ·  Help %s", onOff(s.quickChat, true), onOff(s.actionPopups, true), onOff(s.trades, true), onOff(s.showHelp, true))
	local function audioPct(v, def)
		local n = tonumber(v)
		if n == nil then
			n = def
		end
		return math.floor(clamp(n, 0, 1) * 100 + 0.5)
	end
	local l5 = string.format("Audio %d%%  ·  Music %d%%  ·  Goal %d%%  ·  Pin %d%%  ·  Match music %s", audioPct(s.volume, 1), audioPct(s.musicVol, 1), audioPct(s.goalVol, 1), audioPct(s.pinVol, 1), onOff(s.matchMusic, true))
	local l6 = string.format("Goal flashes %s  ·  Freeplay music %s  ·  Lock stick %s  ·  Air roll %s  ·  Touch %s", onOff(s.goalFlashes, true), onOff(s.freeplayMusic, false), onOff(s.lockJoystick, false), onOff(s.rollButtonAir, false), onOff(s.touch, false))
	return table.concat({ l1, l2, l3, l4, l5, l6 }, "\n")
end

-- Volleyball net (ArenaProfile.lua ModeData.volleyball): a ball-only
-- forcefield at x = 0 from 0.525 m to 8.225 m (corners -110..660 UU lifted
-- by 1.625 m) and the ball radius is 1.5 m, so the ball center must cross
-- above 9.725 m. The net spline (StaticLevel) runs from 1.625 m to 4.925 m,
-- so cars can drive under it. The goal is the floor on the other side
-- (score = "touch", floor boxes x 5.62..20.97 and -20.79..-6.05 m).
local function volleyClearY()
	return 8.225 + 1.5 + 0.25
end

-- True when the predicted ball path crosses the net to the other side. The
-- prediction world uses the same arena, so a low ball that hits the net
-- wall stays on our side and never crosses.
local function volleyCrosses(path, sign)
	if type(path) ~= "table" then
		return false
	end
	for i = 1, #path do
		local p = path[i]
		if p.x * sign > 0.5 then
			return p.y >= volleyClearY() - 0.5
		end
	end
	return false
end

-- Lob aim for volleyball: scan hit angles from the ball so the ball clears
-- the net wall and lands inside the opponent's floor box. Returns the aim
-- point (0.6 s along the hit) and whether it lands in the box.
local function volleyLob(bx, by, sign, oppGoal, speed)
	local v = tonumber(speed) or 16
	local g = 9.81 * 0.9
	local clearY = volleyClearY()
	local x1 = oppGoal and tonumber(oppGoal.x1) or (sign * 5.6)
	local x2 = oppGoal and tonumber(oppGoal.x2) or (sign * 21.0)
	local lo, hi = math.min(x1, x2), math.max(x1, x2)
	local floorY = 1.58
	local best, bestScore = nil, -1e9
	for deg = 30, 85, 2.5 do
		local th = math.rad(deg)
		local vx = sign * v * math.cos(th)
		local vy = v * math.sin(th)
		local t0 = -bx / vx
		if t0 > 0 then
			local y0 = by + vy * t0 - 0.5 * g * t0 * t0
			if y0 >= clearY then
				local disc = vy * vy + 2 * g * (by - floorY)
				if disc >= 0 then
					local tl = (vy + math.sqrt(disc)) / g
					local xl = bx + vx * tl
					local inBox = xl >= lo - 1.5 and xl <= hi + 1.5
					local score
					if inBox then
						score = 10 - math.abs(xl - (lo + hi) / 2) * 0.2 + (y0 - clearY) * 0.1
					elseif xl * sign > 0 then
						score = 1 - math.abs(xl - (lo + hi) / 2) * 0.05
					else
						score = -1e9
					end
					if score > bestScore then
						bestScore = score
						best = { ax = bx + vx * 0.6, ay = by + vy * 0.6, scores = inBox, xl = xl, y0 = y0 }
					end
				end
			end
		end
	end
	if not best then
		return sign * 1.0, 15.5, false
	end
	return best.ax, best.ay, best.scores
end

-- Arena bounds in bot units (metres). ArenaProfile.variant keeps extent in
-- UU (standard +-3328, top 2688; hoops -3083..3082, top 2602; volley
-- -3389..3380, top 2757) and studs.extent in studs (1 stud = 0.315789 m).
-- Standard has a goal line at 2560 UU, so the plan stays 1 m in front of it.
local function arenaBounds(arena)
	local minX, maxX, top = -24.5, 24.5, 12.0
	if type(arena) == "table" then
		local ext = type(arena.extent) == "table" and arena.extent or nil
		local se = (type(arena.studs) == "table" and type(arena.studs.extent) == "table") and arena.studs.extent or nil
		if ext then
			minX = (tonumber(ext.minX) or -3328) / 100
			maxX = (tonumber(ext.maxX) or 3328) / 100
			top = (tonumber(ext.top) or 2688) / 100
		elseif se then
			minX = (tonumber(se.minX) or -105.4) * 0.315789
			maxX = (tonumber(se.maxX) or 105.4) * 0.315789
			top = (tonumber(se.top) or 85.1) * 0.315789
		end
		local gl = tonumber(arena.goalLine)
		if gl and gl > 0 then
			local lim = gl / 100 - 1.0
			minX = math.max(minX, -lim)
			maxX = math.min(maxX, lim)
		else
			minX = minX + 1.5
			maxX = maxX - 1.5
		end
		top = top - 1.0
	end
	if minX > maxX then
		minX, maxX = -24.5, 24.5
	end
	if top < 12.0 then
		top = 12.0
	end
	return { minX = minX, maxX = maxX, top = top }
end

-- Contact reach scale from mutators: Tuning.Mutators ballScale and
-- vehicleScale (World.new scales the ball radius by ballScale and the car
-- box and suspension by vehicleScale via CarPresets.scaled).
local function mutReach(mut)
	if type(mut) ~= "table" then
		return 1.0
	end
	local bs = tonumber(mut.ballScale) or 1
	local vs = tonumber(mut.vehicleScale) or 1
	return clamp((bs + vs) / 2, 0.6, 2.0)
end

-- Network jitter from ClientState.jitterWindow: the game keeps the last 2 s
-- of snapshot age (server time minus snapshot time) and widens its interp
-- buffer by max - min + 0.035 s (ClientState.stepInterp, 0.055..0.16 s).
-- Returns the spread in ms, or nil with fewer than 12 samples.
local function pingJitter(win)
	if type(win) ~= "table" or #win < 12 then
		return nil
	end
	local lo, hi = math.huge, -math.huge
	for i = 1, #win do
		local it = win[i]
		local v = type(it) == "table" and tonumber(it.v) or nil
		if v then
			if v < lo then
				lo = v
			end
			if v > hi then
				hi = v
			end
		end
	end
	if lo == math.huge then
		return nil
	end
	local ms = (hi - lo) * 1000
	if ms < 0 then
		ms = 0
	end
	return math.floor(ms + 0.5)
end

-- Ball lead in seconds for the aim point: 0.05 s base, half the ping
-- (clamped to 0.15 s) and half the jitter (clamped to 0.08 s).
local function netLead(ping, jitter)
	local p = tonumber(ping) or 0
	local j = tonumber(jitter) or 0
	return 0.05 + clamp(p / 2000, 0, 0.15) + clamp(j / 2000, 0, 0.08)
end

-- Game net RTT warning: ClientHUD.lua shows "Ping {ms} ms · Too High To Play"
-- when ClientState.netLive and the CARNET client RTT is over MAX_RTT
-- (0.3 s, CARNET_Client.lua). Returns the RTT in ms or nil.
local function netWarnMs(netLive, netRtt)
	local rtt = tonumber(netRtt) or 0
	if netLive and rtt > 0.3 then
		return math.floor(rtt * 1000 + 0.5)
	end
	return nil
end

-- Ping text for the Server card: "42 ms", or the game's own RTT with the
-- warning ("320 ms  ·  Too high to play") when the game says it is too high.
local function pingText(ms, netLive, netRtt)
	local w = netWarnMs(netLive, netRtt)
	if w then
		return string.format("%d ms  ·  Too high to play", w)
	end
	if ms then
		return tostring(ms) .. " ms"
	end
	return "-"
end

-- Game interpolation delay from ClientState.interp (ClientState.stepInterp:
-- 0.055..0.16 s, the buffer the game uses to render remote objects).
local function interpText(interp)
	local v = tonumber(interp)
	if not v or v <= 0 then
		return "-"
	end
	return string.format("%d ms", math.floor(v * 1000 + 0.5))
end

-- Boost reserve scaled by the mutator tank size: Vehicle.lua sets the max
-- fuel to maxBoostFuel * mut.maxBoostScale (100 * scale, or infinite when
-- below 0). Keeps the 30 fuel reserve (10 near the ball) on a normal tank.
local function boostReserve(mut, d)
	local scale = 1
	if type(mut) == "table" then
		local s = tonumber(mut.maxBoostScale)
		if s and s > 0 then
			scale = clamp(s, 0.25, 4.0)
		end
	end
	local near = (tonumber(d) or 99) < 6
	return (near and 10 or 30) * scale
end

-- Speed of the car along the boost direction (Vehicle.lua tickBoost): the
-- boost pushes 0.8 * stick + 0.2 * car forward (boostInputDirectionRatio
-- 0.8), or the car forward when the stick is zero. The game adds no boost
-- speed when this is already 22 m/s or more (maxBoostSpeed 2200 UU/s).
local function boostAlong(vx, vy, fwdX, fwdY, sx, sy)
	local fx, fy = tonumber(fwdX) or 0, tonumber(fwdY) or 0
	local fl = len(fx, fy)
	if fl > 1e-8 then
		fx, fy = fx / fl, fy / fl
	else
		fx, fy = 1, 0
	end
	local stx, sty = tonumber(sx) or 0, tonumber(sy) or 0
	local sl = len(stx, sty)
	local dirX, dirY = fx, fy
	if sl > 1e-8 then
		dirX = fx * 0.2 + (stx / sl) * 0.8
		dirY = fy * 0.2 + (sty / sl) * 0.8
	end
	return (tonumber(vx) or 0) * dirX + (tonumber(vy) or 0) * dirY
end

-- Game act names that confirm a shot in the Shot Trainer (ActionPredict.lua):
-- aerial needs 0.35 s in the air, ball speed over 30 and ball y over 10 studs;
-- fliphit and powershot come from a flip hit; critical is a dodge shot
-- (ActionPredict.onActionShot).
local FX_SHOT_ACTS = {
	["AERIAL"] = { "aerial" },
	["CEILING SHOT"] = { "aerial" },
	["BACKBOARD"] = { "aerial" },
	["PURPLE SHOT"] = { "aerial", "fliphit", "powershot", "critical" },
	["FLIP SHOT"] = { "fliphit", "powershot", "critical" },
	["GOLD SHOT"] = { "fliphit", "powershot", "critical" },
	["WHITE SHOT"] = { "fliphit", "powershot", "critical" },
	["DRIBBLE FLICK"] = { "fliphit", "powershot", "critical" },
	["STALL TO GOLD"] = { "fliphit", "powershot", "critical" },
	["STALL TO PURPLE"] = { "aerial", "fliphit", "powershot", "critical" },
}

local function fxActNames(shotName)
	local list = FX_SHOT_ACTS[tostring(shotName or "")]
	return list or {}
end

-- True when the game awarded one of the shot's acts at or after since.
local function fxActHit(log, shotName, since)
	if type(log) ~= "table" then
		return false
	end
	local names = fxActNames(shotName)
	if #names == 0 then
		return false
	end
	local t0 = tonumber(since) or 0
	for i = #log, 1, -1 do
		local it = log[i]
		if type(it) == "table" and (tonumber(it.t) or 0) >= t0 then
			for j = 1, #names do
				if it.n == names[j] then
					return true
				end
			end
		end
	end
	return false
end

-- Coach hit line from the game "hit" fx event (ActionPredict.lua onTouch:
-- "hit", x, y, approach speed, ball speed, slot, angle). Empty until the
-- first hit over 8 m/s.
local function hitText(hits, topHit)
	local n = tonumber(hits) or 0
	if n <= 0 then
		return ""
	end
	return string.format("  |  hits %d  top %d m/s", n, math.floor((tonumber(topHit) or 0) + 0.5))
end

-- Coach ball speed line (same "hit" fx event, ball speed in m/s). Empty under 8 or before any hit.
function Stats.ballTopText(hits, topBall)
	if (tonumber(hits) or 0) <= 0 then
		return ""
	end
	local tb = tonumber(topBall) or 0
	if tb < 8 then
		return ""
	end
	return string.format("  |  ball top %d m/s", math.floor(tb + 0.5))
end

-- Stall reset from the car jump/dodge counters or the game's own flip reset
-- event (CARNET_LocalPlay emits fx "flipreset" on the car ballreset event,
-- Vehicle.applyBallReset). Both can fire on the same reset, so a 0.25 s
-- window counts it once. Returns gotReset and the new last fx reset time.
local function stallReset(counterReset, fxAt, lastFxAt, lastResetAt, now)
	local t = tonumber(now) or 0
	local fx = tonumber(fxAt) or 0
	local lastFx = tonumber(lastFxAt) or 0
	local fresh = fx > lastFx
	local got = (counterReset == true or fresh) and (t - (tonumber(lastResetAt) or -99) > 0.25)
	return got, (fresh and fx or lastFx)
end

-- Players in the selected queue from ClientState.population:
-- c<size>_<mode> for casual, r<size> playing and sr<size> searching for ranked.
local function queuePopulationText(pop, mode, size, typ)
	if type(pop) ~= "table" or pop.off then
		return ""
	end
	local effMode = queueModeFor(mode, typ)
	local effSize = clampSize(effMode, size)
	local parts = {}
	if tostring(typ or "casual") == "ranked" then
		parts[#parts + 1] = string.format("%d playing", tonumber(pop["r" .. tostring(effSize)]) or 0)
		local searching = tonumber(pop["sr" .. tostring(effSize)]) or 0
		if searching > 0 then
			parts[#parts + 1] = string.format("%d searching", searching)
		end
	else
		parts[#parts + 1] = string.format("%d playing", tonumber(pop["c" .. tostring(effSize) .. "_" .. effMode]) or 0)
	end
	return table.concat(parts, "  ·  ")
end

-- Live queue status from ClientState.queue (waited, state, ranked, mode, size,
-- sizes, here, window, cross, botFillAfter, party, waiting).
local function queueStatusText(queue, elapsed, pop, mode, size, typ)
	local effMode = queueModeFor(mode, typ)
	local effSize = clampSize(effMode, size)
	local head
	if type(queue) == "table" then
		local waited = (tonumber(queue.waited) or 0) + (tonumber(elapsed) or 0)
		local name
		if queue.state == "teleporting" then
			name = "MATCH FOUND"
		elseif queue.ranked then
			local sizes = type(queue.sizes) == "table" and queue.sizes or { queue.size }
			local parts = {}
			for i = 1, #sizes do
				parts[#parts + 1] = tostring(sizes[i]) .. "V" .. tostring(sizes[i])
			end
			name = "RANKED " .. (#parts > 0 and table.concat(parts, "/") or (tostring(effSize) .. "V" .. tostring(effSize)))
		else
			local qm = sanitizeMode(queue.mode or effMode)
			local qs = tonumber(queue.size) or effSize
			if type(queue.modes) == "table" and #queue.modes > 1 then
				local sizes = type(queue.sizes) == "table" and queue.sizes or { qs }
				local parts = {}
				for i = 1, #sizes do
					parts[#parts + 1] = tostring(sizes[i]) .. "V" .. tostring(sizes[i])
				end
				name = "MINIGAMES " .. (#parts > 0 and table.concat(parts, "/") or (tostring(qs) .. "V" .. tostring(qs)))
			else
				name = string.upper(qm) .. " " .. tostring(qs) .. "V" .. tostring(qs)
			end
		end
		if (tonumber(queue.party) or 0) > 1 then
			name = "PARTY OF " .. tostring(tonumber(queue.party)) .. "  ·  " .. name
		end
		head = name .. "  ·  " .. clockText(waited)
		if queue.state == "teleporting" then
			head = head .. (queue.waiting and "  ·  waiting for players" or "  ·  joining the match server")
		elseif queue.ranked then
			head = head .. string.format("  ·  %d searching  ·  ±%d", tonumber(queue.here) or 1, tonumber(queue.window) or 0)
		else
			local here = tonumber(queue.here) or 0
			local left = math.ceil((tonumber(queue.botFillAfter) or 0) - waited)
			if here > 1 then
				head = head .. string.format("  ·  %d waiting on this server", here)
			elseif queue.cross then
				head = head .. "  ·  looking on all servers"
			end
			if left > 0 then
				head = head .. string.format("  ·  starts in %ds", left)
			else
				head = head .. "  ·  starting match"
			end
		end
		if queue.follower then
			head = head .. "  ·  leader queued"
		end
	else
		head = string.format("Not in queue  ·  %s %dV%d", string.upper(effMode), effSize, effSize)
		local popIdle = queuePopulationText(pop, effMode, effSize, typ)
		if popIdle ~= "" then
			head = head .. "  ·  " .. popIdle
		end
		return head .. "\n" .. modeTip(effMode)
	end
	local popTxt = queuePopulationText(pop, effMode, effSize, typ)
	if popTxt == "" then
		return head
	end
	return head .. "\n" .. popTxt
end

-- Queue wait key for one queue: mode:size:type.
local function queueWaitKey(mode, size, typ)
	local effMode = queueModeFor(mode, typ)
	local effSize = clampSize(effMode, size)
	return effMode .. ":" .. tostring(effSize) .. ":" .. tostring(typ or "casual")
end

-- Add one queue wait (seconds) to the saved wait table.
local function queueWaitAdd(waits, key, secs)
	local out = {}
	if type(waits) == "table" then
		for k, v in pairs(waits) do
			if type(v) == "table" then
				out[k] = { n = tonumber(v.n) or 0, t = tonumber(v.t) or 0 }
			end
		end
	end
	local s = tonumber(secs) or 0
	if type(key) == "string" and key ~= "" and s > 0 then
		local rec = out[key] or { n = 0, t = 0 }
		rec.n = rec.n + 1
		rec.t = rec.t + s
		out[key] = rec
	end
	return out
end

-- Average queue wait for one queue: "Avg wait 0:42 (3)".
local function queueWaitText(waits, mode, size, typ)
	if type(waits) ~= "table" then
		return ""
	end
	local rec = waits[queueWaitKey(mode, size, typ)]
	if type(rec) ~= "table" then
		return ""
	end
	local n = tonumber(rec.n) or 0
	local t = tonumber(rec.t) or 0
	if n <= 0 or t <= 0 then
		return ""
	end
	return string.format("Avg wait %s (%d)", clockText(t / n), n)
end

-- Queue status prefix when Auto Queue waits for the party leader
-- (ClientState.partySize and ClientState.isPartyLeader).
local function partyNames(party)
	if type(party) ~= "table" or type(party.members) ~= "table" then
		return ""
	end
	local names = {}
	for i = 1, #party.members do
		local m = party.members[i]
		local nm = type(m) == "table" and tostring(m.name or "") or ""
		if nm ~= "" and #names < 4 then
			names[#names + 1] = nm
		end
	end
	return table.concat(names, ", ")
end

local function partyWaitLine(wait, partySize, names)
	if not wait then
		return ""
	end
	local n = tonumber(partySize) or 0
	local nm = tostring(names or "")
	local tag = (n > 1) and string.format("PARTY OF %d", n) or "PARTY"
	if nm ~= "" then
		tag = tag .. " (" .. nm .. ")"
	end
	return tag .. "  ·  waiting for leader  ·  "
end

-- Queue status text plus the saved average wait for this queue.
local function queueStatusLine(queue, elapsed, pop, mode, size, typ, waits)
	local txt = queueStatusText(queue, elapsed, pop, mode, size, typ)
	local wtxt = queueWaitText(waits, mode, size, typ)
	if wtxt == "" then
		return txt
	end
	local nl = string.find(txt, "\n", 1, true)
	if nl then
		return string.sub(txt, 1, nl - 1) .. "  ·  " .. wtxt .. string.sub(txt, nl)
	end
	return txt .. "  ·  " .. wtxt
end

-- Title case for roster titles, same rule as ClientHUD.lua titleCase.
local function titleCase(s)
	return string.gsub(string.lower(tostring(s or "")), "(%a)([%w']*)", function(a, b)
		return string.upper(a) .. b
	end)
end

-- Rival card text: name, roster title and streak, goals conceded, high
-- balls and the W/L record (ClientHUD.lua roster: title.text, streak).
local function rivalText(name, rec, info)
	local r = type(rec) == "table" and rec or {}
	local inf = type(info) == "table" and info or {}
	local txt = "RIVAL  " .. tostring(name or "rival")
	local title = tostring(inf.title or "")
	if title ~= "" then
		txt = txt .. "  ·  " .. title
	end
	local streak = tonumber(inf.streak) or 0
	if streak > 0 then
		txt = txt .. "  ·  streak " .. tostring(streak)
	end
	if title ~= "" or streak > 0 then
		txt = txt .. "  ·  "
	else
		txt = txt .. "  "
	end
	txt = txt .. string.format("%d goals (%d high)", tonumber(r.g) or 0, tonumber(r.high) or 0)
	local w = tonumber(r.w) or 0
	local l = tonumber(r.l) or 0
	if w > 0 or l > 0 then
		txt = txt .. string.format("  ·  %dW %dL", w, l)
	end
	return txt
end

-- Per-mode records from Stats.data.modes (keys mode:size:type).
local function modesText(modes)
	if type(modes) ~= "table" then
		return "No mode data yet"
	end
	local parts = {}
	for i = 1, #MODES do
		local mode = MODES[i]
		local w, l, m = 0, 0, 0
		local prefix = mode .. ":"
		for k, v in pairs(modes) do
			if type(k) == "string" and string.sub(k, 1, #prefix) == prefix and type(v) == "table" then
				w = w + (tonumber(v.w) or 0)
				l = l + (tonumber(v.l) or 0)
				m = m + (tonumber(v.m) or 0)
			end
		end
		if m > 0 then
			parts[#parts + 1] = string.format("%s %dW %dL", string.upper(mode), w, l)
		end
	end
	if #parts == 0 then
		return "No mode data yet"
	end
	return table.concat(parts, "  ·  ")
end

-- Rank result lines from res.rank (ResultsScreen showRank): placement, tier
-- up or down, placement match, the MMR change (with the new total when the
-- game sends it) and the loss notes (teammate left, underdog bonus, top
-- scorer or lower rated team shield).
local function rankResultLines(rank)
	local out = {}
	if type(rank) ~= "table" then
		return out
	end
	local label = tostring(rank.label or rank.name or rank.tier or "")
	local tag = label ~= "" and ("  " .. string.upper(label)) or ""
	if rank.justPlaced then
		out[#out + 1] = { text = "PLACED" .. tag, good = true }
	elseif rank.tierUp then
		out[#out + 1] = { text = "RANK UP" .. tag, good = true }
	elseif rank.tierDown then
		out[#out + 1] = { text = "RANK DOWN" .. tag, good = false }
	elseif rank.placed == false then
		out[#out + 1] = { text = "PLACEMENT MATCH" .. tag, good = true }
	end
	local change = tonumber(rank.change)
	if change and change ~= 0 then
		local n = math.floor(change + 0.5)
		if n ~= 0 then
			local mmr = tonumber(rank.mmr)
			if mmr and mmr > 0 then
				out[#out + 1] = { text = string.format("MMR  %d  %s%d", math.floor(mmr + 0.5), n >= 0 and "+" or "", n), good = n >= 0 }
			else
				out[#out + 1] = { text = string.format("MMR  %s%d", n >= 0 and "+" or "", n), good = n >= 0 }
			end
		end
	end
	if rank.reduced then
		out[#out + 1] = { text = "LOSS REDUCED  teammate left", good = true }
	end
	if rank.boosted then
		out[#out + 1] = { text = "UNDERDOG BONUS", good = true }
	end
	if rank.shielded then
		if rank.shielded == "top" then
			out[#out + 1] = { text = "LOSS REDUCED  top scorer", good = true }
		elseif rank.shielded == "both" then
			out[#out + 1] = { text = "LOSS REDUCED  top scorer, lower rated team", good = true }
		else
			out[#out + 1] = { text = "LOSS REDUCED  lower rated team", good = true }
		end
	end
	return out
end

-- MVP rule from ResultsScreen.mvpOf: top points on the board, must be active
-- and score at least one point.
local function mvpCheck(players, mySlot)
	if type(players) ~= "table" or mySlot == nil then
		return false
	end
	local me = players[mySlot]
	if type(me) ~= "table" or me.active == false then
		return false
	end
	local mine = tonumber(me.points) or 0
	if mine <= 0 then
		return false
	end
	for _, p in pairs(players) do
		if type(p) == "table" and (tonumber(p.points) or 0) > mine then
			return false
		end
	end
	return true
end

-- Highlights: last 12 big moments (goal, save, win, loss) with time and score.
function Stats.addHighlight(kind, score, mode, clock)
	if type(Stats.data.highlights) ~= "table" then
		Stats.data.highlights = {}
	end
	local list = Stats.data.highlights
	table.insert(list, {
		k = tostring(kind),
		s = tostring(score or ""),
		m = tostring(mode or ""),
		c = tostring(clock or ""),
		t = os.time(),
	})
	while #list > 12 do
		table.remove(list, 1)
	end
	Stats.dirty = true
end

function Stats.lastHighlight()
	local list = Stats.data.highlights
	if type(list) ~= "table" or #list == 0 then
		return nil
	end
	return list[#list]
end

function Stats.clipText(n)
	local list = Stats.data.highlights
	if type(list) ~= "table" or #list == 0 then
		return nil
	end
	n = tonumber(n) or 1
	local parts = {}
	for i = math.max(1, #list - n + 1), #list do
		local h = list[i]
		local ok, stamp = pcall(function()
			return os.date("%H:%M:%S", h.t)
		end)
		parts[#parts + 1] = string.format("%s %s (%s) at %s", tostring(h.k), tostring(h.s), tostring(h.m), (ok and stamp) or "?")
	end
	if #parts == 1 then
		return "Sidestrike Wraith clip: " .. parts[1]
	end
	return "Sidestrike Wraith clips: " .. table.concat(parts, " | ")
end

function Stats.lastMatchText()
	local list = Stats.data.matches
	if type(list) ~= "table" or #list == 0 then
		return "No matches yet"
	end
	local m = list[#list]
	local res = "D"
	if tonumber(m.w) == 1 then
		res = "W"
	elseif tonumber(m.d) ~= 1 then
		res = "L"
	end
	local txt = string.format("%s %s-%s", res, tostring(m.my or 0), tostring(m.op or 0))
	local tt = matchTimeText(m)
	if tt ~= "" then
		txt = txt .. "  " .. tt
	end
	txt = txt .. string.format("  G%s S%s ST%s", tostring(m.g or 0), tostring(m.s or 0), tostring(m.st or 0))
	if (tonumber(m.a) or 0) > 0 then
		txt = txt .. string.format("  A%d", tonumber(m.a) or 0)
	end
	if (tonumber(m.fr) or 0) > 0 then
		txt = txt .. string.format("  FR %d", tonumber(m.fr) or 0)
	end
	local tb = math.floor((tonumber(m.tb) or 0) + 0.5)
	if tb >= 8 then
		txt = txt .. string.format("  TB %d m/s", tb)
	end
	if type(m.mmr0) == "number" and type(m.mmr1) == "number" then
		local diff = math.floor((m.mmr1 - m.mmr0) + 0.5)
		txt = txt .. string.format("  %s%d MMR", diff >= 0 and "+" or "", diff)
	end
	if tonumber(m.mvp) == 1 then
		txt = txt .. "  MVP"
	end
	return txt .. "  " .. tostring(m.m or "")
end

function Stats.init()
	Stats.data = { v = 1, cv = 2, total = blankStats(), modes = {}, user = USER_ID }
	pcall(function()
		if HttpService and type(readfile) == "function" and type(isfile) == "function" and (not isfile(STATS_FILE)) and isfile(LEGACY_STATS_FILE) then
			local old = readfile(LEGACY_STATS_FILE)
			if type(old) == "string" and #old > 2 then
				local dec0 = HttpService:JSONDecode(old)
				if type(dec0) == "table" and (dec0.user == nil or tostring(dec0.user) == USER_ID) then
					dec0.user = USER_ID
					writefile(STATS_FILE, HttpService:JSONEncode(dec0))
				end
			end
		end
		if HttpService and type(readfile) == "function" and type(isfile) == "function" and isfile(STATS_FILE) then
			local raw = readfile(STATS_FILE)
			if type(raw) == "string" and #raw > 2 then
				local dec = HttpService:JSONDecode(raw)
				if type(dec) == "table" then
					if type(dec.total) == "table" then
						Stats.data.total = dec.total
					end
					if type(dec.modes) == "table" then
						Stats.data.modes = dec.modes
					end
					if type(dec.brain) == "table" then
						Stats.data.brain = dec.brain
					end
					if type(dec.opp) == "table" then
						Stats.data.opp = dec.opp
					end
					if type(dec.history) == "table" then
						Stats.data.history = dec.history
					end
					if type(dec.matches) == "table" then
						Stats.data.matches = dec.matches
					end
					if type(dec.daily) == "table" then
						Stats.data.daily = dec.daily
					end
					if type(dec.days) == "table" then
						Stats.data.days = dec.days
					end
					if dec.hatTrick then
						Stats.data.hatTrick = true
					end
					if type(dec.progress) == "table" then
						Stats.data.progress = dec.progress
					end
					if type(dec.rewards) == "table" then
						Stats.data.rewards = dec.rewards
					end
					if type(dec.lastReward) == "table" then
						Stats.data.lastReward = dec.lastReward
					end
					if tonumber(dec.mvps) then
						Stats.data.mvps = tonumber(dec.mvps)
					end
					if type(dec.highlights) == "table" then
						Stats.data.highlights = dec.highlights
					end
					if type(dec.ranks) == "table" then
						Stats.data.ranks = dec.ranks
					end
					if tonumber(dec.rankBadge) then
						Stats.data.rankBadge = tonumber(dec.rankBadge)
					end
					if type(dec.arenas) == "table" then
						Stats.data.arenas = dec.arenas
					end
					if type(dec.react) == "table" then
						Stats.data.react = dec.react
					end
					if type(dec.stall) == "table" then
						Stats.data.stall = dec.stall
					end
					if type(dec.shots) == "table" then
						Stats.data.shots = dec.shots
					end
					if type(dec.lastSession) == "table" then
						Stats.data.lastSession = dec.lastSession
					end
					if type(dec.sessionList) == "table" then
						Stats.data.sessionList = dec.sessionList
					end
					if type(dec.waits) == "table" then
						Stats.data.waits = dec.waits
					end
					if type(dec.acts) == "table" then
						Stats.data.acts = dec.acts
					end
					if type(dec.lastWarmup) == "table" then
						Stats.data.lastWarmup = dec.lastWarmup
					end
					if type(dec.rankGoal) == "table" then
						Stats.data.rankGoal = dec.rankGoal
					end
					if type(dec.aerial) == "table" then
						Stats.data.aerial = dec.aerial
					end
					if type(dec.kick) == "table" then
						Stats.data.kick = dec.kick
					end
					if type(dec.boostLab) == "table" then
						Stats.data.boostLab = dec.boostLab
					end
					if type(dec.speed) == "table" then
						Stats.data.speed = dec.speed
					end
					if type(dec.agent) == "table" then
						Stats.data.agent = dec.agent
					end
					-- Config version 2 = safe defaults. Older files keep the new defaults.
					if (tonumber(dec.cv) or 0) >= 2 and type(dec.config) == "table" then
						for k, v in pairs(dec.config) do
							if k ~= "enabled" and CONFIG[k] ~= nil and type(CONFIG[k]) == type(v) then
								CONFIG[k] = v
							end
						end
					end
				end
			end
		end
	end)
	CONFIG.queueMode = sanitizeMode(CONFIG.queueMode)
	CONFIG.queueSize = clampSize(queueModeFor(CONFIG.queueMode, CONFIG.queueType), CONFIG.queueSize)
end

function Stats.record(res, session)
	if type(res) ~= "table" then
		return
	end
	if Stats.lastResult == res then
		return
	end
	Stats.lastResult = res
	local me = nil
	if type(res.players) == "table" and res.mySlot then
		me = res.players[res.mySlot]
	end
	local acts = actsFromResult(res)
	Stats.data.acts = actsAdd(Stats.data.acts, acts)
	local goals = (me and tonumber(me.goals)) or 0
	local saves = (me and tonumber(me.saves)) or 0
	local assists = (me and tonumber(me.assists)) or 0
	local points = (me and tonumber(me.points)) or 0
	local mvp = mvpCheck(res.players, res.mySlot)
	Stats.mvpNow = mvp and true or nil
	if mvp then
		Stats.data.mvps = (tonumber(Stats.data.mvps) or 0) + 1
	end
	local win = res.winner ~= nil and res.winner ~= 0 and res.winner == res.myTeam
	local lose = res.winner ~= nil and res.winner ~= 0 and res.winner ~= res.myTeam
	local mode = tostring(res.mode or session.mode or "soccar")
	local size = tonumber(res.teamSize or session.teamSize) or 2
	local rankedNow = res.ranked
	if rankedNow == nil and session then
		rankedNow = session.ranked
	end
	local typ = rankedNow and "ranked" or "casual"
	local key = mode .. ":" .. tostring(size) .. ":" .. typ
	if type(Stats.data.modes) ~= "table" then
		Stats.data.modes = {}
	end
	if type(Stats.data.modes[key]) ~= "table" then
		Stats.data.modes[key] = blankStats()
	end
	local beforeModeWins = modeWins(Stats.data.modes, mode)
	if win then
		Stats.sessionW = (Stats.sessionW or 0) + 1
	elseif lose then
		Stats.sessionL = (Stats.sessionL or 0) + 1
	end
	local beforeTotal = {}
	if type(Stats.data.total) == "table" then
		for k, v in pairs(Stats.data.total) do
			beforeTotal[k] = v
		end
	end
	addOne(Stats.data.total, goals, saves, assists, points, win, lose)
	addOne(Stats.data.modes[key], goals, saves, assists, points, win, lose)
	-- per map (arena) stats
	local arenaId = "standard"
	pcall(function()
		if type(ClientState.arenaId) == "string" and ClientState.arenaId ~= "" then
			arenaId = ClientState.arenaId
		end
	end)
	if type(Stats.data.arenas) ~= "table" then
		Stats.data.arenas = {}
	end
	if type(Stats.data.arenas[arenaId]) ~= "table" then
		Stats.data.arenas[arenaId] = blankStats()
	end
	addOne(Stats.data.arenas[arenaId], goals, saves, assists, points, win, lose)
	local dk = todayKey()
	if type(Stats.data.daily) ~= "table" or Stats.data.daily.d ~= dk then
		Stats.data.daily = { d = dk, w = 0, l = 0, g = 0 }
	end
	local dl = Stats.data.daily
	if win then
		dl.w = (dl.w or 0) + 1
	elseif lose then
		dl.l = (dl.l or 0) + 1
	end
	dl.g = (dl.g or 0) + goals
	if type(Stats.data.days) ~= "table" then
		Stats.data.days = {}
	end
	local dd = Stats.data.days[dk]
	if type(dd) ~= "table" then
		dd = { w = 0, l = 0 }
		Stats.data.days[dk] = dd
	end
	if win then
		dd.w = (dd.w or 0) + 1
	elseif lose then
		dd.l = (dd.l or 0) + 1
	end
	dd.g = (dd.g or 0) + goals
	local dayKeys = {}
	for k in pairs(Stats.data.days) do
		dayKeys[#dayKeys + 1] = k
	end
	table.sort(dayKeys)
	while #dayKeys > 14 do
		Stats.data.days[table.remove(dayKeys, 1)] = nil
	end
	if win and (tonumber(CONFIG.dailyGoal) or 0) > 0 and (dl.w or 0) == (tonumber(CONFIG.dailyGoal) or 0) then
		Stats.dailyGoalHit = true
	end
	local hits = milestoneReached(beforeTotal, Stats.data.total)
	if win and beforeModeWins == 0 and modeWins(Stats.data.modes, mode) >= 1 then
		local bn = modeBadgeName(mode)
		if bn then
			hits[#hits + 1] = bn
		end
	end
	if goals >= 3 and not Stats.data.hatTrick then
		Stats.data.hatTrick = true
		hits[#hits + 1] = "Hat Trick"
	end
	if type(Stats.data.speed) == "table" and (tonumber(Stats.data.speed.best) or 0) > 0 then
		local spHits, spFlags = Stats.speedBadges(Stats.data.speed.best, Stats.data.speed.badges)
		Stats.data.speed.badges = spFlags
		for i = 1, #spHits do
			hits[#hits + 1] = spHits[i]
		end
	end
	Stats.milestoneHits = hits
	if type(Stats.data.history) ~= "table" then
		Stats.data.history = {}
	end
	local myScore, opScore = 0, 0
	if type(res.score) == "table" and res.myTeam then
		myScore = tonumber(res.score[res.myTeam]) or 0
		opScore = tonumber(res.score[res.myTeam == 1 and 2 or 1]) or 0
	end
	table.insert(Stats.data.history, { w = win and 1 or 0, d = (not win and not lose) and 1 or 0, my = myScore, op = opScore, m = mode })
	while #Stats.data.history > 8 do
		table.remove(Stats.data.history, 1)
	end
	-- match history: last 20 matches with score, goals, saves, stalls and MMR
	local extra = type(Stats.matchExtra) == "table" and Stats.matchExtra or {}
	if type(Stats.data.matches) ~= "table" then
		Stats.data.matches = {}
	end
	local dur = tonumber(res.duration) or 0
	if dur <= 0 then
		dur = nil
	end
	table.insert(Stats.data.matches, {
		w = win and 1 or 0,
		d = (not win and not lose) and 1 or 0,
		my = myScore,
		op = opScore,
		m = mode,
		g = goals,
		s = saves,
		a = assists,
		st = tonumber(extra.st) or 0,
		bc = tonumber(extra.bc) or 0,
		fr = tonumber(extra.fr) or 0,
		ce = tonumber(extra.ce) or 0,
		gs = tonumber(extra.gs) or 0,
		tb = tonumber(extra.tb) or 0,
		ot = res.overtime and 1 or nil,
		dur = dur,
		mvp = mvp and 1 or nil,
		mmr0 = tonumber(extra.mmr0),
		mmr1 = nil,
		t = os.time(),
	})
	while #Stats.data.matches > 20 do
		table.remove(Stats.data.matches, 1)
	end
	Stats.matchExtra = nil
	local reward = type(res.reward) == "table" and res.reward or nil
	if reward then
		if type(Stats.data.rewards) ~= "table" then
			Stats.data.rewards = { xp = 0, coins = 0, passXp = 0, matches = 0 }
		end
		local rw = Stats.data.rewards
		rw.xp = (rw.xp or 0) + (tonumber(reward.xp) or 0)
		rw.coins = (rw.coins or 0) + (tonumber(reward.coins) or 0) + (tonumber(reward.bonusCoins) or 0)
		rw.passXp = (rw.passXp or 0) + (tonumber(reward.passXp) or 0)
		rw.matches = (rw.matches or 0) + 1
		rw.crates = (rw.crates or 0) + ((type(reward.crate) == "string" and reward.crate ~= "" and reward.crateWhy ~= "cap") and 1 or 0) + (tonumber(reward.extraCrates) or 0)
		rw.blueprints = (rw.blueprints or 0) + ((type(reward.blueprint) == "string" and reward.blueprint ~= "") and 1 or 0)
		rw.challenges = (rw.challenges or 0) + (type(reward.challenges) == "table" and #reward.challenges or 0)
		local ev = type(reward.event) == "table" and reward.event or nil
		Stats.data.lastReward = {
			xp = tonumber(reward.xp) or 0,
			bonusXp = tonumber(reward.bonusXp) or 0,
			coins = tonumber(reward.coins) or 0,
			bonusCoins = tonumber(reward.bonusCoins) or 0,
			passXp = tonumber(reward.passXp) or 0,
			passTier = tonumber(reward.passTier) or 0,
			passTierUp = reward.passTierUp == true,
			level = tonumber(reward.level) or 0,
			leveledUp = reward.leveledUp == true,
			crate = type(reward.crate) == "string" and reward.crate or nil,
			crateWhy = type(reward.crateWhy) == "string" and reward.crateWhy or nil,
			extraCrates = tonumber(reward.extraCrates) or 0,
			blueprint = type(reward.blueprint) == "string" and reward.blueprint or nil,
			event = ev and { points = tonumber(ev.points) or 0, tier = tonumber(ev.tier) or 0, tierUp = ev.tierUp == true } or nil,
		}
	end
	Stats.addHighlight(win and "WIN" or (lose and "LOSS" or "DRAW"), tostring(myScore) .. "-" .. tostring(opScore), mode, "")
	Stats.save()
end

function Stats.reset()
	Stats.data.total = blankStats()
	Stats.data.modes = {}
	Stats.data.history = {}
	Stats.data.matches = {}
	Stats.data.daily = nil
	Stats.data.days = nil
	Stats.data.hatTrick = nil
	Stats.data.progress = nil
	Stats.data.rewards = nil
	Stats.data.lastReward = nil
	Stats.data.mvps = nil
	Stats.mvpNow = nil
	Stats.dailyGoalHit = nil
	Stats.milestoneHits = nil
	Stats.data.brain = {}
	Stats.data.opp = {}
	Stats.data.highlights = {}
	Stats.data.ranks = {}
	Stats.data.rankBadge = nil
	Stats.data.arenas = {}
	Stats.data.react = nil
	Stats.data.stall = nil
	Stats.data.shots = nil
	Stats.data.lastSession = nil
	Stats.data.sessionList = nil
	Stats.data.waits = nil
	Stats.data.aerial = nil
	Stats.data.kick = nil
	Stats.data.boostLab = nil
	Stats.data.speed = nil
	Stats.data.agent = nil
	Stats.data.acts = nil
	Stats.data.lastWarmup = nil
	Stats.data.rankGoal = nil
	Stats.data.tilts = nil
	Stats.data.sessions = 0
	Stats.save()
end

-- copy settings and stats as one JSON text (EXPORT ALL)
function Stats.exportText()
	local cfg = {}
	for k, v in pairs(CONFIG) do
		if k ~= "enabled" and (type(v) == "boolean" or type(v) == "number" or type(v) == "string") then
			cfg[k] = v
		end
	end
	local payload = { app = "sidestrike-wraith", v = 1, user = USER_ID, config = cfg, stats = Stats.data }
	if HttpService then
		local okE, txt = pcall(function()
			return HttpService:JSONEncode(payload)
		end)
		if okE and type(txt) == "string" then
			return txt
		end
	end
	return nil
end

-- read settings and stats back from the clipboard text (IMPORT ALL)
function Stats.importText(raw)
	if not HttpService or type(raw) ~= "string" or #raw < 2 then
		return false
	end
	local okD, dec = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not okD or type(dec) ~= "table" then
		return false
	end
	if type(dec.config) == "table" then
		for k, v in pairs(dec.config) do
			if k ~= "enabled" and CONFIG[k] ~= nil and type(CONFIG[k]) == type(v) then
				CONFIG[k] = v
			end
		end
	end
	CONFIG.queueMode = sanitizeMode(CONFIG.queueMode)
	CONFIG.queueSize = clampSize(queueModeFor(CONFIG.queueMode, CONFIG.queueType), CONFIG.queueSize)
	if type(dec.stats) == "table" then
		local kept = { v = 1, cv = 2, user = USER_ID }
		for k, v in pairs(dec.stats) do
			if k ~= "v" and k ~= "cv" and k ~= "user" and k ~= "config" then
				kept[k] = v
			end
		end
		Stats.data = kept
	end
	Stats.dirty = true
	Stats.save()
	return true
end

function Stats.summary()
	local t = Stats.data.total or blankStats()
	local mode = queueModeFor(CONFIG.queueMode, CONFIG.queueType)
	local size = tostring(clampSize(mode, CONFIG.queueSize))
	local typ = tostring(CONFIG.queueType or "casual")
	local key = mode .. ":" .. size .. ":" .. typ
	local m = (Stats.data.modes and Stats.data.modes[key]) or blankStats()
	local pct = (t.m or 0) > 0 and math.floor((t.w or 0) / t.m * 100 + 0.5) or 0
	local avg = (t.m or 0) > 0 and ((t.g or 0) / t.m) or 0
	local line = string.format("%s %sV%s  %d games", string.upper(mode), size, size, m.m or 0)
	local rk = "-"
	pcall(function()
		local prof = ClientState.profile
		if prof and type(prof.ranked) == "table" then
			local rkey = size
			if mode == "mutators" then
				rkey = "m"
			end
			local entry = prof.ranked[rkey]
			if entry ~= nil then
				if type(entry) == "string" then
					rk = entry
				elseif type(entry) == "table" then
					rk = tostring(entry.label or entry.name or entry.tier or entry.rank or entry.mmr or "-")
				end
			end
		end
	end)
	local vals = {
		tostring(t.w or 0),
		tostring(t.l or 0),
		tostring(pct) .. "%",
		tostring(t.streak or 0),
		tostring(t.g or 0),
		tostring(t.s or 0),
		string.format("%.1f", avg),
		tostring(t.best or 0),
	}
	local seenL, statesL = Learn.count()
	local mapParts = {}
	if type(Stats.data.arenas) == "table" then
		for mid, st in pairs(Stats.data.arenas) do
			if type(st) == "table" and (st.m or 0) > 0 then
				mapParts[#mapParts + 1] = string.format("%s %dW %dL", tostring(mid), st.w or 0, st.l or 0)
			end
		end
		table.sort(mapParts)
	end
	local mapsTxt = #mapParts > 0 and table.concat(mapParts, "  |  ") or "no map data yet"
	local rhParts = {}
	if type(Stats.data.ranks) == "table" then
		for i = math.max(1, #Stats.data.ranks - 4), #Stats.data.ranks do
			local r = Stats.data.ranks[i]
			if r and tostring(r.r or "") ~= "" then
				rhParts[#rhParts + 1] = string.upper(tostring(r.r))
			end
		end
	end
	local rankHist = #rhParts > 0 and table.concat(rhParts, "  >  ") or "RANK HISTORY  -"
	local lastTxt = ""
	if type(Stats.data.history) == "table" and #Stats.data.history > 0 then
		local h = Stats.data.history[#Stats.data.history]
		local tag = h.w == 1 and "W" or ((h.d == 1) and "D" or "L")
		lastTxt = string.format("  |  LAST %s %d-%d", tag, h.my or 0, h.op or 0)
	end
	local dl = Stats.data.daily
	local todayTxt = ""
	if type(dl) == "table" and dl.d == todayKey() then
		todayTxt = string.format("  |  TODAY %dW %dL", dl.w or 0, dl.l or 0)
	end
	local mvpTxt = ""
	local mvps = tonumber(Stats.data.mvps) or 0
	if mvps > 0 then
		mvpTxt = string.format("  |  MVP %d", mvps)
	end
	local all = string.format("ALL %d games  %dW %dL  %d goals%s  |  S %dW %dL  |  LEARNED %d/%d%s%s", t.m or 0, t.w or 0, t.l or 0, t.g or 0, lastTxt, Stats.sessionW or 0, Stats.sessionL or 0, seenL, statesL * 2, todayTxt, mvpTxt)
	local hist = {}
	for i = 1, 8 do
		hist[i] = 3
	end
	if type(Stats.data.history) == "table" then
		local n = #Stats.data.history
		for i = 1, 8 do
			local h = Stats.data.history[n - 8 + i]
			if h then
				hist[i] = h.w == 1 and 1 or ((h.d == 1) and 2 or 0)
			end
		end
	end
	local matchList = {}
	local matchSig = ""
	if type(Stats.data.matches) == "table" then
		local n = #Stats.data.matches
		matchList = Stats.recentMatches(Stats.data.matches, 6)
		local lastM = Stats.data.matches[n]
		if type(lastM) == "table" then
			matchSig = tostring(lastM.t) .. ":" .. tostring(lastM.mmr1) .. ":" .. tostring(n)
		end
	end
	local kdS = Stats.kickData(Stats.data.kick)
	local bdS = Stats.boostData(Stats.data.boostLab)
	local kdSig = tostring(kdS.w) .. ":" .. tostring(kdS.l) .. ":" .. tostring(Stats.kickBest(kdS)) .. ":" .. tostring(bdS.n) .. ":" .. tostring(bdS.keep) .. ":" .. tostring(bdS.empty)
	return {
		vals = vals,
		line = line,
		all = all,
		rank = rk,
		hist = hist,
		maps = mapsTxt,
		modes = modesText(Stats.data.modes),
		acts = actsText(Stats.data.acts),
		rankHist = rankHist,
		matches = matchList,
		sig = table.concat(vals, "|") .. "|" .. line .. "|" .. rk .. "|" .. all .. "|" .. table.concat(hist, ",") .. "|" .. mapsTxt .. "|" .. rankHist .. "|" .. matchSig .. "|" .. kdSig,
	}
end

-- rank name from the MMR thresholds confirmed from the ranked ladder
local function rankFromMmr(mmr)
	local m = tonumber(mmr)
	if not m then
		return nil
	end
	for i = 1, #RANK_MMR do
		if m >= RANK_MMR[i][2] then
			return RANK_MMR[i][1]
		end
	end
	return "Unranked"
end

-- Rank label from a profile.ranked entry (string or table with label, name,
-- tier, rank, mmr). Falls back to the MMR ladder.
local function rankEntryLabel(entry)
	if type(entry) == "string" then
		return entry ~= "" and entry or "-"
	end
	if type(entry) ~= "table" then
		return "-"
	end
	local raw = tostring(entry.label or entry.name or entry.tier or entry.rank or "")
	if raw ~= "" and raw ~= "-" and not string.match(raw, "^%d+/%d+$") then
		return raw
	end
	local mmr = tonumber(entry.mmr)
	if mmr then
		return rankFromMmr(mmr) or "-"
	end
	return "-"
end

-- Ranked ranks line for the Queue page: 1v1, 2v2, 3v3 and mutators
-- (ClientState.profile.ranked keys "1", "2", "3", "m", ClientMenu.lua).
local function rankedRanksText(ranked)
	local r = type(ranked) == "table" and ranked or {}
	local keys = { { "1", "1V1" }, { "2", "2V2" }, { "3", "3V3" }, { "m", "MUTATORS" } }
	local parts = {}
	for i = 1, #keys do
		parts[#parts + 1] = keys[i][2] .. " " .. string.upper(rankEntryLabel(r[keys[i][1]]))
	end
	return table.concat(parts, "  ·  ")
end

-- Rank badges: reach Nitro, Velocity, Overdrive or Hyperdrive in any ranked
-- playlist. The labels come from profile.ranked (1v1, 2v2, 3v3, mutators)
-- and from the saved rank history. Apex and Rush Legend sit above Hyperdrive,
-- so they count for the Hyperdrive badge too. Placement counters ("3/5")
-- and empty labels count for nothing.
Stats.RANK_BADGES = {
	{ key = "nitro", name = "Nitro Rank" },
	{ key = "velocity", name = "Velocity Rank" },
	{ key = "overdrive", name = "Overdrive Rank" },
	{ key = "hyperdrive", name = "Hyperdrive Rank" },
}
function Stats.rankBadgeTier(label)
	local s = string.lower(tostring(label or ""))
	if s == "" or string.match(s, "^%d+/%d+$") then
		return 0
	end
	if string.find(s, "nitro", 1, true) then
		return 1
	end
	if string.find(s, "velocity", 1, true) then
		return 2
	end
	if string.find(s, "overdrive", 1, true) then
		return 3
	end
	if string.find(s, "hyperdrive", 1, true) or string.find(s, "apex", 1, true) or string.find(s, "rush legend", 1, true) then
		return 4
	end
	return 0
end
function Stats.rankBadgeLevel(ranked, ranks)
	local best = 0
	if type(ranked) == "table" then
		for _, k in ipairs({ "1", "2", "3", "m" }) do
			local t = Stats.rankBadgeTier(rankEntryLabel(ranked[k]))
			if t > best then
				best = t
			end
		end
	end
	if type(ranks) == "table" then
		for i = 1, #ranks do
			local r = ranks[i]
			if type(r) == "table" then
				local t = Stats.rankBadgeTier(r.r)
				if t > best then
					best = t
				end
			end
		end
	end
	return best
end
function Stats.newRankBadges(from, to)
	local a = math.clamp(math.floor(tonumber(from) or 0), 0, #Stats.RANK_BADGES)
	local b = math.clamp(math.floor(tonumber(to) or 0), 0, #Stats.RANK_BADGES)
	local out = {}
	for i = a + 1, b do
		out[#out + 1] = Stats.RANK_BADGES[i].name
	end
	return out
end
function Stats.rankBadgeText(level)
	local n = math.clamp(math.floor(tonumber(level) or 0), 0, #Stats.RANK_BADGES)
	local parts = {}
	for i = 1, #Stats.RANK_BADGES do
		parts[i] = Stats.RANK_BADGES[i].name .. (i <= n and " done" or " 0/1")
	end
	return "RANK BADGES  " .. table.concat(parts, "  ·  ")
end

-- Season rollover: the game profile carries season.id, season.tier,
-- season.premium and season.endsAt. When the id or the end time changes,
-- the season that just ended is saved as a small recap (lastSeason and a
-- list of the last 5 seasons in seasons).
function Stats.seasonRoll(pr)
	if type(pr) ~= "table" then
		return nil
	end
	local id = tostring(pr.passId or "")
	local endsAt = tonumber(pr.seasonEndsAt) or 0
	local now = {
		id = id,
		endsAt = endsAt,
		tier = tonumber(pr.passTier) or 0,
		premium = pr.premium == true,
		level = tonumber(pr.level) or 0,
	}
	local last = type(Stats.data.seasonNow) == "table" and Stats.data.seasonNow or nil
	Stats.data.seasonNow = now
	if not last then
		return nil
	end
	local idChanged = id ~= "" and tostring(last.id or "") ~= "" and id ~= tostring(last.id)
	local endChanged = endsAt > 0 and tonumber(last.endsAt or 0) > 0 and endsAt ~= tonumber(last.endsAt)
	if not idChanged and not endChanged then
		return nil
	end
	local rec = {
		id = tostring(last.id or ""),
		tier = tonumber(last.tier) or 0,
		premium = last.premium == true,
		level = tonumber(last.level) or 0,
		endedAt = tonumber(last.endsAt) or 0,
		at = os.time(),
	}
	Stats.data.lastSeason = rec
	local list = type(Stats.data.seasons) == "table" and Stats.data.seasons or {}
	list[#list + 1] = rec
	while #list > 5 do
		table.remove(list, 1)
	end
	Stats.data.seasons = list
	Stats.dirty = true
	return rec
end

-- One line for the season that just ended: level, pass tier, premium pass.
function Stats.seasonRecapLine(rec)
	if type(rec) ~= "table" then
		return ""
	end
	local parts = {}
	local lvl = tonumber(rec.level) or 0
	if lvl > 0 then
		parts[#parts + 1] = "level " .. tostring(math.floor(lvl))
	end
	parts[#parts + 1] = "pass tier " .. tostring(math.floor(tonumber(rec.tier) or 0))
	if rec.premium == true then
		parts[#parts + 1] = "premium pass"
	end
	return table.concat(parts, "  ·  ")
end

Stats.init()


-- ======================= humanizer =======================

-- forward declaration: humanize sets state.hesitateUntil at runtime
local state

local Human = {
	jumpBlockedUntil = 0,
	lastJumpAt = -99,
	nextPauseAt = 0,
	lastStick = { x = 0, y = 0 },
	lastTarget = { x = 0, y = 0 },
	holdUntil = 0,
	tremorX = 0,
	tremorY = 0,
}

local function humanizerParams()
	local lvl = CONFIG.humanizerLevel
	local jitter = 0.03
	local pauseMin, pauseMax = 28, 60
	local reactScale, errScale = 1.0, 1.0
	local stallDelay, stallMax = 0.04, 2
	local stickStep = 0.5
	local holdMin, holdMax = 0.08, 0.15
	if lvl == "high" then
		jitter = 0.045
		pauseMin, pauseMax = 14, 30
		reactScale, errScale = 1.1, 1.2
		stallDelay, stallMax = 0.02, 3
		stickStep = 0.42
		holdMin, holdMax = 0.10, 0.18
	elseif lvl == "low" then
		jitter = 0.018
		pauseMin, pauseMax = 60, 120
		reactScale, errScale = 0.9, 0.8
		stallDelay, stallMax = 0.06, 1
		stickStep = 0.6
		holdMin, holdMax = 0.06, 0.11
	end
	return {
		react = (CONFIG.reaction or 0.19) * reactScale,
		err = math.min(0.6, (CONFIG.failRate or 0.05) * errScale),
		pauseMin = pauseMin,
		pauseMax = pauseMax,
		jitter = jitter,
		stallDelay = stallDelay,
		stallMax = stallMax,
		stickStep = stickStep,
		holdMin = holdMin,
		holdMax = holdMax,
	}
end

-- Jump gate: reaction delay + occasional miss for ground jumps.
-- The brain calls this before it commits a jump, so a blocked or missed press
-- never sets jumpT. Flip presses in the air pass isFlip = true and skip the
-- cooldown (the reaction delay is for the first jump only).
local function jumpGate(now, isFlip)
	if not CONFIG.humanizer then
		return true
	end
	local hp = humanizerParams()
	if not isFlip then
		if now < Human.jumpBlockedUntil then
			return false
		end
		-- reaction time is ex-Gaussian like real players: a normal part plus
		-- an exponential tail (Vera: reaction time is a distribution)
		local u = math.max(1e-6, 1 - math.random())
		local d = hp.react + rand(-0.02, 0.02) - 0.03 * math.log(u)
		Human.jumpBlockedUntil = now + math.max(0.09, d)
	end
	Human.lastJumpAt = now
	if math.random() < hp.err then
		return false
	end
	return true
end

local function humanize(now, sx, sy, jp, jh, boost, roll, rroll)
	if not CONFIG.humanizer then
		return sx, sy, jp, jh, boost, roll, rroll
	end
	local hp = humanizerParams()
	-- stick: band-limited hand tremor (about 8 Hz) instead of white noise,
	-- only while the stick is in use; amplitude drops when the stick moves
	-- fast (proprioceptive damping, SigmaDrift) and decays when idle
	local mag = math.min(1, len(sx, sy))
	if mag > 0.05 then
		local amp = hp.jitter * (1 - 0.5 * mag)
		Human.tremorX = (Human.tremorX or 0) * 0.55 + rand(-amp, amp) * 0.8
		Human.tremorY = (Human.tremorY or 0) * 0.55 + rand(-amp, amp) * 0.8
		sx = clamp(sx + Human.tremorX, -1, 1)
		sy = clamp(sy + Human.tremorY, -1, 1)
	else
		Human.tremorX = (Human.tremorX or 0) * 0.55
		Human.tremorY = (Human.tremorY or 0) * 0.55
	end
	-- reaction hold: a big stick change (new target) waits 80 to 150 ms
	-- before the stick moves, like a real thumb (game-input-bypass humanizer)
	local tx, ty = Human.lastTarget.x or 0, Human.lastTarget.y or 0
	local jump = math.sqrt((sx - tx) * (sx - tx) + (sy - ty) * (sy - ty))
	if jump > 0.8 then
		-- right skewed like real players: mostly near the low end, an odd slow one
		local span = hp.holdMax - hp.holdMin
		local hold = hp.holdMin + rand(0, span * 0.45)
		if math.random() < 0.15 then
			hold = hold + rand(0, span * 0.55)
		end
		Human.holdUntil = now + hold
	end
	Human.lastTarget.x, Human.lastTarget.y = sx, sy
	if now < (Human.holdUntil or 0) then
		return Human.lastStick.x or 0, Human.lastStick.y or 0, jp, jh, boost, roll, rroll
	end
	-- stick smoothing: the stick moves toward the target along a short curve
	-- instead of snapping, like a real thumb (aim smoothing idea)
	local px, py = Human.lastStick.x or 0, Human.lastStick.y or 0
	local ddx, ddy = sx - px, sy - py
	local dl = math.sqrt(ddx * ddx + ddy * ddy)
	if dl > hp.stickStep then
		sx = px + ddx / dl * hp.stickStep
		sy = py + ddy / dl * hp.stickStep
	end
	Human.lastStick.x, Human.lastStick.y = sx, sy
	-- random micro pauses
	if now > Human.nextPauseAt then
		Human.nextPauseAt = now + rand(hp.pauseMin, hp.pauseMax)
		if math.random() < 0.7 then
			state.hesitateUntil = now + rand(0.5, 2.0)
		end
	end
	return sx, sy, jp, jh, boost, roll, rroll
end

-- ======================= state =======================

state = {
	running = true,
	cmd = { sx = 0, sy = 0, jump = false, jh = false, boost = false, roll = false, rroll = false, sflip = false },
	smooth = { x = 0, y = 0 },
	sent = { sx = 0, sy = 0, jh = false, boost = false, roll = false, rroll = false },
	lastQueueCheck = 0,
	queueHoldUntil = 0,
	resultsHoldUntil = 0,
	lastJitter = nil,
	fxLog = {},
	hesitateUntil = 0,
	lastHesitateRoll = 0,
	status = "LOBBY",
	action = "IDLE",
	dirtyAction = false,
	startedAt = os.clock(),
	stall = {
		chain = 0,
		best = (type(Stats.data.stall) == "table" and tonumber(Stats.data.stall.best)) or 0,
		lastMs = 0,
		feedback = "HOLD JUMP ~0.2 s, THEN LT",
		total = (type(Stats.data.stall) == "table" and tonumber(Stats.data.stall.total)) or 0,
		perfect = 0,
		offCenter = 0,
	},
	shot = {
		on = false,
		active = false,
		startedAt = 0,
		hit = false,
		streak = 0,
		feedback = "PICK A SHOT AND PRESS PLAY",
		name = "",
		goalsAt = 0,
	},
	session = { stalls = 0, bestChain = 0, goals = 0, saves = 0, shots = {}, xp = 0, coins = 0, passXp = 0, mvps = 0, w = 0, l = 0, flipResets = 0, startedAt = os.clock() },
	warmup = {
		active = false,
		startedAt = 0,
		phase = "",
		phaseIdx = 0,
		phaseEndsAt = 0,
		shot = "",
		shotIdx = 0,
		shotEndsAt = 0,
		attempts = 0,
		hits = 0,
		goals = 0,
		stalls = 0,
		stallBest = 0,
		summary = "",
	},
}

-- Live game fx events: "act" (ActionPredict.lua: slot, name, points for
-- aerial, fliphit and powershot) and the hit fx "critical", "dodgehit",
-- "powershot" and "fliphit" (ClientWorld.lua u385: x, y, speed, ?, slot,
-- angle) confirm a Shot Trainer hit with the game's own rules; "hit" (x, y,
-- approach speed, ball speed, slot, angle) feeds the Coach hit line;
-- "flipreset" (slot, x, y) confirms a stall reset; "save" (slot) feeds the
-- save toast; "goal" (team, x, y, scorerSlot, speed m/s) feeds the goal
-- speed toast in step().
local offs = {}
if type(ClientState.on) == "function" then
	pcall(function()
		offs.fx = ClientState.on("fx", function(ev, a, b, c, d, e)
			local mySlot = ClientState.mySlot
			if mySlot ~= nil and ((ev == "act" and a == mySlot and (b == "aerial" or b == "fliphit" or b == "powershot")) or ((ev == "critical" or ev == "dodgehit" or ev == "powershot" or ev == "fliphit") and e == mySlot)) then
				local log = state.fxLog
				if type(log) ~= "table" then
					log = {}
					state.fxLog = log
				end
				log[#log + 1] = { n = (ev == "act") and b or ev, t = os.clock() }
				while #log > 8 do
					table.remove(log, 1)
				end
				local m = state.match
				if m then
					local pts = (b == "aerial" and 20) or (b == "fliphit" and 30) or (b == "powershot" and 40) or 0
					if pts > 0 then
						m.points = (m.points or 0) + pts
					end
				end
			elseif ev == "hit" and mySlot ~= nil and e == mySlot then
				local sp = tonumber(c) or 0
				local bs = tonumber(d) or 0
				state.fxHit = { speed = sp, ball = bs, t = os.clock() }
				local atry = state.aerialTry
				if atry and not atry.done and os.clock() - atry.at < 1.5 then
					atry.done = true
					Stats.data.aerial = Stats.aerialRecord(Stats.data.aerial, atry.band, atry.cand, true)
					Stats.dirty = true
				end
				local m = state.match
				if m then
					m.hits = (m.hits or 0) + 1
					if sp > (m.topHit or 0) then
						m.topHit = sp
					end
					if bs > (m.topBall or 0) then
						m.topBall = bs
					end
				end
			elseif ev == "dodge" and mySlot ~= nil and e == mySlot then
				local m = state.match
				if m then
					m.dodges = (m.dodges or 0) + 1
				end
			elseif ev == "bump" and mySlot ~= nil and (d == mySlot or e == mySlot) then
				local m = state.match
				if m then
					m.bumps = (m.bumps or 0) + 1
				end
			elseif ev == "flipreset" and mySlot ~= nil and a == mySlot then
				state.fxResetAt = os.clock()
				local m = state.match
				if m then
					m.flipResets = (m.flipResets or 0) + 1
				end
				local sess = state.session
				if sess then
					sess.flipResets = (sess.flipResets or 0) + 1
				end
			elseif ev == "save" and mySlot ~= nil and a ~= nil then
				state.saveFx = { slot = a, t = os.clock() }
				if a == mySlot then
					local m = state.match
					if m then
						m.points = (m.points or 0) + 50
					end
				end
			elseif ev == "goal" then
				local sess = ClientState.session
				if not (type(sess) == "table" and sess.kind == "freeplay") then
					state.goalFx = { team = a, slot = d, speed = e, t = os.clock() }
					if mySlot ~= nil and d == mySlot then
						local m = state.match
						if m then
							m.points = (m.points or 0) + 100
						end
					end
				end
			end
		end)
	end)
end

-- Forfeit vote event (ClientState "forfeit"): { votes, needed, voted,
-- expiresIn }. step() shows one toast per new vote.
if type(ClientState.on) == "function" then
	pcall(function()
		offs.forfeit = ClientState.on("forfeit", function(p)
			state.forfeit = p
		end)
	end)
end

-- Server notices and admin announcements (ClientState "notice": text, kind;
-- "announce": { text, name, userId }). step() shows one toast per message.
if type(ClientState.on) == "function" then
	pcall(function()
		offs.notice = ClientState.on("notice", function(text, kind)
			state.noticeFx = { text = text, kind = kind, t = os.clock() }
		end)
	end)
end
if type(ClientState.on) == "function" then
	pcall(function()
		offs.announce = ClientState.on("announce", function(p)
			state.announceFx = { p = p, t = os.clock() }
		end)
	end)
end

-- Toolbox pick event (ClientState "cratePick": { ok, kind, id, dupe }).
-- step() shows one toast per pick.
if type(ClientState.on) == "function" then
	pcall(function()
		offs.cratePick = ClientState.on("cratePick", function(p)
			state.crateFx = { p = p, t = os.clock() }
		end)
	end)
end

-- Party invite event (ClientState "partyInvite"). step() shows one toast.
if type(ClientState.on) == "function" then
	pcall(function()
		offs.partyInvite = ClientState.on("partyInvite", function(p)
			state.partyInviteFx = { p = p, t = os.clock() }
		end)
	end)
end

local bot = {
	sid = nil,
	path = nil,
	pathAge = 99,
	jumpT = -99,
	flipped = false,
	targetX = 0,
	targetY = 12,
	targetSetAt = 0,
	airReset = false,
	stallUntil = 0,
	stallStart = nil,
	lastStallMs = 0,
	dashAt = -99,
	dashUntil = 0,
	dashX = 0,
	dashY = 0,
	flipShotAt = -99,
	stalls = 0,
	lastDodges = 1,
	lastJumps = 1,
	lastResetAt = 0,
	stallActAt = -99,
	sflipAt = -99,
	inKickoff = false,
	kickStrat = "PANCAKE",
	fakeArmed = false,
	fakeUntil = 0,
	pancakeUntil = 0,
	goldUntil = 0,
	wasAir = false,
	aerialFlight = false,
}

local pw = nil
local pwMut = nil

-- ======================= ball prediction =======================

-- Heatseeker seek state from the live world (World.lua seekState): the team
-- that touched the ball last, the seek speed and the cooldown.
local function readSeek(w)
	if not (w and w.mut and w.mut.seek) then
		return 0, 0, 0
	end
	if not (World and World.seekState) then
		return 0, 0, 0
	end
	local ok, st, sp, sc = pcall(World.seekState, w)
	if not ok then
		return 0, 0, 0
	end
	return tonumber(st) or 0, tonumber(sp) or 0, tonumber(sc) or 0
end

local function ensurePredictWorld(w)
	if pw == nil or pwMut ~= w.mut then
		pwMut = w.mut
		pw = World.new(w.mut)
		for i = 1, 6 do
			World.setCarActive(pw, i, false)
		end
	end
	return pw
end

local function predictBall(w, bx, by, bvx, bvy, steps)
	local p = ensurePredictWorld(w)
	p.ball:setTransform(bx, by, 0)
	p.ball:setLinearVelocity(bvx, bvy)
	p.ball:setAngularVelocity(0)
	p.t = 0
	p.ballSoftCapAt = -1e9
	if w and w.mut and w.mut.seek and World and World.setSeek then
		local st, sp, sc = readSeek(w)
		pcall(World.setSeek, p, st, sp, sc)
	end
	local dt = 1 / 120
	local path = {}
	for i = 1, steps do
		World.substep(p, dt, nil)
		local b = p.ball
		path[i] = { x = b.x, y = b.y, vx = b.vx, vy = b.vy, t = i * dt }
	end
	return path
end

-- ======================= arena geometry =======================

local function goalShape(w, idx)
	local arena = w and w.arena
	local goals = arena and arena.goals
	local g = goals and goals[idx]
	if g == nil then
		return nil
	end
	return goalBox(g, arena.goalLine)
end

local function pickTarget(w, slot, team, now, mode)
	local line, bottom, top
	local opp = goalShape(w, team == 1 and 2 or 1)
	if opp then
		line, bottom, top = opp.line, opp.y1, opp.y2
	else
		line = 25.6
		bottom, top = 7.68, 17.92
	end
	local low = bottom + 1.9
	local high = top - 1.9
	local keeperY, keeperDist = nil, 1e9
	local roster = ClientState.roster
	if roster and CONFIG.aimPost then
		for i, car in ipairs(w.cars or {}) do
			if i ~= slot and car.body and car.body.active then
				local info = roster[i]
				if info and info.team ~= team then
					local d = math.abs(car.body.x - line)
					if d < keeperDist then
						keeperDist = d
						keeperY = car.body.y
					end
				end
			end
		end
	end
	local mid = (bottom + top) / 2
	local want
	if not CONFIG.aimPost then
		want = mid
	elseif keeperY and keeperY > mid + 0.5 then
		want = low
	elseif keeperY and keeperY < mid - 0.5 then
		want = high
	else
		want = (math.random() < 0.5) and low or high
	end
	local sign = (team == 1) and 1 or -1
	local tx, ty = modeAim(mode, opp, sign * (math.abs(line) + 1.0), want)
	bot.targetX = tx
	local spread = rand(-1.0, 1.0) * (1 - (CONFIG.precision or 1)) * 2.2
	if sanitizeMode(mode) == "hoops" then
		ty = math.max(ty + spread * 0.5, top - 0.5)
	else
		ty = ty + spread
	end
	bot.targetY = ty
	bot.targetSetAt = now
end

-- ======================= plan search (utility) =======================

-- Picks the best point on the predicted ball path. bounds.speed is the car
-- top speed in m/s (carSpeed: 14.5 standard, 17.25 medpace in hoops and
-- volleyball), so the reach estimate matches the car.
local function searchPlan(path, cx, cy, tx, ty, ownGoal, defending, opps, airBonus, groundBonus, allowAir, bounceBonus, bounds)
	local best, bestScore = nil, -1e9
	local stage, stageDef = nil, 1e9
	local bminX = (bounds and tonumber(bounds.minX)) or -24.5
	local bmaxX = (bounds and tonumber(bounds.maxX)) or 24.5
	local btop = (bounds and tonumber(bounds.top)) or 12
	local bspeed = (bounds and tonumber(bounds.speed)) or 14.5
	for i = 3, #path, 3 do
		local p = path[i]
		local dx, dy = tx - p.x, ty - p.y
		local dl = len(dx, dy)
		if dl > 1e-3 then
			dx, dy = dx / dl, dy / dl
		end
		local aerial = allowAir and p.y >= 4.2
		local ground = p.y <= 3.0
		local bounce = ground and i > 1 and path[i - 1] ~= nil and path[i - 1].vy < -0.5 and p.vy > 0
		if aerial or ground then
			local ax, ay
			if aerial then
				local ux, uy = dx, dy + 0.05
				local ul = len(ux, uy)
				ux, uy = ux / ul, uy / ul
				ax, ay = p.x - ux * 3.0, p.y - uy * 3.0
			else
				ax, ay = p.x - dx * 2.35, math.max(0.6, p.y - dy * 2.35)
			end
			if ax > bminX and ax < bmaxX and ay > 0.4 and ay < btop then
				local d = len(ax - cx, ay - cy)
				local est = aerial and (d / (bspeed + 1.0) + 0.35) or (d / (bspeed + 0.5) + 0.10)
				if est <= p.t then
					local score
					if aerial then
						score = 1.0 + math.min(p.y, 12) * 0.02 - p.t * 0.30 + (airBonus or 0)
					else
						score = 0.55 - p.t * 0.30 + (groundBonus or 0)
						if bounce and bounceBonus then
							score = score + bounceBonus
						end
					end
					if defending and ownGoal then
						local beforeOwn = (ownGoal.sign == -1 and p.x > ownGoal.line) or (ownGoal.sign == 1 and p.x < ownGoal.line)
						if beforeOwn then
							score = score + 0.5
						else
							score = -1e9
						end
					end
					if opps and #opps > 0 then
						for oi = 1, #opps do
							local o = opps[oi]
							if len(o.x - ax, o.y - ay) < d - 1.2 then
								score = score - 0.3
								break
							end
						end
					end
					if score > bestScore then
						bestScore = score
						best = { ax = ax, ay = ay, p = p, aerial = aerial, score = score, bounce = bounce }
					end
				elseif aerial and not defending then
					local deficit = est - p.t
					if deficit <= 0.75 and deficit < stageDef then
						stageDef = deficit
						stage = { ax = ax, ay = ay, p = p, aerial = true }
					end
				end
			end
		end
	end
	return best, stage
end

local function threatTime(path, ownGoal)
	if not ownGoal then
		return nil
	end
	for i = 1, #path do
		local p = path[i]
		if p.y >= ownGoal.y1 - 0.4 and p.y <= ownGoal.y2 + 0.4 then
			if ownGoal.sign == -1 and p.x <= ownGoal.line then
				return p.t
			elseif ownGoal.sign == 1 and p.x >= ownGoal.line then
				return p.t
			end
		end
	end
	return nil
end

-- steer to a point behind the ball (opposite the target goal) without
-- crossing the ball. A touch from the front sends the ball back toward
-- our own goal, so when we are in front we go around it.
local function steerBehind(cx, cy, bx, by, ux, uy, behindD)
	local bd = behindD or 2.4
	local tx, ty = bx - ux * bd, by - uy * bd
	local dx, dy = tx - cx, ty - cy
	local d = len(dx, dy)
	if d < 1e-3 then
		return 0, 0
	end
	local sx, sy = dx / d, dy / d
	local rx, ry = cx - bx, cy - by
	local rd = len(rx, ry)
	local dot = rx * ux + ry * uy
	if dot > 0 and rd < 6 then
		local px, py = rx - dot * ux, ry - dot * uy
		local pl = len(px, py)
		if pl < 0.6 then
			local side = (by < 12.8) and 1 or -1
			px, py = -uy * side, ux * side
			pl = 1
		end
		sx, sy = px / pl + sx * 0.35, py / pl + sy * 0.35
		local sl = len(sx, sy)
		if sl > 1e-3 then
			sx, sy = sx / sl, sy / sl
		end
	end
	return sx, sy
end

-- time for a held jump + boost to raise the car center from the ground to y.
-- Values from Tuning.lua: jumpImpulseScale 4, jumpForceScale 24,
-- jumpForceTime 0.25, boostForceScale 21.5 * mut.boostStrengthScale
-- (Vehicle.lua tickBoost), car gravity 9.81 * mut.gravityScale
-- (Tuning.World.gravity; the car body gravityScale is 1, the ball is 0.9).
local function jumpTimeForHeight(y, gscale, boostScale)
	local carY = 0.9
	if y <= carY then
		return 0
	end
	local g = 9.81 * (tonumber(gscale) or 1)
	local bf = 21.5 * (tonumber(boostScale) or 1)
	local t1 = 0.233
	local a1 = 24 + bf - g
	local y1 = carY + 4 * t1 + 0.5 * a1 * t1 * t1
	local v1 = 4 + a1 * t1
	if y <= y1 then
		local disc = 16 + 2 * a1 * (y - carY)
		if disc < 0 then
			return nil
		end
		return (-4 + math.sqrt(disc)) / a1
	end
	local a2 = bf - g
	local disc = v1 * v1 + 2 * a2 * (y - y1)
	if disc < 0 then
		return nil
	end
	return t1 + (-v1 + math.sqrt(disc)) / a2
end

-- Jump lead for an aerial hit: time to rise from the ground to the ball
-- height with a held jump and boost (jumpTimeForHeight), plus a small
-- margin, and for low balls (below 9 m) never less than the 0.72 s that
-- low aerials used before. High balls (hoops rim, volleyball net, ceiling
-- shots) jump earlier. Returns nil when the ball is too high or too far
-- away. reach scales the sideways limit with the mutator car and ball
-- size; speed is the car top speed in m/s (carSpeed, default 14.5);
-- boostScale is the Boost power mutator (boostStrengthScale, default 1).
local function aerialJumpLead(p, cx, cy, gscale, reach, speed, boostScale)
	if type(p) ~= "table" then
		return nil
	end
	local py = tonumber(p.y) or 0
	local px = tonumber(p.x) or 0
	local r = tonumber(reach) or 1
	local vmax = tonumber(speed) or 14.5
	local vh = py - (tonumber(cy) or 0.9)
	if vh > 25.0 then
		return nil
	end
	local lead = 0.18
	if vh >= 0.6 then
		local t = jumpTimeForHeight(py, gscale, boostScale)
		if not t then
			return nil
		end
		lead = t + 0.06
	end
	local hd = math.abs(px - (tonumber(cx) or 0))
	if lead < 0.72 and vh < 9.0 then
		lead = 0.72
		if math.sqrt(hd * hd + vh * vh) > 9.0 * r then
			return nil
		end
	elseif hd > math.min(12.0 * vmax / 14.5, vmax * lead + 2.0) * r then
		return nil
	end
	return lead
end

-- Aerial Lab: aerial hit rate per height band and a small jump lead bandit.
-- Bands: low < 4 m, mid 4 to 8 m, high > 8 m. Leads: jump later (-0.08 s),
-- same (0 s), jump earlier (+0.08 s). Each band has its own lead counts and
-- best lead; Stats.data.aerial keeps the counts. The bot uses the band's
-- best lead 2 of every 3 tries and explores the next candidate on the
-- third, so every lead keeps getting data.
Stats.AERIAL_OFFS = { -0.08, 0, 0.08 }
Stats.AERIAL_NAMES = { "low", "mid", "high" }

function Stats.aerialData(d)
	local a = d
	if type(a) ~= "table" then
		a = {}
	end
	if type(a.bands) ~= "table" then
		a.bands = {}
	end
	for i = 1, 3 do
		local b = a.bands[i]
		if type(b) ~= "table" then
			b = {}
			a.bands[i] = b
		end
		b.a = tonumber(b.a) or 0
		b.h = tonumber(b.h) or 0
		if type(b.cands) ~= "table" then
			b.cands = {}
		end
		for j = 1, 3 do
			local c = b.cands[j]
			if type(c) ~= "table" then
				c = {}
				b.cands[j] = c
			end
			c.a = tonumber(c.a) or 0
			c.h = tonumber(c.h) or 0
		end
		b.best = clamp(tonumber(b.best) or 2, 1, 3)
		b.offset = tonumber(b.offset) or 0
	end
	if type(a.cands) ~= "table" then
		a.cands = {}
	end
	for i = 1, 3 do
		local c = a.cands[i]
		if type(c) ~= "table" then
			c = {}
			a.cands[i] = c
		end
		c.a = tonumber(c.a) or 0
		c.h = tonumber(c.h) or 0
	end
	a.best = clamp(tonumber(a.best) or 2, 1, 3)
	a.offset = tonumber(a.offset) or 0
	a.games = math.max(0, tonumber(a.games) or 0)
	a.tries = math.max(0, tonumber(a.tries) or 0)
	a.land = math.max(0, tonumber(a.land) or 0)
	a.down = math.max(0, tonumber(a.down) or 0)
	return a
end

function Stats.aerialBand(py)
	local y = tonumber(py) or 0
	if y < 4 then
		return 1
	elseif y < 8 then
		return 2
	end
	return 3
end

function Stats.aerialPick(tries, best)
	local t = tonumber(tries) or 0
	local b = clamp(tonumber(best) or 2, 1, 3)
	if t % 3 == 0 then
		return ((t // 3) % 3) + 1
	end
	return b
end

function Stats.aerialRecord(d, band, cand, hit)
	local a = Stats.aerialData(d)
	local bi = clamp(tonumber(band) or 1, 1, 3)
	local ci = clamp(tonumber(cand) or 2, 1, 3)
	local b = a.bands[bi]
	b.a = b.a + 1
	b.cands[ci].a = b.cands[ci].a + 1
	a.cands[ci].a = a.cands[ci].a + 1
	if hit then
		b.h = b.h + 1
		b.cands[ci].h = b.cands[ci].h + 1
		a.cands[ci].h = a.cands[ci].h + 1
	end
	a.tries = a.tries + 1
	return a
end

function Stats.aerialLand(d, down)
	local a = Stats.aerialData(d)
	a.land = a.land + 1
	if down then
		a.down = a.down + 1
	end
	return a
end

function Stats.aerialBestOf(cands, cur)
	local best = clamp(tonumber(cur) or 2, 1, 3)
	local order = { best, (best % 3) + 1, ((best + 1) % 3) + 1 }
	local bestScore = -1
	for _, i in ipairs(order) do
		local c = cands[i]
		local score = (c.h + 1) / (c.a + 2)
		if score > bestScore + 1e-9 then
			best, bestScore = i, score
		end
	end
	return best
end

function Stats.aerialBest(d)
	local a = Stats.aerialData(d)
	return Stats.aerialBestOf(a.cands, a.best)
end

function Stats.aerialLead(d, band)
	local a = Stats.aerialData(d)
	local bi = clamp(tonumber(band) or 1, 1, 3)
	return Stats.AERIAL_OFFS[a.bands[bi].best]
end

function Stats.aerialTune(d)
	local a = Stats.aerialData(d)
	for i = 1, 3 do
		local b = a.bands[i]
		b.best = Stats.aerialBestOf(b.cands, b.best)
		b.offset = Stats.AERIAL_OFFS[b.best]
	end
	a.best = Stats.aerialBestOf(a.cands, a.best)
	a.offset = Stats.AERIAL_OFFS[a.best]
	a.games = a.games + 1
	return a
end

function Stats.aerialText(d)
	local a = Stats.aerialData(d)
	if a.tries == 0 then
		return "No aerial tries yet. Turn on AI Brain and jump for a high ball."
	end
	local parts = {}
	local leads = {}
	local total, hits = 0, 0
	for i = 1, 3 do
		local b = a.bands[i]
		total = total + b.a
		hits = hits + b.h
		parts[#parts + 1] = Stats.AERIAL_NAMES[i] .. " " .. tostring(b.h) .. "/" .. tostring(b.a)
		local off = Stats.AERIAL_OFFS[b.best]
		leads[#leads + 1] = Stats.AERIAL_NAMES[i] .. " " .. (off == 0 and "0 s" or string.format("%+.2f s", off))
	end
	local pct = total > 0 and math.floor((hits / total) * 100 + 0.5) or 0
	local landTxt = a.land > 0 and string.format("  ·  landings %d/%d wheels down", a.down, a.land) or ""
	local landHint = (a.land >= 4 and a.down * 2 < a.land) and "\nyou land upside down a lot, flip back after the hit" or ""
	return string.format("hits %d/%d (%d%%)  ·  %s\nlead %s  ·  games %d%s%s", hits, total, pct, table.concat(parts, "  "), table.concat(leads, "  ·  "), a.games, landTxt, landHint)
end

Stats.data.aerial = Stats.aerialData(Stats.data.aerial)

-- Kickoff Lab: who touches the ball first after the kickoff, per kickoff
-- strategy (FAKE, GOLD, PANCAKE, SIMPLE). Stats.data.kick keeps the wins
-- and losses. The bot picks the strategy with the best win rate 2 of every
-- 3 kickoffs and tries the other one on the third, so both keep getting
-- data. Sources: androidpolice Sideswipe kickoff guide (Pancake, Fake,
-- Brodoff, Slow), YouTube "How to take KICKOFFS like Grand Champions".
Stats.KICK_NAMES = { "FAKE", "GOLD", "PANCAKE", "SIMPLE" }
Stats.KICK_PICK = { "FAKE", "GOLD" }

function Stats.kickData(k)
	local d = k
	if type(d) ~= "table" then
		d = {}
	end
	d.w = math.max(0, tonumber(d.w) or 0)
	d.l = math.max(0, tonumber(d.l) or 0)
	if type(d.by) ~= "table" then
		d.by = {}
	end
	for _, name in ipairs(Stats.KICK_NAMES) do
		local b = d.by[name]
		if type(b) ~= "table" then
			b = {}
			d.by[name] = b
		end
		b.w = math.max(0, tonumber(b.w) or 0)
		b.l = math.max(0, tonumber(b.l) or 0)
	end
	d.best = tostring(d.best or "")
	if d.best ~= "" and d.by[d.best] == nil then
		d.best = ""
	end
	d.tries = math.max(0, tonumber(d.tries) or 0)
	return d
end

function Stats.kickRecord(k, strat, won)
	local d = Stats.kickData(k)
	local name = tostring(strat or "SIMPLE")
	if d.by[name] == nil then
		d.by[name] = { w = 0, l = 0 }
	end
	local b = d.by[name]
	if won then
		d.w = d.w + 1
		b.w = b.w + 1
	else
		d.l = d.l + 1
		b.l = b.l + 1
	end
	d.tries = d.tries + 1
	return d
end

function Stats.kickBestOf(by, cur)
	local best = tostring(cur or "")
	if best == "" or by[best] == nil then
		best = ""
	end
	local bestScore = -1
	local names = {}
	for name in pairs(by) do
		names[#names + 1] = name
	end
	table.sort(names)
	for _, name in ipairs(names) do
		local b = by[name]
		local n = b.w + b.l
		if n > 0 then
			local score = (b.w + 1) / (n + 2)
			if score > bestScore + 1e-9 then
				best, bestScore = name, score
			end
		end
	end
	return best
end

function Stats.kickBest(k)
	local d = Stats.kickData(k)
	return Stats.kickBestOf(d.by, d.best)
end

function Stats.kickPick(k, tries)
	local d = Stats.kickData(k)
	local t = tonumber(tries) or 0
	if t % 3 == 0 then
		return Stats.KICK_PICK[((t // 3) % #Stats.KICK_PICK) + 1]
	end
	local best = Stats.kickBest(d)
	if best == "FAKE" or best == "GOLD" then
		return best
	end
	return nil
end

function Stats.kickText(k, forced)
	local d = Stats.kickData(k)
	local n = d.w + d.l
	if n == 0 then
		return "No kickoffs yet. Play a match and the bot counts the next goal after each kickoff."
	end
	local pct = math.floor((d.w / n) * 100 + 0.5)
	local parts = {}
	for _, name in ipairs(Stats.KICK_NAMES) do
		local b = d.by[name]
		if b.w + b.l > 0 then
			parts[#parts + 1] = string.lower(name) .. " " .. tostring(b.w) .. "/" .. tostring(b.w + b.l)
		end
	end
	local best = Stats.kickBest(d)
	local f = tostring(forced or "Auto")
	local bestTxt
	if f ~= "Auto" and f ~= "" then
		bestTxt = "forced " .. string.lower(f) .. "  ·  set Kickoff to Auto to use the best rate"
	else
		bestTxt = best ~= "" and ("best " .. string.lower(best) .. "  ·  the bot picks it 2 of 3 kickoffs") or "no best yet"
	end
	local hint = ""
	if n >= 6 and d.w * 2 < n then
		hint = "\nyou lose the kickoff a lot, try another kickoff"
	end
	return string.format("goals %d/%d (%d%%)  ·  %s\n%s%s", d.w, n, pct, table.concat(parts, "  "), bestTxt, hint)
end

function Stats.kickAutoDesc(k, forced)
	local d = Stats.kickData(k)
	local best = Stats.kickBest(d)
	local f = tostring(forced or "Auto")
	if f ~= "Auto" and f ~= "" then
		return "Forced " .. string.lower(f) .. ". Set Kickoff to Auto to use the best rate."
	end
	local b = (best == "FAKE" or best == "GOLD") and d.by[best] or nil
	if b and (b.w + b.l) > 0 then
		local n = b.w + b.l
		local pct = math.floor((b.w / n) * 100 + 0.5)
		return string.format("Auto uses %s (%d%% in %d kickoffs). Or force one kickoff.", string.lower(best), pct, n)
	end
	return "Auto uses the Kickoff Lab best rate. Or force one kickoff."
end

-- Boost Lab: boost left on every touch, like the one-third reserve rule
-- (30 fuel on a normal tank). keep = touches with 30 or more fuel,
-- empty = touches with 10 or less.
function Stats.boostData(b)
	local d = type(b) == "table" and b or {}
	d.n = math.max(0, tonumber(d.n) or 0)
	d.keep = math.max(0, tonumber(d.keep) or 0)
	d.empty = math.max(0, tonumber(d.empty) or 0)
	return d
end

function Stats.boostRecord(b, boost)
	local d = Stats.boostData(b)
	local v = tonumber(boost)
	if v then
		d.n = d.n + 1
		if v >= 30 then
			d.keep = d.keep + 1
		end
		if v <= 10 then
			d.empty = d.empty + 1
		end
	end
	return d
end

function Stats.boostText(b)
	local d = Stats.boostData(b)
	if d.n == 0 then
		return "No touches yet. The bot checks your boost on every touch."
	end
	local pct = math.floor((d.keep / d.n) * 100 + 0.5)
	local hint = "good reserve, keep it"
	if d.empty * 2 > d.n then
		hint = "you arrive empty a lot, hold boost for the run back"
	elseif d.keep * 2 < d.n then
		hint = "keep a third of boost after each touch"
	end
	return string.format("touches %d  ·  kept 30%% %d (%d%%)  ·  empty %d\n%s", d.n, d.keep, pct, d.empty, hint)
end

Stats.data.boostLab = Stats.boostData(Stats.data.boostLab)

Stats.data.kick = Stats.kickData(Stats.data.kick)

-- Auto Queue connection guard (pure): ping and jitter with hysteresis.
-- Pause when ping > 250 ms or jitter > 90 ms. While paused, resume only
-- when both are back under 180 ms / 60 ms, so a shaky line does not flap
-- the queue. Returns the new flag and the event ("paused", "resumed", "").
function Stats.queueGuard(ping, jitter, wasBad)
	local p = tonumber(ping)
	local j = tonumber(jitter)
	local badNow = (p ~= nil and p > 250) or (j ~= nil and j > 90)
	if wasBad == true then
		if not badNow and (p == nil or p <= 180) and (j == nil or j <= 60) then
			return false, "resumed"
		end
		return true, ""
	end
	if badNow then
		return true, "paused"
	end
	return false, ""
end
-- Ranked guard (pure): ranked queues pause at ping > 180 ms or jitter > 60 ms.
function Stats.rankedGuard(ping, jitter, ranked)
	if ranked ~= true then
		return false
	end
	local p = tonumber(ping)
	local j = tonumber(jitter)
	return (p ~= nil and p > 180) or (j ~= nil and j > 60)
end

-- Tilt Guard: after 3 losses in a row, pause Auto Queue for 10 minutes.
function Stats.tiltPause(lossRun, guardOn)
	return (guardOn == true) and (tonumber(lossRun) or 0) >= 3
end
function Stats.tiltText(left)
	local s = math.max(0, math.floor((tonumber(left) or 0) + 0.5))
	return string.format("TILT GUARD  queue paused %d:%02d", s // 60, s % 60)
end
function Stats.tiltClock(left)
	local s = math.max(0, math.floor((tonumber(left) or 0) + 0.5))
	return string.format("%d:%02d", s // 60, s % 60)
end
function Stats.tiltStatus(left)
	return "TILT PAUSE " .. Stats.tiltClock(left)
end
function Stats.queueTilt(qtxt, left)
	local s = math.max(0, math.floor((tonumber(left) or 0) + 0.5))
	if s <= 0 then
		return qtxt
	end
	return tostring(qtxt or "") .. "  ·  " .. Stats.tiltStatus(s)
end
function Stats.autoQueueText(qn, qmax, on, done)
	local m = math.floor(tonumber(qmax) or 0)
	if on ~= true or m <= 0 then
		return ""
	end
	local n = math.max(0, math.floor(tonumber(qn) or 0))
	if n > m then
		n = m
	end
	if done == true then
		return string.format("AUTO QUEUE %d/%d  ·  DONE", n, m)
	end
	return string.format("AUTO QUEUE %d/%d", n, m)
end
function Stats.tiltCopy(guardOn, lossRun, left, tilts, total)
	local s = math.max(0, math.floor((tonumber(left) or 0) + 0.5))
	local runN = math.max(0, math.floor(tonumber(lossRun) or 0))
	local tiltN = math.max(0, math.floor(tonumber(tilts) or 0))
	local txt = string.format("TILT  guard %s  loss run %d  paused %d:%02d  tilts %d", guardOn == true and "on" or "off", runN, s // 60, s % 60, tiltN)
	local totN = math.max(0, math.floor(tonumber(total) or 0))
	if totN > 0 then
		txt = txt .. string.format("  ·  total %d", totN)
	end
	return txt
end
function Stats.tiltDesc(guardOn, lossRun, left, total)
	local base = "Pauses Auto Queue for 10 minutes after 3 losses in a row."
	local totN = math.max(0, math.floor(tonumber(total) or 0))
	if guardOn ~= true then
		return base .. " Off now." .. (totN > 0 and string.format(" Pauses so far: %d.", totN) or "")
	end
	local s = math.max(0, math.floor((tonumber(left) or 0) + 0.5))
	local runN = math.max(0, math.floor(tonumber(lossRun) or 0))
	local txt = base
	if s > 0 then
		txt = string.format("Queue paused %d:%02d. Losses in a row: %d.", s // 60, s % 60, runN)
	elseif runN > 0 then
		txt = string.format("%s Losses in a row: %d.", base, runN)
	end
	if totN > 0 then
		txt = txt .. string.format(" Pauses so far: %d.", totN)
	end
	return txt
end
function Stats.dailyText(w, l, g, tilts)
	local txt = string.format("W %d  ·  L %d  ·  Goals %d", tonumber(w) or 0, tonumber(l) or 0, tonumber(g) or 0)
	local n = tonumber(tilts) or 0
	if n > 0 then
		txt = txt .. string.format("  ·  Tilts %d", n)
	end
	return txt
end
function Stats.sessionLive(s, mins)
	s = type(s) == "table" and s or {}
	local parts = {
		string.format("W %d  L %d", tonumber(s.w) or 0, tonumber(s.l) or 0),
		string.format("goals %d", tonumber(s.goals) or 0),
		string.format("saves %d", tonumber(s.saves) or 0),
	}
	local kwS, klS = tonumber(s.kickW) or 0, tonumber(s.kickL) or 0
	if kwS + klS > 0 then
		parts[#parts + 1] = string.format("kickoffs %d/%d", kwS, kwS + klS)
	end
	if (tonumber(s.assists) or 0) > 0 then
		parts[#parts + 1] = string.format("assists %d", tonumber(s.assists) or 0)
	end
	if (tonumber(s.stalls) or 0) > 0 then
		parts[#parts + 1] = string.format("stalls %d", tonumber(s.stalls) or 0)
	end
	if (tonumber(s.bestChain) or 0) > 0 then
		parts[#parts + 1] = string.format("best chain x%d", tonumber(s.bestChain) or 0)
	end
	if (tonumber(s.land) or 0) > 0 then
		parts[#parts + 1] = string.format("landings %d/%d", tonumber(s.down) or 0, tonumber(s.land) or 0)
	end
	if (tonumber(s.tilts) or 0) > 0 then
		parts[#parts + 1] = string.format("tilts %d", tonumber(s.tilts) or 0)
	end
	if (tonumber(s.mvps) or 0) > 0 then
		parts[#parts + 1] = string.format("mvps %d", tonumber(s.mvps) or 0)
	end
	parts[#parts + 1] = string.format("%d min", math.max(0, math.floor(tonumber(mins) or 0)))
	return table.concat(parts, "  ·  ")
end
-- one line summary for the end of a warmup
local function warmupSummaryText(w, secs)
	w = w or {}
	local total = math.floor((tonumber(secs) or 0) + 0.5)
	return string.format("WARMUP DONE  %dm%02ds  shots %d/%d  goals %d  stalls %d (best chain x%d)", total // 60, total % 60, tonumber(w.hits) or 0, tonumber(w.attempts) or 0, tonumber(w.goals) or 0, tonumber(w.stalls) or 0, tonumber(w.stallBest) or 0)
end
function Stats.warmupLastText(lw)
	if type(lw) ~= "table" then
		return ""
	end
	return warmupSummaryText(lw, lw.secs)
end
function Stats.setupLine(c)
	c = type(c) == "table" and c or {}
	return string.format("profile %s  rank %s  brain %s  humanizer %s  kickoff %s  autoQueue %s  groundOnly %s  defenseOnly %s", string.upper(tostring(c.profile or "Safe")), string.upper(tostring(c.rankPreset or "Safe")), c.aiBrain == true and "on" or "off", c.humanizer == true and "on" or "off", string.upper(tostring(c.kickoff or "Auto")), c.autoQueue == true and "on" or "off", c.groundOnly == true and "on" or "off", c.defenseOnly == true and "on" or "off")
end
function Stats.recentMatches(list, n)
	local out = {}
	if type(list) ~= "table" then
		return out
	end
	local maxN = math.max(0, math.floor(tonumber(n) or 6))
	local total = #list
	for i = 1, maxN do
		local e = list[total - i + 1]
		if e ~= nil then
			out[i] = e
		end
	end
	return out
end
-- Sum the flip resets (fr) over the stored matches, capped at the last 20.
-- Non-numeric or nil fr values are ignored so old saves keep working.
function Stats.flipTotal(matches)
	if type(matches) ~= "table" then
		return 0, 0
	end
	local n = #matches
	local first = math.max(1, n - 19)
	local total = 0
	for i = first, n do
		local e = matches[i]
		local v = type(e) == "table" and e.fr or nil
		if type(v) == "number" then
			total = total + v
		end
	end
	return total, math.min(n, 20)
end
function Stats.matchLine(e)
	if type(e) ~= "table" then
		return ""
	end
	local tag = e.w == 1 and "W" or ((e.d == 1) and "D" or "L")
	local delta = ""
	if tonumber(e.mmr0) and tonumber(e.mmr1) then
		local d = tonumber(e.mmr1) - tonumber(e.mmr0)
		delta = string.format(" %s%d", d >= 0 and "+" or "", math.floor(d + 0.5))
	end
	local tt = matchTimeText(e)
	local aTxt = (tonumber(e.a) or 0) > 0 and (" A" .. tostring(tonumber(e.a) or 0)) or ""
	local frTxt = (tonumber(e.fr) or 0) > 0 and (" FR" .. tostring(tonumber(e.fr) or 0)) or ""
	local ceTxt = (tonumber(e.ce) or 0) > 0 and (" CE" .. tostring(tonumber(e.ce) or 0)) or ""
	local gs = math.floor((tonumber(e.gs) or 0) + 0.5)
	local gsTxt = gs >= 60 and (" GS" .. tostring(gs)) or ""
	local tb = math.floor((tonumber(e.tb) or 0) + 0.5)
	local tbTxt = tb >= 8 and (" TB" .. tostring(tb)) or ""
	return string.format("%s %d-%d%s  G%d S%d ST%d%s%s%s%s%s", tag, tonumber(e.my) or 0, tonumber(e.op) or 0, tt ~= "" and ("  " .. tt) or "", tonumber(e.g) or 0, tonumber(e.s) or 0, tonumber(e.st) or 0, aTxt, frTxt, ceTxt, delta, (tonumber(e.mvp) == 1 and " MVP" or "")) .. gsTxt .. tbTxt
end
-- Best win in the saved match list: highest goal margin, then the higher
-- score. Reads at most 200 entries so a hand-edited save cannot stall.
function Stats.bestWin(list)
	if type(list) ~= "table" then
		return nil
	end
	local best, bestGap, bestMy = nil, 0, 0
	local n = math.min(#list, 200)
	for i = 1, n do
		local e = list[i]
		if type(e) == "table" and (e.w == 1 or e.w == true) then
			local my = tonumber(e.my) or 0
			local op = tonumber(e.op) or 0
			local gap = my - op
			if best == nil or gap > bestGap or (gap == bestGap and my > bestMy) then
				best, bestGap, bestMy = e, gap, my
			end
		end
	end
	return best
end
function Stats.bestWinText(list)
	local e = Stats.bestWin(list)
	if e == nil then
		return "No wins yet"
	end
	local my = math.floor((tonumber(e.my) or 0) + 0.5)
	local op = math.floor((tonumber(e.op) or 0) + 0.5)
	local gap = my - op
	if gap < 0 then
		gap = 0
	end
	local mvpTxt = (tonumber(e.mvp) == 1) and "  MVP" or ""
	return string.format("%d-%d  ·  +%d  ·  G%d S%d%s", my, op, gap, math.floor((tonumber(e.g) or 0) + 0.5), math.floor((tonumber(e.s) or 0) + 0.5), mvpTxt)

end
-- Overtime record from the saved match list (ot = 1 or true).
function Stats.otRecord(matches)
	local w, l, d = 0, 0, 0
	if type(matches) ~= "table" then
		return w, l, d
	end
	for i = 1, #matches do
		local e = matches[i]
		if type(e) == "table" and (e.ot == 1 or e.ot == true) and (e.w ~= nil or e.d ~= nil) then
			if e.w == 1 or e.w == true then
				w = w + 1
			elseif e.d == 1 or e.d == true then
				d = d + 1
			else
				l = l + 1
			end
		end
	end
	return w, l, d
end
function Stats.otText(matches)
	local w, l, d = Stats.otRecord(matches)
	local n = w + l + d
	if n == 0 then
		return ""
	end
	local parts = { tostring(w) .. "W", tostring(l) .. "L" }
	if d > 0 then
		parts[#parts + 1] = tostring(d) .. "D"
	end
	return "OVERTIME  " .. table.concat(parts, " ") .. "  ·  " .. tostring(n) .. (n == 1 and " game" or " games")
end
Stats.SPEED_BADGES = {
	{ key = "rocket", kmh = 60, name = "Rocket Shot" },
	{ key = "thunder", kmh = 80, name = "Thunderbolt" },
	{ key = "barrier", kmh = 95, name = "Sound Barrier" },
}
function Stats.speedKmh(speed)
	local s = tonumber(speed) or 0
	if s <= 0 then
		return 0
	end
	return math.floor(s * 3.6 + 0.5)
end
-- Apply one live goal to the speed record. Returns the same table when the
-- goal does not count (own goal, rival goal, hoops/volleyball, zero speed).
function Stats.goalSpeed(data, speed, team, myTeam, mode, own)
	if own == true then
		return data
	end
	if team == nil or myTeam == nil or team ~= myTeam then
		return data
	end
	local m = tostring(mode or "")
	if m == "hoops" or m == "volleyball" then
		return data
	end
	local kmh = Stats.speedKmh(speed)
	if kmh <= 0 then
		return data
	end
	local cur = type(data) == "table" and data or {}
	return {
		best = math.max(tonumber(cur.best) or 0, kmh),
		last = kmh,
		badges = type(cur.badges) == "table" and cur.badges or nil,
	}
end
-- Speed badges earned at this best km/h; seen flags are returned as a new table.
function Stats.speedBadges(best, seen)
	local kmh = tonumber(best) or 0
	local prev = type(seen) == "table" and seen or {}
	local flags = { rocket = prev.rocket and true or false, thunder = prev.thunder and true or false, barrier = prev.barrier and true or false }
	local hits = {}
	for i = 1, #Stats.SPEED_BADGES do
		local b = Stats.SPEED_BADGES[i]
		if kmh >= b.kmh and not flags[b.key] then
			flags[b.key] = true
			hits[#hits + 1] = b.name
		end
	end
	return hits, flags
end
function Stats.speedText(sp)
	sp = type(sp) == "table" and sp or {}
	local best = math.floor((tonumber(sp.best) or 0) + 0.5)
	local last = math.floor((tonumber(sp.last) or 0) + 0.5)
	local flags = type(sp.badges) == "table" and sp.badges or {}
	local parts = {}
	for i = 1, #Stats.SPEED_BADGES do
		local b = Stats.SPEED_BADGES[i]
		parts[#parts + 1] = b.name .. (flags[b.key] and " done" or " 0/1")
	end
	return string.format("best %d km/h  ·  last %d km/h  ·  %s", best, last, table.concat(parts, "  ·  "))
end
function Stats.topGoalText(kmh)
	local k = math.floor((tonumber(kmh) or 0) + 0.5)
	if k <= 0 then
		return ""
	end
	return string.format("  |  top goal %d km/h", k)
end
function Stats.reactText(avg, last, log)
	local parts = {}
	if type(log) == "table" then
		for i = 1, math.min(#log, 8) do
			parts[i] = tostring(math.floor(tonumber(log[i]) or 0))
		end
	end
	return string.format("avg %d ms  ·  last %d ms  ·  log %s", math.floor((tonumber(avg) or 0) + 0.5), math.floor((tonumber(last) or 0) + 0.5), #parts > 0 and table.concat(parts, "  ") or "-")
end

-- Coach tip for the end of a match (pure: match stats, kickoff data and loss run).
function Stats.coachTip(m, kdK, lossRun)
	m = type(m) == "table" and m or {}
	kdK = type(kdK) == "table" and kdK or {}
	local runN = tonumber(lossRun) or 0
	local tryRate = (m.aerials or 0) > 0 and ((m.aerialHits or 0) / (m.aerials or 1)) or 1
	local stalls = m.stalls or 0
	local bestChain = m.bestChain or 0
	local kw, kl = tonumber(kdK.w) or 0, tonumber(kdK.l) or 0
	if runN >= 3 then
		return "3 losses in a row, take a short break"
	elseif (m.outOfPos or 0) > 4 then
		return "stay nearer your goal"
	elseif (m.aerials or 0) >= 3 and tryRate < 0.5 then
		return "skip aerials, play ground"
	elseif (m.offCenter or 0) >= 2 and (m.offCenter or 0) * 2 >= stalls then
		return "realign with a small boost before the next stall"
	elseif stalls >= 2 and bestChain >= 2 then
		return "nice stall chain, keep it"
	elseif stalls > 0 and bestChain < 2 then
		return "chain the stall: hold jump ~0.2 s then LT"
	elseif (m.shots or 0) >= 6 and (m.goals or 0) == 0 then
		return "try the Shot Trainer: pick one shot and repeat it"
	elseif (m.shots or 0) >= 4 and (m.goals or 0) >= 1 then
		return "shots are landing, keep mixing flip and gold"
	elseif (m.touches or 0) < 4 then
		return "run to the ball sooner"
	elseif (m.boost or 0) > 60 then
		return "save boost for shots"
	elseif (m.empty or 0) >= 2 then
		return "you arrived empty, keep 30% boost for the run back"
	elseif (m.concededEmpty or 0) >= 2 then
		return "you conceded on an empty tank, keep 30% to get back"
	elseif (m.land or 0) >= 2 and (m.down or 0) * 2 < (m.land or 0) then
		return "land on your wheels, flip back after the hit"
	elseif (m.bumps or 0) >= 3 then
		return "keep space from the rival, you got bumped"
	elseif (kw + kl) >= 4 and kw * 2 < (kw + kl) then
		return "try another kickoff, you lose the kickoff often"
	elseif (m.goals or 0) >= 2 then
		return "nice goals, keep going"
	end
	return "keep this preset"
end

-- Fresh session record (New Session button) and save to the session list.
function Stats.blankSession(nowT)
	return { stalls = 0, bestChain = 0, goals = 0, saves = 0, shots = {}, xp = 0, coins = 0, passXp = 0, mvps = 0, w = 0, l = 0, flipResets = 0, startedAt = tonumber(nowT) or os.clock() }
end
function Stats.saveSession(s, nowT)
	s = type(s) == "table" and s or {}
	local shots = s.shots or {}
	local total = 0
	for _, v in pairs(shots) do
		total = total + (tonumber(v) or 0)
	end
	local now = tonumber(nowT) or os.clock()
	local mins = math.max(0, math.floor((now - (tonumber(s.startedAt) or now)) / 60))
	local rec = { stalls = s.stalls or 0, bestChain = s.bestChain or 0, goals = s.goals or 0, saves = s.saves or 0, shots = total, shotList = shots, xp = s.xp or 0, coins = s.coins or 0, passXp = s.passXp or 0, mvps = s.mvps or 0, w = s.w or 0, l = s.l or 0, kickW = s.kickW or 0, kickL = s.kickL or 0, assists = s.assists or 0, land = s.land or 0, down = s.down or 0, tilts = s.tilts or 0, flipResets = s.flipResets or 0, mins = mins, at = os.time() }
	Stats.data.lastSession = rec
	if type(Stats.data.sessionList) ~= "table" then
		Stats.data.sessionList = {}
	end
	table.insert(Stats.data.sessionList, rec)
	while #Stats.data.sessionList > 5 do
		table.remove(Stats.data.sessionList, 1)
	end
	Stats.data.sessions = (tonumber(Stats.data.sessions) or 0) + 1
	Stats.dirty = true
	return rec
end

-- Autonomous agent: observes, decides, acts and learns from match results.
-- Memory: Stats.data.agent = { v, pol = { ctx = { act = { n, s } } }, pending, last, hist, n, wins }
function Stats.agentVal(pol, ctx, act)
	local row = type(pol) == "table" and type(pol[ctx]) == "table" and pol[ctx][act] or nil
	if type(row) ~= "table" then
		return 0.5
	end
	return ((tonumber(row.s) or 0) + 0.5) / ((tonumber(row.n) or 0) + 1)
end
function Stats.agentActs(ctx)
	if ctx == "ping" then
		return { "hold", "keep" }
	elseif ctx == "tilt" then
		return { "tilt_on", "safe", "keep" }
	elseif ctx == "weak" then
		return { "train_shot", "keep" }
	elseif ctx == "slump" then
		return { "safe", "defense", "keep" }
	elseif ctx == "hot" then
		return { "aggro", "auto_on", "keep" }
	end
	return { "keep" }
end
function Stats.agentPick(pol, ctx, roll, acts)
	acts = type(acts) == "table" and acts or Stats.agentActs(ctx)
	if #acts <= 1 then
		return acts[1] or "keep"
	end
	local r = tonumber(roll) or 0
	if r < 0.25 then
		local idx = 1 + math.floor((r / 0.25) * #acts)
		if idx < 1 then
			idx = 1
		elseif idx > #acts then
			idx = #acts
		end
		return acts[idx]
	end
	local bestAct, bestVal = acts[1], -1
	for i = 1, #acts do
		local v = Stats.agentVal(pol, ctx, acts[i])
		if v > bestVal then
			bestAct, bestVal = acts[i], v
		end
	end
	return bestAct
end
function Stats.agentObserve(o)
	o = type(o) == "table" and o or {}
	local ping = tonumber(o.ping) or 0
	local jitter = tonumber(o.jitter) or 0
	if ping >= 250 or jitter >= 100 then
		if ping >= 250 then
			return "ping", string.format("ping %d ms", math.floor(ping + 0.5))
		end
		return "ping", string.format("jitter %d ms", math.floor(jitter + 0.5))
	end
	local lossRun = tonumber(o.lossRun) or 0
	if lossRun >= 3 then
		return "tilt", string.format("%d losses in a row", math.floor(lossRun + 0.5))
	end
	if type(o.weakShot) == "string" and o.weakShot ~= "" then
		return "weak", string.format("%s %d/%d", o.weakShot, math.floor(tonumber(o.weakHits) or 0), math.floor(tonumber(o.weakTries) or 0))
	end
	if o.slump == true then
		local why = tostring(o.slumpWhy or "")
		return "slump", why ~= "" and why or "form is down"
	end
	local ws = tonumber(o.winStreak) or 0
	if ws >= 2 then
		return "hot", string.format("win streak %d", math.floor(ws + 0.5))
	end
	return "steady", "all normal"
end
function Stats.agentActText(act)
	if act == "hold" then
		return "pause queue 2:00"
	elseif act == "tilt_on" then
		return "Tilt Guard on, queue paused 10:00"
	elseif act == "safe" then
		return "profile Safe"
	elseif act == "defense" then
		return "profile Defense"
	elseif act == "aggro" then
		return "profile Aggro"
	elseif act == "auto_on" then
		return "Auto Queue on"
	elseif act == "train_shot" then
		return "Shot Trainer on"
	end
	return "keep setup"
end
function Stats.agentWeakShot(shots)
	if type(shots) ~= "table" then
		return nil, 0, 0
	end
	local bestName, bestRate, bestH, bestA = nil, 0.5, 0, 0
	for name, rec in pairs(shots) do
		if type(rec) == "table" then
			local a = tonumber(rec.a) or 0
			local h = tonumber(rec.h) or 0
			if a >= 4 then
				local rate = h / a
				if rate < bestRate then
					bestRate, bestName, bestH, bestA = rate, tostring(name), h, a
				end
			end
		end
	end
	return bestName, bestH, bestA
end
function Stats.agentCredit(reward)
	local a = type(Stats.data) == "table" and type(Stats.data.agent) == "table" and Stats.data.agent or nil
	if not a then
		return nil
	end
	local p = a.pending
	if type(p) ~= "table" then
		return nil
	end
	local r = tonumber(reward) or 0
	if r < 0 then
		r = 0
	elseif r > 1 then
		r = 1
	end
	if type(a.pol) ~= "table" then
		a.pol = {}
	end
	if type(a.pol[p.ctx]) ~= "table" then
		a.pol[p.ctx] = {}
	end
	local row = a.pol[p.ctx][p.act]
	if type(row) ~= "table" then
		row = { n = 0, s = 0 }
		a.pol[p.ctx][p.act] = row
	end
	row.n = (tonumber(row.n) or 0) + 1
	row.s = (tonumber(row.s) or 0) + r
	a.n = (tonumber(a.n) or 0) + 1
	local resTxt = r >= 0.5 and "W" or "L"
	if r >= 0.5 then
		a.wins = (tonumber(a.wins) or 0) + 1
	end
	a.pending = nil
	if type(a.last) == "table" and a.last.act == p.act and a.last.ctx == p.ctx then
		a.last.res = resTxt
	end
	if type(a.hist) ~= "table" then
		a.hist = {}
	end
	table.insert(a.hist, { act = p.act, ctx = p.ctx, why = p.why, res = resTxt })
	while #a.hist > 8 do
		table.remove(a.hist, 1)
	end
	Stats.dirty = true
	return resTxt
end
function Stats.agentLine(agentOn, a)
	local mem = type(a) == "table" and a or {}
	local n = math.max(0, math.floor(tonumber(mem.n) or 0))
	local wins = math.max(0, math.floor(tonumber(mem.wins) or 0))
	local sumTxt = n > 0 and string.format("decisions %d  ·  wins %d (%d%%)", n, wins, math.floor((wins / n) * 100 + 0.5)) or "no decisions yet"
	if agentOn ~= true then
		if n > 0 then
			return "Agent: OFF  ·  " .. sumTxt .. "  ·  turn on in Toggles"
		end
		return "Agent: OFF  ·  turn on in Toggles"
	end
	local last = type(mem.last) == "table" and mem.last or nil
	if last and last.act then
		local resTxt = type(last.res) == "string" and ("  ·  " .. last.res) or ""
		return "Agent: ON  ·  last: " .. Stats.agentActText(last.act) .. "  ·  why: " .. tostring(last.why or "-") .. resTxt .. "  ·  " .. sumTxt
	end
	return "Agent: ON  ·  watching  ·  " .. sumTxt
end
function Stats.queueAgent(qtxt, left)
	local s = math.max(0, math.floor((tonumber(left) or 0) + 0.5))
	if s <= 0 then
		return qtxt
	end
	return tostring(qtxt or "") .. "  ·  AGENT HOLD " .. Stats.tiltClock(s)
end
function Stats.tiltDo(now)
	state.tiltOn = true
	state.tiltUntil = now + 600
	local ssTilt = state.session
	if ssTilt then
		ssTilt.tilts = (ssTilt.tilts or 0) + 1
	end
	local dkT = todayKey()
	local dlTilt = Stats.data.daily
	if type(dlTilt) == "table" and dlTilt.d == dkT then
		dlTilt.t = (dlTilt.t or 0) + 1
	end
	local ddTilt = type(Stats.data.days) == "table" and Stats.data.days[dkT] or nil
	if type(ddTilt) == "table" then
		ddTilt.t = (ddTilt.t or 0) + 1
	end
	Stats.data.tilts = (tonumber(Stats.data.tilts) or 0) + 1
	Stats.dirty = true
end
function Stats.agentApply(act, now, a, weakName)
	local applied = false
	if act == "hold" then
		state.agentHoldUntil = now + 120
		state.agentHoldPing = true
		applied = true
	elseif act == "tilt_on" then
		if (state.tiltUntil or 0) <= now and state.agentTiltRun ~= state.lossRun then
			CONFIG.tiltGuard = true
			state.agentTiltRun = state.lossRun
			Stats.tiltDo(now)
			applied = true
		end
	elseif act == "safe" then
		applyProfile("Safe")
		applied = true
	elseif act == "defense" then
		applyProfile("Defense")
		applied = true
	elseif act == "aggro" then
		applyProfile("Aggro")
		applied = true
	elseif act == "auto_on" then
		if CONFIG.autoQueue ~= true and state.queueLimitHit ~= true then
			CONFIG.autoQueue = true
			applied = true
		end
	elseif act == "train_shot" then
		CONFIG.shotTrainer = true
		CONFIG.training = false
		if type(weakName) == "string" and weakName ~= "" then
			CONFIG.shot = weakName
		end
		applied = true
	end
	if applied then
		Stats.dirty = true
		pcall(Stats.save)
	end
	return applied
end
function Stats.agentTick(now, rollArg)
	now = tonumber(now) or os.clock()
	if CONFIG.agent ~= true then
		state.agentHoldUntil = 0
		state.agentHoldPing = false
		state.agentCtx = nil
		state.agentAt = 0
		return
	end
	if now - (state.agentAt or 0) < 2 then
		return
	end
	state.agentAt = now
	if type(Stats.data) ~= "table" then
		Stats.data = {}
	end
	if type(Stats.data.agent) ~= "table" then
		Stats.data.agent = { v = 1, pol = {}, hist = {}, n = 0, wins = 0 }
	end
	local a = Stats.data.agent
	local recent = Stats.recentMatches(Stats.data.matches, 4)
	local rw, rl = 0, 0
	for i = 1, #recent do
		local e = recent[i]
		if type(e) == "table" then
			if tonumber(e.w) == 1 then
				rw = rw + 1
			elseif tonumber(e.d) ~= 1 then
				rl = rl + 1
			end
		end
	end
	local tot = type(Stats.data.total) == "table" and Stats.data.total or {}
	local tm = tonumber(tot.m) or 0
	local tw = tonumber(tot.w) or 0
	local wr = tm >= 10 and (tw / tm) or nil
	local badForm = #recent >= 4 and rl >= 3
	local slump = badForm or (wr ~= nil and wr < 0.4)
	local slumpWhy = ""
	if badForm then
		slumpWhy = string.format("form %dW %dL", rw, rl)
	elseif slump then
		slumpWhy = string.format("win rate %d%%", math.floor(wr * 100 + 0.5))
	end
	local weakName, weakH, weakA = Stats.agentWeakShot(Stats.data.shots)
	local obs = {
		ping = state.lastPing,
		jitter = state.lastJitter,
		lossRun = state.lossRun,
		winStreak = tonumber(tot.streak) or 0,
		slump = slump,
		slumpWhy = slumpWhy,
		weakShot = weakName,
		weakHits = weakH,
		weakTries = weakA,
	}
	local ctx, why = Stats.agentObserve(obs)
	if ctx ~= "ping" and state.agentHoldPing then
		state.agentHoldUntil = 0
		state.agentHoldPing = false
	end
	if ctx == "tilt" and (state.tiltUntil or 0) > now then
		return
	end
	if ctx == state.agentCtx and now - (state.agentDecideAt or 0) < 45 then
		return
	end
	state.agentCtx = ctx
	state.agentDecideAt = now
	local acts = Stats.agentActs(ctx)
	local roll = tonumber(rollArg) or math.random()
	local explore = roll < 0.25
	local act = Stats.agentPick(a.pol, ctx, roll, acts)
	local whyFull = why
	if explore and #acts > 1 then
		whyFull = why .. " (try)"
	end
	local applied = Stats.agentApply(act, now, a, weakName)
	if act ~= "keep" and not applied then
		act = "keep"
	end
	local same = type(a.pending) == "table" and a.pending.ctx == ctx and a.pending.act == act
	local prevRes = same and type(a.last) == "table" and a.last.res or nil
	a.last = { act = act, ctx = ctx, why = whyFull, at = os.time(), res = prevRes }
	if not same then
		a.pending = { act = act, ctx = ctx, why = whyFull, at = os.time() }
	end
	Stats.dirty = true
	if applied and UI and UI.notify then
		UI.notify("AGENT  " .. Stats.agentActText(act) .. "  ·  " .. whyFull, act ~= "hold")
	end
	if UI and UI.syncConfig then
		UI.syncConfig()
	end
end

-- ======================= game state reading =======================

local function readEnv(now)
	local session = ClientState.session
	local c = NetBridge.client
	if session == nil or c == nil or c.world == nil then
		return nil, session
	end
	local st = ClientState.state
	local slot = c.slot or ClientState.mySlot
	if slot == nil then
		return nil, session
	end
	local w = c.world
	local live = CONFIG.enabled
		and CONFIG.autoPlay
		and session.kind ~= "freeplay"
		and session.phase == "match"
		and not session.replay
		and not session.spectating
		and not session.testDrive
		and not session.tutorial
		and st ~= nil
		and st.phase == "Play"
		and not st.practice
		and not ClientState.overlay
		and not ClientState.paused
		and ClientState.drill == nil
		and ClientState.course == nil
		and ClientState.showcase == nil
		and w.cars ~= nil
		and w.cars[slot] ~= nil
	if not live then
		return nil, session
	end
	local roster = ClientState.roster or {}
	local info = roster[slot]
	local team = (info and info.team) or 1
	local myScore = (st and (team == 1 and st.s1 or st.s2)) or 0
	local opScore = (st and (team == 1 and st.s2 or st.s1)) or 0
	local ot = (st and st.ot) and true or false
	local clockTxt = ""
	if st then
		local remaining = nil
		if type(st.clockEnd) == "number" and st.clockEnd > 0 then
			remaining = st.clockEnd - workspace:GetServerTimeNow()
		elseif type(st.clock) == "number" then
			remaining = st.clock
		end
		if remaining then
			local secs = math.max(0, math.floor(remaining))
			clockTxt = string.format("  %d:%02d", secs // 60, secs % 60)
		end
	end
	return {
		w = w,
		slot = slot,
		team = team,
		teamSize = session.teamSize or 1,
		mode = session.mode or (st and st.mode) or "soccar",
		session = session,
		now = now,
		scoreTxt = liveScoreText(myScore, opScore, clockTxt, ot),
	}, session
end

-- ======================= brain / input =======================

-- stall chain trainer feedback: ideal timing is jump ~0.2 s + side flip (LT)
local function stallFeedback(dt, offCenter, falling)
	if falling then
		return "PURPLE CATCH"
	elseif offCenter then
		return "OFF CENTER"
	elseif dt < 0.15 then
		return "TOO FAST"
	elseif dt > 0.32 then
		return "TOO SLOW"
	end
	return "PERFECT"
end

-- ======================= shot trainer catalog =======================

local SHOTS = {
	{ name = "FLIP SHOT", actions = { "FLIP SHOT" }, timing = "jump + flip at 2.8 m", keys = "A + direction", hint = "jump, then flip into the ball" },
	{ name = "PURPLE SHOT", actions = { "PURPLE SHOT" }, timing = "wheels to ball, 3.2 m", keys = "A (no stick)", hint = "upside down, jump with no stick" },
	{ name = "GOLD SHOT", actions = { "GOLD SHOT" }, timing = "flip away at 3.3 m", keys = "A + away", hint = "flip away from the ball" },
	{ name = "WHITE SHOT", actions = { "WHITE SHOT" }, timing = "upside down flip", keys = "A + toward", hint = "flip into the ball upside down" },
	{ name = "AERIAL", actions = { "AERIAL" }, timing = "jump by ball height + boost", keys = "A + boost", hint = "jump, boost, flip into the ball" },
	{ name = "CEILING SHOT", actions = { "CEILING SHOT" }, timing = "ball y >= 8 m", keys = "A + boost", hint = "aerial plan high near the ceiling" },
	{ name = "BACKBOARD", actions = { "BACKBOARD" }, timing = "ball near the wall", keys = "A + boost", hint = "aerial plan at the wall" },
	{ name = "PINCH SHOT", actions = { "PINCH SHOT", "WALL PINCH" }, timing = "ball near the wall", keys = "drive + flip", hint = "hit the ball against the wall" },
	{ name = "DRIBBLE FLICK", actions = { "DRIBBLE FLICK" }, timing = "2.8-3.6 m, slow", keys = "A + direction", hint = "push the ball and flick" },
	{ name = "BOUNCE SHOT", actions = { "BOUNCE SHOT" }, timing = "after the bounce", keys = "drive + hit", hint = "hit the ball after it bounces" },
	{ name = "STALL CHAIN", actions = { "STALL", "LADDER STALL", "360 STALL" }, timing = "A ~0.2 s + LT", keys = "A hold + LT", hint = "jump, half roll, wheels hit, repeat" },
	{ name = "STALL TO GOLD", actions = { "GOLD SHOT" }, timing = "stall, then flip away", keys = "A hold + LT, then A + away", hint = "stall, then gold shot" },
	{ name = "STALL TO PURPLE", actions = { "PURPLE SHOT" }, timing = "stall, then neutral jump", keys = "A hold + LT, then A", hint = "stall, then purple shot" },
	{ name = "GOLD KICKOFF", actions = { "GOLD KICKOFF" }, timing = "kickoff, 2.4 m", keys = "A + away", hint = "jump at the kickoff and flip away" },
	{ name = "FAKE KICKOFF", actions = { "FAKE KICKOFF" }, timing = "4.6 m, 0.5 s", keys = "drive + back", hint = "drive in and back off" },
	{ name = "DASH", actions = { "DASH" }, timing = "far ball, 9.5 m", keys = "A + direction", hint = "jump and flip forward to move fast" },
}
local SHOT_NAMES = {}
local SHOT_DEF = {}
local SHOT_BY_ACTION = {}
for i, s in ipairs(SHOTS) do
	SHOT_NAMES[i] = s.name
	SHOT_DEF[s.name] = s
	for j = 1, #s.actions do
		if not SHOT_BY_ACTION[s.actions[j]] then
			SHOT_BY_ACTION[s.actions[j]] = s.name
		end
	end
end
local GROUND_SHOTS = { ["PINCH SHOT"] = true, ["BOUNCE SHOT"] = true, ["FAKE KICKOFF"] = true, ["DASH"] = true, ["GOLD KICKOFF"] = true }

local function shotRec(name)
	if type(Stats.data.shots) ~= "table" then
		Stats.data.shots = {}
	end
	local rec = Stats.data.shots[name]
	if type(rec) ~= "table" then
		rec = { a = 0, h = 0, best = 0 }
		Stats.data.shots[name] = rec
	end
	return rec
end

local function shotIs(name, action)
	local def = SHOT_DEF[name]
	if not def then
		return false
	end
	for i = 1, #def.actions do
		if def.actions[i] == action then
			return true
		end
	end
	return false
end

local function shotPeek(name)
	local shots = Stats.data.shots
	local rec = type(shots) == "table" and shots[name] or nil
	if type(rec) ~= "table" then
		return { a = 0, h = 0, best = 0 }
	end
	return rec
end

-- one line summary for the end of a session (stalls, chain, goals, saves, shots)
local function sessionSummary(s, mins)
	s = s or {}
	local shots = s.shots or {}
	local total = 0
	local parts = {}
	for _, name in ipairs(SHOT_NAMES) do
		local n = tonumber(shots[name]) or 0
		if n > 0 then
			total = total + n
			table.insert(parts, name .. " x" .. tostring(n))
		end
	end
	local txt = string.format("SESSION  %dm  W %d  L %d  stalls %d (best chain x%d)  goals %d  saves %d  shots %d", tonumber(mins) or 0, tonumber(s.w) or 0, tonumber(s.l) or 0, tonumber(s.stalls) or 0, tonumber(s.bestChain) or 0, tonumber(s.goals) or 0, tonumber(s.saves) or 0, total)
	local kw, kl = tonumber(s.kickW) or 0, tonumber(s.kickL) or 0
	if kw + kl > 0 then
		txt = txt .. string.format("  kickoffs %d/%d", kw, kw + kl)
	end
	local asN = tonumber(s.assists) or 0
	if asN > 0 then
		txt = txt .. string.format("  assists %d", asN)
	end
	local landN, downN = tonumber(s.land) or 0, tonumber(s.down) or 0
	if landN > 0 then
		txt = txt .. string.format("  landings %d/%d", downN, landN)
	end
	local tiltN = tonumber(s.tilts) or 0
	if tiltN > 0 then
		txt = txt .. string.format("  tilts %d", tiltN)
	end
	if #parts > 0 then
		txt = txt .. "  [" .. table.concat(parts, ", ") .. "]"
	end
	local xp = tonumber(s.xp) or 0
	local coins = tonumber(s.coins) or 0
	local passXp = tonumber(s.passXp) or 0
	local mvps = tonumber(s.mvps) or 0
	if xp > 0 or coins > 0 or passXp > 0 then
		txt = txt .. string.format("  XP +%d  Bolts +%d", xp, coins)
		if passXp > 0 then
			txt = txt .. string.format("  Pass XP +%d", passXp)
		end
	end
	if mvps > 0 then
		txt = txt .. string.format("  MVP x%d", mvps)
	end
	return txt
end

-- Full text for the last session (About card and Copy Session button).
local function sessionCopyText(ls, total)
	if type(ls) ~= "table" then
		return "No session saved yet"
	end
	local parts = {}
	local sl = type(ls.shotList) == "table" and ls.shotList or {}
	for _, name in ipairs(SHOT_NAMES) do
		local n = tonumber(sl[name]) or 0
		if n > 0 then
			table.insert(parts, name .. " x" .. tostring(n))
		end
	end
	local txt = string.format("W %d  L %d  ·  stalls %d (best chain x%d)  goals %d  saves %d  shots %d  |  %d min", tonumber(ls.w) or 0, tonumber(ls.l) or 0, tonumber(ls.stalls) or 0, tonumber(ls.bestChain) or 0, tonumber(ls.goals) or 0, tonumber(ls.saves) or 0, tonumber(ls.shots) or 0, tonumber(ls.mins) or 0)
	local kw, kl = tonumber(ls.kickW) or 0, tonumber(ls.kickL) or 0
	if kw + kl > 0 then
		txt = txt .. string.format("  ·  kickoffs %d/%d", kw, kw + kl)
	end
	local asN = tonumber(ls.assists) or 0
	if asN > 0 then
		txt = txt .. string.format("  ·  assists %d", asN)
	end
	local landN, downN = tonumber(ls.land) or 0, tonumber(ls.down) or 0
	if landN > 0 then
		txt = txt .. string.format("  ·  landings %d/%d", downN, landN)
	end
	local tiltN = tonumber(ls.tilts) or 0
	if tiltN > 0 then
		txt = txt .. string.format("  ·  tilts %d", tiltN)
	end
	local gainParts = {}
	if (tonumber(ls.xp) or 0) > 0 then
		gainParts[#gainParts + 1] = "XP +" .. tostring(tonumber(ls.xp) or 0)
	end
	if (tonumber(ls.coins) or 0) > 0 then
		gainParts[#gainParts + 1] = "Bolts +" .. tostring(tonumber(ls.coins) or 0)
	end
	if (tonumber(ls.passXp) or 0) > 0 then
		gainParts[#gainParts + 1] = "Pass XP +" .. tostring(tonumber(ls.passXp) or 0)
	end
	if (tonumber(ls.mvps) or 0) > 0 then
		gainParts[#gainParts + 1] = "MVP x" .. tostring(tonumber(ls.mvps) or 0)
	end
	if #gainParts > 0 then
		txt = txt .. "\n" .. table.concat(gainParts, "  ")
	end
	if #parts > 0 then
		txt = txt .. "\n" .. table.concat(parts, ", ")
	end
	local n = tonumber(total) or 0
	if n > 0 then
		txt = txt .. "\nSessions saved: " .. tostring(n)
	end
	return txt
end

-- Recent sessions list (newest first): time, W/L, minutes and XP.
local function sessionsText(list)
	if type(list) ~= "table" or #list == 0 then
		return "No sessions yet"
	end
	local out = {}
	for i = #list, 1, -1 do
		local s = list[i]
		if type(s) == "table" then
			local stamp = "?"
			if tonumber(s.at) then
				local okD, t = pcall(function()
					return os.date("%m-%d %H:%M", tonumber(s.at))
				end)
				if okD and type(t) == "string" then
					stamp = t
				end
			end
			local line = string.format("%s  W %d  L %d  ·  %d min  ·  XP +%d", stamp, tonumber(s.w) or 0, tonumber(s.l) or 0, tonumber(s.mins) or 0, tonumber(s.xp) or 0)
			local kw, kl = tonumber(s.kickW) or 0, tonumber(s.kickL) or 0
			if kw + kl > 0 then
				line = line .. string.format("  ·  kickoffs %d/%d", kw, kw + kl)
			end
			local asA = tonumber(s.assists) or 0
			if asA > 0 then
				line = line .. string.format("  ·  assists %d", asA)
			end
			local landA, downA = tonumber(s.land) or 0, tonumber(s.down) or 0
			if landA > 0 then
				line = line .. string.format("  ·  landings %d/%d", downA, landA)
			end
			local tiltA = tonumber(s.tilts) or 0
			if tiltA > 0 then
				line = line .. string.format("  ·  tilts %d", tiltA)
			end
			out[#out + 1] = line
		end
	end
	if #out == 0 then
		return "No sessions yet"
	end
	return table.concat(out, "\n")
end

local function nextShotName(name)
	for i = 1, #SHOT_NAMES do
		if SHOT_NAMES[i] == name then
			return SHOT_NAMES[(i % #SHOT_NAMES) + 1]
		end
	end
	return SHOT_NAMES[1]
end

-- rank ladder position (1 = lowest, #LADDER = top). Accepts the ladder names
-- and loose game labels (gold, plat, diamond, champ).
local function ladderIndex(label)
	local s = string.lower(tostring(label or ""))
	if s == "" or s == "-" then
		return 0
	end
	if string.match(s, "^%d+/%d+$") then
		return 0
	end
	for i = 1, #LADDER do
		if s == string.lower(LADDER[i]) then
			return i
		end
	end
	for i = #LADDER, 1, -1 do
		if string.find(s, string.lower(LADDER[i]), 1, true) then
			return i
		end
	end
	if string.find(s, "rush", 1, true) or string.find(s, "champ", 1, true) then
		return #LADDER
	end
	if string.find(s, "apex", 1, true) or string.find(s, "diamond", 1, true) then
		return 5
	end
	if string.find(s, "plat", 1, true) then
		return 3
	end
	if string.find(s, "hyper", 1, true) or string.find(s, "gold", 1, true) then
		return 2
	end
	if string.find(s, "silver", 1, true) or string.find(s, "bronze", 1, true) then
		return 1
	end
	return 0
end

-- rank goal progress: returns pct (0..1) and a short text
local function rankGoalProgress(goal, curLabel, curMmr, startLabel, goalMmr, startMmr)
	local gi = ladderIndex(goal)
	if gi == 0 then
		return 0, "NO GOAL"
	end
	local ci = ladderIndex(curLabel)
	if ci >= gi then
		return 1, "GOAL REACHED"
	end
	if goalMmr and curMmr and goalMmr > 0 then
		local sm = tonumber(startMmr) or curMmr
		local p = clamp((curMmr - sm) / math.max(1, goalMmr - sm), 0, 1)
		return p, string.format("MMR %d / %d", math.floor(curMmr + 0.5), math.floor(goalMmr + 0.5))
	end
	local si = ladderIndex(startLabel)
	if si < 1 then
		si = 1
	end
	if si >= gi then
		si = gi - 1
	end
	if ci < si then
		ci = si
	end
	local p = (ci - si) / (gi - si)
	return clamp(p, 0, 1), string.format("%d of %d tiers", ci - si, gi - si)
end


-- current ranked entry from the game profile (label, mmr, games, placed).
-- The label can be a placements counter like "3/5", so try the game's own
-- rankLabel first and fall back to the MMR thresholds.
local function rankInfo()
	local out = { label = "-", mmr = nil, games = nil, placed = false, raw = "-" }
	pcall(function()
		local prof = ClientState.profile
		if prof and type(prof.ranked) == "table" then
			local mode = queueModeFor(CONFIG.queueMode, CONFIG.queueType)
			local size = tostring(clampSize(mode, CONFIG.queueSize))
			local rkey = (mode == "mutators") and "m" or size
			local entry = prof.ranked[rkey]
			if type(entry) == "string" then
				out.raw = entry
				out.label = entry
			elseif type(entry) == "table" then
				local raw = tostring(entry.label or entry.name or entry.tier or entry.rank or "-")
				out.raw = raw
				out.mmr = tonumber(entry.mmr)
				out.games = tonumber(entry.games) or tonumber(string.match(raw, "(%d+)/%d+$"))
				out.placed = entry.placed == true
				local resolved = nil
				if raw ~= "" and raw ~= "-" and not string.match(raw, "^%d+/%d+$") then
					resolved = raw
				end
				if resolved == nil and out.mmr then
					pcall(function()
						local rs = game:GetService("ReplicatedStorage")
						local LocData = rs:WaitForChild("LocData", 0.5)
						if LocData and type(LocData.rankLabel) == "function" then
							local got = LocData.rankLabel({ games = out.games or 0, mmr = out.mmr, placed = out.placed })
							if type(got) == "string" and got ~= "" then
								resolved = got
							end
						end
					end)
				end
				if resolved == nil and out.mmr then
					resolved = rankFromMmr(out.mmr)
				end
				out.label = resolved or "-"
			end
		end
	end)
	return out
end

-- text dump of the detected game fields (for live checks, COPY DIAG)
local function diagText()
	local lines = {}
	local function add(s)
		lines[#lines + 1] = tostring(s)
	end
	add("Sidestrike Wraith v" .. VERSION .. "  diag")
	add("status " .. tostring(state.status or "-") .. "  action " .. tostring(state.action or "-"))
	pcall(function()
		local s = state.session or {}
		local mins = math.max(0, math.floor((os.clock() - (tonumber(s.startedAt) or os.clock())) / 60))
		add("session live  " .. Stats.sessionLive(s, mins))
	end)
	pcall(function()
		local sess = ClientState.session
		if sess then
			add("session phase " .. tostring(sess.phase) .. "  kind " .. tostring(sess.kind) .. "  mode " .. tostring(sess.mode) .. "  size " .. tostring(sess.teamSize or sess.size) .. "  arena " .. tostring(sess.arenaId))
		else
			add("session none")
		end
		local prof = ClientState.profile
		if prof and type(prof.ranked) == "table" then
			local keys = {}
			for k, v in pairs(prof.ranked) do
				keys[#keys + 1] = tostring(k) .. ":" .. type(v)
			end
			table.sort(keys)
			add("profile.ranked " .. table.concat(keys, " "))
			for _, k in ipairs({ "1", "2", "3", "m" }) do
				local e = prof.ranked[k]
				if type(e) == "table" then
					local parts = {}
					for kk, vv in pairs(e) do
						if type(vv) ~= "table" then
							parts[#parts + 1] = tostring(kk) .. "=" .. tostring(vv)
						end
					end
					table.sort(parts)
					add("ranked[" .. k .. "] " .. table.concat(parts, " "))
				elseif e ~= nil then
					add("ranked[" .. k .. "] " .. tostring(e))
				end
			end
		else
			add("profile.ranked none")
		end
		local c = NetBridge.client
		add("client world " .. tostring(c ~= nil and c.world ~= nil) .. "  slot " .. tostring(c and c.slot))
		local stn = ClientState.state
		add("state phase " .. tostring(stn and stn.phase) .. "  overlay " .. tostring(ClientState.overlay) .. "  paused " .. tostring(ClientState.paused))
		local slotD = c and (c.slot or ClientState.mySlot) or ClientState.mySlot
		local carD = c and c.world and slotD and c.world.cars[slotD] or nil
		local ballD = c and c.world and c.world.ball or nil
		add("car " .. tostring(carD ~= nil) .. "  ball " .. tostring(ballD ~= nil) .. (ballD and string.format("  ball at %.1f %.1f", tonumber(ballD.x) or 0, tonumber(ballD.y) or 0) or ""))
	end)
	add("last error " .. tostring(state.lastError or "none"))
	add("game " .. tostring(state.gameTitle or "Game state") .. "  " .. tostring(state.gameTxt or "-"))
	add("hook ok " .. tostring(Controls.sample == state.hook) .. "  fixes " .. tostring(state.hookFixes or 0))
	local ri = rankInfo()
	add("rank label=" .. tostring(ri.label) .. " raw=" .. tostring(ri.raw) .. " mmr=" .. tostring(ri.mmr) .. " games=" .. tostring(ri.games) .. " placed=" .. tostring(ri.placed))
	add("rank goal " .. tostring(CONFIG.rankGoal or "None") .. "  jobs " .. tostring(Stats.data.sessions or 0))
	add("setup " .. Stats.setupLine(CONFIG))
	add("auto queue " .. tostring(CONFIG.autoQueue == true) .. "  matches " .. tostring(state.sessionMatches or 0) .. "  limit " .. tostring(tonumber(CONFIG.autoQueueMax) or 0))
	local wuLast = Stats.warmupLastText(Stats.data.lastWarmup)
	if wuLast ~= "" then
		add("warmup  " .. wuLast)
	end
	add("shots tracked " .. tostring(type(Stats.data.shots) == "table" and next(Stats.data.shots) ~= nil and "yes" or "no"))
	add("last match " .. Stats.lastMatchText())
	if type(Stats.data.lastSession) == "table" then
		add("last session " .. sessionCopyText(Stats.data.lastSession, Stats.data.sessions))
	end
	if type(Stats.data.react) == "table" then
		add("reaction  " .. Stats.reactText(Stats.data.react.avg, Stats.data.react.last, Stats.data.react.log))
	end
	local hlD = {}
	local rlD = Stats.recentMatches(Stats.data.matches, 6)
	for i = 1, #rlD do
		hlD[i] = Stats.matchLine(rlD[i])
	end
	if #hlD > 0 then
		add("history  " .. table.concat(hlD, "  |  "))
	end
	add("best win " .. Stats.bestWinText(Stats.data.matches))
	local otDiag = Stats.otText(Stats.data.matches)
	if otDiag ~= "" then
		add(otDiag)
	end
	add(Stats.rankBadgeText(Stats.data.rankBadge))
	local sbDiag = Stats.starterBadgeText(Stats.data.progress)
	if sbDiag ~= "" then
		add(sbDiag)
	end
	if type(state.lastCoachTxt) == "string" and state.lastCoachTxt ~= "" then
		add("coach  " .. string.gsub(state.lastCoachTxt, "\n", "  |  "))
	end
	add("learning  " .. Learn.summary())
	add("agent  " .. Stats.agentLine(CONFIG.agent == true, type(Stats.data) == "table" and Stats.data.agent or nil))
	add("aerial " .. string.gsub(tostring(Stats.aerialText(Stats.data.aerial)), "\n", "  |  "))
	add("kickoff " .. string.gsub(tostring(Stats.kickText(Stats.data.kick, CONFIG.kickoff)), "\n", "  |  "))
	add("boost lab " .. string.gsub(tostring(Stats.boostText(Stats.data.boostLab)), "\n", "  |  "))
	add("tilt guard " .. tostring(CONFIG.tiltGuard and "on" or "off") .. "  loss run " .. tostring(state.lossRun or 0) .. "  paused " .. tostring((state.tiltUntil or 0) > os.clock()) .. "  tilts " .. tostring((state.session and state.session.tilts) or 0) .. "  total " .. tostring(tonumber(Stats.data.tilts) or 0))
	return table.concat(lines, "\n")
end

-- returns sx, sy, jp, jh, boost, roll, rroll, action, sflip
local function decide(now)
	local env, session = readEnv(now)
	if not env then
		local actTxt = state.partyWait and "WAITING FOR LEADER" or "IDLE"
		local sTxt = ""
		pcall(function()
			local st = ClientState.state
			sTxt = sessionState(session, type(st) == "table" and st.practice == true)
		end)
		if session == nil then
			if CONFIG.tiltGuard and (state.tiltUntil or 0) > now then
				state.status = Stats.tiltStatus((state.tiltUntil or 0) - now)
			else
				state.status = (ClientState.queue ~= nil) and "QUEUE" or ((state.queueBad or state.rankedBad or ((state.agentHoldUntil or 0) > now)) and "QUEUE PAUSED" or (state.partyWait and "PARTY" or "LOBBY"))
			end
		elseif session.phase ~= "results" and sTxt ~= "" then
			state.status = sTxt
			if sTxt == "REPLAY" or sTxt == "SPECTATING" then
				actTxt = "WATCHING"
			end
		elseif session.phase == "results" then
			state.status = "RESULTS"
			if CONFIG.autoQueue then
				local act, _, wait = nextQueueAction(ClientState.results, session)
				if wait ~= "" then
					actTxt = wait
				elseif act == "rematch" then
					actTxt = "REMATCH"
				elseif act == "nextMatch" then
					actTxt = "NEXT MATCH"
				elseif act ~= "" then
					actTxt = "QUEUE"
				end
			end
		elseif session.phase == "match" then
			local phTxt = ""
			pcall(function()
				local st = ClientState.state
				local slot = ClientState.mySlot
				local info = slot and ClientState.roster and ClientState.roster[slot]
				local team = (info and info.team) or 1
				local replaying = ClientState.replaying == true
				phTxt = phaseStatus(st, team, workspace:GetServerTimeNow(), replaying)
				local ph = type(st) == "table" and tostring(st.phase or "") or ""
				if ph ~= state.phaseSeen then
					local prevPh = state.phaseSeen
					state.phaseSeen = ph
					if ph == "Play" and prevPh == "Countdown" and UI and UI.notify then
						UI.notify("GO!", true)
					elseif ph == "End" and prevPh ~= nil and prevPh ~= "End" and UI and UI.notify then
						UI.notify("FULL TIME", true)
					end
				end
				if ClientState.paused then
					phTxt = "PAUSED"
					actTxt = "MENU OPEN"
				elseif ph == "Countdown" then
					actTxt = "GET READY"
				elseif ph == "Goal" then
					actTxt = (st.replay and not st.skipped and replaying) and "REPLAY" or "GOAL"
				elseif ph == "End" then
					actTxt = "FULL TIME"
				end
			end)
			state.status = phTxt ~= "" and phTxt or "MATCH"
		else
			state.status = "IDLE"
		end
		return 0, 0, false, false, false, false, false, actTxt
	end

	local tag = matchTag(session.kind, nil, session)
	local scoreTxt = tostring(env.scoreTxt or "")
	if tag ~= "" then
		state.status = tag .. "  " .. scoreTxt
	else
		state.status = "MATCH  " .. scoreTxt
	end
	local w, slot, team, teamSize, mode = env.w, env.slot, env.team, env.teamSize, env.mode
	local reach = mutReach(w.mut)
	local me = w.cars and w.cars[slot]
	local ball = w.ball
	if me == nil or me.body == nil or ball == nil then
		state.status = "WAITING  game data"
		return 0, 0, false, false, false, false, false, "IDLE", false
	end
	local body = me.body
	local cx, cy, cvx, cvy = body.x, body.y, body.vx, body.vy
	local bx, by, bvx, bvy = ball.x, ball.y, ball.vx, ball.vy
	local grounded = me.grounded or me.partial
	local inAir = not grounded

	if bot.sid ~= session.sid then
		bot.sid = session.sid
		bot.path = nil
		bot.pathAge = 99
		bot.jumpT = -99
		bot.flipped = false
		bot.targetSetAt = 0
		bot.airReset = false
		bot.stallUntil = 0
		bot.wasAir = false
		bot.aerialFlight = false
	end

	if now - bot.targetSetAt > 4.0 or bot.targetSetAt == 0 then
		pickTarget(w, slot, team, now, mode)
	end

	bot.pathAge = bot.pathAge + 1
	local pathSteps = (sanitizeMode(mode) == "hoops" or sanitizeMode(mode) == "volleyball") and 240 or 156
	if bot.pathAge >= (state.lowPower and 14 or 8) or not bot.path then
		bot.path = predictBall(w, bx, by, bvx, bvy, pathSteps)
		bot.pathAge = 0
	end

	if inAir and now - bot.jumpT > 2.5 then
		bot.jumpT = -99
		bot.flipped = false
	end
	if grounded and now - bot.jumpT > 0.45 then
		bot.jumpT = -99
		bot.flipped = false
		bot.airReset = false
	end
	if grounded and (bot.stalls or 0) > 0 and now - (bot.lastResetAt or 0) > 1.2 then
		bot.stalls = 0
	end
	if grounded then
		if bot.wasAir then
			bot.wasAir = false
			if bot.aerialFlight then
				bot.aerialFlight = false
				local downOk = me.us == 1
				Stats.data.aerial = Stats.aerialLand(Stats.data.aerial, downOk)
				Stats.dirty = true
				if state.match then
					state.match.land = (state.match.land or 0) + 1
					if downOk then
						state.match.down = (state.match.down or 0) + 1
					end
					local ssLand = state.session
					if ssLand then
						ssLand.land = (ssLand.land or 0) + 1
						if downOk then
							ssLand.down = (ssLand.down or 0) + 1
						end
					end
				end
			end
		end
		bot.lastJumps = me.jumps or 0
		bot.lastDodges = me.dodges or 0
	else
		bot.wasAir = true
	end

	if state.hesitateUntil > now then
		return 0, 0, false, false, false, false, false, "PAUSE"
	end

	local ownGoal = goalShape(w, team)
	local oppGoal = goalShape(w, team == 1 and 2 or 1)
	local tx, ty = bot.targetX, bot.targetY
	local atkSign = (team == 1) and 1 or -1
	if sanitizeMode(mode) == "volleyball" and bx * atkSign <= 0 then
		local vax, vay = volleyLob(bx, by, atkSign, oppGoal, 16)
		tx, ty = vax, vay
	end
	local warm = (state.warmup and state.warmup.active) and state.warmup.phase or nil
	local brainOn = CONFIG.aiBrain or warm ~= nil
	local shotTrainer = false
	if warm then
		shotTrainer = (warm == "shots")
	else
		shotTrainer = CONFIG.shotTrainer and true or false
	end
	local shotName = shotTrainer and ((warm == "shots" and state.warmup.shot) or CONFIG.shot or SHOT_NAMES[1]) or nil
	local mech = (shotTrainer or warm ~= nil) and 3 or (CONFIG.mechLevel or 0)
	local trainingOn = CONFIG.training or shotTrainer or warm ~= nil
	local drill = "free"
	if warm then
		drill = (warm == "stall") and "stall" or "free"
	elseif CONFIG.training then
		drill = CONFIG.drill or "free"
	end
	local keeperDrill = drill == "keeper"
	local defenseDrill = drill == "defense"
	local attackDrill = drill == "attack"
	local keeperOn = (CONFIG.autoKeeper and (not trainingOn)) or keeperDrill or defenseDrill
	if sanitizeMode(mode) == "volleyball" and not (keeperDrill or defenseDrill) then
		keeperOn = false
	end
	local threat = keeperOn and threatTime(bot.path, ownGoal)
	local defending = threat ~= nil
	if (keeperDrill or defenseDrill) and ownGoal then
		defending = true
	elseif (not defending) and keeperOn and ownGoal then
		if math.abs(bx - ownGoal.line) < 7.0 and by < 12.0 then
			defending = true
		end
	end
	if attackDrill then
		defending = false
	end
	local seekTeam = 0
	if w.mut and w.mut.seek then
		seekTeam = readSeek(w)
	end
	local letGo = seekPlan(seekTeam, team) == "leave" and (not defending) and pathHitsGoal(bot.path, oppGoal)
	local volleyLetGo = sanitizeMode(mode) == "volleyball" and bx * atkSign <= 0 and volleyCrosses(bot.path, atkSign)
	local opps = {}
	local oppNearBall = false
	local roster0 = ClientState.roster or {}
	for i, car in ipairs(w.cars or {}) do
		if i ~= slot and car.body and car.body.active then
			local inf = roster0[i]
			if inf and inf.team ~= team then
				local ob = car.body
				opps[#opps + 1] = { x = ob.x, y = ob.y }
				if len(ob.x - bx, ob.y - by) < 4.5 then
					oppNearBall = true
				end
			end
		end
	end

	-- teammate check (rotation for 2v2 / 3v3)
	local mateCloser = false
	if teamSize > 1 then
		local roster = ClientState.roster or {}
		local myDist = len(bx - cx, by - cy)
		local margin = 4.5 - 2.5 * (CONFIG.aggro or 1)
		for i, car in ipairs(w.cars or {}) do
			if i ~= slot and car.body and car.body.active then
				local info = roster[i]
				if info and info.team == team then
					if len(car.body.x - bx, car.body.y - by) + margin < myDist then
						mateCloser = true
					end
				end
			end
		end
	end

	-- ============ in the air ============
	if inAir then
		local dBall = len(bx - cx, by - cy)
		local action = "AIR"

		-- reset gained (dodge back after a flip, jump back after a reset
		-- jump, or the game's own flip reset event): count the stall and
		-- give the trainer feedback
		local counterReset = (bot.lastDodges == 0 and me.dodges > 0) or (bot.lastJumps == 0 and (me.jumps or 0) > 0)
		local gotReset, newFxReset = stallReset(counterReset, state.fxResetAt, bot.lastFxResetAt, bot.lastResetAt, now)
		bot.lastFxResetAt = newFxReset
		if gotReset then
			bot.stalls = (bot.stalls or 0) + 1
			bot.lastResetAt = now
			state.shotResetAt = now
			local ss = state.session
			if ss then
				ss.stalls = (ss.stalls or 0) + 1
				if bot.stalls > (ss.bestChain or 0) then
					ss.bestChain = bot.stalls
				end
			end
			local wu = state.warmup
			if wu and wu.active and wu.phase == "stall" then
				wu.stalls = (wu.stalls or 0) + 1
				if bot.stalls > (wu.stallBest or 0) then
					wu.stallBest = bot.stalls
				end
			end
			local dt = now - ((bot.stallActAt or -99) > 0 and bot.stallActAt or (bot.stallStart or now))
			bot.lastStallMs = math.floor(dt * 1000 + 0.5)
			bot.stallStart = nil
			local st = state.stall
			if st then
				local fb = stallFeedback(dt, math.abs(bx - cx) > 1.0, bvy < -0.5)
				if fb == "OFF CENTER" then
					st.offCenter = (st.offCenter or 0) + 1
				elseif fb == "PERFECT" then
					st.perfect = (st.perfect or 0) + 1
				end
				st.chain = bot.stalls
				st.lastMs = bot.lastStallMs
				st.feedback = fb
				st.total = (st.total or 0) + 1
				if bot.stalls > (st.best or 0) then
					st.best = bot.stalls
					if bot.stalls >= 2 and UI and UI.notify then
						UI.notify("STALL CHAIN x" .. tostring(bot.stalls), true)
					end
				end
				if type(Stats.data.stall) ~= "table" then
					Stats.data.stall = {}
				end
				Stats.data.stall.best = math.max(tonumber(Stats.data.stall.best) or 0, st.best or 0)
				Stats.data.stall.total = (tonumber(Stats.data.stall.total) or 0) + 1
				Stats.dirty = true
				local mm = state.match
				if mm then
					mm.stalls = (mm.stalls or 0) + 1
					if bot.stalls > (mm.bestChain or 0) then
						mm.bestChain = bot.stalls
					end
					if fb == "OFF CENTER" then
						mm.offCenter = (mm.offCenter or 0) + 1
					end
				end
			end
		end
		bot.lastDodges = me.dodges
		bot.lastJumps = me.jumps or 0

		if letGo or volleyLetGo then
			return 0, 0, false, false, false, false, false, "LET IT GO"
		end

		-- stall / flip reset chain. A stall is: jump (hold ~0.2 s), half roll
		-- (side flip, the default Roll button) so the wheels face the ball, and
		-- wait for the wheel touch (reset). After the reset half roll back up
		-- and jump again to chain. If the ball is very close and lined up with
		-- the goal, skip the chain and take the shot (stall to purple / gold).
		local urgentStall = dBall < 3.0
		local stallDrill = (CONFIG.training and CONFIG.drill == "stall") or (shotTrainer and shotName == "STALL CHAIN")
		local stallShot = (not shotTrainer) or shotName == "STALL CHAIN" or shotName == "STALL TO GOLD" or shotName == "STALL TO PURPLE"
		local stallMax = stallDrill and 5 or 3
		local hp = nil
		if CONFIG.humanizer then
			hp = humanizerParams()
			stallMax = math.min(stallMax, hp.stallMax or stallMax)
		end
		if (bot.stalls or 0) > 0 and now - (bot.lastResetAt or 0) > 1.2 then
			bot.stalls = 0
		end
		local goalAlign = 0
		do
			local gdx, gdy = tx - bx, ty - by
			local gl = len(gdx, gdy)
			local bdx, bdy = bx - cx, by - cy
			local bl = len(bdx, bdy)
			if gl > 1e-3 and bl > 1e-3 then
				goalAlign = (bdx / bl) * (gdx / gl) + (bdy / bl) * (gdy / gl)
			end
		end
		local shotReady = (not stallDrill) and (bot.stalls or 0) >= 1 and dBall < 3.2 * reach and goalAlign > 0.5
		local stallEntry = me.dodges == 0 or (me.dodges > 0 and (bot.stalls or 0) >= 1) or stallDrill
		if stallShot and ((brainOn and mech >= 2) or stallDrill) and not bot.airReset and by > cy + 0.3 and dBall < 5.5 and now > bot.stallUntil and (bot.stalls or 0) < stallMax and not (urgentStall and (bot.stalls or 0) >= 1) and not shotReady and stallEntry then
			local canChain = me.dodges > 0 and (bot.stalls or 0) >= 1 and (bot.stalls or 0) < stallMax
			local catchTxt = (bvy < -0.5) and "PURPLE CATCH" or nil
			local chainTxt = (bot.stalls or 0) >= 2 and "360 STALL" or ((bot.stalls or 0) >= 1 and "LADDER STALL" or "STALL")
			local hasJump = me.jumps == nil or me.jumps > 0
			if not oppNearBall then
				if (bot.stalls or 0) == 0 and bot.stallStart == nil then
					bot.stallStart = now
				end
				local rollDelay = hp and hp.stallDelay or 0
				local canFlipNow = now - (bot.sflipAt or -99) > 0.12
				local offX = math.abs(bx - cx) > 0.8
				local realign = clamp((bx - cx) / 2.5, -1, 1)
				if me.us == 1 then
					-- upright below the ball: close in, jump (hold ~0.2 s), half roll
					local near = dBall < 3.3 * reach
					local jp = false
					local jh = (now - bot.jumpT) < 0.22
					if near and hasJump and (now - bot.jumpT) > 0.12 and jumpGate(now) then
						jp = true
						bot.jumpT = now
						bot.stallActAt = now
						jh = true
					end
					local sf = false
					if canFlipNow and (near or jp) and (now - (bot.stallActAt or -99)) >= rollDelay then
						sf = true
						bot.sflipAt = now
						bot.stallActAt = now
					end
					local boost = me.boost > 1 and (by - cy) > 1.0 and (not near or (offX and (bx - cx) * (me.fs or 1) > 0))
					local sx2, sy2 = 0, 0
					if not near then
						local dx2, dy2 = bx - cx, by - cy
						local dl2 = len(dx2, dy2)
						if dl2 > 1e-3 then
							sx2, sy2 = dx2 / dl2, dy2 / dl2
						end
					elseif offX then
						sx2 = realign
					end
					return sx2, sy2, jp, jh, boost, false, false, catchTxt or chainTxt, sf
				elseif canChain then
					-- upside down with a fresh reset: half roll back upright to chain
					local sf = false
					if canFlipNow and (now - (bot.lastResetAt or now)) >= rollDelay then
						sf = true
						bot.sflipAt = now
						bot.stallActAt = now
					end
					return (offX and realign or 0), 0, false, false, false, false, false, catchTxt or chainTxt, sf
				elseif dBall < 3.6 * reach then
					action = "RESET"
					return (offX and realign or 0), 0, false, false, false, false, false, action
				end
			end
		end

		if now < bot.dashUntil and me.dodges > 0 and (now - bot.jumpT) > 0.08 and jumpGate(now, true) then
			bot.dashUntil = 0
			return bot.dashX, bot.dashY, true, false, true, false, false, "DASH"
		end

		local lead = netLead(state.lastPing, state.lastJitter)
		local dx, dy = bx + bvx * lead - cx, by + bvy * lead - cy
		local d = len(dx, dy)
		local d0 = len(bx - cx, by - cy)
		local nx, ny = 0, 0
		if d0 > 1e-3 then
			nx, ny = (bx - cx) / d0, (by - cy) / d0
		end
		local gdx, gdy = tx - bx, ty - by
		local gl = len(gdx, gdy)
		local ux, uy = 0, 0
		if gl > 1e-3 then
			ux, uy = gdx / gl, gdy / gl
		end
		local nAlign = nx * ux + ny * uy
		if defending and ownGoal then
			-- clear the ball away from our goal: push it from the goal side
			local ox, oy = modeAim(mode, ownGoal, ownGoal.line, (ownGoal.y1 + ownGoal.y2) / 2, -ownGoal.sign)
			local cdx, cdy = bx - ox, by - oy
			local cl = len(cdx, cdy)
			if cl > 1e-3 then
				ux, uy = cdx / cl, cdy / cl
			else
				ux, uy = (ownGoal.sign == -1) and 1 or -1, 0
			end
			nAlign = nx * ux + ny * uy
		end
		local sx, sy = 0, 0
		if d0 < 3.3 * reach and nAlign > 0.5 then
			if d > 1e-3 then
				sx, sy = dx / d, dy / d
			end
		else
			sx, sy = steerBehind(cx, cy, bx, by, ux, uy)
		end
		local reserve = boostReserve(w.mut, d)
		local boost = me.boost > reserve and d > 1.5 and (nAlign > 0.5 or d > 5) and ((now - bot.jumpT) > 0.12 or d > 2.5)
		local jh = (now - bot.jumpT) < 0.22
		local jp = false
		local sf = false
		local canFlip = me.dodges > 0 and (now - bot.jumpT) > 0.12
		local trainShot = shotTrainer and shotName or nil
		if now < bot.pancakeUntil then
			action = "PANCAKE KICKOFF"
		elseif now < bot.goldUntil and canFlip then
			if jumpGate(now, true) then
				jp = true
				bot.goldUntil = 0
				sx, sy = -dx / (d + 1e-6), -dy / (d + 1e-6)
				action = "GOLD KICKOFF"
			end
		elseif trainShot == "PURPLE SHOT" or trainShot == "WHITE SHOT" then
			-- half roll to upside down, then purple shot (neutral jump) or white shot (flip)
			if me.us == 1 and d0 < 3.2 * reach and now - (bot.sflipAt or -99) > 0.12 then
				sf = true
				bot.sflipAt = now
			elseif me.us == -1 and d < 3.2 * reach and canFlip and jumpGate(now, true) then
				jp = true
				if trainShot == "PURPLE SHOT" then
					sx, sy = 0, 0
					action = "PURPLE SHOT"
				else
					bot.flipped = true
					action = "WHITE SHOT"
				end
			end
		elseif me.us == -1 and d < 3.2 * reach and canFlip and trainShot ~= "STALL TO GOLD" then
			if jumpGate(now, true) then
				jp = true
				sx, sy = 0, 0
				action = "PURPLE SHOT"
			end
		elseif d < 3.3 * reach and canFlip then
			local special = (bot.stalls or 0) >= 1 or by > 22 or by < cy - 0.3 or me.us == -1 or math.abs(bx) > 21 or trainShot == "GOLD SHOT"
			if (special or nAlign > 0.85) and jumpGate(now, true) then
				jp = true
				bot.flipped = true
				if (bot.stalls or 0) >= 1 or trainShot == "GOLD SHOT" then
					sx, sy = -dx / (d + 1e-6), -dy / (d + 1e-6)
					action = "GOLD SHOT"
				elseif by > 22 then
					action = "CEILING PINCH"
				elseif by < cy - 0.3 then
					action = "GROUND PINCH"
				elseif me.us == -1 then
					action = "WHITE SHOT"
				else
					action = "AERIAL"
				end
			end
		end
		if action == "AIR" then
			action = "FLY"
		end
		-- fast fall: drop faster when the ball is well below us and we are not
		-- about to reach it (stick straight down, Vehicle fastFallSpeedMin 4.5)
		if by < cy - 3.0 and cvy < -1.0 and d0 > 4.0 then
			sx, sy = 0, -1
			action = "FAST FALL"
		end
		return sx, sy, jp, jh, boost, false, false, action, sf
	end

	-- ============ on the ground ============
	local sign = (team == 1) and 1 or -1
	if CONFIG.defenseOnly and not defending then
		local hx, gy = defenseHome(ownGoal, sign)
		local hdx, hdy = hx - cx, gy - cy
		local hd = len(hdx, hdy)
		if hd > 1.5 then
			return hdx / hd, hdy / hd, false, false, false, false, false, "DEFEND"
		end
		return 0, 0, false, false, false, false, false, "DEFEND"
	end
	if defending and ownGoal and CONFIG.autoKeeper then
		local gx = ownGoal.line + sign * 2.5
		local crossY, crossT = nil, nil
		for i = 1, #bot.path do
			local p = bot.path[i]
			if (sign == 1 and p.x <= gx) or (sign == -1 and p.x >= gx) then
				crossY, crossT = p.y, p.t
				break
			end
		end
		local cyCross = crossY or by
		local wantY = clamp(cyCross, 0.9, 10.5)
		local dxk, dyk = gx - cx, wantY - cy
		local dk = len(dxk, dyk)
		local high = cyCross > 4.2
		local jp, jh = false, false
		local jt = high and jumpTimeForHeight(cyCross, w.mut and w.mut.gravityScale, w.mut and w.mut.boostStrengthScale) or nil
		if jt and bot.jumpT < 0 and crossT and crossT <= jt + 0.05 and dk < 14 and me.boost > boostReserve(w.mut, 10) and jumpGate(now) then
			jp = true
			jh = true
			bot.jumpT = now
			bot.flipped = false
			bot.airReset = false
			bot.stalls = 0
		end
		local sxk, syk = 0, 0
		if dk > 0.8 then
			sxk, syk = dxk / dk, dyk / dk
		end
		local boost = (high or dk > 4) and me.boost > boostReserve(w.mut, 10)
		return sxk, syk, jp, jh, boost, false, false, "KEEPER"
	end
	if letGo then
		local gx = oppGoal and ((oppGoal.x1 + oppGoal.x2) / 2) or (sign * 25.6)
		local gy = oppGoal and ((oppGoal.y1 + oppGoal.y2) / 2) or 12.8
		local sxg, syg = seekStepAside(bx, by, gx, gy, cx, cy)
		return sxg, syg, false, false, false, false, false, "LET IT GO"
	end
	if volleyLetGo then
		return 0, 0, false, false, false, false, false, "LET IT GO"
	end
	-- purple bounce: ball right above the car, jump with no stick to pop it up
	if brainOn and mech >= 1 and math.abs(bx - cx) < 1.6 * reach and by > cy + 1.4 * reach and by < cy + 4.5 * reach and bot.jumpT < 0 and jumpGate(now) then
		bot.jumpT = now
		bot.flipped = false
		bot.airReset = false
		return 0, 0, true, false, false, false, false, "PURPLE BOUNCE"
	end
	local kickoff = math.abs(bx) < 0.9 and by < 2.6 and math.abs(bvx) < 0.4 and math.abs(bvy) < 0.4
	if kickoff and not bot.inKickoff then
		bot.inKickoff = true
		local kd = Stats.kickData(Stats.data.kick)
		local kForce = tostring(CONFIG.kickoff or "Auto")
		if shotTrainer and shotName == "GOLD KICKOFF" then
			bot.kickStrat = "GOLD"
		elseif shotTrainer and shotName == "FAKE KICKOFF" then
			bot.kickStrat = "FAKE"
		elseif kForce == "FAKE" or kForce == "GOLD" or kForce == "SIMPLE" or kForce == "PANCAKE" then
			bot.kickStrat = kForce
		elseif mech >= 1 then
			local kp = Stats.kickPick(kd, kd.tries)
			if kp == "FAKE" or kp == "GOLD" then
				bot.kickStrat = kp
			else
				local r = math.random()
				bot.kickStrat = (r < 0.55) and "FAKE" or "GOLD"
			end
		else
			bot.kickStrat = "SIMPLE"
		end
		kd.tries = kd.tries + 1
		Stats.data.kick = kd
		bot.fakeArmed = bot.kickStrat == "FAKE"
	elseif not kickoff then
		bot.inKickoff = false
	end
	if (not defending) and (not trainingOn) and teamSize > 1 and mateCloser then
		local homeX = bx - sign * 4.0
		if sign == 1 then
			homeX = clamp(homeX, -18, 4)
		else
			homeX = clamp(homeX, -4, 18)
		end
		local homeY = 2.0
		local hdx, hdy = homeX - cx, homeY - cy
		local hd = len(hdx, hdy)
		if hd > 1.2 then
			return hdx / hd, hdy / hd, false, false, false, false, false, "SUPPORT"
		end
		return 0, 0, false, false, false, false, false, "SUPPORT"
	end
	if kickoff and bot.kickStrat == "FAKE" and bot.fakeArmed then
		if len(bx - cx, by - cy) < 4.6 then
			bot.fakeArmed = false
			bot.fakeUntil = now + 0.5
		end
	end
	if now < (bot.fakeUntil or 0) then
		local ax, ay = cx - bx, cy - by
		local al = len(ax, ay)
		if al > 1e-3 then
			return ax / al, ay / al, false, false, false, false, false, "FAKE KICKOFF"
		end
	end

	if brainOn and math.abs(bx) > 21.0 and by < 3.6 and (not defending) then
		local wdir = (bx > 0) and 1 or -1
		local ax, ay = bx - wdir * 2.45, math.max(0.6, by - 0.8)
		local pdx, pdy = ax - cx, ay - cy
		local pd = len(pdx, pdy)
		local psx, psy = 0, 0
		if pd > 1e-3 then
			psx, psy = pdx / pd, pdy / pd
		end
		local bpw = len(bx - cx, by - cy)
		local pjp = false
		if bpw < 3.4 * reach and bot.jumpT < 0 and (now - bot.flipShotAt) > 0.9 and jumpGate(now) then
			pjp = true
			bot.jumpT = now
			bot.flipShotAt = now
			bot.flipped = false
		end
		return psx, psy, pjp, pjp, false, false, false, "WALL PINCH"
	end

	-- Basic ground plan always runs. Aerials need AI Brain + mechanics.
	local allowAir = brainOn and mech >= 1 and not CONFIG.groundOnly
	if CONFIG.training and CONFIG.drill == "aerial" then
		allowAir = true
	end
	if shotTrainer and not GROUND_SHOTS[shotName] then
		allowAir = true
	end
	local plan, stage = nil, nil
	do
		local zone = (bx * sign < -2) and 0 or ((bx * sign > 2) and 2 or 1)
		local heightB = by >= 4.2 and 1 or 0
		local distB = len(bx - cx, by - cy) > 10 and 1 or 0
		local fastB = len(bvx, bvy) > 14
		local deepDef = (bx * sign) < -12
		local bkey = featureKey(zone, heightB, distB, oppNearBall, fastB, deepDef)
		bot.bucket = bkey
		local airB, grB = 0, 0
		if CONFIG.training and CONFIG.drill == "aerial" then
			airB = airB + 0.4
		end
		if shotTrainer then
			if shotName == "AERIAL" or shotName == "CEILING SHOT" or shotName == "BACKBOARD" then
				airB = airB + 0.6
			elseif shotName == "BOUNCE SHOT" then
				grB = grB + 0.3
			end
		end
		if brainOn and CONFIG.learn then
			local av = Learn.avg(bkey, "aerial") or 0.5
			local gv = Learn.avg(bkey, "ground") or 0.5
			airB = (av - 0.5) * 0.8 + rand(-0.05, 0.05)
			grB = (gv - 0.5) * 0.8 + rand(-0.05, 0.05)
			if av < 0.42 and gv > av then
				allowAir = false
			end
		end
		local bounceB = (shotTrainer and shotName == "BOUNCE SHOT") and 0.35 or 0
		local bounds = arenaBounds(w.arena)
		bounds.speed = carSpeed(w.mut)
		plan, stage = searchPlan(bot.path, cx, cy, tx, ty, ownGoal, defending, opps, airB, grB, allowAir, bounceB, bounds)
		if not plan and defending then
			plan, stage = searchPlan(bot.path, cx, cy, tx, ty, ownGoal, false, opps, airB, grB, allowAir, bounceB, bounds)
		end
	end

	local sx, sy = 0, 0
	local jp, jh, boost = false, false, false
	local action = "CHASE"

	if plan then
		local p = plan.p
		if not defending then
			local beaten = false
			for oi = 1, #opps do
				local o = opps[oi]
				if len(o.x - p.x, o.y - p.y) / carSpeed(w.mut) + 0.25 < p.t then
					beaten = true
					break
				end
			end
			if beaten then
				local gx = ownGoal and ownGoal.line or (-sign * 25.6)
				local gy = ownGoal and ((ownGoal.y1 + ownGoal.y2) / 2) or 12.8
				local vx2, vy2 = gx - p.x, gy - p.y
				local vl = len(vx2, vy2)
				if vl > 1e-3 then
					local sxp = p.x + vx2 / vl * 6.0
					local syp = math.max(0.8, p.y + vy2 / vl * 6.0)
					local dxs, dys = sxp - cx, syp - cy
					local dsl = len(dxs, dys)
					if dsl > 1e-3 then
						return dxs / dsl, dys / dsl, false, false, false, false, false, "SHADOW"
					end
				end
			end
		end
		local dx, dy = plan.ax - cx, plan.ay - cy
		local d = len(dx, dy)
		if d > 1e-3 then
			sx, sy = dx / d, dy / d
		end
		boost = defending and d > 3.5 and me.boost > boostReserve(w.mut, 10)
		local bp = len(p.x - cx, p.y - cy)
		local gdx, gdy = tx - bx, ty - by
		local gl = len(gdx, gdy)
		local ux, uy = 0, 0
		if gl > 1e-3 then
			ux, uy = gdx / gl, gdy / gl
		end
		local tbx, tby = bx - cx, by - cy
		local tbd = len(tbx, tby)
		local align = 0
		if tbd > 1e-3 then
			align = (tbx / tbd) * ux + (tby / tbd) * uy
		end
		if defending then
			action = "KEEPER"
		elseif sanitizeMode(mode) == "volleyball" then
			action = (bx * atkSign <= 0) and "NET POP" or "SPIKE"
		elseif plan.aerial then
			if p.y >= 8 then
				action = "CEILING SHOT"
			elseif math.abs(p.x) > 22 then
				action = "BACKBOARD"
			else
				action = "AERIAL"
			end
		elseif plan.bounce then
			action = "BOUNCE SHOT"
		elseif kickoff then
			action = bot.kickStrat .. " KICKOFF"
		elseif math.abs(p.x) > 21 then
			action = "PINCH SHOT"
		elseif teamSize > 1 and mateCloser then
			action = "SUPPORT"
		else
			action = "ATTACK"
		end
		if kickoff and bot.kickStrat == "PANCAKE" and bp < 4.4 and bot.jumpT < 0 and jumpGate(now) then
			jp = true
			bot.jumpT = now
			bot.pancakeUntil = now + 0.85
			jh = true
			action = "PANCAKE KICKOFF"
		elseif kickoff and bot.kickStrat == "GOLD" and bp < 2.4 and bot.jumpT < 0 and jumpGate(now) then
			jp = true
			bot.jumpT = now
			bot.goldUntil = now + 0.6
			bot.flipped = false
			action = "GOLD KICKOFF"
		elseif plan.aerial then
			local lead = aerialJumpLead(p, cx, cy, w.mut and w.mut.gravityScale, reach, carSpeed(w.mut), w.mut and w.mut.boostStrengthScale)
			if lead then
				local ad = Stats.aerialData(Stats.data.aerial)
				local band = Stats.aerialBand(p.y)
				local cand = Stats.aerialPick(ad.tries, ad.bands[band].best)
				lead = math.max(0.15, lead + Stats.AERIAL_OFFS[cand])
				if p.t <= lead and bot.jumpT < 0 and jumpGate(now) then
					jp = true
					bot.jumpT = now
					bot.flipped = false
					bot.airReset = false
					bot.stalls = 0
					jh = true
					bot.aerialFlight = true
					state.aerialTry = { band = band, cand = cand, at = now, done = false }
				end
			end
		elseif shotTrainer and (shotName == "PURPLE SHOT" or shotName == "WHITE SHOT" or shotName == "GOLD SHOT") and bp < 3.0 and bot.jumpT < 0 and (now - bot.flipShotAt) > 0.6 and jumpGate(now) then
			jp = true
			bot.jumpT = now
			bot.flipShotAt = now
			bot.flipped = false
			bot.airReset = false
			bot.stalls = 0
			jh = (shotName ~= "GOLD SHOT")
			action = shotName
		elseif mech >= 1 and (d > (shotTrainer and shotName == "DASH" and 6.0 or 9.5) or (kickoff and d > 5.0 and bot.kickStrat == "FAKE")) and bot.jumpT < 0 and (now - bot.dashAt) > 1.2 and jumpGate(now) then
			jp = true
			bot.jumpT = now
			bot.dashAt = now
			bot.dashUntil = now + 0.5
			bot.dashX = dx / d
			bot.dashY = dy / d
			bot.flipped = true
			action = "DASH"
		elseif mech >= 1 and bp < ((shotTrainer and shotName == "FLIP SHOT" and 3.2 or 2.8) * reach) and bot.jumpT < 0 and (now - bot.flipShotAt) > 1.0 and align > 0.5 and jumpGate(now) and not (shotTrainer and shotName == "DRIBBLE FLICK") then
			jp = true
			bot.jumpT = now
			bot.flipShotAt = now
			bot.flipped = false
			bot.airReset = false
			bot.stalls = 0
			jh = false
			action = "FLIP SHOT"
		elseif mech >= 1 and bp >= 2.8 * reach and bp < 3.6 * reach and (oppNearBall or (shotTrainer and shotName == "DRIBBLE FLICK")) and len(cvx, cvy) < 4 and bot.jumpT < 0 and (now - bot.flipShotAt) > 1.0 and align > 0.5 and jumpGate(now) then
			jp = true
			bot.jumpT = now
			bot.flipShotAt = now
			bot.flipped = false
			bot.airReset = false
			bot.stalls = 0
			jh = false
			action = "DRIBBLE FLICK"
		end
	elseif stage and not defending then
		local dx, dy = stage.ax - cx, 0.8 - cy
		local d = len(dx, dy)
		if d > 1e-3 then
			sx, sy = dx / d, dy / d
		end
		boost = false
		action = "SETUP"
	else
		local gdx, gdy = tx - bx, ty - by
		local gl = len(gdx, gdy)
		local ux, uy = 0, 0
		if gl > 1e-3 then
			ux, uy = gdx / gl, gdy / gl
		end
		local tbx, tby = bx - cx, by - cy
		local tbd = len(tbx, tby)
		local align = 0
		if tbd > 1e-3 then
			align = (tbx / tbd) * ux + (tby / tbd) * uy
		end
		if by <= 3.5 and align < 0.2 then
			sx, sy = steerBehind(cx, cy, bx, by, ux, uy)
		else
			local dx, dy = bx - cx, by - cy
			local d = len(dx, dy)
			if d > 1e-3 then
				sx, sy = dx / d, dy / d
			end
		end
		boost = defending and me.boost > boostReserve(w.mut, 10)
		if defending then
			action = "KEEPER"
		elseif teamSize > 1 and mateCloser then
			action = "SUPPORT"
		end
	end

	return sx, sy, jp, jh, boost, false, false, action
end


-- ======================= input bridge =======================

local pushCmd = setmetatable({}, { __call = function(_, sx, sy, jp, jh, boost, roll, rroll, sflip)
	local cmd = state.cmd
	cmd.sx = clamp(sx, -1, 1)
	cmd.sy = clamp(sy, -1, 1)
	cmd.jh = jh and true or false
	cmd.boost = boost and true or false
	cmd.roll = roll and true or false
	cmd.rroll = rroll and true or false
	if jp then
		cmd.jump = true
		pushCmd.fire("j", nil)
	end
	if sflip then
		cmd.sflip = true
		pushCmd.fire("sflip", nil)
	end
end })

pushCmd.fire = function(name, arg)
	pcall(function()
		ClientState.remotes.input:FireServer(name, arg)
	end)
end

pushCmd.neutral = function()
	local cmd = state.cmd
	cmd.sx, cmd.sy = 0, 0
	cmd.jump, cmd.jh, cmd.boost = false, false, false
	cmd.roll, cmd.rroll, cmd.sflip = false, false, false
end

pushCmd.mirror = function()
	local cmd = state.cmd
	local sent = state.sent
	local qx = math.round(cmd.sx / 0.02) * 0.02
	local qy = math.round(cmd.sy / 0.02) * 0.02
	if qx ~= sent.sx or qy ~= sent.sy then
		sent.sx, sent.sy = qx, qy
		pushCmd.fire("s", { qx, qy })
	end
	if cmd.boost ~= sent.boost then
		sent.boost = cmd.boost
		pushCmd.fire("b", cmd.boost)
	end
	if cmd.jh ~= sent.jh then
		sent.jh = cmd.jh
		pushCmd.fire("jh", cmd.jh)
	end
	if cmd.roll ~= sent.roll then
		sent.roll = cmd.roll
		pushCmd.fire("roll", cmd.roll)
	end
	if cmd.rroll ~= sent.rroll then
		sent.rroll = cmd.rroll
		pushCmd.fire("rroll", cmd.rroll)
	end
end

-- ======================= auto queue =======================

local function manageQueue(now)
	if CONFIG.training then
		return
	end
	-- tilt guard: pause Auto Queue after 3 losses in a row
	if CONFIG.tiltGuard and now < (state.tiltUntil or 0) then
		return
	end
	if (state.agentHoldUntil or 0) > now then
		return
	end
	if state.tiltOn then
		state.tiltOn = false
		state.tiltUntil = 0
		if UI and UI.notify then
			UI.notify("TILT GUARD  queue resumed", true)
		end
	end
	-- connection guard: do not join a new queue while ping or jitter is bad
	local pingNow = tonumber(state.lastPing)
	local jitNow = tonumber(state.lastJitter)
	local badNow, guardEv = Stats.queueGuard(pingNow, jitNow, state.queueBad == true)
	if guardEv == "resumed" then
		state.queueBad = false
		if UI and UI.notify then
			UI.notify("AUTO QUEUE RESUMED", true)
		end
	elseif guardEv == "paused" then
		state.queueBad = true
		if UI and UI.notify then
			if pingNow ~= nil and pingNow > 250 then
				UI.notify("AUTO QUEUE PAUSED  ping " .. tostring(math.floor(pingNow)) .. " ms", false)
			else
				UI.notify("AUTO QUEUE PAUSED  jitter " .. tostring(math.floor(jitNow or 0)) .. " ms", false)
			end
		end
	end
	if badNow then
		return
	end
	-- game ready guard: wait until the client modules have data
	if ClientState.profile == nil and ClientState.remotes == nil and NetBridge.client == nil then
		return
	end
	-- ranked guard: do not join a ranked queue while ping or jitter is high
	local rankedBad = Stats.rankedGuard(pingNow, jitNow, CONFIG.queueType == "ranked")
	if rankedBad then
		if not state.rankedBad then
			state.rankedBad = true
			if UI and UI.notify then
				if pingNow ~= nil and pingNow > 180 then
					UI.notify("RANKED PAUSED  ping " .. tostring(math.floor(pingNow)) .. " ms", false)
				else
					UI.notify("RANKED PAUSED  jitter " .. tostring(math.floor(jitNow or 0)) .. " ms", false)
				end
			end
		end
		return
	elseif state.rankedBad then
		state.rankedBad = false
		if UI and UI.notify then
			UI.notify("RANKED RESUMED", true)
		end
	end
	local qmax = tonumber(CONFIG.autoQueueMax) or 0
	if qmax > 0 and (state.sessionMatches or 0) >= qmax then
		return
	end
	local session = ClientState.session
	if session == nil then
		if ClientState.queue ~= nil then
			state.queueTries = 0
			state.partyWait = false
			return
		end
		local partyWait = false
		local psz = 1
		if type(ClientState.partySize) == "function" and type(ClientState.isPartyLeader) == "function" then
			local okP, n = pcall(ClientState.partySize)
			local okL, lead = pcall(ClientState.isPartyLeader)
			psz = tonumber(n) or 1
			partyWait = okP and okL and psz > 1 and not lead
		end
		state.partyWait = partyWait
		state.partySize = partyWait and psz or nil
		state.partyNames = partyWait and partyNames(ClientState.party) or nil
		if partyWait then
			return
		end
		if now >= state.queueHoldUntil then
			state.queueTries = (state.queueTries or 0) + 1
			state.queueHoldUntil = now + math.min(30, 3 + state.queueTries * 2) + rand(0, 2)
			local mode = queueModeFor(CONFIG.queueMode, CONFIG.queueType)
			local size = clampSize(mode, CONFIG.queueSize)
			pcall(function()
				if CONFIG.queueType == "ranked" then
					ClientState.act("playRanked", { sizes = { size }, mutators = false })
				else
					ClientState.act("playPublic", { size = size, mode = mode })
				end
			end)
		end
		return
	end
	state.queueTries = 0
	state.partyWait = false

	if session.phase == "results" and now >= state.resultsHoldUntil then
		state.resultsHoldUntil = now + rand(2.5, 5.5)
		local act, arg = nextQueueAction(ClientState.results, session)
		if act ~= "" then
			pcall(function()
				ClientState.act(act, arg)
			end)
		end
	end
end

-- ======================= warmup routine =======================

local function warmupStart()
	local now = os.clock()
	local wu = state.warmup
	wu.active = true
	wu.startedAt = now
	wu.phase = "free"
	wu.phaseIdx = 1
	wu.phaseEndsAt = now + WARMUP_T.free
	wu.shotIdx = 1
	wu.shot = WARMUP_LIST[1]
	wu.shotEndsAt = now + WARMUP_T.free + WARMUP_T.shot
	wu.attempts = 0
	wu.hits = 0
	wu.goals = 0
	wu.stalls = 0
	wu.stallBest = 0
	wu.summary = ""
	state.shot.active = false
	state.shot.streak = 0
	if UI and UI.notify then
		UI.notify("WARMUP START  2:30", true)
	end
end

local function warmupStop(quiet)
	local wu = state.warmup
	if not wu or not wu.active then
		return
	end
	wu.active = false
	wu.phase = ""
	if not quiet and UI and UI.notify then
		UI.notify("WARMUP STOPPED", false)
	end
end

local function warmupTick(now)
	local wu = state.warmup
	if not wu or not wu.active then
		return
	end
	local inMatch = string.sub(tostring(state.status or ""), 1, 5) == "MATCH"
	if not inMatch then
		pcall(function()
			local s = ClientState.session
			if s ~= nil and s.phase == "match" then
				inMatch = true
			end
		end)
	end
	if not inMatch then
		-- pause the countdown outside a match (lobby, results)
		local dt = now - (wu.lastTick or now)
		wu.lastTick = now
		if dt > 0 and dt < 1 then
			wu.startedAt = (wu.startedAt or now) + dt
			wu.phaseEndsAt = (wu.phaseEndsAt or now) + dt
			wu.shotEndsAt = (wu.shotEndsAt or now) + dt
		end
		return
	end
	wu.lastTick = now
	if now < (wu.phaseEndsAt or 0) then
		if wu.phase == "shots" and now >= (wu.shotEndsAt or 0) then
			wu.shotIdx = (wu.shotIdx or 1) + 1
			if wu.shotIdx > #WARMUP_LIST then
				wu.shotIdx = 1
			end
			wu.shot = WARMUP_LIST[wu.shotIdx]
			wu.shotEndsAt = now + WARMUP_T.shot
			state.shot.active = false
			if UI and UI.notify then
				UI.notify("WARMUP  " .. tostring(wu.shot), true)
			end
		end
		return
	end
	if wu.phase == "free" then
		wu.phase = "shots"
		wu.phaseIdx = 2
		wu.phaseEndsAt = wu.startedAt + WARMUP_T.free + WARMUP_T.shots
		wu.shotIdx = 1
		wu.shot = WARMUP_LIST[1]
		wu.shotEndsAt = now + WARMUP_T.shot
		state.shot.active = false
		if UI and UI.notify then
			UI.notify("WARMUP  SHOTS", true)
		end
	elseif wu.phase == "shots" then
		wu.phase = "stall"
		wu.phaseIdx = 3
		wu.phaseEndsAt = wu.startedAt + WARMUP_T.free + WARMUP_T.shots + WARMUP_T.stall
		state.shot.active = false
		if UI and UI.notify then
			UI.notify("WARMUP  STALL CHAIN", true)
		end
	else
		wu.active = false
		wu.phase = ""
		local secs = now - (wu.startedAt or now)
		wu.summary = warmupSummaryText(wu, secs)
		Stats.data.lastWarmup = { at = os.time(), secs = math.floor(secs + 0.5), attempts = wu.attempts or 0, hits = wu.hits or 0, goals = wu.goals or 0, stalls = wu.stalls or 0, stallBest = wu.stallBest or 0 }
		Stats.dirty = true
		if UI and UI.notify then
			UI.notify("WARMUP DONE", true)
		end
		if UI and UI.setCoach then
			UI.setCoach(wu.summary)
		end
		print("[sidestrike-wraith] " .. wu.summary)
	end
end

local function warmupLabel(now)
	local wu = state.warmup
	if not wu or not wu.active then
		return nil
	end
	local left = math.max(0, math.ceil((wu.phaseEndsAt or now) - now))
	local phaseTxt = "FREE PLAY"
	if wu.phase == "shots" then
		phaseTxt = "SHOTS  " .. tostring(wu.shot)
	elseif wu.phase == "stall" then
		phaseTxt = "STALL CHAIN"
	end
	return string.format("WARMUP %d:%02d  %d/3  %s", left // 60, left % 60, wu.phaseIdx or 1, phaseTxt)
end

-- ======================= main loop =======================


local function step()
	local now = os.clock()
	if state.fps and state.fps > 0 and state.fps < 28 then
		state.lpCount = (state.lpCount or 0) + 1
	else
		state.lpCount = 0
	end
	state.lowPower = (state.lpCount or 0) >= 4
	local stepEvery = state.lowPower and (1 / 20) or state.stepClock.every
	if now - state.stepClock.at < stepEvery then
		return
	end
	state.stepClock.at = now

	warmupTick(now)

	if CONFIG.autoQueue and now - state.lastQueueCheck > 0.75 then
		state.lastQueueCheck = now
		pcall(manageQueue, now)
	elseif not CONFIG.autoQueue then
		-- Auto Queue off: clear the guard flags and party wait state, or the
		-- lobby status stays QUEUE PAUSED after the line has recovered.
		state.partyWait = false
		state.partySize = nil
		state.partyNames = nil
		state.queueBad = false
		state.rankedBad = false
	end

	pcall(function()
		local session = ClientState.session
		local res = ClientState.results
		if session and session.phase == "results" and res then
			local before = Stats.lastResult
			local riNow = rankInfo()
			Stats.matchExtra = { st = (state.match and state.match.stalls) or 0, bc = (state.match and state.match.bestChain) or 0, fr = tonumber(state.match and state.match.flipResets) or 0, ce = tonumber(state.match and state.match.concededEmpty) or 0, gs = (state.match and state.match.topGoalKmh) or 0, tb = math.floor(((state.match and state.match.topBall) or 0) + 0.5), mmr0 = riNow and riNow.mmr or nil }
			Stats.record(res, session)
			if Stats.lastResult ~= before then
				Stats.data.aerial = Stats.aerialTune(Stats.data.aerial)
				local win = res.winner ~= nil and res.winner ~= 0 and res.winner == res.myTeam
				local lose = res.winner ~= nil and res.winner ~= 0 and res.winner ~= res.myTeam
				local draw = res.winner == 0
				pcall(Stats.agentCredit, win and 1 or (draw and 0.5 or 0))
				local myRes = type(res.players) == "table" and res.mySlot and res.players[res.mySlot] or nil
				local asNow = myRes and tonumber(myRes.assists) or 0
				if asNow > 0 then
					local ssAs = state.session
					if ssAs then
						ssAs.assists = (ssAs.assists or 0) + asNow
					end
					if state.match then
						state.match.assists = (state.match.assists or 0) + asNow
					end
				end
				local sc = ""
				if type(res.score) == "table" then
					sc = tostring(res.score[1] or 0) .. " - " .. tostring(res.score[2] or 0)
				end
				if UI and UI.notify then
					UI.notify((draw and "DRAW " or (win and "WIN " or "LOSS ")) .. sc, win)
				end
				local rkRes = type(res.rank) == "table" and res.rank or nil
				if rkRes then
					for _, rline in ipairs(rankResultLines(rkRes)) do
						if UI and UI.notify then
							UI.notify(rline.text, rline.good)
						end
					end
				end
				if Stats.mvpNow then
					Stats.mvpNow = nil
					local ssMvp = state.session
					if ssMvp then
						ssMvp.mvps = (ssMvp.mvps or 0) + 1
					end
					if UI and UI.notify then
						UI.notify("MVP  top points", true)
					end
				end
				for _, note in ipairs(matchNotes(res)) do
					if UI and UI.notify then
						UI.notify(note.text, note.good)
					end
				end
				local ssWl = state.session
				if ssWl then
					if win then
						ssWl.w = (ssWl.w or 0) + 1
					elseif lose then
						ssWl.l = (ssWl.l or 0) + 1
					end
				end
				local ridNow = state.rivalId
				if ridNow and type(Stats.data.opp) == "table" then
					local recRival = Stats.data.opp[tostring(ridNow)]
					if type(recRival) == "table" then
						if win then
							recRival.w = (recRival.w or 0) + 1
						elseif lose then
							recRival.l = (recRival.l or 0) + 1
						end
						Stats.dirty = true
					end
				end
				state.sessionMatches = (state.sessionMatches or 0) + 1
				local qmax = tonumber(CONFIG.autoQueueMax) or 0
				if qmax > 0 and state.sessionMatches >= qmax and not state.queueLimitHit then
					state.queueLimitHit = true
					if UI and UI.notify then
						UI.notify("AUTO QUEUE DONE  " .. tostring(state.sessionMatches) .. " MATCHES", true)
					end
				end
				if Stats.dailyGoalHit then
					Stats.dailyGoalHit = nil
					local dlNow = type(Stats.data.daily) == "table" and Stats.data.daily or {}
					if UI and UI.notify then
						UI.notify(string.format("DAILY GOAL  %d/%d", tonumber(dlNow.w) or 0, tonumber(CONFIG.dailyGoal) or 0), true)
					end
				end
				if type(Stats.milestoneHits) == "table" then
					local hits = Stats.milestoneHits
					Stats.milestoneHits = nil
					for _, mname in ipairs(hits) do
						if UI and UI.notify then
							UI.notify("MILESTONE  " .. tostring(mname), true)
						end
					end
				end
				if CONFIG.rotateModes and CONFIG.autoQueue and UI and UI.setQueueMode then
					local nm = nextMode(CONFIG.queueMode)
					UI.setQueueMode(nm)
					if UI.notify then
						UI.notify("MODE  " .. string.upper(tostring(nm)), true)
					end
				end
				local rwNow = type(res.reward) == "table" and res.reward or nil
				if rwNow then
					state.sessionXp = (state.sessionXp or 0) + (tonumber(rwNow.xp) or 0)
					state.sessionCoins = (state.sessionCoins or 0) + (tonumber(rwNow.coins) or 0)
					state.sessionPassXp = (state.sessionPassXp or 0) + (tonumber(rwNow.passXp) or 0)
					local ssRw = state.session
					if ssRw then
						ssRw.xp = (ssRw.xp or 0) + (tonumber(rwNow.xp) or 0)
						ssRw.coins = (ssRw.coins or 0) + (tonumber(rwNow.coins) or 0)
						ssRw.passXp = (ssRw.passXp or 0) + (tonumber(rwNow.passXp) or 0)
					end
					local rtxt = rewardText(rwNow, os.time())
					if rtxt ~= "" and UI and UI.notify then
						UI.notify("REWARD  " .. rtxt, true)
					end
					if rwNow.crateWhy == "cap" then
						local capNow = os.time()
						state.dailyResetAt = capNow + (86400 - (capNow % 86400))
					end
					for _, up in ipairs(rewardUps(rwNow)) do
						if UI and UI.notify then
							UI.notify(up, true)
						end
					end
				elseif not res.endedEarly and not res.replaced and UI and UI.notify then
					UI.notify("NO REWARDS  no toolbox this match", false)
				end
				local profNow = ClientState.profile
				local dbtxt = doubleBoltsText(profNow and profNow.stats and profNow.stats.doubleBolts, profNow and profNow.shop and profNow.shop.prices and profNow.shop.prices.double_bolts)
				if dbtxt ~= "" and UI and UI.notify then
					UI.notify(dbtxt, true)
				end
				-- bad run: lower aggression and tell the user
				if lose then
					state.lossRun = (state.lossRun or 0) + 1
				elseif win then
					state.lossRun = 0
					state.badRunWarned = false
					state.tiltOn = false
					state.tiltUntil = 0
				end
				-- coach: match report with detail and a tip
				local m = state.match
				if m and UI and UI.setCoach then
					local resTxt = draw and "D" or (win and "W" or "L")
					local tryRate = (m.aerials or 0) > 0 and ((m.aerialHits or 0) / (m.aerials or 1)) or 1
					local stalls = m.stalls or 0
					local bestChain = m.bestChain or 0
					local kdK = Stats.kickData(Stats.data.kick)
					local tip = Stats.coachTip(m, kdK, state.lossRun)
					local stallTxt = stalls > 0 and string.format("  |  stalls %d (best x%d)", stalls, bestChain) or ""
					local flipTxt = (m.flipResets or 0) > 0 and string.format("  |  flip resets %d", m.flipResets) or ""
					local concTxt = (m.concededEmpty or 0) > 0 and string.format("  |  conceded %d (empty %d)", m.conceded or 0, m.concededEmpty) or ""
					local actsNow = actsFromResult(res)
					local actTxt = ""
					if (actsNow.powershot or 0) + (actsNow.fliphit or 0) > 0 then
						actTxt = string.format("  |  power %d  flip %d", actsNow.powershot or 0, actsNow.fliphit or 0)
					end
					local ptsTxt = (m.points or 0) > 0 and string.format("  |  event pts %d", m.points) or ""
					if (m.dodges or 0) > 0 then
						ptsTxt = ptsTxt .. string.format("  |  dodges %d", m.dodges)
					end
					if (m.bumps or 0) > 0 then
						ptsTxt = ptsTxt .. string.format("  |  bumps %d", m.bumps)
					end
					local kickTxt = (kdK.w + kdK.l) > 0 and string.format("  |  kickoffs %d/%d", kdK.w, kdK.w + kdK.l) or ""
					local asTxt = (m.assists or 0) > 0 and string.format("  assists %d", m.assists) or ""
					local landTxt = (m.land or 0) > 0 and string.format("  |  landings %d/%d down", m.down or 0, m.land or 0) or ""
					local topTxt = Stats.topGoalText(m.topGoalKmh)
					local txt = string.format("COACH %s %s  goals %d  saves %d%s  |  aerials %d/%d%s%s%s  |  shots %d  |  touches %d%s  |  out of pos %.0fs  |  boost %d%s%s%s%s%s\nTIP  %s", resTxt, sc, m.goals or 0, m.saves or 0, asTxt, m.aerialHits or 0, m.aerials or 0, stallTxt, flipTxt, actTxt, m.shots or 0, m.touches or 0, hitText(m.hits, m.topHit) .. Stats.ballTopText(m.hits, m.topBall), m.outOfPos or 0, math.floor(m.boost or 0), ptsTxt, kickTxt, landTxt, concTxt, topTxt, tip)
					UI.setCoach(txt)
					state.lastCoachTxt = txt
					print("[sidestrike-wraith] " .. txt)
				end
				-- tilt guard: pause Auto Queue after 3 losses in a row
				if Stats.tiltPause(state.lossRun, CONFIG.tiltGuard) and (not state.tiltOn or now >= (state.tiltUntil or 0)) then
					state.tiltOn = true
					state.tiltUntil = now + 600
					local ssTilt = state.session
					if ssTilt then
						ssTilt.tilts = (ssTilt.tilts or 0) + 1
					end
					local dkT = todayKey()
					local dlTilt = Stats.data.daily
					if type(dlTilt) == "table" and dlTilt.d == dkT then
						dlTilt.t = (dlTilt.t or 0) + 1
					end
					local ddTilt = type(Stats.data.days) == "table" and Stats.data.days[dkT] or nil
					if type(ddTilt) == "table" then
						ddTilt.t = (ddTilt.t or 0) + 1
					end
					Stats.data.tilts = (tonumber(Stats.data.tilts) or 0) + 1
					if UI and UI.notify then
						UI.notify(Stats.tiltText(600), false)
					end
				end
				if (state.lossRun or 0) >= 4 and not state.badRunWarned then
					state.badRunWarned = true
					CONFIG.aggro = math.max(0.3, (CONFIG.aggro or 0.5) - 0.15)
					Stats.dirty = true
					if UI and UI.notify then
						UI.notify("BAD RUN  aggro down", false)
					end
				end
			end
		end
	end)

	if now - (state.lastProgressAt or 0) > 2 then
		state.lastProgressAt = now
		pcall(function()
			local afkNow = ClientState.afk and true or false
			if afkNow ~= state.afkSeen then
				state.afkSeen = afkNow
				if afkNow and UI and UI.notify then
					UI.notify("AFK  move or you get kicked", false)
				end
			end
			local rejoinNow = ClientState.rejoin and true or false
			if rejoinNow ~= state.rejoinSeen then
				state.rejoinSeen = rejoinNow
				if rejoinNow and UI and UI.notify then
					UI.notify("REJOIN  match in progress", true)
				end
			end
		end)

		pcall(function()
			local prof = ClientState.profile
			if type(prof) == "table" then
				local pr = progressFromProfile(prof)
				local prev = type(Stats.data.progress) == "table" and Stats.data.progress or nil
				Stats.data.progress = pr
				local rolled = Stats.seasonRoll(pr)
				if rolled and UI and UI.notify then
					UI.notify("SEASON RECAP  " .. Stats.seasonRecapLine(rolled), true)
				end
				state.progress = pr
				state.challenges = prof.challenges
				if prev then
					for _, pname in ipairs(progressMilestoneReached(prev, pr)) do
						if UI and UI.notify then
							UI.notify("MILESTONE  " .. tostring(pname), true)
						end
					end
				end
				local gift = prof.joinGift
				if type(gift) == "string" and gift ~= "" and gift ~= state.joinGiftSeen then
					state.joinGiftSeen = gift
					local giftName = ""
					pcall(function()
						local rs = game:GetService("ReplicatedStorage")
						local LocData = rs:WaitForChild("LocData", 0.5)
						if LocData and type(LocData.item) == "function" then
							local got = LocData.item(gift)
							if type(got) == "string" then
								giftName = got
							end
						end
					end)
					local gtxt = joinGiftText(gift, giftName)
					if gtxt ~= "" and UI and UI.notify then
						UI.notify(gtxt, true)
					end
				end
				local lostNow = prof.stats and prof.stats.lostStreak
				if lostNow ~= state.lostStreakSeen then
					state.lostStreakSeen = lostNow
					local priceNow = prof.shop and prof.shop.prices and prof.shop.prices.streak_restore
					local lstxt = lostStreakText(lostNow, priceNow)
					if lstxt ~= "" and UI and UI.notify then
						UI.notify(lstxt, false)
					end
				end
				if not state.starterHintSeen then
					state.starterHintSeen = true
					local shtxt = starterHintText(prof.tutorialDone, prof.openedToolbox, prof.drawTier, prof.crates)
					if shtxt ~= "" and UI and UI.notify then
						UI.notify(shtxt, true)
					end
				end
				if not state.premiumHintSeen then
					state.premiumHintSeen = true
					local ssn = type(prof.season) == "table" and prof.season or nil
					local pPrem = prof.premium
					if pPrem == nil and ssn then
						pPrem = ssn.premium
					end
					local pRun = prof.running
					if pRun == nil and ssn then
						pRun = ssn.running
					end
					local pTier = tonumber(prof.tier) or (ssn and tonumber(ssn.tier)) or 0
					local pptxt = premiumPassText(pPrem, pRun, pTier)
					if pptxt ~= "" and UI and UI.notify then
						UI.notify(pptxt, true)
					end
				end
				local claimTxt = claimReadyText(prof.challenges)
				if claimTxt ~= "" and claimTxt ~= state.claimReadySeen then
					state.claimReadySeen = claimTxt
					if UI and UI.notify then
						UI.notify(claimTxt, true)
					end
				elseif claimTxt == "" then
					state.claimReadySeen = nil
				end
				local rw = type(Stats.data.rewards) == "table" and Stats.data.rewards or {}
				local sig = string.format("%d:%d:%d:%d:%s:%s:%d:%d:%d:%d:%s:%d:%d:%d", pr.level, pr.xp, pr.coins, pr.passTier, tostring(pr.premium == true), challengeText(prof.challenges), tonumber(state.sessionXp) or 0, tonumber(rw.matches) or 0, tonumber(rw.xp) or 0, tonumber(pr.crates) or 0, boostText(pr, os.time()), tonumber(pr.winStreak) or 0, tonumber(pr.lostStreak) or 0, tonumber(pr.matches) or 0)
				if sig ~= state.progressSig then
					state.progressSig = sig
					if UI and UI.updateProgress then
						UI.updateProgress(pr, prof.challenges, Stats.data.rewards, Stats.data.lastReward, state)
					end
				end
			end
		end)
	end

	if now - (state.lastQueueStatusAt or 0) > 0.5 then
		state.lastQueueStatusAt = now
		pcall(function()
			local q = ClientState.queue
			if q ~= state.queueRef then
				state.queueRef = q
				state.queueSeenAt = now
			end
			local elapsed = (type(q) == "table") and (now - (state.queueSeenAt or now)) or 0
			if type(q) == "table" then
				local qm = q.mode or CONFIG.queueMode
				local qs = q.size or CONFIG.queueSize
				local qt = q.ranked and "ranked" or CONFIG.queueType
				state.queueWait = (tonumber(q.waited) or 0) + elapsed
				state.queueWaitKey = queueWaitKey(qm, qs, qt)
				state.queueWaitAt = now
			end
			local qtxt = queueStatusLine(q, elapsed, ClientState.population, CONFIG.queueMode, CONFIG.queueSize, CONFIG.queueType, Stats.data.waits)
			if state.partyWait then
				qtxt = partyWaitLine(true, state.partySize, state.partyNames) .. qtxt
			end
			local qExtra = Stats.autoQueueText(state.sessionMatches, CONFIG.autoQueueMax, CONFIG.autoQueue, state.queueLimitHit == true)
			if qExtra ~= "" then
				qtxt = qtxt .. "  ·  " .. qExtra
			end
			qtxt = Stats.queueTilt(qtxt, (CONFIG.tiltGuard and (state.tiltUntil or 0) > now) and ((state.tiltUntil or 0) - now) or 0)
			qtxt = Stats.queueAgent(qtxt, (state.agentHoldUntil or 0) > now and ((state.agentHoldUntil or 0) - now) or 0)
			if qtxt ~= state.queueStatusSig then
				state.queueStatusSig = qtxt
				if UI and UI.setQueueStatus then
					UI.setQueueStatus(qtxt)
				end
			end
		end)
		pcall(function()
			local gsTxt = gameSettingsText(ClientState.settings)
			if gsTxt ~= state.settingsTxt then
				state.settingsTxt = gsTxt
				if UI and UI.setGameSettings then
					UI.setGameSettings(gsTxt)
				end
			end
			local fpTxt = freeplayText(ClientState.localSim, ClientState.localUnlimited, ClientState.freeplayGoals)
			if fpTxt ~= state.freeplayTxt then
				state.freeplayTxt = fpTxt
				if UI and UI.setFreeplay then
					UI.setFreeplay(fpTxt)
				end
			end
		end)
	end

	if now - (state.lastHookAt or 0) > 2.0 then
		state.lastHookAt = now
		if Controls.sample ~= state.hook then
			local okH = pcall(function()
				Controls.sample = state.hook
			end)
			if okH then
				state.hookFixes = (state.hookFixes or 0) + 1
				if state.hookFixes == 1 then
					warn("[sidestrike-wraith] Controls.sample was replaced, re-hooked")
				end
			end
		end
	end

	if now - (state.lastGameAt or 0) > 1.0 then
		state.lastGameAt = now
		local gtxt = "session none  ·  state none  ·  world none  ·  car none"
		local gtitle = "Game state  ·  WAIT"
		pcall(function()
			local sess = ClientState.session
			local stn = ClientState.state
			local c = NetBridge.client
			local slot = c and (c.slot or ClientState.mySlot) or ClientState.mySlot
			local car = c and c.world and slot and c.world.cars[slot] or nil
			local ball = c and c.world and c.world.ball or nil
			local parts = {}
			parts[#parts + 1] = "session " .. (sess and tostring(sess.phase) or "none")
			parts[#parts + 1] = "state " .. (stn and tostring(stn.phase) or "none")
			parts[#parts + 1] = "world " .. ((c and c.world) and "ok" or "none")
			parts[#parts + 1] = "car " .. (car and "ok" or "none")
			if ball then
				parts[#parts + 1] = string.format("ball %.1f %.1f", tonumber(ball.x) or 0, tonumber(ball.y) or 0)
			end
			if ClientState.queue ~= nil then
				parts[#parts + 1] = "queue"
			end
			if type(ClientState.partySize) == "function" then
				local okP, psz = pcall(ClientState.partySize)
				if okP and (tonumber(psz) or 1) > 1 then
					parts[#parts + 1] = "party " .. tostring(tonumber(psz))
				end
			end
			if ClientState.tourney ~= nil then
				parts[#parts + 1] = "tourney"
			end
			if ClientState.afk then
				parts[#parts + 1] = "afk"
			end
			if ClientState.rejoin then
				parts[#parts + 1] = "rejoin"
			end
			if ClientState.course ~= nil then
				parts[#parts + 1] = "course"
			end
			if ClientState.showcase ~= nil then
				parts[#parts + 1] = "showcase"
			end
			if state.lastError then
				parts[#parts + 1] = "last error " .. tostring(state.lastError)
			end
			if not state.emptyWarned and now - (state.startedAt or now) > 12 and sess == nil and stn == nil and ClientState.profile == nil and ClientState.queue == nil and c == nil then
				state.emptyWarned = true
				warn("[sidestrike-wraith] game modules look empty: ClientState and NetBridge have no data")
			end
			gtxt = table.concat(parts, "  ·  ")
			if state.lastError then
				gtitle = "Game state  ·  ERROR"
			elseif c ~= nil and c.world ~= nil and car ~= nil then
				gtitle = "Game state  ·  OK"
			else
				gtitle = "Game state  ·  WAIT"
			end
		end)
		if gtxt ~= state.gameTxt or gtitle ~= state.gameTitle then
			state.gameTxt = gtxt
			state.gameTitle = gtitle
			if UI and UI.setGameState then
				UI.setGameState(gtxt, gtitle)
			end
		end
	end

	if Stats.dirty and now - (state.lastSaveAt or 0) > 5 then
		state.lastSaveAt = now
		pcall(Stats.save)
	end

	if now - (state.lastStatsAt or 0) > 1.0 then
		state.lastStatsAt = now
		if UI and UI.updateStats then
			pcall(function()
				local info = Stats.summary()
				if info.sig ~= state.statsSig then
					state.statsSig = info.sig
					UI.updateStats(info)
				end
				if UI.setRival then
					local rid = state.rivalId
					local rec = rid and type(Stats.data.opp) == "table" and Stats.data.opp[tostring(rid)] or nil
					if rid then
						UI.setRival(rivalText(state.rivalName, rec, { title = state.rivalTitle, streak = state.rivalStreak }))
					else
						UI.setRival("")
					end
				end
				if UI.setCoach and CONFIG.training then
					local dName = tostring(CONFIG.drill or "free")
					local line = "DRILL " .. string.upper(dName) .. "  score " .. tostring(state.drillScore or 0)
					local mm = state.match or {}
					if dName == "attack" then
						line = line .. "  goals " .. tostring(mm.goals or 0)
					elseif dName == "defense" then
						line = line .. "  saves " .. tostring(mm.saves or 0)
					elseif dName == "stall" and state.stall then
						line = line .. "  best chain x" .. tostring(state.stall.best or 0) .. "  last " .. tostring(state.stall.lastMs or 0) .. " ms"
					end
					UI.setCoach(line)
				end
				if UI.setCoach and CONFIG.shotTrainer and state.shot then
					local sn = tostring(CONFIG.shot or SHOT_NAMES[1])
					if not SHOT_DEF[sn] then
						sn = SHOT_NAMES[1]
					end
					local rec = shotPeek(sn)
					UI.setCoach("SHOT TRAINER  " .. sn .. "  hits " .. tostring(rec.h or 0) .. "/" .. tostring(rec.a or 0) .. "  best x" .. tostring(rec.best or 0) .. "\n" .. tostring(state.shot.feedback or ""))
				end
				if UI.setClip then
					local clip = Stats.clipText()
					UI.setClip(clip and ("LAST  " .. clip) or "")
				end
				if UI.setHeat and state.match then
					UI.setHeat(state.match.heat)
				end
				if UI.setStall and state.stall then
					local sig = tostring(state.stall.chain) .. "|" .. tostring(state.stall.best) .. "|" .. tostring(state.stall.lastMs) .. "|" .. tostring(state.stall.feedback) .. "|" .. tostring(state.stall.total) .. "|" .. tostring(state.stall.perfect) .. "|" .. tostring(state.stall.offCenter)
					if sig ~= state.stallSig then
						state.stallSig = sig
						UI.setStall(state.stall.chain, state.stall.best, state.stall.lastMs, state.stall.feedback, state.stall.total, state.stall.perfect, state.stall.offCenter)
					end
				end
				if UI.setShot and state.shot then
					local sn = tostring(CONFIG.shot or SHOT_NAMES[1])
					if not SHOT_DEF[sn] then
						sn = SHOT_NAMES[1]
					end
					local def = SHOT_DEF[sn] or SHOTS[1]
					local rec = shotPeek(sn)
					local sig = sn .. "|" .. tostring(state.shot.feedback) .. "|" .. tostring(rec.a) .. "|" .. tostring(rec.h) .. "|" .. tostring(rec.best) .. "|" .. tostring(state.shot.streak) .. "|" .. tostring(CONFIG.shotTrainer)
					if sig ~= state.shotSig then
						state.shotSig = sig
						UI.setShot(sn, def.timing, def.keys, def.hint, state.shot.feedback, rec.h or 0, rec.a or 0, rec.best or 0, state.shot.streak or 0, CONFIG.shotTrainer and true or false)
						local list = {}
						for i = 1, #SHOTS do
							local s = SHOTS[i]
							local r = shotPeek(s.name)
							list[i] = { name = s.name, a = r.a or 0, h = r.h or 0, b = r.best or 0 }
						end
						UI.setShotList(list)
					end
				end
				if UI.setWarmup then
					local wl = warmupLabel(now)
					local wsum = (state.warmup and state.warmup.summary) or ""
					if wsum == "" then
						wsum = Stats.warmupLastText(Stats.data.lastWarmup)
					end
					local wsig = tostring(wl or "") .. "|" .. tostring(wsum)
					if wsig ~= state.warmupSig then
						state.warmupSig = wsig
						UI.setWarmup(wl, wsum)
					end
				end
				if UI.setRankGoal then
					local goal = tostring(CONFIG.rankGoal or "None")
					local ri = rankInfo()
					local rg = type(Stats.data.rankGoal) == "table" and Stats.data.rankGoal or {}
					if rg.rank ~= goal then
						rg.rank = goal
						rg.startRank = ri.label
						rg.startMmr = ri.mmr
						rg.games0 = (Stats.data.total and Stats.data.total.m) or 0
						rg.reached = false
						rg.setAt = os.time()
						Stats.data.rankGoal = rg
						Stats.dirty = true
					end
					local goalMmr = nil
					if type(Stats.data.ranks) == "table" then
						for i = #Stats.data.ranks, 1, -1 do
							local r = Stats.data.ranks[i]
							if r and tostring(r.r or "") == goal and tonumber(r.mmr) then
								goalMmr = tonumber(r.mmr)
								break
							end
						end
					end
					local pct, txt = 0, "SET A GOAL IN QUEUE"
					if goal ~= "None" then
						pct, txt = rankGoalProgress(goal, ri.label, ri.mmr, rg.startRank, goalMmr, rg.startMmr)
						local nowTxt = string.upper(tostring(ri.label or "-"))
						if ri.mmr then
							nowTxt = nowTxt .. " " .. tostring(math.floor(ri.mmr + 0.5))
						end
						local games = math.max(0, ((Stats.data.total and Stats.data.total.m) or 0) - (tonumber(rg.games0) or 0))
						txt = "NOW " .. nowTxt .. "  |  " .. txt .. "  |  " .. tostring(games) .. "g"
						if pct >= 1 and not rg.reached then
							rg.reached = true
							Stats.data.rankGoal = rg
							Stats.dirty = true
							if UI and UI.notify then
								UI.notify("RANK GOAL REACHED  " .. string.upper(goal), true)
							end
						elseif pct < 1 and rg.reached then
							rg.reached = false
							Stats.data.rankGoal = rg
							Stats.dirty = true
						end
					end
					local rsig = goal .. "|" .. tostring(ri.label) .. "|" .. tostring(ri.mmr) .. "|" .. tostring(pct) .. "|" .. txt
					if rsig ~= state.rankGoalSig then
						state.rankGoalSig = rsig
						UI.setRankGoal(goal, ri.label, ri.mmr, pct, txt)
					end
				end
				pcall(function()
					local ms = Stats.data.matches
					if type(ms) == "table" and #ms > 0 then
						local last = ms[#ms]
						if type(last) == "table" and last.mmr1 == nil then
							local ri2 = rankInfo()
							if ri2 and ri2.mmr then
								if last.mmr0 == nil then
									last.mmr0 = ri2.mmr
								elseif math.abs(ri2.mmr - last.mmr0) >= 1 then
									last.mmr1 = ri2.mmr
									Stats.dirty = true
								end
							end
						end
					end
				end)
				if UI.setClock then
					pcall(function()
						local st = ClientState.state
						local txt = ""
						if st and st.phase ~= "End" then
							local rem = (type(st.clockEnd) == "number" and st.clockEnd > 0) and (st.clockEnd - workspace:GetServerTimeNow()) or (tonumber(st.clock) or 0)
							local secs = math.max(0, math.floor(rem))
							txt = string.format("%d:%02d", secs // 60, secs % 60)
						end
						UI.setClock(txt)
					end)
				end
				if UI.setBoost then
					pcall(function()
						local c = NetBridge.client
						local slot = c and (c.slot or ClientState.mySlot)
						local car = c and c.world and slot and c.world.cars[slot]
						UI.setBoost(state.boostSpent or 0, car and car.boost)
					end)
				end
				if UI.setPing then
					local ms = readPing()
					if ms then
						state.lastPing = ms
					end
					local jit = nil
					pcall(function()
						jit = pingJitter(ClientState.jitterWindow)
					end)
					if jit then
						state.lastJitter = jit
					end
					UI.setPing(state.lastPing, state.fps, state.fpsMin, state.lastJitter)
				end
				if info.rank and info.rank ~= "-" then
					if state.prevRank and info.rank ~= state.prevRank then
						if type(Stats.data.ranks) ~= "table" then
							Stats.data.ranks = {}
						end
						local ri = rankInfo()
						table.insert(Stats.data.ranks, { r = tostring(info.rank), mmr = ri.mmr, t = os.time() })
						while #Stats.data.ranks > 12 do
							table.remove(Stats.data.ranks, 1)
						end
						Stats.dirty = true
						if UI.notify then
							UI.notify("RANK " .. tostring(info.rank), true)
						end
					end
					state.prevRank = info.rank
				end
				do
					local rbNow = Stats.rankBadgeLevel(ClientState.profile and ClientState.profile.ranked, Stats.data.ranks)
					local rbOld = tonumber(Stats.data.rankBadge) or 0
					if rbNow > rbOld then
						Stats.data.rankBadge = rbNow
						Stats.dirty = true
						state.statsSig = nil
						for _, rbName in ipairs(Stats.newRankBadges(rbOld, rbNow)) do
							if UI.notify then
								UI.notify("MILESTONE  " .. tostring(rbName), true)
							end
						end
					end
				end
				local streak = tonumber(info.vals[4]) or 0
				if streak >= 3 and state.lastStreakAlert ~= streak and UI.notify then
					state.lastStreakAlert = streak
					UI.notify("STREAK x" .. tostring(streak), true)
				elseif streak == 0 then
					state.lastStreakAlert = 0
				end
			end)
		end
	end

	local sx, sy, jp, jh, boost, roll, rroll, action, sflip = decide(now)
	if CONFIG.groundOnly then
		jp = false
		jh = false
		boost = false
		roll = false
		rroll = false
		sflip = false
	end
	state.action = action
	if state.stall and (state.stall.chain or 0) > 0 and now - (bot.lastResetAt or 0) > 1.5 then
		local n = state.stall.chain
		state.stall.chain = 0
		bot.stalls = 0
		if n >= 2 then
			state.stall.feedback = "CHAIN x" .. tostring(n) .. "  BEST x" .. tostring(state.stall.best or n)
		else
			state.stall.feedback = "CHAIN END x1  TRY AGAIN"
		end
	end

	-- shot trainer: one shot at a time, live feedback, saved progress
	local warmPhase = (state.warmup and state.warmup.active) and state.warmup.phase or nil
	local shotOn = false
	if warmPhase then
		shotOn = (warmPhase == "shots")
	else
		shotOn = CONFIG.shotTrainer and true or false
	end
	local shotNow = tostring((warmPhase == "shots" and state.warmup.shot) or CONFIG.shot or SHOT_NAMES[1])
	if not SHOT_DEF[shotNow] then
		shotNow = SHOT_NAMES[1]
	end
	if state.shot.name ~= shotNow or state.shot.on ~= shotOn then
		state.shot.name = shotNow
		state.shot.on = shotOn
		state.shot.active = false
		state.shot.hit = false
		state.shot.streak = 0
		state.shot.feedback = shotOn and ("READY  " .. tostring((SHOT_DEF[shotNow] or SHOTS[1]).hint or "")) or "PICK A SHOT AND PRESS PLAY"
	end
	if shotOn and ((not CONFIG.training) or warmPhase == "shots") then
		local rec = shotRec(shotNow)
		local isStall = (shotNow == "STALL CHAIN")
		if state.shot.active then
			local dt = now - (state.shot.startedAt or now)
			local hitNow = false
			local goalNow = state.match and ((state.match.goals or 0) > (state.shot.goalsAt or 0))
			if isStall then
				hitNow = (state.shotResetAt or 0) >= (state.shot.startedAt or 0)
			else
				local touched = false
				pcall(function()
					local c = NetBridge.client
					local slot = c and (c.slot or ClientState.mySlot)
					local w = c and c.world
					if w and slot and w.cars[slot] then
						local meB = w.cars[slot].body
						local bb = w.ball
						if meB and bb then
							touched = len(meB.x - bb.x, meB.y - bb.y) < 3.2
						end
					end
				end)
				hitNow = touched or goalNow == true or fxActHit(state.fxLog, shotNow, state.shot.startedAt or 0) or (state.fxHit ~= nil and (state.fxHit.t or 0) >= (state.shot.startedAt or 0))
			end
			if hitNow then
				state.shot.active = false
				state.shot.hit = true
				state.shot.streak = (state.shot.streak or 0) + 1
				rec.h = (rec.h or 0) + 1
				if state.shot.streak > (rec.best or 0) then
					rec.best = state.shot.streak
				end
				state.shot.feedback = (goalNow and "GOAL!  " or "HIT!  ") .. shotNow .. "  STREAK x" .. tostring(state.shot.streak)
				Stats.dirty = true
				if warmPhase == "shots" then
					state.warmup.hits = (state.warmup.hits or 0) + 1
					if goalNow then
						state.warmup.goals = (state.warmup.goals or 0) + 1
					end
				end
				if UI and UI.notify then
					UI.notify((goalNow and "GOAL! " or "HIT! ") .. shotNow, true, true)
				end
				if UI and UI.playShot then
					UI.playShot(goalNow and "goal" or "hit")
				end
				if CONFIG.shotAutoNext and (not warmPhase) and (state.shot.streak or 0) >= 3 then
					local nn = nextShotName(shotNow)
					CONFIG.shot = nn
					state.shot.streak = 0
					state.shot.name = ""
					if UI and UI.notify then
						UI.notify("NEXT  " .. nn, true, true)
					end
					if UI and UI.syncShot then
						UI.syncShot()
					end
					pcall(Stats.save)
				end
			elseif dt > 1.5 then
				state.shot.active = false
				state.shot.streak = 0
				state.shot.feedback = "MISS  " .. shotNow .. "  TRY AGAIN"
				if UI and UI.playShot then
					UI.playShot("miss")
				end
			end
		elseif shotIs(shotNow, action) then
			state.shot.active = true
			state.shot.startedAt = now
			state.shot.hit = false
			state.shot.goalsAt = (state.match and state.match.goals) or 0
			rec.a = (rec.a or 0) + 1
			state.shot.feedback = "GO!  " .. tostring(action)
			Stats.dirty = true
			if warmPhase == "shots" then
				state.warmup.attempts = (state.warmup.attempts or 0) + 1
			end
			if shotNow == "FAKE KICKOFF" then
				-- the fake kickoff is a movement play: the action itself is the hit
				state.shot.active = false
				state.shot.hit = true
				state.shot.streak = (state.shot.streak or 0) + 1
				rec.h = (rec.h or 0) + 1
				if state.shot.streak > (rec.best or 0) then
					rec.best = state.shot.streak
				end
				state.shot.feedback = "HIT!  " .. shotNow .. "  STREAK x" .. tostring(state.shot.streak)
				if warmPhase == "shots" then
					state.warmup.hits = (state.warmup.hits or 0) + 1
				end
				if UI and UI.notify then
					UI.notify("HIT! " .. shotNow, true, true)
				end
				if UI and UI.playShot then
					UI.playShot("hit")
				end
				if CONFIG.shotAutoNext and (not warmPhase) and (state.shot.streak or 0) >= 3 then
					local nn = nextShotName(shotNow)
					CONFIG.shot = nn
					state.shot.streak = 0
					state.shot.name = ""
					if UI and UI.notify then
						UI.notify("NEXT  " .. nn, true, true)
					end
					if UI and UI.syncShot then
						UI.syncShot()
					end
					pcall(Stats.save)
				end
			end
		end
	end
	-- session summary: count the shots used in real matches
	if (not CONFIG.training) and (not shotOn) and action ~= state.lastShotAction and now - (state.lastShotAt or -9) > 0.6 then
		local shotKey = SHOT_BY_ACTION[action]
		if shotKey then
			state.lastShotAt = now
			local ss = state.session
			if ss then
				ss.shots = ss.shots or {}
				ss.shots[shotKey] = (ss.shots[shotKey] or 0) + 1
			end
			if state.match then
				state.match.shots = (state.match.shots or 0) + 1
			end
		end
	end
	state.lastShotAction = action

	-- ===== state machine: GROUND / AERIAL / KEEPER / ROTATE =====
	local brainState = "GROUND"
	local a = tostring(action)
	if a == "KEEPER" then
		brainState = "KEEPER"
	elseif a == "SUPPORT" or a == "SHADOW" or a == "ROTATE" or a == "SETUP" or a == "DEFEND" then
		brainState = "ROTATE"
	elseif a == "AERIAL" or a == "FLY" or a == "STALL" or a == "RESET" or a == "LADDER STALL" or a == "360 STALL" or a == "GOLD SHOT" or a == "WHITE SHOT" or a == "PURPLE SHOT" or a == "PURPLE CATCH" or a == "GOLD KICKOFF" or a == "CEILING SHOT" or a == "CEILING PINCH" or a == "GROUND PINCH" or a == "BOUNCE SHOT" or a == "BACKBOARD" or a == "PANCAKE KICKOFF" or a == "DASH" or a == "NET POP" or a == "SPIKE" then
		brainState = "AERIAL"
	end
	state.brainState = brainState

	-- coach: per match counters (reset when a new match starts)
	local sessionNow = ClientState.session
	if sessionNow and sessionNow.sid ~= state.matchSid then
		state.matchSid = sessionNow.sid
		if state.queueWait and state.queueWaitKey and state.queueWait > 0 and (now - (state.queueWaitAt or -99)) < 30 then
			Stats.data.waits = queueWaitAdd(Stats.data.waits, state.queueWaitKey, state.queueWait)
			Stats.dirty = true
		end
		state.queueWait = nil
		state.queueWaitKey = nil
		state.match = { boost = 0, aerials = 0, aerialHits = 0, bumps = 0, touches = 0, goals = 0, saves = 0, assists = 0, outOfPos = 0, stalls = 0, bestChain = 0, offCenter = 0, shots = 0, flipResets = 0, conceded = 0, concededEmpty = 0, heat = { 0, 0, 0, 0, 0, 0 }, at = now }
		state.lastMyScore = nil
		state.lastMySaves = nil
		state.wasNearBall = false
		state.otSeen = nil
		state.thirtySeen = nil
		state.tenSeen = nil
		state.forfeit = nil
		state.forfeitSeen = nil
		state.goalFx = nil
		state.goalFxSeen = nil
		state.saveFx = nil
		state.saveFxSeen = nil
		state.noticeFx = nil
		state.noticeFxSeen = nil
		state.announceFx = nil
		state.announceFxSeen = nil
		state.crateFx = nil
		state.crateFxSeen = nil
		state.partyInviteFx = nil
		state.partyInviteFxSeen = nil
		state.aerialTry = nil
		state.courseSeen = nil
		state.showcaseSeen = nil
		state.lostStreakSeen = nil
		state.starterHintSeen = nil
		state.phaseSeen = nil
		state.premiumHintSeen = nil
		state.pausedSeen = nil
		state.spectateSeen = nil
		state.freeplaySeen = nil
		state.drillSeen = nil
	end
	pcall(function()
		local st = ClientState.state
		local otNow = (st and st.ot and sessionNow and sessionNow.phase == "match") and true or false
		if otNow ~= state.otSeen then
			state.otSeen = otNow
			if otNow and UI and UI.notify then
				UI.notify("OVERTIME  next goal wins", true)
			end
		end
		if sessionNow and sessionNow.phase == "match" and st and st.phase == "Play" and not st.ot and type(st.clockEnd) == "number" and st.clockEnd > 0 then
			local left = st.clockEnd - workspace:GetServerTimeNow()
			if left <= 30 and left > 0 and not state.thirtySeen then
				state.thirtySeen = true
				if UI and UI.notify then
					UI.notify("30 SECONDS  push for the goal", true)
				end
			end
			if left <= 10 and left > 0 and not state.tenSeen then
				state.tenSeen = true
				if UI and UI.notify then
					UI.notify("10 SECONDS  last push", true)
				end
			end
		end
		if state.forfeit ~= state.forfeitSeen then
			state.forfeitSeen = state.forfeit
			local ftxt = forfeitText(state.forfeit)
			if ftxt ~= "" and UI and UI.notify then
				UI.notify(ftxt, false)
			end
		end
		if state.dailyResetAt and os.time() >= state.dailyResetAt then
			state.dailyResetAt = nil
			if UI and UI.notify then
				UI.notify("DAILY LIMIT  toolbox reset ready", true)
			end
		end
		local pausedNow = ClientState.paused == true and sessionNow ~= nil and sessionNow.phase == "match"
		if pausedNow ~= state.pausedSeen then
			state.pausedSeen = pausedNow
			if pausedNow and UI and UI.notify then
				UI.notify("PAUSED  the match keeps running for everyone else", false)
			end
		end
		local specNow = sessionNow ~= nil and sessionNow.spectating == true
		if specNow ~= state.spectateSeen then
			state.spectateSeen = specNow
			if specNow and UI and UI.notify then
				UI.notify("WATCHING  you are watching this match", false)
			end
		end
		local fpNow = sessionNow ~= nil and sessionNow.kind == "freeplay" and ClientState.drill == nil
		if fpNow ~= state.freeplaySeen then
			state.freeplaySeen = fpNow
			if fpNow and UI and UI.notify then
				UI.notify("FREEPLAY  practice is waiting for you  ·  reset car and ball in the game menu", false)
			end
		end
		local drillNow = ClientState.drill ~= nil
		if drillNow ~= state.drillSeen then
			state.drillSeen = drillNow
			if drillNow and UI and UI.notify then
				UI.notify("DRILL  retry shot is in the game menu", false)
			end
		end
		local courseNow = ClientState.course ~= nil
		if courseNow ~= state.courseSeen then
			state.courseSeen = courseNow
			if courseNow and UI and UI.notify then
				UI.notify("COURSE  map test run, the bot waits", false)
			end
		end
		local showNow = ClientState.showcase ~= nil
		if showNow ~= state.showcaseSeen then
			state.showcaseSeen = showNow
			if showNow and UI and UI.notify then
				UI.notify("SHOWCASE  the bot waits", false)
			end
		end
		if state.goalFx ~= state.goalFxSeen then
			state.goalFxSeen = state.goalFx
			local slotNow = ClientState.mySlot
			local infoNow = slotNow and ClientState.roster and ClientState.roster[slotNow]
			local myTeamNow = (infoNow and infoNow.team) or 1
			local modeNow = tostring((sessionNow and sessionNow.mode) or (st and st.mode) or CONFIG.queueMode or "soccar")
			local gslot = state.goalFx and state.goalFx.slot
			local ginfo = gslot and ClientState.roster and ClientState.roster[gslot]
			local ownNow = (gslot == nil or gslot == 0 or ginfo == nil)
			local gtitle = ""
			if ginfo then
				local gttl = ginfo.title
				local gttxt = type(gttl) == "table" and gttl.text or gttl
				gtitle = type(gttxt) == "string" and titleCase(gttxt) or ""
			end
			local ginfoNow = ginfo and { title = gtitle, streak = ginfo.streak } or nil
			local gtxt = goalSpeedText(state.goalFx, myTeamNow, modeNow, slotNow, ownNow, ginfo and ginfo.name, ginfoNow)
			if gtxt ~= "" and UI and UI.notify then
				UI.notify(gtxt, true)
			end
			local gfx = state.goalFx
			if type(gfx) == "table" and not ownNow and gfx.team == myTeamNow then
				local spNext = Stats.goalSpeed(Stats.data.speed, gfx.speed, gfx.team, myTeamNow, modeNow, false)
				if spNext ~= Stats.data.speed then
					Stats.data.speed = spNext
					local kmh = Stats.speedKmh(gfx.speed)
					if state.match then
						state.match.topGoalKmh = math.max(tonumber(state.match.topGoalKmh) or 0, kmh)
					end
					Stats.dirty = true
				end
			end
		end
		if state.saveFx ~= state.saveFxSeen then
			state.saveFxSeen = state.saveFx
			local sfx = state.saveFx
			local sslot = sfx and sfx.slot
			local mySlotNow = ClientState.mySlot
			local meInfo = mySlotNow and ClientState.roster and ClientState.roster[mySlotNow]
			local myTeamNow = (meInfo and meInfo.team) or 1
			local sInfo = sslot and ClientState.roster and ClientState.roster[sslot]
			local stxt = saveText(sslot ~= nil and sslot == mySlotNow, sInfo ~= nil and sInfo.team == myTeamNow)
			if stxt ~= "" and UI and UI.notify then
				UI.notify(stxt, true)
			end
		end
		if state.noticeFx ~= state.noticeFxSeen then
			state.noticeFxSeen = state.noticeFx
			local nfx = state.noticeFx
			local ntxt = noticeText(nfx and nfx.text, nfx and nfx.kind)
			if ntxt ~= "" and UI and UI.notify then
				UI.notify(ntxt, nfx and nfx.kind == "badge")
			end
		end
		if state.announceFx ~= state.announceFxSeen then
			state.announceFxSeen = state.announceFx
			local afx = state.announceFx
			local atxt = announceText(afx and afx.p)
			if atxt ~= "" and UI and UI.notify then
				UI.notify(atxt, true)
			end
		end
		if state.crateFx ~= state.crateFxSeen then
			state.crateFxSeen = state.crateFx
			local cfx = state.crateFx
			local ctxt = cratePickText(cfx and cfx.p)
			if ctxt ~= "" and UI and UI.notify then
				UI.notify(ctxt, true)
			end
		end
		if state.partyInviteFx ~= state.partyInviteFxSeen then
			state.partyInviteFxSeen = state.partyInviteFx
			local pifx = state.partyInviteFx
			local pip = pifx and pifx.p
			local piwho = ""
			if type(pip) == "table" then
				piwho = tostring(pip.name or pip.from or pip.sender or pip.host or "")
			elseif type(pip) == "string" then
				piwho = pip
			end
			local pitxt = piwho ~= "" and ("PARTY INVITE  " .. piwho) or "PARTY INVITE  someone invited you"
			if UI and UI.notify then
				UI.notify(pitxt, true)
			end
		end
	end)
	if state.partyWait and not state.partyToast then
		state.partyToast = true
		if UI and UI.notify then
			UI.notify("PARTY  waiting for leader", true)
		end
	elseif not state.partyWait then
		state.partyToast = false
	end
	if not state.match then
		state.match = { boost = 0, aerials = 0, aerialHits = 0, bumps = 0, touches = 0, goals = 0, saves = 0, assists = 0, outOfPos = 0, stalls = 0, bestChain = 0, offCenter = 0, shots = 0, flipResets = 0, conceded = 0, concededEmpty = 0, at = now }
	end
	if jp and action == "AERIAL" and state.brainState ~= "AERIAL" then
		state.match.aerials = (state.match.aerials or 0) + 1
	end
	if state.aerialTry and not state.aerialTry.done and now - state.aerialTry.at > 1.5 then
		state.aerialTry.done = true
		Stats.data.aerial = Stats.aerialRecord(Stats.data.aerial, state.aerialTry.band, state.aerialTry.cand, false)
		Stats.dirty = true
	end

	-- opponent model: remember the last ball height and rival near ball
	pcall(function()
		local c = NetBridge.client
		local w = c and c.world
		if w then
			local mtxt = mutatorsText(w.mut)
			if mtxt ~= state.mutTxt then
				state.mutTxt = mtxt
				if UI and UI.setMutators then
					UI.setMutators(mtxt)
				end
			end
			local bb = w.ball
			if bb then
				state.lastBallHigh = bb.y > 5.0
			end
			local roster = ClientState.roster or {}
			local teamNow = 1
			local info = roster[ClientState.mySlot or 0]
			teamNow = (info and info.team) or 1
			local bestD, bestId, bestName, bestTitle, bestStreak = 1e9, nil, nil, "", 0
			for i, car in ipairs(w.cars or {}) do
				local inf = roster[i]
				if bb and car.body and car.body.active and inf and inf.team ~= teamNow then
					local d = len(car.body.x - bb.x, car.body.y - bb.y)
					if d < bestD then
						bestD = d
						bestId = inf.userId or i
						bestName = inf.name or inf.displayName or inf.username
						local ttl = inf.title
						local ttxt = type(ttl) == "table" and ttl.text or ttl
						bestTitle = type(ttxt) == "string" and titleCase(ttxt) or ""
						bestStreak = tonumber(inf.streak) or 0
						if not bestName and inf.userId then
							local pl = Players:GetPlayerByUserId(inf.userId)
							if pl then
								bestName = pl.DisplayName
							end
						end
					end
				end
			end
			state.rivalId = bestId
			state.rivalName = bestName
			state.rivalTitle = bestTitle
			state.rivalStreak = bestStreak
			local stn = ClientState.state
			local op = stn and ((teamNow == 1 and stn.s2 or stn.s1) or 0) or 0
			if state.lastOpScore and op > state.lastOpScore then
				state.match.conceded = (state.match.conceded or 0) + 1
				local conSlot = c.slot or ClientState.mySlot
				local conCar = conSlot and w.cars and w.cars[conSlot]
				local conBoost = conCar and tonumber(conCar.boost) or nil
				if conBoost and conBoost <= 10 then
					state.match.concededEmpty = (state.match.concededEmpty or 0) + 1
				end
				local lp = state.lastPlayRec
				if lp and now - lp.at < 2.5 then
					Learn.record(lp.key, lp.action, -0.5)
					state.lastPlayRec = nil
				end
				if state.kick and not state.kick.done then
					state.kick.done = true
					Stats.data.kick = Stats.kickRecord(Stats.data.kick, state.kick.strat, false)
					Stats.dirty = true
					if state.session then
						state.session.kickL = (state.session.kickL or 0) + 1
					end
				end
			end
			if state.lastOpScore and op > state.lastOpScore and bestId then
				local d2 = Stats.data
				if type(d2.opp) ~= "table" then d2.opp = {} end
				local rec = d2.opp[tostring(bestId)]
				if type(rec) ~= "table" then rec = { g = 0, high = 0 }; d2.opp[tostring(bestId)] = rec end
				rec.g = (rec.g or 0) + 1
				if state.lastBallHigh then rec.high = (rec.high or 0) + 1 end
				Stats.dirty = true
			end
			state.lastOpScore = op
			-- highlights: our goals and saves
			local slotNow = c.slot or ClientState.mySlot
			local meInfo = roster[slotNow or 0]
			local myNow = (stn and ((teamNow == 1 and stn.s1 or stn.s2) or 0)) or 0
			local opNow = (stn and ((teamNow == 1 and stn.s2 or stn.s1)) or 0) or 0
			local modeNow = tostring((sessionNow and sessionNow.mode) or CONFIG.queueMode or "soccar")
			if state.lastMyScore and myNow > state.lastMyScore then
				if state.kick and not state.kick.done then
					state.kick.done = true
					Stats.data.kick = Stats.kickRecord(Stats.data.kick, state.kick.strat, true)
					Stats.dirty = true
					if state.session then
						state.session.kickW = (state.session.kickW or 0) + 1
					end
				end
				Stats.addHighlight("GOAL", tostring(myNow) .. "-" .. tostring(opNow), modeNow, "")
				state.match.goals = (state.match.goals or 0) + 1
				if state.session then
					state.session.goals = (state.session.goals or 0) + 1
				end
				if UI and UI.notify then
					UI.notify("GOAL " .. tostring(myNow) .. "-" .. tostring(opNow), true)
				end
			end
			state.lastMyScore = myNow
			local savesNow = (meInfo and tonumber(meInfo.saves)) or 0
			if state.lastMySaves and savesNow > state.lastMySaves then
				Stats.addHighlight("SAVE", tostring(myNow) .. "-" .. tostring(opNow), modeNow, "")
				state.match.saves = (state.match.saves or 0) + 1
				if state.session then
					state.session.saves = (state.session.saves or 0) + 1
				end
			end
			state.lastMySaves = savesNow
			-- coach: touches and time out of position
			local slotC = c.slot or ClientState.mySlot
			local carC = slotC and w.cars and w.cars[slotC]
			if carC and carC.body and bb then
				local near = len(carC.body.x - bb.x, carC.body.y - bb.y) < 3.2
				if near and not state.wasNearBall then
					state.match.touches = (state.match.touches or 0) + 1
					local bAt = tonumber(carC.boost)
					if bAt then
						Stats.data.boostLab = Stats.boostRecord(Stats.data.boostLab, bAt)
						Stats.dirty = true
						if bAt <= 10 then
							state.match.empty = (state.match.empty or 0) + 1
						end
					end
					local zone = clamp(math.floor((bb.x + 25.6) / 51.2 * 6) + 1, 1, 6)
					state.match.heat = state.match.heat or { 0, 0, 0, 0, 0, 0 }
					state.match.heat[zone] = (state.match.heat[zone] or 0) + 1
					if CONFIG.training then
						state.drillScore = (state.drillScore or 0) + 1
					end
				end
				state.wasNearBall = near
				if action == "KEEPER" then
					local ownLine = (teamNow == 1) and -25.6 or 25.6
					if math.abs(carC.body.x - ownLine) > 12 then
						state.match.outOfPos = (state.match.outOfPos or 0) + 1 / 30
					end
				end
			end
			-- kickoff lab: the next goal within 8 s after the kickoff counts
			-- for the kickoff strategy (win for us, loss for the rival)
			if bb then
				local kLive = state.kick
				local phK = stn and tostring(stn.phase or "") or ""
				if kLive and not kLive.done and (now - kLive.at > 8.0 or (phK ~= "" and phK ~= "Play" and phK ~= "Goal")) then
					kLive.done = true
				end
				if (not state.kick or state.kick.done) and (phK == "" or phK == "Play") and math.abs(bb.x) < 0.9 and bb.y < 2.6 and math.abs(bb.vx or 0) < 0.4 and math.abs(bb.vy or 0) < 0.4 then
					state.kick = { strat = bot.kickStrat or "SIMPLE", at = now, done = false }
				end
			end
		elseif state.mutTxt and state.mutTxt ~= "" then
			state.mutTxt = ""
			if UI and UI.setMutators then
				UI.setMutators("")
			end
		end
	end)

	-- learning: record the play (action + outcome) for the bandit
	if jp and CONFIG.aiBrain and CONFIG.learn then
		local teamNow = 1
		pcall(function()
			local roster = ClientState.roster or {}
			local info = roster[ClientState.mySlot or 0]
			teamNow = (info and info.team) or 1
		end)
		local stNow = ClientState.state
		state.play = {
			key = bot.bucket or "000N",
			action = (brainState == "AERIAL") and "aerial" or "ground",
			at = now,
			touched = false,
			goal = false,
			team = teamNow,
			score0 = (stNow and (teamNow == 1 and stNow.s1 or stNow.s2)) or 0,
		}
	end
	if state.play then
		pcall(function()
			local c = NetBridge.client
			local w = c and c.world
			local slot = c and (c.slot or ClientState.mySlot)
			if w and slot and w.cars[slot] then
				local meB = w.cars[slot].body
				local bb = w.ball
				if meB and bb and len(meB.x - bb.x, meB.y - bb.y) < 3.2 then
					state.play.touched = true
				end
				local stn = ClientState.state
				local sc = stn and ((state.play.team == 1 and stn.s1 or stn.s2) or 0) or 0
				if sc > (state.play.score0 or 0) then
					state.play.goal = true
				end
			end
			if now - state.play.at > 1.3 then
				local pl = state.play
				state.play = nil
				Learn.record(pl.key, pl.action, (pl.goal and 1.0 or 0) + (pl.touched and 0.5 or 0))
				state.lastPlayRec = { key = pl.key, action = pl.action, at = now }
				if pl.action == "aerial" and pl.touched then
					state.match.aerialHits = (state.match.aerialHits or 0) + 1
				end
			end
		end)
	end

	-- boost governor: 30 unit tank that refills on the ground (30 per second),
	-- 30% reserve, only in the air (aerial / keeper), never when already
	-- flying fast at the ball and never when the car already moves at
	-- maxBoostSpeed (22 m/s) along the boost direction (Vehicle.lua tickBoost).
	-- Freeplay with infinite boost (ClientState.localUnlimited, NetBridge.lua)
	-- skips the tank and the reserve.
	local carNow, ballNow = nil, nil
	pcall(function()
		local c = NetBridge.client
		local slot = c and (c.slot or ClientState.mySlot)
		carNow = c and c.world and slot and c.world.cars[slot] or nil
		ballNow = c and c.world and c.world.ball or nil
	end)
	local unlimitedBoost = false
	pcall(function()
		unlimitedBoost = ClientState.localUnlimited == true
	end)
	if carNow and (carNow.grounded or carNow.partial) then
		state.boostTokens = math.min(30, (state.boostTokens or 30) + 30 * (1 / 30))
	end
	if boost and not unlimitedBoost then
		local bval = (carNow and carNow.boost) or 0
		local allow = false
		if carNow and ballNow and (brainState == "AERIAL" or brainState == "KEEPER") and bval > 30 and (state.boostTokens or 0) >= 1.3 then
			local body = carNow.body
			local along = boostAlong(body.vx, body.vy, (body.qc or 1) * (carNow.fs or 1), (body.qs or 0) * (carNow.fs or 1), sx, sy)
			if along < 22 then
				if brainState == "KEEPER" then
					allow = true
				else
					local bb = ballNow
					local dx, dy = bb.x - body.x, bb.y - body.y
					local dl = len(dx, dy)
					if dl > 1e-3 then
						local closing = ((body.vx - bb.vx) * dx + (body.vy - bb.vy) * dy) / dl
						allow = closing < 14
					end
				end
			end
		end
		if not allow then
			boost = false
		end
	end
	if boost and not unlimitedBoost then
		local spent = 40 * (1 / 30)
		state.boostTokens = (state.boostTokens or 30) - spent
		state.boostSpent = (state.boostSpent or 0) + spent
		state.match.boost = (state.match.boost or 0) + spent
	end

	-- reaction time log: time from the ball entering 10 m to the first
	-- jump, flip, boost or touch
	if carNow and ballNow and action ~= "IDLE" and action ~= "PAUSE" then
		local bd = len(ballNow.x - carNow.body.x, ballNow.y - carNow.body.y)
		if not state.reactAt then
			if bd < 10 then
				state.reactAt = now
			end
		elseif bd > 14 then
			state.reactAt = nil
		elseif jp or boost or bd < 3.2 or action == "AERIAL" or action == "FLIP SHOT" or action == "DASH" then
			local ms = math.floor((now - state.reactAt) * 1000 + 0.5)
			state.reactAt = nil
			state.reactLast = ms
			if type(state.reactLog) ~= "table" then
				local saved = Stats.data.react
				state.reactLog = (type(saved) == "table" and type(saved.log) == "table") and saved.log or {}
			end
			table.insert(state.reactLog, 1, ms)
			while #state.reactLog > 8 do
				table.remove(state.reactLog)
			end
			local sum = 0
			for i = 1, #state.reactLog do
				sum = sum + state.reactLog[i]
			end
			state.reactAvg = math.floor(sum / #state.reactLog + 0.5)
			Stats.data.react = { last = state.reactLast, avg = state.reactAvg, log = state.reactLog }
			Stats.dirty = true
			if UI and UI.setReact then
				UI.setReact(state.reactAvg, state.reactLast, state.reactLog)
			end
		end
	else
		state.reactAt = nil
	end

	local sm = state.smooth
	if state.hesitateUntil > now then
		sx, sy = 0, 0
	end
	sm.x = sm.x + (sx - sm.x) * CONFIG.stickSpeed
	sm.y = sm.y + (sy - sm.y) * CONFIG.stickSpeed
	local power = CONFIG.stickPower
	local nx = sm.x * power
	local ny = sm.y * power
	if len(nx, ny) > 1 then
		local m = len(nx, ny)
		nx, ny = nx / m, ny / m
	end

	nx, ny, jp, jh, boost, roll, rroll = humanize(now, nx, ny, jp, jh, boost, roll, rroll)

	if now - state.lastHesitateRoll > 0.5 then
		state.lastHesitateRoll = now
		if math.random() < 0.015 then
			state.hesitateUntil = now + rand(0.06, 0.16)
		end
	end

	pushCmd(nx, ny, jp, jh, boost, roll, rroll, sflip)
	pushCmd.mirror()

	if action ~= state.dirtyAction then
		state.dirtyAction = action
		if UI and UI.setAction then
			UI.setAction(action)
		end
		if UI and UI.setPing then
			UI.setPing(state.lastPing, state.fps, state.fpsMin, state.lastJitter)
		end
	end
	pcall(Stats.agentTick, now)
	if now - (state.lastAgentUiAt or 0) > 1 then
		state.lastAgentUiAt = now
		local agentTxt = Stats.agentLine(CONFIG.agent == true, Stats.data.agent)
		if agentTxt ~= state.agentTxt then
			state.agentTxt = agentTxt
			if UI and UI.setAgent then
				UI.setAgent(agentTxt)
			end
		end
	end
	if state.lastStatus ~= state.status then
		state.lastStatus = state.status
		if UI and UI.setStatus then
			UI.setStatus(state.status)
		end
	end
	local tiltLeft = (CONFIG.tiltGuard and (state.tiltUntil or 0) > now) and ((state.tiltUntil or 0) - now) or 0
	local tiltDesc = Stats.tiltDesc(CONFIG.tiltGuard, state.lossRun, tiltLeft, tonumber(Stats.data.tilts) or 0)
	if tiltDesc ~= state.tiltDesc then
		state.tiltDesc = tiltDesc
		if UI and UI.setTilt then
			UI.setTilt(tiltDesc, tiltLeft)
		end
	end
	local sessNow = state.session or {}
	local sessMin = math.max(0, math.floor((now - (tonumber(sessNow.startedAt) or now)) / 60))
	local sessTxt = Stats.sessionLive(sessNow, sessMin)
	if sessTxt ~= state.sessionLiveTxt then
		state.sessionLiveTxt = sessTxt
		if UI and UI.setSession then
			UI.setSession(sessTxt)
		end
	end
end

state.stepClock = { at = 0, every = 1 / 30 }

-- ======================= UI =======================

UI = nil

-- forward declaration: the panel buttons and the End key call stop()
local stop
local toggleWarmup

local function makeUI()
	if not Instance then
		return nil
	end
	local KEYS = { "LeftShift", "RightShift", "T", "F", "G", "H", "M", "K", "F2", "F3" }
	local DRILLS = { "free", "aerial", "keeper", "stall", "attack", "defense" }
	local RANKS = { "Safe", "Unranked", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend" }
	local RANK_GOALS = { "None", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend" }
	local ok, err = pcall(function()
		-- ===== WRAITH UI PANEL =====
		-- The panel is Wraith UI, the hand-made match sheet library in this
		-- repo (wraith-ui.luau): cream paper, ink rules and one accent block.
		-- It is fetched from the release tag, with a jsDelivr mirror. If both
		-- fail, a small notice frame is shown and the bot keeps running
		-- without a panel.
		local LOADER_LINE = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/main/loader.luau"))()'
		local REPO_LINK = "https://github.com/ezurinho/sidestrike-wraith"
		local UI_TAG = "v" .. VERSION
		local WRAITH_UI_URLS = {
			"https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/" .. UI_TAG .. "/wraith-ui.luau",
			"https://cdn.jsdelivr.net/gh/ezurinho/sidestrike-wraith@" .. UI_TAG .. "/wraith-ui.luau",
		}
		local WraithUI = nil
		local windErr = "not loaded"
		for _, url in ipairs(WRAITH_UI_URLS) do
			local okW, lib = pcall(function()
				local src = game:HttpGet(url)
				if type(src) ~= "string" or #src < 10000 then
					error("empty download")
				end
				local fn = loadstring(src, "WraithUI")
				if type(fn) ~= "function" then
					error("compile failed")
				end
				return fn()
			end)
			if okW and type(lib) == "table" and type(lib.CreateWindow) == "function" then
				WraithUI = lib
				break
			end
			windErr = tostring(lib)
		end

		local SoundService = nil
		pcall(function()
			SoundService = game:GetService("SoundService")
		end)
		local function playNotif(good)
			local vol = tonumber(CONFIG.soundVolume) or 0.6
			if not CONFIG.sound or not SoundService or vol <= 0 then
				return
			end
			pcall(function()
				local s = Instance.new("Sound")
				s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
				s.Volume = 0.45 * vol
				s.PlaybackSpeed = good and 1.15 or 0.85
				s.Parent = SoundService
				s:Play()
				task.delay(1, function()
					pcall(function()
						s:Destroy()
					end)
				end)
			end)
		end
		local function playShot(kind)
			local vol = tonumber(CONFIG.soundVolume) or 0.6
			if not CONFIG.sound or not SoundService or vol <= 0 then
				return
			end
			pcall(function()
				local s = Instance.new("Sound")
				s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
				s.Volume = 0.5 * vol
				s.PlaybackSpeed = (kind == "goal" and 1.6) or ((kind == "hit" and 1.3) or ((kind == "miss" and 0.7) or 1.0))
				s.Parent = SoundService
				s:Play()
				task.delay(1, function()
					pcall(function()
						s:Destroy()
					end)
				end)
			end)
		end

		-- match sheet palette: paper, ink, rule and one accent block. Shared by
		-- the fallback notice and the mini HUD.
		local ACCENT = Color3.fromHex(accentColor(CONFIG.accent))
		local ORANGE = Color3.fromHex("#C63A1F")
		local BG = Color3.fromHex("#F3EEE3")
		local PANEL = Color3.fromHex("#FBF8F0")
		local LINE = Color3.fromHex("#CFC5B0")
		local TEXT = Color3.fromHex("#191712")
		local MUTED = Color3.fromHex("#6C6557")

		local function fallbackUI(reason)
			warn("[sidestrike-wraith] Wraith UI failed: " .. tostring(reason) .. " - panel off, bot keeps running")
			local goodCol = Color3.fromHex("#1F8A4C")
			local gui = Instance.new("ScreenGui")
			gui.Name = "SidestrikeWraith"
			gui.ResetOnSpawn = false
			gui.IgnoreGuiInset = true
			gui.DisplayOrder = 999
			gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
			local box = Instance.new("Frame")
			box.Name = "FallbackCard"
			box.AnchorPoint = Vector2.new(1, 0)
			box.Position = UDim2.new(1, -18, 0, 18)
			box.Size = UDim2.new(0, 336, 0, 100)
			box.BackgroundColor3 = BG
			box.BorderSizePixel = 0
			box.ClipsDescendants = true
			box.Parent = gui
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 0)
			corner.Parent = box
			local stroke = Instance.new("UIStroke")
			stroke.Color = TEXT
			stroke.Thickness = 1
			stroke.Transparency = 0.25
			stroke.Parent = box
			local bar = Instance.new("Frame")
			bar.Name = "AccentBar"
			bar.Position = UDim2.new(0, 0, 0, 0)
			bar.Size = UDim2.new(0, 4, 1, 0)
			bar.BackgroundColor3 = ACCENT
			bar.BorderSizePixel = 0
			bar.Parent = box
			local tile = Instance.new("Frame")
			tile.Name = "BrandTile"
			tile.Position = UDim2.new(0, 14, 0, 11)
			tile.Size = UDim2.new(0, 22, 0, 22)
			tile.BackgroundColor3 = TEXT
			tile.BorderSizePixel = 0
			tile.Parent = box
			local mark = Instance.new("TextLabel")
			mark.Size = UDim2.fromScale(1, 1)
			mark.BackgroundTransparency = 1
			mark.Text = "W"
			mark.Font = Enum.Font.SpecialElite
			mark.TextSize = 14
			mark.TextColor3 = BG
			mark.Parent = tile
			local title = Instance.new("TextLabel")
			title.Name = "Heading"
			title.Position = UDim2.new(0, 44, 0, 11)
			title.Size = UDim2.new(1, -110, 0, 20)
			title.BackgroundTransparency = 1
			title.Text = "SIDESTRIKE WRAITH  v" .. VERSION
			title.Font = Enum.Font.Oswald
			title.TextSize = 14
			title.TextColor3 = TEXT
			title.TextXAlignment = Enum.TextXAlignment.Left
			title.Parent = box
			local unload = Instance.new("TextButton")
			unload.AnchorPoint = Vector2.new(1, 0)
			unload.Position = UDim2.new(1, -10, 0, 10)
			unload.Size = UDim2.new(0, 62, 0, 22)
			unload.BackgroundColor3 = ORANGE
			unload.BorderSizePixel = 0
			unload.Text = "UNLOAD"
			unload.Font = Enum.Font.Oswald
			unload.TextSize = 11
			unload.TextColor3 = BG
			unload.AutoButtonColor = false
			unload.Parent = box
			local unloadCorner = Instance.new("UICorner")
			unloadCorner.CornerRadius = UDim.new(0, 0)
			unloadCorner.Parent = unload
			local note = Instance.new("TextLabel")
			note.Name = "Note"
			note.Position = UDim2.new(0, 12, 0, 36)
			note.Size = UDim2.new(1, -24, 0, 38)
			note.BackgroundTransparency = 1
			note.Text = "UI library failed to load. The bot is still running. Press End to unload."
			note.Font = Enum.Font.RobotoMono
			note.TextSize = 11
			note.TextColor3 = MUTED
			note.TextWrapped = true
			note.TextXAlignment = Enum.TextXAlignment.Left
			note.TextYAlignment = Enum.TextYAlignment.Top
			note.Parent = box
			-- toasts land on their own line so the failure note is never overwritten
			local toast = Instance.new("TextLabel")
			toast.Name = "ToastLine"
			toast.Position = UDim2.new(0, 12, 0, 78)
			toast.Size = UDim2.new(1, -24, 0, 16)
			toast.BackgroundTransparency = 1
			toast.Text = ""
			toast.Font = Enum.Font.RobotoMono
			toast.TextSize = 10
			toast.TextColor3 = ACCENT
			toast.TextXAlignment = Enum.TextXAlignment.Left
			toast.TextTruncate = Enum.TextTruncate.AtEnd
			toast.Parent = box
			unload.MouseButton1Click:Connect(function()
				pcall(function()
					stop()
				end)
			end)
			local function noop() end
			UI = {
				gui = gui,
				fallback = true,
				setAction = noop,
				setStatus = noop,
				setTilt = noop,
				setSession = noop,
				setAgent = noop,
				syncConfig = noop,
				setGameState = noop,
				setPing = noop,
				setClock = noop,
				setMutators = noop,
				setFreeplay = noop,
				setGameSettings = noop,
				setRival = noop,
				setCoach = noop,
				setUpdate = noop,
				setClip = noop,
				setReact = noop,
				setStall = noop,
				setShot = noop,
				syncShot = noop,
				setWarmup = noop,
				setRankGoal = noop,
				playShot = noop,
				setShotList = noop,
				setHeat = noop,
				setBoost = noop,
				updateStats = noop,
				notify = function(text, good)
					pcall(function()
						toast.Text = ACCENTS.toastLine(text, 56)
						toast.TextColor3 = good and goodCol or ORANGE
					end)
				end,
				destroy = function()
					pcall(function()
						gui:Destroy()
					end)
				end,
			}
		end

		if not WraithUI then
			fallbackUI(windErr)
			return
		end

		-- theme: midnight indigo glass, accent color, orange danger
		local function addWraithTheme()
			pcall(function()
				WraithUI:AddTheme({
					Name = "Wraith",
					Accent = ACCENT,
					Paper = BG,
					Card = PANEL,
					Ink = TEXT,
					Soft = MUTED,
					Rule = LINE,
					Good = Color3.fromHex("#1F8A4C"),
					Bad = ORANGE,
				})
			end)
		end
		addWraithTheme()
		pcall(function()
			if WraithUI.Window then
				WraithUI.Window:Destroy()
			end
		end)
		local Window = WraithUI:CreateWindow({
			Title = "Sidestrike Wraith",
			Icon = "trophy",
			Author = "v" .. VERSION .. "  free  no key",
			Folder = "SidestrikeWraith",
			Theme = "Wraith",
			Size = UDim2.fromOffset(660, 560),
			HideSearchBar = true,
			Topbar = { Height = 44, ButtonsType = "Mac" },
			OpenButton = { Enabled = false },
		})
		if type(Window) ~= "table" then
			fallbackUI("window not created")
			return
		end
		pcall(function()
			WraithUI:SetTheme("Wraith")
		end)
		pcall(function()
			Window:Tag({
				Title = "v" .. VERSION,
				Icon = "github",
				Color = Color3.fromHex("#16203A"),
				Border = true,
			})
		end)
		pcall(function()
			Window:SetUIScale(tonumber(CONFIG.uiScale) or 1)
		end)

		-- mini HUD: compact strip for playing without the big panel
		local function mk(class, parent, props)
			local inst = Instance.new(class)
			for k, v in pairs(props) do
				inst[k] = v
			end
			inst.Parent = parent
			return inst
		end
		local miniGui = Instance.new("ScreenGui")
		miniGui.Name = "SidestrikeWraithMini"
		miniGui.ResetOnSpawn = false
		miniGui.IgnoreGuiInset = true
		miniGui.DisplayOrder = 1000
		miniGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
		local miniHud = mk("TextButton", miniGui, {
			Name = "MiniHud",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -18, 0, 18),
			Size = UDim2.new(0, 236, 0, 28),
			BackgroundColor3 = BG,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ClipsDescendants = true,
			Visible = false,
		})
		mk("UICorner", miniHud, { CornerRadius = UDim.new(0, 0) })
		mk("UIStroke", miniHud, { Color = TEXT, Transparency = 0.25, Thickness = 1 })
		local miniBar = mk("Frame", miniHud, {
			Name = "AccentBar",
			Position = UDim2.new(0, 0, 0, 0),
			Size = UDim2.new(0, 4, 1, 0),
			BackgroundColor3 = ACCENT,
			BorderSizePixel = 0,
		})
		local miniLogo = mk("Frame", miniHud, {
			Name = "BrandTile",
			Position = UDim2.new(0, 9, 0, 4),
			Size = UDim2.new(0, 20, 0, 20),
			BackgroundColor3 = TEXT,
			BorderSizePixel = 0,
		})
		mk("TextLabel", miniLogo, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "W",
			Font = Enum.Font.SpecialElite,
			TextSize = 13,
			TextColor3 = BG,
		})
		for _, sx in ipairs({ 79, 125 }) do
			mk("Frame", miniHud, {
				Position = UDim2.new(0, sx, 0, 8),
				Size = UDim2.new(0, 1, 0, 12),
				BackgroundColor3 = LINE,
				BorderSizePixel = 0,
			})
		end
		local function miniLabel(x, w, text, col, align)
			return mk("TextLabel", miniHud, {
				Position = UDim2.new(0, x, 0, 5),
				Size = UDim2.new(0, w, 0, 18),
				BackgroundTransparency = 1,
				Text = text,
				Font = Enum.Font.RobotoMono,
				TextSize = 11,
				TextColor3 = col,
				TextXAlignment = align or Enum.TextXAlignment.Left,
			})
		end
		local miniFps = miniLabel(32, 46, "0 FPS", TEXT)
		local miniPing = miniLabel(82, 42, "- MS", MUTED)
		local miniWl = miniLabel(128, 56, "0W 0L", TEXT)
		local miniStreak = miniLabel(184, 28, "", ACCENT, Enum.TextXAlignment.Right)
		state.miniWlTxt = "0W 0L"
		state.miniStreakTxt = ""
		local miniClose = mk("TextButton", miniHud, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -2, 0.5, 0),
			Size = UDim2.new(0, 16, 0, 20),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "×",
			Font = Enum.Font.Oswald,
			TextSize = 15,
			TextColor3 = MUTED,
			AutoButtonColor = false,
		})
		miniHud.MouseEnter:Connect(function()
			miniHud.BackgroundColor3 = PANEL
		end)
		miniHud.MouseLeave:Connect(function()
			miniHud.BackgroundColor3 = BG
		end)
		miniClose.MouseEnter:Connect(function()
			miniClose.TextColor3 = TEXT
		end)
		miniClose.MouseLeave:Connect(function()
			miniClose.TextColor3 = MUTED
		end)

		local mode = "panel"
		local setMode
		setMode = function(m)
			mode = m
			miniHud.Visible = (m == "mini")
			if m == "panel" then
				if Window.Closed then
					pcall(function()
						Window:Open()
					end)
				end
			elseif not Window.Closed then
				pcall(function()
					Window:Close()
				end)
			end
		end
		local setCollapsed = function(v)
			setMode(v and "mini" or "panel")
		end
		pcall(function()
			Window:OnClose(function()
				if mode == "panel" then
					mode = "mini"
					miniHud.Visible = true
				end
			end)
			Window:OnOpen(function()
				if mode ~= "panel" then
					mode = "panel"
					miniHud.Visible = false
				end
			end)
		end)
		miniClose.MouseButton1Click:Connect(function()
			setMode("hidden")
		end)
		miniHud.MouseButton1Click:Connect(function()
			setMode("panel")
		end)

		local toggles = {}
		local sliders = {}
		local refreshers = {}
		local refreshLive, refreshSetup, refreshKeys, refreshShotCatalog, refreshLadder, refreshYou, renderMatches, refreshProgress, syncQueueMode
		local function saveCfg()
			pcall(Stats.save)
		end
		local function notify(text, good, silent)
			pcall(function()
				local t = tostring(text)
				local isAgent = string.sub(t, 1, 5) == "AGENT"
				if not silent then
					playNotif(good and true or false)
				end
				WraithUI:Notify({
					Title = isAgent and "Sidestrike Wraith  ·  Agent" or "Sidestrike Wraith",
					Content = t,
					Icon = isAgent and "bot" or (good and "check" or "circle-alert"),
					Duration = isAgent and math.max(3.2, ACCENTS.toastDuration(text)) or ACCENTS.toastDuration(text),
				})
			end)
		end
		local function paintAgent(el, on)
			pcall(function()
				local parts = el and el.ParagraphFrame and el.ParagraphFrame.UIElements
				if not parts then
					return
				end
				if parts.Title then
					parts.Title.TextColor3 = Color3.fromHex("#B06CFF")
				end
				if parts.Desc then
					parts.Desc.TextColor3 = on and Color3.fromHex("#B06CFF") or MUTED
				end
			end)
		end
		local function copyText(txt, okMsg)
			if type(setclipboard) == "function" then
				setclipboard(txt)
				notify(okMsg or "COPIED", true)
			else
				notify("NO CLIPBOARD", false)
			end
		end
		local function keyShort(k)
			local s = string.upper(tostring(k or ""))
			if s == "" then
				return "-"
			elseif s == "RIGHTSHIFT" then
				return "RSHIFT"
			elseif s == "LEFTSHIFT" then
				return "LSHIFT"
			end
			return s
		end
		local function confirmReset(fn, labelText)
			pcall(function()
				local dlg
				dlg = Window:Dialog({
					Title = labelText or "Reset",
					Content = "This clears saved data for this player. This cannot be undone.",
					Icon = "circle-alert",
					Buttons = {
						{
							Title = "Cancel",
							Variant = "Secondary",
							Callback = function()
								dlg:Close()
							end,
						},
						{
							Title = "Reset",
							Variant = "Primary",
							Callback = function()
								dlg:Close()
								pcall(fn)
								notify(labelText or "STATS RESET", true)
							end,
						},
					},
				})
				dlg:Open()
			end)
		end
		local homeRef = {}
		local function addToggle(tab, key, title, desc, icon)
			local el
			el = tab:Toggle({
				Title = title,
				Desc = desc,
				Icon = icon,
				Type = "Toggle",
				Tags = key == "agent" and { { Title = "AGENT", Color = Color3.fromHex("#B06CFF") } } or nil,
				Value = CONFIG[key] == true,
				Callback = function(on)
					CONFIG[key] = on and true or false
					if key == "agent" then
						paintAgent(homeRef.el, CONFIG[key] == true)
					end
					if key == "autoQueue" and CONFIG.autoQueue then
						state.sessionMatches = 0
						state.queueLimitHit = nil
					end
					if key == "shotTrainer" and CONFIG.shotTrainer then
						CONFIG.training = false
						if toggles.training then
							toggles.training(false)
						end
					elseif key == "training" and CONFIG.training then
						CONFIG.shotTrainer = false
						if toggles.shotTrainer then
							toggles.shotTrainer(false)
						end
					end
					if key == "aiBrain" or key == "autoKeeper" or key == "humanizer" or key == "shotTrainer" then
						if refreshLive then
							refreshLive()
						end
					end
					if refreshSetup then
						refreshSetup()
					end
					saveCfg()
				end,
			})
			toggles[key] = function()
				el:Set(CONFIG[key] == true, false)
			end
			toggles[key .. "El"] = el
			return el
		end
		local function addDropdown(tab, key, title, desc, values, onChange, toCfg, fromCfg)
			local el
			el = tab:Dropdown({
				Title = title,
				Desc = desc,
				Values = values,
				Value = fromCfg and fromCfg(CONFIG[key]) or CONFIG[key],
				Callback = function(v)
					CONFIG[key] = toCfg and toCfg(v) or v
					if onChange then
						onChange(v)
					end
					saveCfg()
				end,
			})
			refreshers[key] = function()
				pcall(function()
					el:Select(fromCfg and fromCfg(CONFIG[key]) or CONFIG[key])
				end)
			end
			return el
		end
		local function addSlider(tab, key, title, desc, minV, maxV, step, onChange)
			local el
			el = tab:Slider({
				Title = title,
				Desc = desc,
				Step = step,
				Value = { Min = minV, Max = maxV, Default = tonumber(CONFIG[key]) or minV },
				Callback = function(v)
					CONFIG[key] = tonumber(v) or minV
					if onChange then
						onChange(CONFIG[key])
					end
					saveCfg()
				end,
			})
			sliders[key] = function(v)
				pcall(function()
					el:Set(tonumber(v) or minV)
				end)
			end
			return el
		end

		local homeMode, modeDrop, sizeDrop
		local function syncQueueSize()
			local eff = queueModeFor(CONFIG.queueMode, CONFIG.queueType)
			local before = tonumber(CONFIG.queueSize) or 2
			local size = clampSize(eff, before)
			CONFIG.queueSize = size
			if sizeDrop then
				pcall(function()
					sizeDrop:Refresh(sizeValues(eff))
					sizeDrop:Select(tostring(size))
				end)
			elseif refreshers.queueSize then
				refreshers.queueSize()
			end
			if size ~= before then
				notify("TEAM SIZE " .. tostring(size), true)
			end
		end
		syncQueueMode = function(v, quiet)
			local m = sanitizeMode(v)
			CONFIG.queueMode = m
			if refreshers.queueMode then
				refreshers.queueMode()
			end
			if homeMode then
				pcall(function()
					homeMode:Select(m)
				end)
			end
			if modeDrop then
				pcall(function()
					modeDrop:Select(m)
				end)
			end
			syncQueueSize()
			refreshYou()
			saveCfg()
			if not quiet then
				notify("MODE " .. string.upper(m), true)
			end
		end

		-- ===== HOME =====
		local pname = tostring(LocalPlayer.DisplayName or LocalPlayer.Name or "player")
		local curStatus = tostring(state.status or "LOBBY")
		local curAction = tostring(state.action or "IDLE")
		local curQueue = ""
		local curClock = ""
		local boostUsedTxt = "0"
		local function heroCfgText()
			local base = string.upper(tostring(CONFIG.profile or "Safe")) .. "  ·  BRAIN " .. (CONFIG.aiBrain and "ON" or "OFF")
			if CONFIG.shotTrainer then
				return base .. "  ·  SHOT " .. string.upper(tostring(CONFIG.shot or "FLIP SHOT"))
			end
			if CONFIG.humanizer then
				return base .. "  ·  HUMANIZER " .. string.upper(tostring(CONFIG.humanizerLevel or "normal"))
			end
			return base .. "  ·  KEEPER " .. (CONFIG.autoKeeper and "ON" or "OFF")
		end
		local TabHome = Window:Tab({ Title = "Home", Desc = "Live status", Icon = "house" })
		TabHome:Section({ Title = "Live" })
		local homeLive = TabHome:Paragraph({ Title = curStatus, Desc = curAction })
		local homeGame = TabHome:Paragraph({ Title = "Game state  ·  OK", Desc = "session match  ·  state Play  ·  world ok  ·  car ok  ·  ball -0.5 1.5" })
		TabHome:Section({ Title = "Session" })
		local homeSession = TabHome:Paragraph({ Title = "Session", Desc = "W 0  L 0  ·  goals 0  ·  saves 0  ·  0 min" })
		TabHome:Section({ Title = "Agent" })
		local homeAgent = TabHome:Paragraph({
			Title = "Agent",
			Desc = Stats.agentLine(CONFIG.agent == true, type(Stats.data) == "table" and Stats.data.agent or nil),
			Color = Color3.fromHex("#B06CFF"),
			Tags = { { Title = "AGENT", Color = Color3.fromHex("#B06CFF") } },
		})
		homeRef.el = homeAgent
		paintAgent(homeAgent, CONFIG.agent == true)
		refreshLive = function()
			homeLive:SetTitle(curStatus)
			local parts = {}
			if curStatus == "QUEUE" and curQueue ~= "" then
				table.insert(parts, curQueue)
			else
				table.insert(parts, curAction)
			end
			if curClock ~= "" and not string.find(curStatus, curClock, 1, true) then
				table.insert(parts, curClock)
			end
			table.insert(parts, heroCfgText())
			homeLive:SetDesc(table.concat(parts, "  ·  "))
		end
		refreshLive()
		TabHome:Section({ Title = "Quick Actions" })
		TabHome:Button({
			Title = "Copy Loader",
			Desc = "Copy the loader line to the clipboard.",
			Icon = "copy",
			Callback = function()
				copyText(LOADER_LINE, "LOADER COPIED")
			end,
		})
		TabHome:Button({
			Title = "GitHub",
			Desc = "Copy the repo link to the clipboard.",
			Icon = "github",
			Callback = function()
				copyText(REPO_LINK, "LINK COPIED")
			end,
		})
		TabHome:Button({
			Title = "Mini HUD",
			Desc = "Hide the panel and show the small strip.",
			Icon = "minimize-2",
			Callback = function()
				setMode("mini")
			end,
		})
		TabHome:Button({
			Title = "Unload",
			Desc = "Stop the bot and remove the panel.",
			Icon = "power",
			Color = ORANGE,
			Callback = function()
				pcall(function()
					stop()
				end)
			end,
		})
		TabHome:Section({ Title = "Server" })
		local homeServer = TabHome:Paragraph({ Title = "Server", Desc = "Players -  ·  Ping -  ·  Jitter -  ·  Interp -  ·  FPS -  ·  Boost used 0  ·  Running 0m 00s" })
		TabHome:Section({ Title = "You" })
		local homeYou = TabHome:Paragraph({ Title = string.upper(pname), Desc = "" })
		refreshYou = function()
			local youExec = "Unknown"
			pcall(function()
				if type(identifyexecutor) == "function" then
					local okE, name = pcall(identifyexecutor)
					if okE and type(name) == "string" and #name > 0 then
						youExec = name
					end
				end
			end)
			local youDev = (UserInputService and UserInputService.TouchEnabled) and "Mobile" or "PC"
			local games = (Stats.data.total and Stats.data.total.m) or 0
			local effMode = queueModeFor(CONFIG.queueMode, CONFIG.queueType)
			local mapTxt = ""
			pcall(function()
				local liveMode = nil
				local s = ClientState.session
				local st = ClientState.state
				if type(s) == "table" and s.phase == "match" then
					if type(s.mode) == "string" and s.mode ~= "" then
						liveMode = s.mode
					elseif type(st) == "table" and type(st.mode) == "string" and st.mode ~= "" then
						liveMode = st.mode
					end
				end
				if liveMode then
					effMode = sanitizeMode(liveMode)
				end
				local ml = mapLabel(ClientState.arenaId, ClientState.customMap, type(s) == "table" and s.map or nil)
				if ml ~= "" then
					mapTxt = "  ·  Map " .. string.upper(ml)
				end
			end)
			local extra = ""
			pcall(function()
				local prof = ClientState.profile
				if type(prof) == "table" then
					local titleLabel = ""
					local tid = prof.title
					if type(tid) == "string" and tid ~= "" then
						local rs = game:GetService("ReplicatedStorage")
						local LocData = rs:WaitForChild("LocData", 0.5)
						if LocData and type(LocData.title) == "function" then
							local got = LocData.title(tid)
							if type(got) == "string" then
								titleLabel = got
							end
						end
					end
					extra = youExtraText(titleLabel, prof.persistent, prof.perks and prof.perks.shopplus == true) .. ownedText(prof.owned, prof.equipped)
				end
			end)
			homeYou:SetDesc(string.format("%s  ·  %s  ·  v%s  ·  Matches %d  ·  Mode %s%s%s", youExec, youDev, VERSION, tonumber(games) or 0, string.upper(tostring(effMode)), mapTxt, extra))
		end
		refreshYou()
		TabHome:Section({ Title = "Game Profile" })
		local homeProfile = TabHome:Paragraph({ Title = "Game profile", Desc = profileStatsText(Stats.data.progress) })
		TabHome:Section({ Title = "Mutators" })
		local mutPara = TabHome:Paragraph({ Title = "Mutators", Desc = "Standard rules" })
		TabHome:Section({ Title = "Freeplay" })
		local freePara = TabHome:Paragraph({ Title = "Freeplay", Desc = "Not in freeplay" })
		TabHome:Section({ Title = "Mode" })
		homeMode = addDropdown(TabHome, "queueMode", "Game Mode", "Game mode used by Auto Queue. Ranked always uses Soccar.", MODES, function(v)
			syncQueueMode(v)
		end)
		TabHome:Section({ Title = "Form" })
		local homeForm = TabHome:Paragraph({ Title = "Last 6 matches", Desc = "No matches yet" })
		TabHome:Section({ Title = "Daily" })
		local dailyBar = TabHome:ProgressBar({
			Title = "Daily goal off",
			Desc = "Set a daily win goal in Queue.",
			Value = { Min = 0, Max = 100, Default = 0 },
			DisplayMode = "Percent",
		})
		local function refreshDaily()
			local goal = tonumber(CONFIG.dailyGoal) or 0
			local dl = type(Stats.data.daily) == "table" and Stats.data.daily or {}
			local today = dl.d == todayKey()
			local wins = (today and tonumber(dl.w)) or 0
			local losses = (today and tonumber(dl.l)) or 0
			local goalsToday = (today and tonumber(dl.g)) or 0
			local streak = dayStreak(Stats.data.days, os.time())
			local streakTxt = streak > 0 and ("  ·  Streak " .. tostring(streak) .. "d") or ""
			local todayTxt = Stats.dailyText(wins, losses, goalsToday, today and tonumber(dl.t) or 0)
			if goal > 0 then
				local pct, done = dailyGoalProgress(wins, goal)
				dailyBar:SetTitle(string.format("Daily goal %d/%d%s", wins, goal, done and "  done" or ""))
				dailyBar:SetDesc(todayTxt .. streakTxt)
				dailyBar:Set(pct)
			else
				dailyBar:SetTitle("Daily goal off")
				dailyBar:SetDesc(todayTxt .. streakTxt)
				dailyBar:Set(0)
			end
		end
		refreshDaily()
		TabHome:Section({ Title = "Progress" })
		local progBar = TabHome:ProgressBar({
			Title = "Level -  ·  XP - / -",
			Desc = "Bolts -  ·  Pass Tier -  ·  No challenges",
			Value = { Min = 0, Max = 100, Default = 0 },
			DisplayMode = "Percent",
		})

		-- ===== TOGGLES =====
		local TabToggles = Window:Tab({ Title = "Toggles", Desc = "Turn features on or off", Icon = "toggle-left" })
		TabToggles:Section({ Title = "Features" })
		local toggleDefs = {
			{ "autoPlay", "Auto Play", "Drives to the ball and shoots. On by default.", "play" },
			{ "autoKeeper", "Auto Keeper", "Moves the keeper to block shots.", "shield" },
			{ "aiBrain", "AI Brain", "Full plan search: aerials, stalls, pinches.", "brain" },
			{ "agent", "Agent", "Watches, decides and learns from results.", "bot" },
			{ "aimPost", "Aim At Post", "Aims shots at the open post.", "crosshair" },
			{ "learn", "Learning", "Learns online from every match and saves it.", "graduation-cap" },
			{ "humanizer", "Humanizer", "Adds human-like delay, stick curve and mistakes.", "heart-pulse" },
			{ "groundOnly", "Ground Only", "Never jumps or flies. Stays on the ground.", "footprints" },
			{ "defenseOnly", "Defense Only", "Stays back and defends only.", "shield-check" },
			{ "tiltGuard", "Tilt Guard", "Pauses Auto Queue for 10 minutes after 3 losses in a row.", "alert-triangle" },
			{ "sound", "Sounds", "Plays a short ping on goals and hits.", "volume-2" },
			{ "training", "Training", "Repeats the selected drill.", "dumbbell" },
			{ "shotAutoNext", "Shot Auto Next", "Moves to the next shot after 3 hits in a row.", "skip-forward" },
		}
		for _, d in ipairs(toggleDefs) do
			addToggle(TabToggles, d[1], d[2], d[3], d[4])
		end
		TabToggles:Paragraph({
			Title = "Safe defaults",
			Desc = "Only Auto Play and Auto Keeper are on. Turn on what you want; your choices are saved to disk. Shot Auto Next moves to the next shot after 3 hits in a row.",
		})
		TabToggles:Section({ Title = "Current Setup" })
		local setupPara = TabToggles:Paragraph({ Title = "Setup", Desc = "" })
		refreshSetup = function()
			setupPara:SetDesc(string.format("Profile %s  ·  Rank preset %s  ·  AI Brain %s  ·  Humanizer %s  ·  Kickoff %s  ·  Tilt Guard %s  ·  Auto Queue %s  ·  Ground Only %s  ·  Defense Only %s", string.upper(tostring(CONFIG.profile or "Safe")), string.upper(tostring(CONFIG.rankPreset or "Safe")), CONFIG.aiBrain and "ON" or "OFF", CONFIG.humanizer and string.upper(tostring(CONFIG.humanizerLevel or "normal")) or "OFF", string.upper(tostring(CONFIG.kickoff or "Auto")), CONFIG.tiltGuard and "ON" or "OFF", CONFIG.autoQueue and "ON" or "OFF", CONFIG.groundOnly and "ON" or "OFF", CONFIG.defenseOnly and "ON" or "OFF"))
		end
		refreshSetup()
		TabToggles:Button({
			Title = "Copy Setup",
			Desc = "Copy the current setup to the clipboard.",
			Icon = "copy",
			Callback = function()
				pcall(function()
					copyText(Stats.setupLine(CONFIG), "SETUP COPIED")
				end)
			end,
		})

		-- ===== QUEUE =====
		local TabQueue = Window:Tab({ Title = "Queue", Desc = "Mode, rank and profile", Icon = "list" })
		TabQueue:Section({ Title = "Queue" })
		addToggle(TabQueue, "autoQueue", "Auto Queue", "Joins the queue again after every match.", "repeat")
		addSlider(TabQueue, "autoQueueMax", "Auto Queue Limit", "Stop Auto Queue after this many matches. 0 = no limit.", 0, 10, 1, function()
			state.queueLimitHit = nil
		end)
		addToggle(TabQueue, "rotateModes", "Rotate Modes", "Changes the game mode after every match.", "shuffle")
		modeDrop = addDropdown(TabQueue, "queueMode", "Mode", "Game mode used by Auto Queue. Ranked always uses Soccar.", MODES, function(v)
			syncQueueMode(v)
		end)
		sizeDrop = addDropdown(TabQueue, "queueSize", "Team Size", "Players per team. Soccar 1v1, 2v2 or 3v3; other modes 1v1 or 2v2.", sizeValues(queueModeFor(CONFIG.queueMode, CONFIG.queueType)), function()
			CONFIG.queueSize = clampSize(queueModeFor(CONFIG.queueMode, CONFIG.queueType), CONFIG.queueSize)
		end, function(v)
			return tonumber(v) or 2
		end, function(v)
			return tostring(v or 2)
		end)
		addDropdown(TabQueue, "queueType", "Type", "Casual or ranked queue. Ranked always uses Soccar. Leaving ranked counts as a loss.", { "casual", "ranked" }, function()
			syncQueueSize()
		end)
		addDropdown(TabQueue, "humanizerLevel", "Legit Level", "How human the Humanizer looks.", { "low", "normal", "high" }, function()
			refreshLive()
			refreshSetup()
		end)
		addDropdown(TabQueue, "rankPreset", "Rank Preset", "Sets reaction, precision, aggro and stick in one click.", RANKS, function(v)
			applyRankPreset(v)
			for _, fn in pairs(toggles) do
				fn(true)
			end
			for k, fn in pairs(sliders) do
				fn(CONFIG[k])
			end
			refreshLive()
			refreshSetup()
		end)
		addDropdown(TabQueue, "profile", "Profile", "One click play style.", { "Safe", "Aggro", "Defense", "Farm" }, function(v)
			applyProfile(v)
			for _, fn in pairs(toggles) do
				fn(true)
			end
			for k, fn in pairs(sliders) do
				fn(CONFIG[k])
			end
			refreshLive()
			refreshSetup()
			saveCfg()
		end)
		addDropdown(TabQueue, "rankGoal", "Rank Goal", "Tracks your climb from the rank you have now.", RANK_GOALS, function(v)
			local rg = type(Stats.data.rankGoal) == "table" and Stats.data.rankGoal or {}
			local ri = rankInfo()
			rg.rank = v
			rg.startRank = ri.label
			rg.startMmr = ri.mmr
			rg.setAt = os.time()
			Stats.data.rankGoal = rg
			Stats.dirty = true
			saveCfg()
			notify(v == "None" and "RANK GOAL OFF" or ("RANK GOAL  " .. string.upper(tostring(v))), true)
		end)
		local queueStatusPara = TabQueue:Paragraph({ Title = "Queue status", Desc = queueStatusText(nil, 0, nil, CONFIG.queueMode, CONFIG.queueSize, CONFIG.queueType) })
		addSlider(TabQueue, "dailyGoal", "Daily Goal", "Wins per day goal. 0 = off.", 0, 15, 1, function()
			refreshDaily()
		end)
		TabQueue:Section({ Title = "Ladder" })
		local ladderPara = TabQueue:Paragraph({ Title = "Ladder", Desc = "" })
		local rankedPara = TabQueue:Paragraph({ Title = "Ranked ranks", Desc = rankedRanksText(nil) })
		refreshLadder = function(curLabel)
			local ci = 0
			if ladderIndex then
				ci = ladderIndex(curLabel or "-")
			end
			local parts = {}
			local shortNames = { "UNR", "HD II", "HD III", "APEX I", "APEX II", "APEX III", "LEGEND" }
			for i = 1, #LADDER do
				local nm = shortNames[i] or string.upper(LADDER[i])
				if i == ci then
					parts[i] = "[" .. nm .. "]"
				else
					parts[i] = nm
				end
			end
			ladderPara:SetTitle("Ladder  ·  " .. string.upper(tostring(curLabel or "-")))
			ladderPara:SetDesc(table.concat(parts, "  ·  "))
			rankedPara:SetDesc(rankedRanksText(ClientState.profile and ClientState.profile.ranked))
		end
		refreshLadder("-")

		-- ===== TUNE =====
		local TabTune = Window:Tab({ Title = "Tune", Desc = "Stick, keys and model", Icon = "sliders-horizontal" })
		TabTune:Section({ Title = "Stick" })
		addSlider(TabTune, "stickPower", "Stick Power", "How far the stick goes. 100% is full power.", 0.4, 1, 0.01)
		addSlider(TabTune, "stickSpeed", "Stick Speed", "How fast the bot moves the stick.", 0.2, 1, 0.01)
		TabTune:Section({ Title = "Kickoff" })
		local kickDrop
		kickDrop = addDropdown(TabTune, "kickoff", "Kickoff", Stats.kickAutoDesc(Stats.data.kick, CONFIG.kickoff), { "Auto", "FAKE", "GOLD", "SIMPLE" }, function(v)
			state.statsSig = nil
			pcall(function()
				kickDrop:SetDesc(Stats.kickAutoDesc(Stats.data.kick, CONFIG.kickoff))
			end)
			notify(v == "Auto" and "KICKOFF  auto" or ("KICKOFF  " .. string.lower(tostring(v))), true)
		end)
		TabTune:Section({ Title = "Audio" })
		addSlider(TabTune, "soundVolume", "Sound Volume", "Volume of the panel sounds. 0 = silent.", 0, 1, 0.05)
		TabTune:Section({ Title = "Window" })
		addSlider(TabTune, "uiScale", "UI Scale", "Size of the panel.", 0.8, 1.2, 0.05, function(v)
			pcall(function()
				Window:SetUIScale(tonumber(v) or 1)
			end)
		end)
		TabTune:Section({ Title = "Theme" })
		addDropdown(TabTune, "accent", "Accent", "Color of the panel and the mini HUD.", { "Blue", "Orange", "Green", "Purple" }, function(v)
			ACCENT = Color3.fromHex(accentColor(v))
			addWraithTheme()
			pcall(function()
				WraithUI:SetTheme("Wraith")
			end)
			pcall(function()
				miniBar.BackgroundColor3 = ACCENT
				miniStreak.TextColor3 = ACCENT
			end)
			notify("ACCENT  " .. string.upper(tostring(v)), true)
		end)
		TabTune:Section({ Title = "Game Settings" })
		local gameSetPara = TabTune:Paragraph({ Title = "Game settings", Desc = "No game settings yet" })
		TabTune:Section({ Title = "Keys" })
		local keyDefs = {
			{ "keyAutoPlay", "Auto Play", "Turns Auto Play on or off." },
			{ "keyHide", "Hide Panel", "Cycles panel, mini HUD and hidden." },
			{ "keyMini", "Mini HUD", "Shows or hides the mini HUD." },
			{ "keyWarmup", "Warmup", "Starts or stops the warmup." },
		}
		local keybinds = {}
		refreshKeys = function()
			for i = 1, #keyDefs do
				local k = keyDefs[i][1]
				local kb = keybinds[k]
				if kb then
					pcall(function()
						kb:Set(CONFIG[k] or "F")
					end)
				end
			end
		end
		local function bindKey(action, kname)
			local old = CONFIG[action]
			for i = 1, #keyDefs do
				local other = keyDefs[i][1]
				if other ~= action and CONFIG[other] == kname then
					CONFIG[other] = old
				end
			end
			CONFIG[action] = kname
			refreshKeys()
			saveCfg()
			notify("KEY " .. keyShort(kname), true)
		end
		for i = 1, #keyDefs do
			local k = keyDefs[i][1]
			keybinds[k] = TabTune:Keybind({
				Title = keyDefs[i][2],
				Desc = keyDefs[i][3],
				Value = CONFIG[k] or "F",
				Callback = function(v)
					bindKey(k, tostring(v))
				end,
			})
		end
		refreshKeys()
		TabTune:Section({ Title = "Model" })
		TabTune:Button({
			Title = "Export Model",
			Desc = "Copy the learned brain to the clipboard.",
			Icon = "copy",
			Callback = function()
				if not HttpService then
					notify("NO HTTP", false)
					return
				end
				local txt = HttpService:JSONEncode({ v = 1, brain = Stats.data.brain or {}, opp = Stats.data.opp or {} })
				copyText(txt, "MODEL COPIED")
			end,
		})
		TabTune:Button({
			Title = "Import Model",
			Desc = "Load the learned brain from the clipboard.",
			Icon = "download",
			Callback = function()
				if type(getclipboard) ~= "function" or not HttpService then
					notify("NO CLIPBOARD", false)
					return
				end
				local raw = getclipboard()
				local okD, dec = pcall(function()
					return HttpService:JSONDecode(raw)
				end)
				if okD and type(dec) == "table" and type(dec.brain) == "table" then
					Stats.data.brain = dec.brain
					if type(dec.opp) == "table" then
						Stats.data.opp = dec.opp
					end
					Stats.save()
					notify("MODEL LOADED", true)
				else
					notify("BAD MODEL", false)
				end
			end,
		})
		TabTune:Paragraph({
			Title = "Player",
			Desc = "PLAYER  " .. string.upper(pname) .. "   FILE  " .. tostring(STATS_FILE or "-"),
		})
		TabTune:Paragraph({
			Title = "How keys work",
			Desc = "Click a keybind, then press any key. Keys are saved per player. End unloads the script. Stick Power and Stick Speed change how fast the bot moves the stick.",
		})

		-- ===== TRAIN =====
		local TabTrain = Window:Tab({ Title = "Train", Desc = "Shots and warmup", Icon = "dumbbell" })
		TabTrain:Section({ Title = "Warmup" })
		local warmPara = TabTrain:Paragraph({
			Title = "Warmup",
			Desc = "Pick one shot. The bot repeats it and gives live feedback. Progress is saved.",
			Buttons = {
				{
					Title = "Start / Stop Warmup",
					Icon = "flame",
					Callback = function()
						if toggleWarmup then
							toggleWarmup()
						end
					end,
				},
			},
		})
		TabTrain:Section({ Title = "Shot Trainer" })
		addToggle(TabTrain, "shotTrainer", "Shot Trainer", "Repeats the selected shot and gives live feedback.", "target")
		addDropdown(TabTrain, "shot", "Shot", "Shot used by the Shot Trainer.", SHOT_NAMES, function(v)
			notify("SHOT  " .. tostring(v), true)
		end)
		local shotPara = TabTrain:Paragraph({ Title = "FLIP SHOT", Desc = "PICK A SHOT AND PRESS PLAY" })
		local shotBar = TabTrain:ProgressBar({
			Title = "Hit rate",
			Desc = "HITS 0 / 0  ·  BEST x0  ·  STREAK x0",
			Value = { Min = 0, Max = 100, Default = 0 },
			DisplayMode = "Percent",
		})
		local catalogPara = TabTrain:Paragraph({ Title = "Shot list", Desc = "" })
		refreshShotCatalog = function()
			local parts = {}
			for i = 1, #SHOTS do
				local s = SHOTS[i]
				local rec = shotPeek(s.name)
				parts[i] = tostring(s.name) .. " " .. tostring(rec.h or 0) .. "/" .. tostring(rec.a or 0)
			end
			catalogPara:SetDesc(table.concat(parts, "  ·  "))
		end
		refreshShotCatalog()
		TabTrain:Button({
			Title = "Reset Shot Stats",
			Desc = "Clear the hit and attempt counts of every shot.",
			Icon = "trash-2",
			Callback = function()
				pcall(function()
					Stats.data.shots = nil
					state.shot.streak = 0
					Stats.dirty = true
					refreshShotCatalog()
					local snR = tostring(CONFIG.shot or SHOT_NAMES[1])
					local defR = SHOT_DEF[snR] or SHOTS[1]
					shotPara:SetTitle(snR .. (CONFIG.shotTrainer and "" or "  (off)"))
					shotPara:SetDesc(string.format("TIMING  %s\nKEYS  %s\n%s\n%s", tostring(defR.timing or "-"), tostring(defR.keys or "-"), tostring(defR.hint or ""), tostring(state.shot.feedback or "")))
					shotBar:SetTitle("Hit rate")
					shotBar:SetDesc("HITS 0 / 0  ·  BEST x0  ·  STREAK x0")
					shotBar:Set(0)
					notify("SHOT STATS RESET", true)
				end)
			end,
		})
		addDropdown(TabTrain, "drill", "Drill", "Drill used by Training.", DRILLS)

		-- ===== STATS =====
		local TabStats = Window:Tab({ Title = "Stats", Desc = "Wins, rank and coach", Icon = "bar-chart-3" })
		TabStats:Section({ Title = "This Game" })
		local winBar = TabStats:ProgressBar({
			Title = "Win rate",
			Desc = "W 0  ·  L 0  ·  Streak 0  ·  Best 0  ·  Goals 0  ·  Saves 0  ·  Avg 0",
			Value = { Min = 0, Max = 100, Default = 0 },
			DisplayMode = "Percent",
		})
		local rankPara = TabStats:Paragraph({ Title = "Rank  -", Desc = "" })
		local histPara = TabStats:Paragraph({ Title = "Match history", Desc = "No matches yet" })
		local modesPara = TabStats:Paragraph({ Title = "Mode records", Desc = modesText(Stats.data.modes) })
		local actsPara = TabStats:Paragraph({ Title = "Action stats", Desc = actsText(Stats.data.acts) })
		TabStats:Section({ Title = "Rank Goal" })
		local goalBar = TabStats:ProgressBar({
			Title = "Rank goal NONE",
			Desc = "SET A GOAL IN QUEUE",
			Value = { Min = 0, Max = 100, Default = 0 },
			DisplayMode = "Percent",
		})
		TabStats:Section({ Title = "Coach" })
		local coachPara = TabStats:Paragraph({ Title = "Coach", Desc = "COACH  waiting for a match" })
		local rivalPara = TabStats:Paragraph({ Title = "Rival", Desc = "-" })
		local reactPara = TabStats:Paragraph({ Title = "Reaction time", Desc = "avg - ms   last - ms" })
		TabStats:Section({ Title = "Aerial Lab" })
		local aerialPara = TabStats:Paragraph({ Title = "Aerial Lab", Desc = Stats.aerialText(Stats.data.aerial) })
		TabStats:Section({ Title = "Kickoff Lab" })
		local kickPara = TabStats:Paragraph({ Title = "Kickoff Lab", Desc = Stats.kickText(Stats.data.kick, CONFIG.kickoff) })
		TabStats:Section({ Title = "Boost Lab" })
		local boostPara = TabStats:Paragraph({ Title = "Boost Lab", Desc = Stats.boostText(Stats.data.boostLab) })
		TabStats:Section({ Title = "Learning" })
		local learnPara = TabStats:Paragraph({ Title = "Learning", Desc = "LEARNED 0 of 0 cells" })
		local mapPara = TabStats:Paragraph({ Title = "Maps", Desc = "-" })
		local rankHistPara = TabStats:Paragraph({ Title = "Rank history", Desc = "-" })
		TabStats:Section({ Title = "Stall Chain Trainer" })
		local stallPara = TabStats:Paragraph({ Title = "Chain 0  ·  Best 0", Desc = "HOLD JUMP ~0.2 s, THEN LT" })
		TabStats:Section({ Title = "Last Match" })
		local heatPara = TabStats:Paragraph({ Title = "Heatmap", Desc = "-" })
		local clipPara = TabStats:Paragraph({ Title = "Last clip", Desc = "-" })
		TabStats:Section({ Title = "Milestones" })
		local milestonePara = TabStats:Paragraph({ Title = "Milestones", Desc = milestoneText(Stats.data.total) .. "\n" .. badgeText(Stats.data.modes, Stats.data.hatTrick) })
		TabStats:Section({ Title = "Badges" })
		local badgePara = TabStats:Paragraph({ Title = "Badges", Desc = "" })
		local function badgesDesc(p, level)
			local parts = {}
			local sb = Stats.starterBadgeText(p)
			if sb ~= "" then
				parts[#parts + 1] = sb
			end
			parts[#parts + 1] = Stats.rankBadgeText(level)
			return table.concat(parts, "\n")
		end
		badgePara:SetDesc(badgesDesc(Stats.data.progress, Stats.data.rankBadge))
		TabStats:Section({ Title = "Actions" })
		TabStats:Button({
			Title = "Copy Last Clip",
			Desc = "Copy the last highlight as text.",
			Icon = "clipboard",
			Callback = function()
				pcall(function()
					local txt = Stats.clipText(3)
					if not txt then
						notify("NO CLIPS YET", false)
						return
					end
					copyText(txt, "CLIP COPIED")
				end)
			end,
		})
		TabStats:Button({
			Title = "Reset Aerial Lab",
			Desc = "Clear the aerial bands and the tuned jump lead.",
			Icon = "trash-2",
			Callback = function()
				pcall(function()
					Stats.data.aerial = nil
					Stats.data.aerial = Stats.aerialData(Stats.data.aerial)
					Stats.dirty = true
					aerialPara:SetDesc(Stats.aerialText(Stats.data.aerial))
					kickPara:SetDesc(Stats.kickText(Stats.data.kick, CONFIG.kickoff))
					notify("AERIAL LAB RESET", true)
				end)
			end,
		})
		TabStats:Button({
			Title = "Reset Kickoff Lab",
			Desc = "Clear the kickoff wins and losses.",
			Icon = "trash-2",
			Callback = function()
				pcall(function()
					Stats.data.kick = Stats.kickData(nil)
					Stats.dirty = true
					kickPara:SetDesc(Stats.kickText(Stats.data.kick, CONFIG.kickoff))
					notify("KICKOFF LAB RESET", true)
				end)
			end,
		})
		TabStats:Button({
			Title = "Reset Boost Lab",
			Desc = "Clear the boost counts on touches.",
			Icon = "trash-2",
			Callback = function()
				pcall(function()
					Stats.data.boostLab = Stats.boostData(nil)
					Stats.dirty = true
					boostPara:SetDesc(Stats.boostText(Stats.data.boostLab))
					notify("BOOST LAB RESET", true)
				end)
			end,
		})
		TabStats:Button({
			Title = "Copy Stats",
			Desc = "Copy your stats summary.",
			Icon = "copy",
			Callback = function()
				pcall(function()
					local info = Stats.summary()
					local dlC = type(Stats.data.daily) == "table" and Stats.data.daily or {}
					local dlOk = dlC.d == todayKey()
					local ssC = state.session or {}
					local minsC = math.max(0, math.floor((os.clock() - (tonumber(ssC.startedAt) or os.clock())) / 60))
					local stkC = tonumber(dayStreak(Stats.data.days, os.time())) or 0
					local wuC = Stats.warmupLastText(Stats.data.lastWarmup)
					local coachC = tostring(state.lastCoachTxt or "")
					local rcC = Stats.data.react
					local flTotal, flCount = 0, 0
					if type(Stats.flipTotal) == "function" then
						flTotal, flCount = Stats.flipTotal(Stats.data.matches)
					end
					local flC = flTotal > 0 and ("\nFLIP RESETS  " .. tostring(flTotal) .. " in the last " .. tostring(flCount) .. " matches") or ""
					local spC = type(Stats.data.speed) == "table" and (tonumber(Stats.data.speed.best) or 0) > 0 and ("\nSPEED  " .. Stats.speedText(Stats.data.speed)) or ""
					local histC = {}
					local rlC = Stats.recentMatches(Stats.data.matches, 6)
					for i = 1, #rlC do
						histC[i] = Stats.matchLine(rlC[i])
					end
					local rbC = Stats.rankBadgeText(Stats.data.rankBadge)
					local sbC = Stats.starterBadgeText(Stats.data.progress)
					local otC = Stats.otText(Stats.data.matches)
					local tailC = "\nSETUP  " .. Stats.setupLine(CONFIG) .. (wuC ~= "" and ("\nWARMUP  " .. wuC) or "") .. (coachC ~= "" and ("\nCOACH  " .. string.gsub(coachC, "\n", "  |  ")) or "") .. "\nSESSION  " .. Stats.sessionLive(ssC, minsC) .. "\nDAILY  " .. Stats.dailyText(dlOk and dlC.w or 0, dlOk and dlC.l or 0, dlOk and dlC.g or 0, dlOk and dlC.t or 0) .. (stkC > 0 and ("  ·  Streak " .. tostring(stkC) .. "d") or "") .. "\nLEARNING  " .. Learn.summary() .. "\n" .. Stats.agentLine(CONFIG.agent == true, type(Stats.data) == "table" and Stats.data.agent or nil)
					local txt = tostring(info.all or "") .. "\nRANK " .. tostring(info.rank or "-") .. "\n" .. tostring(info.rankHist or "") .. "\n" .. rbC .. "\nMODES  " .. tostring(info.modes or "") .. "\nACTION STATS  " .. tostring(info.acts or "") .. "\nGAME PROFILE  " .. profileStatsText(Stats.data.progress) .. (sbC ~= "" and ("\n" .. sbC) or "") .. "\nMAPS  " .. tostring(info.maps or "") .. "\nAERIALS  " .. string.gsub(Stats.aerialText(Stats.data.aerial), "\n", "  |  ") .. "\nKICKOFFS  " .. string.gsub(Stats.kickText(Stats.data.kick, CONFIG.kickoff), "\n", "  |  ") .. "\nBOOSTS  " .. string.gsub(Stats.boostText(Stats.data.boostLab), "\n", "  |  ") .. "\n" .. flC .. spC .. "\n" .. Stats.tiltCopy(CONFIG.tiltGuard, state.lossRun, (state.tiltUntil or 0) - os.clock(), state.session and state.session.tilts or 0, tonumber(Stats.data.tilts) or 0) .. (type(rcC) == "table" and ("\nREACTION  " .. Stats.reactText(rcC.avg, rcC.last, rcC.log)) or "") .. "\nHISTORY  " .. (#histC > 0 and table.concat(histC, "  |  ") or "No matches yet") .. "\nBEST WIN  " .. Stats.bestWinText(Stats.data.matches) .. (otC ~= "" and ("\n" .. otC) or "") .. tailC
					copyText(txt, "STATS COPIED")
				end)
			end,
		})
		TabStats:Button({
			Title = "Copy Badges",
			Desc = "Copy the badge checklist as text.",
			Icon = "clipboard",
			Callback = function()
				pcall(function()
					local lines = {}
					local sbB = Stats.starterBadgeText(Stats.data.progress)
					if sbB ~= "" then
						lines[#lines + 1] = sbB
					end
					lines[#lines + 1] = Stats.rankBadgeText(Stats.data.rankBadge)
					if type(Stats.data.speed) == "table" then
						lines[#lines + 1] = "SPEED  " .. Stats.speedText(Stats.data.speed)
					end
					local otB = Stats.otText(Stats.data.matches)
					if otB ~= "" then
						lines[#lines + 1] = otB
					end
					copyText(table.concat(lines, "\n"), "BADGES COPIED")
				end)
			end,
		})
		TabStats:Button({
			Title = "Copy Last Match",
			Desc = "Copy the last match line as text.",
			Icon = "copy",
			Callback = function()
				pcall(function()
					copyText(Stats.lastMatchText(), "MATCH COPIED")
				end)
			end,
		})
		TabStats:Button({
			Title = "Copy Week Report",
			Desc = "Copy the last 7 days as text.",
			Icon = "calendar",
			Callback = function()
				pcall(function()
					copyText(weekReport(Stats.data.days, os.time()), "WEEK COPIED")
				end)
			end,
		})
		TabStats:Button({
			Title = "Copy Progress",
			Desc = "Copy level, XP, Bolts, challenges and earnings.",
			Icon = "clipboard",
			Callback = function()
				pcall(function()
					local ch = nil
					pcall(function()
						local prof = ClientState.profile
						if type(prof) == "table" then
							ch = prof.challenges
						end
					end)
					copyText(progressReport(Stats.data.progress, ch, Stats.data.rewards, Stats.data.lastReward, tonumber(Stats.data.rankBadge) or 0), "PROGRESS COPIED")
				end)
			end,
		})
		TabStats:Button({
			Title = "Reset Stats",
			Desc = "Clear this player's stats. Click twice.",
			Icon = "trash-2",
			Color = ORANGE,
			Callback = function()
				confirmReset(Stats.reset, "STATS RESET")
			end,
		})
		TabStats:Button({
			Title = "Reset Agent",
			Desc = "Clear the agent memory and decisions.",
			Icon = "trash-2",
			Color = Color3.fromHex("#B06CFF"),
			Callback = function()
				pcall(function()
					if type(Stats.data) == "table" then
						Stats.data.agent = nil
					end
					state.agentCtx = nil
					state.agentHoldUntil = 0
					state.agentHoldPing = false
					state.agentTiltRun = nil
					state.agentAt = 0
					state.agentDecideAt = 0
					Stats.dirty = true
					Stats.save()
					local txt = Stats.agentLine(CONFIG.agent == true, type(Stats.data) == "table" and Stats.data.agent or nil)
					state.agentTxt = txt
					homeAgent:SetDesc(txt)
					paintAgent(homeAgent, CONFIG.agent == true)
					notify("AGENT RESET", true)
				end)
			end,
		})

		-- ===== ABOUT =====
		local TabAbout = Window:Tab({ Title = "About", Desc = "Version and backup", Icon = "info" })
		TabAbout:Section({ Title = "Sidestrike Wraith" })
		local aboutPara = TabAbout:Paragraph({ Title = "Sidestrike Wraith  v" .. VERSION, Desc = "Free  ·  no key  ·  Update check: up to date" })
		local loaderPara = TabAbout:Paragraph({ Title = "Loader", Desc = LOADER_LINE .. "\nRepo: github.com/ezurinho/sidestrike-wraith\nStop: UNLOAD button, End key or getgenv().SidestrikeWraith.stop()" })
		local lastSessPara = TabAbout:Paragraph({ Title = "Last session", Desc = "No session saved yet" })
		local function lastSessionText()
			return sessionCopyText(Stats.data.lastSession, Stats.data.sessions)
		end
		lastSessPara:SetDesc(lastSessionText())
		local sessionsPara = TabAbout:Paragraph({ Title = "Recent sessions", Desc = sessionsText(Stats.data.sessionList) })
		TabAbout:Section({ Title = "Earnings" })
		local earnPara = TabAbout:Paragraph({ Title = "Earnings", Desc = earningsText(Stats.data.rewards, Stats.data.lastReward) })
		TabAbout:Section({ Title = "Actions" })
		TabAbout:Button({
			Title = "Copy Loader",
			Desc = "Copy the loader line to the clipboard.",
			Icon = "copy",
			Callback = function()
				copyText(LOADER_LINE, "LOADER COPIED")
			end,
		})
		TabAbout:Button({
			Title = "Copy Repo Link",
			Desc = "Copy the GitHub link.",
			Icon = "github",
			Callback = function()
				copyText(REPO_LINK, "LINK COPIED")
			end,
		})
		TabAbout:Button({
			Title = "Copy Session",
			Desc = "Copy the last session summary.",
			Icon = "clipboard",
			Callback = function()
				pcall(function()
					if type(Stats.data.lastSession) ~= "table" then
						notify("NO SESSION YET", false)
						return
					end
					copyText(sessionCopyText(Stats.data.lastSession, Stats.data.sessions), "SESSION COPIED")
				end)
			end,
		})
		TabAbout:Button({
			Title = "New Session",
			Desc = "Save this session to the list and start a new one.",
			Icon = "repeat",
			Callback = function()
				pcall(function()
					Stats.saveSession(state.session)
					state.session = Stats.blankSession()
					state.sessionXp = 0
					state.sessionCoins = 0
					state.sessionPassXp = 0
					state.sessionMatches = 0
					state.queueLimitHit = nil
					Stats.sessionW = 0
					Stats.sessionL = 0
					lastSessPara:SetDesc(lastSessionText())
					sessionsPara:SetDesc(sessionsText(Stats.data.sessionList))
					notify("SESSION SAVED", true)
				end)
			end,
		})
		TabAbout:Button({
			Title = "Unload",
			Desc = "Stop the bot and remove the panel.",
			Icon = "power",
			Color = ORANGE,
			Callback = function()
				pcall(function()
					stop()
				end)
			end,
		})
		TabAbout:Section({ Title = "Backup" })
		TabAbout:Button({
			Title = "Export All",
			Desc = "Copy settings and stats as text.",
			Icon = "download",
			Callback = function()
				local txt = Stats.exportText()
				if not txt then
					notify("NO EXPORT", false)
					return
				end
				copyText(txt, "ALL COPIED")
			end,
		})
		TabAbout:Button({
			Title = "Import All",
			Desc = "Load settings and stats from the clipboard.",
			Icon = "upload",
			Callback = function()
				if type(getclipboard) ~= "function" then
					notify("NO CLIPBOARD", false)
					return
				end
				local okI = Stats.importText(getclipboard())
				if okI then
					for _, fn in pairs(toggles) do
						fn(false)
					end
					for k, fn in pairs(sliders) do
						fn(CONFIG[k])
					end
					for _, fn in pairs(refreshers) do
						fn()
					end
					refreshKeys()
					refreshShotCatalog()
					refreshLive()
					refreshYou()
					refreshSetup()
					notify("ALL LOADED", true)
				else
					notify("BAD DATA", false)
				end
			end,
		})
		TabAbout:Button({
			Title = "Reset Player",
			Desc = "Clear this player's file. Click twice.",
			Icon = "trash-2",
			Color = ORANGE,
			Callback = function()
				confirmReset(function()
					Stats.reset()
					for _, fn in pairs(toggles) do
						fn(false)
					end
					for k, fn in pairs(sliders) do
						fn(CONFIG[k])
					end
					for _, fn in pairs(refreshers) do
						fn()
					end
					refreshShotCatalog()
					refreshLive()
					refreshYou()
					refreshSetup()
				end, "PLAYER RESET")
			end,
		})
		TabAbout:Button({
			Title = "Copy Diag",
			Desc = "Copy the diagnostic text for bug reports.",
			Icon = "clipboard",
			Callback = function()
				copyText(diagText(), "DIAG COPIED")
			end,
		})
		TabAbout:Paragraph({
			Title = "Note",
			Desc = "EXPORT ALL copies settings and stats as text. IMPORT ALL reads it back from the clipboard. RESET PLAYER clears only this player's file. Keys: " .. keyShort(CONFIG.keyAutoPlay or "LeftShift") .. " auto play, " .. keyShort(CONFIG.keyHide or "RightShift") .. " hide, " .. keyShort(CONFIG.keyMini or "F2") .. " mini, " .. keyShort(CONFIG.keyWarmup or "F3") .. " warmup.",
		})
		refreshProgress = function(pr, challenges, rewards, lastReward, st)
			local p = type(pr) == "table" and pr or {}
			local level = tonumber(p.level) or 0
			local cur = math.max(0, (tonumber(p.xp) or 0) - (tonumber(p.xpThis) or 0))
			local need = math.max(0, (tonumber(p.xpNext) or 0) - (tonumber(p.xpThis) or 0))
			local title = string.format("Level %d  ·  XP %d / %d", level, cur, need)
			local boost = boostText(p, os.time())
			if boost ~= "" then
				title = title .. "  ·  " .. boost
			end
			progBar:SetTitle(title)
			local passTxt = string.format("Pass Tier %d", tonumber(p.passTier) or 0)
			if p.premium == true then
				passTxt = passTxt .. " Premium"
			end
			local desc = string.format("Bolts %d  ·  %s  ·  %s", tonumber(p.coins) or 0, passTxt, challengeText(challenges))
			if st and (tonumber(st.sessionXp) or 0) > 0 then
				desc = desc .. string.format("  ·  Session +%d XP", tonumber(st.sessionXp) or 0)
			end
			local crates = cratesText(p)
			if crates ~= "" then
				desc = desc .. "  ·  " .. crates
			end
			local sEnd = seasonEndText(p.seasonEndsAt, os.time(), p.seasonRunning)
			if sEnd ~= "" then
				desc = desc .. "  ·  " .. sEnd
			end
			progBar:SetDesc(desc)
			progBar:Set(xpProgress(p.xp, p.xpThis, p.xpNext))
			homeProfile:SetDesc(profileStatsText(p))
			earnPara:SetDesc(earningsText(rewards, lastReward))
			local recap = Stats.seasonRecapLine(Stats.data.lastSeason)
			milestonePara:SetDesc(milestoneText(Stats.data.total) .. "\n" .. badgeText(Stats.data.modes, Stats.data.hatTrick) .. "\n" .. progressText(p) .. (recap ~= "" and ("\nLAST SEASON  " .. recap) or ""))
			badgePara:SetDesc(badgesDesc(p, Stats.data.rankBadge))
			rankedPara:SetDesc(rankedRanksText(ClientState.profile and ClientState.profile.ranked))
		end

		renderMatches = function(list)
			local parts = {}
			for i = 1, 6 do
				local e = type(list) == "table" and list[i] or nil
				if e then
					parts[i] = Stats.matchLine(e)
				end
			end
			local txt = #parts > 0 and table.concat(parts, "  ·  ") or "No matches yet"
			homeForm:SetDesc(txt)
			histPara:SetDesc(#parts > 0 and table.concat(parts, "\n") or "No matches yet")
		end

		local conns = {}
		local function keep(c)
			table.insert(conns, c)
			return c
		end
		keep(UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			local kc = input.KeyCode
			if not kc then
				return
			end
			if kc == Enum.KeyCode.End then
				pcall(function()
					stop()
				end)
				return
			end
			if kc == Enum.KeyCode[CONFIG.keyHide or "RightShift"] then
				if mode == "panel" then
					setMode("mini")
				elseif mode == "mini" then
					setMode("hidden")
				else
					setMode("panel")
				end
			elseif kc == Enum.KeyCode[CONFIG.keyMini or "F2"] then
				if mode == "mini" then
					setMode("panel")
				else
					setMode("mini")
				end
			elseif kc == Enum.KeyCode[CONFIG.keyWarmup or "F3"] then
				if toggleWarmup then
					toggleWarmup()
				end
			elseif kc == Enum.KeyCode[CONFIG.keyAutoPlay or "LeftShift"] then
				CONFIG.autoPlay = not CONFIG.autoPlay
				if toggles.autoPlay then
					toggles.autoPlay(true)
				end
				saveCfg()
			end
		end))

		UI = {
			gui = miniGui,
			setAction = function(txt)
				pcall(function()
					curAction = tostring(txt)
					refreshLive()
				end)
			end,
			setStatus = function(txt)
				pcall(function()
					curStatus = tostring(txt)
					refreshLive()
				end)
			end,
			setTilt = function(txt, left)
				pcall(function()
					if toggles.tiltGuardEl then
						toggles.tiltGuardEl:SetDesc(tostring(txt))
					end
				end)
				pcall(function()
					local s = tonumber(left) or 0
					if s > 0 then
						miniWl.Text = Stats.tiltClock(s)
						miniStreak.Text = "TILT"
					else
						miniWl.Text = state.miniWlTxt or miniWl.Text
						miniStreak.Text = state.miniStreakTxt or ""
					end
				end)
			end,
			setSession = function(txt)
				pcall(function()
					homeSession:SetDesc(tostring(txt))
				end)
			end,
			setAgent = function(txt)
				pcall(function()
					local t = tostring(txt)
					homeAgent:SetDesc(t)
					paintAgent(homeAgent, string.find(t, "Agent: ON", 1, true) ~= nil)
				end)
			end,
			syncConfig = function()
				pcall(function()
					for _, fn in pairs(toggles) do
						fn(true)
					end
					for k, fn in pairs(sliders) do
						fn(CONFIG[k])
					end
					for _, fn in pairs(refreshers) do
						fn()
					end
					if refreshLive then
						refreshLive()
					end
					if refreshSetup then
						refreshSetup()
					end
				end)
			end,
			setGameState = function(txt, title)
				pcall(function()
					if title and title ~= "" then
						homeGame:SetTitle(tostring(title))
					end
					homeGame:SetDesc(tostring(txt or ""))
				end)
			end,
			setPing = function(ms, fps, fpsMin, jitter)
				pcall(function()
					local warnMs = nil
					pcall(function()
						warnMs = netWarnMs(ClientState and ClientState.netLive, ClientState and ClientState.netRtt)
					end)
					if warnMs then
						miniPing.Text = tostring(warnMs) .. " MS"
						miniPing.TextColor3 = ORANGE
					elseif ms then
						miniPing.Text = tostring(ms) .. " MS"
						miniPing.TextColor3 = ((ms > 120 or (jitter and jitter > 60)) and ORANGE) or MUTED
					else
						miniPing.Text = "- MS"
						miniPing.TextColor3 = MUTED
					end
					if fps then
						miniFps.Text = tostring(fps) .. " FPS"
						miniFps.TextColor3 = (fps < 30 and ORANGE) or TEXT
					end
					local roster = (ClientState and ClientState.roster) or {}
					local n = 0
					for _ in pairs(roster) do
						n = n + 1
					end
					local secs = math.max(0, math.floor(os.clock() - (state.startedAt or os.clock())))
					local pTxt = pingText(ms, ClientState and ClientState.netLive, ClientState and ClientState.netRtt)
					local interpTxt = "-"
					pcall(function()
						interpTxt = interpText(ClientState and ClientState.interp)
					end)
					homeServer:SetDesc(string.format("Players %d  ·  Ping %s  ·  Jitter %s  ·  Interp %s  ·  FPS %s%s  ·  Boost used %s  ·  Running %dm %02ds", n, pTxt, jitter and (tostring(jitter) .. " ms") or "-", interpTxt, tostring(fps or 0), fpsMin and (" / " .. tostring(fpsMin)) or "", boostUsedTxt, secs // 60, secs % 60))
				end)
			end,
			setClock = function(txt)
				pcall(function()
					curClock = tostring(txt or "")
					refreshLive()
				end)
			end,
			setMutators = function(txt)
				pcall(function()
					local t = tostring(txt or "")
					mutPara:SetDesc(t ~= "" and t or "Standard rules")
				end)
			end,
			setFreeplay = function(txt)
				pcall(function()
					local t = tostring(txt or "")
					freePara:SetDesc(t ~= "" and t or "Not in freeplay")
				end)
			end,
			setGameSettings = function(txt)
				pcall(function()
					local t = tostring(txt or "")
					gameSetPara:SetDesc(t ~= "" and t or "No game settings yet")
				end)
			end,
			setRival = function(txt)
				pcall(function()
					rivalPara:SetDesc(tostring(txt or "-"))
				end)
			end,
			setCoach = function(txt)
				pcall(function()
					coachPara:SetDesc(tostring(txt or ""))
				end)
			end,
			setUpdate = function(ver)
				pcall(function()
					aboutPara:SetDesc("Free  ·  no key  ·  Update v" .. tostring(ver) .. " ready — reload the loader")
				end)
			end,
			setClip = function(txt)
				pcall(function()
					clipPara:SetDesc(tostring(txt or "-"))
				end)
			end,
			setReact = function(avg, last, log)
				pcall(function()
					reactPara:SetDesc(Stats.reactText(avg, last, log))
				end)
			end,
			setStall = function(chain, best, lastMs, feedback, total, perfect, offCenter)
				pcall(function()
					local c = tonumber(chain) or 0
					local b = tonumber(best) or 0
					local ms = tonumber(lastMs) or 0
					stallPara:SetTitle(string.format("Chain %d  ·  Best %d  ·  Last %s", c, b, ms > 0 and (tostring(math.floor(ms + 0.5)) .. " ms") or "- ms"))
					stallPara:SetDesc(string.format("TIMING  A ~0.2 s + LT\n%s\nTOTAL %d  ·  PERFECT %d  ·  OFF %d", tostring(feedback or ""), tonumber(total) or 0, tonumber(perfect) or 0, tonumber(offCenter) or 0))
				end)
			end,
			setShot = function(name, timing, keys, hint, feedback, hits, attempts, best, streak, on)
				pcall(function()
					local h = tonumber(hits) or 0
					local a = tonumber(attempts) or 0
					local b = tonumber(best) or 0
					local sk = tonumber(streak) or 0
					shotPara:SetTitle(tostring(name or "") .. (on and "" or "  (off)"))
					shotPara:SetDesc(string.format("TIMING  %s\nKEYS  %s\n%s\n%s", tostring(timing or "-"), tostring(keys or "-"), tostring(hint or ""), tostring(feedback or "")))
					local pct = a > 0 and math.floor(h / a * 100 + 0.5) or 0
					if pct > 100 then
						pct = 100
					end
					shotBar:SetTitle("Hit rate")
					shotBar:SetDesc(string.format("HITS %d / %d  ·  BEST x%d  ·  STREAK x%d", h, a, b, sk))
					shotBar:Set(pct)
				end)
			end,
			syncShot = function()
				pcall(function()
					if refreshers.shot then
						refreshers.shot()
					end
					refreshShotCatalog()
				end)
			end,
			setWarmup = function(labelText, summary)
				pcall(function()
					if labelText then
						warmPara:SetTitle("Warmup running")
						warmPara:SetDesc(tostring(labelText))
					else
						warmPara:SetTitle("Warmup")
						if summary and summary ~= "" then
							warmPara:SetDesc(tostring(summary))
						else
							warmPara:SetDesc("Pick one shot. The bot repeats it and gives live feedback. Progress is saved.")
						end
					end
				end)
			end,
			setRankGoal = function(goal, curLabel, curMmr, pct, text)
				pcall(function()
					local g = tostring(goal or "None")
					goalBar:SetTitle("Rank goal " .. string.upper(g))
					local f = math.clamp(tonumber(pct) or 0, 0, 1)
					goalBar:SetDesc(tostring(text or ""))
					goalBar:Set(math.floor(f * 100 + 0.5))
				end)
			end,
			playShot = playShot,
			setShotList = function(list)
				pcall(function()
					if type(list) == "table" then
						local parts = {}
						for i = 1, #list do
							local it = list[i]
							if it then
								parts[i] = tostring(it.name) .. " " .. tostring(tonumber(it.h) or 0) .. "/" .. tostring(tonumber(it.a) or 0)
							end
						end
						catalogPara:SetDesc(table.concat(parts, "  ·  "))
					end
				end)
			end,
			setHeat = function(heat)
				pcall(function()
					if type(heat) == "table" then
						local top = 1
						for i = 1, 6 do
							local v = tonumber(heat[i]) or 0
							if v > top then
								top = v
							end
						end
						local parts = {}
						for i = 1, 6 do
							local v = tonumber(heat[i]) or 0
							local n = math.floor(v / top * 5 + 0.5)
							if n < 0 then
								n = 0
							end
							parts[i] = "[" .. string.rep("#", n) .. string.rep(".", 5 - n) .. "]"
						end
						heatPara:SetDesc(table.concat(parts, " "))
					end
				end)
			end,
			setBoost = function(used, cur)
				pcall(function()
					if cur ~= nil and cur < 30 then
						boostUsedTxt = "LOW " .. tostring(math.floor(cur))
					else
						boostUsedTxt = tostring(math.floor(used or 0))
					end
				end)
			end,
			notify = function(text, good, silent)
				notify(text, good, silent)
			end,
			setQueueMode = function(v)
				pcall(function()
					syncQueueMode(v, true)
				end)
			end,
			setQueueStatus = function(txt)
				pcall(function()
					local t = tostring(txt or "")
					queueStatusPara:SetDesc(t)
					local hold = string.find(t, "AGENT HOLD ", 1, true) ~= nil
					local parts = queueStatusPara.ParagraphFrame and queueStatusPara.ParagraphFrame.UIElements
					if parts then
						if parts.Title then
							parts.Title.TextColor3 = hold and Color3.fromHex("#B06CFF") or TEXT
						end
						if parts.Desc then
							parts.Desc.TextColor3 = hold and Color3.fromHex("#B06CFF") or MUTED
						end
					end
					curQueue = string.match(t, "^[^\n]+") or ""
					refreshLive()
				end)
			end,
			updateProgress = function(pr, challenges, rewards, lastReward, st)
				pcall(function()
					refreshProgress(pr, challenges, rewards, lastReward, st)
				end)
			end,
			updateStats = function(info)
				pcall(function()
					if not (info and type(info.vals) == "table") then
						return
					end
					local v = info.vals
					local pct = tonumber(string.match(tostring(v[3] or ""), "(%d+)")) or 0
					local otTxt = Stats.otText(Stats.data.matches)
					winBar:SetTitle("Win rate")
					winBar:SetDesc(string.format("W %s  ·  L %s  ·  Streak %s  ·  Best %s  ·  Goals %s  ·  Saves %s  ·  Avg %s", tostring(v[1] or "0"), tostring(v[2] or "0"), tostring(v[4] or "0"), tostring(v[8] or "0"), tostring(v[5] or "0"), tostring(v[6] or "0"), tostring(v[7] or "0")) .. (otTxt ~= "" and ("  ·  " .. otTxt) or ""))
					winBar:Set(pct)
					local rankTxt = "Rank  " .. string.upper(tostring(info.rank or "-"))
					local rk = Stats.data.ranks
					if type(rk) == "table" and #rk >= 2 and tostring(rk[#rk].r) == tostring(info.rank) then
						rankTxt = rankTxt .. "  (was " .. string.upper(tostring(rk[#rk - 1].r)) .. ")"
					end
					rankPara:SetTitle(rankTxt)
					rankPara:SetDesc(tostring(info.all or ""))
					refreshLadder(info.rank)
					local clip = Stats.clipText()
					clipPara:SetDesc(clip and ("LAST  " .. clip) or "-")
					renderMatches(info.matches)
					refreshYou()
					modesPara:SetDesc(modesText(Stats.data.modes))
					actsPara:SetDesc(actsText(Stats.data.acts))
					aerialPara:SetDesc(Stats.aerialText(Stats.data.aerial))
					kickPara:SetDesc(Stats.kickText(Stats.data.kick, CONFIG.kickoff))
					pcall(function()
						kickDrop:SetDesc(Stats.kickAutoDesc(Stats.data.kick, CONFIG.kickoff))
					end)
					boostPara:SetDesc(Stats.boostText(Stats.data.boostLab))
					milestonePara:SetDesc(milestoneText(Stats.data.total) .. "\n" .. badgeText(Stats.data.modes, Stats.data.hatTrick) .. "\n" .. progressText(Stats.data.progress))
					badgePara:SetDesc(badgesDesc(Stats.data.progress, Stats.data.rankBadge))
					earnPara:SetDesc(earningsText(Stats.data.rewards, Stats.data.lastReward))
					refreshDaily()
					local seenL, statesL = 0, 0
					if Learn and Learn.count then
						seenL, statesL = Learn.count()
					end
					if Learn and Learn.summary then
						learnPara:SetDesc(Learn.summary())
					else
						learnPara:SetDesc(string.format("LEARNED %d of %d cells", seenL, statesL * 2))
					end
					if type(info.rankHist) == "string" then
						rankHistPara:SetDesc(info.rankHist)
					end
					if type(info.maps) == "string" then
						mapPara:SetDesc(info.maps)
					end
					lastSessPara:SetDesc(lastSessionText())
					sessionsPara:SetDesc(sessionsText(Stats.data.sessionList))
					state.miniWlTxt = tostring(v[1] or "0") .. "W " .. tostring(v[2] or "0") .. "L"
					local st = tonumber(v[4]) or 0
					state.miniStreakTxt = st > 0 and ("W" .. tostring(st)) or ""
					if not (CONFIG.tiltGuard and (state.tiltUntil or 0) > os.clock()) then
						miniWl.Text = state.miniWlTxt
						miniStreak.Text = state.miniStreakTxt
					end
				end)
			end,
			destroy = function()
				for _, c in ipairs(conns) do
					pcall(function()
						c:Disconnect()
					end)
				end
				conns = {}
				pcall(function()
					Window:Destroy()
				end)
				if miniGui and miniGui.Parent then
					miniGui:Destroy()
				end
			end,
		}
		pcall(function()
			UI.setStatus(state.status)
			UI.setAction(state.action)
			local rc = Stats.data.react
			if type(rc) == "table" then
				UI.setReact(rc.avg, rc.last, rc.log)
			end
			if state.stall then
				UI.setStall(state.stall.chain, state.stall.best, state.stall.lastMs, state.stall.feedback, state.stall.total, state.stall.perfect, state.stall.offCenter)
			end
			if state.shot then
				local sn = tostring(CONFIG.shot or SHOT_NAMES[1])
				if not SHOT_DEF[sn] then
					sn = SHOT_NAMES[1]
				end
				local def = SHOT_DEF[sn] or SHOTS[1]
				local rec = shotPeek(sn)
				UI.setShot(sn, def.timing, def.keys, def.hint, state.shot.feedback, rec.h or 0, rec.a or 0, rec.best or 0, state.shot.streak or 0, CONFIG.shotTrainer and true or false)
				local list = {}
				for i = 1, #SHOTS do
					local s = SHOTS[i]
					local r = shotPeek(s.name)
					list[i] = { name = s.name, a = r.a or 0, h = r.h or 0, b = r.best or 0 }
				end
				UI.setShotList(list)
			end
			refreshYou()
			refreshDaily()
			refreshProgress(Stats.data.progress, nil, Stats.data.rewards, Stats.data.lastReward, state)
			UI.setQueueStatus(queueStatusLine(ClientState.queue, 0, ClientState.population, CONFIG.queueMode, CONFIG.queueSize, CONFIG.queueType, Stats.data.waits))
			UI.setWarmup(nil, (state.warmup and state.warmup.summary) or "")
			UI.setRankGoal(CONFIG.rankGoal or "None", "-", nil, 0, "SET A GOAL IN QUEUE")
			renderMatches(Stats.recentMatches(Stats.data.matches, 6))
			refreshKeys()
			refreshLadder((rankInfo() or {}).label)
		end)
	end)
	if not ok then
		warn("[sidestrike-wraith] ui error: " .. tostring(err))
	end
end

-- ======================= hook Controls.sample =======================

local conns = { origSample = Controls.sample }

state.hook = function()
	local cmd = state.cmd
	local jp = cmd.jump
	local sf = cmd.sflip
	cmd.jump = false
	cmd.sflip = false
	return cmd.sx, cmd.sy, jp, cmd.jh, cmd.boost, cmd.roll, cmd.rroll, sf
end
Controls.sample = state.hook

-- ======================= lifecycle =======================

conns.stopped = false

stop = function()
	if conns.stopped then
		return
	end
	conns.stopped = true
	state.running = false
	pushCmd.neutral()
	pushCmd.mirror()
	if conns.conn then
		pcall(function()
			conns.conn:Disconnect()
		end)
		conns.conn = nil
	end
	if conns.fps then
		pcall(function()
			conns.fps:Disconnect()
		end)
		conns.fps = nil
	end
	for _, k in ipairs({ "fx", "forfeit", "notice", "announce", "cratePick", "partyInvite" }) do
		if offs[k] then
			pcall(offs[k])
			offs[k] = nil
		end
	end
	pcall(function()
		Controls.sample = conns.origSample
	end)
	if UI and UI.destroy then
		pcall(UI.destroy)
	end
	pcall(function()
		Stats.saveSession(state.session)
	end)
	pcall(Stats.save)
	pcall(function()
		local info = Stats.summary()
		print("[sidestrike-wraith] " .. tostring(info.all or ""))
	end)
	pcall(function()
		local ls = Stats.data.lastSession
		if type(ls) == "table" then
			print("[sidestrike-wraith] " .. sessionSummary({ stalls = ls.stalls, bestChain = ls.bestChain, goals = ls.goals, saves = ls.saves, shots = ls.shotList, xp = ls.xp, coins = ls.coins, passXp = ls.passXp, mvps = ls.mvps, w = ls.w, l = ls.l, kickW = ls.kickW, kickL = ls.kickL, assists = ls.assists, land = ls.land, down = ls.down, tilts = ls.tilts }, ls.mins))
		end
	end)
	pcall(function()
		print("[sidestrike-wraith] " .. diagText())
	end)
	genv.SidestrikeWraith = nil
end

toggleWarmup = function()
	if state.warmup and state.warmup.active then
		warmupStop(false)
	else
		warmupStart()
	end
end

genv.SidestrikeWraith = {
	version = VERSION,
	running = true,
	stop = stop,
	warmup = toggleWarmup,
	config = CONFIG,
	action = function()
		return state.action
	end,
	diag = function()
		return diagText()
	end,
}

pcall(makeUI)

-- update check: compare the repo version with this build
pcall(function()
	task.spawn(function()
		pcall(function()
			local raw = game:HttpGet("https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/main/version.txt?v=" .. tostring(math.floor(os.time())))
			if type(raw) == "string" then
				local remote = string.match(raw, "([0-9]+%.[0-9]+%.[0-9]+)")
				if remote and remote ~= VERSION then
					local function num(v)
						local a, b, c = string.match(v, "(%d+)%.(%d+)%.(%d+)")
						return (tonumber(a) or 0) * 10000 + (tonumber(b) or 0) * 100 + (tonumber(c) or 0)
					end
					if num(remote) > num(VERSION) then
						state.updateTo = remote
						if UI and UI.setUpdate then
							UI.setUpdate(remote)
						end
						if UI and UI.notify then
							UI.notify("UPDATE v" .. remote .. " READY", true)
						end
					end
				end
			end
		end)
	end)
end)

-- real FPS: count RenderStepped frames each second and keep the worst of
-- the last 5 seconds as the recent minimum
conns.fpsWin = { n = 0, t0 = 0, maxDt = 0 }
pcall(function()
	conns.fps = RunService.RenderStepped:Connect(function(dt)
		if not state.running then
			return
		end
		local nowT = os.clock()
		if conns.fpsWin.t0 == 0 then
			conns.fpsWin.t0 = nowT
			conns.fpsWin.n = 0
			conns.fpsWin.maxDt = 0
		end
		conns.fpsWin.n = conns.fpsWin.n + 1
		if dt and dt > conns.fpsWin.maxDt then
			conns.fpsWin.maxDt = dt
		end
		local el = nowT - conns.fpsWin.t0
		if el >= 1 then
			state.fps = math.floor(conns.fpsWin.n / el + 0.5)
			local worst = (conns.fpsWin.maxDt > 0) and math.floor(1 / conns.fpsWin.maxDt + 0.5) or state.fps
			state.fpsHist = state.fpsHist or {}
			table.insert(state.fpsHist, worst)
			while #state.fpsHist > 5 do
				table.remove(state.fpsHist, 1)
			end
			local mn = worst
			for i = 1, #state.fpsHist do
				if state.fpsHist[i] < mn then
					mn = state.fpsHist[i]
				end
			end
			state.fpsMin = mn
			conns.fpsWin.t0 = nowT
			conns.fpsWin.n = 0
			conns.fpsWin.maxDt = 0
		end
	end)
end)

conns.conn = RunService.Heartbeat:Connect(function()
	if not state.running then
		return
	end
	local ok, err = pcall(step)
	if not ok then
		pushCmd.neutral()
		local msg = tostring(err)
		if state.lastError ~= msg then
			state.lastError = msg
			state.lastErrorAt = os.clock()
			warn("[sidestrike-wraith] step error: " .. msg)
		end
	elseif state.lastError then
		state.lastError = nil
	end
end)

-- load the trained policy (bandit table) if the file has no brain yet
pcall(function()
	if HttpService and (type(Stats.data.brain) ~= "table" or next(Stats.data.brain) == nil) then
		local raw = game:HttpGet("https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/main/trained/policy.json?v=" .. tostring(math.floor(os.time())))
		if type(raw) == "string" and #raw > 10 then
			local dec = HttpService:JSONDecode(raw)
			if type(dec) == "table" and type(dec.brain) == "table" then
				Stats.data.brain = dec.brain
			end
		end
	end
end)

-- auto inject on teleport / server change
pcall(function()
	if type(queue_on_teleport) == "function" then
		queue_on_teleport('loadstring(game:HttpGet("https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/main/loader.luau"))()')
	end
end)
conns.jobId = game.JobId
task.spawn(function()
	while state.running do
		task.wait(1.5)
		pcall(function()
			if game.JobId ~= conns.jobId then
				conns.jobId = game.JobId
				if type(loadstring) == "function" then
					local src = game:HttpGet("https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/main/sidestrike.luau?v=" .. tostring(math.floor(os.time())))
					if type(src) == "string" and #src > 500 then
						local fn = loadstring(src, "sidestrike-wraith")
						if fn then
							stop()
							fn()
						end
					end
				end
			end
		end)
	end
end)

print("[sidestrike-wraith] loaded v" .. VERSION)
