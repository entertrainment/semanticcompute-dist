# SemanticCompute 1.31.1

1.31.1 is the published 1.31 release. It is 1.31.0 plus one fix: 1.31.0 did not build on Linux, because the new
problem-report code used `URLRequest` without importing `FoundationNetworking`. v1.31.0 was tagged but never
published as binaries. Everything below describes the 1.31 line.

## 1.31 contents

8 new families (306 → 314) for audio-electronics simulation, opt-in problem reports from licensed installations,
a full usage dashboard, and a correct MCP extension manifest. MINOR release: additive, no public `SL*` break.

### Added

**Circuit elements and modified nodal analysis** (for Circuit Lab, an experimental audio-electronics game; the
SemanticCompute families are a Float/GPU counterpart and an independent check, not the game's engine):
- An MNA netlist family for small audio circuits with one topology across a batch of instances, and seven element
  families (see `docs/CIRCUIT_ELEMENTS.md`).
- Fuzz Factory support: a PNP transistor, potentiometers with linear, audio and measured tapers, a per-sample KCL
  residual so each instance reports whether it converged, and the review's starting netlist. A two-stage fuzz in a
  feedback loop amplifies the few-ULP difference between libm's and Metal's exponentials by its gain; the parity
  contract scales with the stated small-signal gain, and the Float reference tracks a checked Double simulator to
  6 µV.

**Opt-in problem reports** (`SCDiagnostics`):
- Off unless the operator sets `SEMANTICCOMPUTE_DIAGNOSTICS=1`.
- Errors, warnings and slow operations are sent as a closed set of identifier-only fields. Never messages, inputs,
  outputs, file paths or source; the licence service refuses anything else.
- A local copy of every report sent is kept for the operator to read. Reporting never blocks or fails the
  operation. The MCP server reports failed and slow tool calls.

**Usage dashboard:** the menu-bar metrics monitor now shows 30-day calls against the previous 30, streaks, a daily
activity chart, a connection map of tools and what they touched, a popular-tools ranking, a live log and
breakdowns, from the operator's own opt-in local file. `SCMetricsDashboard` is the tested aggregation behind it.

### Changed
- The comparison tools accept up to 4 000 000 elements per array (was 100 000), configurable with
  `SEMANTICCOMPUTE_MAX_ARRAY_ELEMENTS`; the advertised schema limits derive from the same constant.
- The repositories live under the `entertrainment` account; release tooling and the installer name it.
- Pro can be bought online; the licence key is issued as soon as payment completes.

### Fixed
- The MCP extension (`.mcpb`) manifest now lists all 28 tools the server serves (1.30.0 listed 20), and packaging
  refuses a manifest that differs from the server.
- No build warning from CIEDE2000's 25⁷ constant (identical value).
- Swift 6.2 type-check timeouts in the imaging tests; the symbol scanner skips hidden files.
- The Linux release-archive build works on Docker Desktop and colima.

### Not in this release
- No NVIDIA run of the families added since checkpoint `2b63e64`.
- No container image.
