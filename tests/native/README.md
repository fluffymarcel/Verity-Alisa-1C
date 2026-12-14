# Native 1C test suite

## Static BSL core checks
```
powershell -ExecutionPolicy Bypass -File tests\native\Verify-BslCore.ps1
```
Validates that `VerityConversationCore` is registered, exports five methods, calls the real `VerityVerityEngine`, persists via `CommonSettingsStorage`, that `MainForm` delegates to the core without duplicated generation, and that 12 expression resources/bindings remain intact. Exits non-zero on failure.

## Native startup / UI discovery
```
powershell -ExecutionPolicy Bypass -File tests\native\Verify-VerityNative.ps1
powershell -ExecutionPolicy Bypass -File tests\native\Export-TestResults.ps1
```
Verifies the real `1cv8c.exe` process, platform version, VERITY window, foreground PID, UI controls and expression resources. Writes `results.json`. GUI chat submission remains blocked (reported as FAIL, not hidden).

## Stage 045 limitation
COMConnector ProgIDs are not registered and `1cv8.exe` exposes no `/Execute` option. No supported mechanism was found to execute the production BSL core without GUI input, so persistence across restarts and real BSL dialogue execution remain **unverified**. Static structure verification is not execution evidence.

COM diagnostics: powershell -ExecutionPolicy Bypass -File tests\native\Invoke-VerityComTests.ps1 (writes com_results.json). Registration and connection PASS; module export access BLOCKED.
