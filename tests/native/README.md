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
Verifies the real `1cv8c.exe` process, platform version, VERITY window, foreground PID, UI controls and expression resources. Writes `results.json`. Since Stage 055, chat submission, history rendering, Edit input and history change are verified through the real form with verified-foreground Unicode `SendInput` and keyboard activation; failed input is recorded and not retried.

## Stage 055 - native GUI input reliability
```
powershell -ExecutionPolicy Bypass -File tests\native\Verify-VerityNative.ps1
powershell -ExecutionPolicy Bypass -File tests\native\Invoke-GuiTextPatternProbe.ps1
powershell -ExecutionPolicy Bypass -File tests\native\Invoke-GuiKeyboardTest.ps1 -Infobase <disposable-infobase-copy>
```
All GUI scripts share `tests/native/VerityGuiInput.ps1`, which selects real UIA `ControlType.Edit`/`Button` controls, verifies target foreground ownership and GUI-thread focus/active state before every `SendInput`, records before/after diagnostics, and stops on refused/zero/partial input without automatic retry. The optional keyboard lifecycle test covers message submission, duplicates, ordering, Unicode, assistant replies, new/restored conversations and empty-input guard. Stage 055 unified result: **108 PASS / 0 FAIL / 3 BLOCKED / 1 NOT RUN**. See `reports/STAGE_055_GUI_RELIABILITY.md`.

## Stage 045 limitation (superseded by 045.1/045.2)
Initial ProgID investigation was wrong; `V83.COMConnector` is in fact registered to the stock 8.3.27.1859 comcntr.dll. `1cv8.exe` exposes no `/Execute` option.

## Stage 045.2 - production BSL over ExternalConnectionModule

Direct `$conn.VerityConversationCore` returns null: exported common modules are not surfaced as connection-object properties. The documented COM entry point is the configuration's **ExternalConnectionModule**, whose exported functions are callable on the connection object. The facade in `src/1c/Ext/ExternalConnectionModule.bsl` delegates every dialogue operation to `VerityConversationCore` and returns delimited strings (no second engine, no arbitrary code, no shell/filesystem).

COM syntax that works:
```
$c = New-Object -ComObject V83.COMConnector
$conn = $c.Connect('File="C:\...\verity-com-test";')
$ping = $conn.VerityBridge_Ping()
$reply = $conn.GetType().InvokeMember('VerityBridge_SendMessage',
   [System.Reflection.BindingFlags]::InvokeMethod, $null, $conn, @('Привет, Верити!'))
```
PowerShell late binding (`$obj.bridge`) returns blank on 1C COM structures; use `InvokeMember(..., GetProperty, ...)`. `'For'` loops in ExternalConnectionModule fail initialization on this platform; use `'While'`.

`Invoke-VerityComTests.ps1` writes `reports/runtime-verification/stage046/com_results.json` with separate PASS/FAIL/BLOCKED groups: COM object, connection, Ping, Core delegation, legacy SendMessage/GetHistory/GetState/SaySomething/ResetSession, persistence, two-conversation isolation, reset isolation, migration status, error handling, extended RU/UK/Surzhyk/Unicode dialogue, expression mapping, user isolation (BLOCKED - no second authorized account), and GUI chat (BLOCKED/FAIL, unchanged).

`Invoke-VerityAllTests.ps1` aggregates BSL-core, native GUI and COM results into `aggregate_results.json`; exits non-zero only on FAIL. Stage 046 result: 35 PASS, 2 FAIL (GUI), 2 BLOCKED (multi-user, GUI). Session-aware calls:
```
$id = $conn.VerityBridge_NewConversation()          # ConversationId=vc-N|Error=
$r  = $conn.VerityBridge_SendMessageTo($id, 'Привет, Верити!')
$h  = $conn.VerityBridge_GetHistoryFor($id)
```
Use `InvokeMember` exactly as in the harness; never direct common-module property access, late-bound property reads or `For` loops in the facade.

## Stage 047 GUI limitation (root cause)
`Inspect-NativeWindow.ps1` proves the managed form has **zero child HWNDs**; `Your message:` is a UIA `Edit` that cannot receive `SetFocus`, rejects `TextPattern`, and `ValuePattern.SetValue` does not reach the form attribute. `Invoke-GuiTextPatternProbe.ps1` documents the failure. `Invoke-GuiFormOrchestrationTest.ps1` verifies foreground PID before any input and reports BLOCKED when the 1C window cannot be brought forward — no input is ever sent to another application. GUI text interaction is therefore FAIL/BLOCKED and is not implied by COM BSL PASS.

`Run-AllNativeTests.ps1` is the unified runner (PASS / FAIL / BLOCKED / NOT RUN). Stage 047 result: 44 PASS, 4 FAIL (GUI), 5 BLOCKED, 1 NOT RUN.

## Stage 051 polish + Stage 052 regression baseline

Stage 051 added static checks `form_single_view_refresh` (only `ApplyViewAtClient(GetConversationViewServer())` refresh path; no local duplicate history functions) and `expression_artwork_size` (all 13 `Picture.png` resources are 128x128). Stage 052 re-ran the unified runner into `reports/runtime-verification/stage052`: 102 PASS, 4 FAIL (GUI input), 5 BLOCKED, 1 NOT RUN — identical to the Stage 051 baseline. GUI text entry via UIA remains FAIL/BLOCKED; COM BSL PASS is not a GUI PASS.

Stage 052 also verified the private bundle (`reports/runtime-verification/stage052/bundle-verification.json`, 14/14 PASS) and ran a disposable installer lifecycle (`reports/runtime-verification/stage052/installer-lifecycle.json`: 19 PASS, 0 FAIL, 3 BLOCKED — clean machine, second authenticated user, license activation; 1 NOT RUN — real Desktop shortcut path). See `reports/STAGE_052_RELEASE.md`.
