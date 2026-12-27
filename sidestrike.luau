--[[
	Sidestrike Wraith v2.0.0
	Free auto play bot for Sidestrike Soccer (Roblox).

	- Utility AI brain: picks the best action every tick (attack, shoot,
	  aerial, keeper, clear, support, stall reset).
	- Mechanics: ground hit, flip shot, aerial flip, double jump,
	  clear, keeper hold/rush, boost control, stall / flip reset.
	- Reads the ball path with the game's own physics to predict the bounce.
	- Auto queue with mode, size and type (casual / ranked).
	- In-game panel with toggles, sliders, live action and smooth tweens.
	- Light on the CPU: throttled loop, cached calls, zero per-frame tweens.
]]

local VERSION = "3.6.0"

local CONFIG = {
	enabled = true,
	autoPlay = true,
	autoKeeper = true,
	aimPost = true,
	autoQueue = true,
	aiBrain = true,
	humanizer = true,
	humanizerLevel = "normal",
	reaction = 0.155,
	failRate = 0.01,
	precision = 1.0,
	mechLevel = 3,
	aggro = 1.0,
	rankPreset = "Rush Legend",
	sound = true,
	training = false,
	profile = "balanced",
	stickPower = 0.9,
	stickSpeed = 0.55,
	queueMode = "soccar",
	queueSize = 2,
	queueType = "casual",
}

local MODES = { "soccar", "hoops", "heatseeker", "volleyball", "snowday" }
local SIZES = { 1, 2, 3 }
-- Rank names confirmed by Esteban from the Ranked 2v2 ladder:
-- Rush Legend 1700+, Apex III 1560-1699, Apex II 1440-1559, Apex I 1320-1439,
-- Hyperdrive III 1220-1319, Hyperdrive II 1120-1219. Lower tiers pending.
local RANKS = { "Unranked", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend" }
local RANK_PRESETS = {
	["Unranked"] = { reaction = 0.30, failRate = 0.20, precision = 0.45, mechLevel = 0, aggro = 0.30, stickPower = 0.70, stickSpeed = 0.35, aimPost = false },
	["Hyperdrive II"] = { reaction = 0.24, failRate = 0.10, precision = 0.65, mechLevel = 1, aggro = 0.55, stickPower = 0.84, stickSpeed = 0.48, aimPost = true },
	["Hyperdrive III"] = { reaction = 0.22, failRate = 0.07, precision = 0.75, mechLevel = 2, aggro = 0.65, stickPower = 0.88, stickSpeed = 0.52, aimPost = true },
	["Apex I"] = { reaction = 0.19, failRate = 0.04, precision = 0.87, mechLevel = 3, aggro = 0.78, stickPower = 0.92, stickSpeed = 0.58, aimPost = true },
	["Apex II"] = { reaction = 0.18, failRate = 0.03, precision = 0.90, mechLevel = 3, aggro = 0.82, stickPower = 0.94, stickSpeed = 0.60, aimPost = true },
	["Apex III"] = { reaction = 0.17, failRate = 0.025, precision = 0.93, mechLevel = 3, aggro = 0.86, stickPower = 0.96, stickSpeed = 0.62, aimPost = true },
	["Rush Legend"] = { reaction = 0.155, failRate = 0.01, precision = 1.0, mechLevel = 3, aggro = 1.0, stickPower = 1.0, stickSpeed = 0.72, aimPost = true },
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


-- ======================= stats =======================

local HttpService = nil
pcall(function()
	HttpService = game:GetService("HttpService")
end)

local STATS_FILE = "sidestrike-wraith-stats.json"

local Stats = {
	data = { v = 1, total = nil, modes = {} },
	lastResult = nil,
	sessionW = 0,
	sessionL = 0,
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
	pcall(function()
		local cfg = {}
		for k, v in pairs(CONFIG) do
			if type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
				cfg[k] = v
			end
		end
		Stats.data.config = cfg
		if HttpService and type(writefile) == "function" then
			writefile(STATS_FILE, HttpService:JSONEncode(Stats.data))
		end
	end)
end

function Stats.init()
	Stats.data.total = blankStats()
	Stats.data.modes = {}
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
					if type(dec.config) == "table" then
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
	Stats.save()
end

function Stats.reset()
	Stats.data.total = blankStats()
	Stats.data.modes = {}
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
	local lastTxt = ""
	if type(Stats.data.history) == "table" and #Stats.data.history > 0 then
		local h = Stats.data.history[#Stats.data.history]
		local tag = h.w == 1 and "W" or ((h.d == 1) and "D" or "L")
		lastTxt = string.format("  |  LAST %s %d-%d", tag, h.my or 0, h.op or 0)
	end
	local all = string.format("ALL %d games  %dW %dL  %d goals%s  |  S %dW %dL", t.m or 0, t.w or 0, t.l or 0, t.g or 0, lastTxt, Stats.sessionW or 0, Stats.sessionL or 0)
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

local function humanize(now, sx, sy, jp, jh, boost, roll, rroll)
	if not CONFIG.humanizer then
		return sx, sy, jp, jh, boost, roll, rroll
	end
	local hp = humanizerParams()
	-- reaction + jump cooldown + occasional miss
	if jp then
		if now < Human.jumpBlockedUntil then
			jp = false
		else
			Human.jumpBlockedUntil = now + hp.react + rand(0, 0.03)
			Human.lastJumpAt = now
			if math.random() < hp.err then
				jp = false
			end
		end
	end
	-- stick: tiny hand tremor + keep values away from 0/1 exact copies
	local jx = rand(-hp.jitter, hp.jitter)
	local jy = rand(-hp.jitter, hp.jitter)
	sx = clamp(sx + jx, -1, 1)
	sy = clamp(sy + jy, -1, 1)
	-- rate limit: stick may not change more than 60 times per second (30 Hz loop already)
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

local state = {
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

local function searchPlan(path, cx, cy, tx, ty, ownGoal, defending, opps)
	local best, bestScore = nil, -1e9
	local stage, stageDef = nil, 1e9
	for i = 3, #path, 3 do
		local p = path[i]
		local dx, dy = tx - p.x, ty - p.y
		local dl = len(dx, dy)
		if dl > 1e-3 then
			dx, dy = dx / dl, dy / dl
		end
		local aerial = p.y >= 4.2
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
						score = 1.0 + math.min(p.y, 12) * 0.02 - p.t * 0.30
					else
						score = 0.55 - p.t * 0.30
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
		if CONFIG.aiBrain and (CONFIG.mechLevel or 3) >= 2 and not bot.airReset and by > cy + 0.3 and dBall < 5.5 and dbOu(now) and (bot.stalls or 0) < 3 and not (urgentStall and (bot.stalls or 0) >= 1) then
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

		if now < bot.dashUntil and me.dodges > 0 and (now - bot.jumpT) > 0.08 then
			bot.dashUntil = 0
			return bot.dashX, bot.dashY, true, false, true, false, false, "DASH"
		end

		local lead = 0.05
		local dx, dy = bx + bvx * lead - cx, by + bvy * lead - cy
		local d = len(dx, dy)
		local sx, sy = 0, 0
		if d > 1e-3 then
			sx, sy = dx / d, dy / d
		end
		local boost = me.boost > 1 and ((now - bot.jumpT) > 0.12 or d > 2.5)
		local jh = (now - bot.jumpT) < 0.22
		local jp = false
		local canFlip = me.dodges > 0 and (now - bot.jumpT) > 0.12
		if now < bot.pancakeUntil then
			action = "PANCAKE KICKOFF"
		elseif now < bot.goldUntil and canFlip then
			jp = true
			bot.goldUntil = 0
			sx, sy = -dx / (d + 1e-6), -dy / (d + 1e-6)
			action = "GOLD KICKOFF"
		elseif me.us == -1 and d < 3.2 and canFlip then
			jp = true
			sx, sy = 0, 0
			action = "PURPLE SHOT"
		elseif d < 3.3 and canFlip then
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
		if action == "AIR" then
			action = "FLY"
		end
		return sx, sy, jp, jh, boost, false, false, action
	end

	-- ============ on the ground ============
	local defending = threat ~= nil
	local sign = (team == 1) and 1 or -1
	local kickoff = math.abs(bx) < 0.9 and by < 2.6 and math.abs(bvx) < 0.4 and math.abs(bvy) < 0.4
	if kickoff and not bot.inKickoff then
		bot.inKickoff = true
		if (CONFIG.mechLevel or 3) >= 1 then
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
			return hdx / hd, hdy / hd, false, false, hd > 6 and me.boost > 20, false, false, "SUPPORT"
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
		if bpw < 3.4 and bot.jumpT < 0 and (now - bot.flipShotAt) > 0.9 then
			pjp = true
			bot.jumpT = now
			bot.flipShotAt = now
			bot.flipped = false
		end
		return psx, psy, pjp, pjp, pd > 2 and me.boost > 1, false, false, "WALL PINCH"
	end

	local plan, stage = nil, nil
	if CONFIG.aiBrain then
		plan, stage = searchPlan(bot.path, cx, cy, tx, ty, ownGoal, defending, opps)
		if not plan and defending then
			plan, stage = searchPlan(bot.path, cx, cy, tx, ty, ownGoal, false, opps)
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
						return dxs / dsl, dys / dsl, false, false, dsl > 5 and me.boost > 10, false, false, "SHADOW"
					end
				end
			end
		end
		local dx, dy = plan.ax - cx, plan.ay - cy
		local d = len(dx, dy)
		if d > 1e-3 then
			sx, sy = dx / d, dy / d
		end
		boost = d > 3.5 and me.boost > 4
		local bp = len(p.x - cx, p.y - cy)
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
		if kickoff and bot.kickStrat == "PANCAKE" and bp < 4.4 and bot.jumpT < 0 then
			jp = true
			bot.jumpT = now
			bot.pancakeUntil = now + 0.85
			jh = true
			action = "PANCAKE KICKOFF"
		elseif kickoff and bot.kickStrat == "GOLD" and bp < 3.2 and bot.jumpT < 0 then
			jp = true
			bot.jumpT = now
			bot.goldUntil = now + 0.6
			bot.flipped = false
			action = "GOLD KICKOFF"
		elseif plan.aerial then
			if p.t < 0.72 and bp < 7.2 and bot.jumpT < 0 then
				jp = true
				bot.jumpT = now
				bot.flipped = false
				bot.airReset = false
				bot.stalls = 0
				jh = true
			end
		elseif (CONFIG.mechLevel or 3) >= 1 and (d > 9.5 or (kickoff and d > 5.0 and bot.kickStrat == "FAKE")) and bot.jumpT < 0 and (now - bot.dashAt) > 1.2 then
			jp = true
			bot.jumpT = now
			bot.dashAt = now
			bot.dashUntil = now + 0.5
			bot.dashX = dx / d
			bot.dashY = dy / d
			bot.flipped = true
			action = "DASH"
		elseif bp < 3.4 and bot.jumpT < 0 and (now - bot.flipShotAt) > 1.0 then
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
		boost = d > 6 and me.boost > 25
		action = "SETUP"
	else
		local dx, dy = bx - cx, by - cy
		local d = len(dx, dy)
		if d > 1e-3 then
			sx, sy = dx / d, dy / d
		end
		boost = d > 4 and me.boost > 1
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
		if ClientState.queue == nil and now >= state.queueHoldUntil then
			state.queueHoldUntil = now + rand(3.0, 6.0)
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
			if Stats.lastResult ~= before and UI and UI.notify then
				local win = res.winner ~= nil and res.winner ~= 0 and res.winner == res.myTeam
				local draw = res.winner == 0
				local sc = ""
				if type(res.score) == "table" then
					sc = tostring(res.score[1] or 0) .. " - " .. tostring(res.score[2] or 0)
				end
				UI.notify((draw and "DRAW " or (win and "WIN " or "LOSS ")) .. sc, win)
			end
		end
	end)

	if now - (state.lastStatsAt or 0) > 1.0 then
		state.lastStatsAt = now
		if UI and UI.updateStats then
			pcall(function()
				local info = Stats.summary()
				if info.sig ~= state.statsSig then
					state.statsSig = info.sig
					UI.updateStats(info)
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
					if state.prevRank and info.rank ~= state.prevRank and UI.notify then
						UI.notify("RANK " .. tostring(info.rank), true)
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
	state.action = action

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

local function makeUI()
	if not (Instance and TweenService) then
		return nil
	end
	local ok, err = pcall(function()
		local C = {
			bg = Color3.fromRGB(13, 15, 19),
			surface = Color3.fromRGB(20, 24, 31),
			row = Color3.fromRGB(20, 24, 31),
			line = Color3.fromRGB(38, 45, 58),
			text = Color3.fromRGB(240, 244, 248),
			muted = Color3.fromRGB(133, 146, 164),
			cool = Color3.fromRGB(242, 166, 90),
			warm = Color3.fromRGB(255, 107, 107),
			mint = Color3.fromRGB(125, 226, 184),
			off = Color3.fromRGB(52, 61, 78),
		}
		local fontBold = Enum.Font.GothamBold
		local fontMed = Enum.Font.GothamMedium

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

		local root = new("Frame", gui, {
			Name = "Root",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, 16),
			Size = UDim2.new(0, 316, 0, 0),
			BackgroundTransparency = 1,
			ClipsDescendants = false,
		})
		pcall(function()
			local vh = workspace.CurrentCamera.ViewportSize.Y
			local rootScale = Instance.new("UIScale")
			rootScale.Parent = root
			rootScale.Scale = clamp(vh / 830, 0.72, 1)
		end)

		local panel = new("Frame", root, {
			Name = "Panel",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = C.bg,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
		})
		new("UICorner", panel, { CornerRadius = UDim.new(0, 18) })
		local stroke = new("UIStroke", panel, { Color = C.line, Thickness = 1, Transparency = 0.2 })
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.cool), ColorSequenceKeypoint.new(1, C.warm) })
		grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0.5) })
		grad.Parent = stroke

		local stripe = new("Frame", panel, {
			Name = "Stripe",
			Position = UDim2.new(0, 18, 0, 0),
			Size = UDim2.new(1, -36, 0, 3),
			BackgroundColor3 = C.cool,
			BorderSizePixel = 0,
		})
		new("UICorner", stripe, { CornerRadius = UDim.new(0, 2) })
		local sg = Instance.new("UIGradient")
		sg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.cool), ColorSequenceKeypoint.new(1, C.warm) })
		sg.Parent = stripe

		local pgrad = Instance.new("UIGradient")
		pgrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(12, 18, 36)), ColorSequenceKeypoint.new(1, Color3.fromRGB(13, 15, 28)) })
		pgrad.Rotation = 90
		pgrad.Parent = panel

		local header = new("Frame", panel, {
			Position = UDim2.new(0, 0, 0, 0),
			Size = UDim2.new(1, 0, 0, 52),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		})

		local mark = new("Frame", panel, {
			Position = UDim2.new(0, 16, 0, 16),
			Size = UDim2.new(0, 26, 0, 26),
			BackgroundColor3 = C.cool,
			BorderSizePixel = 0,
		})
		new("UICorner", mark, { CornerRadius = UDim.new(0, 8) })
		local markTxt = new("TextLabel", mark, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "W",
			Font = fontBold,
			TextSize = 17,
			TextColor3 = C.bg,
		})
		local titleA = new("TextLabel", panel, {
			Position = UDim2.new(0, 50, 0, 12),
			Size = UDim2.new(0, 100, 0, 24),
			BackgroundTransparency = 1,
			Text = "SIDESTRIKE",
			Font = fontBold,
			TextSize = 15,
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local titleB = new("TextLabel", panel, {
			Position = UDim2.new(0, 50, 0, 29),
			Size = UDim2.new(0, 160, 0, 14),
			BackgroundTransparency = 1,
			Text = "WRAITH  v" .. VERSION,
			Font = fontMed,
			TextSize = 10,
			TextColor3 = C.cool,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local ver = new("TextLabel", panel, {
			Position = UDim2.new(0, 16, 0, 34),
			Size = UDim2.new(0, 1, 0, 1),
			BackgroundTransparency = 1,
			Text = "",
			Font = fontMed,
			TextSize = 10,
			TextColor3 = C.cool,
			TextXAlignment = Enum.TextXAlignment.Left,
		})

		local close = new("TextButton", panel, {
			Position = UDim2.new(1, -40, 0, 14),
			Size = UDim2.new(0, 26, 0, 26),
			BackgroundColor3 = C.row,
			BorderSizePixel = 0,
			Text = "–",
			Font = fontBold,
			TextSize = 18,
			TextColor3 = C.text,
			AutoButtonColor = false,
		})
		new("UICorner", close, { CornerRadius = UDim.new(0, 9) })

		local y = 58
		local function addRow()
			local row = new("Frame", panel, {
				Position = UDim2.new(0, 12, 0, y),
				Size = UDim2.new(1, -24, 0, 40),
				BackgroundColor3 = C.row,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			})
			new("UICorner", row, { CornerRadius = UDim.new(0, 10) })
			y = y + 42
			return row
		end

		local function addLabel(row, text)
			return new("TextLabel", row, {
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(1, -80, 1, 0),
				BackgroundTransparency = 1,
				Text = text,
				Font = fontMed,
				TextSize = 14,
				TextColor3 = C.text,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
		end

		local function addSection(text)
			local cap = new("TextLabel", panel, {
				Position = UDim2.new(0, 18, 0, y),
				Size = UDim2.new(0, 200, 0, 14),
				BackgroundTransparency = 1,
				Text = text,
				Font = fontBold,
				TextSize = 10,
				TextColor3 = C.muted,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			local ln = new("Frame", panel, {
				Position = UDim2.new(0, 18, 0, y + 15),
				Size = UDim2.new(1, -36, 0, 1),
				BackgroundColor3 = C.line,
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
			})
			y = y + 24
		end

		local setTip = nil
		local TIPS = {
			autoPlay = "Plays the game for you",
			aiBrain = "Planner: shots, keeper, rotation",
			autoKeeper = "Defends when the ball comes to our goal",
			aimPost = "Aims at the open post",
			autoQueue = "Queues the next match",
			humanizer = "Human input: delay, tremor, misses",
			sound = "Sound on alerts",
			training = "No queue, no keeper: just shoot",
		}
		local toggles = {}
		local function addToggle(key, label, onChange)
			local row = addRow()
			addLabel(row, label)
			local track = new("Frame", row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 44, 0, 24),
				BackgroundColor3 = C.off,
				BorderSizePixel = 0,
			})
			new("UICorner", track, { CornerRadius = UDim.new(1, 0) })
			local knob = new("Frame", track, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 3, 0.5, 0),
				Size = UDim2.new(0, 18, 0, 18),
				BackgroundColor3 = C.text,
				BorderSizePixel = 0,
			})
			new("UICorner", knob, { CornerRadius = UDim.new(1, 0) })
			local function refresh(anim)
				local on = CONFIG[key] == true
				local goalPos = on and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
				local goalCol = on and C.cool or C.off
				if anim then
					TweenService:Create(knob, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = goalPos }):Play()
					TweenService:Create(track, TweenInfo.new(0.18), { BackgroundColor3 = goalCol }):Play()
				else
					knob.Position = goalPos
					track.BackgroundColor3 = goalCol
				end
			end
			track.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					CONFIG[key] = not CONFIG[key]
					refresh(true)
					if onChange then
						onChange(CONFIG[key])
					end
				end
			end)
			row.MouseEnter:Connect(function()
				TweenService:Create(row, TweenInfo.new(0.15), { BackgroundTransparency = 0.55 }):Play()
				if setTip then
					setTip(TIPS[key] or label)
				end
			end)
			row.MouseLeave:Connect(function()
				TweenService:Create(row, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
				if setTip then
					setTip("RShift hide  ·  LShift auto play")
				end
			end)
			refresh(false)
			toggles[key] = refresh
			return refresh
		end

		local function persist()
			pcall(Stats.save)
		end
		addSection("AUTOPILOT")
		addToggle("autoPlay", "Auto Play", persist)
		addToggle("aiBrain", "AI Brain", persist)
		addToggle("autoKeeper", "Auto Keeper", persist)
		addToggle("aimPost", "Aim At Post", persist)
		addToggle("autoQueue", "Auto Queue", persist)
		addToggle("humanizer", "Humanizer", persist)
		addToggle("sound", "Sounds", persist)
		addToggle("training", "Training", persist)

		local function addSelector(label, values, getKey, setKey, display, onChange)
			local row = addRow()
			addLabel(row, label)
			local val = new("TextLabel", row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -72, 0.5, 0),
				Size = UDim2.new(0, 110, 0, 24),
				BackgroundTransparency = 1,
				Text = "",
				Font = fontBold,
				TextSize = 13,
				TextColor3 = C.cool,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			local function btn(text, x)
				local b = new("TextButton", row, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, x, 0.5, 0),
					Size = UDim2.new(0, 24, 0, 24),
					BackgroundColor3 = C.off,
					BorderSizePixel = 0,
					Text = text,
					Font = fontBold,
					TextSize = 14,
					TextColor3 = C.text,
					AutoButtonColor = false,
				})
				new("UICorner", b, { CornerRadius = UDim.new(0, 8) })
				return b
			end
			local left = btn("<", -58)
			local right = btn(">", -8)
			for _, b in ipairs({ left, right }) do
				b.MouseEnter:Connect(function()
					TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = C.cool, TextColor3 = C.bg }):Play()
				end)
				b.MouseLeave:Connect(function()
					TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = C.off, TextColor3 = C.text }):Play()
				end)
			end
			local function refreshSel()
				local cur = CONFIG[getKey]
				local txt = display and display(cur) or tostring(cur)
				val.Text = txt
			end
			local function move(dir)
				local cur = CONFIG[getKey]
				local idx = 1
				for i, v in ipairs(values) do
					if v == cur then
						idx = i
					end
				end
				idx = ((idx - 1 + dir) % #values) + 1
				CONFIG[setKey or getKey] = values[idx]
				refreshSel()
				if onChange then
					onChange(values[idx])
				end
				pcall(Stats.save)
				TweenService:Create(val, TweenInfo.new(0.12), { TextTransparency = 0.4 }):Play()
				task.delay(0.13, function()
					TweenService:Create(val, TweenInfo.new(0.12), { TextTransparency = 0 }):Play()
				end)
			end
			left.MouseButton1Click:Connect(function()
				move(-1)
			end)
			right.MouseButton1Click:Connect(function()
				move(1)
			end)
			refreshSel()
			return refreshSel
		end

		addSection("QUEUE & RANK")
		addSelector("Queue Mode", MODES, "queueMode", nil, function(v)
			return string.upper(v)
		end)
		addSelector("Team Size", SIZES, "queueSize", nil)
		addSelector("Queue Type", { "casual", "ranked" }, "queueType", nil, function(v)
			return string.upper(v)
		end)
		addSelector("Legit Level", { "low", "normal", "high" }, "humanizerLevel", nil, function(v)
			return string.upper(v)
		end)
		addSelector("Rank Preset", RANKS, "rankPreset", nil, function(v)
			return string.upper(v)
		end, function(v)
			applyRankPreset(v)
			for k, fn in pairs(toggles) do
				fn(true)
			end
			for k, fn in pairs(sliders) do
				fn(CONFIG[k])
			end
		end)

		-- sliders
		local sliders = {}
		local function addSlider(label, key, minV, maxV, fmt)
			local row = addRow()
			addLabel(row, label)
			local val = new("TextLabel", row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 44, 0, 20),
				BackgroundTransparency = 1,
				Text = "",
				Font = fontBold,
				TextSize = 12,
				TextColor3 = C.cool,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			local track = new("Frame", row, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 120, 0.5, 0),
				Size = UDim2.new(1, -190, 0, 6),
				BackgroundColor3 = C.off,
				BorderSizePixel = 0,
			})
			new("UICorner", track, { CornerRadius = UDim.new(1, 0) })
			local fill = new("Frame", track, {
				Size = UDim2.new(0.5, 0, 1, 0),
				BackgroundColor3 = C.cool,
				BorderSizePixel = 0,
			})
			new("UICorner", fill, { CornerRadius = UDim.new(1, 0) })
			local knob = new("Frame", track, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				Size = UDim2.new(0, 14, 0, 14),
				BackgroundColor3 = C.text,
				BorderSizePixel = 0,
			})
			new("UICorner", knob, { CornerRadius = UDim.new(1, 0) })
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
				local absX = track.AbsolutePosition.X
				local wpx = track.AbsoluteSize.X
				if wpx > 0 then
					apply(minV + clamp((x - absX) / wpx, 0, 1) * (maxV - minV))
				end
			end
			track.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					knob.Size = UDim2.new(0, 18, 0, 18)
					fromX(input.Position.X)
				end
			end)
			UserInputService.InputChanged:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					fromX(input.Position.X)
				end
			end)
			UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					if dragging then
						pcall(Stats.save)
					end
					dragging = false
					knob.Size = UDim2.new(0, 14, 0, 14)
				end
			end)
			apply(CONFIG[key])
			sliders[key] = apply
		end

		addSection("TUNING")
		addSlider("Stick Power", "stickPower", 0.4, 1, function(v)
			return tostring(math.floor(v * 100 + 0.5)) .. "%"
		end)
		addSlider("Stick Speed", "stickSpeed", 0.2, 1, function(v)
			return tostring(math.floor(v * 100 + 0.5)) .. "%"
		end)

		-- stats
		local statsBox = new("Frame", panel, {
			Position = UDim2.new(0, 12, 0, y),
			Size = UDim2.new(1, -24, 0, 134),
			BackgroundColor3 = C.row,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		})
		new("UICorner", statsBox, { CornerRadius = UDim.new(0, 12) })
		new("TextLabel", statsBox, {
			Position = UDim2.new(0, 12, 0, 6),
			Size = UDim2.new(0, 140, 0, 14),
			BackgroundTransparency = 1,
			Text = "CAREER STATS",
			Font = fontBold,
			TextSize = 11,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local resetBtn = new("TextButton", statsBox, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 5),
			Size = UDim2.new(0, 54, 0, 17),
			BackgroundColor3 = C.off,
			BorderSizePixel = 0,
			Text = "RESET",
			Font = fontBold,
			TextSize = 9,
			TextColor3 = C.text,
			AutoButtonColor = false,
		})
		new("UICorner", resetBtn, { CornerRadius = UDim.new(0, 6) })
		local statCells = {}
		local statNames = { "WINS", "LOSSES", "WIN %", "STREAK", "GOALS", "SAVES", "AVG GOALS", "BEST" }
		for i = 1, 8 do
			local col = (i - 1) % 4
			local row = math.floor((i - 1) / 4)
			local cell = new("Frame", statsBox, {
				Position = UDim2.new(0, 9 + col * 68, 0, 24 + row * 34),
				Size = UDim2.new(0, 64, 0, 30),
				BackgroundColor3 = C.surface,
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
			})
			new("UICorner", cell, { CornerRadius = UDim.new(0, 8) })
			statCells[i] = new("TextLabel", cell, {
				Position = UDim2.new(0, 0, 0, 2),
				Size = UDim2.new(1, 0, 0, 16),
				BackgroundTransparency = 1,
				Text = "0",
				Font = fontBold,
				TextSize = 13,
				TextColor3 = C.text,
			})
			new("TextLabel", cell, {
				Position = UDim2.new(0, 0, 0, 17),
				Size = UDim2.new(1, 0, 0, 11),
				BackgroundTransparency = 1,
				Text = statNames[i],
				Font = fontMed,
				TextSize = 8,
				TextColor3 = C.muted,
			})
		end
		local statsLine = new("TextLabel", statsBox, {
			Position = UDim2.new(0, 12, 0, 90),
			Size = UDim2.new(1, -24, 0, 12),
			BackgroundTransparency = 1,
			Text = "",
			Font = fontMed,
			TextSize = 9,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local allLine = new("TextLabel", statsBox, {
			Position = UDim2.new(0, 12, 0, 102),
			Size = UDim2.new(1, -24, 0, 12),
			BackgroundTransparency = 1,
			Text = "",
			Font = fontMed,
			TextSize = 9,
			TextColor3 = C.cool,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local histBars = {}
		for i = 1, 8 do
			local bar = new("Frame", statsBox, {
				Position = UDim2.new(0, 12 + (i - 1) * 34, 0, 118),
				Size = UDim2.new(0, 30, 0, 10),
				BackgroundColor3 = C.off,
				BorderSizePixel = 0,
			})
			new("UICorner", bar, { CornerRadius = UDim.new(0, 4) })
			histBars[i] = bar
		end
		resetBtn.MouseButton1Click:Connect(function()
			pcall(function()
				Stats.reset()
			end)
			TweenService:Create(resetBtn, TweenInfo.new(0.1), { BackgroundColor3 = C.warm }):Play()
			task.delay(0.14, function()
				TweenService:Create(resetBtn, TweenInfo.new(0.18), { BackgroundColor3 = C.off }):Play()
			end)
		end)
		y = y + 140

		-- footer
		y = y + 4
		local footer = new("Frame", panel, {
			Position = UDim2.new(0, 12, 0, y),
			Size = UDim2.new(1, -24, 0, 44),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		})
		local dot = new("Frame", footer, {
			Position = UDim2.new(0, 10, 0, 10),
			Size = UDim2.new(0, 8, 0, 8),
			BackgroundColor3 = C.cool,
			BorderSizePixel = 0,
		})
		new("UICorner", dot, { CornerRadius = UDim.new(1, 0) })
		local statusLbl = new("TextLabel", footer, {
			Position = UDim2.new(0, 24, 0, 3),
			Size = UDim2.new(1, -70, 0, 18),
			BackgroundTransparency = 1,
			Text = "LOBBY",
			Font = fontBold,
			TextSize = 12,
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local actionLbl = new("TextLabel", footer, {
			Position = UDim2.new(0, 24, 0, 21),
			Size = UDim2.new(1, -70, 0, 16),
			BackgroundTransparency = 1,
			Text = "ACTION  IDLE",
			Font = fontMed,
			TextSize = 11,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local hint = new("TextLabel", footer, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 22),
			Size = UDim2.new(0, 150, 0, 14),
			BackgroundTransparency = 1,
			Text = "RShift hide  ·  LShift auto play",
			Font = fontMed,
			TextSize = 9,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		setTip = function(text)
			hint.Text = tostring(text)
		end
		local pingLbl = new("TextLabel", footer, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 3),
			Size = UDim2.new(0, 60, 0, 16),
			BackgroundTransparency = 1,
			Text = "",
			Font = fontMed,
			TextSize = 11,
			TextColor3 = C.cool,
			TextXAlignment = Enum.TextXAlignment.Right,
		})

		root.Size = UDim2.new(0, 316, 0, y + 48)

		-- pulse on the status dot (one tween, no loop)
		local pulse = TweenService:Create(dot, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.6 })
		pulse:Play()

		-- minimized pill
		local pill = new("TextButton", root, {
			Name = "Pill",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.new(0, 54, 0, 54),
			BackgroundColor3 = C.bg,
			BorderSizePixel = 0,
			Text = "SW",
			Font = fontBold,
			TextSize = 16,
			TextColor3 = C.cool,
			AutoButtonColor = false,
			Visible = false,
		})
		new("UICorner", pill, { CornerRadius = UDim.new(1, 0) })
		local pstroke = new("UIStroke", pill, { Color = C.cool, Thickness = 1.5, Transparency = 0.3 })

		local scaleP = Instance.new("UIScale")
		scaleP.Parent = panel
		local scalePill = Instance.new("UIScale")
		scalePill.Parent = pill

		local snd = nil
		pcall(function()
			snd = Instance.new("Sound")
			snd.SoundId = "rbxassetid://9120068200"
			snd.Volume = 0.18
			snd.Parent = game:GetService("SoundService")
		end)

		local toast = new("Frame", root, {
			Name = "Toast",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, -40),
			Size = UDim2.new(0, 180, 0, 30),
			BackgroundColor3 = C.surface,
			BorderSizePixel = 0,
			Visible = false,
		})
		new("UICorner", toast, { CornerRadius = UDim.new(0, 10) })
		local toastStroke = new("UIStroke", toast, { Color = C.cool, Thickness = 1.2, Transparency = 0.2 })
		local toastLbl = new("TextLabel", toast, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			Font = fontBold,
			TextSize = 12,
			TextColor3 = C.text,
		})

		local collapsed = false
		local function setCollapsed(v, anim)
			collapsed = v
			if anim then
				if v then
					TweenService:Create(scaleP, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.86 }):Play()
					task.delay(0.16, function()
						if collapsed then
							panel.Visible = false
							pill.Visible = true
							scalePill.Scale = 0.6
							TweenService:Create(scalePill, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
						end
					end)
				else
					pill.Visible = false
					panel.Visible = true
					scaleP.Scale = 0.88
					TweenService:Create(scaleP, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end
			else
				panel.Visible = not v
				pill.Visible = v
				scaleP.Scale = 1
				scalePill.Scale = 1
			end
		end

		close.MouseButton1Click:Connect(function()
			setCollapsed(true, true)
		end)
		pill.MouseButton1Click:Connect(function()
			setCollapsed(false, true)
		end)
		close.MouseEnter:Connect(function()
			TweenService:Create(close, TweenInfo.new(0.12), { BackgroundColor3 = C.cool }):Play()
		end)
		close.MouseLeave:Connect(function()
			TweenService:Create(close, TweenInfo.new(0.12), { BackgroundColor3 = C.row }):Play()
		end)

		-- drag by the header
		local draggingPanel = false
		local dragOffset = Vector2.new(0, 0)
		header.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				draggingPanel = true
				dragOffset = Vector2.new(input.Position.X - root.AbsolutePosition.X, input.Position.Y - root.AbsolutePosition.Y)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if draggingPanel and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				root.Position = UDim2.new(0, input.Position.X - dragOffset.X, 0, input.Position.Y - dragOffset.Y)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				draggingPanel = false
			end
		end)

		-- keybind: RightShift
		local keyConn = UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			if input.KeyCode == Enum.KeyCode.RightShift then
				setCollapsed(not collapsed, true)
			elseif input.KeyCode == Enum.KeyCode.LeftShift then
				CONFIG.autoPlay = not CONFIG.autoPlay
				if toggles and toggles.autoPlay then
					toggles.autoPlay(true)
				end
				pcall(Stats.save)
			end
		end)

		-- intro animation
		scaleP.Scale = 0.9
		TweenService:Create(scaleP, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

		UI = {
			gui = gui,
			root = root,
			panel = panel,
			setAction = function(txt)
				pcall(function()
					actionLbl.Text = "ACTION  " .. tostring(txt)
				end)
			end,
			setPing = function(ms, fps)
				pcall(function()
					local parts = {}
					if fps then
						table.insert(parts, tostring(fps) .. " FPS")
					end
					if ms then
						table.insert(parts, tostring(ms) .. " ms")
					end
					pingLbl.Text = table.concat(parts, "  ")
				end)
			end,
			notify = function(text, good)
				pcall(function()
					if CONFIG.sound and snd then
						pcall(function()
							snd:Play()
						end)
					end
					toastLbl.Text = tostring(text)
					toastStroke.Color = good and C.cool or C.warm
					toast.Visible = true
					toast.Position = UDim2.new(1, 0, 0, -40)
					TweenService:Create(toast, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(1, 0, 0, 8) }):Play()
					task.delay(2.4, function()
						TweenService:Create(toast, TweenInfo.new(0.22), { Position = UDim2.new(1, 0, 0, -40) }):Play()
						task.delay(0.24, function()
							toast.Visible = false
						end)
					end)
				end)
			end,
			updateStats = function(info)
				pcall(function()
					if info and type(info.vals) == "table" then
						for i = 1, math.min(#statCells, #info.vals) do
							statCells[i].Text = tostring(info.vals[i])
						end
						local pct = tonumber(string.match(tostring(info.vals[3] or ""), "(%d+)")) or 0
						statCells[3].TextColor3 = (pct >= 50) and C.cool or C.warm
						local streak = tonumber(info.vals[4]) or 0
						statCells[4].TextColor3 = (streak >= 2) and C.warm or C.text
						statsLine.Text = tostring(info.line or "") .. "  -  RANK " .. tostring(info.rank or "-")
						allLine.Text = tostring(info.all or "")
						if type(info.hist) == "table" then
							for i = 1, 8 do
								local h = info.hist[i] or 3
								histBars[i].BackgroundColor3 = (h == 1 and C.cool) or ((h == 2 and C.muted) or (h == 0 and C.warm) or C.off)
							end
						end
					end
				end)
			end,
			setStatus = function(txt)
				pcall(function()
					statusLbl.Text = tostring(txt)
				end)
			end,
			destroy = function()
				if keyConn then
					keyConn:Disconnect()
				end
				pcall(function()
					pulse:Cancel()
				end)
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

local function stop()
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
	if genv.SidestrikeWraith then
		genv.SidestrikeWraith.running = false
	end
	pcall(function()
		local info = Stats.summary()
		print("[sidestrike-wraith] " .. tostring(info.all or ""))
	end)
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

print("[sidestrike-wraith] loaded v" .. VERSION)
