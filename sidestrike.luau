--[[
	Sidestrike Wraith v4.7.0
	Free auto play bot for Sidestrike Soccer (Roblox).

	- Safe by default: only Auto Play and Auto Keeper are on.
	- Turn on AI Brain for the full plan search (aerials, stalls, pinches).
	- Reads the ball path with the game's own physics to predict the bounce.
	- Auto queue with mode, size and type (casual / ranked).
	- In-game panel with toggles, sliders, live action and smooth tweens.
	- Light on the CPU: throttled loop, cached calls, zero per-frame tweens.
]]

local VERSION = "4.7.0"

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
	sound = false,
	training = false,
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
local DRILLS = { "free", "aerial", "keeper", "stall" }
-- Rank names confirmed by Esteban from the Ranked 2v2 ladder:
-- Rush Legend 1700+, Apex III 1560-1699, Apex II 1440-1559, Apex I 1320-1439,
-- Hyperdrive III 1220-1319, Hyperdrive II 1120-1219. Lower tiers pending.
local RANKS = { "Safe", "Unranked", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend" }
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
	["Safe"] = { aiBrain = false, aimPost = false, learn = false, humanizer = false, autoQueue = false, training = false, mechLevel = 0, aggro = 0.50, autoKeeper = true, defenseOnly = false, groundOnly = false, stickPower = 0.85, stickSpeed = 0.50 },
	["Aggro"] = { aiBrain = true, aimPost = true, mechLevel = 3, aggro = 1.0, autoKeeper = true, defenseOnly = false, groundOnly = false, stickPower = 1.0, stickSpeed = 0.72 },
	["Defense"] = { aiBrain = true, aimPost = true, mechLevel = 2, aggro = 0.35, autoKeeper = true, defenseOnly = true, groundOnly = false, stickPower = 0.90, stickSpeed = 0.55 },
	["Farm"] = { aiBrain = true, aimPost = false, mechLevel = 1, aggro = 0.60, autoKeeper = true, defenseOnly = false, groundOnly = true, stickPower = 0.90, stickSpeed = 0.55 },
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
local LocalPlayer, PlayerScripts
local World, ClientState, NetBridge, Controls

local okInit, errInit = pcall(function()
	Players = game:GetService("Players")
	ReplicatedStorage = game:GetService("ReplicatedStorage")
	RunService = game:GetService("RunService")
	TweenService = game:GetService("TweenService")
	UserInputService = game:GetService("UserInputService")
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

local function featureKey(zone, heightB, distB, rivalNear, fastB)
	return string.format("%d%d%d%s%s", zone, heightB, distB, rivalNear and "R" or "N", fastB and "F" or "S")
end

-- ======================= stats =======================

local HttpService = nil
pcall(function()
	HttpService = game:GetService("HttpService")
end)

local STATS_FILE = "sidestrike-wraith-stats.json"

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

function Stats.clipText()
	local h = Stats.lastHighlight()
	if not h then
		return nil
	end
	local ok, stamp = pcall(function()
		return os.date("%H:%M:%S", h.t)
	end)
	return string.format("Sidestrike Wraith clip: %s %s (%s) at %s", tostring(h.k), tostring(h.s), tostring(h.m), (ok and stamp) or "?")
end

function Stats.init()
	Stats.data = { v = 1, cv = 2, total = blankStats(), modes = {} }
	pcall(function()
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
		sig = table.concat(vals, "|") .. "|" .. line .. "|" .. rk .. "|" .. all .. "|" .. table.concat(hist, ","),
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
	if lvl == "high" then
		jitter = 0.045
		pauseMin, pauseMax = 14, 30
	elseif lvl == "low" then
		jitter = 0.018
		pauseMin, pauseMax = 60, 120
	end
	return { react = CONFIG.reaction or 0.19, err = CONFIG.failRate or 0.05, pauseMin = pauseMin, pauseMax = pauseMax, jitter = jitter }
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
		Human.jumpBlockedUntil = now + hp.react + rand(0, 0.03)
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
	cmd = { sx = 0, sy = 0, jump = false, jh = false, boost = false, roll = false, rroll = false },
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

local function searchPlan(path, cx, cy, tx, ty, ownGoal, defending, opps, airBonus, groundBonus, allowAir)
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
						best = { ax = ax, ay = ay, p = p, aerial = aerial, score = score }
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

-- returns sx, sy, jp, jh, boost, roll, rroll, action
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

	if state.hesitateUntil > now then
		return 0, 0, false, false, false, false, false, "PAUSE"
	end

	local ownGoal = goalShape(w, team)
	local oppGoal = goalShape(w, team == 1 and 2 or 1)
	local tx, ty = bot.targetX, bot.targetY
	local threat = CONFIG.autoKeeper and (not CONFIG.training) and threatTime(bot.path, ownGoal)
	local defending = threat ~= nil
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

		if bot.lastDodges == 0 and me.dodges > 0 then
			bot.stalls = (bot.stalls or 0) + 1
			if bot.stallStart then
				bot.lastStallMs = math.floor((now - bot.stallStart) * 1000 + 0.5)
				bot.stallStart = nil
			end
		end
		bot.lastDodges = me.dodges

		-- stall / flip reset chain (max 3 per jump); if the ball is very close
		-- skip the extra chain so the shot goes out in the fewest ticks
		local urgentStall = dBall < 3.0
		if CONFIG.aiBrain and (CONFIG.mechLevel or 0) >= 2 and not bot.airReset and by > cy + 0.3 and dBall < 5.5 and dbOu(now) and (bot.stalls or 0) < 3 and not (urgentStall and (bot.stalls or 0) >= 1) then
			local canChain = me.dodges > 0 and (bot.stalls or 0) >= 1 and (bot.stalls or 0) < 3
			local catchTxt = (bvy < -0.5) and "PURPLE CATCH" or nil
			if (me.dodges == 0 or canChain) and not oppNearBall then
				if (bot.stalls or 0) == 0 and bot.stallStart == nil then
					bot.stallStart = now
				end
				if (bot.stalls or 0) >= 2 then
					-- 360 stall: keep spinning around the ball
					action = "360 STALL"
					return 0, 0, false, false, me.boost > 1, true, false, action
				elseif me.us == 1 then
					action = catchTxt or ((bot.stalls or 0) >= 1 and "LADDER STALL" or "STALL")
					local boost = me.boost > 1 and (by - cy) > 2.0
					return 0, 0, false, (now - bot.jumpT) < 0.22, boost, true, false, action
				elseif dBall < 3.6 then
					action = "RESET"
					return 0, 0, false, false, false, false, false, action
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
		local sx, sy = 0, 0
		if defending then
			if d > 1e-3 then
				sx, sy = dx / d, dy / d
			end
		elseif d0 < 3.3 and nAlign > 0.5 then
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
		local canFlip = me.dodges > 0 and (now - bot.jumpT) > 0.12
		if now < bot.pancakeUntil then
			action = "PANCAKE KICKOFF"
		elseif now < bot.goldUntil and canFlip then
			if jumpGate(now, true) then
				jp = true
				bot.goldUntil = 0
				sx, sy = -dx / (d + 1e-6), -dy / (d + 1e-6)
				action = "GOLD KICKOFF"
			end
		elseif me.us == -1 and d < 3.2 and canFlip then
			if jumpGate(now, true) then
				jp = true
				sx, sy = 0, 0
				action = "PURPLE SHOT"
			end
		elseif d < 3.3 and canFlip then
			local special = (bot.stalls or 0) >= 1 or by > 22 or by < cy - 0.3 or me.us == -1
			if (special or nAlign > 0.85) and jumpGate(now, true) then
				jp = true
				bot.flipped = true
				if (bot.stalls or 0) >= 1 then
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
		return sx, sy, jp, jh, boost, false, false, action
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
	local kickoff = math.abs(bx) < 0.9 and by < 2.6 and math.abs(bvx) < 0.4 and math.abs(bvy) < 0.4
	if kickoff and not bot.inKickoff then
		bot.inKickoff = true
		if (CONFIG.mechLevel or 0) >= 1 then
			local r = math.random()
			bot.kickStrat = r < 0.34 and "PANCAKE" or (r < 0.67 and "FAKE" or "GOLD")
		else
			bot.kickStrat = "SIMPLE"
		end
		bot.fakeArmed = bot.kickStrat == "FAKE"
	elseif not kickoff then
		bot.inKickoff = false
	end
	if (not defending) and (not CONFIG.training) and teamSize > 1 and mateCloser then
		local homeX = bx - sign * 7.0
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

	if CONFIG.aiBrain and math.abs(bx) > 21.0 and by < 3.6 and (not defending) then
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
	local allowAir = CONFIG.aiBrain and (CONFIG.mechLevel or 0) >= 1 and not CONFIG.groundOnly
	local plan, stage = nil, nil
	do
		local zone = (bx * sign < -2) and 0 or ((bx * sign > 2) and 2 or 1)
		local heightB = by >= 4.2 and 1 or 0
		local distB = len(bx - cx, by - cy) > 10 and 1 or 0
		local fastB = len(bvx, bvy) > 14
		local bkey = featureKey(zone, heightB, distB, oppNearBall, fastB)
		bot.bucket = bkey
		local airB, grB = 0, 0
		if CONFIG.aiBrain and CONFIG.learn then
			airB = ((Learn.avg(bkey, "aerial") or 0.5) - 0.5) * 0.8
			grB = ((Learn.avg(bkey, "ground") or 0.5) - 0.5) * 0.8
		end
		plan, stage = searchPlan(bot.path, cx, cy, tx, ty, ownGoal, defending, opps, airB, grB, allowAir)
		if not plan and defending then
			plan, stage = searchPlan(bot.path, cx, cy, tx, ty, ownGoal, false, opps, airB, grB, allowAir)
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
			if p.y >= 18 then
				action = "CEILING SHOT"
			elseif p.vy < 0 and p.y > 4 then
				action = "BOUNCE SHOT"
			elseif math.abs(p.x) > 22 then
				action = "BACKBOARD"
			else
				action = "AERIAL"
			end
		elseif kickoff then
			action = bot.kickStrat .. " KICKOFF"
		elseif math.abs(p.x) > 21 then
			action = "PINCH SHOT"
		elseif teamSize > 1 and mateCloser then
			action = "SUPPORT"
		else
			action = "ATTACK"
		end
		if (not defending) and (not plan.aerial) and bp < 4.6 and bp > 3.4 and len(cvx, cvy) < 4 then
			action = "DRIBBLE FLICK"
		end
		if kickoff and bot.kickStrat == "PANCAKE" and bp < 4.4 and bot.jumpT < 0 and jumpGate(now) then
			jp = true
			bot.jumpT = now
			bot.pancakeUntil = now + 0.85
			jh = true
			action = "PANCAKE KICKOFF"
		elseif kickoff and bot.kickStrat == "GOLD" and bp < 3.2 and bot.jumpT < 0 and jumpGate(now) then
			jp = true
			bot.jumpT = now
			bot.goldUntil = now + 0.6
			bot.flipped = false
			action = "GOLD KICKOFF"
		elseif plan.aerial then
			if p.t < 0.72 and bp < 7.2 and bot.jumpT < 0 and jumpGate(now) then
				jp = true
				bot.jumpT = now
				bot.flipped = false
				bot.airReset = false
				bot.stalls = 0
				jh = true
			end
		elseif (CONFIG.mechLevel or 0) >= 1 and (d > 9.5 or (kickoff and d > 5.0 and bot.kickStrat == "FAKE")) and bot.jumpT < 0 and (now - bot.dashAt) > 1.2 and jumpGate(now) then
			jp = true
			bot.jumpT = now
			bot.dashAt = now
			bot.dashUntil = now + 0.5
			bot.dashX = dx / d
			bot.dashY = dy / d
			bot.flipped = true
			action = "DASH"
		elseif (CONFIG.mechLevel or 0) >= 1 and bp < 2.8 and bot.jumpT < 0 and (now - bot.flipShotAt) > 1.0 and align > 0.5 and jumpGate(now) then
			jp = true
			bot.jumpT = now
			bot.flipShotAt = now
			bot.flipped = false
			bot.airReset = false
			bot.stalls = 0
			jh = false
			action = "FLIP SHOT"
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

local function pushCmd(sx, sy, jp, jh, boost, roll, rroll)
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
end

local function neutral()
	local cmd = state.cmd
	cmd.sx, cmd.sy = 0, 0
	cmd.jump, cmd.jh, cmd.boost = false, false, false
	cmd.roll, cmd.rroll = false, false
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
				-- coach: short report of the match
				local m = state.match
				if m and UI and UI.setCoach then
					local txt = string.format("COACH  boost %d  |  aerials %d/%d  |  touches %d  |  out of pos %.0fs", math.floor(m.boost or 0), m.aerialHits or 0, m.aerials or 0, m.touches or 0, m.outOfPos or 0)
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
					UI.setCoach("DRILL " .. string.upper(tostring(CONFIG.drill or "free")) .. "  score " .. tostring(state.drillScore or 0))
				end
				if UI.setClip then
					local clip = Stats.clipText()
					UI.setClip(clip and ("LAST  " .. clip) or "")
				end
				if UI.setHeat and state.match then
					UI.setHeat(state.match.heat)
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
					local okp, rtt = pcall(function()
						return ClientState.netRtt
					end)
					if okp and type(rtt) == "number" then
						state.lastPing = math.floor(rtt * 1000 + 0.5)
					end
					UI.setPing(state.lastPing, state.fps)
				end
				if info.rank and info.rank ~= "-" then
					if state.prevRank and info.rank ~= state.prevRank then
						if type(Stats.data.ranks) ~= "table" then
							Stats.data.ranks = {}
						end
						table.insert(Stats.data.ranks, { r = tostring(info.rank), t = os.time() })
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

	local sx, sy, jp, jh, boost, roll, rroll, action = decide(now)
	if CONFIG.groundOnly then
		jp = false
		jh = false
		boost = false
		roll = false
		rroll = false
	end
	state.action = action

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
		state.match = { boost = 0, aerials = 0, aerialHits = 0, touches = 0, goals = 0, saves = 0, outOfPos = 0, heat = { 0, 0, 0, 0, 0, 0 }, at = now }
		state.lastMyScore = nil
		state.lastMySaves = nil
		state.wasNearBall = false
	end
	if not state.match then
		state.match = { boost = 0, aerials = 0, aerialHits = 0, touches = 0, goals = 0, saves = 0, outOfPos = 0, at = now }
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
				if UI and UI.notify then
					UI.notify("GOAL " .. tostring(myNow) .. "-" .. tostring(opNow), true)
				end
			end
			state.lastMyScore = myNow
			local savesNow = (meInfo and tonumber(meInfo.saves)) or 0
			if state.lastMySaves and savesNow > state.lastMySaves then
				Stats.addHighlight("SAVE", tostring(myNow) .. "-" .. tostring(opNow), modeNow, "")
				state.match.saves = (state.match.saves or 0) + 1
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

	pushCmd(nx, ny, jp, jh, boost, roll, rroll)
	mirror()

	if action ~= state.dirtyAction then
		state.dirtyAction = action
		if UI and UI.setAction then
			UI.setAction(action)
		end
		if UI and UI.setPing then
			local okp, rtt = pcall(function()
				return ClientState.netRtt
			end)
			if okp and type(rtt) == "number" then
				state.lastPing = math.floor(rtt * 1000 + 0.5)
			end
			UI.setPing(state.lastPing, state.fps)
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

local function makeUI()
	if not Instance then
		return nil
	end
	local ok, err = pcall(function()
		local C = {
			ink = Color3.fromRGB(237, 239, 244),
			cream = Color3.fromRGB(7, 7, 11),
			paper = Color3.fromRGB(23, 24, 32),
			lime = Color3.fromRGB(255, 46, 69),
			pink = Color3.fromRGB(255, 46, 69),
			cyan = Color3.fromRGB(76, 201, 255),
			violet = Color3.fromRGB(122, 91, 255),
			dim = Color3.fromRGB(42, 44, 56),
			mint = Color3.fromRGB(59, 229, 138),
		}
		local fTitle = Enum.Font.Bangers
		local fUI = Enum.Font.GothamBold
		local fMono = Enum.Font.Code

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
		local function track(c)
			table.insert(conns, c)
			return c
		end

		local root = new("Frame", gui, {
			Name = "Root",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -18, 0, 18),
			Size = UDim2.new(0, 300, 0, 480),
			BackgroundTransparency = 1,
		})
		pcall(function()
			local vh = workspace.CurrentCamera.ViewportSize.Y
			local sc = Instance.new("UIScale")
			sc.Parent = root
			sc.Scale = clamp(vh / 760, 0.72, 1)
		end)

		-- hard shadow + panel
		local shadow = new("Frame", root, {
			Position = UDim2.new(0, 8, 0, 8),
			Size = UDim2.new(1, -8, 1, -8),
			BackgroundColor3 = C.ink,
			BorderSizePixel = 0,
		})
		new("UICorner", shadow, { CornerRadius = UDim.new(0, 16) })
		local panel = new("Frame", root, {
			Size = UDim2.new(1, -8, 1, -8),
			BackgroundColor3 = C.cream,
			BorderSizePixel = 0,
		})
		new("UICorner", panel, { CornerRadius = UDim.new(0, 16) })
		new("UIStroke", panel, { Color = C.ink, Thickness = 3 })

		-- header with diagonal stripes
		local header = new("Frame", panel, {
			Position = UDim2.new(0, 0, 0, 0),
			Size = UDim2.new(1, 0, 0, 58),
			BackgroundColor3 = C.paper,
			BorderSizePixel = 0,
			ClipsDescendants = true,
		})
		new("UICorner", header, { CornerRadius = UDim.new(0, 14) })
		local stripes = {}
		for k = 1, 8 do
			local st = new("Frame", header, {
				Position = UDim2.new(0, -20 + k * 42, 0, -14),
				Size = UDim2.new(0, 12, 0, 86),
				BackgroundColor3 = C.lime,
				BackgroundTransparency = 0.75,
				BorderSizePixel = 0,
				Rotation = 24,
			})
			stripes[k] = st
		end
		local stripeSpin = 0
		task.spawn(function()
			while state.running and panel.Parent do
				stripeSpin = stripeSpin + 6
				for _, st in ipairs(stripes) do
					st.Rotation = 24 + math.sin(os.clock() * 1.6) * 8
				end
				task.wait(0.06)
			end
		end)

		local title = new("TextLabel", header, {
			Position = UDim2.new(0, 14, 0, 6),
			Size = UDim2.new(0, 160, 0, 28),
			BackgroundTransparency = 1,
			Text = "SIDESTRIKE WRAITH",
			Font = fTitle,
			TextSize = 19,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local subTitle = new("TextLabel", header, {
			Position = UDim2.new(0, 16, 0, 34),
			Size = UDim2.new(0, 170, 0, 16),
			BackgroundTransparency = 1,
			Text = "v" .. VERSION .. "  ·  " .. string.upper(CONFIG.keyHide or "RightShift") .. " HIDE",
			Font = fMono,
			TextSize = 10,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local close = new("TextButton", header, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 30, 0, 30),
			BackgroundColor3 = C.pink,
			BorderSizePixel = 0,
			Text = "–",
			Font = fTitle,
			TextSize = 22,
			TextColor3 = C.ink,
			AutoButtonColor = false,
		})
		new("UICorner", close, { CornerRadius = UDim.new(0, 10) })
		new("UIStroke", close, { Color = C.ink, Thickness = 2.5 })
		local unload = new("TextButton", header, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -46, 0.5, 0),
			Size = UDim2.new(0, 64, 0, 30),
			BackgroundColor3 = C.lime,
			BorderSizePixel = 0,
			Text = "UNLOAD",
			Font = fTitle,
			TextSize = 15,
			TextColor3 = C.ink,
			AutoButtonColor = false,
		})
		new("UICorner", unload, { CornerRadius = UDim.new(0, 10) })
		new("UIStroke", unload, { Color = C.ink, Thickness = 2 })
		unload.MouseButton1Click:Connect(function()
			pcall(function()
				stop()
			end)
		end)

		-- status card (skewed sticker)
		local statusCard = new("Frame", panel, {
			Position = UDim2.new(0, 14, 0, 66),
			Size = UDim2.new(1, -28, 0, 40),
			BackgroundColor3 = C.paper,
			BorderSizePixel = 0,
			Rotation = -1.2,
		})
		new("UICorner", statusCard, { CornerRadius = UDim.new(0, 10) })
		new("UIStroke", statusCard, { Color = C.ink, Thickness = 2.5 })
		local heroGrad = Instance.new("UIGradient")
		heroGrad.Color = ColorSequence.new(Color3.fromRGB(255, 46, 69), Color3.fromRGB(110, 14, 30))
		heroGrad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0.85) })
		heroGrad.Rotation = 20
		heroGrad.Parent = statusCard
		local statBadge = new("Frame", statusCard, {
			Position = UDim2.new(0, 10, 0, 9),
			Size = UDim2.new(0, 74, 0, 22),
			BackgroundColor3 = C.cyan,
			BorderSizePixel = 0,
		})
		new("UICorner", statBadge, { CornerRadius = UDim.new(0, 8) })
		new("UIStroke", statBadge, { Color = C.ink, Thickness = 2 })
		local statusLbl = new("TextLabel", statBadge, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "LOBBY",
			Font = fTitle,
			TextSize = 14,
			TextColor3 = C.ink,
		})
		local actionLbl = new("TextLabel", statusCard, {
			Position = UDim2.new(0, 92, 0, 2),
			Size = UDim2.new(1, -170, 0, 20),
			BackgroundTransparency = 1,
			Text = "AERIAL",
			Font = fTitle,
			TextSize = 15,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local pingLbl = new("TextLabel", statusCard, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 4),
			Size = UDim2.new(0, 86, 0, 16),
			BackgroundTransparency = 1,
			Text = "",
			Font = fMono,
			TextSize = 10,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		local boostLbl = new("TextLabel", statusCard, {
			Position = UDim2.new(0, 92, 0, 20),
			Size = UDim2.new(1, -180, 0, 16),
			BackgroundTransparency = 1,
			Text = "",
			Font = fMono,
			TextSize = 10,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local clockLbl = new("TextLabel", statusCard, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 20),
			Size = UDim2.new(0, 86, 0, 16),
			BackgroundTransparency = 1,
			Text = "",
			Font = fMono,
			TextSize = 10,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Right,
		})

		-- tabs
		local tabNames = { "AUTO", "QUEUE", "TUNE", "STATS" }
		local tabs = {}
		local pages = {}
		local activeTab = "AUTO"
		local tabY = 112
		local tabW = 63
		for i, name in ipairs(tabNames) do
			local b = new("TextButton", panel, {
				Position = UDim2.new(0, 14 + (i - 1) * (tabW + 6), 0, tabY),
				Size = UDim2.new(0, tabW, 0, 26),
				BackgroundColor3 = (name == activeTab) and C.pink or C.paper,
				BorderSizePixel = 0,
				Text = name,
				Font = fTitle,
				TextSize = 14,
				TextColor3 = C.ink,
				AutoButtonColor = false,
			})
			new("UICorner", b, { CornerRadius = UDim.new(0, 10) })
			new("UIStroke", b, { Color = C.ink, Thickness = 2.2 })
			tabs[name] = b
		end

		local pageY = tabY + 34
		local pageH = 328
		for _, name in ipairs(tabNames) do
			pages[name] = new("Frame", panel, {
				Position = UDim2.new(0, 0, 0, pageY),
				Size = UDim2.new(1, 0, 0, pageH),
				BackgroundTransparency = 1,
				Visible = (name == activeTab),
			})
		end

		local toggles = {}
		local sliders = {}
		local function newRow(parent, i, h)
			local row = new("Frame", parent, {
				Position = UDim2.new(0, 14, 0, (i - 1) * 32),
				Size = UDim2.new(1, -28, 0, 30),
				BackgroundColor3 = C.paper,
				BorderSizePixel = 0,
				BackgroundTransparency = 1,
			})
			return row
		end
		local function addToggle(parent, i, key, label)
			local row = newRow(parent, i, 34)
			new("TextLabel", row, {
				Position = UDim2.new(0, 6, 0, 0),
				Size = UDim2.new(1, -70, 1, 0),
				BackgroundTransparency = 1,
				Text = label,
				Font = fUI,
				TextSize = 13,
				TextColor3 = C.ink,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			local track = new("Frame", row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -6, 0.5, 0),
				Size = UDim2.new(0, 46, 0, 24),
				BackgroundColor3 = C.dim,
				BorderSizePixel = 0,
			})
			new("UICorner", track, { CornerRadius = UDim.new(1, 0) })
			new("UIStroke", track, { Color = C.ink, Thickness = 2.2 })
			local knob = new("Frame", track, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 2, 0.5, 0),
				Size = UDim2.new(0, 18, 0, 18),
				BackgroundColor3 = C.cream,
				BorderSizePixel = 0,
			})
			new("UICorner", knob, { CornerRadius = UDim.new(1, 0) })
			new("UIStroke", knob, { Color = C.ink, Thickness = 2 })
			local function refresh(anim)
				local on = CONFIG[key] == true
				local pos = on and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
				local col = on and C.lime or C.dim
				if anim then
					knob.Size = UDim2.new(0, 26, 0, 18)
					TweenService:Create(knob, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = pos, Size = UDim2.new(0, 18, 0, 18) }):Play()
					TweenService:Create(track, TweenInfo.new(0.18), { BackgroundColor3 = col }):Play()
				else
					knob.Position = pos
					track.BackgroundColor3 = col
				end
			end
			track.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					CONFIG[key] = not CONFIG[key]
					refresh(true)
					pcall(Stats.save)
				end
			end)
			refresh(false)
			toggles[key] = refresh
		end
		local function addSelector(parent, i, label, values, key, display, onChange)
			local row = newRow(parent, i, 34)
			new("TextLabel", row, {
				Position = UDim2.new(0, 6, 0, 0),
				Size = UDim2.new(1, -150, 1, 0),
				BackgroundTransparency = 1,
				Text = label,
				Font = fUI,
				TextSize = 13,
				TextColor3 = C.ink,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			local val = new("TextLabel", row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -34, 0.5, 0),
				Size = UDim2.new(0, 100, 0, 22),
				BackgroundTransparency = 1,
				Text = "",
				Font = fTitle,
				TextSize = 15,
				TextColor3 = C.ink,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			local function mk(txt, ax, off)
				local b = new("TextButton", row, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, off, 0.5, 0),
					Size = UDim2.new(0, 24, 0, 24),
					BackgroundColor3 = C.cyan,
					BorderSizePixel = 0,
					Text = txt,
					Font = fTitle,
					TextSize = 15,
					TextColor3 = C.ink,
					AutoButtonColor = false,
				})
				new("UICorner", b, { CornerRadius = UDim.new(0, 8) })
				new("UIStroke", b, { Color = C.ink, Thickness = 2 })
				return b
			end
			local left = mk("<", 1, -34)
			local right = mk(">", 1, -6)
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
		end
		local function addSliderUI(parent, i, label, key, minV, maxV, fmt)
			local row = newRow(parent, i, 34)
			new("TextLabel", row, {
				Position = UDim2.new(0, 6, 0, 0),
				Size = UDim2.new(1, -60, 1, 0),
				BackgroundTransparency = 1,
				Text = label,
				Font = fUI,
				TextSize = 13,
				TextColor3 = C.ink,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			local val = new("TextLabel", row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -6, 0.5, 0),
				Size = UDim2.new(0, 60, 0, 20),
				BackgroundTransparency = 1,
				Text = "",
				Font = fMono,
				TextSize = 11,
				TextColor3 = C.ink,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			local track = new("Frame", row, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 118, 0.5, 0),
				Size = UDim2.new(1, -190, 0, 8),
				BackgroundColor3 = C.dim,
				BorderSizePixel = 0,
			})
			new("UICorner", track, { CornerRadius = UDim.new(1, 0) })
			new("UIStroke", track, { Color = C.ink, Thickness = 2 })
			local fill = new("Frame", track, {
				Size = UDim2.new(0.5, 0, 1, 0),
				BackgroundColor3 = C.pink,
				BorderSizePixel = 0,
			})
			new("UICorner", fill, { CornerRadius = UDim.new(1, 0) })
			local knob = new("Frame", track, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				Size = UDim2.new(0, 16, 0, 16),
				BackgroundColor3 = C.cream,
				BorderSizePixel = 0,
				Rotation = 45,
			})
			new("UICorner", knob, { CornerRadius = UDim.new(0, 4) })
			new("UIStroke", knob, { Color = C.ink, Thickness = 2 })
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
					TweenService:Create(knob, TweenInfo.new(0.12), { Rotation = 135 }):Play()
					fromX(input.Position.X)
				end
			end)
			track(UserInputService.InputChanged:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					fromX(input.Position.X)
				end
			end))
			track(UserInputService.InputEnded:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
					dragging = false
					pcall(Stats.save)
					TweenService:Create(knob, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 45 }):Play()
				end
			end))
			apply(CONFIG[key])
			sliders[key] = apply
		end

		-- AUTO page
		local pA = pages["AUTO"]
		addToggle(pA, 1, "autoPlay", "Auto Play")
		addToggle(pA, 2, "autoKeeper", "Auto Keeper")
		addToggle(pA, 3, "aiBrain", "AI Brain")
		addToggle(pA, 4, "aimPost", "Aim At Post")
		addToggle(pA, 5, "learn", "Learning")
		addToggle(pA, 6, "humanizer", "Humanizer")
		addToggle(pA, 7, "groundOnly", "Ground Only")
		addToggle(pA, 8, "defenseOnly", "Defense Only")
		addToggle(pA, 9, "sound", "Sounds")
		addToggle(pA, 10, "training", "Training")

		-- QUEUE page
		local pQ = pages["QUEUE"]
		addToggle(pQ, 1, "autoQueue", "Auto Queue")
		addSelector(pQ, 2, "Mode", MODES, "queueMode", function(v)
			return string.upper(v)
		end)
		addSelector(pQ, 3, "Team Size", SIZES, "queueSize")
		addSelector(pQ, 4, "Type", { "casual", "ranked" }, "queueType", function(v)
			return string.upper(v)
		end)
		addSelector(pQ, 5, "Legit Level", { "low", "normal", "high" }, "humanizerLevel", function(v)
			return string.upper(v)
		end)
		addSelector(pQ, 6, "Rank Preset", RANKS, "rankPreset", function(v)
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
		addSelector(pQ, 7, "Profile", { "Safe", "Aggro", "Defense", "Farm" }, "profile", function(v)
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

		-- TUNE page
		local pT = pages["TUNE"]
		addSliderUI(pT, 1, "Stick Power", "stickPower", 0.4, 1, function(v)
			return tostring(math.floor(v * 100 + 0.5)) .. "%"
		end)
		addSliderUI(pT, 2, "Stick Speed", "stickSpeed", 0.2, 1, function(v)
			return tostring(math.floor(v * 100 + 0.5)) .. "%"
		end)
		addSelector(pT, 3, "Key Auto Play", KEYS, "keyAutoPlay", function(v)
			return string.upper(v)
		end, function(v)
			if CONFIG.keyHide == v then
				CONFIG.keyHide = (v == "LeftShift") and "RightShift" or "LeftShift"
			end
			subTitle.Text = "v" .. VERSION .. "  ·  " .. string.upper(CONFIG.keyHide or "RightShift") .. " HIDE"
		end)
		addSelector(pT, 4, "Key Hide", KEYS, "keyHide", function(v)
			return string.upper(v)
		end, function(v)
			if CONFIG.keyAutoPlay == v then
				CONFIG.keyAutoPlay = (v == "LeftShift") and "RightShift" or "LeftShift"
			end
			subTitle.Text = "v" .. VERSION .. "  ·  " .. string.upper(CONFIG.keyHide or "RightShift") .. " HIDE"
		end)
		addSelector(pT, 5, "Drill", DRILLS, "drill", function(v)
			return string.upper(v)
		end)
		local function addButton(parent, x, y, w, label, color, fn)
			local b = new("TextButton", parent, {
				Position = UDim2.new(0, x, 0, y),
				Size = UDim2.new(0, w, 0, 28),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				Text = label,
				Font = fTitle,
				TextSize = 15,
				TextColor3 = C.ink,
				AutoButtonColor = false,
			})
			new("UICorner", b, { CornerRadius = UDim.new(0, 9) })
			new("UIStroke", b, { Color = C.ink, Thickness = 2.2 })
			b.MouseButton1Click:Connect(function()
				pcall(fn)
			end)
			return b
		end
		addButton(pT, 16, 166, 120, "EXPORT MODEL", C.cyan, function()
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
		addButton(pT, 146, 166, 120, "IMPORT MODEL", C.cyan, function()
			if type(getclipboard) ~= "function" then
				UI.notify("NO CLIPBOARD", false)
				return
			end
			local raw = getclipboard()
			local ok, dec = pcall(function()
				return HttpService:JSONDecode(raw)
			end)
			if ok and type(dec) == "table" and type(dec.brain) == "table" then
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
		local infoLbl = new("TextLabel", pT, {
			Position = UDim2.new(0, 20, 0, 204),
			Size = UDim2.new(1, -40, 0, 100),
			BackgroundTransparency = 1,
			Text = "End unloads the script.\nKeys and drill are saved to disk.\nTraining + Drill shows a score in STATS.",
			Font = fMono,
			TextSize = 11,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
		})

		-- STATS page
		local pS = pages["STATS"]
		local winBarBg = new("Frame", pS, {
			Position = UDim2.new(0, 16, 0, 6),
			Size = UDim2.new(1, -32, 0, 22),
			BackgroundColor3 = C.dim,
			BorderSizePixel = 0,
		})
		new("UICorner", winBarBg, { CornerRadius = UDim.new(1, 0) })
		new("UIStroke", winBarBg, { Color = C.ink, Thickness = 2 })
		local winBar = new("Frame", winBarBg, {
			Size = UDim2.new(0, 0, 1, 0),
			BackgroundColor3 = C.lime,
			BorderSizePixel = 0,
		})
		new("UICorner", winBar, { CornerRadius = UDim.new(1, 0) })
		local winPctLbl = new("TextLabel", winBarBg, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "WIN 0%",
			Font = fTitle,
			TextSize = 15,
			TextColor3 = C.ink,
		})
		local statVals = {}
		local statNames = { "WINS", "LOSSES", "STREAK", "BEST", "GOALS", "SAVES", "AVG", "GAMES" }
		for i = 1, 8 do
			local cx = 12 + ((i - 1) % 4) * 69
			local cy = 34 + math.floor((i - 1) / 4) * 46
			local card = new("Frame", pS, {
				Position = UDim2.new(0, cx, 0, cy),
				Size = UDim2.new(0, 64, 0, 40),
				BackgroundColor3 = C.paper,
				BorderSizePixel = 0,
				Rotation = (i % 2 == 0) and 1.6 or -1.6,
			})
			new("UICorner", card, { CornerRadius = UDim.new(0, 9) })
			new("UIStroke", card, { Color = C.ink, Thickness = 2 })
			statVals[i] = new("TextLabel", card, {
				Position = UDim2.new(0, 0, 0, 1),
				Size = UDim2.new(1, 0, 0, 20),
				BackgroundTransparency = 1,
				Text = "0",
				Font = fTitle,
				TextSize = 20,
				TextColor3 = C.ink,
			})
			new("TextLabel", card, {
				Position = UDim2.new(0, 0, 0, 23),
				Size = UDim2.new(1, 0, 0, 12),
				BackgroundTransparency = 1,
				Text = statNames[i],
				Font = fUI,
				TextSize = 8,
				TextColor3 = C.ink,
			})
		end
		local rankLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 16, 0, 132),
			Size = UDim2.new(1, -32, 0, 18),
			BackgroundTransparency = 1,
			Text = "",
			Font = fTitle,
			TextSize = 15,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local allLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 16, 0, 146),
			Size = UDim2.new(1, -32, 0, 26),
			BackgroundTransparency = 1,
			Text = "",
			Font = fMono,
			TextSize = 9,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})
		local rivalLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 16, 0, 174),
			Size = UDim2.new(1, -32, 0, 14),
			BackgroundTransparency = 1,
			Text = "",
			Font = fMono,
			TextSize = 9,
			TextColor3 = C.cyan,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local coachLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 16, 0, 190),
			Size = UDim2.new(1, -32, 0, 26),
			BackgroundTransparency = 1,
			Text = "COACH  waiting for a match",
			Font = fMono,
			TextSize = 9,
			TextColor3 = C.mint,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})
		local histBars = {}
		for i = 1, 8 do
			local bar = new("Frame", pS, {
				Position = UDim2.new(0, 16 + (i - 1) * 33, 0, 220),
				Size = UDim2.new(0, 27, 0, 14),
				BackgroundColor3 = C.dim,
				BorderSizePixel = 0,
			})
			new("UICorner", bar, { CornerRadius = UDim.new(0, 5) })
			new("UIStroke", bar, { Color = C.ink, Thickness = 1.8 })
			histBars[i] = bar
		end
		local resetBtn = new("TextButton", pS, {
			Position = UDim2.new(0, 16, 0, 242),
			Size = UDim2.new(0, 96, 0, 28),
			BackgroundColor3 = C.pink,
			BorderSizePixel = 0,
			Text = "RESET",
			Font = fTitle,
			TextSize = 16,
			TextColor3 = C.ink,
			AutoButtonColor = false,
		})
		new("UICorner", resetBtn, { CornerRadius = UDim.new(0, 9) })
		new("UIStroke", resetBtn, { Color = C.ink, Thickness = 2.2 })
		resetBtn.MouseButton1Click:Connect(function()
			pcall(Stats.reset)
		end)
		local clipBtn = new("TextButton", pS, {
			Position = UDim2.new(0, 120, 0, 242),
			Size = UDim2.new(0, 150, 0, 28),
			BackgroundColor3 = C.cyan,
			BorderSizePixel = 0,
			Text = "COPY LAST CLIP",
			Font = fTitle,
			TextSize = 15,
			TextColor3 = C.ink,
			AutoButtonColor = false,
		})
		new("UICorner", clipBtn, { CornerRadius = UDim.new(0, 9) })
		new("UIStroke", clipBtn, { Color = C.ink, Thickness = 2.2 })
		clipBtn.MouseButton1Click:Connect(function()
			pcall(function()
				local txt = Stats.clipText()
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
		local lastClipLbl = new("TextLabel", pS, {
			Position = UDim2.new(0, 16, 0, 276),
			Size = UDim2.new(1, -32, 0, 30),
			BackgroundTransparency = 1,
			Text = "",
			Font = fMono,
			TextSize = 9,
			TextColor3 = C.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})
		local heatBars = {}
		for i = 1, 6 do
			local hb = new("Frame", pS, {
				Position = UDim2.new(0, 16 + (i - 1) * 44, 0, 308),
				Size = UDim2.new(0, 40, 0, 14),
				BackgroundColor3 = C.dim,
				BorderSizePixel = 0,
			})
			new("UICorner", hb, { CornerRadius = UDim.new(0, 5) })
			new("UIStroke", hb, { Color = C.ink, Thickness = 1.6 })
			heatBars[i] = hb
		end

		-- tab switching with cascade (items slide back to their saved base spot)
		local tabBase = {}
		local function showTab(name)
			if activeTab == name then
				return
			end
			activeTab = name
			for n, b in pairs(tabs) do
				TweenService:Create(b, TweenInfo.new(0.14), { BackgroundColor3 = (n == name) and C.pink or C.paper }):Play()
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
		for name, b in pairs(tabs) do
			b.MouseButton1Click:Connect(function()
				TweenService:Create(b, TweenInfo.new(0.08), { Position = b.Position + UDim2.new(0, 0, 0, 3) }):Play()
				task.delay(0.09, function()
					TweenService:Create(b, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = b.Position - UDim2.new(0, 0, 0, 3) }):Play()
				end)
				showTab(name)
			end)
			b.MouseEnter:Connect(function()
				TweenService:Create(b, TweenInfo.new(0.12), { Size = UDim2.new(0, tabW, 0, 29) }):Play()
			end)
			b.MouseLeave:Connect(function()
				TweenService:Create(b, TweenInfo.new(0.12), { Size = UDim2.new(0, tabW, 0, 26) }):Play()
			end)
		end

		-- toast + confetti
		local toast = new("Frame", root, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, -44),
			Size = UDim2.new(0, 190, 0, 34),
			BackgroundColor3 = C.lime,
			BorderSizePixel = 0,
			Visible = false,
			Rotation = -2,
		})
		new("UICorner", toast, { CornerRadius = UDim.new(0, 10) })
		new("UIStroke", toast, { Color = C.ink, Thickness = 2.5 })
		local toastLbl = new("TextLabel", toast, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			Font = fTitle,
			TextSize = 20,
			TextColor3 = C.ink,
		})
		local confetti = {}
		for i = 1, 14 do
			local c = new("Frame", root, {
				Size = UDim2.new(0, 8, 0, 12),
				BackgroundColor3 = ({ C.lime, C.pink, C.cyan, C.violet })[(i % 4) + 1],
				BorderSizePixel = 0,
				Visible = false,
				Rotation = i * 27,
			})
			local st = new("UIStroke", c, { Color = C.ink, Thickness = 1.2 })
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
		local function shake()
			local base = root.Position
			for k = 1, 6 do
				local off = (k % 2 == 0) and 5 or -5
				TweenService:Create(root, TweenInfo.new(0.05), { Position = base + UDim2.new(0, off, 0, 0) }):Play()
				task.wait(0.05)
			end
			TweenService:Create(root, TweenInfo.new(0.08), { Position = base }):Play()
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
			TextColor3 = C.ink,
			AutoButtonColor = false,
			Visible = false,
		})
		new("UICorner", pill, { CornerRadius = UDim.new(1, 0) })
		new("UIStroke", pill, { Color = C.ink, Thickness = 3 })
		local scaleP = Instance.new("UIScale")
		scaleP.Parent = panel
		local scaleS = Instance.new("UIScale")
		scaleS.Parent = shadow
		local scalePill = Instance.new("UIScale")
		scalePill.Parent = pill
		local collapsed = false
		local function setCollapsed(v)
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
		pill.MouseButton1Click:Connect(function()
			setCollapsed(false)
		end)

		-- drag + tilt
		local dragging = false
		local dragOff = Vector2.new(0, 0)
		local tiltBase = Instance.new("UIScale")
		header.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragOff = Vector2.new(input.Position.X - root.AbsolutePosition.X, input.Position.Y - root.AbsolutePosition.Y)
			end
		end)
		track(UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				root.Position = UDim2.new(0, input.Position.X - dragOff.X, 0, input.Position.Y - dragOff.Y)
			end
		end))
		track(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end))
		track(UserInputService.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement and not dragging and state.running then
				local rx = root.AbsolutePosition.X
				local rw = root.AbsoluteSize.X
				if rw > 0 then
					local rel = clamp(((input.Position.X - rx) / rw - 0.5) * 2, -1, 1)
					root.Rotation = rel * 0.9
				end
			end
		end))

		track(UserInputService.InputBegan:Connect(function(input, processed)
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

		UI = {
			gui = gui,
			setAction = function(txt)
				pcall(function()
					actionLbl.Text = tostring(txt)
				end)
			end,
			setStatus = function(txt)
				pcall(function()
					statusLbl.Text = tostring(txt)
				end)
			end,
			setPing = function(ms, fps)
				pcall(function()
					local p = {}
					if fps then
						table.insert(p, tostring(fps) .. "FPS")
					end
					if ms then
						table.insert(p, tostring(ms) .. "ms")
					end
					pingLbl.Text = table.concat(p, " ")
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
					subTitle.Text = "v" .. VERSION .. "  ->  v" .. tostring(ver) .. " READY"
					subTitle.TextColor3 = C.mint
				end)
			end,
			setClip = function(txt)
				pcall(function()
					lastClipLbl.Text = tostring(txt or "")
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
						boostLbl.Text = "LOW BOOST " .. tostring(math.floor(cur))
						boostLbl.TextColor3 = C.lime
					else
						boostLbl.Text = "BOOST USED " .. tostring(math.floor(used or 0))
						boostLbl.TextColor3 = C.ink
					end
				end)
			end,
			notify = function(text, good)
				pcall(function()
					toastLbl.Text = tostring(text)
					toast.BackgroundColor3 = good and C.lime or C.pink
					toast.Visible = true
					toast.Position = UDim2.new(0.5, 0, 0, -44)
					TweenService:Create(toast, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 6) }):Play()
					if good then
						pcall(burstConfetti)
						task.spawn(function()
							pcall(shake)
						end)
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
							histBars[i].BackgroundColor3 = (h == 1 and C.lime) or ((h == 2 and C.cyan) or (h == 0 and C.pink) or C.dim)
						end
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
				if gui and gui.Parent then
					gui:Destroy()
				end
			end,
		}
		pcall(function()
			UI.setStatus(state.status)
			UI.setAction(state.action)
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
	cmd.jump = false
	return cmd.sx, cmd.sy, jp, cmd.jh, cmd.boost, cmd.roll, cmd.rroll, false
end

Controls.sample = hookedSample

-- ======================= lifecycle =======================

local conn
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
	pcall(function()
		Controls.sample = origSample
	end)
	if UI and UI.destroy then
		pcall(UI.destroy)
	end
	pcall(function()
		local info = Stats.summary()
		print("[sidestrike-wraith] " .. tostring(info.all or ""))
	end)
	genv.SidestrikeWraith = nil
end

genv.SidestrikeWraith = {
	version = VERSION,
	running = true,
	stop = stop,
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

conn = RunService.Heartbeat:Connect(function()
	if not state.running then
		return
	end
	state.frameCount = (state.frameCount or 0) + 1
	local nowT = os.clock()
	if not state.fpsAt then
		state.fpsAt = nowT
	elseif nowT - state.fpsAt >= 1 then
		state.fps = math.floor(state.frameCount / (nowT - state.fpsAt) + 0.5)
		state.frameCount = 0
		state.fpsAt = nowT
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
