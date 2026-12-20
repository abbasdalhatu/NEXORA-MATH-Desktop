# NEXORA-MATH — macOS and Linux Setup

NEXORA-MATH is an offline mathematics assistant powered by llama.cpp and the NEXORA-MATH 1.4 GGUF model.

This guide explains how to verify, start, and stop NEXORA-MATH on macOS and Linux. For Windows 10/11 instructions and a unified cross-platform overview, see [README.md](README.md).

## 1. Requirements

You need:

- macOS (Apple Silicon `arm64` or Intel `x86_64`) or Linux (`x86_64` or `arm64`).
- Python 3 (`python3` or `python` v3.x).
- A native llama.cpp `llama-server` executable built for your operating system and CPU architecture (plus its `.dylib` or `.so` libraries if built with shared libraries enabled).
- The NEXORA-MATH model files:
  - `models/nexora-math-1.4.gguf`
  - `models/mmproj-nexora-math-1.4.gguf` (checked by `Setup-NEXORA.sh`)
- `system.txt`
- `ui-config.json`

An internet connection is needed only initially if you download or build `llama.cpp` for your OS. After setup, NEXORA-MATH runs completely offline.

## 2. Project Structure

Arrange your files like this:

```text
NEXORA-llama.cpp/
│
├── llama-server                  # Native macOS or Linux executable
├── lib*.dylib / lib*.so          # Required only if llama-server is dynamically linked
├── Setup-NEXORA.sh
├── Start-NEXORA.sh
├── Stop-NEXORA.sh
├── system.txt
├── ui-config.json
│
├── models/
│   ├── nexora-math-1.4.gguf
│   └── mmproj-nexora-math-1.4.gguf
│
├── backend/
├── frontend/
├── logs/
└── data/
```

The `llama-server` executable must match your operating system and processor architecture.

Do not use the Windows `llama-server.exe` or Windows `.dll` files on macOS or Linux.

## 3. Obtain llama.cpp

Download an official release or build `llama.cpp` from source from its official repository:

https://github.com/ggml-org/llama.cpp

Choose the appropriate build:

- macOS Apple Silicon: `arm64`
- macOS Intel: `x86_64`
- Linux Intel/AMD: `x86_64`
- Linux ARM: `arm64`

Copy `llama-server` (and any accompanying `libllama` / `libggml` / `libmtmd` / `libllama-common` / `libllama-server-impl` shared libraries if using a shared build) into the project root (`NEXORA-llama.cpp/`).

`Start-NEXORA.sh` automatically sets `LD_LIBRARY_PATH` (Linux) and `DYLD_LIBRARY_PATH` (macOS) to the project root so colocated shared libraries are found.

## 4. Make the Scripts and Binary Executable

Open Terminal inside the project folder and run:

```bash
chmod +x Setup-NEXORA.sh Start-NEXORA.sh Stop-NEXORA.sh llama-server
```

On macOS, if `llama-server` or its `.dylib` files were downloaded from the internet and blocked by Gatekeeper, clear the quarantine attribute in the project folder:

```bash
xattr -dr com.apple.quarantine .
```

## 5. Run System Checks

Run:

```bash
./Setup-NEXORA.sh
```

This checks:

1. Operating system and CPU architecture.
2. `llama-server` executable and Python 3 availability.
3. Model files in `models/`.
4. Native shared library dependencies (`ldd` on Linux, `otool -L` and quarantine check on macOS).
5. `system.txt`, `ui-config.json`, and prompt parity.
6. Launcher scripts (`Start-NEXORA.sh`, `Stop-NEXORA.sh`).
7. Application folders (`backend/`, `frontend/`, `data/`, `logs/`).
8. Local port `8080` availability.

A full report is saved to `logs/setup.log`.

## 6. Start NEXORA-MATH

Run:

```bash
./Start-NEXORA.sh
```

The launcher validates the configuration, starts `llama-server` on `http://127.0.0.1:8080` with `--ctx-size 12288 --n-gpu-layers 0 --reasoning off --parallel 1`, waits for `/health`, and opens the interface in your default browser.

If the browser does not open automatically, visit:

http://127.0.0.1:8080

## 7. Stop NEXORA-MATH

Run:

```bash
./Stop-NEXORA.sh
```

This stops the matching `llama-server` process gracefully (`SIGTERM`), escalating to `SIGKILL` if needed, and removes `logs/llama-server.pid`.

## 8. Offline Usage

After obtaining the required files and completing setup:

- No internet connection is required.
- No cloud AI service or API key is used.
- All mathematics prompts and responses stay local on your machine.

## 9. Troubleshooting

### `llama-server` not found or not executable

Make sure the native macOS/Linux executable (not `llama-server.exe`) is in the project root and run:

```bash
chmod +x llama-server
```

### Shared library errors on Linux or macOS (`libllama.so` / `libllama.dylib` not found)

If your `llama-server` build uses dynamic libraries, place all accompanying `.so` (Linux) or `.dylib` (macOS) files from that same build in the project root alongside `llama-server`. Re-run `./Setup-NEXORA.sh` to verify dependencies.

### macOS Gatekeeper blocks `llama-server`

Run inside the project root:

```bash
xattr -dr com.apple.quarantine .
```

### Port 8080 is occupied

Another application may already be using port `8080`. Stop that application or configure a consistent port across the launcher scripts.

### Model not found

Confirm that `models/nexora-math-1.4.gguf` exists.

### Configuration mismatch

Make sure `ui-config.json` contains the same `"systemMessage"` text as `system.txt`.

### Server startup failure

Inspect:

```text
logs/llama-server.log
logs/setup.log
```

Confirm that your `llama-server` build supports `--ctx-size`, `--n-gpu-layers`, `--reasoning`, `--parallel`, and `--ui-config-file`.

## 10. Project Information

NEXORA-MATH is designed to provide private, offline mathematics assistance using a locally running language model.

Official llama.cpp repository:

https://github.com/ggml-org/llama.cpp
