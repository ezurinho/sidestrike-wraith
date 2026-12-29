"""Local checks for Sidestrike Wraith. Run: python tests/check.py

What it runs:
- luaparser parse of loader.luau and sidestrike.luau (required)
- real Luau compile with luau-compile (catches syntax errors luaparser misses)
- version, version.txt, README title and the loader pin (tag + SHA-256)
- feature, default, rank preset, shadowing and jump reset checks
- functional tests: tools/func_test.py, tools/ui_mount.py and
  tools/match_sim.py --smoke
"""
import hashlib
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NO_WINDOW = 0x08000000 if os.name == "nt" else 0


def find_luau(name):
    cands = []
    env = os.environ.get("LUAU_BIN")
    if env:
        if os.path.basename(env).lower() == name.lower():
            cands.append(env)
        else:
            cands.append(os.path.join(os.path.dirname(env), name))
    cands.append(os.path.join(ROOT, "tools", name))
    cands.append(os.path.expanduser("~/.capy/work/luau_cli/" + name))
    for c in cands:
        if c and os.path.isfile(c):
            return c
    return shutil.which(name.replace(".exe", ""))


def run(cmd, timeout=180):
    res = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=timeout, creationflags=NO_WINDOW)
    return res.returncode, ((res.stdout or "") + (res.stderr or "")).strip()


def main():
    ok = True

    def fail(msg):
        nonlocal ok
        ok = False
        print(msg)

    try:
        from luaparser import ast
    except ImportError:
        print("FAIL: luaparser is required (pip install luaparser)")
        return 1

    for name in ("loader.luau", "sidestrike.luau"):
        src = open(os.path.join(ROOT, name), encoding="utf-8").read()
        try:
            ast.parse(src)
            print("parse ok:", name, len(src), "bytes")
        except Exception as exc:
            fail("parse fail: %s %s" % (name, exc))

    compiler = find_luau("luau-compile.exe")
    if not compiler:
        fail("FAIL: luau-compile.exe not found (set LUAU_BIN or install the Luau CLI)")
    else:
        for name in ("loader.luau", "sidestrike.luau"):
            code, out = run([compiler, "--null", os.path.join(ROOT, name)])
            if code != 0:
                fail("compile fail: %s\n%s" % (name, out))
            else:
                print("compile ok:", name)

    script = open(os.path.join(ROOT, "sidestrike.luau"), encoding="utf-8").read()
    readme = open(os.path.join(ROOT, "README.md"), encoding="utf-8").read()
    loader = open(os.path.join(ROOT, "loader.luau"), encoding="utf-8").read()
    m = re.search(r'local VERSION = "([0-9.]+)"', script)
    version = m.group(1) if m else None
    if not version or ("v" + version) not in readme:
        fail("version mismatch: %s" % version)
    else:
        print("version ok:", version)
    vfile = os.path.join(ROOT, "version.txt")
    if not os.path.isfile(vfile) or open(vfile, encoding="utf-8").read().strip() != version:
        fail("version.txt mismatch")
    else:
        print("version.txt ok")
    tm = re.search(r'local TAG = "([^"]+)"', loader)
    hm = re.search(r'local SHA256 = "([0-9a-f]{64})"', loader)
    real = hashlib.sha256(open(os.path.join(ROOT, "sidestrike.luau"), "rb").read()).hexdigest()
    if not tm or tm.group(1) != "v" + str(version):
        fail("loader tag mismatch: %s want v%s" % (tm.group(1) if tm else None, version))
    elif not hm or hm.group(1) != real:
        fail("loader hash mismatch: %s want %s" % (hm.group(1) if hm else None, real))
    else:
        print("loader pin ok:", tm.group(1), real[:12])
    for needle in (
    "Stats.record", "Stats.summary", "updateStats", "notify = function", "LeftShift", "Stats.data.history",
    "humanize(", "jumpGate(", "RANK_PRESETS", "applyRankPreset", "applyProfile", "lowPower", "Humanizer", "STALL",
    "LADDER STALL", "360 STALL", "GOLD SHOT", "FLIP SHOT", "WHITE SHOT", "PURPLE SHOT", "CEILING SHOT",
    "BOUNCE SHOT", "BACKBOARD", "WALL PINCH", "CEILING PINCH", "GROUND PINCH", "DRIBBLE FLICK", "PANCAKE KICKOFF",
    "FAKE KICKOFF", "GOLD KICKOFF", "DASH", "SETUP", "COACH", "boostTokens", "Stats.addHighlight", "Stats.clipText",
    "setUpdate", "setHeat", "defenseOnly", "keyAutoPlay", "version.txt", "Stats.dirty", "todayKey", "DEFEND",
    "steerBehind", "jumpTimeForHeight", "nAlign", "lastPlayRec", "fastB", "ownGoal.line + sign * 2.5", "setReact",
    "reactLog", "state.reactAt", "deepDef", "plan.bounce", "plan.aerial then", "TIP  ", "clipText(3)",
    "Stats.data.arenas", "rankHist", "FAST FALL", "PURPLE BOUNCE", "reactScale", "errScale", "HUMANIZER ",
    "playNotif", "SoundService", "electronicpingshort", "defenseDrill", "attackDrill", "identifyexecutor",
    "setCollapsed", "heroCfgText", "confirmReset", "keeperDrill", "stallDrill", "bx - sign * 4.0",
    "rand(-0.05, 0.05)", "av < 0.42", "p.y >= 8", "math.abs(bx) > 21", "aerialJumpLead(p, cx, cy, w.mut and w.mut.gravityScale, reach, carSpeed(w.mut), w.mut and w.mut.boostStrengthScale)", "bp < 2.4", "shotTrainer",
    "SHOTS", "shotRec", "shotPeek", "shotIs", "sessionSummary", "setShot", "setShotList", "Shot Trainer",
    "SHOT TRAINER", "try the Shot Trainer", "shots are landing", "PICK A SHOT AND PRESS PLAY", "refreshShotCatalog",
    "lastSessionText", "state.session", "state.shot", "stallShot", "trainShot", "warmupStart", "warmupStop",
    "warmupTick", "warmupLabel", "warmupSummaryText", "WARMUP_LIST", "WARMUP DONE", "WARMUP START", "toggleWarmup",
    "setWarmup", "RANK_GOALS", "LADDER", "ladderIndex", "rankGoalProgress", "rankInfo", "setRankGoal", "Rank Goal",
    "RANK GOAL", "playShot", "state.warmup", "state.rankGoalSig", "state.warmupSig", "lastWarmup",
    "Stats.data.rankGoal", "shotAutoNext", "nextShotName", "rankFromMmr", "RANK_MMR", "diagText", "COPY DIAG",
    "syncShot", "readPing", "NetStats", "Data Ping", "RenderStepped", "fpsMin", "conns.fps", "USER_ID",
    "LEGACY_STATS_FILE", "sidestrike-wraith-stats-", "NEXT  ", "RANK GOAL REACHED", "games0", "reached",
    "LocalPlayer.Name", "renderMatches", "Stats.data.matches", "matchExtra", "mmr1", "MiniHud", "miniHud", "keyMini",
    "keyWarmup", "bindKey", "refreshKeys", "EXPORT ALL", "IMPORT ALL", "RESET PLAYER", "Stats.exportText",
    "Stats.importText", "setMode", "WindUI", "WINDUI_URLS", "Footagesus/WindUI",
    "cdn.jsdelivr.net/gh/Footagesus/WindUI", "CreateWindow", "AddTheme", "SetTheme", "Name = \"Wraith\"",
    "fallbackUI", "UI library failed to load", "WindUI:Notify", "TabHome", "TabToggles", "TabQueue", "TabTune",
    "TabTrain", "TabStats", "TabAbout", "Keybind", "Paragraph", "Dropdown", "Slider", "Type = \"Toggle\"", "miniGui",
    "OnClose", "OnOpen", "SetDesc", "SetTitle", "OpenButton", "HideSearchBar", "4D9FFF", "FF7A3D", "Copy Last Clip",
    "Export Model", "Import Model", "Copy Stats", "Quick Actions", "Last session", "Match history", "Wraith",
    "dailyGoalProgress", "dayStreak", "MILESTONES", "milestones", "milestoneText", "milestoneReached",
    "Stats.lastMatchText", "Stats.data.days", "dailyGoalHit", "milestoneHits", "sessionMatches", "queueLimitHit",
    "autoQueueMax", "dailyGoal", "soundVolume", "uiScale", "ProgressBar", "Window:Dialog", "Window:Tag",
    "SetUIScale", "Copy Last Match", "Auto Queue Limit", "Daily Goal", "Sound Volume", "UI Scale", "Milestones",
    "DAILY GOAL", "MILESTONE", "AUTO QUEUE DONE", "refreshDaily", 'DisplayMode = "Percent"', "Variant = \"Primary\"",
    "dayKeyBack", "weekReport", "MODE_BADGES", "modeWins", "modeBadgeName", "badgeText", "nextMode", "ACCENTS",
    "accentColor", "addWraithTheme", "setQueueMode", "Copy Week Report", "Rotate Modes", "Hat Trick", "The Wall",
    "Playmaker", "Hoops Win", "Heatseeker Win", "Volleyball Win", "10 Wins", "Regular", "100 Goals", "Accent",
    "2BD576", "B06CFF",
    "progressFromProfile", "xpProgress", "challengeCounts", "challengeText", "rewardText", "rewardUps",
    "earningsText", "PROGRESS_MILESTONES", "progressMilestones", "progressText", "progressMilestoneReached",
    "progressReport", "updateProgress", "refreshProgress", "Copy Progress", "Earnings", "REWARD  ", "LEVEL UP",
    "PASS TIER", "EVENT TIER", "sessionXp", "Stats.data.rewards", "Stats.data.lastReward", "Stats.data.progress",
    "Level 10", "Level 25", "Level 50", "Season Pass Tier 20", "Season Pass Tier 40",
    "MODE_SIZES", "sanitizeMode", "modeAllowsSize", "clampSize", "queueModeFor", "sizeValues",
    "rankResultLines", "mvpCheck", "Stats.mvpNow", "Stats.data.mvps", "MVP  top points",
    "PLACED", "RANK UP", "RANK DOWN", "PLACEMENT MATCH", "MMR  ", "syncQueueSize", "syncQueueMode",
    "TEAM SIZE ", "Pass XP +", "MVP x", "Ranked always uses Soccar", "Soccar 1v1, 2v2 or 3v3",
    "durText", "boostText", "cratesText", "matchNotes", "clockText", "queuePopulationText",
    "queueStatusText", "setQueueStatus", "Queue status", "TOOLBOX  ", "TOOLBOXES  +", "TOOLBOX LIMIT",
    "BLUEPRINT  ", "NEW ITEM", "NEW ITEMS", "CHALLENGE DONE", "CHALLENGES DONE", "TEAMMATE LEFT",
    "FORFEITED", "ENDED EARLY", "BOT FINISHED", "CUSTOM MATCH", "Drops: ", "Toolboxes ", "XP Boost ",
    "boostUntil", "prof.crates", "queue.botFillAfter", "queue.here", "queue.waited",
    "ClientState.population", "state.queueStatusSig", "FIRST WIN", "daily cap reached",
    "rivalText", "modesText", "modeTip", "MODES  ", "  MVP", "curQueue", "mvp = mvp and 1 or nil",
    "Classic 1v1, 2v2 or 3v3", "Heavy ball. Pop it over the rim and drop it in.",
    "After you hit it, the ball flies at their goal.", "Drop the ball on their side of the net.",
    "Random rules every match. Casual only.", "W %d  L %d  ·  stalls",
    "modeAim", "goalBox", "profileStatsText", "claimReadyText", "queueWaitKey", "queueWaitAdd",
    "queueWaitText", "queueStatusLine", "sessionCopyText", "sessionsText", "Game profile", "Game Profile",
    "Mode records", "Recent sessions", "Copy Session", "Avg wait ", "CHALLENGE READY TO CLAIM",
    "CHALLENGES READY TO CLAIM", "GAME PROFILE  ", "sessionList", "Stats.data.waits", "Win streak ",
    "Lost streak ", "No game profile data yet", "No sessions yet", "NO SESSION YET", "SESSION COPIED",
    "modeAim(mode, opp", "goalBox(g, arena.goalLine)", "queueWaitAdd(Stats.data.waits",
    "sessionCopyText(Stats.data.lastSession", "claimReadyText(prof.challenges)", "queueStatusLine(q, elapsed",
    "pickTarget(w, slot, team, now, mode)", "modeAim(mode, ownGoal", "homeProfile", "sessionsPara", "modesPara",
    "actsFromResult", "actsAdd", "actsText", "matchTimeText", "defenseHome", "ACT_KEYS",
    "TOURNAMENT  series", "Action stats", "ACTION STATS  ", "AFK  move or you get kicked",
    "REJOIN  match in progress", "Stats.data.acts", "defenseHome(ownGoal, sign)", "matchTimeText(m)",
    "actsFromResult(res)", "actsAdd(Stats.data.acts", "actsText(Stats.data.acts)",
    "TOURNAMENT  series %d-%d", "local g = 9.81", "ot = res.overtime and 1 or nil",
    "state.afkSeen", "state.rejoinSeen", "actsPara", "matchTimeText(e)", "info.acts",
    "seekPlan", "pathHitsGoal", "seekStepAside", "liveScoreText", "mutatorsText", "readSeek",
    "World.seekState", "World.setSeek", "LET IT GO", "OVERTIME  next goal wins",
    "CHALLENGE MATCH", "PRIVATE MATCH", "TOURNAMENT MATCH", "PARTY MATCH  leader picks next",
    "Pass Tier %d", " Premium", "Standard rules", "setMutators", "mutatorsText(w.mut)",
    "seekPlan(seekTeam, team)", "pathHitsGoal(bot.path, oppGoal)",
    "seekStepAside(bx, by, gx, gy, cx, cy)", "liveScoreText(myScore, opScore, clockTxt, ot)",
    "jumpTimeForHeight(cyCross, w.mut and w.mut.gravityScale, w.mut and w.mut.boostStrengthScale)", "state.otSeen", "state.mutTxt",
    "mutPara", "UI.setClock(txt)", "World.setSeek, p, st, sp, sc",
    "volleyClearY", "volleyCrosses", "volleyLob", "arenaBounds", "mutReach", "aerialJumpLead",
    "NET POP", "SPIKE", "MATCH SERVER  next match", "PARTY  waiting for leader", "state.partyWait",
    "ClientState.partySize", "ClientState.isPartyLeader", "volleyLob(bx, by, atkSign, oppGoal, 16)",
    "volleyCrosses(bot.path, atkSign)", "arenaBounds(w.arena)", "mutReach(w.mut)",
    "jump by ball height + boost", "modeAim(mode, ownGoal, ownGoal.line, (ownGoal.y1 + ownGoal.y2) / 2, -ownGoal.sign)",
    "searchPlan(bot.path, cx, cy, tx, ty, ownGoal, defending, opps, airB, grB, allowAir, bounceB, bounds)",
    "math.max(0.6, p.y - dy * 2.35)", "pathSteps", "keeperOn = false", "volleyLetGo",
    "8.225 + 1.5 + 0.25", "state.partyToast", "PARTY  waiting for leader",
    "partyWaitLine", "WAITING FOR LEADER", "state.partySize", "partyWaitLine(true, state.partySize, state.partyNames)",
    "pingJitter", "netLead", "boostReserve", "fxActNames", "fxActHit", "FX_SHOT_ACTS",
    "state.lastJitter", "state.fxLog", "ClientState.jitterWindow", 'ClientState.on("fx"', "offs.fx",
    "Jitter %s", "netLead(state.lastPing, state.lastJitter)", "boostReserve(w.mut, d)",
    "fxActHit(state.fxLog, shotNow, state.shot.startedAt or 0)",
    "UI.setPing(state.lastPing, state.fps, state.fpsMin, state.lastJitter)",
    "LOSS REDUCED  teammate left", "UNDERDOG BONUS", "LOSS REDUCED  top scorer",
    "LOSS REDUCED  lower rated team", "MMR  %d  %s%d",
    "out.wins = tonumber(stats.wins) or 0", "out.goals = tonumber(stats.goals) or 0",
    "out.assists = tonumber(stats.assists) or 0", "out.saves = tonumber(stats.saves) or 0",
    "out.shots = tonumber(stats.shots) or 0", '" wins"', '" goals"', '" assists"', '" saves"', '" shots"',
    "phaseStatus", "forfeitText", "mapLabel", "KICKOFF  %d  ·  %s", "REPLAY  ", "FULL TIME  ",
    "YOUR TEAM", "OTHER TEAM", "GET READY", "FULL TIME",
    "FORFEIT VOTE  %d/%d  ·  leaving counts as a loss  ·  open the menu to vote", 'ClientState.on("forfeit"', "offs.forfeit",
    "state.forfeitSeen", "30 SECONDS  push for the goal", "10 SECONDS  last push",
    "state.thirtySeen", "state.tenSeen", "Car bumps", "Ball cube", "Ball puck", "Goal lock",
    "leader queued", "queue.follower", "boostReserve(w.mut, 10)", "rankedNow", "session.ranked",
    "mapLabel(ClientState.arenaId, ClientState.customMap, type(s) == \"table\" and s.map or nil)", "Map ",
    "carSpeed", "carSpeed(w.mut)", "bounds.speed = carSpeed(w.mut)", "d / (bspeed + 1.0) + 0.35",
    "12.0 * vmax / 14.5", "local vmax = tonumber(speed) or 14.5",
    "sessionState", "session.replay", "session.spectating", "session.testDrive", "st.practice",
    "WATCHING", "SPECTATING", "TEST DRIVE", "FREEPLAY", "sessionState(session, type(st) == \"table\" and st.practice == true)",
    "matchTag", "matchTag(session.kind, nil, session)", "PRIVATE", "TOURNAMENT", "PRACTICE",
    "goalSpeedText", 'ev == "goal"', "state.goalFx", "state.goalFxSeen", "GOAL  %d km/h",
    "goalSpeedText(state.goalFx, myTeamNow, modeNow, slotNow, ownNow, ginfo and ginfo.name, ginfoNow)", "sessionNow and sessionNow.mode",
    "Balance ", "totalCoins", "math.floor(wins / m * 100 + 0.5)",
    "math.max(1, math.ceil(st.phaseEnd - now))",
    "not string.find(curStatus, curClock, 1, true)", "liveMode", "sanitizeMode(liveMode)",
    "txt = string.format(\"%d:%02d\", secs // 60, secs % 60)",
    "nextQueueAction", "nextQueueAction(ClientState.results, session)", "canRematch", "WAITING FOR HOST",
    "BACK TO BRACKET", "REMATCH", "NEXT MATCH", "ClientState.act(act, arg)",
    "phaseStatus(st, team, workspace:GetServerTimeNow(), replaying)", "ClientState.replaying == true",
    "PAUSED", "MENU OPEN", "st.replay and not st.skipped and replaying",
    "netWarnMs", "pingText", "Too high to play", "netWarnMs(ClientState and ClientState.netLive, ClientState and ClientState.netRtt)",
    "pingText(ms, ClientState and ClientState.netLive, ClientState and ClientState.netRtt)",
    "MINIGAMES ", "queue.modes", "Starter help", "starterHelp",
    "boostAlong", "boostAlong(body.vx, body.vy, (body.qc or 1) * (carNow.fs or 1), (body.qs or 0) * (carNow.fs or 1), sx, sy)", "if along < 22 then",
    "local bf = 21.5 * (tonumber(boostScale) or 1)", "lead < 0.72 and vh < 9.0",
    "jumpTimeForHeight(cyCross, w.mut and w.mut.gravityScale, w.mut and w.mut.boostStrengthScale)",
    "aerialJumpLead(p, cx, cy, w.mut and w.mut.gravityScale, reach, carSpeed(w.mut), w.mut and w.mut.boostStrengthScale)",
    "hitText", "hitText(m.hits, m.topHit)", "state.fxHit", 'ev == "hit"', "m.topHit", "m.topBall",
    "stallReset", "stallReset(counterReset, state.fxResetAt, bot.lastFxResetAt, bot.lastResetAt, now)",
    "bot.lastFxResetAt", 'ev == "flipreset"', "state.fxResetAt",
    "titleCase", "rivalText(state.rivalName, rec, { title = state.rivalTitle, streak = state.rivalStreak })",
    "state.rivalTitle", "state.rivalStreak", "inf.title", "inf.streak",
    "TUTORIAL", "session.tutorial", "not session.tutorial",
    'txt = txt .. "  ·  YOU"', "goalSpeedText(ev, myTeam, mode, mySlot, own, scorer, info)",
    'ev == "critical" or ev == "dodgehit" or ev == "powershot" or ev == "fliphit"', '["FLIP SHOT"] = { "fliphit", "powershot", "critical" }',
    '["STALL TO GOLD"] = { "fliphit", "powershot", "critical" }',
    '["STALL TO PURPLE"] = { "aerial", "fliphit", "powershot", "critical" }',
    "saveText", "saveText(sslot ~= nil and sslot == mySlotNow, sInfo ~= nil and sInfo.team == myTeamNow)",
    "SAVE  big block", "SAVE  teammate", "SAVE  rival", 'ev == "save"', "state.saveFx", "state.saveFxSeen",
    "noticeText", "noticeText(nfx and nfx.text, nfx and nfx.kind)", "NOTICE  ", "BADGE  ",
    'ClientState.on("notice"', "offs.notice", "state.noticeFx", "state.noticeFxSeen",
    "announceText", "announceText(afx and afx.p)", "ANNOUNCE  ", 'ClientState.on("announce"', "offs.announce",
    "state.announceFx", "state.announceFxSeen",
    "BOOST +", "TOOLBOX  match drop", "TOOLBOX  first win", "TOOLBOX  daily limit", "TOOLBOXES +", "BLUEPRINT +1",
    "reward.bonusCoins", "reward.crateWhy", "reward.extraCrates", "reward.blueprint",
    "rw.coins = (rw.coins or 0) + (tonumber(reward.coins) or 0) + (tonumber(reward.bonusCoins) or 0)",
    "rankEntryLabel", "rankedRanksText", "rankedRanksText(ClientState.profile and ClientState.profile.ranked)",
    'Title = "Ranked ranks"', "1V1", "MUTATORS",
    "botSkillName", "bots on", "bots off", "session.botFill", "session.botSkill", "session.code",
    "freeplayText", "freeplayText(ClientState.localSim, ClientState.localUnlimited, ClientState.freeplayGoals)",
    "Not in freeplay", "Infinite boost", "Normal boost", "Goals on", "Goals off", 'Title = "Freeplay"',
    "setFreeplay", "freePara", "state.freeplayTxt", "unlimitedBoost", "ClientState.localUnlimited == true",
    "if boost and not unlimitedBoost then",
    "cratePickText", "cratePickText(cfx and cfx.p)", "TOOLBOX  new item", "TOOLBOX  duplicate", "TOOLBOX  crate",
    'ClientState.on("cratePick"', "offs.cratePick", "state.crateFx", "state.crateFxSeen",
    "gameSettingsText", "gameSettingsText(ClientState.settings)", "No game settings yet", "Audio %d%%", "Match music %s", "youExtraText", "joinGiftText", "partyNames",
    "JOIN GIFT  ", "Title ", "Not saved", "PARTY OF %d", "state.partyNames", "state.joinGiftSeen",
    "LocData.title", "LocData.item", "WARMUP_T = {", "WARMUP_T.free", "state.stepClock", "conns.fpsWin", "conns.stopped", "conns.jobId",
    "lostStreakText", "ownedText", "starterHintText", "STREAK LOST  %d wins", "restore %d", " owned", " equipped",
    "TUTORIAL  not done yet", "TOOLBOX  first one waiting", "state.lostStreakSeen", "state.starterHintSeen",
    "prof.stats.lostStreak", "streak_restore", "pushCmd.neutral", "pushCmd.mirror", "pushCmd.fire",
    "doubleBoltsText", "DOUBLE BOLTS  ready", "Goal flashes %s", "Freeplay music %s", "Lock stick %s", "Air roll %s", "Touch %s",
    "GO!", "FULL TIME", "state.phaseSeen", "profNow.stats.doubleBolts", "double_bolts",
    "seasonEndText", "Season ends in ", "Season ended", "VIP +25% XP", "seasonEndsAt", "seasonRunning",
    "prof.perks.shopplus", "zoom < 0.8", "zoom > 1.4",
    "premiumPassText", "PREMIUM PASS  tier %d rewards waiting", "state.premiumHintSeen", "prof.premium", "prof.running", "prof.tier",
    "BASKET!", "POINT!", "event pts %d", "m.points = (m.points or 0) + pts", "m.points = (m.points or 0) + 50", "m.points = (m.points or 0) + 100",
    "resets in ", "dodges %d", "m.dodges", "ClientState.drill == nil", "ClientState.course == nil", "ClientState.showcase == nil",
    "leaving counts as a loss", "No clock  ·  No score", "rawTitle.text", "sstreak", "ginfoNow", "titleCase(gttxt)",
    "DAILY LIMIT  toolbox reset ready", "state.dailyResetAt", 'rwNow.crateWhy == "cap"',
    "Leaving ranked counts as a loss.", "PAUSED  the match keeps running for everyone else", "state.pausedSeen", "pausedNow",
    "Stop Watching skips", "WATCHING  you are watching this match", "state.spectateSeen", "specNow", "session.ranked == true",
    "FREEPLAY  practice is waiting for you", "state.freeplaySeen", "fpNow", "DRILL  retry shot is in the game menu", "state.drillSeen", "drillNow",
    "NO REWARDS  no toolbox this match", "reset car and ball in the game menu",
    "state.hook", "step error: ", "game modules look empty", "Game state", "setGameState", "diag = function",
    "last error ", "Game state  ·  OK", "Game state  ·  ERROR", "Game state  ·  WAIT",
    "partyInvite", "PARTY INVITE", "BAD RUN  aggro down", "Controls.sample was replaced, re-hooked", "game not ready: ",
    "Aerial Lab", "Stats.aerialData", "Stats.aerialBand", "Stats.aerialPick", "Stats.aerialRecord", "Stats.aerialBest",
    "Stats.aerialTune", "Stats.aerialText", "Stats.AERIAL_OFFS", "Reset Aerial Lab", "state.aerialTry", "best lead ",
    "COURSE  map test run, the bot waits", "SHOWCASE  the bot waits", "courseSeen", "showcaseSeen", "hits %d/%d (%d%%)",
    "Stats.aerialLead", "Stats.aerialBestOf", "lead %s  ·  games %d", "b.cands[ci]",
    'ev == "bump"', "bumps %d", "keep space from the rival, you got bumped", "bumps = 0",
    "AUTO QUEUE PAUSED  ping ", "AUTO QUEUE PAUSED  jitter ", "AUTO QUEUE RESUMED", "queueBad", "QUEUE PAUSED",
    "RANKED PAUSED  ping ", "RANKED PAUSED  jitter ", "RANKED RESUMED", "rankedBad", "game ready guard",
    "WAITING  game data", "w.cars or {}", "car.body and car.body.active", "meB and bb", "state.lastError = nil", "local arena = w and w.arena",
    "__call = function(_, sx, sy, jp, jh, boost, roll, rroll, sflip)", "state.stepClock = { at = 0, every = 1 / 30 }",
    "Camera %s  ·  Zoom %.1f  ·  Smooth %s  ·  Side %s", "Aim %s  ·  Roll %s  ·  Stick roll %s  ·  Jump boost %s",
    "Effects %s  ·  Low fx %s  ·  Shake %s  ·  Goal fx %s  ·  Music %s",
    "Quick chat %s  ·  Popups %s  ·  Trades %s  ·  Help %s", 'Title = "Game settings"', "setGameSettings",
    "gameSetPara", "state.settingsTxt",
    "stickStep", "Human.lastStick.x, Human.lastStick.y = sx, sy",
    "Stats.kickData", "Stats.kickRecord", "Stats.kickPick", "Stats.kickBest", "Stats.kickText", "Kickoff Lab", "Reset Kickoff Lab", "KICKOFF LAB RESET", "try another kickoff, you lose the kickoff often", "the bot picks it 2 of 3 kickoffs", "Stats.data.kick = Stats.kickRecord",
    "holdUntil", "Human.lastTarget.x, Human.lastTarget.y = sx, sy", "holdMin", "stick curve and mistakes",
    "right skewed like real players", "kickoffs %d/%d", "KICKOFFS  ", "span * 0.45", "span * 0.55",
    "kickoff = \"Auto\"", "set Kickoff to Auto to use the best rate", "KICKOFF  auto", 'addDropdown(TabTune, "kickoff"', "kForce == \"FAKE\"",
    "tremorX", "band-limited hand tremor", "proprioceptive damping", "Human.tremorX = (Human.tremorX or 0) * 0.55",
    "state.session.kickW = (state.session.kickW or 0) + 1", "state.session.kickL = (state.session.kickL or 0) + 1", "ex-Gaussian like real players", "math.log(u)",
    "interpText", "interpText(ClientState and ClientState.interp)", "Interp %s", "ClientState.interp",
    "ownNow", "OWN GOAL",
    "Stats.kickAutoDesc", "Auto uses %s (%d%% in %d kickoffs). Or force one kickoff.",
    "Set Kickoff to Auto to use the best rate.", "kickDrop:SetDesc(Stats.kickAutoDesc(Stats.data.kick, CONFIG.kickoff))",
    "kickPara:SetDesc(Stats.kickText(Stats.data.kick, CONFIG.kickoff))",
    "kickW = s.kickW or 0, kickL = s.kickL or 0", "kickW = ls.kickW, kickL = ls.kickL",
    "line = line .. string.format(\"  ·  kickoffs %d/%d\", kw, kw + kl)", "kdSig",
    "Stats.boostData", "Stats.boostRecord", "Stats.boostText", "Boost Lab", "Reset Boost Lab", "BOOST LAB RESET",
    "you arrived empty, keep 30% boost for the run back", "BOOSTS  ", "kept 30%% %d (%d%%)",
    "you arrive empty a lot, hold boost for the run back", "keep a third of boost after each touch",
    "Stats.data.boostLab = Stats.boostRecord(Stats.data.boostLab, bAt)", "state.match.empty = (state.match.empty or 0) + 1",
    "boostPara:SetDesc(Stats.boostText(Stats.data.boostLab))", "dec.boostLab", "Stats.data.boostLab = nil", "bdS",
    "ssAs.assists = (ssAs.assists or 0) + asNow", "state.match.assists = (state.match.assists or 0) + asNow",
    "assists = s.assists or 0", "assists = ls.assists", "assists = 0",
    "local asTxt = (m.assists or 0) > 0 and string.format(\"  assists %d\", m.assists) or \"\"",
    "local asN = tonumber(s.assists) or 0", "local asN = tonumber(ls.assists) or 0",
    "txt = txt .. string.format(\"  ·  assists %d\", asN)",
    "local myRes = type(res.players) == \"table\" and res.mySlot and res.players[res.mySlot] or nil",
    "Stats.tiltPause", "Stats.tiltText", "TILT GUARD  queue paused %d:%02d", "tiltGuard = false", "Tilt Guard",
    "Pauses Auto Queue for 10 minutes after 3 losses in a row.", "state.tiltUntil = now + 600",
    "if CONFIG.tiltGuard and now < (state.tiltUntil or 0) then", "add(\"tilt guard \"",
    "Stats.aerialLand", "landings %d/%d wheels down", "bot.aerialFlight = true", "bot.wasAir = true",
    "bot.aerialFlight = false", "aerialFlight = false,",
    "Stats.tiltStatus", "function Stats.tiltClock(left)", "state.status = Stats.tiltStatus((state.tiltUntil or 0) - now)",
    "local asA = tonumber(s.assists) or 0", "line = line .. string.format(\"  ·  assists %d\", asA)",
    "\"\\nAERIALS  \"", "Kickoff %s  ·  Tilt Guard %s",
    "Stats.coachTip", "land on your wheels, flip back after the hit", "landTxt", "landings %d/%d down",
    "TILT GUARD  queue resumed", "state.match.land = (state.match.land or 0) + 1",
    "state.match.down = (state.match.down or 0) + 1", "local downOk = me.us == 1",
    "Stats.tiltCopy", "TILT  guard %s  loss run %d  paused %d:%02d  tilts %d",
    "3 losses in a row, take a short break", "Stats.coachTip(m, kdK, state.lossRun)",
    "ssLand.land = (ssLand.land or 0) + 1", "ssTilt.tilts = (ssTilt.tilts or 0) + 1",
    "local landN, downN = tonumber(s.land) or 0, tonumber(s.down) or 0", "local tiltN = tonumber(s.tilts) or 0",
    "local landA, downA = tonumber(s.land) or 0, tonumber(s.down) or 0", "local tiltA = tonumber(s.tilts) or 0",
    "land = s.land or 0, down = s.down or 0, tilts = s.tilts or 0", "land = ls.land, down = ls.down, tilts = ls.tilts",
    "you land upside down a lot, flip back after the hit",
    "tilts \" .. tostring((state.session and state.session.tilts) or 0)",
    "you lose the kickoff a lot, try another kickoff", "n >= 6 and d.w * 2 < n",
    "Stats.tiltDesc", "Queue paused %d:%02d. Losses in a row: %d.", "Off now.", "Losses in a row: %d.",
    "Stats.dailyText", "Tilts %d", "toggles[key .. \"El\"] = el", "setTilt = function(txt, left)",
    "toggles.tiltGuardEl:SetDesc", "state.tiltDesc = tiltDesc",
    "Stats.tiltDesc(CONFIG.tiltGuard, state.lossRun, tiltLeft, tonumber(Stats.data.tilts) or 0)",
    "Stats.blankSession", "Stats.saveSession", "Stats.saveSession(state.session)",
    "state.session = Stats.blankSession()", "\"New Session\"", "Save this session to the list and start a new one.",
    "dlTilt.t = (dlTilt.t or 0) + 1", "Stats.dailyText(wins, losses, goalsToday, today and tonumber(dl.t) or 0)",
    "Stats.sessionLive", "session live  ", "local homeSession = TabHome:Paragraph", "setSession = function(txt)",
    "homeSession:SetDesc", "state.sessionLiveTxt = sessTxt", "Stats.sessionLive(sessNow, sessMin)",
    "Stats.sessionLive(ssC, minsC)", "tailC", "Stats.dailyText(dlOk and dlC.w or 0, dlOk and dlC.l or 0, dlOk and dlC.g or 0, dlOk and dlC.t or 0)",
    "Stats.sessionW = 0", "Stats.sessionL = 0", "Stats.warmupLastText", "return warmupSummaryText(lw, lw.secs)",
    "wsum = Stats.warmupLastText(Stats.data.lastWarmup)", "Stats.setupLine",
    "autoQueue %s  groundOnly %s  defenseOnly %s", "add(\"setup \" .. Stats.setupLine(CONFIG))",
    "add(\"warmup  \" .. wuLast)", "Tilt Guard %s  ·  Auto Queue %s",
    "Learn.avgs", "function Learn.summary", "learnPara:SetDesc(Learn.summary())", "\"\\nLEARNING  \"",
    "add(\"learning  \" .. Learn.summary())", "local dkT = todayKey()", "ddTilt.t = (ddTilt.t or 0) + 1",
    "local tt = tonumber(rec.t) or 0", "  T %d",
    "Stats.tiltClock", "return \"TILT PAUSE \" .. Stats.tiltClock(left)", "Stats.queueTilt", "Stats.autoQueueText",
    "AUTO QUEUE %d/%d", "Stats.autoQueueText(state.sessionMatches, CONFIG.autoQueueMax, CONFIG.autoQueue, state.queueLimitHit == true)",
    "Stats.queueTilt(qtxt,", "UI.setTilt(tiltDesc, tiltLeft)", "local tiltLeft = (CONFIG.tiltGuard and (state.tiltUntil or 0) > now)",
    "Stats.tiltClock(s)", "miniStreak.Text = \"TILT\"", "state.miniWlTxt", "state.miniStreakTxt",
    "add(\"auto queue \" .. tostring(CONFIG.autoQueue == true)",
    "AUTO QUEUE %d/%d  ·  DONE", "kickoffs %d/%d", "assists %d",
    "local wuC = Stats.warmupLastText(Stats.data.lastWarmup)",
    "\"\\nSETUP  \" .. Stats.setupLine(CONFIG)", "\"\\nWARMUP  \" .. wuC",
    "Ground Only %s  ·  Defense Only %s", "add(\"last match \" .. Stats.lastMatchText())",
    "Stats.data.tilts = (tonumber(Stats.data.tilts) or 0) + 1", "Stats.data.tilts = nil",
    "  ·  total %d", "tonumber(Stats.data.tilts) or 0",
    "  total \" .. tostring(tonumber(Stats.data.tilts) or 0)",
    "local coachC = tostring(state.lastCoachTxt or \"\")", "state.lastCoachTxt = txt",
    "\"\\nCOACH  \" .. string.gsub(coachC, \"\\n\", \"  |  \")",
    "add(\"coach  \" .. string.gsub(state.lastCoachTxt, \"\\n\", \"  |  \"))",
    "Title = \"Copy Setup\"", "copyText(Stats.setupLine(CONFIG), \"SETUP COPIED\")",
    "mvps %d", "  ·  T %d", "ttTot",
    "function Stats.recentMatches(list, n)", "matchList = Stats.recentMatches(Stats.data.matches, 6)",
    "renderMatches(Stats.recentMatches(Stats.data.matches, 6))", "  A%d", "local aTxt = (tonumber(e.a) or 0) > 0",
    "a = assists,", "Pauses so far: %d.", "best chain x%d",
    "add(\"last session \" .. sessionCopyText(Stats.data.lastSession, Stats.data.sessions))",
    "function Stats.reactText(avg, last, log)", "reactPara:SetDesc(Stats.reactText(avg, last, log))",
    "\"\\nREACTION  \" .. Stats.reactText(rcC.avg, rcC.last, rcC.log)",
    "add(\"reaction  \" .. Stats.reactText(Stats.data.react.avg, Stats.data.react.last, Stats.data.react.log))",
    "function Stats.matchLine(e)", "parts[i] = Stats.matchLine(e)", "histC[i] = Stats.matchLine(rlC[i])",
    "\"\\nHISTORY  \"", "hlD[i] = Stats.matchLine(rlD[i])", "add(\"history  \"",
    "Title = \"Reset Shot Stats\"", "notify(\"SHOT STATS RESET\", true)", "shotBar:SetDesc(\"HITS 0 / 0",
    "Off now.\" .. (totN > 0",
    "function Stats.agentVal(pol, ctx, act)", "function Stats.agentActs(ctx)",
    "function Stats.agentPick(pol, ctx, roll, acts)", "function Stats.agentObserve(o)",
    "function Stats.agentActText(act)", "function Stats.agentWeakShot(shots)",
    "function Stats.agentCredit(reward)", "function Stats.agentLine(agentOn, a)",
    "function Stats.queueAgent(qtxt, left)", "function Stats.tiltDo(now)",
    "function Stats.agentApply(act, now, a, weakName)", "function Stats.agentTick(now, rollArg)",
    "AGENT HOLD ", "pcall(Stats.agentCredit, win and 1 or (draw and 0.5 or 0))",
    "pcall(Stats.agentTick, now)", "UI.setAgent(agentTxt)", "setAgent = function(txt)",
    "syncConfig = function()", "local homeAgent = TabHome:Paragraph",
    "Title = \"Agent\"", "Autonomous brain: watches, decides and learns from results.",
    "Title = \"Reset Agent\"", "notify(\"AGENT RESET\", true)",
    "Stats.agentLine(CONFIG.agent == true", "Stats.queueAgent(qtxt, (state.agentHoldUntil or 0) > now",
    "state.agentHoldUntil or 0) > now)) and \"QUEUE PAUSED\"",
    "if (state.agentHoldUntil or 0) > now then", "Agent: ON  ·  last: ",
    "Agent: OFF  ·  turn on in Toggles", "AGENT  \" .. Stats.agentActText(act)",
    "Stats.tiltDo(now)", "Stats.data.agent = nil", "dec.agent",
    "function Stats.queueGuard(ping, jitter, wasBad)", "function Stats.rankedGuard(ping, jitter, ranked)",
    "state.queueBad = false",
    "function Stats.bestWin(list)", "function Stats.bestWinText(list)", "BEST WIN  ",
    "ACCENTS.toastDuration = function(text)", "ACCENTS.toastLine = function(text, max)",
    "ACCENTS.seq = function(c)", "toast.Name = \"ToastLine\"",
    "#4D9FFF", "#FF7A3D", "#2BD576", "#B06CFF", "#0A0E1A", "#131A2E", "#283456", "#F4F7FF", "#9CA8C8", "#1C2646", "#16203A",
    "Title = \"Win rate\"", "Title = \"Hit rate\"",
):
        if needle not in script:
            fail("missing feature: %s" % needle)
    # safe defaults: only auto play and auto keeper are on
    cfg = re.search(r"local CONFIG = \{(.*?)\n\}", script, re.S)
    if not cfg:
        fail("config block not found")
    else:
        body = cfg.group(1)
        want = {
            "autoPlay": "true",
            "autoKeeper": "true",
            "aiBrain": "false",
            "agent": "false",
            "aimPost": "false",
            "autoQueue": "false",
            "learn": "false",
            "humanizer": "false",
            "groundOnly": "false",
            "defenseOnly": "false",
            "sound": "false",
            "training": "false",
            "shotTrainer": "false",
            "shot": '"FLIP SHOT"',
            "shotAutoNext": "false",
            "rankGoal": '"None"',
            "mechLevel": "0",
            "dailyGoal": "0",
            "autoQueueMax": "0",
            "tiltGuard": "false",
            "soundVolume": "0.6",
            "uiScale": "1",
            "rotateModes": "false",
            "kickoff": '"Auto"',
            "accent": '"Blue"',
        }
        for key, val in want.items():
            mm = re.search(r"\b%s = ([^,\n]+)" % key, body)
            got = mm.group(1).strip() if mm else None
            if got != val:
                fail("default mismatch: %s = %s want %s" % (key, got, val))
        if 'rankPreset = "Safe"' not in body:
            fail("default preset is not Safe")
    # rank presets go up: reaction and failRate down, precision and aggro up
    order = ["Unranked", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend"]
    vals = {}
    for name in order:
        mm = re.search(r'\["%s"\] = \{([^}]*)\}' % re.escape(name), script)
        if not mm:
            fail("rank preset missing: %s" % name)
            continue
        body = mm.group(1)
        vals[name] = {k: float(v) for k, v in re.findall(r"(reaction|failRate|precision|aggro) = ([0-9.]+)", body)}
    for i in range(1, len(order)):
        a = vals.get(order[i - 1])
        b = vals.get(order[i])
        if not a or not b:
            continue
        if b["reaction"] > a["reaction"] or b["failRate"] > a["failRate"] or b["precision"] < a["precision"] or b["aggro"] < a["aggro"]:
            fail("rank preset order: %s -> %s %s %s" % (order[i - 1], order[i], a, b))
    # no local variable or loop variable may shadow a local function name
    # (v4.8.0 crash: a slider bar named `track` hid the track() helper)
    funcs = set(re.findall(r"local function (\w+)\s*\(", script))
    shadowed = set()
    for m in re.finditer(r"\blocal\s+([\w\s,]+?)\s*=", script):
        for nm in m.group(1).split(","):
            nm = nm.strip()
            if nm in funcs:
                shadowed.add(nm)
    for m in re.finditer(r"\bfor\s+([\w,\s]+?)\s+(?:in|=)", script):
        for nm in m.group(1).split(","):
            nm = nm.strip()
            if nm in funcs:
                shadowed.add(nm)
    if shadowed:
        fail("local shadows a function: %s" % sorted(shadowed)[:8])
    # the connection helper must not be shadowed by the slider bar (v4.8.0 crash)
    if "keep(UserInputService." not in script or "track(UserInputService." in script:
        fail("connection helper shadowed by a local named track")
    # jump reset: jumpT must go back to -99 on the ground
    if "if grounded and now - bot.jumpT > 0.45 then\n\t\tbot.jumpT = -99" not in script:
        fail("jumpT ground reset missing")

    # functional tests: pure logic, panel mount and a quick match sim
    code, out = run([sys.executable, os.path.join(ROOT, "tools", "func_test.py")])
    if code != 0 or "FUNC OK" not in out:
        fail("func_test failed:\n" + out)
    else:
        line = next((l for l in out.splitlines() if "FUNC OK" in l), out.splitlines()[-1])
        print("func_test ok:", line)
    code, out = run([sys.executable, os.path.join(ROOT, "tools", "ui_mount.py")])
    if code != 0 or "UI mount OK" not in out:
        fail("ui_mount failed:\n" + out)
    else:
        print("ui_mount ok")
    code, out = run([sys.executable, os.path.join(ROOT, "tools", "match_sim.py"), "--smoke"])
    if code != 0 or "SIM smoke OK" not in out:
        fail("match_sim smoke failed:\n" + out)
    else:
        print("match_sim ok:", out.splitlines()[-1])

    print("OK" if ok else "FAILED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
