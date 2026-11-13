# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Pcg32 extends RefCounted
## PCG32 (XSH RR output of a 64 bit linear congruential generator), exactly as
## the reference pcg32_random_r and pcg32_srandom_r of pcg-random.org (ARCH 3.2).
## The state is held as two halves of 32 bits and every product is built from
## 16 bit pieces, so no value ever reaches 2^63 or goes negative. The result does
## not depend on how any platform treats integer overflow.

const M32: int = 0xFFFFFFFF
const M16: int = 0xFFFF
const MUL_HI: int = 0x5851F42D  # 6364136223846793005 = 0x5851F42D4C957F2D
const MUL_LO: int = 0x4C957F2D

var _hi: int = 0
var _lo: int = 0
var _inc_hi: int = 0
var _inc_lo: int = 0


## Each value is 0 to 2^32 - 1. Anything else is a programming error: push_error,
## then seed 0, 0.
func _init(initstate: int, initseq: int) -> void:
	if initstate < 0 or initstate > M32 or initseq < 0 or initseq > M32:
		push_error("Pcg32: seed out of range")
		initstate = 0
		initseq = 0
	_hi = 0
	_lo = 0
	_inc_lo = ((initseq << 1) | 1) & M32
	_inc_hi = (initseq >> 31) & M32
	next_u32()
	var sum_lo: int = _lo + initstate
	_lo = sum_lo & M32
	_hi = (_hi + (sum_lo >> 32)) & M32
	next_u32()


## (a * b) mod 2^32 for a and b below 2^32.
static func _mul32_low(a: int, b: int) -> int:
	var a0: int = a & M16
	var a1: int = a >> 16
	var b0: int = b & M16
	var b1: int = b >> 16
	return (a0 * b0 + (((a1 * b0 + a0 * b1) & M16) << 16)) & M32


## state = state * MUL + inc, mod 2^64.
func _step() -> void:
	var l0: int = _lo & M16
	var l1: int = _lo >> 16
	var m0: int = MUL_LO & M16
	var m1: int = MUL_LO >> 16
	var p0: int = l0 * m0
	var mid: int = l1 * m0 + l0 * m1
	var p2: int = l1 * m1
	var low: int = p0 + ((mid & M16) << 16)
	var new_lo: int = low & M32
	var high: int = p2 + (mid >> 16) + (low >> 32)
	var new_hi: int = (high + _mul32_low(_hi, MUL_LO) + _mul32_low(_lo, MUL_HI)) & M32
	var sum_lo: int = new_lo + _inc_lo
	_lo = sum_lo & M32
	_hi = (new_hi + _inc_hi + (sum_lo >> 32)) & M32


## 0 to 2^32 - 1.
func next_u32() -> int:
	var oh: int = _hi
	var ol: int = _lo
	_step()
	var xh: int = oh ^ (oh >> 18)
	var xl: int = ol ^ (((ol >> 18) | (oh << 14)) & M32)
	var xs: int = ((xl >> 27) | (xh << 5)) & M32
	var rot: int = oh >> 27  # old >> 59
	return ((xs >> rot) | (xs << ((32 - rot) & 31))) & M32


## 0 to bound - 1, without bias. Bound 1 to 2^32 - 1. The reference bounded draw:
## draw until the value is at least (2^32 - bound) mod bound, then take it mod bound.
## It consumes one draw or more, in that order.
func below(bound: int) -> int:
	var threshold: int = (4294967296 - bound) % bound
	var r: int = next_u32()
	while r < threshold:
		r = next_u32()
	return r % bound
