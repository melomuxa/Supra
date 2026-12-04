extends GutTest
## covers: R-010, R-011, R-012, R-014, R-021b (T-001, T-002, T-110, T-111)

const H := preload("res://tests/unit/m3_helper.gd")


func test_T001_rng_vectors() -> void:
	var r := Xorshift32.from_rules(12345, H.rules())
	var got: Array[int] = []
	for i in 4:
		got.append(r.next_u32())
	assert_eq(got, [2359762552, 2188185676, 754225086, 492910303] as Array[int])
	r = Xorshift32.from_rules(1, H.rules())
	var ints: Array[int] = []
	for i in 8:
		ints.append(r.rand_int(6))
	assert_eq(ints, [1, 5, 4, 1, 1, 2, 3, 3] as Array[int])
	var r0 := Xorshift32.from_rules(0, H.rules())
	var r1 := Xorshift32.from_rules(625341585, H.rules())
	assert_eq(r0.next_u32(), r1.next_u32(), "seed 0 behaves as zero_seed_replacement")


## Independent formulation: shifts as multiplication modulo 2^32.
func test_T002_independent_xorshift() -> void:
	var s := 12345
	var outs: Array[int] = []
	for i in 12:
		s = s ^ ((s * 8192) % 4294967296)
		s = s ^ (s / 131072)
		s = s ^ ((s * 32) % 4294967296)
		if i >= 8:
			outs.append(s)
	assert_eq(outs, [2359762552, 2188185676, 754225086, 492910303] as Array[int])


func test_values_stay_within_32_bits() -> void:
	var r := Xorshift32.from_rules(0xFFFFFFFF, H.rules())
	for i in 2000:
		var v := r.next_u32()
		assert_true(v >= 0 and v <= 0xFFFFFFFF)
		if v < 0 or v > 0xFFFFFFFF:
			break


func test_R012_two_independent_streams() -> void:
	var g := H.from_ascii(H.B3, {"seed": 42})
	var misc := Xorshift32.from_rules(42 ^ H.rules().rng_misc_seed_xor, H.rules())
	var fill := Xorshift32.from_rules(42, H.rules())
	assert_eq(g.misc_rng.state, misc.state)
	assert_eq(g.fill_rng.state, fill.state)
	assert_ne(g.misc_rng.state, g.fill_rng.state)


func test_T110_weighted_draw_vector_and_uniform_default() -> void:
	var g := H.from_ascii(H.pattern(5), {"pool": [1, 2, 3], "weights": [3, 1, 2], "seed": 1})
	g.fill_rng = Xorshift32.from_rules(1, H.rules())
	var draws: Array[int] = []
	for i in 8:
		draws.append(g.draw_weighted([1, 2, 3] as Array[int]))
	assert_eq(draws, [1, 3, 3, 1, 1, 1, 2, 2] as Array[int])
	# candidate subset: weights of the candidates only (kinds 2 and 3 -> 1 and 2)
	g.fill_rng = Xorshift32.from_rules(1, H.rules())
	var r := Xorshift32.from_rules(1, H.rules())
	for i in 4:
		var expect := 2 if r.rand_int(3) < 1 else 3
		assert_eq(g.draw_weighted([2, 3] as Array[int]), expect)
	# uniform: weights absent == weights all 1
	var lv := H.level_dict(8, 9, [1, 2, 3, 4, 5], 77)
	var lv2 := H.level_dict(8, 9, [1, 2, 3, 4, 5], 77, {"spawn": {"weights": [1, 1, 1, 1, 1]}})
	assert_eq(H.ascii(H.game_from_level(lv)), H.ascii(H.game_from_level(lv2)))


func test_T111_weights_skew_refill() -> void:
	var lv := H.level_dict(8, 9, [1, 2, 3, 4], 5, {"spawn": {"weights": [8, 1, 1, 1]}})
	var g := H.game_from_level(lv)
	var ones := 0
	for i in 2200:
		if g.draw_weighted(g.pool) == 1:
			ones += 1
	assert_almost_eq(ones / 2200.0, 8.0 / 11.0, 0.04)
