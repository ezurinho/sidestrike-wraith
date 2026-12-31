"""Functional tests for the pure logic in sidestrike.luau and loader.luau.

It pulls the real functions out of the source (helpers, rank presets, profiles,
learning, humanizer, jump time, clip text, loader SHA-256) and runs them in
luau.exe with small assertions. It also runs the loader with a good body and
with a tampered body: the good one must run, the tampered one must refuse.
No game needed.

Run: python tools/func_test.py
"""

import hashlib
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


def cut(src, start, end):
    i = src.index(start)
    j = src.index(end, i)
    return src[i:j]


TESTS = r"""
local checks = 0
local function ok(cond, msg)
	if not cond then
		error("FAIL: " .. msg, 0)
	end
	checks = checks + 1
end

-- helpers
ok(clamp(5, 0, 1) == 1, "clamp high")
ok(clamp(-5, 0, 1) == 0, "clamp low")
ok(clamp(0.5, 0, 1) == 0.5, "clamp mid")
ok(len(3, 4) == 5, "len 3-4-5")
math.randomseed(11)
for i = 1, 50 do
	local r = rand(2, 3)
	ok(r >= 2 and r <= 3, "rand bounds")
end

-- car top speed from the vehicle preset (Tuning.VehicleVariants)
ok(carSpeed(nil) == 14.5 and carSpeed({}) == 14.5, "car speed default")
ok(carSpeed({ vehicle = "standard" }) == 14.5, "car speed standard")
ok(carSpeed({ vehicle = "medpace" }) == 17.25, "car speed medpace")
ok(carSpeed("x") == 14.5, "car speed bad input")

-- jump time: 0 on the ground, grows with height, nil when too high
ok(jumpTimeForHeight(0.5) == 0, "jump time below car")
ok(jumpTimeForHeight(0.9) == 0, "jump time at car")
local t5 = jumpTimeForHeight(5)
local t10 = jumpTimeForHeight(10)
local t20 = jumpTimeForHeight(20)
ok(t5 and t10 and t20, "jump time reachable")
ok(t5 > 0 and t10 > t5 and t20 > t10, "jump time grows")
ok(jumpTimeForHeight(200) > t20, "jump time keeps growing with boost")
ok(math.abs(t10 - 0.710) < 0.003, "jump time uses car gravity 9.81")
ok(jumpTimeForHeight(10, nil) == t10, "jump time nil gravity default")
ok(math.abs(jumpTimeForHeight(10, 0.5) - 0.6505) < 0.003, "jump time low gravity")
ok(math.abs(jumpTimeForHeight(10, 2) - 0.9316) < 0.003, "jump time high gravity")
ok(jumpTimeForHeight(10, 0.5) < t10 and jumpTimeForHeight(10, 2) > t10, "jump time scales with gravity")
ok(jumpTimeForHeight(10, 1, nil) == t10 and jumpTimeForHeight(10, 1, 1) == t10, "jump time boost default")
ok(jumpTimeForHeight(10, 1, 2) < t10, "jump time strong boost faster")
ok(jumpTimeForHeight(10, 1, 0.5) > t10, "jump time weak boost slower")
ok(math.abs(jumpTimeForHeight(10, 1, 2) - 0.530) < 0.003, "jump time boost power 2")
ok(math.abs(jumpTimeForHeight(10, 1, 0.5) - 0.970) < 0.003, "jump time boost power 0.5")

-- aerial lab: bands, pick, record, best, tune, text
ok(Stats.aerialBand(1.5) == 1 and Stats.aerialBand(3.9) == 1, "aerial band low")
ok(Stats.aerialBand(4) == 2 and Stats.aerialBand(7.9) == 2, "aerial band mid")
ok(Stats.aerialBand(8) == 3 and Stats.aerialBand(20) == 3, "aerial band high")
ok(Stats.aerialBand(nil) == 1, "aerial band nil low")
ok(Stats.aerialPick(0, 2) == 1, "aerial pick explore 1")
ok(Stats.aerialPick(1, 2) == 2 and Stats.aerialPick(2, 2) == 2, "aerial pick best")
ok(Stats.aerialPick(3, 2) == 2, "aerial pick explore 2")
ok(Stats.aerialPick(6, 2) == 3, "aerial pick explore 3")
ok(Stats.aerialPick(9, 2) == 1, "aerial pick explore wraps")
local ad = Stats.aerialData(nil)
ok(ad.tries == 0 and ad.best == 2 and ad.offset == 0 and ad.games == 0, "aerial data defaults")
ok(#ad.bands == 3 and #ad.cands == 3, "aerial data tables")
ok(Stats.aerialText(nil):find("No aerial tries yet", 1, true) ~= nil, "aerial text empty")
ad = Stats.aerialRecord(ad, 2, 1, true)
ok(ad.tries == 1 and ad.bands[2].a == 1 and ad.bands[2].h == 1 and ad.cands[1].a == 1 and ad.cands[1].h == 1, "aerial record hit")
ad = Stats.aerialRecord(ad, 3, 2, false)
ok(ad.tries == 2 and ad.bands[3].a == 1 and ad.bands[3].h == 0 and ad.cands[2].a == 1 and ad.cands[2].h == 0, "aerial record miss")
ad = Stats.aerialRecord(ad, 2, 1, true)
ok(ad.cands[1].h == 2 and ad.cands[1].a == 2, "aerial record second hit")
ok(Stats.aerialBest(ad) == 1, "aerial best picks the hits")
ad = Stats.aerialTune(ad)
ok(ad.best == 1 and ad.offset == -0.08 and ad.games == 1, "aerial tune sets offset")
local at = Stats.aerialText(ad)
ok(at:find("hits 2/3", 1, true) ~= nil, "aerial text hits")
ok(at:find("mid 2/2", 1, true) ~= nil and at:find("high 0/1", 1, true) ~= nil, "aerial text bands")
ok(at:find("mid -0.08 s", 1, true) ~= nil and at:find("games 1", 1, true) ~= nil, "aerial text best")
ok(at:find("landings", 1, true) == nil, "aerial text no landings")
local al = Stats.aerialData(nil)
al = Stats.aerialRecord(al, 2, 2, true)
al = Stats.aerialLand(al, true)
al = Stats.aerialLand(al, false)
ok(al.land == 2 and al.down == 1, "aerial land counts")
ok(Stats.aerialText(al):find("landings 1/2 wheels down", 1, true) ~= nil, "aerial text landings")
ok(Stats.aerialText(al):find("upside down", 1, true) == nil, "aerial text landings hint waits for 4")
local alh = Stats.aerialData(nil)
alh = Stats.aerialRecord(alh, 2, 2, true)
for i = 1, 5 do alh = Stats.aerialLand(alh, i <= 2) end
ok(Stats.aerialText(alh):find("landings 2/5 wheels down", 1, true) ~= nil, "aerial text landings low count")
ok(Stats.aerialText(alh):find("you land upside down a lot, flip back after the hit", 1, true) ~= nil, "aerial text landings hint")
local alh2 = Stats.aerialData(nil)
alh2 = Stats.aerialRecord(alh2, 2, 2, true)
for i = 1, 4 do alh2 = Stats.aerialLand(alh2, i <= 2) end
ok(Stats.aerialText(alh2):find("upside down", 1, true) == nil, "aerial text landings hint ok half")
local ad2 = Stats.aerialData(nil)
ok(Stats.aerialBest(ad2) == 2, "aerial best tie keeps middle")
ad2 = Stats.aerialRecord(ad2, 1, 1, false)
ad2 = Stats.aerialRecord(ad2, 1, 3, false)
ok(Stats.aerialBest(ad2) == 2, "aerial best tie keeps middle after misses")
ad2 = Stats.aerialRecord(ad2, 1, 3, true)
ok(Stats.aerialBest(ad2) == 2, "aerial best tie with one hit")
ad2 = Stats.aerialRecord(ad2, 1, 3, true)
ok(Stats.aerialBest(ad2) == 3, "aerial best picks the hit")
ad2 = Stats.aerialTune(ad2)
ok(ad2.offset == 0.08 and ad2.best == 3, "aerial tune positive offset")
ok(Stats.aerialText(ad2):find("low +0.08 s", 1, true) ~= nil, "aerial text positive lead")
ok(Stats.aerialText(ad2):find("hits 2/4 (50%)", 1, true) ~= nil, "aerial text percent")
local ad3 = Stats.aerialData({ bands = { "x" }, cands = { { a = "2", h = "1" } }, best = 9, tries = -4, games = -1 })
ok(ad3.best == 3 and ad3.tries == 0 and ad3.games == 0, "aerial data repairs numbers")
ok(ad3.bands[1].a == 0 and ad3.bands[1].h == 0 and #ad3.bands == 3, "aerial data repairs bands")
ok(ad3.cands[1].a == 2 and ad3.cands[1].h == 1 and #ad3.cands == 3, "aerial data repairs cands")

-- kickoff lab: record, best, pick, text, data repair
local kd = Stats.kickData(nil)
ok(kd.w == 0 and kd.l == 0 and kd.tries == 0 and kd.best == "", "kick data defaults")
ok(Stats.kickText(nil):find("No kickoffs yet", 1, true) ~= nil, "kick text empty")
ok(Stats.kickPick(kd, 0) == "FAKE", "kick pick explore fake")
ok(Stats.kickPick(kd, 1) == nil, "kick pick no data")
kd = Stats.kickRecord(kd, "FAKE", true)
ok(kd.w == 1 and kd.l == 0 and kd.tries == 1 and kd.by.FAKE.w == 1, "kick record win")
kd = Stats.kickRecord(kd, "GOLD", false)
ok(kd.w == 1 and kd.l == 1 and kd.tries == 2 and kd.by.GOLD.l == 1, "kick record loss")
ok(Stats.kickBest(kd) == "FAKE", "kick best picks the win")
ok(Stats.kickPick(kd, 1) == "FAKE" and Stats.kickPick(kd, 2) == "FAKE", "kick pick best")
ok(Stats.kickPick(kd, 3) == "GOLD", "kick pick explore gold")
local kt = Stats.kickText(kd)
ok(kt:find("goals 1/2 (50%)", 1, true) ~= nil, "kick text percent")
ok(kt:find("fake 1/1", 1, true) ~= nil and kt:find("gold 0/1", 1, true) ~= nil, "kick text by strat")
ok(kt:find("best fake", 1, true) ~= nil and kt:find("2 of 3 kickoffs", 1, true) ~= nil, "kick text best")
ok(Stats.kickText(kd, "GOLD"):find("forced gold", 1, true) ~= nil, "kick text forced")
ok(Stats.kickText(kd, "Auto"):find("best fake", 1, true) ~= nil, "kick text auto best")
local kdLow = Stats.kickData(nil)
for i = 1, 6 do kdLow = Stats.kickRecord(kdLow, "FAKE", i <= 2) end
ok(Stats.kickText(kdLow):find("you lose the kickoff a lot, try another kickoff", 1, true) ~= nil, "kick text low hint")
local kdHalf = Stats.kickData(nil)
for i = 1, 6 do kdHalf = Stats.kickRecord(kdHalf, "FAKE", i <= 3) end
ok(Stats.kickText(kdHalf):find("lose the kickoff", 1, true) == nil, "kick text half no hint")
local kdFew = Stats.kickData(nil)
for i = 1, 5 do kdFew = Stats.kickRecord(kdFew, "FAKE", false) end
ok(Stats.kickText(kdFew):find("lose the kickoff", 1, true) == nil, "kick text hint waits for six")
local kd2 = Stats.kickRecord(nil, "SIMPLE", true)
kd2 = Stats.kickRecord(kd2, "SIMPLE", true)
kd2 = Stats.kickRecord(kd2, "SIMPLE", true)
ok(Stats.kickBest(kd2) == "SIMPLE", "kick best simple")
ok(Stats.kickPick(kd2, 1) == nil, "kick pick ignores simple")
local kd3 = Stats.kickData({ w = "3", l = -2, by = { FAKE = { w = "2", l = "1" } }, best = "NOPE", tries = -1 })
ok(kd3.w == 3 and kd3.l == 0 and kd3.tries == 0 and kd3.best == "", "kick data repairs numbers")
ok(kd3.by.FAKE.w == 2 and kd3.by.FAKE.l == 1 and kd3.by.GOLD.w == 0, "kick data repairs by")
ad3 = Stats.aerialRecord(ad3, 99, -5, true)
ok(ad3.bands[3].a == 1 and ad3.bands[3].h == 1 and ad3.cands[1].a == 3 and ad3.cands[1].h == 2, "aerial record clamps band and cand")
ok(Stats.aerialText(ad3):find("high 1/1", 1, true) ~= nil, "aerial text clamps band")
ok(Stats.aerialText(nil):find("No aerial tries yet", 1, true) ~= nil, "aerial text empty after reset")
-- per band leads: band 2 likes -0.08, band 3 likes +0.08, band 1 stays 0
local ab = Stats.aerialData(nil)
ab = Stats.aerialRecord(ab, 2, 1, true)
ab = Stats.aerialRecord(ab, 2, 1, true)
ab = Stats.aerialRecord(ab, 3, 3, true)
ab = Stats.aerialRecord(ab, 3, 3, true)
ab = Stats.aerialRecord(ab, 1, 2, false)
ab = Stats.aerialTune(ab)
ok(ab.bands[2].best == 1 and ab.bands[2].offset == -0.08, "aerial band 2 best lead")
ok(ab.bands[3].best == 3 and ab.bands[3].offset == 0.08, "aerial band 3 best lead")
ok(ab.bands[1].best == 3 and ab.bands[1].offset == 0.08, "aerial band 1 tries a new lead after a miss")
ok(Stats.aerialLead(ab, 2) == -0.08 and Stats.aerialLead(ab, 3) == 0.08 and Stats.aerialLead(ab, 1) == 0.08, "aerial lead per band")
ok(Stats.aerialLead(ab, 99) == 0.08, "aerial lead clamps band")
local abt = Stats.aerialText(ab)
ok(abt:find("lead low +0.08 s", 1, true) ~= nil and abt:find("mid -0.08 s", 1, true) ~= nil and abt:find("high +0.08 s", 1, true) ~= nil, "aerial text per band leads")
ok(Stats.aerialBestOf(ab.bands[2].cands, 2) == 1, "aerial best of band")
ok(ab.bands[2].cands[1].a == 2 and ab.bands[2].cands[1].h == 2, "aerial band cands count")

-- rank presets: every key is copied and the name is saved
for name, p in pairs(RANK_PRESETS) do
	applyRankPreset(name)
	ok(CONFIG.rankPreset == name, "rank preset name " .. name)
	for k, v in pairs(p) do
		ok(CONFIG[k] == v, "rank preset " .. name .. "." .. k)
	end
end
local rankBefore = CONFIG.rankPreset
applyRankPreset("No Such Rank")
ok(CONFIG.rankPreset == rankBefore, "unknown rank preset does nothing")

-- profiles: every key is copied and the name is saved
for name, p in pairs(PROFILES) do
	applyProfile(name)
	ok(CONFIG.profile == name, "profile name " .. name)
	for k, v in pairs(p) do
		ok(CONFIG[k] == v, "profile " .. name .. "." .. k)
	end
end
local profBefore = CONFIG.profile
applyProfile("No Such Profile")
ok(CONFIG.profile == profBefore, "unknown profile does nothing")

-- feature key: zone, height, distance, rival near, fast ball, deep defense
ok(featureKey(1, 2, 3, true, false, true) == "123RSD", "feature key R/S/D")
ok(featureKey(0, 0, 0, false, false, false) == "000NSA", "feature key N/S/A")
ok(featureKey(2, 1, 4, false, true, false) == "214NFA", "feature key N/F/A")

-- learning: prior 0.5, record updates, count, reset
Stats.data = {}
ok(Learn.avg("k", "a") == nil, "learn avg empty")
Learn.record("k", "a", 1.0)
ok(Learn.avg("k", "a") == 1.5 / 2, "learn avg after +1")
Learn.record("k", "a", 0.0)
ok(Learn.avg("k", "a") == 1.5 / 3, "learn avg after +0")
Learn.record("k", "b", -0.5)
ok(Learn.avg("k", "b") == 0.0 / 2, "learn avg negative")
local seen, states = Learn.count()
ok(seen == 2 and states == 1, "learn count")
ok(Stats.dirty == true, "learn marks dirty")
Learn.reset()
seen, states = Learn.count()
ok(seen == 0 and states == 0, "learn reset")
ok(Learn.avgs().ground == nil and Learn.avgs().aerial == nil, "learn avgs empty")
ok(Learn.summary() == "LEARNED 0 of 0 cells", "learn summary empty")
Learn.record("k1", "ground", 1.0)
Learn.record("k1", "ground", 1.0)
Learn.record("k2", "aerial", -0.5)
ok(Learn.avgs().ground == 2.5 / 3, "learn avgs ground")
ok(Learn.avgs().aerial == 0.0, "learn avgs aerial")
ok(Learn.summary() == "LEARNED 2 of 4 cells  ·  ground 83%  aerial 0%", "learn summary text")
Learn.reset()

-- humanizer: off = untouched
CONFIG.humanizer = false
local x, y = humanize(0, 0.5, -0.5, false, false, false, false, false)
ok(x == 0.5 and y == -0.5, "humanize off keeps stick")

-- levels scale reaction, error, jitter and pause
CONFIG.humanizer = true
CONFIG.reaction = 0.3
CONFIG.failRate = 0.2
CONFIG.humanizerLevel = "normal"
local hn = humanizerParams()
ok(hn.react == 0.3 and hn.err == 0.2, "humanizer normal base")
CONFIG.humanizerLevel = "high"
local hh = humanizerParams()
ok(hh.react > hn.react and hh.err > hn.err and hh.jitter > hn.jitter, "humanizer high scales up")
ok(hh.pauseMin < hn.pauseMin and hh.pauseMax < hn.pauseMax, "humanizer high pauses more often")
CONFIG.humanizerLevel = "low"
local hl = humanizerParams()
ok(hl.react < hn.react and hl.err < hn.err and hl.jitter < hn.jitter, "humanizer low scales down")
ok(hl.pauseMin > hn.pauseMin and hl.pauseMax > hn.pauseMax, "humanizer low pauses less")
ok(hh.stickStep < hn.stickStep and hn.stickStep < hl.stickStep, "humanizer stick step scales")
ok(hh.holdMin > hn.holdMin and hn.holdMin > hl.holdMin and hh.holdMax > hn.holdMax and hn.holdMax > hl.holdMax, "humanizer hold scales")
CONFIG.humanizerLevel = "high"
CONFIG.failRate = 0.6
ok(humanizerParams().err == 0.6, "humanizer error cap")
CONFIG.failRate = 0.2
CONFIG.humanizerLevel = "normal"

-- humanizer stick reaction hold: a big stick change waits 80 to 150 ms
Human.lastStick.x, Human.lastStick.y = 0, 0
Human.lastTarget.x, Human.lastTarget.y = 0, 0
Human.holdUntil = 0
local h0x = humanize(0, 1, 0, false, false, false, false, false)
ok(h0x == 0, "humanize stick hold on big change")
local h1x = humanize(0.2, 1, 0, false, false, false, false, false)
ok(h1x > 0.4 and h1x < 0.6, "humanize stick moves after hold")

-- humanizer hold is right skewed: mostly near the low end, never over holdMax
math.randomseed(7)
local hMin, hMax, hSum, hN = 9, 0, 0, 200
for i = 1, hN do
	Human.lastStick.x, Human.lastStick.y = 0, 0
	Human.lastTarget.x, Human.lastTarget.y = 0, 0
	Human.holdUntil = 0
	humanize(0, 1, 0, false, false, false, false, false)
	local h = Human.holdUntil
	if h < hMin then hMin = h end
	if h > hMax then hMax = h end
	hSum = hSum + h
end
local hnp = humanizerParams()
ok(hMin >= hnp.holdMin - 1e-6 and hMax <= hnp.holdMax + 1e-6, "humanize hold bounds")
ok(hSum / hN < (hnp.holdMin + hnp.holdMax) / 2, "humanize hold right skewed")

-- humanizer stick smoothing: the stick moves toward the target along a curve
Human.lastStick.x, Human.lastStick.y = 0, 0
Human.lastTarget.x, Human.lastTarget.y = 1, 0
Human.holdUntil = 0
local sm1x, sm1y = humanize(0, 1, 0, false, false, false, false, false)
ok(sm1x > 0.4 and sm1x < 0.6 and math.abs(sm1y) < 0.1, "humanize stick first step")
local sm2x = humanize(0, 1, 0, false, false, false, false, false)
ok(sm2x > sm1x and sm2x > 0.9, "humanize stick reaches target")
local sm3x = humanize(0.2, 0, 0, false, false, false, false, false)
ok(sm3x > 0.9, "humanize stick holds on release")
local sm4x = humanize(0.5, 0, 0, false, false, false, false, false)
ok(sm4x > 0.3 and sm4x < 0.7, "humanize stick releases smoothly")
local sm5x = humanize(0.7, 0, 0, false, false, false, false, false)
ok(math.abs(sm5x) < 0.01, "humanize stick settles")

-- humanizer tremor is band limited (smooth), not white noise
math.randomseed(11)
Human.lastStick.x, Human.lastStick.y = 0.5, 0
Human.lastTarget.x, Human.lastTarget.y = 0.5, 0
Human.holdUntil = 0
Human.tremorX, Human.tremorY = 0, 0
local prevT, diffSum, tN = nil, 0, 0
for i = 1, 200 do
	local tx = humanize(0, 0.5, 0, false, false, false, false, false)
	if prevT then
		diffSum = diffSum + math.abs(tx - prevT)
		tN = tN + 1
	end
	prevT = tx
end
ok(diffSum / tN < 0.017, "humanize tremor is smooth")
-- tremor is smaller on a fast stick than on a slow stick
local function tremorStd(sx)
	math.randomseed(13)
	Human.lastStick.x, Human.lastStick.y = sx, 0
	Human.lastTarget.x, Human.lastTarget.y = sx, 0
	Human.holdUntil = 0
	Human.tremorX, Human.tremorY = 0, 0
	local sum, sum2, n = 0, 0, 0
	for i = 1, 200 do
		local tx = humanize(0, sx, 0, false, false, false, false, false)
		local d = tx - sx
		sum = sum + d
		sum2 = sum2 + d * d
		n = n + 1
	end
	local mean = sum / n
	return math.sqrt(math.max(0, sum2 / n - mean * mean))
end
ok(tremorStd(0.2) > tremorStd(0.8) * 1.15, "humanize tremor drops on fast stick")

-- humanizer stall timing: low is slower and chains less, high is faster and chains more
CONFIG.humanizerLevel = "low"
local sl = humanizerParams()
CONFIG.humanizerLevel = "normal"
local sn = humanizerParams()
CONFIG.humanizerLevel = "high"
local sh = humanizerParams()
ok(sl.stallDelay > sn.stallDelay and sn.stallDelay > sh.stallDelay, "humanizer stall delay order")
ok(sl.stallMax < sn.stallMax and sn.stallMax < sh.stallMax, "humanizer stall chain order")
ok(sl.stallMax == 1 and sn.stallMax == 2 and sh.stallMax == 3, "humanizer stall chain values")
CONFIG.humanizerLevel = "normal"

-- humanize: zero stick stays zero when centered, stick stays in [-1, 1]
math.randomseed(5)
for i = 1, 100 do
	Human.lastStick.x, Human.lastStick.y = 0, 0
	local zx, zy = humanize(i * 0.01, 0, 0, false, false, false, false, false)
	ok(zx == 0 and zy == 0, "humanize zero stick")
	local jx, jy = humanize(i * 0.01, 0.5, -0.5, false, false, false, false, false)
	ok(jx >= -1 and jx <= 1 and jy >= -1 and jy <= 1, "humanize stick bounds")
end

-- jump gate: off = always true
CONFIG.humanizer = false
ok(jumpGate(0, false) == true, "jump gate off")

-- jump gate: on = reaction delay, fail rate, flip skips cooldown
CONFIG.humanizer = true
CONFIG.humanizerLevel = "normal"
CONFIG.reaction = 0.3
CONFIG.failRate = 0.0
Human.jumpBlockedUntil = 0
ok(jumpGate(10, false) == true, "jump gate first press")
ok(Human.jumpBlockedUntil > 10 and Human.jumpBlockedUntil <= 10 + 0.3 + 0.5, "jump gate delay range")
ok(jumpGate(10.01, false) == false, "jump gate blocked during delay")
ok(jumpGate(11, false) == true, "jump gate open after delay")
Human.jumpBlockedUntil = 100
ok(jumpGate(50, true) == true, "jump gate flip skips cooldown")
ok(Human.jumpBlockedUntil == 100, "jump gate flip keeps cooldown")
CONFIG.failRate = 1.0
Human.jumpBlockedUntil = 0
ok(jumpGate(200, false) == false, "jump gate miss at failRate 1")
CONFIG.failRate = 0.0

-- humanizer reaction is ex-Gaussian: normal part plus an exponential tail
math.randomseed(21)
CONFIG.humanizer = true
CONFIG.humanizerLevel = "normal"
CONFIG.reaction = 0.2
CONFIG.failRate = 0.0
local rSum, rN, rMax, rSlow = 0, 0, 0, 0
for i = 1, 300 do
	Human.jumpBlockedUntil = 0
	jumpGate(1000 + i, false)
	local d = Human.jumpBlockedUntil - (1000 + i)
	rSum = rSum + d
	rN = rN + 1
	if d > rMax then rMax = d end
	if d > 0.28 then rSlow = rSlow + 1 end
end
ok(rSum / rN > 0.215 and rSum / rN < 0.26, "humanizer reaction mean")
ok(rMax < 0.6, "humanizer reaction tail cap")
ok(rSlow > 0 and rSlow < 90, "humanizer reaction tail rare")

-- clip text
Stats.data = { highlights = {} }
ok(Stats.clipText() == nil, "clip empty")
Stats.data.highlights = { { k = "GOLD SHOT", s = "2 - 1", m = "soccar", t = 0 } }
local c1 = Stats.clipText()
ok(type(c1) == "string" and c1:find("Sidestrike Wraith clip: ", 1, true) == 1, "clip one prefix")
ok(c1:find("GOLD SHOT", 1, true) ~= nil, "clip one text")
Stats.data.highlights[2] = { k = "DASH", s = "3 - 1", m = "hoops", t = 0 }
local c2 = Stats.clipText(2)
ok(c2:find("Sidestrike Wraith clips: ", 1, true) == 1, "clip many prefix")
ok(c2:find(" | ", 1, true) ~= nil, "clip many separator")
local c3 = Stats.clipText(3)
ok(c3:find("GOLD SHOT", 1, true) ~= nil and c3:find("DASH", 1, true) ~= nil, "clip n larger than list")

-- stall trainer feedback: ideal 150-320 ms, off center, falling ball
ok(stallFeedback(0.2, false, false) == "PERFECT", "stall feedback perfect")
ok(stallFeedback(0.15, false, false) == "PERFECT", "stall feedback low edge")
ok(stallFeedback(0.32, false, false) == "PERFECT", "stall feedback high edge")
ok(stallFeedback(0.1, false, false) == "TOO FAST", "stall feedback too fast")
ok(stallFeedback(0.4, false, false) == "TOO SLOW", "stall feedback too slow")
ok(stallFeedback(0.2, true, false) == "OFF CENTER", "stall feedback off center")
ok(stallFeedback(0.2, false, true) == "PURPLE CATCH", "stall feedback purple catch")
ok(stallFeedback(0.1, true, true) == "PURPLE CATCH", "stall feedback falling wins")

-- shot trainer catalog: names, actions, progress record, session summary
ok(#SHOTS >= 16, "shot catalog size")
ok(SHOT_NAMES[1] == "FLIP SHOT", "shot first name")
ok(SHOT_DEF["GOLD SHOT"] ~= nil, "shot def gold")
ok(SHOT_BY_ACTION["PURPLE SHOT"] == "PURPLE SHOT", "shot by action purple")
ok(SHOT_BY_ACTION["STALL"] == "STALL CHAIN", "shot by action stall")
ok(SHOT_BY_ACTION["WALL PINCH"] == "PINCH SHOT", "shot by action wall pinch")
ok(GROUND_SHOTS["DASH"] == true and GROUND_SHOTS["AERIAL"] == nil, "ground shots table")
for i = 1, #SHOTS do
	local s = SHOTS[i]
	ok(type(s.name) == "string" and #s.name > 0, "shot name " .. i)
	ok(type(s.actions) == "table" and #s.actions >= 1, "shot actions " .. s.name)
	ok(type(s.timing) == "string" and #s.timing > 0, "shot timing " .. s.name)
	ok(type(s.keys) == "string" and #s.keys > 0, "shot keys " .. s.name)
	ok(type(s.hint) == "string" and #s.hint > 0, "shot hint " .. s.name)
	ok(shotIs(s.name, s.actions[1]) == true, "shot is own action " .. s.name)
	ok(shotIs(s.name, "NO SUCH ACTION") == false, "shot is not other action " .. s.name)
end
ok(shotIs("NO SUCH SHOT", "DASH") == false, "shot is unknown name")
Stats.data = {}
local r1 = shotRec("FLIP SHOT")
ok(r1.a == 0 and r1.h == 0 and r1.best == 0, "shot rec starts zero")
r1.a = 3
r1.h = 2
r1.best = 2
local r2 = shotRec("FLIP SHOT")
ok(r2 == r1 and r2.a == 3, "shot rec persists")
ok(shotPeek("FLIP SHOT").h == 2, "shot peek reads saved")
local r3 = shotPeek("DASH")
ok(r3.a == 0 and r3.h == 0, "shot peek missing is zero")
ok(Stats.data.shots["DASH"] == nil, "shot peek does not create")
ok(sessionSummary(nil, 0):find("SESSION  0m", 1, true) == 1, "session summary empty")
local ss = sessionSummary({ stalls = 3, bestChain = 2, goals = 1, saves = 2, shots = { ["FLIP SHOT"] = 4, ["DASH"] = 2 } }, 12)
ok(ss:find("12m", 1, true) ~= nil, "session summary minutes")
ok(ss:find("stalls 3 (best chain x2)", 1, true) ~= nil, "session summary stalls")
ok(ss:find("goals 1", 1, true) ~= nil and ss:find("saves 2", 1, true) ~= nil, "session summary goals saves")
ok(ss:find("shots 6", 1, true) ~= nil, "session summary shot total")
ok(ss:find("FLIP SHOT x4", 1, true) ~= nil and ss:find("DASH x2", 1, true) ~= nil, "session summary shot list")
local ssGain = sessionSummary({ stalls = 1, bestChain = 1, goals = 2, saves = 0, shots = {}, xp = 240, coins = 90, passXp = 120, mvps = 2 }, 8)
ok(ssGain:find("XP +240  Bolts +90  Pass XP +120  MVP x2", 1, true) ~= nil, "session summary gains")
local ssNo = sessionSummary({ xp = 0, coins = 0, passXp = 0, mvps = 0 }, 1)
ok(ssNo:find("XP +", 1, true) == nil and ssNo:find("MVP x", 1, true) == nil, "session summary no gains")
local ssXp = sessionSummary({ xp = 50 }, 1)
ok(ssXp:find("XP +50  Bolts +0", 1, true) ~= nil and ssXp:find("Pass XP", 1, true) == nil, "session summary xp only")
local ssWl = sessionSummary({ w = 3, l = 1, stalls = 2, bestChain = 1, goals = 1, saves = 0, shots = {} }, 10)
ok(ssWl:find("SESSION  10m  W 3  L 1", 1, true) == 1, "session summary wl")
ok(sessionSummary(nil, 0):find("W 0  L 0", 1, true) ~= nil, "session summary wl zero")
local ssKick = sessionSummary({ w = 2, l = 1, kickW = 3, kickL = 1 }, 9)
ok(ssKick:find("kickoffs 3/4", 1, true) ~= nil, "session summary kickoffs")
ok(sessionSummary({ w = 1, l = 0 }, 5):find("kickoffs", 1, true) == nil, "session summary no kickoffs")
local scKick = sessionCopyText({ w = 2, l = 1, kickW = 2, kickL = 2, mins = 9 }, 1)
ok(scKick:find("kickoffs 2/4", 1, true) ~= nil, "session copy kickoffs")
local ssAs = sessionSummary({ w = 1, l = 0, assists = 2, kickW = 1, kickL = 0 }, 6)
ok(ssAs:find("assists 2", 1, true) ~= nil, "session summary assists")
ok(ssAs:find("kickoffs 1/1  assists 2", 1, true) ~= nil, "session summary assists after kickoffs")
ok(sessionSummary({ w = 1, l = 0 }, 6):find("assists", 1, true) == nil, "session summary no assists")
local scAs = sessionCopyText({ w = 1, l = 1, assists = 3, mins = 5 }, 1)
ok(scAs:find("assists 3", 1, true) ~= nil, "session copy assists")
ok(sessionCopyText({ w = 1, l = 1, mins = 5 }, 1):find("assists", 1, true) == nil, "session copy no assists")
local ssLand = sessionSummary({ w = 1, l = 0, assists = 1, land = 5, down = 4, tilts = 1 }, 6)
ok(ssLand:find("assists 1  landings 4/5  tilts 1", 1, true) ~= nil, "session summary landings and tilts")
ok(sessionSummary({ w = 1, l = 0 }, 6):find("landings", 1, true) == nil and sessionSummary({ w = 1, l = 0 }, 6):find("tilts", 1, true) == nil, "session summary no landings or tilts")
local scLand = sessionCopyText({ w = 2, l = 1, land = 4, down = 3, tilts = 2, mins = 9 }, 1)
ok(scLand:find("landings 3/4  ·  tilts 2", 1, true) ~= nil, "session copy landings and tilts")
ok(sessionCopyText({ w = 1, l = 1, mins = 5 }, 1):find("landings", 1, true) == nil and sessionCopyText({ w = 1, l = 1, mins = 5 }, 1):find("tilts", 1, true) == nil, "session copy no landings or tilts")
local bs = Stats.blankSession(100)
ok(bs.stalls == 0 and bs.w == 0 and bs.l == 0 and bs.startedAt == 100 and type(bs.shots) == "table", "blank session")
Stats.data = {}
local recS = Stats.saveSession({ stalls = 2, bestChain = 1, goals = 1, saves = 1, shots = { ["FLIP SHOT"] = 2, ["DASH"] = 1 }, xp = 50, w = 2, l = 1, kickW = 1, kickL = 1, assists = 1, land = 3, down = 2, tilts = 1, startedAt = 100 }, 400)
ok(recS.shots == 3 and recS.shotList["FLIP SHOT"] == 2 and recS.land == 3 and recS.down == 2 and recS.tilts == 1 and recS.assists == 1 and recS.mins == 5, "save session record")
ok(Stats.data.lastSession == recS and #Stats.data.sessionList == 1 and Stats.data.sessions == 1, "save session list")
for i = 1, 6 do Stats.saveSession({ w = 1 }, 10) end
ok(#Stats.data.sessionList == 5 and Stats.data.sessions == 7 and Stats.data.lastSession.w == 1, "save session keeps five")

-- rank ladder and goal progress
ok(ladderIndex("Unranked") == 1, "ladder unranked")
ok(ladderIndex("Hyperdrive II") == 2, "ladder hyperdrive 2")
ok(ladderIndex("Hyperdrive III") == 3, "ladder hyperdrive 3")
ok(ladderIndex("Apex I") == 4, "ladder apex 1")
ok(ladderIndex("Apex II") == 5, "ladder apex 2")
ok(ladderIndex("Apex III") == 6, "ladder apex 3")
ok(ladderIndex("Rush Legend") == 7, "ladder rush legend")
ok(ladderIndex("apex ii") == 5, "ladder case")
ok(ladderIndex("plat1") == 3, "ladder plat")
ok(ladderIndex("diamond") == 5, "ladder diamond")
ok(ladderIndex("champ") == 7, "ladder champ")
ok(ladderIndex("gold 2") == 2, "ladder gold")
ok(ladderIndex("-") == 0 and ladderIndex("") == 0, "ladder empty")
local gp, gt = rankGoalProgress("None", "Apex I", 1300, "Hyperdrive III", nil, nil)
ok(gp == 0 and gt == "NO GOAL", "goal none")
local gp2, gt2 = rankGoalProgress("Apex II", "Apex II", 1450, "Apex I", nil, nil)
ok(gp2 == 1 and gt2 == "GOAL REACHED", "goal reached")
local gp3, gt3 = rankGoalProgress("Apex II", "Apex I", 1320, "Hyperdrive III", nil, nil)
ok(gp3 == 0.5 and gt3 == "1 of 2 tiers", "goal tiers half")
local gp4, gt4 = rankGoalProgress("Apex II", "Hyperdrive III", 1200, "Hyperdrive III", nil, nil)
ok(gp4 == 0 and gt4 == "0 of 2 tiers", "goal tiers start")
local gp5, gt5 = rankGoalProgress("Apex II", "Apex I", 1320, "Hyperdrive III", 1440, 1200)
ok(gt5 == "MMR 1320 / 1440", "goal mmr text")
ok(gp5 == 0.5, "goal mmr pct")
local gp6, gt6 = rankGoalProgress("Apex II", "Apex I", 1500, "Hyperdrive III", 1440, 1200)
ok(gp6 == 1, "goal mmr capped")
-- warmup summary
local ws = warmupSummaryText({ hits = 8, attempts = 14, goals = 2, stalls = 5, stallBest = 2 }, 150)
ok(ws:find("WARMUP DONE  2m30s", 1, true) == 1, "warmup summary time")
ok(ws:find("shots 8/14", 1, true) ~= nil, "warmup summary shots")
ok(ws:find("goals 2", 1, true) ~= nil, "warmup summary goals")
ok(ws:find("stalls 5 (best chain x2)", 1, true) ~= nil, "warmup summary stalls")
ok(warmupSummaryText(nil, 0):find("0m00s", 1, true) ~= nil, "warmup summary empty")
ok(Stats.warmupLastText(nil) == "" and Stats.warmupLastText("bad") == "", "warmup last empty")
ok(Stats.warmupLastText({ secs = 90, hits = 3, attempts = 5, goals = 1, stalls = 2, stallBest = 1 }) == "WARMUP DONE  1m30s  shots 3/5  goals 1  stalls 2 (best chain x1)", "warmup last text")
-- rank from MMR thresholds and placement labels
ok(rankFromMmr(1700) == "Rush Legend", "mmr rush legend")
ok(rankFromMmr(1699) == "Apex III", "mmr apex 3 edge")
ok(rankFromMmr(1560) == "Apex III", "mmr apex 3")
ok(rankFromMmr(1440) == "Apex II", "mmr apex 2")
ok(rankFromMmr(1320) == "Apex I", "mmr apex 1")
ok(rankFromMmr(1220) == "Hyperdrive III", "mmr hyperdrive 3")
ok(rankFromMmr(1120) == "Hyperdrive II", "mmr hyperdrive 2")
ok(rankFromMmr(900) == "Unranked", "mmr unranked")
-- ranked ranks line from profile.ranked (1v1, 2v2, 3v3, mutators)
ok(rankEntryLabel("Apex I") == "Apex I" and rankEntryLabel("") == "-" and rankEntryLabel(nil) == "-", "rank entry string")
ok(rankEntryLabel({ label = "Hyperdrive III" }) == "Hyperdrive III", "rank entry label")
ok(rankEntryLabel({ name = "Apex II" }) == "Apex II" and rankEntryLabel({ tier = "Apex III" }) == "Apex III", "rank entry name tier")
ok(rankEntryLabel({ mmr = 1350 }) == "Apex I", "rank entry mmr")
ok(rankEntryLabel({ mmr = 900 }) == "Unranked", "rank entry mmr low")
ok(rankEntryLabel({ label = "12/20", mmr = 1450 }) == "Apex II", "rank entry placement mmr")
ok(rankEntryLabel({ label = "12/20" }) == "-", "rank entry placement only")
ok(rankEntryLabel({}) == "-", "rank entry empty")
ok(rankedRanksText(nil) == "1V1 -  ·  2V2 -  ·  3V3 -  ·  MUTATORS -", "ranked ranks nil")
ok(rankedRanksText({ ["1"] = { label = "Apex I" }, ["2"] = "Hyperdrive III", ["3"] = { mmr = 900 }, m = { mmr = 1700 } }) == "1V1 APEX I  ·  2V2 HYPERDRIVE III  ·  3V3 UNRANKED  ·  MUTATORS RUSH LEGEND", "ranked ranks full")
ok(rankedRanksText({ ["2"] = { mmr = 1320 } }) == "1V1 -  ·  2V2 APEX I  ·  3V3 -  ·  MUTATORS -", "ranked ranks one")
ok(rankFromMmr(nil) == nil, "mmr nil")
ok(ladderIndex("3/5") == 0, "ladder placements label")
ok(ladderIndex("Apex II 3/5") == 5, "ladder label with placements")
-- next shot in the catalog wraps around
ok(nextShotName("FLIP SHOT") == "PURPLE SHOT", "next shot flip")
ok(nextShotName("DASH") == "FLIP SHOT", "next shot wraps")
ok(nextShotName("NO SUCH SHOT") == "FLIP SHOT", "next shot unknown")

-- match history: last 20, score, goals, saves, stalls, mmr before/after
Stats.data = { total = { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }, modes = {} }
Stats.lastResult = nil
local function fakeRes(winner, myTeam, s1, s2, goals, saves)
	return { winner = winner, myTeam = myTeam, score = { [1] = s1, [2] = s2 }, mode = "soccar", teamSize = 2, ranked = true, mySlot = 1, players = { [1] = { goals = goals, saves = saves, assists = 0, points = 0 } } }
end
for i = 1, 25 do
	Stats.matchExtra = { st = i, bc = 2, mmr0 = 1200 + i }
	Stats.record(fakeRes((i % 2 == 0) and 1 or 2, 1, 3, 1, 2, 1), { mode = "soccar", teamSize = 2 })
end
ok(#Stats.data.matches == 20, "match history keeps 20")
local lastM = Stats.data.matches[20]
ok(lastM.w == 0 and lastM.d == 0, "match history loss flag")
ok(lastM.my == 3 and lastM.op == 1, "match history score")
ok(lastM.g == 2 and lastM.s == 1, "match history goals saves")
ok(lastM.st == 25 and lastM.bc == 2, "match history stalls")
ok(lastM.tb == 0, "match history default ball top")
ok(lastM.mmr0 == 1225 and lastM.mmr1 == nil, "match history mmr before")
ok(Stats.data.matches[1].st == 6, "match history trims oldest")
ok(type(lastM.t) == "number", "match history time")
local minfo = Stats.summary()
ok(type(minfo.matches) == "table" and #minfo.matches == 6, "summary matches list")
ok(minfo.matches[1].st == 25, "summary matches newest first")
ok(Stats.exportText() == nil, "export needs http")
ok(Stats.importText("{}") == false, "import needs http")
Stats.reset()
ok(#Stats.data.matches == 0, "reset clears matches")
ok(Stats.data.total.m == 0, "reset clears total")
-- match extra stores flip resets (fr) and empty-tank concessions (ce)
Stats.data = { total = { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }, modes = {} }
Stats.lastResult = nil
Stats.matchExtra = { st = 1, bc = 1, fr = 3, ce = 2, mmr0 = 1200 }
Stats.record(fakeRes(2, 1, 1, 2, 0, 0), { mode = "soccar", teamSize = 2 })
local eFR = Stats.data.matches[1]
ok(eFR.fr == 3 and eFR.ce == 2, "match history stores flip resets and empty concessions")
Stats.matchExtra = { st = 1, bc = 1 }
Stats.lastResult = nil
Stats.record(fakeRes(2, 1, 1, 2, 0, 0), { mode = "soccar", teamSize = 2 })
local eFR0 = Stats.data.matches[2]
ok(eFR0.fr == 0 and eFR0.ce == 0, "match history defaults flip resets and empty concessions")
Stats.reset()
-- match extra stores ball top (tb)
Stats.data = { total = { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }, modes = {} }
Stats.lastResult = nil
Stats.matchExtra = { st = 1, bc = 0, tb = 27, mmr0 = 1200 }
Stats.record(fakeRes(1, 1, 3, 1, 1, 0), { mode = "soccar", teamSize = 2 })
ok(Stats.data.matches[1].tb == 27, "match history stores ball top")
ok(Stats.matchLine(Stats.data.matches[1]) == "W 3-1  G1 S0 ST1 TB27", "match line ball top from record")

-- daily goal progress
local dp, dd = dailyGoalProgress(0, 0)
ok(dp == 0 and dd == false, "daily goal off")
dp, dd = dailyGoalProgress(3, 0)
ok(dp == 0 and dd == false, "daily goal zero")
dp, dd = dailyGoalProgress(2, 4)
ok(dp == 50 and dd == false, "daily goal half")
dp, dd = dailyGoalProgress(4, 4)
ok(dp == 100 and dd == true, "daily goal done")
dp, dd = dailyGoalProgress(9, 4)
ok(dp == 100 and dd == true, "daily goal capped")
dp, dd = dailyGoalProgress(1, 3)
ok(dp == 33 and dd == false, "daily goal round")
dp, dd = dailyGoalProgress(nil, 5)
ok(dp == 0 and dd == false, "daily goal nil wins")
dp, dd = dailyGoalProgress(2, nil)
ok(dp == 0 and dd == false, "daily goal nil goal")

-- day streak: today and yesterday count, gaps break it
local nowT = os.time()
local function dkey(off)
	local dt = os.date("*t", nowT)
	return os.date("%Y-%m-%d", os.time({ year = dt.year, month = dt.month, day = dt.day - off, hour = 12 }))
end
ok(dayStreak(nil, nowT) == 0, "streak nil")
ok(dayStreak({}, nowT) == 0, "streak empty")
ok(dayStreak({ [dkey(0)] = { w = 1, l = 0 } }, nowT) == 1, "streak today")
ok(dayStreak({ [dkey(1)] = { w = 0, l = 2 } }, nowT) == 1, "streak yesterday only")
ok(dayStreak({ [dkey(0)] = { w = 1, l = 0 }, [dkey(1)] = { w = 2, l = 1 }, [dkey(2)] = { w = 0, l = 1 } }, nowT) == 3, "streak three days")
ok(dayStreak({ [dkey(0)] = { w = 1, l = 0 }, [dkey(2)] = { w = 1, l = 0 } }, nowT) == 1, "streak gap breaks")
ok(dayStreak({ [dkey(0)] = { w = 0, l = 0 } }, nowT) == 0, "streak empty day")

-- milestones: real game badges plus win streak
local ms = milestones({ w = 100, m = 5, g = 250, a = 50, s = 50, best = 9 })
ok(#ms == 9, "milestones count")
ok(ms[1].name == "10 Wins" and ms[1].done == true, "milestone 10 wins done")
ok(ms[2].name == "100 Wins" and ms[2].done == true and ms[2].cur == 100, "milestone 100 wins done")
ok(ms[3].name == "Regular" and ms[3].done == false and ms[3].goal == 25, "milestone regular pending")
ok(ms[4].name == "Veteran" and ms[4].done == false and ms[4].goal == 100, "milestone veteran pending")
ok(ms[5].name == "100 Goals" and ms[5].done == true, "milestone 100 goals done")
ok(ms[6].name == "Goal Machine" and ms[6].done == true, "milestone goal machine done")
ok(ms[7].name == "Playmaker" and ms[7].done == true and ms[7].goal == 50, "milestone playmaker done")
ok(ms[8].name == "The Wall" and ms[8].done == true and ms[8].goal == 50, "milestone wall done")
ok(ms[9].name == "Win Streak" and ms[9].done == false and ms[9].goal == 10, "milestone streak pending")
local mtx = milestoneText({ w = 150, m = 0, g = 0, best = 0, s = 0 })
ok(mtx:find("100 Wins 100/100 done", 1, true) ~= nil, "milestone text capped done")
ok(mtx:find("Veteran 0/100", 1, true) ~= nil, "milestone text pending")
ok(milestoneText(nil):find("Goal Machine 0/250", 1, true) ~= nil, "milestone text nil")
local mr = milestoneReached({ w = 99, m = 24, g = 249, a = 49, s = 49, best = 9 }, { w = 100, m = 25, g = 250, a = 50, s = 50, best = 10 })
ok(#mr == 6, "milestone reached count")
ok(mr[1] == "100 Wins" and mr[2] == "Regular" and mr[3] == "Goal Machine" and mr[4] == "Playmaker" and mr[5] == "The Wall" and mr[6] == "Win Streak", "milestone reached names")
ok(#milestoneReached({ w = 100 }, { w = 101 }) == 0, "milestone reached no repeat")
ok(#milestoneReached(nil, nil) == 0, "milestone reached nil")

-- mode badges: Hoops Win, Heatseeker Win, Volleyball Win, Hat Trick
local modesT = { ["hoops:2:casual"] = { w = 1, l = 0 }, ["hoops:1:ranked"] = { w = 2, l = 1 }, ["soccar:2:casual"] = { w = 5, l = 0 } }
ok(modeWins(modesT, "hoops") == 3, "mode wins hoops")
ok(modeWins(modesT, "heatseeker") == 0, "mode wins heatseeker")
ok(modeWins(nil, "hoops") == 0, "mode wins nil")
ok(modeBadgeName("hoops") == "Hoops Win", "mode badge hoops")
ok(modeBadgeName("heatseeker") == "Heatseeker Win", "mode badge heatseeker")
ok(modeBadgeName("volleyball") == "Volleyball Win", "mode badge volleyball")
ok(modeBadgeName("soccar") == nil, "mode badge soccar")
local btx = badgeText(modesT, true)
ok(btx:find("Hoops Win done", 1, true) ~= nil, "badge text hoops done")
ok(btx:find("Heatseeker Win 0/1", 1, true) ~= nil, "badge text heatseeker pending")
ok(btx:find("Volleyball Win 0/1", 1, true) ~= nil, "badge text volleyball pending")
ok(btx:find("Hat Trick done", 1, true) ~= nil, "badge text hat trick done")
ok(badgeText(nil, nil):find("Hat Trick 0/1", 1, true) ~= nil, "badge text nil")

-- mode rotation and accent colors
ok(nextMode("soccar") == "hoops", "next mode soccar")
ok(nextMode("hoops") == "heatseeker", "next mode hoops")
ok(nextMode("heatseeker") == "volleyball", "next mode heatseeker")
ok(nextMode("volleyball") == "mutators", "next mode volleyball")
ok(nextMode("mutators") == "soccar", "next mode wraps")
ok(nextMode("snowday") == "soccar", "next mode retired")
ok(nextMode("nope") == "soccar", "next mode unknown")
-- mode rules from Modes.lua: sizes per mode, ranked is soccar only
ok(sanitizeMode("hoops") == "hoops", "sanitize hoops")
ok(sanitizeMode("mutators") == "mutators", "sanitize mutators")
ok(sanitizeMode("snowday") == "soccar", "sanitize retired snowday")
ok(sanitizeMode(nil) == "soccar", "sanitize nil")
ok(sanitizeMode("nope") == "soccar", "sanitize unknown")
ok(modeAllowsSize("soccar", 3) == true and modeAllowsSize("soccar", 1) == true, "soccar sizes")
ok(modeAllowsSize("hoops", 3) == false and modeAllowsSize("hoops", 2) == true, "hoops sizes")
ok(modeAllowsSize("heatseeker", 2) == true and modeAllowsSize("heatseeker", 3) == false, "heatseeker sizes")
ok(modeAllowsSize("volleyball", 1) == true and modeAllowsSize("volleyball", 3) == false, "volleyball sizes")
ok(modeAllowsSize("mutators", 2) == true and modeAllowsSize("mutators", 3) == false, "mutators sizes")
ok(modeAllowsSize("hoops", nil) == false and modeAllowsSize("hoops", "x") == false, "mode size bad")
ok(clampSize("soccar", 3) == 3 and clampSize("soccar", 1) == 1, "clamp soccar keeps")
ok(clampSize("hoops", 3) == 2, "clamp hoops 3 to 2")
ok(clampSize("hoops", 1) == 1, "clamp hoops 1")
ok(clampSize("hoops", nil) == 2, "clamp nil to 2")
ok(clampSize("hoops", 0) == 1, "clamp zero to 1")
ok(clampSize("snowday", 3) == 3, "clamp retired falls to soccar")
ok(queueModeFor("hoops", "casual") == "hoops", "queue mode casual hoops")
ok(queueModeFor("mutators", "casual") == "mutators", "queue mode casual mutators")
ok(queueModeFor("mutators", "ranked") == "soccar", "queue mode ranked mutators")
ok(queueModeFor("hoops", "ranked") == "soccar", "queue mode ranked hoops")
ok(queueModeFor("snowday", "casual") == "soccar", "queue mode retired")
local sv3 = sizeValues("soccar")
ok(#sv3 == 3 and sv3[1] == "1" and sv3[2] == "2" and sv3[3] == "3", "size values soccar")
local sv2 = sizeValues("hoops")
ok(#sv2 == 2 and sv2[1] == "1" and sv2[2] == "2", "size values hoops")
ok(#sizeValues("mutators") == 2 and #sizeValues("nope") == 3, "size values mutators unknown")
ok(accentColor("Blue") == "#4D9FFF", "accent blue")
ok(accentColor("Orange") == "#FF7A3D", "accent orange")
ok(accentColor("Green") == "#2BD576", "accent green")
ok(accentColor("Purple") == "#B06CFF", "accent purple")
ok(accentColor("Nope") == "#4D9FFF", "accent fallback")
ok(accentColor(nil) == "#4D9FFF", "accent nil")

-- toast timing and the fallback toast line (on ACCENTS)
ok(math.abs(ACCENTS.toastDuration("HI") - 2.2) < 1e-6, "toast duration short")
ok(math.abs(ACCENTS.toastDuration(string.rep("a", 32)) - 2.2) < 1e-6, "toast duration base")
ok(math.abs(ACCENTS.toastDuration(string.rep("a", 62)) - 3.1) < 1e-6, "toast duration long")
ok(math.abs(ACCENTS.toastDuration(string.rep("a", 200)) - 4.2) < 1e-6, "toast duration cap")
ok(math.abs(ACCENTS.toastDuration(nil) - 2.2) < 1e-6, "toast duration nil")
ok(ACCENTS.toastLine("  a  b\nc  ") == "a b c", "toast line collapse")
ok(ACCENTS.toastLine("hello", 10) == "hello", "toast line short")
ok(ACCENTS.toastLine("abcdefghij", 4) == "abcd...", "toast line cap")
ok(ACCENTS.toastLine(string.rep("x", 80), 56):len() == 59 and ACCENTS.toastLine(string.rep("x", 80), 56):sub(-3) == "...", "toast line default cap")
ok(ACCENTS.toastLine(nil) == "", "toast line nil")

-- week report and day keys
local nowW = os.time()
local function wkey(off)
	local dt = os.date("*t", nowW)
	return os.date("%Y-%m-%d", os.time({ year = dt.year, month = dt.month, day = dt.day - off, hour = 12 }))
end
ok(dayKeyBack(nowW, 0) == wkey(0), "day key today")
ok(dayKeyBack(nowW, 1) == wkey(1), "day key yesterday")
ok(dayKeyBack(nowW, 6) == wkey(6), "day key six days")
ok(weekReport(nil, nowW) == "No matches in the last 7 days", "week report nil")
ok(weekReport({}, nowW) == "No matches in the last 7 days", "week report empty")
local wr = weekReport({ [wkey(0)] = { w = 2, l = 1, g = 5 }, [wkey(1)] = { w = 1, l = 0, g = 3 }, [wkey(8)] = { w = 9, l = 0, g = 9 } }, nowW)
ok(wr:find("Last 7 days: 3W 1L 8 goals", 1, true) == 1, "week report totals")
ok(wr:find(wkey(0) .. "  W 2  L 1  G 5", 1, true) ~= nil, "week report today line")
ok(wr:find(wkey(1) .. "  W 1  L 0  G 3", 1, true) ~= nil, "week report yesterday line")
ok(wr:find(wkey(8), 1, true) == nil, "week report skips old days")
local wrT = weekReport({ [wkey(0)] = { w = 2, l = 1, g = 5, t = 2 }, [wkey(1)] = { w = 1, l = 0, g = 3 } }, nowW)
ok(wrT:find(wkey(0) .. "  W 2  L 1  G 5  T 2", 1, true) ~= nil, "week report tilts")
ok(wrT:find(wkey(1) .. "  W 1  L 0  G 3  T", 1, true) == nil, "week report no tilts")
ok(wrT:find("Last 7 days: 3W 1L 8 goals  ·  T 2", 1, true) == 1, "week report header tilts")
ok(wr:find("Last 7 days: 3W 1L 8 goals  ·  T", 1, true) == nil, "week report header no tilts")

-- progress from profile, xp bar, challenges
local pf = progressFromProfile({ level = 12, xp = 340, xpThis = 0, xpNext = 500, coins = 1250, xpBoostUntil = 99, season = { tier = 8, id = "s3", premium = true } })
ok(pf.level == 12 and pf.xp == 340 and pf.xpNext == 500, "progress level xp")
ok(pf.coins == 1250 and pf.passTier == 8 and pf.passId == "s3" and pf.premium == true, "progress coins pass")
ok(pf.xpBoostUntil == 99, "progress xp boost")
local pf0 = progressFromProfile(nil)
ok(pf0.level == 0 and pf0.coins == 0 and pf0.passTier == 0 and pf0.premium == false, "progress nil")
ok(pf0.crates == 0 and pf0.boostUntil == 0, "progress nil crates boost")
local pf2 = progressFromProfile({ level = 3, crates = { normal = 2, gold = 1 }, xpBoostUntil = 500, boostUntil = 400 })
ok(pf2.crates == 3 and pf2.xpBoostUntil == 500 and pf2.boostUntil == 400, "progress crates boost")
ok(progressFromProfile({ crates = "no" }).crates == 0, "progress crates bad")
local pfBad = progressFromProfile({ level = "x", season = "no" })
ok(pfBad.level == 0 and pfBad.passTier == 0, "progress bad types")
ok(xpProgress(340, 0, 500) == 68, "xp progress mid")
ok(xpProgress(0, 0, 500) == 0, "xp progress start")
ok(xpProgress(500, 0, 500) == 100, "xp progress full")
ok(xpProgress(600, 0, 500) == 100, "xp progress capped")
ok(xpProgress(10, 100, 200) == 0, "xp progress below level start")
ok(xpProgress(50, 100, 100) == 0, "xp progress bad range")
local ch = { daily = { list = { { done = true, claimed = false }, { done = true, claimed = true }, { done = false } } }, weekly = { list = { { done = true, claimed = false }, { done = false } } } }
local cc = challengeCounts(ch)
ok(cc.dailyDone == 2 and cc.dailyTotal == 3 and cc.dailyClaim == 1, "challenge daily counts")
ok(cc.weeklyDone == 1 and cc.weeklyTotal == 2 and cc.weeklyClaim == 1, "challenge weekly counts")
local cct = challengeText(ch)
ok(cct:find("Daily 2/3", 1, true) ~= nil and cct:find("1 to claim", 1, true) ~= nil, "challenge text daily")
ok(cct:find("Weekly 1/2", 1, true) ~= nil, "challenge text weekly")
ok(challengeText(nil) == "No challenges", "challenge text nil")
ok(challengeText({ daily = { list = {} } }) == "No challenges", "challenge text empty")

-- match reward text and ups
local rw = { xp = 120, bonusXp = 20, coins = 45, passXp = 60, event = { points = 10 } }
ok(rewardText(rw) == "XP +120  ·  BONUS +20  ·  BOLTS +45  ·  PASS +60  ·  EVENT +10", "reward text full")
ok(rewardText({ xp = 80 }) == "XP +80", "reward text xp only")
ok(rewardText(nil) == "", "reward text nil")
ok(rewardText({}) == "", "reward text empty")
ok(rewardText({ xp = 80, totalCoins = 1250 }) == "XP +80  ·  Balance 1250", "reward text balance")
ok(rewardText({ coins = 45, totalCoins = 1250.4 }) == "BOLTS +45  ·  Balance 1250", "reward text balance rounds")
ok(rewardText({ xp = 80, totalCoins = 0 }) == "XP +80", "reward text balance zero")
ok(rewardText({ xp = 80, bonusCoins = 12 }) == "XP +80  ·  BOOST +12", "reward text boost")
ok(rewardText({ coins = 45, crate = "normal" }) == "BOLTS +45  ·  TOOLBOX  match drop", "reward text toolbox")
ok(rewardText({ coins = 45, crate = "normal", crateWhy = "firstWin" }) == "BOLTS +45  ·  TOOLBOX  first win", "reward text first win")
ok(rewardText({ coins = 45, crate = "normal", crateWhy = "cap" }) == "BOLTS +45  ·  TOOLBOX  daily limit", "reward text toolbox cap")
ok(rewardText({ coins = 45, crate = "normal", crateWhy = "cap" }, 3600) == "BOLTS +45  ·  TOOLBOX  daily limit  ·  resets in 23h 0m", "reward text toolbox cap hours")
ok(rewardText({ crate = "normal", crateWhy = "cap" }, 86400 - 600) == "TOOLBOX  daily limit  ·  resets in 10m", "reward text toolbox cap minutes")
ok(rewardText({ crate = "normal", crateWhy = "firstWin" }, 3600) == "TOOLBOX  first win", "reward text first win no reset")
ok(rewardText({ coins = 45, extraCrates = 2 }) == "BOLTS +45  ·  TOOLBOXES +2", "reward text extra toolboxes")
ok(rewardText({ coins = 45, blueprint = "octane" }) == "BOLTS +45  ·  BLUEPRINT +1", "reward text blueprint")
ok(rewardText({ coins = 45, bonusCoins = 5, crate = "gold", extraCrates = 1, blueprint = "x", totalCoins = 900 }) == "BOLTS +45  ·  BOOST +5  ·  TOOLBOX  match drop  ·  TOOLBOXES +1  ·  BLUEPRINT +1  ·  Balance 900", "reward text drops full")
ok(rewardText({ coins = 45, crate = "", blueprint = "" }) == "BOLTS +45", "reward text empty drops")
local ups = rewardUps({ leveledUp = true, level = 13, passTierUp = true, passTier = 9, event = { tierUp = true, tier = 3 } })
ok(#ups == 3 and ups[1] == "LEVEL UP  Lv 13" and ups[2] == "PASS TIER  9" and ups[3] == "EVENT TIER  3", "reward ups")
ok(#rewardUps({}) == 0 and #rewardUps(nil) == 0, "reward ups none")
local et = earningsText({ xp = 1240, coins = 380, passXp = 620, matches = 12 }, { xp = 120, coins = 45, passXp = 60 })
ok(et:find("Total: 1240 XP  ·  380 Bolts  ·  620 Pass XP  ·  12 matches", 1, true) == 1, "earnings total")
ok(et:find("Last: XP +120  ·  BOLTS +45  ·  PASS +60", 1, true) ~= nil, "earnings last")
ok(earningsText(nil, nil):find("Total: 0 XP", 1, true) == 1, "earnings nil")

-- progress milestones: level and season pass badges
local pm = progressMilestones({ level = 12, passTier = 8 })
ok(#pm == 5, "progress milestones count")
ok(pm[1].name == "Level 10" and pm[1].done == true, "progress milestone level 10 done")
ok(pm[2].name == "Level 25" and pm[2].done == false and pm[2].goal == 25, "progress milestone level 25 pending")
ok(pm[3].name == "Level 50" and pm[3].goal == 50, "progress milestone level 50")
ok(pm[4].name == "Season Pass Tier 20" and pm[4].done == false and pm[4].goal == 20, "progress milestone pass 20")
ok(pm[5].name == "Season Pass Tier 40" and pm[5].goal == 40, "progress milestone pass 40")
local pt = progressText({ level = 30, passTier = 20 })
ok(pt:find("Level 10 10/10 done", 1, true) ~= nil, "progress text capped done")
ok(pt:find("Level 25 25/25 done", 1, true) ~= nil, "progress text level 25 done")
ok(pt:find("Season Pass Tier 20 20/20 done", 1, true) ~= nil, "progress text pass 20 done")
ok(pt:find("Season Pass Tier 40 20/40", 1, true) ~= nil, "progress text pass 40 pending")
local prh = progressMilestoneReached({ level = 9, passTier = 19 }, { level = 10, passTier = 20 })
ok(#prh == 2 and prh[1] == "Level 10" and prh[2] == "Season Pass Tier 20", "progress milestone reached")
ok(#progressMilestoneReached({ level = 10 }, { level = 11 }) == 0, "progress milestone no repeat")
ok(#progressMilestoneReached(nil, nil) == 0, "progress milestone nil")
local prp = progressReport({ level = 12, xp = 340, xpThis = 0, xpNext = 500, coins = 1250, passTier = 8 }, ch, { xp = 1240, coins = 380, passXp = 620, matches = 12 }, { xp = 120, coins = 45, passXp = 60 })
ok(prp:find("Level 12  ·  XP 340 / 500  ·  Bolts 1250  ·  Pass Tier 8", 1, true) == 1, "progress report header")
ok(prp:find("Challenges: Daily 2/3", 1, true) ~= nil, "progress report challenges")
ok(prp:find("Total: 1240 XP", 1, true) ~= nil, "progress report earnings")
ok(prp:find("Milestones: Level 10 10/10 done", 1, true) ~= nil, "progress report milestones")
local prp2 = progressReport({ level = 12, xp = 340, xpThis = 0, xpNext = 500, coins = 1250, passTier = 8, premium = true }, ch, nil, nil)
ok(prp2:find("Pass Tier 8 Premium", 1, true) ~= nil, "progress report premium")
local prp3 = progressReport({ level = 12, xp = 340, xpThis = 0, xpNext = 500, coins = 1250, passTier = 8, premium = false }, ch, nil, nil)
ok(prp3:find("Pass Tier 8 Premium", 1, true) == nil and prp3:find("Pass Tier 8", 1, true) ~= nil, "progress report no premium")

-- last match text
Stats.data = { total = { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }, modes = {} }
ok(Stats.lastMatchText() == "No matches yet", "last match empty")
Stats.data.matches = { { w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, mmr0 = 1200, mmr1 = 1218, m = "soccar" } }
ok(Stats.lastMatchText() == "W 3-1  G2 S1 ST3  +18 MMR  soccar", "last match win")
Stats.data.matches = { { w = 0, d = 0, my = 1, op = 2, g = 0, s = 2, st = 0, m = "hoops" } }
ok(Stats.lastMatchText() == "L 1-2  G0 S2 ST0  hoops", "last match loss no mmr")
Stats.data.matches = { { w = 0, d = 1, my = 2, op = 2, g = 1, s = 0, st = 1, mmr0 = 1300, mmr1 = 1295, m = "soccar" } }
ok(Stats.lastMatchText() == "D 2-2  G1 S0 ST1  -5 MMR  soccar", "last match draw")
Stats.data.matches = { { w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, mmr0 = 1200, mmr1 = 1218, m = "soccar", mvp = 1 } }
ok(Stats.lastMatchText() == "W 3-1  G2 S1 ST3  +18 MMR  MVP  soccar", "last match mvp")
Stats.data.matches = { { w = 1, d = 0, my = 3, op = 2, g = 2, s = 1, st = 3, ot = 1, dur = 272, m = "soccar" } }
ok(Stats.lastMatchText() == "W 3-2  OT  ·  4:32  G2 S1 ST3  soccar", "last match overtime duration")
Stats.data.matches = { { w = 0, d = 0, my = 1, op = 2, g = 0, s = 2, st = 0, dur = 180, m = "hoops" } }
ok(Stats.lastMatchText() == "L 1-2  3:00  G0 S2 ST0  hoops", "last match duration only")
Stats.data.matches = { { w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, a = 1, st = 3, mmr0 = 1200, mmr1 = 1218, m = "soccar" } }
ok(Stats.lastMatchText() == "W 3-1  G2 S1 ST3  A1  +18 MMR  soccar", "last match assists")
Stats.data.matches = { { w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, a = 0, st = 3, m = "soccar" } }
ok(Stats.lastMatchText() == "W 3-1  G2 S1 ST3  soccar", "last match zero assists")
Stats.data.matches = { { w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, a = 1, fr = 2, st = 3, mmr0 = 1200, mmr1 = 1218, m = "soccar" } }
ok(Stats.lastMatchText() == "W 3-1  G2 S1 ST3  A1  FR 2  +18 MMR  soccar", "last match flip resets")
Stats.data.matches = { { w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, fr = 0, m = "soccar" } }
ok(Stats.lastMatchText() == "W 3-1  G2 S1 ST3  soccar", "last match zero flip resets")
Stats.data.matches = { { w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, tb = 27, m = "soccar" } }
ok(Stats.lastMatchText() == "W 3-1  G2 S1 ST3  TB 27 m/s  soccar", "last match ball top")
Stats.data.matches = { { w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, a = 1, st = 3, tb = 27, mmr0 = 1200, mmr1 = 1218, mvp = 1, m = "soccar" } }
ok(Stats.lastMatchText() == "W 3-1  G2 S1 ST3  A1  TB 27 m/s  +18 MMR  MVP  soccar", "last match ball top with assists mmr mvp")
Stats.data.matches = { { w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, tb = 8, m = "soccar" } }
ok(Stats.lastMatchText() == "W 3-1  G2 S1 ST3  TB 8 m/s  soccar", "last match ball top at 8")
Stats.data.matches = { { w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, tb = 7, m = "soccar" } }
ok(Stats.lastMatchText() == "W 3-1  G2 S1 ST3  soccar", "last match no ball top under 8")
local rm = Stats.recentMatches({ "a", "b", "c", "d", "e", "f", "g", "h" }, 6)
ok(#rm == 6 and rm[1] == "h" and rm[6] == "c", "recent matches newest first")
ok(#Stats.recentMatches(nil, 6) == 0 and #Stats.recentMatches({}, 6) == 0, "recent matches empty")
ok(#Stats.recentMatches({ "a", "b" }, 6) == 2 and Stats.recentMatches({ "a", "b" }, 6)[1] == "b", "recent matches short")
ok(Stats.matchLine(nil) == "", "match line nil")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, m = "soccar" }) == "W 3-1  G2 S1 ST3", "match line plain")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 2, g = 2, s = 1, a = 1, st = 3, ot = 1, dur = 272, mvp = 1, mmr0 = 1200, mmr1 = 1218, m = "soccar" }) == "W 3-2  OT  ·  4:32  G2 S1 ST3 A1 +18 MVP", "match line full")
ok(Stats.matchLine({ w = 0, d = 1, my = 2, op = 2, g = 1, s = 0, st = 1, mmr0 = 1300, mmr1 = 1295, m = "soccar" }) == "D 2-2  G1 S0 ST1 -5", "match line draw")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, tb = 27, m = "soccar" }) == "W 3-1  G2 S1 ST3 TB27", "match line ball top")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, tb = 8, m = "soccar" }) == "W 3-1  G2 S1 ST3 TB8", "match line ball top at 8")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, tb = 7, m = "soccar" }) == "W 3-1  G2 S1 ST3", "match line no ball top under 8")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, tb = 0, m = "soccar" }) == "W 3-1  G2 S1 ST3", "match line zero ball top")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 2, g = 2, s = 1, a = 1, st = 3, ot = 1, dur = 272, mvp = 1, tb = 27, mmr0 = 1200, mmr1 = 1218, m = "soccar" }) == "W 3-2  OT  ·  4:32  G2 S1 ST3 A1 +18 MVP TB27", "match line full with ball top")
-- best win: highest goal margin in the saved match list, then higher score
ok(Stats.bestWin(nil) == nil and Stats.bestWin({}) == nil, "best win empty")
ok(Stats.bestWin({ { w = 0, my = 3, op = 0 }, { d = 1, my = 2, op = 2 }, "bad" }) == nil, "best win no wins")
local bwList = {
	{ w = 1, my = 3, op = 1, g = 2, s = 1 },
	{ w = 0, my = 5, op = 4, g = 4, s = 0 },
	{ w = 1, my = 4, op = 0, g = 3, s = 2, mvp = 1 },
	{ w = 1, my = 2, op = 1, g = 1, s = 0 },
}
ok(Stats.bestWin(bwList) == bwList[3], "best win margin")
ok(Stats.bestWinText(bwList) == "4-0  ·  +4  ·  G3 S2  MVP", "best win text")
local bwTie = {
	{ w = 1, my = 3, op = 1, g = 1, s = 0 },
	{ w = 1, my = 5, op = 3, g = 2, s = 1 },
	{ w = 1, my = 4, op = 2, g = 2, s = 0 },
}
ok(Stats.bestWin(bwTie) == bwTie[2], "best win tie higher score")
ok(Stats.bestWinText(bwTie) == "5-3  ·  +2  ·  G2 S1", "best win tie text")
ok(Stats.bestWinText(nil) == "No wins yet" and Stats.bestWinText({}) == "No wins yet", "best win text empty")
ok(Stats.bestWinText({ { w = 0, my = 1, op = 2 } }) == "No wins yet", "best win text no wins")
ok(Stats.bestWinText({ { w = true, my = 2, op = 0 } }) == "2-0  ·  +2  ·  G0 S0", "best win bool flag")
ok(Stats.bestWinText({ { w = 1, my = "3.4", op = "1" } }) == "3-1  ·  +2  ·  G0 S0", "best win string numbers")
ok(Stats.bestWinText({ { w = 1, my = 1, op = 3 } }) == "1-3  ·  +0  ·  G0 S0", "best win clamps margin")
local bwCap = {}
for i = 1, 250 do bwCap[i] = { w = 1, my = 1, op = 0, g = 1, s = 0 } end
bwCap[230] = { w = 1, my = 9, op = 0 }
ok(Stats.bestWin(bwCap) == bwCap[1], "best win scan cap")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, fr = 2 }) == "W 3-1  G2 S1 ST3 FR2", "match line flip resets")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, fr = 0 }) == "W 3-1  G2 S1 ST3", "match line zero flip resets")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, ce = 2 }) == "W 3-1  G2 S1 ST3 CE2", "match line empty concessions")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, ce = 0 }) == "W 3-1  G2 S1 ST3", "match line zero empty concessions")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 2, g = 2, s = 1, a = 1, st = 3, fr = 2, ce = 1, mvp = 1, mmr0 = 1200, mmr1 = 1218 }) == "W 3-2  G2 S1 ST3 A1 FR2 CE1 +18 MVP", "match line extras order")
local ft, fm = Stats.flipTotal({ { fr = 2 }, { fr = 1 }, {}, { fr = nil }, { fr = "3" }, { fr = 0 } })
ok(ft == 3 and fm == 6, "flip total sums numeric fr and ignores nil")
ok(Stats.flipTotal(nil) == 0 and Stats.flipTotal({}) == 0, "flip total empty")
ok(select("#", Stats.flipTotal({})) == 2, "flip total returns total and count")
local ft20, fm20 = Stats.flipTotal({ { fr = 1 }, { fr = 2 }, { fr = 3 }, { fr = 4 }, { fr = 5 }, { fr = 6 }, { fr = 7 }, { fr = 8 }, { fr = 9 }, { fr = 10 }, { fr = 11 }, { fr = 12 }, { fr = 13 }, { fr = 14 }, { fr = 15 }, { fr = 16 }, { fr = 17 }, { fr = 18 }, { fr = 19 }, { fr = 20 }, { fr = 21 } })
ok(ft20 == 230 and fm20 == 20, "flip total caps last 20")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, gs = 60, m = "soccar" }) == "W 3-1  G2 S1 ST3 GS60", "match line goal speed at 60")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, gs = 59, m = "soccar" }) == "W 3-1  G2 S1 ST3", "match line no goal speed under 60")
ok(Stats.matchLine({ w = 1, d = 0, my = 3, op = 1, g = 2, s = 1, st = 3, gs = 96, m = "soccar" }) == "W 3-1  G2 S1 ST3 GS96", "match line goal speed 96")
ok(Stats.reactText(120, 100, { 100, 120 }) == "avg 120 ms  ·  last 100 ms  ·  log 100  120", "react text log")
ok(Stats.reactText(nil, nil, nil) == "avg 0 ms  ·  last 0 ms  ·  log -", "react text nil")
ok(Stats.reactText(118.6, 104.4, { 1, 2, 3, 4, 5, 6, 7, 8, 9 }) == "avg 119 ms  ·  last 104 ms  ·  log 1  2  3  4  5  6  7  8", "react text cap and round")

-- daily goal hit and milestone hits on record
Stats.data = { total = { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }, modes = {} }
Stats.lastResult = nil
Stats.dailyGoalHit = nil
Stats.milestoneHits = nil
CONFIG.dailyGoal = 1
Stats.record(fakeRes(1, 1, 3, 1, 1, 0), { mode = "soccar", teamSize = 2 })
ok(Stats.dailyGoalHit == true, "daily goal hit on win")
ok(type(Stats.data.days) == "table" and Stats.data.days[todayKey()].w == 1, "days saved on win")
ok(Stats.data.days[todayKey()].g == 1, "days goals saved on win")
ok(type(Stats.milestoneHits) == "table" and #Stats.milestoneHits == 0, "no milestone yet")
Stats.lastResult = nil
Stats.dailyGoalHit = nil
Stats.record(fakeRes(1, 1, 2, 0, 0, 0), { mode = "soccar", teamSize = 2 })
ok(Stats.dailyGoalHit == nil, "daily goal hit only once")
ok(Stats.data.days[todayKey()].w == 2, "days wins add up")
CONFIG.dailyGoal = 0
Stats.data.total.w = 99
Stats.lastResult = nil
Stats.milestoneHits = nil
Stats.record(fakeRes(1, 1, 1, 0, 0, 0), { mode = "soccar", teamSize = 2 })
ok(type(Stats.milestoneHits) == "table" and Stats.milestoneHits[1] == "100 Wins", "milestone hit on record")
Stats.reset()
ok(Stats.data.days == nil and Stats.dailyGoalHit == nil and Stats.milestoneHits == nil, "reset clears daily and milestones")

-- ranked fallback from the session when the result has no ranked flag
Stats.data = { total = { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }, modes = {} }
Stats.lastResult = nil
local rNoRank = fakeRes(1, 1, 2, 1, 1, 0)
rNoRank.ranked = nil
Stats.record(rNoRank, { mode = "soccar", teamSize = 2, ranked = true })
ok(type(Stats.data.modes["soccar:2:ranked"]) == "table" and Stats.data.modes["soccar:2:ranked"].m == 1, "record ranked fallback from session")
Stats.lastResult = nil
local rCasual = fakeRes(1, 1, 2, 1, 1, 0)
rCasual.ranked = false
Stats.record(rCasual, { mode = "soccar", teamSize = 2, ranked = true })
ok(type(Stats.data.modes["soccar:2:casual"]) == "table" and Stats.data.modes["soccar:2:casual"].m == 1, "record ranked false stays casual")
Stats.reset()

-- mode badge and hat trick on record
Stats.data = { total = { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }, modes = {} }
Stats.lastResult = nil
Stats.milestoneHits = nil
local r1 = fakeRes(1, 1, 3, 1, 3, 0)
r1.mode = "hoops"
Stats.record(r1, { mode = "hoops", teamSize = 2 })
ok(type(Stats.milestoneHits) == "table" and Stats.milestoneHits[1] == "Hoops Win", "mode badge hit on first hoops win")
ok(Stats.milestoneHits[2] == "Hat Trick", "hat trick hit on 3 goals")
ok(Stats.data.hatTrick == true, "hat trick saved")
Stats.lastResult = nil
Stats.milestoneHits = nil
local r2 = fakeRes(1, 1, 2, 0, 3, 0)
r2.mode = "hoops"
Stats.record(r2, { mode = "hoops", teamSize = 2 })
ok(type(Stats.milestoneHits) == "table" and #Stats.milestoneHits == 0, "no repeat mode badge or hat trick")
Stats.lastResult = nil
Stats.milestoneHits = nil
local r3 = fakeRes(1, 1, 1, 0, 0, 0)
r3.mode = "volleyball"
Stats.record(r3, { mode = "volleyball", teamSize = 2 })
ok(type(Stats.milestoneHits) == "table" and Stats.milestoneHits[1] == "Volleyball Win", "volleyball badge hit")
Stats.reset()
ok(Stats.data.hatTrick == nil, "reset clears hat trick")

-- goal speed record and the three speed badges
ok(Stats.speedKmh(26.4) == 95, "speed kmh rounds")
ok(Stats.speedKmh(0) == 0 and Stats.speedKmh(nil) == 0 and Stats.speedKmh(-3) == 0, "speed kmh zero")
local sp0 = Stats.goalSpeed(nil, 26.4, 1, 1, "soccar", false)
ok(type(sp0) == "table" and sp0.best == 95 and sp0.last == 95, "goal speed records best and last")
local sp1 = Stats.goalSpeed(sp0, 10, 1, 1, "soccar", false)
ok(sp1.best == 95 and sp1.last == 36, "goal speed keeps best")
local sp2 = Stats.goalSpeed(sp0, 30, 1, 1, "soccar", false)
ok(sp2.best == 108 and sp2.last == 108, "goal speed new best")
ok(Stats.goalSpeed(sp0, 30, 1, 1, "soccar", true) == sp0, "own goal speed ignored")
ok(Stats.goalSpeed(sp0, 30, 2, 1, "soccar", false) == sp0, "rival goal speed ignored")
ok(Stats.goalSpeed(sp0, 30, 1, 1, "hoops", false) == sp0, "hoops speed ignored")
ok(Stats.goalSpeed(sp0, 30, 1, 1, "volleyball", false) == sp0, "volleyball speed ignored")
ok(Stats.goalSpeed(sp0, 0, 1, 1, "soccar", false) == sp0, "zero speed ignored")
ok(Stats.goalSpeed(nil, 10, 2, 1, "soccar", false) == nil, "rival speed stores nothing")
local bh59, fl59 = Stats.speedBadges(59, nil)
ok(#bh59 == 0, "59 no Rocket Shot")
local bh60, fl60 = Stats.speedBadges(60, fl59)
ok(#bh60 == 1 and bh60[1] == "Rocket Shot" and fl60.rocket == true, "60 Rocket Shot")
local bh79, fl79 = Stats.speedBadges(79, fl60)
ok(#bh79 == 0, "79 no Thunderbolt")
local bh80, fl80 = Stats.speedBadges(80, fl79)
ok(#bh80 == 1 and bh80[1] == "Thunderbolt" and fl80.thunder == true, "80 Thunderbolt")
local bh95, fl95 = Stats.speedBadges(95, fl80)
ok(#bh95 == 1 and bh95[1] == "Sound Barrier" and fl95.barrier == true, "95 Sound Barrier")
local bh96 = Stats.speedBadges(96, fl95)
ok(#bh96 == 0, "seen flags suppress repeat 96 toast")
ok(Stats.topGoalText(0) == "" and Stats.topGoalText(nil) == "", "top goal text none")
ok(Stats.topGoalText(83.6) == "  |  top goal 84 km/h", "top goal text formats")
ok(Stats.speedText({ best = 96, last = 61, badges = { rocket = true, thunder = true, barrier = false } }) == "best 96 km/h  ·  last 61 km/h  ·  Rocket Shot done  ·  Thunderbolt done  ·  Sound Barrier 0/1", "speed text formatting")
ok(Stats.speedText({ best = 60, last = 60 }) == "best 60 km/h  ·  last 60 km/h  ·  Rocket Shot 0/1  ·  Thunderbolt 0/1  ·  Sound Barrier 0/1", "speed text unseen badges")

-- speed badges fire once through Stats.record and match gs is stored
Stats.data = { total = { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }, modes = {}, speed = { best = 96, last = 96, badges = { rocket = true } } }
Stats.lastResult = nil
Stats.milestoneHits = nil
Stats.matchExtra = { st = 0, bc = 0, gs = 96 }
Stats.record(fakeRes(1, 1, 3, 1, 1, 0), { mode = "soccar", teamSize = 2 })
ok(Stats.data.matches[1].gs == 96, "match stores top goal speed")
ok(type(Stats.milestoneHits) == "table" and Stats.milestoneHits[1] == "Thunderbolt" and Stats.milestoneHits[2] == "Sound Barrier", "speed badges hit on record")
ok(Stats.data.speed.badges.rocket == true and Stats.data.speed.badges.thunder == true and Stats.data.speed.badges.barrier == true, "speed badges saved")
Stats.lastResult = nil
Stats.milestoneHits = nil
Stats.matchExtra = { st = 0, bc = 0, gs = 61 }
Stats.record(fakeRes(1, 1, 2, 0, 1, 0), { mode = "soccar", teamSize = 2 })
ok(type(Stats.milestoneHits) == "table" and #Stats.milestoneHits == 0, "no repeat speed badge toast")
Stats.reset()
ok(Stats.data.speed == nil, "reset clears speed record")

-- reward totals and last reward on record
Stats.data = { total = { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }, modes = {} }
Stats.lastResult = nil
local r4 = fakeRes(1, 1, 3, 1, 2, 1)
r4.reward = { xp = 120, bonusXp = 20, coins = 45, passXp = 60, passTier = 9, passTierUp = true, level = 13, leveledUp = true, event = { points = 10, tier = 3, tierUp = true } }
Stats.record(r4, { mode = "soccar", teamSize = 2 })
ok(type(Stats.data.rewards) == "table" and Stats.data.rewards.xp == 120 and Stats.data.rewards.coins == 45, "reward totals xp coins")
ok(Stats.data.rewards.passXp == 60 and Stats.data.rewards.matches == 1, "reward totals pass matches")
ok(type(Stats.data.lastReward) == "table" and Stats.data.lastReward.leveledUp == true and Stats.data.lastReward.level == 13, "last reward level up")
ok(Stats.data.lastReward.event and Stats.data.lastReward.event.points == 10 and Stats.data.lastReward.event.tierUp == true, "last reward event")
Stats.lastResult = nil
local r5 = fakeRes(1, 1, 2, 0, 1, 0)
Stats.record(r5, { mode = "soccar", teamSize = 2 })
ok(Stats.data.rewards.xp == 120 and Stats.data.rewards.matches == 1, "no reward keeps totals")
Stats.reset()
ok(Stats.data.rewards == nil and Stats.data.lastReward == nil and Stats.data.progress == nil, "reset clears rewards and progress")

-- duration, boost and toolbox text
ok(durText(45) == "45s", "dur seconds")
ok(durText(90) == "1m", "dur minutes")
ok(durText(3600) == "1h 0m", "dur hour")
ok(durText(5000) == "1h 23m", "dur hour minutes")
ok(durText(90000) == "1d 1h", "dur day")
ok(durText(nil) == "0s" and durText(-5) == "0s", "dur nil negative")
ok(boostText({ xpBoostUntil = 4600 }, 1000) == "XP Boost 1h 0m", "boost xp")
ok(boostText({ boostUntil = 2800 }, 1000) == "Boost 30m", "boost timer")
ok(boostText({ xpBoostUntil = 4600, boostUntil = 2800 }, 1000) == "XP Boost 1h 0m  ·  Boost 30m", "boost both")
ok(boostText({ xpBoostUntil = 500 }, 1000) == "", "boost expired")
ok(boostText(nil, 1000) == "", "boost nil")
ok(cratesText({ crates = 3 }) == "Toolboxes 3", "crates text")
ok(cratesText({ crates = 0 }) == "" and cratesText(nil) == "", "crates text none")
local et2 = earningsText({ xp = 1240, coins = 380, passXp = 620, matches = 12, crates = 2, blueprints = 1, challenges = 4 }, { xp = 120, coins = 45, passXp = 60 })
ok(et2:find("Drops: Toolboxes 2  ·  Blueprints 1  ·  Challenges 4", 1, true) ~= nil, "earnings drops")
ok(earningsText({ xp = 10, coins = 5, passXp = 0, matches = 1 }, nil):find("Drops:", 1, true) == nil, "earnings no drops")

-- match notes: toolbox drops, blueprint, new items, challenges and notes
local mn1 = matchNotes({ reward = { crate = "normal", crateWhy = "firstWin", extraCrates = 2, blueprint = "car_x", unlocked = { "item_a" }, challenges = { "win_3" } } })
ok(#mn1 == 5, "match notes count")
ok(mn1[1].text == "TOOLBOX  NORMAL  ·  FIRST WIN" and mn1[1].good == true, "match notes toolbox first win")
ok(mn1[2].text == "TOOLBOXES  +2" and mn1[2].good == true, "match notes extra toolboxes")
ok(mn1[3].text == "BLUEPRINT  CAR_X" and mn1[3].good == true, "match notes blueprint")
ok(mn1[4].text == "NEW ITEM  ITEM_A" and mn1[4].good == true, "match notes new item")
ok(mn1[5].text == "CHALLENGE DONE  win_3" and mn1[5].good == true, "match notes challenge")
local mn2 = matchNotes({ reward = { crate = "normal", crateWhy = "cap", unlocked = { "a", "b" }, challenges = { "x", "y" } } })
ok(#mn2 == 3 and mn2[1].text == "TOOLBOX LIMIT  daily cap reached" and mn2[1].good == false, "match notes cap")
ok(mn2[2].text == "NEW ITEMS  x2" and mn2[3].text == "CHALLENGES DONE  x2", "match notes multi")
local mn3 = matchNotes({ teammateLeft = true, forfeit = 1, myTeam = 1, endedEarly = true, replaced = true, reward = { custom = true } })
ok(#mn3 == 5, "match notes flags count")
ok(mn3[1].text == "TEAMMATE LEFT" and mn3[1].good == false, "match notes teammate left")
ok(mn3[2].text == "YOUR TEAM FORFEITED" and mn3[2].good == false, "match notes own forfeit")
ok(mn3[3].text == "ENDED EARLY  no rewards" and mn3[3].good == false, "match notes ended early")
ok(mn3[4].text == "BOT FINISHED  no rewards" and mn3[4].good == false, "match notes replaced")
ok(mn3[5].text == "CUSTOM MATCH" and mn3[5].good == true, "match notes custom")
local mn4 = matchNotes({ forfeit = 2, myTeam = 1 })
ok(#mn4 == 1 and mn4[1].text == "OTHER TEAM FORFEITED" and mn4[1].good == true, "match notes other forfeit")
ok(#matchNotes(nil) == 0 and #matchNotes({}) == 0, "match notes empty")
local mn5 = matchNotes({ tourney = { bestOf = 3, winsA = 1, winsB = 1 }, winner = 1, myTeam = 1 })
ok(#mn5 == 1 and mn5[1].text == "TOURNAMENT  series 2-1  ·  best of 3" and mn5[1].good == true, "match notes tournament win")
local mn6 = matchNotes({ tourney = { bestOf = 3, winsA = 1, winsB = 1 }, winner = 2, myTeam = 1 })
ok(#mn6 == 1 and mn6[1].text == "TOURNAMENT  series 1-2  ·  best of 3" and mn6[1].good == false, "match notes tournament loss")
local mn7 = matchNotes({ tourney = { bestOf = 5, winsA = 2, winsB = 0 }, winner = 1, myTeam = 1 })
ok(#mn7 == 1 and mn7[1].text == "TOURNAMENT  series 3-0  ·  best of 5", "match notes tournament best of 5")
ok(#matchNotes({ tourney = { bestOf = 1, winsA = 0, winsB = 0 }, winner = 1, myTeam = 1 }) == 0, "match notes tournament best of 1")
ok(#matchNotes({ tourney = { winsA = 0, winsB = 0 }, winner = 1, myTeam = 1 }) == 0, "match notes tournament no bestOf")
local mn8 = matchNotes({ kind = "private" })
ok(#mn8 == 1 and mn8[1].text == "PRIVATE MATCH" and mn8[1].good == true, "match notes private")
local mn9 = matchNotes({ kind = "private", challenge = true })
ok(#mn9 == 1 and mn9[1].text == "CHALLENGE MATCH" and mn9[1].good == true, "match notes challenge")
local mn10 = matchNotes({ kind = "tournament" })
ok(#mn10 == 1 and mn10[1].text == "TOURNAMENT MATCH" and mn10[1].good == true, "match notes tournament kind")
local mn11 = matchNotes({ kind = "tournament", tourney = { bestOf = 3, winsA = 1, winsB = 0 }, winner = 1, myTeam = 1 })
ok(#mn11 == 1 and mn11[1].text == "TOURNAMENT  series 2-0  ·  best of 3", "match notes tournament series only")
local mn12 = matchNotes({ partyFollower = true })
ok(#mn12 == 1 and mn12[1].text == "PARTY MATCH  leader picks next" and mn12[1].good == true, "match notes party follower")
local mn13 = matchNotes({ kind = "public" })
ok(#mn13 == 0, "match notes public none")

-- queue clock, population and live queue status
ok(clockText(0) == "0:00" and clockText(65) == "1:05" and clockText(3599) == "59:59", "clock text")
ok(clockText(nil) == "0:00", "clock nil")
ok(matchTimeText(nil) == "", "match time nil")
ok(matchTimeText({}) == "", "match time empty")
ok(matchTimeText({ ot = 1 }) == "OT", "match time overtime")
ok(matchTimeText({ dur = 272 }) == "4:32", "match time duration")
ok(matchTimeText({ ot = 1, dur = 272 }) == "OT  ·  4:32", "match time overtime and duration")
ok(matchTimeText({ ot = true, dur = 65 }) == "OT  ·  1:05", "match time ot bool")
ok(matchTimeText({ dur = 0 }) == "", "match time zero duration")
ok(queuePopulationText({ c2_soccar = 12 }, "soccar", 2, "casual") == "12 playing", "pop casual")
ok(queuePopulationText({ c2_hoops = 4 }, "hoops", 2, "casual") == "4 playing", "pop hoops")
ok(queuePopulationText({ c3_soccar = 7 }, "soccar", 3, "casual") == "7 playing", "pop 3v3")
ok(queuePopulationText({ r2 = 5, sr2 = 3 }, "soccar", 2, "ranked") == "5 playing  ·  3 searching", "pop ranked")
ok(queuePopulationText({ r2 = 5 }, "soccar", 2, "ranked") == "5 playing", "pop ranked no searching")
ok(queuePopulationText({ off = true, c2_soccar = 9 }, "soccar", 2, "casual") == "", "pop off")
ok(queuePopulationText(nil, "soccar", 2, "casual") == "", "pop nil")
local qs1 = queueStatusText(nil, 0, { c2_soccar = 12 }, "soccar", 2, "casual")
ok(qs1 == "Not in queue  ·  SOCCAR 2V2  ·  12 playing\nClassic 1v1, 2v2 or 3v3. Push the ball into their goal.", "queue status idle")
local qs0 = queueStatusText(nil, 0, nil, "hoops", 2, "casual")
ok(qs0 == "Not in queue  ·  HOOPS 2V2\nHeavy ball. Pop it over the rim and drop it in.", "queue status idle tip")
local qs2 = queueStatusText({ waited = 10, state = "search", mode = "soccar", size = 2, here = 3, botFillAfter = 20 }, 2, nil, "soccar", 2, "casual")
ok(qs2 == "SOCCAR 2V2  ·  0:12  ·  3 waiting on this server  ·  starts in 8s", "queue status search")
local qs3 = queueStatusText({ waited = 0, state = "search", mode = "soccar", size = 2, here = 1, botFillAfter = 0, cross = true }, 0, nil, "soccar", 2, "casual")
ok(qs3 == "SOCCAR 2V2  ·  0:00  ·  looking on all servers  ·  starting match", "queue status cross")
local qs4 = queueStatusText({ waited = 5, state = "teleporting", waiting = true }, 0, nil, "soccar", 2, "casual")
ok(qs4 == "MATCH FOUND  ·  0:05  ·  waiting for players", "queue status found waiting")
local qs5 = queueStatusText({ waited = 5, state = "teleporting", waiting = false }, 0, nil, "soccar", 2, "casual")
ok(qs5 == "MATCH FOUND  ·  0:05  ·  joining the match server", "queue status found joining")
local qs6 = queueStatusText({ waited = 30, state = "search", ranked = true, sizes = { 2 }, here = 2, window = 50 }, 0, nil, "soccar", 2, "ranked")
ok(qs6 == "RANKED 2V2  ·  0:30  ·  2 searching  ·  ±50", "queue status ranked")
local qs7 = queueStatusText({ waited = 1, state = "search", mode = "hoops", size = 2, party = 3, here = 2, botFillAfter = 10 }, 0, nil, "hoops", 2, "casual")
ok(qs7 == "PARTY OF 3  ·  HOOPS 2V2  ·  0:01  ·  2 waiting on this server  ·  starts in 9s", "queue status party")
local qs8 = queueStatusText({ waited = 0, state = "search", mode = "snowday", size = 3 }, 0, nil, "snowday", 3, "casual")
ok(qs8 == "SOCCAR 3V3  ·  0:00  ·  starting match", "queue status retired mode")
local qs9 = queueStatusText({ waited = 0, state = "search", mode = "soccar", size = 2 }, 0, { c2_soccar = 8 }, "soccar", 2, "casual")
ok(qs9:find("8 playing", 1, true) ~= nil and qs9:find("\n", 1, true) ~= nil, "queue status with pop")
local qs10 = queueStatusText({ waited = 10, state = "search", mode = "soccar", size = 2, here = 1, botFillAfter = 20, follower = true }, 0, nil, "soccar", 2, "casual")
ok(qs10 == "SOCCAR 2V2  ·  0:10  ·  starts in 10s  ·  leader queued", "queue status follower")
local qs11 = queueStatusText({ waited = 10, state = "search", mode = "soccar", size = 2, here = 1, botFillAfter = 20, follower = false }, 0, nil, "soccar", 2, "casual")
ok(qs11 == "SOCCAR 2V2  ·  0:10  ·  starts in 10s", "queue status not follower")
-- minigames queue (queue.modes > 1, QueueStrip.lua playlistName)
local qs12 = queueStatusText({ waited = 0, state = "search", modes = { "hoops", "volleyball" }, sizes = { 1, 2 } }, 0, nil, "soccar", 2, "casual")
ok(qs12 == "MINIGAMES 1V1/2V2  ·  0:00  ·  starting match", "queue status minigames")
local qs13 = queueStatusText({ waited = 5, state = "search", modes = { "hoops", "volleyball" }, size = 2, here = 2, botFillAfter = 20 }, 0, nil, "soccar", 2, "casual")
ok(qs13 == "MINIGAMES 2V2  ·  0:05  ·  2 waiting on this server  ·  starts in 15s", "queue status minigames size")
local qs14 = queueStatusText({ waited = 0, state = "search", modes = { "hoops" }, mode = "hoops", size = 2 }, 0, nil, "hoops", 2, "casual")
ok(qs14 == "HOOPS 2V2  ·  0:00  ·  starting match", "queue status single mode list")
local qs15 = queueStatusText({ waited = 0, state = "search", ranked = true, modes = { "soccar" }, sizes = { 2 }, here = 1, window = 40 }, 0, nil, "soccar", 2, "ranked")
ok(qs15 == "RANKED 2V2  ·  0:00  ·  1 searching  ·  ±40", "queue status ranked not minigames")

-- drops totals on record
Stats.data = { total = { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }, modes = {} }
Stats.lastResult = nil
local r8 = fakeRes(1, 1, 3, 1, 2, 1)
r8.reward = { xp = 100, coins = 20, passXp = 30, crate = "normal", crateWhy = "firstWin", extraCrates = 1, blueprint = "bp1", challenges = { "a", "b" } }
Stats.record(r8, { mode = "soccar", teamSize = 2 })
ok(Stats.data.rewards.crates == 2 and Stats.data.rewards.blueprints == 1 and Stats.data.rewards.challenges == 2, "drops totals")
Stats.lastResult = nil
local r9 = fakeRes(1, 1, 2, 0, 0, 0)
r9.reward = { xp = 50, crate = "normal", crateWhy = "cap" }
Stats.record(r9, { mode = "soccar", teamSize = 2 })
ok(Stats.data.rewards.crates == 2 and Stats.data.rewards.blueprints == 1 and Stats.data.rewards.challenges == 2, "capped crate not counted")
Stats.reset()

-- action stats, overtime and duration on record
Stats.data = { total = { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }, modes = {} }
Stats.lastResult = nil
local r10 = fakeRes(1, 1, 3, 2, 2, 1)
r10.overtime = true
r10.duration = 272
r10.players = { [1] = { goals = 2, saves = 1, assists = 1, points = 400, shots = 6, acts = { goal = 2, assist = 1, save = 1, powershot = 2, fliphit = 3, aerial = 1, shot = 6 } } }
Stats.record(r10, { mode = "soccar", teamSize = 2 })
ok(type(Stats.data.acts) == "table" and Stats.data.acts.shot == 6 and Stats.data.acts.powershot == 2 and Stats.data.acts.fliphit == 3 and Stats.data.acts.aerial == 1, "acts totals on record")
local lm = Stats.data.matches[#Stats.data.matches]
ok(lm.ot == 1 and lm.dur == 272, "match entry overtime duration")
ok(Stats.lastMatchText():find("OT  ·  4:32", 1, true) ~= nil, "last match text overtime duration")
local minfo6 = Stats.summary()
ok(minfo6.acts == "Shots 6  ·  Power shots 2  ·  Flip hits 3  ·  Aerials 1  ·  Assists 1", "summary acts line")
Stats.lastResult = nil
local r11 = fakeRes(1, 1, 2, 0, 1, 0)
r11.players = { [1] = { goals = 1, saves = 0, assists = 0, points = 100, shots = 3 } }
Stats.record(r11, { mode = "soccar", teamSize = 2 })
ok(Stats.data.acts.shot == 9 and Stats.data.acts.powershot == 2, "acts totals add up")
local lm2 = Stats.data.matches[#Stats.data.matches]
ok(lm2.ot == nil and lm2.dur == nil, "match entry no overtime duration")
Stats.reset()
ok(Stats.data.acts == nil, "reset clears acts")

-- rank result lines: placement, tier up/down, placement match, MMR change
local rr1 = rankResultLines({ label = "Apex II", tierUp = true, change = 18.4, placed = true })
ok(#rr1 == 2 and rr1[1].text == "RANK UP  APEX II" and rr1[1].good == true, "rank result tier up")
ok(rr1[2].text == "MMR  +18" and rr1[2].good == true, "rank result mmr up")
local rr2 = rankResultLines({ label = "Apex I", tierDown = true, change = -14.6 })
ok(#rr2 == 2 and rr2[1].text == "RANK DOWN  APEX I" and rr2[1].good == false, "rank result tier down")
ok(rr2[2].text == "MMR  -15" and rr2[2].good == false, "rank result mmr down")
local rr3 = rankResultLines({ label = "3/5", justPlaced = true, change = 0 })
ok(#rr3 == 1 and rr3[1].text == "PLACED  3/5" and rr3[1].good == true, "rank result placed")
local rr4 = rankResultLines({ label = "Apex II", placed = false, change = 0 })
ok(#rr4 == 1 and rr4[1].text == "PLACEMENT MATCH  APEX II", "rank result placement match")
local rr5 = rankResultLines({ label = "Apex II", placed = true, change = 0.4 })
ok(#rr5 == 0, "rank result no change")
ok(#rankResultLines(nil) == 0 and #rankResultLines("x") == 0, "rank result nil")
local rr6 = rankResultLines({ name = "Apex III", change = 5 })
ok(#rr6 == 1 and rr6[1].text == "MMR  +5" and rr6[1].good == true, "rank result name fallback")
local rr7 = rankResultLines({ label = "Apex II", justPlaced = true, tierUp = true, change = -3 })
ok(#rr7 == 2 and rr7[1].text == "PLACED  APEX II" and rr7[2].text == "MMR  -3" and rr7[2].good == false, "rank result placed beats tier up")
local rr8 = rankResultLines({ label = "Apex II", placed = true, change = 18.4, mmr = 1458.6 })
ok(#rr8 == 1 and rr8[1].text == "MMR  1459  +18" and rr8[1].good == true, "rank result mmr total")
local rr9 = rankResultLines({ label = "Apex II", placed = true, change = -12, mmr = 1440, reduced = true })
ok(#rr9 == 2 and rr9[1].text == "MMR  1440  -12" and rr9[2].text == "LOSS REDUCED  teammate left" and rr9[2].good == true, "rank result loss reduced")
local rr10 = rankResultLines({ label = "Apex II", placed = true, change = 20, boosted = true })
ok(#rr10 == 2 and rr10[2].text == "UNDERDOG BONUS" and rr10[2].good == true, "rank result underdog bonus")
local rr11 = rankResultLines({ label = "Apex II", placed = true, change = -8, shielded = "top" })
ok(#rr11 == 2 and rr11[2].text == "LOSS REDUCED  top scorer", "rank result shield top")
local rr12 = rankResultLines({ label = "Apex II", placed = true, change = -8, shielded = "both" })
ok(#rr12 == 2 and rr12[2].text == "LOSS REDUCED  top scorer, lower rated team", "rank result shield both")
local rr13 = rankResultLines({ label = "Apex II", placed = true, change = -8, shielded = "mates" })
ok(#rr13 == 2 and rr13[2].text == "LOSS REDUCED  lower rated team", "rank result shield mates")
local rr14 = rankResultLines({ label = "Apex II", placed = true, change = 0, reduced = true, boosted = true })
ok(#rr14 == 2 and rr14[1].text == "LOSS REDUCED  teammate left" and rr14[2].text == "UNDERDOG BONUS", "rank result two notes")

-- MVP rule: top points, active, at least one point
local pl = { [1] = { points = 520, active = true }, [2] = { points = 300 }, [3] = { points = 120 } }
ok(mvpCheck(pl, 1) == true, "mvp top points")
ok(mvpCheck(pl, 2) == false, "mvp not top")
ok(mvpCheck({ [1] = { points = 0 }, [2] = { points = 0 } }, 1) == false, "mvp zero points")
ok(mvpCheck({ [1] = { points = 400, active = false }, [2] = { points = 100 } }, 1) == false, "mvp inactive")
ok(mvpCheck({ [1] = { points = 400 }, [2] = { points = 400 } }, 1) == true, "mvp tie counts")
ok(mvpCheck(nil, 1) == false and mvpCheck(pl, nil) == false, "mvp nil")
ok(mvpCheck({ [1] = { points = 250 } }, 1) == true, "mvp solo")
ok(mvpCheck({ [1] = { points = "x" } }, 1) == false, "mvp bad points")

-- rival text: goals, high balls and W/L record
ok(rivalText("shadow", { g = 3, high = 1 }) == "RIVAL  shadow  3 goals (1 high)", "rival text base")
ok(rivalText("shadow", { g = 3, high = 1, w = 2, l = 1 }) == "RIVAL  shadow  3 goals (1 high)  ·  2W 1L", "rival text wl")
ok(rivalText("shadow", { g = 0, high = 0, w = 0, l = 2 }) == "RIVAL  shadow  0 goals (0 high)  ·  0W 2L", "rival text losses")
ok(rivalText(nil, nil) == "RIVAL  rival  0 goals (0 high)", "rival text nil")
ok(rivalText("shadow", { g = 3, high = 1 }, { title = "Rookie", streak = 3 }) == "RIVAL  shadow  ·  Rookie  ·  streak 3  ·  3 goals (1 high)", "rival text title streak")
ok(rivalText("shadow", { g = 1, high = 0, w = 1, l = 0 }, { title = "The Wall" }) == "RIVAL  shadow  ·  The Wall  ·  1 goals (0 high)  ·  1W 0L", "rival text title only")
ok(rivalText("shadow", nil, { streak = 2 }) == "RIVAL  shadow  ·  streak 2  ·  0 goals (0 high)", "rival text streak only")
ok(rivalText("shadow", { g = 1, high = 0 }, { title = "", streak = 0 }) == "RIVAL  shadow  1 goals (0 high)", "rival text empty info")
ok(titleCase("rookie") == "Rookie" and titleCase("the wall") == "The Wall" and titleCase(nil) == "", "title case")

-- per-mode records from Stats.data.modes
ok(modesText(nil) == "No mode data yet", "modes text nil")
ok(modesText({}) == "No mode data yet", "modes text empty")
local mt = { ["soccar:2:casual"] = { w = 3, l = 1, m = 4 }, ["soccar:3:ranked"] = { w = 2, l = 2, m = 4 }, ["hoops:2:casual"] = { w = 1, l = 0, m = 1 }, ["volleyball:2:casual"] = { w = 0, l = 0, m = 0 } }
ok(modesText(mt) == "SOCCAR 5W 3L  ·  HOOPS 1W 0L", "modes text totals")
ok(modesText({ ["mutators:2:casual"] = { w = 1, l = 1, m = 2 } }) == "MUTATORS 1W 1L", "modes text mutators")

-- mode tips from the Modes.lua blurbs
ok(modeTip("soccar"):find("Classic", 1, true) == 1, "mode tip soccar")
ok(modeTip("hoops"):find("rim", 1, true) ~= nil, "mode tip hoops")
ok(modeTip("heatseeker"):find("flies at their goal", 1, true) ~= nil, "mode tip heatseeker")
ok(modeTip("volleyball"):find("net", 1, true) ~= nil, "mode tip volleyball")
ok(modeTip("mutators"):find("Casual only", 1, true) ~= nil, "mode tip mutators")
ok(modeTip("snowday") == modeTip("soccar"), "mode tip retired")

-- MVP count on record and summary
Stats.data = { total = { m = 0, w = 0, l = 0, d = 0, g = 0, s = 0, a = 0, p = 0, streak = 0, best = 0 }, modes = {} }
Stats.lastResult = nil
Stats.mvpNow = nil
local r6 = fakeRes(1, 1, 3, 1, 2, 1)
r6.players = { [1] = { goals = 2, saves = 1, assists = 0, points = 520, active = true }, [2] = { goals = 1, saves = 0, assists = 0, points = 300 } }
Stats.record(r6, { mode = "soccar", teamSize = 2 })
ok(Stats.mvpNow == true and Stats.data.mvps == 1, "mvp on record")
ok(Stats.data.matches[#Stats.data.matches].mvp == 1, "match entry mvp")
local minfo2 = Stats.summary()
ok(minfo2.all:find("MVP 1", 1, true) ~= nil, "summary shows mvp")
ok(minfo2.modes == "SOCCAR 1W 0L", "summary modes")
Stats.lastResult = nil
local r7 = fakeRes(1, 1, 2, 0, 0, 0)
r7.players = { [1] = { goals = 0, saves = 0, assists = 0, points = 100 }, [2] = { goals = 1, saves = 0, assists = 0, points = 400 } }
Stats.record(r7, { mode = "soccar", teamSize = 2 })
ok(Stats.mvpNow == nil and Stats.data.mvps == 1, "no mvp when behind")
ok(Stats.data.matches[#Stats.data.matches].mvp == nil, "match entry no mvp")
local minfo5 = Stats.summary()
ok(minfo5.modes == "SOCCAR 2W 0L", "summary modes add up")
Stats.reset()
ok(Stats.data.mvps == nil and Stats.mvpNow == nil, "reset clears mvp")
local minfo3 = Stats.summary()
ok(minfo3.all:find("MVP ", 1, true) == nil, "summary hides zero mvp")

-- Stats.init migrates old mode and size
CONFIG.queueMode = "snowday"
CONFIG.queueSize = 3
Stats.init()
ok(CONFIG.queueMode == "soccar" and CONFIG.queueSize == 3, "init migrates retired mode")
CONFIG.queueMode = "hoops"
CONFIG.queueSize = 3
Stats.init()
ok(CONFIG.queueMode == "hoops" and CONFIG.queueSize == 2, "init clamps size for mode")
CONFIG.queueMode = "hoops"
CONFIG.queueSize = 2
CONFIG.queueType = "ranked"
Stats.init()
ok(CONFIG.queueMode == "hoops" and CONFIG.queueSize == 2, "init keeps ranked mode setting")
CONFIG.queueMode = "soccar"
CONFIG.queueSize = 2
CONFIG.queueType = "casual"
Stats.init()
CONFIG.queueMode = "hoops"
CONFIG.queueType = "ranked"
CONFIG.queueSize = 2
local minfo4 = Stats.summary()
ok(minfo4.line:find("SOCCAR 2V2", 1, true) == 1, "summary line uses ranked soccar")
CONFIG.queueMode = "soccar"
CONFIG.queueType = "casual"

-- goal box: signed goal line per side, hoops and volleyball boxes
local gb1 = goalBox({ minX = -3328, maxX = -2560, minZ = 768, maxZ = 1792 }, 2560)
ok(gb1 and gb1.sign == -1 and gb1.line == -25.6, "goal box team 1 line signed")
ok(gb1.x1 == -33.28 and gb1.x2 == -25.6 and gb1.y1 == 7.68 and gb1.y2 == 17.92, "goal box team 1 box")
local gb2 = goalBox({ minX = 2560, maxX = 3328, minZ = 768, maxZ = 1792 }, 2560)
ok(gb2 and gb2.sign == 1 and gb2.line == 25.6, "goal box team 2 line signed")
local gbh1 = goalBox({ minX = -3510, maxX = -2010, minZ = -4, maxZ = 680 }, nil)
ok(gbh1 and gbh1.sign == -1 and gbh1.line == -20.1, "goal box hoops team 1")
local gbh2 = goalBox({ minX = 1950, maxX = 3400, minZ = -7, maxZ = 677 }, nil)
ok(gbh2 and gbh2.sign == 1 and gbh2.line == 19.5 and gbh2.y2 == 6.77, "goal box hoops team 2")
local gbv1 = goalBox({ minX = -2079, maxX = -605, minZ = -340, maxZ = 21 }, nil)
ok(gbv1 and gbv1.sign == -1 and gbv1.line == -6.05, "goal box volleyball team 1")
local gbv2 = goalBox({ minX = 562.4, maxX = 2096.9, minZ = -340, maxZ = 21 }, nil)
ok(gbv2 and gbv2.sign == 1 and gbv2.line == 5.624, "goal box volleyball team 2")
ok(goalBox(nil, 2560) == nil, "goal box nil")

-- mode aim: hoops rim center, volleyball floor center, other modes unchanged
local ax, ay = modeAim("hoops", gbh2, 20.5, 3.35)
ok(ax == (19.5 + 34.0) / 2 and ay == 6.77 - 0.3 + 1.5, "mode aim hoops rim")
local ax2, ay2 = modeAim("hoops", gbh1, -20.5, 3.35)
ok(ax2 == (-35.1 + -20.1) / 2 and ay2 == 6.8 - 0.3 + 1.5, "mode aim hoops own side")
local vx, vy = modeAim("volleyball", gbv2, 6.62, -1.6)
ok(vx == (5.624 + 20.969) / 2 and vy == 0.9, "mode aim volleyball low")
local vx2, vy2 = modeAim("volleyball", gbv2, 6.62, 5)
ok(vx2 == (5.624 + 20.969) / 2 and vy2 == 1.6, "mode aim volleyball clamp high")
local sx, sy = modeAim("soccar", gb2, 26.6, 12.8)
ok(sx == 26.6 and sy == 12.8, "mode aim soccar unchanged")
local hx, hy = modeAim("heatseeker", gb2, 26.6, 12.8)
ok(hx == 26.6 and hy == 12.8, "mode aim heatseeker unchanged")
local mx, my = modeAim("mutators", gb2, 26.6, 12.8)
ok(mx == 26.6 and my == 12.8, "mode aim mutators unchanged")
local nx, ny = modeAim("hoops", nil, 20.5, 3.35)
ok(nx == 20.5 and ny == 3.35, "mode aim nil goal")

-- defense only home spot: 3.5 units in front of the own goal line
local dhx1, dhy1 = defenseHome(gb1, 1)
ok(dhx1 == -22.1 and dhy1 == 12.8, "defense home team 1")
local dhx2, dhy2 = defenseHome(gb2, -1)
ok(dhx2 == 22.1 and dhy2 == 12.8, "defense home team 2")
local dhx3, dhy3 = defenseHome(gbh1, 1)
ok(dhx3 == -16.6 and dhy3 == 3.38, "defense home hoops team 1")
local dhx4, dhy4 = defenseHome(gbv1, 1)
ok(dhx4 == -2.55 and dhy4 == -1.595, "defense home volleyball team 1")
local dhx5, dhy5 = defenseHome(nil, 1)
ok(dhx5 == -22.1 and dhy5 == 12.8, "defense home nil team 1")
local dhx6, dhy6 = defenseHome(nil, -1)
ok(dhx6 == 22.1 and dhy6 == 12.8, "defense home nil team 2")

-- profile stats text from profile.stats
ok(profileStatsText(nil) == "No game profile data yet", "profile stats nil")
ok(profileStatsText({}) == "No game profile data yet", "profile stats empty")
ok(profileStatsText({ winStreak = 3, lostStreak = 0, matches = 48 }) == "Win streak 3  ·  48 matches", "profile stats win streak")
ok(profileStatsText({ winStreak = 0, lostStreak = 2, matches = 48 }) == "Lost streak 2  ·  48 matches", "profile stats lost streak")
ok(profileStatsText({ matches = 12 }) == "12 matches", "profile stats matches only")
ok(profileStatsText({ winStreak = 1 }) == "Win streak 1", "profile stats streak only")
ok(profileStatsText({ winStreak = 3, matches = 48, wins = 30, goals = 120, assists = 40, saves = 25, shots = 210 }) == "Win streak 3  ·  48 matches  ·  30 wins (63%)  ·  120 goals  ·  40 assists  ·  25 saves  ·  210 shots", "profile stats full record")
ok(profileStatsText({ wins = 7, goals = 12 }) == "7 wins  ·  12 goals", "profile stats wins goals only")
ok(profileStatsText({ shots = 5 }) == "5 shots", "profile stats shots only")
ok(profileStatsText({ matches = 49, wins = 31 }) == "49 matches  ·  31 wins (63%)", "profile stats win rate")
ok(profileStatsText({ matches = 5, wins = 2 }) == "5 matches  ·  2 wins (40%)", "profile stats win rate low")
ok(profileStatsText({ matches = 3, wins = 3 }) == "3 matches  ·  3 wins (100%)", "profile stats win rate full")
ok(profileStatsText({ wins = 7 }) == "7 wins", "profile stats wins without matches")

-- action stats from the results screen (acts table, fallback to basic counts)
local af0 = actsFromResult(nil)
ok(af0.goal == 0 and af0.assist == 0 and af0.save == 0 and af0.powershot == 0 and af0.fliphit == 0 and af0.aerial == 0 and af0.shot == 0, "acts nil result")
local af1 = actsFromResult({ mySlot = 1, players = { [1] = { goals = 2, assists = 1, saves = 3, shots = 5 } } })
ok(af1.goal == 2 and af1.assist == 1 and af1.save == 3 and af1.shot == 5 and af1.powershot == 0 and af1.fliphit == 0 and af1.aerial == 0, "acts fallback basic counts")
local af2 = actsFromResult({ mySlot = 2, players = { [2] = { goals = 1, assists = 0, saves = 0, shots = 9, acts = { goal = 1, assist = 2, save = 3, powershot = 4, fliphit = 5, aerial = 6, shot = 7 } } } })
ok(af2.goal == 1 and af2.assist == 2 and af2.save == 3 and af2.powershot == 4 and af2.fliphit == 5 and af2.aerial == 6 and af2.shot == 7, "acts table")
local af3 = actsFromResult({ mySlot = 1, players = { [1] = { shots = 4, acts = { goal = 1 } } } })
ok(af3.goal == 1 and af3.shot == 4 and af3.powershot == 0, "acts shot fallback to player shots")
local af4 = actsFromResult({ mySlot = 3, players = { [1] = { goals = 2 } } })
ok(af4.goal == 0 and af4.shot == 0, "acts missing slot")
local aa0 = actsAdd(nil, af2)
ok(aa0.goal == 1 and aa0.powershot == 4 and aa0.shot == 7, "acts add nil total")
local aa1 = actsAdd(aa0, af1)
ok(aa1.goal == 3 and aa1.assist == 3 and aa1.save == 6 and aa1.powershot == 4 and aa1.fliphit == 5 and aa1.aerial == 6 and aa1.shot == 12, "acts add sums")
ok(aa0.goal == 1 and aa0.shot == 7, "acts add does not mutate input")
ok(actsText(nil) == "No action stats yet", "acts text nil")
ok(actsText({}) == "No action stats yet", "acts text empty")
ok(actsText({ goal = 3, save = 2 }) == "No action stats yet", "acts text ignores goal and save")
ok(actsText({ shot = 12 }) == "Shots 12", "acts text shots only")
ok(actsText({ shot = 12, powershot = 2, fliphit = 5, aerial = 3, assist = 1 }) == "Shots 12  ·  Power shots 2  ·  Flip hits 5  ·  Aerials 3  ·  Assists 1", "acts text full")
ok(actsText({ powershot = 1, fliphit = 2 }) == "Power shots 1  ·  Flip hits 2", "acts text power flip")

-- heatseeker seek plan: leave when the ball flies at their goal, attack when it flies at ours
ok(seekPlan(0, 1) == "" and seekPlan(nil, 1) == "" and seekPlan(3, 1) == "", "seek plan none")
ok(seekPlan(1, 1) == "leave" and seekPlan(2, 2) == "leave", "seek plan leave")
ok(seekPlan(2, 1) == "attack" and seekPlan(1, 2) == "attack", "seek plan attack")
-- path hits goal: crosses the goal line inside the goal box
ok(pathHitsGoal(nil, gb2) == false and pathHitsGoal({}, gb2) == false, "path hits goal empty")
ok(pathHitsGoal({ { x = 10, y = 12 }, { x = 26, y = 12 } }, gb2) == true, "path hits goal team 2")
ok(pathHitsGoal({ { x = -10, y = 12 }, { x = -26, y = 12 } }, gb1) == true, "path hits goal team 1")
ok(pathHitsGoal({ { x = 10, y = 12 }, { x = 26, y = 12 } }, gb1) == false, "path hits goal wrong side")
ok(pathHitsGoal({ { x = 10, y = 20 }, { x = 26, y = 20 } }, gb2) == false, "path hits goal high")
ok(pathHitsGoal({ { x = 10, y = 12 }, { x = 20, y = 12 } }, gb2) == false, "path hits goal short")
ok(pathHitsGoal({ { x = 10, y = 12 } }, nil) == false, "path hits goal nil")
-- step aside: move out of the ball line, hold when behind or far from it
local sxa, sya = seekStepAside(0, 2, 29.44, 12.8, 5, 2)
ok(sxa < 0 and sya > 0, "seek step aside up")
local sxb, syb = seekStepAside(0, 2, 29.44, 12.8, 5, 8)
ok(sxb == 0 and syb == 0, "seek step aside far from line")
local sxc, syc = seekStepAside(0, 2, 29.44, 12.8, -5, 2)
ok(sxc == 0 and syc == 0, "seek step aside behind ball")
local sxd, syd = seekStepAside(0, 2, 29.44, 12.8, 0, 2)
ok(sxd ~= 0 or syd ~= 0, "seek step aside on the line")
local sxe, sye = seekStepAside(0, 2, 0, 2, 5, 2)
ok(sxe == 0 and sye == 0, "seek step aside zero goal")
-- live score line with overtime
ok(liveScoreText(2, 1, "  1:12", false) == "2 - 1  1:12", "live score clock")
ok(liveScoreText(2, 1, "  1:12", true) == "2 - 1  1:12  OT", "live score overtime")
ok(liveScoreText(2, 1, "", false) == "2 - 1", "live score no clock")
ok(liveScoreText(nil, nil, nil, false) == "0 - 0", "live score nil")
ok(liveScoreText(3.7, 2.2, "  0:05", true) == "3 - 2  0:05  OT", "live score floors")
-- mutators text: only values that differ from the default
ok(mutatorsText(nil) == "" and mutatorsText({}) == "", "mutators text empty")
local mutDef = { gravityScale = 1, vehicleScale = 1, ballScale = 1, ballGravityScale = 1, maxJumps = 1, maxBoostScale = 1, boostStrengthScale = 1, boostRegenScale = 1, ballBounceScale = 1, ballSpeedCapScale = 1, groundControlScaler = 1, airControlScaler = 1 }
ok(mutatorsText(mutDef) == "", "mutators text default")
ok(mutatorsText({ gravityScale = 0.5 }) == "Gravity 0.5", "mutators text gravity")
ok(mutatorsText({ vehicleScale = 1.2, maxJumps = 2 }) == "Car 1.2  ·  Jumps 2", "mutators text car jumps")
ok(mutatorsText({ ballScale = 1.5, ballGravityScale = 0.5 }) == "Ball 1.5  ·  Ball gravity 0.5", "mutators text ball")
ok(mutatorsText({ maxBoostScale = 2, boostStrengthScale = 1.5, boostRegenScale = 0.5 }) == "Boost 2  ·  Boost power 1.5  ·  Boost regen 0.5", "mutators text boost")
ok(mutatorsText({ ballBounceScale = 1.5, ballSpeedCapScale = 1.25, groundControlScaler = 0.75, airControlScaler = 1.5 }) == "Ball bounce 1.5  ·  Ball speed 1.25  ·  Ground grip 0.75  ·  Air grip 1.5", "mutators text ball and grip")
ok(mutatorsText({ gravityScale = 0.75, vehicleScale = 0.8 }) == "Gravity 0.75  ·  Car 0.8", "mutators text order")
ok(mutatorsText({ carCollision = true }) == "Car bumps", "mutators text car bumps")
ok(mutatorsText({ ball = "cube" }) == "Ball cube" and mutatorsText({ ball = "puck" }) == "Ball puck", "mutators text ball shape")
ok(mutatorsText({ ball = "standard" }) == "" and mutatorsText({ ball = "hoops" }) == "", "mutators text ball default")
ok(mutatorsText({ seek = true }) == "Seek", "mutators text seek")
ok(mutatorsText({ goaltend = "noBoostAndJump" }) == "Goal lock" and mutatorsText({ goaltend = "none" }) == "", "mutators text goal lock")
ok(mutatorsText({ carCollision = true, ball = "cube", seek = true, goaltend = "noBoostAndJump" }) == "Car bumps  ·  Ball cube  ·  Seek  ·  Goal lock", "mutators text all flags")
ok(mutatorsText({ starterHelp = 1 }) == "Starter help" and mutatorsText({ starterHelp = 2 }) == "Starter help", "mutators text starter help")
ok(mutatorsText({ starterHelp = true }) == "Starter help" and mutatorsText({ starterHelp = 0 }) == "" and mutatorsText({ starterHelp = false }) == "", "mutators text starter help off")
ok(mutatorsText({ goaltend = "noBoostAndJump", starterHelp = 1 }) == "Goal lock  ·  Starter help", "mutators text starter help order")
-- live phase status: countdown, goal, replay, full time
ok(phaseStatus(nil, 1, 0) == "", "phase status nil")
ok(phaseStatus({ phase = "Play", s1 = 2, s2 = 1 }, 1, 0) == "", "phase status play")
ok(phaseStatus({ phase = "Countdown", phaseEnd = 103.2, s1 = 0, s2 = 0 }, 1, 100) == "KICKOFF  4  ·  0 - 0", "phase status countdown")
ok(phaseStatus({ phase = "Countdown", phaseEnd = 100.2, s1 = 1, s2 = 2 }, 2, 100) == "KICKOFF  1  ·  2 - 1", "phase status countdown team 2")
ok(phaseStatus({ phase = "Countdown", s1 = 0, s2 = 0 }, 1, nil) == "KICKOFF  0  ·  0 - 0", "phase status countdown no time")
ok(phaseStatus({ phase = "Countdown", phaseEnd = 99, s1 = 0, s2 = 0 }, 1, 100) == "KICKOFF  1  ·  0 - 0", "phase status countdown clamp")
ok(phaseStatus({ phase = "Goal", scorer = 1, s1 = 2, s2 = 1 }, 1, 0) == "GOAL  2 - 1  ·  YOUR TEAM", "phase status goal ours")
ok(phaseStatus({ phase = "Goal", scorer = 2, s1 = 2, s2 = 1 }, 1, 0) == "GOAL  2 - 1  ·  OTHER TEAM", "phase status goal theirs")
ok(phaseStatus({ phase = "Goal", scorer = 1, s1 = 2, s2 = 1, replay = true }, 1, 0) == "GOAL  2 - 1  ·  YOUR TEAM", "phase status goal lead before replay")
ok(phaseStatus({ phase = "Goal", scorer = 1, s1 = 2, s2 = 1, replay = true }, 1, 0, false) == "GOAL  2 - 1  ·  YOUR TEAM", "phase status goal lead replaying false")
ok(phaseStatus({ phase = "Goal", scorer = 1, s1 = 2, s2 = 1, replay = true }, 1, 0, true) == "REPLAY  2 - 1  ·  Stop Watching skips", "phase status replay")
ok(phaseStatus({ phase = "Goal", scorer = 2, s1 = 1, s2 = 2, replay = true }, 2, 0, true) == "REPLAY  2 - 1  ·  Stop Watching skips", "phase status replay team 2")
ok(phaseStatus({ phase = "Goal", scorer = 1, s1 = 2, s2 = 1, replay = true, skipped = true }, 1, 0, true) == "GOAL  2 - 1  ·  YOUR TEAM", "phase status replay skipped")
ok(phaseStatus({ phase = "Goal", scorer = 1, s1 = 2, s2 = 1 }, 1, 0, true) == "GOAL  2 - 1  ·  YOUR TEAM", "phase status replay off")
ok(phaseStatus({ phase = "End", s1 = 3, s2 = 1 }, 1, 0) == "FULL TIME  3 - 1", "phase status full time")
-- forfeit vote text
ok(forfeitText(nil) == "" and forfeitText({}) == "", "forfeit text empty")
ok(forfeitText({ votes = 1, needed = 2 }) == "FORFEIT VOTE  1/2  ·  leaving counts as a loss  ·  open the menu to vote", "forfeit text vote")
ok(forfeitText({ votes = 1, needed = 2, voted = true }) == "", "forfeit text voted")
ok(forfeitText({ votes = 0, needed = 2 }) == "" and forfeitText({ votes = 2, needed = 0 }) == "", "forfeit text bad counts")
-- map label from ClientState.arenaId / customMap
ok(mapLabel(nil, nil) == "" and mapLabel("", nil) == "", "map label empty")
ok(mapLabel("standard", nil) == "standard" and mapLabel("HOOPS", nil) == "hoops", "map label arena")
ok(mapLabel("standard", { pieces = {} }) == "custom", "map label custom")
ok(mapLabel(nil, nil, "standard") == "standard" and mapLabel("", nil, "HOOPS") == "hoops", "map label session map")
ok(mapLabel("standard", nil, "hoops") == "standard" and mapLabel(nil, nil, "") == "" and mapLabel(nil, nil, nil) == "", "map label session fallback")
ok(mapLabel(nil, { pieces = {} }, "hoops") == "custom", "map label custom session")
-- match tag: private, tournament, practice (ClientState.session.kind / state.practice)
ok(matchTag(nil, nil) == "" and matchTag("match", false) == "" and matchTag("freeplay", false) == "", "match tag none")
ok(matchTag("private", false) == "PRIVATE", "match tag private")
ok(matchTag("tournament", false) == "TOURNAMENT", "match tag tournament")
ok(matchTag("match", true) == "PRACTICE" and matchTag("private", true) == "PRACTICE", "match tag practice")
ok(matchTag("match", false, { ranked = true }) == "RANKED" and matchTag("match", true, { ranked = true }) == "PRACTICE", "match tag ranked")
ok(matchTag("match", false, { ranked = false }) == "" and matchTag("match", false, {}) == "", "match tag ranked off")
-- session state when auto play is off: replay, spectating, test drive, tutorial, freeplay, practice
ok(sessionState(nil, false) == "" and sessionState({}, false) == "", "session state none")
ok(sessionState({ kind = "match", phase = "match" }, false) == "", "session state normal match")
ok(sessionState({ kind = "match", replay = true }, false) == "REPLAY", "session state replay")
ok(sessionState({ kind = "match", spectating = true }, false) == "SPECTATING", "session state spectating")
ok(sessionState({ kind = "match", testDrive = true }, false) == "TEST DRIVE", "session state test drive")
ok(sessionState({ kind = "match", tutorial = true }, false) == "TUTORIAL", "session state tutorial")
ok(sessionState({ kind = "freeplay", tutorial = true }, false) == "TUTORIAL", "session state tutorial first")
ok(sessionState({ kind = "freeplay" }, false) == "FREEPLAY" and sessionState({ kind = "freeplay" }, true) == "FREEPLAY", "session state freeplay")
ok(sessionState({ kind = "match" }, true) == "PRACTICE", "session state practice")
ok(sessionState({ kind = "match", replay = true, spectating = true }, false) == "REPLAY", "session state replay first")
-- goal speed toast from the "goal" fx event (speed in m/s -> km/h)
ok(goalSpeedText(nil, 1, "soccar") == "" and goalSpeedText({}, 1, "soccar") == "", "goal speed empty")
ok(goalSpeedText({ team = 1, speed = 26.4 }, 1, "soccar") == "GOAL  95 km/h  ·  YOUR TEAM", "goal speed ours")
ok(goalSpeedText({ team = 2, speed = 26.4 }, 1, "soccar") == "GOAL  95 km/h  ·  OTHER TEAM", "goal speed theirs")
ok(goalSpeedText({ team = 1, speed = 10 }, 1, "soccar") == "GOAL  36 km/h  ·  YOUR TEAM", "goal speed rounds")
ok(goalSpeedText({ team = 1, speed = 26.4 }, 1, "hoops") == "BASKET!  ·  YOUR TEAM" and goalSpeedText({ team = 1, speed = 26.4 }, 1, "volleyball") == "POINT!  ·  YOUR TEAM", "goal word hoops volley")
ok(goalSpeedText({ team = 2, speed = 0 }, 1, "hoops") == "BASKET!  ·  OTHER TEAM", "goal word hoops other")
ok(goalSpeedText({ team = 1, slot = 3 }, 1, "volleyball", 3) == "POINT!  ·  YOU", "goal word volley you")
ok(goalSpeedText({ team = 1, slot = 2 }, 1, "hoops", 3, false, "Ana") == "BASKET!  ·  YOUR TEAM  ·  Ana", "goal word hoops scorer")
ok(goalSpeedText({}, 1, "hoops") == "BASKET!" and goalSpeedText({}, 1, "volleyball") == "POINT!", "goal word no team")
ok(goalSpeedText({ team = 1, speed = 0 }, 1, "soccar") == "" and goalSpeedText({ team = 1 }, 1, "soccar") == "", "goal speed zero")
ok(goalSpeedText({ speed = 20 }, 1, "soccar") == "GOAL  72 km/h", "goal speed no team")
ok(goalSpeedText({ team = 1, speed = 26.4, slot = 3 }, 1, "soccar", 3) == "GOAL  95 km/h  ·  YOU", "goal speed you")
ok(goalSpeedText({ team = 1, speed = 26.4, slot = 0 }, 1, "soccar", 3) == "GOAL  95 km/h  ·  YOUR TEAM", "goal speed slot zero")
ok(goalSpeedText({ team = 2, speed = 26.4, slot = 3 }, 1, "soccar", 3) == "GOAL  95 km/h  ·  OTHER TEAM", "goal speed you other team")
ok(goalSpeedText({ team = 1, speed = 26.4, slot = 3 }, 1, "soccar") == "GOAL  95 km/h  ·  YOUR TEAM", "goal speed you no slot")
ok(goalSpeedText({ team = 1, speed = 26.4, slot = 2 }, 1, "soccar", 3, false, "Ana") == "GOAL  95 km/h  ·  YOUR TEAM  ·  Ana", "goal speed scorer")
ok(goalSpeedText({ team = 1, speed = 26.4, slot = 3 }, 1, "soccar", 3, false, "Ana") == "GOAL  95 km/h  ·  YOU", "goal speed scorer you")
ok(goalSpeedText({ team = 2, speed = 26.4, slot = 0 }, 1, "soccar", 3, true, "Ana") == "GOAL  95 km/h  ·  OWN GOAL", "goal speed scorer own")
ok(goalSpeedText({ team = 1, speed = 26.4 }, 1, "soccar", 3, false, "") == "GOAL  95 km/h  ·  YOUR TEAM", "goal speed scorer empty")
ok(goalSpeedText({ team = 2, speed = 26.4, slot = 2 }, 1, "soccar", 3, false, "Ana", { title = "Champion", streak = 3 }) == "GOAL  95 km/h  ·  OTHER TEAM  ·  Ana  ·  Champion  ·  streak 3", "goal speed scorer title streak")
ok(goalSpeedText({ team = 2, speed = 26.4, slot = 2 }, 1, "soccar", 3, false, "Ana", { title = { text = "Champion" }, streak = 0 }) == "GOAL  95 km/h  ·  OTHER TEAM  ·  Ana  ·  Champion", "goal speed scorer title table")
ok(goalSpeedText({ team = 2, speed = 26.4, slot = 2 }, 1, "soccar", 3, false, "Ana", { title = "", streak = 2 }) == "GOAL  95 km/h  ·  OTHER TEAM  ·  Ana  ·  streak 2", "goal speed scorer streak only")
ok(goalSpeedText({ team = 2, speed = 26.4, slot = 2 }, 1, "soccar", 3, false, "Ana", { title = "", streak = 0 }) == "GOAL  95 km/h  ·  OTHER TEAM  ·  Ana", "goal speed scorer info empty")
ok(goalSpeedText({ team = 2, speed = 26.4, slot = 2 }, 1, "soccar", 3, false, "Ana", { streak = 2.9 }) == "GOAL  95 km/h  ·  OTHER TEAM  ·  Ana  ·  streak 2", "goal speed scorer streak floor")
ok(goalSpeedText({ team = 1, speed = 26.4, slot = 3 }, 1, "soccar", 3, false, "Ana", { title = "Champion", streak = 3 }) == "GOAL  95 km/h  ·  YOU", "goal speed scorer info you")
ok(goalSpeedText({ team = 2, speed = 26.4, slot = 0 }, 1, "soccar", 3, true, "Ana", { title = "Champion", streak = 3 }) == "GOAL  95 km/h  ·  OWN GOAL", "goal speed scorer info own")
ok(goalSpeedText({ team = 2, speed = 26.4, slot = 2 }, 1, "soccar", 3, false, "", { title = "Champion", streak = 3 }) == "GOAL  95 km/h  ·  OTHER TEAM", "goal speed scorer info no name")
-- save, notice and announce toasts from the game events
ok(saveText(true, true) == "SAVE  big block", "save text mine")
ok(saveText(false, true) == "SAVE  teammate", "save text teammate")
ok(saveText(false, false) == "SAVE  rival", "save text rival")
ok(noticeText("Server restart in 5 minutes", nil) == "NOTICE  Server restart in 5 minutes", "notice text")
ok(noticeText("Hat Trick", "badge") == "BADGE  Hat Trick", "notice text badge")
ok(noticeText("", nil) == "" and noticeText(nil, nil) == "", "notice text empty")
ok(announceText({ text = "Double XP weekend", name = "Admin" }) == "ANNOUNCE  Admin: Double XP weekend", "announce text name")
ok(announceText({ text = "Double XP weekend" }) == "ANNOUNCE  Double XP weekend", "announce text no name")
ok(announceText({ text = "" }) == "" and announceText(nil) == "" and announceText("x") == "", "announce text empty")
ok(goalSpeedText({ team = 2, speed = 26.4, slot = 0 }, 1, "soccar", 3, true) == "GOAL  95 km/h  ·  OWN GOAL", "goal speed own goal")
ok(goalSpeedText({ team = 1, speed = 26.4, slot = 3 }, 1, "soccar", 3, false) == "GOAL  95 km/h  ·  YOU", "goal speed own false")
ok(goalSpeedText({ team = 1, speed = 26.4 }, 1, "hoops", 3, true) == "BASKET!  ·  OWN GOAL", "goal word own hoops")
ok(cratePickText({ ok = true, kind = "item", id = "x" }) == "TOOLBOX  new item", "crate pick new item")
ok(cratePickText({ ok = true, kind = "item", id = "x", dupe = true }) == "TOOLBOX  duplicate", "crate pick duplicate")
ok(cratePickText({ ok = true, kind = "crate" }) == "TOOLBOX  crate", "crate pick crate")
ok(cratePickText({ ok = true, kind = "other" }) == "TOOLBOX  item", "crate pick other")
ok(cratePickText({ ok = false, kind = "item" }) == "" and cratePickText(nil) == "" and cratePickText("x") == "", "crate pick empty")
ok(youExtraText("Champion", true) == "  ·  Title Champion", "you extra title")
ok(youExtraText("", false) == "  ·  Not saved", "you extra not saved")
ok(youExtraText("Champion", false) == "  ·  Title Champion  ·  Not saved", "you extra both")
ok(youExtraText("Champion", true, true) == "  ·  Title Champion  ·  VIP +25% XP", "you extra vip")
ok(youExtraText("", true, true) == "  ·  VIP +25% XP", "you extra vip only")
ok(youExtraText("Champion", false, true) == "  ·  Title Champion  ·  Not saved  ·  VIP +25% XP", "you extra all")
ok(youExtraText("", true, false) == "" and youExtraText("", true, nil) == "", "you extra vip off")
ok(youExtraText(nil, nil) == "" and youExtraText("", true) == "" and youExtraText(nil, "x") == "", "you extra empty")
ok(joinGiftText("gift1", "Golden Ball") == "JOIN GIFT  Golden Ball", "join gift name")
ok(joinGiftText("gift1", "") == "JOIN GIFT  ready" and joinGiftText("gift1", nil) == "JOIN GIFT  ready", "join gift ready")
ok(joinGiftText(nil, "x") == "" and joinGiftText("", "x") == "" and joinGiftText(5, "x") == "", "join gift empty")
ok(lostStreakText(3, 120) == "STREAK LOST  3 wins  ·  restore 120", "lost streak price")
ok(lostStreakText(2, nil) == "STREAK LOST  2 wins" and lostStreakText(5, 0) == "STREAK LOST  5 wins", "lost streak no price")
ok(lostStreakText(1, 120) == "" and lostStreakText(0, 120) == "" and lostStreakText(nil, 120) == "" and lostStreakText("x", 120) == "", "lost streak small")
ok(ownedText({ a = true, b = true, c = false }, { car = "x", trail = "y" }) == "  ·  2 owned  ·  2 equipped", "owned both")
ok(ownedText({ a = true }, nil) == "  ·  1 owned" and ownedText(nil, { car = "x" }) == "  ·  1 equipped", "owned one side")
ok(ownedText(nil, nil) == "" and ownedText({}, {}) == "" and ownedText({ a = false }, { car = "" }) == "", "owned empty")
ok(starterHintText(false, false, nil, nil) == "TUTORIAL  not done yet" and starterHintText(nil, nil, nil, nil) == "TUTORIAL  not done yet", "starter tutorial")
ok(starterHintText(true, false, "gold", nil) == "TOOLBOX  first one waiting", "starter draw tier")
ok(starterHintText(true, false, nil, { normal = 2 }) == "TOOLBOX  first one waiting", "starter crates")
ok(starterHintText(true, false, nil, { normal = 0 }) == "" and starterHintText(true, true, "gold", { normal = 1 }) == "" and starterHintText(true, nil, nil, nil) == "", "starter none")
ok(doubleBoltsText(1, 120) == "DOUBLE BOLTS  ready  ·  120", "double bolts price")
ok(doubleBoltsText(2, nil) == "DOUBLE BOLTS  ready" and doubleBoltsText(1, 0) == "DOUBLE BOLTS  ready", "double bolts no price")
ok(doubleBoltsText(0, 120) == "" and doubleBoltsText(nil, 120) == "" and doubleBoltsText("x", 120) == "", "double bolts none")
ok(seasonEndText(1000, 500) == "Season ends in 8m", "season end minutes")
ok(seasonEndText(100000, 0) == "Season ends in 1d 3h", "season end days")
ok(seasonEndText(1000, 2000) == "Season ended" and seasonEndText(1000, 500, false) == "Season ended", "season ended")
ok(seasonEndText(nil, 500) == "" and seasonEndText(0, 500) == "" and seasonEndText("x", 500) == "", "season end empty")
ok(premiumPassText(false, true, 12) == "PREMIUM PASS  tier 12 rewards waiting", "premium pass hint")
ok(premiumPassText(nil, nil, 5) == "PREMIUM PASS  tier 5 rewards waiting", "premium pass defaults")
ok(premiumPassText(true, true, 12) == "" and premiumPassText(false, false, 12) == "" and premiumPassText(false, true, 0) == "" and premiumPassText(false, true, nil) == "", "premium pass none")
ok(gameSettingsText(nil) == "No game settings yet" and gameSettingsText("x") == "No game settings yet", "game settings empty")
local gs1 = gameSettingsText({ camMode = "ball", camZoom = 1.2, camSmooth = "high", attackSide = "right", mouseAim = true, rollToggle = true, stickRoll = false, jumpBoostButton = true, gfx = "low", lowEffects = true, reducedShake = true, goalFx = "mine", music = false, quickChat = false, actionPopups = false, trades = false, showHelp = false })
ok(gs1 == "Camera ball  ·  Zoom 1.2  ·  Smooth high  ·  Side right\nAim mouse  ·  Roll toggle  ·  Stick roll off  ·  Jump boost on\nEffects low  ·  Low fx on  ·  Shake reduced  ·  Goal fx mine  ·  Music off\nQuick chat off  ·  Popups off  ·  Trades off  ·  Help off\nAudio 100%  ·  Music 100%  ·  Goal 100%  ·  Pin 100%  ·  Match music on\nGoal flashes on  ·  Freeplay music off  ·  Lock stick off  ·  Air roll off  ·  Touch off", "game settings full")
ok(gameSettingsText({}) == "Camera auto  ·  Zoom 1.0  ·  Smooth normal  ·  Side left\nAim stick  ·  Roll hold  ·  Stick roll on  ·  Jump boost off\nEffects high  ·  Low fx off  ·  Shake on  ·  Goal fx all  ·  Music on\nQuick chat on  ·  Popups on  ·  Trades on  ·  Help on\nAudio 100%  ·  Music 100%  ·  Goal 100%  ·  Pin 100%  ·  Match music on\nGoal flashes on  ·  Freeplay music off  ·  Lock stick off  ·  Air roll off  ·  Touch off", "game settings defaults")
local gs3 = gameSettingsText({ volume = 0.5, musicVol = 0.25, goalVol = 0.75, pinVol = 0.1, matchMusic = false, goalFlashes = false, freeplayMusic = true, lockJoystick = true, rollButtonAir = true, touch = true })
ok(string.find(gs3, "Audio 50%  ·  Music 25%  ·  Goal 75%  ·  Pin 10%  ·  Match music off", 1, true) ~= nil, "game settings audio")
ok(string.find(gs3, "Goal flashes off  ·  Freeplay music on  ·  Lock stick on  ·  Air roll on  ·  Touch on", 1, true) ~= nil, "game settings extras")
local gs4 = gameSettingsText({ volume = 1.4, musicVol = -0.2, goalVol = 0.999, pinVol = 0 })
ok(string.find(gs4, "Audio 100%  ·  Music 0%  ·  Goal 100%  ·  Pin 0%  ·  Match music on", 1, true) ~= nil, "game settings audio clamp")
ok(string.find(gameSettingsText({ camZoom = 2.5 }), "Zoom 1.4", 1, true) ~= nil, "game settings zoom high")
ok(string.find(gameSettingsText({ camZoom = 0.2 }), "Zoom 0.8", 1, true) ~= nil, "game settings zoom low")
ok(freeplayText(nil, nil, nil) == "Not in freeplay" and freeplayText(false, true, true) == "Not in freeplay", "freeplay off")
ok(freeplayText(true, true, true) == "Freeplay  ·  Infinite boost  ·  Goals on  ·  No clock  ·  No score", "freeplay infinite")
ok(freeplayText(true, false, false) == "Freeplay  ·  Normal boost  ·  Goals off  ·  No clock  ·  No score", "freeplay normal")
ok(freeplayText(true, nil, nil) == "Freeplay  ·  Normal boost  ·  Goals on  ·  No clock  ·  No score", "freeplay defaults")
ok(interpText(0.085) == "85 ms" and interpText(0.16) == "160 ms" and interpText(0.0554) == "55 ms", "interp text")
ok(interpText(nil) == "-" and interpText(0) == "-" and interpText("x") == "-", "interp text empty")
ok(botSkillName("rookie") == "Easy" and botSkillName("allstar") == "Hard" and botSkillName("supersonic") == "Insane" and botSkillName("pro") == "Normal" and botSkillName(nil) == "Normal", "bot skill names")
ok(matchTag("private", false, { code = "ABC123", botFill = true, botSkill = "allstar" }) == "PRIVATE  ·  ABC123  ·  bots on  ·  Hard", "match tag private bots on")
ok(matchTag("private", false, { code = "ABC123", botFill = false }) == "PRIVATE  ·  ABC123  ·  bots off", "match tag private bots off")
ok(matchTag("private", false, {}) == "PRIVATE  ·  bots off", "match tag private empty")
ok(matchTag("private", false, nil) == "PRIVATE", "match tag private nil")
local flog = { { n = "powershot", t = 5 }, { n = "fliphit", t = 6 } }
ok(fxActHit(flog, "FLIP SHOT", 4) == true, "fx act hit powershot")
ok(fxActHit(flog, "PURPLE SHOT", 4) == true, "fx act hit fliphit")
ok(fxActHit(flog, "FLIP SHOT", 7) == false, "fx act hit before shot")
ok(fxActHit(flog, "AERIAL", 4) == false, "fx act hit other shot")
-- results screen next action (ResultsScreen.lua setButtons)
local nqA, nqArg, nqW = nextQueueAction({ kind = "private", canRematch = true }, { kind = "private" })
ok(nqA == "rematch" and nqArg == nil and nqW == "", "next queue private rematch")
nqA, nqArg, nqW = nextQueueAction({ kind = "private", canRematch = false }, { kind = "private" })
ok(nqA == "" and nqArg == nil and nqW == "WAITING FOR HOST", "next queue private wait host")
nqA, nqArg, nqW = nextQueueAction(nil, { kind = "private" })
ok(nqA == "" and nqW == "WAITING FOR HOST", "next queue private no results")
nqA, nqArg, nqW = nextQueueAction({ kind = "private", canRematch = true, partyFollower = true }, { kind = "private" })
ok(nqA == "rematch" and nqW == "", "next queue private before follower")
nqA, nqArg, nqW = nextQueueAction({ kind = "tournament" }, { kind = "tournament" })
ok(nqA == "" and nqArg == nil and nqW == "BACK TO BRACKET", "next queue tournament")
nqA, nqArg, nqW = nextQueueAction({ kind = "match", partyFollower = true }, { kind = "match" })
ok(nqA == "" and nqArg == nil and nqW == "WAITING FOR LEADER", "next queue party follower")
nqA, nqArg, nqW = nextQueueAction({ kind = "match", matchServer = true }, { kind = "match" })
ok(nqA == "nextMatch" and nqArg == nil and nqW == "", "next queue match server")
nqA, nqArg, nqW = nextQueueAction({ kind = "match", ranked = true, teamSize = 2 }, { kind = "match" })
ok(nqA == "playRanked" and nqArg == 2 and nqW == "", "next queue ranked")
nqA, nqArg, nqW = nextQueueAction({ kind = "match", ranked = true, mode = "mutators" }, { kind = "match" })
ok(nqA == "playRanked" and type(nqArg) == "table" and nqArg.mutators == true and #nqArg.sizes == 0, "next queue ranked mutators")
nqA, nqArg, nqW = nextQueueAction({ kind = "match", ranked = true }, { kind = "match", teamSize = 3 })
ok(nqA == "playRanked" and nqArg == 3, "next queue ranked session size")
nqA, nqArg, nqW = nextQueueAction({ kind = "match", mode = "hoops", teamSize = 2 }, { kind = "match" })
ok(nqA == "playPublic" and nqArg.mode == "hoops" and nqArg.size == 2 and nqW == "", "next queue public")
nqA, nqArg, nqW = nextQueueAction({ kind = "match", mode = "snowday", teamSize = 9 }, { kind = "match" })
ok(nqA == "playPublic" and nqArg.mode == "soccar" and nqArg.size == 3, "next queue public clamp")
nqA, nqArg, nqW = nextQueueAction(nil, { kind = "match", mode = "volleyball", teamSize = 2 })
ok(nqA == "playPublic" and nqArg.mode == "volleyball" and nqArg.size == 2, "next queue no results fallback")
nqA, nqArg, nqW = nextQueueAction({ kind = "match", mode = "volleyball" }, { kind = "match", mode = "hoops", teamSize = 1 })
ok(nqA == "playPublic" and nqArg.mode == "volleyball" and nqArg.size == 1, "next queue results mode first")
nqA, nqArg, nqW = nextQueueAction({}, { kind = "match", mode = "hoops", teamSize = 2 })
ok(nqA == "playPublic" and nqArg.mode == "hoops" and nqArg.size == 2, "next queue session fallback")
nqA, nqArg, nqW = nextQueueAction({ kind = "match", ranked = true, teamSize = 2, matchServer = true }, { kind = "match" })
ok(nqA == "nextMatch", "next queue match server before ranked")
-- volleyball net: ball-only wall at x = 0 up to 8.225 m, ball radius 1.5 m
ok(math.abs(volleyClearY() - 9.975) < 1e-6, "volley clear height")
ok(volleyCrosses(nil, 1) == false and volleyCrosses({}, 1) == false, "volley crosses empty")
ok(volleyCrosses({ { x = -3, y = 2 }, { x = -1, y = 4 }, { x = 1, y = 5 } }, 1) == false, "volley crosses low blocked")
ok(volleyCrosses({ { x = -3, y = 8 }, { x = -1, y = 11 }, { x = 1, y = 12 } }, 1) == true, "volley crosses high")
ok(volleyCrosses({ { x = 3, y = 8 }, { x = 5, y = 9 } }, 1) == false, "volley crosses low other side")
ok(volleyCrosses({ { x = -3, y = 10 }, { x = -5, y = 11 } }, -1) == true, "volley crosses team 2")
local vgb = { x1 = 5.624, x2 = 20.969, y1 = -3.4, y2 = 0.21 }
local vlx, vly, vls = volleyLob(-5, 3, 1, vgb, 16)
ok(vls == true and vlx > -5 and vly > 10, "volley lob scores")
local vlx2, vly2, vls2 = volleyLob(5, 3, -1, { x1 = -20.79, x2 = -6.05 }, 16)
ok(vls2 == true and vlx2 > 0 and vlx2 < 5 and vly2 > 10, "volley lob team 2")
local vlx3, vly3 = volleyLob(0, 8, 1, vgb, 16)
ok(vlx3 == 1 and vly3 == 15.5, "volley lob at net fallback")
local vlx4, vly4, vls4 = volleyLob(-5, 3, 1, vgb, 12)
ok(vls4 == true, "volley lob slow hit")
local vlx5, vly5, vls5 = volleyLob(-5, 3, 1, vgb, 20)
ok(vls5 == true, "volley lob fast hit")
local vmx0, vmy0 = modeAim("volleyball", vgb, 6.62, 1.2, 1)
ok(vmx0 == 1 and vmy0 == 15.5, "mode aim volley over net")
local vmx1, vmy1 = modeAim("volleyball", { x1 = -20.79, x2 = -6.05, y1 = -3.4, y2 = 0.21 }, -6.62, 1.2, -1)
ok(vmx1 == -1 and vmy1 == 15.5, "mode aim volley over net team 2")
ok(modeAim("volleyball", vgb, 6.62, 1.2) == (5.624 + 20.969) / 2, "mode aim volley floor still")
-- arena bounds from ArenaProfile extent (UU) or studs
local ab1 = arenaBounds({ extent = { minX = -3328, maxX = 3328, top = 2688 }, goalLine = 2560 })
ok(math.abs(ab1.minX + 24.6) < 1e-6 and math.abs(ab1.maxX - 24.6) < 1e-6 and math.abs(ab1.top - 25.88) < 1e-6, "arena bounds standard")
local ab2 = arenaBounds({ extent = { minX = -3082.64, maxX = 3082.19, top = 2603.5 } })
ok(math.abs(ab2.minX + 29.33) < 0.01 and math.abs(ab2.maxX - 29.32) < 0.01 and ab2.top > 25, "arena bounds hoops")
local ab3 = arenaBounds({ extent = { minX = -3389.07, maxX = 3379.93, top = 2756.6 } })
ok(ab3.minX < -32 and ab3.maxX > 32 and ab3.top > 26, "arena bounds volley")
local ab4 = arenaBounds(nil)
ok(ab4.minX == -24.5 and ab4.maxX == 24.5 and ab4.top == 12, "arena bounds nil")
local ab5 = arenaBounds({ studs = { extent = { minX = -105.4, maxX = 105.4, top = 85.1 } } })
ok(math.abs(ab5.minX + 31.78) < 0.05 and ab5.top > 25, "arena bounds studs")
-- mutator reach: ball and car scale
ok(mutReach(nil) == 1, "mut reach nil")
ok(mutReach({}) == 1, "mut reach default")
ok(mutReach({ ballScale = 1.5, vehicleScale = 1 }) == 1.25, "mut reach big ball")
ok(mutReach({ ballScale = 0.5, vehicleScale = 0.5 }) == 0.6, "mut reach small clamp")
ok(mutReach({ ballScale = 3, vehicleScale = 3 }) == 2, "mut reach big clamp")
-- network jitter and lead: ClientState.jitterWindow spread, ping + jitter lead
local jw = {}
for i = 1, 11 do
	jw[i] = { at = i * 0.05, v = 0.050 }
end
ok(pingJitter(jw) == nil, "jitter needs 12 samples")
jw[12] = { at = 0.6, v = 0.068 }
ok(pingJitter(jw) == 18, "jitter spread ms")
ok(pingJitter(nil) == nil and pingJitter({}) == nil, "jitter nil")
local jw2 = {}
for i = 1, 12 do
	jw2[i] = { at = i * 0.05, v = 0.05 + (i % 2) * 0.004 }
end
ok(pingJitter(jw2) == 4, "jitter small spread")
ok(pingJitter({ { v = "x" }, { v = "y" } }) == nil, "jitter bad values")
ok(math.abs(netLead(0, 0) - 0.05) < 1e-9, "net lead base")
ok(math.abs(netLead(100, 0) - 0.10) < 1e-9, "net lead ping 100")
ok(math.abs(netLead(400, 0) - 0.20) < 1e-9, "net lead ping clamp")
ok(math.abs(netLead(100, 80) - 0.14) < 1e-9, "net lead ping and jitter")
ok(math.abs(netLead(100, 400) - 0.18) < 1e-9, "net lead jitter clamp")
ok(math.abs(netLead(nil, nil) - 0.05) < 1e-9, "net lead nil")
-- game net RTT warning (ClientHUD.lua: netLive and MAX_RTT 0.3 < netRtt)
ok(netWarnMs(nil, 0.5) == nil and netWarnMs(false, 0.5) == nil, "net warn not live")
ok(netWarnMs(true, 0.3) == nil and netWarnMs(true, 0.29) == nil, "net warn under limit")
ok(netWarnMs(true, 0.32) == 320, "net warn over limit")
ok(netWarnMs(true, 0.3001) == 300, "net warn rounds ms")
ok(netWarnMs(true, nil) == nil and netWarnMs(true, "x") == nil, "net warn bad rtt")
ok(pingText(42, nil, nil) == "42 ms", "ping text normal")
ok(pingText(nil, nil, nil) == "-", "ping text none")
ok(pingText(42, true, 0.32) == "320 ms  ·  Too high to play", "ping text too high")
ok(pingText(nil, true, 0.32) == "320 ms  ·  Too high to play", "ping text too high no ping")
ok(pingText(42, true, 0.2) == "42 ms", "ping text live ok")
-- boost speed cap along the boost direction (Vehicle.lua tickBoost)
ok(math.abs(boostAlong(22, 0, 1, 0, 0, 0) - 22) < 1e-9, "boost along forward no stick")
ok(math.abs(boostAlong(22, 0, 1, 0, 1, 0) - 22) < 1e-9, "boost along forward stick")
ok(math.abs(boostAlong(0, 22, 1, 0, 0, 1) - 17.6) < 1e-9, "boost along stick up")
ok(math.abs(boostAlong(22, 0, 0, 1, 0, 0) - 0) < 1e-9, "boost along sideways")
ok(math.abs(boostAlong(22, 0, 1, 0, -1, 0) + 13.2) < 1e-9, "boost along stick back")
ok(math.abs(boostAlong(22, 0, 2, 0, 0, 0) - 22) < 1e-9, "boost along forward scaled")
ok(math.abs(boostAlong(15, 15, 1, 0, 0, 0) - 15) < 1e-9, "boost along diagonal")
ok(boostAlong(nil, nil, nil, nil, nil, nil) == 0, "boost along nil")
-- boost reserve scales with the mutator tank size (Vehicle.lua maxBoostScale)
ok(boostReserve(nil, 10) == 30 and boostReserve({}, 10) == 30, "boost reserve default")
ok(boostReserve({ maxBoostScale = 1 }, 3) == 10, "boost reserve near ball")
ok(boostReserve({ maxBoostScale = 0.5 }, 10) == 15, "boost reserve small tank")
ok(boostReserve({ maxBoostScale = 2 }, 10) == 60, "boost reserve big tank")
ok(boostReserve({ maxBoostScale = 0.5 }, 3) == 5, "boost reserve small tank near")
ok(boostReserve({ maxBoostScale = -1 }, 10) == 30, "boost reserve infinite tank")
ok(boostReserve({ maxBoostScale = 9 }, 10) == 120, "boost reserve clamp high")
ok(boostReserve({ maxBoostScale = 0.01 }, 10) == 7.5, "boost reserve clamp low")
-- shot trainer game acts (ActionPredict.lua fx events)
ok(#fxActNames("AERIAL") == 1 and fxActNames("AERIAL")[1] == "aerial", "fx act names aerial")
ok(#fxActNames("FLIP SHOT") == 3 and fxActNames("FLIP SHOT")[1] == "fliphit" and fxActNames("FLIP SHOT")[3] == "critical", "fx act names flip")
ok(#fxActNames("STALL TO GOLD") == 3 and #fxActNames("STALL TO PURPLE") == 4, "fx act names stall shots")
ok(#fxActNames("DASH") == 0 and #fxActNames(nil) == 0, "fx act names none")
local fl = { { n = "aerial", t = 10 }, { n = "fliphit", t = 12 } }
ok(fxActHit(fl, "AERIAL", 9) == true, "fx act hit aerial")
ok(fxActHit(fl, "AERIAL", 11) == false, "fx act hit aerial too early")
ok(fxActHit(fl, "FLIP SHOT", 11) == true, "fx act hit flip")
ok(fxActHit(fl, "GOLD SHOT", 12) == true, "fx act hit gold at start")
ok(fxActHit(fl, "DASH", 0) == false, "fx act hit dash none")
ok(fxActHit(nil, "AERIAL", 0) == false, "fx act hit nil log")
ok(fxActHit({ { n = "powershot", t = 5 } }, "WHITE SHOT", 4) == true, "fx act hit powershot")
ok(fxActHit({ { n = "aerial", t = 5 } }, "PURPLE SHOT", 4) == true, "fx act hit purple aerial")
ok(fxActHit({ { n = "critical", t = 5 } }, "FLIP SHOT", 4) == true, "fx act hit critical")
ok(fxActHit({ { n = "critical", t = 5 } }, "AERIAL", 4) == false, "fx act hit critical not aerial")
ok(fxActHit({ { n = "critical", t = 5 } }, "STALL TO GOLD", 4) == true, "fx act hit stall gold critical")
-- coach hit line from the "hit" fx event (approach speed in m/s)
ok(hitText(nil, nil) == "" and hitText(0, 0) == "", "hit text empty")
ok(hitText(5, 37.6) == "  |  hits 5  top 38 m/s", "hit text rounds")
ok(hitText(1, 8.2) == "  |  hits 1  top 8 m/s", "hit text low")
ok(hitText(3, nil) == "  |  hits 3  top 0 m/s", "hit text no top")
ok(Stats.ballTopText(3, 27.4) == "  |  ball top 27 m/s", "ball top text")
ok(Stats.ballTopText(1, 8.4) == "  |  ball top 8 m/s", "ball top text at 8")
ok(Stats.ballTopText(2, 7.6) == "", "ball top text under 8")
ok(Stats.ballTopText(0, 27) == "", "ball top text no hits")
ok(Stats.ballTopText(nil, 27) == "" and Stats.ballTopText(1, nil) == "", "ball top text nil input")
ok(hitText(5, 37.6) .. Stats.ballTopText(5, 27.4) == "  |  hits 5  top 38 m/s  |  ball top 27 m/s", "coach hits with ball top")
ok(hitText(0, 12) .. Stats.ballTopText(0, 27) == "", "coach hits with ball top no hits")
-- stall reset from counters or the game flip reset event, counted once
local sr1, sf1 = stallReset(true, nil, nil, nil, 10)
ok(sr1 == true and sf1 == 0, "stall reset counter")
local sr2, sf2 = stallReset(false, 10.0, nil, nil, 10)
ok(sr2 == true and sf2 == 10.0, "stall reset fx")
local sr3, sf3 = stallReset(true, 10.0, nil, 10.0, 10.02)
ok(sr3 == false and sf3 == 10.0, "stall reset dedupe fx after counter")
local sr4, sf4 = stallReset(true, 10.0, 10.0, 10.0, 10.02)
ok(sr4 == false and sf4 == 10.0, "stall reset dedupe counter after fx")
local sr5, sf5 = stallReset(false, 10.0, 10.0, 10.0, 10.3)
ok(sr5 == false and sf5 == 10.0, "stall reset same fx not fresh")
local sr6, sf6 = stallReset(false, 10.5, 10.0, 10.0, 10.5)
ok(sr6 == true and sf6 == 10.5, "stall reset new fx later")
local sr7, sf7 = stallReset(false, nil, nil, nil, 10)
ok(sr7 == false and sf7 == 0, "stall reset none")
local sr8, sf8 = stallReset(true, nil, nil, 10.0, 10.1)
ok(sr8 == false and sf8 == 0, "stall reset window")
-- aerial jump lead by ball height (never less than the old 0.72 s)
local aj1 = aerialJumpLead({ x = 0, y = 4.2 }, 0, 0.9, 1, 1)
ok(aj1 == 0.72, "aerial lead low keeps 0.72")
local aj2 = aerialJumpLead({ x = 0, y = 10 }, 0, 0.9, 1, 1)
ok(aj2 and math.abs(aj2 - 0.77) < 0.01, "aerial lead mid")
local aj3 = aerialJumpLead({ x = 0, y = 20 }, 0, 0.9, 1, 1)
ok(aj3 and math.abs(aj3 - 1.253) < 0.01, "aerial lead high")
ok(aj3 > aj2 and aj2 > aj1, "aerial lead grows with height")
ok(aerialJumpLead({ x = 13, y = 10 }, 0, 0.9, 1, 1) == nil, "aerial lead too far")
ok(aerialJumpLead({ x = 13, y = 10 }, 0, 0.9, 1, 1.5) ~= nil, "aerial lead big reach")
ok(aerialJumpLead({ x = 0, y = 26 }, 0, 0.9, 1, 1) == nil, "aerial lead too high")
ok(aerialJumpLead(nil, 0, 0.9, 1, 1) == nil, "aerial lead nil")
local aj4 = aerialJumpLead({ x = 0, y = 1.0 }, 0, 0.9, 1, 1)
ok(aj4 == 0.72, "aerial lead low ball")
ok(aerialJumpLead({ x = 8, y = 4.2 }, 0, 0.9, 1, 1) == 0.72, "aerial lead low near")
ok(aerialJumpLead({ x = 9, y = 4.2 }, 0, 0.9, 1, 1) == nil, "aerial lead low far")
ok(aerialJumpLead({ x = 0, y = 12 }, 0, 0.9, 1, 1) > 0.72, "aerial lead 12 m earlier")
-- medpace car speed (hoops, volleyball) widens the sideways aerial limit
ok(aerialJumpLead({ x = 13, y = 10 }, 0, 0.9, 1, 1, 14.5) == nil, "aerial lead standard speed limit")
ok(aerialJumpLead({ x = 13, y = 10 }, 0, 0.9, 1, 1, 17.25) ~= nil, "aerial lead medpace speed limit")
ok(aerialJumpLead({ x = 13, y = 10 }, 0, 0.9, 1, 1) == nil, "aerial lead default speed limit")
-- boost power mutator (boostStrengthScale) scales the aerial jump lead
local ajb1 = aerialJumpLead({ x = 0, y = 12 }, 0, 0.9, 1, 1, 14.5, 1)
local ajb2 = aerialJumpLead({ x = 0, y = 12 }, 0, 0.9, 1, 1, 14.5, 2)
local ajb05 = aerialJumpLead({ x = 0, y = 12 }, 0, 0.9, 1, 1, 14.5, 0.5)
ok(ajb1 and ajb2 and ajb05, "aerial lead boost reachable")
ok(ajb2 < ajb1 and ajb05 > ajb1, "aerial lead scales with boost power")
ok(math.abs(ajb2 - 0.661) < 0.003, "aerial lead boost power 2")
ok(math.abs(ajb05 - 1.217) < 0.003, "aerial lead boost power 0.5")
ok(aerialJumpLead({ x = 0, y = 12 }, 0, 0.9, 1, 1, 14.5, nil) == ajb1, "aerial lead nil boost default")
ok(aerialJumpLead({ x = 0, y = 4.2 }, 0, 0.9, 1, 1, 14.5, 2) == 0.72, "aerial lead low ball floor with boost")
-- plan search: bounds.speed (carSpeed) moves the reach estimate
local spA = { { x = 0, y = 6.5, vy = 0, t = 0.2 }, { x = 0, y = 6.5, vy = 0, t = 0.3 }, { x = 0, y = 6.5, vy = 0, t = 0.5 } }
local spStd = searchPlan(spA, 0, 0.9, 0, 12.8, nil, false, nil, 0, 0, true, 0, { minX = -24.5, maxX = 24.5, top = 12, speed = 14.5 })
local spMed = searchPlan(spA, 0, 0.9, 0, 12.8, nil, false, nil, 0, 0, true, 0, { minX = -24.5, maxX = 24.5, top = 12, speed = 17.25 })
ok(spStd == nil, "search plan standard misses the far aerial")
ok(spMed ~= nil and spMed.aerial == true and spMed.p.t == 0.5, "search plan medpace reaches the far aerial")
local spDef = searchPlan(spA, 0, 0.9, 0, 12.8, nil, false, nil, 0, 0, true, 0, nil)
ok(spDef == nil, "search plan default speed misses")
local spG = { { x = 0, y = 2.0, vy = 0, t = 0.2 }, { x = 0, y = 2.0, vy = 0, t = 0.3 }, { x = 0, y = 2.0, vy = 0, t = 0.5 } }
local spGStd = searchPlan(spG, 7, 0.9, 0, 12.8, nil, false, nil, 0, 0, true, 0, { minX = -24.5, maxX = 24.5, top = 12, speed = 14.5 })
local spGMed = searchPlan(spG, 7, 0.9, 0, 12.8, nil, false, nil, 0, 0, true, 0, { minX = -24.5, maxX = 24.5, top = 12, speed = 17.25 })
ok(spGStd == nil and spGMed ~= nil and spGMed.aerial == false, "search plan medpace reaches the far ground ball")
-- match notes: match server
local mn4 = matchNotes({ matchServer = true })
ok(#mn4 == 1 and mn4[1].text == "MATCH SERVER  next match" and mn4[1].good == true, "match notes match server")
local pfp = progressFromProfile({ level = 5, stats = { winStreak = 4, lostStreak = 1, matches = 30 } })
ok(pfp.winStreak == 4 and pfp.lostStreak == 1 and pfp.matches == 30, "progress from profile stats")
local pfp2 = progressFromProfile({ level = 5 })
ok(pfp2.winStreak == 0 and pfp2.lostStreak == 0 and pfp2.matches == 0, "progress from profile no stats")
local pfp3 = progressFromProfile({ level = 5, stats = { matches = 50, wins = 31, goals = 140, assists = 55, saves = 30, shots = 260 } })
ok(pfp3.wins == 31 and pfp3.goals == 140 and pfp3.assists == 55 and pfp3.saves == 30 and pfp3.shots == 260, "progress from profile full stats")
local pfp4 = progressFromProfile({ stats = { wins = "x", goals = 12 } })
ok(pfp4.wins == 0 and pfp4.goals == 12 and pfp4.shots == 0, "progress from profile bad stats")

-- claim ready text
ok(claimReadyText(nil) == "", "claim ready nil")
ok(claimReadyText({}) == "", "claim ready empty")
ok(claimReadyText({ daily = { list = { { done = true, claimed = true }, { done = false } } } }) == "", "claim ready none")
ok(claimReadyText({ daily = { list = { { done = true }, { done = false } } } }) == "CHALLENGE READY TO CLAIM", "claim ready one")
ok(claimReadyText({ daily = { list = { { done = true }, { done = true, claimed = true } } }, weekly = { list = { { done = true }, { done = true } } } }) == "3 CHALLENGES READY TO CLAIM", "claim ready three")

-- queue wait stats
ok(queueWaitKey("soccar", 2, "casual") == "soccar:2:casual", "wait key casual")
ok(queueWaitKey("soccar", 3, "ranked") == "soccar:3:ranked", "wait key ranked")
ok(queueWaitKey("hoops", 3, "casual") == "hoops:2:casual", "wait key hoops clamps size")
ok(queueWaitKey("snowday", 3, "casual") == "soccar:3:casual", "wait key retired mode")
local w0 = queueWaitAdd(nil, "soccar:2:casual", 30)
ok(w0["soccar:2:casual"].n == 1 and w0["soccar:2:casual"].t == 30, "wait add first")
local w1 = queueWaitAdd(w0, "soccar:2:casual", 60)
ok(w1["soccar:2:casual"].n == 2 and w1["soccar:2:casual"].t == 90, "wait add second")
ok(w0["soccar:2:casual"].n == 1, "wait add does not mutate input")
local w2 = queueWaitAdd(w1, "soccar:2:casual", 0)
ok(w2["soccar:2:casual"].n == 2 and w2["soccar:2:casual"].t == 90, "wait add ignores zero")
local w3 = queueWaitAdd(w1, "", 10)
ok(w3["soccar:2:casual"].n == 2, "wait add ignores empty key")
ok(queueWaitText(nil, "soccar", 2, "casual") == "", "wait text nil")
ok(queueWaitText(w1, "soccar", 2, "casual") == "Avg wait 0:45 (2)", "wait text average")
ok(queueWaitText(w1, "hoops", 2, "casual") == "", "wait text other queue")
ok(queueWaitText({ ["soccar:2:casual"] = { n = 0, t = 0 } }, "soccar", 2, "casual") == "", "wait text zero")
local ql1 = queueStatusLine(nil, 0, { c2_soccar = 12 }, "soccar", 2, "casual", w1)
ok(ql1 == "Not in queue  ·  SOCCAR 2V2  ·  12 playing  ·  Avg wait 0:45 (2)\nClassic 1v1, 2v2 or 3v3. Push the ball into their goal.", "queue line idle wait")
local ql2 = queueStatusLine({ waited = 10, state = "search", mode = "soccar", size = 2, here = 3, botFillAfter = 20 }, 2, nil, "soccar", 2, "casual", w1)
ok(ql2 == "SOCCAR 2V2  ·  0:12  ·  3 waiting on this server  ·  starts in 8s  ·  Avg wait 0:45 (2)", "queue line search wait")
local ql3 = queueStatusLine(nil, 0, nil, "hoops", 2, "casual", nil)
ok(ql3 == queueStatusText(nil, 0, nil, "hoops", 2, "casual"), "queue line no wait")
-- party wait prefix when Auto Queue waits for the party leader
ok(partyWaitLine(false, 3) == "" and partyWaitLine(nil, 3) == "", "party wait off")
ok(partyWaitLine(true, 3) == "PARTY OF 3  ·  waiting for leader  ·  ", "party wait of 3")
ok(partyWaitLine(true, 1) == "PARTY  ·  waiting for leader  ·  ", "party wait of 1")
ok(partyWaitLine(true, nil) == "PARTY  ·  waiting for leader  ·  ", "party wait nil size")
ok(partyWaitLine(true, 3, "Ana, Bob") == "PARTY OF 3 (Ana, Bob)  ·  waiting for leader  ·  ", "party wait names")
ok(partyWaitLine(true, 1, "Ana") == "PARTY (Ana)  ·  waiting for leader  ·  ", "party wait one name")
ok(partyWaitLine(true, 2, "") == "PARTY OF 2  ·  waiting for leader  ·  ", "party wait no names")
ok(partyNames({ members = { { name = "Ana" }, { name = "Bob" }, { name = "Cy" }, { name = "Dee" }, { name = "Eve" } } }) == "Ana, Bob, Cy, Dee", "party names cap")
ok(partyNames({ members = { { name = "Ana" }, {}, { name = "" }, { name = "Bob" } } }) == "Ana, Bob", "party names skip")
ok(partyNames(nil) == "" and partyNames({}) == "" and partyNames({ members = "x" }) == "", "party names empty")

-- session copy text and recent sessions
ok(sessionCopyText(nil, 4) == "No session saved yet", "session copy nil")
local sc1 = sessionCopyText({ w = 3, l = 1, stalls = 5, bestChain = 2, goals = 2, saves = 3, shots = 8, shotList = { ["FLIP SHOT"] = 3, ["DASH"] = 1 }, xp = 240, coins = 90, passXp = 120, mvps = 2, mins = 14 }, 4)
ok(sc1 == "W 3  L 1  ·  stalls 5 (best chain x2)  goals 2  saves 3  shots 8  |  14 min\nXP +240  Bolts +90  Pass XP +120  MVP x2\nFLIP SHOT x3, DASH x1\nSessions saved: 4", "session copy full")
local sc2 = sessionCopyText({ w = 0, l = 0, mins = 3 }, 0)
ok(sc2 == "W 0  L 0  ·  stalls 0 (best chain x0)  goals 0  saves 0  shots 0  |  3 min", "session copy bare")
ok(sessionsText(nil) == "No sessions yet" and sessionsText({}) == "No sessions yet", "sessions text empty")
local sl1 = sessionsText({ { w = 1, l = 0, mins = 5, xp = 100, at = 0 }, { w = 3, l = 1, mins = 14, xp = 240, at = 0 } })
ok(sl1:find("W 3  L 1  ·  14 min  ·  XP +240", 1, true) ~= nil, "sessions text newest first")
ok(sl1:find("W 1  L 0  ·  5 min  ·  XP +100", 1, true) ~= nil, "sessions text older")
ok(sl1:find("\n", 1, true) ~= nil, "sessions text two lines")
ok(sl1:find("?  W", 1, true) == nil, "sessions text has a time")
ok(sessionsText({ { w = 2, l = 0, mins = 7, xp = 50 } }):find("?  W 2  L 0", 1, true) == 1, "sessions text no time")
ok(sessionsText({ "bad", { w = 1, l = 1, mins = 1, xp = 0, at = 0 } }):find("W 1  L 1", 1, true) ~= nil, "sessions text skips bad")
local slKick = sessionsText({ { w = 2, l = 1, mins = 9, xp = 30, at = 0, kickW = 3, kickL = 1 }, { w = 1, l = 0, mins = 4, xp = 10, at = 0 } })
ok(slKick:find("XP +30  ·  kickoffs 3/4", 1, true) ~= nil, "sessions text kickoffs")
local _, slKickN = string.gsub(slKick, "kickoffs", "")
ok(slKickN == 1, "sessions text kickoffs only when played")
local slAs = sessionsText({ { w = 2, l = 0, mins = 8, xp = 40, at = 0, kickW = 1, kickL = 0, assists = 2 } })
ok(slAs:find("kickoffs 1/1  ·  assists 2", 1, true) ~= nil, "sessions text assists")
ok(sessionsText({ { w = 1, l = 0, mins = 3, xp = 5, at = 0 } }):find("assists", 1, true) == nil, "sessions text no assists")
local slLand = sessionsText({ { w = 2, l = 0, mins = 8, xp = 40, at = 0, assists = 1, land = 5, down = 2, tilts = 1 } })
ok(slLand:find("assists 1  ·  landings 2/5  ·  tilts 1", 1, true) ~= nil, "sessions text landings and tilts")
local slLandNo = sessionsText({ { w = 1, l = 0, mins = 3, xp = 5, at = 0 } })
ok(slLandNo:find("landings", 1, true) == nil and slLandNo:find("tilts", 1, true) == nil, "sessions text no landings or tilts")

-- kickoff dropdown description
ok(Stats.kickAutoDesc(nil, "Auto") == "Auto uses the Kickoff Lab best rate. Or force one kickoff.", "kick auto desc empty")
local kdD = Stats.kickData(nil)
kdD = Stats.kickRecord(kdD, "FAKE", true)
kdD = Stats.kickRecord(kdD, "FAKE", true)
kdD = Stats.kickRecord(kdD, "FAKE", true)
kdD = Stats.kickRecord(kdD, "FAKE", false)
ok(Stats.kickAutoDesc(kdD, "Auto") == "Auto uses fake (75% in 4 kickoffs). Or force one kickoff.", "kick auto desc best")
ok(Stats.kickAutoDesc(kdD, "GOLD") == "Forced gold. Set Kickoff to Auto to use the best rate.", "kick auto desc forced")
local kdOnlySimple = Stats.kickRecord(Stats.kickData(nil), "SIMPLE", true)
ok(Stats.kickAutoDesc(kdOnlySimple, "Auto") == "Auto uses the Kickoff Lab best rate. Or force one kickoff.", "kick auto desc simple")
ok(Stats.kickAutoDesc(kdOnlySimple, "Auto"):find("simple", 1, true) == nil, "kick auto desc hides simple")

-- boost lab
ok(Stats.boostText(nil):find("No touches yet", 1, true) ~= nil, "boost text empty")
local bd = Stats.boostData(nil)
for i = 1, 9 do bd = Stats.boostRecord(bd, 60) end
bd = Stats.boostRecord(bd, 35)
bd = Stats.boostRecord(bd, 5)
bd = Stats.boostRecord(bd, 0)
local bt = Stats.boostText(bd)
ok(bd.n == 12 and bd.keep == 10 and bd.empty == 2, "boost record counts")
ok(bt == "touches 12  ·  kept 30% 10 (83%)  ·  empty 2\ngood reserve, keep it", "boost text good")
local bdE = Stats.boostData(nil)
for i = 1, 4 do bdE = Stats.boostRecord(bdE, 0) end
ok(Stats.boostText(bdE):find("you arrive empty a lot", 1, true) ~= nil, "boost text empty hint")
local bdL = Stats.boostData(nil)
bdL = Stats.boostRecord(bdL, 40)
for i = 1, 3 do bdL = Stats.boostRecord(bdL, 20) end
ok(Stats.boostText(bdL):find("keep a third of boost after each touch", 1, true) ~= nil, "boost text low keep hint")
ok(Stats.boostRecord(bdL, nil).n == 4, "boost record nil boost")

-- tilt guard
ok(Stats.tiltPause(3, true) == true and Stats.tiltPause(2, true) == false, "tilt pause losses")
ok(Stats.tiltPause(5, false) == false and Stats.tiltPause(5, nil) == false, "tilt pause off")
ok(Stats.tiltPause("3", true) == true and Stats.tiltPause(nil, true) == false, "tilt pause numbers")
ok(Stats.tiltText(600) == "TILT GUARD  queue paused 10:00", "tilt text 10 min")
ok(Stats.tiltText(59.6) == "TILT GUARD  queue paused 1:00", "tilt text rounds")
ok(Stats.tiltText(-5) == "TILT GUARD  queue paused 0:00", "tilt text negative")
ok(Stats.tiltStatus(600) == "TILT PAUSE 10:00", "tilt status 10 min")
ok(Stats.tiltStatus(59.6) == "TILT PAUSE 1:00", "tilt status rounds")
ok(Stats.tiltStatus(nil) == "TILT PAUSE 0:00" and Stats.tiltStatus(-5) == "TILT PAUSE 0:00", "tilt status zero")
ok(Stats.tiltClock(600) == "10:00" and Stats.tiltClock(59.6) == "1:00", "tilt clock text")
ok(Stats.tiltClock(nil) == "0:00" and Stats.tiltClock(-5) == "0:00", "tilt clock zero")
ok(Stats.queueTilt("Not in queue", 0) == "Not in queue", "queue tilt none")
ok(Stats.queueTilt("Not in queue", 599.6) == "Not in queue  ·  TILT PAUSE 10:00", "queue tilt paused")
ok(Stats.queueTilt(nil, 90) == "  ·  TILT PAUSE 1:30", "queue tilt nil text")
ok(Stats.autoQueueText(3, 5, true) == "AUTO QUEUE 3/5", "auto queue text progress")
ok(Stats.autoQueueText(7, 5, true) == "AUTO QUEUE 5/5", "auto queue text clamps")
ok(Stats.autoQueueText(2, 0, true) == "" and Stats.autoQueueText(2, 5, false) == "", "auto queue text off")
ok(Stats.autoQueueText(nil, 2, true) == "AUTO QUEUE 0/2", "auto queue text nil count")
ok(Stats.autoQueueText(5, 5, true, true) == "AUTO QUEUE 5/5  ·  DONE", "auto queue text done")
ok(Stats.autoQueueText(3, 5, true, false) == "AUTO QUEUE 3/5", "auto queue text not done")
ok(Stats.autoQueueText(5, 5, false, true) == "", "auto queue text done off")
ok(Stats.tiltCopy(true, 3, 599.6, 2) == "TILT  guard on  loss run 3  paused 10:00  tilts 2", "tilt copy paused")
ok(Stats.tiltCopy(false, 0, 0, 0) == "TILT  guard off  loss run 0  paused 0:00  tilts 0", "tilt copy off")
ok(Stats.tiltCopy(nil, -2, -5, -1) == "TILT  guard off  loss run 0  paused 0:00  tilts 0", "tilt copy clamps")
ok(Stats.tiltCopy(true, 3, 599.6, 2, 5) == "TILT  guard on  loss run 3  paused 10:00  tilts 2  ·  total 5", "tilt copy total")
ok(Stats.tiltCopy(true, 3, 599.6, 2, 0) == "TILT  guard on  loss run 3  paused 10:00  tilts 2", "tilt copy total zero")
ok(Stats.tiltDesc(true, 0, 0) == "Pauses Auto Queue for 10 minutes after 3 losses in a row.", "tilt desc idle")
ok(Stats.tiltDesc(false, 2, 0) == "Pauses Auto Queue for 10 minutes after 3 losses in a row. Off now.", "tilt desc off")
ok(Stats.tiltDesc(nil, -1, -5) == "Pauses Auto Queue for 10 minutes after 3 losses in a row. Off now.", "tilt desc off clamps")
ok(Stats.tiltDesc(true, 2, 0) == "Pauses Auto Queue for 10 minutes after 3 losses in a row. Losses in a row: 2.", "tilt desc run")
ok(Stats.tiltDesc(true, 3, 599.6) == "Queue paused 10:00. Losses in a row: 3.", "tilt desc paused")
ok(Stats.tiltDesc(true, 0, 0, 5) == "Pauses Auto Queue for 10 minutes after 3 losses in a row. Pauses so far: 5.", "tilt desc total")
ok(Stats.tiltDesc(true, 3, 599.6, 2) == "Queue paused 10:00. Losses in a row: 3. Pauses so far: 2.", "tilt desc paused total")
ok(Stats.tiltDesc(false, 2, 0, 5) == "Pauses Auto Queue for 10 minutes after 3 losses in a row. Off now. Pauses so far: 5.", "tilt desc off total")
-- auto queue connection guard (pure)
local gBad, gEv = Stats.queueGuard(260, nil, false)
ok(gBad == true and gEv == "paused", "queue guard ping high pauses")
gBad, gEv = Stats.queueGuard(40, 95, false)
ok(gBad == true and gEv == "paused", "queue guard jitter high pauses")
gBad, gEv = Stats.queueGuard(250, 90, false)
ok(gBad == false and gEv == "", "queue guard pause boundary")
gBad, gEv = Stats.queueGuard(nil, nil, false)
ok(gBad == false and gEv == "", "queue guard no data ok")
gBad, gEv = Stats.queueGuard(200, nil, true)
ok(gBad == true and gEv == "", "queue guard hysteresis holds")
gBad, gEv = Stats.queueGuard(180, 60, true)
ok(gBad == false and gEv == "resumed", "queue guard resumes on clean line")
gBad, gEv = Stats.queueGuard(180, 61, true)
ok(gBad == true and gEv == "", "queue guard stays paused on jitter")
gBad, gEv = Stats.queueGuard(400, 10, true)
ok(gBad == true and gEv == "", "queue guard stays paused on bad ping")
gBad, gEv = Stats.queueGuard(181, 30, true)
ok(gBad == true and gEv == "", "queue guard stays paused above resume ping")
gBad, gEv = Stats.queueGuard(nil, nil, true)
ok(gBad == false and gEv == "resumed", "queue guard nil data resumes")
gBad, gEv = Stats.queueGuard("999", "0", false)
ok(gBad == true and gEv == "paused", "queue guard string numbers")
ok(Stats.rankedGuard(200, nil, true) == true and Stats.rankedGuard(180, nil, true) == false, "ranked guard ping")
ok(Stats.rankedGuard(40, 61, true) == true and Stats.rankedGuard(40, 60, true) == false, "ranked guard jitter")
ok(Stats.rankedGuard(400, 200, false) == false and Stats.rankedGuard(400, 200, nil) == false, "ranked guard casual off")
ok(Stats.rankedGuard(nil, nil, true) == false and Stats.rankedGuard(nil, 61, true) == true, "ranked guard nil ping")
ok(Stats.rankedGuard("999", nil, true) == true, "ranked guard string ping")
ok(Stats.dailyText(3, 1, 5, 0) == "W 3  ·  L 1  ·  Goals 5", "daily text plain")
ok(Stats.dailyText(3, 1, 5, 2) == "W 3  ·  L 1  ·  Goals 5  ·  Tilts 2", "daily text tilts")
ok(Stats.dailyText(nil, nil, nil, nil) == "W 0  ·  L 0  ·  Goals 0", "daily text defaults")
ok(Stats.sessionLive(nil, 0) == "W 0  L 0  ·  goals 0  ·  saves 0  ·  0 min", "session live empty")
ok(Stats.sessionLive({ w = 2, l = 1, goals = 3, saves = 2, stalls = 4, land = 5, down = 4, tilts = 1 }, 12) == "W 2  L 1  ·  goals 3  ·  saves 2  ·  stalls 4  ·  landings 4/5  ·  tilts 1  ·  12 min", "session live full")
ok(Stats.sessionLive({ w = 1, l = 0, goals = 2 }, 5) == "W 1  L 0  ·  goals 2  ·  saves 0  ·  5 min", "session live skips zero extras")
ok(Stats.sessionLive({ w = 2, l = 1, goals = 3, saves = 2, kickW = 4, kickL = 2, assists = 1, stalls = 1 }, 10) == "W 2  L 1  ·  goals 3  ·  saves 2  ·  kickoffs 4/6  ·  assists 1  ·  stalls 1  ·  10 min", "session live kickoffs assists")
ok(Stats.sessionLive({ w = 1, l = 0, kickW = 0, kickL = 0, assists = 0 }, 3) == "W 1  L 0  ·  goals 0  ·  saves 0  ·  3 min", "session live zero kickoffs")
ok(Stats.sessionLive({ w = 1, l = 0, goals = 2, mvps = 1, tilts = 1 }, 8) == "W 1  L 0  ·  goals 2  ·  saves 0  ·  tilts 1  ·  mvps 1  ·  8 min", "session live mvps")
ok(Stats.sessionLive({ w = 1, l = 0, stalls = 3, bestChain = 2 }, 5) == "W 1  L 0  ·  goals 0  ·  saves 0  ·  stalls 3  ·  best chain x2  ·  5 min", "session live best chain")
ok(Stats.setupLine(nil) == "profile SAFE  rank SAFE  brain off  humanizer off  kickoff AUTO  autoQueue off  groundOnly off  defenseOnly off", "setup line defaults")
ok(Stats.setupLine({ profile = "Aggro", rankPreset = "Apex II", aiBrain = true, humanizer = true, kickoff = "Gold", autoQueue = true, groundOnly = true, defenseOnly = true }) == "profile AGGRO  rank APEX II  brain on  humanizer on  kickoff GOLD  autoQueue on  groundOnly on  defenseOnly on", "setup line custom")

-- coach tips
ok(Stats.coachTip(nil, nil) == "run to the ball sooner", "coach tip nil")
ok(Stats.coachTip({ touches = 6 }, nil) == "keep this preset", "coach tip default")
ok(Stats.coachTip({ outOfPos = 5 }, nil) == "stay nearer your goal", "coach tip out of pos")
ok(Stats.coachTip({ aerials = 3, aerialHits = 1 }, nil) == "skip aerials, play ground", "coach tip aerials")
ok(Stats.coachTip({ touches = 6, aerials = 3, aerialHits = 2 }, nil) == "keep this preset", "coach tip aerials ok")
ok(Stats.coachTip({ stalls = 2, bestChain = 2 }, nil) == "nice stall chain, keep it", "coach tip stall chain")
ok(Stats.coachTip({ stalls = 1, bestChain = 1 }, nil) == "chain the stall: hold jump ~0.2 s then LT", "coach tip stall chain low")
ok(Stats.coachTip({ stalls = 2, bestChain = 1, offCenter = 2 }, nil) == "realign with a small boost before the next stall", "coach tip off center")
ok(Stats.coachTip({ shots = 6, goals = 0 }, nil) == "try the Shot Trainer: pick one shot and repeat it", "coach tip shots no goals")
ok(Stats.coachTip({ shots = 4, goals = 1 }, nil) == "shots are landing, keep mixing flip and gold", "coach tip shots goals")
ok(Stats.coachTip({ touches = 2 }, nil) == "run to the ball sooner", "coach tip few touches")
ok(Stats.coachTip({ touches = 6, boost = 70 }, nil) == "save boost for shots", "coach tip boost")
ok(Stats.coachTip({ touches = 6, empty = 2 }, nil) == "you arrived empty, keep 30% boost for the run back", "coach tip empty")
ok(Stats.coachTip({ touches = 6, concededEmpty = 2 }, nil) == "you conceded on an empty tank, keep 30% to get back", "coach tip empty tank concessions")
ok(Stats.coachTip({ touches = 6, concededEmpty = 1 }, nil) == "keep this preset", "coach tip empty tank one falls through")
ok(Stats.coachTip({ touches = 6, empty = 2, concededEmpty = 2 }, nil) == "you arrived empty, keep 30% boost for the run back", "coach tip empty arrivals keep priority")
ok(Stats.coachTip({ touches = 6, land = 3, down = 1 }, nil) == "land on your wheels, flip back after the hit", "coach tip landing")
ok(Stats.coachTip({ touches = 6, land = 3, down = 2 }, nil) == "keep this preset", "coach tip landing ok")
ok(Stats.coachTip({ touches = 6, bumps = 3 }, nil) == "keep space from the rival, you got bumped", "coach tip bumps")
ok(Stats.coachTip({ touches = 6 }, { w = 1, l = 4 }) == "try another kickoff, you lose the kickoff often", "coach tip kickoffs")
ok(Stats.coachTip({ touches = 6 }, { w = 3, l = 1 }) == "keep this preset", "coach tip kickoffs ok")
ok(Stats.coachTip({ touches = 6, goals = 2 }, nil) == "nice goals, keep going", "coach tip goals")
ok(Stats.coachTip({ touches = 6, goals = 2 }, nil, 3) == "3 losses in a row, take a short break", "coach tip loss run")
ok(Stats.coachTip({ outOfPos = 5 }, nil, 4) == "3 losses in a row, take a short break", "coach tip loss run first")
ok(Stats.coachTip({ touches = 6, goals = 2 }, nil, 2) == "nice goals, keep going", "coach tip loss run short")

-- autonomous agent: observe, decide, act, learn
local agPol = {}
ok(Stats.agentVal(agPol, "tilt", "tilt_on") == 0.5, "agent val prior")
ok(Stats.agentVal(nil, "tilt", "tilt_on") == 0.5, "agent val nil pol")
ok(Stats.agentVal({ tilt = { safe = { n = 1, s = 1 } } }, "tilt", "safe") == 0.75, "agent val one win")
ok(Stats.agentVal({ tilt = { safe = { n = 1, s = 0 } } }, "tilt", "safe") == 0.25, "agent val one loss")
ok(Stats.agentVal({ tilt = { safe = { n = 2, s = 1 } } }, "tilt", "safe") == 0.5, "agent val win loss")
ok(#Stats.agentActs("ping") == 2 and Stats.agentActs("ping")[1] == "hold", "agent acts ping")
ok(#Stats.agentActs("tilt") == 3 and Stats.agentActs("tilt")[1] == "tilt_on", "agent acts tilt")
ok(Stats.agentActs("weak")[1] == "train_shot" and Stats.agentActs("slump")[1] == "safe", "agent acts weak slump")
ok(Stats.agentActs("hot")[1] == "aggro" and #Stats.agentActs("steady") == 1 and Stats.agentActs("steady")[1] == "keep", "agent acts hot steady")
ok(Stats.agentActs("nope")[1] == "keep", "agent acts unknown")
ok(Stats.agentPick(agPol, "tilt", 0.9, { "tilt_on", "safe", "keep" }) == "tilt_on", "agent pick default first")
ok(Stats.agentPick({ tilt = { safe = { n = 1, s = 1 } } }, "tilt", 0.9, { "tilt_on", "safe", "keep" }) == "safe", "agent pick learned best")
ok(Stats.agentPick({ tilt = { safe = { n = 1, s = 1 }, keep = { n = 1, s = 1 } } }, "tilt", 0.9, { "tilt_on", "safe", "keep" }) == "safe", "agent pick tie keeps first")
ok(Stats.agentPick(agPol, "steady", 0.01, { "keep" }) == "keep", "agent pick single act")
ok(Stats.agentPick(agPol, "ping", 0.01, { "hold", "keep" }) == "hold", "agent pick explore low")
ok(Stats.agentPick(agPol, "ping", 0.24, { "hold", "keep" }) == "keep", "agent pick explore high")
ok(Stats.agentPick(agPol, "tilt", 0.10, { "tilt_on", "safe", "keep" }) == "safe", "agent pick explore middle")
local o1, w1 = Stats.agentObserve({ ping = 300, jitter = 20 })
ok(o1 == "ping" and w1 == "ping 300 ms", "agent observe ping")
local o2, w2 = Stats.agentObserve({ ping = 40, jitter = 120 })
ok(o2 == "ping" and w2 == "jitter 120 ms", "agent observe jitter")
local o3, w3 = Stats.agentObserve({ ping = 40, lossRun = 3 })
ok(o3 == "tilt" and w3 == "3 losses in a row", "agent observe tilt")
local o4, w4 = Stats.agentObserve({ ping = 40, weakShot = "FLIP SHOT", weakHits = 1, weakTries = 6 })
ok(o4 == "weak" and w4 == "FLIP SHOT 1/6", "agent observe weak shot")
local o5, w5 = Stats.agentObserve({ ping = 40, slump = true, slumpWhy = "form 1W 3L" })
ok(o5 == "slump" and w5 == "form 1W 3L", "agent observe slump")
local o6, w6 = Stats.agentObserve({ ping = 40, slump = true })
ok(o6 == "slump" and w6 == "form is down", "agent observe slump no why")
local o7, w7 = Stats.agentObserve({ ping = 40, winStreak = 2 })
ok(o7 == "hot" and w7 == "win streak 2", "agent observe hot")
local o8, w8 = Stats.agentObserve({})
ok(o8 == "steady" and w8 == "all normal", "agent observe steady")
local wn, wh, wa = Stats.agentWeakShot({ ["FLIP SHOT"] = { a = 6, h = 1 }, ["GOLD SHOT"] = { a = 5, h = 4 }, ["DASH"] = { a = 3, h = 0 } })
ok(wn == "FLIP SHOT" and wh == 1 and wa == 6, "agent weak shot pick")
local wn2 = Stats.agentWeakShot({ ["FLIP SHOT"] = { a = 5, h = 4 } })
ok(wn2 == nil, "agent weak shot none when strong")
local wn3 = Stats.agentWeakShot(nil)
ok(wn3 == nil, "agent weak shot nil")
ok(Stats.agentActText("hold") == "pause queue 2:00" and Stats.agentActText("tilt_on") == "Tilt Guard on, queue paused 10:00", "agent act text ping tilt")
ok(Stats.agentActText("safe") == "profile Safe" and Stats.agentActText("defense") == "profile Defense" and Stats.agentActText("aggro") == "profile Aggro", "agent act text profiles")
ok(Stats.agentActText("auto_on") == "Auto Queue on" and Stats.agentActText("train_shot") == "Shot Trainer on" and Stats.agentActText("keep") == "keep setup" and Stats.agentActText("zzz") == "keep setup", "agent act text rest")
ok(Stats.agentLine(false, nil) == "Agent: OFF  ·  turn on in Toggles", "agent line off")
ok(Stats.agentLine(false, { n = 3, wins = 2 }) == "Agent: OFF  ·  decisions 3  ·  wins 2 (67%)  ·  turn on in Toggles", "agent line off memory")
ok(Stats.agentLine(true, nil) == "Agent: ON  ·  watching  ·  no decisions yet", "agent line on watching")
ok(Stats.agentLine(true, { n = 2, wins = 1, last = { act = "safe", ctx = "slump", why = "form 1W 3L", res = "W" } }) == "Agent: ON  ·  last: profile Safe  ·  why: form 1W 3L  ·  W  ·  decisions 2  ·  wins 1 (50%)", "agent line on last")
ok(Stats.queueAgent("Not in queue", 0) == "Not in queue" and Stats.queueAgent("Q", -3) == "Q", "queue agent none")
ok(Stats.queueAgent("Not in queue", 119.6) == "Not in queue  ·  AGENT HOLD 2:00", "queue agent hold")
-- learning: credit pending decision and update memory
Stats.data = { agent = { v = 1, pol = {}, hist = {}, n = 0, wins = 0, pending = { act = "safe", ctx = "slump", why = "form 1W 3L" }, last = { act = "safe", ctx = "slump", why = "form 1W 3L" } } }
ok(Stats.agentCredit(1) == "W", "agent credit win res")
local ag1 = Stats.data.agent
ok(ag1.pol.slump.safe.n == 1 and ag1.pol.slump.safe.s == 1 and ag1.n == 1 and ag1.wins == 1, "agent credit win memory")
ok(ag1.pending == nil and ag1.last.res == "W" and #ag1.hist == 1 and ag1.hist[1].act == "safe" and ag1.hist[1].res == "W", "agent credit win hist")
ok(Stats.agentVal(ag1.pol, "slump", "safe") == 0.75, "agent credit raises value")
ok(Stats.agentCredit(1) == nil, "agent credit no pending")
Stats.data.agent.pending = { act = "safe", ctx = "slump", why = "form 1W 3L" }
ok(Stats.agentCredit(0) == "L", "agent credit loss res")
local ag2 = Stats.data.agent
ok(ag2.pol.slump.safe.n == 2 and ag2.pol.slump.safe.s == 1 and ag2.n == 2 and ag2.wins == 1, "agent credit loss memory")
ok(Stats.agentVal(ag2.pol, "slump", "safe") == 0.5, "agent credit loss value")
Stats.data.agent.pending = { act = "safe", ctx = "slump", why = "x" }
ok(Stats.agentCredit(0.5) == "W", "agent credit draw counts win")
Stats.data.agent.pending = { act = "safe", ctx = "slump", why = "x" }
Stats.agentCredit(1)
ok(#Stats.data.agent.hist == 4, "agent credit hist grows")
for i = 1, 10 do
	Stats.data.agent.pending = { act = "safe", ctx = "slump", why = "x" }
	Stats.agentCredit(0)
end
ok(#Stats.data.agent.hist == 8, "agent credit hist cap")
ok(Stats.agentCredit(1) == nil, "agent credit no agent data")
Stats.data = {}
ok(Stats.agentCredit(1) == nil, "agent credit nil data")
-- agent tick end to end: observe, decide, act, release
CONFIG.agent = true
Stats.data = { agent = { v = 1, pol = {}, hist = {}, n = 0, wins = 0 }, matches = {}, total = { m = 0, w = 0, streak = 0 } }
state.lastPing = 400
state.lastJitter = 0
state.lossRun = 0
state.agentAt = 0
state.agentCtx = nil
state.agentDecideAt = 0
state.agentHoldUntil = 0
state.agentHoldPing = false
state.tiltOn = false
state.tiltUntil = 0
Stats.agentTick(1000, 0.9)
ok(Stats.data.agent.last ~= nil and Stats.data.agent.last.act == "hold", "agent tick ping holds")
ok((state.agentHoldUntil or 0) == 1120, "agent tick hold window")
local holdLine = Stats.queueAgent("QUEUE", state.agentHoldUntil - 1000)
ok(holdLine == "QUEUE  ·  AGENT HOLD 2:00", "agent hold queue text")
state.lastPing = 40
Stats.agentTick(1001, 0.9)
ok(state.agentCtx == "ping", "agent tick throttled 2s")
Stats.agentTick(1006, 0.9)
ok(state.agentCtx == "steady" and state.agentHoldUntil == 0, "agent tick releases hold on good ping")
ok(Stats.data.agent.last.act == "keep", "agent tick steady keeps setup")
Stats.agentTick(1010, 0.9)
ok(Stats.data.agent.last.act == "keep", "agent tick re-decide cooldown")
Stats.agentCredit(1)
ok(Stats.data.agent.pol.steady.keep.n == 1, "agent tick pending credited")
state.lossRun = 3
state.agentCtx = nil
state.agentDecideAt = 0
state.agentAt = 0
Stats.agentTick(2000, 0.9)
ok(state.tiltUntil == 2600 and state.tiltOn == true and CONFIG.tiltGuard == true, "agent tick tilt pauses")
ok(Stats.data.agent.pol.tilt == nil, "agent tilt pending not yet credited")
ok(Stats.data.agent.last.ctx == "tilt", "agent tilt last ctx")
CONFIG.agent = true
CONFIG.shot = "FLIP SHOT"
CONFIG.shotTrainer = false
CONFIG.training = true
state.lossRun = 0
state.tiltOn = false
state.tiltUntil = 0
state.agentCtx = nil
state.agentDecideAt = 0
state.agentAt = 0
Stats.data.shots = { ["GOLD SHOT"] = { a = 6, h = 1, best = 0 } }
Stats.data.agent.pol = {}
Stats.agentTick(3000, 0.9)
ok(Stats.data.agent.last.ctx == "weak" and Stats.data.agent.last.act == "train_shot", "agent tick weak trains")
ok(CONFIG.shotTrainer == true and CONFIG.training == false and CONFIG.shot == "GOLD SHOT", "agent tick trains weak shot")
CONFIG.agent = false
state.agentHoldUntil = 5000
state.agentCtx = "ping"
Stats.agentTick(3002, 0.9)
ok(state.agentHoldUntil == 0 and state.agentCtx == nil, "agent off clears state")

-- season rollover recap
Stats.data.seasonNow = nil
Stats.data.lastSeason = nil
Stats.data.seasons = nil
ok(Stats.seasonRoll({ passId = "s7", passTier = 8, level = 12, seasonEndsAt = 1000 }) == nil, "season roll first snapshot")
ok(Stats.seasonRoll({ passId = "s7", passTier = 20, level = 14, seasonEndsAt = 1000 }) == nil, "season roll same id")
local rec = Stats.seasonRoll({ passId = "s8", passTier = 1, level = 14, seasonEndsAt = 2000 })
ok(type(rec) == "table" and rec.id == "s7" and rec.tier == 20 and rec.level == 14, "season roll recap values")
ok(Stats.data.lastSeason == rec, "season roll lastSeason")
ok(type(Stats.data.seasons) == "table" and #Stats.data.seasons == 1, "season roll list")
ok(Stats.seasonRecapLine(rec) == "level 14  ·  pass tier 20", "season recap line")
ok(Stats.seasonRecapLine({ level = 0, tier = 0, premium = true }) == "pass tier 0  ·  premium pass", "season recap premium")
ok(Stats.seasonRecapLine(nil) == "", "season recap nil")
ok(Stats.seasonRoll(nil) == nil, "season roll nil profile")
for i = 1, 6 do
	Stats.seasonRoll({ passId = "x" .. i, passTier = i, level = 1, seasonEndsAt = 3000 + i })
end
ok(#Stats.data.seasons == 5, "season roll keeps last 5")

-- starter badges (v5.8.0)
local sbNil = progressFromProfile(nil)
ok(sbNil.joined == false and sbNil.tutorialDone == false and sbNil.openedToolbox == false, "starter progress nil flags")
ok(Stats.starterBadgeText(sbNil) == "", "starter text nil profile")
local sbListNil = Stats.starterBadgeList(sbNil)
ok(#sbListNil == 6 and sbListNil[1].name == "Welcome" and sbListNil[1].done == false, "starter list nil")
ok(sbListNil[6].name == "Toolbox Opener" and sbListNil[6].done == false, "starter list order")
local sbJoined = progressFromProfile({})
ok(sbJoined.joined == true and sbJoined.tutorialDone == false and sbJoined.openedToolbox == false, "starter progress joined")
ok(Stats.starterBadgeText(sbJoined) == "STARTER BADGES  Welcome done  ·  Tutorial Graduate 0/1  ·  First Goal 0/1  ·  First Win 0/1  ·  First Save 0/1  ·  Toolbox Opener 0/1", "starter text joined")
local sbFull = progressFromProfile({ tutorialDone = true, openedToolbox = true, stats = { goals = 2, wins = 1, saves = 1 } })
local sbListFull = Stats.starterBadgeList(sbFull)
local sbAllDone = true
for i = 1, #sbListFull do
	if sbListFull[i].done ~= true then
		sbAllDone = false
	end
end
ok(sbAllDone, "starter list all done")
local sbTextFull = Stats.starterBadgeText(sbFull)
ok(sbTextFull:find("Welcome done", 1, true) ~= nil and sbTextFull:find("Tutorial Graduate done", 1, true) ~= nil, "starter text tutorial done")
ok(sbTextFull:find("First Goal done", 1, true) ~= nil and sbTextFull:find("First Win done", 1, true) ~= nil and sbTextFull:find("First Save done", 1, true) ~= nil, "starter text stats done")
ok(sbTextFull:find("Toolbox Opener done", 1, true) ~= nil, "starter text toolbox done")
local sbPartial = progressFromProfile({ tutorialDone = true, stats = { goals = 1 } })
local sbListPart = Stats.starterBadgeList(sbPartial)
ok(sbListPart[1].done == true and sbListPart[2].done == true and sbListPart[3].done == true and sbListPart[4].done == false and sbListPart[5].done == false and sbListPart[6].done == false, "starter list partial")
ok(Stats.starterBadgeList(nil)[1].done == false, "starter list nil input")
ok(progressReport(sbFull, nil, nil, nil):find("STARTER BADGES  Welcome done", 1, true) ~= nil, "progress report starter line")
ok(progressReport(sbJoined, nil, nil, nil):find("STARTER BADGES", 1, true) ~= nil, "progress report joined starter line")
ok(progressReport(nil, nil, nil, nil):find("STARTER BADGES", 1, true) == nil, "progress report no starter line")
ok(progressReport(sbJoined, nil, nil, nil, 2):find("RANK BADGES  Nitro Rank done  ·  Velocity Rank done  ·  Overdrive Rank 0/1  ·  Hyperdrive Rank 0/1", 1, true) ~= nil, "progress report rank badges line")
ok(progressReport(sbJoined, nil, nil, nil):find("RANK BADGES", 1, true) == nil, "progress report rank badges omitted")

-- rank badge tracker (v5.8.0)
ok(Stats.rankBadgeTier(nil) == 0 and Stats.rankBadgeTier("") == 0 and Stats.rankBadgeTier("-") == 0, "rank badge tier empty")
ok(Stats.rankBadgeTier("3/5") == 0, "rank badge tier placement")
ok(Stats.rankBadgeTier("Nitro II") == 1 and Stats.rankBadgeTier("nitro") == 1, "rank badge tier nitro")
ok(Stats.rankBadgeTier("Velocity III") == 2 and Stats.rankBadgeTier("Overdrive I") == 3, "rank badge tier velocity overdrive")
ok(Stats.rankBadgeTier("Hyperdrive II") == 4 and Stats.rankBadgeTier("Apex III") == 4 and Stats.rankBadgeTier("Rush Legend") == 4, "rank badge tier top")
ok(Stats.rankBadgeTier("Unranked") == 0, "rank badge tier unranked")
ok(Stats.rankBadgeLevel(nil, nil) == 0, "rank badge level nil")
ok(Stats.rankBadgeLevel({}, {}) == 0, "rank badge level empty")
ok(Stats.rankBadgeLevel({ ["1"] = "Nitro II" }, nil) == 1, "rank badge level nitro profile")
ok(Stats.rankBadgeLevel({ ["2"] = "Velocity 3/5" }, nil) == 2, "rank badge level velocity placement")
ok(Stats.rankBadgeLevel({ ["2"] = "3/5" }, nil) == 0, "rank badge level pure placement")
ok(Stats.rankBadgeLevel({ ["1"] = "Hyperdrive III" }, nil) == 4, "rank badge level hyperdrive profile")
ok(Stats.rankBadgeLevel({ ["3"] = "Apex II" }, nil) == 4, "rank badge level apex profile")
ok(Stats.rankBadgeLevel({ ["m"] = { label = "Overdrive II" } }, nil) == 3, "rank badge level table entry")
ok(Stats.rankBadgeLevel(nil, { { r = "Overdrive I" } }) == 3, "rank badge level history")
ok(Stats.rankBadgeLevel({ ["1"] = "Nitro I" }, { { r = "Hyperdrive II" } }) == 4, "rank badge level history beats profile")
ok(Stats.rankBadgeLevel(nil, { { r = "-" }, "x" }) == 0, "rank badge level junk history")
ok(#Stats.newRankBadges(0, 0) == 0 and #Stats.newRankBadges(3, 3) == 0 and #Stats.newRankBadges(nil, nil) == 0, "new rank badges none")
local nb2 = Stats.newRankBadges(0, 2)
ok(#nb2 == 2 and nb2[1] == "Nitro Rank" and nb2[2] == "Velocity Rank", "new rank badges 0 to 2")
local nb3 = Stats.newRankBadges(1, 4)
ok(#nb3 == 3 and nb3[1] == "Velocity Rank" and nb3[2] == "Overdrive Rank" and nb3[3] == "Hyperdrive Rank", "new rank badges 1 to 4")
ok(#Stats.newRankBadges(2, 1) == 0, "new rank badges down")
ok(#Stats.newRankBadges(0, 9) == 4, "new rank badges cap")
ok(Stats.rankBadgeText(nil) == "RANK BADGES  Nitro Rank 0/1  ·  Velocity Rank 0/1  ·  Overdrive Rank 0/1  ·  Hyperdrive Rank 0/1", "rank badge text nil")
ok(Stats.rankBadgeText(2) == "RANK BADGES  Nitro Rank done  ·  Velocity Rank done  ·  Overdrive Rank 0/1  ·  Hyperdrive Rank 0/1", "rank badge text 2")
ok(Stats.rankBadgeText(4) == "RANK BADGES  Nitro Rank done  ·  Velocity Rank done  ·  Overdrive Rank done  ·  Hyperdrive Rank done", "rank badge text 4")
ok(Stats.rankBadgeText(9) == Stats.rankBadgeText(4), "rank badge text cap")
Stats.data.rankBadge = 3
Stats.reset()
ok(Stats.data.rankBadge == nil, "rank badge reset")

-- overtime record (v5.8.0)
local otW, otL, otD = Stats.otRecord(nil)
ok(otW == 0 and otL == 0 and otD == 0, "ot record nil")
otW, otL, otD = Stats.otRecord({ { w = 1, ot = 1 }, { w = 0, ot = 1 }, { d = 1, ot = true }, { w = 1, ot = 1 }, { w = 1 }, "x", { ot = 1 } })
ok(otW == 2 and otL == 1 and otD == 1, "ot record mixed")
ok(Stats.otText(nil) == "" and Stats.otText({ { w = 1 } }) == "", "ot text empty")
ok(Stats.otText({ { w = 1, ot = 1 } }) == "OVERTIME  1W 0L  ·  1 game", "ot text one game")
ok(Stats.otText({ { w = 1, ot = 1 }, { w = 0, ot = 1 }, { w = 1, ot = 1 } }) == "OVERTIME  2W 1L  ·  3 games", "ot text three games")
ok(Stats.otText({ { w = 1, ot = 1 }, { w = 0, ot = 1 }, { d = 1, ot = 1 } }) == "OVERTIME  1W 1L 1D  ·  3 games", "ot text draw")

-- loader SHA-256: vectors and the real script
ok(sha256("") == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", "sha256 empty")
ok(sha256("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "sha256 abc")
local payload = [====[
__PAYLOAD__]====]
ok(sha256(payload) == "__EXPECTED__", "sha256 script matches loader pin")
print("FUNC OK " .. checks .. " checks")
"""


LOADER_TEST = r"""local realPrint = print
local BODY = [====[
__PAYLOAD__]====]
local warnings, prints = {}, {}
local loaded, ran = nil, false
game = { HttpGet = function(self, url) return BODY end }
warn = function(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring(select(i, ...)) end warnings[#warnings + 1] = table.concat(t, " ") end
print = function(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring(select(i, ...)) end prints[#prints + 1] = table.concat(t, " ") end
loadstring = function(src, name) loaded = src; return function() ran = true end end
local function runLoader()
__LOADER__
end
runLoader()
if "__MODE__" == "good" then
	realPrint("LOADER " .. tostring(loaded == BODY and ran and #warnings == 0 and #prints == 1 and prints[1]:find("hash ok", 1, true) ~= nil))
else
	realPrint("LOADER " .. tostring(loaded == nil and not ran and #warnings == 1 and #prints == 0 and warnings[1]:find("hash check failed", 1, true) ~= nil))
end
"""


def run_luau(luau, body):
    fd, path = tempfile.mkstemp(suffix=".luau")
    os.close(fd)
    try:
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(body)
        res = subprocess.run([luau, path], capture_output=True, text=True, timeout=60)
        return res.returncode, ((res.stdout or "") + (res.stderr or "")).strip()
    finally:
        try:
            os.remove(path)
        except OSError:
            pass


def main():
    luau = find_luau()
    if not luau:
        print("FAIL: luau.exe not found (set LUAU_BIN)")
        return 1
    script = open(os.path.join(ROOT, "sidestrike.luau"), encoding="utf-8").read()
    loader = open(os.path.join(ROOT, "loader.luau"), encoding="utf-8").read()
    payload = open(os.path.join(ROOT, "sidestrike.luau"), "rb").read().decode("utf-8")
    expected = hashlib.sha256(payload.encode("utf-8")).hexdigest()
    if "]====]" in payload or "]====]" in loader:
        print("FAIL: payload contains the long string delimiter")
        return 1
    parts = [
        'local state = {}\nlocal Stats = { data = {}, dirty = false, save = function() end }\nlocal MODES = { "soccar", "hoops", "heatseeker", "volleyball", "mutators" }\n',
        cut(script, "local CONFIG = {", "local MODES ="),
        cut(script, "local LADDER = {", "local WARMUP_T = {"),
        cut(script, "local RANK_PRESETS = {", "-- One click profiles"),
        cut(script, "local PROFILES = {", "local function applyRankPreset"),
        cut(script, "local function applyRankPreset", "local genv = "),
        cut(
            script,
            "local function len(x, y)",
            "-- ======================= online learning",
        ),
        cut(script, "local Learn = {}", "local function featureKey"),
        cut(script, "local function featureKey", "-- ======================= stats"),
        cut(script, "local Human = {", "-- ======================= state"),
        cut(
            script, "local function jumpTimeForHeight", "-- Aerial Lab: aerial hit rate"
        ),
        cut(script, "local function searchPlan", "local function threatTime"),
        cut(
            script,
            "local function stallFeedback(dt, offCenter, falling)",
            "-- returns sx, sy, jp, jh, boost, roll, rroll, action",
        ),
        cut(script, "local USER_ID = tostring(", "function Stats.init()"),
        cut(
            script,
            "-- Aerial Lab: aerial hit rate",
            "-- ======================= game state reading",
        ),
        cut(
            script,
            "function Stats.init()",
            "-- ======================= humanizer =======================",
        ),
        cut(loader, "local function sha256(msg)", "local src, got"),
    ]
    body = (
        "\n".join(parts)
        + "\nlocal function runTests()\n"
        + TESTS.replace("__PAYLOAD__", payload).replace("__EXPECTED__", expected)
        + "\nend\nrunTests()\n"
    )
    code, out = run_luau(luau, body)
    print(out)
    if code != 0 or "FUNC OK" not in out:
        return 1
    for mode, text in (("good", payload), ("bad", payload + " ")):
        tpl = (
            LOADER_TEST.replace("__PAYLOAD__", text)
            .replace("__LOADER__", loader)
            .replace("__MODE__", mode)
        )
        code, out = run_luau(luau, tpl)
        print("loader %s: %s" % (mode, out))
        if code != 0 or out != "LOADER true":
            print("FAIL: loader %s case" % mode)
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
