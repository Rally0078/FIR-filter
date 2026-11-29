import marimo

__generated_with = "0.25.2"
app = marimo.App()


@app.cell
def _():
    import numpy as np
    import matplotlib.pyplot as plt 
    from filter_synthesis import design, to_fixed_precision, tests, fir_int
    TAPS = 16
    COEFF_BITS, COEFF_FRAC = 16, 16
    IN_BITS, OUT_BITS = 12, 16

    CUTOFF = 0.1    # Fraction of the sampling frequency
    return (
        COEFF_BITS,
        COEFF_FRAC,
        CUTOFF,
        OUT_BITS,
        TAPS,
        design,
        fir_int,
        np,
        plt,
        tests,
        to_fixed_precision,
    )


@app.function
def read_hex(path, bits, signed=False):
    mask = (1 << bits) - 1
    sign_bit = 1 << (bits - 1) if bits > 0 else 0
    values = []
    with open(path, "r") as f:
        for line in f:
            token = line.strip()
            if not token:
                continue
            val = int(token, 16) & mask
            if signed and bits > 0 and (val & sign_bit):
                val -= 1 << bits
            values.append(val)

    return values


@app.cell
def _(
    COEFF_BITS,
    COEFF_FRAC,
    CUTOFF,
    OUT_BITS,
    TAPS,
    design,
    fir_int,
    np,
    tests,
    to_fixed_precision,
):
    rng = np.random.default_rng(1)
    h = design(TAPS, CUTOFF)
    h_q = to_fixed_precision(h, COEFF_BITS, COEFF_FRAC)
    x = tests(rng)
    acc, y = fir_int(x, h_q, COEFF_FRAC, OUT_BITS)
    y_true = read_hex("actual.hex", OUT_BITS, signed=True)
    return x, y, y_true


@app.cell
def _(np, plt, x, y, y_true):
    fig, ax = plt.subplots(figsize=(16,9), layout='constrained')
    ax.plot(x, label='input', linewidth=1)
    ax.set_yticks(np.arange(-2000,2500, 500))
    ax.plot(y, label='output_expected', linewidth=3)
    ax.plot(y_true, label='output_actual', linewidth=1, color='black')
    ax.grid()
    ax.legend()
    ax.set_title("FIR low pass filter")
    ax.set_xlim(-10, len(x))
    fig.savefig("waveform.png", dpi=100)
    fig
    return


if __name__ == "__main__":
    app.run()
