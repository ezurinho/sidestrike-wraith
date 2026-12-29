"""Offline 1v1 match simulator for Sidestrike Wraith.

It is a model, not the game: the ball uses the same gravity, restitution and
goal mouth as tools/sim.py, the cars use the same jump, boost and drive values
as Tuning.lua, and the bot runs a Python port of the Lua controller (plan
search, aerial jump, flip alignment, steer behind the ball, keeper block,
boost governor). The rival is a simple chaser that hits toward our goal.

Use it to compare settings offline:
    python tools/match_sim.py --matches 8   # table of configs
    python tools/match_sim.py --sweep       # parameter sweep

Metrics per match: goals for, goals against, touches, aerial tries / hits,
boost spent, keeper touches, time out of position.
"""
import math
import random
import sys

import sim

G = 9.81 * 0.9  # ball body gravityScale 0.9
CAR_G = 9.81  # Tuning.World.gravity; car body gravityScale is 1 (jumpTimeForHeight)
DT = 1.0 / 30.0
SUB = 2  # physics substeps per tick
GOAL_X = 25.6
GOAL_Y1, GOAL_Y2 = 7.12, 18.63
GOAL_BOTTOM, GOAL_TOP = 7.68, 17.92
BALL_R = 1.5
CAR_R = 0.8
CAR_Y = 0.9
SOFT_CAP = 13.8
SOFT_DRAG = 220.0 * 0.0333333333
WALL_TOP = 26.9
E = 0.5
MATCH_TIME = 90.0
TICKS = int(MATCH_TIME / DT)


class Car:
    def __init__(self, x, y, team):
        self.x, self.y = x, y
        self.vx, self.vy = 0.0, 0.0
        self.team = team
        self.boost = 100.0
        self.dodges = 1
        self.jumpT = -99.0
        self.grounded = True
        self.flipUntil = 0.0
        self.hit_cd = 0.0
        self.boost_tokens = 30.0
        self.boost_spent = 0.0
        self.touches = 0
        self.aerial_tries = 0
        self.aerial_hits = 0
        self.keeper_touches = 0
        self.out_of_pos = 0.0
        self.play_touched = False
        self.play_aerial = False
        self.kick_strat = None
        self.in_kickoff = False
        self.kick_wins = 0
        self.kick_losses = 0
        self.kick_pending = False
        self.kick_armed = True
        self.kick_at = 0.0
        self.pancake_until = 0.0
        self.gold_until = 0.0
        self.fake_until = 0.0
        self.fake_armed = False


def clamp(v, a, b):
    return a if v < a else (b if v > b else v)


def length(x, y):
    return math.sqrt(x * x + y * y)


CELL = 4.0
_GRID = {}
for _s in sim.SEGS:
    for _gx in range(int(math.floor(_s[6] / CELL)), int(math.floor(_s[7] / CELL)) + 1):
        for _gy in range(int(math.floor(_s[8] / CELL)), int(math.floor(_s[9] / CELL)) + 1):
            _GRID.setdefault((_gx, _gy), []).append(_s)


def _near_segs(x, y):
    return _GRID.get((int(math.floor(x / CELL)), int(math.floor(y / CELL))), ())


def _ball_walls(x, y, vx, vy):
    for s in _near_segs(x, y):
        if x < s[6] or x > s[7] or y < s[8] or y > s[9]:
            continue
        qx, qy = sim._closest(x, y, s)
        ddx, ddy = x - qx, y - qy
        d = math.hypot(ddx, ddy)
        if d < BALL_R:
            nx, ny = (ddx / d, ddy / d) if d > 1e-6 else (0.0, 1.0)
            x = qx + nx * BALL_R
            y = qy + ny * BALL_R
            vn = vx * nx + vy * ny
            if vn < 0:
                vx -= (1 + E) * vn * nx
                vy -= (1 + E) * vn * ny
    return x, y, vx, vy


def predict_ball(bx, by, bvx, bvy, steps=78, dt=1.0 / 60.0):
    x, y, vx, vy = bx, by, bvx, bvy
    path = []
    for i in range(1, steps + 1):
        vy -= G * dt
        x += vx * dt
        y += vy * dt
        sp = length(vx, vy)
        if sp > SOFT_CAP:
            drag = SOFT_DRAG * dt
            vx -= vx / sp * drag
            vy -= vy / sp * drag
        x, y, vx, vy = _ball_walls(x, y, vx, vy)
        path.append((x, y, vx, vy, i * dt))
    return path


def search_plan(path, cx, cy, tx, ty, own_line, defending, opps, allow_air, air_bonus=0.0, ground_bonus=0.0, ground_off=2.35, max_air=30.0, bounce_bonus=0.0):
    best, best_score = None, -1e9
    stage, stage_def = None, 1e9
    for i in range(1, len(path), 4):
        px, py, pvx, pvy, pt = path[i]
        dx, dy = tx - px, ty - py
        dl = length(dx, dy)
        if dl > 1e-3:
            dx, dy = dx / dl, dy / dl
        aerial = allow_air and 4.2 <= py <= max_air
        ground = py <= 3.0
        if not (aerial or ground):
            continue
        bounce = False
        if ground and i >= 1 and path[i - 1][3] < -0.5 and pvy > 0.0:
            bounce = True
        if aerial:
            ux, uy = dx, dy + 0.05
            ul = length(ux, uy)
            ux, uy = ux / ul, uy / ul
            ax, ay = px - ux * 3.0, py - uy * 3.0
        else:
            ax, ay = px - dx * ground_off, py - dy * ground_off
        if not (-24.5 < ax < 24.5 and 0.4 < ay < 12.0):
            continue
        d = length(ax - cx, ay - cy)
        est = (d / 15.5 + 0.35) if aerial else (d / 15.0 + 0.10)
        if est <= pt:
            score = (1.0 + min(py, 12.0) * 0.02 - pt * 0.30 + air_bonus) if aerial else (0.55 - pt * 0.30 + ground_bonus + (bounce_bonus if bounce else 0.0))
            if defending and own_line is not None:
                before_own = (px > own_line) if own_line < 0 else (px < own_line)
                score = score + 0.5 if before_own else -1e9
            for ox, oy in opps:
                if length(ox - ax, oy - ay) < d - 1.2:
                    score -= 0.3
                    break
            if score > best_score:
                best_score = score
                kind = "aerial" if aerial else ("bounce" if bounce else "ground")
                best = (ax, ay, px, py, pt, aerial, kind)
        elif aerial and not defending:
            deficit = est - pt
            if deficit <= 0.75 and deficit < stage_def:
                stage_def = deficit
                stage = (ax, ay, px, py, pt, True, "aerial")
    return best, stage


def threat_time(path, own_line):
    for px, py, pvx, pvy, pt in path:
        if GOAL_Y1 - 0.4 <= py <= GOAL_Y2 + 0.4:
            if own_line < 0 and px <= own_line:
                return pt
            if own_line > 0 and px >= own_line:
                return pt
    return None


def steer_behind(cx, cy, bx, by, ux, uy, behind_d=2.4):
    """Steer to a point behind the ball (opposite the target) without crossing it."""
    tx, ty = bx - ux * behind_d, by - uy * behind_d
    dx, dy = tx - cx, ty - cy
    d = length(dx, dy)
    if d < 1e-3:
        return 0.0, 0.0
    sx, sy = dx / d, dy / d
    rx, ry = cx - bx, cy - by
    rd = length(rx, ry)
    dot = rx * ux + ry * uy
    if dot > 0.0 and rd < 6.0:
        px, py = rx - dot * ux, ry - dot * uy
        pl = length(px, py)
        if pl < 0.6:
            side = 1.0 if by < 12.8 else -1.0
            px, py = -uy * side, ux * side
            pl = 1.0
        sx, sy = px / pl + sx * 0.35, py / pl + sy * 0.35
        sl = length(sx, sy)
        if sl > 1e-3:
            sx, sy = sx / sl, sy / sl
    return sx, sy


def jump_time_for_height(y):
    """Time for a held jump + boost to raise the car center from CAR_Y to y."""
    if y <= CAR_Y:
        return 0.0
    t1 = 0.233
    a1 = 24.0 + 21.5 - CAR_G
    y1 = CAR_Y + 4.0 * t1 + 0.5 * a1 * t1 * t1
    v1 = 4.0 + a1 * t1
    if y <= y1:
        disc = 16.0 + 2.0 * a1 * (y - CAR_Y)
        return (-4.0 + math.sqrt(disc)) / a1
    a2 = 21.5 - CAR_G
    disc = v1 * v1 + 2.0 * a2 * (y - y1)
    if disc < 0:
        return None
    return t1 + (-v1 + math.sqrt(disc)) / a2


def bucket_key(car, ball, opps=None):
    bx, by, bvx, bvy = ball
    cx, cy = car.x, car.y
    sign = 1 if car.team == 1 else -1
    zone = 0 if bx * sign < -2 else (2 if bx * sign > 2 else 1)
    height = 1 if by >= 4.2 else 0
    dist = 1 if length(bx - cx, by - cy) > 10 else 0
    near = "N"
    for ox, oy in (opps or []):
        if length(ox - bx, oy - by) < 4.5:
            near = "R"
            break
    fast = "F" if length(bvx, bvy) > 14 else "S"
    deep = "D" if bx * sign < -12 else "A"
    return "%d%d%d%s%s%s" % (zone, height, dist, near, fast, deep)


def learn_avg(table, key, action):
    row = table.get(key)
    if not row:
        return 0.5
    n, s = row.get(action, (0, 0.0))
    return (s + 0.5) / (n + 1)


def learn_record(table, key, action, reward):
    row = table.setdefault(key, {})
    n, s = row.get(action, (0, 0.0))
    row[action] = (n + 1, s + reward)


def pass_target(bx, by, cx, cy, mates, opps, sign):
    """Team pass: mate ahead of the ball with a clear lane. Returns the lead target."""
    best = None
    best_prog = 1e9
    for m in mates:
        if (m.x - bx) * sign < 1.5 or (m.x - cx) * sign < 1.0:
            continue
        dx, dy = m.x - bx, m.y - by
        dl = length(dx, dy)
        if dl < 1e-3 or dl > 20.0:
            continue
        ok = True
        for ox, oy in opps:
            t = ((ox - bx) * dx + (oy - by) * dy) / (dl * dl)
            t = 0.0 if t < 0 else (1.0 if t > 1 else t)
            if length(ox - (bx + dx * t), oy - (by + dy * t)) < 2.5:
                ok = False
                break
        if not ok:
            continue
        prog = (m.x - bx) * sign
        if prog < best_prog:
            best_prog = prog
            best = (m.x + m.vx * 0.25, m.y + m.vy * 0.25)
    return best


def decide_bot(car, ball, path, cfg, now, mates=None, team_size=1):
    """Port of the Lua decide() for 1v1 / 2v2. Returns sx, sy, jp, jh, boost, action."""
    cx, cy, cvx, cvy = car.x, car.y, car.vx, car.vy
    bx, by, bvx, bvy = ball
    grounded = car.grounded
    in_air = not grounded
    own_line = -GOAL_X if car.team == 1 else GOAL_X
    opp_line = GOAL_X if car.team == 1 else -GOAL_X
    tx, ty = opp_line, 12.8
    if cfg.get("aim_post"):
        ty = GOAL_BOTTOM + 1.9 if (bx + by) % 2 < 1 else GOAL_TOP - 1.9
    if cfg.get("kick_aim") and abs(bx) < 0.9 and by < 2.6 and abs(bvx) < 0.4 and abs(bvy) < 0.4:
        ty = GOAL_BOTTOM + 1.9 if (car.team % 2 == 1) else GOAL_TOP - 1.9
    opps = cfg.get("_opps") or []
    threat = threat_time(path, own_line) if cfg.get("keeper", True) else None
    defending = threat is not None
    if not defending and cfg.get("keeper", True):
        ng = cfg.get("near_goal", 7.0)
        if cfg.get("tempo", False):
            if cfg.get("_lead", 0) >= 2:
                ng = cfg.get("near_goal_lead", 10.0)
            elif cfg.get("_lead", 0) <= -2:
                ng = cfg.get("near_goal_chase", 5.0)
        if abs(bx - own_line) < ng and by < 12.0:
            defending = True

    pass_on = False
    if team_size > 1 and mates and (not defending) and cfg.get("team_pass", False):
        pt = pass_target(bx, by, cx, cy, mates, opps, 1 if car.team == 1 else -1)
        if pt:
            tx, ty = pt
            pass_on = True

    if in_air:
        action = "AIR"
        if now < car.pancake_until:
            action = "PANCAKE KICKOFF"
        gdx, gdy = tx - bx, ty - by
        gl = length(gdx, gdy)
        ux, uy = (gdx / gl, gdy / gl) if gl > 1e-3 else (0.0, 0.0)
        dx, dy = bx + bvx * 0.05 - cx, by + bvy * 0.05 - cy
        d = length(dx, dy)
        align = ((dx / d) * ux + (dy / d) * uy) if d > 1e-3 else 0.0
        nx, ny = (dx / d, dy / d) if d > 1e-3 else (0.0, 0.0)
        if defending:
            # clear the ball away from our goal: push from the goal side
            ox, oy = own_line, 12.8
            cdx, cdy = bx - ox, by - oy
            cl = length(cdx, cdy)
            cux, cuy = (cdx / cl, cdy / cl) if cl > 1e-3 else (1.0 if own_line < 0 else -1.0, 0.0)
            n_align = nx * cux + ny * cuy
        else:
            n_align = nx * ux + ny * uy
        if d < 3.3 and n_align > 0.5:
            sx, sy = nx, ny
        else:
            if defending:
                sx, sy = steer_behind(cx, cy, bx, by, cux, cuy)
            else:
                sx, sy = steer_behind(cx, cy, bx, by, ux, uy)
        reserve = 10 if d < 6 else 30
        boost = car.boost > reserve and d > 1.5 and (n_align > 0.5 or d > 5.0) and ((now - car.jumpT) > 0.12 or d > 2.5)
        jh = (now - car.jumpT) < 0.22
        jp = False
        can_flip = car.dodges > 0 and (now - car.jumpT) > 0.12
        if now < car.gold_until and d < 3.3 and can_flip:
            jp = True
            sx, sy = -nx, -ny
            car.gold_until = 0.0
            action = "GOLD KICKOFF"
        elif d < 3.3 and can_flip and n_align > cfg.get("flip_align", 0.85):
            jp = True
            action = "AERIAL"
        if action == "AIR":
            action = "FLY"
        return sx, sy, jp, jh, boost, action

    sign = 1 if car.team == 1 else -1
    allow_air = cfg.get("allow_air", cfg.get("ai_brain", False) and cfg.get("mech", 0) >= 1)
    flip_shot = cfg.get("flip_shot", cfg.get("mech", 0) >= 1)
    keeper_duty = True
    if defending and team_size > 1 and mates and cfg.get("one_keeper", False):
        my_goal_d = length(cx - own_line, cy - 12.8)
        for m in mates:
            if length(m.x - own_line, m.y - 12.8) < my_goal_d - 0.5:
                keeper_duty = False
                break
    if defending and keeper_duty and cfg.get("keeper_block", True):
        gx = own_line + sign * cfg.get("block_depth", 2.5)
        cross_y, cross_t = None, None
        for px, py, pvx, pvy, pt in path:
            if (sign == 1 and px <= gx) or (sign == -1 and px >= gx):
                cross_y, cross_t = py, pt
                break
        cy_cross = cross_y if cross_y is not None else by
        want_y = clamp(cy_cross, CAR_Y, 10.5)
        dxk, dyk = gx - cx, want_y - cy
        dk = length(dxk, dyk)
        high = cy_cross > 4.2
        jp = jh = False
        jt = jump_time_for_height(cy_cross) if high else None
        if cfg.get("keeper_jump", True) and high and jt is not None and car.jumpT < 0 and cross_t is not None and cross_t <= jt + cfg.get("keep_margin", 0.05) and dk < 14.0 and car.boost > cfg.get("keep_boost", 30):
            jp = True
            jh = True
            car.jumpT = now
        sxk, syk = (dxk / dk, dyk / dk) if dk > 0.8 else (0.0, 0.0)
        boost = (high or dk > 4.0) and car.boost > 30
        return sxk, syk, jp, jh, boost, "KEEPER"
    kickoff = abs(bx) < 0.9 and by < 2.6 and abs(bvx) < 0.4 and abs(bvy) < 0.4
    if kickoff and not car.in_kickoff:
        car.in_kickoff = True
        car.kick_strat = cfg.get("kick_strat", "SIMPLE")
        car.fake_armed = car.kick_strat == "FAKE"
    elif not kickoff:
        car.in_kickoff = False
    if car.kick_strat == "FAKE" and car.fake_armed and length(bx - cx, by - cy) < cfg.get("fake_d", 4.6):
        car.fake_armed = False
        car.fake_until = now + cfg.get("fake_t", 0.5)
    if now < car.fake_until:
        ax, ay = cx - bx, cy - by
        al = length(ax, ay)
        if al > 1e-3:
            return ax / al, ay / al, False, False, False, "FAKE KICKOFF"
        return 0.0, 0.0, False, False, False, "FAKE KICKOFF"
    if team_size > 1 and (not defending) and mates and cfg.get("support", True):
        my_d = length(bx - cx, by - cy)
        margin = cfg.get("support_margin", 4.5 - 2.5 * cfg.get("aggro", 1.0))
        closer = False
        for m in mates:
            if length(m.x - bx, m.y - by) + margin < my_d:
                closer = True
                break
        if closer:
            home_x = bx - sign * cfg.get("support_x", 7.0)
            if sign == 1:
                home_x = clamp(home_x, -18.0, 4.0)
            else:
                home_x = clamp(home_x, -4.0, 18.0)
            hx, hy = home_x - cx, cfg.get("support_y", 2.0) - cy
            hd = length(hx, hy)
            if hd > 1.2:
                return hx / hd, hy / hd, False, False, False, "SUPPORT"
            return 0.0, 0.0, False, False, False, "SUPPORT"
    air_bonus, ground_bonus = 0.0, 0.0
    table = cfg.get("_learn")
    if cfg.get("learn") and table is not None:
        bkey = bucket_key(car, ball, opps)
        av = learn_avg(table, bkey, "aerial")
        gv = learn_avg(table, bkey, "ground")
        air_bonus = (av - 0.5) * 0.8
        ground_bonus = (gv - 0.5) * 0.8
        if av < 0.42 and gv > av:
            allow_air = False
        eps = cfg.get("explore", 0.05)
        rng = cfg.get("_rng")
        if eps > 0 and rng is not None:
            air_bonus += rng.uniform(-eps, eps)
            ground_bonus += rng.uniform(-eps, eps)
    plan, stage = search_plan(path, cx, cy, tx, ty, own_line, defending, opps, allow_air, air_bonus, ground_bonus, cfg.get("ground_off", 2.35), cfg.get("max_air", 30.0), cfg.get("bounce_bonus", 0.0))

    sx, sy, jp, jh, boost = 0.0, 0.0, False, False, False
    action = "CHASE"
    if plan:
        ax, ay, px, py, pt, aerial, kind = plan
        dx, dy = ax - cx, ay - cy
        d = length(dx, dy)
        if d > 1e-3:
            sx, sy = dx / d, dy / d
        boost = defending and d > 3.5 and car.boost > 30
        bp = length(px - cx, py - cy)
        if kickoff and car.kick_strat == "SLOW":
            opp_near = any(length(ox - bx, oy - by) < 2.8 for ox, oy in (cfg.get("_opps") or []))
            if bp > 2.6 and not opp_near:
                sx, sy = sx * 0.55, sy * 0.55
                boost = False
        if kickoff and car.kick_strat == "PANCAKE" and bp < 4.4 and car.jumpT < 0:
            jp = True
            jh = True
            car.jumpT = now
            car.pancake_until = now + 0.85
            action = "PANCAKE KICKOFF"
        elif kickoff and car.kick_strat == "GOLD" and bp < cfg.get("gold_bp", 2.4) and car.jumpT < 0:
            jp = True
            car.jumpT = now
            car.gold_until = now + cfg.get("gold_time", 0.6)
            action = "GOLD KICKOFF"
        gdx, gdy = tx - bx, ty - by
        gl = length(gdx, gdy)
        ux, uy = (gdx / gl, gdy / gl) if gl > 1e-3 else (0.0, 0.0)
        tbx, tby = bx - cx, by - cy
        tbd = length(tbx, tby)
        align = ((tbx / tbd) * ux + (tby / tbd) * uy) if tbd > 1e-3 else 0.0
        if defending:
            action = "KEEPER"
        elif kind == "aerial":
            if py >= 8.0:
                action = "CEILING SHOT"
            elif abs(px) > 22.0:
                action = "BACKBOARD"
            else:
                action = "AERIAL"
        elif kind == "bounce":
            action = "BOUNCE SHOT"
        else:
            action = "ATTACK"
        if kind == "aerial":
            if cfg.get("jump_lead") == "height":
                lead = jump_time_for_height(py)
                if lead is not None:
                    lead += 0.06
                hd = abs(px - car.x)
                vh = py - car.y
                ok_lead = False
                if lead is not None and lead < 0.72:
                    lead = 0.72
                    ok_lead = length(hd, vh) <= 9.0
                elif lead is not None:
                    ok_lead = hd <= min(12.0, 14.5 * lead + 2.0) and vh <= 25.0
                if ok_lead:
                    lead = max(0.15, lead + cfg.get("jump_off", 0.0))
                    ok_lead = pt <= lead
            else:
                ok_lead = pt < cfg.get("jump_t", 0.72) and bp < cfg.get("jump_bp", 9.0)
            if ok_lead and car.jumpT < 0:
                jp = True
                car.jumpT = now
                jh = True
        elif flip_shot and bp < cfg.get("flip_bp", 2.8) and car.jumpT < 0 and (now - car.flipShotAt) > 1.0 and align > 0.5:
            jp = True
            car.jumpT = now
            car.flipShotAt = now
            jh = False
            action = "FLIP SHOT"
        elif flip_shot and 2.8 <= bp < cfg.get("flick_bp", 3.6) and length(car.vx, car.vy) < cfg.get("flick_speed", 4.0) and any(length(ox - bx, oy - by) < 4.5 for ox, oy in opps) and car.jumpT < 0 and (now - car.flipShotAt) > 1.0 and align > 0.5:
            jp = True
            car.jumpT = now
            car.flipShotAt = now
            jh = False
            action = "DRIBBLE FLICK"
    else:
        gdx, gdy = tx - bx, ty - by
        gl = length(gdx, gdy)
        ux, uy = (gdx / gl, gdy / gl) if gl > 1e-3 else (0.0, 0.0)
        tbx, tby = bx - cx, by - cy
        tbd = length(tbx, tby)
        align = ((tbx / tbd) * ux + (tby / tbd) * uy) if tbd > 1e-3 else 0.0
        if by <= 3.5 and align < 0.2:
            sx, sy = steer_behind(cx, cy, bx, by, ux, uy)
        else:
            dx, dy = bx - cx, by - cy
            d = length(dx, dy)
            if d > 1e-3:
                sx, sy = dx / d, dy / d
        boost = defending and car.boost > 30
        if defending:
            action = "KEEPER"
    return sx, sy, jp, jh, boost, action


def decide_rival(car, ball, path, now, rng, skill=1.0, style="chaser"):
    cx, cy = car.x, car.y
    bx, by, bvx, bvy = ball
    own_line = GOAL_X if car.team == 2 else -GOAL_X
    target_x = -GOAL_X if car.team == 2 else GOAL_X
    if style == "keeper":
        sign = 1 if car.team == 2 else -1
        if abs(bx - own_line) < 6.0 and by < 8.0:
            tx, ty = bx, by
        else:
            tx, ty = own_line - sign * 2.5, clamp(by, CAR_Y, 10.5)
        dx, dy = tx - cx, ty - cy
        d = length(dx, dy)
        sx, sy = (dx / d, dy / d) if d > 1e-3 else (0.0, 0.0)
        return sx, sy, False, False, d > 4.0 and car.boost > 30, "RIVAL KEEPER"
    # intercept: first path point we can reach
    best, best_t = None, 1e9
    for i in range(1, len(path), 6):
        px, py, pvx, pvy, pt = path[i]
        if py > 12:
            continue
        d = length(px - cx, py - cy)
        if d / 14.0 + 0.12 <= pt and pt < best_t:
            best_t = pt
            best = (px, py)
    if best is None:
        best = (bx, by)
    dx, dy = best[0] - cx, best[1] - cy
    d = length(dx, dy)
    sx, sy = (dx / d, dy / d) if d > 1e-3 else (0.0, 0.0)
    jp, jh, boost = False, False, False
    if not car.grounded:
        jh = (now - car.jumpT) < 0.22
        if length(bx - cx, by - cy) < 3.3 and car.dodges > 0 and (now - car.jumpT) > 0.12:
            jp = True
        boost = car.boost > 10 and by > cy
    else:
        jump_p = 0.85 if style == "aerial" else 0.5
        if by > 4.5 and length(bx - cx, by - cy) < 7.0 and car.jumpT < 0 and rng.random() < jump_p * skill:
            jp = True
            car.jumpT = now
            jh = True
    return sx, sy, jp, jh, boost, "RIVAL"


def step_car(car, sx, sy, jp, jh, boost, now, dt, tokens_on=True):
    # Tuning.lua: jumpImpulseScale 4, jumpForceScale 24, jumpForceTime 0.233,
    # maxDriveSpeed 14.5, boostForceScale 21.5, maxBoostSpeed 22, boostBurnRate 40,
    # boostRegenRate 45 on the ground, car gravity 9.81 (ball is 9.81 * 0.9).
    if jp:
        if car.grounded:
            car.vy = 4.0
            car.grounded = False
            car.dodges = 1
            car.jumpT = now
        elif car.dodges > 0 and (now - car.jumpT) > 0.12:
            car.dodges = 0
            car.vx += sx * 10.0
            car.vy += sy * 10.0
            car.flipUntil = now + 0.2
    if car.grounded:
        car.vx += sx * 38.0 * dt
        car.vy = 0.0
        maxv = 14.5
        sp = abs(car.vx)
        if sp > maxv:
            car.vx = math.copysign(maxv, car.vx)
        if abs(sx) < 0.05:
            car.vx *= 0.97
        car.y = CAR_Y
        car.boost = min(100.0, car.boost + 45.0 * dt)
    else:
        car.vy -= CAR_G * dt
        if jh and (now - car.jumpT) <= 0.233:
            car.vy += 24.0 * dt
        car.vx += sx * 12.0 * dt
        car.vy += sy * 12.0 * dt
        if boost and car.boost > 0:
            car.vx += sx * 21.5 * dt
            car.vy += sy * 21.5 * dt
            car.boost = max(0.0, car.boost - 40.0 * dt)
        sp = length(car.vx, car.vy)
        if sp > 22.0:
            car.vx *= 22.0 / sp
            car.vy *= 22.0 / sp
        if car.y <= CAR_Y and car.vy <= 0:
            car.y = CAR_Y
            car.vy = 0.0
            car.grounded = True
            car.dodges = 1
    car.x += car.vx * dt
    car.y += car.vy * dt
    if car.x < -24.6:
        car.x = -24.6
        car.vx = 0.0
    if car.x > 24.6:
        car.x = 24.6
        car.vx = 0.0
    if car.y > WALL_TOP - 1.5:
        car.y = WALL_TOP - 1.5
        car.vy = min(0.0, car.vy)
    if car.grounded:
        car.jumpT = -99.0 if (now - car.jumpT) > 0.45 else car.jumpT


def hit_ball(car, ball, now, rng, noise=0.0):
    """Vehicle.actionShot: ball.v += normal * force (dodge 20, jump 15)."""
    bx, by, bvx, bvy = ball
    dx, dy = bx - car.x, by - car.y
    d = length(dx, dy)
    if d > BALL_R + CAR_R or car.hit_cd > 0:
        return ball, False
    nx, ny = (dx / d, dy / d) if d > 1e-6 else (0.0, 1.0)
    flipping = now < car.flipUntil
    force = 20.0 if flipping else 15.0
    ang = math.atan2(ny, nx) + math.radians(rng.gauss(0, noise))
    bvx += math.cos(ang) * force
    bvy += math.sin(ang) * force
    sp = length(bvx, bvy)
    if sp > 28.0:
        bvx *= 28.0 / sp
        bvy *= 28.0 / sp
    ball = (bx + nx * 0.3, by + ny * 0.3, bvx, bvy)
    car.vx *= 0.7
    car.vy *= 0.7
    car.hit_cd = 0.15
    return ball, True


def step_ball(ball, dt):
    bx, by, bvx, bvy = ball
    bvy -= G * dt
    bx += bvx * dt
    by += bvy * dt
    sp = length(bvx, bvy)
    if sp > SOFT_CAP:
        drag = SOFT_DRAG * dt
        bvx -= bvx / sp * drag
        bvy -= bvy / sp * drag
    bx, by, bvx, bvy = _ball_walls(bx, by, bvx, bvy)
    return (bx, by, bvx, bvy)


def govern_boost(car, ball, action, want, cfg):
    if not want:
        return False
    if action in ("AERIAL", "FLY", "KEEPER") and car.boost > 30 and car.boost_tokens >= 1.3:
        if action == "KEEPER":
            return True
        dx, dy = ball[0] - car.x, ball[1] - car.y
        dl = length(dx, dy)
        if dl > 1e-3:
            closing = ((car.vx - ball[2]) * dx + (car.vy - ball[3]) * dy) / dl
            return closing < cfg.get("closing", 14.0)
    return False


def run_match(cfg, seed=1):
    rng = random.Random(seed)
    cfg["_rng"] = rng
    team_size = int(cfg.get("team_size", 1))
    bot = Car(-12.0, CAR_Y, 1)
    bot.flipShotAt = -99.0
    rival = Car(12.0, CAR_Y, 2)
    rival.flipShotAt = -99.0
    mates = []
    rivals_extra = []
    if team_size >= 2:
        mates.append(Car(-8.0, CAR_Y, 1))
    if team_size >= 3:
        mates.append(Car(-4.0, CAR_Y, 1))
    for mc in mates:
        mc.flipShotAt = -99.0
    if team_size >= 2:
        rivals_extra.append(Car(8.0, CAR_Y, 2))
    if team_size >= 3:
        rivals_extra.append(Car(4.0, CAR_Y, 2))
    ball = (0.0, 1.5, 0.0, 0.0)
    goals_for = goals_against = 0
    path = None
    path_age = 99
    last_my = 0
    last_op = 0
    play = None
    last_rec = None
    for tick in range(TICKS):
        now = tick * DT
        kickoff_now = abs(ball[0]) < 0.9 and ball[1] < 2.6 and abs(ball[2]) < 0.4 and abs(ball[3]) < 0.4
        if bot.kick_pending and now - bot.kick_at > 8.0:
            bot.kick_pending = False
        if abs(ball[0]) > 1.5 or abs(ball[2]) > 1.0 or abs(ball[3]) > 1.0:
            bot.kick_armed = True
        if bot.kick_armed and kickoff_now:
            bot.kick_armed = False
            bot.kick_pending = True
            bot.kick_at = now
        cfg["_opps"] = [(rival.x, rival.y)]
        cfg["_lead"] = goals_for - goals_against
        if path_age >= 2 or path is None:
            path = predict_ball(*ball)
            path_age = 0
        path_age += 1
        # bot
        sx, sy, jp, jh, boost, action = decide_bot(bot, ball, path, cfg, now, mates if mates else None, team_size)
        if jp and cfg.get("learn"):
            play = {
                "t": now,
                "key": bucket_key(bot, ball, cfg.get("_opps")),
                "action": "aerial" if action == "AERIAL" else "ground",
                "touched": False,
                "gf0": goals_for,
            }
        if cfg.get("ground_only"):
            jp = jh = boost = False
        # boost governor (token bucket)
        if bot.grounded:
            bot.boost = min(100.0, bot.boost + 45.0 * DT)
        boost = govern_boost(bot, ball, action, boost, cfg)
        if boost:
            bot.boost_tokens -= 40.0 * DT
            bot.boost_spent += 40.0 * DT
        elif bot.grounded:
            bot.boost_tokens = min(30.0, bot.boost_tokens + 30.0 * DT)
        if jp and action == "AERIAL" and not bot.grounded:
            pass
        if jp and action == "AERIAL" and bot.grounded:
            bot.aerial_tries += 1
            bot.play_aerial = True
            bot.play_touched = False
        # rival
        if cfg.get("selfplay"):
            rsx, rsy, rjp, rjh, rboost, raction = decide_bot(rival, ball, path, cfg, now)
            if rival.grounded:
                rival.boost = min(100.0, rival.boost + 45.0 * DT)
            rboost = govern_boost(rival, ball, raction, rboost, cfg)
            if rboost:
                rival.boost_tokens -= 40.0 * DT
            elif rival.grounded:
                rival.boost_tokens = min(30.0, rival.boost_tokens + 30.0 * DT)
        else:
            rsx, rsy, rjp, rjh, rboost, _ = decide_rival(rival, ball, path, now, rng, cfg.get("rival_skill", 1.0), cfg.get("rival_style", "chaser"))
        mate_dec = []
        for mi, mc in enumerate(mates):
            others = [bot] + [o for oi, o in enumerate(mates) if oi != mi]
            mate_dec.append(decide_bot(mc, ball, path, cfg, now, others, team_size))
        rival_dec = []
        for rc in rivals_extra:
            rival_dec.append(decide_rival(rc, ball, path, now, rng, cfg.get("rival_skill", 1.0)))
        # physics substeps
        for _ in range(SUB):
            sdt = DT / SUB
            step_car(bot, sx, sy, jp if _ == 0 else False, jh, boost, now, sdt)
            step_car(rival, rsx, rsy, rjp if _ == 0 else False, rjh, rboost, now, sdt)
            for mi, mc in enumerate(mates):
                md = mate_dec[mi]
                step_car(mc, md[0], md[1], md[2] if _ == 0 else False, md[3], md[4], now, sdt)
            for ri, rc in enumerate(rivals_extra):
                rd = rival_dec[ri]
                step_car(rc, rd[0], rd[1], rd[2] if _ == 0 else False, rd[3], rd[4], now, sdt)
            ball = step_ball(ball, sdt)
            ball, hit_b = hit_ball(bot, ball, now, rng, noise=cfg.get("noise", 1.5))
            if hit_b:
                bot.touches += 1
                if play is not None:
                    play["touched"] = True
                if action == "KEEPER":
                    bot.keeper_touches += 1
                if bot.play_aerial and not bot.play_touched:
                    bot.aerial_hits += 1
                bot.play_touched = True
            ball, hit_r = hit_ball(rival, ball, now, rng, noise=3.0)
            for mc in mates:
                ball, _ = hit_ball(mc, ball, now, rng, noise=2.0)
            for rc in rivals_extra:
                ball, _ = hit_ball(rc, ball, now, rng, noise=3.0)
        if cfg.get("learn") and play is not None and now - play["t"] > 1.3:
            reward = (1.0 if goals_for > play["gf0"] else 0.0) + (0.5 if play["touched"] else 0.0)
            lt = cfg.get("_learn")
            if lt is None:
                lt = {}
                cfg["_learn"] = lt
            learn_record(lt, play["key"], play["action"], reward)
            last_rec = {"key": play["key"], "action": play["action"], "at": now}
            play = None
        bot.hit_cd = max(0.0, bot.hit_cd - DT)
        rival.hit_cd = max(0.0, rival.hit_cd - DT)
        for mc in mates:
            mc.hit_cd = max(0.0, mc.hit_cd - DT)
        for rc in rivals_extra:
            rc.hit_cd = max(0.0, rc.hit_cd - DT)
        if action == "KEEPER" and abs(bot.x - (-GOAL_X)) > 12:
            bot.out_of_pos += DT
        # goals
        bx, by, bvx, bvy = ball
        if bx >= GOAL_X and GOAL_Y1 <= by <= GOAL_Y2:
            goals_for += 1
            if bot.kick_pending:
                bot.kick_wins += 1
                bot.kick_pending = False
            reset_cars = [(bot, -12.0), (rival, 12.0)]
            for i, mc in enumerate(mates):
                reset_cars.append((mc, -8.0 + 4.0 * i))
            for i, rc in enumerate(rivals_extra):
                reset_cars.append((rc, 8.0 - 4.0 * i))
            for car, px in reset_cars:
                car.x, car.y, car.vx, car.vy = px, CAR_Y, 0.0, 0.0
                car.grounded, car.dodges, car.jumpT, car.boost = True, 1, -99.0, 100.0
            ball = (0.0, 1.5, 0.0, 0.0)
            path = None
        elif bx <= -GOAL_X and GOAL_Y1 <= by <= GOAL_Y2:
            goals_against += 1
            if bot.kick_pending:
                bot.kick_losses += 1
                bot.kick_pending = False
            if cfg.get("learn") and last_rec and now - last_rec["at"] < 2.5:
                lt = cfg.get("_learn")
                if lt is None:
                    lt = {}
                    cfg["_learn"] = lt
                learn_record(lt, last_rec["key"], last_rec["action"], -0.5)
                last_rec = None
            reset_cars = [(bot, -12.0), (rival, 12.0)]
            for i, mc in enumerate(mates):
                reset_cars.append((mc, -8.0 + 4.0 * i))
            for i, rc in enumerate(rivals_extra):
                reset_cars.append((rc, 8.0 - 4.0 * i))
            for car, px in reset_cars:
                car.x, car.y, car.vx, car.vy = px, CAR_Y, 0.0, 0.0
                car.grounded, car.dodges, car.jumpT, car.boost = True, 1, -99.0, 100.0
            ball = (0.0, 1.5, 0.0, 0.0)
            path = None
    return {
        "gf": goals_for,
        "ga": goals_against,
        "touches": bot.touches,
        "aerial_tries": bot.aerial_tries,
        "aerial_hits": bot.aerial_hits,
        "boost": bot.boost_spent,
        "keeper_touches": bot.keeper_touches,
        "out_of_pos": bot.out_of_pos,
        "kick_wins": bot.kick_wins,
        "kick_losses": bot.kick_losses,
    }


def summarize(cfg, matches=60):
    tot = {"gf": 0, "ga": 0, "touches": 0, "aerial_tries": 0, "aerial_hits": 0, "boost": 0, "keeper_touches": 0, "out_of_pos": 0, "kick_wins": 0, "kick_losses": 0}
    wins = draws = losses = 0
    for m in range(matches):
        r = run_match(cfg, seed=1000 + m)
        for k in tot:
            tot[k] += r[k]
        if r["gf"] > r["ga"]:
            wins += 1
        elif r["gf"] == r["ga"]:
            draws += 1
        else:
            losses += 1
    n = float(matches)
    return {
        "wins": wins, "draws": draws, "losses": losses,
        "gf": tot["gf"] / n, "ga": tot["ga"] / n,
        "touches": tot["touches"] / n,
        "aerial_tries": tot["aerial_tries"] / n,
        "aerial_hits": tot["aerial_hits"] / n,
        "boost": tot["boost"] / n,
        "keeper_touches": tot["keeper_touches"] / n,
        "out_of_pos": tot["out_of_pos"] / n,
        "kick_wins": tot["kick_wins"] / n,
        "kick_losses": tot["kick_losses"] / n,
    }


CONFIGS = [
    ("safe (ground, keeper)", {"ai_brain": False, "mech": 0, "keeper": True}),
    ("ai brain (aerial)", {"ai_brain": True, "mech": 3, "keeper": True}),
    ("ai brain, height jump", {"ai_brain": True, "mech": 3, "keeper": True, "jump_lead": "height"}),
    ("ai brain, no keeper", {"ai_brain": True, "mech": 3, "keeper": False}),
    ("safe, no keeper", {"ai_brain": False, "mech": 0, "keeper": False}),
    ("ground only", {"ai_brain": True, "mech": 3, "keeper": True, "ground_only": True}),
    ("2v2 safe", {"keeper": True, "team_size": 2}),
    ("3v3 safe", {"keeper": True, "team_size": 3}),
]


def main():
    matches = 24
    if "--matches" in sys.argv:
        matches = int(sys.argv[sys.argv.index("--matches") + 1])
    if "--smoke" in sys.argv:
        safe = run_match({"ai_brain": False, "mech": 0, "keeper": True}, seed=1000)
        brain = run_match({"ai_brain": True, "mech": 3, "keeper": True}, seed=1000)
        if safe["touches"] <= 0 or brain["touches"] <= 0 or safe["gf"] < 0 or brain["gf"] < 0:
            print("SIM smoke FAILED safe=%s brain=%s" % (safe, brain))
            sys.exit(1)
        print("SIM smoke OK safe=%d-%d brain=%d-%d" % (safe["gf"], safe["ga"], brain["gf"], brain["ga"]))
        return
    if "--aerial-lab" in sys.argv:
        base = {"ai_brain": True, "mech": 3, "keeper": True, "jump_lead": "height"}
        offs = [-0.08, 0.0, 0.08]
        rows = []
        for off in offs:
            cfg = dict(base)
            cfg["jump_off"] = off
            r = summarize(cfg, matches)
            rows.append((off, r))
        print("| jump lead offset | aerial tries | aerial hits | hit rate | goals for | goals against |")
        print("|---|---|---|---|---|---|")
        for off, r in rows:
            rate = (r["aerial_hits"] / r["aerial_tries"]) if r["aerial_tries"] > 0 else 0.0
            print("| %+.2f s | %.2f | %.2f | %.0f%% | %.2f | %.2f |" % (off, r["aerial_tries"], r["aerial_hits"], rate * 100, r["gf"], r["ga"]), flush=True)
        best_i, best_score = 1, -1.0
        for i, (off, r) in enumerate(rows):
            score = (r["aerial_hits"] + 1.0) / (r["aerial_tries"] + 2.0)
            if score > best_score + 1e-9:
                best_i, best_score = i, score
        print("AERIAL LAB best %+.2f s  score %.2f" % (offs[best_i], best_score))
        return
    if "--pass-lab" in sys.argv:
        print("| config | team pass | W-D-L | goals for | goals against | touches |")
        print("|---|---|---|---|---|---|")
        for name, base in (("2v2 safe", {"keeper": True, "team_size": 2}), ("2v2 brain", {"ai_brain": True, "mech": 3, "keeper": True, "team_size": 2})):
            for on in (False, True):
                cfg = dict(base)
                cfg["team_pass"] = on
                r = summarize(cfg, matches)
                print("| %s | %s | %d-%d-%d | %.2f | %.2f | %.1f |" % (name, "on" if on else "off", r["wins"], r["draws"], r["losses"], r["gf"], r["ga"], r["touches"]), flush=True)
        return
    if "--kick-lab" in sys.argv:
        base = {"ai_brain": True, "mech": 3, "keeper": True, "jump_lead": "height"}
        print("| kickoff | kickoff wins | kickoff losses | win rate | goals for | goals against |")
        print("|---|---|---|---|---|---|")
        for strat in ("SIMPLE", "FAKE", "GOLD", "PANCAKE", "SLOW"):
            cfg = dict(base)
            cfg["kick_strat"] = strat
            r = summarize(cfg, matches)
            kw, kl = r["kick_wins"], r["kick_losses"]
            rate = (kw / (kw + kl)) if (kw + kl) > 0 else 0.0
            print("| %s | %.2f | %.2f | %.0f%% | %.2f | %.2f |" % (strat, kw, kl, rate * 100, r["gf"], r["ga"]), flush=True)
        return
    if "--sweep" in sys.argv:
        base = {"ai_brain": True, "mech": 3, "keeper": True}
        rows = []
        for key, vals in (("jump_t", [0.5, 0.6, 0.72, 0.85]), ("jump_bp", [5.5, 7.2, 9.0, 11.0]), ("closing", [8.0, 11.0, 14.0, 20.0]), ("flip_bp", [2.2, 2.8, 3.4]), ("flip_align", [0.7, 0.85, 0.92])):
            for v in vals:
                cfg = dict(base)
                cfg[key] = v
                rows.append(("%s=%s" % (key, v), cfg))
        print("| setting | W-D-L | goals for | goals against | touches | aerial tries | aerial hits | boost | keeper touches |")
        print("|---|---|---|---|---|---|---|---|---|")
        for name, cfg in rows:
            r = summarize(cfg, matches)
            print("| %s | %d-%d-%d | %.2f | %.2f | %.1f | %.2f | %.2f | %.0f | %.1f |" % (
                name, r["wins"], r["draws"], r["losses"], r["gf"], r["ga"], r["touches"], r["aerial_tries"], r["aerial_hits"], r["boost"], r["keeper_touches"]), flush=True)
        return
    print("| config | W-D-L | goals for | goals against | touches | aerial tries | aerial hits | boost | keeper touches | out of pos |")
    print("|---|---|---|---|---|---|---|---|---|---|")
    for name, cfg in CONFIGS:
        r = summarize(cfg, matches)
        print("| %s | %d-%d-%d | %.2f | %.2f | %.1f | %.2f | %.2f | %.0f | %.1f | %.1fs |" % (
            name, r["wins"], r["draws"], r["losses"], r["gf"], r["ga"], r["touches"], r["aerial_tries"], r["aerial_hits"], r["boost"], r["keeper_touches"], r["out_of_pos"]), flush=True)


if __name__ == "__main__":
    main()
