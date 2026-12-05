#!/usr/bin/env python3
"""Reference simulator for docs/design/match-rules.md (rules v0.2).

Purpose: prove the spec is implementable and unambiguous, validate level files
(initial board generation), and let bot.py estimate pass rates. It is NOT the
shipping implementation (that is GDScript in client/). Rule numbers (R-xxx) in
comments refer to match-rules.md. Python 3.9, stdlib only.

Coordinates: (x, y), origin top-left, y grows downward, gravity pulls to +y.
"""
import json
import os
from collections import deque

HERE = os.path.dirname(os.path.abspath(__file__))
RULES_PATH = os.path.join(HERE, "..", "..", "..", "client", "data", "rules.json")
with open(RULES_PATH) as _f:
    K = json.load(_f)
M32 = 0xFFFFFFFF
SPECIALS = ("line_h", "line_v", "bomb", "color_burst", "falcon")


# ---------------------------------------------------------------- RNG (R-0xx)
class Rng:
    """xorshift32; see match-rules.md section 'RNG'."""

    def __init__(self, seed):
        s = seed & M32
        if s == 0:
            s = K["rng"]["zero_seed_replacement"]
        self.s = s
        for _ in range(K["rng"]["warmup_discards"]):
            self.next_u32()

    def next_u32(self):
        x = self.s
        x ^= (x << 13) & M32
        x ^= x >> 17
        x ^= (x << 5) & M32
        self.s = x
        return x

    def rand_int(self, n):
        return (self.next_u32() >> K["rng"]["range_shift"]) % n

    def clone(self):
        r = Rng.__new__(Rng)
        r.s = self.s
        return r


# ---------------------------------------------------------------------- piece
class Piece:
    __slots__ = ("id", "kind", "special", "hp", "locked", "ing", "vine")

    def __init__(self, pid, kind=0, special=None, hp=0, locked=False, ing=0, vine=False):
        self.id = pid
        self.kind = kind          # 1..6, 0 for color_burst / crate
        self.special = special    # None | line_h | line_v | bomb | color_burst
        self.hp = hp              # >0 => crate
        self.locked = locked
        self.ing = ing            # obstacles.md R-210: ingredient / River Cobblestone item 1..3, 0 = none
        self.vine = vine          # obstacles.md R-230: Grapevine overlay on a plain tile

    @property
    def is_crate(self):
        return self.hp > 0

    def clone(self):
        return Piece(self.id, self.kind, self.special, self.hp, self.locked, self.ing, self.vine)


def combo_name(p, q):
    """R-090..R-099: swap of two specials -> combo id (unordered) or None."""
    sp = (p.special, q.special)
    if "color_burst" in sp:
        if sp[0] == "color_burst" and sp[1] == "color_burst":
            return "burst+burst"
        other = q if p.special == "color_burst" else p
        if other.special in ("line_h", "line_v"):
            return "burst+line"
        if other.special == "bomb":
            return "burst+bomb"
        if other.special == "falcon":
            return "burst+falcon"
        return "burst+tile"
    if p.special and q.special:
        cls = sorted("line" if s in ("line_h", "line_v") else s for s in sp)
        return {("line", "line"): "line+line", ("bomb", "line"): "line+bomb",
                ("bomb", "bomb"): "bomb+bomb", ("falcon", "falcon"): "falcon+falcon",
                ("falcon", "line"): "falcon+line",
                ("bomb", "falcon"): "falcon+bomb"}[tuple(cls)]
    return None


# ------------------------------------------------- spawn bias and assist (m2-specs.md section 2, 3)
def assist_level(streak, thresholds=None):
    """R-321: the assist level A (0..3) for a per-level consecutive fail streak. Monotone, pure."""
    th = thresholds or K["assist"]["thresholds"]
    a = 0
    for i, t in enumerate(th):
        if streak >= t:
            a = i
    return a


def assist_bias_extra(a):
    """R-323: the `assist_extra` of assist level `a`."""
    return K["assist"]["bias_extra"][a]


def hint_idle_ms(a):
    """R-322: view-only hint delay by assist level (never read by the logic, R-145 stays pure)."""
    return K["assist"]["hint_idle_ms_by_level"][a]


def effective_moves(moves, a):
    """R-322: (starting moves incl. assist bonus, bonus). Bonus only at A3:
    ceil(moves * pct / 100) capped at extra_moves_cap. Integer maths."""
    if a < 3:
        return moves, 0
    bonus = min(K["assist"]["extra_moves_cap"], (moves * K["assist"]["extra_moves_pct"] + 99) // 100)
    return moves + bonus, bonus


def effective_extra(author, assist_extra):
    """R-315: e = min(extra_max, author + assist_extra) (R-314 is applied per refill, not here)."""
    return min(K["spawn_bias"]["extra_max"], max(0, author) + max(0, assist_extra))


def bias_weights(w, biased, e):
    """R-313/R-314: effective weights w' for the pool-aligned static weights `w`, the pool indices
    `biased` and the extra `e`. Lowers e by 1 until the lift of the biased kinds is <= max_lift_pp
    percentage points (integer cross-multiplication). Returns (w', e_used)."""
    wmax = K["weights"]["max"]
    biased = set(biased)
    if not biased:
        return list(w), 0
    sw = sum(w)
    sn = sum(w[i] for i in biased)
    while e > 0:
        wp = [min(v + e, wmax) if i in biased else v for i, v in enumerate(w)]
        swp, snp = sum(wp), sum(wp[i] for i in biased)
        # snp/swp - sn/sw > max_lift/100  <=>  (snp*sw - sn*swp) * 100 > max_lift * swp * sw
        if (snp * sw - sn * swp) * 100 > K["spawn_bias"]["max_lift_pp"] * swp * sw:
            e -= 1
            continue
        return wp, e
    return list(w), 0


def next_fail_streak(streak, outcome):
    """R-320 (meta layer): the per-level consecutive fail streak after an attempt ends.
    outcome: "won" (also a win after the +5 ad) -> 0; "failed" (the fail screen was left without a win:
    the +5 offer unused or declined, or the round was lost again after the ad) and "quit_after_move" -> +1;
    "quit_before_move" -> unchanged. Ads (watched, declined, skipped) are not an input."""
    if outcome == "won":
        return 0
    if outcome in ("failed", "quit_after_move"):
        return streak + 1
    if outcome == "quit_before_move":
        return streak
    raise ValueError(outcome)


def attempt_record(game, attempt_no, fail_streak, result, ad_extra_moves_used, ad_life_used):
    """R-328: the local attempt-log record (stored in the save; the last two flags are recorded for QA
    and never read by the assist). `game` is the finished or abandoned Game."""
    return {"level_id": game.level["id"], "attempt_no": attempt_no, "fail_streak": fail_streak,
            "assist": game.assist, "run_seed": game.seed,
            "effective_moves": game.level["moves"] + game.bonus_moves, "bias_extra": game.bias_extra,
            "result": result, "moves_used": game.swaps, "stars": game.stars,
            "ad_extra_moves_used": bool(ad_extra_moves_used), "ad_life_used": bool(ad_life_used)}


def assist_enabled(level):
    """R-325: a level may switch the assist off (`assist.enabled: false`; required on tutorial levels)."""
    return bool(level.get("assist", {}).get("enabled", True))


def _pool_class(seeds, a_friendly):
    """R-325: the eligible seeds, in file order. Rates are compared in integer units of 1e-4
    (round(rate * 10000)); `median2` is twice the median (mean of the two middle values for an even
    count), so no float division is needed. Neutral = |rate - median| <= neutral_band_pts;
    friendly = rate - median >= friendly_min_lift_pts."""
    rs = [int(round(s["rate"] * 10000)) for s in seeds]
    srt = sorted(rs)
    n = len(srt)
    median2 = 2 * srt[n // 2] if n % 2 else srt[n // 2 - 1] + srt[n // 2]
    band = K["assist"]["neutral_band_pts"] * 100
    lift = K["assist"]["friendly_min_lift_pts"] * 100
    out = []
    for s, r in zip(seeds, rs):
        d2 = 2 * r - median2
        if (d2 >= 2 * lift) if a_friendly else (abs(d2) <= 2 * band):
            out.append(s["seed"])
    return out


def select_run_seed(level, streak, assist_on=True):
    """R-325: the run seed of an attempt. Attempt 1 (streak 0), assist off, `assist.enabled: false` or no
    pool -> the file seed. A retry: streak 1 (A0) takes the neutral pool, streaks >= 2 (A1..A3) the friendly
    pool; pick eligible[(streak - 1) mod len] in file order (no RNG). If the friendly class is empty the neutral
    class is used instead (never a harder seed than A0); if that is empty too -> the file seed."""
    base = level["seed"]
    pool = level.get("assist", {}).get("seeds") or []
    if not assist_on or not assist_enabled(level) or streak < 1 or not pool:
        return base
    elig = _pool_class(pool, assist_level(streak) >= 1)
    if not elig and assist_level(streak) >= 1:
        elig = _pool_class(pool, False)       # no friendly seed (saturated easy levels): the neutral class
    return elig[(streak - 1) % len(elig)] if elig else base


def plan_attempt(level, streak, assist_on=True):
    """R-320..R-325 for the meta layer: (assist level, run seed) of the attempt about to start.
    `assist_on` = the player's Settings switch (R-329); a level with `assist.enabled: false` is always (0, file seed)."""
    if not assist_on or not assist_enabled(level):
        return 0, level["seed"]
    return assist_level(streak), select_run_seed(level, streak, True)


class Ctx:
    """Per-step scratch state."""

    def __init__(self):
        self.queue = deque()
        self.queued = set()
        self.wave = {"cleared": [], "floor": [], "locks": [], "vines": []}
        self.removed = 0
        self.bonus = 0
        self.damage_cells = set()      # crate cells to take 1 damage at step end
        self.adjacency_src = []        # cells where a piece was removed
        self.goal_delta = {}


# ----------------------------------------------------------------------- game
class Game:
    def __init__(self, level=None, seed=None, record=True, specials=None, assist=0,
                 bias_extra=None, bonus_moves=None):
        """seed = the RUN seed (R-324; default = the file seed). assist = level 0..3 (R-321);
        bias_extra / bonus_moves override what the assist level implies (tests, replays of logged values)."""
        self.record = record
        self.specials = K["features"]["specials"] if specials is None else specials
        self.extra_moves_used = False
        self.weights = None
        self.events = []
        self.seq = 0
        self.script = None
        self._init_obstacle_state()
        self.assist = assist
        self.base_seed = None
        self.bias_extra = 0            # R-315 effective extra (0 = bias off)
        self.bonus_moves = 0           # R-322 assist moves, excluded from the R-072 bonus
        self._refill_w = None          # R-313 weights of the refill in progress
        if level is None:
            return
        self.level = level
        self.base_seed = level["seed"]
        author = level.get("spawn", {}).get("goal_bias", {}).get("extra", 0)
        self.bias_extra = (effective_extra(author, assist_bias_extra(assist))
                           if bias_extra is None else bias_extra)
        self.bonus_moves = effective_moves(level["moves"], assist)[1] if bonus_moves is None else bonus_moves
        b = level["board"]
        self.cols, self.rows = b["cols"], b["rows"]
        self.pool = list(level["tile_pool"])
        self.seed = level["seed"] if seed is None else seed
        self.fill_rng = Rng(self.seed)
        self.misc_rng = Rng(self.seed ^ K["rng"]["misc_seed_xor"])
        self.refill_mode = level.get("refill", "random")
        self.weights = level.get("spawn", {}).get("weights")
        self._load_obstacles(level)
        self.moves_left = level["moves"] + self.bonus_moves
        self.score = 0
        self.turn = 0
        self.status = "playing"
        self.stars = 0
        self.next_id = 1
        self.playable = [[ch != "." for ch in row] for row in b["grid"]]
        fl = level.get("blockers", {}).get("floor")
        self.floor = [[0] * self.cols for _ in range(self.rows)]
        if fl:
            for y in range(self.rows):
                for x in range(self.cols):
                    if fl[y][x] != ".":
                        self.floor[y][x] = int(fl[y][x])
        self._generate_initial()
        self._init_goals()
        self._emit("level_started", level_id=level["id"], seed=self.seed,
                   base_seed=self.base_seed, assist=self.assist, bias_extra=self.bias_extra,
                   cols=self.cols, rows=self.rows, moves=self.moves_left,
                   goals=[dict(g) for g in self.goals],
                   pieces=[self._snap(c) for c in self.cells()
                           if self.piece(c)],
                   floor=[[x, y, self.floor[y][x]] for (x, y) in self.cells()
                          if self.floor[y][x]])

    # ------------------------------------------------- obstacles (obstacles.md)
    def _init_obstacle_state(self):
        """Defaults for the v3 obstacle state. Everything stays inert unless a level uses it."""
        self.swaps = 0                 # accepted swaps (R-217 schedule clock, R-232 turn)
        self.has_ing = False           # level contains ingredients (initial or scheduled)
        self.ing_schedule = []         # [{after_move, x, item, done}]
        self.ing_max = 0               # max ingredients on the board for scheduled spawns
        self.vine_on = False           # level uses Grapevine
        self.vine_cap = 0
        self.vine_total = 0            # vines that ever existed (initial + spread)
        self.sprout = None             # telegraphed cell (R-233)
        self.vine_cut_turn = False

    def _load_obstacles(self, level):
        ob = K.get("obstacles", {})
        bl = level.get("blockers", {})
        sched = level.get("spawn", {}).get("ingredients")
        if sched:
            self.ing_schedule = [dict(e, done=False) for e in sched.get("schedule", [])]
            self.ing_max = sched.get("max_on_board", ob.get("ingredient_max_on_board_default", 2))
        if bl.get("vines") or "vine_cap" in bl:
            self.vine_on = True
            self.vine_cap = bl.get("vine_cap", ob.get("vine_cap_default", 8))

    def vines(self):
        return [c for c in self.cells() if self.piece(c) and self.piece(c).vine]

    def ingredients(self):
        return [c for c in self.cells() if self.piece(c) and self.piece(c).ing]

    # ------------------------------------------------------------- utilities
    @classmethod
    def from_ascii(cls, rows, pool=(1, 2, 3, 4), floor=None, goals=None,
                   moves=20, seed=1, script=None, refill="random", level_id="test",
                   specials=True, weights=None, vine_cap=None, schedule=None, ing_max=None,
                   bias_extra=0, assist=0, bonus_moves=0):
        """Build a game from tokens. Tokens: '.' hole, '3' tile, '3H' '3V' '3B'
        line_h/line_v/bomb of kind 3, '*' color_burst, 'c2' crate hp 2, '3!' locked,
        '3~' tile under a vine (R-230), 'i1' ingredient item 1 (R-210)."""
        toks = [r.split() for r in rows]
        g = cls(None, specials=specials, assist=assist)
        g.bias_extra, g.bonus_moves, g.base_seed = bias_extra, bonus_moves, seed
        g.weights = weights
        g.rows, g.cols = len(toks), len(toks[0])
        g.level = {"id": level_id}
        g.pool = list(pool)
        g.seed = seed
        g.fill_rng = Rng(seed)
        g.misc_rng = Rng(seed ^ K["rng"]["misc_seed_xor"])
        g.refill_mode = refill
        g.moves_left, g.score, g.turn, g.status, g.stars = moves, 0, 0, "playing", 0
        g.next_id = 1
        g.script = list(script) if script else None
        g.playable = [[t != "." for t in r] for r in toks]
        g.floor = [[0] * g.cols for _ in range(g.rows)]
        if floor:
            for y, r in enumerate(floor):
                for x, ch in enumerate(r.split()):
                    g.floor[y][x] = 0 if ch == "." else int(ch)
        g.b = [[None] * g.cols for _ in range(g.rows)]
        for y, r in enumerate(toks):
            for x, t in enumerate(r):
                if t == ".":
                    continue
                if t == "*":
                    g.b[y][x] = g._new(special="color_burst")
                elif t.startswith("c"):
                    g.b[y][x] = g._new(hp=int(t[1:]))
                elif t.startswith("i"):
                    g.b[y][x] = g._new(ing=int(t[1:]))
                elif t.endswith("~"):
                    g.b[y][x] = g._new(kind=int(t[:-1]), vine=True)
                elif t.endswith("!"):
                    g.b[y][x] = g._new(kind=int(t[:-1]), locked=True)
                elif t[-1] in "HVBF":
                    sp = {"H": "line_h", "V": "line_v", "B": "bomb", "F": "falcon"}[t[-1]]
                    g.b[y][x] = g._new(kind=int(t[:-1]), special=sp)
                else:
                    g.b[y][x] = g._new(kind=int(t))
        if schedule:
            g.ing_schedule = [dict(e, done=False) for e in schedule]
            g.ing_max = ing_max if ing_max is not None else K.get("obstacles", {}).get("ingredient_max_on_board_default", 2)
        if vine_cap is not None:
            g.vine_on = True
            g.vine_cap = vine_cap
        g.goals = []
        for gd in (goals or [{"type": "score", "target": 10 ** 9}]):
            g.goals.append(dict(gd, progress=0, done=False))
        g._finalize_obstacles()
        g._finalize_goal_targets()
        return g

    def clone(self):
        g = Game(None, record=False, specials=self.specials)
        for a in ("level", "cols", "rows", "pool", "seed", "refill_mode", "weights",
                  "extra_moves_used", "assist", "base_seed", "bias_extra", "bonus_moves",
                  "moves_left", "score", "turn", "status", "stars", "next_id",
                  "swaps", "has_ing", "ing_max", "vine_on", "vine_cap", "vine_total",
                  "sprout", "vine_cut_turn"):
            setattr(g, a, getattr(self, a))
        g.ing_schedule = [dict(e) for e in self.ing_schedule]
        g.playable = self.playable
        g.floor = [r[:] for r in self.floor]
        g.b = [[p.clone() if p else None for p in row] for row in self.b]
        g.fill_rng = self.fill_rng.clone()
        g.misc_rng = self.misc_rng.clone()
        g.goals = [dict(x) for x in self.goals]
        g.script = list(self.script) if self.script else None
        return g

    def cells(self):
        return [(x, y) for y in range(self.rows) for x in range(self.cols)
                if self.playable[y][x]]

    def piece(self, c):
        return self.b[c[1]][c[0]]

    def _new(self, kind=0, special=None, hp=0, locked=False, ing=0, vine=False):
        p = Piece(self.next_id, kind, special, hp, locked, ing, vine)
        self.next_id += 1
        return p

    def _emit(self, typ, **kw):
        if not self.record:
            return
        self.seq += 1
        d = {"type": typ, "seq": self.seq, "turn": self.turn}
        d.update(kw)
        self.events.append(d)

    def _drain(self):
        ev, self.events = self.events, []
        return ev

    def _snap(self, c):
        p = self.piece(c)
        d = {"id": p.id, "cell": list(c), "kind": p.kind,
             "special": p.special, "hp": p.hp, "locked": p.locked}
        if p.ing:
            d["ingredient"] = p.ing       # additive keys: absent unless set (v3)
        if p.vine:
            d["vine"] = True
        return d

    def in_bounds(self, x, y):
        return 0 <= x < self.cols and 0 <= y < self.rows and self.playable[y][x]

    def mk(self, x, y):
        """Matchable kind at (x,y) or 0 (R-0xx matchable pieces)."""
        if not (0 <= x < self.cols and 0 <= y < self.rows):
            return 0
        p = self.b[y][x]
        if p is None or p.is_crate or p.special == "color_burst" or p.ing or p.vine:
            return 0
        return p.kind

    def ascii(self):
        out = []
        for y in range(self.rows):
            row = []
            for x in range(self.cols):
                p = self.b[y][x]
                if not self.playable[y][x]:
                    row.append(".")
                elif p is None:
                    row.append("_")
                elif p.is_crate:
                    row.append("c%d" % p.hp)
                elif p.ing:
                    row.append("i%d" % p.ing)
                elif p.special == "color_burst":
                    row.append("*")
                else:
                    t = str(p.kind)
                    if p.special:
                        t += {"line_h": "H", "line_v": "V", "bomb": "B", "falcon": "F"}[p.special]
                    if p.locked:
                        t += "!"
                    if p.vine:
                        t += "~"
                    row.append(t)
            out.append(" ".join(row))
        return out

    # ------------------------------------------------------- initial board
    def _would_match(self, x, y, k, squares=True):
        """Would a tile of kind k at (x, y) complete a run >= 3 (or a 2x2 square)?"""
        for dx, dy in ((1, 0), (0, 1)):
            n = 1
            for s in (1, -1):
                cx, cy = x + dx * s, y + dy * s
                while self.mk(cx, cy) == k:
                    n += 1
                    cx += dx * s
                    cy += dy * s
            if n >= 3:
                return True
        if squares:
            for sx in (-1, 1):
                for sy in (-1, 1):
                    if (self.mk(x + sx, y) == k and self.mk(x, y + sy) == k
                            and self.mk(x + sx, y + sy) == k):
                        return True
        return False

    def _draw(self, cands, w=None):
        """R-021/R-060 weighted draw from the fill stream over candidate kinds (pool order).
        `w` = pool-aligned weights; default the static weights (the initial fill never uses bias, R-311)."""
        w = w or self.weights or [1] * len(self.pool)
        ws = [w[self.pool.index(k)] for k in cands]
        r = self.fill_rng.rand_int(sum(ws))
        for k, wk in zip(cands, ws):
            if r < wk:
                return k
            r -= wk
        raise AssertionError("unreachable")

    def find_squares(self):
        out = []
        for y in range(self.rows - 1):
            for x in range(self.cols - 1):
                k = self.mk(x, y)
                if k and self.mk(x + 1, y) == k and self.mk(x, y + 1) == k and self.mk(x + 1, y + 1) == k:
                    out.append((k, [(x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)]))
        return out

    def has_match(self):
        """A match exists: a run >= 3, or (specials on) a 2x2 square."""
        return bool(self.find_runs()) or (self.specials and bool(self.find_squares()))

    def _generate_initial(self):
        """R-0xx initial board generation."""
        lv = self.level
        grid = lv["board"]["grid"]
        has_random = any("?" in r for r in grid)
        attempts = K["initial_board_max_attempts"] if has_random else 1
        for _ in range(attempts):
            self.next_id = 1
            self.b = [[None] * self.cols for _ in range(self.rows)]
            pending = []
            for y in range(self.rows):
                for x in range(self.cols):
                    ch = grid[y][x]
                    if ch == ".":
                        continue
                    if ch == "?":
                        pending.append((x, y))
                    elif ch in "123456":
                        self.b[y][x] = self._new(kind=int(ch))
                    elif ch in "ijk":      # R-216 ingredient items 1..3
                        self.b[y][x] = self._new(ing="ijk".index(ch) + 1)
                    else:  # a b c crates
                        self.b[y][x] = self._new(hp="abc".index(ch) + 1)
            for sp in lv.get("pieces", []):
                c = (sp["x"], sp["y"])
                pending = [q for q in pending if q != c]
                self.b[c[1]][c[0]] = self._new(kind=sp.get("kind", 0),
                                               special=sp["special"])
            ok = True
            for (x, y) in pending:
                cands = [k for k in self.pool if not self._would_match(x, y, k)]
                if not cands:
                    ok = False
                    break
                self.b[y][x] = self._new(kind=self._draw(cands))
            if not ok:
                continue
            for lk in lv.get("blockers", {}).get("locks", []):
                p = self.b[lk["y"]][lk["x"]]
                p.locked = True
            for vc in lv.get("blockers", {}).get("vines", []):    # R-230
                self.b[vc["y"]][vc["x"]].vine = True
            if not self.find_runs() and not self.find_squares() and self.has_valid_move():
                return
        raise ValueError("initial board generation failed for %s" % lv.get("id"))

    # --------------------------------------------------------------- goals
    def _init_goals(self):
        self.goals = []
        for gd in self.level["goals"]:
            g = dict(gd)
            g["progress"] = 0
            g["done"] = False
            self.goals.append(g)
        self._finalize_obstacles()
        self._finalize_goal_targets()

    def _finalize_obstacles(self):
        self.has_ing = bool(self.ing_schedule) or any(
            self.piece(c).ing for c in self.cells() if self.piece(c))
        self.vine_total = len(self.vines())

    def _finalize_goal_targets(self):
        for g in self.goals:
            if g["type"] == "drop_ingredient" and "count" not in g:       # R-218
                it = g.get("item")
                n = sum(1 for c in self.ingredients() if it in (None, self.piece(c).ing))
                n += sum(1 for e in self.ing_schedule if it in (None, e["item"]))
                g["count"] = n
            elif g["type"] == "vine_limit":                               # R-243
                g["progress"] = len(self.vines())
                g["done"] = g["progress"] <= g["max"]
            elif g["type"] == "clear_blocker" and g["blocker"] == "vine" and "count" not in g:
                g["count"] = self.vine_total        # R-242: dynamic, grows with each spread
                g["all"] = True
            if g["type"] == "clear_blocker" and "count" not in g:
                if g["blocker"] == "floor":
                    n = sum(1 for (x, y) in self.cells() if self.floor[y][x])
                elif g["blocker"] == "crate":
                    n = sum(1 for c in self.cells() if self.piece(c) and self.piece(c).is_crate)
                else:
                    n = sum(1 for c in self.cells() if self.piece(c) and self.piece(c).locked)
                g["count"] = n

    def goal_target(self, g):
        if g["type"] == "vine_limit":
            return g["max"]
        return g["target"] if g["type"] == "score" else g["count"]

    def progress_fraction(self):
        if not self.goals:
            return 1.0
        s = 0.0
        for g in self.goals:
            if g["type"] == "vine_limit":
                over = max(0, g["progress"] - g["max"])
                s += 1.0 if not over else max(0.0, 1.0 - over / float(max(1, self.vine_cap)))
                continue
            s += min(g["progress"], self.goal_target(g)) / float(self.goal_target(g))
        return s / len(self.goals)

    # ------------------------------------------------------------ detection
    def find_runs(self):
        runs = []
        for y in range(self.rows):
            x = 0
            while x < self.cols:
                k = self.mk(x, y)
                if k:
                    x2 = x
                    while self.mk(x2 + 1, y) == k:
                        x2 += 1
                    if x2 - x + 1 >= 3:
                        runs.append(("h", k, [(i, y) for i in range(x, x2 + 1)]))
                    x = x2 + 1
                else:
                    x += 1
        for x in range(self.cols):
            y = 0
            while y < self.rows:
                k = self.mk(x, y)
                if k:
                    y2 = y
                    while self.mk(x, y2 + 1) == k:
                        y2 += 1
                    if y2 - y + 1 >= 3:
                        runs.append(("v", k, [(x, j) for j in range(y, y2 + 1)]))
                    y = y2 + 1
                else:
                    y += 1
        return runs

    @staticmethod
    def _rm(c):
        return (c[1], c[0])

    def find_groups(self, swap_cells=None):
        """R-040..R-048: runs (+ 2x2 squares when specials are on) -> groups (connected
        via shared cells) -> shape/special/spawn. swap_cells = (from, to) for step 1 of a swap."""
        items = [(d, k, cells) for d, k, cells in self.find_runs()]
        if self.specials:
            items += [("s", k, cells) for k, cells in self.find_squares()]
        parent = list(range(len(items)))

        def find(i):
            while parent[i] != i:
                parent[i] = parent[parent[i]]
                i = parent[i]
            return i

        owner = {}
        for i, (_, _, cells) in enumerate(items):
            for c in cells:
                if c in owner:
                    parent[find(i)] = find(owner[c])
                else:
                    owner[c] = i
        comps = {}
        for i in range(len(items)):
            comps.setdefault(find(i), []).append(items[i])
        groups = []
        for all_rs in comps.values():
            rs = [r for r in all_rs if r[0] != "s"]
            sq = [r for r in all_rs if r[0] == "s"]
            cells = sorted({c for r in all_rs for c in r[2]}, key=self._rm)
            kind = all_rs[0][1]
            has_h = any(r[0] == "h" for r in rs)
            has_v = any(r[0] == "v" for r in rs)
            longest = max([len(r[2]) for r in rs] or [0])
            special = None
            if longest >= 5:
                shape, special = "line5", "color_burst"
            elif has_h and has_v:
                shape, special = "cross", "bomb"
            elif longest == 4:
                shape = "line4"
                horiz = [r for r in rs if len(r[2]) == 4][0][0] == "h"
                # R-042: orientation is perpendicular to the match
                special = "line_v" if horiz else "line_h"
            elif sq:
                shape, special = "square", "falcon"
            else:
                shape = "line3"
            if not self.specials:
                special = None
            spawn = None
            if special:
                spawn = self._spawn_cell(rs, sq, cells, special, swap_cells)
            groups.append({"kind": kind, "cells": cells, "runs": rs,
                           "shape": shape, "special": special, "spawn": spawn})
        groups.sort(key=lambda g: self._rm(g["cells"][0]))
        for i, g in enumerate(groups):
            g["group_id"] = i
        return groups

    def _spawn_cell(self, rs, sq, cells, special, swap_cells):
        def locked(c):
            return self.piece(c).locked
        pref = None
        if swap_cells:
            frm, to = swap_cells
            for c in (to, frm):
                if c in cells:
                    pref = c
                    break
        if pref is None:
            ordered = sorted(rs, key=lambda r: (0 if r[0] == "h" else 1, self._rm(r[2][0])))
            if special == "color_burst":
                best = None
                for r in ordered:
                    if len(r[2]) >= 5 and (best is None or len(r[2]) > len(best[2])):
                        best = r
                pref = best[2][(len(best[2]) - 1) // 2]
            elif special == "bomb":
                hs = {c for r in rs if r[0] == "h" for c in r[2]}
                vs = {c for r in rs if r[0] == "v" for c in r[2]}
                pref = sorted(hs & vs, key=self._rm)[0]
            elif special == "falcon":
                pref = sorted(sq, key=lambda r: self._rm(r[2][0]))[0][2][0]
            else:
                r4 = [r for r in ordered if len(r[2]) == 4][0]
                pref = r4[2][(4 - 1) // 2]
        if not locked(pref):
            return pref
        free = [c for c in cells if not locked(c)]
        if not free:
            return None
        free.sort(key=lambda c: (abs(c[0] - pref[0]) + abs(c[1] - pref[1]),
                                 self._rm(c)))
        return free[0]

    # ----------------------------------------------------------------- swaps
    def _match_at(self, c):
        k = self.mk(*c)
        if not k:
            return False
        for dx, dy in ((1, 0), (0, 1)):
            n = 1
            for s in (1, -1):
                cx, cy = c[0] + dx * s, c[1] + dy * s
                while self.mk(cx, cy) == k:
                    n += 1
                    cx += dx * s
                    cy += dy * s
            if n >= 3:
                return True
        if self.specials:
            x, y = c
            for sx in (-1, 1):
                for sy in (-1, 1):
                    if (self.mk(x + sx, y) == k and self.mk(x, y + sy) == k
                            and self.mk(x + sx, y + sy) == k):
                        return True
        return False

    def swap_reason(self, a, b):
        """None if valid, else a rejection reason (R-0xx)."""
        if self.status != "playing":
            return "not_accepting_input"
        if not (self.in_bounds(*a) and self.in_bounds(*b)):
            return "hole"
        if abs(a[0] - b[0]) + abs(a[1] - b[1]) != 1:
            return "not_adjacent"
        pa, pb = self.piece(a), self.piece(b)
        if pa is None or pb is None or pa.is_crate or pb.is_crate or pa.locked or pb.locked \
                or pa.vine or pb.vine:
            return "immovable"
        if (pa.ing or pb.ing) and "color_burst" in (pa.special, pb.special):
            return "no_match"          # R-211: a burst needs a tile to name a kind
        if pa.special == "color_burst" or pb.special == "color_burst":
            return None
        if pa.special and pb.special:
            return None
        self._exchange(a, b)
        ok = self._match_at(a) or self._match_at(b)
        self._exchange(a, b)
        return None if ok else "no_match"

    def _exchange(self, a, b):
        self.b[a[1]][a[0]], self.b[b[1]][b[0]] = self.b[b[1]][b[0]], self.b[a[1]][a[0]]

    def legal_swaps(self):
        out = []
        for (x, y) in self.cells():
            for (nx, ny) in ((x + 1, y), (x, y + 1)):
                if self.in_bounds(nx, ny) and self.swap_reason((x, y), (nx, ny)) is None:
                    out.append(((x, y), (nx, ny)))
        return out

    def has_valid_move(self):
        for (x, y) in self.cells():
            for (nx, ny) in ((x + 1, y), (x, y + 1)):
                if self.in_bounds(nx, ny) and self.swap_reason((x, y), (nx, ny)) is None:
                    return True
        return False

    # -------------------------------------------------------------- commands
    def swap(self, a, b):
        """a = dragged tile origin ('from'), b = target ('to'). Returns events."""
        a, b = tuple(a), tuple(b)
        reason = self.swap_reason(a, b)
        if reason:
            self._emit("swap_rejected", **{"from": list(a), "to": list(b), "reason": reason})
            return self._drain()
        self.turn += 1
        self.moves_left -= 1
        self.swaps += 1
        self.vine_cut_turn = False
        pa, pb = self.piece(a), self.piece(b)
        combo = combo_name(pa, pb)
        self._exchange(a, b)
        self._emit("swapped", **{"from": list(a), "to": list(b), "ids": [pa.id, pb.id],
                                 "moves_left": self.moves_left})
        self._emit("moves_changed", moves_left=self.moves_left, delta=-1, reason="swap")
        if combo:
            self._resolve(combo=(combo, a, b))
        else:
            self._resolve(swap_cells=(a, b))
        self._end_turn(swap_turn=True)
        return self._drain()

    def ad_extra_moves(self):
        """R-127: rewarded ad after a loss, +ad_extra_moves moves, once per round."""
        if self.status != "lost" or self.extra_moves_used:
            return self._drain()
        self.extra_moves_used = True
        self.status = "playing"
        self.turn += 1
        self.moves_left += K["ad_extra_moves"]
        self._emit("moves_changed", moves_left=self.moves_left,
                   delta=K["ad_extra_moves"], reason="ad_extra_moves")
        self._end_turn()
        return self._drain()

    def whip(self, c):
        """R-151 Chokha Whip: destroy one chosen piece; costs no move."""
        c = tuple(c)
        if self.status != "playing" or not self.in_bounds(*c) or self.piece(c) is None \
                or self.piece(c).ing:                       # R-212: ingredients are immune
            self._emit("booster_rejected", booster="whip", cell=list(c))
            return self._drain()
        self.turn += 1
        self._emit("booster_used", booster="whip", cell=list(c))
        self._resolve(booster=("whip", c))
        self._end_turn()
        return self._drain()

    def wind(self):
        """R-152 Mountain Wind: manual shuffle (R-142); costs no move; allowed even if moves exist."""
        if self.status != "playing":
            self._emit("booster_rejected", booster="wind", cell=None)
            return self._drain()
        self.turn += 1
        self._emit("booster_used", booster="wind", cell=None)
        self._shuffle()
        self._end_turn()
        return self._drain()

    def hint(self):
        """R-145 hint: one valid move, chosen deterministically; pure (no RNG draw, no state change).
        Value = 1000 for a combo/burst swap, else cells in step-1 groups + 3 per special created;
        ties -> first in enumeration order (row-major cell, right neighbour then down)."""
        if self.status != "playing":
            return None
        best, best_v = None, -1
        for (x, y) in self.cells():
            for (nx, ny) in ((x + 1, y), (x, y + 1)):
                a, b = (x, y), (nx, ny)
                if not self.in_bounds(nx, ny) or self.swap_reason(a, b) is not None:
                    continue
                pa, pb = self.piece(a), self.piece(b)
                if pa.special == "color_burst" or pb.special == "color_burst" or (pa.special and pb.special):
                    v = 1000
                else:
                    self._exchange(a, b)
                    gs = self.find_groups((a, b))
                    self._exchange(a, b)
                    v = len({c for g in gs for c in g["cells"]}) + 3 * sum(1 for g in gs if g["special"])
                if v > best_v:
                    best, best_v = (a, b), v
        return best

    # ------------------------------------------------------------- resolving
    def _resolve(self, swap_cells=None, combo=None, booster=None):
        step = 1
        while True:
            if step == 1 and combo:
                plan = ("combo", combo)
            elif step == 1 and booster:
                plan = ("booster", booster)
            else:
                groups = self.find_groups(swap_cells if step == 1 else None)
                if not groups:
                    break
                plan = ("match", groups)
            if step > K["cascade_step_limit"]:
                raise RuntimeError("cascade_step_limit exceeded (implementation guard)")
            if step >= 2:
                self._emit("cascade_step", step=step,
                           multiplier_pct=self._mult(step))
            self._do_step(step, plan)
            step += 1
        self.last_steps = step - 1

    def _mult(self, step):
        return min(100 + K["score"]["cascade_step_pct"] * (step - 1),
                   K["score"]["cascade_cap_pct"])

    def _do_step(self, step, plan):
        ctx = Ctx()
        self.ctx = ctx
        score_before = self.score
        goals_before = [g["progress"] for g in self.goals]
        spawns = []
        wave = 0
        kind, data = plan
        if kind == "match":
            groups = data
            self._emit("matched", step=step, groups=[
                {"group_id": g["group_id"], "kind": g["kind"], "shape": g["shape"],
                 "cells": [list(c) for c in g["cells"]],
                 "creates": g["special"], "spawn": list(g["spawn"]) if g["spawn"] else None}
                for g in groups])
            cells = sorted({c for g in groups for c in g["cells"]}, key=self._rm)
            for c in cells:
                self._hit(c, "match")
            for g in groups:
                if g["special"] and g["spawn"]:
                    spawns.append(g)
        elif kind == "combo":
            self._start_combo(step, *data)
        elif kind == "booster":
            _, c = data
            self._whip_hit(c)
        self._flush_wave(step, wave, "match" if kind == "match" else kind, None)
        # activation chain (FIFO)
        while ctx.queue:
            c, sp, trig = ctx.queue.popleft()
            wave += 1
            if self.piece(c) is sp:      # queued by combo conversion, still on board
                self._remove_piece(c, "special")
            targets = self._targets(c, sp)
            tk = None
            if sp.special == "color_burst":
                tk = targets[1]
                targets = targets[0]
            self._emit("special_activated", step=step, wave=wave, id=sp.id,
                       special=sp.special, kind=sp.kind, cell=list(c),
                       target_kind=tk, trigger=trig,
                       targets=[list(t) for t in targets])
            for t in targets:
                self._hit(t, "special")
            self._flush_wave(step, wave, "special", sp.id)
        # crate damage, once per crate per step (R-0xx)
        self._apply_crate_damage(step, wave)
        # spawns
        for g in spawns:
            c = g["spawn"]
            if self.piece(c) is None:
                p = self._new(kind=g["kind"] if g["special"] != "color_burst" else 0,
                              special=g["special"])
                self.b[c[1]][c[0]] = p
                self._emit("special_created", step=step, source="match", group_id=g["group_id"],
                           pieces=[{"id": p.id, "cell": list(c), "special": p.special,
                                    "kind": p.kind}])
        # score
        mult = self._mult(step)
        delta = ctx.removed * K["score"]["piece"] * mult // 100 + ctx.bonus
        if delta:
            self.score += delta
            self._emit("score_changed", step=step, delta=delta, score=self.score)
        # goals
        for i, g in enumerate(self.goals):
            if g["type"] == "score":
                g["progress"] = self.score
            elif g["type"] == "vine_limit":
                g["progress"] = len(self.vines())
            if g["progress"] != goals_before[i]:
                if g["type"] == "vine_limit":          # R-243: a condition, not sticky, not capped
                    g["done"] = g["progress"] <= g["max"]
                    cur = g["progress"]
                else:
                    g["done"] = g["progress"] >= self.goal_target(g)
                    cur = min(g["progress"], self.goal_target(g))
                self._emit("goal_progress", step=step, goal_index=i, goal_type=g["type"],
                           current=cur, target=self.goal_target(g), completed=g["done"])
        self._gravity_refill(step)

    # the single clearing primitive ------------------------------------------
    def _hit(self, c, cause):
        ctx = self.ctx
        if not self.in_bounds(*c):
            return
        p = self.piece(c)
        if p is None or p.ing:                              # R-212: ingredients are immune
            return
        if p.is_crate:
            if cause != "match":
                ctx.damage_cells.add(c)
            return
        if p.vine:                                          # R-238: a hit cuts the vine, the tile stays
            self._cut_vine(c, p)
            return
        if p.locked:
            p.locked = False
            ctx.wave["locks"].append(c)
            ctx.bonus += K["score"]["lock_removed"]
            self._count("lock")
            return
        self._remove_piece(c, cause)
        if p.special and p.id not in ctx.queued:
            ctx.queued.add(p.id)
            ctx.queue.append((c, p, cause))

    def _remove_piece(self, c, cause):
        ctx = self.ctx
        p = self.piece(c)
        self.b[c[1]][c[0]] = None
        ctx.removed += 1
        ctx.adjacency_src.append(c)
        ctx.wave["cleared"].append({"id": p.id, "cell": list(c), "kind": p.kind,
                                    "special": p.special, "cause": cause})
        if p.kind:
            for g in self.goals:
                if g["type"] == "collect_tile" and g["kind"] == p.kind:
                    g["progress"] += 1
        self._floor_hit(c)

    def _floor_hit(self, c):
        x, y = c
        if self.floor[y][x] > 0:
            self.floor[y][x] -= 1
            hp = self.floor[y][x]
            self.ctx.wave["floor"].append((c, hp))
            if hp == 0:
                self.ctx.bonus += K["score"]["floor_removed"]
                self._count("floor")

    def _count(self, blocker):
        for g in self.goals:
            if g["type"] == "clear_blocker" and g["blocker"] == blocker:
                g["progress"] += 1

    def _cut_vine(self, c, p):
        """R-238/R-239: remove the vine overlay (the tile stays), count it, remember the cut."""
        p.vine = False
        self.vine_cut_turn = True
        self.ctx.wave["vines"].append((c, p.id))
        self.ctx.bonus += K.get("obstacles", {}).get("vine_cut_score", 30)
        self._count("vine")

    def _cut_adjacent_vines(self):
        """R-238: a vine orthogonally adjacent to a cell vacated this step is cut (once per step)."""
        if not self.vine_on:
            return
        seen = set()
        for (x, y) in self.ctx.adjacency_src:
            for (nx, ny) in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if (nx, ny) in seen or not self.in_bounds(nx, ny):
                    continue
                q = self.b[ny][nx]
                if q is not None and q.vine:
                    seen.add((nx, ny))
        for c in sorted(seen, key=self._rm):
            self._cut_vine(c, self.piece(c))

    def _whip_hit(self, c):
        ctx = self.ctx
        p = self.piece(c)
        if p.is_crate:
            p.hp = max(0, p.hp - K["whip_crate_damage"])
            self._emit("blocker_damaged", step=1, blocker="crate", cell=list(c),
                       hp_after=p.hp, id=p.id)
            if p.hp == 0:
                self._destroy_crate(c, 1)
            return
        p.locked = False
        if p.vine:                                          # R-239: whip removes vine and tile together
            self._cut_vine(c, p)
        self._remove_piece(c, "booster")
        if p.special and p.id not in ctx.queued:
            ctx.queued.add(p.id)
            ctx.queue.append((c, p, "booster"))

    def _destroy_crate(self, c, step):
        p = self.piece(c)
        self.b[c[1]][c[0]] = None
        self.ctx.bonus += K["score"]["crate_destroyed"]
        self._count("crate")
        self._emit("blocker_cleared", step=step, blocker="crate", cell=list(c), id=p.id)
        self._floor_hit(c)

    def _flush_wave(self, step, wave, cause, source_id):
        w = self.ctx.wave
        if w["cleared"]:
            self._emit("tiles_cleared", step=step, wave=wave, cause=cause,
                       source_id=source_id, tiles=w["cleared"])
        for c in w["locks"]:
            self._emit("blocker_cleared", step=step, wave=wave, blocker="lock", cell=list(c))
        for c, pid in w["vines"]:
            self._emit("blocker_cleared", step=step, wave=wave, blocker="vine", cell=list(c), id=pid)
        for c, hp in w["floor"]:
            if hp == 0:
                self._emit("blocker_cleared", step=step, wave=wave, blocker="floor", cell=list(c))
            else:
                self._emit("blocker_damaged", step=step, wave=wave, blocker="floor",
                           cell=list(c), hp_after=hp)
        self.ctx.wave = {"cleared": [], "floor": [], "locks": [], "vines": []}

    def _apply_crate_damage(self, step, wave):
        ctx = self.ctx
        dmg = set(ctx.damage_cells)
        for (x, y) in ctx.adjacency_src:
            for (nx, ny) in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if self.in_bounds(nx, ny):
                    q = self.b[ny][nx]
                    if q is not None and q.is_crate:
                        dmg.add((nx, ny))
        for c in sorted(dmg, key=self._rm):
            p = self.piece(c)
            if p is None or not p.is_crate:
                continue
            p.hp -= 1
            self._emit("blocker_damaged", step=step, wave=None, blocker="crate",
                       cell=list(c), hp_after=p.hp, id=p.id)
            if p.hp <= 0:
                self._destroy_crate(c, step)
        self._cut_adjacent_vines()
        # floor events caused by crate destruction
        self._flush_wave(step, wave + 1, "blocker", None)

    # special effect target sets ---------------------------------------------
    def _targets(self, c, sp):
        x, y = c
        if sp.special == "line_h":
            return [(i, y) for i in range(self.cols) if self.in_bounds(i, y)]
        if sp.special == "line_v":
            return [(x, j) for j in range(self.rows) if self.in_bounds(x, j)]
        if sp.special == "bomb":
            r = K["bomb_radius"]
            return self._square(c, r)
        if sp.special == "falcon":
            t = self.falcon_pick(self.ctx.damage_cells)
            return [t] if t else []
        if sp.special == "color_burst":
            counts = {}
            for cc in self.cells():
                k = self.mk(*cc)
                if k:
                    counts[k] = counts.get(k, 0) + 1
            if not counts:
                return ([], None)
            best = sorted(counts.items(), key=lambda kv: (-kv[1], kv[0]))[0][0]
            return ([cc for cc in self.cells() if self.mk(*cc) == best], best)
        raise ValueError(sp.special)

    def falcon_pick(self, taken=()):
        """R-0F1 deterministic Falcon targeting. Returns a cell or None.
        1. goal blockers (first incomplete clear_blocker goal that has a candidate cell)
        2. goal tiles (incomplete collect_tile goal with the most still needed; lowest index on a tie)
        3. otherwise a seeded pick (misc stream) among plain unlocked tiles in row-major order.
        `taken` = cells that must not be chosen (already marked this step / by this combo)."""
        taken = set(taken)

        def hittable(c):
            p = self.piece(c)
            return (c not in taken and p is not None and not p.is_crate and not p.locked
                    and not p.ing and not p.vine and p.special != "falcon")
        for g in self.goals:
            if g["done"] or g["type"] != "clear_blocker":
                continue
            cands = []
            for c in self.cells():
                p = self.piece(c)
                if p is None or c in taken:
                    continue
                if g["blocker"] == "crate" and p.is_crate:
                    cands.append((p.hp, self._rm(c), c))
                elif g["blocker"] == "lock" and p.locked:
                    cands.append((0, self._rm(c), c))
                elif g["blocker"] == "vine" and p.vine:       # R-0F1 step 1: prefer the sprout's neighbour
                    near = self.sprout is not None and abs(c[0] - self.sprout[0]) + abs(c[1] - self.sprout[1]) == 1
                    cands.append((0 if near else 1, self._rm(c), c))
                elif g["blocker"] == "floor" and self.floor[c[1]][c[0]] and hittable(c):
                    cands.append((self.floor[c[1]][c[0]], self._rm(c), c))
            if cands:
                return min(cands)[2]
        for g in self.goals:                                  # R-0F1 step 1b: unblock an ingredient
            if g["done"] or g["type"] != "drop_ingredient":
                continue
            ings = [c for c in self.ingredients() if g.get("item") in (None, self.piece(c).ing)]
            for c in sorted(ings, key=lambda c: (-c[1], c[0])):    # nearest the bottom, then leftmost
                below = (c[0], c[1] + 1)
                q = self.piece(below) if self.in_bounds(*below) else None
                if q is None or below in taken or q.ing or q.vine or q.locked or q.special == "falcon":
                    continue
                if q.is_crate and q.hp > 1:
                    continue
                return below
        tile_goals = [(g["count"] - g["progress"], -i, g) for i, g in enumerate(self.goals)
                      if g["type"] == "collect_tile" and not g["done"]]
        for _, _, g in sorted(tile_goals, key=lambda t: (-t[0], -t[1])):
            cands = [c for c in self.cells() if hittable(c) and self.piece(c).kind == g["kind"]]
            if cands:
                return min(cands, key=lambda c: (-c[1], c[0]))     # lowest row, then leftmost
        cands = [c for c in self.cells() if hittable(c) and self.piece(c).special is None]
        if not cands:
            return None
        return cands[self.misc_rng.rand_int(len(cands))]

    def _square(self, c, r):
        return [(i, j) for j in range(c[1] - r, c[1] + r + 1)
                for i in range(c[0] - r, c[0] + r + 1) if self.in_bounds(i, j)]

    def _start_combo(self, step, name, a, b):
        """Both pieces already exchanged: dragged piece sits on b, other on a."""
        ctx = self.ctx
        pd, po = self.piece(b), self.piece(a)       # dragged, other
        center = b
        ids = [pd.id, po.id]
        targets = []
        info = {}
        if name == "line+line":
            targets = [(i, center[1]) for i in range(self.cols)] + \
                      [(center[0], j) for j in range(self.rows)]
        elif name == "line+bomb":
            h = K["line_bomb_half_width"]
            targets = [(i, j) for j in range(self.rows) for i in range(self.cols)
                       if abs(j - center[1]) <= h or abs(i - center[0]) <= h]
        elif name == "bomb+bomb":
            targets = self._square(center, K["bomb_bomb_radius"])
        elif name == "burst+tile":
            tile = po if pd.special == "color_burst" else pd
            kd = tile.kind
            info["kind"] = kd
            targets = [cc for cc in self.cells() if self.mk(*cc) == kd]
        elif name == "burst+burst":
            targets = self.cells()
        elif name == "falcon+falcon":
            taken = set(ctx.damage_cells) | {a, b}
            for _ in range(K["falcon_falcon_targets"]):
                t = self.falcon_pick(taken)
                if t:
                    targets.append(t)
                    taken.add(t)
        elif name in ("falcon+line", "falcon+bomb"):
            line = po if pd.special == "falcon" else pd
            t = self.falcon_pick(set(ctx.damage_cells) | {a, b})
            if t and name == "falcon+bomb":
                targets = self._square(t, K["bomb_radius"])
            elif t and line.special == "line_h":
                targets = [(i, t[1]) for i in range(self.cols)]
            elif t:
                targets = [(t[0], j) for j in range(self.rows)]
        elif name in ("burst+line", "burst+bomb", "burst+falcon"):
            sp_piece = po if pd.special == "color_burst" else pd
            kd = sp_piece.kind
            info["kind"] = kd
        targets = sorted({t for t in targets if self.in_bounds(*t)}, key=self._rm)
        # consume the swapped pieces without activating them individually
        consume = [b, a]
        if name in ("burst+line", "burst+bomb", "burst+falcon"):
            consume = [c for c in (a, b) if self.piece(c).special == "color_burst"]
        for cc in consume:
            p = self.piece(cc)
            ctx.queued.add(p.id)           # suppress individual activation
            self._remove_piece(cc, "combo")
        self._emit("combo_activated", step=step, combo=name, ids=ids,
                   center=list(center), kind=info.get("kind"),
                   targets=[list(t) for t in targets])
        if name in ("burst+line", "burst+bomb", "burst+falcon"):
            conv = []
            for cc in self.cells():
                p = self.piece(cc)
                if p and p.kind == kd and not p.is_crate and not p.locked and not p.vine and p.special in (None,):
                    conv.append(cc)
            created = []
            for cc in conv:
                p = self.piece(cc)
                if name == "burst+bomb":
                    p.special = "bomb"
                elif name == "burst+falcon":
                    p.special = "falcon"
                else:
                    p.special = "line_h" if self.misc_rng.rand_int(2) == 0 else "line_v"
                created.append({"id": p.id, "cell": list(cc), "special": p.special, "kind": p.kind})
            if created:
                self._emit("special_created", step=step, source="combo", group_id=None,
                           pieces=created)
            # the swapped special of that kind is activated too
            queue_cells = sorted({cc for cc in conv} | {c for c in (a, b)
                                 if self.piece(c) and self.piece(c).special not in (None, "color_burst")},
                                 key=self._rm)
            for cc in queue_cells:
                p = self.piece(cc)
                ctx.queued.add(p.id)
                ctx.queue.append((cc, p, "combo"))
            return
        for t in targets:
            self._hit(t, "special")

    # --------------------------------------------------- gravity and refill
    def segments(self, x):
        segs, y = [], 0
        while y < self.rows:
            if self.playable[y][x]:
                y0 = y
                while y + 1 < self.rows and self.playable[y + 1][x]:
                    y += 1
                segs.append((y0, y))
            y += 1
        return segs

    def _gravity_pass(self):
        moves = []
        for x in range(self.cols):
            for (y0, y1) in self.segments(x):
                w = y1
                for y in range(y1, y0 - 1, -1):
                    p = self.b[y][x]
                    if p is not None:
                        if y != w:
                            self.b[w][x], self.b[y][x] = p, None
                            moves.append({"id": p.id, "from": [x, y], "to": [x, w]})
                        w -= 1
        return moves

    def _ingredient_exits(self, step):
        """R-213/R-214: ingredients resting on the bottom cell of their column leave the board;
        repeat gravity until none is left on a bottom cell."""
        while True:
            out = []
            for x in range(self.cols):
                for (y0, y1) in self.segments(x):
                    p = self.b[y1][x]
                    if p is not None and p.ing:
                        out.append(((x, y1), p))
            if not out:
                return
            for c, p in out:
                self.b[c[1]][c[0]] = None
                self._emit("ingredient_dropped", step=step, id=p.id, item=p.ing, cell=list(c))
                for i, g in enumerate(self.goals):
                    if g["type"] == "drop_ingredient" and g.get("item") in (None, p.ing):
                        g["progress"] += 1
                        g["done"] = g["progress"] >= g["count"]
                        self._emit("goal_progress", step=step, goal_index=i, goal_type=g["type"],
                                   current=min(g["progress"], g["count"]), target=g["count"],
                                   completed=g["done"])
            moves = self._gravity_pass()
            if moves:
                self._emit("tiles_fell", step=step, moves=moves)

    def _due_ingredient(self, x):
        """R-217: the first due, unplaced schedule entry for column x (or None)."""
        if not self.ing_schedule or len(self.ingredients()) >= self.ing_max:
            return None
        for e in self.ing_schedule:
            if not e["done"] and e["x"] == x and e["after_move"] <= self.swaps:
                return e
        return None

    def _gravity_refill(self, step):
        moves = self._gravity_pass()
        if moves:
            self._emit("tiles_fell", step=step, moves=moves)
        if self.has_ing:
            self._ingredient_exits(step)
        self._refill_w = self._bias_snapshot()          # R-312: one need snapshot per refill
        spawned = []
        for x in range(self.cols):
            for (y0, y1) in self.segments(x):
                empties = [y for y in range(y1, y0 - 1, -1) if self.b[y][x] is None]
                n = len(empties)
                due = self._due_ingredient(x) if (self.has_ing and empties) else None
                for y in empties:                       # bottom-up
                    if due is not None and y == empties[-1]:     # R-217: the topmost new piece
                        due["done"] = True
                        p = self._new(ing=due["item"])
                        self.b[y][x] = p
                        spawned.append({"id": p.id, "kind": 0, "cell": [x, y],
                                        "from": [x, y0 - (n - (y - y0))], "ingredient": p.ing})
                        continue
                    k = self._draw_kind(x, y)
                    p = self._new(kind=k)
                    self.b[y][x] = p
                    spawned.append({"id": p.id, "kind": k, "cell": [x, y],
                                    "from": [x, y0 - (n - (y - y0))]})
        self._refill_w = None
        if spawned:
            self._emit("tiles_spawned", step=step, tiles=spawned)

    def _bias_snapshot(self):
        """R-312..R-316: the effective weights w' of this refill, or None (= the static weights).
        Biased kind = incomplete collect_tile goal with need = target - current >= min_need and in the pool.
        Never looks at the board; refills only (the initial fill and shuffles never call this)."""
        if self.bias_extra <= 0:
            return None
        base = self.weights or [1] * len(self.pool)
        biased = []
        for g in self.goals:
            if g["type"] == "collect_tile" and g["kind"] in self.pool:
                need = g["count"] - min(g["progress"], g["count"])
                if need >= K["spawn_bias"]["min_need"]:
                    biased.append(self.pool.index(g["kind"]))
        if not biased:
            return None
        wp, e = bias_weights(base, biased, self.bias_extra)
        return wp if e > 0 else None

    def _draw_kind(self, x, y):
        if self.script:
            return self.script.pop(0)
        if self.refill_mode == "safe":
            cands = [k for k in self.pool if not self._would_match(x, y, k, self.specials)]
            if cands:
                return self._draw(cands, self._refill_w)
        return self._draw(self.pool, self._refill_w)

    # ---------------------------------------------------------- end of turn
    def _end_turn(self, swap_turn=False):
        if self.goals and all(g["done"] for g in self.goals):
            # R-072/R-322: assist bonus moves never count towards the leftover bonus (assist cannot buy stars)
            bonus = max(0, self.moves_left - self.bonus_moves) * K["score"]["leftover_move"]
            if bonus:
                self.score += bonus
                for g in self.goals:
                    if g["type"] == "score":
                        g["progress"] = self.score
            st = self.level.get("stars", {}) if isinstance(self.level, dict) else {}
            self.stars = 1 + (self.score >= st.get("two", 10 ** 12)) + (self.score >= st.get("three", 10 ** 12))
            self.status = "won"
            self._emit("level_won", score=self.score, stars=self.stars,
                       moves_left=self.moves_left, bonus_score=bonus)
            return
        if self.moves_left <= 0:
            self.status = "lost"
            self._emit("level_lost", reason="out_of_moves", score=self.score,
                       goals=[{"type": g["type"], "current": min(g["progress"], self.goal_target(g)),
                               "target": self.goal_target(g)} for g in self.goals])
            return
        if swap_turn and self.vine_on:
            self._vine_step()                       # R-232: between the lose check and the shuffle
        if not self.has_valid_move():
            self._emit("no_moves", turn=self.turn)
            self._shuffle()
        self._emit("input_ready", moves_left=self.moves_left, score=self.score)

    # ------------------------------------------------------------ Grapevine
    def _spreadable(self, c):
        """R-234: a cell a vine may cover: a plain, unlocked, unvined tile next to a vine."""
        p = self.piece(c) if self.in_bounds(*c) else None
        if p is None or p.kind == 0 or p.special or p.locked or p.vine or p.is_crate or p.ing:
            return False
        x, y = c
        for (nx, ny) in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if self.in_bounds(nx, ny) and self.b[ny][nx] is not None and self.b[ny][nx].vine:
                return True
        return False

    def _vine_step(self):
        """R-232..R-235 turn-end spread: (a) resolve last turn's telegraph, (b) telegraph the next."""
        on = len(self.vines())
        if self.sprout is not None:
            c = self.sprout
            ok = self._spreadable(c)
            if self.vine_cut_turn and ok:
                pass                                # R-233: a cut this turn postpones the spread
            else:
                self.sprout = None
                if ok and not self.vine_cut_turn and on < self.vine_cap:
                    p = self.piece(c)
                    p.vine = True
                    self.vine_total += 1
                    on += 1
                    for g in self.goals:
                        if g["type"] == "clear_blocker" and g["blocker"] == "vine" and g.get("all"):
                            g["count"] = self.vine_total
                            g["done"] = False
                    self._emit("vine_spread", cell=list(c), id=p.id, vines=on)
                    self._vine_goals()
                else:
                    self._emit("vine_telegraph", cell=None)      # the marked cell is void
        if self.sprout is None and on and on < self.vine_cap:
            cands = [c for c in self.cells() if self._spreadable(c)]
            if cands:
                self.sprout = cands[self.misc_rng.rand_int(len(cands))]
                self._emit("vine_telegraph", cell=list(self.sprout))

    def _vine_goals(self):
        """Report vine goals after a spread (step 0 = the turn-end phase)."""
        for i, g in enumerate(self.goals):
            if g["type"] == "vine_limit":
                cur = len(self.vines())
                if cur != g["progress"]:
                    g["progress"] = cur
                    g["done"] = cur <= g["max"]
                    self._emit("goal_progress", step=0, goal_index=i, goal_type=g["type"],
                               current=cur, target=g["max"], completed=g["done"])
            elif g["type"] == "clear_blocker" and g["blocker"] == "vine" and g.get("all"):
                self._emit("goal_progress", step=0, goal_index=i, goal_type=g["type"],
                           current=min(g["progress"], g["count"]), target=g["count"],
                           completed=g["done"])

    def _shuffle(self):
        order = self.cells()
        # on-screen board before attempt 1: every `shuffled` event is described against it
        orig = {c: self.piece(c) for c in order}
        orig_pos = {p.id: c for c, p in orig.items() if p}
        orig_kind = {c: p.kind for c, p in orig.items() if p}
        for attempt in range(1, K["shuffle_max_attempts"] + 1):
            cells = [c for c in order if self.piece(c) and not self.piece(c).is_crate
                     and not self.piece(c).locked and not self.piece(c).ing
                     and not self.piece(c).vine]
            pieces = [self.piece(c) for c in cells]
            for i in range(len(pieces) - 1, 0, -1):
                j = self.misc_rng.rand_int(i + 1)
                pieces[i], pieces[j] = pieces[j], pieces[i]
            for p, c in zip(pieces, cells):
                self.b[c[1]][c[0]] = p
            if not self.has_match() and self.has_valid_move():
                self._emit("shuffled", mode="permute", attempt=attempt,
                           moves=[{"id": p.id, "from": list(orig_pos[p.id]), "to": list(c)}
                                  for p, c in zip(pieces, cells) if orig_pos[p.id] != c])
                return
        # fallback: re-roll kinds of plain tiles (R-0xx), starting from the on-screen arrangement
        for c, p in orig.items():
            self.b[c[1]][c[0]] = p
        for attempt in range(1, K["initial_board_max_attempts"] + 1):
            plain = [c for c in order if self.piece(c) and not self.piece(c).is_crate
                     and not self.piece(c).locked and self.piece(c).special is None
                     and not self.piece(c).ing and not self.piece(c).vine]
            old = orig_kind
            for c in plain:
                self.piece(c).kind = 0
            ok = True
            for c in plain:
                cands = [k for k in self.pool if not self._would_match(c[0], c[1], k, self.specials)]
                if not cands:
                    ok = False
                    break
                self.piece(c).kind = cands[self.misc_rng.rand_int(len(cands))]
            if ok and not self.has_match() and self.has_valid_move():
                self._emit("shuffled", mode="reroll", attempt=attempt,
                           changes=[{"id": self.piece(c).id, "cell": list(c),
                                     "kind": self.piece(c).kind} for c in plain
                                    if old[c] != self.piece(c).kind])
                return
        raise RuntimeError("shuffle failed")


def load_level(path):
    with open(path) as f:
        return json.load(f)
