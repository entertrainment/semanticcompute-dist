# Changelog

All notable changes to SemanticCompute are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); the project follows semantic versioning
(see `SLVersion` and `RELEASING.md`). The **top `## [x.y.z]` heading must equal `SLVersion.string`** — a
governance test (`GovernanceGateTests`) and the CI doc-sync step both enforce it, so version notes can never
ship out of step with the code.

## [Unreleased]

## [1.31.1] — 2026-11-29

### Fixed

- **1.31.0 did not build on Linux.** `SCDiagnostics` (the opt-in problem reports) used `URLRequest` without
  importing `FoundationNetworking`, where it lives on Linux; macOS does not need the import, so the macOS suite
  passed and only the Linux release-archive build caught it. The import is added under
  `#if canImport(FoundationNetworking)`, as the licence client already does. v1.31.0 was tagged but never
  published as binaries; 1.31.1 is the release.

## [1.31.0] — 2026-11-29

### Fixed

- **The MCPB manifest advertised 20 tools while the server served 28.** The hand-written list had fallen behind
  (biquad response, colour map, CSR reachability, prove port, reconciliation lane, similarity-join filter, token
  diff, verify receipt). It now lists all 28, and `Tools/validate-mcpb.py` compares the manifest with the server
  source and refuses any difference.
- **CIEDE2000's `pow25To7` literal warned on every build.** 25⁷ is not representable as a Float. The constant is
  now written as its exact Float value, 6 103 515 648, with identical bits (0x4FB5E621), so nothing changes but
  the warning.
- **Three Swift 6.2 type-check timeouts and a hidden-file scan in the imaging tests.** The spectral-probe oracle
  test is split into typed steps with the same arithmetic. The symbol scanner skips hidden files, as SwiftPM does,
  so a tree copied with macOS `tar` (`._Name.swift` metadata) no longer fails it.
- **`Tools/build-linux-docker-assets.sh` could not build on Docker Desktop or colima.** SwiftPM's database cannot
  live on a bind mount, so the scratch is now a named volume. The release gate's Python runs in a separate root
  container.

### Changed

- **The repositories live under the `entertrainment` account again** (moved from the `entertrainmentuk`
  organisation, whose expired Enterprise trial stopped every Actions run). Release tooling, the installer, the
  MCP registry entry, the SBOM licence URL and the container namespace name `entertrainment`.
- **The licence service sells and serves Pro directly.** Stripe Checkout with Managed Payments (Stripe is the
  merchant of record) issues a Pro licence key once payment completes. Renewal extends it and cancellation
  disables it. Opt-in problem reports, a country-level activity view and the operator's SC Inbox app read from it.
  The service licenses every shipped executable, including the workbench and the metrics monitor.

- **The comparison tools' element ceiling is raised 100 000 → 4 000 000, and is now configurable.** The old limit
  turned away work the tools can genuinely do: a 128³ volume is 2 097 152 voxels, so a whole-volume comparison was
  refused by a factor of twenty while a machine with gigabytes free sat idle. The new default clears 128³ per array
  with headroom, and `SEMANTICCOMPUTE_MAX_ARRAY_ELEMENTS` overrides it where the host has the memory.
  It stays a **bound**, deliberately, because the binding constraint is the TRANSPORT rather than the number:
  every value crosses stdio as JSON text and is parsed into a boxed array before it is ever a `Float`. Measured
  cost is **19.66 bytes of JSON per element**, so 256³ would be ~195 MB *per array* — removing the bound outright
  would not make that work, it would trade a clear, actionable error for an out-of-memory kill of the server
  process, taking every tool down with it. For volumes at that scale compare SUMMARIES (per-label counts,
  surface-distance metrics, error against a radius estimate), which is cheaper and more diagnostic than tens of
  millions of element-wise verdicts.
  All **46** schema `maxItems` entries and the **4** descriptions that quoted the figure now derive from the
  constant, as does the advertised `bounds`, so the contract a client validates against is always the limit
  actually enforced — previously the same number was written in 51 places and could drift.

### Added

- **Opt-in problem reports from licensed installations (`SCDiagnostics`).** Off unless the operator sets
  `SEMANTICCOMPUTE_DIAGNOSTICS=1`. When on, errors, warnings and slow operations (default ≥ 10 s,
  `SEMANTICCOMPUTE_DIAGNOSTICS_SLOW_MS`) are reported to the licence service as a closed set of identifier-only
  fields: category, code, executable, operation, catalogue family, version, platform, duration and count. No
  messages, inputs, outputs, paths or source are ever sent, and the service refuses anything else. Every report sent
  is also written to a local JSONL file the operator can read. Reporting never blocks, slows or fails the operation.
  The MCP server reports failed and slow tool calls. Only commercial builds report to production.
- **The metrics monitor is a full dashboard.** The menu-bar applet now shows a banner with calls in the last 30
  days against the previous 30, plus stat tiles (active days, streaks, tools, targets). It adds a daily activity
  chart by event kind and a connection map (MCP hub → tools → families, backends and kinds, coloured by outcome,
  with a pulse on connections used in the last 24 h and a hover inspector). A "Popular" ranking with 30-day
  sparklines, a live log and breakdowns complete it. The time-aware aggregation is library code,
  `SCMetricsDashboard`, with tests. `semanticcompute-metrics-monitor --snapshot <png> [tab]` renders it to an
  image. The data is still the operator's own opt-in local file; nothing is sent anywhere.

- **Fuzz Factory support on the netlist family** (for Circuit Lab's ZVEX Fuzz Factory specification and its review):
  a `bjtPNP` element (the NPN law with reversed junction voltages and negated terminal currents — a PNP stage with a
  negated supply and input is the NPN stage negated bit for bit); `Potentiometer` with linear, synthetic-audio and
  measured-table tapers and end resistance (a pot in a supply line never reaches zero ohms); `kclResidual`, the largest
  KCL defect per sample at the accepted solution, so a batch carries a per-instance convergence status instead of
  trusting a fixed Newton count; and `NetlistLibrary.fuzzFactoryLevel1`, the review's evidence-level-1 Fuzz-Face-lineage
  starting netlist (two PNP germanium stages, positive ground, Stab as a variable resistor in series with the battery,
  Drive as emitter degeneration with its bypass, Comp in the second collector path, Gate as a shunt, Volume as the
  output divider, battery internal resistance as a fixture) — every value marked unverified. Tests: both stages bias
  between rail and ground, KCL converges below 1e−7 A under signal, 20 mV in is a clipped fuzz out, Stab starves the
  rail monotonically, and a 32-instance control-grid bank runs on Metal (the review's Phase 8 pattern).
  - Control conventions follow the knob (1 = clockwise): Gate clockwise lowers the collector shunt.
  - The bank exposed a real Float property, now stated in the contract: a two-stage fuzz inside a 100 kΩ feedback loop
    amplifies the few-ULP exp difference between libm and Metal by its ~60 dB gain and its slow bias states accumulate
    it — 2.5e−4 V of drift over 50 ms, against 0.2–31 µV for the single-stage banks. `parityContract(for:voltageScale:gain:)`
    scales the bar with the host-stated small-signal gain (128·2⁻²³·max(|V|max, gain·V_T)); The Double comparison
    below then showed the drift is the backends' exponential implementations amplified by the gain, not Float rounding
    as such: the Float CPU reference tracks checked Double to 6 µV on this circuit.
  - That comparison exists: `~/Documents/Adult/Tools/SemanticComputeParity` runs Circuit Lab's `TransientSimulator`
    (checked Double, trapezoidal) and the SC netlist on the same fixtures under a contract. RC, antiparallel diode
    clipper and common-emitter fixtures agree to 0.30 µV, 0.24 µV and 0.95 µV, and the Fuzz Factory level-1 netlist itself to 3.7 µV
    (default controls) and 6.0 µV (Stab starved, Drive up) over 0.3 s — the PNP element against an independent PNP — the Scientific Foundations'
    "independent implementations" evidence (Chapter 32.4) and Milestone 0.8's CPU/backend parity, for the first time.
- **MNA netlist** (`CircuitNetlistFamily.swift`): modified nodal analysis for small audio circuits with one topology
  per generated Metal kernel and per-instance component values — a bank of the same circuit with different parts runs
  one thread per instance. Elements: resistor, capacitor (linear and the X7R bias law), inductor (linear and cubic
  saturating), voltage source (constant or input-driven), VCVS, diode stack, Ebers–Moll BJT and Koren triode with
  analytic Jacobians; trapezoidal companions; dense Gaussian elimination with partial pivoting; a fixed Newton count
  with the lane's junction limiter scaling the whole step; continuable state. `NetlistLibrary` holds the lane's circuits
  as netlists. Oracles: an RLC ladder equals its H(s) pre-warped to 1e−5; the netlist reproduces the diode clipper,
  capacitor one-port (linear and biased), saturating transformer and op-amp stage families; a common-emitter stage's gain
  is −g_m·R_c/(1 + g_m·R_e) and a common-cathode 12AX7's is −μR_L/(r_p + R_L + (μ + 1)R_k) at the operating point the
  netlist itself finds (1 % and 2 %). Metal: a linear ladder bank is bit-exact; clipper, common-emitter and
  common-cathode banks are within 64·2⁻²³·|V|max (measured 0.2 µV, 1.4 µV and 31 µV on 6 V, 15 V and 350 V scales).
  Context: Circuit Lab (`~/Documents/Adult`) already has a Double MNA solver with a wider element set and live ngspice
  fixtures; this family is its Float/GPU counterpart and an independent implementation to hold it against, not a
  replacement. Not in this cut: current sources, MOSFET/JFET, pentode, slew and rails, ideal transformer, junction
  capacitance, sparsity, adaptive steps.
- **Circuit-element lane** (seven families, `docs/CIRCUIT_ELEMENTS.md`) for an experimental audio-electronics game whose
  components must behave like the parts they are named after, and whose circuits must be solved rather than approximated
  by gain nodes. Device laws are pointwise and return what a Newton solver stamps; stages are sequential per instance
  with continuable state, so banks of them run in parallel on the GPU. Every family has a closed-form oracle beyond
  CPU↔GPU parity (the trapezoidal rule IS the bilinear transform, so a stage's tone gain equals the network's H(s) at
  the pre-warped frequency to 1e−5; the clipper's quasi-static output is the Lambert-W solution; the transformer agrees
  with an independent Double RK4; the triode and BJT laws agree with their Double forms).
  - **Diode law**: Shockley forward current for a stack of k diodes with the SPICE breakdown term, as current or
    conductance, I_s scaled with temperature by the SPICE rule; e^x − 1 as 2·sinh(x/2)·e^(x/2) (Metal has no expm1)
    with a plain e^x − 1 below x = −20, where the product form overflows sinh against an underflowing exp (NaN on the
    CPU, 0 on a GPU that flushes subnormals — found by the parity test at −10 V). Presets: 1N4148, 1N4007, 1N34A
    germanium, 1N5817 Schottky, red and blue LEDs, a 5.1 V Zener, the textbook ideal.
  - **Diode clipper**: V_in —R— V_o with C and two antiparallel stacks (silicon, germanium, LED, Zener-via-breakdown;
    asymmetric counts), trapezoidal with a fixed-count Newton. SPICE's junction limiter (pnjlim) creeps from the off side
    in steps of a few thermal voltages and does not reach a 1.6 V LED knee in a fixed count; the step from at or below
    the critical voltage now lands on it, which is safe because below the knee the exponential is small by definition.
    `residual` reports |g|/(G + G_c) in volts so a host proves convergence (hard ±4.5 V steps: under 10 µV, the Float
    floor of the residual itself). A symmetric clipper is odd bit for bit.
  - **Capacitor one-port**: ESR, leakage, a dielectric-absorption branch and a class-II DC-bias law
    C(V) = C_0/(1 + (V/V_b)²), behind a series resistor; presets for polypropylene film, aluminium electrolytic,
    tantalum, X7R (rated voltage = V_b) and C0G. The charge DIFFERENCE is formed directly (arctangent subtraction
    identity with its ±π branch) — forming the absolute charge at a 16 V bias quantised a 10 mV tone to per cent. Linear
    law bit-exact; bias law within a stated bar. The Float state floor is stated and pinned: a 10 mV tone on 16 V reads
    0.23 % high in gain, and slow leakage/absorption drifts need a control rate (`stallVoltage`).
  - **Audio transformer**: the T-equivalent referred to the primary (winding and core-loss resistances, leakage and
    magnetising inductances, cubic magnetising law i_m = (Φ/L_m)(1 + (Φ/Φ_k)²)), reduced to one unknown per sample
    (the flux) and solved by Newton; bit-exact. Presets: 600:600 line, 1:10 mic input, 10k:8 valve output, a small cheap
    1:1 and a big-iron 1:1. The third harmonic grows as the cube of the drive; the output is odd bit for bit. Core
    hysteresis is composed from `Hysteresis`, not fitted here.
  - **Triode law** (Koren, the published 12AX7 / 12AU7 / 12AT7 parameter sets, with the subcircuits' pwr + pwrs factor
    so those K_G1 values apply unchanged; overflow-free softplus) with a behavioural grid-conduction current, and
    `smallSignal` for g_m, r_p and μ. **Bipolar transistor law** (Ebers–Moll transport form with the simple Early
    factor; 2N3904, 2N2222, a representative germanium). Both pointwise, both return the currents a stage solver stamps.
  - **Op-amp stage**: a single-pole open loop under resistive feedback (non-inverting, inverting, follower), slew-rate
    limit and output rails; NE5532, NE5534, TL072, 741, LM358, OPA2134 at datasheet-typical values. Bit-exact; below
    slewing it equals the bilinear transform of the first-order closed loop; a 741 follower ramps at exactly SR·h per
    sample.
  - Not built, and said so in the lane document: a general MNA netlist solver (the game's "Electrical Circuit Engine"),
    Gummel–Poon, MOSFET, pentode, Jiles–Atherton, tape, converters beyond the existing `Sample representation`
    quantiser, digital logic and parity (exact integer host code). The quantiser proposed for this lane was dropped
    because `Sample representation` already provides it.

## [1.30.0] — 2026-11-15

### Added

- **Image Studio validation and assessment families** (for Hidden Gem's Image Studio, whose roadmap pins a replay rule of ΔE00 ≤ 0.5,
  reference metrics, and "documentary regions must not change beyond a tolerance"). Thirteen families here and eighteen more in groups A–C
  below: 31 in all, catalogue 275 → 306:
  - **CIEDE2000** (ΔE00 per element from two planar CIELAB fields; Metal kernel with precise:: transcendentals). Oracle:
    all 34 of Sharma, Wu and Dalal's published test pairs, in Double (≤ 5e−5) and in Float (≤ 2e−4); scikit-image 0.26
    for sRGB → Lab and ΔE00. Host conversion to Lab from sRGB, Display P3 or their linear forms (D65 from its
    chromaticity). The hue comes from a pinned arctangent, bit-identical on CPU and Metal, so both take the same
    branch at the formula's |Δh′| = 180° discontinuity (the stress lab's full mode caught libm and `precise::atan2`
    rounding (−1, 1) against (1, −1) one ULP apart: ΔE 10.11 against 10.08). Parity is a measured tolerance.
  - **SSIM** (Gaussian 11 × 11, σ = 1.5, population moments, the valid region; scikit-image's Gaussian SSIM). Oracle:
    scikit-image 0.26 mean and map values on formula-defined images, SSIM(x, x) = 1, both 8-bit and unit ranges.
    Same Float operations in the same order on CPU and Metal.
  - **Masked fidelity bound** (max-over-channels |candidate − source| per element, then LabelwiseReduction per region,
    then a pass/fail per region against a max bound and an optional mean bound). The deviation map is bit-exact on
    Metal. A NaN fails its region instead of being skipped; an empty region passes and says it is empty. A ΔE00 map
    can be passed as the deviation, so the replay rule is checked region by region.
  - **Per-pixel ensemble variance** (mean, two-pass population variance, min, max across K reconstructions) for the
    uncertainty overlay: spread, not a calibrated probability. NaN in any draw propagates to all four outputs. Metal
    bit-exact.
  - **Focus map** (variance of the 4-neighbour Laplacian in a clamped window, two-pass). Oracle: the closed form
    2(cos ω − 1)²·A² for a sinusoid, and a monotone fall under Gaussian blur. It ranks focus and texture; it is not a
    blur radius. Metal bit-exact.
  - **Noise level fit** (Poisson–Gaussian variance = a·intensity + b): per-tile mean and sample variance over masked
    flat tiles on the GPU (bit-exact), then a binned-median least-squares line on the host that refuses a one-level
    fit. Oracle: synthetic bands of known a and b. On processed JPEG or HEIC it measures the delivered noise, not the
    sensor's.
  - **Gradient structure change** (Sobel magnitude a candidate gained or lost against its source, above a noise floor):
    evidence for invented detail (added) and erased detail (removed), to summarise per region with the fidelity bound.
    Not a verdict: a deblur legitimately adds gradient. Metal bit-exact.
  - **Uncertainty calibration** (host-only): coverage at 1, 2 and 3 σ and ENCE over equal-count σ bins, so an
    uncertainty overlay is shown as a confidence only if it is honest on a reference suite. Oracle: N(0, σ²) errors
    give Gaussian coverage; a σ halved is caught.
  - **Blockiness** (host-only): boundary-to-interior step ratio for an 8 × 8 (or any) block grid, with an offset search
    for cropped pictures. Oracle: a real ImageIO JPEG at quality 0.2 scores well above 1 at offset (0, 0); a smooth
    uncompressed image scores ≈ 1. A real texture of period 8 also scores high; the offset search tells them apart.
  - **Slanted-edge MTF** (host-only, ISO 12233): per-row edge centroids, a line fit (1°–20° slant), a quarter-pixel
    ESF along the perpendicular distance, a Hamming-windowed LSF and a derivative-corrected DFT, with MTF50 and MTF at
    Nyquist. Oracle: Gaussian edges of σ 0.7–1.6 at 5° and 11° match exp(−2π²σ²f²)·sinc(πf/4) within 0.03, MTF50
    within 3 %.
  - **Colour chart fit** (host-only): 3 × 3 or exposure-invariant root-polynomial (degree 2) correction by Cholesky
    least squares, with ΔE00 per patch through CIEDE2000 and hold-out patches reported separately. Oracle: a known
    crosstalk is inverted to ΔE00 < 0.01; half the light in gives half the value out.
  - **Lens distortion correction** (Brown–Conrady k1–k3, p1–p2, one model per channel so lateral chromatic aberration is
    corrected in the same pass; bilinear clamp-to-edge resampling; Double inverse for points). Oracle: a scene
    photographed through a known lens is restored within interpolation error and its colour planes come back into
    register. Metal bit-exact.
  - **Flat-field fit** (polynomial illumination surface of degree ≤ 6 over a masked flat target, Cholesky least
    squares; gain = target / surface). Oracle: a quartic vignette is recovered to 1e−4 and flattened to 1e−4; a masked
    stripe does not bias it. Metal gain map bit-exact.
- **Image Studio fusion, HDR, spectral and polarisation families** (six; for Image Studio's multi-shot garment
  photography: front, back and detail shots fused, brackets for velvet blacks and satin highlights, and the capture
  kit's polariser and spectral lanes). Each has a CPU reference, a contract and an external or closed-form oracle;
  five have Metal lowerings held to the reference under a measured bar.
  - `HomographyFit`: Hartley-normalised DLT solved in Double (9 × 9 Jacobi), deterministic RANSAC seeded through
    `SeededRandomFieldReference`, transfer errors and a null-space uniqueness ratio, plus a Metal kernel scoring every
    correspondence against many candidates (bit-exact). Matches OpenCV `getPerspectiveTransform` to 3e-15 and an
    independent NumPy SVD DLT to 2e-15; recovers H with 40 % gross outliers. OpenCV `findHomography` refines by
    Levenberg–Marquardt and differs by 1.1e-4 relative; this family stops at the algebraic estimate and says so.
  - `LaplacianPyramid`: Burt–Adelson reduce and expand matching OpenCV `pyrDown` / `pyrUp` to 6e-8, including
    pyrUp's odd-size edge rule (reflect-101 on the 2·n grid, then cropped; not reflect-101 on the coarse grid), build,
    collapse (worst error 0.1 of the stated bound of 2⁻²³ per level) and multi-band blending. Metal reduce, expand
    and blend are bit-exact.
  - `ExposureFusion`: Mertens, Kautz and Van Reeth weights, blended through `LaplacianPyramid`. Agrees with OpenCV
    `createMergeMertens(1, 1, 1)` to 1.2e-7 on an 8-bit bracket. OpenCV converts with `COLOR_RGB2GRAY`, so it must be
    given RGB-ordered data, and its default ωe = 0 is not the paper's. One real disagreement is documented: at pixels
    that are neutral grey in every shot, all weights sit on the 1e-12 floor and OpenCV's Float channel-mean rounding
    decides the result (0.2 apart on a first fixture); this family takes the plain mean there. Metal weights within
    2 ULP (bar 4; three separate `exp` calls had measured 6, so it evaluates one).
  - `RobustBurstMerge`: per-pixel Tukey biweight (c = 4.685) from the median, scaled by a σ² = a·I + b noise model,
    with per-pixel weight sums and inlier counts. With K = 8, the merged variance is 1.04 × σ²/K; a moving object and
    dead pixels get weight exactly 0. Metal is bit-exact, including NaN (missing) samples.
  - `StokesPolarisation`: S0–S2, DoLP (not clamped) and AoLP (atan2(0, 0) never evaluated) from 0/45/90/135°
    captures, with two diffuse/specular splits: sampled min/max, which can under-state specular by up to 29 %
    (cos 45°, pinned), and the exact fitted-sinusoid split. Recovers Malus's-law fixtures to 2e-7. Metal agrees within
    3 ULP on AoLP and bit-exact on every other plane (bar 4).
  - `SpectralFromRGB` (host-only): the smoothest reflectance spectrum that reproduces an RGB exactly through known
    sensitivities and illuminant, or a Tikhonov trade-off, labelled an estimate. It reports singular values, the
    condition number, the metameric black dimension and a per-band metamer envelope in reflectance units. It matches
    NumPy (KKT system, `pinv`, `solve`) to 9e-13. A straight-line spectrum is recovered to 3e-4 RMS and a broad smooth
    one to 4.8 %; a spike is not recovered (95 % error), and its relative ambiguity of 1.07 says so. A posterior
    "variance resolved" measure was tried and dropped: it read 99.96 % even for the spike. The tests use synthetic
    Gaussian camera sensitivities, not a real camera.
- **Image Studio inverse-problem families** (goal 1, y = D(H(x)) + n), plus spectral colorimetry.
  - **Image formation operator**: the camera forward model A — separable clamp-to-edge blur (SeparableConv's pass,
    bit for bit, so its kernel is reused), integer box or decimation downsample, optional Bayer RGGB mosaic — and its
    **exact adjoint** Aᵀ, with the clamped border and the CFA phase transposed correctly. Aᵀ's dense matrix equals
    the transpose of A's entry for entry on small cases (including axes shorter than the PSF); the dot-product
    identity holds to 9e-18 in Double and 2e-10 in Float (measured); a flipped-kernel "adjoint" (2.7e-3) and a wrong
    Bayer phase (0.06) fail it.
    The forward model matches SciPy on a pinned fixture. Metal bit-exact.
  - **Measurement residual**: re-render an estimate through A, residual and z-score under σ² = a·I + b, and the
    N(0, 1) coverage summary (tail mass at k against erfc, in binomial standard errors). The true scene passes; a 3%
    exposure error, a one-pixel shift, over-smoothing and an invented patch are all flagged, the patch locally. A change
    in A's null space is (by construction) invisible: consistency rules restorations out, never certifies one.
    Metal bit-exact.
  - **Demosaic** (RGGB): bilinear, equal to OpenCV's bilinear Bayer conversion on an integer fixture, and
    Malvar–He–Cutler 2004, whose impulse responses are the published coefficients; reflect-101 border keeps the CFA
    phase; on a smooth synthetic scene MHC scores 46.5 dB PSNR against bilinear's 41.9. Metal bit-exact.
  - **TV proximal operator** (Chambolle 2004): fixed iterations, pinned step, primal–dual gap reported. The dual
    objective is monotone (τ = 1/8; relative gap 4.4e-3 after 400 iterations on a 64 × 48 test image); a one-row image
    matches Condat's exact 1-D algorithm to 6.8e-6 (Float, 4,000 iterations); a two-level step matches its closed form.
    Metal bit-exact per step.
  - **Gradient check** (host-only): central differences along seeded random directions and the dot-product adjoint
    test. Correct quadratic, logistic and image-formation data-term gradients measure 6e-11, 1.6e-9 and 2.7e-8
    against a 1e-6 tolerance; wrong ones (missing transpose, missing regulariser, a 0.1% scale, the naive adjoint) fail.
  - **Spectral → XYZ / Lab** (host-only): CIE 1931 2° CMFs and D65 embedded at 5 nm from the CIE's own datasets
    (DOIs and checksums in the header; CC BY-SA 4.0), illuminant A from its defining formula. D65 and A white points
    match CIE 015 to its published precision.
- **Image Studio group A: banding, spectral alias probe, camera response, discrete Bayes, information gain and
  photometric stereo** (six families for Image Studio's assessment, calibration and active-acquisition work).
  - **Banding detection**: per tile, adjacent-pixel differences classed flat, step or edge; score = plateau share ×
    step-sign coherence × step-size uniformity × (1 − edge share), with the dominant quantum. A tile owns the pairs
    whose first pixel lies in it, so a band edge on a tile boundary is still seen. Exact on a staircase of bands L wide
    (score (L − 1)/L, step q); dithered and unquantised ramps score low; Core Image's own `CIColorPosterize` output is
    flagged and its input is not. Metal bit-identical.
  - **Spectral alias probe**: Hann-windowed 2-D DFT of N × N tiles from host-built, exactly conjugate-symmetric tables,
    the dominant peak with sub-bin frequency, concentration and a near-Nyquist flag, and a two-capture fold test
    (real texture, aliased with its lowest consistent order, ambiguous, inconsistent). One tile alone cannot tell an
    alias from texture, and the test says so. Spectrum agrees with numpy `fft2` and SC's radix-2 FFT; Metal
    bit-identical.
  - **Camera response fit** (host-only): Debevec–Malik with hat weights and smoothness λ, solved by Householder QR in
    Double, plus the eq. 6 radiance map. Agrees with numpy `lstsq` on the identical system; recovers gamma 2.2 and a
    logistic S-curve to the closed form.
  - **Discrete Bayes update**: batched posterior over K hypotheses with the max shift and log evidence; NaN, impossible
    evidence and excluded hypotheses pinned; terms below e⁻⁸⁷ dropped so no subnormal forms on either backend. Metal
    within the stated 8-ULP bar (measured 3).
  - **Expected information gain** (host-only): mutual information per capture action, per-outcome posteriors and a
    ranking by gain per cost; closed forms (perfect action = H(prior), uninformative = 0, binary symmetric channel
    = ln 2 − H_b(ε)) and scipy agree.
  - **Photometric stereo**: per-pixel Lambertian normal and albedo from K ≥ 3 known lights with shadow and saturation
    masking and a residual map; recovers a rendered sphere's normals and albedo and agrees with numpy `lstsq` on a noisy
    pixel. Metal bit-identical.

- **Streaming prosody analysis** (host-only; for AssistantApp's Actor Rehearsal Studio, whose partner voices waited for
  a whole-line analysis before responding). Push microphone blocks of any size as they arrive; `snapshot()` at any
  moment equals the batch analysis of the audio so far **bit for bit**, for any block partition (one sample, the
  1,024-sample tap, random sizes) and at any prefix. Features: whole-signal RMS, zero-crossing rate, pitch mean,
  standard deviation, min, max, p10 and p90, jitter, shimmer, voiced fraction, pause count, mean, maximum and rate,
  speaking fraction, and spectral flux and tilt. For live use it adds voiced seconds, the f0 trend in semitones per
  second, the p10–p90 range in semitones, and `latestFrame` (the current frame's level and pitch, for endpointing,
  where the summary's fractions are cumulative). A pointer push takes audio straight from a tap buffer, `reset()` starts
  a new take, and `maximumSeconds` bounds memory (later audio is counted, not analysed). AssistantApp's
  Kalman-bridge fields are not covered.
  - AssistantApp's spectral tilt is taken from the **first 2,048 samples only** (about 43 ms at 48 kHz: the onset,
    often breath or room noise). It is kept as `spectralTiltFirstWindow`, pinned by a noise-lead-in test, beside a
    whole-line `spectralTiltMean`. Filtered noise reads its filter's exact log-magnitude regression to within 0.05.
  - The batch definitions are AssistantApp's local-DSP path, transcribed. Its autocorrelation pitch estimator
    **fails a sine**: normalising every lag by the lag-0 energy favours short lags, so 200 Hz reads 200.84 Hz,
    110 Hz reads 110.6–112.4 Hz depending on frame phase (up to 37 cents sharp, with jitter the tone does not
    have), and a steady 85 Hz voice is unvoiced in about one frame in ten. It is kept as
    `.assistantAppAutocorrelation`, so a pipeline can stream without changing a number it reports today, with
    that bias pinned by a test. The default is **YIN** (fixed window, cumulative-mean normalisation, parabolic
    refinement): sines from 85 to 220 Hz read within 0.05 Hz with no spurious jitter, and every frame of the
    85 Hz voice is voiced. Its difference function is checked against `YINReference`.
  - Not causal, by definition: the pause threshold is 0.35 × the whole signal's RMS, so a louder later stretch
    re-labels earlier frames as pauses. A prefix's pause statistics are final only at the end of the line. Frame
    pitch, RMS and zero-crossing rate are causal. Pinned by a test.
  - Measured in release builds over 10 s of speech in 1,024-sample blocks:
    - streaming costs 0.7–0.8% of real time at 16 kHz and 6.6–6.8% at 48 kHz;
    - the worst block takes 3.9 ms against its 21 ms of audio;
    - the snapshot at the end of the line takes 0.04–0.17 ms, where a batch analysis after the line takes 70–86 ms
      at 16 kHz and 644–683 ms at 48 kHz.
  - Twelve planted defects are caught:
    - the zero-crossing carry lost between blocks;
    - frames advancing by a frame rather than a hop;
    - a Float sum of squares;
    - YIN without its parabola;
    - YIN with an overlap-dependent window;
    - a wrong minimum pause run;
    - the previous flux spectrum lost between blocks;
    - the first tilt window overwritten;
    - the trend timed by voiced index rather than frame time;
    - the buffer trimmed for the pitch grid alone;
    - no memory bound;
    - the latest frame reporting the last voiced pitch on an unvoiced frame.

## [1.29.0] — 2026-10-12

### Added

- **Room reverberation from geometry** (host-only; requested by AssistantApp's Actor Rehearsal Studio). Sabine and
  Eyring T60 with the ᾱ > 0.2 rule, a contents term in sabins (a bare-surface model is systematically long for an
  occupied room: the consumer's cathedral read 8.1 s from surfaces, 4.53 s with pews and congregation), air
  attenuation, mean free path, critical distance and Schroeder frequency, with
  their constants derived from the speed of sound. It gives `RoomFDTD` its T60 from a room's surfaces.
  - Tested against properties that hold for any coefficients: Eyring below Sabine and converging to it as absorption →
    0; Eyring → 0 for an anechoic room, where Sabine stays finite; T60 ∝ V; the conventional 0.057 and 2,000.
  - Single band: evaluate per octave for a per-octave T60.
  - `RoomFDTD`'s header now states its scale limit. At 48 kHz the spacing is 12.4 mm, about 1e9 points for a
    15.5 × 10 × 12 m room, so it is a modal tool below the Schroeder frequency, not a full-band renderer.
- **Consumer feedback filed** from the same adoption: a rank/direction-agreement companion for parity across
  non-commensurate scales, an executable correlated-oracle refusal (a lineage on the parity contract), and two
  adopter-doc notes (AVAudioEnvironmentNode is mono-only; timing tolerances belong in fractions of the tempo unit).

- **Singing voice conversion** (AA Music's Seed-VC pipeline; guide in `docs/VOICE_CONVERSION_GUIDE.md`):
  - **Anti-aliased Snake activation**: BigVGAN's `Activation1d` (2× polyphase upsample → Snake-β → 2× low-pass
    downsample) fused into one pass.
    - Matches BigVGAN's own PyTorch module, its Kaiser-sinc filters, a literal three-stage Double implementation and
      a passband identity. Metal is within 6.6e−7 of the CPU.
    - `standaloneMSL()` and `Integrations/python/anti_aliased_snake.metal` (held equal by a test), with
      `sc_bigvgan.fuse_activations`, swap it into a PyTorch vocoder through `torch.mps.compile_shader`.
    - Measured on Seed-VC's BigVGAN: vocoder 10.38 s → 4.59 s for 20 s of audio, output equal to 111 dB SI-SDR.
      The activations had been about 75% of its MPS time.
  - **Melody accuracy** (host-only): voicing recall and false alarm, raw pitch and chroma accuracy, overall accuracy,
    octave-error share, median cents and octave slips. mir_eval's definitions, as stated; not cross-checked.
  - **Pitch-synchronous retune** (TD-PSOLA): epoch marks from an f0 track, a time-varying ratio schedule, and
    window-normalised two-period grains, gathered on Metal (within 1.8e−7 of the CPU's scatter).
    - +50 cents lands within 1 cent with the harmonics on the original formant envelope (±3 dB).
    - A ±30-cent vibrato corrected from 21.6 to 1.8 cents median.
  - A test-side finding: an argmax autocorrelation pitch tracker reads a perfectly corrected (periodic) tone an
    octave low a third of the time. The tests use the octave-guarded tracker.
  - 12 planted defects across the three families are caught.
- **Polyphonic analysis** (all instruments and voices; guide in `docs/POLYPHONIC_EDITING.md`). Six host-only
  families, the first half of Melodyne-style polyphonic editing:
  - **Polyphonic pitch activation**: per-pitch harmonic templates on a constant-Q axis, solved per frame by
    `BatchedNNLS` with an L1 sparsity penalty (exact as NNLS with shifted projections). Templates use each bin's
    own Hann main lobe and carry every partial below the axis top, with optional stretched partials (B) and three
    brightness shapes.
    - Two defects were found and fixed on the way: a 50-cent template made every F4 bring an F♯4; stopping at 12
      partials turned a bright bass into a run of separate notes at its own partials.
  - **Note event tracking**: release relative to each note's own peak (tails stay with their note at any level),
    a 6 dB re-attack for repeated notes, dropout bridging, onset snapping to a short-STFT onset detector, and a
    −14 dB frame-relative start gate against template ghosts. A note starting more than 14 dB below the loudest
    in its frame is missed; stated, not hidden.
  - **Pitch contour**: Melodyne-style centre, drift and vibrato per note. Melismata split on semitone plateaus
    with no onset; the centre is the mean over whole vibrato cycles (measured 5700.006 cents for a 5700-cent,
    ±40-cent, 5.5 Hz note); scoops and tails move with their note; legato boundaries cross-fade. End to end through
    PSOLA, a vibrato voice moved up a semitone and flattened lands within 5 cents of the new centre.
  - **Key and mode**: 9 modes (the diatonic seven, harmonic and melodic minor). Scale fit, then the tonic from the
    mode's own triad and the bass. With no tonic evidence the rotations tie and the margin is exactly 0. The
    AudioScore Krumhansl–Schmuckler major/minor baseline is ported unchanged.
  - **Scale mapping**: degree-to-degree semitone maps (transpose, major → melodic minor, → Phrygian), chords
    re-spelled; the reverse map undoes every mode pair on scale tones; chromatic collisions listed.
  - **Transcription accuracy**: mir_eval.multipitch and mir_eval.transcription definitions with maximum (not
    greedy) bipartite matching. Not cross-checked against mir_eval itself.
  - Measured on synthetic songs (audio → notes → key, defaults chosen on the first, the second held out):
    - D Dorian: onset F 0.875, F 0.72 with offsets, frame accuracy 0.86, key D Dorian.
    - A harmonic minor (held out): onset F 0.78, F 0.61 with offsets, frame accuracy 0.79, key A harmonic minor.
  - 12 planted defects across the six families are caught; two that first survived (the triad's third, the bass
    term) led to tests that pin those definitions.
- **Polyphonic editing** (the second half; guide in `docs/POLYPHONIC_EDITING.md`): moving individual notes in
  polyphonic audio with transients, formants and duration kept.
  - **Harmonic ownership masks** (Metal, bit-exact): each note's share of every STFT bin from its partials,
    coinciding partials split by expected amplitude, a residual for unexplained energy, masks summing to 1.
    - Two notes with colliding partials separated to within 0.1 dB of the ideal ratio mask built from the true
      sources (A3 14.78 dB against 14.86; E4 11.19 against 11.18). An earlier 15 dB bar was not reachable by any
      mask on that pair; the ideal mask is the ceiling the test now holds to.
  - **Peak-region pitch shift** (Metal, bit-exact): Laroche–Dolson regions, each with its own ratio, with a phase
    rotation accumulated along the peak's track, an envelope ratio for formants and a phase reset at onsets.
    - Partials within 0.55 cents and 0.52 dB of target; one note of two moved, its old pitch ≥ 20 dB gone and the
      other note unchanged; formants within 0.7 dB with the envelope and up to 9 dB off without it.
  - **Polyphonic retune** (host-only composition): HPSS (transients unshifted), peaks assigned to the notes
    overlapping each frame's window, per-note ratios, a liftered-cepstrum envelope, the shift and iSTFT.
    - Blind on the synthetic Dorian song, using the analysis chain's own notes and key:
      - up a semitone: re-transcribes at onset F 0.91 and reads E♭ Dorian;
      - Dorian → Phrygian: 0.83, reads D Phrygian.
    - Held out (A harmonic minor), defaults unchanged:
      - down a tone: 0.69, reads G harmonic minor;
      - to Dorian: 0.73, reads A Dorian.
    - Clicks over a moving tone keep their timing (±0.5 ms) and ≥ 60% of their peak.
  - Defects found and fixed while measuring:
    - `PeakPicking.Peak.bin` is the integer bin; the refined position is `position`. Using `bin` left a bass
      fundamental 75 cents from its note and unshifted.
    - The normalised overlap-add divided edge frames by window weights near 0: silence before the first note came
      out at −5.8 dB. The signal is now padded.
    - Near-silent frames gave the cepstral envelope noisy gain ratios; it is now floored 80 dB below each frame's
      maximum.
    - Notes are matched to a frame by its window, not its centre, so onsets and tails don't stay at the old pitch.
    - The default hop is N/8: at N/4 the half-bin placement error cost the transpose F 0.81 against 0.91.
  - 11 planted defects caught, 8 in the CPU references and 3 in the Metal kernels.

### Fixed

- **Sung voices: vowel formants turned a note's 2nd and 3rd harmonics into notes of their own** (reported by AA Music,
  with a formant-on/off control: frame accuracy 0.29–0.38 with formants against 0.76–0.89 without). New
  `NoteEventTrackerReference.resolveHarmonicGhosts`: a note at 2×–6× a sounding note is removed over the frames where
  its pitch tracks that note's at the exact ratio. Pitch is measured in short, equal windows: the upper note at its
  own fundamental, the lower from its partials NOT shared with the upper (reading those would make a louder real
  voice look like a ghost: 6.7 against 30.7 cents of spread). Only the ghost stretch of a note is removed.
  - The 8-cent threshold was calibrated on single voices, where every upper note is a ghost (maximum 6.8 cents),
    not on the two-voice scenes.
  - On AA Music's scenes, frame accuracy before → after (no-formant control in brackets):
    - parallel thirds 0.44 → 0.82 (0.85);
    - held harmony 0.39 → 0.86 (0.88);
    - crossing lines 0.42 → 0.75 (0.79);
    - contrary motion 0.34 → 0.53 (0.79).
  - Held out: falling sixths 0.39 → 0.66 (0.78), no regression elsewhere.
  - Not solved: two voices an exact octave apart singing without vibrato are one voice to the spectrum and to this
    test (0.45 → 0.47, control 0.79), and a unison parent measures noisily (0.34 → 0.38).
  - Tried and not shipped: a source-filter re-estimation of a shared per-frame envelope. It lifted the true notes'
    activations but could not fit two vowels at once, so the octave ghost stayed.
  - One held-out bar was mis-specified and changed, as recorded in the test: a scene with nothing to fix cannot gain
    0.10.

- **Pitch-synchronous retune had a pitch bias of up to half a sample per period** (reported by AA Music, with a
  synthetic-truth repro). Periods were rounded to whole samples, so the output period was biased by
  1200·log2(P/round(P)): ±6.5 cents at 334 Hz and ±13 at 660 Hz. Grains were also placed on whole samples, adding
  up to a sample of period-to-period jitter. Periods are now exact and each grain sits at its exact centre, with
  4-point Lagrange interpolation; the schedule carries a fraction per grain (`[J × 4]`; this layout change is to a
  family not yet in a release).
  - Pitch within 0.011 cents from 110 to 880 Hz at 44.1 and 48 kHz.
  - A ±30-cent vibrato keeps its fitted depth.
  - Metal within 2.4e−7 of the CPU.
  - The earlier tests used 200 Hz at 48 kHz, an exact 240-sample period: the one case that hides the bias.
- **Harmonic sum rounded f0 before multiplying, so upper harmonics drifted away** (reported by AA Music). Harmonic
  h is now centred at round(f0·h) instead of round(f0)·h. At 44.1 kHz with an 8,192-point FFT, 110 Hz's 10th
  harmonic was looked for at bin 200 instead of 204. Integer f0 inputs give exactly the old result.

## [1.28.0] — 2026-10-11

### Added

- **Event timing accuracy** (host-only by declaration): the timing half of the labelled evaluation.
  - A Standard MIDI File reader: exact tempo-map seconds including changes; meters, with compound n/8 counted in
    dotted quarters; markers; note-ons with running status; SMPTE division refused, malformed files refused.
  - Onsets detected on isolated stems (spectral flux plus onset picking).
  - A provenance tag on every label: DAW grid, author marker, stem-detected, stem-reviewed.
  - One-to-one F-measure within a tolerance, and beat continuity CMLc/CMLt/AMLc/AMLt after Davies et al. (2009).
    Not cross-checked against mir_eval, which is not installed.
  - Oracles: a MIDI file written byte by byte reads back to exact beats, downbeats, markers and onsets across a
    tempo change and a 4/4 → 6/8 change; hand-worked F-measure and continuity cases (one displaced beat costs two:
    CMLt 0.9, CMLc 0.5); onsets recovered from a synthetic stem. Five planted defects caught.

- **Drum deconstruction** (Acoustician; multitracks of acoustic kits, electronic kits and Brazilian percussion).
  - **Batched NNLS** with a per-frame KKT certificate (max|min(h, Gh − b)|, zero exactly at the unique optimum) over
    fixed-order coordinate descent, with warm starts. Oracles: exact recovery of a sparse code, agreement with an
    independent Lawson–Hanson solver where constraints bind, clamped least squares exposed as non-optimal, and a
    monotone objective.
  - **Separation leakage matrix**: per frame, each estimate decomposed by least squares onto ALL reference classes
    (masked Cholesky). Silent and near-silent classes are absent; near-collinear references are flagged, not
    guessed; the artefact is summed directly. It gives which class bleeds into which stem, plus SIR and SAR.
    Oracles: known mixing recovered exactly with an orthogonal artefact, closed-form SIR and SAR, and delayed bleed
    counted as artefact.
  - **Onset-aligned hit templates**: median and mean templates across aligned hits, per-hit least-squares gains and
    residual, and a render whose gather equals the scatter.
    - A drum machine buried in another drum, bass and noise comes out at > 20 dB SI-SDR, scored with
      SeparationMetrics.
    - The median beats the mean under sparse collisions (0.97 against 0.77 correlation), while the mean wins under
      dense interference.
    - Selection is label-free by the median per-hit residual share. The total residual was tested and is fooled:
      the mean template absorbs the collisions.
  - All bit-exact on Metal. Seven planted defects caught, including near-silent masking and a render read past the
    template, caught with a guard band. Two MSL reserved words were avoided (`half`, `template`).

- **Separation quality** (AA Music stem accuracy; protocol in `docs/SEPARATION_QUALITY.md`). Three families with
  different evidential standing:
  - **Separation metrics** (needs labels): per (stem, frame), six statistics from two sequential passes. The
    scale-invariant residual is summed directly; the Σŝ² − (Σsŝ)²/Σs² shortcut collapses in Float on a good
    estimate, and a test shows it. SDR and SI-SDR are computed in Double on the host, with silent reference frames
    excluded, the SiSEC framewise median and the MDX whole-track SDR. Oracles: closed forms for orthogonal noise
    at 0, 20 and 40 dB (to 0.01 dB), scale invariance, and 80 dB estimates.
  - **Mixture consistency** (label-free): the residual is spread back by weights. For any true stems that sum to
    the mix, Σ‖s′ − s‖²/w = Σ‖ŝ − s‖²/w − ‖r‖² exactly, so total error can only fall. Tested as that identity, plus
    a case where an individual stem gets worse. AA Music's htdemucs_6s stems missed their mix by −22.6 dB.
  - **Ensemble agreement** (label-free): over K draws, the mean and the per-frame spread D. Mean draw error equals
    the error of the mean plus D for any truth, so averaging gains exactly D. 10·log10(E/D) flags unsure passages.
    The documented blind spot: a bias shared by every draw reads as perfectly stable. Demucs' default shifts = 1
    is a random draw (measured: −25 dB run-to-run on drums and vocals; shifts = 0 is bit-identical on CPU).
  - All bit-exact on Metal; six planted defects caught.

- **AA Music families** — four contracts from the consumer's `docs/SC_BEAT_MIXING_FAMILIES.md` and its
  `PeakReview.swift`, built against its source (`BeatWarp.render`, `PersistentPeakDetector`). They are verified
  contracts and offline batch kernels, not in-app speed-ups: the consumer's CPU renderer already takes 8.47 ms for
  4.1 s of 12-channel audio. Its real-time path stays on the CPU.
  - **WSOLA candidate scores**: the consumer's exact score (uncentred, signed, stride-sampled normalised overlap
    correlation minus a distance penalty; −∞ at or below 1e−18; earliest strict maximum), plus a decision
    certificate. The derived Float error bound B is 2γ_L + 4u + …, and a choice is "decided" only when best minus
    runner-up exceeds 2B, so a Double host knows when the Float choice is guaranteed to be its own. Against the
    consumer's transcribed Double loop: every score within B (worst 0.09·B), 598 of 600 choices decided, and every
    decided choice equal to the host's.
  - **Anchored overlap-add synthesis**: one grain schedule across every channel, the lattice phase from the stream
    offset, edge normalisation by the actual window sum, zero where nothing covers, and the endpoint join. Metal's
    per-sample gather equals the CPU's per-grain scatter bit for bit. Against the consumer's vDSP loop (transcribed)
    it is within their own 2e−6 bound. Streaming chunks match a long render bit for bit away from their edges.
  - **Beat-grid hypothesis evidence**: (period, phase, beats per bar, bar offset) scored against a novelty envelope,
    with separate quarter, off-beat, missing, accent and drift channels. On a click track with known truth: the
    true grid's exact values; half time's higher quarter support exposed by off-beat support 1; bar one and meter
    identified by the accent alone; removed clicks counted; 0.1 frame-per-beat drift recovered.
  - **Persistent spectral peaks**: the consumer's detector (gate, local maximum, upper median of the ±3…10-bin
    ring, ≥ 10 dB excess), with identical hit counts to its transcribed loop. Adds ±r presence, so a vibrato tone
    split across adjacent bins still counts. Selecting peaks and cuts stays with the consumer's review.
  - All bit-exact on Metal (subnormal regime stated); 16 planted defects across the four are caught.
  - Not built: sample-timed mix envelopes. Crossfade plus Lerp already cover the arithmetic, and the consumer's
    real-time path rightly stays on preallocated CPU buffers.

- **Stick–slip friction oscillator** (NoiseColour coverage, map §8 friction, M09 / B13). A mass–spring dragged by a
  belt through μ(s) = s/√(s² + ε²)·(μ_d + (μ_s − μ_d)/(1 + s²/v_s²)), integrated by RK4 per contact. It returns the
  friction force and velocity per step and carries the state for continuation; `stiffness` reports the step bound.
  - Displacement is integrated about a host-chosen reference (`parameters(_:reference:)`, `steadySliding`): an
    absolute Float position under the friction preload loses every per-step increment below half an ULP and freezes.
  - Oracles: the free damped oscillator's closed form; steady sliding's growth or decay at
    −(c/m + (F_N/m)·μ′(v_b))/2; the friction force climbing to the regularised curve's peak before slipping; and
    convergence to the Coulomb stick–slip closed form (`coulombCycle`: period, slip overshoot x_d ± R, onset x_s).
  - Bit-exact on Metal (+, −, ×, ÷ and √ only).

- **Plate FDTD** (NoiseColour coverage, map §8 "membranes, plates", M09). The Kirchhoff thin plate
  u_tt = −κ²∇⁴u − 2σu_t by explicit leapfrog with the 13-point biharmonic. Edges are simply supported or clamped
  (`PlateBoundary`, odd or even ghost points), and κ is derived from E, ρ, H and ν.
  - Its own stability bound, μ = κk/h² ≤ 1/4: M09 notes that the wave CFL bound does not transfer to plates. A design
    beyond it is refused as `unstable(stiffnessNumber:minimumSpacing:)`.
  - Oracles: simply supported sine modes at the scheme's dispersion relation, offset from the continuous plate by the
    predicted O(h²) term; the clamped square's fundamental converging at second order to Leissa's Ω = 35.985
    (Richardson 35.978); energy; bitwise mirrors; the bound shown necessary (μ = 0.26 blows up); continuation.
  - Bit-exact on Metal for both edges.
  - The 2-D membrane's usage entry no longer offers it for "plate" searches: a membrane is not dispersive.

- **Mallet–resonator contact** (NoiseColour coverage, map §8, M09 collision). A point-mass mallet strikes a modal
  resonator through a Hunt–Crossley contact: F = k·x^α + λ·x^α·ẋ for penetration x > 0, with α = 1, 3/2 or 2
  (`ContactLaw` linear, Hertz or quadratic), never pulling (F ≥ 0). RK4 per strike; the force and the struck
  surface's velocity are returned per step, and the state is carried for continuation.
  - Oracles: linear contact time π√(m/k) and elastic rebound; the Hertz contact-time closed form and its
    v0^(−1/5) scaling; restitution 1 − e ≈ 2λv0/(3k); energy conservation through a lossless strike on three
    modes; the struck mode's ring frequency; continuation.
  - Bit-exact on Metal (x^α uses only × and a correctly rounded √); up to 32 modes per resonator.

- **3-D room FDTD** (NoiseColour coverage, map §8, M09). A 7-point leapfrog with loss in a box, with clamped
  (pressure-release) or rigid (sound-hard, mirror ghost points) walls.
  - A design beyond the 3-D CFL bound is refused as `unstable(courant:minimumSpacing:)`.
  - Continuable state, kept in device memory as in the 2-D membrane.
  - Oracles: sine and cosine mode sets at the scheme's dispersion relation; a rigid box's static mode; mirror
    symmetry; continuation.

- **NoiseColour Lab backlog: compositions** — three backlog items that need no new kernel, each proven by a
  composition test (`NoiseColourCompositionTests`):
  - Masking: `MaskingSpreadModel`, a declared Schroeder/Bark spreading model, supplies the spreading matrix, and the
    threshold is MatMul on CPU and Metal.
  - STFT consistency residual: STFT ∘ Inverse STFT.
  - First-order scattering: Batched FIR, the Analytic signal envelope, then a lowpass.
- **NoiseColour Lab backlog: 3-D VBAP** (map §24, M15). Convex-hull triangulation of the speaker sphere and the
  triangles' inverse bases on the host in Double; the kernel finds the source's triangle and gives power-normalised,
  non-negative gains.
  - Oracles: the octahedron's closed form; the direction property over a sphere; dome silence below the rim.
  - Metal is within 2.7 × 2⁻²³.
- **NoiseColour Lab backlog: 2-D membrane FDTD** (map §8, M09). A 5-point leapfrog with loss on a clamped rectangle.
  - A design beyond the 2-D CFL bound is refused as `unstable(courant:minimumSpacing:)`.
  - The GPU keeps both levels in the instance's output region with a device barrier per step, so the grid is not bound
    by threadgroup memory. The output always reads (u^{n−1}, u^n), swapping the regions after an odd step count.
  - Oracles: pure modes at the scheme's dispersion relation; energy; mirror symmetry; continuation.
- **NoiseColour Lab backlog: fractional Gaussian noise** (M01). Exact-covariance fGn by Davies–Harte circulant embedding:
  host Double eigenvalues (radix-2, checked non-negative) and a bit-exact conjugate-symmetric spectrum kernel; compose
  FFT, and use a cumulative sum for fBm.
  - Oracles: autocovariance against γ(k) for three H; the aggregated-variance m^2H law; the eigenvalues against a
    direct DFT.
- **NoiseColour Lab backlog: truncated Lévy steps** (proposal 31). Power-law step lengths on [ℓmin, ℓmax], drawn by the
  exact inverse CDF of the truncated law, with a signed or isotropic 2-D direction. Seeded and replayable.
  - Oracles: a KS test against the closed-form CDF; the closed-form mean; bounds; isotropy.
  - The bar is k = 4 in ℓmax. A k = 1 bar set from one typical law failed the stress battery, where lengths sit at
    ℓmax and pow's last ULP is a full unit.
- **NoiseColour Lab backlog: hysteresis** (map §9, lab research item 2). A Prandtl–Ishlinskii play-operator model,
  declared and not fitted.
  - Oracles: the exact loading curve; rate independence, bit for bit; return-point memory; closed periodic loops;
    continuation.
  - Bit-exact on Metal. The weight index and initial states are mutation-checked; the swapped clamp order is an
    equivalent mutant (lo ≤ hi).

- **NoiseColour Lab, batch 3: texture statistics** (M11, after McDermott & Simoncelli). Per-band envelope mean, CV²,
  skewness and kurtosis, plus cross-band envelope correlations.
  - Each mean is shifted to the band's first frame. A plain Σ/M of a non-dyadic constant (0.4) left rounding residue
    that read as a full correlation; the shift makes a constant band's variance exactly zero.
  - The same fix is applied to Track relation's envelopes.
  - Oracles: sinusoidal and exponential envelopes in closed form; correlation identities.
  - Bit-exact on Metal. The unshifted mean, the kurtosis normalisation and the correlation denominator are each caught.
- **NoiseColour Lab, batch 3: track relation matrix** (map §18). Pairwise time-frequency collision, Σ min(P_i, P_j)/min(E_i, E_j),
  and envelope co-modulation (two-pass Pearson) from per-track band powers: the measurement side of the multitrack
  interference graph.
  - Bit-exact on Metal. The min, the normalising track and the mean are each mutation-checked.
- **NoiseColour Lab, batch 3: second-order Volterra filter** (M06). Linear taps plus a packed upper-triangular quadratic
  kernel (`packSymmetric`).
  - Oracles: Hammerstein and Wiener special cases, exact; the memoryless square's DC and 2ω lines; Double.
  - Bit-exact on Metal. The pair index, the first linear tap and the kernel diagonal are each mutation-checked.
- **NoiseColour Lab, batch 3: grain cloud** (map §12, M10). Granular synthesis in gather form: sin²(π(t + ½)/L)
  windows, linear-interpolated source reads at any rate (including reverse), silence off the source, and absolute
  sample indices.
  - Rate-1 grains at hop L/2 reconstruct the source exactly.
  - The parity scale counts only the grains active at one sample. Summing all grains hid defects behind grains that
    never overlap.
  - The interpolation, the window offset, the rate sign and the source end are each mutation-checked.
- **NoiseColour Lab, batch 3: spatial panning gains** (map §24, M15). 2-D VBAP over a speaker ring, in
  angle-difference form and power-normalised, with layouts checked; and Ambisonic encoding to order 2 (ACN/SN3D).
  - Oracles: the VBAP direction property; the tangent law; exact gains on a speaker; SN3D per-order unit sums.
  - Metal is within 4.0 × 2⁻²³. The pair search, the normalisation and an encode term are each mutation-checked.
- **NoiseColour Lab, batch 3: spectral shape descriptors** (map §21). Spread, skewness, kurtosis (central moments in a
  second pass about the centroid), normalised entropy, rolloff and crest per frame.
  - Metal: five columns bit-exact, entropy within 4 ULP.
  - Oracles: discrete-uniform closed forms; degenerate one-bin and two-bin cases; Gaussian kurtosis 3; a Double
    two-pass.
  - The rolloff `≥` mutant survived random data. A frame whose cumulative weight hits the target exactly now catches it.
- **NoiseColour Lab, batch 3: sensory roughness** (map §22). Sethares' parameterisation of the Plomp–Levelt curve
  (his `dissmeasure` constants), summed over partial pairs per frame, plus a dissonance-curve helper. A declared model
  for comparison, not a calibrated percept.
  - Oracles: the closed-form two-partial peak; zero at unison; minima at 2/1, 3/2 and 4/3.
  - Metal is within 0.028 units, and the bar was tightened from 8 to 1 so the mutation checks bite. The frequency
    choice, a constant and the pair loop are each caught.
- **NoiseColour Lab, batch 3: bicoherence** (M13). The Kim–Powers normalised bispectrum over STFT segments, bounded
  to [0, 1], with an input scale that keeps the triple products in range without changing the result.
  - Oracles: quadratic phase coupling reads ≈ 1; independent phases sit at the 1/M floor.
  - The single-segment trap (every pair reads exactly 1) is pinned as a test.
  - Bit-exact on Metal. The conjugate, the third-bin index and the normalisation are each mutation-checked.
- **NoiseColour Lab, batch 3: nonlinear oscillators** (map §8–9, M14). Fixed-step classical RK4 for Duffing (with
  forcing), Van der Pol, Lorenz and Rössler. The state continues across calls.
  - Only +, − and × with host step constants, so Metal is bit-exact even through chaos.
  - Oracles: fourth-order convergence; the Van der Pol limit cycle; the Duffing backbone and forced resonance;
    Lorenz's exact sign symmetry, bitwise.
  - A 1e−6 Lorenz perturbation is rounded away in Float, because it falls along the contracting direction. The
    sensitivity test therefore uses 1e−3, and records why.
- **NoiseColour Lab, batch 3: oscillator bank** (proposals 17, 19, 20; FM / PM / additive). Sine voices driven per
  sample, each with an exact 32-bit integer phase (through-zero FM included), a phase-modulation track, one-sample
  feedback self-PM, and `interpolateTracks` for additive resynthesis of partial tracks.
  - A NaN frequency, or one at or beyond ±fs/2, adds no phase that sample: an explicit rule in place of an
    undefined float→int conversion.
  - Oracles: Double phase after 2·10⁶ samples; Bessel |J_k| FM/PM sidebands; the feedback harmonic at β/2;
    through-zero symmetry.
  - Metal is within 3.0 × 2⁻²³ (bar 8). Dropped feedback, an ignored PM track and a phase LSB slip are each caught.

- **NoiseColour Lab, batch 2: 1-D wave FDTD** (map §8, M09). Explicit leapfrog with frequency-independent loss from a
  T60 and fixed ends. A Courant number λ > 1 is refused as `unstable(courant:maximumPoints:)`, never clamped.
  - The output is a pickup trace plus the final two time levels, so a simulation continues across calls bit for bit.
  - Oracles: exact d'Alembert at λ = 1; mode frequencies against the scheme's own dispersion relation (0.02%);
    discrete energy conserved (Double 1e−12, Float 1e−4); T60 to 1%.
  - One threadgroup per instance with both levels in threadgroup memory. Bit-exact on Metal; the step barrier, the
    held end, the pickup index and the loss sign are each mutation-checked.
- **NoiseColour Lab, batch 2: waveguide string** (map §7, M09). Extended Karplus–Strong: an integer delay, a two-point
  loss filter, a loss gain from the T60 at f0, and a first-order allpass with C = sin a / sin(ω0 − a), which makes the
  loop delay exactly the period at f0.
  - Measured within 1e−3 cent from 110 Hz to 5.9 kHz; the textbook (1 − Δ)/(1 + Δ) is 0.2–0.3 cent off.
  - A T60 the damping cannot reach is refused as `decayUnreachable(maximumT60:)`.
  - Bit-exact on Metal outside the subnormal regime. The second-tap index, allpass sign and filter state are each
    mutation-checked.
- **NoiseColour Lab, batch 2: modal bank** (map §6, M09).
  - Closed-form damped sinusoids, Σ a·e^(−dn)·sin(…), with an exact 32-bit integer phase per mode. A Float ω·n
    drifts by 1e−3 rad within 10⁶ samples; this phase never drifts, so any chunking replays exactly.
  - T60 decay, plus stiff-string, free–free bar and circular-membrane mode sets.
  - Metal is within 1.0 × 2⁻²³·Σ|a| against a bar of 4.
  - The first mutation run let a start-ignoring decay and a 1e−6 rad angle slip through. The parity cases now include a
    decaying set at a non-zero start and a single full-scale sustained mode, and both defects are caught.
- **NoiseColour Lab, batch 2: spectral bin operators** (proposal 4, map §2).
  - Gate, contrast power |X|^p, spectral subtraction max(1 − αN/|X|, β), cross-synthesis, phase replacement or
    seeded randomisation, and bin permutation, with mirror, rotation, seeded random and inverse builders.
  - The modulus is a scaled hypot, ∞ beating NaN as in C: within 3 ULP of Double across 50 decades, where re² + im²
    over- or underflows.
  - Cross-synthesis forms the unit phasor B/|B| first; the ratio form overflowed for a tiny B under a large X.
  - Bit-exact on Metal outside the subnormal regime, except power, which is ulp(8) and measured 2. The gate threshold,
    gather index and phasor form are mutation-checked.
- **NoiseColour Lab, batch 2: phase vocoder** (M03). Per-bin deviation δ = princarg(Δφ − Ω_k·Ha) against expected
  advances computed in host Double, synthesis phase propagated at the new hop with low-energy rejection, and optional
  basic identity phase locking (Laroche & Dolson): peaks propagate, and every other bin keeps its analysis offset from
  its nearest peak, ties going to the lower peak.
  - The GPU kernel is one threadgroup per channel: a per-frame peak map in threadgroup memory, then a device-memory
    barrier between the peak pass and the locked pass.
  - Bit-exact outside the subnormal regime.
  - Oracles: Hs = Ha reproduces φ and the signal; a stationary sinusoid's ω̂ = 2πf and advance 2πf·Hs hold in closed
    form; a 1.5× stretch keeps f and the level; seeded splits replay exactly.
  - Locking cuts a gliding partial's envelope ripple 48×.
  - The tie rule, the stretch ratio and the barrier are each mutation-checked on the kernel.

- **NoiseColour Lab, batch 1: eight families for the lab's first bench** — seeded noise, group delay and nonlinear A/B,
  the first slice the lab's `PLAN.md` asks for. `docs/NOISECOLOUR_LAB_COVERAGE.md` maps every item in the lab's research
  material onto existing families, compositions, these new families, planned batches, or "not a family". Each family has
  closed-form or statistical oracles, Metal parity under a measured contract, and a planted defect its tests catch.
  - **Seeded random field.** A counter-based hash, so value i depends only on (seed, stream, i), and any block split
    replays exactly. Uniform, signed, ±1 and exponential laws, plus Box–Muller Gaussian.
  - **Power-law colour.** The pinned convention is PSD ∝ f^−β, so the amplitude gain is f^−β/2, with a low-frequency
    shelf, a top taper and a DC policy. It includes a log-log fit of the slope actually achieved. Seeded noise shaped by
    it measures back within 0.03 of β. A taper written as ½(1 + cos) was 29,645 ULP apart on Metal; cos² fixed it.
  - **Velvet noise.** Regular-cell, Bernoulli sparse and dark-velvet pulses, all bit-exact.
  - **Stochastic control paths.** The exact Ornstein–Uhlenbeck transition (host coefficients through expm1), a reflected
    random walk, the logistic map and a telegraph process, all bit-exact.
  - **Waveshaper.** Eight curves, naive or with first-order ADAA. ADAA cuts aliasing 8.4–15.4 dB. Textbook Float ADAA
    had a 3.2e−3 precision floor from F's cancellation; exact factored divided differences take the polynomial curves
    to 4.8e−7.
  - **Sample representation.** A bit-depth quantiser with supplied dither, sample-and-hold and a slew limiter. SNR
    measures 6.02·B + 1.76 dB.
  - **Group-delay field.** τ(f) becomes an integrated, conjugate-symmetric phase table, after Apel's Giant FFT, with
    measurement of the realised delay.
  - **All-pass cascade.** Continuous phase and group delay in factored pole form. The textbook polynomial form put
    CPU and GPU 3,633 units apart near high-Q poles; the factored form measures 0.97.

  Before merge, the pointwise-IR census caught both pointwise families unclassified. Waveshaper is exempt: the IR has
  no tanh, single-argument atan or log1p. Sample representation is deferred: slew is a per-channel recurrence, so the
  entry would have to be split first. Checking that census turned up a real defect: the quantiser, hard clip, slew,
  random-walk and power-law references used Swift's NaN-propagating min/max, while Metal's skip NaN. "Bit-exact" was
  false for NaN input. The references now use the package ordering contract (`SLOrdering`). A hazard test pins
  NaN → lower bound, and it fails against the old reference. The stress lab then found three more things, all now
  fixed or stated:
  - The slope fit's `ulp(96)` bar was the wrong kind of bound: a flat spectrum has β̂ ≈ 0, where rounding is millions
    of ULP. The fit contract is now input-scaled by L/σ (`fitInputScale`): measured 0.82 units, held at k = 8.
  - The float-valued bit-exact contracts now state the subnormal regime (`expectedCauses: [.denormalFlush]`).
  - Each variant binds only the parameters it reads, at fixed slots.

  All-pass gained its hazard adapter. Tiers A and B are clean for all eight families, apart from subnormal-regime
  warnings that the contracts now state.

  Catalogue 218 → 226.

- **Automation evaluation — a breakpoint lane read at many times in one pass.** For ResearchControls' block editor:
  the host's control- or audio-rate automation render, lanes drawn at pixel resolution, and an oracle for the two
  automation defects found there (a region split changes curved automation; frequency lanes sweep linearly in Hz).
  ResearchControls evaluates one time per call and sorts the points every time.
  - **Shapes**, per segment: hold, linear, power (xᵖ), smoothstep, exponential (curvature k) and **geometric**
    (equal ratios in equal times). A 20 Hz → 20 kHz sweep is at √(20·20000) ≈ 632 Hz halfway, not 10,010 Hz.
  - **Edges:** ends hold, and equal times are a right-continuous jump. f is clamped to [0, 1], so no shape
    overshoots its endpoints.
  - **Region window:** a region reads the original lane through an offset and scale window. That is the slice-safe
    pattern, because it never re-eases a cut segment. Exponential and geometric are shown to be self-similar, so
    their exact sub-curve from a cut also works.
  - **A defect of its own, found before landing.** The exponential shape's direct form (eᵏˣ − 1)/(eᵏ − 1) cancels
    catastrophically as k → 0: at k = 1e−5 it was **0.7% wrong**, on CPU and GPU alike, so parity could not see it.
    The small-curvature closed-form oracles caught it. It is now expm1(kx)/expm1(k), with
    expm1(y) = 2·sinh(y/2)·e^(y/2), because Metal has no expm1. The accurate form can round f one ULP past 1,
    which is why f is clamped.
  - **Metal parity.** Hold, linear and smoothstep are bit-exact, asserted per element. The transcendental shapes
    measured at most 4.72 × 2⁻²³·max|v| over 40 random lanes spanning the whole parameter domain, each read through
    two windows. The contract states 8 units.
  - **Planted defects caught:** a wrong smoothstep coefficient, and `<` for `<=` in the binary search. The second
    survived until the parity test also read each lane through the identity window, so that reads land exactly on
    point times. The stress adapter ran 128 hazard cases clean.
  - `semanticcompute-workbench reference-adapter` serves it as `automationEvaluate`. Catalogue 217 → 218.

- **`prove` can compare numbers.** Its check kinds were all codec-shaped (encode/decode matrix, validation oracle,
  CBOR determinism and fuzz), so a numeric implementation could not be proven at all. ResearchControls had built an
  `sc-adapter/1` adapter and had nothing to prove it against. A manifest's `numeric` section now names a reference
  adapter and candidates, and compares named output fields element by element (ADAPTER_PROTOCOL.md §10).
  - **Tolerances.** Each is exact, ULPs (float or double) or absolute/relative, and must state its rationale.
  - **Values.** NaN, ±∞ and absence must match in kind. Shapes must match.
  - **Refusals.** Both sides refusing counts as agreement; only one side refusing is `refusalMismatch`.
  - **Diagnosis.** Each failing element gets a cause from SemanticCompute's divergence vocabulary.
  - **Fuzz.** A numeric fuzz generates arguments from declared domains, with linked array lengths. It shrinks the
    first disagreement to minimal arguments.
  - **Signing.** Reports stay integers-and-strings only, so they still sign.
  - **Tests.** A float reference against a correct Double candidate passes. A tail-frame bug fails on exactly the
    partial frames, and the fuzz shrinks it to a one-sample input. Planted defects in exact comparison, in shrinking
    and in the adapter's DC centring were each caught.
- **SemanticCompute as a reference adapter.** `semanticcompute-workbench reference-adapter` serves family CPU
  references over `sc-adapter/1` (ADAPTER_PROTOCOL.md §11):
  - Frame RMS, Mid/Side, the delay estimate, Linear assignment, Onset picking, Crossfade, Colour-map apply and
    Biquad response;
  - `stereoWindows`, which composes Frame RMS, the delay estimate at lag 0 and Mid/Side into the stereo measurement
    ResearchControls' block editor makes.

  Each operation is tested against its family reference or a closed form, including RC's greedy-matching
  counterexample (two pairs, total cost 0.18) and a 12-sample inverted delay.
  `Tools/test-reference-adapter.py` runs the real binary through `prove`. A Double transcription of RC's
  `measureWindows` passes, including over 40 fuzzed inputs. A copy without DC centring fails, shrunk to one sample.
  The `sc_prove_port` description now mentions both.

### Changed

- **SemanticCompute is optimised in every configuration, Debug included.** A consumer builds this package in its
  own configuration, so an app's Debug build compiled the CPU references at `-Onone`. The AssistantApp DICOM session
  measured `Skeletonise3DReference` at 26.2 s in Debug against 0.3 s optimised, on the same 282 k-voxel carotid mask
  (consumer inbox, now RESOLVED). The `SemanticCompute` target now adds `-O` in Debug. Both `swift build` and Xcode
  put it after their own `-Onone`, and the last flag wins; both build logs were checked.
  - **Results are unchanged.** Swift's `-O` does not reassociate or contract floating point. The full suite,
    whose parity tests hold the references bit-exact to Metal, passes in Debug with the flag. The core run took
    18.8 s, against 65–72 s before.
  - **The cost is compile time.** A clean Debug build of the target takes about 150 s instead of 29 s on the
    internal disk. A consumer whose SemanticCompute sources have not changed does not recompile it.
    Whole-module optimisation (`-wmo`) fails in a SwiftPM Debug build, so per-file `-O` is the option.
  - **A Debug consumer can no longer step through SemanticCompute's own frames.** No `assert`s are lost, because
    the target has none, and preconditions stay.
  - **Remote dependencies still resolve.** A package that depends on SemanticCompute by version or branch still
    builds with this `unsafeFlags` setting on Swift 6.2. That was checked with a scratch package, because the
    cborld adapter depends on it `from: "1.23.0"`.
### Fixed

- **Spatial panning (2-D VBAP): sources on or beside a speaker no longer get all-zero gains** (consumer report,
  AASonic, 2026-10-06). The pair search wrapped a d a few ULP below zero by +2π, and the previous pair's d rounded to
  exactly its gap and failed the strict `<`, so no pair claimed the source: 10 of 186 boundary sources went silent.
  - Pairs now claim d ∈ [−τ, gap − τ) with τ = 4e−6 rad, which tiles the circle.
  - A source within τ of a speaker, on either side, gets exactly 1 there.
  - Any source left unclaimed by rounding goes to its nearest speaker.
  - The regression test reproduces the report and fails against the old code.
  - New, opt-in: `layout(azimuths:openArc: true)` allows one gap ≥ π (stereo, 3.0); a source in the open arc goes to
    the nearer edge speaker. ITU 5.0 (±110°) was already a valid closed ring.


## [1.27.0] — 2026-10-02

### Added

- **Skeleton branch graph — from a voxel curve-skeleton to junctions, branches and bifurcations.** Requested by the
  AssistantApp DICOM session (consumer inbox, now RESOLVED), whose centreline was one Dijkstra path with no branches.
  It follows the request's six steps:
  - 26-neighbour degree classes; this is the GPU half, exact on Metal;
  - junction blobs merged into one node;
  - edges traced as ordered chains with anisotropic mm arc length and inscribed radius;
  - spur pruning in simultaneous rounds, so the result does not depend on visit order, with degree-2 nodes
    re-merged;
  - bifurcation directions over a stated arc, pairwise angles, the parent by radius, and the Murray ratio as a
    descriptor only.

  A crossing, touching vessels or a trifurcation is flagged `ambiguous` rather than guessed. Every requested test
  vector runs through the real pipeline (`Skeletonise3D` → EDT radius → graph), and a mirrored volume gives the
  mirrored graph. Two defects found while building it were fixed before landing: the spur protection reached end
  nodes and un-marked every spur, and corner triangles in 26-connectivity made self-loops inside junctions. The
  DistanceTransform header no longer says centrelines "stay host/custom".
- **Onset picking — novelty curve to onset events.** For ResearchControls' block editor, whose take analysis and
  event quantise expect the host to supply transients. A frame is an onset if it is a local maximum that clears a
  moving mean plus δ; this candidate test is the GPU half, and is bit-exact. The minimum-gap pass and weights in
  [0, 1] run on the host, with optional parabolic refinement. Oracles: impulses, a plateau, a sub-threshold bump, NaN
  and edge frames, and clicks at known times in noisy audio, recovered within one frame through an independent
  energy novelty. Catalogue 214 → 216.
- **Lattice congruence — does grid B sit on grid A's voxel lattice?** Requested by the AssistantApp DICOM session
  (consumer inbox, now RESOLVED), which maps whole-series segmentations onto split sub-series and had three "same
  grid?" checks with three different tolerances. From two voxel→patient affines and B's dimensions it returns the
  integer voxel offset, the residual in mm and containment, or a typed refusal (`differentSpacing`, `rotated`,
  `halfVoxelShift`, `offLattice`, `singular`, `nonFinite`) instead of a rounded guess. One thread per candidate,
  bit-exact on Metal; −0 offsets are normalised on both sides. Oracles: the real 240-slice case, an oblique
  anisotropic grid at a known offset, and a constructed violation of each rule; a planted kernel defect failed
  parity. Catalogue 216 → 217.

- **Fractional-position read — the variable-rate half of audio warping.** Catalogue 213 → 214. It reads a signal at
  a per-output fractional source position, with linear or 4-point Hermite (Catmull–Rom) interpolation; NaN where the
  position is outside the signal, never clamped. It completes ResearchControls' quantise path, whose warp markers
  were left to the host: `TimestampAlign` (linear, never extrapolates) turns the markers into positions, and this
  family reads the take there. Oracles:
  - integer positions return the samples exactly;
  - linear reproduces a ramp;
  - Hermite reproduces a quadratic. The first draft's tangent used x₂ where Catmull–Rom needs x₁, and that test
    caught it; parity could not, because both sides shared it;
  - end to end, a click at source sample 1000 quantised to 980 lands on 980 exactly.

  Metal is bit-exact over 4,000 positions including unmatched ones. Positions are exact Float sample indices below
  2²⁴ samples, and longer signals are refused. The RC block-editor roadmap built on it is
  ResearchControls/SC_BLOCK_EDITOR_ROADMAP.md.

- **Windowed delay & polarity estimate — aligning two recordings of one source.** Catalogue 212 → 213. It computes
  per-window normalised cross-correlation over ±L lags, with two-pass means and energies, and a host decision layer
  that reproduces ResearchControls' `TimelinePhaseAnalysis` rules: best |r|, a parabolic vertex clamped to ±½,
  prominence, median lag, spread, majority polarity, and minimum confidence. RC can therefore adopt it as a drop-in,
  and the Metal lowering batches every (window, lag) of every track pair of a multi-microphone session. The two-pass
  form is deliberate: the Double original's one-pass energy is adequate there but cancels in Float. Oracles:
  integer delays (0, 1, 7, −5, 31) are recovered within 0.05 sample; an inverted, attenuated, DC-offset copy is
  flagged; silence is reported as silence; a lag beyond the range is not reliable; every Float correlation is
  within 2e−5 of an independent Double two-pass derivation. Metal is **bit-exact**, and a planted sign defect in the
  kernel failed the suite. The same assessment of RC's block editor found a real groove-capture bug. It is recorded
  with a reproduction in ResearchControls' SC_ROADMAP.md: captured offsets are stored in region order but applied by
  absolute division index, so a swing captured from an odd division comes back inverted.

- **"Prove this port" and signed evidence receipts (v2.0 objectives V4 and V5).** One engine, `SCProve`, takes a
  manifest naming implementations (any language, over `sc-adapter/1`), fixtures, and optionally an oracle, an RFC 8949
  determinism check and a schema-driven fuzz. It returns an `sc-port-report/1` with a verdict, causes, the minimal
  disagreeing input, and a `scope` stating what ran where and what the evidence does not cover.
  `passed-with-unavailable` is its own verdict: an adapter that could not run is never counted as passing. Three
  surfaces share the engine:
  - **`semanticcompute-workbench`**, a new executable, licence-gated like every other, with `prove`, `keygen` and
    `verify`;
  - **`sc_prove_port`**, which is **off unless the operator sets `SEMANTICCOMPUTE_ALLOW_ADAPTER_PROCESSES=1`**,
    because it runs the commands its manifest names;
  - **`Integrations/ProvePortAction`**, a composite GitHub Action that writes the job summary, uploads the report
    and receipt, and fails on the verdict.

  **Receipts:** `sc-evidence-receipt/1` signs the canonical form of every field with Ed25519. `sc_verify_receipt`
  and `verify` check it offline, reporting `trusted` only against a key the caller pins. Changing any of eight fields
  fails verification. MCP surface 26 → 28 tools. `Tools/test-mcp-prove-tools.py` drives the real binary: refusal
  without the opt-in, a passing and a failing port, a signed receipt that verifies, and a changed verdict that does
  not.
  **Demo:** on cborld's real implementations the CLI returned **failed** in 12 s, with two real divergences: Swift's
  `core-deterministic` key order, and the fuzzed `51997([1, 0])`. All 8 fixtures passed and Python was reported
  unavailable. **Not done:** Linux signing (CryptoKit is Apple-only; `swift-crypto` would be a dependency decision),
  packaging the new executable in the release scripts, and the demo's "fix" half, which belongs in cborld.

- **The structural doctor and schema-driven fuzzing (v2.0 objectives V2 and V3).**
  **V2 — `SCStructuralDiff`** says *why* two CBOR byte strings differ. Encoding-only causes (map key order, non-shortest
  head, float width, indefinite length) are kept apart from data-model causes (Unicode normalisation, tag,
  integer-versus-float, duplicate key, length, type, value, malformed). Any difference with no matching cause is
  reported as `unclassified`, never absorbed. One zoo specimen pins each cause. The codec matrix now diagnoses
  every consensus failure and pinned-bytes miss. Under it is a CBOR codec that keeps encoding detail and classifies
  malformation by cause. It reproduces every RFC 8949 Appendix A example and round-trips the RFC 7049 corpus except
  `f818`, which RFC 8949 made not well-formed.
  Census across cborld (every fixture × adapter × advertised mode): **2 disagreements, both `mapKeyOrder`, 0
  unclassified.** The census found a real non-conformance: Swift-CBORLD's `core-deterministic` mode sorts map keys
  by string, where RFC 8949 §4.2.1 requires the bytewise order of encoded keys. It was confirmed independently.
  **V3 — `SCCDDLGenerator`, `SCDifferentialDecode` and `SCShrinker`.** The core CDDL parser now reads `#6.N(type)`
  tags. A tagged rule is refused by structured-value validation, which carries no tags, rather than checked as if
  the tag were absent. Generation is seeded and hazard-first: boundary integers at every head width, −0, NaN, half
  edges, combining marks, astral scalars, and over-wide heads and indefinite lengths a decoder must accept.
  Shrinking works on the structure and descends size, then canonical form, then magnitude. Its first draft ranked
  by size alone, could not tell 10000000000 from 4294967296 (both nine bytes), and its own test caught that.
  **Acceptance:** a 32-bit truncation planted around the real Swift decoder was found from the envelope schema alone
  at input 402. It shrank to `51997([0, 4294967296])` (Swift 4294967296, plant 0). An opt-in run against the real
  decoders found three disagreements on its first try: `51997([1, 0])` and `51997([1, -1])` (Swift decodes;
  JavaScript and Rust refuse) and `51997([0, (_ "@context")])` (the JavaScript reference refuses an indefinite-length
  string; Swift and Rust decode). These are reported for CBOR-LD's maintainers to judge, not judged here.

- **`sc-adapter/1` and the workbench host — SemanticCompute can run implementations it did not write (v2.0
  objective V1).** [ADAPTER_PROTOCOL.md](ADAPTER_PROTOCOL.md) writes down the contract cborld's `Interop/` platform
  already used across Swift, JavaScript, Python, Rust and a Go oracle. It covers one request per process, stdin and
  stdout JSON, the reserved `capabilities` probe, failures split between harness and implementation, and
  "unavailable is never a pass". Every existing cborld adapter conforms as it stands; the Go oracle was checked too.
  The new `SemanticComputeWorkbench` library implements the host: process calls with launch, exit, output and
  timeout classified; the codec matrix; and the validation oracle.
  Comparison is deliberately stricter than the Python it replaces, and each rule has a test. `true` is not `1`.
  Integers compare exactly beyond 2⁵³: the first draft rounded `9007199254740993` into a double and called it equal
  to `9007199254740992.0`, and its own test caught that. Strings and keys compare by Unicode scalar, because Swift's
  `String ==` would call a codec that normalised "é" correct. Duplicate keys are reported. A byte mismatch carries
  its first differing offset from the catalogued `ByteDiff` reference.
  `CBORLDPilotTests` runs cborld's real adapters through the host and reproduces `run.py`'s verdicts with **0
  disagreements**: availability, all 8 fixtures (every encoding and cross-decode) and the Go oracle (63/64, 1
  expected rejection). A planted host defect produced 4 named disagreements. The pilot is skipped, not passed,
  without a cborld checkout and a fresh `run.py`. The library is not yet an executable or an MCP tool; that is
  objective V4.

- **The generic-IR migration has a finish line, and the pointwise 1-D families have reached it (pre-v2 P3).**
  `PointwiseIRCensusTests` reads every pointwise 1-D family from the catalogue and requires each to be migrated, or
  exempt with a reason, or deferred on a named decision. **7 migrated, 3 exempt, 1 deferred.** PointwiseBinary and
  PointwiseUnary now run on the IR for every op, not three of six and three of seven. The header comment calling
  min/max, divide, abs and the sqrt trio "MSL-only" had gone stale once the IR gained its ordering contract and
  `.abs`. All of these, plus Lerp and the base family's 1-D addScalar/affine, run in 1-D, 2-D and 3-D. The 1-D
  kernels are held **bit-exact** to their references on Metal and in executed C, over NaN, ±∞, ±0, division by zero
  and sqrt's negative domain. The first run flagged `square` on 5e−20, a fixture whose result is subnormal (the
  GPU's flush regime), not a kernel fault. A planted rsqrt defect failed both backends. Exempt: Byte diff (the IR
  has no bitwise operators), the similarity-join filter (four outputs; C/WGSL/CUDA take one), Colour-map apply (no
  `isnan`; WGSL may assume no NaN). Deferred: Crossfade, whose migration renames a public contract extent. The test
  file's `SLCJIT` helper became internal so the census can execute C.

- **The two display families are callable over MCP: `sc_colour_map` and `sc_biquad_response`.** MCP surface
  24 → 26 tools. They were built for ResearchControls' waterfall and EQ curve, and the agents fixing those reach
  SemanticCompute over MCP — the reconciliation lane showed that a merged family is not a callable one.
  `sc_colour_map` takes NaN and ±∞ as the explicit strings `"NaN"` / `"Infinity"` / `"-Infinity"` (JSON cannot
  carry them) and refuses any other string rather than inventing a NaN; `noData` is required, because a default
  NaN colour is exactly the unstated policy that let two paths disagree. Both run the CPU reference;
  CPU↔Metal parity remains package-tested. `Tools/test-mcp-display-tools.py` drives the real binary over JSON-RPC
  and pins the semantics a consumer relies on (NaN → noData, ±∞ → ends, refusals by rule, the −6 dB low shelf
  reading −6 dB at DC); `DocumentedCountGateTests` pins that both tools stay declared and handled.
- **Biquad magnitude response — the curve under an EQ's band nodes, per band and composite, in dB.** Catalogue
  211 → 212. `RBJ biquad-design` designs peaking bands only and stops at coefficients. Nothing evaluated a
  response, and nothing designed shelves or low/high-pass, so ResearchControls re-rolled all of it for its EQ
  curve. Bell, low/high shelf and low/high-pass follow the RBJ cookbook (Q form). The composite is the per-band
  dB summed in band order, with a caller-stated floor.
  **The obvious implementation was wrong, and parity could not see it.** Built first as direct-form evaluation of
  Float coefficients, the family read **−6.0015 dB for a −6 dB low shelf at DC** and was **0.134 dB** from
  ResearchControls' Double curve on a six-band EQ. Below a few hundred hertz, `b0 + b1 + b2` and `1 + a1 + a2`
  cancel to O(w0²), magnifying every coefficient's rounding by ~1/w0². The GPU reproduced the error exactly, so
  parity stayed perfect. The closed-form and external-oracle tests caught it.
  The shipped evaluation uses the identity that each RBJ filter is a prewarped bilinear transform of an analog
  prototype: `|H(e^{jω})|²` equals the prototype's magnitude at `Ω = tan(ω/2)/tan(w0/2)`. Those are sums of
  squares with no cancellation, evaluated in 1/Ω² above Ω = 1 so Nyquist cannot overflow. Gaps after the change:
  **4.5e−6 dB** to ResearchControls, **1.0e−6 dB** worst against the closed forms. A test holds the family's own
  z-domain `coefficients()` to the response at 2e−5 dB, which is the evidence that both describe one filter.
  Tan and pow run on the host in Double, so the device's power ratio matches the reference bit for bit. Only
  `precise::log10` differs: measured ≤ 2 ULP on an M3 Pro, giving a derived absolute bound of
  B·(5.34e−5 + ULP(200·B)) dB. On the mixed EQ the measured gap is 7.6e−6 dB against a bound of 1.05e−3.
  Validation refuses f0 outside (0, fs/2), Q outside (0, 1000], |gain| > 120 dB, grid frequencies above Nyquist
  and floors outside [−200, 0), which keeps every band within ±200 dB. A non-equivalent planted high-shelf
  defect, a bare `log10`, and a wrong low-shelf formula on both sides each failed the suite.
- **Colour-map apply — values to 8-bit RGBA through a map of stops, with an explicit NaN colour.** Catalogue
  210 → 211. Nothing in the catalogue went from a value to a colour: `Spectrogram display` stops at a normalised
  [0, 1] magnitude, so every consumer re-rolled the last step. ResearchControls re-rolled it twice, as two
  different algorithms, and on NaN they disagree outright: its CPU waterfall paints a NaN bin with the **last**
  stop (Swift's `min(max(NaN, 0), 1)` passes NaN through, and every stop comparison is then false), while its
  Metal waterfall paints it with the **first** (Metal's `clamp(NaN, 0, 1)` is 0, measured on an M3 Pro). The
  family pins one rule for each case. NaN takes a `noData` colour the caller must state; there is no default.
  ±∞ take the end colours. A degenerate range sends every non-NaN value to the bottom instead of dividing by
  zero. A value exactly on a stop takes the stop below it when stepped. Each channel is rounded with ties away
  from zero. Stops are validated, never repaired. There is no LUT, so there is no resolution or texel-addressing
  error; a caller that still builds a texture LUT is told to sample texel centres.
  Metal is **bit-exact** to the reference across three maps (including a hard edge and a single stop), both
  interpolations, both directions, three ranges (including a degenerate one), 4,096 random values and the
  hazards. The fixtures are hand-checkable colours, not outputs of the reference, so the reference does not
  vouch for itself. Two planted defects — `floor` for `round`, and the NaN test removed — each failed the suite.
  Hand-written MSL rather than the generic IR: the IR has no `isnan`, and WGSL lets an implementation assume NaN
  never occurs, which is the wrong backend for a family whose point is a NaN rule.
- **The migration pattern generalises — and migrating fixed a latent bug.** LeakyReLU was chosen for being
  ordinary, which made it a poor test of generality on its own, so three families were migrated for being
  *different*: `QuantiseTransition` (four scalars, NaN through `fmin`/`fmax`, `round` near signed zero),
  `SoftMaskRatio` (two inputs, `pow`) and `ComplexPolar` (op-parameterised, `sqrt`/`atan2`/`log10`). All three
  reach their CPU references on the generic IR.
  **The headline: the shipped `QuantiseTransition` kernel loses the sign of zero.** It uses Metal's bare `round`,
  which returns +0 for every input in (-0.5, -0]; its own reference returns -0, so for an input of -0.0 the
  hand-written kernel answers `0x00000000` where the reference answers `0x80000000`. Nobody knew, because the
  comparison that would have caught it used `==`, under which -0 equals +0. The IR routes `round` through
  `sl_round`, which exists to keep the sign, so the migrated kernel matches exactly. Numerics each hand-written
  kernel had to get right individually are centralised in the emitter and inherited by every migrated family —
  the strongest argument for migration so far.
  **`ComplexPolar` had never been parity-tested**, only compiled, and its hand-written kernel was already 1 ULP
  from its reference. Phase is 1-ULP-bounded on *either* route because Swift and Metal use different `atan2`
  implementations; at ±π the IR's `precise::atan2` returns the correctly rounded π (`0x40490FDB`) where the
  reference returns it rounded toward zero. Migration moves which element is off by one; it does not widen the
  bound. `magnitude` is bit-exact.
  **Measured costs.** The IR has no `log10`, so `magnitudeDB` is spelled `log(m)·(1/ln 10)`: two roundings where
  one would do, costing at most **2 ULP** on the fixture. And a **fourth migration rename** that LeakyReLU,
  whose input was already `in0`, could not reveal: an input buffer named like a coordinate must be renamed.
  `QuantiseTransition` and `SoftMaskRatio` name theirs `x`, so completing their migration means renaming a
  *public contract* input. `QuantiseTransition` has since done so (see Removed); `SoftMaskRatio` has not, which
  is why it is not yet registered in `ContractKernelAgreementTests`.

### Changed

- **SoftMaskRatio and Crossfade use the canonical 1-D binding names — contract, hand-written lowering and generic
  kernel alike (ROADMAP_V2 D2, P4).** **Breaking for anyone who binds these kernels' buffers by name:**
  - SoftMaskRatio: `x`/`y`/`count` → `in0`/`in1`/`length`;
  - Crossfade: `count` → `length` (`a`/`b` unchanged).

  The Swift API is unchanged, so source callers are not affected: `SoftMaskRatioRuntime.mask(x:y:count:…)`,
  `maskMSL(count:)` and `crossfadeMSL(count:)` keep their labels. AssistantApp, which reaches SoftMaskRatio only
  through the runtime, was checked. The rename made two things possible:
  - Crossfade gained a generic kernel (`CrossfadeKernel`), held to the family's own input-scaled contract on Metal
    and in executed C, with its pinned endpoints exact;
  - both families joined `ContractKernelAgreementTests`.

  The pointwise 1-D census is now 8 migrated, 3 exempt, none deferred.

### Removed

- **`QuantiseTransitionLowering.quantiseMSL(count:threadgroupSize:)` — the first hand-written lowering retired.**
  **Breaking, in three ways:** a public function is gone; the family's contract now names its input and extent
  `in0` / `length` instead of `x` / `count`; and `quantiseKernel()`, which has been public and **2-D**
  (`pointwise2D`, bound by `width` / `height`) since v1.0.0, is now 1-D and bound by `length` — a caller that
  dispatched it with `width` / `height` must bind `length` instead. No caller outside this repository was found.
  Nothing else is lost: a caller who tuned the threadgroup through `quantiseMSL(threadgroupSize:)` gets the same
  control from `SLMetalEmitter.emit(_:width:height:depth:threadgroupSize:)`. The hand-written kernel was
  the one with the signed-zero bug above, and it had been kept beside a generic kernel that was right, so the
  family carried two lowerings, one known wrong. `quantiseKernel()` is now the only lowering: 1-D, with
  `SL.clamp` (emitted as the explicit `fmin`/`fmax` composition, whose NaN and inverted-bound behaviour the
  stress-resume table pins) and `sl_round`. A duplicate generic kernel added during the migration work is folded
  into it. Every test that ran the hand-written kernel now runs the survivor, with no loss of coverage: its
  parity test ran the same 4,096 values as the generic one, the NaN/inverted-bound table keeps every row, and
  the source-contract check moved to the surviving kernel. The signed-zero test now asserts the `sl_round`
  spelling in the emitted source — so a regression to bare `round` fails without a GPU — and its fixture gained
  −0.2, a value that *rounds* to −0, where before it only touched −0 itself. `QuantiseTransition` joins
  `ContractKernelAgreementTests`.

### Fixed

- **A buffer named like a coordinate produced uncompilable source while emission reported success.** In 1-D the
  emitters synthesise `x` as the coordinate; a kernel with an input *buffer* called `x` got both declared in one
  scope, and Metal refused it at pipeline creation — "redefinition of 'x' with a different type". The emitters
  only checked body *locals* and *value* bindings against coordinate names, never buffers, so emission
  succeeded and an emit-only test passed on invalid output. `SLBackendABI.derive` — the single classification
  point for C, WGSL and CUDA — and the Metal emitter now refuse such a buffer with
  `coordinateNameCollision`, naming the buffer and saying to rename it. No existing kernel was affected: all
  1,547 prior tests passed with the refusal in place.
- **Every ABI error was reported as a texture problem.** C, WGSL and CUDA each caught any `SLBackendABI.ABIError`
  and rethrew "texture bindings are not supported", so an unsupported dimensionality already surfaced as a
  texture fault, sending an author looking for a texture they never declared. They now report the actual
  cause. Found while adding the collision error, which the old catch would have mislabelled the same way.

- **The README's stated version was stale through two releases, and nothing checked it.** It said 1.24.0 while
  `SLVersion` was 1.26.0. The family and tool counts around it were gated; the version was not. That falsified the
  manifesto's principle 9 ("a documented number is a tested number") in the act of writing it down.
  `GovernanceGateTests.readme_version_matches_version` now pins it to `SLVersion` (count-asserted, so rewording
  fails loudly), and `release.sh` bumps it beside the AGENTS.md line (dry-run verified).

### Release packaging

- **The workbench ships with the release.** `Tools/dist-sign-release.sh` now builds `semanticcompute-workbench`
  universal, Developer-ID signs and notarises it, holds it to the fail-closed and release-canary licence gates
  beside the other executables, and publishes `semanticcompute-workbench-macos-universal.tar.gz` (16 assets, in
  `SHA256SUMS.txt` and the post-publication byte check). Both gate scripts gained `--workbench`; the negative gate
  passes against a local commercial build (exit 3, names `SEMANTICCOMPUTE_LICENCE_KEY`). `install.sh` installs it
  when the release lists it, so installing an older release still works. macOS only: receipt signing uses
  CryptoKit, which Linux builds compile out. The signing and publishing path itself has not run; the next
  release is its first execution.
- **The installer pinned 1.24.0 through 1.25 and 1.26.** `Distribution/install.sh` downloads the release it names,
  and `sync-dist-metadata.sh` publishes it unchanged, but `release.sh` never bumped it. Publishing 1.26 would
  have shipped an installer that fetched 1.24. `release.sh` now bumps it (verified on a copy),
  `GovernanceGateTests.installer_version_matches_version` pins it to `SLVersion` (a planted stale pin fails), and
  it now says 1.26.0. The published installer still says 1.23.0, which matches the newest published release.
- **Release tooling follows the repositories to the `entertrainmentuk` organisation.** The repositories moved from
  the `entertrainment` user account; `4e95a18` updated the URLs but not the release paths. The release, collection
  and sync scripts, the installer, the MCPB manifest and the install instructions now name `entertrainmentuk`, and
  the sync script accepts a dist clone made before the move. The container image moves to
  `ghcr.io/entertrainmentuk/semanticcompute-mcp`, because tag CI running in an organisation repository cannot push
  to the user's namespace; the published 1.23.0 image stays where it is. The MCP Registry name
  (`io.github.entertrainment/semanticcompute`) and the SBOM PURL are published identities and are unchanged.

### Documentation

- **MANIFESTO.md (draft) and a rewritten ROADMAP_V2.md.** The manifesto writes down ten principles the codebase
  already enforces, each beside the incident that taught it, plus what SemanticCompute will not become.
  ROADMAP_V2 adds three things to the 2026-09-18 thesis. A status audit against `main` shows that
  floating-point diagnosis is built, while structural causes, the adapter protocol, "prove this port" and signed
  receipts are not, and CI is down at the account level. Six pre-v2 objectives for the 1.x line each have a test
  for done. Five v2.0 objectives are phrased as what a user can do. The document proposes that 2.0 means the
  evidence-layer product, and that the generic-IR migration is pre-v2 work; that, the SoftMaskRatio rename and
  the manifesto itself await Douglas's decision. ComplexPolar (all three ops) joins `ContractKernelAgreementTests` —
  its contract already used the canonical binding names — leaving SoftMaskRatio as the only unregistered
  generic kernel (objective P4).

## [1.26.0] — 2026-09-27

### Added

- **`Tools/release.sh` bumps the `AGENTS.md` released line in lock-step**, alongside `SLVersion`,
  `server.json`, the SBOM and the verification report. The 1.26.0 cut is why this exists: the gate added in
  this same release pins that sentence to `SLVersion`, so bumping the version broke it and the cut refused.
  The gate was right and the script was incomplete — a release that leaves a manual edit behind is a release
  that eventually ships with the sentence an agent reads first naming the wrong version. Second instance of
  this shape in two releases, after the verification report; both are now automatic and both verify the write
  landed rather than assuming it.

- **The contract/kernel extent reconciliation, and a gate so the drift cannot recur silently.**
  `LeakyReLUFamily.semanticContract` declared its extent as `count` while `LeakyReLUKernel` declared `length`
  — two descriptions of one family that disagreed, with nothing comparing them. The contract now says
  `length`, the name `SLBackendABI` owns and every emitter requires.
  **The mismatch predated the migration.** The contract already declared a `count` extent binding that
  `LeakyReLULowering.applyMSL` never binds, because that kernel bakes the element count into its source string
  instead. A contract describing bindings the lowering does not have is a contract nobody can rely on; the
  migration only made the existing disagreement visible.
  **This is not a rename campaign.** The catalogue has **fourteen** distinct 1-D extent names — `count`,
  `bins`, `numPairs`, `sampleCount` and the rest — because families name for their domain, and `bins` says
  more than `length`. Nothing here renames a family that stays on a hand-written lowering. Giving up the
  domain name is the cost a family pays *when it migrates*, and it is now stated in `AGENTS.md` alongside the
  other two migration renames.
  `ContractKernelAgreementTests` holds every migrated family's contract and generic kernel to each other:
  same binding names, canonical extent present, same form. Its first run found a second asymmetry —
  the kernel binds the coordinate `x`, which a contract correctly does not declare, because coordinates come
  from the dispatch grid rather than the argument list. The test now mirrors `SLBackendABI.derive`'s own rule
  instead of forcing the contract to describe a parameter that is never passed. Mutation-tested by reverting
  the extent to `count`, which fails both checks with the diagnostic naming the missing canonical extent.

- **LeakyReLU executed on three backends, and a portability defect that only execution could find.**
  The migrated family now runs, not merely emits: on **Metal** (GPU), on a **real WebGPU device** via
  `Tools/WebGPUParity/wgsl_run.py`, and as **C compiled by clang and executed**. All three match the CPU
  reference bit-exactly — pointwise with no accumulation, so exactness is claimed rather than a tolerance.
  These are firsts: no 1-D kernel had ever reached a device through the WGSL or C backends, because every
  emitter refused dimensionality 1 until the guard was lifted.
  **The defect.** The kernel indexed with `b.gid`. Metal declares a real `gid` parameter, so it passed Metal
  parity and every surface check — the emitted WGSL contained `@compute`, the extent and the loop. It then
  failed to compile on a device: *"no definition in scope for identifier: `gid`"*, because WGSL names the
  coordinate `x`. `b.x` is the canonical coordinate every emitter synthesises and the portable choice. Emitting
  source proves a guard is lifted; only running it proves the emission is correct, and that distinction was not
  academic here. The portable form is now pinned for the non-Metal emissions so the leakage cannot return
  silently on the backends that are hardest to execute locally.
  **CUDA is deliberately not claimed.** Executing the C exercises the exact expression lowering CUDA uses —
  `SLCUDAEmitter` reuses the C backend's arithmetic printer verbatim — which is rung 2 of `CUDA_RUNNER.md`'s
  ladder. Nothing here compiles with NVRTC or launches on a GPU, so rung 4 is untouched and no "CUDA executed"
  claim follows. Reaching it needs NVIDIA hardware this host does not have.

- **Comparison and logical operators in the kernel DSL**, and **LeakyReLU migrated to the generic IR** as the
  first family to take the route the 1-D lift opened.
  The DSL exposed `+ - * /` but nothing for `==`, `<`, `&&`. That was not merely missing sugar: `SL.binary`
  derives its result type from its OPERANDS, so `SL.binary(.equal, uintA, uintB)` built a comparison typed
  `uint`, which the legaliser correctly rejects. The only generic helper available produced an **illegal node**
  for every comparison, so each condition had to be hand-written as `.intrinsic(op, args:, type: .bool)`.
  A conditional is not exotic in a kernel, so its absence was a quiet tax on every family that might have used
  the generic IR. `SL.compare` fixes the result at `.bool` regardless of operand type, and each operator ships
  **three** overloads rather than two — `SLSymbolicExpr` refines `SLExprConvertible` and `SLExpr` conforms to
  both, so without the more specific `(SLSymbolicExpr, SLSymbolicExpr)` overload every symbolic comparison is
  ambiguous. That is the same latent-ambiguity shape the arithmetic operators were already anchored against.
  **The migration, and what it cost.** LeakyReLU was chosen because it is ordinary — pointwise1D, one writable
  output, dense Float, a four-line Metal body — so its cost is roughly the cost of the ~117 families that share
  that shape. Three renames, all small and all recurring: the extent becomes `length` (the generic 1-D ABI owns
  that name, while the family's contract still says `count`), the body local `x` must be renamed because the
  emitters synthesise `x` as the coordinate, and the ternary becomes an `ifElse` because the IR has no select.
  Reconciling the contract's extent name is the real work in a catalogue-wide migration; the kernel bodies are
  short.
  **What it gained.** The hand-written kernel bakes the element count into its source, so every distinct length
  is a distinct shader to compile; the IR version reads `length` as a binding, so one kernel serves every
  length — and it emits for portable C, WGSL and CUDA as well as Metal, which a Metal source string never
  could.
  The IR kernel lives **beside** the hand-written lowering rather than replacing it, which is what lets the
  tests hold both to the same CPU reference. Comparing the two lowerings only to each other would show that
  they agree, which is the failure this project has already been bitten by — a defect sitting identically in
  reference and backend while parity stayed green.

- **All four emitters now accept 1-D kernels**, opening the generic IR route to **134 of 227 form
  declarations** in the catalogue — pointwise1D 117, reduction 13, gather1D 2, scatter1D 2. Until now every
  emitter refused dimensionality 1 by an explicit guard, which is why 172 families hand-write Metal source
  strings and reach Metal only: the generic route was closed to them by construction, not by choice.
  Everything below the emitters already anticipated this. `SLBackendABI` names the 1-D extent (`length`) and
  coordinate (`x`), and `defaultThreadgroupSize` already had a `case 1` returning (256, 1, 1). Only the
  emitters refused.
  Per backend: **Metal** takes a scalar `gid` (there is no `uint1`, and `.x` on a scalar is invalid), bounds
  on `length`, and synthesises no `y`; **C** emits a single flat loop over `length` instead of nested ones;
  **WGSL** recovers `x` only and uses a (64, 1, 1) workgroup; **CUDA** omits the `y` prologue and bounds on
  `length`. `length` was prepended to Metal's `extentOrder`, which is slot-safe — a 2-D/3-D/4-D kernel never
  declares it, so the ordered pass skips it and every existing binding index is unchanged.
  Proven, not assumed: the IR-emitted 1-D Metal kernel for CSR reachability's relaxation pass agrees with the
  **CPU reference** element for element — the same reference the hand-written kernel is held to, rather than
  against the hand-written kernel itself, which would only show that two lowerings agree with each other.
  A 2-D control through the same builder and the same `forRange` isolates the change to the dimensionality
  guard rather than the IR, the builder or statement handling.
  **A separate limit remains and is now pinned where it lives:** C, WGSL and CUDA each emit exactly one
  writable output, a documented pre-existing rule ("a second output would silently vanish from the launch
  signature") that has nothing to do with dimensionality. Metal has no such limit and takes the two-output
  relax pass. Recorded so it is not mistaken for unfinished 1-D work.
  The test that asserted 1-D refusal is replaced rather than deleted, with strictly more coverage: a 1-D
  kernel emits when it declares `length`, and is refused with `missingExtentBinding("length")` when it does
  not — a diagnostic that tells an author what to add, where `unsupportedForm` only said the door was shut.
  That difference is the migration cost for a 1-D family, stated once.

### Fixed

- **`AGENTS.md` said the released line was 1.24.0 through two releases**, while `SLVersion`, the CHANGELOG's
  top heading and the latest tag all said 1.25.1. Corrected, and now gated: the sentence an agent reads first
  to learn what this repo *is* must name `SLVersion.string`.
  The gate is anchored to `SLVersion` rather than to `git describe` deliberately. A test that shells out for
  tags passes vacuously in any shallow or tagless checkout — CI clones, containers, archive exports — which
  is the failure this repo keeps rediscovering: a check that cannot apply, reported as an answer. `SLVersion`
  is in the package, always present, and `release.sh` moves it in lock-step with the tag it prints. Since the
  CHANGELOG top heading is already pinned to `SLVersion`, this closes a three-way chain:
  AGENTS.md ↔ SLVersion ↔ CHANGELOG.
  Worth noting what this says about the gates added a day earlier: they tied the family and tool counts in
  that same paragraph to their sources, and walked straight past the version in the sentence before them.
  Mutation-tested both ways — a wrong version, and a reword that stops the pattern matching.

## [1.25.1] — 2026-09-26

### Fixed

- **`Tools/release.sh` now regenerates `docs/verification-report.html` after the version bump.** The report
  embeds the version, and the suite asserts the committed artefact equals the generator's output — so
  bumping `SLVersion` made it stale *at the moment the suite checked it*. That is not hypothetical: it
  failed the real 1.25.0 cut on a one-line difference and needed a manual `SC_UPDATE_REPORT=1` pass
  mid-release, which is exactly the kind of step that gets skipped under time pressure and ships a report
  naming the previous version. The regeneration sits between the metadata bump and the suite, so the sync
  test still has something to check rather than being bypassed, and it **verifies the write landed** — a
  generator that silently produced nothing would otherwise leave the old version in place and fail the
  suite below with a confusing complaint about drift it had just been asked to fix.
  Proven against the failure it addresses: the report was set to a wrong version by hand, and the script
  repaired it before the suite, which then passed. The regenerated file came back byte-identical to the one
  v1.25.0 shipped, so the generator is deterministic and the step adds no churn to a clean tree.

## [1.25.0] — 2026-09-26

### Added

- **Gates for the three figures that drifted silently this week.** Every count a document states about the
  size of the substrate is now tied by test to the thing it describes: family counts in `AGENTS.md`,
  `README.md` and `MCP.md` against `KernelFamilyCatalogue.all.count`, and MCP tool counts against the tool
  list the server actually declares. These drifted three times in a week — `AGENTS.md` claimed 194 families
  against a catalogue of 199 and stayed wrong through two additions that widened the gap, a merge left the
  prose on one branch's count and the catalogue on another's, and the tool count sat at 20 through the
  release that made it 24. None of it conflicted, because git protects the pinned test count and merges
  prose cleanly. The counts are not decoration: `AGENTS.md` is what an agent reads to decide what this repo
  *is*, and a low count in `MCP.md` invites a consumer to rebuild something that already exists.
  Each check asserts **how many figures it found** as well as their values, because a regex that quietly
  stops matching after a reword would otherwise pass vacuously — the same defect the figures keep falling
  into. Mutation-tested all three ways: a wrong family count, a wrong tool count, and a reword that makes
  the pattern stop applying.
- **`Tools/release.sh` refuses to cut a release while `[Unreleased]` holds notes.** Its existing check
  compares the first *versioned* heading and skips `## [Unreleased]` entirely, so it passed with release
  notes stranded above it — and it did: v1.24.0 was cut with eleven families and a bug fix sitting in
  `[Unreleased]`, and tagging would have shipped every one of them undocumented. `GovernanceGateTests` did
  not catch it either; it enforces at most one `[Unreleased]` heading and strictly descending versions,
  neither of which fires on this shape. A release whose notes do not describe its own tree is the defect the
  CHANGELOG exists to prevent, told by the CHANGELOG itself.
- **The reconciliation lane's MCP reachability is pinned**, so a family added for a consumer that speaks only
  MCP cannot again be declared done while unreachable. Deliberately a named list rather than a blanket rule:
  most families legitimately have no tool, and requiring one for all of them would be a worse answer than
  naming the lane that needs it. It checks both halves — a tool declared without a handler would be listed
  and then refuse.

- **The reconciliation families are callable over MCP.** `sc_similarity_join_filter`, `sc_token_diff` and
  `sc_csr_reachability` expose the three families added for the MacResilience lane, plus
  `sc_reconciliation_lane`, which composes them as one bounded operation. MCP surface 20 → 24 tools.
  This closes a gap between two things that had quietly come apart: the three families passed every
  checkpoint in the project's bar — CPU reference, contract, legality, lowering, parity, catalogue — and
  were still **unreachable** by a consumer that speaks only MCP, because none of the bar's checkpoints is
  "callable across the process boundary". Merged source is not a callable capability, and the package
  tests could not see it, since they import the library the tools were missing from.
  The composite is the part that matters for safety rather than convenience. Four of the lane's stages
  carry an abstention status, so a host wiring three separate tools has to get every status check right to
  stay safe; here the substrate owns the composition. A pair reaches `candidates` only if EVERY stage
  returned valid, and anything that abstained is counted in `omitted` by reason and carries no numbers at
  all — so a caller cannot rank on a value that was never measured. Over-generation is spent exactly once,
  in the exact verifier, which is asserted rather than tolerated.
  Verified across the real process boundary by `Tools/test-mcp-reconciliation-tools.py`, which drives the
  binary over JSON-RPC and pins the two properties a consumer handshake should probe: a `bandExceeded` pair
  reports the sentinel and never 0 (which this family documents as *identical*), and a **reversed dependency
  graph returns status `valid` with a plausible closure to a different question** — forward reaches 3, reversed
  reaches 1, and the differing counts are the only signal. Reported by the MacResilience session.

## [1.24.0] — 2026-09-26

### Security

- **v1.23.0's MCP server served its catalogue, zoo, build identity and prompts without a licence.** Its `tools/call`
  checked out an entitlement, but `resources/read` (`semanticcompute://families`, `…/zoo`, `…/version`) and
  `prompts/get` did not. This was proven by running the exact published bytes, checksum-verified against the release's
  own `SHA256SUMS.txt`, with no key: every MCP binary (macOS universal, Linux x86-64 and AArch64, the `.mcpb`) and the
  `ghcr.io/entertrainment/semanticcompute-mcp:1.23.0` image on both architectures served the family catalogue
  (165 KB), the zoo, the build identity and the prompt bodies. The same run showed the v1.23.0 `semanticcompute-parity`
  (exit 3) and `semanticcompute-live` (HTTP 402) refusing on every platform. The four MCP release assets were
  withdrawn from the public v1.23.0 release, whose notes now say why; the container image is superseded by this
  release's. The gate itself is fixed below (Added).
- **Nothing else executable is public.** An audit of every public surface of the account found only documentation,
  evidence, notices, SBOMs and checksums besides v1.23.0's release assets. Checked: all three public repositories'
  entire histories (no archives or binaries ever committed, and no SemanticCompute source), every dist release, the
  anonymous container registry (only `semanticcompute-mcp`, and only for v1.23.0), gists (none) and Actions artifacts
  (expired Pages deployments only). The source repository is private.

### Added

- **The licence gate now covers every shipped executable and every content-serving MCP method.** Two holes closed:
  the MCP served `resources/read` (`semanticcompute://families`, `…/zoo`, `…/version`) and `prompts/get` for free
  while `tools/call` was gated — the catalogue is the same product either way — and `semanticcompute-metrics-monitor`
  had no checkout at all, having been added after the gate was written. Discovery (`initialize`, `ping`, the `*/list`
  methods) stays deliberately open: a client must be able to see what exists before it can buy a key. The monitor
  checks out before AppKit starts, so a refusal is stderr + exit 3 like the other executables rather than a
  half-launched menu-bar item. `GovernanceGateTests` now holds every `.executableTarget` to the rule — depend on
  `SemanticComputeLicence` and call `SCDistributionLicence.checkout` — because this failed by ADDITION both times,
  not by edit; the gate was mutation-tested (removing the monitor's call site fails it).
  `Tools/test-distribution-licence-gate.py` gains `--metrics` and now asserts the resource and prompt refusals
  alongside the tool-call one, and that `resources/list` still answers. All of this is inert in a source build
  (`#if SC_COMMERCIAL_DISTRIBUTION`), so local development and our own builds are unaffected.
- **The Live container image is licensed by default.** `Integrations/SemanticComputeLive/Dockerfile` built
  `semanticcompute-live` with no `-DSC_COMMERCIAL_DISTRIBUTION`, so the build `LIVE_VERIFICATION.md` documents
  produced a verification server that ran for free — unlike the published MCP image, which has always set the
  flag. No such image is pushed to any registry, so nothing shipped unlicensed. The gate is now on unless it is
  asked off (`--build-arg SC_LICENCE_GATE=off`, for an internal deployment that must never be distributed), and
  the image records which it is in a `uk.co.entertrainment.semanticcompute.licence-gate` label.

- **Per-frame validity for `BandedDTW`** (`distances(… queryValid:templateValid:)`, `distancesMSL(… validity:)`), the
  Perception-Action Trainer's open request. An invalid frame is REMOVED from its sequence: no cost, not an alignment
  target, not counted in the normalising length — so one refused frame (NaN from the masked derivative or gap fill)
  no longer makes the whole distance NaN, and zero-filling, which would change the curve DTW compares, is not needed.
  A sequence with no valid frame returns NaN. Passing no mask leaves the arithmetic, and its bit-exactness,
  unchanged (pinned by test). Tier A (120 programs) and a new tier B adapter are clean in full mode.
- **Input-scaled contracts for four more families**, each K measured with `StressMeasureTests` over the full ladder:
  RBF interpolation (K = 4 on the terms' L1 norm, worst 4.5% of the bound), spectral peak picking (K = 512 on the
  spectrum's magnitude, 25%), symmetric 3×3 eigenvalues (K = 32 on the matrix norm, 25%) and spectral flatness
  (K = 16 on max|log(m + eps)|, 13%). Each replaces a fixed bar that the stress ladder broke: an eigenvalue that
  cancels to zero beside entries of 1e8 carries a norm-sized error, and flatness is exp of a mean of logs, so its
  relative error is set by the size of those logs, not of the magnitudes.
- **A stated trig-argument domain for the moiré grating** (`maxTrigArgument` 1e5, `maxOffsetAndPhase(…)`). Metal's
  and libm's `sin`/`cos` agree to 2⁻²³ up to about 1e5 and then part company in argument reduction; hazard offsets
  drove the argument to 1e37 and read 0.58 against 0.34 on a [0, 1] luminance. The stimulus this family generates
  runs a few cycles per degree, so the domain is where it lives; its adapter now saturates into it.
- **`SLGPURunner.runSingleDispatchUInt32(program:inputs:constants:outputs:)`**, the public exact-integer dispatch:
  named UInt32 inputs, constants and outputs with no lossy trip through the Float runner, `nil` when Metal or setup
  is unavailable so a consumer can fall back to its CPU reference (`STRUCTURED_DATA.md`, "Consumer runtime
  bridge"). Committed on 2026-09-13 on a side branch (`codex/cborld-1.22.0`, `ea0b3d9`) that never reached `main`,
  although the CBOR-LD adapter (`CBORLDSemanticComputeProvider`) calls it in four places; integrated here with its
  test.
- **Five families for motion analysis** (catalogue 194 → 199), built from the gaps the Perception-Action Trainer's
  upgrade study found (`SEMANTICCOMPUTE_UPGRADESPAT.md` in the app). Each has a CPU reference, a semantic contract, an
  MSL lowering and a bit-exact parity contract that its GPU test holds, plus catalogue, usage-guide, symbol-index,
  compile-all, tier A and tier B entries; every one is clean in tiers A (full ladder), B (quick and full) and D.
  - **Banded dynamic time warping** (`BandedDTW`): DTW distance for every (query, template) pair of multichannel
    sequences, one thread per pair, Sakoe–Chiba band, Euclidean or squared frame costs (stated as different
    metrics), length-normalised to match the app's `MovementDTW`, which a verbatim transcription pins. min propagates
    NaN, so a missing frame gives NaN wherever it is; the NaN-skipping min first used made it +∞ mid-sequence and NaN
    in the last frame.
  - **2-D Procrustes alignment** (`Procrustes2D`): weighted similarity alignment of keypoint sets (no reflection),
    returning the rotation-scale as a complex multiplier so the device work has no atan2, plus translation and RMS
    residual; NaN when nothing, or a single location, was observed.
  - **Masked Savitzky–Golay** (`MaskedSavitzkyGolay`): each window is fitted to its valid samples only, with
    Savitzky–Golay's window placement; too few valid samples gives NaN. On the app's 3-frame dropout the held-position
    derivative shows a fake peak, and this gives the true speed at every observed frame.
  - **Parabolic peak refinement** (`ParabolicPeak`): the linear-domain three-point vertex, applied only at a genuine
    local maximum; it separates kinetic-chain peaks 0.6 frames apart that argmax ties.
  - **Masked gap fill** (`GapFill`): interior linear interpolation up to `maxGap`; leading, trailing and longer gaps
    stay NaN.
  - **The trainer's filed contract** (`CONSUMER_FEEDBACK_INBOX.md`, resolved): every vector it filed is a test
    (`PerceptionActionFiledVectorTests`). Masked Savitzky–Golay gained `minValid`, `insideSupportOnly` and `widenBy`
    for its two measured findings: the default rule extrapolates past the last observed sample (8 % / 22 % / 66 % RMS
    one, two, three samples out), and refusing a window a dropout left sparse on a peak read it 67 % low where one step
    wider read 8 % low on a σ = 2-frame bell. The defaults keep the original rule; `minValid: p + 2,
    insideSupportOnly: true, widenBy: 1` is the trainer's, which a transcription of its `maskedHalfWindow` pins
    position for position, bit-exact on the GPU and in tiers A and B (full). `GapFillReference.fractions` gives
    each track's observed and bridged shares.
- **Input-scaled parity contracts.** `SLParityContract.inputScaled(_:k:inputScale:relative:because:)` states an absolute
  bound of K · 2⁻²³ times a measure of the inputs, and `SLParityContract.finiteScale(_:)` gives the usual measure. It is
  for kernels whose coefficients or sample positions come from Metal's `cos`/`sin`, which differ from libm by at most
  2⁻²³ in absolute terms (measured over [0, 1e5]): their error is set by the size of what was summed, so a cancelling
  sum of large inputs is a small result carrying an input-sized error that no fixed bar states truthfully. Five
  families gain `parityContract(inputScale:…)`, each K derived from the family's error model and checked against
  measurement (`StressMeasureTests`, full ladder, every hazard): polar resample, K = 6·maxRadius + 2·max(width, height)
  + 3, worst 32% of the bound used; the polyphase resampler, K = 5·(2·halfTaps + 1), 1%; the batched DTFT, K = 4 on the
  taps' L1 norm, 7%; Crossfade, K = 4, 25%; the orthonormal DCT-II, K = 4 on the largest frame's L1 norm, 3%
  (`DCT2Family.inputScale(input:frames:length:)`). Their existing `parityContract()` bars are unchanged; the DCT-II had
  none, and its MFCC GPU test now uses this one in place of a fixed 1e-2 / 1e-3.
- **Stated input domains** for three families whose disagreement outside them is not a defect. Complex onset
  (`maxComponentMagnitude`, 1e19): beyond it a bin's magnitude overflows, and whether im − mag·sin(target) is
  ∞ − ∞ or ∞ + ∞ turns on the sign of sin(π), because libm's atan2 returns π just below true π and Metal's just
  above. The PLL tracker (`maxSampleMagnitude`, loop gain |y|·(|kp| + |ki|·dt)·dt ≤ 0.1, measured): at 0.25, 256-frame
  runs drifted 0.02 apart, and at |y| ≈ 5e8 the loop is chaotic. The PLL also gains a `parityContract()`, 2e-3 absolute
  or 1e-2 relative, which its tests already used. The harmonic-frequency EKF (`maxLogMagnitudeStep`, 1 neper per
  frame, measured at log-levels −12 to +6): where the amplitude is small each step is about a·(1 + y) for
  log-innovation y, so a drop near 1 neper takes it to within rounding of zero, where the Jacobian's sign is a
  knife-edge. The reference alone, with its `logf` moved one ULP, leaves the bar on the same inputs the GPU does; at
  4 nepers quiet partials fail outright. It gains a `parityContract()` with the 2e-3 / 2e-2 bar its test already used.
- **Seven consumer-inbox families** (catalogue 188 → 195, then 194 after the duplicate removed below), committed after
  the 1.23.0 tag as `0625401`, so they are not in the 1.23.0 release: windowed argmax around predicted
  positions (value + stable lowest-index tie), perfusion residue recovery (shared truncated-SVD pseudo-inverse × voxel
  time-activity curves), labelwise integer quantile (range-clipped median / percentile), the radiomics GLRLM, GLSZM and
  NGTDM matrices, and embedding retrieval (mean pool, cosine scores, stable top-k). Each has a CPU reference, a
  semantic contract, Metal lowerings, catalogue, usage-guide and symbol-index entries, detector signatures, and
  CPU/Metal parity tests (`OutstandingFamilyTests`).
- **Tier B parity-stress adapters for the families tier D listed as lacking one**, in five batches: pointwise,
  normalisation and interpolation; stencils and PDE steps; morphology and sampling; signal; linear algebra,
  reductions and the structured-data primitives; then the structured inputs and multi-buffer passes. Every family
  with a GPU lowering now has one (437 adapters in all) except the CBOR-LD document plan, whose key-rewrite kernel has no
  stage-level CPU reference to compare against (writing one from the kernel would agree by construction). Each
  adapter mirrors the family's own parity test and holds the family to its stated claim. Multi-pass families (the
  EDTs, the nearest-feature transform, CLAHE, labelwise scatter, the 1D FFT's bit-reversal and butterfly passes) run
  as chained GPU passes (`StressStage`, which can carry several in-place buffers) against the full reference. The
  four host-side designers and solvers (linear assignment, and the Remez, windowed-sinc and root-raised-cosine
  designers) have no lowering by design; tier D now reports them as host-only, not as uncovered.
- **Stress-lab mechanics:** `SC_STRESS_PROFILE=exact` holds every tier B adapter to bit-exactness instead of its
  stated claim (a probe for tightening a claim, never a gate); integer outputs are compared as integers, so a
  mismatch is critical rather than read as a subnormal float and filed as FTZ; and tier D's coverage rule no longer
  accepts any prefix. `Window` had been "covering" windowed argmax and windowed-sinc design, `Transpose` transposed
  Conv3D, and `FFT3D` the 1D FFT; all four now have adapters or a stated reason. Tier D distinguishes host-only
  families (no lowering) and deferred adapters (a stated reason) from uncovered ones. A pass's output can be seeded
  from the adapter's data (in-place kernels), and a chained pass can carry several buffers from the one before. The
  distance-transform and nearest-feature-transform references are brute force, O(w·h·(w + h)), so their full-mode
  shapes above 512 × 512 run at 513 × 511: at 1025 × 1025 each adapter took over 45 minutes, and the squared distances
  stay exact integers far below 2²⁴ at either size.
- **GPU lowerings for spectral shaping and the square-root covariance update**, each with a semantic contract, a
  bit-exact parity claim, catalogue and symbol-index entries, a tier A registration and a tier B adapter.
  `SpectralShapeLowering.applyGainMSL` is the per-bin gain pass the FFT family already carried as
  `FFTLowering.spectralGainMSL` (which, with `FFTFamily.spectralGainContract`, now forwards to it, so existing
  callers are untouched). `SquareRootCovarianceLowering.rankOneUpdateMSL(stateDimension:trackCount:downdate:)` runs
  one track's rank-1 Cholesky update or downdate per thread, the reference's loop step for step with
  `precise::sqrt`, and writes NaN where the reference returns nil (a downdate that would make the covariance
  indefinite). Both are bit-exact against their references outside the subnormal regime (tier B at `.exact`;
  `SquareRootCovarianceGPUTests`, `SpectralShapeGPUTests`).
- `PhaseCorrelationReference.crossPower(_:_:epsilon:)` / `crossPowerBin`, `AnalyticSignalReference.spectrumMask`,
  and `ParticleResamplingReference.normalise(_:)` / `cumulativeDistribution(normalised:)`: the per-bin and
  cumulative steps the GPU lowerings perform, factored out of the references (which now call them, bit-identically),
  so kernels are checked against the reference and not a test-local copy.
- **Eight families for the ocular spatial interaction roadmap** (catalogue 199 → 207), decided in
  `OCULAR_SPATIAL_AGENT_NOTE.md` from the AssistantApp roadmap, its review and the review's CPU geometry kit. Each has a
  CPU reference, a semantic contract, an MSL lowering, a bit-exact parity contract its GPU test holds, catalogue,
  usage-guide and symbol-index entries, a compile-sweep entry and tier A and tier B stress coverage
  (`OcularSpatialFamiliesTests`, 51 tests). Where the kit has the semantics, its algorithms are transcribed in Double
  as the oracle — an independent implementation, not SemanticCompute certifying itself.
  - **Irregular-timestamp alignment** (`TimestampAlign`): a stream's value at arbitrary query times — linear (bounded
    bracket), nearest (bounded distance, earlier on ties) or previous (the latest sample at or before the query). It
    never extrapolates, and `compact` drops masked, non-finite and non-increasing samples, counting each reason, so a
    missing timestamp is never read as time zero (the review found `CameraFrame` doing exactly that).
  - **Ray–plane intersection** (`RayPlane`): plane UV, distance and incidence cosine for rays × planes, with the kit's
    rejections in the kit's order — origin behind, grazing (tested before direction), pointing away, non-finite —
    and UV never clamped. A plane's basis is validated on the host, never silently normalised.
  - **Hysteresis event gate** (`HysteresisEvent`): entry/exit thresholds, minimum hold counts on both edges, NaN for
    unobserved samples and a state that survives short gaps and resets after long ones — for pinch, fixation (on a
    masked Savitzky–Golay speed), dwell and blink gates. Candidates × series in one dispatch, for threshold sweeps.
  - **Projected box bounds** (`ProjectedBounds`): the screen rectangle of boxes under a perspective or off-axis view,
    with corners behind the near plane clipped in clip space rather than divided through — the case where MatMul, a
    divide and BoundsReduce produce a rectangle on the wrong side of the screen.
  - **Ray picking with a depth stack** (`RayPick`): every pickable oriented box a ray passes through, sorted by entry
    with stable ties, decorative geometry excluded; the slab test handles an axis-parallel ray on a face without the
    textbook 0/0. Triangle meshes are left to the renderer's own hit test for now.
  - **Ray closest approach** (`RayClosestApproach`): rays, not lines — diverging and parallel are answers, not points
    behind the head (the review's defect in `VergenceEstimator`) — with the denominator from the cross product, where
    Float's 1 − (a·b)² cancels at distance (measured over 50 targets at 5–8 m: more than 20× worse).
  - **3-D Procrustes** (`Procrustes3D`): rigid or similarity alignment of weighted 3-D point sets via QCP (Newton on
    Horn's characteristic polynomial, eigenvector from an adjugate column), chosen over power iteration, which
    converges at ≈ 0.99 per step on nearly collinear sets and returns an unconverged rotation unflagged. Collinear
    sets and non-unique optima return NaN; the quaternion is canonical.
  - **Skeleton geometry features** (`SkeletonFeatures`): bone lengths, joint-angle cosines and reference-normalised
    distances over a declared topology, measured after an affine that undoes crop, rotation and mirror — never in
    normalised units across axes; missing joints poison only their own features. `SkeletonTopology.hand21` is a
    preset whose palm scale is a convention to validate.

  Deferred by design, as the note says: rotation composition with a declared Euler order (blocked on an empirical
  head sweep, not on compute), gaze-uncertainty target scoring (dense layouts only), sRGB contrast measurement (M4C)
  and Bloch vectors (only with the optional quantum adapter).

- **CSR multi-source reachability (hop-distance dependency closure)** — answers "if I take this,
  what else must come with it?": the dependency closure a transplant has to carry to compile, and the blast
  radius of a change. One relaxation pass per dispatch, one thread per node, PULL along predecessor rows, so
  the pass needs no atomics and has no write race. It returns hop DISTANCE and deliberately NO predecessor
  tree — distance is order-independent, so CPU and Metal agree exactly, whereas "which predecessor was the
  parent" is a race between equal-level nodes and any parity claim over it would be a claim about thread
  scheduling. Multi-source means the whole seed set is one frontier: a node's distance is its hop count from
  the nearest seed, not from the first one found. Rows list PREDECESSORS and the bindings are named for it,
  because a reversed graph is otherwise silently wrong — it returns a well-formed answer to a different
  question. Beyond `maxLevels` it reports `levelCapExceeded` rather than presenting a partial closure as a
  complete one. Parallel within a pass, sequential across passes, and the split is stated rather than
  implied. Verified against an independent queue-BFS oracle over 300 randomised directed graphs (cycles,
  self-loops and duplicate edges included), plus exact CPU↔Metal parity on a pass that does real work.

- **Batched bounded token diff (indel / LCS edit evidence)** — tells "the same declaration, lightly edited"
  from "a different declaration", across many pairs at once, over interned UInt32 token IDs rather than
  source text. One thread per pair: trim the common prefix and suffix, then a banded indel DP over the
  differing cores. The metric is INDEL, not Levenshtein — a substitution reads as delete+insert, which is
  what makes `insertions`/`deletions` exact hunk evidence rather than a distance nobody can act on. Not
  interchangeable with banded DTW, which warps time and reuses elements; reconciliation consumes each token
  once. Beyond the caller's band it reports `bandExceeded` and emits NO distance — returning the band as
  though it were the answer would rank a rewritten declaration alongside a lightly edited one, which is the
  judgement the evidence exists to make. Verified against an independent full-DP LCS oracle over 200
  randomised pairs, plus exact CPU↔Metal parity. Requested by MacResilience, whose reconciliation is strong
  on exact identity and exact structure and weak the moment a declaration is partly rewritten.
- **Exact thresholded set-similarity join filter** — the arithmetic core of a prefix-filtered similarity
  join, for consumers that must find WHICH pairs across a corpus meet an overlap threshold rather than score
  pairs they already hold. Emits each set's prefix length and its admissible partner-size window; the host
  builds the inverted index from them and `Batched variable-span sorted-set overlap` verifies the survivors.
  The filter is exact — it never discards a qualifying pair, proven by an exhaustive test over 1,770 pairs at
  four thresholds — and over-generates, which is the safe direction for a review queue. Thresholds are
  rational `p/q` compared as `i·q >= u·p` in UInt64: a binary64 Jaccard rounds either way at the boundary and
  the pair it drops is silently absent rather than visibly rejected. Requested by MacResilience, whose
  semantic matrix groups only exact semantic identities and exact structural fingerprints today, so a moved
  or renamed declaration whose fingerprint changed is invisible to it.

### Removed

- **The catalogue entry "YCbCr→RGB→luminance conversion"**, a duplicate present since 1.0.0 with no code of its own.
  Its symbol-index entry pointed at `DICOMValue`, the DICOM value transforms' reference type, so the index credited
  DICOM's `rescale` / `windowLevel` / `applyVOILUT` to colour conversion and left the DICOM family with "no CPU
  reference". The working implementation is, and was, "Colour conversion (planar YCbCr → RGB + recomputed luma)"
  (`ColorConversion*`), which inherits the removed entry's search keywords so the old wording still finds it. DICOM
  value transforms now own `DICOMValueReference`. Catalogue 195 → 194; README, landing page, AGENTS, CONTINUATION and
  MCP.md counts updated.

### Fixed

- **The container smoke tests asserted `serverInfo.version == '1.23.0'`**, in both the CI candidate job and the tag
  workflow that publishes the image. On the v1.24.0 tag the publishing workflow would have failed that assertion and
  never pushed a licensed image, leaving only the withdrawn one. Both now read the expected version from
  `SLVersion.swift` in the same checkout, as the family count already did.
- **The Linux executables need libcurl 4, and nothing said so.** They link the Swift runtime statically but load
  `libcurl.so.4` at start-up, so on a minimal system every one fails with a bare loader error — found while testing
  the v1.23.0 archives in a plain `ubuntu:24.04` container. `install.sh` now checks before downloading and says what
  to install, and the release notes, quickstart, README and landing page state the requirement.
- **The landing page credited the `2b63e64` CUDA run to an RTX 4070 Ti SUPER.** It ran on an RTX 5880 Ada; the page
  now says so, with the whole-suite and zoo results from the same machine. Its test count and the kind-bar caption
  ("the 1.23.0 catalogue", for bars pinned to the current one) are corrected too.
- **`Tools/sync-dist-metadata.sh` always published the 1.23.0 release notes.** It now copies the notes for the
  version `SLVersion` declares and refuses if that file is missing.

- **Seven families used Metal's default `sqrt`, `log`, `exp`, `acos`, `cos`, `sin` or `tanh` where their references
  use libm's.** The default builtins are not correctly rounded (`sqrt` differs on 28% of inputs), and the 2026-09-19
  full run measured the result: 79 stress cases in five families broke their stated bars purely because of the root.
  Spring-electrical layout, level-set reinitialisation, batched QR least squares, batched SPD solve and RBF now use
  `precise::sqrt` (the RBF kernel shapes' `exp`/`log` too), and all five are clean in full mode with no bar widened.
  Peak picking, symmetric 3×3 eigenvalues, spectral flatness and the moiré grating also moved to `precise::`, which
  narrowed but did not close their gaps — those are the measured contracts and the domain above.
- **The stress lab called a documented GPU behaviour an unexplained divergence.** Apple's `fmin`/`fmax` compare
  flushed values but return the UNFLUSHED operand, so the GPU hands back 1e-45 where the reference holds 0 although
  flushing changes nothing on the CPU — which the regime check, requiring the reference to change, could not
  explain (leaky ReLU, minimum projection, 1D/3D erosion). Tier B now files those as
  `parity.denormalFlush.subnormalOperand`, but only when EVERY difference disappears once subnormals and the sign of
  zero are set aside on both sides; a subnormal against a normal still fails it.
- **Windowed argmax returned NaN when the first sample in its window was NaN, and skipped NaN anywhere else.**
  Reference and kernel both seeded the running maximum from the window's first sample and compared with `>`, and no
  comparison against a NaN succeeds: [NaN, 1, 5, 2] gave (NaN, 0) and [1, NaN, 5, 2] gave (5, 2). Parity stayed
  green because both sides were wrong alike; the Perception-Action Trainer found it by chaining the masked derivative
  (NaN = refused) into it, where a joint entering the frame late lost the strike's peak. Both now skip NaN wherever it
  sits and keep the first maximum; an all-NaN window returns (NaN, target). The repro and the chain are tests that
  fail on the old source, and a stress adapter puts NaN in every window's first slot. The other searches seeded from
  a first sample were audited; none has the same dependence.
- **`FamilySymbolIndex` was blind to references and lowerings declared on shared types.** Eight catalogued
  families showed "no CPU reference": Pointwise, PointwiseBinary, PointwiseUnary, Lerp, Stencil, Reduction,
  Gather/Scatter and registration metrics. The first seven keep their references in `CPUReferenceExecution`'s nested
  enums, or in extensions of them. Lerp, PointwiseBinary and PointwiseUnary also showed "no lowering", because their
  kernels are extensions of the shared `Pointwise{1,2,3}DLowering`. The scanner now attributes a nested reference enum
  to its own name, and an extension written in another family's `<P>Family.swift` to that family, keeping
  fully-qualified selectors. The plain Pointwise family correspondingly stops claiming the unary, binary and lerp
  kernels. Registration metrics links its real reference type, `RegistrationMetricReference`; DICOM value
  transforms link `DICOMValueReference` (see Removed).
- **Catalogue contract flags matched the code in only 191 of 195 families.** Spatial grid has a contract but was
  marked `hasContract: false`. Spectral shaping and the square-root covariance update were marked `true` with no
  contract or lowering in the source; both are now `false` until they have one.
- **Tier A of the stress lab never swept 31 lowerings** (tier D's `sweep.notCovered`): FDN reverb, the structured-data
  and byte primitives, CBOR-LD / CDDL, graph CSR, embedding retrieval, windowed argmax, perfusion, labelwise quantile
  and the three radiomics matrices. All are registered; each compiles clean across the full shape ladder.

Defects found by the 2026-09-18 full stress campaign (seed `0x5EED5CADE0000001`, commit `0625401`); every regression
test below was run against the pre-fix source and failed there unless noted.

- **MatMul (naive and threadgroup-tiled) fused its dot product.** `acc += a * b` is one expression, which Metal
  contracts into fma even under `mathMode = .safe`. Beyond up to 1 ULP per term, near ±FLT_MAX a fused product never
  rounds to ∞, so the reference's `∞ − ∞ = NaN` came back ±∞ (43 tier-B criticals). Each product is now its own
  statement; both kernels are bit-exact against the reference, and the family's header and tiled-kernel doc no longer
  claim an exactness the kernels lacked. `MatMulAndAffineContractionTests`; the existing parity tests now assert `.exact`.
- **`Pointwise1DLowering.unaryAffineMSL` fused `x * gain + bias`** (the 2D/3D kernels were already split). At
  x = −FLT_MIN, gain = bias = FLT_MIN the exact fma fell below FLT_MIN and was flushed to 0; the reference returns
  FLT_MIN (2 criticals, plus 1-ULP drift on ordinary data).
- **`Sobel2D.magnitude` fused `c + 2·f` and `gx² + gy²`**, hiding the reference's overflow: NaN on the CPU, ∞ on the
  GPU near ±FLT_MAX (22 criticals). Every product is now its own statement; the parity contract's stated residual is
  now only the `sqrt` rounding. `SobelMagnitudeContractionTests` (pins the NaN/∞ class of every pixel).
- **`NLMSLowering.filterMSL` could not create a pipeline above ~65k taps** — the private `float w[filterLength]`
  exceeded the GPU stack (tier A, 2 criticals at 65,537 and 1,048,577). Filters longer than
  `NLMSLowering.maxPrivateFilterLength` (4,096) now keep their weights in a device scratch buffer (`wScratch`, size
  `scratchCount(numChannels:filterLength:)`, contents ignored). Shorter filters are unchanged, binding table included,
  and the two paths are bit-identical over the taps a signal reaches. `NLMSLongFilterTests` (pre-fix evidence: the tier
  A report and a pipeline-creation bisection; the tests call the new API, so they cannot compile against the old one).
- **The generic IR→Metal emitter contracted multiplies and let NaN vanish through `sin`/`cos`** (tier C: 4 exact-profile
  1-ULP divergences from C, 2 NaN-versus-0). Every emitted kernel now carries a small prelude: `sl_mul` (a templated
  multiply that Metal cannot contract with a surrounding add) and `sl_sin`/`sl_cos` (NaN for non-finite input,
  bit-identical to the builtins otherwise). `GenericEmitterSemanticPinsTests` (pre-fix evidence: the tier C report).
- **The optimiser folded transcendentals with the host's libm**, so `sin(0.1)` optimised to a literal one ULP from what
  Metal computes and the original and optimised kernels disagreed (tier C, 1 critical). `sin`, `cos`, `sqrt`, `exp`,
  `log`, `atan2` and `pow` are no longer folded; exact operations still are.

Defects found by the 2026-09-18 coverage batches (same seed); criticals are tier B at quick size, before → after.

- **Metal contracted `a * b + c` in every hand-written kernel.** `mathMode = .safe` does not stop contraction within
  an expression, so kernels written to mirror an unfused reference op for op did not. Every Metal source the library
  generates now opens with `#pragma METAL fp contract(off)` (43 preamble sites in 20 files, plus the builder and the
  emitter), and `KernelCompileAllTests` fails a lowering without it. Measured at the runtime's settings (MSL 3.1,
  `.safe`): 5,899 of 65,536 random `a * b + c` differed from the unfused result before, 0 after. `BACKENDS.md`'s
  2026-09-10 note that the pragma "is not honoured" had tested `fp_contract(off)`, an underscore spelling Metal
  ignores. With no change to their arithmetic, ROI-Align 3D (25 → 0), oblique ray-cast (238 → 0), Resample1D
  (16 → 0), ResampleAffine (41 → 0) and Conv3D (5 → 0) came clean, and the exact probe found them, and geodesic
  distance, bit-exact outside the subnormal regime. Their stated claims are not tightened here.
- **Metal's default builtins are wrong at the edges, and seven kernels reached an edge.** `atan2` returns NaN for
  (±0, ±0) and (±∞, ±∞) — a digitally silent STFT bin or a zero IQ sample is exactly (0, 0); `tanh` returns NaN
  for x ≥ 44.5; `sin` and `cos` return 0 for NaN, ±∞ and large finite arguments (departing from libm from
  |x| ≈ 6.6e6). The `precise::` builtins are IEEE there, and these kernels now use them: complex-domain onset
  (49 → 4; the four need ±∞ spectra and the known ±π-row difference), the FM discriminator (39 → 0; its header had
  claimed `atan2(0,0)` was "platform-consistent 0"), Kuramoto (37 → 0), the PLL tracker (53 → 17, see decisions)
  and the ESN reservoir (88 → 0).
- **Kernels that claimed or needed a correctly rounded root used Metal's `sqrt`**, which is not correctly rounded
  (28% of random inputs; `precise::sqrt` is). Symmetric 2×2 eigenvalues now uses `precise::sqrt`; its header no longer
  credits `mathMode = .safe` with preventing contraction, and its test asserts the `.exact` its title always
  claimed (the exact probe finds only subnormal inputs differing). Optical flow uses the same closed form, whose λ₂
  decides validity (8 warnings → 0), and mesh decimation normalises face normals with it (3 → 0, 15 warnings → 0).
- **Nine references used Swift's `Float.pi`, rounded toward zero, against kernels using the nearest π** (`M_PI_F` or a
  decimal literal), so every trig argument ran one ULP apart: the polyphase resampler (20 → 11; the rest is the
  window's `0.5 + 0.5·cos` cancelling at its edge), the RBJ biquad designer, the constant-Q Hann window, the onset
  and phase-unwrap `princarg`, the MFCC DCT, 3×3 eigenvalues, the window generator, and the PLL's wrap (53 → 21 → 17
  with the builtins above). Host-only designers (Remez, Kaiser length, diffuse coherence) and host-computed twiddle and
  coefficient tables keep `Float.pi`: nothing on the device disagrees with them. `windowSumFactorisesAcrossAxes` moved
  to an 8/8/4 fixture, because the nearer π left the old one without an association difference to demonstrate.
- **Seven references broke the ordering contract** (`SLOrdering`: NaN is skipped, as the kernels' `fmin`/`fmax`
  skip it): geodesic distance (11 → 0), the harmonic-frequency EKF (6 → 0), 3D box IoU (8 → 0), covariance PCA
  (which also seeded its extent with ±FLT_MAX instead of ±∞; 2 → 0), volume projection (NaN cases → 0), and the
  batch-1 colour conversion and mirror-symmetry clamps (47 and 11 → 0, with their products split).
- **Three kernels inverted a reference guard, so NaN took the other branch**: optical flow (`l2 < min` against
  `l2 >= min`; 44 → 0) and MVDR weights (`x > t` against `!(x <= t)` at three guards; 42 → 0).
- **The CBOR structural scan disagreed with its reference on valid documents.** It raised the depth when a container
  OPENED, so `[]` and `{}` reported depth 1 against the reference's 0, and it skipped the declared-length checks, so a
  truncated container kept counting tokens. The kernel is now an iterative mirror of the reference (78 integer
  mismatches → 0). `metalCBORScanEdgeDocuments` fails on the pre-fix kernel.
- **The sigma-point kernel's Cholesky disagreed with the reference in two ways.** Its guard was `s <= 0`, which a NaN
  pivot passes, so the GPU wrote the finite mean as point 0 where the reference reports that no factor exists; and
  its pivot root was Metal's `sqrt`, whose last bit decided positive-definiteness against the reference where
  A₁₁ − L₁₀² lands at 0 (1 critical with hazard covariances). Now `!(s > 0)` and `precise::sqrt`.
  `SigmaPointsNaNCovarianceTests` fails on the pre-fix guard.
- **The generic emitter's `sl_sin`/`sl_cos` only patched non-finite arguments.** Metal's default `sin`/`cos` also
  collapse for large finite ones (off by more than 1e-3 from ~6.6e6, 0 by 1e37), so an emitted kernel disagreed with
  the interpreter there. The helpers are now `precise::sin`/`precise::cos`, which keep the NaN semantics and track
  libm at every magnitude. `largeFiniteArgumentsToSinAndCosTrackTheInterpreter` fails on the old prelude.
- **The analytic-signal mask multiplied the negative bins by 0**, turning an infinite bin into NaN; they are now set
  to 0, as the reference does (13 → 0).
- `CanonicalKeyOrderingReference.order(_:)` breaks ties between equal keys by index explicitly, as the kernel does;
  `sorted(by:)` is not documented to be stable.
- Batch 1: `PointwiseLerp` (1D/2D/3D) and RBF interpolation split their fused products (15 and 47 → 0, before the
  pragma made that systemic); robust standardisation documents that its inputs must be finite (±∞ gives
  `|∞ − ∞| = NaN` deviations).

Found by the full-mode rerun after the merge (`be04adb`, same seed), which also explained tier C #176:

- **The generic IR→Metal emitter still handed three operations to Metal builtins that are wrong at IEEE edges.**
  Tier C #176 (critical) was `k0 / round(-0.0)`: Metal's `round`, and `precise::round`, return +0 for every x in
  (−0.5, −0], so the quotient was +∞ where C and the interpreter give −∞. `.round` now goes through a prelude
  helper, `sl_round`, which is `copysign(round(x), x)`; it matched `roundf` bit for bit on 16.8M inputs, where the
  bare builtin missed 4.1M, each a lost sign of zero. Tier C #342 and #366 (warnings) were `atan2(1, -0.0)`, which
  the default `atan2` returns as −π/2; it also returns NaN for (±0, ±0) and (±∞, ±∞). `.atan2` is now
  `precise::atan2`, right on all 361 pairs of 19 special values apart from 12 whose true result is subnormal or
  underflows to −0. `.sqrt` is now `precise::sqrt`: the IR's square root is correctly rounded, and the default
  builtin missed the IEEE root on about 27% of non-negative random inputs. Three new
  `GenericEmitterSemanticPinsTests` fail on the pre-fix emitter: `sqrt` 1,169 of 4,096, `atan2` 48 pairs, and
  `round` and `1 / round` 328 of 4,116 each.
- **The WGSL emitter's `sl_round` rounded twice.** `sign(x) * floor(abs(x) + 0.5)` rounds the sum `abs(x) + 0.5`
  before flooring it, so 0.49999997 became 1 and the odd integers in [2^23, 2^24) moved one away from zero; it also
  turned −0.0 into +0.0. The helper now truncates and steps away from zero when the discarded fraction reaches 0.5,
  and both steps are exact. There is no WebGPU runtime in the core suite, so it was checked by translating it with
  naga 30 to MSL and running that on an M3 Pro: at `mathMode = .safe`, 0 of 16.8M inputs differ from `roundf`
  (the old helper: 65,105). `EmitterWGSLBackendTests` pins the new text.
- **Mutual-information binning trapped on huge and non-finite intensities.** `MutualInformationReference.binIndex`
  converted `floor(t · bins)` to `Int` before clamping, so -1e38 (the stress lab's large-magnitude hazard) crashed
  the process, as ±∞ and NaN would; the kernel's `int(floor(...))` was undefined there. Both now clamp in float
  first, with the ordering contract's NaN-skipping clamp, so NaN lands in bin 0 and every in-range value bins as
  before. `extremeAndNonFiniteValuesClampWithoutTrapping` traps on the pre-fix source.
- **Spectral flatness overflowed at the top of the float range.** It formed exp(mean log(mag + eps)) and the plain sum
  before dividing, so exp(log(FLT_MAX)) rounded to +∞ in the reference (the GPU returned 0.99999) and a frame of large
  magnitudes summed to +∞, reporting +∞ or 0 for a quantity that lies in (0, 1]. Both sides now take the ratio in the
  log domain and accumulate the mean as Σ mag/n, and a silent frame is exactly 1 (it was 0.99999994).
  `largeMagnitudesStayBounded` fails on the pre-fix source.
- **The pointwise unary square root and reciprocal square root used Metal's default `sqrt`** while claiming
  bit-exactness on the grounds that it is correctly rounded under `mathMode = .safe`; it is not. The 2026-09-19
  full stress run found them 1 ULP off (2 through the reciprocal) in 730 cases across 1D, 2D and 3D, graded as
  warnings because ULP drift is. Both now use `precise::sqrt` (rsqrt stays `1 / precise::sqrt(v)`, since the
  reference rounds twice); full-mode tier B re-run: nothing left outside the subnormal regime.
- **The complex-polar phase collapsed to 0 or ±π with both operands above about FLT_MAX/4**, a regime its header
  had written off as the platform's: Metal's default `atan2` overflows internally there (the full run: re = 9.39e37
  gave −0.0 against libm's −1.263, 56 cases). Finite non-zero pairs now go to `precise::atan2`, which holds to
  FLT_MAX within 2 ULP of libm; `phaseHugePairsParityOnDevice` fails on the old kernel, and the full-mode re-run
  leaves only subnormal inputs.
- **An abstaining row emitted zeros that read as measurements, across three families.** Every output array
  was zero-initialised and each abstention path simply skipped the row, so the numbers left behind were not
  absent — they were the most misleading values available. In **token diff** a pair whose true distance
  exceeded the band reported `indelDistance == 0`, which this family documents as *identical*: a rewritten
  declaration claimed to be a perfect match, and any consumer ranking ascending by distance sorted the least
  similar pairs to the top. In the **similarity-join filter** an abstaining set reported a prefix of 0 and a
  window of [0, 0] — a filter that probes nothing and admits nothing, so it silently discarded true pairs
  instead of over-generating, failing in the one direction a candidate filter must never fail in. In **CSR
  reachability** a capped sweep returned its reachable count as an `Int` when what it knows is a floor, not
  a count. Each family now writes a sentinel no real measurement can equal (`noMeasurement` / `noBound`,
  both `UInt32.max`) to *every* numeric output of an abstaining row, and `reachableCount` is `Int?`, absent
  unless the closure is complete. A status beside the number was never enough, because the number was usable
  on its own. The CPU reference and the MSL lowering shared the defect identically, which is why parity was
  green throughout; the token-diff parity fixture now carries a deliberately abstaining pair, so the sentinel
  itself is compared CPU-to-Metal rather than assumed. Reported by MacResilience, whose own releases quoted a
  capped divergence figure of 455 as fact for three releases when the uncapped figure was 479.

### Changed

- **The NVIDIA runner's executed-CUDA evidence is current again, at `2b63e64`** (20 Sep 2026): an RTX 5880 Ada
  Generation, driver 595.71.05, compute capability 8.9, CUDA 12.8, Swift 6.2 on Ubuntu 24.04, rented for the run.
  17 CUDA-package tests across three suites passed on the device, and the same box ran the WHOLE package suite
  (1,272 tests in 308 suites) and every divergence-zoo specimen (15/15 diagnosed as declared). This is the first
  executed CUDA evidence since `029cac9` stopped the optimiser folding transcendentals with the host's libm, which
  moved a constant `sin`/`cos`/`exp` onto the device — the question that made the rerun worth renting a GPU for.
  `CUDA_RUNNER.md`, `BACKENDS.md`, `README.md`, `CONTINUATION.md`, the landing page and the runner's own README
  now cite this checkpoint; the RTX 4070 Ti SUPER run at `f183b0d` and the two-board runs before it stay as
  historical cross-device evidence.
- **Parity claims that still named fused multiply-add contraction as their residual now say what the probe found.**
  Contraction stopped being a difference once every Metal source opened with `#pragma METAL fp contract(off)` (see
  Fixed), but 19 parity contracts and five family headers kept naming it. Each was probed with the stress lab's exact
  profile (`SC_STRESS_PROFILE=exact`) over the full shape ladder and every hazard, and changed only as far as the
  probe showed:
  - **Tightened to bit-exact** (`.exact`, expected cause `denormalFlush`), no difference outside the subnormal regime:
    BatchedCorrelation (cross, mirrored), BatchedFIR, BoxIoU3D, CFAR (CA, OS), CentroidAssign, EKFPredictPerTrack,
    EnvelopeFollower, Gammatone, NGTDM, PartitionedSpectralMAC, PerfusionResidue, PhaseUnwrap (predictive,
    sequential), PolyphaseChanneliser (arm stage), ROIAlign3D, SavitzkyGolay, SpectralCorrelation, and
    EmbeddingRetrieval's mean pool. ROI-Align 3D's measured 256 ULP was contraction: its GPU test now runs
    samplingRatio 1–4 against the exact contract, and its stress adapter reads the contract instead of a hard-coded
    default float. BoxIoU3D's GPU test is gated by its contract too, and the tests that pinned `.defaultFloat` now
    pin `.exact`.
  - **Rationale corrected, bar kept:** FMDiscriminator's residual is `precise::atan2` against libm, at most 1 ULP;
    every larger difference had a subnormal IQ input, which the GPU flushes (∞ times a flushed component is NaN).
    EmbeddingRetrieval's cosine residual is Metal's default `sqrt`, which is not correctly rounded, at most 2 ULP.
  - **Headers without a contract:** Correlation, SpMV, ISTFT (both modes) and colour conversion are bit-exact
    outside the subnormal regime; their headers say so, and their stress adapters and GPU tests now hold `.exact`.
    BatchedDTFT's header now puts its residual on the trig alone.
  The README's "IEEE-safe math" paragraph no longer says unfused families split multiply and add by hand. Kept as
  history: comments recording that a bar was once default float because of contraction, and the generic
  doctrine in `SLDivergenceCause`, `SLCompatibilityDoctor` and `SLNumericProfile`, which describes other backends
  and adopters' own kernels.
- **`MetalRuntimeAdapter()` now documents `.shared` where a caller sees it.** The pipeline cache belongs to the
  instance, so an adapter built per call compiles its shader every call; two consumers did that (the
  Perception-Action Trainer's derivative, and five call sites in the DICOM adapter).
- **`PerceptionActionOracleTests`** holds `SavitzkyGolay` to the Perception-Action Trainer's defaults (halfWindow 3,
  polyOrder 3, 30 fps, 24 × 16): a strike still accelerating at contact keeps its peak at the last frame within 0.2%,
  where the module's old clamp-central kernel read low and a frame early, and the GPU holds at that shape.
- **The stress lab verifies the subnormal regime before downgrading it.** Apple GPUs flush fp32 subnormals inside
  a computation and in comparisons, not only on input, and that cannot be switched off, so most of the regime
  stayed critical. Tiers B and C now re-run the reference (tier C: the C backend) with the CPU flushing
  subnormals too (FPCR.FZ on Apple Silicon) and compare with subnormals and the sign of zero set aside. A
  divergence becomes the warning `parity.denormalFlush.ftzRegime` only when flushing changed the reference and
  the flushing reference then agrees with the GPU; anything else stays critical. FZ mode was measured against the
  GPU first (200,004 subnormal-heavy pairs, bit for bit on arithmetic, comparisons, selects, `sqrt`, `fma`, `floor`,
  `exp` and float→int). On the known clusters, the min/max broadcasts, bounds reduction, embedding retrieval and 1D
  erosion went to 0 criticals, and Crossfade and complex onset kept theirs. `StressFTZTests` pins the helper;
  `STRESS_LAB.md` has the details.
- **The stress lab takes a finding's severity from an element that breaks the profile.** It ranked every element that
  differed, including ones inside the tolerance, and took the severity from the top one: DCT-II's "sign flips" of 5e-8
  against −7e-8 pass its 1e-2 bar, yet made the verdict critical (3 criticals, now 0).
- **Secondary writable buffers are at least as large as the largest buffer supplied.** Sized at the primary output's
  count, testing the FDN reverb's `state` left its `out` 2,176 floats long, and the kernel's 16,448 writes ran into
  `state`: the one FDN critical was the lab's own overrun. The FDN adapter also supplies `out` at full size.
- **Stress adapters can carry a per-case bar** (`StressCase.profile`), used by the four input-scaled contracts, and
  saturate hazard inputs to a family's stated domain (complex onset, the PLL tracker).
- `CONSUMER_FEEDBACK_INBOX.md`: eleven resolutions said "Resolved in 1.23.0" for work first committed after that tag
  (`0625401`). They now say unreleased. Each was checked against the v1.23.0 tree; the five that shipped in 1.23.0
  (EKF per-track transition, phase unwrap, `LabelwiseScatter`, `wholeToken`, the BatchedCorrelation fix) keep 1.23.0.
- README: the default-tolerance paragraph no longer attributes the ≤1-ULP residual to "hardware FMA in dot products".
  MatMul's dot products are now unfused and exact; the residual comes from GPU builtins that are not correctly rounded,
  and from any kernel that still contracts a multiply-add.
- `BACKENDS.md` "Measured backend facts" gains five 2026-09-18 measurements: helper-function products are never
  contracted, contraction can turn NaN into ∞ and flush near FLT_MIN, Metal `sin`/`cos` return 0 for NaN/±∞,
  transcendentals are not correctly rounded on Metal, and per-thread private arrays hit a stack ceiling.
- `FamilySymbolIndex` records `NLMSLowering.scratchCount(numChannels:filterLength:)`.
- `BACKENDS.md` corrects the pragma record and adds the 2026-09-18 builtin measurements: the pragma, `sqrt` and
  `precise::sqrt`, division (correctly rounded except for subnormal quotients), `tanh`, `atan2`, `sin`/`cos` at large
  arguments, and why the runtime keeps `mathFloatingPointFunctions` at its default (`.precise` costs 2.2× on `sin`).
- Recorded, not changed (see `STRESS_HANDOFF_2026-09-18.md`): the subnormal regime (separable median, watershed,
  Gaussian-mixture 0/0, RLS, the biquad designer at −1540 dB, top-k and windowed-argmax ties); transcendental ULPs
  amplified by cancelling ±FLT_MAX inputs (polar resample, the polyphase window edge, batched DTFT, DCT-II, spectral
  flatness at the `exp(log FLT_MAX)` overflow boundary); the PLL's chaotic feedback on large inputs.

## [1.23.0] — 2026-09-17

### Added

- **Fail-closed licensing for commercial distribution binaries.** The release builds of `semanticcompute-parity`,
  `semanticcompute-mcp`, and `semanticcompute-live` now require an active online licence checkout before executing
  paid operations. A D1 entitlement ledger stores only peppered key and device hashes, enforces expiry, plan,
  credits and device ceilings, makes retries idempotent, and supports immediate administrative revocation. Source
  builds remain available for development under the repository licence. Release scripts and tag CI compile the
  gate with `SC_COMMERCIAL_DISTRIBUTION` and run a negative smoke test that proves every shipped executable fails
  closed when `SEMANTICCOMPUTE_LICENCE_KEY` is absent. This controls new distribution builds; it cannot revoke
  copies of the legacy 1.22.1 and earlier binaries that have already been downloaded.

- **Complete sales-assisted entitlement lifecycle.** The Cloudflare control plane can now inspect an entitlement,
  extend its expiry, add bounded execution credits, change its plan or device ceiling, explicitly reactivate it,
  and reset hashed device bindings for a replacement machine. Issue, renewal, disable, and device-reset actions
  are written as administrative audit events. The API never returns the stored key hash and still
  cannot recover a plaintext key after its one-time issue response.

- **Licensed agent distribution through MCPB and Docker MCP.** Both MCPB build paths now render one schema-0.3
  manifest, declare the sensitive required licence-key input, enumerate the complete 20-tool MCP surface, and
  validate the archive before release. The Docker MCP image is compiled with the commercial distribution gate,
  stamps the exact 40-character source commit, persists only a random installation identity in its named volume,
  sends it only to the licence service where it is hashed, and grants outbound
  access only to the licence-checkout host through the Docker MCP catalog entry.

- **Token-metered Cloudflare trial control plane.** Added a Worker/D1 front door for the bounded Live byte-parity
  service: hash-only trial-token storage, expiring credit limits, atomic credit reservation, idempotent replay,
  per-token abuse rate limiting, strict fixture limits, one-time administration token issuance, and a same-origin
  browser client. Visitor tokens are replaced with a separate runner credential before forwarding; failed or
  malformed runner responses refund their reservation, while compatible and incompatible executed receipts both
  consume one credit. Twenty isolated Worker tests and a real local Wrangler + D1 + Swift-runner test pass. The
  Worker, secrets and migrated D1 ledger are publicly deployed with execution visibly gated off; Cloudflare rejected
  the CPU Container rollout because the account is not on Workers Paid, so no hosted execution or charging claim is made.

- **Three exact complete-audit families with real Metal execution.** Added a batched source-line lexical
  evidence scan over explicit byte-rule tables, segmented stable UInt64 ordering ranks with deterministic path
  and input-order tie breaks, and batched exact search over host-normalised byte spans. Every lane reports
  malformed spans or tables explicitly, carries an exact-integer semantic contract, is registered in family
  discovery and the compile sweep, and has bit-exact CPU-versus-Metal parity coverage. Filesystem traversal,
  Unicode normalisation, persistence, deletion decisions and UI virtualisation remain explicit host work.

- **MacResilience exact-evidence family and typed MCP lane.** Added exact variable-span sorted-set overlap with
  CPU/Metal UInt32 parity; a sparse host-only LinearAssignment variant with ordered UInt64 cost components and an
  exhaustive small-graph oracle; stable CSR WCC/SCC, condensation, topological strata and cycle witnesses; and an
  irregular-time growth-burst evidence analysis with explicit coverage/identity/gap/decrease abstentions.
  GraphAdjacencyCSR adds exact UInt32 degree and neighbor APIs, contracts, and Metal lowerings while preserving
  the shipped Float API and binding layout. MCP adds bounded typed adapters for overlap, assignment, graph components/layout, growth evidence,
  CBOR preflight, CDDL validation and APFS checksum inspection. `sc_detect_in_code` now carries rule-set digest,
  version/build, exact matched line, family symbols and an explicit abstention reason.

- **SemanticCompute Live local beta and first independent consumer gate.** Added the `semanticcompute-live`
  executable with a loopback-default, bearer-protected, bounded `POST /v1/check/bytes` endpoint. It strictly
  validates the JSON/Base64 envelope, runs the existing exact byte comparator, localises the first mismatch, and
  returns the versioned `semanticcompute.live.byte-parity-receipt/1` schema with service/engine/build identity and
  a deterministic digest-only attestation. The published Swift-CBORLD opt-in live test now passes end to end
  against the real process. Digest-only is deliberately not described as authentication; hosted signing,
  GitHub identity, queues, metering, GPU orchestration, and deployment remain separate gates. See
  `LIVE_VERIFICATION.md`.
- **Exact APFS metadata Fletcher-64 validation for MacResilience.** Added a deterministic CPU reference and a
  batched Metal lowering that exclude the stored eight-byte checksum field, consume little-endian UInt32 words,
  emit the computed checksum as exact low/high words, and return explicit valid, mismatch, invalid-span, or
  invalid-length status for every object block. The semantic contract is exact-integer and the catalogue entry is
  wired through discovery, symbol indexing, compile sweep, and CPU/Metal parity tests.
- **An exact UInt64-pair evidence boundary.** `SLUInt64Pair` gives storage tooling a stable two-UInt32 ABI, the
  compatibility doctor compares pair arrays bit-for-bit, and MCP exposes `sc_check_integer_parity`. Checksums,
  byte counts, and disk offsets no longer need to pass through JSON/Double or inherit a floating-point tolerance.
  See `MACRESILIENCE_AGENT_NOTE.md` for the consumer recipe and the performance gates on future interval/tree work.

### Fixed

- **Batched correlation now exposes the same canonical binding names at discovery and execution.** The family
  symbol index mirrors `ref`, `signals`, `refLength`, `signalLength`, `numLags`, and `batchCount`, matching the
  perfusion-safe CPU reference and Metal lowering. Correlation roles remain explicit, so a DICOM perfusion caller
  cannot silently reverse the reference curve and signal batch.

- **Whole-token family discovery is catalogue complete.** `sc_list_families` now carries the complete token
  classification needed by consumer agents instead of omitting the registered family from discovery output.

## [1.22.1] — 2026-09-13

### Changed

- **The public distribution is complete and commit-identifiable again.** Tag CI now runs natively on Linux
  x86-64 and AArch64, stamps the exact source commit into both MCP and parity binaries after the source-integrity
  suite, smoke-tests the failure lab, verifies archive payload architecture, and publishes the same twelve-asset
  matrix as 1.20.0. The macOS products remain universal, Developer-ID signed and notarised. Publication refuses
  a missing Linux archive, notice, SBOM, CUDA evidence file or checksum manifest instead of creating a plausible
  partial release.
- **The public landing page and distribution documentation advance with the product.** The GitHub Pages source
  had stopped at the 1.13.0 landing commit even though the private source document was current. It now presents
  the full 1.22 surface: Imager's complete-MSL texture validator, executable semantic texture kernels, FDN late
  reverb, the adversarial stress lab and all twelve structured-data/CBOR-LD families. The historical 1.13 badge no
  longer reads as the product version.

### Fixed

- **The 1.22.0 public cut contained only the three macOS deliverables.** Linux x86-64 and AArch64 MCP/parity
  archives, `NOTICE`, the CycloneDX SBOM, CUDA compile/parity evidence and `SHA256SUMS.txt` were absent. The
  release helper now collects the successful tag-CI archives, checks every required byte-bearing asset and uses
  the detailed versioned release note for both release creation and repair.
- **The parity CLI now reports its embedded source commit.** `semanticcompute-parity --version` prints
  `SLVersion.buildCommit` alongside the semantic version and licence marker, so release automation and users can
  verify the exact build without starting an MCP client.

## [1.22.0] — 2026-09-12

### Added

- **Structured-data execution lane and twelve CBOR-LD support families.** Added a bounded flat document ABI
  (`SLStructuredValue` to fixed-width nodes, child indices, and byte pool), exact byte/UInt32 parity in the doctor,
  batched SHA-256, byte diff, CBOR structural scan, UInt scan/compaction, byte histogram/entropy, canonical key
  ordering, UTF-8 validation, Base58/multibase, unsigned varint, and frozen table probes. Whole-document CBOR-LD
  preparation resolves async contexts on the host, applies inherited term maps, flattens recursively under
  explicit limits, performs an exact output-allocation pass, and writes canonical RFC 8949 CBOR. CDDL parsing,
  AST construction, recursive validation, regex controls, and path diagnostics remain CPU reference work;
  supported root constraints compile to a bounded exact-integer validation VM for batch execution. A release
  benchmark compares the same flat instruction stream on CPU and Metal with a dead-code-elimination barrier.
  See `STRUCTURED_DATA.md` and `CBORLD_SWIFT_PACKAGE_AGENT_NOTE.md`.

## [1.21.1] — 2026-09-12

### Fixed
- **The BatchedDTFT parity contract now states the error actually measured across Foundation and Metal
  transcendental implementations.** The 64-tap, 256-frequency CI fixture reached a 2.78e-5 maximum difference;
  the former package-default 1e-6/1e-5 bar and “≤1 ULP” rationale described only FMA contraction and ignored
  `sin`/`cos` approximation drift. The family now uses an explicit 5e-5 absolute/relative contract with the
  measured result and both causes in its rationale. The package-wide default tolerance is unchanged.
- **The full Swift 6.2 Linux test target compiles reliably.** Four deterministic test-data expressions in the
  Constant-Q, Conv3D/transposed-Conv3D, and RLS suites are split into typed intermediate operations, avoiding
  compiler type-check timeouts on the official `swift:6.2` runner without changing their inputs or assertions.

## [1.21.0] — 2026-09-12

### Added
- **External Metal RGBA texture validation for complete consumer-owned shaders.** The additive Swift API
  `SLExternalMSLTextureValidator` and MCP tool `sc_validate_metal_texture` accept complete MSL, raw buffer bindings,
  an output texture description, and an independently supplied CPU reference. They compile, dispatch, read back
  `rgba16Float` or `rgba32Float`, and compare row-major RGBA channels through `SLCompatibilityDoctor`. Preflight,
  compilation, dispatch, readback, and parity each return machine-readable `executed` / `skipped` / `unavailable` /
  `failed` status with a reason. Missing Metal is an unavailable result, and a compile-only/runtime-only observation
  cannot become a pixel-parity claim. This is a validation bridge for bodies such as Imager's procedural phase-scope
  shaders; it does not claim arbitrary MSL is represented by the semantic IR. The MCP surface remains Float32 with
  explicit reference-narrowing evidence; `sc_check_parity` retains Float32/Float64 discovery and full-Double doctor mode.
  `sc_version.features` advertises `externalMSLTextureValidation` as a string identifier, preserving exhaustive
  switches over the stable public `SLCapability` enum.
- FDN late-reverb family: configurable Householder feedback network, per-line decay gains, one-pole
  damping, wet/dry mix, and explicit state across blocks. Includes a deterministic CPU reference,
  validated semantic IR, derived read/write contract, generic Metal lowering, and audio/state parity tests.
- **Generic Metal lowering and runtime dispatch for texture-writing pointwise2D kernels.** A legal semantic
  `SLKernel` using `texture2D<Float4>` read/write nodes now compiles through the same optimisation front door to
  executable `texture2d<float>` MSL. Texture indices are preserved, Metal's texture argument namespace is
  modelled in `SLBackendBinding`, and `MetalRuntimeAdapter` binds caller-owned `MTLTexture` resources. Dispatch
  derives from the writable texture's intrinsic extent and rejects mismatched texture shapes. The existing CPU
  texture executor and an exact CPU↔Metal passthrough test close the parity loop. A contract alone still does not
  invent computation: the `SLKernel.body` is the executable source and its derived contract supplies access/effect
  facts. The supported subset is pointwise2D Float4 read/write; samplers, filtered coordinates, other texture
  dimensions/formats, and non-Metal texture backends remain explicit gaps.
- **Recursive stress lab** (`Tests/SemanticComputeTests/StressLab`, driver `Tools/stress.sh`, doc `STRESS_LAB.md`) —
  an opt-in (`SC_STRESS=quick|full`) sweep of the WHOLE family library rather than one family's fixture. Four
  tiers: (A) every catalogued lowering × an adversarial shape ladder — binding table audited against the MSL
  signature, dispatch geometry, real Metal compile, emission determinism, failing shapes bisected; (B) CPU
  reference vs Metal under every `SLInputBattery` hazard × shape for the families with an execution adapter,
  divergences shrunk (ddmin) to the minimal poisoned elements and diagnosed by `SLDivergenceDoctor`, with a
  flush-to-zero re-check that names platform FTZ as the cause when it is; (C) random well-typed `SLKernel` IR
  through legality → optimiser → Metal + C → differential execution, failing kernels shrunk; (D) catalogue ↔
  usage guide ↔ symbol index ↔ lab-coverage integrity, reporting what the lab does NOT cover. Reports land in
  `stress-reports/` (gitignored). The ordinary `swift test` is unaffected (the suite is skipped unless enabled).

### Changed
- **The 1.21 texture path preserves the complete 1.20 public API.** Texture-aware dispatch is an overload, the
  original buffer-only `dispatch` / `dispatchBatch` methods and `SLBackendProgram` initializer remain available,
  and texture validation uses additive error types. Backend bindings reuse the existing semantic `SLBinding.Kind`
  texture case rather than adding a case to `SLBackendBinding.Kind`. `swift package
  diagnose-api-breaking-changes v1.20.0` reports no breaking changes.
- **`MetalRuntimeAdapter`'s comment said `mathMode = .safe` forbids fused multiply-add. Measured, it only SCOPES it** —
  `out = a*b + c` fused on 14,269 of 65,536 random inputs, `float p = a*b; out = p + c;` on none: ISO C's `FP_CONTRACT`
  rule, which MSL inherits. Several families inherited the false premise as a bit-exactness claim. `BACKENDS.md` gains a
  "Measured backend facts" section: contraction scope, the toward-zero `Float.pi`, the GPU's subnormal-equals-zero compare,
  the `atan2` collapse threshold, encoder lifetime on error, and why an undispatchable geometry is never catchable.
- The stress lab sweeps the Kaiser window at β ∈ {0, 2, 20, 100} in tiers A and B, and its FFT butterfly entry now states
  the `n ≥ 2` contract instead of logging `n = 1` as an informational rejection.

### Known validation gaps
- The ordinary 1.21 macOS suite and supported family fixtures are green, but the opt-in adversarial stress lab is
  intentionally still red. The 2026-09-12 quick run found 394 tier-B and 3 tier-C criticals, concentrated in
  intermediate-denormal behaviour, extreme-value Sobel/matmul overflow, crossfade drift, and three Metal-vs-C IR
  cases. These findings remain visible in `STRESS_LAB.md`; they have not been hidden by weaker tolerances.
- Linux source and artifact validation is pending a local Docker disk-image migration. The CUDA evidence committed
  in the repository records an older source revision, so it is historical hardware evidence rather than a fresh
  1.21 NVIDIA run.

### Fixed
- **Stress-lab continuation (2026-09-10): VOI LUT no longer converts an unbounded Float to Int.** NaN offsets
  select the first LUT entry; infinities and out-of-range offsets select the corresponding edge, on CPU and Metal.
  The reference requires a nonempty LUT; a zero runtime LUT length performs no GPU reads or writes. Existing
  in-range rounding is unchanged. CPU fixtures, explicit Metal parity rows, and a DICOM VOI stress adapter cover it.
- **The hand-written quantisation lowering now uses `fmin(fmax(q, qMin), qMax)`**, matching the already-pinned
  reference and generic emitter for inverted and NaN bounds. Both lowerings are checked against an explicit truth table.
- **The stress driver preserves failures rather than inferring success from old reports.** Fresh per-run/per-case
  directories, actual build/test exit codes, mandatory reports, executable isolation inventories, exact case selection,
  empty-filter rejection, and hexadecimal seed parsing replace false-green paths. Twelve subprocess-fixture scenarios
  cover build/test failures, a crash followed by continued execution, stale reports, missing reports and invalid arguments.
- **Two Metal-only test references are now compile-guarded**, leaving C execution available to the IR fuzzer without
  Metal. The CI test steps explicitly use Bash so a failing `swift test` cannot be hidden by the logging pipeline.
- **One IR operation, four NaN answers: `clamp`, `min` and `max` disagreed across the backends.** The stress
  lab's IR fuzzer shrank two independent failing kernels to a single line — `out[idx] = clamp(in0[idx], -1, 1)`
  — where the C backend returned NaN and Metal returned the low bound. Tracing it found five implementations of
  the ordering intrinsics that had never been reconciled: the C emitter's comparison chains propagate NaN, MSL's
  `min`/`max` are documented UNDEFINED for NaN, WGSL's are indeterminate, and the CPU interpreter's
  `Swift.max(lo, Swift.min(v, hi))` returns the low bound only by accident of Swift's tie-break — reverse the
  nesting, as two shipping families did, and the same three arguments give NaN. The package had already decided
  this question twice with tests (`PointwiseBinaryOp.minimum`/`.maximum` and `CPUReferenceExecution.Reduction`
  both skip NaN, lowering to `fmin`/`fmax`), so the generic IR is now pinned to the same IEEE-754 minNum/maxNum
  contract and it is written down in `SLIntrinsics` rather than delegated to whatever the driver does. Two
  shipping families were already wrong against their OWN kernels and are fixed with it: `PointwiseUnaryOp
  .saturate` returned NaN where its MSL `saturate` returns 0, and `QuantiseTransitionReference` returned NaN
  where its MSL `clamp` floors to `qMin` (an int8/uint8 fake-quant golden reference — not the medical-imaging
  display lane, as this entry first said). Review then found the first version of that fix still wrong: a NaN shortcut in
  front of `Swift.min`/`Swift.max` disagreed with the kernel whenever the bounds were inverted or a bound was NaN, so the
  reference is now the kernel's `fmin(fmax(..))` composition. Two things the NaN rule does not settle are now stated rather
  than inferred: INVERTED bounds give `hi` on every path — a deliberate change for finite input too, since the old
  interpreter gave `lo`, and the one that matches C and Metal — and the SIGN of a zero result on a ±0 tie is not pinned
  (IEEE-754 minNum leaves it open). Metal now spells float `clamp` as `fmin(fmax(..))`, because MSL leaves its builtin
  undefined for `lo > hi`, and float vectors follow the scalar rule. Only the C emitter's source text had been guarded by
  the ordinary suite; the interpreter, constant folder, Metal and WGSL routing are now pinned there too.
- **`ComplexPolar.phase` returned NaN or a sign-flipped angle on the GPU across the whole degenerate atan2
  quadrant.** Metal's `atan2` is evaluated through a division, so 0/0 and inf/inf come back NaN where IEEE-754
  defines ±0, ±pi, ±pi/4 and ±3pi/4, and a signed-zero or infinite denominator makes the result take the sign of
  the QUOTIENT rather than of `im`. The lowering now reconstructs all nine IEEE rows itself and only pairs where
  both operands are finite and non-zero reach the builtin, so no ordinary bin moves. `magnitudeDB` had the same
  root cause one level up — its reference floored with `Swift.max` (propagates NaN) while its kernel used
  `fmax` (skips it) — and now floors to the same value as its kernel. Stress-lab criticals for this family: 54 → 0. The first version of the row table was
  one ULP off on every ±π row — it used `M_PI_F` (nearest) where libm returns π rounded toward zero — and the regression
  test, comparing at `.defaultFloat`, could not see it; the ±π rows now use `0x40490FDA` and degenerate rows are compared by
  bit pattern. Two corrections to the header: the builtin's large-magnitude collapse begins near FLT_MAX/4, not ~1e19; and
  inside the subnormal regime the reconstruction now returns a finite zero-row angle where the builtin returned NaN, because
  the GPU compares a flushed subnormal equal to 0.
- **`Kuramoto` and `Reservoir` emitted undispatchable kernels above 1024 elements.** Both set
  `threadgroupSize = (N,1,1)` with no upper bound, so above `maxTotalThreadsPerThreadgroup` the programme
  compiled but could never run correctly — and that is never a catchable error: without Metal API validation
  (every CLI and release build) the dispatch completes and silently writes nothing, and with validation it asserts. (This
  entry first called it "a validation abort", which is true only with validation on.) The runtimes were already capped
  at 1024 and Kuramoto's GPU band was disabled outright, so the exposure was direct callers of the public lowerings. N
  genuinely has to fit one threadgroup — the kernels share threadgroup memory, and splitting N corrupts every output — so
  rejection, not a smaller threadgroup, is the right fix. Kuramoto at N = 4097 also
  exceeded the 32768-byte threadgroup-memory limit (2 × 4 × 4097 = 32776) and failed to compile outright. Both
  now declare the ceiling (`KuramotoLowering.maxOscillators`, `ReservoirLowering.maxUnits`) and reject above it
  at construction; the runtime band gates derive from those constants — `gpuMinOsc` included, so raising the ceiling cannot silently
  switch on an unbenchmarked band. The
  unbounded CPU references are untouched and remain the supported path above the ceiling.
- **`FFTLowering.butterflyStageMSL(n: 1)` emitted a zero-sized grid.** `gridShape` was `(0,1,1)` — a dispatch that silently does nothing without Metal API validation and asserts with it — because a length-1 radix-2 transform has log2(1) = 0 butterfly stages and
  an empty twiddle table. It is now rejected with a typed error; the identity halves of a length-1 transform
  stay expressible through `bitReversalMSL` and `scaleMSL`.
- **Every symmetric window returned NaN at length 1 while its kernel returned a number.** `hann`, `hamming` and
  `blackman` divide by `length - 1`, which is zero at length 1: the reference computed 0/0 → NaN while the GPU
  returned 0.5 / 0.54 / 0.42, because Metal's `cos` does not propagate that NaN. Two different wrong answers to
  a question nobody had answered. Both sides now return the conventional `w[0] = 1` (NumPy's
  `hanning`/`hamming`/`blackman` and SciPy's `_len_guards`), off a single shared predicate so they cannot drift.
  `hannPeriodic` (÷ N) and `sineTaper` (÷ N + 1) have no zero denominator and keep their exact formula values.
  Periodic Hann's 0 matches vDSP, which that op exists to match, while SciPy, PyTorch and MATLAB return 1 — a genuine
  convention split, now pinned by test along with the predicate itself. `kaiser` reaches 1 by construction.
- **`FamilySymbolIndex` was blind to every symbol declared in an extension in another file.** The scanner only
  opened a group on `public enum X…`, so the 24 `public extension` sites — and their implicitly-public
  `static func` members — were dropped entirely: `Pointwise{1,2,3}DLowering.unaryOpMSL`/`binaryOpMSL`/`lerpMSL`,
  `ConnectedComponentsLowering.gradientPropagateMSL`, and every contract in `NewFamilyContracts.swift`. That is
  why six catalogue families claimed `hasContract: true` with no recorded contract, and why `sc_list_families`
  could not show those lowerings. The scanner now attributes extension members to the extended type regardless
  of file and accumulates `sourceFiles` instead of freezing them at first sight, recovering 33 selectors with none removed — 27 from public
  extensions and 6 explicitly `public` helpers in a non-public extension of `NormalisationReference`, which Swift's access
  rules make public. Review found the scanner still blind to attribute-prefixed or conformance-declaring extensions and to
  `@inline(__always)`/`nonisolated` members (two more selectors recovered: `LevelSetReinitReference.sgn`,
  `PeronaMalikReference.conductance`), and attributing a nested type's members to the enclosing type; members are now
  recorded only at depth 1. `FamilySymbolIndexTests` gained an actual regenerator
  (`SC_UPDATE_SYMBOL_INDEX=1 swift test --filter FamilySymbolIndexTests`) — the index said "regenerate rather
  than hand-edit" but no generator existed, which is how it went stale.

- **`Resize2D.linear` and `Resize3D.linear` disagreed with their own reference by hundreds of ULP on ordinary input — the
  stress lab's one benign-input P0.** The first hypothesis, a different weight form or half-pixel mapping, was ruled out by
  reading: the two sides were textually identical. Metal was fusing `x*y + z` under `mathMode = .safe` — the mapping
  `(o+0.5)·s − 0.5` and the LEFT product of every lerp — while Swift fuses nothing. A reference fusing exactly those sites
  reproduced the shipped kernel bit-for-bit, against 27,098 of 65,535 elements and a worst 30,858 ULP for the unfused one;
  cancellation between opposite-signed neighbours is what turned 1 ULP into hundreds, and a 1-ULP-different `fx` is what
  turned the reference's `inf·0 = NaN` into the kernel's `inf·tiny = inf`. Both sides now spell `fma`/`addingProduct`.
  Bit-exact on ordinary and inf/NaN input; the lab's Resize adapters went from 42 criticals to 0 (896 of 896 cases).
- **Box blurs ran with taps that were not their reference's, and every 3×3/3×3×3 stencil accumulation could fuse.** The
  shared stencil builders rendered tap literals with `%g` — six significant digits — so `1/9` and `1/27` reached the kernel
  as `0.111111` and `0.037037`, and a field of 1 blurred to 0.999999. Literals are now round-trip, and each `x * tap` is its
  own statement. Every stencil op is bit-exact against its reference, including the 1×1×1 cancellation case the lab had
  flagged as a sign flip (tier B for stencils: 672 of 672 cases).
- **`Crossfade` did not end on pure `b`, and its two backends disagreed about θ itself.** Swift's `Float.pi` is rounded
  toward zero (`0x40490FDA`) while the kernel's decimal literal parses to the nearest float (`0x40490FDB`), so every sample
  ran a ULP of θ apart; at the last sample `cos(θ)` was +7.55e-8 on the CPU and −4.37e-8 on Metal, which is how an infinite
  `a` came out +∞ and −∞. The reference now uses the nearest float, and both endpoints are pinned — `cos(π/2)` is not 0 in
  Float, and `b·sin(0)` is NaN for an infinite `b`.
- **Seven more family references propagated NaN where their kernels skip it, and one trapped.** The same
  `Swift.min(Swift.max(v, lo), hi)` idiom sat in SpectrogramDisplay (with the identical `magnitudeDB` floor defect),
  Wong–Wang, ForceDirectedLayout, SpringElectricalLayout, PolarResample, SpatialGrid and MoireGrating; in
  `SpatialGridReference` a NaN coordinate reached `Int(_:)` and crashed the process. All ten references now share
  `SLOrdering`, the one CPU implementation of the ordering contract, which the interpreter and constant folder use too.
- **A missing binding killed the process instead of throwing.** `MetalRuntimeAdapter.dispatch` and `dispatchBatch` threw
  out of the binding loop with a live encoder, which Metal answers with a `Command encoder released without endEncoding`
  assertion — signal 6 for a whole test run. Bindings are now resolved before any encoder exists.
- **Seven families claimed bit-exact CPU↔GPU agreement "because `mathMode = .safe` disables FMA contraction" — and the
  premise was false.** An audit of every such claim found single-expression multiply-adds against unfused references in
  the DICOM value transforms, Fisher–KPP, Pennes bioheat, Poisson relaxation, the ODE bank, Wong–Wang and the FFT
  butterflies (the 1D stage and the 3D line FFT). Most of their tests compared at `.defaultFloat`, which absorbed the
  drift. DICOM rescale's `.exact` test passed only because it used slope 1, which makes every product exact: with a
  non-dyadic slope of 0.1 and intercept −1, a stored value of 10 rescaled to 0 on the CPU and 1.49e-8 on the GPU. Every
  float product in those kernels is now its own statement, in the reference's association, so `.safe` has nothing to
  fuse, and all seven are tested at `.exact` on fixtures chosen so contraction would be visible. DICOM gains non-dyadic
  slopes and a fractional window, and window/level moves from the default tolerance to `.exact`. Fisher–KPP's ρ and
  Pennes's α moved off dyadic values that had made their products exact. The FFT gains random complex input — the existing
  `.exact` test used an integer ramp with a zero imaginary part. Spring-electrical layout was split the same way but keeps
  its tolerance, because it calls `sqrt`. Marching cubes and the nearest-feature transform were audited and are genuinely
  safe, though not for the reasons their comments gave; those are corrected.
- **`DivergenceZoo` gains specimen 15, `clamp(NaN, lo, hi)`**, so `sc_zoo` and `--zoo all` now count fifteen.

## [1.20.0] — 2026-09-09

### Added
- **The FIR design lane — `Equiripple FIR design (Parks–McClellan/Remez exchange, Type I/II)` and
  `Windowed-sinc FIR design`, plus a Kaiser window and the Bessel I₀ underneath it (168 → 170
  families).** Requested by the FIRFilters/RemezEngine consumer, whose survey found zero hits for
  remez, chebyshev, equiripple, minimax or alternation anywhere in the catalogue, and zero for
  `bessel` — while their own engine reported `delta = 8.9e-16` on a filter measured **+22.6 dB off
  spec**. That is the shape of the whole lane: a designer cannot check itself.
  - `RemezReference.design` is the optimal designer — barycentric δ in closed form, a barycentric
    Lagrange interpolant on a dense band grid, and an alternation set taken as the peak of every
    constant-sign run of the weighted error. **Fewer than r+2 alternations is REFUSED**, never padded
    out of the grid: padding is precisely how a tiny δ gets reported on a filter that misses its spec.
    Measured on a 61-tap lowpass: δ = 0.0014995 against realised band deviations of 0.0015113 and
    0.0015070, and a realised stopband of −56.44 dB against the −56.48 dB δ claims.
  - `RemezReference.amplitudeResponse` / `bandDeviations` are the EXTERNAL check, evaluated through
    `BatchedDTFTReference` at frequencies the caller chooses rather than the grid the design already
    agreed with itself about. `amplitudeResponse` also returns the imaginary residual, which is a free
    linear-phase assertion: measured 2.6e-6 worst on a 61-tap design.
  - A correction to the request as filed: the report proposed routing the Chebyshev system through
    the Householder-QR family to avoid squaring a cosine-Vandermonde's condition number. Right
    instinct, wrong step — the classical method never forms that system, so there is no matrix to
    condition badly and QR would be a step backwards.
  - `WindowedSincReference` is the predictable designer, host-only like the RRC family. **Kaiser's own
    order formula is an estimate and measurably undershoots** — 59.3 dB for a 60 dB ask, 79.9 for 80 —
    so `kaiserDesignMeetingSpec` designs, MEASURES, and grows the filter until the spec is actually
    met (60 dB → 77 taps, 80 dB → 111, 100 dB → 139) or refuses. The raw formula is left as Kaiser's
    formula rather than quietly fudged.
  - `WindowOp.kaiser` and `BesselReference`. I₀ ships in two implementations that deliberately
    disagree: A&S 9.8.1/9.8.2 in Float is the PARITY SURFACE, and `i0Exact` is the ascending series in
    Double, run to convergence — the oracle, and the direct fix for a caller whose own `besseli0`
    truncated that series at three terms. Measured: A&S's published bounds hold comfortably in exact
    arithmetic (3.3e-8 and 8.4e-8) but the Float evaluation is ~8× worse (2.77e-7, 2.84e-7), so what
    ships is dominated by the EVALUATION, not the approximation. The Kaiser ratio is formed scaled,
    `(i0e(a)/i0e(β))·e^{a−β}`, because I₀(β) leaves Float's range near β ≈ 91.
  - Both designers refuse an even-length highpass or bandstop: Type II carries a forced zero at
    Nyquist, so that filter does not exist and saying so beats returning one that misses its spec.
  - Equiripple against windowed-sinc at 61 taps, same transition: **−56.4 dB vs −36.7 dB**.

### Changed
- `Window generators` is renamed to include Kaiser, and **its `dpss`/`slepian` keywords are removed**.
  The `sineTaper` op is a Riedel–Sidorenko sine taper — related to the Slepian sequences, not one of
  them — but the old "DPSS-like" wording plus those keywords led a consumer surveying the catalogue to
  report DPSS as shipped. There is still no DPSS/Slepian window; the file now says so where it cannot
  be missed. The family also gains a `parityContract`, which it never had: measured worst-ULP and
  worst-absolute per op, and the two columns rank the ops in OPPOSITE orders — which is the argument
  for a combined absolute/relative bar over a scale-free ULP one, written down.
- `SuggestionAbstentionTests` **flips**. It asserted "SC ships FIR APPLY, not FIR design — the top hit
  must sit below the abstention floor rather than masquerade as an answer", and that was true. The
  lane closes the gap, so the gate now asserts the opposite and the flip is the evidence. A gate that
  encodes an absence gets flipped when the absence is filled, not deleted.
- `sc_detect_in_code` learns three shapes it was blind to: a named Remez/Parks–McClellan exchange, a
  windowed-sinc designer (requiring a band-spec term alongside the sinc, so a resampling kernel does
  not fire), and a hand-rolled Kaiser or Bessel I₀.

### Fixed
- **`HarmonicFreqEKF` walked its amplitude state negative and could never recover** — two defects
  compounding, both reported with measurements by an audio consumer activating the family on real
  material. (1) The measurement prediction was `log(|a| + eps)` while callers supply `log(amplitude)`,
  so a state that was EXACTLY consistent still carried a permanent innovation — at a = 1e-6 with
  eps = 1e-6 that is log(1e-6) − log(2e-6) = −0.693 every frame, against a Jacobian of 500,000.
  (2) The Jacobian was `1/(|a| + eps)`, always POSITIVE, where d(log|a|)/da = 1/a is NEGATIVE for
  a < 0 — so once (1) pushed the state below zero every correction pushed it further out. Measured by
  the consumer: |a| = 16.3 after one dropped frame, 37 over 40 frames, 30,044 over a four-minute
  track, surfacing downstream as a phantom partial that INVERTED per-partial amplitude ordering. The
  prediction now clamps the magnitude instead of offsetting it (a consistent state has exactly zero
  innovation) and the Jacobian carries `a`'s sign. Verified against the pre-fix code: the
  constant-amplitude fixture returned **−252.7** for a truth of 1e-6.
- **`HarmonicF0EKF` tracked f0 in linear Hz against a log2 measurement, and a single outlier killed
  the track permanently** — on clean input this works; on real polyphonic material the fused
  observation jumps (octave flips, competing sources) and one large negative innovation drove f0 ≤ 0.
  After that the clamped Jacobian 1/(eps·ln2) ≈ 1.4e6 makes the gain pp00·h/(h²·pp00 + r) → 1/h → 0,
  so the filter stops correcting and **never returns**: the consumer measured output positive in 0.2%
  of frames while 38.8% were confidently voiced, yielding a vocal at −15.4 dB SDR — worse than
  passing the mixture through untouched. The state is now log2(f0), which makes the measurement the
  IDENTITY (the observation is already log2(f0) — no linearisation at all), makes positivity
  structural via f0 = 2^L, and makes constant velocity mean a constant glissando rate in cents.
  Verified against the pre-fix code: the octave-flip fixture left only **40 of 120 frames positive**.
  - **PARAMETER SEMANTICS CHANGED**: `initVarF` is now the variance of log2(f0) in octaves² (default
    4 ≈ ±2 octaves at 1σ), `initVarV` is octaves/frame², `accelVar` is octaves/frame². `baseMeasVar`
    is unchanged — it always described the log2 observation, and the output is still f0 in Hz.
    Callers passing Hz-domain variances must retune.
- Both fixes are mirrored into the Metal lowerings, so CPU↔GPU parity holds on the corrected maths
  rather than on the old.
- **`MarchingCubesMesh.surface` returned a closed but INCONSISTENTLY WOUND mesh** — reported by a
  radiomics consumer verifying against the IBSI-1 digital phantom (divergence volume 437 mm³ against
  IBSI's 556 ± 4, while the AREA agreed at 386.31 vs 388 ± 3). Their diagnosis was holes; it was not.
  Closure was already perfect — every segment shared by exactly two triangles — and the fault was
  orientation: 158 directed edges per random-mask mesh had no opposite twin, so neighbouring facets
  disagreed about which side was out. **Area is unsigned and survives that untouched, which is exactly
  why it hid the fault**, and their per-triangle field-sampling re-orientation could not have fixed it:
  orientation consistency is a topological property of the adjacency graph, not a per-facet vote.
  `surface(...)` now propagates winding across shared edges and fixes each connected component's sign
  to outward; `enclosedVolume` is added for the divergence-theorem volume this unlocks. The sphere
  fixture went from 40% of its analytic volume to 99.6%.
  - **A second defect found while fixing the first, preserved in the header:** the first
    implementation welded vertices by quantised POSITION, which splits shared crossings that two cubes
    compute 1 ULP apart, fragments the adjacency graph and strands the propagation — that draft
    returned the 40% figure. Identity is now grid-edge PROVENANCE, which the record already carries and
    which the project's own metric tests had long since named "the geometric truth".
  - The header's WATERTIGHT claim is corrected to say what it means: closed is not oriented, and a
    closed mesh you cannot take a volume from is a trap when a header says watertight.

## [1.19.0] — 2026-09-02

### Added
- **Spectral correlation + coherence (the cyclostationary lane)** (167 → 168) — a PSD says "there
  is power at f"; only cyclostationary analysis says "there is a MODULATED signal with symbol rate
  α". SCF by cyclic-periodogram averaging over STFT frames (composes with the STFT family), with
  spectral coherence as the scale-free [0,1] surface. Pinned: α in EVEN integer bins (half-bin
  shifts refused, not interpolated away); α = 0 IS the averaged periodogram — the scale anchor that
  catches a mis-shift instantly; no wraparound; zero-power coherence is 0, never NaN. Measured on
  the fixture: BPSK's symbol-rate coherence 1.0 against 0.10 off-cycle and 0.19 for noise at the
  same α — the modulation-vs-noise discrimination the lane exists for.
- **The SDR lane** (163 → 167) — built for HackRF-class operations: ultrafast scanning, RX/TX, and
  full waveform analysis:
  - **Polyphase filterbank channeliser** — the ultrafast-scanning primitive: one pass splits a
    wideband block into N simultaneously-analysed channels (polyphase arms as the new kernel; the
    across-arms DFT composes with the FFT family). Forward-sign DFT pinned by a tone test — which
    caught this very family's first draft using the mirrored sign before it shipped. Startup
    transient reported by the plan. Measured 62 dB channel rejection with the shipped prototype.
  - **CFAR detection (CA + OS variants)** — per-cell adaptive floors from guard-skipped training
    cells. The variants ship together because their failures differ: one fixture pins BOTH that CA
    masks a weaker target inside a stronger one's training ring AND that OS at a stated rank detects
    it — the reason OS exists. The floor output is exactly peak picking's floor buffer:
    CFAR ∘ PeakPicking is the detect-then-refine chain, tested as a composition.
  - **Quadrature FM discriminator** — instantaneous frequency as the angle of x[i]·conj(x[i−1]),
    conjugate order pinned (the other order decodes inverted FSK bits from a system that "works"),
    amplitude immunity pinned, radians/sample with Hz left to the caller.
  - **Root-raised-cosine tap design** (host-only, apply via Batched FIR) — the zero-ISI matched
    cascade is the defining test; singular points use analytic limits; unit-energy normalisation and
    integer group delay stated. The truncation-limited residual ISI is stated in the test rather
    than hidden behind a lucky span.

## [1.18.0] — 2026-09-01

### Added
- **The suggestion abstention floor** — `sc_suggest_families` now labels its own confidence regime: a
  top hit below 40% query coverage returns `confidence: "low"` with an abstention-grade note, because
  "a confident wrong answer is indistinguishable from a confident right one, so a detector that
  guesses costs more than one that abstains" (the consumer who left a resampler unmapped for a week
  on a top-ranked nonsense hit at 30). The floor is honest about its limits — the same 28–36 band has
  held both nonsense and CORRECT top hits in the consumer's evidence, so below it the claim is "rank
  carries little signal here", never "this is wrong". The consumer's FIR-designer case is the pinned
  below-floor test (SC ships FIR apply, not FIR design; the honest answer is that no family covers it).
- **The landing page's live numbers are now gated** (`LandingNumbersSyncTests`) — family count in the
  stats strip, library headline, and the full kind-distribution bars are checked against the
  catalogue, killing the drift class found at the v1.15.0 cut the same way the README table gate
  killed its sibling. Runtime totals (tests/suites) stay hand-trued at cuts, deliberately: a gate
  that guesses is worse than no gate.

### Fixed
- **Two v1.17.0 float64 findings from the requesting consumer's verification, both accepted:**
  - **`precision` was absent from `sc_check_parity`'s declared JSON schema** — the runtime accepted
    and validated it, but a client discovering the tool by schema introspection (the normal MCP
    route) could not find it: "a fix that exists but is not reachable by the normal route", the
    consumer's third instance of that pattern and the argument that has moved every change in this
    thread. Declared, with the same scope wording as the runtime.
  - **The float64 path reported `maxAbsoluteError: 0` on a PASSING check** whose true observed
    maximum was 3.55e-15 — max-over-mismatched-only semantics, a divergence from the float32 doctor
    (which always reported the observed maximum over ALL elements) introduced with the float64 path
    itself. Same misreading as the original narrowing bug by a new route: a pass beside a zero error
    figure reads as bit-identity. The float64 path now mirrors float32 exactly, including the
    relative-error denominator; pinned by a passing-check-reports-true-max test.

## [1.17.0] — 2026-09-01

### Added
- **Doctor-level float64 comparison** — the DECIDED answer (2026-09-01) to the longest-standing
  consumer question, asked three times by the FIRFilters mapping session: every reference value in a
  Double-native package is a Double, and the float32 surface correctly refuses to compare bits it
  would discard, so none of their 20+ mappings could be parity-checked end to end. The decision:
  `SLCompatibilityDoctor.compareDoubleBuffers` judges two float64 buffers at FULL precision — bit
  identity under `exact`, Double bars, and `ulp(n)` counted in DOUBLE ULPs (`slDoubleULPDistance`) —
  while families and lowerings remain float32, a scope the result states in its own `precision`
  field rather than leaving to inference. `sc_check_parity` gains `precision: "float64"`; the
  float32 exact-refusal now names it as the first remedy; unknown precisions refuse per the house
  rule. The pinned defining case is the consumer's own: a 6.66e-16 difference — invisible to any
  float32 path — is seen, measured, and tolerable only under a knowingly-stated double bar.

## [1.16.0] — 2026-09-01

### Added
- **The tracking lane** (159 → 163) — the estimator consumer's full outstanding queue, built in one
  cycle with their own trap characterisations pinned as tests:
  - **Linear assignment (gated bipartite matching)** — three consumers hand-roll this shape. The
    OBJECTIVE is the family: maximise feasible pairs first, minimise cost second, with gating
    STRUCTURAL (forbidden = absent edge, never big-M, which only makes bad assignments expensive).
    Ships its own brute-force oracle whose lexicographic ordering forbids the zero-cost empty
    matching — the consumer's reference trap. A THIRD trap surfaced during construction and is
    preserved as a fixture: row-by-row shortest-path assignment steals contested columns under
    gating (max cardinality survives, min cost does not); the solver augments globally from every
    unmatched row, which the 60-trial brute-force cross-check now confirms. Host-only by design —
    the solve is sequential; the parallel work is the caller's cost matrix, which composes.
  - **Spectral peak picking** — floored local maxima with log-parabolic refinement. The floor is
    LOAD-BEARING (without it a tracker can never miss a detection and a dead track gets dragged by
    noise at shrinking covariance — the consumer's failure statement, kept); the plateau test is
    asymmetric so a flat top is one peak; an exact log-parabola's position is recovered to float
    precision, test-pinned. Finds WHICH frequencies to point Goertzel/BatchedDTFT at.
  - **Batched EKF predict (per-track transition)** — the narrowed remainder after the consumer's own
    correction (their glide model fits BatchedEKF as shipped). Same conventions verbatim, F becomes
    a per-track buffer; bit-exact agreement with BatchedEKF under a replicated F is a test.
  - **Phase unwrap (predictive + sequential)** — both forms because they fail DIFFERENTLY: a glitch
    corrupts one predictive output and every later sequential output, pinned side by side as facts
    of the forms. princarg round-half-to-even, shared with the complex-onset family.

## [1.15.0] — 2026-09-01

### Added
- **Savitzky–Golay smooth/derivative** (158 → 159) — batched, with POLYNOMIAL-CONSISTENT edges. The
  requested Hampel companion turned out to be half-shipped: the Hampel identifier has been in the
  catalogue since the robust lane, so the genuine gap was S–G itself. The consumer's own upgrade doc
  had correctly ruled the single-signal interior "Correlation with time-reversed taps — never a gap";
  what no family covered was the edges (a different weight row per boundary position — not a
  fixed-tap correlation) and the batch fused with them. Pinned: degree-≤p polynomials pass through
  EXACTLY including edges; a ramp's edge derivative is exact where the common reflection policy
  collapses it toward zero; d!/h^d scaling with h a real parameter; measured 1.85× peak retention vs
  a same-width boxcar. Robust smoothing = Hampel ∘ SavitzkyGolay by composition, no fused kernel.

### Fixed
- **`ResamplePolyphase`'s GPU kernel could overflow its position product** — `i·M` in 32-bit
  overflows once outCount·M exceeds 2³², i.e. a long file resampled at a large reduced M (a
  ten-minute render through the VoiceMorph pitch path's rational approximations is enough). Found
  while wiring the consumer estate; the CPU reference always used 64-bit positions, so the two sides
  were identical only until the file got long. The kernel now computes positions in `ulong`;
  parity re-verified (1.2e-6 maxAbs, unchanged).
- **The README family table had rotted to the point of misinformation** — a consumer diffing
  `sc_list_families` against it found 141 of 158 canonical family names absent (the table had 73 rows
  of mostly non-canonical shorthand). Regenerated mechanically from `KernelFamilyCatalogue.all` (158
  rows, canonical names, kind/dims/variants from code) and GATED: `ReadmeFamilyTableSyncTests` now
  requires every catalogue name to appear verbatim and the stated count to match — the same medicine
  as the symbol index and the landing-page zoo matrix. Reported by a consumer; the gate is the fix,
  the regeneration only the symptom relief.


## [1.14.0] — 2026-09-01

### Added
- **The audio-estate lane** (151 → 158): seven families from a file-level survey of the consumer audio
  estate (a 32k-line memo editor, a stem splitter, two AUv3s, a masker engine, a synth) — each traced to
  hand-rolled call sites or a consumer roadmap's explicit ask before being declared a gap:
  - **Batched LPC (Levinson–Durbin + all-pole envelope)** — the estate hand-rolls it FIVE times; the
    train↔infer conformance contract names LPC-24. Sign convention pinned by an AR(2) test that cannot
    pass negated; silence yields zeros not NaN; an unstable reflection coefficient freezes the recursion
    at the last stable order.
  - **Sobel 2D magnitude** — a consumer plan's top priority verbatim: its MPS onset detector was "the
    only unverified GPU path". Replicate borders stated and pinned (the convention that silently
    diverges between implementations).
  - **Polyphase windowed-sinc resample** — five linear-interpolation resamplers replaced by one with
    exact rational positions (no phase drift, pinned on 100k samples), per-position kernel normalisation
    (DC at unity), and 99.7 dB measured interior SNR at 44100→48000.
  - **True peak (BS.1770-4 method)** — the estate meters LUFS twice and inter-sample peaks nowhere. 4×
    oversampling via the SAME windowed-sinc kernel — one interpolator, two families — with the honesty
    note that the informative Annex 2 filter is not claimed. The fs/4-at-π/4 case (0.707 sample peak,
    1.0 true peak) is pinned.
  - **Batched attack/release envelope follower** — the recurrence rewritten across vocoder banks, the
    cochlear analyser, and a synth's carrier gate; previous-envelope branch choice, zero initial state,
    and the coefficient formula all pinned.
  - **Gammatone/ERB band energies** — roadmap-requested, with the requester's own −24 dB
    normalisation surprise as the cautionary tale: ERB(1 kHz) = 132.639 Hz asserted to the digit,
    ERB-rate spacing, Patterson's 1.019 factor, area normalisation an explicit option.
  - **Nearest-centroid assignment** — asked for independently by two consumers (DUET spatial
    clustering; drum-piece peeling). Lowest-index tie-break by construction; the update step is
    deliberately absent because assignments are labels and labels feed the fused labelwise scatter.

## [1.13.0] — 2026-09-01

### Added
- **The audio-analysis lane for percussion discrimination** (149 → 151), requested by a drum-classification
  consumer whose two independent models failed the same held-out kick/conga discrimination — traced to
  linear-frequency smearing below 100 Hz, not to either model:
  - **Constant-Q / Variable-Q spectrogram** — per-bin Q-matched window lengths on a log-frequency axis;
    the principled fix for the fixed-window STFT's single time-frequency tradeoff. γ = 0 is constant-Q
    BIT-EXACTLY (test-pinned); the `maxWindow` clamp is honest (clamped bins are reported and run at
    reduced Q rather than silently pretending). The binding-gap check is recorded in the header:
    `BatchedDTFT` (unframed, one length), `Goertzel`/`Chromagram` (framed, one shared length) and `STFT`
    all near-miss this shape. The marquee test resolves 55 Hz and 65.4 Hz simultaneous tones — three
    semitones, kick-versus-conga territory — into distinct local maxima. GPU parity measured:
    3.0e-7 absolute / 2.9e-5 relative; the contract states a 5e-5/5e-4 bar with the measurement in its
    rationale.
  - **Complex-domain onset functions (pd / wpd / nwpd / cd / rcd)** — the five classical phase-aware
    ODFs over a complex STFT, for the magnitude-flux blind spot: a second hit entering DURING another's
    ring. princarg-wrapped (a steady tone crossing ±π never fires, test-pinned); rectification pinned
    (an offset that plain cd counts, rcd must ignore); frames 0–1 are 0 by definition rather than
    fabricated history. GPU parity measured across all five variants: 4.8e-7 relative.
  - **A trap found by the family's own tests, stated rather than patched:** the atan2 phase of an
    EXACTLY-zero bin is sign-bit garbage (0, π or −π), and pd — the one unweighted variant — reads it
    at full scale. That is pd's documented weakness in the onset literature, reproduced faithfully and
    pinned by a test that also shows wpd staying clean on the same spectrum; the guide steers
    silent-bin spectra to the weighted variants.

## [1.12.0] — 2026-08-31

### Added
- **The fused labelwise scatter** (148 → 149) — per-label bounding box + centroid + voxel count + intensity
  statistics from ONE traversal of a label volume; the highest-value outstanding consumer request, with the
  measurement attached: the requesting audit found the same 512³ labelmap swept 5–6 times per refresh and one
  site recomputing a per-label bbox inside a per-label loop, ~8×10⁹ voxel reads for what a single pass yields.
  `LabelwiseReduction` covered the intensity half; the geometric half is what kept forcing traversals.
  - **Wanted labels are explicit** — background (id 0) has no hidden special case; ask for it and it is
    counted. A host-built dense id→slot table routes each voxel in O(1).
  - **An absent label reports nil bbox and NIL CENTROID — never (0, 0, 0)**, which is a plausible position at
    the volume origin that downstream code will happily draw a marker at. Same reasoning as `SurfaceDistance`
    returning nil for an empty mask; pinned by a test.
  - **Bbox and centroid are in ABSOLUTE volume voxel coordinates — a contract, pinned by a test with the
    label in the far octant of an asymmetric volume.** The consumer pattern is crop-to-bbox-then-compute;
    positions computed on the crop are crop-relative and the bbox min is the origin that restores them, so
    the origin must be recoverable from this output alone. (Requested by the NeuroAtlas consumer after
    fixing exactly this class of bug — a discarded crop origin rendering the wrong anatomy at full
    confidence.)
  - **Exact and inexact fields are stated per field and TESTED to the claim:** count and bbox are
    blocking-invariant and bit-exact; centroid and intensity sums are fixed-order float folds, deterministic
    per blocking. Variance is clamped at zero (the `RollingStats` trap).
  - **The GPU form is two stages with NO atomics** — per-block private partials (each voxel read once,
    nothing shared), then a fixed ascending-block fold per label. Float atomics would make the result depend
    on thread completion order; this is reproducible by construction, and the CPU reference computes the
    blocked form identically so parity is not an accident of ordering. Exact fields verified bit-equal on GPU.

### Fixed
- **`LabelwiseReduction` emitted NEGATIVE variance on near-constant input** — latent since the family shipped,
  found by the fused scatter's cross-validation against it. `E[x²] − mean²` cancels below zero in float32; a
  negative variance is impossible as a statistic and becomes NaN at the consumer's first sqrt. Clamped at zero
  in both the CPU reference and the GPU lowering, with a regression test. (The same cross-validation first
  caught this changelog's author misreading the family's own output layout — the accumulator comment says
  sum/sumSq, the finalisation divides to mean/variance. Both catches are what cross-validating against the
  existing family is FOR.)


## [1.11.0] — 2026-08-28

Minor, by the rule: four additive families (the convolution-inference lane, 144 → 148) plus new public
API (`match:` on `sc_list_families`, the retrofitted detection parityContracts).

### Added
- **`sc_list_families` gains `match: "wholeToken"`** — exact token equality alongside the default prefix
  matching, for NEGATIVE claims, where a prefix hit is a false verdict: a consumer's doc checker asked "is
  there an LU family?" and got seven prefix hits back (Lucas-Kanade, Lucy, luminance, `lut`) as evidence
  against a true claim. Whole-token takes LU 7 → 1, and the 1 is the genuine falsifier. Tokens are maximal
  alphanumeric runs, deliberately NOT hump-split — the first draft split camelCase and manufactured a phantom
  "LU" from Leaky·Re·LU, the exact false-verdict class being removed. Unknown match modes refuse.
- **The convolution-inference lane** (144 → 148) — the ops a ported nnU-Net / nnDetection trunk runs through,
  so detection can run locally on Metal through verified kernels. PyTorch conventions throughout, and the two
  that kill ports SILENTLY are test-pinned rather than documented:
  - **Conv3D** — multi-channel dense, channels-first `[Cout][Cin][kD][kH][kW]` weights so checkpoint tensors
    drop in without a transpose pass; CROSS-CORRELATION (kernel not flipped), which is what PyTorch's "conv"
    is — a flipped implementation passes every symmetric test ever written, so the pin uses an asymmetric
    delta. Zero padding, floor-division extents, per-output-channel bias.
  - **Transposed Conv3D** — ConvTranspose semantics including `outputPadding` (dropping it shifts every
    skip-connection concat by a voxel in a network that still runs), weights `[Cin][Cout][k…]` — Cin FIRST,
    PyTorch's own asymmetry, kept because "normalising" it is how a decoder produces plausible garbage.
    Gather form: same arithmetic as the textbook scatter, no atomics, no races. The load-bearing test is the
    ADJOINT IDENTITY ⟨conv(x),y⟩ = ⟨x,convᵀ(y)⟩ on a non-square, strided, padded, multi-channel
    configuration — it caught its own author before anyone else: a "helpful" weight permutation in the first
    draft broke it by 100%, because ConvTranspose's `[in][out]` IS conv's `[out][in]` and the same bytes serve
    both.
  - **Instance norm 3D** — nnU-Net's normaliser: per-channel spatial statistics, **eps inside the sqrt** and
    **biased variance**, both pinned by arithmetic chosen so no tolerance can blur which convention is
    implemented (σ²=3, ε=1 separates the eps conventions by 37%). A constant channel yields β, finite. The
    eps test also caught its author: the first "variance 3" vector had variance 10/3.
  - **LeakyReLU** — slope as a real parameter (0 = ReLU, 1 = identity, both asserted). Exact GPU parity,
    truthfully for once: no accumulation, a compare and a multiply round identically.
- **Measured parity contracts retrofitted to `BoxIoU3D` and `ROIAlign3D`** — requested by the adopter wiring
  the detection bridge, who found the house rule (gate every adopted op behind a stated tolerance)
  unfollowable for the two v1.7.0 families that predate `SLParityContract`. The bars are measured, not
  reasoned: IoU came back **bit-exact over 90,000 pairs** (fixed-order per-pair arithmetic, no reduction),
  stated as default-float anyway because FMA contraction is compiler-discretionary; ROI-Align measured
  **9.5e-7 absolute / 256 ULP** at samplingRatio 2 — inside default float's absolute bound and two orders of
  magnitude past "≤1 ULP, it's just FMA", which is why the rationale warns against a ULP-tier bar.


## [1.10.4] — 2026-08-28

### Added
- **The mirrored `BatchedCorrelation` binding** — `crossCorrelationBatchMirrored`: the SHARED reference on `a`
  (unshifted), each per-row signal shifted, which is the single-pair consumer convention batched. Built to a
  consumer's falsifiable acceptance criterion, which is the test verbatim: every row **bit-identical** (`==`,
  not tolerance) to `CorrelationReference.crossCorrelation(a: sharedReference, b: signal_j)`. Their pinned
  delay-convention test is included batched — shared AIF, signal row d delayed by d, row d's argmax == d — and
  the footgun this variant removes is kept as an executable demonstration in the same test: the ORIGINAL
  binding on identical data pins every argmax to 0, silently. Asked for independently by two consumers
  (perfusion Tmax: shared AIF × per-voxel TACs). GPU parity is the family's own stated bar (default float,
  FMA-drift expected cause), measured at ≤1.7e-6 — the consumer explicitly declined the forbid-FMA trade,
  since an integer-lag argmax cannot move at that delta except on a pathological tie.


## [1.10.3] — 2026-08-28

Fixes to fixes: everything here was found by consumers deliberately attacking the 1.10.2 cut, some of it
within hours of the guard it attacks being written. 1.10.2 shipped mid-stream, so these landed one release
later than intended — the honest sequencing, since a published tag is never moved.

### Fixed
- **The `exact` narrowing guard's own defects.** It refused two IDENTICAL Double arrays (it keyed on
  float32-representability; it now keys on CONCEALMENT — pairs that differ as supplied and become equal as
  float32, the only pairs the narrowing can hide; identical inputs pass, visible differences fail honestly).
  Its prescribed remedy was unfollowable — the `absrel` bounds existed under `absolute:`/`relative:` but other
  spellings were silently dropped, so a working feature read as missing: aliases accepted, effective bounds
  echoed in every result (`absoluteBound`/`relativeBound`, `ulps`), unread arguments named in
  `ignoredArguments`, refusal text names the parameters. And an empty comparison now refuses instead of
  returning the `compatible: true` that hides a harness which failed to populate its arrays.
- **`sc_detect_in_code` could not see stateful recurrences, and misprescribed one.** A per-bin Kalman loop (an
  exact match for `Spectral Kalman denoiser`) was silent; an array-form IIR Direct Form I returned `MatMul`
  at 68 — a wrong prescription, since an IIR cannot be parallelised that way. Two shape signatures added (the
  scalar Kalman recurrence; Direct Form I by feedforward-plus-feedback-subtract) and a matmul veto on `-=` of
  products: a dense product never subtract-accumulates, and never reads its own output at a negative offset.
  The three consumer repros are the regression tests, verbatim.
- **`BatchedCorrelation`'s operand roles stated where they bite.** The batched family shifts the SHARED
  reference; the single-pair consumer convention shifts the per-signal operand, and the two are not related by
  swapping arguments. A consumer adopting it for perfusion Tmax — the use its own keywords advertise — got
  argmax 0 for every voxel, silently. Guide entry, family header and this line now say which operand shifts;
  a mirrored-binding variant is the top open consumer request, now asked for by two consumers independently.
- **`sc_suggest_families` score semantics stated in the tool description:** normalised query-token→keyword
  coverage, comparable across queries as coverage — NOT shape exactness; a verbatim matchedShape hit can score
  low. Rank is the signal. (A consumer misread 24-on-an-exact-match as a weak match and had to correct a
  committed doc.)
- **The 1.10.1 build-ambiguity note**, offered by the consumer who nearly recorded the ambiguity as normal:
  two differently-behaving binaries both reported `1.10.1` during that release's re-cut. `buildCommit`
  prevents recurrence; binaries predating it cannot be disambiguated retroactively — upgrade rather than
  reason about which build you hold.

### Added
- `CONSUMER_FEEDBACK_INBOX.md` brought fully current: the Kalman audit and the narrowing bug resolved with
  attribution and four independent reproductions; the guard-defect trio resolved; new OPEN entries for the
  detector's remaining filter-shape silences, the FIR-design misranking, the `contains` substring collisions,
  three estimation gaps (per-track transition EKF predict, windowed argmax, phase unwrap against a
  prediction), and the float64 roadmap question — escalated as a product decision.

## [1.10.2] — 2026-08-28

### Added
- **`CONSUMER_FEEDBACK_INBOX.md`** — the standing consumer-feedback queue, authored by the AssistantApp
  consumer session and landed here with its history: bugs and requests with repro and downstream cost
  attached, resolved entries kept rather than deleted so a recurring defect class is visible as one.
  `AGENTS.md` points at it. The Kalman audit (five defects, one class, one retraction with its lesson) and
  the narrowing bug are filed as resolved against this release.
- **Seven estimation/tracking families** (137 → 144), requested by a consumer auditing a Kalman/prosody
  package. Each exists because its naive form fails in a specific, silent way:
  - **Batched small-dense EKF** — the generalisation of the hard-coded 2-state `Harmonic-frequency EKF`. The
    update is in **Joseph form**, and that is the family: the textbook `P⁺ = (I − KH)P` is algebraically
    correct and not symmetric by construction, so rounding drifts the covariance indefinite, the gain is then
    computed from a negative variance, and the filter diverges while every intermediate value still looks like
    a number. Joseph form is a sum of congruence products — symmetric and PSD for ANY gain, not just the
    optimal one.
  - **IMM mixing step** — including the between-mode **spread term**, which is dropped often because the mixed
    mean looks right without it. Dropping it makes the filter report the average of the modes' confidences
    while ignoring that they disagree, so it is overconfident exactly when an IMM should be widening. Measured:
    an order of magnitude too narrow on conflicting modes. A mode whose probability collapses keeps its own
    state rather than taking every other mode down with a NaN.
  - **Particle resampling** — systematic and stratified (genuinely different: one draw versus one per stratum),
    with the **ESS gate that decides not to resample**, since resampling is variance-increasing and a healthy
    cloud loses diversity for nothing. The cumulative-weight walk is clamped and the final value forced to
    exactly 1 — in float it lands a few ULP either side, and below 1 the last threshold walks off the array.
    Total depletion is reported rather than divided.
  - **RTS smoother backward step** — the predicted-covariance inverse fails where the filter is working BEST,
    since a confident prediction drives it towards singular, so a smoother tested only on noisy data never
    sees it. The smoothed variance is floored at zero: unlike Joseph form this expression has no congruence
    structure, and float underflow on a legitimate reduction in uncertainty can take it negative.
  - **Hampel identifier** — and the failure that matters: on a flat stretch every sample equals the median, MAD
    is exactly zero, the threshold is zero, and every sample differing by one ULP becomes an outlier. The
    filter deletes the quietest parts of the signal, hardest where the data is cleanest. Zero dispersion is
    absence of evidence, not evidence of a spike. The 1.4826 Gaussian consistency constant is applied and
    documented — without it a caller's `sigmas` means something 1.5× tighter than they think.
  - **Scaled sigma points + unscented transform** — reporting that W₀ᶜ is NEGATIVE for the usual small α, which
    is what lets the reconstruction go indefinite where Joseph form cannot.
  - **Square-root covariance update** — the structural answer: carry S with P = S·Sᵀ and a covariance
    **cannot** be indefinite, and a downdate that would create one fails visibly instead of producing a
    negative variance downstream.

  **A measurement that came out of testing, not from the literature:** at the textbook α = 1e-3 the sigma-point
  weights reach ±9.7×10⁵ and must sum to exactly 1. In float32 they sum to **0.969 — a 3% error before any data
  is touched**; in Double, 1.0000000001. That is not a defect in this implementation, it is what α = 1e-3 costs
  in single precision, and it is a concrete answer to the float64 constituency question a consumer raised.
  α ≈ 1 keeps the magnitudes near unity and the sum exact to 1e-7.

### Fixed
- **Five MCP-surface defects, all one failure wearing five hats: answering a question that was not asked,
  without saying so.** Reported by two consumer sessions against shipped 1.10.1, each verified here before
  being acted on.
  - **A false PASS on narrowed Doubles.** JSON numbers arrive as Double; the whole parity surface is Float.
    Two Doubles differing at 2e-16 became the same Float, and the doctor then reported bit-identity with
    `maxAbsoluteError: 0` **under `exact`** — a pass manufactured by discarding the bits in question.
    Reproduced independently three times, once from a real float64-vs-float32 Kalman recurrence rather than a
    synthetic pair. This was the sharpest possible contradiction of the substrate's own position, since the
    same binary refuses an unknown tolerance with *"silently substituting one would report a pass under a bar
    you did not ask for"*. Now: **refused under `exact`** — bits discarded on the way in cannot be compared, so
    a pass would mean "identical as far as I looked" — and under any other policy the response carries
    `precisionWarning` and `maxTrueDifferenceBeforeNarrowing`, the number the float32 path can no longer see.
    Values that ARE exactly representable are not flagged, so the warning stays a signal.
  - **`sc_emit_kernel` silently ignored `family`**, returning the affine specimen for any name including a
    nonsense one, while the `kernel` path refused unknown names helpfully. Now refused, pointing at
    `sc_list_families` and the `symbols` field that names the real lowering entry point.
  - **`sc_verification_report` silently ignored `subject`**, captioning every report "reference vs candidate".
    Now honoured, and any argument the tool does not read is named back in `ignoredArguments` — an argument
    that vanishes without trace is how this and `family` went unnoticed for a release.
  - **One report stated two different mismatch counts**, and eight of the nine rows it flagged as divergences
    carried text saying they agreed under the applied policy. Two different questions were being answered with
    one number: `diagnoseBuffers` enumerates every element that is not BIT-IDENTICAL (it applies no policy —
    explaining a cause is useful either way), while `compareFloatBuffers` applies the stated tolerance.
    `mismatchedElementCount` is now the policy-filtered count, matching `sc_check_parity` on identical input;
    the enumeration is reported as `nonIdenticalElementCount`; and rows that differ but pass now say
    "within tolerance" instead of being flagged.
  - **The second hat, caught by the reporting consumer's own reframing and missed by the first fix:**
    `sc_ulp_distance` returned `ulpDistance: 0` — documented as IDENTICAL — for two genuinely distinct
    Doubles, echoing both back as the same narrowed float. The float32 answer is legitimate; the silence was
    not. It now reports `identicalAtSuppliedPrecision: false` with the true difference when 0-as-float32
    covers values that differ as supplied. Exactly-representable inputs stay silent, so the warning remains a
    signal.
  - **The `?? Float.nan` fallback is gone.** A non-numeric array element used to become NaN silently, moving
    the error from "your input was not numeric" to a numeric diagnostic blaming values the caller never sent.
    A non-numeric element now refuses the whole array. Named by the consumer who read the function: it was
    called `doubles`, returned `[Float]`, and invented NaNs — three lies in four lines.
  - **`ulp1` was emitted by `sc_zoo` and refused by `sc_check_parity`.** The `ulpN` spelling is now accepted —
    refusing an unknown policy is a principle, refusing your own output is a bug wearing that principle's
    clothes. A genuinely unknown policy is still refused, and the message now names the spelling it accepts.


## [1.10.1] — 2026-08-28

Patch, deliberately: the two families catalogued here were already IMPLEMENTED and shipping in
1.10.0 — their code, contracts, tests and compile-sweep coverage all went out in that release. What
changed is catalogue metadata, so nothing was added to the public `SL*` surface. A metadata correction
plus a bug fix is what patch means. (1.10.0 was a minor for the opposite reason: twenty families whose
implementations were genuinely new.)

### Added
- **`BoundsReduce` and `SpringElectricalLayout` are now catalogue families** (130 → 132). Both shipped in
  1.10.0 as complete implementations — contract, tests, compile-sweep coverage — that the catalogue could not
  see, and both were held in `FamilySymbolIndex.pendingCatalogue` with a stated reason rather than quietly
  omitted. They are the reason that list existed; **it is now empty**, which under the gate means every
  kernel-emitting implementation in the package is accounted for by exactly one catalogue entry.
  - **Bounds reduce 2D** — the axis-aligned bounding box of a scattered point set, for zoom-to-fit and
    viewport culling. NaN coordinates are skipped rather than poisoning the result, and an empty input yields
    `[+inf, +inf, -inf, -inf]` rather than a silently plausible zero box.
  - **Spring-electrical layout step** — one annealed force step: all-pairs repulsion, CSR-neighbour
    attraction, gravity toward a centre so disconnected components cannot drift off, and a clamp to the canvas.
    Catalogued as its own family rather than folded into `Force-directed graph layout`, because it is not the
    same operation: that one takes an edge list and has neither gravity nor bounds.


- **Five families from a consumer build queue** (132 → 137), each verified absent from the catalogue AND the
  source before being written — the last four defects were families that existed but were invisible, so
  "grep-confirmed absent" now means both lists.
  - **Dense optical flow (Lucas–Kanade)** — per-pixel motion, gated on the structure tensor's smaller
    eigenvalue, composing on the existing `Symmetric 2×2 analytic eigenvalues`. The gate is the family: on an
    edge the flow ALONG the edge is physically unrecoverable (the aperture problem), and solving anyway divides
    by a near-zero determinant and returns a large, confident, meaningless velocity — which downstream reads as
    fast motion rather than as no information. Invalid pixels report zero and say so; on a real frame pair most
    of the image is untrackable, and `validFraction` states that rather than filling it in.
  - **N-channel beamforming** — the M-microphone generalisation of the two-channel MVDR pair. Delay-and-sum
    with interpolated fractional delays (nearest-sample rounding costs ~30° of steering phase at 8 kHz), plus
    superdirective weights with diagonal loading. Measured on 4 sensors at 3 cm and 150 Hz, all three regimes
    are pinned: unregularised it **refuses** (R is not positive-definite at float precision) rather than
    fabricating a design; barely regularised it returns weights of ±111 for a unit-response array with
    white-noise gain ≈ 0 — the classic superdirective disaster, a beautiful beampattern that amplifies sensor
    noise ~100×; sensibly loaded the weights sum to 1 and the noise gain turns favourable. The gain is returned
    because a design cannot be judged without it.
  - **Discrete wavelet transform** — orthonormal filter bank, forward/inverse/multilevel, Haar and D4. Perfect
    reconstruction depends on the filters AND the boundary convention AND the decimation together; getting one
    wrong is correct in the middle and wrong at the edges, which a round-trip checked only in aggregate passes.
    The round-trip test therefore asserts the boundary samples by name.
  - **Analytic signal / Hilbert transform** — and the bug it exists to prevent: **DC and Nyquist must not be
    doubled.** They are their own conjugate mirror, and doubling them adds an offset that looks like a
    plausible slow drift rather than a mistake. Tested with a large DC term, where a doubled bin is unmissable.
  - **2D phase correlation** — normalised cross-power, with the circular peak **unwrapped** to a signed shift.
    Returning the raw index is right for small positive shifts and wrong for every negative one, and being
    right half the time is what lets it survive a careless test.

### Fixed
- **`sc_version` now reports the BUILD, not just the version.** Two sessions in one day lost time to a question
  the tool could not answer: *which build am I talking to?* The semantic version does not settle it — a binary
  reporting 1.10.1 may predate a fix that also shipped in 1.10.1, and a running MCP server keeps whatever
  binary it started with, so a rebuild on disk changes nothing for an already-connected client. The response
  now carries `buildCommit` and `familyCount`. `buildCommit` is stamped into the source immediately before a
  release build and reverted after, so the committed value is always `"unknown"` — and `"unknown"` is not a
  gap in the answer, it IS the answer: you are running a local build, not a released artefact.
- **`sc_detect_in_code` was prescribing the wrong family, and was blind to most of the catalogue.** Both
  reported by the AssistantApp DICOM/NeuroAtlas consumer, who scored the detector against the shapes their
  codebase actually contains and got **1 correct hit in 7**. Verified here before being acted on.
  - **The wrong prescription.** A canonical clamped 3×3 convolution — the `Stencil` family's own documented
    `matchedShape`, verbatim — came back as `MatMul (naive + threadgroup-tiled)` at 68%, with `Stencil`
    absent. Worse than a miss: acting on it replaces a convolution with a matrix multiply. The cause is that
    a stencil genuinely CONTAINS a matmul's `+= a[…]·b[…]`, so requiring more of the matmul cannot separate
    them. Signatures now carry a **veto**: a dense product never clamps its indices, so a clamped source index
    rules the matmul out, and a shape-based `Stencil` signature recognises the convolution that names itself
    nothing. The name-based signature only ever fired on code that said "sobel" or "gaussian blur".
  - **The coverage bias.** Signatures were almost all 1-D signal shapes, so pointing the detector at a
    medical-imaging codebase returned near-silence — which reads as "nothing here to replace" rather than
    "the detector cannot see this", and is why that consumer's audit had to be done by hand. Added shape-based
    signatures for `Pairwise squared-distance`, `Resize`, `Resample affine`, `Connected components 2D`,
    `HU-band classification cascade`, `Bounds reduce 2D` and `Integer-exact histogram` — every one already
    catalogued, none previously visible. The consumer's seven probes now score **7 of 7**, and are kept as a
    regression set rather than scattered cases, because the failure was coverage.
  - A family is now reported **once**, on its strongest evidence, rather than once per matching signature.
  - Widening coverage introduced a false positive of exactly the kind being fixed — `counts[p.group]++`
    matched the histogram signature, which would prescribe a GPU intensity histogram for tallying objects by
    a field. Caught by a false-positive control, not by review; `counts` is no longer accepted as a histogram
    array name while `hist`/`bins` still are.

- **A single-channel FIR was still being prescribed as a matmul.** Reported against v1.10.1 — not a stale
  binary; the consumer had already ruled that out and I wrongly assumed otherwise — with a verbatim
  Savitzky–Golay smoother that came back as `MatMul` at 68% and nothing else. The 1.10.1 veto keys on a
  clamped index, and a 1-D filter has no clamped 2-D neighbourhood to trip it. Meanwhile the existing
  Correlation signature keys on the literal token `lag`, so it only ever fired on code that already used that
  word, and a textbook FIR calls its index `k`. This is the most common 1-D signal shape in existence, on the
  filtering code the detector should be strongest on.
  The shape signal is a **symmetric offset range** — `for k in -m...m` — which a dense product never has: a
  matmul indexes with a row stride, a filter slides by pure addition. That now both recognises the filter and
  vetoes the matmul, with a further veto keeping it apart from the stencil, which also loops symmetrically but
  clamps.
- **Compile-sweep coverage now has a gate.** It had none, and lapsed twice in one day — sixteen lowerings
  outside it when the medical-imaging lane landed, five more with the tracking lane. Adding a family does not
  force its registration and the sweep reports a healthy-looking number either way. The new assertion is the
  same shape as the catalogue gate: every kernel-emitting type must appear in `KernelCompileAllTests`. It
  matters most where nobody looks — a family's GPU parity test dispatches through a harness that returns nil
  without a Metal device, so on Linux CI an unregistered lowering has no compile coverage at all. Verified to
  fail on a deliberately unregistered lowering. Sweep: 192 lowerings, 333 programs.
- `TermMatchTests` asserted that "hilbert" returns nothing, as its proof that a negative answer is
  trustworthy. It went red the moment the analytic-signal family landed — the test doing its job. Re-pointed at
  `hough` and `ransac`, verified absent from catalogue and guide, and it now also asserts that "hilbert" IS
  findable.

## [1.10.0] — 2026-08-27

### Added
- **`FamilySymbolIndex` — the map from a catalogue family to the code that implements it, and a gate on the axis
  nothing was watching.** Two things, and the second is why it is a test rather than a document.

  **Discovery.** `sc_suggest_families` could say WHICH family fits and then left the caller to grep for the entry
  point. Both it and `sc_list_families` now return the call signatures — reference, contract and lowering — so a
  suggestion carries the call you actually write.

  **A gate on catalogue↔implementation drift.** The catalogue was found to have drifted from the source in both
  directions, four times, and none of it was catchable by an existing guard:
  - `DistanceTransform` catalogued **twice** under two different names — one implementation, two families
    reported by `sc_list_families`, shipped that way for months.
  - `AnisotropicEDT3D` catalogued **zero** times despite a contract, three lowerings, three compile-all
    registrations and its own tests.
  - Then, hours after that fix, two sessions independently catalogued it **again** under different wording and
    nearly shipped the first defect a second time.
  - `BoundsReduce` and `SpringElectricalLayout` — found by this index's own check, and `Gather3D`,
    `Scatter1D`, `Scatter2D`, `Scatter3D`, found only after the check itself was widened, and now listed in
    `pendingCatalogue` with reasons rather than silently ignored, awaiting a decision on whether each is a
    public family or an internal primitive.

  `FamilyUsageGuideTests` checks catalogue↔guide in both directions and is structurally blind to all of it: a
  PAIR of entries describing nothing is perfectly self-consistent, and an implementation with NEITHER entry has
  nothing to contradict. Text cannot watch the axis either — three name/description-similarity sweeps were tried
  and all three were wrong in both directions, one flagging 22 mostly-false candidates while missing the real
  defect. The near-miss is the clearest case: the two duplicate names shared no distinctive substring, so no
  `uniq` check could ever have seen it. **The duplication was semantic, not textual.**

  The gate asserts every catalogue entry resolves to declared types with the recorded signatures, every
  KERNEL-EMITTING implementation is claimed by exactly one entry, and nothing is claimed twice.

  **"Emits a kernel" rather than "declares a contract" is load-bearing, and the first version got it wrong.**
  Keying on the contract walked straight past four stranded gather/scatter lowerings: they emit real kernels,
  declare no contract, and the catalogue NAMED them all along — the entries read `Gather1D / Scatter1D` and
  `Gather2D/3D / Scatter2D/3D` while the index claimed one implementation of each pair. Emitting a program is
  the property that makes the catalogue responsible for something; declaring a contract is a narrower habit
  that not every kernel follows. Found by auditing every function in the package that returns an
  `SLBackendProgram` — 188 of them — against both the catalogue and the compile sweep, rather than trusting
  the gate that had just gone green. An
  implementation that is deliberately not a family must be listed with a REASON — silence is not an option, so a
  new family cannot be added without the catalogue noticing. All three assertions were **verified to fail on the
  defect they claim to catch** before being committed against the fix.

  Signatures are generated by the same scanner the test re-runs, so a renamed argument label makes the file stale
  and the build red. Building it caught a bug in the scanner itself: a defaulted tuple parameter
  (`spacing: (x: Float, y: Float, z: Float) = (1, 1, 1)`) contains closing parens that are not the end of the
  parameter list, and terminating on the first `)` had silently recorded a ten-parameter function as a
  six-parameter one — the exact confident-wrong output the index exists to prevent, found only by deliberately
  breaking it.

- **Three FIR design/analysis families** (for the FIRFilters package — filter design, multichannel convolution
  and response grading). Catalogue 127 → 130:
  - **`BatchedFIR`** — many signals through ONE shared FIR filter, one thread per (output sample, channel).
    This is a **binding** gap, not a new arithmetic, and the family says so: a *single-channel* FIR convolution
    is already expressible with the shipped `Correlation` family by correlating the TIME-REVERSED taps against
    the signal — exactly what a vDSP-based direct-form convolver does when it hands reversed taps to
    `vDSP_conv`. What no shipped family expresses is the batch axis: `BatchedCorrelation` binds the per-row
    buffer as the SHORT operand against one shared LONGER reference, and multichannel FIR needs the inverse —
    shared SHORT filter, per-row LONG signal. So filtering B channels through one filter meant B host
    dispatches, precisely the case where the GPU pays off (HRTF/ambisonic decode banks, multiband splits).
    Each row is pinned **bit-identical** to the reversed-tap `CorrelationReference`, which is what lets the
    family inherit that family's tolerance story rather than argue a weaker one of its own — and that required
    accumulating the taps **descending**, since ascending k visits the same products in the opposite order and
    measured ~1 ULP away (float addition is not associative). Boundary stated plainly: taps reading before the
    row start are skipped, not zero-padded from a history buffer, so a streaming caller still owns its overlap.
  - **`BatchedDTFT`** — the DTFT on an **arbitrary** frequency grid, one thread per frequency, plus the group
    delay τ(ω) = Re{H_d/H} built on the same kernel via optional `n`-weighting. The gap is the grid: the FFT
    family evaluates a uniform power-of-two grid (you take the points it gives you), and Goertzel evaluates a
    handful of single frequencies by a sequential recurrence. Neither serves a dense grid of *chosen*
    frequencies — log-spaced points, exact band edges, or a zoom into one transition region. Pinned against
    the shipped FFT on the one grid where they overlap, which is what proves it is the same transform sampled
    elsewhere. Honest scope: it is O(N·numFreqs) and therefore the **wrong** tool for a uniform full-length
    spectrum — use the FFT for that. Tolerance is the default float bar and **bit-exactness is explicitly not
    claimed**: a sum of float products over per-term transcendentals is exactly the shape a GPU contracts into
    FMAs. At a spectral null the group delay returns 0 as a documented "undefined" rather than dividing by
    ~zero — a stated substitution, not a silent fix.
  - **`PartitionedSpectralMAC`** — the UPOLS inner sum `Y[k] = Σ_p H_p[k]·X_{m−p}[k]` over a frequency-domain
    delay line, one thread per bin. Same shape of gap as `BatchedFIR`: the arithmetic already exists — a
    single complex product is `ComplexMix.multiply`, exactly one term of this sum — but nothing accumulated a
    complex product across a PARTITION axis, so a partitioned convolver ran it as a host loop (the FIRFilters
    implementation this is drawn from does, with an in-source note that it "vectorises cleanly with
    `vDSP_zvmaD`"). Scope is stated rather than implied: the family owns ONLY the parallel core; the FDL
    write, head advance, per-block FFTs and overlap-save tail are sequential and stay on the host, so
    `fdlHead` is a parameter rather than owned state. Positioning is stated too — for ONE stream at typical
    block sizes this is **not** a GPU win, since a command-buffer round-trip costs more than the vDSP MAC it
    replaces; it pays off for long impulse responses (P in the hundreds), offline render, or many
    convolutions at once.
- **Seven volumetric medical-imaging families** for the NeuroAtlas/DICOM modules. Each one exists because its
  naive form fails in a specific way, and each carries a test that pins that failure:
  - **Surface distance metrics (HD / HD95 / ASSD)** — the validation ruler Dice cannot replace. Both point sets
    are supplied in MILLIMETRES, so anisotropic spacing cannot be silently dropped; measuring in voxel units on
    a 0.4/0.4/1.0 mm CT understates a through-plane error by 2.5×. Hausdorff is the max of BOTH directed maxima,
    because a spur of B outside A is invisible from A's side. HD95's two convention axes — scope and
    interpolation rule — are exposed and defaulted to what the clinical literature quotes; a test shows the four
    combinations spanning 0.5 mm to 10 mm on identical inputs. An empty mask returns nil, never the 0 that would
    read as a perfect score.
  - **Joint histogram + mutual information** — the CT↔MR metric. A test demonstrates why it is needed: on an
    inverted-contrast pair that is perfectly aligned, NCC reports −0.99, so a registration maximising NCC moves
    AWAY from the right answer, while MI reports the maximum. Empty bins contribute zero by construction rather
    than the log(0) → NaN the naive expression produces — and since a joint histogram is mostly empty bins, that
    is the normal case, not an edge case. Computed with no atomics: one thread per row, nothing shared.
  - **Oblique ray-cast projection** — the family `VolumeProjection` names in its own header and defers. Fixed
    sample count rather than marching until the ray exits, because a data-dependent trip count makes the fold
    order stop being a function of the parameters. Out-of-volume samples are skipped, not edge-clamped (clamping
    paints a bright rim onto every MIP), and `mean` divides by the in-bounds count (dividing by the requested
    count adds a vignette that is not in the data). Verified to reproduce `VolumeProjection` exactly when the
    ray is set to the Z axis. `samples: 1` makes it a plain oblique reslice, so CPR and rendering share a kernel.
  - **Watershed** — splitting touching structures. Marker-controlled immersion, with the parallel core (the
    steepest-descent pointer field) lowered to a kernel and the flood left as a host priority queue, stated
    plainly: parallel watershed variants do not reproduce the immersion result, and a segmentation that changes
    with scheduling cannot be validated. Ties break on lowest linear index; plateaus flood FIFO within a
    priority level, so a flat region splits down the middle instead of wherever the heap happened to pop.
  - **3D skeletonisation** — vessel centrelines without the Python sidecar. Topology-preserving thinning built
    on a simple-point test computed by direct connected-component labelling inside the 3×3×3 block rather than
    the usual 256-entry octant LUT, which cannot be checked by eye. Six subiterations, because deleting every
    simple point at once removes a two-voxel-wide bar entirely even though each of its voxels is individually
    simple — `simultaneousDeletionSeversBar` keeps that failure as a demonstration.
  - **Mesh decimation (quadric error metric)** — the other half of mesh conditioning; Taubin fixes shape, not
    count. Three traps pinned: the 3×3 optimal-position solve is singular on flat and symmetric geometry (most
    of a medical mesh) and inverting it anyway puts a vertex at 1e18, so it falls back to the midpoint;
    zero-area faces — which marching cubes emits routinely — give a NaN normal that contaminates every incident
    vertex, so they contribute nothing instead; and vᵀQv comes out at −1e−7 in float32 on flat regions, which
    makes a greedy queue rank numerical noise above real candidates, so costs are clamped at zero.
  - **Richardson–Lucy deconvolution** — undoing a known PSF. The denominator is floored: it is exactly zero
    wherever the estimate is zero (every volume border, all the air around the patient), so without the floor
    the method is NaN on iteration one of essentially every real image. The second correlation uses the MIRRORED
    PSF — with the symmetric Gaussian everyone tests with the mirror is a no-op, so a version that forgets it
    passes every test and then shifts the image on the first asymmetric PSF; the tests here therefore use an
    asymmetric one. Documented, and measured by a test, that more iterations is not better: RL fits the noise,
    so the iteration count is a regularisation choice. Frequency-domain Wiener deconvolution is explicitly NOT
    included, and the note says why.

  Catalogue: **114 → 121**.

- **Separable 3D FFT**, and **Wiener deconvolution** on top of it — closing the one gap the Richardson–Lucy
  family explicitly declined to cover.
  - **Separable 3D FFT** applies the existing radix-2 1D transform along x, then y, then z. Axis order is part
    of the contract and is tested bit-identical, because each pass rounds and rounding does not commute: two
    implementations that both "do a 3D FFT" can disagree in the last ULPs with neither being wrong. Verified
    against a direct O(N²) 3D DFT — an independent oracle summing in a completely different order, which is the
    only thing that catches a transposed axis or a wrong stride, since a broken separable transform still
    round-trips perfectly and still looks like a spectrum. GPU parity is **bit-exact**: twiddles are precomputed
    host-side, so the device does only IEEE-safe complex butterflies. Carries the padding helpers, since padding
    for the power-of-two extent and padding for a linear convolution are the same operation.
  - **Wiener deconvolution** — `conj(H)/(|H|² + NSR)`, single-shot where Richardson–Lucy iterates. NSR is
    supplied as a MODEL, not a knob: flat, from measured variances, or per-frequency. Three traps pinned:
    the FFT's convolution is **circular**, so without a guard band bright structure at one face ghosts onto the
    opposite face and looks like anatomy near the edge; the PSF must be **wrapped to the origin**, since
    centring it applies a linear phase ramp that shifts the whole result by half the volume; and the result
    **can go negative**, so the ringing around a high-contrast edge shows as a dark rim that is not tissue —
    the clamp is opt-in, because clamping hides the ringing rather than removing it.
    The regularisation test is the useful one: it shows that on a gentle 5-tap blur an unregularised filter
    behaves perfectly well, and only a PSF with a genuine near-null (a box blur, a defocus, a slice profile)
    exposes the 10× gain blow-up. The failure is invisible on exactly the test PSF someone reaches for first,
    which is how NSR came to be treated as a fudge factor.
    Also documented where each belongs: Wiener is the least-squares step for Gaussian noise, Richardson–Lucy the
    maximum-likelihood step for Poisson — so photon-limited data wants RL, and a known noise floor wants Wiener.

  Catalogue: **121 → 123**.

- **3D overlap-add (OLA / WOLA / COLA)** and **Separable 3D STFT** — the block lane on top of the 3D FFT.
  - **COLA is treated as a condition you can CHECK, not just an operation you run**, which is the point of
    putting it here. `colaReport` measures how far the shifted window copies are from summing to a constant, so
    "will this window and hop reconstruct?" becomes an assertion instead of a hope. A pair that fails does not
    error — it lays a periodic banding over the volume at the hop spacing, a texture that was never in the data.
  - The window trap is pinned: **symmetric Hann does not satisfy COLA at hop N/2; periodic Hann does, exactly.**
    `numpy.hanning` and MATLAB's `hann(N)` are the symmetric ones. They differ by a single sample in a
    denominator, both are correct windows, and only one of them overlap-adds.
  - **The boundary ramp is not a COLA failure.** The outer blocks have fewer neighbours, so the window sum ramps
    at each end however good the window is — a verifier checking the whole field rejects every valid window, one
    that never checks the interior misses a bad one. The report returns interior and boundary separately.
  - **WOLA's division is what frees it from COLA**, and that is now stated where it matters: WOLA needs the
    overlap energy to be non-zero, not constant, so it reconstructs exactly even with the window that fails OLA.
    Voxels below the coverage threshold are masked to zero rather than divided — dividing turns the uncovered
    rim into a bright frame.
  - **Separable 3D STFT** cuts a volume into overlapping windowed blocks and 3D-FFTs each: local spectra for
    orientation estimation, volumetric texture, block-matching denoisers. The size expansion is reported rather
    than discovered — `(block/hop)³ × 2`, a factor of 16 at half overlap, so a 256³ volume at 32³ blocks is
    3.5 GB from a 67 MB source. A streaming per-block entry point exists for that reason and is tested
    bit-identical to the materialised transform.
  - **`ifft3D` by name**, since a 3D inverse transform is what people search for even though `fft3D(inverse:)`
    already was one.
  - One more association hazard pinned, the same class as the FFT's axis order: the separable window factorises
    **exactly**, but only under the stated grouping `(wz·wy)·wx`. `(wx·wy)·wz` disagrees in the last ULP on
    ordinary window values — same product, different float — and the test asserts the hazard is real on its own
    data rather than hypothetical.

  Catalogue: **123 → 125**. 974 tests in 218 suites.

- **Four 1D streaming / SDR families**, closing every gap a coverage sweep found against the 110-family
  catalogue. Each exists because its naive implementation has a specific numerical failure, and each test
  pins that failure rather than merely exercising the happy path:
  - **SDR overlap** — sparse-binary set intersection by two-pointer merge, one thread per stored column. The
    hot loop of a Thousand-Brains / HTM cognition layer. Integer arithmetic throughout, so CPU and GPU agree
    `.exact` — there is no rounding to diverge over.
  - **Rolling statistics** — causal stride-1 mean / SD / z-score. Recomputes each window instead of carrying
    a running sum, because the running-sum form drifts in float32 and can drive the variance NEGATIVE on
    near-constant input, returning **NaN from sqrt() on perfectly well-behaved data**. Clamped at zero, a
    flat window scores z = 0 rather than ±∞.
  - **Complex multiply / NCO mix** — phase is closed-form per sample, never accumulated. An accumulated NCO
    is strictly sequential and drifts with how the buffer was chunked. The API takes a sample `startIndex`
    rather than a pre-multiplied `phase0`, which is what makes a chunk boundary **bit-exact instead of one
    ULP adrift** — the shape of the call guarantees the property, not a warning in a comment.
  - **Resample 1D** — endpoint-preserving linear resample, the 1D case `Resize` (2D/3D only) never covered.
    The mapping convention is stated explicitly because implementations silently differ: this preserves
    endpoints exactly, unlike the pixel-centre convention image resizing uses, and the two disagree by half
    a sample at the ends.

  Catalogue: **110 → 114**.

- **Batched least squares by Householder QR — a *correctness* fix, not a speed one.** `BatchedSPDSolve` recommends
  least squares "via the normal equations (AᵀA)x = Aᵀb", and forming AᵀA **squares the condition number**
  (κ(AᵀA) = κ(A)²). In single precision that is a cliff, not a rounding nicety: once κ(A)² passes ~1/εₘ
  (εₘ ≈ 1.19e-7) the normal-equation matrix is numerically singular and the solve returns a **finite,
  plausible-looking, wrong** answer — the silent-failure class this package exists to catch. The new family solves
  min‖Ax − b‖₂ directly by Householder QR (never forming AᵀA), so it works at κ(A) instead of κ(A)². The
  justification is **measured, not asserted**: on the Läuchli matrix (ε = 1e-4, so ε² is lost against 1 in Float)
  the test shows AᵀA collapsing to the exactly singular `[[1,1],[1,1]]`, the normal-equation route returning
  x = [1, 0] against an **analytic** truth of ≈[0.5, 0.5] (error ≈0.5, every component finite), while QR recovers
  it to ≈1e-7 — graded against the closed-form solution, not against another SemanticCompute path, so the two
  solvers are not marked by a correlated oracle. One thread per system, `rows`/`cols` baked (keep them small);
  rank-deficient columns are skipped and a near-zero R pivot is floored magnitude-preservingly, a **documented**
  fallback rather than a silent fix — such a system has no unique least-squares solution.
- **`SLParityContract` — a parity check whose tolerance is stated *and justified*, as one value.** The package's
  central claim is "tolerance is stated, never hidden", but `compareFloatBuffers` has a *default* profile, so the
  easiest call to write is the one that states nothing — it reads as verified while silently inheriting a bar that
  may be too loose to catch a defect or too tight for a reduction whose order legitimately differs, and a later
  auditor cannot tell which because the reasoning was never written down. `SLParityContract` makes the
  justification a **required** part of constructing the check (subject + profile + non-empty `rationale`, plus
  optional `expectedCauses` so an *unexpected* divergence cause stays visible). It adds no numerics — it calls the
  same doctor — but the outcome carries the contract, so a failure reports what was compared, the bar, the stated
  reason, and the measured error. Standard tiers (`.bitExact`, `.floatDefault`, `.ulp(n)`) each force a `because:`.
  Written for adopters wiring GPU paths into production: gate the route with a contract and the tolerance decision
  is documented where the check lives instead of in a reviewer's memory.
- **Batched correlation family — many signals against one shared reference, over lags.** `out[j, τ] = Σ_i a[j, i]·b[i+τ]`
  in a single 2D dispatch (one thread per signal × lag). The shipped `Correlation` family handles a single (a, b)
  *pair*, so a caller with thousands of signals to correlate against one reference had to loop on the host — one
  dispatch per signal — which is why whole-volume work (every voxel time-course cross-correlated against an
  arterial-input/reference curve) stayed on the CPU. Batching is a **dispatch** change, not a numeric one: the
  batch index only offsets the read base and never reorders a sum, pinned by a test asserting each row is
  **bit-identical** to the single-pair `CorrelationReference` on that row. It therefore inherits the pairwise
  family's tolerance story rather than needing a weaker one, and ships its own stated bar via
  `BatchedCorrelationFamily.parityContract()` (default float; expected cause: ULP drift from the dot-product FMA),
  which the on-device Metal parity test uses as its gate. Scope stated plainly: ONE shared reference for the batch
  (the perfusion/AIF shape); per-batch reference signals are a different binding layout and are not claimed.

### Changed
- **The catalogue had drifted from the source in BOTH directions, and neither guard could see it.** Established
  from the code — which types exist, which declare a contract, which have lowerings, tests and compile-all
  registrations — rather than from the descriptions, because name and `useWhen` similarity gave wrong answers in
  both directions on three separate attempts.
  - **One implementation was catalogued twice.** `"Euclidean distance transform (separable, exact)"` and
    `"Distance transform (exact Euclidean, per-pixel nearest foreground)"` both resolve to the single
    `DistanceTransform` group — there is no second 2D implementation in Sources, and the nearest-feature
    transform is a separate family with its own entry. `sc_list_families` was reporting a family that does not
    exist. The duplicate is removed and its distinct keywords folded into the survivor so nothing becomes less
    findable.
  - **One built family was invisible.** `AnisotropicEDT3D` has a reference, a contract, three lowerings, three
    compile-all registrations and its own tests — and had no catalogue or guide entry, so the 3D anisotropic EDT
    that the DICOM vessel/centreline path exists to serve could not be listed or recommended. Now catalogued.
  - Net count effect: **−1 +1 = 127, unchanged.** The catalogue simply became true.
  - Neither defect was catchable by the existing guard, which checks catalogue↔guide in both directions: a
    *pair* of entries describing nothing is self-consistent, and an implementation with *neither* entry has
    nothing to be inconsistent with. Both are catalogue↔**implementation** mismatches, and nothing checks that
    axis yet.

### Fixed
- **Sixteen shipped MSL lowerings were never compile-verified — the systemic guard had a hole.**
  `KernelCompileAllTests` exists to compile EVERY catalogued lowering to a real Metal pipeline, because a kernel
  that never compiles otherwise hides indefinitely behind a GPU test that silently falls back to CPU, leaving
  its parity test vacuously green — exactly how the `MVDRWeights` `half` reserved-word bug survived for months.
  The guard had the same hole again: every family added in this release landed with a working lowering and no
  entry here, and their parity tests dispatch through `GPUHarness`, which returns nil when there is no Metal
  device — so on Linux CI those lowerings had **no compile coverage at all**. Also caught `QuantiseTransition`,
  outside the guard since 2026-08-11.

  Found by enumerating lowering entry points from the SOURCE and diffing against the registrations, rather than
  by reading either list — the same code-first method that found the catalogue drift above, and it works for the
  same reason: it does not depend on anything being described correctly.

  All sixteen are now registered, with op enums (`ObliqueRayOp`, `WatershedConnectivity`, and the OLA/WOLA
  `normalise` branch) fanned over their cases so every branch of a shared body is compiled:
  **299 → 325 programs across 168 → 184 lowerings, 0 failed.** No broken kernel was found — the point is that a
  future edit to any of them can no longer break silently.

- `Level-set PDE reinitialisation` keywords narrowed. It claimed "implicit surface" and "segmentation" broadly
  enough that "hausdorff surface distance" scored **67** against it — a confident-looking number for entirely
  the wrong family, and the likely cause of a coverage sweep mis-reading which families already existed.
- **`sc_suggest_families` scores are normalised to 0…100.** The raw hit-sum measured how VERBOSE the query
  was, not how well the family matched: the same correct answer scored 3 for "int8 IQ packing" and 14 for
  "convert float IQ to int8 with scale and zero point". Ranking was right in both cases, but any caller
  thresholding on the absolute number would discard the terse query's correct top hit — which is exactly the
  misreading it produced in the field. The score is now match coverage, comparable across queries; the raw
  sum is retained as `rawScore` for tie-breaking. Genuine gaps now score ~25 where a real match scores 100.
- **A stranded second `## [Unreleased]` heading had release notes filed between two shipped versions.** The 1.9.3
  cut *inserted* a new `## [1.9.3]` heading above the existing `## [Unreleased]` instead of **promoting** it, so
  the old heading survived below — sitting between `[1.9.3]` and `[1.9.2]` and holding the 88→110 catalogue-backfill
  notes. Those notes are now filed under **`[1.9.3]`**, which is where the code actually shipped: the pinned
  catalogue count is 88 at the v1.9.2 tag and 110 at v1.9.3. The version↔top-heading gate passed green the whole
  time, because it only ever inspects the FIRST versioned heading — so `GovernanceGateTests` gains two checks that
  would have caught it: **at most one `## [Unreleased]` heading**, and **version headings strictly descending by
  semver with no duplicates**. Both were verified to fail on the artifact before being committed against the fix.
  Reported by a peer session reviewing release history.
- **`sc_list_families(contains:)` invented matches and missed real ones — so neither answer could be trusted.**
  The filter was a bare `String.range(of:)` over the family *name* only, which failed in both directions:
  - **False positives.** Searching `"RMS"` returned **"DICOM value transfo*rms*"** — an interior-of-word hit.
    Once a filter invents matches, a *negative* result stops meaning "not present", which is the property
    discovery actually depends on. (Exactly the trap fixed in `FamilyCodeDetector`, where `hann` matched inside
    "c*hann*el" and `yin` inside "pla*yin*g".)
  - **False negatives.** Only names were searched, so `"beamforming"` matched **nothing** while
    `sc_suggest_families` recommended the two MVDR families on that very keyword — discovery disagreed with
    recommendation.
  A new `SLTermMatch` matches at **term boundaries** (string start, after a non-alphanumeric, or a camelCase
  hump) across **name *and* discovery keywords**. Prefix-within-word matching is deliberately kept, so `conv`
  still finds `Convolution` and `mul` still finds `MatMul`; only interior hits are rejected. Pinned in both
  directions by `TermMatchTests`, including the end-to-end catalogue checks that `"RMS"` no longer returns the
  DICOM transform family, that `"beamforming"` now reaches MVDR, and that an absent capability (`"hilbert"` —
  there is no analytic-signal family yet) still returns **empty**, so a negative answer stays meaningful.

## [1.9.3] — 2026-08-26

### Added
- **Both advertised MatMul variants are now emissible.** The catalogue calls the family "naive +
  threadgroup-tiled", but `sc_emit_kernel` could only reach the naive one — so the name promised something
  the tool could not deliver. `kernel: "matmul_tiled"` now returns the real tiled Metal kernel (threadgroup
  memory, barriers), and says plainly what it is: a **hand-written Metal specialisation, not an IR lowering**
  (`irLowered: false`), because threadgroup memory and barriers have no representation in the semantic IR.
  Requesting it for portable-C / WGSL / CUDA is refused with that explanation rather than silently handed the
  naive kernel under the tiled name. Reported by an agent working against 1.9.2.

### Fixed
- **`sc_emit_kernel` ignored the `kernel` argument.** Any name other than `matmul` fell through to the affine
  specimen — and the response then echoed the requested name back, so asking for `NOT_A_REAL_FAMILY` returned
  affine source labelled as that family. It now refuses an unknown name and says what exists: the tool lowers
  the two built-in SPECIMENS (`affine`, `matmul`), not catalogue families. A tool that answers a question it
  did not understand is worse than one that refuses.
- **An unrecognised `tolerance` was silently replaced by the default profile** — and echoed back in the
  result, so a caller asking for `"strict"` was told `"strict"` and given the default bar. A typo became a
  pass under a policy that does not exist, which is the false-green class this package exists to prevent.
  Unknown policies, and non-string values, are now refused with a message naming the valid ones. The
  whitelist moved into the library (`SLTolerancePolicyNames`) because it describes what
  `SLCompatibilityProfile` supports; the MCP server is a caller of that, not its owner.

### Added
- **A reverse coverage test for the family usage guide.** The existing test asked "does every catalogue family
  have guidance?" — it could not see a guide entry naming a family the catalogue does not list. That
  asymmetry let **22 orphan entries** accumulate, and `sc_suggest_families` recommended them by name: names
  `sc_list_families` cannot find, `sc_emit_kernel` cannot emit, and nothing can verify against.

  The 22 are **real families** — each has a source file and tests (`BatchedSPDSolve`, `SeparableMedian`,
  `MVDRCovariance`, `Crossfade`, …) — so the suggester is right and the *catalogue is incomplete*. Recorded as
  an exact, shrink-only baseline rather than closed here: reconciling them requires choosing between the
  catalogue's descriptive names and the guide's PascalCase identifiers, and authoring
  `kind`/`dimensions`/`variants`/`hasContract` per family — metadata no test currently verifies and which must
  not be guessed. A new orphan now fails the build, and so does a stale entry left behind once a family is
  catalogued.

### Fixed
- **The family catalogue was a 88/110 subset of the usage guide, so `sc_suggest_families` recommended names
  `sc_list_families` could not show.** Twenty-two families — `BatchedSPDSolve`, `GeodesicDistance`,
  `DistanceTransform`, the MVDR pair, the audio-display set and others — had full guidance, working
  implementations and (for 20 of them) semantic contracts, but no catalogue entry. An agent could be told to
  use a family it could then neither list, inspect, nor verify against.

  All 22 are now catalogued, every field read from the family's own source rather than guessed: declared
  kernel form → `dimensions`, `form:` → `kind`, presence of `semanticContract(...)` → `hasContract` (true for
  20; `GraphAdjacencyCSR` and `SpatialGrid` genuinely have none). The guide's keys were renamed from
  PascalCase to the catalogue's descriptive convention at the same time, so the two indexes finally share one
  vocabulary — which is what makes the suggest → list → emit → verify chain work end to end.

  The coverage test's allowlist is now **empty** and shrink-only, so the asymmetry cannot silently return.
  Catalogue: **88 → 110** families.

## [1.9.2] — 2026-08-26

### Fixed
- **`FamilyCodeDetector` matched its terms inside ordinary words — two traps, both severe in audio code.**
  The window rule was a bare alternation, so `hann` matched the interior of "c-**hann**-el"; the pitch rule
  matched `yin` inside "pla-**yin**-g", "tr-**yin**-g", "appl-**yin**-g" — every `-ying` word in the language.
  "Channel" and "playing" are two of the most common words in the domain this detector exists to read.

  Terms must now begin at a word boundary **or** a camelCase hump, the latter matched case-*sensitively* via
  `(?-i:…)` since the pattern runs case-insensitive — so `applyHann`, `makeHamming`, `hann_window` and
  `yinBuffer` still match while `channel` and `underlying` no longer do. Regression tests pin both directions:
  rejection *and* recall, because a boundary fix that quietly broke real matches would be its own trap.

  Measured on a 2,522-file audio codebase: **1,188 leads → 209**, eliminating **979 false positives** (82% of
  all hits were noise). YIN 593 → 20, window generators 437 → 31. A lead generator's false positives cost more
  than its misses — a tool that fires on prose teaches people to ignore it.

## [1.9.1] — 2026-08-25

### Fixed
- **The verification report's detail panel overprinted its neighbouring column.** The diff table sets
  `white-space: nowrap` on `th`/`td` so a float never wraps mid-number — correct for the numeric columns, and
  wrong for the prose panel added in 1.9.0, which inherited it: the diagnosis ran on a single line and
  overprinted the prescription beside it. Detail cells now set `white-space: normal` with
  `overflow-wrap: anywhere`, and the panel grid's minimum track is `min(240px, 100%)` so it can never exceed
  the table's scroll container.

  Found by pointing `sc_verification_report` at a real divergence — AssistantApp's shipping `SoundBoxBiquad`
  (Float, transposed direct form II) against the same filter in Double — and looking at the rendered output
  rather than trusting the markup. The tests asserted the panels were present and wired; none asserted they
  were legible. A reminder that "the element exists" and "a person can read it" are different claims.

## [1.9.0] — 2026-08-25

### Added
- **`sc_verification_report` — the diagnosis loop, delivered to the client.** The doctor already localised
  every divergence with a typed cause and a mechanical remedy, and `SLVerificationReport` already rendered
  it; what was missing was a path from the MCP server to something a person can look at. The new tool renders
  the report and returns it as an **embedded `text/html` resource** — a client that renders HTML displays it —
  alongside a text verdict and structured `remediesByCause`, so an agent can act without parsing HTML. An MCP
  server cannot open a window; it returns content and the client decides how to show it. Writing to disk is
  opt-in via `path` (a server that silently drops files in someone's tree is a bad guest), and the returned
  `uri` becomes `file://…` when it does.
- **The report's divergences are selectable.** Each divergent row is a keyboard-operable disclosure carrying
  that element's diagnosis, its prescribed fix, and the re-verify step — the diagnose → prescribe → re-verify
  loop closed inside the artifact instead of asking the reader to hold "row 3 was a denormal" in their head
  while scrolling to a separate fixes block. Progressive enhancement: without JavaScript every panel stays
  visible, so a printed or archived report loses nothing.

- **Landing page: alternating section bands, scroll brakes, and animated evidence.** The page now alternates
  ground → tint → ink surfaces (local token overrides, so every component re-grounds itself), with an eased
  scroll-lock engine that settles onto section seams and disables itself under `prefers-reduced-motion`. The
  contract section replays the published `cuda-parity-evidence.txt` verbatim, the metric tiles count up to the
  published figures, and an Apple-HIG pass moved typography to `rem` (text-size preference, not just zoom),
  added safe-area insets and 44pt touch targets, and made the header height measured rather than assumed.
- **Hero scope corrected.** The reference trace used identical maths to the candidate and was painted over
  completely — the legend named a trace nobody could see, on a page about reference vs candidate. It is now a
  tolerance corridor the candidate visibly rides inside and leaves; markers moved onto the candidate curve
  (they were positioned from the reference); the fourth culprit (FMA contraction) was missing and is now
  shown; and the red special-value marker finally has a legend entry, because NaN is a different KIND of
  failure — no ULP distance exists and no tolerance can help.

### Changed
- The report's HTML-injection test asserted `!contains("<script>")`, which was a sound proxy for "no label
  injected a script" only while the generator emitted zero scripts. It now asserts the label never appears
  unescaped **and** that the document contains exactly one script element — strictly stronger, since an
  injected script pushes the count to two.

## [1.8.0] — 2026-08-24

### Added
- **CUDA roadmap stage 2 — float-vector values, lowered through synthesised device helpers.** The provable
  subset of the vector/matrix ABI: `float2/3/4` construct, elementwise `+ − ×` with scalar broadcast on either
  side, `dot`, and `normalize`, as kernel-body VALUES (buffers stay scalar — that is the ABI boundary). The CPU
  reference executor now defines these semantics down to the bit: dot's association is pinned left-to-right
  (a `2²⁴+1+1` test distinguishes the orders bitwise), normalize is `v / sqrt(dot(v,v))` with every op
  correctly rounded, and broadcast matches per-lane scalar arithmetic. CUDA C++ vector types are bare structs —
  no operators, no `dot()` (probe-verified under NVRTC, include-free) — so `SLCUDAEmitter` synthesises
  `sl_vadd/sl_vsub/sl_vmul/sl_vdot/sl_vnorm` device helpers spelling exactly the reference's operation order,
  emitting only the overloads a kernel uses. Scalar expressions still print through the C printer verbatim
  (via a new `render:` injection point), so the scalar subset remains byte-identical to C. Legality now admits
  the float-vector scalar-broadcast shape the reference always implemented. **Proof state:** all shapes
  compile under the real NVIDIA compiler (NVRTC gate, run include-free with `--fmad=false`); Metal executes
  the same kernels on-device bit-exact for construct/arith/dot and within 4 ULP for library `normalize`;
  and the CUDA on-device specimens ran green on two independent RTX 5080 boards (driver 570.211.01) — three
  vector specimens each: the helper pipeline bit-exact, the 2²⁴+1+1 association discriminator holding under
  `.exact` (rounding-ACTIVE data, added after review found the original data FMA-blind), and normalize
  bit-exact. Outside the
  subset, loud emission failures: integer vectors, matrices, vector division, and vector-element buffers are
  rejected on CUDA and C — and on WGSL, which previously declared a `float2`-element buffer as `array<f32>`
  silently (wrong stride, no diagnostic).
- **`cuda-verify.sh --compile-only` now runs the NVRTC gate too** (a compiler library needs no GPU), with a
  toolkit-present false-green check; on driverless hosts the loader is satisfied by a scoped `libcuda.so.1`
  symlink to the link stub — the one sanctioned run-time use, where there is no real driver to shadow. The
  compile gate writes its own artefact (`cuda-compile-gate.txt`) and never overwrites the on-device parity
  evidence.
- **NVIDIA runner kit — the hardware half of the CUDA checkpoint.** Everything needed to run the on-device
  parity gate on a real GPU, and nothing that pretends to have run it: a Swift 6.2 + CUDA Toolkit image
  (`Tools/cuda/Dockerfile`), a one-command gate with an evidence log (`Tools/cuda-verify.sh` — container,
  `--native`, or GPU-free `--compile-only`), an idempotent host provisioner (`Tools/cuda/provision-gpu-host.sh`:
  driver → Docker → NVIDIA Container Toolkit → optional Actions runner), a self-hosted CI job
  (`.github/workflows/cuda-parity.yml`, gated on `CUDA_RUNNER_ONLINE` so a missing runner never leaves checks
  pending), and `CUDA_RUNNER.md` covering routes, costs and failure modes. A `CUDA-DEVICE-ABSENT` marker plus
  greps in both the script and the workflow make a skip on a GPU host a hard failure — the same no-false-green
  discipline as the C-backend and WGSL gates. `Tools/cuda/aws-gpu-runner.sh` rents an EC2 GPU for the length of
  one run and gives it back — throwaway key, security group admitting only the operator's IP, Deep Learning AMI,
  verify, fetch evidence, and terminate from an `EXIT` trap so a failure cannot leave an instance billing.
  `Tools/cuda/bootstrap-swift.sh` covers the container-based providers (RunPod, Vast), where a pod cannot run
  Docker inside itself: it installs Swift — and the CUDA dev files if the image is a runtime one — so
  `Tools/cuda-verify.sh --remote <pod> --native --bootstrap` does the whole job in one command. Verified from a
  bare `ubuntu:24.04` container: Swift installed, toolkit installed, adapter and test bundle compiled and
  linked.

### Changed
- **CUDA is now an EXECUTED backend, not an emission target — and the run that proved it found a real bug.**
  On an RTX 5060 Ti (sm_120, driver 595.71.05, CUDA 12.8), the emitted kernels compiled under NVRTC, launched
  through the Driver API, and matched the CPU reference: **affine bit-exact (`.exact`)**, **matmul under the
  default float profile**, both reported `.executed` rather than `.skipped`. The first attempt on hardware
  failed outright: `SLCUDAEmitter` emitted `#include <math.h>` in its preamble, copied from the C backend, and
  NVRTC compiles device code with **no include search path**, so every kernel was a hard compile error. CUDA
  needs no such include — `fminf`/`fmaxf`/`roundf` are device built-ins — so the preamble now omits it while the
  body printer stays the C one, keeping the numerics identical by construction. The whole structural test suite
  had passed on that unusable source; only a GPU disagreed. Evidence log committed alongside the package.
- **Adversarial execution matrix + NVRTC compile gate, green on two independent GPUs.** Beyond the two canonical
  specimens, a 13-test matrix now executes on device and matches the CPU reference: affine at bounds-hostile
  extents (1×1, 7×13, 257×3), 3D (5×3×7), the folded-4D dispatch (3×4×2×5, every element covered exactly once),
  per-thread `if` + early `return`, ties-away `round`, NaN-skipping `fmin`/`fmax`, ∞ and 0·∞→NaN propagation —
  all `.exact` — plus loop-accumulation matmuls under the float profile and the uint buffer/scalar marshalling
  path. A dedicated NVRTC gate compiles every specimen exactly as the runtime will (same NVRTC, `--fmad=false`,
  no host include paths) and needs only the toolkit, not a GPU — the checkpoint the `math.h` defect proved
  necessary. `cuda-verify.sh` re-runs the whole matrix on a second device when present (`SC_CUDA_DEVICE`):
  13/13 on both RTX 5060 Ti boards. The evidence log now records the git SHA and the exact NVRTC options, and
  strips board UUIDs (they identify the rented machine, not the claim).
- **Single-writable-output + element-type guards on the CUDA *and* portable-C emitters.** Both previously took
  `outputs.last`, silently dropping any second writable buffer from the signature while the body could still
  reference it; and their float-vs-uint parameter split silently REINTERPRETED `.int`/`.bool` elements rather
  than rejecting them (an int buffer came through as `const float*`, bit pattern intact). Both now fail at
  emission — on every host — matching the WGSL rule, with regression tests for the rejection *and* an
  over-rejection guard proving the supported shapes still emit. An adversarial review pass then tightened three
  more seams: extents are classified by NAME, so a float-typed `width` binding bypassed the scalar guard and was
  emitted as `unsigned` — both emitters now reject non-uint extents; the runtime adapter now **sentinel-fills
  the output allocation** (0xCB) because `cuMemAlloc` contents are undefined and stale plausible values could
  have masked a coverage hole; and the 4D specimen writes a coordinate-derived payload, since a read-modify-write
  at the same index cannot detect a bijective-but-wrong z/t recovery. `Package.swift` now also carries `lib64/stubs` on the **link**
  path, without which `-lcuda` cannot resolve inside a CUDA container.
- **`SemanticComputeCUDA` now builds — and building it for the first time found three defects.** Running the
  GPU-free compile check (x86-64 Linux, emulated) revealed that the package had never compiled at all: its
  manifest referenced the core by a name a *path* dependency does not have (identity comes from the directory
  basename, so a worktree checkout broke it — now `.package(name:path:)`), `-lcuda` could not link without the
  driver stub path, and the adapter carried two deprecated `String(cString:)` array initialisers that would have
  included the NVRTC log's NUL padding, plus a needless `var`. Adapter and parity test bundle now compile and
  link cleanly against real `libcuda`/`libnvrtc`, warning-free. **STATUS UNCHANGED WHERE IT COUNTS: CUDA remains
  an emission target — no kernel has yet executed on an NVIDIA GPU.**
- **CUDA runtime foundation — the contract an on-device adapter consumes.** The CUDA backend's names-only metadata
  is replaced by typed, positional launch metadata: `SLCUDAParameter` carries each argument's role, element type,
  buffer/scalar kind, access, byte size, alignment and position, so a runtime marshals `cuLaunchKernel`'s `void**`
  directly rather than re-deriving the ABI from the `SLKernel`. `SLCUDALaunch` adds the verified **physical** grid —
  `ceil(logical / block)` per axis, overflow-safe, validated against CUDA device limits (grid ≤ 2³¹−1 / 65535,
  block ≤ 1024) — with the 4D `depth×time` fold applied explicitly. The name-order arrays remain as derived
  projections, so existing callers are unchanged. Apple-safe and fully macOS-tested.
- **Unified backend identity — `SLBackend`.** One coherent model of three orthogonal axes — lowering language
  (MSL / C / WGSL / CUDA C++), executable target (Metal GPU / CUDA GPU / CPU / WebGPU), and optional accelerated
  implementation (MPS now; cuBLAS/cuDNN/cuFFT later) — with host executability single-sourced through
  `SLBackendAvailability`. `SLBackendKind` and `SLExecutionModel.Backend` are kept as source-compatible façades
  that map onto it, so the two no longer drift as CUDA execution lands (non-breaking; a clean unification would be
  a later 2.0 concern).
- **`SemanticComputeCUDA` — optional NVIDIA-host runtime (companion package).** A separate, build-gated package
  (kept out of the Apple-safe core, which never links the CUDA Toolkit): NVRTC compile under `--fmad=false`
  (IEEE-safe, no fast-math) → PTX → CUDA Driver-API load/launch, marshalling from `SLCUDAParameter`; plus a parity
  harness (`SLCUDAParityHarness`) that classifies no-device → `.skipped`, compile/launch error → `.failed`, and a
  device run → `.executed`, and on-device parity tests (affine `.exact`, matmul float profile). **STATUS: written
  against the Driver API + NVRTC but NOT yet compiled or run on an NVIDIA GPU** — the on-device parity gate on a
  self-hosted NVIDIA runner is the checkpoint that makes it trustworthy, and remains outstanding.

## [1.7.0] — 2026-08-24

### Added
- **Fourth backend — CUDA C++ emission (`SLCUDAEmitter`).** Lowers the generic buffer subset (pointwise 2D/3D/4D)
  of the SLKernel IR to NVIDIA CUDA C++, consuming the same `SLBackendABI` as C/WGSL and reusing the portable-C
  backend's expression/intrinsic printer verbatim — so the body arithmetic, and therefore the numerics, is
  identical to C (`fminf`/`fmaxf` NaN-skipping, `roundf` ties-away, ternary `min`/`max`, no fma contraction, and
  **no helper synthesis** unlike WGSL, since CUDA's device functions already have the right semantics) — combined
  with Metal's one-thread-per-element prologue (global thread id + bounds guard + the folded-4D `t` recovery).
  Wired into the compiler front door as `SLKernelCompiler.compileToCUDA` (the first target to carry `time` for a
  real 4D dispatch). **EMISSION STAGE ONLY:** it produces CUDA C++ + a launch layout and is structurally
  validated; on-device execution parity needs an NVIDIA runtime adapter (a separate optional target), a GPU CI
  runner, and the `--fmad=false` (no-fast-math) compile flag — the CUDA analogue of Metal's `mathMode = .safe`.
  `.cuda` is a lowering target in `SLBackendKind` and `SLVersion.backends` (documented as the languages the IR
  lowers to), while **executability is gated separately and honestly**: `SLBackendAvailability.cuda` reports
  unavailable ("emission available, but this build has no CUDA runtime adapter") and `SLParityRunner.run` takes an
  `availability:` parameter so a skipped CUDA parity attempt reports the CUDA reason, not Metal's — so listing CUDA
  as a target is not an execution overclaim. Out-of-subset forms throw `SLCUDAEmitterError`, never a false-green. Enabled by the
  `SLBackendABI` + logical-4D work above. The "numerics identical to C by construction" claim is now **tested, not
  merely asserted**: a byte-identity test proves `SLCUDAEmitter`'s emitted body arithmetic is character-identical
  to the CPU-executed portable-C backend for every arithmetic statement (both delegate every expression to the
  same printer), and a companion test pins the sole intentional divergence to the value-free `.return` (per-thread
  `return;` vs C's loop `goto` — control flow, no expression). Since portable-C is executed and parity-verified on
  CPU, this is the strongest correctness evidence obtainable without an NVIDIA device. 10 emission tests, plus a
  CUDA availability/skip test covering the emit/execute gate above.
- **3D detection-geometry families** (for 3D object detection / nnDetection / RetinaNet-3D — the AssistantApp
  detection lane). Three new families, catalogue 86 → 88:
  - **`BoxIoU3D`** — pairwise axis-aligned 3D intersection-over-union, one thread per (boxA, boxB): intersection
    is `∏ max(0, min(a₁,b₁) − max(a₀,b₀))` over union, `numA × numB` matrix. Bit-exact CPU↔GPU.
  - **`ROIAlign3D`** — aligned trilinear region pooling (Detectron2/torchvision `aligned=True`, clamp-to-border),
    one thread per output cell averaging `samplingRatio³` trilinearly-sampled points per bin. Bit-exact CPU↔GPU.
  - **`NMS3D`** — greedy 3D non-maximum suppression. Inherently sequential, so the parity-provable parallel core
    is `BoxIoU3D` (GPU-or-CPU) and the greedy walk is a host step — the "family owns the parallel core, sequential
    tail host-side" pattern (as with marching-cubes triangle assembly). Host helper, not catalogued.

### Changed
- **`SLBackendABI` — one canonical binding layout.** A new `SLBackendABI` derives the backend-neutral binding
  classification once from an `SLKernel`: buffers (with element / access / address-space) split into outputs vs
  inputs, extent scalars in canonical order, non-extent scalars, coordinate names skipped, and textures rejected.
  The C and WGSL emitters now *project* this ABI instead of each independently re-deriving classification + extent
  lists; the Metal emitter and `SLResources.extentSource(for:)` share the same canonical extent contract via
  `SLBackendABI.canonicalExtentNames`, so the backends can no longer drift on extent naming. Behaviour-preserving —
  emitted source is byte-identical (823 tests green); each emitter keeps its own native ordering projection
  (Metal's declaration-order slots, C's float/uint arrays, WGSL's storage buffers + packed uniform). This is the
  prerequisite for a fourth backend (e.g. CUDA): it consumes the same ABI rather than duplicating the existing
  emitters' assumptions.
- **Logical 4D dispatch model — `SLGridSize.time`.** `SLGridSize` gains a real `time` axis (defaulting to 1, so
  1D/2D/3D constructions are unchanged), making a 4D logical extent (width, height, depth, time) independently
  representable instead of smuggling time into a pre-folded `depth`. The logical→physical fold — a 4D dispatch
  launches a physical 3D grid whose z carries `depth × time` — is now a single declared transform
  (`SLGridSize.physicalDepth`) consumed by `SLExecutionDerivation`'s 4D branch, `SLMetalEmitter`'s gridShape, and
  `Volume4D.foldedDepth`, replacing three independent inline `depth * time` expressions. Behaviour-preserving: a
  pre-folded caller has `time == 1` (depth × 1 == depth), so existing dispatch is identical (824 tests green). With
  `SLBackendABI`, this completes the two prerequisites for a generic CUDA backend — a 4D dispatch is now expressible
  without assuming Metal's fold.

### Fixed
- **Marching-cubes mesh is now watertight.** `MarchingCubesMesh.triangles`/`surface` fan each intersection
  polygon from its own CENTROID (a new interior vertex) instead of the first polygon vertex. A first-vertex fan
  could place a diagonal ON a shared cube face at ambiguous voxels, and two neighbours choosing different
  diagonals left holes; the centroid fan removes that class of diagonal, so the assembled mesh is a closed
  manifold — verified boundary=0 with χ=2 (sphere), χ=0 (torus), and boundary=0 on a *closed* ambiguity-dense
  field (`MarchingCubesWatertightProbe`). Host-side assembly only — the parity-proven per-cube family record is
  unchanged. This also corrects the earlier `MarchingCubesMeshTests` "~4.4% holes" figure, which was a
  `Float.bitPattern` weld metric artifact (a shared crossing computed as `a+t·(b−a)` vs `b+(1−t)·(a−b)` differs by
  1 ULP), not real holes; the mesh tests now weld by exact grid-edge identity. Adds `triPolygons` (the polygon
  primitive) alongside the low-level `triTable` (first-vertex fan, kept for diagnostics — not watertight).

## [1.6.1] — 2026-08-22

### Added
- **DivergenceZoo specimen `14-large-magnitude-ulp`** — a 2-ULP drift at magnitude 1e6 (absolute error 0.125).
  It is the first specimen where `.default` and `.ulp(1)` *disagree*: the relative tolerance (1.25e-7) waves it
  through, while `ulp(1)` flags it as more than one representable float apart — demonstrating that ULP is
  scale-free where abs/rel is not. Closes a real gap (previously no specimen separated the two policies) and lets
  the landing-page kill-shot demo teach why `ulp` exists (its 4th row now flips between tolerated/FAIL across the
  two policies). CI-locked via `LandingPageZooSyncTests` (now 4 showcased specimens).

## [1.6.0] — 2026-08-22

### Added
- **Prescribed fixes — diagnose → prescribe → re-verify.** Every classified divergence cause now carries a known,
  mechanical `remedy` (`SLDivergenceCause.remedy` / `SLDivergenceDiagnosis.remedy`): overflow → max-shift, NaN →
  guard the divide, reassociation → pin order / compensate, FTZ → disable flush, ULP drift → force/disable FMA or
  state a `ulp(n)` policy, etc. Surfaced everywhere: `sc_diagnose_divergence` (MCP) and the parity CLI `--json`
  gain a per-element `remedy` + a `remediesByCause` map; the HTML report renders a "Prescribed fixes" block; a new
  `verify-and-prescribe` MCP prompt closes the loop for agents. HONEST SCOPE: it prescribes the standard fix and
  re-verifies — it does **not** rewrite your kernel — and where the divergence is legitimate approximation the
  remedy says to state a tolerance instead.
- **Self-contained HTML verification report (`SLVerificationReport`).** Any check — any two float arrays under a
  stated tolerance — can now emit a shareable, single-file audit artifact: the parity verdict, the per-element
  diff table with each divergence's diagnosed cause and ULP distance, and a "Prescribed fixes" block (one remedy
  per distinct cause). It renders exactly what `SLCompatibilityDoctor` + `SLDivergenceDoctor` compute — no new
  numerics — and is deterministic (no timestamps) so a committed sample stays byte-stable. Emitted from the parity
  CLI via `--report <file.html>`. The shipped sample `docs/verification-report.html` shows the diagnose → prescribe
  → re-verify loop closing: a generated softmax kernel that overflows to `∞/∞ = NaN`, then the max-shift fix
  re-verified compatible. A sync test (`VerificationReportTests`) fails CI if the committed artifact drifts from
  the generator — the same no-drift discipline as the landing page ↔ DivergenceZoo check.
- **Numerics-hardening suite — beyond a benign sample.** Four utilities motivated by the "correctness illusion"
  finding (that fixed-shape, small-sample `allclose` checks certify buggy kernels because they never reach the
  dangerous regions):
  - `SLInputBattery` — deterministic adversarial input generation across numeric hazards (large-magnitude /
    overflow, subnormals, exact ties, special values, catastrophic cancellation, sign-mix, boundary values),
    with a seedable SplitMix64. A parity check can now sweep the regions that break implementations instead of a
    benign random sample. Demonstrated: the large-magnitude hazard catches the naive-softmax overflow-to-NaN that
    an ordinary sample calls "correct".
  - `SLDivergenceConcentration` — triage context: is a divergence concentrated in a few elements (defect-like) or
    diffuse across all of them (rounding-like)? Surfaced in the parity CLI (`distribution:` line + `--json`) and
    the HTML report. Context, not a verdict.
  - `SLErrorBound` — a-priori worst-case rounding bounds (`γ_k`, recursive/pairwise summation, dot product) so an
    observed ULP gap can be read against what accumulation *legitimately* produces. Informational — it does not
    decide bug-vs-tolerance, and applies only to ops with known error structure.
  - `SLNumericProfile` / `SLNumericProbe` — measured (not assumed) host FP behaviour: subnormal support and
    whether `a*b+c` fuses to a single rounding. Reported by the parity CLI `--profile`. The struct also represents
    a backend's profile for a device harness to populate.
- **Higher-precision accuracy oracles for softmax & standardise (layer-norm core)** — the "right, not just
  reproducible" pattern extended to the two most-requested ML kernels. `NormalisationReference` gains `Double`
  ground truths (`groundTruthSoftmax`, `groundTruthStandardise`) and the naive counter-examples they beat
  (`naiveSoftmax` overflows to `∞/∞ = NaN` — the FlashAttention/vLLM masked-softmax failure; `naiveStandardise`'s
  one-pass `E[x²]−E[x]²` variance cancels to `NaN` at a large mean). Plus a **transcendental** accuracy pattern
  (Float `exp`/`log` vs the `Double` truth — the CUDA-`log()` "which do I trust?" case). Three new measured
  `AccuracyPatternTests` join summation / log-sum-exp / matmul / L2 — the differentiator is now numbers across
  seven families, not one anecdote. (Softmax, standardise and matmul kernels already shipped; this adds the
  oracle layer, not duplicate families.)
- **Pointwise `divide` + `sqrt` / `reciprocal` / `rsqrt`** — extends the existing `PointwiseBinary` (now
  add/sub/mul/**div**/min/max) and `PointwiseUnary` (now abs/negate/saturate/square/**sqrt**/**recip**/**rsqrt**)
  families. All correctly-rounded under `mathMode = .safe` (rsqrt composed as `1/sqrt(v)`, not the approximate
  builtin), so they stay BIT-EXACT CPU↔GPU. Closes the elementwise-divide/sqrt micro-gap a DiplopiaCorrection
  coverage audit surfaced: it is what lets a fused Adam/AdamW step, a divide-by-norm, and RBF `1/(…)` compose from
  families instead of each needing a bespoke kernel. Parity tests use op-aware input domains (positive for
  sqrt/recip/rsqrt, non-zero divisor for divide).
- **PLL phase-tracker family** (`PLLTrackerReference` / `…Family` / `…Lowering` / `…Runtime`) — batched PI-controlled
  phase-locked loops: one thread per loop tracks a periodic signal's phase/frequency over time (`e = y·cosθ`,
  `ω += ki·e·dt`, `θ += (ω+kp·e)·dt`, wrap), emitting the 2π-robust phasor (cosθ, sinθ) + tracked ω so CPU↔GPU parity
  is clean across the phase-wrap discontinuity. Authored for the DiplopiaCorrection vergence tracker (`VPPLL`) — one of
  the module's GPU-roadmap catalogue gaps. CPU reference + `SLSemanticContract` + MSL lowering + Metal runtime (CPU
  below `gpuMinPLLs`), GPU parity at a stated looser recurrence tolerance.
- **Kuramoto oscillator family** (`KuramotoReference` / `…Family` / `…Lowering` / `…Runtime`) — N all-to-all
  coupled phase oscillators via the mean-field identity, run in ONE threadgroup with **index-order** coupling sums
  so the CPU↔GPU coupling reduction can't reassociate; outputs the 2π-robust phasor (synchronisation order
  parameter host-derivable). The DiplopiaCorrection entrainment gap.
- **Recursive-least-squares family** (`RLSReference` / `…Family` / `…Lowering` / `…Runtime`) — batched adaptive
  readouts with a forgetting factor; keeps the rank-1 covariance correction (whose omission overflowed
  DCESNModule's readout after ~82k steps) and **re-symmetrises P each step** so CPU/GPU covariance stays
  parity-stable; emits ŷ + error, per-thread w/P. The GPU path is for MANY SMALL readouts (`dim ≤
  RLSLowering.maxDim`, register-resident); one LARGE readout (an ESN's `s=[1,u,x]`, `dim≈417`) exceeds the cap,
  so `RLSRuntime.track` opts the GPU out (`gpuSupportsDim(_:)` is `false`) and runs the unbounded CPU reference —
  the intended offline parity-oracle use for the ESN readout, not a fast path (the DC loop is per-tick and
  unbatchable).
- **ESN reservoir family** (`ReservoirReference` / `…Family` / `…Lowering` / `…Runtime`) — leaky-tanh all-to-all
  recurrent state `x = (1−a)x + a·tanh(Wres·x + Win·u)`, one threadgroup with index-order matvecs; the
  DCESNModule reservoir step. GPU parity at a stated recurrence tolerance for all three, per the module's §3.4.
- **Moiré-grating dichoptic-stimulus family** (`MoireGratingReference` / `…Family` / `…Lowering` / `…Runtime`) — a
  per-pixel procedural generator (no input buffer): two rotated spatial sinusoids f0 and f0+Δf summed into a carrier,
  an analytic `0.5+0.5·cos(Δω·u)` beat envelope, and a `tanh` soft-contrast tone-map — the visible core of the
  DiplopiaCorrection therapy shader (`DCMoireEye.metal`). Surfaced by the module coverage audit as a genuine gap (no
  family generates 2D gratings — window generators are 1D tapers). Ports the stimulus faithfully (closed-form
  envelope) while omitting the fragment-only screen-derivative flow proxy and texture blur. Verified under a STATED
  absolute+relative tolerance, not bit-exact, because sin/cos/tanh are not bit-identical Metal↔libm even under
  `mathMode = .safe` — the point being that a therapy device's rendered stimulus becomes *verifiable* CPU↔GPU.
- **`ReservoirRuntime.gpuSupportsUnits(_:)`** — a dispatch predicate reporting whether a reservoir size takes the
  GPU single-threadgroup path (`gpuMinUnits…gpuMaxUnits`) or falls to the CPU reference, mirroring
  `RLSRuntime.gpuSupportsDim(_:)`. Lets a consumer wiring a parity oracle assert the GPU path is actually
  exercised (not a vacuous CPU-vs-CPU comparison) — `gpuSupportsUnits(400)` is `true` for the DCESNModule default.
- **Robust per-column standardise family** (`RobustStandardiseReference` / `…Family` / `…Lowering` / `…Runtime`) —
  per-column median/MAD z-score `(x − median)/max(1.4826·MAD, eps)`, the float selection/quantile primitive the
  DiplopiaCorrection coverage audit flagged as genuinely uncovered (distinct from mean/std `Normalisation` and the
  integer-histogram `Trimmed quantile`). **BIT-EXACT** CPU↔GPU: the only data-dependent step is a comparison-only
  sort, and median/MAD/z are correctly-rounded under `mathMode = .safe`. One thread per column sorts in private
  memory, so the GPU kernel is bounded to `RobustStandardiseLowering.maxRows`; taller columns run the unbounded CPU
  reference (`gpuSupportsRows(_:)`), the RLS pattern.
- **KernelBench-style demo** (`examples/kernelbench-loop/`) — a runnable generate → verify → fix loop with
  SemanticCompute as the correctness layer. The candidate is provenance-agnostic (no CUDA backend needed); a
  planted naive-softmax bug overflows `exp()`, gets diagnosed, is fixed from the cause, and re-verifies. Ships a
  CLI variant (`demo.py`, via the `sc_verify` wrapper) and an MCP agent-loop variant (`demo_mcp.py`) that
  branches on the server's typed `structuredContent` (`causeHistogram`, `compatible`) — no prose parsing.
- **Licence marker + forensic detection** (`SCLicenceMarker`, `Tools/sc-scan`, `docs/COMPLIANCE.md`) — every
  build embeds a stable, self-documenting commercial-licence marker (`SEMANTICCOMPUTE-LICENCE-MARKER/1 …`,
  queryable via `semanticcompute-parity --marker` / `--version`, exposed as `SLVersion.licenceMarker`). A
  dependency-free scanner (`Tools/sc-scan`) detects the marker + distinctive Swift symbol signatures in any
  shipped binary/app/dir (exit 1 on detection, for compliance CI). Plus an SCA-registration package
  (`Tools/sca/NOTICE`, `Tools/sca/semanticcompute.cdx.json` — CycloneDX component,
  `LicenseRef-SemanticCompute-Commercial` + `disclosureRequired`) so a customer's own SCA tooling surfaces it.
  Forensic and honest: it detects and proves undisclosed use, it does not prevent it (only a hosted service
  does), and `COMPLIANCE.md` states that ceiling explicitly.
- **HTML verification reports** (`Integrations/python/sc_report.py`) — a stdlib, dependency-free *pure renderer*
  that turns parity `--json` output into a self-contained, shareable HTML audit artifact: a per-element cause
  map + histogram + summary, light/dark, no source or browser tooling needed. Wired into both demos via
  `--html report.html` (the KernelBench one shows the loop close: v1 diverged → v2 verified). `sc_verify` gained
  a `limit=` argument so the report gets the complete mismatch list; `sc_report` refuses to paint a truncated
  map as agreeing.
- **Ecosystem worked examples** (`examples/ecosystems/`) — runnable demonstrations that SemanticCompute verifies
  the *characteristic* numerical failure each ecosystem is documented to hit: Triton TF32 rounding (triton#6054),
  vLLM cross-GPU reduction order (vllm#11526), FlashAttention causal-mask NaN (#581/#1772). Provenance-agnostic
  (no CUDA/Triton backend needed or implied); the honest basis for "verifies numerics from X" as verification of
  their output.
- **Marching-cubes isosurface family** (`MarchingCubesReference` / `…Family` / `…Lowering` + `MarchingCubesMesh`) —
  the parity-provable numeric core of turning a 3D scalar field (a segmented/greyscale DICOM volume, for NeuroAtlas)
  into a surface mesh: per cube, an 8-bit `cubeIndex` and the linearly-interpolated crossing point on each of the 12
  edges that straddle `iso`, emitted as a dense fixed record so it stays a single float buffer. IEEE-safe (no
  reassociation, no fma) so CPU↔GPU agree to the ULP; host-side triangle-table connectivity assembles a watertight
  mesh (verified: sphere χ=2, torus χ=0 under grid-edge weld). Family #86.

### Changed
- **GPU runtime consolidation.** The single-dispatch family runtimes (YIN, Chromagram-Goertzel, SoftMaskRatio,
  SeparableMedian, SpectralKalman, RobustStandardise, HarmonicFreqEKF / F0EKF, Reservoir, MoiréGrating, PLLTracker,
  MVDR weights / covariance, Kuramoto, RLS) now route through one shared `SLGPURunner` — a single compile / buffer /
  dispatch path with a cached `MetalRuntimeAdapter` — instead of each re-implementing the Metal dance. Behaviour and
  CPU↔GPU parity are unchanged (covered by the existing per-family parity tests); this is an internal consolidation
  that removes duplicated dispatch code, adds gate-crossover benchmarks (`GateCrossoverBench`) and compile-all
  coverage (`KernelCompileAllTests`). Iterated / ping-pong kernels keep their own loop (a `runIterated` helper is
  parked for the second such family).
- **Release plumbing + metadata integrity.** A `ReleaseIntegrityTests` gate fails the build if `server.json`'s
  version ≠ `SLVersion` or any doc's "N families" figure ≠ `KernelFamilyCatalogue.all.count` — release metadata is
  now held to the same no-false-green standard as parity. Linux release binaries (x86-64 + aarch64, static-stdlib,
  stripped) are built with SHA-256 checksums and the CycloneDX SBOM and published to the public `semanticcompute-dist`
  release next to the signed / notarised macOS universal binaries + `.mcpb` — all via the local `dist-sign-release.sh`
  flow (no CI secrets; the private source repo hosts no public releases). `server.json`'s download + repository URLs
  point at the dist repo. The landing page's WGSL claim is narrowed to "validated on every specimen, specimen-executed"
  to match `BACKENDS.md` (full-family WGSL execution parity is still in progress, not claimed).

### Fixed
- **Review hardening — no silent wrong dispatch / invalid module (a verifier must never do the thing it catches).**
  (1) `GPUExecutionDescriptor.derive` folded 4D through to a 1D strategy of `width` threads only — a silent
  under-dispatch; it now folds time into the z axis (`explicit3D`, `depth × time`), matching `SLMetalEmitter`.
  (2) `SLWGSLEmitter` accepted kernels it can't legally emit and produced invalid WGSL — it now **rejects**
  more-than-one writable output (`multipleWritableOutputs`) and non-Float/UInt scalar fields
  (`unsupportedScalarType`, previously mis-declared `Int`/`Bool` as `u32`) rather than emitting a broken module.
  (3) `README` catalogue count corrected (79 → 85). Regression tests added (`ReviewGuardTests`); real naga/tint
  WGSL validation still accepts every specimen. 788 tests green.
- `sc_verify` (Python wrapper) now serialises non-finite values as the CLI's `"nan"/"inf"/"-inf"` tokens, so
  NaN/Inf candidates diagnose correctly instead of failing strict-JSON parsing.
- `Tools/release.sh` verifies the CHANGELOG is in step **before** bumping `SLVersion` (previously the bump ran
  first, so a CHANGELOG mismatch aborted with the version already stranded ahead of the notes → governance red).
- **Usage metrics register across processes.** The default metrics path moved from the temp dir (which differs
  between an MCP-server subprocess and the menu-bar monitor, and is wiped on reboot) to a stable per-user
  location shared by writer and reader — `~/Library/Application Support/SemanticCompute/usage.jsonl` (macOS),
  `$XDG_DATA_HOME/semanticcompute/usage.jsonl` (Linux). The JSONL sink now creates its parent directory (the
  first write couldn't, so a non-temp default would have failed silently). The `semanticcompute-metrics-monitor`
  menu-bar app is refreshed: a version badge, a live/idle recording indicator, an actionable "how to enable"
  empty state, and the by-version / by-platform breakdowns.

## [1.5.0] — 2026-08-14

> **Platforms & verification.** SemanticCompute is **multi-platform and heavily verified**. The CLI, MCP server,
> and library build and pass their test suite on **macOS** (universal, signed + notarised) and **Linux** (x86-64,
> Swift 6.2), with **CI on both**. ~**750 tests** across **170 suites**; the platform-independent suite runs on
> both OSes (the Metal/GPU-*execution* tests are macOS-only by nature). Every kernel family is proven to agree
> with a deterministic **CPU reference** across all three backends it emits — **Metal (MSL) · portable C ·
> WebGPU (WGSL)** — under a stated ULP/tolerance policy, and the **DivergenceZoo** ships **13** canonical
> silent-divergence specimens, each asserting its declared cause (`--zoo all` self-test). Evaluator takeaway:
> it runs, and is proven correct, on macOS *and* Linux — no single-vendor lock-in.

### Changed
- **MCP server upgrades** (`semanticcompute-mcp`), following the `mcp-builder` skill. Every tool now returns
  `structuredContent` (typed) alongside its text, with an `outputSchema` on `sc_check_parity`, so agents branch
  on results instead of re-parsing prose — reinforcing the agent/closed-loop use case. `destructiveHint: false`
  added to all nine tools (the default is `true`); input schemas gained size limits (`maxItems`) and ranges;
  `sc_check_parity` / `sc_diagnose_divergence` reject oversized arrays with actionable errors; `sc_list_families`
  is now paginated (`limit`/`offset` → `hasMore`/`nextOffset`/counts); and `initialize` negotiates the protocol
  version (up to `2025-06-18`) rather than echoing the client's.

### Added
- **MCP Resources & Prompts** (`semanticcompute-mcp`) — a new capability surface beyond tools. Resources expose
  the kernel-family catalogue and the DivergenceZoo as browsable context (`semanticcompute://families`,
  `semanticcompute://zoo`, `semanticcompute://version`, plus `/{name}` and `/{id}` URI templates); three prompts
  ship reusable workflows (`verify-kernel`, `diagnose-divergence`, `find-existing-family`). `initialize` now
  advertises the `resources` and `prompts` capabilities and handles `resources/list`, `resources/templates/list`,
  `resources/read`, `prompts/list`, `prompts/get`.
- **MCP evaluation set** (`evals/mcp/`): 10 read-only, verifiable question/answer pairs (`questions.xml`) plus a
  `verify.sh` regression check that replays the canonical tool calls (and the resources/prompts) and asserts the
  answers — the `mcp-builder` Phase-4 quality gate.

## [1.4.0] — 2026-08-14

### Added
- **Python wrapper `sc_verify`** (`Integrations/python/sc_verify.py`) — a stdlib-only helper so NumPy/PyTorch
  users can feed two arrays straight to the parity doctor: `verify(reference, candidate, tolerance="ulp:1")`
  returns `{agree, diverged, exit_code, report}`. The doctor is provenance-agnostic (the candidate can come from
  CUDA/Triton/Metal/CPU), so this is all a Python user needs; it shells out to the `semanticcompute-parity` CLI.
- **`verify-numerics` SwiftPM command plugin** (`Integrations/VerifyNumericsPlugin`) — `swift package
  verify-numerics --reference ref.json --candidate cand.json [--tolerance ulp:1]` runs the parity doctor and
  surfaces any divergence as an IDE diagnostic (Xcode Issue Navigator) with CI-friendly exit codes (`0` agree /
  `1` diverged / `2` usage) — the deterministic in-editor "results + compare" surface, no MCP/agent required. It
  shells out to the `semanticcompute-parity` CLI (so every flag works, `--zoo` included) and is cross-platform.
  Shipped as a small wrapper package because a SwiftPM command plugin resolves its executable tool dependency by
  a product named after the target, which the hyphenated `semanticcompute-parity` product name otherwise blocks.
- **Linux support for the library, the CLI (`semanticcompute-parity`), and the MCP server
  (`semanticcompute-mcp`).** The verification core — CPU reference, portable-C backend, WGSL emitter, and the
  full divergence-diagnosis engine — now builds and runs on Linux (Swift 6.2), extending reach beyond the
  Apple/WebGPU niche to the CUDA / Triton / PyTorch / vLLM audience the macOS-only binaries could not serve.
  The Metal backend stays Apple-only and compiles away behind `#if canImport(Metal)`; GPU parity tests skip
  cleanly on hosts without a Metal device. Verified end-to-end by building and running the full suite in the
  official `swift:6.2` Linux container — **591 tests / 167 suites green on Linux** (the 155 Metal-only parity
  tests are conditionally excluded), macOS unchanged at **746 / 170** — and the `--zoo all` failure-lab
  self-test passes **13/13** on Linux. Reproduce locally with `Tools/linux-verify.sh`; a new Linux CI job
  (`.github/workflows/ci.yml`) makes it continuous.

### Changed
- **DSL arithmetic operators (`+ - * /`, unary `-`) are now anchored on a symbolic operand type
  (`SLSymbolicExpr`: `SLExpr` / `SLValueRef` / `SLValueHandle`) instead of `SLExprConvertible`.** Previously
  `Float`/`Double`/`Int` also satisfied the operator's parameter type, so plain numeric arithmetic in ordinary
  (non-DSL) code could resolve to the IR-building operator and silently produce an `SLExpr`. macOS's overload
  resolution happened to prefer the stdlib operator, but the Linux compiler did not — surfacing the latent
  ambiguity across ~20 families. Numeric-only arithmetic now always uses Swift's own operators; every
  expression that involves a symbol lowers to identical IR (the full 746-test macOS suite confirms zero
  behavioural change). Source-compatible for all intended DSL usage.

### Fixed
- Parallel reference loops using `DispatchQueue.concurrentPerform` (Perona–Malik, CLAHE, display-enhancement
  blur, spectral-median mask, and the chunked-STFT test) now rebind their buffer pointers as
  `nonisolated(unsafe)` locals, resolving `@Sendable`-capture errors under Linux's libdispatch. The loops
  already write disjoint output ranges, so behaviour is unchanged on every platform.

## [1.3.0] — 2026-08-13

### Added
- **Compensated (Kahan/Neumaier) summation family** (`CompensatedSumFamily`) — an accurate batched reduction,
  lowered and parity-tested (GPU Kahan reproduces the CPU reference bit-for-bit under FMA-off), plus **DivergenceZoo
  specimen #9**: a *real algorithm* where a naive/reassociated reduction silently loses the low-order bits
  (`1e8 + 100×1 − 1e8` → 0 instead of 100) and `SLDivergenceDoctor` catches it. The first family whose naive port
  genuinely diverges — the sharpest "it caught a real bug" demo.
- **Mel spectrogram + DCT-II / MFCC families** (`MelSpectrogramFamily`, `DCT2Family`, `MFCCReference`) — the
  audio-ML / MIR front end STFT alone doesn't reach: a triangular mel filterbank + log-mel, and an orthonormal
  DCT-II for cepstral coefficients. Each has a CPU reference, contract, MSL lowering, and on-device parity test
  (the cos-heavy DCT under a stated, honest tolerance).
- **`SLAccuracy` — quantified accuracy vs a higher-precision ground truth.** A product-level primitive (max abs /
  rel error, RMSE, worst ULP) that is the accuracy counterpart to the parity doctor: parity asks whether two Float
  backends *agree*; `SLAccuracy` asks how far a Float result is from a `Double` truth. `CompensatedSum`, the new
  `LogSumExp`, and `MatMul` now ship a `Double` `groundTruth`, and `AccuracyPatternTests` **measures** the pattern
  across all three (naive summation ~100 % wrong vs exact; naive log-sum-exp overflowing to ∞ vs stable; length-512
  matmul accumulation quantified at ~7e-7 relative). "Accuracy, not just parity" is now numbers, not one anecdote.
- **Log-sum-exp family** (`LogSumExpFamily`) — the overflow-safe `m + log(Σ exp(x − m))` (softmax / attention /
  logistic denominator), with a `Double` ground truth and DivergenceZoo specimen #13 (naive `log(Σ exp(x))`
  overflowing to +∞ where the stable form returns the right answer). CPU reference + contract + MSL lowering +
  on-device parity under a stated transcendental tolerance.
- Catalogue now **79 families**.
- **Directional infinity causes.** `SLDivergenceCause` now distinguishes `overflowToPositiveInfinity`,
  `overflowToNegativeInfinity`, `infinitySignFlip` (+∞ vs −∞) and `infinityCollapse` (reference ∞ → candidate
  finite) instead of one umbrella `.infinity`, and the classifier no longer mislabels a candidate that *saturated*
  an infinity as "the reference overflowed". Three new DivergenceZoo specimens (10–12) cover them, and the CLI
  `--zoo all` self-test asserts every specimen still diagnoses to its declared cause. Diagnostic labels only — no
  pass/fail verdict changes (the tolerance doctor already separated +∞/−∞/∞-vs-finite via IEEE comparison). The
  legacy `.infinity` case is retained for source/`Codable` compatibility but is no longer emitted.
- **Cause classifier over MCP.** New read-only tools `sc_diagnose_divergence` (per-element cause + ULP distance +
  hedged explanation + a cause histogram) and `sc_zoo` (list or run a `DivergenceZoo` failure specimen), so the
  "it tells you *why* it diverged" logic is reachable from any MCP agent, not just the CLI and tests.
- **CLI `--zoo all`** runs every failure specimen, asserts each diagnoses to its declared cause, and exits
  non-zero on a mismatch — a demo and a CI self-test in one; `--zoo --json` / `--zoo all --json` for machine output.
- **DivergenceZoo is now the single source of truth for the demo.** `DivergenceZoo.exportJSON()` (and
  `semanticcompute-parity --zoo export`) emit a canonical per-specimen / per-tolerance table, and
  `LandingPageZooSyncTests` pins the landing page's interactive kill-shot matrix to the live doctor — so the
  published demo can no longer silently drift from the code it demonstrates.

### Changed
- **Positioning: parity vs numerics.** README hero, the landing page, `MCP.md`, and the launch/pricing copy now
  distinguish *parity* (two backends **agree** — necessary, not sufficient, since they can agree on the same wrong
  answer) from *numerics* (the answer is **right** against a higher-precision ground truth). `sc_check_parity`'s
  comparator is provenance-agnostic, so with a ground-truth reference it is an accuracy check; `CompensatedSum` is
  the shipped exemplar. Dropped the "parity measures correctness" conflation.
- **Claims made test-backed + a doc-accuracy pass.** Added `CompensatedSumTests.doctorAsAccuracyCheck`, which
  routes the `Double` ground truth *through* `SLCompatibilityDoctor` as the reference — so "the same doctor becomes
  an accuracy check" is now proved by an executing test, not merely asserted in the docs; and tightened the GPU
  Kahan parity assertion to the **exact** tolerance so the "bit-for-bit" wording is earned. Corrected stale/
  understated docs: version strings → 1.2.0 (README + landing page), source/test counts, the WGSL "cross-vendor"
  wording → "a second, independent toolchain", and the landing hero "to the last bit" → "to the ULP".

### Fixed
- **L2-normalise is now overflow-safe** (`NormalisationFamily`). The reduction uses the divide-by-max / hypot form
  (`m = max|x|; ‖x‖ = m·√Σ(x/m)²`) in both the CPU reference and the MSL lowering (changed identically, so CPU↔GPU
  parity still holds), so a large-magnitude row no longer overflows `Σx²` to +∞ and silently collapses to
  all-zeros. Sub-ULP-identical for normal magnitudes; tiny near-zero vectors now return the true unit vector rather
  than the old `eps`-damped result (softmax / standardise unchanged). `groundTruthL2` / `naiveL2` added, and L2 is
  folded into the measured accuracy pattern (`AccuracyPatternTests`) with a regression test for the |x|=1e20
  overflow the fix closes.

## [1.2.0] — 2026-08-12

### Added
- **Divergence cause diagnosis** (`SLDivergenceDoctor` / `SLDivergenceCause`) — infers the *likely cause* of a
  CPU↔backend divergence (FMA/rounding ULP drift, denormal flush, NaN generation, overflow, signed zero,
  sign-flip/reassociation, numeric divergence), so the doctor explains *why*, not only *where*. Heuristic and
  honestly hedged; unit-tested.
- **DivergenceZoo** — a typed catalogue of the canonical silent GPU↔CPU divergences (the "failure lab"), one
  source of truth consumed by the tests, the CLI, and the landing page.
- **`semanticcompute-parity` CLI** — run the parity doctor on your OWN reference/candidate arrays (JSON files or
  stdin) with per-element cause diagnosis and CI-friendly exit codes (0 agree / 1 diverged / 2 error); `--zoo`
  runs a failure-lab specimen. Attached to releases alongside the other binaries.
- **Interactive kill-shot** on the landing page — clicking a tolerance policy (`.exact` / `.default` / `.ulp(1)`)
  re-classifies the divergence table live (self-contained JS; verified in-DOM).

### Changed
- **Repositioned as "numerical verification for heterogeneous compute"** (README + landing hero) — leading with
  the parity doctor as the product rather than "GPU compute".
- **Pricing** (`PRICING.md`): Pro £25 → £49, Enterprise "from £15k" → "from £20k"; Team/Business/Hosted listed as
  early access (not priced until the hosted service exists).
- Moved the Apache-2.0 Change-Licence text to `licenses/Apache-2.0.txt` and corrected stale Apache-2.0 / v1.0.0
  claims on the Pages site (BSL 1.1 throughout).

## [1.1.0] — 2026-08-12

### Added
- **Usage-metrics monitor** — `SCMetricsReader` (tested JSONL parse + aggregation of the opt-in metrics) plus
  `semanticcompute-metrics-monitor`, a macOS menu-bar applet that tracks the metrics file live (totals broken
  down by tool / backend / outcome / kind / family / tolerance). Reads only the local operator-enabled file; no
  network, no PII. See `METRICS.md`.
- **Distribution & launch prep** — `.spi.yml` (Swift Package Index docs), `server.json` (MCP registry manifest,
  pointing at the latest release's `.mcpb`), `Tools/make-mcpb.sh` (builds a **universal** MCP binary + a `.mcpb`
  bundle + a Homebrew/direct tarball) and `Tools/make-metrics-app.sh` (bundles the metrics monitor as a menu-bar
  `.app`) — both **attached to every GitHub Release** by `release.yml`. Plus launch + blog copy under `marketing/`.
- **Harmonic-frequency EKF family** (`HarmonicFreqEKFReference` / `…Family` / `…Lowering` / `…Runtime`) — a
  batched per-track Extended Kalman tracker with state `[A, ω]` (linear amplitude, angular frequency), random-walk
  dynamics, and a nonlinear log-magnitude measurement plus a direct frequency measurement (the row that makes ω
  observable). It is exactly the `[A, ω]` marginal of `KalmanHarmonics.HarmonicFreqEKFModel`'s per-partial block —
  that model's block-diagonal F/H/Q/R and the φ→(A,ω) decoupling let the joint 3P EKF factorise into independent
  2-state trackers, one GPU thread each (data-parallel over sources/partials, sequential over frames). CPU
  reference + `SLSemanticContract` + MSL lowering + Metal runtime (CPU fallback below `gpuMinTracks`), with GPU
  parity under a stated looser recurrence tolerance. Backs the Acoustician "studio"-tier per-partial refinement.
- **Harmonic-fused f0 EKF family** (`HarmonicF0EKFReference` / `…Family` / `…Lowering` / `…Runtime`) — the studio
  "comb centre" refiner: a batched per-series constant-velocity EKF with state `[f0, f0dot]` that fuses K
  per-harmonic log2-f0 observations (weighted mean, in the perceptually-uniform log/cents domain) into a single
  scalar nonlinear `log2(f0)` measurement update. The CV state tracks glissando/vibrato with low lag — the studio
  upgrade over a plain per-frame f0. Complements the per-partial `HarmonicFreqEKF` (different pipeline stage: this
  is the fundamental trajectory, that is each partial's amplitude+frequency). CPU reference + contract + MSL
  lowering + Metal runtime (few sources ⇒ CPU path; GPU for large batches), GPU parity at a stated tolerance.

## [1.0.0] — 2026-08-11

First tagged release. One semantic IR (`SLKernel`) lowered through one optimising front door
(`SLKernelCompiler`) to three backends, each proven to agree with a deterministic CPU reference under a
stated tolerance (`SLCompatibilityDoctor`).

### Added
- **Three backends over one IR**: Metal (`SLMetalEmitter`), portable-C (`SLCEmitter`), and WGSL/WebGPU
  (`SLWGSLEmitter`). WGSL is naga-validated and execution-parity-tested on a real WebGPU device (wgpu → Metal),
  diffed against the CPU reference — the same contract Metal/C satisfy.
- **Tolerance policy** `SLNumericTolerance` including scale-free **ULP** distance, plus shape-aware mismatch
  reporting from `SLCompatibilityDoctor`.
- **Version + capability manifest** `SLVersion` (backends, capabilities), for dependency pinning and gating.
- **MCP substrate** — the `semanticcompute-mcp` stdio server exposing `sc_check_parity`, `sc_ulp_distance`,
  `sc_list_families`, `sc_emit_kernel`, `sc_version`, `sc_suggest_families`, `sc_detect_in_code`; annotated
  read-only. See `MCP.md`.
- **Discovery** — `FamilyUsageGuide` (deterministic family suggestion) and `FamilyCodeDetector` (heuristic
  code→family shape match).
- **Opt-in usage metrics** (`SCUsageMetrics`) — privacy-by-design adoption measurement: off by default, PII-free
  by construction, operator opt-in only. See `METRICS.md`.
- **Governance** — CI parity-ran false-green gate, `GovernanceGateTests` (catalogue/guide integrity +
  version↔changelog sync), PR checklist, `RELEASING.md`, and the `Tools/vet_family.sh` / `Tools/release.sh`
  helpers.
- **Business Source License 1.1** (source-available): free for evaluation and non-production use plus a 7-day
  production trial; continued production use then requires a commercial licence; each version converts to
  **Apache-2.0** (kept as `licenses/Apache-2.0.txt`) on its Change Date. Contributor CLA (`CONTRIBUTING.md`, `NOTICE`)
  preserves the relicensing path; commercial tiers in `PRICING.md`.

### Changed
- **UK English throughout** — docs, comments, and public identifiers/rawValues/filenames (e.g.
  `KernelFamilyCatalogue`, `SLKernelOptimiser`, `SLKernelLegaliser`, `NormalisationFamily`,
  `QuantiseTransitionFamily`, `NormOp.standardise`). Deliberate exceptions kept for correctness: the GPU builtin
  `normalize` the `SLIntrinsic` mirrors, and Apple APIs (`vDSP.hanningDenormalized`, `String.capitalized`,
  `JSONSerialization`).

[Unreleased]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.30.0...HEAD
[1.30.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.29.0...v1.30.0
[1.29.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.28.0...v1.29.0
[1.28.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.27.0...v1.28.0
[1.27.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.26.0...v1.27.0
[1.26.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.25.1...v1.26.0
[1.25.1]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.25.0...v1.25.1
[1.25.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.24.0...v1.25.0
[1.24.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.23.0...v1.24.0
[1.23.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.22.1...v1.23.0
[1.22.1]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.22.0...v1.22.1
[1.22.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.21.1...v1.22.0
[1.21.1]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.21.0...v1.21.1
[1.21.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.20.0...v1.21.0
[1.20.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.19.0...v1.20.0
[1.19.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.18.0...v1.19.0
[1.18.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.17.0...v1.18.0
[1.17.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.16.0...v1.17.0
[1.16.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.15.0...v1.16.0
[1.15.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.14.0...v1.15.0
[1.14.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.13.0...v1.14.0
[1.13.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.12.0...v1.13.0
[1.12.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.11.0...v1.12.0
[1.11.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.10.4...v1.11.0
[1.10.4]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.10.3...v1.10.4
[1.10.3]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.10.2...v1.10.3
[1.10.2]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.10.1...v1.10.2
[1.10.1]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.10.0...v1.10.1
[1.10.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.9.3...v1.10.0
[1.9.3]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.9.2...v1.9.3
[1.9.2]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.9.1...v1.9.2
[1.9.1]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.9.0...v1.9.1
[1.9.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.8.0...v1.9.0
[1.8.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.7.0...v1.8.0
[1.7.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.6.1...v1.7.0
[1.6.1]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.6.0...v1.6.1
[1.6.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.5.0...v1.6.0
[1.5.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.4.0...v1.5.0
[1.4.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.3.0...v1.4.0
[1.3.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/entertrainmentuk/semanticcompute/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/entertrainmentuk/semanticcompute/releases/tag/v1.0.0


---

<!-- FINDER-STATUS:BEGIN (auto) -->
> 📊 **Doc status:** 🟢 Complete · **100%** complete · 1.30.0: 306 families (31 Image Studio + streaming prosody), suite and stress verified
> <sub>Finder tags: `Complete`, `▓▓▓▓ 75–100%` · auto-assessed 2026-11-15</sub>
<!-- AGENTS: after materially changing this module, refresh status+tag → `python3 Tools/MarkdownStatusQuickLook/tagkit.py set <THIS_FILE> <status> <percent> "<note>"` (status: complete|complete_improvable|in_progress|not_done|superseded|irrelevant). Protocol: Tools/MarkdownStatusQuickLook/DOC-STATUS-AGENTS.md -->
<!-- FS-HASH:17c56b70 -->
<!-- FINDER-STATUS:END -->
