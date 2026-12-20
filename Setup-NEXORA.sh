#!/usr/bin/env bash

# ============================================================
# NEXORA-MATH 1.4
# Cross-platform portable setup checker
# Supported: Linux and macOS
# ============================================================

set -u

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$ROOT/logs"
LOG_FILE="$LOG_DIR/setup.log"

mkdir -p "$LOG_DIR"

# Log to both terminal and report file.
log() {
    printf '%s\n' "$1"
    printf '%s\n' "$1" >> "$LOG_FILE"
}

PASS=0
WARN=0
FAIL=0

ok() {
    log "[OK] $1"
    PASS=$((PASS + 1))
}

warning() {
    log "[WARNING] $1"
    WARN=$((WARN + 1))
}

error() {
    log "[ERROR] $1"
    FAIL=$((FAIL + 1))
}

check_file() {
    if [ -f "$ROOT/$1" ]; then
        ok "$2"
    else
        error "$2 not found: $1"
    fi
}

check_model_file() {
    local name="$1"
    local label="$2"
    if [ -f "$ROOT/models/$name" ]; then
        ok "$label (models/$name)"
    elif [ -f "$ROOT/$name" ]; then
        ok "$label ($name)"
    else
        error "$label not found: models/$name"
    fi
}

check_folder() {
    if [ -d "$ROOT/$1" ]; then
        ok "$2"
    else
        mkdir -p "$ROOT/$1"
        if [ -d "$ROOT/$1" ]; then
            ok "$2 created"
        else
            error "Could not create $2"
        fi
    fi
}

if [ -t 1 ] && [ -n "${TERM:-}" ] && command -v clear >/dev/null 2>&1; then
    clear || true
fi

PYTHON_BIN=""
for CAND in python3 python; do
    if command -v "$CAND" >/dev/null 2>&1; then
        if "$CAND" -c 'import sys; sys.exit(0 if sys.version_info[0] >= 3 else 1)' >/dev/null 2>&1; then
            PYTHON_BIN="$CAND"
            break
        fi
    fi
done

: > "$LOG_FILE"

log "=================================================="
log "            NEXORA-MATH 1.4"
log "            SYSTEM CHECKS"
log "=================================================="
log ""
log "Setup started: $(date)"
log "Project folder: $ROOT"
log ""

# ------------------------------------------------------------
# 1. Operating system and architecture
# ------------------------------------------------------------

log "[1/8] Checking operating system and architecture..."

OS="$(uname -s)"
ARCH="$(uname -m)"

case "$OS" in
    Linux)
        ok "Linux detected."
        ;;
    Darwin)
        ok "macOS detected."
        ;;
    *)
        error "Unsupported operating system: $OS"
        ;;
esac

case "$ARCH" in
    x86_64|amd64)
        ok "64-bit x86 architecture detected."
        ;;
    arm64|aarch64)
        ok "64-bit ARM architecture detected."
        ;;
    *)
        error "Unsupported architecture: $ARCH"
        ;;
esac

log ""

# ------------------------------------------------------------
# 2. llama.cpp executable and Python 3
# ------------------------------------------------------------

log "[2/8] Checking llama.cpp and Python 3..."

if [ -f "$ROOT/llama-server" ]; then
    if [ -x "$ROOT/llama-server" ]; then
        ok "llama-server executable found."
    else
        chmod +x "$ROOT/llama-server" 2>/dev/null || true
        if [ -x "$ROOT/llama-server" ]; then
            ok "llama-server found and executable permission fixed."
        else
            error "llama-server is not executable."
        fi
    fi
else
    error "Native llama-server executable not found (place macOS/Linux llama-server in $ROOT)."
fi

if [ -n "$PYTHON_BIN" ]; then
    ok "Python 3 found ($PYTHON_BIN)."
else
    error "Python 3 not found (required by Start-NEXORA.sh)."
fi

log ""

# ------------------------------------------------------------
# 3. Model files
# ------------------------------------------------------------

log "[3/8] Checking NEXORA model files..."

check_model_file "nexora-math-1.4.gguf" "NEXORA-MATH 1.4 model"
check_model_file "mmproj-nexora-math-1.4.gguf" "Multimodal projector"

log ""

# ------------------------------------------------------------
# 4. Runtime dependencies
# ------------------------------------------------------------

log "[4/8] Checking runtime dependencies..."

if [ -f "$ROOT/llama-server" ]; then
    if [ "$OS" = "Linux" ]; then
        if command -v ldd >/dev/null 2>&1; then
            DEPENDENCIES="$(LD_LIBRARY_PATH="$ROOT${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" ldd "$ROOT/llama-server" 2>&1 || true)"

            if printf '%s' "$DEPENDENCIES" | grep -q "not found"; then
                error "Some Linux runtime libraries are missing."
                printf '%s\n' "$DEPENDENCIES" | grep "not found" | while IFS= read -r LINE; do
                    log "  $LINE"
                done
            elif printf '%s' "$DEPENDENCIES" | grep -q "not a dynamic executable"; then
                ok "Standalone or statically linked executable detected."
            else
                ok "Linux runtime dependencies appear available."
            fi
        else
            warning "ldd is unavailable; dependency verification skipped."
        fi

    elif [ "$OS" = "Darwin" ]; then
        if command -v xattr >/dev/null 2>&1; then
            if xattr -p com.apple.quarantine "$ROOT/llama-server" >/dev/null 2>&1; then
                warning "macOS quarantine attribute found on llama-server (run: xattr -dr com.apple.quarantine \"$ROOT\")."
            fi
        fi

        if command -v otool >/dev/null 2>&1; then
            OTOOL_OUT="$(otool -L "$ROOT/llama-server" 2>&1 || true)"
            if [ -n "$OTOOL_OUT" ] && ! printf '%s' "$OTOOL_OUT" | grep -q "is not an object file"; then
                MISSING_DYLIB=0
                while IFS= read -r DYLIB; do
                    [ -z "$DYLIB" ] && continue
                    BASE_DYLIB="$(basename "$DYLIB")"
                    if [ ! -f "$ROOT/$BASE_DYLIB" ]; then
                        error "Missing bundled macOS library: $BASE_DYLIB (referenced as $DYLIB)"
                        MISSING_DYLIB=1
                    fi
                done <<EOF
$(printf '%s\n' "$OTOOL_OUT" | awk 'NR>1 {print $1}' | grep -E '^(@rpath|@executable_path|@loader_path)/' || true)
EOF
                if [ "$MISSING_DYLIB" -eq 0 ]; then
                    ok "macOS executable dependencies inspected."
                fi
            else
                error "Could not inspect macOS executable dependencies."
            fi
        else
            warning "otool is unavailable; dependency verification skipped."
        fi
    fi
else
    error "Runtime check skipped because llama-server is missing."
fi

log ""

# ------------------------------------------------------------
# 5. Configuration files
# ------------------------------------------------------------

log "[5/8] Checking configuration files..."

check_file "system.txt" "System instructions"
check_file "ui-config.json" "Interface configuration"

if [ -f "$ROOT/system.txt" ] && [ -f "$ROOT/ui-config.json" ] && [ -n "$PYTHON_BIN" ]; then
    CONFIG_CHECK_MSG="$(
        "$PYTHON_BIN" - "$ROOT/ui-config.json" "$ROOT/system.txt" <<'PY' 2>&1
import json
import sys

with open(sys.argv[1], "r", encoding="utf-8") as f:
    config = json.load(f)

with open(sys.argv[2], "r", encoding="utf-8", newline="") as f:
    prompt = f.read()

sys_msg = config.get("systemMessage")
if not isinstance(sys_msg, str):
    raise SystemExit("systemMessage must be a string.")

if sys_msg != prompt and sys_msg.replace("\r\n", "\n") != prompt.replace("\r\n", "\n"):
    raise SystemExit("UI prompt does not match system.txt.")
PY
    )"
    if [ $? -eq 0 ]; then
        ok "Configuration prompt parity verified."
    else
        error "Configuration validation failed: $CONFIG_CHECK_MSG"
    fi
fi

log ""

# ------------------------------------------------------------
# 6. Application launchers
# ------------------------------------------------------------

log "[6/8] Checking application launchers..."

check_file "Start-NEXORA.sh" "NEXORA start launcher"
check_file "Stop-NEXORA.sh" "NEXORA stop launcher"

for SCRIPT in "Setup-NEXORA.sh" "Start-NEXORA.sh" "Stop-NEXORA.sh"; do
    if [ -f "$ROOT/$SCRIPT" ]; then
        if [ "$SCRIPT" != "Setup-NEXORA.sh" ]; then
            chmod +x "$ROOT/$SCRIPT" 2>/dev/null || true
        fi
        if LC_ALL=C grep -q $'\r' "$ROOT/$SCRIPT" 2>/dev/null; then
            warning "$SCRIPT contains CRLF line endings (convert to LF for Unix compatibility)."
        fi
    fi
done

log ""

# ------------------------------------------------------------
# 7. Application folders
# ------------------------------------------------------------

log "[7/8] Checking application folders..."

check_folder "backend" "Backend folder"
check_folder "frontend" "Frontend folder"
check_folder "data" "Data folder"
check_folder "logs" "Logs folder"

log ""

# ------------------------------------------------------------
# 8. Port 8080
# ------------------------------------------------------------

log "[8/8] Checking local server port 8080..."

PORT_IN_USE=0
PID=""

if command -v lsof >/dev/null 2>&1; then
    PID="$(lsof -tiTCP:8080 -sTCP:LISTEN 2>/dev/null | head -n 1 || true)"
    [ -n "$PID" ] && PORT_IN_USE=1
elif command -v ss >/dev/null 2>&1; then
    if ss -ltn 2>/dev/null | awk '{print $4}' | grep -Eq '(^|:)8080$'; then
        PORT_IN_USE=1
    fi
elif [ -n "$PYTHON_BIN" ]; then
    if "$PYTHON_BIN" - <<'PY'
import socket
with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
    s.settimeout(1)
    raise SystemExit(0 if s.connect_ex(("127.0.0.1", 8080)) == 0 else 1)
PY
    then
        PORT_IN_USE=1
    fi
else
    warning "No port inspection tool (lsof/ss/python3) available; port 8080 check skipped."
    PORT_IN_USE=-1
fi

if [ "$PORT_IN_USE" -eq -1 ]; then
    :
elif [ "$PORT_IN_USE" -eq 0 ]; then
    ok "Port 8080 is available."
else
    if [ -n "$PID" ]; then
        PROCESS="$(ps -ww -p "$PID" -o command= 2>/dev/null || true)"
    else
        PROCESS="$(ps -ww -axo pid=,command= 2>/dev/null | awk '/llama-server/ && /--port 8080/ {print; exit}' || true)"
    fi

    case "$PROCESS" in
        *llama-server*nexora-math-1.4.gguf*--port\ 8080*|*"$ROOT/llama-server"*)
            ok "A NEXORA-MATH llama-server process is using port 8080."
            log "No action is required."
            ;;
        *)
            warning "Port 8080 is occupied by another or unidentified process."
            [ -n "$PID" ] && log "Process ID: $PID"
            [ -n "$PROCESS" ] && log "Command: $PROCESS"
            log "Stop the other application or configure a different port."
            ;;
    esac
fi

log ""

# ------------------------------------------------------------
# Final report
# ------------------------------------------------------------

log "=================================================="
log "NEXORA-MATH 1.4 SETUP REPORT"
log "=================================================="
log "Passed: $PASS"
log "Warnings: $WARN"
log "Failed: $FAIL"
log ""

if [ "$FAIL" -eq 0 ]; then
    log "=================================================="
    log "             SETUP SUCCESSFUL"
    log "=================================================="
    log ""
    log "NEXORA-MATH 1.4 passed its installation checks."
    log ""
    log "TO START NEXORA:"
    log "Run ./Start-NEXORA.sh"
    log ""
    log "TO STOP NEXORA:"
    log "Run ./Stop-NEXORA.sh"
    log ""
    log "WEB INTERFACE:"
    log "http://127.0.0.1:8080"
else
    log "=================================================="
    log "              SETUP INCOMPLETE"
    log "=================================================="
    log ""
    log "Some required files or checks failed."
    log "Review the errors above before starting NEXORA."
fi

log ""
log "Setup report: $LOG_FILE"
log "=================================================="

if [ -t 0 ]; then
    printf '\nPress Enter to close setup...'
    read -r _ || true
fi

if [ "$FAIL" -eq 0 ]; then
    exit 0
else
    exit 1
fi
