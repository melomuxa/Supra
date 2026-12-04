class_name Xorshift32
extends RefCounted
## Deterministic xorshift32 (match-rules R-010..R-014). Pure logic.
## GDScript ints are signed 64-bit, so every shift-left is masked to 32 bits.

const MASK32: int = 0xFFFFFFFF

var state: int = 0
var _range_shift: int = 0


## R-010: state = seed & MASK32 (0 -> zero_replacement), then discard `warmup` outputs.
func _init(seed_value: int, warmup: int, zero_replacement: int, range_shift: int) -> void:
	var s: int = seed_value & MASK32
	if s == 0:
		s = zero_replacement & MASK32
	state = s
	_range_shift = range_shift
	for _i in warmup:
		next_u32()


static func from_rules(seed_value: int, rules: RulesConfig) -> Xorshift32:
	return Xorshift32.new(seed_value, rules.rng_warmup_discards,
			rules.rng_zero_seed_replacement, rules.rng_range_shift)


func next_u32() -> int:
	var x: int = state
	x ^= (x << 13) & MASK32
	x ^= x >> 17
	x ^= (x << 5) & MASK32
	state = x
	return x


## R-011: (next_u32() >> range_shift) % n, n >= 1.
func rand_int(n: int) -> int:
	assert(n >= 1, "rand_int needs n >= 1")
	return (next_u32() >> _range_shift) % n


func clone() -> Xorshift32:
	var r := Xorshift32.new(1, 0, 1, _range_shift)
	r.state = state
	return r
