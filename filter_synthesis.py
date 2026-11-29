import numpy as np

TAPS = 16
COEFF_BITS, COEFF_FRAC = 16, 16
IN_BITS, OUT_BITS = 12, 16

CUTOFF = 0.1    # Fraction of the sampling frequency

 
def design(taps, cutoff):
    """Windowed-sinc low-pass (Hamming window), unity DC gain filter"""
    n = np.arange(taps) - (taps - 1) / 2
    h = 2 * cutoff * np.sinc(2 * cutoff * n) * np.hamming(taps)
    return h / h.sum()

def to_fixed_precision(h, bits, frac):
    """Convert to fixed precision"""
    q = np.round(h * 2**frac).astype(np.int64)
    lim = 2**(bits - 1)
    assert q.min() >= -lim and q.max() < lim, "coefficient does not fit; reduce gain or widen"
    return q

def fir_int(x, h_q, frac, out_bits):
    "Apply filter to the input signal"
    acc = np.convolve(x.astype(np.int64), h_q)[:len(x)]
    y = (acc + (1 << (frac - 1))) >> frac
    lo, hi = -(1 << (out_bits - 1)), (1 << (out_bits - 1)) - 1
    return acc, np.clip(y, lo, hi)

def write_hex(path, values, bits):
    width = (bits + 3) // 4
    mask = (1 << bits) - 1
    with open(path, "w") as f:
        for v in values:
            f.write(f"{int(v) & mask:0{width}x}\n")   

def tests(rng):
    hi = 2**(IN_BITS - 1) - 1
    lo = -2**(IN_BITS - 1)
    z = np.zeros(TAPS, dtype=np.int64)
    impulse = np.concatenate([[1000], np.zeros(TAPS + 3)]).astype(np.int64)
    step = np.concatenate([np.full(3 * TAPS, 1000), z])
    square = np.concatenate([np.tile(np.repeat([hi, lo], 4), 6), z])
    rand = rng.integers(lo, hi + 1, 512)
    return np.concatenate([impulse, z, step, z, square, z, rand]).astype(np.int64)

def make_filter():
    rng = np.random.default_rng(1)
    h = design(TAPS, CUTOFF)
    h_q = to_fixed_precision(h, COEFF_BITS, COEFF_FRAC)
    x = tests(rng)
    acc, y = fir_int(x, h_q, COEFF_FRAC, OUT_BITS)
    need = int(np.ceil(np.log2(np.abs(acc).max() + 1))) + 1       # +1 for the sign bit
    print(f"taps={TAPS}  samples={len(x)}  coefficients={h_q.tolist()}")
    print(f"max |accumulator| needs {need} signed bits; "
          f"worst case by formula: {IN_BITS + COEFF_BITS + int(np.ceil(np.log2(TAPS)))}")
    print(f"coefficient quantisation: max |h - h_q/2^Q| = {np.abs(h - h_q / 2** COEFF_FRAC).max():.2e}")
    print(f"saturated outputs: {int(np.sum((y == 2**(OUT_BITS-1)-1) | (y == -2**(OUT_BITS-1))))}")
 
    write_hex("coeffs.hex", h_q, COEFF_BITS)
    write_hex("in.hex", x, IN_BITS)
    write_hex("expected.hex", y, OUT_BITS)
    print("wrote coeffs.hex, in.hex, expected.hex")
