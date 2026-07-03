#!/usr/bin/env bash
#
# JOJONET — one-command install + launch
#   curl -fsSL https://raw.githubusercontent.com/kalantar021/jojonet/main/install.sh | sudo bash
#

set -Eeuo pipefail

JOJONET_BIN="/usr/local/bin/jojonet"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || echo /tmp)"
LOCAL_SOURCE="$SCRIPT_DIR/jojonet"

GITHUB_USER="${JOJONET_GITHUB_USER:-kalantar021}"
GITHUB_REPO="${JOJONET_GITHUB_REPO:-jojonet}"
GITHUB_BRANCH="${JOJONET_GITHUB_BRANCH:-main}"
REMOTE_URL="https://raw.githubusercontent.com/${GITHUB_USER}/${GITHUB_REPO}/${GITHUB_BRANCH}/jojonet"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

AUTO_RUN=1
USE_REMOTE=0

log()  { echo -e "${GREEN}[+]${NC} $*"; }
warn() { echo -e "${YELLOW}[!]${NC} $*"; }
fail() { echo -e "${RED}[!]${NC} $*" >&2; exit 1; }

show_banner() {
    echo ""
    echo -e "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║${NC}  ${YELLOW}JOJONET${NC} Installer — Version 1                               ${CYAN}║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo -e "${YELLOW}  Dependencies, download, setup — all handled here.${NC}"
    echo ""
}

usage() {
    cat <<EOF

  ╔══════════════════════════════════════════════════════════════╗
  ║  JOJONET Installer — Version 1                               ║
  ╚══════════════════════════════════════════════════════════════╝

  Install + open menu (one command):

    curl -fsSL https://raw.githubusercontent.com/${GITHUB_USER}/${GITHUB_REPO}/${GITHUB_BRANCH}/install.sh | sudo bash

  From a local clone:

    sudo bash install.sh

  Options:
    --remote    Force download from GitHub
    --no-run    Install only (do not open menu)
    -h, --help  Show this help

EOF
}

parse_args() {
    local arg
    for arg in "$@"; do
        case "$arg" in
            --remote)  USE_REMOTE=1 ;;
            --no-run)  AUTO_RUN=0 ;;
            -h|--help) usage; exit 0 ;;
            *) warn "Unknown option ignored: $arg" ;;
        esac
    done
}

install_system_deps() {
    local pkgs=(iproute2 nftables procps iputils-ping curl openssl util-linux sed iptables)
    local missing=() cmd

    for cmd in ip nft awk grep systemctl sysctl ping flock mktemp curl openssl sed; do
        command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
    done

    if (( ${#missing[@]} == 0 )); then
        command -v unzip >/dev/null 2>&1 || true
        return 0
    fi

    warn "Installing system packages..."
    if command -v apt-get >/dev/null 2>&1; then
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -qq
        apt-get install -y -qq "${pkgs[@]}" unzip libpcap0.8 2>/dev/null || \
            apt-get install -y "${pkgs[@]}" unzip libpcap0.8
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y iproute nftables procps-ng iputils openssl util-linux unzip iptables libpcap
    elif command -v yum >/dev/null 2>&1; then
        yum install -y iproute nftables procps-ng iputils openssl util-linux unzip iptables libpcap
    else
        fail "Unsupported package manager. Install: ip nft awk systemctl sysctl ping curl openssl sed iptables"
    fi
    log "System packages OK."
}

install_from_file() {
    local src="$1"
    [[ -f "$src" ]] || fail "Source not found: $src"

    install -d -m755 /usr/local/bin
    install -d -m700 /etc/jojonet/instances
    install -d -m700 /etc/jojonet/keys
    install -d -m700 /etc/jojonet/paqet
    install -m755 "$src" "$JOJONET_BIN"
    sed -i 's/\r$//' "$JOJONET_BIN" 2>/dev/null || true

    log "Installed: $JOJONET_BIN"
}

download_remote() {
    log "Downloading from GitHub..."
    local tmp
    tmp="$(mktemp)"
    if ! curl -fsSL "$REMOTE_URL" -o "$tmp"; then
        rm -f "$tmp"
        fail "Download failed: $REMOTE_URL"
    fi
    install_from_file "$tmp"
    rm -f "$tmp"
}

verify_and_prepare() {
    [[ -x "$JOJONET_BIN" ]] || fail "Binary not executable: $JOJONET_BIN"
    if head -1 "$JOJONET_BIN" | grep -q $'\r'; then
        sed -i 's/\r$//' "$JOJONET_BIN"
        warn "Fixed CRLF line endings."
    fi
    log "Preparing runtime (templates + boot persistence)..."
    set +e
    "$JOJONET_BIN" --bootstrap >/dev/null 2>&1 || "$JOJONET_BIN" --refresh-templates >/dev/null 2>&1
    set -e
    log "Ready — tunnels survive reboot automatically."
}

launch_menu() {
    echo ""
    log "Launching JOJONET..."
    sleep 1
    exec "$JOJONET_BIN"
}

main() {
    parse_args "$@"

    if (( EUID != 0 )); then
        fail "Run as root: curl ... | sudo bash"
    fi

    show_banner
    install_system_deps

    if (( USE_REMOTE == 1 )) || [[ ! -f "$LOCAL_SOURCE" ]]; then
        download_remote
    else
        install_from_file "$LOCAL_SOURCE"
    fi

    verify_and_prepare

    if (( AUTO_RUN == 1 )); then
        launch_menu
    else
        echo ""
        log "Install complete. Run: sudo jojonet"
    fi
}

main "$@"
