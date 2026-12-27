--[[
	Sidestrike Wraith v4.35.0
	Free auto play bot for Sidestrike Soccer (Roblox).

	- Safe by default: only Auto Play and Auto Keeper are on.
	- Turn on AI Brain for the full plan search (aerials, stalls, pinches).
	- Reads the ball path with the game's own physics to predict the bounce.
	- Auto queue with mode, size and type (casual / ranked).
	- In-game panel with toggles, sliders, live action and smooth tweens.
	- Light on the CPU: throttled loop, cached calls, zero per-frame tweens.
]]

local VERSION = "4.35.0"

-- Defaults are safe: basic auto play only. Every advanced feature starts off
-- and the user turns it on by hand. Choices are saved to disk.
local CONFIG = {
	enabled = true,
	autoPlay = true,
	autoKeeper = true,
	aimPost = false,
	autoQueue = false,
	aiBrain = false,
	learn = false,
	humanizer = false,
	humanizerLevel = "normal",
	groundOnly = false,
	defenseOnly = false,
	reaction = 0.30,
	failRate = 0.20,
	precision = 0.85,
	mechLevel = 0,
	aggro = 0.5,
	rankPreset = "Safe",
	rankGoal = "None",
	sound = false,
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
	queueMode = "soccar",
	queueSize = 2,
	queueType = "casual",
}

local MODES = { "soccar", "hoops", "heatseeker", "volleyball", "snowday" }
local SIZES = { 1, 2, 3 }
local KEYS = { "LeftShift", "RightShift", "T", "F", "G", "H" }
local DRILLS = { "free", "aerial", "keeper", "stall", "attack", "defense" }
-- Rank names confirmed by Esteban from the Ranked 2v2 ladder:
-- Rush Legend 1700+, Apex III 1560-1699, Apex II 1440-1559, Apex I 1320-1439,
-- Hyperdrive III 1220-1319, Hyperdrive II 1120-1219. Lower tiers pending.
local RANKS = { "Safe", "Unranked", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend" }
local RANK_GOALS = { "None", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend" }
local LADDER = { "Unranked", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend" }
local RANK_MMR = { { "Rush Legend", 1700 }, { "Apex III", 1560 }, { "Apex II", 1440 }, { "Apex I", 1320 }, { "Hyperdrive III", 1220 }, { "Hyperdrive II", 1120 } }
local WARMUP_T_FREE = 45
local WARMUP_T_SHOTS = 60
local WARMUP_T_STALL = 45
local WARMUP_T_SHOT = 15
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
					if type(dec.daily) == "table" then
						Stats.data.daily = dec.daily
					end
					if type(dec.highlights) == "table" then
						Stats.data.highlights = dec.highlights
					end
					if type(dec.ranks) == "table" then
						Stats.data.ranks = dec.ranks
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
					if type(dec.lastWarmup) == "table" then
						Stats.data.lastWarmup = dec.lastWarmup
					end
					if type(dec.rankGoal) == "table" then
						Stats.data.rankGoal = dec.rankGoal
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
	local goals = (me and tonumber(me.goals)) or 0
	local saves = (me and tonumber(me.saves)) or 0
	local assists = (me and tonumber(me.assists)) or 0
	local points = (me and tonumber(me.points)) or 0
	local win = res.winner ~= nil and res.winner ~= 0 and res.winner == res.myTeam
	local lose = res.winner ~= nil and res.winner ~= 0 and res.winner ~= res.myTeam
	local mode = tostring(res.mode or session.mode or "soccar")
	local size = tonumber(res.teamSize or session.teamSize) or 2
	local typ = res.ranked and "ranked" or "casual"
	local key = mode .. ":" .. tostring(size) .. ":" .. typ
	if type(Stats.data.modes) ~= "table" then
		Stats.data.modes = {}
	end
	if type(Stats.data.modes[key]) ~= "table" then
		Stats.data.modes[key] = blankStats()
	end
	if win then
		Stats.sessionW = (Stats.sessionW or 0) + 1
	elseif lose then
		Stats.sessionL = (Stats.sessionL or 0) + 1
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
	Stats.addHighlight(win and "WIN" or (lose and "LOSS" or "DRAW"), tostring(myScore) .. "-" .. tostring(opScore), mode, "")
	Stats.save()
end

function Stats.reset()
	Stats.data.total = blankStats()
	Stats.data.modes = {}
	Stats.data.history = {}
	Stats.data.daily = nil
	Stats.data.brain = {}
	Stats.data.opp = {}
	Stats.data.highlights = {}
	Stats.data.ranks = {}
	Stats.data.arenas = {}
	Stats.data.react = nil
	Stats.save()
end

function Stats.summary()
	local t = Stats.data.total or blankStats()
	local mode = tostring(CONFIG.queueMode or "soccar")
	local size = tostring(CONFIG.queueSize or 2)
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
	local all = string.format("ALL %d games  %dW %dL  %d goals%s  |  S %dW %dL  |  LEARNED %d/%d%s", t.m or 0, t.w or 0, t.l or 0, t.g or 0, lastTxt, Stats.sessionW or 0, Stats.sessionL or 0, seenL, statesL * 2, todayTxt)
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
	return {
		vals = vals,
		line = line,
		all = all,
		rank = rk,
		hist = hist,
		maps = mapsTxt,
		rankHist = rankHist,
		sig = table.concat(vals, "|") .. "|" .. line .. "|" .. rk .. "|" .. all .. "|" .. table.concat(hist, ",") .. "|" .. mapsTxt .. "|" .. rankHist,
	}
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
}

local function humanizerParams()
	local lvl = CONFIG.humanizerLevel
	local jitter = 0.03
	local pauseMin, pauseMax = 28, 60
	local reactScale, errScale = 1.0, 1.0
	local stallDelay, stallMax = 0.04, 2
	if lvl == "high" then
		jitter = 0.045
		pauseMin, pauseMax = 14, 30
		reactScale, errScale = 1.1, 1.2
		stallDelay, stallMax = 0.02, 3
	elseif lvl == "low" then
		jitter = 0.018
		pauseMin, pauseMax = 60, 120
		reactScale, errScale = 0.9, 0.8
		stallDelay, stallMax = 0.06, 1
	end
	return {
		react = (CONFIG.reaction or 0.19) * reactScale,
		err = math.min(0.6, (CONFIG.failRate or 0.05) * errScale),
		pauseMin = pauseMin,
		pauseMax = pauseMax,
		jitter = jitter,
		stallDelay = stallDelay,
		stallMax = stallMax,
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
		-- reaction time is right skewed in real players: mostly near the base
		-- value, a little slower half the time, and an odd slow trial
		local d = hp.react + rand(-0.025, 0.05)
		if math.random() < 0.05 then
			d = d + rand(0.06, 0.12)
		end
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
	-- stick: tiny hand tremor only while the stick is in use
	if len(sx, sy) > 0.05 then
		sx = clamp(sx + rand(-hp.jitter, hp.jitter), -1, 1)
		sy = clamp(sy + rand(-hp.jitter, hp.jitter), -1, 1)
	end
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
	session = { stalls = 0, bestChain = 0, goals = 0, saves = 0, shots = {}, startedAt = os.clock() },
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
}

local pw = nil
local pwMut = nil

-- ======================= ball prediction =======================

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
	local g = w.arena.goals[idx]
	if not g then
		return nil
	end
	local x1, x2 = g.minX / 100, g.maxX / 100
	local y1, y2 = g.minZ / 100, g.maxZ / 100
	local sign = ((x1 + x2) < 0) and -1 or 1
	local line = sign == 1 and x1 or x2
	if w.arena.goalLine then
		line = w.arena.goalLine / 100
	end
	return { x1 = x1, x2 = x2, y1 = y1, y2 = y2, sign = sign, line = line }
end

local function pickTarget(w, slot, team, now)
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
		for i, car in ipairs(w.cars) do
			if i ~= slot and car.body.active then
				local info = roster[i]
				if info and info.team ~= team then
					local d = math.abs(car.body.x - line * (team == 1 and 1 or -1))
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
	bot.targetX = sign * (line + 1.0)
	bot.targetY = want + rand(-1.0, 1.0) * (1 - (CONFIG.precision or 1)) * 2.2
	bot.targetSetAt = now
end

-- ======================= plan search (utility) =======================

local function searchPlan(path, cx, cy, tx, ty, ownGoal, defending, opps, airBonus, groundBonus, allowAir, bounceBonus)
	local best, bestScore = nil, -1e9
	local stage, stageDef = nil, 1e9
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
				ax, ay = p.x - dx * 2.35, p.y - dy * 2.35
			end
			if ax > -24.5 and ax < 24.5 and ay > 0.4 and ay < 12 then
				local d = len(ax - cx, ay - cy)
				local est = aerial and (d / 15.5 + 0.35) or (d / 15.0 + 0.10)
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
-- jumpForceTime 0.25, boostForceScale 21.5, gravity 9.81 * 0.9.
local function jumpTimeForHeight(y)
	local carY = 0.9
	if y <= carY then
		return 0
	end
	local g = 9.81 * 0.9
	local t1 = 0.233
	local a1 = 24 + 21.5 - g
	local y1 = carY + 4 * t1 + 0.5 * a1 * t1 * t1
	local v1 = 4 + a1 * t1
	if y <= y1 then
		local disc = 16 + 2 * a1 * (y - carY)
		if disc < 0 then
			return nil
		end
		return (-4 + math.sqrt(disc)) / a1
	end
	local a2 = 21.5 - g
	local disc = v1 * v1 + 2 * a2 * (y - y1)
	if disc < 0 then
		return nil
	end
	return t1 + (-v1 + math.sqrt(disc)) / a2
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
		and st ~= nil
		and st.phase == "Play"
		and not ClientState.overlay
		and not ClientState.paused
		and w.cars[slot] ~= nil
	if not live then
		return nil, session
	end
	local roster = ClientState.roster or {}
	local info = roster[slot]
	local team = (info and info.team) or 1
	local myScore = (st and (team == 1 and st.s1 or st.s2)) or 0
	local opScore = (st and (team == 1 and st.s2 or st.s1)) or 0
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
		mode = session.mode or "soccar",
		session = session,
		now = now,
		scoreTxt = tostring(math.floor(tonumber(myScore) or 0)) .. " - " .. tostring(math.floor(tonumber(opScore) or 0)) .. clockTxt,
	}, session
end

-- ======================= brain / input =======================

local function dbOu(now)
	return now > bot.stallUntil
end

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
	{ name = "AERIAL", actions = { "AERIAL" }, timing = "jump at 0.72 s + boost", keys = "A + boost", hint = "jump, boost, flip into the ball" },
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
	local txt = string.format("SESSION  %dm  stalls %d (best chain x%d)  goals %d  saves %d  shots %d", tonumber(mins) or 0, tonumber(s.stalls) or 0, tonumber(s.bestChain) or 0, tonumber(s.goals) or 0, tonumber(s.saves) or 0, total)
	if #parts > 0 then
		txt = txt .. "  [" .. table.concat(parts, ", ") .. "]"
	end
	return txt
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

-- one line summary for the end of a warmup
local function warmupSummaryText(w, secs)
	w = w or {}
	local total = math.floor((tonumber(secs) or 0) + 0.5)
	return string.format("WARMUP DONE  %dm%02ds  shots %d/%d  goals %d  stalls %d (best chain x%d)", total // 60, total % 60, tonumber(w.hits) or 0, tonumber(w.attempts) or 0, tonumber(w.goals) or 0, tonumber(w.stalls) or 0, tonumber(w.stallBest) or 0)
end

-- current ranked entry from the game profile (label, mmr, games, placed).
-- The label can be a placements counter like "3/5", so try the game's own
-- rankLabel first and fall back to the MMR thresholds.
local function rankInfo()
	local out = { label = "-", mmr = nil, games = nil, placed = false, raw = "-" }
	pcall(function()
		local prof = ClientState.profile
		if prof and type(prof.ranked) == "table" then
			local mode = tostring(CONFIG.queueMode or "soccar")
			local size = tostring(CONFIG.queueSize or 2)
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
	end)
	local ri = rankInfo()
	add("rank label=" .. tostring(ri.label) .. " raw=" .. tostring(ri.raw) .. " mmr=" .. tostring(ri.mmr) .. " games=" .. tostring(ri.games) .. " placed=" .. tostring(ri.placed))
	add("rank goal " .. tostring(CONFIG.rankGoal or "None") .. "  jobs " .. tostring(Stats.data.sessions or 0))
	add("shots tracked " .. tostring(type(Stats.data.shots) == "table" and next(Stats.data.shots) ~= nil and "yes" or "no"))
	return table.concat(lines, "\n")
end

-- returns sx, sy, jp, jh, boost, roll, rroll, action, sflip
local function decide(now)
	local env, session = readEnv(now)
	if not env then
		if session == nil then
			state.status = (ClientState.queue ~= nil) and "QUEUE" or "LOBBY"
		elseif session.phase == "results" then
			state.status = "RESULTS"
		elseif session.phase == "match" then
			state.status = "MATCH"
		else
			state.status = "IDLE"
		end
		return 0, 0, false, false, false, false, false, "IDLE"
	end

	state.status = "MATCH  " .. tostring(env.scoreTxt or "")
	local w, slot, team, teamSize, mode = env.w, env.slot, env.team, env.teamSize, env.mode
	local me = w.cars[slot]
	local ball = w.ball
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
	end

	if now - bot.targetSetAt > 4.0 or bot.targetSetAt == 0 then
		pickTarget(w, slot, team, now)
	end

	bot.pathAge = bot.pathAge + 1
	if bot.pathAge >= (state.lowPower and 14 or 8) or not bot.path then
		bot.path = predictBall(w, bx, by, bvx, bvy, 156)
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
		bot.lastJumps = me.jumps or 0
		bot.lastDodges = me.dodges or 0
	end

	if state.hesitateUntil > now then
		return 0, 0, false, false, false, false, false, "PAUSE"
	end

	local ownGoal = goalShape(w, team)
	local oppGoal = goalShape(w, team == 1 and 2 or 1)
	local tx, ty = bot.targetX, bot.targetY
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
	local opps = {}
	local oppNearBall = false
	local roster0 = ClientState.roster or {}
	for i, car in ipairs(w.cars) do
		if i ~= slot and car.body.active then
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
		for i, car in ipairs(w.cars) do
			if i ~= slot and car.body.active then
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

		-- reset gained (dodge back after a flip, or jump back after a reset
		-- jump): count the stall and give the trainer feedback
		local gotReset = (bot.lastDodges == 0 and me.dodges > 0) or (bot.lastJumps == 0 and (me.jumps or 0) > 0)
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
		local shotReady = (not stallDrill) and (bot.stalls or 0) >= 1 and dBall < 3.2 and goalAlign > 0.5
		local stallEntry = me.dodges == 0 or (me.dodges > 0 and (bot.stalls or 0) >= 1) or stallDrill
		if stallShot and ((brainOn and mech >= 2) or stallDrill) and not bot.airReset and by > cy + 0.3 and dBall < 5.5 and dbOu(now) and (bot.stalls or 0) < stallMax and not (urgentStall and (bot.stalls or 0) >= 1) and not shotReady and stallEntry then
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
					local near = dBall < 3.3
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
				elseif dBall < 3.6 then
					action = "RESET"
					return (offX and realign or 0), 0, false, false, false, false, false, action
				end
			end
		end

		if now < bot.dashUntil and me.dodges > 0 and (now - bot.jumpT) > 0.08 and jumpGate(now, true) then
			bot.dashUntil = 0
			return bot.dashX, bot.dashY, true, false, true, false, false, "DASH"
		end

		local lead = 0.05 + clamp((state.lastPing or 0) / 2000, 0, 0.15)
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
			local ox, oy = ownGoal.line, (ownGoal.y1 + ownGoal.y2) / 2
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
		if d0 < 3.3 and nAlign > 0.5 then
			if d > 1e-3 then
				sx, sy = dx / d, dy / d
			end
		else
			sx, sy = steerBehind(cx, cy, bx, by, ux, uy)
		end
		local reserve = (d < 6) and 10 or 30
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
			if me.us == 1 and d0 < 3.2 and now - (bot.sflipAt or -99) > 0.12 then
				sf = true
				bot.sflipAt = now
			elseif me.us == -1 and d < 3.2 and canFlip and jumpGate(now, true) then
				jp = true
				if trainShot == "PURPLE SHOT" then
					sx, sy = 0, 0
					action = "PURPLE SHOT"
				else
					bot.flipped = true
					action = "WHITE SHOT"
				end
			end
		elseif me.us == -1 and d < 3.2 and canFlip and trainShot ~= "STALL TO GOLD" then
			if jumpGate(now, true) then
				jp = true
				sx, sy = 0, 0
				action = "PURPLE SHOT"
			end
		elseif d < 3.3 and canFlip then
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
		local gx = ownGoal and ((ownGoal.x1 + ownGoal.x2) / 2) or (-sign * 25.6)
		local gy = ownGoal and ((ownGoal.y1 + ownGoal.y2) / 2) or 12.8
		local hx = gx + sign * 3.5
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
		local jt = high and jumpTimeForHeight(cyCross) or nil
		if jt and bot.jumpT < 0 and crossT and crossT <= jt + 0.05 and dk < 14 and me.boost > 30 and jumpGate(now) then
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
		local boost = (high or dk > 4) and me.boost > 30
		return sxk, syk, jp, jh, boost, false, false, "KEEPER"
	end
	-- purple bounce: ball right above the car, jump with no stick to pop it up
	if brainOn and mech >= 1 and math.abs(bx - cx) < 1.6 and by > cy + 1.4 and by < cy + 4.5 and bot.jumpT < 0 and jumpGate(now) then
		bot.jumpT = now
		bot.flipped = false
		bot.airReset = false
		return 0, 0, true, false, false, false, false, "PURPLE BOUNCE"
	end
	local kickoff = math.abs(bx) < 0.9 and by < 2.6 and math.abs(bvx) < 0.4 and math.abs(bvy) < 0.4
	if kickoff and not bot.inKickoff then
		bot.inKickoff = true
		if shotTrainer and shotName == "GOLD KICKOFF" then
			bot.kickStrat = "GOLD"
		elseif shotTrainer and shotName == "FAKE KICKOFF" then
			bot.kickStrat = "FAKE"
		elseif mech >= 1 then
			local r = math.random()
			bot.kickStrat = (r < 0.55) and "FAKE" or "GOLD"
		else
			bot.kickStrat = "SIMPLE"
		end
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
		if bpw < 3.4 and bot.jumpT < 0 and (now - bot.flipShotAt) > 0.9 and jumpGate(now) then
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
		plan, stage = searchPlan(bot.path, cx, cy, tx, ty, ownGoal, defending, opps, airB, grB, allowAir, bounceB)
		if not plan and defending then
			plan, stage = searchPlan(bot.path, cx, cy, tx, ty, ownGoal, false, opps, airB, grB, allowAir, bounceB)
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
				if len(o.x - p.x, o.y - p.y) / 14.5 + 0.25 < p.t then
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
		boost = defending and d > 3.5 and me.boost > 30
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
			if p.t < 0.72 and bp < 9.0 and bot.jumpT < 0 and jumpGate(now) then
				jp = true
				bot.jumpT = now
				bot.flipped = false
				bot.airReset = false
				bot.stalls = 0
				jh = true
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
		elseif mech >= 1 and bp < (shotTrainer and shotName == "FLIP SHOT" and 3.2 or 2.8) and bot.jumpT < 0 and (now - bot.flipShotAt) > 1.0 and align > 0.5 and jumpGate(now) and not (shotTrainer and shotName == "DRIBBLE FLICK") then
			jp = true
			bot.jumpT = now
			bot.flipShotAt = now
			bot.flipped = false
			bot.airReset = false
			bot.stalls = 0
			jh = false
			action = "FLIP SHOT"
		elseif mech >= 1 and bp >= 2.8 and bp < 3.6 and (oppNearBall or (shotTrainer and shotName == "DRIBBLE FLICK")) and len(cvx, cvy) < 4 and bot.jumpT < 0 and (now - bot.flipShotAt) > 1.0 and align > 0.5 and jumpGate(now) then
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
		boost = defending and me.boost > 30
		if defending then
			action = "KEEPER"
		elseif teamSize > 1 and mateCloser then
			action = "SUPPORT"
		end
	end

	return sx, sy, jp, jh, boost, false, false, action
end


-- ======================= input bridge =======================

local remotes = ClientState.remotes

local function fire(name, arg)
	pcall(function()
		remotes.input:FireServer(name, arg)
	end)
end

local function pushCmd(sx, sy, jp, jh, boost, roll, rroll, sflip)
	local cmd = state.cmd
	cmd.sx = clamp(sx, -1, 1)
	cmd.sy = clamp(sy, -1, 1)
	cmd.jh = jh and true or false
	cmd.boost = boost and true or false
	cmd.roll = roll and true or false
	cmd.rroll = rroll and true or false
	if jp then
		cmd.jump = true
		fire("j", nil)
	end
	if sflip then
		cmd.sflip = true
		fire("sflip", nil)
	end
end

local function neutral()
	local cmd = state.cmd
	cmd.sx, cmd.sy = 0, 0
	cmd.jump, cmd.jh, cmd.boost = false, false, false
	cmd.roll, cmd.rroll, cmd.sflip = false, false, false
end

local function mirror()
	local cmd = state.cmd
	local sent = state.sent
	local qx = math.round(cmd.sx / 0.02) * 0.02
	local qy = math.round(cmd.sy / 0.02) * 0.02
	if qx ~= sent.sx or qy ~= sent.sy then
		sent.sx, sent.sy = qx, qy
		fire("s", { qx, qy })
	end
	if cmd.boost ~= sent.boost then
		sent.boost = cmd.boost
		fire("b", cmd.boost)
	end
	if cmd.jh ~= sent.jh then
		sent.jh = cmd.jh
		fire("jh", cmd.jh)
	end
	if cmd.roll ~= sent.roll then
		sent.roll = cmd.roll
		fire("roll", cmd.roll)
	end
	if cmd.rroll ~= sent.rroll then
		sent.rroll = cmd.rroll
		fire("rroll", cmd.rroll)
	end
end

-- ======================= auto queue =======================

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

local function manageQueue(now)
	if CONFIG.training then
		return
	end
	local session = ClientState.session
	if session == nil then
		if ClientState.queue ~= nil then
			state.queueTries = 0
			return
		end
		if now >= state.queueHoldUntil then
			state.queueTries = (state.queueTries or 0) + 1
			state.queueHoldUntil = now + math.min(30, 3 + state.queueTries * 2) + rand(0, 2)
			local size = CONFIG.queueSize
			local mode = CONFIG.queueMode
			pcall(function()
				if CONFIG.queueType == "ranked" then
					ClientState.act("playRanked", { sizes = { size }, mutators = (mode == "mutators") })
				else
					ClientState.act("playPublic", { size = size, mode = mode })
				end
			end)
		end
		return
	end
	state.queueTries = 0

	if session.phase == "results" and now >= state.resultsHoldUntil then
		state.resultsHoldUntil = now + rand(2.5, 5.5)
		local res = ClientState.results
		if res and res.matchServer then
			pcall(function()
				ClientState.act("nextMatch")
			end)
		elseif res and res.ranked then
			pcall(function()
				local arg = (res.mode == "mutators") and { mutators = true, sizes = {} } or (res.teamSize or CONFIG.queueSize)
				ClientState.act("playRanked", arg)
			end)
		else
			pcall(function()
				ClientState.act("playPublic", {
					size = (res and res.teamSize) or queueSize(session),
					mode = (res and res.mode) or queueMode(session),
				})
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
	wu.phaseEndsAt = now + WARMUP_T_FREE
	wu.shotIdx = 1
	wu.shot = WARMUP_LIST[1]
	wu.shotEndsAt = now + WARMUP_T_FREE + WARMUP_T_SHOT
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
			wu.shotEndsAt = now + WARMUP_T_SHOT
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
		wu.phaseEndsAt = wu.startedAt + WARMUP_T_FREE + WARMUP_T_SHOTS
		wu.shotIdx = 1
		wu.shot = WARMUP_LIST[1]
		wu.shotEndsAt = now + WARMUP_T_SHOT
		state.shot.active = false
		if UI and UI.notify then
			UI.notify("WARMUP  SHOTS", true)
		end
	elseif wu.phase == "shots" then
		wu.phase = "stall"
		wu.phaseIdx = 3
		wu.phaseEndsAt = wu.startedAt + WARMUP_T_FREE + WARMUP_T_SHOTS + WARMUP_T_STALL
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

local lastStepAt = 0
local STEP_EVERY = 1 / 30

local function step()
	local now = os.clock()
	if state.fps and state.fps > 0 and state.fps < 28 then
		state.lpCount = (state.lpCount or 0) + 1
	else
		state.lpCount = 0
	end
	state.lowPower = (state.lpCount or 0) >= 4
	local stepEvery = state.lowPower and (1 / 20) or STEP_EVERY
	if now - lastStepAt < stepEvery then
		return
	end
	lastStepAt = now

	warmupTick(now)

	if CONFIG.autoQueue and now - state.lastQueueCheck > 0.75 then
		state.lastQueueCheck = now
		pcall(manageQueue, now)
	end

	pcall(function()
		local session = ClientState.session
		local res = ClientState.results
		if session and session.phase == "results" and res then
			local before = Stats.lastResult
			Stats.record(res, session)
			if Stats.lastResult ~= before then
				local win = res.winner ~= nil and res.winner ~= 0 and res.winner == res.myTeam
				local lose = res.winner ~= nil and res.winner ~= 0 and res.winner ~= res.myTeam
				local draw = res.winner == 0
				local sc = ""
				if type(res.score) == "table" then
					sc = tostring(res.score[1] or 0) .. " - " .. tostring(res.score[2] or 0)
				end
				if UI and UI.notify then
					UI.notify((draw and "DRAW " or (win and "WIN " or "LOSS ")) .. sc, win)
				end
				-- coach: match report with detail and a tip
				local m = state.match
				if m and UI and UI.setCoach then
					local resTxt = draw and "D" or (win and "W" or "L")
					local tryRate = (m.aerials or 0) > 0 and ((m.aerialHits or 0) / (m.aerials or 1)) or 1
					local stalls = m.stalls or 0
					local bestChain = m.bestChain or 0
					local tip = "keep this preset"
					if (m.outOfPos or 0) > 4 then
						tip = "stay nearer your goal"
					elseif (m.aerials or 0) >= 3 and tryRate < 0.5 then
						tip = "skip aerials, play ground"
					elseif (m.offCenter or 0) >= 2 and (m.offCenter or 0) * 2 >= stalls then
						tip = "realign with a small boost before the next stall"
					elseif stalls >= 2 and bestChain >= 2 then
						tip = "nice stall chain, keep it"
					elseif stalls > 0 and bestChain < 2 then
						tip = "chain the stall: hold jump ~0.2 s then LT"
					elseif (m.shots or 0) >= 6 and (m.goals or 0) == 0 then
						tip = "try the Shot Trainer: pick one shot and repeat it"
					elseif (m.shots or 0) >= 4 and (m.goals or 0) >= 1 then
						tip = "shots are landing, keep mixing flip and gold"
					elseif (m.touches or 0) < 4 then
						tip = "run to the ball sooner"
					elseif (m.boost or 0) > 60 then
						tip = "save boost for shots"
					elseif (m.goals or 0) >= 2 then
						tip = "nice goals, keep going"
					end
					local stallTxt = stalls > 0 and string.format("  |  stalls %d (best x%d)", stalls, bestChain) or ""
					local txt = string.format("COACH %s %s  goals %d  saves %d  |  aerials %d/%d%s  |  shots %d  |  touches %d  |  out of pos %.0fs  |  boost %d\nTIP  %s", resTxt, sc, m.goals or 0, m.saves or 0, m.aerialHits or 0, m.aerials or 0, stallTxt, m.shots or 0, m.touches or 0, m.outOfPos or 0, math.floor(m.boost or 0), tip)
					UI.setCoach(txt)
					print("[sidestrike-wraith] " .. txt)
				end
				-- bad run: lower aggression and tell the user
				if lose then
					state.lossRun = (state.lossRun or 0) + 1
				elseif win then
					state.lossRun = 0
					state.badRunWarned = false
				end
				if (state.lossRun or 0) >= 4 and not state.badRunWarned then
					state.badRunWarned = true
					CONFIG.aggro = math.max(0.3, (CONFIG.aggro or 0.5) - 0.15)
					Stats.dirty = true
					if UI and UI.notify then
						UI.notify("BAD RUN: AGGRO DOWN", false)
					end
				end
			end
		end
	end)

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
					if rec then
						UI.setRival(string.format("RIVAL  %s  %d goals (%d high)", tostring(state.rivalName or "rival"), rec.g or 0, rec.high or 0))
					elseif rid then
						UI.setRival("RIVAL  " .. tostring(state.rivalName or "rival"))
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
				if UI.setClock then
					pcall(function()
						local st = ClientState.state
						local slot = ClientState.mySlot
						local roster = ClientState.roster or {}
						local info = slot and roster[slot]
						local team = (info and info.team) or 1
						if st then
							local my = (team == 1 and st.s1 or st.s2) or 0
							local op = (team == 1 and st.s2 or st.s1) or 0
							local rem = (type(st.clockEnd) == "number" and st.clockEnd > 0) and (st.clockEnd - workspace:GetServerTimeNow()) or (tonumber(st.clock) or 0)
							local secs = math.max(0, math.floor(rem))
							UI.setClock(string.format("%d - %d   %d:%02d", math.floor(my), math.floor(op), secs // 60, secs % 60))
						end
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
					UI.setPing(state.lastPing, state.fps, state.fpsMin)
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
						touched = len(meB.x - bb.x, meB.y - bb.y) < 3.2
					end
				end)
				hitNow = touched or goalNow == true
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
	elseif a == "AERIAL" or a == "FLY" or a == "STALL" or a == "RESET" or a == "LADDER STALL" or a == "360 STALL" or a == "GOLD SHOT" or a == "WHITE SHOT" or a == "PURPLE SHOT" or a == "PURPLE CATCH" or a == "GOLD KICKOFF" or a == "CEILING SHOT" or a == "CEILING PINCH" or a == "GROUND PINCH" or a == "BOUNCE SHOT" or a == "BACKBOARD" or a == "PANCAKE KICKOFF" or a == "DASH" then
		brainState = "AERIAL"
	end
	state.brainState = brainState

	-- coach: per match counters (reset when a new match starts)
	local sessionNow = ClientState.session
	if sessionNow and sessionNow.sid ~= state.matchSid then
		state.matchSid = sessionNow.sid
		state.match = { boost = 0, aerials = 0, aerialHits = 0, touches = 0, goals = 0, saves = 0, outOfPos = 0, stalls = 0, bestChain = 0, offCenter = 0, shots = 0, heat = { 0, 0, 0, 0, 0, 0 }, at = now }
		state.lastMyScore = nil
		state.lastMySaves = nil
		state.wasNearBall = false
	end
	if not state.match then
		state.match = { boost = 0, aerials = 0, aerialHits = 0, touches = 0, goals = 0, saves = 0, outOfPos = 0, stalls = 0, bestChain = 0, offCenter = 0, shots = 0, at = now }
	end
	if jp and action == "AERIAL" and state.brainState ~= "AERIAL" then
		state.match.aerials = (state.match.aerials or 0) + 1
	end

	-- opponent model: remember the last ball height and rival near ball
	pcall(function()
		local c = NetBridge.client
		local w = c and c.world
		if w then
			local bb = w.ball
			state.lastBallHigh = bb.y > 5.0
			local roster = ClientState.roster or {}
			local teamNow = 1
			local info = roster[ClientState.mySlot or 0]
			teamNow = (info and info.team) or 1
			local bestD, bestId, bestName = 1e9, nil, nil
			for i, car in ipairs(w.cars) do
				local inf = roster[i]
				if car.body.active and inf and inf.team ~= teamNow then
					local d = len(car.body.x - bb.x, car.body.y - bb.y)
					if d < bestD then
						bestD = d
						bestId = inf.userId or i
						bestName = inf.name or inf.displayName or inf.username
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
			local stn = ClientState.state
			local op = stn and ((teamNow == 1 and stn.s2 or stn.s1) or 0) or 0
			if state.lastOpScore and op > state.lastOpScore then
				local lp = state.lastPlayRec
				if lp and now - lp.at < 2.5 then
					Learn.record(lp.key, lp.action, -0.5)
					state.lastPlayRec = nil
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
			local carC = slotC and w.cars[slotC]
			if carC then
				local near = len(carC.body.x - bb.x, carC.body.y - bb.y) < 3.2
				if near and not state.wasNearBall then
					state.match.touches = (state.match.touches or 0) + 1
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
				if len(meB.x - bb.x, meB.y - bb.y) < 3.2 then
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
	-- 30% reserve, only in the air (aerial / keeper) and never when already
	-- flying fast at the ball
	local carNow, ballNow = nil, nil
	pcall(function()
		local c = NetBridge.client
		local slot = c and (c.slot or ClientState.mySlot)
		carNow = c and c.world and slot and c.world.cars[slot] or nil
		ballNow = c and c.world and c.world.ball or nil
	end)
	if carNow and (carNow.grounded or carNow.partial) then
		state.boostTokens = math.min(30, (state.boostTokens or 30) + 30 * (1 / 30))
	end
	if boost then
		local bval = (carNow and carNow.boost) or 0
		local allow = false
		if carNow and ballNow and (brainState == "AERIAL" or brainState == "KEEPER") and bval > 30 and (state.boostTokens or 0) >= 1.3 then
			if brainState == "KEEPER" then
				allow = true
			else
				local body = carNow.body
				local bb = ballNow
				local dx, dy = bb.x - body.x, bb.y - body.y
				local dl = len(dx, dy)
				if dl > 1e-3 then
					local closing = ((body.vx - bb.vx) * dx + (body.vy - bb.vy) * dy) / dl
					allow = closing < 14
				end
			end
		end
		if not allow then
			boost = false
		end
	end
	if boost then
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
	mirror()

	if action ~= state.dirtyAction then
		state.dirtyAction = action
		if UI and UI.setAction then
			UI.setAction(action)
		end
		if UI and UI.setPing then
			UI.setPing(state.lastPing, state.fps, state.fpsMin)
		end
	end
	if state.lastStatus ~= state.status then
		state.lastStatus = state.status
		if UI and UI.setStatus then
			UI.setStatus(state.status)
		end
	end
end

-- ======================= UI =======================

UI = nil

-- forward declaration: the panel buttons and the End key call stop()
local stop
local toggleWarmup

local function makeUI()
	if not Instance then
		return nil
	end
	local ok, err = pcall(function()
		local C = {
			ink = Color3.fromRGB(238, 243, 252),
			cream = Color3.fromRGB(6, 9, 18),
			paper = Color3.fromRGB(17, 26, 43),
			line = Color3.fromRGB(30, 43, 66),
			lime = Color3.fromRGB(201, 255, 61),
			pink = Color3.fromRGB(255, 91, 58),
			cyan = Color3.fromRGB(90, 215, 255),
			violet = Color3.fromRGB(143, 123, 255),
			dim = Color3.fromRGB(27, 38, 56),
			mint = Color3.fromRGB(60, 227, 160),
			muted = Color3.fromRGB(127, 140, 163),
			accent2 = Color3.fromRGB(155, 255, 92),
			glass = Color3.fromRGB(11, 18, 32),
			soft = Color3.fromRGB(214, 247, 168),
			gold = Color3.fromRGB(255, 200, 87),
			deep = Color3.fromRGB(8, 14, 26),
			onHero = Color3.fromRGB(8, 16, 26),
			teal = Color3.fromRGB(18, 165, 148),
		}
		local function pickFont(name, fb)
			local okf, f = pcall(function()
				return Enum.Font[name]
			end)
			if okf and f then
				return f
			end
			return fb
		end
		local fTitle = pickFont("GothamBlack", Enum.Font.GothamBold)
		local fUI = pickFont("GothamMedium", Enum.Font.GothamBold)
		local fMono = Enum.Font.Code
		local LOADER_LINE = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/main/loader.luau"))()'
		local REPO_LINK = "https://github.com/ezurinho/sidestrike-wraith"

		local gui = Instance.new("ScreenGui")
		gui.Name = "SidestrikeWraith"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 999
		gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

		local function new(class, parent, props)
			local inst = Instance.new(class)
			for k, v in pairs(props) do
				inst[k] = v
			end
			inst.Parent = parent
			return inst
		end

		local conns = {}
		local tweens = {}
		local function keep(c)
			table.insert(conns, c)
			return c
		end
		local resetClickAt = 0
		local function confirmReset(fn)
			local t = os.clock()
			if t - resetClickAt < 3 then
				resetClickAt = 0
				pcall(fn)
				if UI and UI.notify then
					UI.notify("STATS RESET", true)
				end
			else
				resetClickAt = t
				if UI and UI.notify then
					UI.notify("CLICK AGAIN TO RESET", false)
				end
			end
		end
		local function hover(btn, onCol, offCol, onBg, offBg)
			btn.MouseEnter:Connect(function()
				TweenService:Create(btn, TweenInfo.new(0.12), { TextColor3 = onCol, BackgroundTransparency = onBg }):Play()
			end)
			btn.MouseLeave:Connect(function()
				TweenService:Create(btn, TweenInfo.new(0.12), { TextColor3 = offCol, BackgroundTransparency = offBg }):Play()
			end)
		end

		local root = new("Frame", gui, {
			Name = "Root",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -18, 0, 18),
			Size = UDim2.new(0, 568, 0, 428),
			BackgroundTransparency = 1,
		})
		pcall(function()
			local vh = workspace.CurrentCamera.ViewportSize.Y
			local sc = Instance.new("UIScale")
			sc.Parent = root
			sc.Scale = clamp(vh / 640, 0.72, 1)
		end)

		-- soft shadow + glass window
		local shadow = new("Frame", root, {
			Position = UDim2.new(0, 10, 0, 12),
			Size = UDim2.new(1, -8, 1, -8),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		})
		new("UICorner", shadow, { CornerRadius = UDim.new(0, 18) })
		local panel = new("Frame", root, {
			Size = UDim2.new(1, -8, 1, -8),
			BackgroundColor3 = C.glass,
			BorderSizePixel = 0,
		})
		new("UICorner", panel, { CornerRadius = UDim.new(0, 18) })
		local panelGrad = Instance.new("UIGradient")
		panelGrad.Color = ColorSequence.new(Color3.fromRGB(19, 29, 48), Color3.fromRGB(8, 13, 24))
		panelGrad.Rotation = 90
		panelGrad.Parent = panel
		new("UIStroke", panel, { Color = C.line, Transparency = 0.15, Thickness = 1 })

		-- glowing top edge (slow shine, tween only)
		local edge = new("Frame", panel, {
			Position = UDim2.new(0.1, 0, 0, 0),
			Size = UDim2.new(0.8, 0, 0, 1),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BorderSizePixel = 0,
			ZIndex = 3,
		})
		local edgeGrad = Instance.new("UIGradient")
		edgeGrad.Color = ColorSequence.new(C.lime, C.cyan)
		edgeGrad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.05),
			NumberSequenceKeypoint.new(1, 1),
		})
		edgeGrad.Parent = edge
		pcall(function()
			local tw = TweenService:Create(edge, TweenInfo.new(3.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0.16, 0, 0, 0) })
			tw:Play()
			table.insert(tweens, tw)
		end)

		-- header bar
		local header = new("Frame", panel, {
			Position = UDim2.new(0, 0, 0, 0),
			Size = UDim2.new(1, 0, 0, 34),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		})
		local logo = new("Frame", header, {
			Position = UDim2.new(0, 12, 0, 7),
			Size = UDim2.new(0, 20, 0, 20),
			BackgroundColor3 = C.lime,
			BorderSizePixel = 0,
		})
		new("UICorner", logo, { CornerRadius = UDim.new(0, 7) })
		local logoGrad = Instance.new("UIGradient")
		logoGrad.Color = ColorSequence.new(C.lime, C.accent2)
		logoGrad.Rotation = 35
		logoGrad.Parent = logo
		new("TextLabel", logo, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "W",
			Font = fTitle,
			TextSize = 12,
			TextColor3 = C.onHero,
		})
		new("TextLabel", header, {
			Position = UDim2.new(0, 38, 0, 7),
			Size = UDim2.new(0, 150, 0, 20),
			BackgroundTransparency = 1,
			Text = "SIDESTRIKE WRAITH",
			Font = fTitle,
			TextSize = 11,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local pagePill = new("TextLabel", header, {
			Position = UDim2.new(0, 186, 0, 9),
			Size = UDim2.new(0, 76, 0, 16),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			Text = "HOME",
			Font = fTitle,
			TextSize = 9,
			TextColor3 = C.cyan,
		})
		new("UICorner", pagePill, { CornerRadius = UDim.new(1, 0) })
		new("UIStroke", pagePill, { Color = C.cyan, Transparency = 0.7, Thickness = 1 })
		local unload = new("TextButton", header, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -64, 0.5, 0),
			Size = UDim2.new(0, 60, 0, 20),
			BackgroundColor3 = C.lime,
			BorderSizePixel = 0,
			Text = "UNLOAD",
			Font = fUI,
			TextSize = 8,
			TextColor3 = C.onHero,
			AutoButtonColor = false,
		})
		new("UICorner", unload, { CornerRadius = UDim.new(0, 8) })
		local unloadGrad = Instance.new("UIGradient")
		unloadGrad.Color = ColorSequence.new(C.lime, C.accent2)
		unloadGrad.Rotation = 20
		unloadGrad.Parent = unload
		new("UIStroke", unload, { Color = C.lime, Transparency = 0.35, Thickness = 1.2 })
		unload.MouseButton1Click:Connect(function()
			pcall(function()
				stop()
			end)
		end)
		local close = new("TextButton", header, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 22, 0, 22),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Text = "×",
			Font = fUI,
			TextSize = 13,
			TextColor3 = C.muted,
			AutoButtonColor = false,
		})
		new("UICorner", close, { CornerRadius = UDim.new(0, 7) })
		new("UIStroke", close, { Color = C.line, Transparency = 0.3, Thickness = 1 })
		hover(close, C.ink, C.muted, 0, 0.2)
		local mini = new("TextButton", header, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -36, 0.5, 0),
			Size = UDim2.new(0, 22, 0, 22),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Text = "–",
			Font = fUI,
			TextSize = 13,
			TextColor3 = C.muted,
			AutoButtonColor = false,
		})
		new("UICorner", mini, { CornerRadius = UDim.new(0, 7) })
		new("UIStroke", mini, { Color = C.line, Transparency = 0.3, Thickness = 1 })
		hover(mini, C.ink, C.muted, 0, 0.2)
		new("Frame", header, {
			Position = UDim2.new(0, 0, 1, -1),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = C.line,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
		})

		-- icon sidebar
		local side = new("Frame", panel, {
			Position = UDim2.new(0, 0, 0, 34),
			Size = UDim2.new(0, 112, 1, -34),
			BackgroundColor3 = C.deep,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
		})
		new("UICorner", side, { CornerRadius = UDim.new(0, 14) })
		new("Frame", side, {
			Position = UDim2.new(0, 111, 0, 0),
			Size = UDim2.new(0, 1, 1, 0),
			BackgroundColor3 = C.line,
			BackgroundTransparency = 0.3,
			BorderSizePixel = 0,
		})
		local pageNames = { "HOME", "TOGGLES", "QUEUE", "TUNE", "TRAIN", "STATS", "ABOUT" }
		local pageLabels = { "Home", "Toggles", "Queue", "Tune", "Train", "Stats", "About" }
		local pageIcons = { "H", "T", "Q", "W", "D", "S", "A" }
		local pages = {}
		local navs = {}
		local activeTab = "HOME"
		local navY = 10
		for i, name in ipairs(pageNames) do
			if name == "STATS" then
				new("TextLabel", side, {
					Position = UDim2.new(0, 14, 0, navY + 4),
					Size = UDim2.new(1, -20, 0, 10),
					BackgroundTransparency = 1,
					Text = "This game",
					Font = fUI,
					TextSize = 7,
					TextColor3 = C.muted,
					TextXAlignment = Enum.TextXAlignment.Left,
				})
				navY = navY + 18
			end
			local b = new("TextButton", side, {
				Position = UDim2.new(0, 8, 0, navY),
				Size = UDim2.new(1, -16, 0, 28),
				BackgroundColor3 = C.paper,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Text = "",
				AutoButtonColor = false,
			})
			new("UICorner", b, { CornerRadius = UDim.new(0, 8) })
			local ic = new("Frame", b, {
				Position = UDim2.new(0, 6, 0.5, -9),
				Size = UDim2.new(0, 18, 0, 18),
				BackgroundColor3 = C.paper,
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
			})
			new("UICorner", ic, { CornerRadius = UDim.new(0, 5) })
			local icStroke = new("UIStroke", ic, { Color = C.line, Transparency = 0.4, Thickness = 1 })
			local icLbl = new("TextLabel", ic, {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = pageIcons[i],
				Font = fTitle,
				TextSize = 11,
				TextColor3 = C.muted,
			})
			local lbl = new("TextLabel", b, {
				Position = UDim2.new(0, 30, 0, 0),
				Size = UDim2.new(1, -32, 1, 0),
				BackgroundTransparency = 1,
				Text = pageLabels[i],
				Font = fUI,
				TextSize = 9,
				TextColor3 = C.muted,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			local bar = new("Frame", b, {
				Position = UDim2.new(0, 0, 0.5, -8),
				Size = UDim2.new(0, 3, 0, 16),
				BackgroundColor3 = C.lime,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			})
			new("UICorner", bar, { CornerRadius = UDim.new(1, 0) })
			navs[name] = { btn = b, icon = ic, iconStroke = icStroke, iconLbl = icLbl, lbl = lbl, bar = bar, y = navY }
			navY = navY + 32
		end
		local function keyShort(k)
			local s = string.upper(tostring(k or "RightShift"))
			if s == "RIGHTSHIFT" then
				return "RSHIFT"
			elseif s == "LEFTSHIFT" then
				return "LSHIFT"
			end
			return s
		end
		local sideHint = new("TextLabel", side, {
			Position = UDim2.new(0, 12, 1, -36),
			Size = UDim2.new(1, -20, 0, 30),
			BackgroundTransparency = 1,
			Text = "SIDESTRIKE SOCCER\nv" .. VERSION .. "  ·  " .. keyShort(CONFIG.keyHide) .. " HIDE",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Bottom,
		})
		for _, name in ipairs(pageNames) do
			pages[name] = new("Frame", panel, {
				Position = UDim2.new(0, 112, 0, 34),
				Size = UDim2.new(1, -112, 1, -34),
				BackgroundTransparency = 1,
				Visible = (name == activeTab),
			})
		end

		local setCollapsed
		local collapsed = false

		-- ===== HOME page =====
		local pH = pages["HOME"]
		local hero = new("Frame", pH, {
			Position = UDim2.new(0, 12, 0, 10),
			Size = UDim2.new(1, -24, 0, 86),
			BackgroundColor3 = C.lime,
			BorderSizePixel = 0,
		})
		new("UICorner", hero, { CornerRadius = UDim.new(0, 16) })
		local heroGrad = Instance.new("UIGradient")
		heroGrad.Color = ColorSequence.new(C.lime, C.accent2)
		heroGrad.Rotation = 25
		heroGrad.Parent = hero
		new("UIStroke", hero, { Color = C.ink, Transparency = 0.75, Thickness = 1 })
		local heroShade = new("Frame", hero, {
			Position = UDim2.new(0, 0, 0, 0),
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = C.deep,
			BackgroundTransparency = 0.86,
			BorderSizePixel = 0,
			ZIndex = 1,
		})
		new("UICorner", heroShade, { CornerRadius = UDim.new(0, 16) })
		local avatar = new("Frame", hero, {
			Position = UDim2.new(0, 14, 0, 20),
			Size = UDim2.new(0, 46, 0, 46),
			BackgroundColor3 = C.deep,
			BorderSizePixel = 0,
			ZIndex = 2,
		})
		new("UICorner", avatar, { CornerRadius = UDim.new(1, 0) })
		new("UIStroke", avatar, { Color = C.ink, Transparency = 0.55, Thickness = 1.5 })
		local pname = tostring(LocalPlayer.DisplayName or LocalPlayer.Name or "player")
		new("TextLabel", avatar, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = string.upper(string.sub(pname, 1, 1)),
			Font = fTitle,
			TextSize = 20,
			TextColor3 = C.lime,
			ZIndex = 3,
		})
		local greetLbl = new("TextLabel", hero, {
			Position = UDim2.new(0, 72, 0, 14),
			Size = UDim2.new(1, -250, 0, 22),
			BackgroundTransparency = 1,
			Text = "Hi, " .. pname,
			Font = fTitle,
			TextSize = 16,
			TextColor3 = C.onHero,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 2,
		})
		local subLbl = new("TextLabel", hero, {
			Position = UDim2.new(0, 72, 0, 38),
			Size = UDim2.new(1, -250, 0, 14),
			BackgroundTransparency = 1,
			Text = "Sidestrike Soccer  ·  LOBBY",
			Font = fUI,
			TextSize = 9,
			TextColor3 = C.onHero,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 2,
		})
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
		local cfgLbl = new("TextLabel", hero, {
			Position = UDim2.new(0, 72, 0, 56),
			Size = UDim2.new(0, 220, 0, 14),
			BackgroundTransparency = 1,
			Text = heroCfgText(),
			Font = fMono,
			TextSize = 8,
			TextColor3 = C.onHero,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 2,
		})
		local clockLbl = new("TextLabel", hero, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -14, 0, 12),
			Size = UDim2.new(0, 130, 0, 14),
			BackgroundTransparency = 1,
			Text = "",
			Font = fMono,
			TextSize = 9,
			TextColor3 = C.onHero,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 2,
		})
		local actionLbl = new("TextLabel", hero, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -14, 0, 28),
			Size = UDim2.new(0, 150, 0, 14),
			BackgroundTransparency = 1,
			Text = "IDLE",
			Font = fTitle,
			TextSize = 11,
			TextColor3 = C.onHero,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 2,
		})
		local function heroBtn(x, label, fn)
			local b = new("TextButton", hero, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, x, 0, 50),
				Size = UDim2.new(0, 88, 0, 24),
				BackgroundColor3 = C.deep,
				BackgroundTransparency = 0.05,
				BorderSizePixel = 0,
				Text = label,
				Font = fUI,
				TextSize = 9,
				TextColor3 = C.lime,
				AutoButtonColor = false,
				ZIndex = 2,
			})
			new("UICorner", b, { CornerRadius = UDim.new(1, 0) })
			new("UIStroke", b, { Color = C.ink, Transparency = 0.75, Thickness = 1 })
			b.MouseEnter:Connect(function()
				TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
			end)
			b.MouseLeave:Connect(function()
				TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.05 }):Play()
			end)
			b.MouseButton1Click:Connect(function()
				pcall(fn)
			end)
			return b
		end
		heroBtn(-14, "Copy loader", function()
			if type(setclipboard) == "function" then
				setclipboard(LOADER_LINE)
				UI.notify("LOADER COPIED", true)
			else
				UI.notify("NO CLIPBOARD", false)
			end
		end)
		heroBtn(-108, "GitHub", function()
			if type(setclipboard) == "function" then
				setclipboard(REPO_LINK)
				UI.notify("LINK COPIED", true)
			else
				UI.notify("NO CLIPBOARD", false)
			end
		end)

		local function dataCard(x, title)
			local card = new("Frame", pH, {
				Position = UDim2.new(0, x, 0, 106),
				Size = UDim2.new(0, 208, 0, 128),
				BackgroundColor3 = C.paper,
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
			})
			new("UICorner", card, { CornerRadius = UDim.new(0, 14) })
			new("UIStroke", card, { Color = C.line, Transparency = 0.2, Thickness = 1 })
			new("TextLabel", card, {
				Position = UDim2.new(0, 12, 0, 9),
				Size = UDim2.new(1, -24, 0, 14),
				BackgroundTransparency = 1,
				Text = string.upper(title),
				Font = fTitle,
				TextSize = 10,
				TextColor3 = C.cyan,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			return card
		end
		local function dataRow(card, i, label)
			local y = 30 + (i - 1) * 19
			new("TextLabel", card, {
				Position = UDim2.new(0, 12, 0, y),
				Size = UDim2.new(1, -100, 0, 14),
				BackgroundTransparency = 1,
				Text = label,
				Font = fUI,
				TextSize = 8,
				TextColor3 = C.muted,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			return new("TextLabel", card, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -12, 0, y),
				Size = UDim2.new(0, 90, 0, 14),
				BackgroundTransparency = 1,
				Text = "-",
				Font = fUI,
				TextSize = 8,
				TextColor3 = C.ink,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
		end
		local serverCard = dataCard(12, "Server")
		local srvPlayers = dataRow(serverCard, 1, "Players")
		local srvPing = dataRow(serverCard, 2, "Ping")
		local srvFps = dataRow(serverCard, 3, "FPS")
		local srvBoost = dataRow(serverCard, 4, "Boost used")
		local srvTime = dataRow(serverCard, 5, "Running for")
		local youCard = dataCard(228, "You")
		local youExec = dataRow(youCard, 1, "Executor")
		local youDev = dataRow(youCard, 2, "Device")
		local youVer = dataRow(youCard, 3, "Version")
		local youGames = dataRow(youCard, 4, "Matches")
		local youMode = dataRow(youCard, 5, "Mode")
		pcall(function()
			local ex = "Unknown"
			if type(identifyexecutor) == "function" then
				local okE, name = pcall(identifyexecutor)
				if okE and type(name) == "string" and #name > 0 then
					ex = name
				end
			end
			youExec.Text = ex
			local touch = UserInputService and UserInputService.TouchEnabled
			youDev.Text = touch and "Mobile" or "PC"
			youVer.Text = "v" .. VERSION
			youMode.Text = string.upper(tostring(CONFIG.queueMode or "soccar"))
		end)

		local qa = new("Frame", pH, {
			Position = UDim2.new(0, 12, 0, 242),
			Size = UDim2.new(0, 208, 0, 112),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
		})
		new("UICorner", qa, { CornerRadius = UDim.new(0, 14) })
		new("UIStroke", qa, { Color = C.line, Transparency = 0.2, Thickness = 1 })
		new("TextLabel", qa, {
			Position = UDim2.new(0, 12, 0, 9),
			Size = UDim2.new(1, -24, 0, 14),
			BackgroundTransparency = 1,
			Text = "QUICK ACTIONS",
			Font = fTitle,
			TextSize = 10,
			TextColor3 = C.cyan,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local function qaBtn(i, label, fn)
			local col = (i - 1) % 2
			local row = math.floor((i - 1) / 2)
			local b = new("TextButton", qa, {
				Position = UDim2.new(0, 12 + col * 96, 0, 30 + row * 36),
				Size = UDim2.new(0, 90, 0, 30),
				BackgroundColor3 = C.paper,
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
				Text = label,
				Font = fUI,
				TextSize = 8,
				TextColor3 = C.ink,
				AutoButtonColor = false,
			})
			new("UICorner", b, { CornerRadius = UDim.new(0, 8) })
			new("UIStroke", b, { Color = C.line, Transparency = 0.3, Thickness = 1 })
			b.MouseEnter:Connect(function()
				TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
			end)
			b.MouseLeave:Connect(function()
				TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.2 }):Play()
			end)
			b.MouseButton1Click:Connect(function()
				pcall(fn)
			end)
			return b
		end
		qaBtn(1, "Copy loader", function()
			if type(setclipboard) == "function" then
				setclipboard(LOADER_LINE)
				UI.notify("LOADER COPIED", true)
			else
				UI.notify("NO CLIPBOARD", false)
			end
		end)
		qaBtn(2, "Hide panel", function()
			if setCollapsed then
				setCollapsed(true)
			end
		end)
		qaBtn(3, "Reset stats", function()
			confirmReset(Stats.reset)
		end)
		qaBtn(4, "Unload", function()
			stop()
		end)

		local modesCard = new("Frame", pH, {
			Position = UDim2.new(0, 228, 0, 242),
			Size = UDim2.new(0, 208, 0, 112),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
		})
		new("UICorner", modesCard, { CornerRadius = UDim.new(0, 14) })
		new("UIStroke", modesCard, { Color = C.line, Transparency = 0.2, Thickness = 1 })
		new("TextLabel", modesCard, {
			Position = UDim2.new(0, 12, 0, 9),
			Size = UDim2.new(1, -24, 0, 14),
			BackgroundTransparency = 1,
			Text = "MODES WE SUPPORT",
			Font = fTitle,
			TextSize = 10,
			TextColor3 = C.cyan,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local modeColors = {
			soccar = Color3.fromRGB(201, 255, 61),
			hoops = Color3.fromRGB(255, 143, 66),
			heatseeker = Color3.fromRGB(90, 215, 255),
			volleyball = Color3.fromRGB(60, 227, 160),
			snowday = Color3.fromRGB(143, 123, 255),
		}
		local modeTiles = {}
		local function refreshModeTiles()
			for k, t in pairs(modeTiles) do
				t.lbl.TextColor3 = (k == CONFIG.queueMode) and C.ink or C.muted
				t.stroke.Color = (k == CONFIG.queueMode) and (modeColors[k] or C.lime) or C.line
				t.stroke.Transparency = (k == CONFIG.queueMode) and 0.2 or 0.9
			end
		end
		for i, m in ipairs(MODES) do
			local tx = 12 + ((i - 1) % 4) * 47
			local ty = 30 + math.floor((i - 1) / 4) * 40
			local tile = new("TextButton", modesCard, {
				Position = UDim2.new(0, tx, 0, ty),
				Size = UDim2.new(0, 40, 0, 28),
				BackgroundColor3 = modeColors[m] or C.dim,
				BorderSizePixel = 0,
				Text = string.sub(string.upper(m), 1, 3),
				Font = fTitle,
				TextSize = 11,
				TextColor3 = Color3.fromRGB(255, 255, 255),
				AutoButtonColor = false,
			})
			new("UICorner", tile, { CornerRadius = UDim.new(0, 7) })
			local tg = Instance.new("UIGradient")
			tg.Color = ColorSequence.new(modeColors[m] or C.dim, Color3.fromRGB(255, 255, 255))
			tg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 0.75) })
			tg.Rotation = 30
			tg.Parent = tile
			local tl = new("TextLabel", modesCard, {
				Position = UDim2.new(0, tx - 4, 0, ty + 29),
				Size = UDim2.new(0, 48, 0, 10),
				BackgroundTransparency = 1,
				Text = m,
				Font = fUI,
				TextSize = 6,
				TextColor3 = C.muted,
			})
			local stroke = new("UIStroke", tile, { Color = C.line, Transparency = 0.4, Thickness = 1.2 })
			modeTiles[m] = { tile = tile, lbl = tl, stroke = stroke }
			tile.MouseButton1Click:Connect(function()
				CONFIG.queueMode = m
				youMode.Text = string.upper(m)
				refreshModeTiles()
				if refreshers.queueMode then
					refreshers.queueMode()
				end
				pcall(Stats.save)
				UI.notify("MODE " .. string.upper(m), true)
			end)
		end
		refreshModeTiles()
		local fpsLbl = new("TextLabel", pH, {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -12, 1, -4),
			Size = UDim2.new(0, 160, 0, 12),
			BackgroundTransparency = 1,
			Text = "",
			Font = fMono,
			TextSize = 8,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Right,
		})

		-- ===== shared rows =====
		local toggles = {}
		local sliders = {}
		local refreshers = {}
		local function newRow(parent, x, y, w)
			local row = new("Frame", parent, {
				Position = UDim2.new(0, x, 0, y),
				Size = UDim2.new(0, w, 0, 30),
				BackgroundColor3 = C.paper,
				BackgroundTransparency = 0.25,
				BorderSizePixel = 0,
			})
			new("UICorner", row, { CornerRadius = UDim.new(0, 12) })
			local rowStroke = new("UIStroke", row, { Color = C.line, Transparency = 0.25, Thickness = 1 })
			local sweep = new("Frame", row, {
				Position = UDim2.new(0, 0, 0, 0),
				Size = UDim2.new(0, 0, 1, 0),
				BackgroundColor3 = C.lime,
				BackgroundTransparency = 0.9,
				BorderSizePixel = 0,
				ZIndex = 1,
			})
			new("UICorner", sweep, { CornerRadius = UDim.new(0, 12) })
			row.MouseEnter:Connect(function()
				TweenService:Create(row, TweenInfo.new(0.18), { BackgroundTransparency = 0.1 }):Play()
				TweenService:Create(rowStroke, TweenInfo.new(0.18), { Color = C.lime, Transparency = 0.55 }):Play()
				TweenService:Create(sweep, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(0.6, 0, 1, 0) }):Play()
			end)
			row.MouseLeave:Connect(function()
				TweenService:Create(row, TweenInfo.new(0.2), { BackgroundTransparency = 0.25 }):Play()
				TweenService:Create(rowStroke, TweenInfo.new(0.2), { Color = C.line, Transparency = 0.25 }):Play()
				TweenService:Create(sweep, TweenInfo.new(0.25), { Size = UDim2.new(0, 0, 1, 0) }):Play()
			end)
			return row
		end
		local function addToggle(parent, x, y, w, key, label)
			local row = newRow(parent, x, y, w)
			new("TextLabel", row, {
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(1, -70, 1, 0),
				BackgroundTransparency = 1,
				Text = label,
				Font = fUI,
				TextSize = 10,
				TextColor3 = C.ink,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 2,
			})
			local track = new("Frame", row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0),
				Size = UDim2.new(0, 42, 0, 22),
				BackgroundColor3 = C.dim,
				BorderSizePixel = 0,
				ZIndex = 2,
			})
			new("UICorner", track, { CornerRadius = UDim.new(1, 0) })
			local trackStroke = new("UIStroke", track, { Color = C.line, Transparency = 0.4, Thickness = 1 })
			local trackGrad = Instance.new("UIGradient")
			trackGrad.Color = ColorSequence.new(C.lime, C.accent2)
			trackGrad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 1) })
			trackGrad.Parent = track
			local knob = new("Frame", track, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 2, 0.5, 0),
				Size = UDim2.new(0, 18, 0, 18),
				BackgroundColor3 = Color3.fromRGB(91, 96, 112),
				BorderSizePixel = 0,
				ZIndex = 3,
			})
			new("UICorner", knob, { CornerRadius = UDim.new(1, 0) })
			local knobStroke = new("UIStroke", knob, { Color = C.line, Transparency = 0.5, Thickness = 1 })
			local function refresh(anim)
				local on = CONFIG[key] == true
				local pos = on and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
				local col = on and C.lime or C.dim
				local knobCol = on and C.onHero or Color3.fromRGB(91, 96, 112)
				local strokeCol = on and C.lime or C.line
				local strokeTr = on and 0.25 or 0.4
				local gradTr = on and 0.1 or 1
				local gradSeq = NumberSequence.new({ NumberSequenceKeypoint.new(0, gradTr), NumberSequenceKeypoint.new(1, gradTr) })
				if anim then
					knob.Size = UDim2.new(0, 24, 0, 18)
					TweenService:Create(knob, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = pos, Size = UDim2.new(0, 18, 0, 18), BackgroundColor3 = knobCol }):Play()
					TweenService:Create(track, TweenInfo.new(0.18), { BackgroundColor3 = col }):Play()
					TweenService:Create(trackStroke, TweenInfo.new(0.18), { Color = strokeCol, Transparency = strokeTr }):Play()
					TweenService:Create(knobStroke, TweenInfo.new(0.18), { Color = strokeCol, Transparency = strokeTr }):Play()
					TweenService:Create(trackGrad, TweenInfo.new(0.18), { Transparency = gradSeq }):Play()
				else
					knob.Position = pos
					knob.BackgroundColor3 = knobCol
					track.BackgroundColor3 = col
					trackStroke.Color = strokeCol
					trackStroke.Transparency = strokeTr
					knobStroke.Color = strokeCol
					knobStroke.Transparency = strokeTr
					trackGrad.Transparency = gradSeq
				end
				if (key == "aiBrain" or key == "autoKeeper" or key == "humanizer" or key == "shotTrainer") and cfgLbl then
					cfgLbl.Text = heroCfgText()
				end
			end
			track.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					CONFIG[key] = not CONFIG[key]
					if key == "shotTrainer" and CONFIG.shotTrainer then
						CONFIG.training = false
						if toggles.training then
							toggles.training(true)
						end
					elseif key == "training" and CONFIG.training then
						CONFIG.shotTrainer = false
						if toggles.shotTrainer then
							toggles.shotTrainer(true)
						end
					end
					refresh(true)
					pcall(Stats.save)
				end
			end)
			refresh(false)
			toggles[key] = refresh
		end
		local function addSelector(parent, x, y, w, label, values, key, display, onChange)
			local row = newRow(parent, x, y, w)
			new("TextLabel", row, {
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(1, -150, 1, 0),
				BackgroundTransparency = 1,
				Text = label,
				Font = fUI,
				TextSize = 10,
				TextColor3 = C.ink,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 2,
			})
			local val = new("TextLabel", row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -64, 0.5, 0),
				Size = UDim2.new(0, 110, 0, 20),
				BackgroundTransparency = 1,
				Text = "",
				Font = fUI,
				TextSize = 10,
				TextColor3 = C.ink,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 2,
			})
			local function mk(txt, off)
				local b = new("TextButton", row, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, off, 0.5, 0),
					Size = UDim2.new(0, 22, 0, 22),
					BackgroundColor3 = C.paper,
					BackgroundTransparency = 0.2,
					BorderSizePixel = 0,
					Text = txt,
					Font = fUI,
					TextSize = 12,
					TextColor3 = C.muted,
					AutoButtonColor = false,
					ZIndex = 2,
				})
				new("UICorner", b, { CornerRadius = UDim.new(0, 8) })
				new("UIStroke", b, { Color = C.line, Transparency = 0.3, Thickness = 1 })
				hover(b, C.lime, C.muted, 0, 0.2)
				return b
			end
			local left = mk("<", -36)
			local right = mk(">", -8)
			local function show()
				local cur = CONFIG[key]
				val.Text = display and display(cur) or tostring(cur)
			end
			local function move(dir)
				local cur = CONFIG[key]
				local idx = 1
				for k, v in ipairs(values) do
					if v == cur then
						idx = k
					end
				end
				idx = ((idx - 1 + dir) % #values) + 1
				CONFIG[key] = values[idx]
				show()
				if onChange then
					onChange(values[idx])
				end
				pcall(Stats.save)
			end
			left.MouseButton1Click:Connect(function()
				move(-1)
			end)
			right.MouseButton1Click:Connect(function()
				move(1)
			end)
			show()
			refreshers[key] = show
		end
		local function addSliderUI(parent, x, y, w, label, key, minV, maxV, fmt)
			local row = newRow(parent, x, y, w)
			new("TextLabel", row, {
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(0, 110, 1, 0),
				BackgroundTransparency = 1,
				Text = label,
				Font = fUI,
				TextSize = 10,
				TextColor3 = C.ink,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 2,
			})
			local val = new("TextLabel", row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 50, 0, 18),
				BackgroundTransparency = 1,
				Text = "",
				Font = fMono,
				TextSize = 9,
				TextColor3 = C.ink,
				TextXAlignment = Enum.TextXAlignment.Right,
				ZIndex = 2,
			})
			local track = new("Frame", row, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 124, 0.5, 0),
				Size = UDim2.new(1, -190, 0, 6),
				BackgroundColor3 = C.dim,
				BorderSizePixel = 0,
				ZIndex = 2,
			})
			new("UICorner", track, { CornerRadius = UDim.new(1, 0) })
			new("UIStroke", track, { Color = C.line, Transparency = 0.4, Thickness = 1 })
			local fill = new("Frame", track, {
				Size = UDim2.new(0.5, 0, 1, 0),
				BackgroundColor3 = C.lime,
				BorderSizePixel = 0,
			})
			new("UICorner", fill, { CornerRadius = UDim.new(1, 0) })
			local fillGrad = Instance.new("UIGradient")
			fillGrad.Color = ColorSequence.new(C.lime, C.accent2)
			fillGrad.Parent = fill
			local knob = new("Frame", track, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				Size = UDim2.new(0, 14, 0, 14),
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BorderSizePixel = 0,
				ZIndex = 3,
			})
			new("UICorner", knob, { CornerRadius = UDim.new(1, 0) })
			new("UIStroke", knob, { Color = C.lime, Transparency = 0.25, Thickness = 2 })
			local dragging = false
			local function apply(v)
				v = clamp(v, minV, maxV)
				CONFIG[key] = v
				local frac = (v - minV) / (maxV - minV)
				fill.Size = UDim2.new(frac, 0, 1, 0)
				knob.Position = UDim2.new(frac, 0, 0.5, 0)
				val.Text = fmt(v)
			end
			local function fromX(x)
				local ax = track.AbsolutePosition.X
				local wpx = track.AbsoluteSize.X
				if wpx > 0 then
					apply(minV + clamp((x - ax) / wpx, 0, 1) * (maxV - minV))
				end
			end
			track.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					TweenService:Create(knob, TweenInfo.new(0.12), { Size = UDim2.new(0, 18, 0, 18) }):Play()
					fromX(input.Position.X)
				end
			end)
			keep(UserInputService.InputChanged:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					fromX(input.Position.X)
				end
			end))
			keep(UserInputService.InputEnded:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
					dragging = false
					pcall(Stats.save)
					TweenService:Create(knob, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(0, 14, 0, 14) }):Play()
				end
			end))
			apply(CONFIG[key])
			sliders[key] = apply
		end
		local function addButton(parent, x, y, w, label, accent, fn)
			local b = new("TextButton", parent, {
				Position = UDim2.new(0, x, 0, y),
				Size = UDim2.new(0, w, 0, 28),
				BackgroundColor3 = C.paper,
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
				Text = label,
				Font = fUI,
				TextSize = 9,
				TextColor3 = accent or C.ink,
				AutoButtonColor = false,
			})
			new("UICorner", b, { CornerRadius = UDim.new(0, 8) })
			new("UIStroke", b, { Color = accent or C.line, Transparency = 0.45, Thickness = 1 })
			b.MouseEnter:Connect(function()
				TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
			end)
			b.MouseLeave:Connect(function()
				TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.2 }):Play()
			end)
			b.MouseButton1Click:Connect(function()
				pcall(fn)
			end)
			return b
		end

		-- ===== TOGGLES page =====
		local pTg = pages["TOGGLES"]
		local toggleDefs = {
			{ "autoPlay", "Auto Play" }, { "autoKeeper", "Auto Keeper" },
			{ "aiBrain", "AI Brain" }, { "aimPost", "Aim At Post" },
			{ "learn", "Learning" }, { "humanizer", "Humanizer" },
			{ "groundOnly", "Ground Only" }, { "defenseOnly", "Defense Only" },
			{ "sound", "Sounds" }, { "training", "Training" },
			{ "shotAutoNext", "Shot Auto Next" },
		}
		for i, d in ipairs(toggleDefs) do
			local col = (i - 1) % 2
			local row = math.floor((i - 1) / 2)
			addToggle(pTg, 12 + col * 212, 10 + row * 36, 200, d[1], d[2])
		end
		new("TextLabel", pTg, {
			Position = UDim2.new(0, 14, 0, 230),
			Size = UDim2.new(1, -28, 0, 44),
			BackgroundTransparency = 1,
			Text = "Safe defaults: only Auto Play and Auto Keeper are on. Turn on what you want; your choices are saved to disk. Shot Auto Next moves to the next shot after 3 hits in a row.",
			Font = fUI,
			TextSize = 8,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})

		-- ===== QUEUE page =====
		local pQ = pages["QUEUE"]
		addToggle(pQ, 12, 10, 424, "autoQueue", "Auto Queue")
		addSelector(pQ, 12, 46, 424, "Mode", MODES, "queueMode", function(v)
			return string.upper(v)
		end, function(v)
			youMode.Text = string.upper(v)
			refreshModeTiles()
		end)
		addSelector(pQ, 12, 82, 424, "Team Size", SIZES, "queueSize")
		addSelector(pQ, 12, 118, 424, "Type", { "casual", "ranked" }, "queueType", function(v)
			return string.upper(v)
		end)
		addSelector(pQ, 12, 154, 424, "Legit Level", { "low", "normal", "high" }, "humanizerLevel", function(v)
			return string.upper(v)
		end, function(v)
			if cfgLbl then
				cfgLbl.Text = heroCfgText()
			end
		end)
		addSelector(pQ, 12, 190, 424, "Rank Preset", RANKS, "rankPreset", function(v)
			return string.upper(v)
		end, function(v)
			applyRankPreset(v)
			for _, fn in pairs(toggles) do
				fn(true)
			end
			for k, fn in pairs(sliders) do
				fn(CONFIG[k])
			end
		end)
		addSelector(pQ, 12, 226, 424, "Profile", { "Safe", "Aggro", "Defense", "Farm" }, "profile", function(v)
			return string.upper(v)
		end, function(v)
			applyProfile(v)
			for _, fn in pairs(toggles) do
				fn(true)
			end
			for k, fn in pairs(sliders) do
				fn(CONFIG[k])
			end
			pcall(Stats.save)
		end)
		addSelector(pQ, 12, 262, 424, "Rank Goal", RANK_GOALS, "rankGoal", function(v)
			return string.upper(v)
		end, function(v)
			local rg = type(Stats.data.rankGoal) == "table" and Stats.data.rankGoal or {}
			local ri = rankInfo()
			rg.rank = v
			rg.startRank = ri.label
			rg.startMmr = ri.mmr
			rg.setAt = os.time()
			Stats.data.rankGoal = rg
			Stats.dirty = true
			pcall(Stats.save)
			if UI and UI.notify then
				UI.notify(v == "None" and "RANK GOAL OFF" or ("RANK GOAL  " .. string.upper(v)), true)
			end
		end)

		-- ===== TUNE page =====
		local pTu = pages["TUNE"]
		addSliderUI(pTu, 12, 10, 424, "Stick Power", "stickPower", 0.4, 1, function(v)
			return tostring(math.floor(v * 100 + 0.5)) .. "%"
		end)
		addSliderUI(pTu, 12, 46, 424, "Stick Speed", "stickSpeed", 0.2, 1, function(v)
			return tostring(math.floor(v * 100 + 0.5)) .. "%"
		end)
		addSelector(pTu, 12, 82, 424, "Key Auto Play", KEYS, "keyAutoPlay", function(v)
			return string.upper(v)
		end, function(v)
			if CONFIG.keyHide == v then
				CONFIG.keyHide = (v == "LeftShift") and "RightShift" or "LeftShift"
			end
			sideHint.Text = "Sidestrike Soccer\nv" .. VERSION .. "  |  " .. keyShort(CONFIG.keyHide) .. " to hide"
		end)
		addSelector(pTu, 12, 118, 424, "Key Hide", KEYS, "keyHide", function(v)
			return string.upper(v)
		end, function(v)
			if CONFIG.keyAutoPlay == v then
				CONFIG.keyAutoPlay = (v == "LeftShift") and "RightShift" or "LeftShift"
			end
			sideHint.Text = "Sidestrike Soccer\nv" .. VERSION .. "  |  " .. keyShort(CONFIG.keyHide) .. " to hide"
		end)
		addSelector(pTu, 12, 154, 424, "Drill", DRILLS, "drill", function(v)
			return string.upper(v)
		end)
		addButton(pTu, 12, 194, 208, "EXPORT MODEL", C.cyan, function()
			if not HttpService then
				UI.notify("NO HTTP", false)
				return
			end
			local txt = HttpService:JSONEncode({ v = 1, brain = Stats.data.brain or {}, opp = Stats.data.opp or {} })
			if type(setclipboard) == "function" then
				setclipboard(txt)
				UI.notify("MODEL COPIED", true)
			else
				UI.notify("NO CLIPBOARD", false)
			end
		end)
		addButton(pTu, 228, 194, 208, "IMPORT MODEL", C.cyan, function()
			if type(getclipboard) ~= "function" then
				UI.notify("NO CLIPBOARD", false)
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
				UI.notify("MODEL LOADED", true)
			else
				UI.notify("BAD MODEL", false)
			end
		end)
		new("TextLabel", pTu, {
			Position = UDim2.new(0, 14, 0, 234),
			Size = UDim2.new(1, -28, 0, 60),
			BackgroundTransparency = 1,
			Text = "End unloads the script. Keys and drill are saved to disk. Training + Drill shows a score in STATS. Stick Power and Stick Speed change how fast the bot moves the stick.",
			Font = fUI,
			TextSize = 8,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})

		-- ===== TRAIN page =====
		local pTr = pages["TRAIN"]
		local trainHintLbl = new("TextLabel", pTr, {
			Position = UDim2.new(0, 14, 0, 8),
			Size = UDim2.new(0, 300, 0, 22),
			BackgroundTransparency = 1,
			Text = "Pick one shot. The bot repeats it and gives live feedback. Progress is saved.",
			Font = fUI,
			TextSize = 8,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})
		local warmBtn = new("TextButton", pTr, {
			Position = UDim2.new(0, 322, 0, 6),
			Size = UDim2.new(0, 114, 0, 24),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Text = "WARMUP",
			Font = fUI,
			TextSize = 8,
			TextColor3 = C.mint,
			AutoButtonColor = false,
		})
		new("UICorner", warmBtn, { CornerRadius = UDim.new(0, 8) })
		local warmStroke = new("UIStroke", warmBtn, { Color = C.mint, Transparency = 0.5, Thickness = 1 })
		warmBtn.MouseButton1Click:Connect(function()
			if toggleWarmup then
				toggleWarmup()
			end
		end)
		addToggle(pTr, 12, 36, 424, "shotTrainer", "Shot Trainer")
		addSelector(pTr, 12, 72, 424, "Shot", SHOT_NAMES, "shot", function(v)
			return tostring(v)
		end, function(v)
			if UI and UI.notify then
				UI.notify("SHOT  " .. tostring(v), true)
			end
		end)
		local shotCard = new("Frame", pTr, {
			Position = UDim2.new(0, 12, 0, 108),
			Size = UDim2.new(0, 424, 0, 102),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		})
		new("UICorner", shotCard, { CornerRadius = UDim.new(0, 12) })
		local shotStroke = new("UIStroke", shotCard, { Color = C.lime, Transparency = 0.6, Thickness = 1 })
		local shotNameLbl = new("TextLabel", shotCard, {
			Position = UDim2.new(0, 12, 0, 6),
			Size = UDim2.new(0, 220, 0, 18),
			BackgroundTransparency = 1,
			Text = "FLIP SHOT",
			Font = fTitle,
			TextSize = 15,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local shotProgLbl = new("TextLabel", shotCard, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 9),
			Size = UDim2.new(0, 200, 0, 12),
			BackgroundTransparency = 1,
			Text = "HITS 0 / 0   BEST x0",
			Font = fMono,
			TextSize = 8,
			TextColor3 = C.mint,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		local shotTimingLbl = new("TextLabel", shotCard, {
			Position = UDim2.new(0, 12, 0, 26),
			Size = UDim2.new(1, -24, 0, 12),
			BackgroundTransparency = 1,
			Text = "TIMING  -",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.cyan,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local shotKeysLbl = new("TextLabel", shotCard, {
			Position = UDim2.new(0, 12, 0, 39),
			Size = UDim2.new(1, -24, 0, 12),
			BackgroundTransparency = 1,
			Text = "KEYS  -",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.cyan,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local shotHintLbl = new("TextLabel", shotCard, {
			Position = UDim2.new(0, 12, 0, 52),
			Size = UDim2.new(1, -24, 0, 12),
			BackgroundTransparency = 1,
			Text = "",
			Font = fUI,
			TextSize = 8,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local shotFbLbl = new("TextLabel", shotCard, {
			Position = UDim2.new(0, 12, 0, 68),
			Size = UDim2.new(1, -24, 0, 12),
			BackgroundTransparency = 1,
			Text = "PICK A SHOT AND PRESS PLAY",
			Font = fMono,
			TextSize = 8,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local shotBarBg = new("Frame", shotCard, {
			Position = UDim2.new(0, 12, 0, 86),
			Size = UDim2.new(1, -24, 0, 6),
			BackgroundColor3 = C.dim,
			BorderSizePixel = 0,
		})
		new("UICorner", shotBarBg, { CornerRadius = UDim.new(1, 0) })
		local shotBarFill = new("Frame", shotBarBg, {
			Size = UDim2.new(0, 0, 1, 0),
			BackgroundColor3 = C.mint,
			BorderSizePixel = 0,
		})
		new("UICorner", shotBarFill, { CornerRadius = UDim.new(1, 0) })
		local shotBarGrad = Instance.new("UIGradient")
		shotBarGrad.Color = ColorSequence.new(C.mint, C.cyan)
		shotBarGrad.Parent = shotBarFill
		local shotBtns = {}
		local function refreshShotSel()
			local cur = tostring(CONFIG.shot or SHOT_NAMES[1])
			for i = 1, #SHOTS do
				local s = SHOTS[i]
				local b = shotBtns[s.name]
				if b then
					local on = (s.name == cur)
					b.btn.BackgroundTransparency = on and 0.72 or 0.45
					b.btn.BackgroundColor3 = on and C.lime or C.paper
					b.stroke.Color = on and C.lime or C.line
					b.stroke.Transparency = on and 0.3 or 0.9
					b.name.TextColor3 = on and C.onHero or C.muted
				end
			end
		end
		local function refreshShotCatalog()
			for i = 1, #SHOTS do
				local s = SHOTS[i]
				local b = shotBtns[s.name]
				if b then
					local rec = shotPeek(s.name)
					b.prog.Text = tostring(rec.h or 0) .. "/" .. tostring(rec.a or 0)
				end
			end
			refreshShotSel()
		end
		for i = 1, #SHOTS do
			local s = SHOTS[i]
			local col = (i - 1) % 2
			local row = math.floor((i - 1) / 2)
			local b = new("TextButton", pTr, {
				Position = UDim2.new(0, 12 + col * 214, 0, 218 + row * 21),
				Size = UDim2.new(0, 210, 0, 19),
				BackgroundColor3 = C.paper,
				BackgroundTransparency = 0.45,
				BorderSizePixel = 0,
				Text = "",
				AutoButtonColor = false,
			})
			new("UICorner", b, { CornerRadius = UDim.new(0, 7) })
			local st = new("UIStroke", b, { Color = C.line, Transparency = 0.4, Thickness = 1 })
			local nm = new("TextLabel", b, {
				Position = UDim2.new(0, 8, 0, 0),
				Size = UDim2.new(1, -52, 1, 0),
				BackgroundTransparency = 1,
				Text = s.name,
				Font = fUI,
				TextSize = 8,
				TextColor3 = C.muted,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			local pg = new("TextLabel", b, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -8, 0, 0),
				Size = UDim2.new(0, 44, 1, 0),
				BackgroundTransparency = 1,
				Text = "0/0",
				Font = fMono,
				TextSize = 7,
				TextColor3 = C.muted,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			shotBtns[s.name] = { btn = b, stroke = st, name = nm, prog = pg }
			b.MouseButton1Click:Connect(function()
				CONFIG.shot = s.name
				CONFIG.shotTrainer = true
				CONFIG.training = false
				if toggles.shotTrainer then
					toggles.shotTrainer(true)
				end
				if toggles.training then
					toggles.training(true)
				end
				if refreshers.shot then
					refreshers.shot()
				end
				refreshShotCatalog()
				pcall(Stats.save)
				if UI and UI.notify then
					UI.notify("SHOT  " .. s.name, true)
				end
			end)
		end
		refreshShotCatalog()

		-- ===== STATS page =====
		local pS = pages["STATS"]
		local winBarBg = new("Frame", pS, {
			Position = UDim2.new(0, 12, 0, 10),
			Size = UDim2.new(0, 208, 0, 20),
			BackgroundColor3 = C.dim,
			BorderSizePixel = 0,
		})
		new("UICorner", winBarBg, { CornerRadius = UDim.new(1, 0) })
		new("UIStroke", winBarBg, { Color = C.line, Transparency = 0.3, Thickness = 1 })
		local winBar = new("Frame", winBarBg, {
			Size = UDim2.new(0, 0, 1, 0),
			BackgroundColor3 = C.mint,
			BorderSizePixel = 0,
		})
		new("UICorner", winBar, { CornerRadius = UDim.new(1, 0) })
		local winGrad = Instance.new("UIGradient")
		winGrad.Color = ColorSequence.new(C.mint, Color3.fromRGB(124, 240, 176))
		winGrad.Parent = winBar
		local winPctLbl = new("TextLabel", winBarBg, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "WIN 0%",
			Font = fUI,
			TextSize = 9,
			TextColor3 = C.ink,
		})
		local statVals = {}
		local statNames = { "WINS", "LOSSES", "STREAK", "BEST", "GOALS", "SAVES", "AVG", "GAMES" }
		local statAccents = { C.mint, C.lime, C.cyan, C.cyan, C.mint, C.cyan, C.mint, C.muted }
		for i = 1, 8 do
			local cx = 12 + ((i - 1) % 2) * 106
			local cy = 36 + math.floor((i - 1) / 2) * 40
			local card = new("Frame", pS, {
				Position = UDim2.new(0, cx, 0, cy),
				Size = UDim2.new(0, 102, 0, 36),
				BackgroundColor3 = C.paper,
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
			})
			new("UICorner", card, { CornerRadius = UDim.new(0, 12) })
			local cg = Instance.new("UIGradient")
			cg.Color = ColorSequence.new(statAccents[i], C.paper)
			cg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.86), NumberSequenceKeypoint.new(1, 1) })
			cg.Rotation = 20
			cg.Parent = card
			new("UIStroke", card, { Color = statAccents[i], Transparency = 0.55, Thickness = 1 })
			statVals[i] = new("TextLabel", card, {
				Position = UDim2.new(0, 10, 0, 2),
				Size = UDim2.new(1, -20, 0, 18),
				BackgroundTransparency = 1,
				Text = "0",
				Font = fTitle,
				TextSize = 16,
				TextColor3 = (i == 2) and Color3.fromRGB(255, 139, 132) or ((i == 8) and C.ink or statAccents[i]),
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			new("TextLabel", card, {
				Position = UDim2.new(0, 10, 0, 21),
				Size = UDim2.new(1, -20, 0, 10),
				BackgroundTransparency = 1,
				Text = statNames[i],
				Font = fUI,
				TextSize = 6,
				TextColor3 = C.muted,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
		end
		local rankLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 12, 0, 200),
			Size = UDim2.new(0, 208, 0, 14),
			BackgroundTransparency = 1,
			Text = "",
			Font = fUI,
			TextSize = 9,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local allLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 12, 0, 216),
			Size = UDim2.new(0, 208, 0, 30),
			BackgroundTransparency = 1,
			Text = "",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})
		local histBars = {}
		for i = 1, 8 do
			local bar = new("Frame", pS, {
				Position = UDim2.new(0, 12 + (i - 1) * 26, 0, 250),
				Size = UDim2.new(0, 22, 0, 12),
				BackgroundColor3 = C.dim,
				BorderSizePixel = 0,
			})
			new("UICorner", bar, { CornerRadius = UDim.new(0, 4) })
			new("UIStroke", bar, { Color = C.line, Transparency = 0.4, Thickness = 1 })
			histBars[i] = bar
		end
		local resetBtn = new("TextButton", pS, {
			Position = UDim2.new(0, 12, 0, 268),
			Size = UDim2.new(0, 100, 0, 26),
			BackgroundColor3 = C.lime,
			BorderSizePixel = 0,
			Text = "RESET",
			Font = fUI,
			TextSize = 9,
			TextColor3 = C.onHero,
			AutoButtonColor = false,
		})
		new("UICorner", resetBtn, { CornerRadius = UDim.new(0, 8) })
		local resetGrad = Instance.new("UIGradient")
		resetGrad.Color = ColorSequence.new(C.lime, C.accent2)
		resetGrad.Parent = resetBtn
		new("UIStroke", resetBtn, { Color = C.lime, Transparency = 0.4, Thickness = 1 })
		resetBtn.MouseButton1Click:Connect(function()
			confirmReset(Stats.reset)
		end)
		local clipBtn = new("TextButton", pS, {
			Position = UDim2.new(0, 120, 0, 268),
			Size = UDim2.new(0, 100, 0, 26),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Text = "COPY LAST CLIP",
			Font = fUI,
			TextSize = 8,
			TextColor3 = C.cyan,
			AutoButtonColor = false,
		})
		new("UICorner", clipBtn, { CornerRadius = UDim.new(0, 8) })
		new("UIStroke", clipBtn, { Color = C.cyan, Transparency = 0.5, Thickness = 1 })
		clipBtn.MouseButton1Click:Connect(function()
			pcall(function()
				local txt = Stats.clipText(3)
				if not txt then
					UI.notify("NO CLIPS YET", false)
					return
				end
				if type(setclipboard) == "function" then
					setclipboard(txt)
					UI.notify("CLIP COPIED", true)
				else
					UI.notify("NO CLIPBOARD", false)
				end
			end)
		end)
		local statsBtn = new("TextButton", pS, {
			Position = UDim2.new(0, 228, 0, 268),
			Size = UDim2.new(0, 208, 0, 26),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Text = "COPY STATS",
			Font = fUI,
			TextSize = 8,
			TextColor3 = C.mint,
			AutoButtonColor = false,
		})
		new("UICorner", statsBtn, { CornerRadius = UDim.new(0, 8) })
		new("UIStroke", statsBtn, { Color = C.mint, Transparency = 0.5, Thickness = 1 })
		statsBtn.MouseButton1Click:Connect(function()
			pcall(function()
				local info = Stats.summary()
				local txt = tostring(info.all or "") .. "\nRANK " .. tostring(info.rank or "-") .. "\n" .. tostring(info.rankHist or "") .. "\nMAPS  " .. tostring(info.maps or "")
				if type(setclipboard) == "function" then
					setclipboard(txt)
					UI.notify("STATS COPIED", true)
				else
					UI.notify("NO CLIPBOARD", false)
				end
			end)
		end)
		local lastClipLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 12, 0, 298),
			Size = UDim2.new(0, 208, 0, 26),
			BackgroundTransparency = 1,
			Text = "",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})
		local heatBars = {}
		for i = 1, 6 do
			local hb = new("Frame", pS, {
				Position = UDim2.new(0, 12 + (i - 1) * 35, 0, 330),
				Size = UDim2.new(0, 31, 0, 12),
				BackgroundColor3 = C.dim,
				BorderSizePixel = 0,
			})
			new("UICorner", hb, { CornerRadius = UDim.new(0, 4) })
			new("UIStroke", hb, { Color = C.line, Transparency = 0.4, Thickness = 1 })
			heatBars[i] = hb
		end
		local rankGoalCard = new("Frame", pS, {
			Position = UDim2.new(0, 12, 0, 348),
			Size = UDim2.new(0, 208, 0, 42),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		})
		new("UICorner", rankGoalCard, { CornerRadius = UDim.new(0, 10) })
		new("UIStroke", rankGoalCard, { Color = C.cyan, Transparency = 0.6, Thickness = 1 })
		new("TextLabel", rankGoalCard, {
			Position = UDim2.new(0, 10, 0, 5),
			Size = UDim2.new(0, 100, 0, 10),
			BackgroundTransparency = 1,
			Text = "Rank goal",
			Font = fUI,
			TextSize = 8,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local rankGoalLbl = new("TextLabel", rankGoalCard, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 5),
			Size = UDim2.new(0, 120, 0, 10),
			BackgroundTransparency = 1,
			Text = "NONE",
			Font = fUI,
			TextSize = 8,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		local rankGoalBarBg = new("Frame", rankGoalCard, {
			Position = UDim2.new(0, 10, 0, 19),
			Size = UDim2.new(1, -20, 0, 5),
			BackgroundColor3 = C.dim,
			BorderSizePixel = 0,
		})
		new("UICorner", rankGoalBarBg, { CornerRadius = UDim.new(1, 0) })
		local rankGoalBar = new("Frame", rankGoalBarBg, {
			Size = UDim2.new(0, 0, 1, 0),
			BackgroundColor3 = C.mint,
			BorderSizePixel = 0,
		})
		new("UICorner", rankGoalBar, { CornerRadius = UDim.new(1, 0) })
		local rankGoalTxt = new("TextLabel", rankGoalCard, {
			Position = UDim2.new(0, 10, 0, 27),
			Size = UDim2.new(1, -20, 0, 12),
			BackgroundTransparency = 1,
			Text = "SET A GOAL IN QUEUE",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local rivalLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 228, 0, 10),
			Size = UDim2.new(0, 208, 0, 14),
			BackgroundTransparency = 1,
			Text = "",
			Font = fUI,
			TextSize = 8,
			TextColor3 = C.cyan,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local coachLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 228, 0, 28),
			Size = UDim2.new(0, 208, 0, 40),
			BackgroundTransparency = 1,
			Text = "COACH  waiting for a match",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.mint,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})
		local reactCard = new("Frame", pS, {
			Position = UDim2.new(0, 228, 0, 74),
			Size = UDim2.new(0, 208, 0, 58),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		})
		new("UICorner", reactCard, { CornerRadius = UDim.new(0, 10) })
		new("UIStroke", reactCard, { Color = C.cyan, Transparency = 0.6, Thickness = 1 })
		new("TextLabel", reactCard, {
			Position = UDim2.new(0, 10, 0, 7),
			Size = UDim2.new(1, -20, 0, 12),
			BackgroundTransparency = 1,
			Text = "Reaction time",
			Font = fUI,
			TextSize = 9,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local reactLbl = new("TextLabel", reactCard, {
			Position = UDim2.new(0, 10, 0, 21),
			Size = UDim2.new(1, -20, 0, 12),
			BackgroundTransparency = 1,
			Text = "avg - ms   last - ms",
			Font = fMono,
			TextSize = 8,
			TextColor3 = C.cyan,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local reactLogLbl = new("TextLabel", reactCard, {
			Position = UDim2.new(0, 10, 0, 35),
			Size = UDim2.new(1, -20, 0, 12),
			BackgroundTransparency = 1,
			Text = "LOG  -",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local stallCard = new("Frame", pS, {
			Position = UDim2.new(0, 228, 0, 268),
			Size = UDim2.new(0, 208, 0, 116),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		})
		new("UICorner", stallCard, { CornerRadius = UDim.new(0, 10) })
		local stallStroke = new("UIStroke", stallCard, { Color = C.mint, Transparency = 0.6, Thickness = 1 })
		new("TextLabel", stallCard, {
			Position = UDim2.new(0, 10, 0, 7),
			Size = UDim2.new(1, -20, 0, 12),
			BackgroundTransparency = 1,
			Text = "Stall chain trainer",
			Font = fUI,
			TextSize = 9,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		new("TextLabel", stallCard, {
			Position = UDim2.new(0, 10, 0, 21),
			Size = UDim2.new(1, -20, 0, 12),
			BackgroundTransparency = 1,
			Text = "TIMING  A ~0.2 s + LT",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.cyan,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local stallChainLbl = new("TextLabel", stallCard, {
			Position = UDim2.new(0, 10, 0, 35),
			Size = UDim2.new(1, -20, 0, 12),
			BackgroundTransparency = 1,
			Text = "CHAIN 0   BEST 0   LAST - ms",
			Font = fMono,
			TextSize = 8,
			TextColor3 = C.mint,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local stallBars = {}
		for i = 1, 5 do
			local sb = new("Frame", stallCard, {
				Position = UDim2.new(0, 10 + (i - 1) * 18, 0, 51),
				Size = UDim2.new(0, 14, 0, 6),
				BackgroundColor3 = C.dim,
				BorderSizePixel = 0,
			})
			new("UICorner", sb, { CornerRadius = UDim.new(0, 3) })
			stallBars[i] = sb
		end
		local stallFbLbl = new("TextLabel", stallCard, {
			Position = UDim2.new(0, 10, 0, 62),
			Size = UDim2.new(1, -20, 0, 34),
			BackgroundTransparency = 1,
			Text = "HOLD JUMP ~0.2 s, THEN LT",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})
		local stallTotalLbl = new("TextLabel", stallCard, {
			Position = UDim2.new(0, 10, 0, 100),
			Size = UDim2.new(1, -20, 0, 12),
			BackgroundTransparency = 1,
			Text = "TOTAL 0   PERFECT 0   OFF 0",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local learnLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 228, 0, 204),
			Size = UDim2.new(0, 208, 0, 14),
			BackgroundTransparency = 1,
			Text = "",
			Font = fMono,
			TextSize = 8,
			TextColor3 = C.mint,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local rankHistLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 228, 0, 222),
			Size = UDim2.new(0, 208, 0, 14),
			BackgroundTransparency = 1,
			Text = "RANK HISTORY  -",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local mapLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 228, 0, 240),
			Size = UDim2.new(0, 208, 0, 28),
			BackgroundTransparency = 1,
			Text = "",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})
		new("TextLabel", pS, {
			Position = UDim2.new(0, 228, 0, 140),
			Size = UDim2.new(0, 208, 0, 60),
			BackgroundTransparency = 1,
			Text = "Reaction time = time from the ball entering 10 m to the first jump, flip, boost or touch. The log keeps the last 8.",
			Font = fUI,
			TextSize = 7,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})

		-- ===== ABOUT page =====
		local pA = pages["ABOUT"]
		new("TextLabel", pA, {
			Position = UDim2.new(0, 14, 0, 12),
			Size = UDim2.new(1, -28, 0, 20),
			BackgroundTransparency = 1,
			Text = "Sidestrike Wraith v" .. VERSION,
			Font = fUI,
			TextSize = 13,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		new("TextLabel", pA, {
			Position = UDim2.new(0, 14, 0, 34),
			Size = UDim2.new(1, -28, 0, 14),
			BackgroundTransparency = 1,
			Text = "Free auto play bot for Sidestrike Soccer. No key, no ads.",
			Font = fUI,
			TextSize = 8,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local aboutUpdate = new("TextLabel", pA, {
			Position = UDim2.new(0, 14, 0, 54),
			Size = UDim2.new(1, -28, 0, 14),
			BackgroundTransparency = 1,
			Text = "Update check: up to date",
			Font = fMono,
			TextSize = 8,
			TextColor3 = C.mint,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local lastSessCard = new("Frame", pA, {
			Position = UDim2.new(0, 14, 0, 74),
			Size = UDim2.new(1, -28, 0, 64),
			BackgroundColor3 = C.paper,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		})
		new("UICorner", lastSessCard, { CornerRadius = UDim.new(0, 10) })
		new("UIStroke", lastSessCard, { Color = C.cyan, Transparency = 0.6, Thickness = 1 })
		new("TextLabel", lastSessCard, {
			Position = UDim2.new(0, 10, 0, 7),
			Size = UDim2.new(1, -20, 0, 12),
			BackgroundTransparency = 1,
			Text = "Last session",
			Font = fUI,
			TextSize = 9,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local lastSessLbl = new("TextLabel", lastSessCard, {
			Position = UDim2.new(0, 10, 0, 21),
			Size = UDim2.new(1, -20, 0, 38),
			BackgroundTransparency = 1,
			Text = "No session saved yet",
			Font = fMono,
			TextSize = 7,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})
		local function lastSessionText()
			local ls = Stats.data.lastSession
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
			local txt = string.format("stalls %d (best chain x%d)  goals %d  saves %d  shots %d  |  %d min", tonumber(ls.stalls) or 0, tonumber(ls.bestChain) or 0, tonumber(ls.goals) or 0, tonumber(ls.saves) or 0, tonumber(ls.shots) or 0, tonumber(ls.mins) or 0)
			if #parts > 0 then
				txt = txt .. "\n" .. table.concat(parts, ", ")
			end
			local total = tonumber(Stats.data.sessions) or 0
			if total > 0 then
				txt = txt .. "\nSessions saved: " .. tostring(total)
			end
			return txt
		end
		lastSessLbl.Text = lastSessionText()
		new("TextLabel", pA, {
			Position = UDim2.new(0, 14, 0, 146),
			Size = UDim2.new(1, -28, 0, 96),
			BackgroundTransparency = 1,
			Text = "Loader:\n" .. LOADER_LINE .. "\n\nRepo: github.com/ezurinho/sidestrike-wraith\nStop: UNLOAD button, End key or getgenv().SidestrikeWraith.stop()\nKeys: LeftShift = Auto Play, RightShift = hide panel (change them in TUNE).",
			Font = fMono,
			TextSize = 8,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})
		addButton(pA, 14, 250, 140, "COPY LOADER", C.cyan, function()
			if type(setclipboard) == "function" then
				setclipboard(LOADER_LINE)
				UI.notify("LOADER COPIED", true)
			else
				UI.notify("NO CLIPBOARD", false)
			end
		end)
		addButton(pA, 164, 250, 140, "COPY REPO LINK", C.cyan, function()
			if type(setclipboard) == "function" then
				setclipboard(REPO_LINK)
				UI.notify("LINK COPIED", true)
			else
				UI.notify("NO CLIPBOARD", false)
			end
		end)
		addButton(pA, 314, 250, 120, "UNLOAD", C.lime, function()
			stop()
		end)
		addButton(pA, 14, 284, 424, "COPY DIAG", C.cyan, function()
			local txt = diagText()
			if type(setclipboard) == "function" then
				setclipboard(txt)
				UI.notify("DIAG COPIED", true)
			else
				UI.notify("NO CLIPBOARD", false)
			end
		end)

		-- ===== page switching =====
		local tabBase = {}
		local function showTab(name)
			if activeTab == name then
				return
			end
			activeTab = name
			for n, t in pairs(navs) do
				local on = (n == name)
				TweenService:Create(t.btn, TweenInfo.new(0.16), { BackgroundTransparency = on and 0 or 1 }):Play()
				TweenService:Create(t.lbl, TweenInfo.new(0.16), { TextColor3 = on and C.ink or C.muted }):Play()
				TweenService:Create(t.icon, TweenInfo.new(0.16), { BackgroundTransparency = on and 0 or 0.2 }):Play()
				TweenService:Create(t.iconStroke, TweenInfo.new(0.16), { Color = on and C.lime or C.line, Transparency = on and 0.25 or 0.5 }):Play()
				TweenService:Create(t.iconLbl, TweenInfo.new(0.16), { TextColor3 = on and C.lime or C.muted }):Play()
				if t.bar then
					TweenService:Create(t.bar, TweenInfo.new(0.16), { BackgroundTransparency = on and 0 or 1 }):Play()
				end
			end
			for i, n in ipairs(pageNames) do
				if n == name then
					pagePill.Text = string.upper(pageLabels[i])
				end
			end
			for n, pg in pairs(pages) do
				pg.Visible = (n == name)
			end
			local items = pages[name]:GetChildren()
			for i, it in ipairs(items) do
				if it:IsA("Frame") or it:IsA("TextLabel") or it:IsA("TextButton") then
					if not tabBase[it] then
						tabBase[it] = it.Position
					end
					local basePos = tabBase[it]
					it.Position = basePos + UDim2.new(0, 0, 0, 10)
					task.delay(i * 0.012, function()
						TweenService:Create(it, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = basePos }):Play()
					end)
				end
			end
		end
		for name, t in pairs(navs) do
			t.btn.MouseButton1Click:Connect(function()
				showTab(name)
			end)
			t.btn.MouseEnter:Connect(function()
				if activeTab ~= name then
					TweenService:Create(t.btn, TweenInfo.new(0.12), { BackgroundTransparency = 0.6 }):Play()
					TweenService:Create(t.lbl, TweenInfo.new(0.12), { TextColor3 = C.ink }):Play()
					TweenService:Create(t.iconLbl, TweenInfo.new(0.12), { TextColor3 = C.cyan }):Play()
				end
			end)
			t.btn.MouseLeave:Connect(function()
				if activeTab ~= name then
					TweenService:Create(t.btn, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play()
					TweenService:Create(t.lbl, TweenInfo.new(0.12), { TextColor3 = C.muted }):Play()
					TweenService:Create(t.iconLbl, TweenInfo.new(0.12), { TextColor3 = C.muted }):Play()
				end
			end)
		end
		do
			local t = navs[activeTab]
			if t then
				t.btn.BackgroundTransparency = 0
				t.lbl.TextColor3 = C.ink
				t.icon.BackgroundTransparency = 0
				t.iconStroke.Color = C.lime
				t.iconStroke.Transparency = 0.25
				t.iconLbl.TextColor3 = C.lime
				if t.bar then
					t.bar.BackgroundTransparency = 0
				end
			end
		end

		-- toast + confetti
		local toast = new("Frame", root, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, -44),
			Size = UDim2.new(0, 220, 0, 34),
			BackgroundColor3 = C.deep,
			BorderSizePixel = 0,
			Visible = false,
		})
		new("UICorner", toast, { CornerRadius = UDim.new(0, 12) })
		local toastStroke = new("UIStroke", toast, { Color = C.lime, Transparency = 0.3, Thickness = 1.5 })
		local toastLbl = new("TextLabel", toast, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			Font = fUI,
			TextSize = 11,
			TextColor3 = C.mint,
		})
		local confetti = {}
		for i = 1, 14 do
			local c = new("Frame", root, {
				Size = UDim2.new(0, 8, 0, 12),
				BackgroundColor3 = ({ C.lime, C.mint, C.cyan, C.ink })[(i % 4) + 1],
				BorderSizePixel = 0,
				Visible = false,
				Rotation = i * 27,
			})
			confetti[i] = c
		end
		local function burstConfetti()
			for i, c in ipairs(confetti) do
				c.Visible = true
				c.Position = UDim2.new(0.5, 0, 0.1, 0)
				local ang = (i / #confetti) * math.pi * 2
				local dx = math.cos(ang) * (60 + (i % 3) * 30)
				local dy = 80 + (i % 4) * 22
				TweenService:Create(c, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.new(0.5, dx, 0.1, dy),
					Rotation = i * 27 + 260,
					BackgroundTransparency = 1,
				}):Play()
				task.delay(0.92, function()
					c.Visible = false
					c.BackgroundTransparency = 0
				end)
			end
		end

		-- pill (minimized)
		local pill = new("TextButton", root, {
			Name = "Pill",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.new(0, 58, 0, 58),
			BackgroundColor3 = C.lime,
			BorderSizePixel = 0,
			Text = "W",
			Font = fTitle,
			TextSize = 30,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			AutoButtonColor = false,
			Visible = false,
		})
		new("UICorner", pill, { CornerRadius = UDim.new(1, 0) })
		local pillGrad = Instance.new("UIGradient")
		pillGrad.Color = ColorSequence.new(C.lime, C.accent2)
		pillGrad.Rotation = 30
		pillGrad.Parent = pill
		new("UIStroke", pill, { Color = C.lime, Transparency = 0.35, Thickness = 1.5 })
		local scaleP = Instance.new("UIScale")
		scaleP.Parent = panel
		local scaleS = Instance.new("UIScale")
		scaleS.Parent = shadow
		local scalePill = Instance.new("UIScale")
		scalePill.Parent = pill
		setCollapsed = function(v)
			collapsed = v
			if v then
				TweenService:Create(scaleP, TweenInfo.new(0.16), { Scale = 0.8 }):Play()
				TweenService:Create(scaleS, TweenInfo.new(0.16), { Scale = 0.8 }):Play()
				task.delay(0.17, function()
					if collapsed then
						panel.Visible = false
						shadow.Visible = false
						pill.Visible = true
						scalePill.Scale = 0.5
						TweenService:Create(scalePill, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
					end
				end)
			else
				pill.Visible = false
				panel.Visible = true
				shadow.Visible = true
				scaleP.Scale = 0.88
				scaleS.Scale = 0.88
				TweenService:Create(scaleP, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				TweenService:Create(scaleS, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		end
		close.MouseButton1Click:Connect(function()
			setCollapsed(true)
		end)
		mini.MouseButton1Click:Connect(function()
			setCollapsed(true)
		end)
		pill.MouseButton1Click:Connect(function()
			setCollapsed(false)
		end)

		-- drag
		local dragging = false
		local dragOff = Vector2.new(0, 0)
		header.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragOff = Vector2.new(input.Position.X - root.AbsolutePosition.X, input.Position.Y - root.AbsolutePosition.Y)
			end
		end)
		keep(UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				root.Position = UDim2.new(0, input.Position.X - dragOff.X, 0, input.Position.Y - dragOff.Y)
			end
		end))
		keep(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end))

		keep(UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			if input.KeyCode == Enum.KeyCode.End then
				pcall(function()
					stop()
				end)
				return
			end
			if input.KeyCode == Enum.KeyCode[CONFIG.keyHide or "RightShift"] then
				setCollapsed(not collapsed)
			elseif input.KeyCode == Enum.KeyCode[CONFIG.keyAutoPlay or "LeftShift"] then
				CONFIG.autoPlay = not CONFIG.autoPlay
				if toggles.autoPlay then
					toggles.autoPlay(true)
				end
				pcall(Stats.save)
			end
		end))

		-- intro
		scaleP.Scale = 0.82
		scaleS.Scale = 0.82
		TweenService:Create(scaleP, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		TweenService:Create(scaleS, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

		local SoundService = nil
		pcall(function()
			SoundService = game:GetService("SoundService")
		end)
		local function playNotif(good)
			if not CONFIG.sound or not SoundService then
				return
			end
			pcall(function()
				local s = Instance.new("Sound")
				s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
				s.Volume = 0.45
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
			if not CONFIG.sound or not SoundService then
				return
			end
			pcall(function()
				local s = Instance.new("Sound")
				s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
				s.Volume = 0.5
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
		local badgePulse = nil
		UI = {
			gui = gui,
			setAction = function(txt)
				pcall(function()
					local t = tostring(txt)
					if actionLbl.Text ~= t then
						actionLbl.Text = t
						actionLbl.TextColor3 = C.teal
						TweenService:Create(actionLbl, TweenInfo.new(0.35), { TextColor3 = C.onHero }):Play()
					end
				end)
			end,
			setStatus = function(txt)
				pcall(function()
					local t = tostring(txt)
					subLbl.Text = t
					local inMatch = string.sub(t, 1, 5) == "MATCH"
					if inMatch and not badgePulse then
						badgePulse = TweenService:Create(statBadge, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.45 })
						table.insert(tweens, badgePulse)
						badgePulse:Play()
					elseif (not inMatch) and badgePulse then
						pcall(function()
							badgePulse:Cancel()
						end)
						badgePulse = nil
						statBadge.BackgroundTransparency = 0
					end
					actionLbl.TextColor3 = C.onHero
				end)
			end,
			setPing = function(ms, fps, fpsMin)
				pcall(function()
					if ms then
						srvPing.Text = tostring(ms) .. " ms"
						srvPing.TextColor3 = (ms > 120 and C.pink) or ((ms > 70 and C.gold) or C.mint)
					else
						srvPing.Text = "-"
						srvPing.TextColor3 = C.muted
					end
					if fps then
						srvFps.Text = tostring(fps) .. (fpsMin and (" / " .. tostring(fpsMin)) or "")
						srvFps.TextColor3 = (fps < 30 and C.pink) or ((fps < 50 and C.gold) or C.mint)
					end
					fpsLbl.Text = tostring(fps or 0) .. " fps" .. (fpsMin and ("  min " .. tostring(fpsMin)) or "") .. "   " .. tostring(ms or 0) .. " ms"
					local roster = ClientState.roster or {}
					local n = 0
					for _ in pairs(roster) do
						n = n + 1
					end
					srvPlayers.Text = tostring(n)
					local secs = math.max(0, math.floor(os.clock() - (state.startedAt or os.clock())))
					srvTime.Text = string.format("%dm %02ds", secs // 60, secs % 60)
				end)
			end,
			setClock = function(txt)
				pcall(function()
					clockLbl.Text = tostring(txt or "")
				end)
			end,
			setRival = function(txt)
				pcall(function()
					rivalLbl.Text = tostring(txt or "")
				end)
			end,
			setCoach = function(txt)
				pcall(function()
					coachLbl.Text = tostring(txt or "")
				end)
			end,
			setUpdate = function(ver)
				pcall(function()
					aboutUpdate.Text = "Update v" .. tostring(ver) .. " ready — reload the loader"
					aboutUpdate.TextColor3 = C.lime
				end)
			end,
			setClip = function(txt)
				pcall(function()
					lastClipLbl.Text = tostring(txt or "")
				end)
			end,
			setReact = function(avg, last, log)
				pcall(function()
					reactLbl.Text = string.format("avg %d ms   last %d ms", tonumber(avg) or 0, tonumber(last) or 0)
					local parts = {}
					if type(log) == "table" then
						for i = 1, math.min(#log, 8) do
							parts[i] = tostring(math.floor(tonumber(log[i]) or 0))
						end
					end
					reactLogLbl.Text = "LOG  " .. (#parts > 0 and table.concat(parts, "  ") or "-")
				end)
			end,
			setStall = function(chain, best, lastMs, feedback, total, perfect, offCenter)
				pcall(function()
					local c = tonumber(chain) or 0
					local b = tonumber(best) or 0
					local ms = tonumber(lastMs) or 0
					stallChainLbl.Text = string.format("CHAIN %d   BEST %d   LAST %s", c, b, ms > 0 and (tostring(math.floor(ms + 0.5)) .. " ms") or "- ms")
					stallTotalLbl.Text = string.format("TOTAL %d   PERFECT %d   OFF %d", tonumber(total) or 0, tonumber(perfect) or 0, tonumber(offCenter) or 0)
					for i = 1, 5 do
						stallBars[i].BackgroundColor3 = (i <= c and C.mint) or C.dim
					end
					local fb = tostring(feedback or "")
					stallFbLbl.Text = fb
					local good = string.find(fb, "PERFECT", 1, true) or string.find(fb, "CHAIN x", 1, true) or string.find(fb, "PURPLE", 1, true)
					local bad = string.find(fb, "TOO ", 1, true) or string.find(fb, "OFF CENTER", 1, true)
					stallFbLbl.TextColor3 = good and C.mint or (bad and C.lime or C.muted)
					stallStroke.Color = (c >= 2 and C.mint) or C.cyan
					stallStroke.Transparency = (c >= 2 and 0.35) or 0.6
				end)
			end,
			setShot = function(name, timing, keys, hint, feedback, hits, attempts, best, streak, on)
				pcall(function()
					shotNameLbl.Text = tostring(name or "")
					shotTimingLbl.Text = "TIMING  " .. tostring(timing or "-")
					shotKeysLbl.Text = "KEYS  " .. tostring(keys or "-")
					shotHintLbl.Text = tostring(hint or "")
					local fb = tostring(feedback or "")
					shotFbLbl.Text = fb
					local isGoal = string.find(fb, "GOAL", 1, true) ~= nil
					local isHit = string.find(fb, "HIT", 1, true) ~= nil
					local isMiss = string.find(fb, "MISS", 1, true) ~= nil
					local isGo = string.find(fb, "GO!", 1, true) ~= nil
					shotFbLbl.TextColor3 = isGoal and C.gold or (isHit and C.mint or (isMiss and C.lime or (isGo and C.cyan or C.muted)))
					local h = tonumber(hits) or 0
					local a = tonumber(attempts) or 0
					shotProgLbl.Text = string.format("HITS %d / %d   BEST x%d", h, a, tonumber(best) or 0)
					shotProgLbl.TextColor3 = (h > 0) and C.mint or C.muted
					local pct = (a > 0) and (h / a) or 0
					shotBarFill.Size = UDim2.new(math.clamp(pct, 0, 1), 0, 1, 0)
					local barCol = (pct >= 0.7 and C.mint) or ((pct >= 0.4 and C.cyan) or C.lime)
					shotBarGrad.Color = ColorSequence.new(barCol, barCol)
					if isGoal or isHit then
						shotStroke.Color = isGoal and C.gold or C.mint
						shotStroke.Transparency = 0.2
					elseif isMiss then
						shotStroke.Color = C.lime
						shotStroke.Transparency = 0.35
					elseif isGo then
						shotStroke.Color = C.cyan
						shotStroke.Transparency = 0.3
					else
						shotStroke.Color = on and C.lime or C.cyan
						shotStroke.Transparency = on and 0.35 or 0.6
					end
					shotNameLbl.TextColor3 = on and C.ink or C.muted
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
			setWarmup = function(label, summary)
				pcall(function()
					if label then
						trainHintLbl.Text = tostring(label)
						trainHintLbl.TextColor3 = C.mint
						warmBtn.Text = "STOP"
						warmBtn.TextColor3 = C.lime
						warmStroke.Color = C.lime
					else
						warmBtn.Text = "WARMUP"
						warmBtn.TextColor3 = C.mint
						warmStroke.Color = C.mint
						if summary and summary ~= "" then
							trainHintLbl.Text = tostring(summary)
							trainHintLbl.TextColor3 = C.cyan
						else
							trainHintLbl.Text = "Pick one shot. The bot repeats it and gives live feedback. Progress is saved."
							trainHintLbl.TextColor3 = C.muted
						end
					end
				end)
			end,
			setRankGoal = function(goal, curLabel, curMmr, pct, text)
				pcall(function()
					local g = tostring(goal or "None")
					rankGoalLbl.Text = string.upper(g)
					rankGoalLbl.TextColor3 = (g ~= "None") and C.cyan or C.muted
					rankGoalBar.Size = UDim2.new(math.clamp(tonumber(pct) or 0, 0, 1), 0, 1, 0)
					rankGoalBar.BackgroundColor3 = ((tonumber(pct) or 0) >= 1) and C.mint or C.cyan
					rankGoalTxt.Text = tostring(text or "")
				end)
			end,
			playShot = playShot,
			setShotList = function(list)
				pcall(function()
					if type(list) == "table" then
						for i = 1, #list do
							local it = list[i]
							local b = it and shotBtns[it.name]
							if b then
								b.prog.Text = tostring(tonumber(it.h) or 0) .. "/" .. tostring(tonumber(it.a) or 0)
							end
						end
					end
					refreshShotSel()
				end)
			end,
			setHeat = function(heat)
				pcall(function()
					local top = 1
					if type(heat) == "table" then
						for i = 1, 6 do
							local v = tonumber(heat[i]) or 0
							if v > top then
								top = v
							end
						end
						for i = 1, 6 do
							local v = tonumber(heat[i]) or 0
							local f = v / top
							heatBars[i].BackgroundColor3 = (f > 0.66 and C.lime) or ((f > 0.33 and C.mint) or ((f > 0 and C.cyan) or C.dim))
						end
					end
				end)
			end,
			setBoost = function(used, cur)
				pcall(function()
					if cur ~= nil and cur < 30 then
						srvBoost.Text = "LOW " .. tostring(math.floor(cur))
						srvBoost.TextColor3 = C.lime
					else
						srvBoost.Text = tostring(math.floor(used or 0))
						srvBoost.TextColor3 = C.ink
					end
				end)
			end,
			notify = function(text, good, silent)
				pcall(function()
					if not silent then
						playNotif(good and true or false)
					end
					toastLbl.Text = tostring(text)
					local col = good and C.mint or C.lime
					toastLbl.TextColor3 = col
					toastStroke.Color = col
					toast.Visible = true
					toast.Position = UDim2.new(0.5, 0, 0, -44)
					TweenService:Create(toast, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 6) }):Play()
					if good then
						pcall(burstConfetti)
					end
					task.delay(2.3, function()
						TweenService:Create(toast, TweenInfo.new(0.2), { Position = UDim2.new(0.5, 0, 0, -44) }):Play()
						task.delay(0.22, function()
							toast.Visible = false
						end)
					end)
				end)
			end,
			updateStats = function(info)
				pcall(function()
					if not (info and type(info.vals) == "table") then
						return
					end
					for i = 1, math.min(#statVals, #info.vals) do
						statVals[i].Text = tostring(info.vals[i])
					end
					local pct = tonumber(string.match(tostring(info.vals[3] or ""), "(%d+)")) or 0
					winBar.Size = UDim2.new(math.clamp(pct / 100, 0, 1), 0, 1, 0)
					winPctLbl.Text = "WIN " .. tostring(pct) .. "%"
					local rankTxt = "RANK  " .. string.upper(tostring(info.rank or "-"))
					local rk = Stats.data.ranks
					if type(rk) == "table" and #rk >= 2 and tostring(rk[#rk].r) == tostring(info.rank) then
						rankTxt = rankTxt .. "  (was " .. string.upper(tostring(rk[#rk - 1].r)) .. ")"
					end
					rankLbl.Text = rankTxt
					allLbl.Text = tostring(info.all or "")
					local clip = Stats.clipText()
					lastClipLbl.Text = clip and ("LAST  " .. clip) or ""
					if type(info.hist) == "table" then
						for i = 1, 8 do
							local h = info.hist[i] or 3
							histBars[i].BackgroundColor3 = (h == 1 and C.mint) or ((h == 2 and C.cyan) or (h == 0 and C.lime) or C.dim)
						end
					end
					if Stats.data.total then
						youGames.Text = tostring(Stats.data.total.m or 0)
					end
					local seenL, statesL = Learn.count()
					learnLbl.Text = string.format("LEARNED %d of %d cells", seenL, statesL * 2)
					if type(info.rankHist) == "string" then
						rankHistLbl.Text = info.rankHist
					end
					if type(info.maps) == "string" then
						mapLbl.Text = "MAPS  " .. info.maps
					end
					lastSessLbl.Text = lastSessionText()
				end)
			end,
			destroy = function()
				for _, c in ipairs(conns) do
					pcall(function()
						c:Disconnect()
					end)
				end
				conns = {}
				for _, tw in ipairs(tweens) do
					pcall(function()
						tw:Cancel()
					end)
				end
				tweens = {}
				if gui and gui.Parent then
					gui:Destroy()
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
			if Stats.data.total then
				youGames.Text = tostring(Stats.data.total.m or 0)
			end
			if UI.setWarmup then
				UI.setWarmup(nil, (state.warmup and state.warmup.summary) or "")
			end
			if UI.setRankGoal then
				UI.setRankGoal(CONFIG.rankGoal or "None", "-", nil, 0, "SET A GOAL IN QUEUE")
			end
		end)
	end)
	if not ok then
		warn("[sidestrike-wraith] ui error: " .. tostring(err))
	end
end


-- ======================= hook Controls.sample =======================

local origSample = Controls.sample

local function hookedSample()
	local cmd = state.cmd
	local jp = cmd.jump
	local sf = cmd.sflip
	cmd.jump = false
	cmd.sflip = false
	return cmd.sx, cmd.sy, jp, cmd.jh, cmd.boost, cmd.roll, cmd.rroll, sf
end

Controls.sample = hookedSample

-- ======================= lifecycle =======================

local conn
local fpsConn
local stopped = false

stop = function()
	if stopped then
		return
	end
	stopped = true
	state.running = false
	neutral()
	mirror()
	if conn then
		pcall(function()
			conn:Disconnect()
		end)
		conn = nil
	end
	if fpsConn then
		pcall(function()
			fpsConn:Disconnect()
		end)
		fpsConn = nil
	end
	pcall(function()
		Controls.sample = origSample
	end)
	if UI and UI.destroy then
		pcall(UI.destroy)
	end
	pcall(function()
		local s = state.session or {}
		local shots = s.shots or {}
		local total = 0
		for _, v in pairs(shots) do
			total = total + (tonumber(v) or 0)
		end
		local mins = math.floor((os.clock() - (s.startedAt or os.clock())) / 60)
		Stats.data.lastSession = { stalls = s.stalls or 0, bestChain = s.bestChain or 0, goals = s.goals or 0, saves = s.saves or 0, shots = total, shotList = shots, mins = mins, at = os.time() }
		Stats.data.sessions = (tonumber(Stats.data.sessions) or 0) + 1
		Stats.dirty = true
	end)
	pcall(Stats.save)
	pcall(function()
		local info = Stats.summary()
		print("[sidestrike-wraith] " .. tostring(info.all or ""))
	end)
	pcall(function()
		local ls = Stats.data.lastSession
		if type(ls) == "table" then
			print("[sidestrike-wraith] " .. sessionSummary({ stalls = ls.stalls, bestChain = ls.bestChain, goals = ls.goals, saves = ls.saves, shots = ls.shotList }, ls.mins))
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
local fpsWin = { n = 0, t0 = 0, maxDt = 0 }
pcall(function()
	fpsConn = RunService.RenderStepped:Connect(function(dt)
		if not state.running then
			return
		end
		local nowT = os.clock()
		if fpsWin.t0 == 0 then
			fpsWin.t0 = nowT
			fpsWin.n = 0
			fpsWin.maxDt = 0
		end
		fpsWin.n = fpsWin.n + 1
		if dt and dt > fpsWin.maxDt then
			fpsWin.maxDt = dt
		end
		local el = nowT - fpsWin.t0
		if el >= 1 then
			state.fps = math.floor(fpsWin.n / el + 0.5)
			local worst = (fpsWin.maxDt > 0) and math.floor(1 / fpsWin.maxDt + 0.5) or state.fps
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
			fpsWin.t0 = nowT
			fpsWin.n = 0
			fpsWin.maxDt = 0
		end
	end)
end)

conn = RunService.Heartbeat:Connect(function()
	if not state.running then
		return
	end
	local ok = pcall(step)
	if not ok then
		neutral()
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
local LOADER_CMD = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/main/loader.luau"))()'
pcall(function()
	if type(queue_on_teleport) == "function" then
		queue_on_teleport(LOADER_CMD)
	end
end)
local jobId = game.JobId
task.spawn(function()
	while state.running do
		task.wait(1.5)
		pcall(function()
			if game.JobId ~= jobId then
				jobId = game.JobId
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
