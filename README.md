# SemanticCompute — distribution

**Numerical verification for heterogeneous compute.** Bring any two arrays — a CUDA, Metal, Triton, or
hand-written kernel result and the reference you trust — and prove they agree under a tolerance you state, or get
an exact account of where and why they diverge. SemanticCompute classifies FMA contraction, denormal flushing,
NaN/infinity differences, reduction order, and ULP drift, and measures accuracy against a higher-precision truth
where a family supplies one. Verification is the product; SemanticCompute is not a general GPU framework.

This is the **public binary distribution** repository: signed/notarised macOS and native Linux artifacts,
checksums, SBOM, evidence, release notes, and the commercial licence. Source is not distributed here; source
review is available under NDA.

The current **v1.30.0** release contains 306 verified families and 28 MCP tools. It adds 32 families: 31 for
photographic validation, assessment, calibration and reconstruction (CIEDE2000 reproducing Sharma's published
pairs, SSIM, masked fidelity bounds, focus and noise maps, slanted-edge MTF, colour-chart and lens fits, an
image-formation operator with its exact adjoint, demosaicing, exposure fusion, polarisation, photometric stereo and
more) plus streaming prosody analysis. 22 run on the GPU under a measured tolerance, 17 of them bit-exact; the 10
host-only families say so.

- **Licence-gated binaries.** CLI, MCP, Live and workbench compute operations require an active expiring,
  revocable entitlement. Trial keys can have execution-credit and installation ceilings; paid keys follow their
  plan. Help, version, MCP discovery and health remain available for activation diagnosis.
- **Buy online.** Pro is £49/month per developer from the [pricing page](https://entertrainment.github.io/semanticcompute-dist/pricing.html);
  the licence key is shown as soon as payment completes.
- **Complete native cut.** macOS is universal, Developer-ID signed and notarised. Linux x86-64 and AArch64
  archives are built from the tagged commit in the Swift 6.2 container. The 16-asset release also carries the
  macOS workbench, SHA-256 checksums, a CycloneDX SBOM, the notice, and scoped CUDA compile/device evidence.
- **Agent-ready.** One MCPB or stdio executable serves the same tools to Claude, Codex, Gemini, VS Code, Cursor,
  Windsurf and other MCP clients. The MCPB requests the licence key as a masked required field.
- **No container image for 1.30.0.** The Docker MCP image is not published for this release.
- **Hosted-trial boundary.** The public Cloudflare entitlement/control plane is online, while browser execution
  stays disabled until a pinned runner passes its public canary. No hosted CPU or NVIDIA execution is implied.
- **Legacy boundary.** Licence terms still apply to v1.22.1 and earlier copies that were already downloaded, but
  those executables predate online enforcement and are no longer distributed.

Start here:

- **[v1.30.0 release notes](RELEASE_NOTES_1.30.0.md)** — capabilities, evidence, assets, setup, and limits.
- **[CHANGELOG.md](CHANGELOG.md)** — complete version history.
- **[QUICKSTART.md](QUICKSTART.md)** — verify a kernel result in ten minutes.
- **[docs/INSTALL-MCP.md](docs/INSTALL-MCP.md)** — Claude, Codex, Gemini, and editor-agent setup.
- **[TRUST.md](TRUST.md)** — how to evaluate a closed-source verifier.
- **[EULA.md](EULA.md)** — binary licence and production-use boundary.
- **[NOTICE](NOTICE)** and **[SBOM](semanticcompute.cdx.json)** — composition and licence metadata.
- **[Live product page](https://entertrainment.github.io/semanticcompute-dist/)**.
- **[Licence-service privacy](https://entertrainment.github.io/semanticcompute-dist/licence-privacy.html)**.

Install after receiving a trial or paid key:

```bash
export SEMANTICCOMPUTE_LICENCE_KEY='sc_lic_…'
curl -fsSL https://raw.githubusercontent.com/entertrainment/semanticcompute-dist/main/install.sh | bash
```

The installer is pinned to 1.30.0, downloads all three native products plus `SHA256SUMS.txt`, verifies each asset,
and only then installs. On Linux the executables need libcurl 4 (Debian/Ubuntu: `apt-get install libcurl4`). Commercial licensing and design partnerships: **douglas@entertrainment.co.uk**.
