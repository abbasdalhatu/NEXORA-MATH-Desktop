# NEXORA-MATH 1.4 — Windows x64

## Download

Download all four files from GitHub Releases:

- NEXORA-MATH-1.4-Windows-x64.7z.001
- NEXORA-MATH-1.4-Windows-x64.7z.002
- NEXORA-MATH-1.4-Windows-x64.7z.003
- Reconstruct-NEXORA.ps1

Keep all four files in the same folder.

## Requirements

- Windows 10 or Windows 11 (64-bit).
- 7-Zip installed.
- Sufficient disk space for extraction.

## Reconstruct the package

Open PowerShell in the download folder and run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Reconstruct-NEXORA.ps1"
```

Wait for: SUCCESS: Original archive reconstructed and verified.

## Extract and install

1. Extract NEXORA-MATH-1.4-Windows-x64.7z using 7-Zip.
2. Open the extracted NEXORA-llama.cpp folder.
3. Run Setup-NEXORA.bat.
4. Run Start-NEXORA.bat.
5. Open http://127.0.0.1:8080/.

## Stop the application

Run Stop-NEXORA.bat.

## Offline operation

The complete package includes the application, runtime DLLs, model files, multimodal projector, configuration files, and launch scripts. After downloading, reconstructing, and extracting it, NEXORA-MATH can run offline.
