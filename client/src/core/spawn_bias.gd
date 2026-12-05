class_name SpawnBias
extends RefCounted
## Goal-aware spawn bias (docs/design/m2-specs.md §2, R-310..R-318) and the core side of the assist
## plan (§3: R-315, R-322, R-323). Pure, integer-only. Mirrors the reference functions in
## docs/design/tools/sim.py: `effective_extra`, `assist_bias_extra`, `effective_moves`, `bias_weights`.
## The meta layer (AssistPolicy) calls these too, so the plan and the core can never disagree.


## R-315: e = min(spawn_bias.extra_max, author + assist_extra). rules.json without a `spawn_bias`
## block has extra_max 0, so the bias stays off. The R-314 cap is applied per refill, not here.
static func effective_extra(author: int, assist_extra: int, rules: RulesConfig) -> int:
	return mini(rules.spawn_bias_extra_max, maxi(0, author) + maxi(0, assist_extra))


## R-323: the `assist_extra` of assist level `assist` (rules.json assist.bias_extra).
static func assist_extra(assist: int, rules: RulesConfig) -> int:
	if assist < 0 or assist >= rules.assist_bias_extra.size():
		return 0
	return rules.assist_bias_extra[assist]


## R-322: assist bonus moves, top assist level only: min(cap, ceil(moves × pct / 100)) in integers.
static func assist_moves(moves: int, assist: int, rules: RulesConfig) -> int:
	var top := rules.assist_thresholds.size() - 1
	if assist <= 0 or assist < top or rules.assist_extra_moves_pct <= 0:
		return 0
	@warning_ignore("integer_division")
	var bonus := (moves * rules.assist_extra_moves_pct + 99) / 100
	return mini(rules.assist_extra_moves_cap, bonus)


## R-313 / R-314: the effective weights w' for the pool-aligned static weights `w`, the pool indices
## `biased` (unique) and the extra `e`. Lowers e by 1 until the biased kinds gain at most
## spawn_bias.max_lift_pp percentage points of draw probability over the WHOLE pool (cross-
## multiplication, never floats). Writes w' into `out` (resized; = w when e ends at 0) and returns
## the e actually used (0 = no bias). `out` is caller-owned so a refill allocates nothing.
static func weights(w: Array[int], biased: Array[int], e: int, rules: RulesConfig, out: Array[int]) -> int:
	out.resize(w.size())
	var sw := 0
	var sn := 0
	for i in w.size():
		sw += w[i]
		if biased.has(i):
			sn += w[i]
	if not biased.is_empty():
		while e > 0:
			var swp := 0
			var snp := 0
			for i in w.size():
				var v := w[i]
				if biased.has(i):
					v = mini(v + e, rules.weights_max)
					snp += v
				out[i] = v
				swp += v
			# snp/swp - sn/sw > max_lift/100  <=>  (snp*sw - sn*swp) * 100 > max_lift * swp * sw
			if (snp * sw - sn * swp) * 100 > rules.spawn_bias_max_lift_pp * swp * sw:
				e -= 1
				continue
			return e
	for i in w.size():
		out[i] = w[i]
	return 0
