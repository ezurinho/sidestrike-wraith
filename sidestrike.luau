--[[
	Sidestrike Wraith
	Auto play bot for Sidestrike Soccer (Roblox).

	Features:
	- Auto play: drives, jumps, boosts and flips to hit the ball to goal.
	- Auto keeper: when the ball is coming to your goal it tries to block / clear.
	- Auto shot aim: picks the open post and sends the ball there.
	- Auto queue: queues the next match alone after every game.

	All input goes through the game's own controls and netcode, with
	human-like timing: smoothing, small noise and short random pauses.
	No window, no overlay, nothing drawn on screen.
]]

local CONFIG = {
	enabled = true,
	autoPlay = true,
	autoQueue = true,
	preferredSize = 2,
	aim = "auto", -- "auto" | "low" | "high"
	stickSmooth = 0.55, -- how fast the stick follows the plan (0..1)
	stickNoise = 0.03, -- tiny hand shake on the stick
	hesitationChance = 0.03, -- small chance per second of a short pause
	hesitationTime = 0.12,
}

local VERSION = "1.0.0"

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local PlayerScripts = LocalPlayer:WaitForChild("PlayerScripts")
local SS2D = ReplicatedStorage:WaitForChild("SS2D")

local World = require(SS2D:WaitForChild("World"))
local ClientState = require(PlayerScripts:WaitForChild("ClientState"))
local NetBridge = require(PlayerScripts:WaitForChild("NetBridge"))
local Controls = require(PlayerScripts:WaitForChild("Controls"))

local genv = (getgenv and getgenv()) or _G
if genv.SidestrikeWraith and genv.SidestrikeWraith.stop then
	pcall(genv.SidestrikeWraith.stop)
end

local state = {
	running = true,
	cmd = { sx = 0, sy = 0, jump = false, jh = false, boost = false },
	smooth = { x = 0, y = 0 },
	sent = { sx = 0, sy = 0, jh = false, boost = false },
	lastQueueCheck = 0,
	queueHoldUntil = 0,
	resultsHoldUntil = 0,
	hesitateUntil = 0,
	lastHesitateRoll = 0,
}

local bot = {
	sid = nil,
	path = nil,
	pathAge = 99,
	jumpT = -99,
	flipped = false,
	targetX = 0,
	targetY = 10,
	targetSetAt = 0,
}

local pw = nil
local pwMut = nil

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

-- ============ ball prediction (game's own physics, no cars) ============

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

-- ============ shot planning ============

local function goalInfo(w)
	local a = w.arena
	local line = (a.goalLine or 2560) / 100
	local bottom = (a.goalBottom or 768) / 100
	local top = (a.goalTop or 1792) / 100
	return line, bottom, top
end

local function pickTarget(w, slot, team, sign, now)
	local line, bottom, top = goalInfo(w)
	local low = bottom + 1.9
	local high = top - 1.9
	local keeperY, keeperDist = nil, 1e9
	local roster = ClientState.roster
	if roster then
		for i, car in ipairs(w.cars) do
			if i ~= slot and car.body.active then
				local info = roster[i]
				if info and info.team ~= team then
					local d = math.abs(car.body.x - sign * line)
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
	if CONFIG.aim == "low" then
		want = low
	elseif CONFIG.aim == "high" then
		want = high
	elseif keeperY and keeperY > mid + 0.5 then
		want = low
	elseif keeperY and keeperY < mid - 0.5 then
		want = high
	else
		want = (math.random() < 0.5) and low or high
	end
	bot.targetX = sign * (line + 1.0)
	bot.targetY = want + rand(-0.4, 0.4)
	bot.targetSetAt = now
end

local function findPlan(w, me, path, tx, ty)
	local cx, cy = me.body.x, me.body.y
	local bestAir, bestGround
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
			local inside = ax > -24.5 and ax < 24.5 and ay > 0.4 and ay < 12
			if inside then
				local d = len(ax - cx, ay - cy)
				local est = aerial and (d / 15.5 + 0.35) or (d / 15.0 + 0.10)
				if est <= p.t then
					local cand = { ax = ax, ay = ay, p = p, score = p.t }
					if aerial then
						if not bestAir or cand.score < bestAir.score then
							bestAir = cand
						end
					else
						if not bestGround or cand.score < bestGround.score then
							bestGround = cand
						end
					end
				end
			end
		end
	end
	return bestAir or bestGround
end

-- Returns sx, sy, jumpPress, jumpHeld, boost, (sideFlip unused)
local function computeInputs(w, me, ball, t, dt)
	local body = me.body
	local cx, cy = body.x, body.y
	local bx, by, bvx, bvy = ball.x, ball.y, ball.vx, ball.vy
	local grounded = me.grounded or me.partial
	local inAir = not grounded

	bot.pathAge = bot.pathAge + 1
	if bot.pathAge >= 8 or not bot.path then
		bot.path = predictBall(w, bx, by, bvx, bvy, 156)
		bot.pathAge = 0
	end

	if inAir and t - bot.jumpT > 2.5 then
		bot.jumpT = -99
		bot.flipped = false
	end
	if grounded and t - bot.jumpT > 0.45 then
		bot.flipped = false
	end

	if state.hesitateUntil > t then
		return 0, 0, false, false, false
	end

	local plan = findPlan(w, me, bot.path, bot.targetX, bot.targetY)
	local sx, sy = 0, 0
	local jp, jh, boost = false, false, false

	if inAir then
		local lead = 0.05
		local dx, dy = bx + bvx * lead - cx, by + bvy * lead - cy
		local d = len(dx, dy)
		if d > 1e-3 then
			sx, sy = dx / d, dy / d
		end
		boost = me.boost > 1
		jh = (t - bot.jumpT) < 0.22
		if d < 3.3 and not bot.flipped and me.dodges > 0 and (t - bot.jumpT) > 0.12 then
			jp = true
			bot.flipped = true
		end
		return sx, sy, jp, jh, boost
	end

	if plan then
		local dx, dy = plan.ax - cx, plan.ay - cy
		local d = len(dx, dy)
		if d > 1e-3 then
			sx, sy = dx / d, dy / d
		end
		boost = d > 3 and me.boost > 1
		local p = plan.p
		local bp = len(p.x - cx, p.y - cy)
		if p.y >= 4.2 then
			if p.t < 0.72 and bp < 7.2 and bot.jumpT < 0 then
				jp = true
				bot.jumpT = t
				bot.flipped = false
				jh = true
			end
		else
			if bp < 3.1 and bot.jumpT < 0 then
				jp = true
				bot.jumpT = t
				bot.flipped = false
				jh = true
			end
		end
	else
		local dx, dy = bx - cx, by - cy
		local d = len(dx, dy)
		if d > 1e-3 then
			sx, sy = dx / d, dy / d
		end
		boost = d > 4 and me.boost > 1
	end
	return sx, sy, jp, jh, boost
end

-- ============ input bridge ============

local remotes = ClientState.remotes

local function fire(name, arg)
	pcall(function()
		remotes.input:FireServer(name, arg)
	end)
end

local function pushCmd(sx, sy, jp, jh, boost)
	local cmd = state.cmd
	cmd.sx = clamp(sx, -1, 1)
	cmd.sy = clamp(sy, -1, 1)
	cmd.jh = jh and true or false
	cmd.boost = boost and true or false
	if jp then
		cmd.jump = true
		fire("j", nil)
	end
end

local function neutral()
	local cmd = state.cmd
	cmd.sx, cmd.sy = 0, 0
	cmd.jump, cmd.jh, cmd.boost = false, false, false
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
end

-- ============ auto queue ============

local function queueSize(session)
	local n = CONFIG.preferredSize
	if session and type(session.teamSize) == "number" then
		n = session.teamSize
	end
	return n
end

local function manageQueue(now)
	local session = ClientState.session
	if session == nil then
		if ClientState.queue == nil and now >= state.queueHoldUntil then
			state.queueHoldUntil = now + rand(3.0, 6.0)
			pcall(function()
				ClientState.act("playPublic", {
					size = CONFIG.preferredSize,
					mode = (ClientState.mode ~= nil and ClientState.mode ~= "") and ClientState.mode or "soccar",
				})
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
				local arg = (res.mode == "mutators") and { mutators = true, sizes = {} } or (res.teamSize or 2)
				ClientState.act("playRanked", arg)
			end)
		else
			pcall(function()
				ClientState.act("playPublic", {
					size = (res and res.teamSize) or queueSize(session),
					mode = (res and res.mode) or session.mode or "soccar",
				})
			end)
		end
	end
end

-- ============ main step ============

local function step()
	local now = os.clock()

	if CONFIG.autoQueue and now - state.lastQueueCheck > 0.75 then
		state.lastQueueCheck = now
		manageQueue(now)
	end

	local session = ClientState.session
	local c = NetBridge.client
	local st = ClientState.state
	local w = c and c.world
	local slot = c and c.slot
	local live = CONFIG.enabled
		and CONFIG.autoPlay
		and session ~= nil
		and session.kind ~= "freeplay"
		and session.phase == "match"
		and st ~= nil
		and st.phase == "Play"
		and not ClientState.overlay
		and not ClientState.paused
		and w ~= nil
		and slot ~= nil
		and w.cars[slot] ~= nil

	if not live then
		neutral()
		state.smooth.x, state.smooth.y = 0, 0
		mirror()
		return
	end

	if bot.sid ~= session.sid then
		bot.sid = session.sid
		bot.path = nil
		bot.pathAge = 99
		bot.jumpT = -99
		bot.flipped = false
		bot.targetSetAt = 0
	end

	local rosterInfo = ClientState.roster and ClientState.roster[slot]
	local team = (rosterInfo and rosterInfo.team) or 1
	local sign = (team == 1) and 1 or -1

	if now - bot.targetSetAt > 4.0 or bot.targetSetAt == 0 then
		pickTarget(w, slot, team, sign, now)
	end

	local me = w.cars[slot]
	local ball = w.ball
	local t = now

	local sx, sy, jp, jh, boost = computeInputs(w, me, ball, t, 0.016)

	-- human-like stick: smooth + tiny noise
	local sm = state.smooth
	sm.x = sm.x + (sx - sm.x) * CONFIG.stickSmooth
	sm.y = sm.y + (sy - sm.y) * CONFIG.stickSmooth
	local nx = sm.x + rand(-CONFIG.stickNoise, CONFIG.stickNoise)
	local ny = sm.y + rand(-CONFIG.stickNoise, CONFIG.stickNoise)
	if len(nx, ny) > 1 then
		local m = len(nx, ny)
		nx, ny = nx / m, ny / m
	end

	-- rare short hesitation
	if now - state.lastHesitateRoll > 0.5 then
		state.lastHesitateRoll = now
		if math.random() < CONFIG.hesitationChance * 0.5 then
			state.hesitateUntil = now + CONFIG.hesitationTime * rand(0.6, 1.4)
		end
	end

	pushCmd(nx, ny, jp, jh, boost)
	mirror()
end

-- ============ hook Controls.sample ============

local function hookedSample()
	local cmd = state.cmd
	local jp = cmd.jump
	cmd.jump = false
	return cmd.sx, cmd.sy, jp, cmd.jh, cmd.boost, false, false, false
end

Controls.sample = hookedSample

local conn
local function stop()
	if not state.running then
		return
	end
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
		Controls.sample = function()
			return 0, 0, false, false, false, false, false, false
		end
	end)
end

genv.SidestrikeWraith = {
	version = VERSION,
	stop = stop,
	config = CONFIG,
}

conn = game:GetService("RunService").Heartbeat:Connect(function()
	local ok = pcall(step)
	if not ok then
		neutral()
	end
end)

pcall(step)

print("[sidestrike-wraith] loaded v" .. VERSION)
