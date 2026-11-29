# SemanticCompute 1.30.0

32 new families (274 → 306): 31 for Image Studio, the photo editor behind Hidden Gem Vintage, and streaming
prosody analysis for AssistantApp. Each has a deterministic CPU reference, a stated contract and an external or
closed-form oracle in its tests. The 22 GPU families have a Metal lowering held to that reference under a measured
tolerance: 17 carry bit-exact contracts and SSIM measures bit-exact too, all apart from subnormals, which Metal
flushes; CIEDE2000, the Bayes update, exposure fusion and Stokes AoLP differ by a few ULP through `exp`, `sin`,
`cos` or `atan2`. The 10 host-only families say so.
MINOR release: additive, no public `SL*` break.

## Added

**Image Studio: validation** (the roadmap's replay rule ΔE00 ≤ 0.5, reference metrics, documentary regions):
- CIEDE2000 colour difference, with sRGB, Display P3 and linear RGB → Lab on the host.
  - Reproduces Sharma, Wu and Dalal's 34 published pairs (Double ≤ 5e−5, Float ≤ 2e−4) and scikit-image.
  - The hue uses a pinned arctangent, bit-identical on CPU and Metal, so both take the same branch at the
    formula's 180° discontinuity. Metal within 2.3e−5 ΔE.
- SSIM (Gaussian 11 × 11, σ = 1.5): scikit-image's values; Metal bit-exact.
- Masked fidelity bound: per-region worst and mean deviation against a bound per region. A NaN fails its region;
  an empty region passes and says so. A ΔE00 map can be the deviation.
- Per-pixel ensemble variance; uncertainty calibration (coverage at 1–3 σ and ENCE, host-only); gradient structure
  change (Sobel structure added or removed against the source: evidence for invented or erased detail).

**Image Studio: assessment and calibration:**
- Focus map (variance of the Laplacian; closed form for a sinusoid).
- Noise-level fit (variance = a·I + b from masked flat tiles; refuses a one-level fit).
- Blockiness (JPEG grid with an offset search; a real ImageIO JPEG as the oracle).
- Banding detection (catches Core Image's own posterise output).
- Spectral alias probe (moiré against real weave, with a two-capture fold test; one tile alone cannot tell them
  apart, and the family says so).
- Slanted-edge MTF (ISO 12233; Gaussian edges match the closed form within 0.03, MTF50 within 3 %).
- Colour chart fit (3 × 3 or exposure-invariant root-polynomial, ΔE00 per patch and held out).
- Lens distortion correction (Brown–Conrady per channel, so it also corrects lateral chromatic aberration).
- Flat-field fit (polynomial vignette surface and its gain map).
- Camera response fit (Debevec–Malik, host-only).

**Image Studio: reconstruction, fusion and capture planning:**
- Image formation operator (blur, downsample, Bayer mosaic) with its exact adjoint: ⟨Ax, y⟩ = ⟨x, Aᵀy⟩ to 8.7e−18
  in Double; measurement residual (z-scores under the noise model; it can rule a restoration out, never certify one).
- Demosaic (bilinear equals OpenCV's; Malvar–He–Cutler reproduces the paper's coefficients).
- Total-variation prox (Chambolle), checked against Condat's exact 1-D algorithm; gradient and adjoint check
  (host-only).
- Homography fit (normalised DLT and seeded RANSAC; OpenCV agreement), Laplacian pyramid (OpenCV `pyrDown`/`pyrUp`),
  exposure fusion (OpenCV's Mertens), robust burst merge.
- Linear Stokes polarisation (DoLP, AoLP, diffuse/specular split), photometric stereo (rendered sphere: normals
  within 0.025°).
- Spectral reflectance → XYZ (CIE 1931 2° and D65 tables, CC BY-SA 4.0, attributed); spectral estimate from RGB
  (host-only, labelled an estimate, reporting how ill-posed each answer is).
- Discrete Bayes update (log-sum-exp; the log evidence has an input-scaled contract because it cancels near zero)
  and expected information gain (host-only), for choosing the next photograph.

**Speech (AssistantApp's Actor Rehearsal Studio):**
- Streaming prosody analysis (host-only): streamed equals batch bit for bit, for any block partition and prefix.

## Verified for this release
- Full suite green on macOS: 2,031 core tests in 398 suites, plus 65 workbench and 11 others.
- Stress lab (tiers A, B, D) over all 22 imaging GPU families, quick and full mode: 0 criticals after one fix (the
  CIEDE2000 hue, above). Remaining warnings are the GPU's subnormal flush, verified case by case and now stated in
  each contract.
- Image Studio's own CPU mask code (`Morphology`) checked against SC: distance transform, disc erode and dilate and
  4-neighbour components agree exactly; box mean within 1.1e−6 and guided filter within 3e−5 of a Double oracle.

## Not in this release
- No NVIDIA run: every family added since checkpoint `2b63e64` is unverified on CUDA hardware.
- Linux: run by CI on the release PR (macOS and the swift:6.2 container job).


---

<!-- FINDER-STATUS:BEGIN (auto) -->
> 📊 **Doc status:** 🟢 Complete · **100%** complete · 1.30.0: 306 families (31 Image Studio + streaming prosody), suite and stress verified
> <sub>Finder tags: `Complete`, `▓▓▓▓ 75–100%` · auto-assessed 2026-11-15</sub>
<!-- AGENTS: after materially changing this module, refresh status+tag → `python3 Tools/MarkdownStatusQuickLook/tagkit.py set <THIS_FILE> <status> <percent> "<note>"` (status: complete|complete_improvable|in_progress|not_done|superseded|irrelevant). Protocol: Tools/MarkdownStatusQuickLook/DOC-STATUS-AGENTS.md -->
<!-- FS-HASH:da3acecb -->
<!-- FINDER-STATUS:END -->
