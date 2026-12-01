#!/usr/bin/env bash
# Install checksum-verified SemanticCompute 1.31.1 native distribution executables.
set -euo pipefail

VERSION="${SC_VERSION:-1.31.1}"
REPOSITORY="${SC_DIST_REPOSITORY:-entertrainment/semanticcompute-dist}"
INSTALL_DIR="${SC_INSTALL_DIR:-$HOME/.local/bin}"
BASE_URL="https://github.com/${REPOSITORY}/releases/download/v${VERSION}"

case "$(uname -s):$(uname -m)" in
  Darwin:arm64|Darwin:x86_64)
    MCP_ASSET="semanticcompute-mcp-macos-universal.tar.gz"
    PARITY_ASSET="semanticcompute-parity-macos-universal"
    LIVE_ASSET="semanticcompute-live-macos-universal.tar.gz"
    LIVE_PAYLOAD="semanticcompute-live-macos-universal"
    # macOS only: receipt signing uses CryptoKit, which Linux builds compile out. Releases before it shipped have
    # no such asset, so it is installed only when SHA256SUMS.txt lists it.
    WORKBENCH_ASSET="semanticcompute-workbench-macos-universal.tar.gz"
    WORKBENCH_PAYLOAD="semanticcompute-workbench-macos-universal"
    ;;
  Linux:x86_64)
    MCP_ASSET="semanticcompute-mcp-linux-x86_64.tar.gz"
    PARITY_ASSET="semanticcompute-parity-linux-x86_64.tar.gz"
    LIVE_ASSET="semanticcompute-live-linux-x86_64.tar.gz"
    LIVE_PAYLOAD="semanticcompute-live"
    ;;
  Linux:aarch64|Linux:arm64)
    MCP_ASSET="semanticcompute-mcp-linux-aarch64.tar.gz"
    PARITY_ASSET="semanticcompute-parity-linux-aarch64.tar.gz"
    LIVE_ASSET="semanticcompute-live-linux-aarch64.tar.gz"
    LIVE_PAYLOAD="semanticcompute-live"
    ;;
  *)
    echo "Unsupported platform: $(uname -s) $(uname -m)" >&2
    exit 1
    ;;
esac

# The Linux executables link the Swift runtime statically but load libcurl 4 at start-up. Without it every one of
# them fails with a bare loader error, so say so before downloading anything. Skip the check where ldconfig is absent.
if [[ "$(uname -s)" == Linux ]]; then
  LDCONFIG="$(command -v ldconfig || echo /sbin/ldconfig)"
  if [[ -x "$LDCONFIG" ]] && ! "$LDCONFIG" -p 2>/dev/null | grep -q 'libcurl\.so\.4'; then
    echo "SemanticCompute's Linux executables need libcurl 4 at runtime." >&2
    echo "Install it first (Debian/Ubuntu: sudo apt-get install libcurl4), then re-run this installer." >&2
    exit 1
  fi
fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/semanticcompute-install.XXXXXX")"
cleanup() { rm -rf "$WORK"; }
trap cleanup EXIT

download() {
  local name="$1"
  curl --fail --location --silent --show-error "$BASE_URL/$name" --output "$WORK/$name"
}

verify() {
  local name="$1" expected actual
  expected="$(awk -v file="$name" '$2 == file || $2 == "*" file { print $1; exit }' "$WORK/SHA256SUMS.txt")"
  [[ "$expected" =~ ^[0-9a-fA-F]{64}$ ]] || {
    echo "SHA256SUMS.txt has no valid entry for $name" >&2
    exit 1
  }
  if command -v shasum >/dev/null 2>&1; then
    actual="$(shasum -a 256 "$WORK/$name" | awk '{print $1}')"
  elif command -v sha256sum >/dev/null 2>&1; then
    actual="$(sha256sum "$WORK/$name" | awk '{print $1}')"
  else
    echo "Install shasum or sha256sum before installing SemanticCompute." >&2
    exit 1
  fi
  [[ "$actual" == "$expected" ]] || {
    echo "Checksum mismatch for $name" >&2
    exit 1
  }
}

echo "Downloading SemanticCompute v${VERSION} for $(uname -s) $(uname -m)…"
download SHA256SUMS.txt
WORKBENCH_ASSET="${WORKBENCH_ASSET:-}"
if [[ -n "$WORKBENCH_ASSET" ]] && ! awk -v file="$WORKBENCH_ASSET" '$2 == file || $2 == "*" file { found = 1 } END { exit !found }' "$WORK/SHA256SUMS.txt"; then
  WORKBENCH_ASSET=""
fi
for asset in "$MCP_ASSET" "$PARITY_ASSET" "$LIVE_ASSET"; do
  download "$asset"
  verify "$asset"
done

mkdir -p "$WORK/mcp" "$WORK/parity" "$WORK/live"
tar -C "$WORK/mcp" -xzf "$WORK/$MCP_ASSET"
if [[ "$PARITY_ASSET" == *.tar.gz ]]; then
  tar -C "$WORK/parity" -xzf "$WORK/$PARITY_ASSET"
  PARITY_PAYLOAD="semanticcompute-parity"
else
  cp "$WORK/$PARITY_ASSET" "$WORK/parity/semanticcompute-parity"
  PARITY_PAYLOAD="semanticcompute-parity"
fi
tar -C "$WORK/live" -xzf "$WORK/$LIVE_ASSET"
if [[ -n "$WORKBENCH_ASSET" ]]; then
  download "$WORKBENCH_ASSET"
  verify "$WORKBENCH_ASSET"
  mkdir -p "$WORK/workbench"
  tar -C "$WORK/workbench" -xzf "$WORK/$WORKBENCH_ASSET"
  [[ -f "$WORK/workbench/$WORKBENCH_PAYLOAD" ]]
fi

[[ -x "$WORK/mcp/semanticcompute-mcp" || -f "$WORK/mcp/semanticcompute-mcp" ]]
[[ -f "$WORK/parity/$PARITY_PAYLOAD" ]]
[[ -f "$WORK/live/$LIVE_PAYLOAD" ]]

mkdir -p "$INSTALL_DIR"
install -m 0755 "$WORK/mcp/semanticcompute-mcp" "$INSTALL_DIR/semanticcompute-mcp"
install -m 0755 "$WORK/parity/$PARITY_PAYLOAD" "$INSTALL_DIR/semanticcompute-parity"
install -m 0755 "$WORK/live/$LIVE_PAYLOAD" "$INSTALL_DIR/semanticcompute-live"
if [[ -n "$WORKBENCH_ASSET" ]]; then
  install -m 0755 "$WORK/workbench/$WORKBENCH_PAYLOAD" "$INSTALL_DIR/semanticcompute-workbench"
fi

if [[ "$(uname -s)" == Darwin ]]; then
  codesign --verify --strict --all-architectures "$INSTALL_DIR/semanticcompute-mcp"
  codesign --verify --strict --all-architectures "$INSTALL_DIR/semanticcompute-parity"
  codesign --verify --strict --all-architectures "$INSTALL_DIR/semanticcompute-live"
  if [[ -n "$WORKBENCH_ASSET" ]]; then
    codesign --verify --strict --all-architectures "$INSTALL_DIR/semanticcompute-workbench"
  fi
fi

"$INSTALL_DIR/semanticcompute-parity" --version
cat <<NOTICE

Installed checksum-verified SemanticCompute v${VERSION} executables in:
  ${INSTALL_DIR}

Before compute operations, place the key delivered after trial approval or purchase in your protected shell or
agent environment:
  export SEMANTICCOMPUTE_LICENCE_KEY='sc_lic_…'

Register the MCP executable with one or more agents:
  claude mcp add semanticcompute -s user -e SEMANTICCOMPUTE_LICENCE_KEY="\$SEMANTICCOMPUTE_LICENCE_KEY" -- ${INSTALL_DIR}/semanticcompute-mcp
  codex mcp add semanticcompute --env SEMANTICCOMPUTE_LICENCE_KEY="\$SEMANTICCOMPUTE_LICENCE_KEY" -- ${INSTALL_DIR}/semanticcompute-mcp
  gemini mcp add semanticcompute ${INSTALL_DIR}/semanticcompute-mcp --scope user --env SEMANTICCOMPUTE_LICENCE_KEY="\$SEMANTICCOMPUTE_LICENCE_KEY"

Claude Desktop can instead install semanticcompute-mcp.mcpb from the same release and will request the key in a
masked required field. Never put a real key in a repository or command-line argument to a SemanticCompute binary.
NOTICE
