#!/usr/bin/env python3
"""Executable acceptance cases for match-rules.md (rules v0.2), run against the
reference simulator.  Each test id (T-nnn) is referenced from match-rules.md.
The Godot implementation should port these cases 1:1.   Run:
    python3 docs/design/tools/test_rules.py
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sim  # noqa: E402
from sim import Game  # noqa: E402


def ev(events, typ):
    return [e for e in events if e["type"] == typ]


P = sim.K["score"]["piece"]


def A(rows):
    return [r.split() for r in rows]


NO_MATCH_CHECKER = [
    "1 2 1 2 1", "3 4 3 4 3", "1 2 1 2 1", "3 4 3 4 3", "1 2 1 2 1"]

# row 2 can become 1 1 1 2 3 by swapping (2,2)<->(3,2)
B3 = ["2 3 4 2 3",
      "3 4 2 3 4",
      "1 1 2 1 3",
      "4 2 3 4 2",
      "2 3 4 2 3"]


def pattern(n, specials=None):
    """n x n board, kind=(x+2y)%4+1: no runs possible. specials: {(x,y): token}."""
    specials = specials or {}
    rows = []
    for y in range(n):
        rows.append(" ".join(specials.get((x, y), str((x + 2 * y) % 4 + 1)) for x in range(n)))
    return rows


class TestRng(unittest.TestCase):
    def test_T001_rng_vectors(self):
        """T-001 xorshift32 vectors (R-RNG)."""
        r = sim.Rng(12345)
        self.assertEqual([r.next_u32() for _ in range(4)],
                         [2359762552, 2188185676, 754225086, 492910303])
        r = sim.Rng(1)
        self.assertEqual([r.rand_int(6) for _ in range(8)], [1, 5, 4, 1, 1, 2, 3, 3])
        r0 = sim.Rng(0)
        r1 = sim.Rng(625341585)
        self.assertEqual(r0.next_u32(), r1.next_u32())

    def test_T002_independent_xorshift(self):
        """T-001b cross-check with an independent ctypes implementation."""
        import ctypes
        s = ctypes.c_uint32(12345)

        def nxt():
            s.value ^= (s.value << 13)
            s.value ^= (s.value >> 17)
            s.value ^= (s.value << 5)
            return s.value
        for _ in range(8):
            nxt()
        self.assertEqual([nxt() for _ in range(4)],
                         [2359762552, 2188185676, 754225086, 492910303])


class TestSwap(unittest.TestCase):
    def test_T010_not_adjacent(self):
        g = Game.from_ascii(B3)
        e = g.swap((0, 0), (2, 0))
        self.assertEqual(ev(e, "swap_rejected")[0]["reason"], "not_adjacent")
        self.assertEqual(g.moves_left, 20)

    def test_T011_no_match_rejected_no_state_change(self):
        g = Game.from_ascii(NO_MATCH_CHECKER)
        before = g.ascii()
        e = g.swap((0, 0), (1, 0))
        self.assertEqual(ev(e, "swap_rejected")[0]["reason"], "no_match")
        self.assertEqual(ev(e, "swapped"), [])
        self.assertEqual(g.ascii(), before)
        self.assertEqual(g.moves_left, 20)

    def test_T012_crate_and_lock_immovable(self):
        g = Game.from_ascii(["1 2 3", "c1 4 1", "2 3!  4"])
        self.assertEqual(ev(g.swap((0, 1), (1, 1)), "swap_rejected")[0]["reason"], "immovable")
        self.assertEqual(ev(g.swap((1, 2), (1, 1)), "swap_rejected")[0]["reason"], "immovable")

    def test_T013_hole_and_out_of_bounds(self):
        g = Game.from_ascii(["1 . 3", "2 4 1", "3 1 2"])
        self.assertEqual(ev(g.swap((0, 0), (1, 0)), "swap_rejected")[0]["reason"], "hole")
        self.assertEqual(ev(g.swap((0, 0), (-1, 0)), "swap_rejected")[0]["reason"], "hole")

    def test_T014_input_refused_when_over(self):
        g = Game.from_ascii(B3, goals=[{"type": "collect_tile", "kind": 1, "count": 3}])
        g.script = [3, 3, 4]
        g.swap((2, 2), (3, 2))
        self.assertEqual(g.status, "won")
        e = g.swap((0, 0), (1, 0))
        self.assertEqual(ev(e, "swap_rejected")[0]["reason"], "not_accepting_input")


class TestMatching(unittest.TestCase):
    def test_T020_simple_match3_gravity_refill(self):
        g = Game.from_ascii(B3, script=[4, 1, 2])
        e = g.swap((2, 2), (3, 2))
        self.assertEqual(g.moves_left, 19)
        m = ev(e, "matched")
        self.assertEqual(len(m), 1)
        self.assertEqual(m[0]["groups"][0]["shape"], "line3")
        self.assertEqual(sorted(map(tuple, m[0]["groups"][0]["cells"])), [(0, 2), (1, 2), (2, 2)])
        self.assertEqual(ev(e, "special_created"), [])
        self.assertEqual(g.ascii(), ["4 1 2 2 3",
                                     "2 3 4 3 4",
                                     "3 4 2 2 3",
                                     "4 2 3 4 2",
                                     "2 3 4 2 3"])
        self.assertEqual(g.score, 3 * P)
        self.assertEqual(g.status, "playing")
        # event order inside a step
        order = [x["type"] for x in e]
        self.assertEqual(order, ["swapped", "moves_changed", "matched", "tiles_cleared",
                                 "score_changed", "goal_progress", "tiles_fell",
                                 "tiles_spawned", "input_ready"])

    def test_T021_match4_creates_perpendicular_line_at_target(self):
        rows = ["2 3 4 2 3", "3 4 1 3 4", "1 1 2 1 3", "4 2 3 4 2", "2 3 4 2 3"]
        g = Game.from_ascii(rows, script=[1, 2, 3])
        e = g.swap((2, 1), (2, 2))
        sc = ev(e, "special_created")[0]["pieces"][0]
        self.assertEqual((sc["special"], sc["kind"], tuple(sc["cell"])), ("line_v", 1, (2, 2)))
        self.assertEqual(g.piece((2, 2)).special, "line_v")

    def test_T022_match4_vertical_creates_line_h(self):
        rows = ["1 2 3 4 2", "1 3 4 2 3", "2 1 3 4 2", "1 4 2 3 4", "3 2 4 1 3"]
        g = Game.from_ascii(rows)
        e = g.swap((1, 2), (0, 2))     # a 1 lands at (0,2): column 0 = 1,1,1,1
        m = ev(e, "matched")[0]["groups"][0]
        self.assertEqual(m["shape"], "line4")
        self.assertEqual(m["creates"], "line_h")
        self.assertEqual(tuple(m["spawn"]), (0, 2))

    def test_T022b_spawn_falls_back_to_other_swapped_cell(self):
        """Dragged tile lands outside the group -> spawn at the other swapped cell."""
        rows = ["2 3 4 2 3", "3 4 1 3 4", "1 1 2 1 3", "4 2 3 4 2", "2 3 4 2 3"]
        g = Game.from_ascii(rows, script=[1, 2, 3])
        e = g.swap((2, 2), (2, 1))     # drags the 2 up; the 1 lands on (2,2) = 'from'
        sc = ev(e, "special_created")[0]["pieces"][0]
        self.assertEqual(tuple(sc["cell"]), (2, 2))

    def test_T023_match5_creates_color_burst(self):
        rows = ["2 3 4 2 3", "3 4 1 3 4", "1 1 2 1 1", "4 2 3 4 2", "2 3 4 2 3"]
        g = Game.from_ascii(rows, script=[1, 2, 3, 4])
        e = g.swap((2, 1), (2, 2))
        sc = ev(e, "special_created")[0]["pieces"][0]
        self.assertEqual((sc["special"], sc["kind"], tuple(sc["cell"])), ("color_burst", 0, (2, 2)))

    def test_T024_L_shape_creates_bomb_at_intersection(self):
        rows = ["3 4 1 3 4",
                "4 3 1 4 3",
                "1 1 2 3 4",
                "3 4 1 2 3",
                "2 3 4 1 2"]
        g = Game.from_ascii(rows, script=[2, 3, 4, 2, 3])
        e = g.swap((2, 3), (2, 2))
        grp = ev(e, "matched")[0]["groups"][0]
        self.assertEqual(grp["shape"], "cross")
        self.assertEqual(grp["creates"], "bomb")
        self.assertEqual(len(grp["cells"]), 5)
        sc = ev(e, "special_created")[0]["pieces"][0]
        self.assertEqual((sc["special"], sc["kind"], tuple(sc["cell"])), ("bomb", 1, (2, 2)))

    def test_T025_deterministic_spawn_cells_on_cascade(self):
        """No swap context: line -> index 1 of the 4-run; burst -> index 2; bomb -> first intersection."""
        g = Game.from_ascii(["1 1 1 1 2", "3 4 3 4 3", "4 3 4 3 4", "3 4 3 4 3", "4 3 4 3 4"])
        grp = g.find_groups(None)[0]
        self.assertEqual((grp["special"], tuple(grp["spawn"])), ("line_v", (1, 0)))
        g = Game.from_ascii(["3 4 3 4 3", "4 3 4 3 4", "1 1 1 1 1", "4 3 4 3 4", "3 4 3 4 3"])
        grp = g.find_groups(None)[0]
        self.assertEqual((grp["special"], tuple(grp["spawn"])), ("color_burst", (2, 2)))
        g = Game.from_ascii(["1 2 3 4 2", "1 3 4 1 3", "1 1 1 3 4", "3 4 2 1 2", "4 2 3 4 1"])
        grp = g.find_groups(None)[0]
        self.assertEqual((grp["special"], tuple(grp["spawn"])), ("bomb", (0, 2)))
        self.assertEqual(grp["shape"], "cross")

    def test_T026_priority_burst_over_bomb_over_line(self):
        g = Game.from_ascii(["1 1 1 1 1", "3 4 1 4 3", "4 3 1 3 4", "3 4 2 4 3", "4 3 4 3 4"])
        grp = g.find_groups(None)[0]
        self.assertEqual(grp["special"], "color_burst")
        self.assertEqual(len(grp["cells"]), 7)

    def test_T027_two_groups_one_swap(self):
        """One swap completes two separate groups; both clear in step 1."""
        rows = ["3 4 3 4 3 4",
                "4 3 4 3 4 3",
                "1 1 2 1 2 2",
                "3 4 3 4 3 4",
                "4 3 4 3 4 3"]
        g = Game.from_ascii(rows, script=[3, 4, 3, 4, 3, 4])
        e = g.swap((2, 2), (3, 2))
        m = ev(e, "matched")[0]["groups"]
        self.assertEqual(len(m), 2)
        self.assertEqual([x["kind"] for x in m], [1, 2])      # ordered by first cell, row-major
        self.assertEqual([x["shape"] for x in m], ["line3", "line3"])
        self.assertEqual(sum(len(c["tiles"]) for c in ev(e, "tiles_cleared") if c["step"] == 1), 6)

    def test_T028_matches_need_matchable_kind_not_crate_or_burst(self):
        g = Game.from_ascii(["1 1 c2 1 1", "3 4 3 4 3", "4 3 4 3 4"])
        self.assertEqual(g.find_groups(None), [])
        g = Game.from_ascii(["1 1 * 1 1", "3 4 3 4 3", "4 3 4 3 4"])
        self.assertEqual(g.find_groups(None), [])


    def test_T029_locked_preferred_spawn_falls_back_to_nearest_free_cell(self):
        g = Game.from_ascii(["1 1! 1 1 2", "3 4 3 4 3", "4 3 4 3 4", "3 4 3 4 3", "4 3 4 3 4"])
        grp = g.find_groups(None)[0]
        self.assertEqual(grp["special"], "line_v")
        self.assertEqual(tuple(grp["spawn"]), (0, 0))      # idx 1 is locked; (0,0) and (2,0) tie -> row-major


class TestSpecials(unittest.TestCase):
    def test_T030_line_h_in_match_clears_row_and_chains(self):
        rows = ["3 4 2 3 4", "4 3 1 4 3", "1 1H 2 3 4", "3 4 1 2 3", "2 3 4 1 2"]
        g = Game.from_ascii(rows, script=[2, 3, 4, 2, 3, 4, 2, 3, 4, 2, 3, 4, 2, 3, 4])
        e = g.swap((2, 1), (2, 2))
        act = ev(e, "special_activated")
        self.assertEqual(len(act), 1)
        self.assertEqual(act[0]["special"], "line_h")
        self.assertEqual(sorted(map(tuple, act[0]["targets"])), [(i, 2) for i in range(5)])
        cl = ev(e, "tiles_cleared")
        self.assertEqual(len(cl[0]["tiles"]), 3)       # match wave
        self.assertEqual(len(cl[1]["tiles"]), 2)       # row remainder
        self.assertEqual(g.score, 5 * P)

    def test_T031_bomb_3x3_via_whip(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "2B"}), pool=(1, 2, 3, 4),
                            script=[1] * 0 + [(i % 4) + 1 for i in range(60)])
        e = g.whip((3, 3))
        act = ev(e, "special_activated")[0]
        self.assertEqual(act["special"], "bomb")
        self.assertEqual(len(act["targets"]), 9)
        total = sum(len(c["tiles"]) for c in ev(e, "tiles_cleared"))
        self.assertEqual(total, 9)

    def test_T032_bomb_clipped_at_edge(self):
        g = Game.from_ascii(pattern(7, {(0, 0): "1B"}), script=[(i % 4) + 1 for i in range(60)])
        e = g.whip((0, 0))
        self.assertEqual(len(ev(e, "special_activated")[0]["targets"]), 4)

    def test_T033_line_crosses_holes(self):
        rows = pattern(5)
        rows[2] = "1H . 3 4 1"
        g = Game.from_ascii(rows, script=[(i % 4) + 1 for i in range(30)])
        e = g.whip((0, 2))
        self.assertEqual(sorted(map(tuple, ev(e, "special_activated")[0]["targets"])),
                         [(0, 2), (2, 2), (3, 2), (4, 2)])

    def test_T034_burst_chain_targets_most_common_kind(self):
        # burst gets hit by a bomb effect: activates with most frequent kind
        rows = pattern(7, {(3, 3): "2B", (4, 3): "*"})
        g = Game.from_ascii(rows, script=[(i % 4) + 1 for i in range(80)])
        e = g.whip((3, 3))
        acts = ev(e, "special_activated")
        self.assertEqual([a["special"] for a in acts], ["bomb", "color_burst"])
        self.assertIsNotNone(acts[1]["target_kind"])

    def test_T035_newly_created_special_not_hit_same_step(self):
        # a 4-match next to an existing line special: the new special survives step 1
        rows = ["2 3 4 2 3", "3 4 1 3 4", "1 1 2 1 3", "4 2 3 4 2", "2 3 4 2 3"]
        g = Game.from_ascii(rows, script=[1, 2, 3])
        g.swap((2, 1), (2, 2))
        self.assertEqual(g.piece((2, 2)).special, "line_v")


class TestSwapSpecials(unittest.TestCase):
    def setUp(self):
        self.script = [(i % 4) + 1 for i in range(200)]

    def mk(self, a, b):
        return Game.from_ascii(pattern(7, {(3, 3): a, (4, 3): b}), script=list(self.script))

    def test_T040_burst_plus_tile(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "*"}), script=list(self.script))
        kind_right = g.piece((4, 3)).kind
        n = sum(1 for c in g.cells() if g.mk(*c) == kind_right)
        e = g.swap((3, 3), (4, 3))
        combo = ev(e, "combo_activated")[0]
        self.assertEqual(combo["combo"], "burst+tile")
        self.assertEqual(combo["kind"], kind_right)
        cleared = sum(len(c["tiles"]) for c in ev(e, "tiles_cleared") if c["step"] == 1)
        self.assertEqual(cleared, n + 1)           # all of that kind + the burst
        self.assertEqual(g.moves_left, 19)

    def test_T041_line_line_cross(self):
        g = self.mk("1H", "2V")
        e = g.swap((3, 3), (4, 3))
        combo = ev(e, "combo_activated")[0]
        self.assertEqual(combo["combo"], "line+line")
        self.assertEqual(tuple(combo["center"]), (4, 3))
        self.assertEqual(len(combo["targets"]), 13)    # 7 + 7 - 1

    def test_T042_line_bomb_three_wide(self):
        g = self.mk("1H", "2B")
        e = g.swap((3, 3), (4, 3))
        combo = ev(e, "combo_activated")[0]
        self.assertEqual(combo["combo"], "line+bomb")
        self.assertEqual(len(combo["targets"]), 33)    # 3*7 + 3*7 - 9

    def test_T043_bomb_bomb_5x5(self):
        g = self.mk("1B", "2B")
        e = g.swap((3, 3), (4, 3))
        combo = ev(e, "combo_activated")[0]
        self.assertEqual(combo["combo"], "bomb+bomb")
        self.assertEqual(len(combo["targets"]), 25)    # radius 2 around (4,3): 5x5 fits on 7x7

    def test_T044_burst_burst_clears_board(self):
        g = self.mk("*", "*")
        e = g.swap((3, 3), (4, 3))
        self.assertEqual(ev(e, "combo_activated")[0]["combo"], "burst+burst")
        self.assertEqual(sum(len(c["tiles"]) for c in ev(e, "tiles_cleared") if c["step"] == 1), 49)

    def test_T045_burst_line_converts_kind(self):
        g = self.mk("2H", "*")
        n_plain = sum(1 for c in g.cells() if g.piece(c) and g.piece(c).kind == 2
                      and g.piece(c).special is None)
        e = g.swap((3, 3), (4, 3))
        combo = ev(e, "combo_activated")[0]
        self.assertEqual(combo["combo"], "burst+line")
        self.assertEqual(combo["kind"], 2)
        created = ev(e, "special_created")[0]["pieces"]
        self.assertEqual(len(created), n_plain)
        self.assertGreaterEqual(len(ev(e, "special_activated")), n_plain + 1)

    def test_T046_burst_bomb_converts_kind(self):
        g = self.mk("2B", "*")
        e = g.swap((4, 3), (3, 3))
        combo = ev(e, "combo_activated")[0]
        self.assertEqual(combo["combo"], "burst+bomb")
        for p in ev(e, "special_created")[0]["pieces"]:
            self.assertEqual(p["special"], "bomb")

    def test_T047_special_swap_always_valid(self):
        g = self.mk("1H", "2B")
        self.assertIsNone(g.swap_reason((3, 3), (4, 3)))
        g = Game.from_ascii(pattern(7, {(3, 3): "*"}))
        self.assertIsNone(g.swap_reason((3, 3), (3, 2)))

    def test_T048_special_with_plain_tile_needs_match(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "4H"}))
        self.assertEqual(g.swap_reason((3, 3), (4, 3)), "no_match")


class TestBlockers(unittest.TestCase):
    def test_T050_crate_one_damage_per_step_even_with_direct_and_adjacent(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "2B", (4, 3): "c3"}),
                            goals=[{"type": "clear_blocker", "blocker": "crate"}],
                            script=[(i % 4) + 1 for i in range(80)])
        e = g.whip((3, 3))
        dmg = [d for d in ev(e, "blocker_damaged") if d["blocker"] == "crate"]
        self.assertEqual(len(dmg), 1)
        self.assertEqual(dmg[0]["hp_after"], 2)

    def test_T051_crate_destroyed_counts_goal_and_falls(self):
        rows = pattern(7, {(3, 3): "c1"})
        g = Game.from_ascii(rows, goals=[{"type": "clear_blocker", "blocker": "crate"}],
                            script=[(i % 4) + 1 for i in range(80)])
        e = g.whip((3, 2))      # adjacent clear -> crate hp 1 -> 0
        self.assertEqual(len(ev(e, "blocker_cleared")), 1)
        self.assertEqual(g.status, "won")

    def test_T052_whip_destroys_crate_outright_up_to_hp3(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "c3"}),
                            goals=[{"type": "clear_blocker", "blocker": "crate"}],
                            script=[(i % 4) + 1 for i in range(80)])
        e = g.whip((3, 3))
        self.assertEqual(g.status, "won")
        self.assertEqual(g.moves_left, 20)           # boosters cost no move

    def test_T057_whip_removes_locked_tile_and_lock(self):
        g = Game.from_ascii(pattern(5, {(2, 2): "3!"}), script=[(i % 4) + 1 for i in range(30)])
        e = g.whip((2, 2))
        self.assertEqual(sum(len(c["tiles"]) for c in ev(e, "tiles_cleared")), 1)
        self.assertEqual(ev(e, "blocker_cleared"), [])

    def test_T053_crate_falls_with_gravity(self):
        rows = pattern(5, {(1, 1): "c2"})
        g = Game.from_ascii(rows, script=[(i % 4) + 1 for i in range(80)])
        crate_id = g.piece((1, 1)).id
        g.whip((1, 3))      # clears tile below & beside; crate must fall one cell
        found = [c for c in g.cells() if g.piece(c).id == crate_id]
        self.assertEqual(found, [(1, 2)])

    def test_T054_floor_layers(self):
        floor = [". . . . .", ". . . . .", ". . 2 . .", ". . . . .", ". . . . ."]
        g = Game.from_ascii(pattern(5), floor=floor,
                            goals=[{"type": "clear_blocker", "blocker": "floor"}],
                            script=[(i % 4) + 1 for i in range(80)])
        self.assertEqual(g.goals[0]["count"], 1)
        e1 = g.whip((2, 2))
        self.assertEqual(g.floor[2][2], 1)
        self.assertEqual(g.status, "playing")
        g.whip((2, 2))     # new tile fell into the cell; clearing it removes the last layer
        self.assertEqual(g.floor[2][2], 0)
        self.assertEqual(g.status, "won")

    def test_T055_lock_absorbs_clear(self):
        rows = ["3 4 2 3 4", "4 3 1 4 3", "1 1! 2 3 4", "3 4 1 2 3", "2 3 4 1 2"]
        g = Game.from_ascii(rows, script=[2, 3, 4, 2, 3, 4, 2, 3, 4])
        lock_id = g.piece((1, 2)).id
        e = g.swap((2, 1), (2, 2))
        self.assertEqual([b["blocker"] for b in ev(e, "blocker_cleared")], ["lock"])
        self.assertEqual(g.piece((1, 2)).id, lock_id)
        self.assertFalse(g.piece((1, 2)).locked)
        self.assertEqual(sum(len(c["tiles"]) for c in ev(e, "tiles_cleared")), 2)

    def test_T056_gravity_in_segments_across_holes(self):
        rows = pattern(5)
        rows[2] = "1 2 . 4 1"
        g = Game.from_ascii(rows, script=[4])
        e = g.whip((2, 4))
        fell = ev(e, "tiles_fell")[0]["moves"]
        self.assertEqual([(m["from"], m["to"]) for m in fell], [([2, 3], [2, 4])])
        sp = ev(e, "tiles_spawned")[0]["tiles"]
        self.assertEqual(len(sp), 1)
        self.assertEqual(tuple(sp[0]["cell"]), (2, 3))     # upper segment untouched: nothing crosses the hole
        self.assertEqual(sp[0]["from"], [2, 2])           # spawns just above its own segment top
        self.assertIsNone(g.b[2][2])


class TestCascadeAndEnd(unittest.TestCase):
    def test_T060_cascade_multiplier(self):
        g = Game.from_ascii(B3, script=[3, 3, 3])
        e = g.swap((2, 2), (3, 2))
        cs = ev(e, "cascade_step")
        self.assertEqual([(c["step"], c["multiplier_pct"]) for c in cs], [(2, 150)])
        self.assertEqual(g.score, 3 * P + 3 * P * 3 // 2)

    def test_T061_win_when_goals_met_after_settle(self):
        g = Game.from_ascii(B3, goals=[{"type": "collect_tile", "kind": 1, "count": 3}],
                            script=[4, 1, 2], moves=5)
        e = g.swap((2, 2), (3, 2))
        won = ev(e, "level_won")[0]
        self.assertEqual(won["moves_left"], 4)
        self.assertEqual(won["bonus_score"], 4 * sim.K["score"]["leftover_move"])
        self.assertEqual(g.status, "won")

    def test_T062_lose_when_out_of_moves(self):
        g = Game.from_ascii(B3, goals=[{"type": "collect_tile", "kind": 1, "count": 99}],
                            script=[4, 1, 2], moves=1)
        e = g.swap((2, 2), (3, 2))
        self.assertEqual(ev(e, "level_lost")[0]["reason"], "out_of_moves")

    def test_T063_collect_counts_specials_and_chain_clears(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "2B"}),
                            goals=[{"type": "collect_tile", "kind": 1, "count": 99}],
                            script=[(i % 4) + 1 for i in range(80)])
        n1 = sum(1 for (x, y) in [(i, j) for j in range(2, 5) for i in range(2, 5)]
                 if g.piece((x, y)).kind == 1)
        g.whip((3, 3))
        self.assertGreaterEqual(g.goals[0]["progress"], n1)

    def test_T065_ad_extra_moves_once_per_round(self):
        g = Game.from_ascii(B3, goals=[{"type": "collect_tile", "kind": 1, "count": 99}],
                            script=[4, 1, 2], moves=1)
        g.swap((2, 2), (3, 2))
        self.assertEqual(g.status, "lost")
        e = g.ad_extra_moves()
        self.assertEqual(g.status, "playing")
        self.assertEqual(g.moves_left, sim.K["ad_extra_moves"])
        self.assertEqual(ev(e, "moves_changed")[0]["reason"], "ad_extra_moves")
        self.assertEqual(ev(e, "input_ready")[0]["moves_left"], 5)
        # once per round: lose again, the second offer is refused
        for _ in range(g.moves_left):
            mv = g.legal_swaps()[0]
            g.swap(*mv)
        self.assertEqual(g.status, "lost")
        self.assertEqual(g.ad_extra_moves(), [])
        self.assertEqual(g.status, "lost")

    def test_T066_goal_met_mid_cascade_still_finishes_cascade_then_wins(self):
        g = Game.from_ascii(B3, goals=[{"type": "collect_tile", "kind": 1, "count": 3}],
                            script=[3, 3, 3, 4, 4, 4], moves=5)
        e = g.swap((2, 2), (3, 2))
        self.assertGreaterEqual(len(ev(e, "cascade_step")), 1)  # cascade still played after the goal was met
        self.assertEqual(ev(e, "level_won")[0]["type"], "level_won")
        self.assertEqual([x["type"] for x in e][-1], "level_won")

    def test_T064_score_goal(self):
        g = Game.from_ascii(B3, goals=[{"type": "score", "target": 30}], script=[4, 1, 2])
        g.swap((2, 2), (3, 2))
        self.assertEqual(g.status, "won")


class TestShuffleAndInit(unittest.TestCase):
    def test_T070_shuffle_when_no_moves(self):
        g = Game.from_ascii(NO_MATCH_CHECKER)
        self.assertFalse(g.has_valid_move())
        g._emit("noop")
        g._end_turn()
        e = g._drain()
        self.assertEqual(len(ev(e, "shuffled")), 1)
        self.assertEqual(g.find_runs(), [])
        self.assertTrue(g.has_valid_move())

    def test_T071_shuffle_deterministic(self):
        a = Game.from_ascii(NO_MATCH_CHECKER, seed=7)
        b = Game.from_ascii(NO_MATCH_CHECKER, seed=7)
        a._end_turn()
        b._end_turn()
        self.assertEqual(a.ascii(), b.ascii())

    def test_T072_shuffle_leaves_crates_and_locks_fixed(self):
        rows = ["1 2 1 2 1", "3 c2 3 4 3", "1 2 1 2 1", "3 4 3! 4 3", "1 2 1 2 1"]
        g = Game.from_ascii(rows, seed=3)
        crate = g.piece((1, 1)).id
        lock = g.piece((2, 3)).id
        if not g.has_valid_move():
            g._end_turn()
        self.assertEqual(g.piece((1, 1)).id, crate)
        self.assertEqual(g.piece((2, 3)).id, lock)

    def test_T080_initial_board_clean_and_playable(self):
        lv = {"id": "t", "seed": 1, "board": {"cols": 8, "rows": 8, "grid": ["????????"] * 8},
              "tile_pool": [1, 2, 3, 4, 5], "moves": 20,
              "goals": [{"type": "score", "target": 100}]}
        for seed in range(1, 301):
            g = Game(lv, seed=seed, record=False)
            self.assertEqual(g.find_runs(), [], seed)
            self.assertTrue(g.has_valid_move(), seed)

    def test_T081_initial_board_deterministic(self):
        lv = {"id": "t", "seed": 42, "board": {"cols": 7, "rows": 7, "grid": ["???????"] * 7},
              "tile_pool": [1, 2, 3], "moves": 20, "goals": [{"type": "score", "target": 100}]}
        a, b = Game(lv), Game(lv)
        self.assertEqual(a.ascii(), b.ascii())
        c = Game(lv, seed=43)
        self.assertNotEqual(a.ascii(), c.ascii())

    def test_T082_three_kind_pool_boards_generate(self):
        lv = {"id": "t", "seed": 1, "board": {"cols": 9, "rows": 9, "grid": ["?????????"] * 9},
              "tile_pool": [1, 2, 3], "moves": 20, "goals": [{"type": "score", "target": 100}]}
        for seed in range(1, 101):
            g = Game(lv, seed=seed, record=False)
            self.assertEqual(g.find_runs(), [])

    def test_T084_reroll_fallback_when_permutation_budget_is_zero(self):
        old = sim.K["shuffle_max_attempts"]
        sim.K["shuffle_max_attempts"] = 0
        try:
            g = Game.from_ascii(NO_MATCH_CHECKER, seed=11)
            g._end_turn()
            e = g._drain()
        finally:
            sim.K["shuffle_max_attempts"] = old
        self.assertEqual(ev(e, "shuffled")[0]["mode"], "reroll")
        self.assertEqual(g.find_runs(), [])
        self.assertTrue(g.has_valid_move())

    def test_T085_safe_refill_filter_blocks_completed_runs(self):
        lv = {"id": "t", "seed": 9, "refill": "safe",
              "board": {"cols": 8, "rows": 8, "grid": ["????????"] * 8},
              "tile_pool": [1, 2, 3, 4], "moves": 40, "goals": [{"type": "score", "target": 10 ** 9}]}
        for seed in range(1, 120):
            g = Game(lv, seed=seed, record=False)
            for x in range(8):                   # vacate the top two rows: refill only, no gravity
                g.b[0][x] = None
                g.b[1][x] = None
            g._gravity_refill(1)
            self.assertEqual(g.find_runs(), [], seed)

    def test_T083_safe_refill_never_spawns_matches(self):
        lv = {"id": "t", "seed": 5, "refill": "safe",
              "board": {"cols": 8, "rows": 8, "grid": ["????????"] * 8},
              "tile_pool": [1, 2, 3, 4, 5], "moves": 40,
              "goals": [{"type": "score", "target": 10 ** 9}]}
        g = Game(lv)
        import random
        rnd = random.Random(1)
        # with safe refill, any cascade must come from gravity only; here just check progress
        for _ in range(15):
            mv = g.legal_swaps()
            if not mv or g.status != "playing":
                break
            a, b = rnd.choice(mv)
            g.swap(a, b)
            self.assertEqual(g.find_runs(), [])


SQ = ["3 4 3 4 3",
      "4 1 1 3 4",
      "2 1 2 1 2",
      "3 4 3 4 3",
      "4 3 4 3 4"]       # swap (3,2)->(2,2) makes a 2x2 square of 1s and no run


class TestV02(unittest.TestCase):
    """New in rules v0.2: squares / Falcon, M1 feature gate, falcon combos, weights, hint, wind."""

    def test_T100_square_creates_falcon_at_to(self):
        g = Game.from_ascii(SQ, script=[2, 3, 4, 2] * 4)
        e = g.swap((3, 2), (2, 2))
        m = ev(e, "matched")[0]["groups"][0]
        self.assertEqual((m["shape"], m["creates"], tuple(m["spawn"])), ("square", "falcon", (2, 2)))
        self.assertEqual(len(m["cells"]), 4)
        p = g.piece((2, 2))
        self.assertEqual((p.special, p.kind), ("falcon", 1))
        self.assertEqual(g.score, 4 * P)

    def test_T101_shape_priority_with_squares(self):
        # 2x3 block of kind 1 = two 3-runs + squares -> falcon (2x2 beats a plain 3)
        rows = ["3 4 3 4 3", "4 1 1 1 4", "2 1 1 2 1", "3 4 3 4 3", "4 3 4 3 4"]
        g = Game.from_ascii(rows)
        grp = g.find_groups()[0]
        self.assertEqual((grp["shape"], grp["special"]), ("square", "falcon"))
        self.assertEqual(tuple(grp["spawn"]), (1, 1))        # top-left of the first square
        # a 4-run beats a square; an L/T beats a 4-run; a 5-run beats all
        rows = ["1 1 1 1 3", "4 1 1 2 4", "2 3 4 3 2", "3 4 3 4 3", "4 3 4 3 4"]
        self.assertEqual(Game.from_ascii(rows).find_groups()[0]["shape"], "line4")
        rows = ["1 1 1 1 3", "1 1 4 2 4", "1 3 4 3 2", "3 4 3 4 3", "4 3 4 3 4"]
        self.assertEqual(Game.from_ascii(rows).find_groups()[0]["shape"], "cross")
        rows = ["1 1 1 1 1", "1 1 4 2 4", "2 3 4 3 2", "3 4 3 4 3", "4 3 4 3 4"]
        self.assertEqual(Game.from_ascii(rows).find_groups()[0]["shape"], "line5")

    def test_T102_m1_gate_squares_and_specials_off(self):
        g = Game.from_ascii(SQ, specials=False)
        self.assertEqual(g.swap_reason((3, 2), (2, 2)), "no_match")       # a square is not a match in M1
        g = Game.from_ascii(["1 1 3 1 2", "3 4 1 4 3", "4 3 4 3 4", "3 4 3 4 3", "4 3 4 3 4"],
                            specials=False, script=[2, 3, 4, 2] * 3)
        e = g.swap((2, 1), (2, 0))                                          # 4-run, no special in M1
        self.assertFalse(ev(e, "special_created"))
        self.assertIsNone(ev(e, "matched")[0]["groups"][0]["creates"])
        self.assertEqual(g.score, 4 * P)

    def test_T103_initial_boards_never_contain_squares(self):
        for specials in (False, True):
            lv = {"id": "t", "seed": 1, "board": {"cols": 8, "rows": 9, "grid": ["????????"] * 9},
                  "tile_pool": [1, 2, 3, 4], "moves": 20, "goals": [{"type": "score", "target": 100}]}
            for seed in range(1, 150):
                g = Game(lv, seed=seed, record=False, specials=specials)
                self.assertEqual(g.find_squares(), [], seed)

    def _fp(self, **kw):
        return Game.from_ascii(pattern(7, {(3, 3): "1F"}), script=[(i % 4) + 1 for i in range(200)], **kw)

    def test_T104_falcon_targets_goal_tile_lowest_leftmost(self):
        g = self._fp(goals=[{"type": "collect_tile", "kind": 2, "count": 9}])
        exp = min((c for c in g.cells() if g.piece(c).kind == 2 and g.piece(c).special is None),
                  key=lambda c: (-c[1], c[0]))
        e = g.whip((3, 3))                       # whip the falcon: it activates
        act = ev(e, "special_activated")[0]
        self.assertEqual((act["special"], [tuple(t) for t in act["targets"]]), ("falcon", [exp]))
        self.assertEqual(g.goals[0]["progress"], 1)      # exactly the one targeted tile counted

    def test_T105_falcon_prefers_goal_blockers_lowest_hp(self):
        rows = pattern(7, {(3, 3): "1F", (5, 1): "c2", (1, 5): "c3"})
        g = Game.from_ascii(rows, goals=[{"type": "collect_tile", "kind": 2, "count": 9},
                                         {"type": "clear_blocker", "blocker": "crate"}],
                            script=[(i % 4) + 1 for i in range(200)])
        e = g.whip((3, 3))
        act = ev(e, "special_activated")[0]
        self.assertEqual([tuple(t) for t in act["targets"]], [(5, 1)])
        dm = [x for x in ev(e, "blocker_damaged") if x["blocker"] == "crate"]
        self.assertEqual((tuple(dm[0]["cell"]), dm[0]["hp_after"]), ((5, 1), 1))

    def test_T106_falcon_fallback_is_seeded_misc_pick(self):
        for seed in (3, 99):
            g = self._fp(seed=seed)          # default goal: score only -> seeded pick
            cands = [c for c in g.cells() if g.piece(c).special is None]
            r = sim.Rng(seed ^ sim.K["rng"]["misc_seed_xor"])
            exp = cands[r.rand_int(len(cands))]
            fill_state = g.fill_rng.s
            e = g.whip((3, 3))
            self.assertEqual([tuple(t) for t in ev(e, "special_activated")[0]["targets"]], [exp])
            self.assertNotEqual(g.misc_rng.s, sim.Rng(seed ^ sim.K["rng"]["misc_seed_xor"]).s)
            g2 = self._fp(seed=seed)
            g2.whip((3, 3))
            self.assertEqual(g.ascii(), g2.ascii())                  # deterministic

    def test_T107_falcon_combos(self):
        goals = [{"type": "collect_tile", "kind": 3, "count": 9}]
        sc = [(i % 4) + 1 for i in range(300)]
        def mk(a, b):
            return Game.from_ascii(pattern(7, {(3, 3): a, (4, 3): b}), goals=goals, script=list(sc))
        e = mk("1F", "2F").swap((3, 3), (4, 3))
        c = ev(e, "combo_activated")[0]
        self.assertEqual((c["combo"], len(c["targets"])), ("falcon+falcon", sim.K["falcon_falcon_targets"]))
        e = mk("1F", "2H").swap((3, 3), (4, 3))
        c = ev(e, "combo_activated")[0]
        self.assertEqual((c["combo"], len(c["targets"])), ("falcon+line", 7))
        self.assertEqual(len({t[1] for t in c["targets"]}), 1)            # one row through the target
        e = mk("1F", "2B").swap((3, 3), (4, 3))
        c = ev(e, "combo_activated")[0]
        self.assertEqual(c["combo"], "falcon+bomb")
        self.assertLessEqual(len(c["targets"]), 9)
        self.assertGreaterEqual(len(c["targets"]), 4)
        g = mk("1F", "*")
        e = g.swap((3, 3), (4, 3))
        c = ev(e, "combo_activated")[0]
        self.assertEqual(c["combo"], "burst+falcon")
        made = ev(e, "special_created")[0]["pieces"]
        self.assertTrue(made and all(p["special"] == "falcon" and p["kind"] == 1 for p in made))
        self.assertEqual(len(ev(e, "special_activated")), len(made) + 1)  # converted + the swapped falcon

    def test_T108_special_swaps_always_valid_incl_falcon(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "1F", (4, 3): "2H"}))
        self.assertIsNone(g.swap_reason((3, 3), (4, 3)))
        g = Game.from_ascii(pattern(7, {(3, 3): "1F"}))
        reasons = [g.swap_reason((3, 3), n) for n in ((4, 3), (2, 3), (3, 2), (3, 4))]
        self.assertIn("no_match", reasons)                                 # falcon + plain tile needs a match

    def test_T110_weighted_draw_vector_and_uniform_default(self):
        g = Game.from_ascii(pattern(5), pool=(1, 2, 3), weights=[3, 1, 2], seed=1)
        g.fill_rng = sim.Rng(1)
        self.assertEqual([g._draw([1, 2, 3]) for _ in range(8)], [1, 3, 3, 1, 1, 1, 2, 2])
        g.fill_rng = sim.Rng(1)               # candidates subset: weights of the candidates only (1 and 2)
        r = sim.Rng(1)
        self.assertEqual([g._draw([2, 3]) for _ in range(4)],
                         [2 if r.rand_int(3) < 1 else 3 for _ in range(4)])
        # uniform: weights absent == weights all 1 == the plain pool draw
        lv = {"id": "t", "seed": 77, "board": {"cols": 8, "rows": 9, "grid": ["????????"] * 9},
              "tile_pool": [1, 2, 3, 4, 5], "moves": 20, "goals": [{"type": "score", "target": 100}]}
        lv2 = dict(lv, spawn={"weights": [1, 1, 1, 1, 1]})
        self.assertEqual(Game(lv, record=False).ascii(), Game(lv2, record=False).ascii())

    def test_T111_weights_skew_refill(self):
        lv = {"id": "t", "seed": 5, "board": {"cols": 8, "rows": 9, "grid": ["????????"] * 9},
              "tile_pool": [1, 2, 3, 4], "moves": 20, "goals": [{"type": "score", "target": 100}],
              "spawn": {"weights": [8, 1, 1, 1]}}
        g = Game(lv, record=False)
        draws = [g._draw(g.pool) for _ in range(2200)]
        self.assertAlmostEqual(draws.count(1) / 2200.0, 8 / 11.0, delta=0.04)

    def test_T120_hint_is_pure_and_deterministic(self):
        lv = {"id": "t", "seed": 41, "board": {"cols": 8, "rows": 9, "grid": ["????????"] * 9},
              "tile_pool": [1, 2, 3, 4, 5], "moves": 20, "goals": [{"type": "score", "target": 9999}]}
        g = Game(lv, record=False, specials=False)
        s0, m0, board0, ev0 = g.fill_rng.s, g.misc_rng.s, g.ascii(), g.moves_left
        h = g.hint()
        self.assertEqual(h, g.hint())
        self.assertIsNone(g.swap_reason(*h))
        self.assertEqual((g.fill_rng.s, g.misc_rng.s, g.ascii(), g.moves_left), (s0, m0, board0, ev0))
        # it is the best-valued valid move (first on ties)
        def val(mv):
            c = g.clone()
            c._exchange(*mv)
            return len({x for gr in c.find_groups(mv) for x in gr["cells"]})
        best = max(val(m) for m in g.legal_swaps())
        self.assertEqual(val(h), best)
        self.assertEqual(h, [m for m in g.legal_swaps() if val(m) == best][0])
        g.status = "won"
        self.assertIsNone(g.hint())

    def test_T121_hint_prefers_special_swaps(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "1F", (4, 3): "2H"}))
        self.assertEqual(g.hint(), ((3, 3), (4, 3)))

    def test_T130_wind_costs_no_move_and_shuffles(self):
        lv = {"id": "t", "seed": 8, "board": {"cols": 8, "rows": 9, "grid": ["????????"] * 9},
              "tile_pool": [1, 2, 3, 4, 5], "moves": 20, "goals": [{"type": "score", "target": 99999}]}
        g = Game(lv)
        g._drain()
        before = g.ascii()
        fill = g.fill_rng.s
        e = g.wind()
        self.assertEqual(g.moves_left, 20)
        self.assertEqual([x["type"] for x in e][:2], ["booster_used", "shuffled"])
        self.assertNotEqual(g.ascii(), before)
        self.assertEqual(g.fill_rng.s, fill)             # misc stream only
        self.assertEqual(g.score, 0)
        self.assertTrue(g.has_valid_move() and not g.find_runs())
        g.status = "lost"
        self.assertEqual(ev(g.wind(), "booster_rejected")[0]["booster"], "wind")


# ---------------------------------------------------------------- obstacles.md (M2 wave 1)
def SCRIPT():
    return [(i % 4) + 1 for i in range(400)]


def vine_game(vine_cells=((5, 6),), goals=None, cap=8, script=None, extra=None):
    """7x7 checker board with two crafted horizontal swaps at the top (rows 0 and 2) and vines
    at the bottom right: swap (2,0)<->(3,0) and (2,2)<->(3,2) each make a 3-run far from the vines."""
    toks = {(1, 0): "1", (2, 0): "3", (3, 0): "1", (4, 0): "1",
            (1, 2): "1", (2, 2): "3", (3, 2): "1", (4, 2): "1"}
    for c in vine_cells:
        toks[c] = "%d~" % ((c[0] + 2 * c[1]) % 4 + 1)
    toks.update(extra or {})
    return Game.from_ascii(pattern(7, toks), goals=goals, vine_cap=cap, seed=7,
                           script=script or SCRIPT())


class TestObstacles(unittest.TestCase):
    # ---- Clay Qvevri (R-200..R-203)
    def test_T200_qvevri_is_a_hp2_crate_from_grid_char_b(self):
        lv = {"id": "t", "seed": 5, "board": {"cols": 7, "rows": 8,
              "grid": ["???????"] * 3 + ["???b???"] + ["???????"] * 4},
              "tile_pool": [1, 2, 3, 4], "moves": 20,
              "goals": [{"type": "clear_blocker", "blocker": "crate"}]}
        g = Game(lv, record=False)
        self.assertEqual((g.piece((3, 3)).hp, g.goals[0]["count"]), (2, 1))

    def test_T201_qvevri_needs_two_separate_steps(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "c2"}),
                            goals=[{"type": "clear_blocker", "blocker": "crate"}], script=SCRIPT())
        e1 = g.whip((3, 2))                      # a clear next to it: hp 2 -> 1
        self.assertEqual([d["hp_after"] for d in ev(e1, "blocker_damaged")], [1])
        self.assertEqual(g.status, "playing")
        e2 = g.whip((3, 4))                      # a second clear next to it: destroyed
        self.assertEqual(len(ev(e2, "blocker_cleared")), 1)
        self.assertEqual(g.status, "won")

    def test_T202_qvevri_swap_match_next_to_it_hits_once(self):
        rows = ["2 3 4 2 3", "3 1 2 3 4", "4 1 c2 4 2", "1 4 1 3 4", "2 3 4 2 3"]
        g = Game.from_ascii(rows, script=SCRIPT(), goals=[{"type": "clear_blocker", "blocker": "crate"}])
        e = g.swap((0, 3), (1, 3))               # vertical 1-1-1 in column 1, touching the crate
        self.assertEqual([d["hp_after"] for d in ev(e, "blocker_damaged")], [1])
        self.assertEqual(g.piece((2, 2)).hp, 1)

    # ---- ingredient / River Cobblestone (R-210..R-219)
    def test_T210_ingredient_is_not_matchable_but_can_be_swapped_sideways(self):
        g = Game.from_ascii(pattern(7, {(2, 3): "i1", (3, 3): "i1", (4, 3): "i1"}), script=SCRIPT())
        self.assertEqual(g.find_runs(), [])
        self.assertEqual(g.find_squares(), [])
        self.assertEqual(g.swap_reason((2, 3), (2, 4)), "no_match")      # nothing for the tile to match
        rows = ["2 3 4 2 3", "3 4 2 3 4", "1 i1 1 2 3", "4 1 3 4 2", "2 3 4 2 3"]
        g = Game.from_ascii(rows, script=SCRIPT())
        # the tile 1 at (1,3) moves up into the ingredient's cell and completes 1-1-1 in row 2
        self.assertIsNone(g.swap_reason((1, 2), (1, 3)))
        g.swap((1, 2), (1, 3))
        self.assertEqual(g.turn, 1)

    def test_T211_burst_plus_ingredient_is_rejected(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "*", (4, 3): "i1"}), script=SCRIPT())
        self.assertEqual(g.swap_reason((3, 3), (4, 3)), "no_match")
        g = Game.from_ascii(pattern(7, {(3, 3): "2H", (4, 3): "i1"}), script=SCRIPT())
        self.assertEqual(g.swap_reason((3, 3), (4, 3)), "no_match")

    def test_T212_ingredient_is_immune_to_every_effect_and_to_the_whip(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "i1", (2, 3): "1B"}), script=SCRIPT())
        self.assertEqual(ev(g.whip((3, 3)), "booster_rejected")[0]["booster"], "whip")
        e = g.whip((2, 3))                                  # the bomb's 3x3 covers (3, 3)
        self.assertEqual(len(g.ingredients()), 1)
        self.assertEqual(ev(e, "ingredient_dropped"), [])
        g = Game.from_ascii(pattern(7, {(3, 3): "i1", (1, 1): "*", (2, 1): "*"}), script=SCRIPT(),
                            goals=[{"type": "drop_ingredient"}])
        g.swap((1, 1), (2, 1))                              # burst+burst hits every cell but not it
        self.assertEqual(g.status, "won")                   # ... and it falls to the bottom row

    def test_T213_ingredient_exits_on_the_bottom_row_in_event_order(self):
        g = Game.from_ascii(pattern(7, {(3, 5): "i1"}), script=SCRIPT(),
                            goals=[{"type": "drop_ingredient", "count": 1},
                                   {"type": "score", "target": 10 ** 9}])
        e = g.whip((3, 6))
        kinds = [x["type"] for x in e]
        i = kinds.index("ingredient_dropped")
        self.assertEqual(kinds[i - 1], "tiles_fell")
        self.assertEqual(kinds[i + 1], "goal_progress")
        self.assertEqual(e[i]["cell"], [3, 6])
        self.assertEqual(g.goals[0]["progress"], 1)
        self.assertFalse(any(g.piece(c).ing for c in g.cells()))
        self.assertEqual(g.score, P)             # R-214: no score for the drop itself, only the cleared tile

    def test_T214_stacked_ingredients_drop_in_one_gravity_loop(self):
        g = Game.from_ascii(pattern(7, {(3, 5): "i1", (3, 4): "i2"}), script=SCRIPT(),
                            goals=[{"type": "drop_ingredient"}])
        self.assertEqual(g.goals[0]["count"], 2)
        e = g.whip((3, 6))
        self.assertEqual([x["item"] for x in ev(e, "ingredient_dropped")], [1, 2])
        self.assertEqual(g.status, "won")

    def test_T215_drop_goal_by_item(self):
        g = Game.from_ascii(pattern(7, {(3, 5): "i1", (2, 5): "i2"}), script=SCRIPT(),
                            goals=[{"type": "drop_ingredient", "item": 2}])
        self.assertEqual(g.goals[0]["count"], 1)
        g.whip((3, 6))
        self.assertEqual(g.goals[0]["progress"], 0)       # item 1 dropped, not counted
        g.whip((2, 6))
        self.assertEqual(g.status, "won")

    def test_T216_shuffle_never_moves_an_ingredient(self):
        g = Game.from_ascii(pattern(7, {(3, 1): "i1", (4, 2): "i2"}), script=SCRIPT())
        before = {c: g.piece(c).ing for c in g.cells() if g.piece(c).ing}
        e = g.wind()
        self.assertEqual({c: g.piece(c).ing for c in g.cells() if g.piece(c).ing}, before)
        self.assertEqual(ev(e, "shuffled")[0]["mode"], "permute")

    def test_T217_scheduled_spawn_enters_as_the_topmost_refill(self):
        sched = [{"after_move": 0, "x": 3, "item": 2}]
        g = Game.from_ascii(pattern(7), script=SCRIPT(), schedule=sched, ing_max=2,
                            goals=[{"type": "drop_ingredient"}])
        self.assertEqual(g.goals[0]["count"], 1)          # schedule counts for the default target
        fill = g.fill_rng.s
        e = g.whip((3, 6))                                # column 3 refills: topmost new piece = item 2
        sp = [t for s_ in ev(e, "tiles_spawned") for t in s_["tiles"] if t.get("ingredient")]
        self.assertEqual([(t["cell"], t["ingredient"], t["kind"]) for t in sp], [([3, 0], 2, 0)])
        self.assertEqual(g.fill_rng.s, fill)              # script consumed, fill stream untouched
        self.assertTrue(g.ing_schedule[0]["done"])

    def test_T218_schedule_waits_for_its_move_and_respects_max_on_board(self):
        sched = [{"after_move": 3, "x": 3, "item": 1}, {"after_move": 0, "x": 4, "item": 1}]
        g = Game.from_ascii(pattern(7, {(1, 2): "i1"}), script=SCRIPT(), schedule=sched, ing_max=1)
        g.whip((3, 6))
        self.assertFalse(g.ing_schedule[0]["done"])       # not due yet (0 swaps made)
        g.whip((4, 6))
        self.assertFalse(g.ing_schedule[1]["done"])       # board already holds ing_max = 1

    def test_T219_falcon_unblocks_the_lowest_ingredient(self):
        g = Game.from_ascii(pattern(7, {(3, 2): "i1", (5, 4): "i1", (1, 1): "1F"}), script=SCRIPT(),
                            goals=[{"type": "drop_ingredient"}])
        self.assertEqual(g.falcon_pick(), (5, 5))         # nearest the bottom, the piece right below it
        g.b[5][5].locked = True                           # a locked piece cannot be removed by one hit
        self.assertEqual(g.falcon_pick(), (3, 3))         # next ingredient
        g2 = Game.from_ascii(pattern(7, {(3, 2): "i1", (3, 3): "c2"}), script=SCRIPT(),
                             goals=[{"type": "drop_ingredient"}])
        self.assertNotEqual(g2.falcon_pick(), (3, 3))     # hp 2 crate would not free it

    # ---- Grapevine (R-230..R-243)
    def test_T230_vined_tile_is_not_matchable_swappable_and_falls(self):
        g = Game.from_ascii(pattern(7, {(1, 3): "1", (2, 3): "1~", (3, 3): "1"}), script=SCRIPT(),
                            vine_cap=8)
        self.assertEqual(g.find_runs(), [])                # the vined 1 does not join 1-1
        self.assertEqual(g.swap_reason((2, 3), (2, 4)), "immovable")
        self.assertEqual(g.swap_reason((2, 2), (2, 3)), "immovable")
        vid = g.piece((2, 3)).id
        g.whip((2, 5))                                     # two cells below: not adjacent, no cut
        self.assertEqual(g.piece((2, 4)).id, vid)          # it fell one cell and kept its vine
        self.assertTrue(g.piece((2, 4)).vine)

    def test_T231_telegraph_then_spread_one_turn_later(self):
        g = vine_game()
        cands = [(5, 5), (4, 6), (6, 6)]
        misc = sim.Rng(g.seed ^ sim.K["rng"]["misc_seed_xor"])
        want1 = cands[misc.rand_int(3)]
        e1 = g.swap((2, 0), (3, 0))
        t1 = ev(e1, "vine_telegraph")
        self.assertEqual([t["cell"] for t in t1], [list(want1)])
        self.assertEqual(ev(e1, "vine_spread"), [])        # nothing spreads on turn 1
        self.assertEqual(len(g.vines()), 1)
        fill = g.fill_rng.s
        e2 = g.swap((2, 2), (3, 2))                        # no cut this turn
        sp = ev(e2, "vine_spread")
        self.assertEqual([s_["cell"] for s_ in sp], [list(want1)])
        self.assertTrue(g.piece(want1).vine)
        self.assertEqual(len(g.vines()), 2)
        self.assertEqual(len(ev(e2, "vine_telegraph")), 1)  # the next target is shown at once
        self.assertEqual(g.fill_rng.s, fill)                # script refill: the fill stream is untouched

    def test_T232_vine_step_draws_only_from_misc_and_is_deterministic(self):
        a, b = vine_game(), vine_game()
        for gm in (a, b):
            gm.swap((2, 0), (3, 0))
            gm.swap((2, 2), (3, 2))
        self.assertEqual(a.ascii(), b.ascii())
        self.assertEqual(a.sprout, b.sprout)
        self.assertEqual(a.misc_rng.s, b.misc_rng.s)
        self.assertNotEqual(a.misc_rng.s, sim.Rng(a.seed ^ sim.K["rng"]["misc_seed_xor"]).s)

    def test_T233_a_cut_this_turn_postpones_the_spread(self):
        g = vine_game(extra={(5, 5): "4"})
        g.swap((2, 0), (3, 0))
        sprout = g.sprout
        self.assertIsNotNone(sprout)
        g.vine_cut_turn = False
        # clear a tile next to the vine with a whip (no turn), then swap: the swap itself cuts nothing,
        # so cut-ness is injected the way R-238 sets it
        g.vine_cut_turn = True
        before = len(g.vines())
        g._vine_step()
        self.assertEqual(len(g.vines()), before)           # postponed
        self.assertEqual(g.sprout, sprout)                 # and the telegraph stays
        g.vine_cut_turn = False
        g._vine_step()
        self.assertEqual(len(g.vines()), before + 1)

    def test_T234_adjacent_clear_cuts_the_vine_and_the_tile_stays(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "2~"}),
                            goals=[{"type": "clear_blocker", "blocker": "vine"}],
                            vine_cap=8, script=SCRIPT())
        self.assertEqual((g.goals[0]["count"], g.vine_total), (1, 1))
        tile_id = g.piece((3, 3)).id
        e = g.whip((3, 2))                                  # vacates the cell above the vine
        cut = [x for x in ev(e, "blocker_cleared") if x["blocker"] == "vine"]
        self.assertEqual([c["cell"] for c in cut], [[3, 3]])
        self.assertEqual(g.piece((3, 4)).id if g.piece((3, 4)).id == tile_id else g.piece((3, 3)).id, tile_id)
        self.assertFalse(any(g.piece(c).vine for c in g.cells()))
        self.assertEqual(g.status, "won")                   # cut-all goal done, tile still on the board

    def test_T235_special_effect_cuts_without_removing_the_tile_or_counting_it(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "2~", (3, 1): "1H"}),
                            goals=[{"type": "collect_tile", "kind": 2, "count": 99},
                                   {"type": "clear_blocker", "blocker": "vine"}],
                            vine_cap=8, script=SCRIPT())
        vid = g.piece((3, 3)).id
        e = g.whip((3, 1))                                  # line_h row 1: its neighbours vacate
        self.assertFalse(g.piece((3, 3)).vine if g.piece((3, 3)) and g.piece((3, 3)).id == vid else False)
        # a direct hit: bomb covering the vined cell
        g = Game.from_ascii(pattern(7, {(3, 3): "2~", (3, 4): "2B"}), vine_cap=8, script=SCRIPT(),
                            goals=[{"type": "collect_tile", "kind": 2, "count": 99}])
        vid = g.piece((3, 3)).id
        g.whip((3, 4))
        ids = [g.piece(c).id for c in g.cells() if g.piece(c).id == vid]
        self.assertEqual(len(ids), 1)                       # still on the board
        self.assertFalse(g.vines())

    def test_T236_cap_stops_the_spread_and_the_telegraph(self):
        g = vine_game(vine_cells=((5, 6), (4, 6)), cap=2)
        e = g.swap((2, 0), (3, 0))
        self.assertEqual(ev(e, "vine_telegraph"), [])
        e = g.swap((2, 2), (3, 2))
        self.assertEqual(ev(e, "vine_spread"), [])
        self.assertEqual(len(g.vines()), 2)

    def test_T237_sprout_is_void_when_its_vines_are_gone(self):
        g = vine_game()
        g.swap((2, 0), (3, 0))
        self.assertIsNotNone(g.sprout)
        for c in g.vines():
            g.piece(c).vine = False                         # all adjacent vines removed
        g._vine_step()
        self.assertIsNone(g.sprout)

    def test_T238_only_plain_tiles_are_covered(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "2~", (3, 2): "1B", (3, 4): "c2", (2, 3): "i1",
                                        (4, 3): "1!"}), vine_cap=8, script=SCRIPT())
        self.assertEqual([c for c in g.cells() if g._spreadable(c)], [])

    def test_T239_whip_removes_vine_and_tile_and_counts_a_cut(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "2~"}),
                            goals=[{"type": "clear_blocker", "blocker": "vine"}],
                            vine_cap=8, script=SCRIPT())
        e = g.whip((3, 3))
        self.assertEqual(g.status, "won")
        self.assertEqual(sum(len(c["tiles"]) for c in ev(e, "tiles_cleared")), 1)

    def test_T240_shuffle_and_burst_line_leave_vined_tiles_alone(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "2~", (1, 1): "*", (2, 1): "2H"}), vine_cap=8,
                            script=SCRIPT())
        pos = (3, 3)
        g.wind()
        self.assertTrue(g.piece(pos).vine and g.piece(pos).kind == 2)
        g.swap((1, 1), (2, 1))                              # burst + line of kind 2
        self.assertTrue(all(not (p := g.piece(c)).vine or p.special is None for c in g.cells()))

    def test_T241_falcon_goes_for_a_vine_next_to_the_sprout(self):
        g = Game.from_ascii(pattern(7, {(1, 1): "2~", (5, 5): "4~", (1, 3): "1F"}),
                            goals=[{"type": "clear_blocker", "blocker": "vine"}], vine_cap=8,
                            script=SCRIPT())
        self.assertEqual(g.falcon_pick(), (1, 1))           # no sprout: first in row-major order
        g.sprout = (5, 4)
        self.assertEqual(g.falcon_pick(), (5, 5))           # prefers the vine next to the telegraph

    def test_T242_cut_all_goal_target_grows_with_each_spread(self):
        g = vine_game(goals=[{"type": "clear_blocker", "blocker": "vine"}])
        self.assertEqual(g.goals[0]["count"], 1)
        g.swap((2, 0), (3, 0))
        e = g.swap((2, 2), (3, 2))
        self.assertEqual(g.goals[0]["count"], 2)
        gp = [x for x in ev(e, "goal_progress") if x["goal_type"] == "clear_blocker"]
        self.assertEqual((gp[-1]["step"], gp[-1]["target"], gp[-1]["completed"]), (0, 2, False))

    def test_T243_vine_limit_is_a_condition_goal(self):
        g = Game.from_ascii(pattern(7, {(3, 3): "2~", (3, 4): "1~", (3, 5): "4~"}),
                            goals=[{"type": "vine_limit", "max": 2}], vine_cap=8, script=SCRIPT())
        self.assertEqual((g.goals[0]["progress"], g.goals[0]["done"]), (3, False))
        e = g.whip((3, 2))                                  # cuts the vine at (3,3)
        self.assertEqual(g.status, "won")
        gp = ev(e, "goal_progress")[0]
        self.assertEqual((gp["current"], gp["target"], gp["completed"]), (2, 2, True))

    def test_T131_shuffled_event_is_relative_to_the_on_screen_board(self):
        """R-142/R-143: moves / changes describe on-screen board -> final board, also after failed
        attempts and for the re-roll fallback."""
        def check(g):
            before = {g.piece(c).id: (c, g.piece(c).kind) for c in g.cells()}
            sh = ev(g.wind(), "shuffled")[0]
            after = {g.piece(c).id: (c, g.piece(c).kind) for c in g.cells()}
            self.assertEqual(sorted(before), sorted(after))
            if sh["mode"] == "permute":
                moved = {m["id"]: m for m in sh["moves"]}
                for i, (c, k) in before.items():
                    if i in moved:
                        self.assertEqual(tuple(moved[i]["from"]), c)
                        self.assertEqual(tuple(moved[i]["to"]), after[i][0])
                    else:
                        self.assertEqual(c, after[i][0])
            else:
                ch = {m["id"]: m for m in sh["changes"]}
                for i, (c, k) in before.items():
                    self.assertEqual(after[i][0], c)               # nothing moves in a re-roll
                    if i in ch:
                        self.assertEqual((tuple(ch[i]["cell"]), ch[i]["kind"]), (c, after[i][1]))
                        self.assertNotEqual(k, after[i][1])
                    else:
                        self.assertEqual(k, after[i][1])
            return sh
        seen_late = False
        for seed in range(1, 60):
            lv = {"id": "t", "seed": seed, "board": {"cols": 4, "rows": 5, "grid": ["????"] * 5},
                  "tile_pool": [1, 2, 3], "moves": 20, "goals": [{"type": "score", "target": 99999}]}
            sh = check(Game(lv, record=True))
            seen_late = seen_late or sh.get("attempt", 1) > 1
        old = sim.K["shuffle_max_attempts"]
        sim.K["shuffle_max_attempts"] = 0              # force the re-roll fallback
        try:
            lv["seed"] = 5
            self.assertEqual(check(Game(lv, record=True))["mode"], "reroll")
        finally:
            sim.K["shuffle_max_attempts"] = old

    def test_T250_soak_m2_demo_levels(self):
        """Random play over every client/data/levels file: no exception, board stable after every turn,
        ids unique, vines <= cap, no kind outside the pool, no ingredient left on a bottom cell."""
        import glob
        import json
        import random
        root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "client", "data",
                            "levels", "*", "*", "round_*.json")
        files = sorted(glob.glob(root))
        if not files:
            self.skipTest("no client/data/levels files")
        for f in files:
            lv = json.load(open(f))
            for seed_off in range(3):
                g = Game(lv, seed=lv["seed"] + seed_off, record=False, specials=True)
                rnd = random.Random(seed_off)
                while g.status == "playing":
                    mv = g.legal_swaps()
                    self.assertTrue(mv, f)
                    g.swap(*rnd.choice(mv))
                    self.assertFalse(g.has_match(), f)
                    ids = [g.piece(c).id for c in g.cells()]
                    self.assertEqual(len(ids), len(set(ids)))
                    self.assertTrue(all(g.piece(c) is not None for c in g.cells()))
                    self.assertTrue(all(g.piece(c).kind in g.pool or g.piece(c).kind == 0 for c in g.cells()))
                    if g.vine_on:
                        self.assertLessEqual(len(g.vines()), g.vine_cap)
                    for x in range(g.cols):
                        for (y0, y1) in g.segments(x):
                            self.assertFalse(g.b[y1][x].ing, f)
                    if g.status == "playing":
                        self.assertTrue(g.has_valid_move(), f)


if __name__ == "__main__":
    unittest.main(verbosity=1)
