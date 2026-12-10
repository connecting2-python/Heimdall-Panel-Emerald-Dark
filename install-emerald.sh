#!/bin/bash
# =============================================================================
#  Heimdall Panel — "Emerald Dark" fork installer (build from source)
#
#  Installs the panel from THIS fork's source so the custom emerald dark UI
#  is embedded inside the compiled binary. Works on Debian/Ubuntu, RHEL
#  family (CentOS/Rocky/Alma/Fedora), Arch and Alpine.
#
#  Usage (as root):
#    bash <(curl -Ls https://raw.githubusercontent.com/connecting2-python/Heimdall-Panel-Emerald-Dark/main/install-emerald.sh)
#
#  Env overrides:
#    HEIMDALL_REPO      git URL to clone (default: this fork)
#    HEIMDALL_SRC_DIR   where to clone/build (default: /opt/heimdall-panel)
#    NODE_VERSION        Node LTS version to install when the system Node lacks
#                        `node:sqlite` (default: latest LTS)
# =============================================================================
set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; CYAN='\033[0;36m'; YELLOW='\033[0;33m'; PLAIN='\033[0m'

log()  { echo -e "${CYAN}[heimdall]${PLAIN} $*"; }
info() { echo -e "${GREEN}[heimdall]${PLAIN} $*"; }
warn() { echo -e "${YELLOW}[heimdall]${PLAIN} $*"; }
err()  { echo -e "${RED}[heimdall] error:${PLAIN} $*"; exit 1; }

REPO="${HEIMDALL_REPO:-https://github.com/connecting2-python/Heimdall-Panel-Emerald-Dark.git}"
SRC_DIR="${HEIMDALL_SRC_DIR:-/opt/heimdall-panel}"
INSTALL_DIR="/usr/local/x-ui"
BIN="$INSTALL_DIR/x-ui"
NODE_VERSION="${NODE_VERSION:-}"

# ---------------------------------------------------------------- root check
if [[ $EUID -ne 0 ]]; then
  err "Please run this script with root privilege (sudo -s first)."
fi

# ---------------------------------------------------------- OS / architecture
if [[ -f /etc/os-release ]]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  release="$ID"
elif [[ -f /usr/lib/os-release ]]; then
  # shellcheck disable=SC1091
  . /usr/lib/os-release
  release="$ID"
else
  err "Could not detect the OS."
fi

case "$(uname -m)" in
  x86_64 | amd64) ARCH="amd64"; NODE_ARCH="x64" ;;
  aarch64 | arm64) ARCH="arm64"; NODE_ARCH="arm64" ;;
  *) err "Unsupported CPU architecture: $(uname -m)" ;;
esac
info "OS: ${release} | Arch: ${ARCH}"

# ------------------------------------------------------- package manager help
pkg_update() {
  case "${release}" in
    ubuntu | debian | linuxmint | kali | armbian) apt-get update -y ;;
    fedora | rhel | centos | almalinux | rocky | ol) dnf makecache -y ;;
    arch | manjaro | parch | endeavouros) pacman -Sy --noconfirm ;;
    alpine) apk update ;;
    opensuse-tumbleweed | opensuse-leap) zypper refresh ;;
    *) : ;;
  esac
}

pkg_install() {
  case "${release}" in
    ubuntu | debian | linuxmint | kali | armbian)
      apt-get install -y "$@" ;;
    fedora | rhel | centos | almalinux | rocky | ol)
      dnf install -y "$@" ;;
    arch | manjaro | parch | endeavouros)
      pacman -S --noconfirm --needed "$@" ;;
    alpine)
      apk add --no-cache "$@" ;;
    opensuse-tumbleweed | opensuse-leap)
      zypper -q install -y "$@" ;;
    *)
      warn "Unknown distro; trying apt-get..."
      apt-get install -y "$@" ;;
  esac
}

# ------------------------------------------------------------ base packages
log "Installing base packages..."
pkg_update
case "${release}" in
  alpine)  pkg_install bash curl git tar xz ca-certificates build-base ;;
  arch | manjaro | parch | endeavouros) pkg_install curl git tar xz ca-certificates base-devel ;;
  fedora | rhel | centos | almalinux | rocky | ol) pkg_install curl git tar xz ca-certificates gcc make ;;
  *)       pkg_install curl git tar xz-utils ca-certificates build-essential ;;
esac

# ---------------------------------------------------------- Node.js toolchain
# Vite 8 imports `node:sqlite`, which is only available on newer Node builds.
# We therefore accept an existing Node only if it actually provides that
# module; otherwise we install the latest Node LTS (or $NODE_VERSION).
ensure_node() {
  if command -v node >/dev/null 2>&1 && node -e 'require("node:sqlite")' >/dev/null 2>&1; then
    info "Using existing Node.js $(node -v) (supports node:sqlite)"
    return
  fi

  local v="$NODE_VERSION"
  if [[ -z "$v" ]]; then
    log "Resolving latest Node LTS version..."
    if command -v node >/dev/null 2>&1; then
      v=$(node -e 'fetch("https://nodejs.org/dist/index.json").then(r=>r.json()).then(a=>{const x=a.find(i=>i.lts);if(x)console.log(x.version.replace(/^v/,""));else process.exit(1)}).catch(()=>process.exit(1))') \
        || true
    fi
    if [[ -z "$v" ]]; then
      # Fallback when no node exists yet: derive the version from the
      # latest-v24.x SHASUMS listing (curl only, no node needed).
      v=$(curl -fsSL --retry 3 "https://nodejs.org/dist/latest-v24.x/SHASUMS256.txt" \
        | grep -o "node-v24\.[0-9.]*-linux-${NODE_ARCH}.tar.xz" \
        | head -n1 | sed -E 's/node-(v[0-9.]+)-linux.*/\1/')
    fi
    [[ -n "$v" ]] || err "Could not determine a Node.js version to install"
  fi

  log "Installing Node.js ${v} (official build)..."
  local tarball="node-${v}-linux-${NODE_ARCH}"
  local dl="https://nodejs.org/dist/${v}/${tarball}.tar.xz"
  local tmp
  tmp=$(mktemp -d)
  curl -fsSL --retry 3 -o "$tmp/node.tar.xz" "$dl" || err "Failed to download Node.js (${dl})"
  tar -xJf "$tmp/node.tar.xz" -C "$tmp"
  install -d /usr/local/lib/nodejs
  rm -rf "/usr/local/lib/nodejs/${tarball}"
  cp -a "$tmp/${tarball}" /usr/local/lib/nodejs/
  ln -sf "/usr/local/lib/nodejs/${tarball}/bin/node" /usr/local/bin/node
  ln -sf "/usr/local/lib/nodejs/${tarball}/bin/npm" /usr/local/bin/npm
  ln -sf "/usr/local/lib/nodejs/${tarball}/bin/npx" /usr/local/bin/npx
  rm -rf "$tmp"
  info "Node.js $(node -v) installed"
}

# ------------------------------------------------------------- Go toolchain
ensure_go() {
  if command -v go >/dev/null 2>&1 && [[ "$(go version | sed -E 's/.*go([0-9]+\.[0-9]+).*/\1/')" > "1.24" ]]; then
    info "Using existing Go $(go version | awk '{print $3}')"
    return
  fi
  log "Installing latest stable Go..."
  local gv
  gv=$(curl -fsSL --retry 3 "https://go.dev/VERSION?m=text" | head -n1) || err "Failed to query go.dev version"
  [[ "$gv" == go1.* ]] || err "Unexpected Go version string: ${gv}"
  local tmp
  tmp=$(mktemp -d)
  curl -fsSL --retry 3 -o "$tmp/go.tar.gz" "https://go.dev/dl/${gv}.linux-${ARCH}.tar.gz" \
    || err "Failed to download Go (${gv})"
  rm -rf /usr/local/go
  tar -C /usr/local -xzf "$tmp/go.tar.gz"
  rm -rf "$tmp"
  ln -sf /usr/local/go/bin/go /usr/local/bin/go
  ln -sf /usr/local/go/bin/gofmt /usr/local/bin/gofmt
  info "Go $(go version | awk '{print $3}') installed"
}

ensure_node
ensure_go

# ------------------------------------------------------- checkout source code
if [[ -d "$SRC_DIR/.git" ]]; then
  log "Updating existing source at ${SRC_DIR}..."
  git -C "$SRC_DIR" fetch origin main
  git -C "$SRC_DIR" reset --hard origin/main
else
  log "Cloning source into ${SRC_DIR}..."
  install -d -m 755 "$(dirname "$SRC_DIR")"
  git clone --depth 1 --branch main "$REPO" "$SRC_DIR" || err "Failed to clone ${REPO}"
fi
cd "$SRC_DIR"

# ---------------------------------------------------------------- build frontend
log "Building frontend (emerald dark UI)..."
cd frontend
npm ci --no-audit --no-fund
npx vite build
cd ..

# ---------------------------------------------------------------- build Go binary
log "Building the panel binary... (this takes a couple of minutes)"
mkdir -p internal/web/dist
install -d -m 755 "$INSTALL_DIR"
go build -trimpath -ldflags "-s -w" -o "$BIN.tmp" .
[[ -x "$BIN.tmp" ]] || err "Build failed: no binary produced"

# ---------------------------------------------------------------- install service
log "Installing to ${INSTALL_DIR}..."
if command -v systemctl >/dev/null 2>&1; then
  systemctl stop x-ui >/dev/null 2>&1 || true
fi

install -d -m 755 "$INSTALL_DIR"
install -m 755 "$BIN.tmp" "$BIN"
rm -f "$BIN.tmp"

if command -v systemctl >/dev/null 2>&1; then
  if [[ "${release}" == "arch" || "${release}" == "manjaro" || "${release}" == "parch" || "${release}" == "endeavouros" ]]; then
    install -m 644 "$SRC_DIR/x-ui.service.arch" /etc/systemd/system/x-ui.service
  else
    install -m 644 "$SRC_DIR/x-ui.service.debian" /etc/systemd/system/x-ui.service
  fi
  systemctl daemon-reload
  systemctl enable --now x-ui
elif [[ "${release}" == "alpine" ]]; then
  install -m 755 "$SRC_DIR/x-ui.rc" /etc/init.d/x-ui
  rc-update add x-ui default
  rc-service x-ui start
else
  warn "No systemd or OpenRC found; start the binary manually: $BIN"
fi

# ---------------------------------------------------------------------- output
IP=$(curl -fsSL --max-time 5 "https://api4.ipify.org" 2>/dev/null || echo "YOUR_SERVER_IP")

echo
echo -e "${GREEN}══════════════════════════════════════════════════════════${PLAIN}"
echo -e "${GREEN}  Heimdall Panel (Emerald Dark) installed successfully!${PLAIN}"
echo -e "${GREEN}══════════════════════════════════════════════════════════${PLAIN}"
echo
echo -e "  Access URL : ${CYAN}http://${IP}:2053/panel${PLAIN}"
echo -e "              (or http://<server-ip>:2053/panel)"
echo
echo -e "  Default user: ${YELLOW}admin${PLAIN}"
echo -e "  Default pass: ${YELLOW}admin${PLAIN}   (change it after first login)"
echo
echo -e "  Source build : ${SRC_DIR}"
echo -e "  Re-run this script to update the panel to the latest fork commit."
echo
echo -e "  Tip: open port 2053 in your firewall for remote access."
echo
