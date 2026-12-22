# Stage 055 - Native GUI Input Reliability

- Date: 2026-12-22
- Baseline commit: `0f649ea5d908e498c6a17fed7cde5e00e88ec421` (Stage 054)
- Platform: genuine 1C:Enterprise 8.3.27.1859 thin client (`1cv8c.exe`)
- Scope: diagnose the four Stage 054 native GUI failures, distinguish product behavior from automation limits, harden the GUI input harness, and rerun regression.
- Release status: no bundle, tag, or GitHub Release was produced or published.

## Outcome

The four native GUI failures were harness/automation defects, not failures of the VERITY product logic. With verified foreground ownership, Unicode `SendInput`, keyboard SPACE activation on the real UIA `Button`, and a fresh conversation, the real 1C form persists messages, shows history, accepts typed Edit text, and changes history after Send.

| Runner | PASS | FAIL | BLOCKED | NOT RUN |
| --- | ---: | ---: | ---: | ---: |
| Stage 054 baseline (`reports/runtime-verification/stage054/unified_results.json`) | 102 | 4 | 5 | 1 |
| Stage 055 final (`reports/runtime-verification/stage055/unified_results.json`) | 108 | 0 | 3 | 1 |

- Full regression (`tests/native/Run-AllNativeTests.ps1 -OutDir reports/runtime-verification/stage055`) exited `0` with **108 PASS / 0 FAIL / 3 BLOCKED / 1 NOT RUN** in two consecutive final runs (final run 37.4 s).
- The standalone keyboard lifecycle test (`tests/native/Invoke-GuiKeyboardTest.ps1`) passed **14/14** checks on three consecutive isolated infobase copies, and again **14/14** in the final evidence run.
- `Verify-VerityNative.ps1` passed `chat_submissions` 5/5 and `history_nonempty` in the final regression.
- `Invoke-GuiTextPatternProbe.ps1` passed `form_ready`, `edit_value_after_insert`, and `history_changed` in the final regression.
- No PASS was fabricated, no failed input was automatically retried, and no foreground-window safety check was weakened.

## Stage 054 failure diagnosis

| Stage 054 check | Stage 054 result | Diagnosis | Verified product behavior in Stage 055 |
| --- | --- | --- | --- |
| `chat_submissions` | `FAIL`, 0/5; UIA `SetValue` did not reach the 1C form attribute | The harness addressed the wrong UIA element type/label and relied on UIA value/invoke patterns that do not drive the 1C form attributes. | Real UIA `Edit` receives verified-foreground Unicode `SendInput`; typing + SPACE on the focused `Send` button persisted 5/5 messages after starting a fresh conversation. |
| `history_nonempty` | `FAIL`, `ValuePattern` unavailable | The harness selected the label/text element rather than the actual `ControlType.Edit` history control. | The real history `Edit` exposes `ValuePattern`; final history length was 787 chars and contained the last submitted message. |
| `edit_value_after_insert` | `FAIL`, `TextPattern` unsupported | The probe targeted a label instead of the editable control; `TextPattern` is not the input mechanism for this 1C Edit. | `SendInput` typed `Stage055 keyboard probe` (46/46 KEYBDINPUT events); the Edit `ValuePattern` read back the exact string. |
| `history_changed` | `FAIL`, before=0 after=0 | The probe read the wrong control and used UIA `InvokePattern` on the button, which is a silent no-op on this 1C command button. | Keyboard SPACE on the UIA-focused `Send` button delivered 2/2 events and changed history from 787 to 927 chars. |

Additional verified findings:

- UIA `ValuePattern.SetValue` can update UIA readback without committing the 1C form attribute; it is not used as proof of user submission.
- UIA `InvokePattern.Invoke()` on the 1C `Send`/`SaySomething` command buttons is a silent no-op and is not used as proof of GUI interaction.
- `ConversationNumber` is a 1C `xs:decimal` attribute. An empty decimal field renders as `0`, so backspacing cannot clear it. The hardened test selects all with a single `Ctrl+A` chord and types the target number. This was a harness assumption, not a product defect.

## Harness hardening

### Shared input helper

`tests/native/VerityGuiInput.ps1` is now the single keyboard-injection path used by the committed GUI tests:

- Selects UIA `ControlType.Edit` and `ControlType.Button` controls explicitly, not same-named `ControlType.Text` labels.
- Requires the expected VERITY root window to be the foreground window of the target PID, with the target GUI thread reporting the expected window as both focus and active window, no capture window, no modifier keys down, matching integrity/session/desktop, and a valid 40-byte `INPUT` size.
- Builds the `INPUT` array before the final preflight; immediately after the preflight returns, it clears last error and calls `SendInput`. No sleep or unrelated work is inserted between the final foreground validation and injection.
- Records before/after state for every call, including refused calls and the partial-delivery key-up cleanup call.

For every `SendInput` call the recorded evidence includes:

- pre/post UTC timestamps and high-resolution timestamps;
- expected 1C HWND and before/after foreground HWND, root HWND, PID, and TID;
- target PID and GUI TID;
- before/after GUI-thread focus, active, and capture HWNDs;
- harness and target integrity levels;
- harness and target session IDs, window station, harness/target desktop, and input desktop name;
- requested and returned event counts, immediate `GetLastError`, `INPUT` size and `cbSize`;
- modifier-key state before and after (`Ctrl`, `Alt`, `Shift`, left/right Windows keys);
- refusal/failure/cleanup notes.

`GetLastError=0` is recorded as observed data only; it is not treated as proof that UIPI was uninvolved.

### No automatic retry and safety rules

- Removed the earlier 3-attempt message retry loop. Each message has one input sequence; a refused, zero, or partial `SendInput` stops the test and is recorded.
- No blind keyboard/clipboard input, elevation, memory modification, DLL injection, binary patching, or security-setting change was used.
- UIA `SetFocus` is used only to focus the real control; every injection still requires the target window to be foreground and the target GUI thread to report the expected focus/active window.
- If a non-Unicode virtual-key/chord call returns a partial count, the helper sends one explicit key-up cleanup for the possible keys involved and records it. This is key-state cleanup, not a retry of the action.
- Sleeps in the harness are bounded polling loops for window startup, focus/readiness, or UIA value/history refresh. No sleep is treated as a fix for rejected input.

### Regression runner

- `tests/native/Invoke-VerityComTests.ps1` no longer emits the stale COM `gui_chat_automation` BLOCKED line; GUI automation is measured by native GUI tests.
- `tests/native/Run-AllNativeTests.ps1` reports `keyboard_input_capability` and `gui_chat_automation` from real GUI results instead of stale COM/UI limitations.
- `Invoke-GuiTextPatternProbe.ps1` and `Invoke-GuiKeyboardTest.ps1` use the shared helper and record full input diagnostics in `gui_textpattern.json` and `gui-keyboard.json`.

## Intermittent `SendInput=0` investigation

An earlier pre-hardening failure produced `edit readback mismatch: units=0 of 15, got []` after a successful foreground precheck, with `SendInput` returning `0`. The exact cause was not reproduced under instrumentation.

Instrumented evidence copied to `reports/runtime-verification/stage055/diagnostics/`:

- 6 full multi-character runs with 11 `SendInput` calls each = 66 calls.
- 8 per-character injection runs with 116 `SendInput` calls each = 928 calls.
- Total: **994 instrumented calls across 14 runs**, all on disposable copies of the test infobase.
- Result: **994/994 returned the requested count**; 0 zero returns, 0 partial returns, 0 non-empty diagnostic notes, 0 non-zero immediate `GetLastError`.
- Observed state for all 994 calls: harness/target integrity `Medium(8192)` / `Medium(8192)`, session `1` / `1`, window station `WinSta0`, harness/target/input desktop `Default` / `Default` / `Default`, `INPUT` size `40` and `cbSize` `40`, focus/active/foreground-root match with no capture, and clean modifier state before and after.

A separate focus race was observed with the strengthened preflight: after focusing `Send` for message 5, the foreground root was already the VERITY window but the target GUI thread briefly reported `hwndFocus=0`. The preflight refused the keystroke with `focus-mismatch;preflight-refused` and no input was sent. `Set-VerityFocus` was then changed to wait for the actual foreground/focus/active state (`IsReady`) rather than only the foreground root; the subsequent five consecutive `Verify-VerityNative.ps1` runs passed 5/5. That race was a harness synchronization issue, not a product failure, and it was not a `SendInput=0` rejection.

Classification of the original intermittent `SendInput=0`:

- Not reproduced in the instrumented runs or final regressions.
- No observed UIPI/integrity, session, window-station, desktop, `INPUT` size/`cbSize`, or modifier-key mismatch.
- Because `GetLastError` was `0` in observed calls, UIPI is **not** claimed as the cause; the root cause remains **unclassified**.
- Product behavior is separately proven end-to-end by the passing GUI tests. The hardened harness stops and records any recurrence instead of retrying it.

## Final verified GUI behavior

Final evidence from `reports/runtime-verification/stage055/results.json`, `gui_textpattern.json`, `gui-keyboard.json`, and `unified_results.json`:

- Real 1C thin client window `VERITY ALISA AI` (`V8TopLevelFrameSDI`) started; foreground PID matched the target PID; visual capture passed (`native_startup.png`).
- Input, Send, SaySomething, History, navigation and preference controls were visible through UIA using control-type-filtered selectors.
- Fresh conversation reset history to 0, then 5/5 Russian/Ukrainian messages persisted through verified-foreground typing + SPACE on the focused Send button.
- History `Edit` read back non-empty content containing the last submitted message.
- Probe typed into the real input `Edit` and read back `Stage055 keyboard probe`; SPACE on Send changed history.
- Keyboard lifecycle test verified 5/5 messages with assistant replies and cleared input, no duplicate user messages, Unicode preservation, ordering, new-conversation reset, conversation-number entry and restore, and empty-input guard.
- Final input-call evidence:
  - `results.json`: 11/11 calls succeeded (5 Unicode + 6 SPACE), 0 refused/bad.
  - `gui_textpattern.json`: 2/2 calls succeeded, 0 refused/bad.
  - `gui-keyboard.json`: 16/16 calls succeeded (1 `Ctrl+A` chord, 6 Unicode, 9 SPACE), 0 refused/bad.

## Evidence files

- `reports/runtime-verification/stage055/unified_results.json`, `results.txt`, `results.json`
- `reports/runtime-verification/stage055/gui_textpattern_results.txt`, `gui_textpattern.json`
- `reports/runtime-verification/stage055/gui-keyboard.json`, `gui-keyboard-success.png`
- `reports/runtime-verification/stage055/native_startup.png`
- `reports/runtime-verification/stage055/bsl_core_results.json`, `com_results.json`, `native_window_inspection.json`, `license-state.json`, `reconnect_child.txt`
- `reports/runtime-verification/stage055/diagnostics/input-diagnostics-summary.json` and raw `input-diag-full-1..6.json`, `input-diag-perchar-1..8.json`

## Remaining gates and next stage

Unified runner non-pass items remain unchanged and are not hidden:

- BLOCKED: `com_bsl` / `user_isolation` and `isolation` / `multi_user_isolation` - no second authenticated 1C user was safely provisioned; isolation was not simulated.
- BLOCKED: `license` / `license_activation` - genuine license/owner action required; no credentials or bypass are bundled.
- NOT RUN: `installer` / `idempotent_install_uninstall` in the unified runner (full disposable-directory lifecycle is historical Stage 046 evidence).

Clean-machine acceptance still requires an isolated Windows environment; second-user acceptance requires a provisioned authenticated account; genuine 1C license activation remains an owner/environment gate. Public release remains blocked until owner code-license and artwork/brand rights/authorization decisions are recorded and all mandatory gates pass.

Recommended next stage: **Stage 056 - Owner decisions and verified Preview release**, only after the owner records the code license and artwork rights/authorization decisions and the remaining environment/license gates are available. No release was published in Stage 055.
