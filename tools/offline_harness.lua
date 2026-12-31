-- Offline harness for sidestrike.luau: mocks Roblox + game modules, runs the
-- real script, then drives Heartbeat ticks in a fake 1v1 match.
-- Built by build_harness.py (embeds SRC at the top).

local env = {}
env._G = env
env.getgenv = function() return env end
env.getrenv = function() return env end
env.identifyexecutor = function() return "Madium" end
env.warn = function(...)
	local parts = {}
	for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end
	print("[WARN] " .. table.concat(parts, " "))
end
env.print = print
env.typeof = typeof or type
env.task = {
	spawn = function(f, ...) end,
	defer = function(f, ...) end,
	delay = function(t, f, ...) end,
	wait = function(t) return t or 0 end,
}
env.wait = function(t) return t or 0 end
env.spawn = env.task.spawn
env.delay = env.task.delay

local files = {}
env.writefile = function(p, c) files[p] = tostring(c) end
env.readfile = function(p) return files[p] end
env.isfile = function(p) return files[p] ~= nil end
env.isfolder = function(p) return true end
env.makefolder = function(p) end
env.setclipboard = function(t) end
env.getclipboard = nil
env.queue_on_teleport = function(s) end
env.setfpscap = function(n) end
env.getconnections = function() return {} end
env.getgc = function() return {} end
env.getreg = function() return {} end
env.getrawmetatable = getmetatable
env.setreadonly = function() end
env.isreadonly = function() return false end
env.hookfunction = function(a, b) return a end
env.newcclosure = function(f) return f end
env.checkcaller = function() return true end
env.getthreadidentity = function() return 8 end
env.setthreadidentity = function() end
env.getidentity = function() return 8 end
env.setidentity = function() end
env.firetouchinterest = function() end
env.firesignal = function() end
env.fireclickdetector = function() end
env.fireproximityprompt = function() end
env.getnilinstances = function() return {} end
env.getinstances = function() return {} end
env.getloadedmodules = function() return {} end
env.getrunningscripts = function() return {} end
env.getscripts = function() return {} end
env.getsenv = function() return {} end
env.getupvalue = function() return nil end
env.setupvalue = function() end
env.getupvalues = function() return {} end
env.getconstants = function() return {} end
env.getinfo = function() return {} end
env.getfunctionhash = function() return "" end
env.getscriptbytecode = function() return "" end
env.getscriptfunction = function() return nil end
env.getscriptclosure = function() return nil end
env.getcallingscript = function() return nil end
env.getscripthash = function() return "" end
env.getcallstack = function() return {} end
env.getallthreads = function() return {} end
env.getactors = function() return {} end
env.getactorthreads = function() return {} end
env.getactorstates = function() return {} end
env.getcurrentactor = function() return nil end
env.getcallingthread = function() return nil end
env.getcallbackfunction = function() return nil end
env.getcallbackvalue = function() return nil end
env.getcallbackmember = function() return nil end
env.getcallbackthread = function() return nil end
env.getconnectionfunction = function() return nil end
env.getconnectionthread = function() return nil end
env.getfflag = function() return nil end
env.setfflag = function() end
env.sethiddenproperty = function() end
env.gethiddenproperty = function() return nil end
env.setsimulationradius = function() end
env.getsimulationradius = function() return 100 end
env.getcustomasset = function() return "" end
env.cloneref = function(x) return x end
env.gethui = function() return nil end
env.request = function() return { StatusCode = 200, Body = "{}" } end
env.http_request = env.request
env.is_sirhurt_closure = function() return false end
env.getnamecallmethod = function() return "" end
env.setnamecallmethod = function() end
env.hookmetamethod = function() return function() end end

-- fake clock
local fakeNow = 1000
env.os = {
	clock = function() return fakeNow end,
	time = os.time,
	date = os.date,
	difftime = os.difftime,
}
env.math = setmetatable({}, { __index = math })
-- fixed seed random: the harness runs on a fake clock, so the queue hold
-- jitter and the humanizer must be repeatable too (no flaky runs).
local randSeed = 20261230
env.math.random = function(a, b)
	randSeed = (randSeed * 48271) % 2147483647
	local u = randSeed / 2147483647
	if a == nil then
		return u
	end
	if b == nil then
		return math.floor(u * a) + 1
	end
	return math.floor(u * (b - a + 1)) + a
end
env.math.randomseed = function(s)
	randSeed = math.floor(tonumber(s) or 0) % 2147483647
	if randSeed <= 0 then
		randSeed = 1
	end
end
env.math.round = math.round or function(x) return math.floor(x + 0.5) end
env.math.clamp = math.clamp or function(x, a, b) return math.max(a, math.min(b, x)) end
for _, n in ipairs({ "string", "table", "bit32", "utf8", "coroutine", "select", "error", "assert", "setmetatable", "getmetatable", "rawget", "rawset", "rawequal", "rawlen", "type", "pairs", "ipairs", "next", "pcall", "xpcall", "tostring", "tonumber", "unpack", "newproxy" }) do
	if _G[n] ~= nil then env[n] = _G[n] end
end
env.loadstring = loadstring

-- generic Instance mock
local function makeInstance(class)
	local inst = { ClassName = class, Name = class, _children = {} }
	local methods = {}
	local function signal()
		return {
			Connect = function(self, f) return { Disconnect = function() end } end,
			Once = function(self, f) return { Disconnect = function() end } end,
			Wait = function() return nil end,
		}
	end
	local mt = {}
	mt.__index = function(self, k)
		if k == "Destroy" then return function() end end
		if k == "FindFirstChild" or k == "WaitForChild" then return function(self2, n, t) return nil end end
		if k == "GetChildren" or k == "GetDescendants" then return function() return {} end end
		if k == "IsA" then return function() return false end end
		if k == "GetAttribute" then return function() return nil end end
		if k == "SetAttribute" then return function() end end
		if k == "Clone" then return function() return makeInstance(class) end end
		if k == "Play" or k == "Stop" or k == "Cancel" or k == "Set" or k == "Select" or k == "Refresh" or k == "SetTitle" or k == "SetDesc" or k == "Tag" or k == "SetUIScale" or k == "Close" or k == "Open" then
			return function() end
		end
		if k == "MouseButton1Click" or k == "Activated" or k == "InputBegan" or k == "InputEnded" or k == "Changed" or k == "FocusLost" or k == "TouchTap" then
			return signal()
		end
		return rawget(self, k)
	end
	mt.__newindex = function(self, k, v) rawset(self, k, v) end
	setmetatable(inst, mt)
	return inst
end
env.Instance = { new = function(class) return makeInstance(class) end }
env.Color3 = {
	fromRGB = function(r, g, b) return { r = r, g = g, b = b } end,
	fromHex = function(h) return { r = 0, g = 0, b = 0 } end,
	new = function(r, g, b) return { r = r, g = g, b = b } end,
}
env.UDim2 = { new = function(...) return { ... } end, fromOffset = function(x, y) return { x = x, y = y } end, fromScale = function(x, y) return { x = x, y = y } end }
env.UDim = { new = function(...) return { ... } end }
env.ColorSequence = { new = function(...) return { ... } end }
env.ColorSequenceKeypoint = { new = function(...) return { ... } end }
env.Vector2 = { new = function(x, y) return { x = x, y = y } end }
env.Vector3 = { new = function(x, y, z) return { x = x, y = y, z = z } end }
env.TweenInfo = { new = function(...) return { ... } end }
env.Enum = setmetatable({}, {
	__index = function(t, k)
		local sub = setmetatable({}, { __index = function(_, k2) return k .. "." .. k2 end })
		rawset(t, k, sub)
		return sub
	end,
})

-- game modules mock
local arena = {
	goals = {
		{ minX = -3328, maxX = -2560, minZ = 768, maxZ = 1792 },
		{ minX = 2560, maxX = 3328, minZ = 768, maxZ = 1792 },
	},
	goalLine = 2560,
	studs = { W = 25.6, H = 26.88, GB = 7.68, GT = 17.92, GD = 7.68, BR = 0.5 },
	extent = { minX = -3328, maxX = 3328, top = 2688 },
}
local mut = { ball = "ball", vehicle = "standard", ballScale = 1, vehicleScale = 1, gravityScale = 1, boostStrengthScale = 1, maxBoostScale = 1, seek = false, goaltend = false, carCollision = true, starterHelp = false }

local function makeBall(x, y, vx, vy)
	local b = { x = x or 0, y = y or 1.5, vx = vx or 0, vy = vy or 0 }
	function b:setTransform(nx, ny, nz) self.x = nx; self.y = ny; self.vx = 0; self.vy = 0 end
	function b:setLinearVelocity(nvx, nvy) self.vx = nvx; self.vy = nvy end
	function b:setAngularVelocity() end
	return b
end
local function makeCar(x, y)
	return { body = { x = x or 0, y = y or 1.5, vx = 0, vy = 0, active = true }, grounded = true, partial = false, jumps = 0, dodges = 0, boost = 33, us = 0, fs = 0 }
end

local World = {}
function World.new(m)
	return { mut = m or mut, ball = makeBall(0, 1.5, 0, 0), cars = { makeCar(0, 1.5), makeCar(0, 1.5) }, arena = arena, t = 0, ballSoftCapAt = 0 }
end
function World.setCarActive(w, i, on) end
function World.setSeek(w, st, sp, sc) end
function World.seekState(w) return 0, 0, 0 end
function World.substep(w, dt, _)
	local b = w.ball
	b.vy = b.vy - 9.81 * 0.9 * dt
	b.x = b.x + b.vx * dt
	b.y = b.y + b.vy * dt
	if b.y < 0.5 then
		b.y = 0.5
		b.vy = math.abs(b.vy) * 0.6
	end
	if b.x > 25.6 then
		b.x = 25.6
		b.vx = -math.abs(b.vx) * 0.6
	elseif b.x < -25.6 then
		b.x = -25.6
		b.vx = math.abs(b.vx) * 0.6
	end
	w.t = (w.t or 0) + dt
end

local world = World.new(mut)
world.cars[1] = makeCar(0, 1.5)
world.cars[2] = makeCar(10, 1.5)
world.ball = makeBall(2, 1.5, -3, 2)

local actCalls = {}
local ClientState = {
	session = { kind = "public", phase = "match", mode = "soccar", sid = "sid1", teamSize = 1, ranked = false, spectating = false, replay = false, testDrive = false, tutorial = false, map = "standard" },
	state = { phase = "Play", s1 = 0, s2 = 0, ot = false, clockEnd = 1000 + 120, clock = 120, mode = "soccar", practice = false },
	roster = { [1] = { team = 1, name = "TESTER", title = { text = "Rookie" }, streak = 0 }, [2] = { team = 2, name = "RIVAL", title = { text = "Rookie" }, streak = 0 } },
	mySlot = 1,
	profile = { ranked = {}, stats = {}, shop = { prices = {} }, owned = {}, equipped = {}, level = 5, xp = 10, xpNext = 100, coins = 50, title = "", persistent = true },
	settings = { camMode = "auto", camZoom = 1, camSmooth = "normal", attackSide = "left", mouseAim = false, rollToggle = false, stickRoll = true, jumpBoostButton = false, reducedShake = false, lowEffects = false, goalFx = "all", goalFlashes = true, goalVol = 1, pinVol = 1, volume = 1, music = true, matchMusic = true, freeplayMusic = false, musicVol = 1, quickChat = true, actionPopups = true, trades = true, showHelp = true, gfx = "high", touch = false },
	queue = nil,
	results = nil,
	paused = false,
	overlay = false,
	drill = nil,
	course = nil,
	showcase = nil,
	localSim = false,
	localUnlimited = false,
	freeplayGoals = true,
	interp = 0.085,
	jitterWindow = {},
	remotes = { input = { FireServer = function() end } },
	arenaId = "standard",
	customMap = nil,
	netLive = false,
	netRtt = 0,
	viewFlip = 1,
	ballShape = "ball",
	carScale = 1,
	partySize = 1,
	isPartyLeader = false,
	act = function(name, arg) table.insert(actCalls, { name = name, arg = arg }) end,
	on = function() end,
	emit = function() end,
	myCar = function() return ClientState.roster[ClientState.mySlot] end,
	loadoutOf = function() return {} end,
	arenaStuds = function() return arena.studs end,
	wantedFlip = function() return 1 end,
}
local NetBridge = { client = { world = world, slot = 1 } }
local Controls = { sample = function() return 0, 0, false, false, false, false, false, false end }

local WorldModule = { Name = "World" }
local CSModule = { Name = "ClientState" }
local NBModule = { Name = "NetBridge" }
local ControlsModule = { Name = "Controls" }

local PlayerScripts = {
	WaitForChild = function(self, n)
		if n == "ClientState" then return CSModule end
		if n == "NetBridge" then return NBModule end
		if n == "Controls" then return ControlsModule end
		return nil
	end,
}
local SS2D = {
	WaitForChild = function(self, n)
		if n == "World" then return WorldModule end
		return nil
	end,
}
local PlayerGui = makeInstance("PlayerGui")
local LocalPlayer = {
	UserId = 3508967215,
	Name = "TESTER",
	DisplayName = "TESTER",
	WaitForChild = function(self, n)
		if n == "PlayerScripts" then return PlayerScripts end
		if n == "PlayerGui" then return PlayerGui end
		return makeInstance("Folder")
	end,
}
local ReplicatedStorage = {
	WaitForChild = function(self, n)
		if n == "SS2D" then return SS2D end
		if n == "LocData" then return nil end
		return nil
	end,
}
local heartbeat = {}
local render = {}
local RunService = {
	Heartbeat = { Connect = function(self, f) table.insert(heartbeat, f); return { Disconnect = function() end } end },
	RenderStepped = { Connect = function(self, f) table.insert(render, f); return { Disconnect = function() end } end },
}
local Players = { LocalPlayer = LocalPlayer }
local UserInputService = { TouchEnabled = false, InputBegan = { Connect = function() return { Disconnect = function() end } end }, InputEnded = { Connect = function() return { Disconnect = function() end } end } }
local TweenService = { Create = function() return { Play = function() end, Cancel = function() end, Destroy = function() end } end }
local HttpService = {
	JSONEncode = function(self, t) return "{}" end,
	JSONDecode = function(self, s) return {} end,
}
local SoundService = {}
local pingValue = 42
local StatsService = { Network = { ServerStatsItem = { ["Data Ping"] = { GetValue = function() return pingValue end } } } }
local services = {
	Players = Players,
	ReplicatedStorage = ReplicatedStorage,
	RunService = RunService,
	TweenService = TweenService,
	UserInputService = UserInputService,
	HttpService = HttpService,
	SoundService = SoundService,
	Stats = StatsService,
}
env.game = {
	GetService = function(self, n) return services[n] or makeInstance(n) end,
	HttpGet = function(self, url)
		local u = tostring(url)
		if u:find("WindUI", 1, true) then return nil end
		if u:find("version.txt", 1, true) then return "4.67.0" end
		if u:find("policy.json", 1, true) then return "" end
		if u:find("sidestrike.luau", 1, true) then return "" end
		return ""
	end,
	JobId = "job1",
}
env.workspace = { GetServerTimeNow = function() return fakeNow end }
env.require = function(m)
	if m == WorldModule then return World end
	if m == CSModule then return ClientState end
	if m == NBModule then return NetBridge end
	if m == ControlsModule then return Controls end
	return nil
end

-- run the script
local gameSample = Controls.sample
local chunk, cerr = loadstring(SRC, "sidestrike-wraith")
if not chunk then
	print("COMPILE ERROR: " .. tostring(cerr))
	return
end
setfenv(chunk, env)
local ok, err = pcall(chunk)
print("RUN ok=" .. tostring(ok) .. " err=" .. tostring(err))
if not ok then return end
local api = env.SidestrikeWraith
print("API " .. tostring(api ~= nil) .. " version " .. tostring(api and api.version))
print("heartbeat conns " .. tostring(#heartbeat) .. " render conns " .. tostring(#render))

-- simulate 3 seconds of match: ball rolls toward our goal, car sits at 0
local moved, boosted, jumped = 0, 0, 0
local maxSx, maxSy = 0, 0
local oneshotBad = 0
for i = 1, 180 do
	fakeNow = fakeNow + 1 / 60
	-- ball drifts toward our goal (-x)
	world.ball.x = world.ball.x - 0.02
	if world.ball.x < -20 then world.ball.x = 5 end
	for _, f in ipairs(render) do pcall(f, 1 / 60) end
	for _, f in ipairs(heartbeat) do pcall(f) end
	local sx, sy, jp, jh, b, r, rr, sf = Controls.sample()
	local sx2, sy2, jp2, sf2 = Controls.sample()
	if jp and jp2 then oneshotBad = oneshotBad + 1 end
	if math.abs(sx) > 0.01 or math.abs(sy) > 0.01 then moved = moved + 1 end
	if b then boosted = boosted + 1 end
	if jp then jumped = jumped + 1 end
	if math.abs(sx) > maxSx then maxSx = math.abs(sx) end
	if math.abs(sy) > maxSy then maxSy = math.abs(sy) end
end
print(string.format("SIM moved=%d boosted=%d jumped=%d maxSx=%.2f maxSy=%.2f", moved, boosted, jumped, maxSx, maxSy))
print(string.format("ACTION %s oneshotBad=%d", tostring(api and api.action and api.action()), oneshotBad))
if api and api.diag then
	print("DIAG:\n" .. tostring(api.diag()))
end

local function runTicks(n)
	local mv = 0
	for i = 1, n do
		fakeNow = fakeNow + 1 / 60
		for _, f in ipairs(render) do pcall(f, 1 / 60) end
		for _, f in ipairs(heartbeat) do pcall(f) end
		local sx, sy = Controls.sample()
		if math.abs(sx) > 0.01 or math.abs(sy) > 0.01 then mv = mv + 1 end
	end
	return mv
end

-- static ball on the opponent side: the bot must drive toward it (+x)
world.ball.x = 8
world.ball.y = 1.5
world.ball.vx = 0
world.ball.vy = 0
runTicks(30)
local posN, posHit = 0, 0
for i = 1, 60 do
	fakeNow = fakeNow + 1 / 60
	for _, f in ipairs(render) do pcall(f, 1 / 60) end
	for _, f in ipairs(heartbeat) do pcall(f) end
	local sx = Controls.sample()
	if math.abs(sx) > 0.05 then
		posN = posN + 1
		if sx > 0 then posHit = posHit + 1 end
	end
end
print(string.format("ATTACKDIR %d/%d", posHit, posN))

-- static ball on our side: the bot must drive back toward it (-x)
world.ball.x = -8
world.ball.y = 1.5
world.ball.vx = 0
world.ball.vy = 0
runTicks(30)
local negN, negHit = 0, 0
for i = 1, 60 do
	fakeNow = fakeNow + 1 / 60
	for _, f in ipairs(render) do pcall(f, 1 / 60) end
	for _, f in ipairs(heartbeat) do pcall(f) end
	local sx = Controls.sample()
	if math.abs(sx) > 0.05 then
		negN = negN + 1
		if sx < 0 then negHit = negHit + 1 end
	end
end
print(string.format("DEFENDDIR %d/%d", negHit, negN))

-- autoPlay off: the bot must stop sending input
if api and api.config then
	api.config.autoPlay = false
	runTicks(20)
	local offMoved = runTicks(40)
	print("OFF moved=" .. tostring(offMoved))
	api.config.autoPlay = true
	local onMoved = runTicks(40)
	print("ON moved=" .. tostring(onMoved))

	-- phase Goal: the bot must stop during the goal replay
	ClientState.state.phase = "Goal"
	runTicks(20)
	local goalMoved = runTicks(40)
	print("GOAL moved=" .. tostring(goalMoved))
	ClientState.state.phase = "Play"
	local backMoved = runTicks(40)
	print("BACK moved=" .. tostring(backMoved))

	-- kickoff lab: the next goal within 8 s after the kickoff counts
	world.ball.x = 0
	world.ball.y = 1.5
	world.ball.vx = 0
	world.ball.vy = 0
	world.cars[1].body.x = -12
	world.cars[1].body.y = 1.5
	world.cars[2].body.x = 12
	world.cars[2].body.y = 1.5
	-- forced kickoff: Kickoff = GOLD makes the bot play GOLD KICKOFF
	api.config.kickoff = "GOLD"
	runTicks(6)
	local kfAct = tostring(api.action and api.action() or "")
	local kd0 = tostring(api.diag())
	print("KICKOFFFORCE gold=" .. tostring(kfAct == "GOLD KICKOFF"))
	api.config.kickoff = "Auto"
	ClientState.state.s1 = 1
	runTicks(3)
	local kd1 = tostring(api.diag())
	print("KICKOFF won=" .. tostring(kd1:find("goals 1/1", 1, true) ~= nil))
	world.ball.x = 0
	world.ball.y = 1.5
	world.ball.vx = 0
	world.ball.vy = 0
	runTicks(4)
	ClientState.state.s2 = 1
	runTicks(3)
	local kd2 = tostring(api.diag())
	print("KICKOFFLOSS won=" .. tostring(kd2:find("goals 1/2", 1, true) ~= nil))
	world.cars[1].body.x = 0
	world.cars[1].body.y = 1.5
	world.cars[2].body.x = 10
	world.cars[2].body.y = 1.5
	world.ball.x = 2
	world.ball.y = 1.5
	world.ball.vx = -3
	world.ball.vy = 2
	runTicks(10)

	-- humanizer on: the bot still moves and never errors
	api.config.humanizer = true
	world.ball.x = 8
	world.ball.y = 1.5
	world.ball.vx = 0
	world.ball.vy = 0
	runTicks(30)
	local hzMoved = runTicks(240)
	local hzDiag = tostring(api.diag())
	print("HUMANIZER moved=" .. tostring(hzMoved > 0) .. " err=" .. tostring(hzDiag:find("last error none", 1, true) ~= nil))
	api.config.humanizer = false
	runTicks(10)

	-- autoQueue in the lobby: the bot must call playPublic
	local keepSession = ClientState.session
	ClientState.session = nil
	ClientState.queue = nil
	actCalls = {}
	pingValue = 400
	runTicks(90)
	api.config.autoQueue = true
	runTicks(150)
	local badAct = 0
	for _, c in ipairs(actCalls) do
		if c.name == "playPublic" then badAct = badAct + 1 end
	end
	print("QUEUEBAD act=" .. (badAct == 0 and "none" or "playPublic"))
	pingValue = 42
	runTicks(150)
	local qAct = ""
	for _, c in ipairs(actCalls) do
		if c.name == "playPublic" then qAct = "playPublic" end
	end
	print("QUEUE act=" .. (qAct ~= "" and qAct or "none") .. " calls=" .. tostring(#actCalls))

	-- ranked guard: ping 200 ms pauses ranked queue, ping 42 ms resumes
	actCalls = {}
	api.config.queueType = "ranked"
	pingValue = 200
	runTicks(90)
	runTicks(150)
	local rBad = 0
	for _, c in ipairs(actCalls) do
		if c.name == "playRanked" or c.name == "playPublic" then rBad = rBad + 1 end
	end
	print("RANKEDBAD act=" .. (rBad == 0 and "none" or "act"))
	pingValue = 42
	runTicks(240)
	local rAct = ""
	for _, c in ipairs(actCalls) do
		if c.name == "playRanked" then rAct = "playRanked" end
	end
	print("RANKED act=" .. (rAct ~= "" and rAct or "none"))
	api.config.queueType = "casual"

	-- game ready guard: no queue while the client modules are empty
	local keepProfile, keepRemotes, keepClient = ClientState.profile, ClientState.remotes, NetBridge.client
	ClientState.profile = nil
	ClientState.remotes = nil
	NetBridge.client = nil
	actCalls = {}
	runTicks(150)
	print("READYBAD act=" .. (#actCalls == 0 and "none" or "act"))
	ClientState.profile = keepProfile
	ClientState.remotes = keepRemotes
	NetBridge.client = keepClient
	runTicks(420)
	local gOk = 0
	for _, c in ipairs(actCalls) do
		if c.name == "playPublic" then gOk = gOk + 1 end
	end
	print("READY act=" .. (gOk > 0 and "playPublic" or "none"))

	-- guard reset: Auto Queue off clears a paused connection guard flag,
	-- so the lobby status is not stuck on QUEUE PAUSED after the line recovers
	pingValue = 400
	runTicks(90)
	local gd0 = tostring(api.diag())
	pingValue = 42
	api.config.autoQueue = false
	runTicks(60)
	local gd1 = tostring(api.diag())
	actCalls = {}
	runTicks(120)
	print("GUARDOFF paused=" .. tostring(gd0:find("status QUEUE PAUSED", 1, true) ~= nil) .. " cleared=" .. tostring(gd1:find("status QUEUE PAUSED", 1, true) == nil and gd1:find("status LOBBY", 1, true) ~= nil) .. " off=" .. tostring(#actCalls == 0 and "none" or "act"))
	api.config.autoQueue = true
	runTicks(800)
	local gAct = ""
	for _, c in ipairs(actCalls) do
		if c.name == "playPublic" then gAct = "playPublic" end
	end
	print("GUARDBACK act=" .. (gAct ~= "" and gAct or "none"))

	-- tilt guard: 3 losses in a row pause Auto Queue; turning it off resumes
	api.config.tiltGuard = true
	local function fakeLoss(idx)
		local res = { winner = 2, myTeam = 1, score = { 0, 1 }, mySlot = 1, mode = "soccar", teamSize = 1, ranked = false, players = { [1] = { goals = 0, saves = 0, assists = 0, points = 0 } } }
		local keepSess = ClientState.session
		ClientState.session = { kind = "public", phase = "results", mode = "soccar", sid = "sidloss" .. tostring(idx), teamSize = 1, ranked = false, spectating = false, replay = false, testDrive = false, tutorial = false, map = "standard" }
		ClientState.results = res
		runTicks(3)
		ClientState.session = keepSess
		ClientState.results = nil
		runTicks(2)
	end
	for i = 1, 3 do
		fakeLoss(i)
	end
	actCalls = {}
	runTicks(150)
	local tBad = 0
	for _, c in ipairs(actCalls) do
		if c.name == "playPublic" then tBad = tBad + 1 end
	end
	local td = tostring(api.diag())
	print("TILT act=" .. (tBad == 0 and "none" or "playPublic") .. " paused=" .. tostring(td:find("loss run 3  paused true", 1, true) ~= nil) .. " status=" .. tostring(td:find("status TILT PAUSE", 1, true) ~= nil) .. " sess=" .. tostring(td:find("session live  W 0  L 3", 1, true) ~= nil))
	api.config.tiltGuard = false
	actCalls = {}
	runTicks(900)
	local tAct = ""
	for _, c in ipairs(actCalls) do
		if c.name == "playPublic" then tAct = "playPublic" end
	end
	print("TILTRESUME act=" .. (tAct ~= "" and tAct or "none"))
	-- tilt guard timer: after 10 minutes the queue resumes by itself
	api.config.tiltGuard = true
	for i = 4, 6 do
		fakeLoss(i)
	end
	actCalls = {}
	runTicks(150)
	local t2Bad = 0
	for _, c in ipairs(actCalls) do
		if c.name == "playPublic" then t2Bad = t2Bad + 1 end
	end
	local t2d = tostring(api.diag())
	print("TILT2 act=" .. (t2Bad == 0 and "none" or "playPublic") .. " tilts=" .. tostring(t2d:find("tilts 2", 1, true) ~= nil))
	actCalls = {}
	runTicks(37000)
	local tEnd = ""
	for _, c in ipairs(actCalls) do
		if c.name == "playPublic" then tEnd = "playPublic" end
	end
	local te = tostring(api.diag())
	print("TILTEND act=" .. (tEnd ~= "" and tEnd or "none") .. " unpaused=" .. tostring(te:find("paused false", 1, true) ~= nil))
	api.config.tiltGuard = false
	api.config.autoQueue = false
	ClientState.session = keepSession
end

-- rank badge tracker and starter badge checklist (v5.8.0)
do
	local keepRanked = ClientState.profile.ranked
	ClientState.profile.ranked = { ["1"] = "Nitro II" }
	runTicks(150)
	local rbd = tostring(api.diag())
	print("RANKBADGE nitro=" .. tostring(rbd:find("RANK BADGES  Nitro Rank done  ·  Velocity Rank 0/1  ·  Overdrive Rank 0/1  ·  Hyperdrive Rank 0/1", 1, true) ~= nil))
	ClientState.profile.ranked = { ["1"] = "Nitro II", ["2"] = "Overdrive III" }
	runTicks(150)
	local rbd2 = tostring(api.diag())
	print("RANKBADGE over=" .. tostring(rbd2:find("RANK BADGES  Nitro Rank done  ·  Velocity Rank done  ·  Overdrive Rank done  ·  Hyperdrive Rank 0/1", 1, true) ~= nil))
	ClientState.profile.ranked = keepRanked
	ClientState.profile.tutorialDone = true
	runTicks(150)
	local sbd = tostring(api.diag())
	print("STARTERBADGE text=" .. tostring(sbd:find("STARTER BADGES  Welcome done  ·  Tutorial Graduate done  ·  First Goal 0/1  ·  First Win 0/1  ·  First Save 0/1  ·  Toolbox Opener 0/1", 1, true) ~= nil))
	ClientState.profile.tutorialDone = nil
end

-- robustness: null out one game field at a time, step must not error
local function lastErr()
	local d = tostring(api and api.diag and api.diag() or "")
	local m = string.match(d, "last error ([^\n]+)")
	return m or "?"
end
local function probe(name, fn, restore)
	fn()
	runTicks(40)
	local e = lastErr()
	print("ROBUST " .. name .. " err=" .. tostring(e))
	restore()
	runTicks(20)
end
local keepRoster = ClientState.roster
probe("roster", function() ClientState.roster = nil end, function() ClientState.roster = keepRoster end)
local keepState = ClientState.state
probe("state", function() ClientState.state = nil end, function() ClientState.state = keepState end)
local keepProfile = ClientState.profile
probe("profile", function() ClientState.profile = nil end, function() ClientState.profile = keepProfile end)
local keepSettings = ClientState.settings
probe("settings", function() ClientState.settings = nil end, function() ClientState.settings = keepSettings end)
local keepMut = world.mut
probe("mut", function() world.mut = nil end, function() world.mut = keepMut end)
local keepBall = world.ball
probe("ball", function() world.ball = nil end, function() world.ball = keepBall end)
local keepCar = world.cars[1]
probe("car", function() world.cars[1] = nil end, function() world.cars[1] = keepCar end)
local keepArena = world.arena
probe("arena", function() world.arena = nil end, function() world.arena = keepArena end)
local keepBody = keepCar and keepCar.body
probe("carbody", function() if keepCar then keepCar.body = nil end end, function() if keepCar then keepCar.body = keepBody end end)
local keepSession = ClientState.session
probe("session", function() ClientState.session = nil end, function() ClientState.session = keepSession end)
local keepClient = NetBridge.client
probe("client", function() NetBridge.client = nil end, function() NetBridge.client = keepClient end)

-- hook replaced test: game overwrites Controls.sample, step should re-hook
local neutral = function() return 0, 0, false, false, false, false, false, false end
Controls.sample = neutral
for i = 1, 200 do
	fakeNow = fakeNow + 1 / 60
	for _, f in ipairs(heartbeat) do pcall(f) end
end
print("REHOOK " .. tostring(Controls.sample ~= nil and Controls.sample ~= neutral))
if api and api.diag then
	local d = tostring(api.diag())
	for line in string.gmatch(d, "[^\n]+") do
		if line:find("hook", 1, true) or line:find("last error", 1, true) or line:find("game ", 1, true) then
			print("DIAG2 " .. line)
		end
	end
end

-- stop: Controls.sample must go back to the game's own function
if api and api.stop then
	pcall(api.stop)
	print("STOP restored=" .. tostring(Controls.sample == gameSample))
end
