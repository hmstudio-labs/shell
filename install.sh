#!/bin/bash
set -euo pipefail

# Docker Service Installer - Main Script
# Usage: bash install.sh or curl -fsSL https://openclaw.ai/install.sh | bash

BOLD='\033[1m'
ACCENT='\033[38;2;102;126;234m'    # indigo-bright  #667eea
INFO='\033[38;2;136;146;176m'       # text-secondary #8892b0
SUCCESS='\033[38;2;0;229;204m'      # cyan-bright   #00e5cc
WARN='\033[38;2;255;176;32m'        # amber
ERROR='\033[38;2;230;57;70m'        # coral-mid     #e63946
MUTED='\033[38;2;90;100;128m'       # text-muted    #5a6480
NC='\033[0m' # No Color

# Base URL for downloading scripts
BASE_URL="${BASE_URL:-https://raw.githubusercontent.com/hmstudio-labs/shell/main}"

# UI Functions
ui_info() {
    local msg="$*"
    echo -e "${MUTED}·${NC} ${msg}"
}

ui_warn() {
    local msg="$*"
    echo -e "${WARN}!${NC} ${msg}"
}

ui_success() {
    local msg="$*"
    echo -e "${SUCCESS}✓${NC} ${msg}"
}

ui_error() {
    local msg="$*"
    echo -e "${ERROR}✗${NC} ${msg}"
}

ui_section() {
    local title="$1"
    echo ""
    echo -e "${ACCENT}${BOLD}${title}${NC}"
}

ui_kv() {
    local key="$1"
    local value="$2"
    echo -e "${MUTED}${key}:${NC} ${value}"
}

print_banner() {
    echo -e "${ACCENT}${BOLD}"
    echo "  🐳 Docker Service Installer"
    echo -e "${NC}${INFO}  Quick install Redis and Caddy with Docker${NC}"
    echo ""
}

# Check if running as root
check_root() {
    if [[ "$(id -u)" -eq 0 ]]; then
        ui_warn "Running as root"
        return 0
    fi
    return 1
}

# Check if Docker is installed
check_docker() {
    if command -v docker &> /dev/null; then
        ui_success "Docker found: $(docker --version | head -n1)"
        return 0
    else
        ui_error "Docker not found"
        echo ""
        ui_info "Please install Docker first:"
        echo "  curl -fsSL https://get.docker.com | sh"
        exit 1
    fi
}

# Download script
download_script() {
    local script_name="$1"
    local tmp_file=""

    tmp_file="$(mktemp)"
    trap "rm -f ${tmp_file}" EXIT

    ui_info "Downloading ${script_name}..."

    if curl -fsSL "${BASE_URL}/${script_name}" -o "$tmp_file"; then
        chmod +x "$tmp_file"
        echo "$tmp_file"
        return 0
    else
        ui_error "Failed to download ${script_name}"
        return 1
    fi
}

# Install Redis
install_redis() {
    ui_section "Installing Redis"

    local redis_script
    redis_script="$(download_script "redis-docker-install.sh")"

    if [[ -n "$redis_script" && -f "$redis_script" ]]; then
        bash "$redis_script"
    else
        ui_error "Failed to install Redis"
        return 1
    fi
}

# Install Caddy
install_caddy() {
    ui_section "Installing Caddy"

    local caddy_script
    caddy_script="$(download_script "caddy-docker-install.sh")"

    if [[ -n "$caddy_script" && -f "$caddy_script" ]]; then
        bash "$caddy_script"
    else
        ui_error "Failed to install Caddy"
        return 1
    fi
}

# Install all services
install_all() {
    ui_section "Installing All Services"

    install_redis
    echo ""
    install_caddy

    echo ""
    ui_success "All services installed!"
}

# Show menu
show_menu() {
    echo ""
    ui_info "Select service to install:"
    echo "  ${ACCENT}1)${NC} Redis"
    echo "  ${ACCENT}2)${NC} Caddy"
    echo "  ${ACCENT}3)${NC} All"
    echo "  ${ACCENT}4)${NC} Exit"
    echo ""
    read -p "Enter choice [1-4]: " choice
    echo ""

    case "$choice" in
        1)
            install_redis
            ;;
        2)
            install_caddy
            ;;
        3)
            install_all
            ;;
        4)
            ui_info "Exiting..."
            exit 0
            ;;
        *)
            ui_error "Invalid choice"
            exit 1
            ;;
    esac
}

# Main function
main() {
    print_banner

    # Check if installed via curl
    if [[ "${BASH_SOURCE[0]}" == "bash" ]]; then
        ui_info "Running via curl installation"
    fi

    # Pre-flight checks
    check_root || true
    check_docker

    # Show menu or install based on argument
    if [[ $# -gt 0 ]]; then
        case "$1" in
            redis)
                install_redis
                ;;
            caddy)
                install_caddy
                ;;
            all)
                install_all
                ;;
            *)
                ui_error "Unknown service: $1"
                echo "Usage: $0 [redis|caddy|all]"
                exit 1
                ;;
        esac
    else
        show_menu
    fi
}

# Run main function
main "$@"
