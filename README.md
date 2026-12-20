# NEXORA-MATH 1.4 — Cross-Platform Desktop Guide

NEXORA-MATH 1.4 is a strictly offline, mathematics-only local AI assistant powered by `llama.cpp` and the `nexora-math-1.4.gguf` model, served locally at `http://127.0.0.1:8080`.

Supported desktop platforms:

- **Windows 10 / 11** (`x86_64`)
- **macOS** (Apple Silicon `arm64` / Intel `x86_64`)
- **Linux** (`x86_64` / `arm64`)

## Directory Layout

```text
NEXORA-llama.cpp/
│
├── llama-server.exe + *.dll      # Windows x86_64 runtime (included)
├── llama-server (+ *.dylib/*.so) # macOS/Linux native runtime (provide per OS)
│
├── Setup-NEXORA.bat              # Windows 8-step system check
├── Start-NEXORA.bat              # Windows launcher
├── Stop-NEXORA.bat               # Windows shutdown script
│
├── Setup-NEXORA.sh               # macOS/Linux 8-step system check
├── Start-NEXORA.sh               # macOS/Linux launcher
├── Stop-NEXORA.sh                # macOS/Linux shutdown script
│
├── system.txt                    # Mathematics system prompt
├── ui-config.json                # llama-server UI configuration
│
├── models/
│   ├── nexora-math-1.4.gguf      # Primary model
│   └── mmproj-nexora-math-1.4.gguf
│
├── backend/
├── frontend/
├── data/
└── logs/
```

## Quick Start by Platform

### Windows 10 / 11

1. Run `Setup-NEXORA.bat` to verify all 8 system checks (`logs\setup.log`).
2. Double-click `Start-NEXORA.bat` (or run it from Command Prompt) to start `llama-server.exe` on `http://127.0.0.1:8080` and open your browser.
3. Double-click `Stop-NEXORA.bat` when finished to stop the local server.

### macOS & Linux

1. Obtain a native `llama-server` build for your OS and CPU architecture from the official `llama.cpp` repository (`https://github.com/ggml-org/llama.cpp`) and place `llama-server` (and any accompanying `.dylib` / `.so` files from a shared build) in the project root.
2. Ensure Python 3 is installed (`python3 --version`).
3. Make the scripts and binary executable:
   ```bash
   chmod +x Setup-NEXORA.sh Start-NEXORA.sh Stop-NEXORA.sh llama-server
   ```
   On macOS, if downloaded binaries are quarantined by Gatekeeper:
   ```bash
   xattr -dr com.apple.quarantine .
   ```
4. Run the 8-step setup check:
   ```bash
   ./Setup-NEXORA.sh
   ```
5. Start NEXORA-MATH:
   ```bash
   ./Start-NEXORA.sh
   ```
   Then open `http://127.0.0.1:8080` if the browser does not launch automatically.
6. Stop NEXORA-MATH:
   ```bash
   ./Stop-NEXORA.sh
   ```

See [README-MAC-LINUX.md](README-MAC-LINUX.md) for detailed macOS and Linux dependency and troubleshooting notes.

## Engine Settings (Consistent Across Platforms)

All launchers start `llama-server` locally with:

- `--model models/nexora-math-1.4.gguf`
- `--ctx-size 12288`
- `--n-gpu-layers 0`
- `--reasoning off`
- `--parallel 1`
- `--ui-config-file ui-config.json`
- `--host 127.0.0.1`
- `--port 8080`

## Privacy & Offline Guarantee

- Runs 100% locally on `127.0.0.1:8080`.
- Uses no cloud AI APIs, external endpoints, or API keys.
- Strictly configured for mathematics via `system.txt` and `ui-config.json`.
