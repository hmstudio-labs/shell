#!/bin/bash
set -euo pipefail

# Caddy Docker Installer for Linux
# Usage: bash caddy-docker-install.sh

BOLD='\033[1m'
ACCENT='\033[38;2;67;182;194'       # teal-bright  #43b6c2
INFO='\033[38;2;136;146;176m'       # text-secondary #8892b0
SUCCESS='\033[38;2;0;229;204m'      # cyan-bright   #00e5cc
WARN='\033[38;2;255;176;32m'        # amber
ERROR='\033[38;2;230;57;70m'        # coral-mid     #e63946
MUTED='\033[38;2;90;100;128m'       # text-muted    #5a6480
NC='\033[0m' # No Color

# Configuration
CADDY_CONTAINER_NAME="caddy"
CADDY_IMAGE="caddy:latest"
CADDY_HTTP_PORT=80
CADDY_HTTPS_PORT=443
CADDY_BASE_DIR="/volumes/caddy"
CADDY_DATA_DIR="${CADDY_BASE_DIR}/data"
CADDY_CONFIG_DIR="${CADDY_BASE_DIR}/config"
CADDY_LOGS_DIR="${CADDY_BASE_DIR}/logs"
CADDY_SITE_DIR="${CADDY_BASE_DIR}/site"
CADDY_FILE="${CADDY_CONFIG_DIR}/Caddyfile"
CADDY_NETWORK_MODE="host"

TMPFILES=()
cleanup_tmpfiles() {
    local f
    for f in "${TMPFILES[@]:-}"; do
        rm -rf "$f" 2>/dev/null || true
    done
}
trap cleanup_tmpfiles EXIT

mktempfile() {
    local f
    f="$(mktemp)"
    TMPFILES+=("$f")
    echo "$f"
}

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
    echo "  🌐 Caddy Docker Installer"
    echo -e "${NC}${INFO}  Install Caddy Web Server with Docker on Linux${NC}"
    echo ""
}

# Check if running as root
check_root() {
    if [[ "$(id -u)" -eq 0 ]]; then
        ui_warn "Running as root - directories will be created with root permissions"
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
        echo "Please install Docker first:"
        echo "  curl -fsSL https://get.docker.com | sh"
        exit 1
    fi
}

# Create directory structure
create_directories() {
    ui_section "Creating directory structure"

    local dirs=(
        "$CADDY_DATA_DIR"
        "$CADDY_CONFIG_DIR"
        "$CADDY_LOGS_DIR"
        "$CADDY_SITE_DIR"
    )
    local created=0

    for dir in "${dirs[@]}"; do
        if [[ ! -d "$dir" ]]; then
            ui_info "Creating directory: ${dir}"
            if mkdir -p "$dir"; then
                ((created++))
            else
                ui_error "Failed to create directory: ${dir}"
                exit 1
            fi
        else
            ui_info "Directory exists: ${dir}"
        fi
    done

    # Create log file
    if [[ ! -f "${CADDY_LOGS_DIR}/access.log" ]]; then
        touch "${CADDY_LOGS_DIR}/access.log"
    fi
    if [[ ! -f "${CADDY_LOGS_DIR}/error.log" ]]; then
        touch "${CADDY_LOGS_DIR}/error.log"
    fi

    if [[ $created -gt 0 ]]; then
        ui_success "Created ${created} director(y/ies)"
    else
        ui_success "All directories already exist"
    fi
}

# Create default index.html
create_default_index() {
    local index_file="${CADDY_SITE_DIR}/index.html"

    if [[ -f "$index_file" ]]; then
        ui_info "Default index.html already exists"
        return 0
    fi

    ui_info "Creating default index.html"

    cat > "$index_file" <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Welcome to Caddy</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
        }
        .container {
            background: white;
            border-radius: 16px;
            padding: 48px;
            max-width: 600px;
            box-shadow: 0 20px 60px rgba(0,0,0,0.3);
        }
        h1 {
            color: #2d3748;
            font-size: 32px;
            margin-bottom: 16px;
        }
        .logo {
            font-size: 64px;
            margin-bottom: 24px;
        }
        p {
            color: #718096;
            line-height: 1.6;
            margin-bottom: 12px;
        }
        .info {
            background: #f7fafc;
            border-radius: 8px;
            padding: 16px;
            margin-top: 24px;
        }
        .info-item {
            display: flex;
            justify-content: space-between;
            padding: 8px 0;
            border-bottom: 1px solid #e2e8f0;
        }
        .info-item:last-child {
            border-bottom: none;
        }
        .info-label {
            color: #4a5568;
            font-weight: 500;
        }
        .info-value {
            color: #667eea;
            font-family: monospace;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="logo">🌐</div>
        <h1>Welcome to Caddy</h1>
        <p>Your Caddy web server is running successfully!</p>
        <p>This is the default page served from the site directory.</p>
        <div class="info">
            <div class="info-item">
                <span class="info-label">Server</span>
                <span class="info-value">Caddy</span>
            </div>
            <div class="info-item">
                <span class="info-label">Status</span>
                <span class="info-value">Running</span>
            </div>
            <div class="info-item">
                <span class="info-label">Site Root</span>
                <span class="info-value">/site</span>
            </div>
        </div>
        <p style="margin-top: 24px; font-size: 14px;">
            Replace this file with your own content at:<br>
            <code>/volumes/caddy/site/index.html</code>
        </p>
    </div>
</body>
</html>
EOF

    ui_success "Default index.html created"
}

# Generate default Caddyfile
create_caddyfile() {
    ui_section "Creating Caddyfile"

    if [[ -f "$CADDY_FILE" ]]; then
        ui_warn "Caddyfile already exists: ${CADDY_FILE}"
        ui_info "Keeping existing Caddyfile"
        return 0
    fi

    ui_info "Generating default Caddyfile"

    cat > "$CADDY_FILE" <<'EOF'
# Caddyfile - Caddy Web Server Configuration
# Generated by caddy-docker-install.sh

# Global options
{
    # Admin endpoint (disabled for production)
    admin off

    # Default SNI for HTTPS
    default_sni localhost

    # Automatic HTTPS
    # Set to off for local development
    # auto_https off

    # Log files
    log {
        output file /logs/access.log
        format json
        level INFO
    }

    # Graceful shutdown timeout
    shutdown_delay 10s
}

# HTTP server (default site)
:80 {
    # Root directory for static files
    root * /site

    # Enable file server
    file_server browse

    # Custom error pages
    handle_errors {
        @404 {
            expression {http.error.status_code} == 404
        }
        rewrite @404 /404.html
        file_server
    }

    # Health check endpoint
    handle /health {
        respond "OK" 200
    }

    # Log errors separately
    log {
        output file /logs/error.log
        format json
        level ERROR
    }
}

# HTTPS server example (uncomment and configure)
# example.com {
#     root * /site
#     file_server browse
#
#     # Automatic HTTPS is enabled by default
#     # Caddy will automatically obtain and renew SSL certificates
#
#     # Reverse proxy example
#     # handle /api/* {
#     #     reverse_proxy localhost:3000
#     # }
#
#     # Basic authentication example
#     # basicauth /admin {
#     #     admin $2a$14$...
#     # }
# }

# Reverse proxy example (uncomment to use)
# :8080 {
#     reverse_proxy localhost:3000
# }
EOF

    ui_success "Caddyfile created: ${CADDY_FILE}"
    ui_info "Default configuration:"
    echo "  - HTTP server on port 80"
    echo "  - Static file serving from /site"
    echo "  - Access logs: /logs/access.log"
    echo "  - Error logs: /logs/error.log"
    echo "  - Health check: http://localhost/health"
    echo ""
    ui_info "Edit the Caddyfile to add your domains and proxy rules"
}

# Check if container already exists
check_existing_container() {
    if docker ps -a --format '{{.Names}}' | grep -q "^${CADDY_CONTAINER_NAME}$"; then
        ui_warn "Container '${CADDY_CONTAINER_NAME}' already exists"

        local choice=""
        read -p "Remove existing container and recreate? (y/N): " choice

        if [[ "$choice" == "y" || "$choice" == "Y" ]]; then
            ui_info "Stopping and removing existing container..."
            docker stop "$CADDY_CONTAINER_NAME" 2>/dev/null || true
            docker rm "$CADDY_CONTAINER_NAME" 2>/dev/null || true
            ui_success "Container removed"
            return 0
        else
            ui_info "Keeping existing container"
            ui_info "To start existing container: docker start ${CADDY_CONTAINER_NAME}"
            exit 0
        fi
    fi
    return 0
}

# Pull Caddy image
pull_caddy_image() {
    ui_section "Pulling Caddy image"

    ui_info "Pulling ${CADDY_IMAGE}..."
    if docker pull "$CADDY_IMAGE"; then
        ui_success "Image pulled successfully"
    else
        ui_error "Failed to pull image"
        exit 1
    fi
}

# Run Caddy container
run_caddy_container() {
    ui_section "Starting Caddy container"

    ui_info "Network mode: ${CADDY_NETWORK_MODE}"
    ui_info "Starting container with following configuration:"
    ui_kv "Container name" "$CADDY_CONTAINER_NAME"
    ui_kv "Image" "$CADDY_IMAGE"
    ui_kv "Network mode" "$CADDY_NETWORK_MODE"
    ui_kv "Data directory" "$CADDY_DATA_DIR"
    ui_kv "Config directory" "$CADDY_CONFIG_DIR"
    ui_kv "Logs directory" "$CADDY_LOGS_DIR"
    ui_kv "Site directory" "$CADDY_SITE_DIR"

    echo ""

    local docker_cmd="docker run -d \
        --name ${CADDY_CONTAINER_NAME} \
        --network ${CADDY_NETWORK_MODE} \
        -v ${CADDY_DATA_DIR}:/data \
        -v ${CADDY_CONFIG_DIR}:/config \
        -v ${CADDY_LOGS_DIR}:/logs \
        -v ${CADDY_SITE_DIR}:/site \
        ${CADDY_IMAGE}"

    if eval "$docker_cmd"; then
        ui_success "Caddy container started successfully"
        ui_info "Container is using host network mode"
        ui_info "HTTP server available on port ${CADDY_HTTP_PORT}"
        ui_info "HTTPS server available on port ${CADDY_HTTPS_PORT}"
    else
        ui_error "Failed to start Caddy container"
        exit 1
    fi
}

# Verify container is running
verify_container() {
    ui_section "Verifying installation"

    sleep 2

    if docker ps --format '{{.Names}}' | grep -q "^${CADDY_CONTAINER_NAME}$"; then
        ui_success "Caddy container is running"

        # Test HTTP endpoint
        if command -v curl &> /dev/null; then
            echo ""
            ui_info "Testing HTTP endpoint..."
            if curl -s -o /dev/null -w "HTTP Status: %{http_code}\n" "http://localhost:${CADDY_HTTP_PORT}/health" 2>/dev/null; then
                ui_success "HTTP server is responding"
            else
                ui_warn "HTTP server test failed - check logs"
            fi
        fi

        # Show container info
        echo ""
        ui_info "Container details:"
        docker ps --filter "name=${CADDY_CONTAINER_NAME}" --format "table {{.Names}}\t{{.Status}}\t{{.Networks}}"
    else
        ui_error "Container is not running"
        ui_info "Check logs with: docker logs ${CADDY_CONTAINER_NAME}"
        exit 1
    fi
}

# Show connection info
show_connection_info() {
    echo ""
    ui_section "Connection Information"

    local caddy_cmd="docker exec -it ${CADDY_CONTAINER_NAME} caddy"

    ui_kv "Caddy CLI" "${caddy_cmd} <command>"
    ui_kv "HTTP server" "http://localhost:${CADDY_HTTP_PORT}"
    ui_kv "HTTPS server" "https://localhost:${CADDY_HTTPS_PORT}"
    ui_kv "Health check" "http://localhost:${CADDY_HTTP_PORT}/health"
    ui_info "Note: Using host network mode - direct access on ports ${CADDY_HTTP_PORT}/${CADDY_HTTPS_PORT}"

    echo ""
    ui_info "Directory structure:"
    ui_kv "Config" "${CADDY_CONFIG_DIR}/Caddyfile"
    ui_kv "Site files" "${CADDY_SITE_DIR}/"
    ui_kv "Logs" "${CADDY_LOGS_DIR}/"
    ui_kv "Data (SSL)" "${CADDY_DATA_DIR}/"

    echo ""
    ui_info "Useful commands:"
    echo "  docker logs -f ${CADDY_CONTAINER_NAME}           # View logs"
    echo "  tail -f ${CADDY_LOGS_DIR}/access.log             # View access logs"
    echo "  tail -f ${CADDY_LOGS_DIR}/error.log              # View error logs"
    echo "  docker exec -it ${CADDY_CONTAINER_NAME} caddy reload  # Reload config"
    echo "  docker stop ${CADDY_CONTAINER_NAME}              # Stop Caddy"
    echo "  docker start ${CADDY_CONTAINER_NAME}             # Start Caddy"
    echo "  docker restart ${CADDY_CONTAINER_NAME}           # Restart Caddy"
    echo "  docker rm -f ${CADDY_CONTAINER_NAME}             # Remove Caddy"

    echo ""
    ui_info "Config changes:"
    echo "  1. Edit ${CADDY_FILE}"
    echo "  2. Reload: docker exec -it ${CADDY_CONTAINER_NAME} caddy reload"
}

# Show next steps
show_next_steps() {
    echo ""
    ui_section "Next Steps"

    ui_info "To configure your websites:"
    echo ""
    echo "1. Edit the Caddyfile:"
    echo "   vi ${CADDY_FILE}"
    echo ""
    echo "2. Add your site content:"
    echo "   mkdir -p ${CADDY_SITE_DIR}/your-site"
    echo "   vi ${CADDY_SITE_DIR}/your-site/index.html"
    echo ""
    echo "3. Configure your domain in Caddyfile:"
    echo "   yourdomain.com {"
    echo "       root * /site/your-site"
    echo "       file_server"
    echo "   }"
    echo ""
    echo "4. Reload Caddy:"
    echo "   docker exec -it ${CADDY_CONTAINER_NAME} caddy reload"
    echo ""
    ui_info "For reverse proxy to your application:"
    echo "   yourdomain.com {"
    echo "       reverse_proxy localhost:3000"
    echo "   }"
    echo ""
    ui_info "Caddy will automatically obtain and renew SSL certificates!"
}

# Main installation flow
main() {
    print_banner

    # Pre-flight checks
    check_root || true
    check_docker

    # Setup
    create_directories
    create_caddyfile
    create_default_index

    # Container management
    check_existing_container
    pull_caddy_image
    run_caddy_container

    # Verification
    verify_container
    show_connection_info
    show_next_steps

    echo ""
    ui_success "🎉 Caddy installation complete!"
}

# Run main function
main "$@"
