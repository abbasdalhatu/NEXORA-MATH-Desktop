#!/usr/bin/env bash

set -Eeuo pipefail

# ==========================================
# NEXORA-MATH CROSS-PLATFORM LAUNCHER
# macOS and Linux
# ==========================================

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

SERVER="$ROOT/llama-server"
if [[ -f "$ROOT/models/nexora-math-1.4.gguf" ]]; then
    MODEL="$ROOT/models/nexora-math-1.4.gguf"
elif [[ -f "$ROOT/nexora-math-1.4.gguf" ]]; then
    MODEL="$ROOT/nexora-math-1.4.gguf"
else
    MODEL="$ROOT/models/nexora-math-1.4.gguf"
fi
PROMPT="$ROOT/system.txt"
CONFIG="$ROOT/ui-config.json"

PORT=8080
URL="http://127.0.0.1:$PORT/"

LOG_DIR="$ROOT/logs"
DATA_DIR="$ROOT/data"
LOG_FILE="$LOG_DIR/llama-server.log"
PID_FILE="$LOG_DIR/llama-server.pid"

mkdir -p "$LOG_DIR" "$DATA_DIR"

echo
echo "=========================================="
echo "             NEXORA-MATH"
echo "          Offline AI Assistant"
echo "=========================================="
echo

# 1. CHECK REQUIRED FILES

if [[ ! -f "$SERVER" ]]; then
    echo "ERROR: Native llama-server executable not found."
    echo "Place the macOS/Linux executable in the project root: $ROOT"
    exit 1
fi

if [[ ! -x "$SERVER" ]]; then
    echo "ERROR: Native llama-server is not executable."
    echo "Run: chmod +x \"$SERVER\""
    exit 1
fi

if [[ ! -f "$MODEL" ]]; then
    echo "ERROR: NEXORA model not found (expected $ROOT/models/nexora-math-1.4.gguf)."
    exit 1
fi

if [[ ! -f "$PROMPT" ]]; then
    echo "ERROR: System prompt not found: $PROMPT"
    exit 1
fi

if [[ ! -f "$CONFIG" ]]; then
    echo "ERROR: UI configuration not found: $CONFIG"
    exit 1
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

if [[ -z "$PYTHON_BIN" ]]; then
    echo "ERROR: Python 3 is required."
    exit 1
fi

# 2. VERIFY CONFIGURATION

echo "Checking NEXORA configuration..."

"$PYTHON_BIN" - "$CONFIG" "$PROMPT" <<'PY'
import json
import sys

with open(sys.argv[1], "r", encoding="utf-8") as f:
    config = json.load(f)

with open(sys.argv[2], "r", encoding="utf-8", newline="") as f:
    prompt = f.read()

sys_msg = config.get("systemMessage")
if not isinstance(sys_msg, str):
    raise SystemExit("ERROR: systemMessage must be a string.")

if sys_msg != prompt and sys_msg.replace("\r\n", "\n") != prompt.replace("\r\n", "\n"):
    raise SystemExit("ERROR: UI prompt does not match system.txt.")

print("Configuration verified.")
PY

# 3. CHECK SERVER HEALTH

check_health() {
    "$PYTHON_BIN" - "$URL" <<'PY'
import sys
import urllib.request

try:
    with urllib.request.urlopen(sys.argv[1] + "health", timeout=3) as resp:
        if resp.status >= 400:
            raise SystemExit(1)
except Exception:
    raise SystemExit(1)
PY
}

is_port_in_use() {
    "$PYTHON_BIN" - "$PORT" <<'PY'
import socket
import sys

with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
    sock.settimeout(1)
    raise SystemExit(0 if sock.connect_ex(("127.0.0.1", int(sys.argv[1]))) == 0 else 1)
PY
}

find_existing_pid() {
    if [[ -f "$PID_FILE" ]]; then
        local file_pid
        file_pid="$(tr -d '[:space:]' < "$PID_FILE" || true)"
        if [[ "$file_pid" =~ ^[0-9]+$ ]] && kill -0 "$file_pid" 2>/dev/null; then
            local cmd
            cmd="$(ps -ww -p "$file_pid" -o command= 2>/dev/null || true)"
            if [[ "$cmd" == *"llama-server"* && "$cmd" == *"--port $PORT"* && "$cmd" == *"nexora-math-1.4.gguf"* ]]; then
                printf '%s\n' "$file_pid"
                return 0
            fi
        fi
    fi

    ps -ww -axo pid=,command= 2>/dev/null |
        awk -v model="$(basename "$MODEL")" -v port="--port $PORT" '
        index($0, "llama-server") &&
        index($0, model) &&
        index($0, port) { print $1; exit }'
}

echo "Checking port $PORT..."

if is_port_in_use; then
    EXISTING_PID="$(find_existing_pid || true)"

    if [[ -n "$EXISTING_PID" ]] && check_health; then
        printf '%s\n' "$EXISTING_PID" > "$PID_FILE"
        echo "NEXORA-MATH is already running (PID: $EXISTING_PID)."
        echo "Reusing existing server."
    else
        echo "ERROR: Port $PORT is occupied by another process."
        echo "No process was stopped."
        exit 1
    fi
else

    # 4. START ENGINE

    echo
    echo "Starting NEXORA-MATH engine..."

    OS_NAME="$(uname -s)"
    if [[ "$OS_NAME" == "Linux" ]]; then
        export LD_LIBRARY_PATH="$ROOT${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    elif [[ "$OS_NAME" == "Darwin" ]]; then
        export DYLD_LIBRARY_PATH="$ROOT${DYLD_LIBRARY_PATH:+:$DYLD_LIBRARY_PATH}"
    fi

    nohup "$SERVER" \
        --model "$MODEL" \
        --ctx-size 12288 \
        --n-gpu-layers 0 \
        --reasoning off \
        --parallel 1 \
        --ui-config-file "$CONFIG" \
        --host 127.0.0.1 \
        --port "$PORT" \
        > "$LOG_FILE" 2>&1 < /dev/null &

    SERVER_PID=$!
    printf '%s\n' "$SERVER_PID" > "$PID_FILE"

    # 5. WAIT FOR SERVER

    echo "Waiting for NEXORA engine..."

    READY=0

    for _ in $(seq 1 90); do
        if check_health; then
            READY=1
            break
        fi

        if ! kill -0 "$SERVER_PID" 2>/dev/null; then
            echo "ERROR: NEXORA engine stopped unexpectedly."
            rm -f "$PID_FILE"
            if [[ -f "$LOG_FILE" ]]; then
                tail -n 30 "$LOG_FILE"
            fi
            exit 1
        fi

        sleep 2
    done

    if [[ "$READY" -ne 1 ]]; then
        echo "ERROR: Server startup timed out."
        echo "Check logs: $LOG_FILE"
        exit 1
    fi

fi

# 6. OPEN INTERFACE

echo
echo "=========================================="
echo "         NEXORA-MATH IS READY"
echo "=========================================="
echo
echo "Model: nexora-math-1.4"
echo "Context: 12288"
echo "GPU layers: 0"
echo "Reasoning: Off"
echo "Interface: $URL"
echo

if [[ "$(uname -s)" == "Darwin" ]]; then
    open "$URL" || true
elif command -v xdg-open >/dev/null 2>&1; then
    xdg-open "$URL" || true
else
    echo "Open $URL in your browser."
fi

echo "NEXORA-MATH is running."
echo "Use ./Stop-NEXORA.sh to shut it down."
