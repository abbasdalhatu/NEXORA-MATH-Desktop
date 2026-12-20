#!/usr/bin/env bash

set -Eeuo pipefail

# ==========================================
# NEXORA-MATH CROSS-PLATFORM STOP SCRIPT
# macOS and Linux
# ==========================================

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PORT=8080
MODEL_NAME="nexora-math-1.4.gguf"
PID_FILE="$ROOT/logs/llama-server.pid"

echo
echo "=========================================="
echo "          STOP NEXORA-MATH"
echo "=========================================="
echo

collect_pids() {
    local pids=""

    if [[ -f "$PID_FILE" ]]; then
        local file_pid
        file_pid="$(tr -d '[:space:]' < "$PID_FILE" || true)"
        if [[ "$file_pid" =~ ^[0-9]+$ ]] && kill -0 "$file_pid" 2>/dev/null; then
            local cmd
            cmd="$(ps -ww -p "$file_pid" -o command= 2>/dev/null || true)"
            if [[ "$cmd" == *"llama-server"* && "$cmd" == *"--port $PORT"* && "$cmd" == *"$MODEL_NAME"* ]]; then
                pids="$file_pid"
            fi
        fi
    fi

    local ps_pids
    ps_pids="$(
        ps -ww -axo pid=,command= 2>/dev/null |
        awk -v model="$MODEL_NAME" -v port="--port $PORT" '
        index($0, "llama-server") &&
        index($0, model) &&
        index($0, port) {
            print $1
        }'
    )"

    printf '%s\n%s\n' "$pids" "$ps_pids" | awk 'NF && !seen[$0]++'
}

PIDS="$(collect_pids || true)"

if [[ -z "$PIDS" ]]; then
    rm -f "$PID_FILE"
    echo "NEXORA-MATH is not running."
    exit 0
fi

FAILED=0

while IFS= read -r PID; do
    [[ -z "$PID" ]] && continue

    echo "Stopping NEXORA-MATH (PID: $PID)..."
    kill -TERM "$PID" 2>/dev/null || true

    for _ in $(seq 1 10); do
        if ! kill -0 "$PID" 2>/dev/null; then
            break
        fi
        sleep 1
    done

    if kill -0 "$PID" 2>/dev/null; then
        echo "Process did not stop gracefully. Sending SIGKILL..."
        kill -KILL "$PID" 2>/dev/null || true
        sleep 1
    fi

    if kill -0 "$PID" 2>/dev/null; then
        echo "ERROR: Could not stop PID $PID."
        FAILED=1
    fi

done <<< "$PIDS"

if [[ "$FAILED" -ne 0 ]]; then
    exit 1
fi

rm -f "$PID_FILE"
echo
echo "NEXORA-MATH shutdown command completed."
echo
