# Shared native GUI input helper for Stage 055.
# All keyboard injection goes through VerityGuiInput.SendInput with a preflight
# that refuses unless the expected VERITY window is foreground, focused, active,
# same-session, same-desktop and not integrity-restricted. Before/after state is
# recorded for every call. Failed calls are never retried automatically.
if (-not ('VerityGuiInput' -as [type])) {
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;

public static class VerityGuiInput {
  public const int GA_ROOT = 2;
  public const uint PROCESS_QUERY_LIMITED_INFORMATION = 0x1000;
  public const uint TOKEN_QUERY = 0x0008;
  public const int TokenIntegrityLevel = 25;

  [StructLayout(LayoutKind.Sequential)]
  public struct RECT { public int Left, Top, Right, Bottom; }

  [StructLayout(LayoutKind.Sequential)]
  public struct MOUSEINPUT { public int dx, dy; public uint mouseData, dwFlags, time; public IntPtr dwExtraInfo; }

  [StructLayout(LayoutKind.Sequential)]
  public struct KEYBDINPUT { public ushort wVk, wScan; public uint dwFlags, time; public IntPtr dwExtraInfo; }

  [StructLayout(LayoutKind.Sequential)]
  public struct HARDWAREINPUT { public uint uMsg; public ushort wParamL, wParamH; }

  [StructLayout(LayoutKind.Explicit)]
  public struct InputUnion {
    [FieldOffset(0)] public MOUSEINPUT mi;
    [FieldOffset(0)] public KEYBDINPUT ki;
    [FieldOffset(0)] public HARDWAREINPUT hi;
  }

  [StructLayout(LayoutKind.Sequential)]
  public struct INPUT { public uint type; public InputUnion U; }

  [StructLayout(LayoutKind.Sequential)]
  public struct GUITHREADINFO {
    public int cbSize;
    public uint flags;
    public IntPtr hwndActive;
    public IntPtr hwndFocus;
    public IntPtr hwndCapture;
    public IntPtr hwndMenuOwner;
    public IntPtr hwndMoveSize;
    public IntPtr hwndCaret;
    public RECT rcCaret;
  }

  [StructLayout(LayoutKind.Sequential)]
  public struct SID_AND_ATTRIBUTES { public IntPtr Sid; public uint Attributes; }

  [StructLayout(LayoutKind.Sequential)]
  public struct TOKEN_MANDATORY_LABEL { public SID_AND_ATTRIBUTES Label; }

  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
  [DllImport("user32.dll")] static extern IntPtr GetAncestor(IntPtr hWnd, uint flags);
  [DllImport("user32.dll", SetLastError=true)] static extern bool GetGUIThreadInfo(uint idThread, ref GUITHREADINFO lpgui);
  [DllImport("user32.dll", SetLastError=true)] static extern bool GetKeyboardState(byte[] state);
  [DllImport("user32.dll")] static extern short GetAsyncKeyState(int vKey);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr hWnd, StringBuilder text, int count);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr hWnd, StringBuilder text, int count);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr hWnd);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lParam);
  [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr hWnd);
  [DllImport("user32.dll")] static extern bool BringWindowToTop(IntPtr hWnd);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr hWnd, int cmd);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr hWnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] static extern bool AttachThreadInput(uint idAttach, uint idAttachTo, bool attach);
  [DllImport("user32.dll")] static extern void SwitchToThisWindow(IntPtr hWnd, bool alt);
  [DllImport("user32.dll", SetLastError=true)] static extern IntPtr OpenInputDesktop(uint flags, bool inherit, uint access);
  [DllImport("user32.dll", SetLastError=true)] static extern bool CloseDesktop(IntPtr hDesktop);
  [DllImport("user32.dll")] static extern IntPtr GetProcessWindowStation();
  [DllImport("user32.dll")] static extern IntPtr GetThreadDesktop(uint threadId);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern bool GetUserObjectInformation(IntPtr hObj, int index, StringBuilder info, int length, out int needed);
  [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
  [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
  [DllImport("kernel32.dll")] static extern uint GetCurrentProcessId();
  [DllImport("kernel32.dll", SetLastError=true)] static extern IntPtr OpenProcess(uint access, bool inherit, uint pid);
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool CloseHandle(IntPtr handle);
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool ProcessIdToSessionId(uint pid, out uint sessionId);
  [DllImport("kernel32.dll")] static extern void SetLastError(uint err);
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool OpenProcessToken(IntPtr process, uint access, out IntPtr token);
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool GetTokenInformation(IntPtr token, int infoClass, IntPtr info, int length, out int returnLength);
  [DllImport("advapi32.dll")] static extern IntPtr GetSidSubAuthorityCount(IntPtr sid);
  [DllImport("advapi32.dll")] static extern IntPtr GetSidSubAuthority(IntPtr sid, uint index);
  [DllImport("user32.dll", SetLastError=true)] static extern uint SendInput(uint count, INPUT[] inputs, int cbSize);

  public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

  public class CallResult {
    public int Sequence;
    public string Phase;
    public string Kind;
    public bool SendInputCalled;
    public string BeforeUtc;
    public string AfterUtc;
    public long BeforeTimestamp;
    public long AfterTimestamp;
    public long ExpectedHwnd;
    public long BeforeForegroundHwnd;
    public long AfterForegroundHwnd;
    public long BeforeForegroundRoot;
    public long AfterForegroundRoot;
    public uint BeforeForegroundPid;
    public uint BeforeForegroundTid;
    public uint AfterForegroundPid;
    public uint AfterForegroundTid;
    public uint TargetPid;
    public uint TargetTid;
    public long BeforeFocusHwnd;
    public long AfterFocusHwnd;
    public long BeforeActiveHwnd;
    public long AfterActiveHwnd;
    public long BeforeCaptureHwnd;
    public long AfterCaptureHwnd;
    public string HarnessIntegrity;
    public string TargetIntegrity;
    public uint HarnessSession;
    public uint TargetSession;
    public string HarnessWindowStation;
    public string HarnessDesktop;
    public string TargetDesktop;
    public string InputDesktop;
    public int Requested;
    public int Returned;
    public int LastError;
    public int InputSize;
    public int CbSize;
    public string KeyboardBefore;
    public string KeyboardAfter;
    public string Notes;
  }

  public static List<CallResult> Calls = new List<CallResult>();
  static int seq = 0;

  public static long Ptr(IntPtr p) { return p.ToInt64(); }
  public static string Title(IntPtr h) { var s = new StringBuilder(512); GetWindowText(h, s, s.Capacity); return s.ToString(); }
  public static string Cls(IntPtr h) { var s = new StringBuilder(256); GetClassName(h, s, s.Capacity); return s.ToString(); }
  public static string Desc(IntPtr h) { return Ptr(h) + "|" + Cls(h) + "|" + Title(h); }
  public static string Desc(long h) { return Desc(new IntPtr(h)); }
  public static RECT R(IntPtr h) { RECT r; GetWindowRect(h, out r); return r; }
  public static RECT R(long h) { return R(new IntPtr(h)); }
  public static IntPtr Fg() { return GetForegroundWindow(); }
  public static IntPtr Root(IntPtr h) { return GetAncestor(h, GA_ROOT); }
  public static uint FgPid() { uint pid; GetWindowThreadProcessId(GetForegroundWindow(), out pid); return pid; }

  public static bool Resize(long hwnd, int x, int y, int cx, int cy) { return SetWindowPos(new IntPtr(hwnd), IntPtr.Zero, x, y, cx, cy, 0x0040); }

  public static List<long> Wins(uint pid) {
    var r = new List<long>();
    EnumWindows(delegate(IntPtr h, IntPtr l) {
      uint p; GetWindowThreadProcessId(h, out p);
      if (p == pid && IsWindowVisible(h)) r.Add(Ptr(h));
      return true;
    }, IntPtr.Zero);
    return r;
  }

  public static bool Cs2GuardActive() {
    if (Environment.GetEnvironmentVariable("VERITY_CS2_FOCUS_GUARD") == "1") return true;
    try {
      foreach (var proc in Process.GetProcessesByName("cs2")) {
        if (!proc.HasExited) return true;
      }
      // Also refuse to raise 1C over another fullscreen game that owns the foreground.
      IntPtr fg = GetForegroundWindow();
      if (fg != IntPtr.Zero) {
        uint fgPid; GetWindowThreadProcessId(fg, out fgPid);
        string name = Process.GetProcessById((int)fgPid).ProcessName.ToLowerInvariant();
        if (name == "cs2" || name == "dota2" || name == "fortnite") return true;
      }
    } catch { }
    return false;
  }

  public static void KeepBehind(long hwnd) {
    IntPtr h = new IntPtr(hwnd);
    if (h == IntPtr.Zero) return;
    SetWindowPos(h, new IntPtr(1), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010); // HWND_BOTTOM, NOMOVE, NOSIZE, NOACTIVATE
    if (IsWindowVisible(h)) ShowWindow(h, 6); // SW_MINIMIZE visible 1C windows only; never touch CS2.
  }

  public static void DemoteVerityWindows() {
    if (!Cs2GuardActive()) return;
    foreach (var name in new[] { "1cv8", "1cv8c" }) {
      foreach (var proc in Process.GetProcessesByName(name)) {
        foreach (var hwnd in Wins((uint)proc.Id)) KeepBehind(hwnd);
      }
    }
  }

  public static void Force(long hwnd) {
    if (Cs2GuardActive()) { KeepBehind(hwnd); return; }
    IntPtr h = new IntPtr(hwnd);
    IntPtr fg = GetForegroundWindow();
    uint p; uint ft = GetWindowThreadProcessId(fg, out p);
    uint me = GetCurrentThreadId();
    AttachThreadInput(me, ft, true);
    ShowWindow(h, 9);
    SetWindowPos(h, new IntPtr(-1), 0, 0, 0, 0, 0x0002 | 0x0001 | 0x0040);
    BringWindowToTop(h);
    SwitchToThisWindow(h, true);
    SetForegroundWindow(h);
    AttachThreadInput(me, ft, false);
  }

  public static string Integrity(uint pid, out int rid) {
    rid = -1;
    IntPtr proc = (pid == GetCurrentProcessId()) ? GetCurrentProcess() : OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid);
    if (proc == IntPtr.Zero) return "open-process-failed:" + Marshal.GetLastWin32Error();
    IntPtr token = IntPtr.Zero;
    try {
      if (!OpenProcessToken(proc, TOKEN_QUERY, out token)) return "open-token-failed:" + Marshal.GetLastWin32Error();
      int len = 0;
      GetTokenInformation(token, TokenIntegrityLevel, IntPtr.Zero, 0, out len);
      if (len <= 0) return "token-size-failed:" + Marshal.GetLastWin32Error();
      IntPtr buf = Marshal.AllocHGlobal(len);
      try {
        if (!GetTokenInformation(token, TokenIntegrityLevel, buf, len, out len)) return "token-info-failed:" + Marshal.GetLastWin32Error();
        TOKEN_MANDATORY_LABEL tml = (TOKEN_MANDATORY_LABEL)Marshal.PtrToStructure(buf, typeof(TOKEN_MANDATORY_LABEL));
        IntPtr sid = tml.Label.Sid;
        byte count = Marshal.ReadByte(GetSidSubAuthorityCount(sid));
        IntPtr sub = GetSidSubAuthority(sid, (uint)(count - 1));
        rid = Marshal.ReadInt32(sub);
        if (rid == 0x0000) return "Untrusted(" + rid + ")";
        if (rid == 0x1000) return "Low(" + rid + ")";
        if (rid == 0x2000) return "Medium(" + rid + ")";
        if (rid == 0x2100) return "MediumPlus(" + rid + ")";
        if (rid == 0x3000) return "High(" + rid + ")";
        if (rid == 0x4000) return "System(" + rid + ")";
        if (rid == 0x5000) return "Protected(" + rid + ")";
        return "Rid(" + rid + ")";
      } finally { Marshal.FreeHGlobal(buf); }
    } finally {
      if (token != IntPtr.Zero) CloseHandle(token);
      if (pid != GetCurrentProcessId() && proc != IntPtr.Zero) CloseHandle(proc);
    }
  }

  public static uint Session(uint pid) { uint s; if (ProcessIdToSessionId(pid, out s)) return s; return 0xFFFFFFFF; }

  static string UserObjectName(IntPtr h, int index) {
    if (h == IntPtr.Zero) return "null";
    int needed = 0;
    var sb = new StringBuilder(512);
    if (!GetUserObjectInformation(h, index, sb, sb.Capacity * 2, out needed)) return "query-failed:" + Marshal.GetLastWin32Error();
    return sb.ToString();
  }

  public static string Winsta() { return UserObjectName(GetProcessWindowStation(), 2); }
  public static string Desktop(uint tid) { return UserObjectName(GetThreadDesktop(tid), 2); }
  public static string InputDesktopName() {
    IntPtr h = OpenInputDesktop(0, false, 0x0001);
    if (h == IntPtr.Zero) return "open-failed:" + Marshal.GetLastWin32Error();
    try { return UserObjectName(h, 2); } finally { CloseDesktop(h); }
  }

  public static GUITHREADINFO GuiInfo(uint tid) {
    GUITHREADINFO g = new GUITHREADINFO();
    g.cbSize = Marshal.SizeOf(typeof(GUITHREADINFO));
    if (!GetGUIThreadInfo(tid, ref g)) g.cbSize = -Marshal.GetLastWin32Error();
    return g;
  }

  public static string Keyboard() {
    byte[] state = new byte[256];
    GetKeyboardState(state);
    int[] vks = new int[] { 0x11, 0x12, 0x10, 0x5B, 0x5C };
    string[] names = new string[] { "Ctrl", "Alt", "Shift", "LWin", "RWin" };
    var parts = new List<string>();
    for (int i = 0; i < vks.Length; i++) {
      bool logical = (state[vks[i]] & 0x80) != 0;
      bool async = (GetAsyncKeyState(vks[i]) & 0x8000) != 0;
      parts.Add(names[i] + "=" + (logical ? "1" : "0") + "/" + (async ? "1" : "0"));
    }
    return string.Join(",", parts.ToArray());
  }

  static void CaptureState(CallResult r, bool before, uint targetTid) {
    IntPtr fg = GetForegroundWindow();
    uint fgPid; uint fgTid = GetWindowThreadProcessId(fg, out fgPid);
    GUITHREADINFO g = GuiInfo(targetTid);
    if (before) {
      r.BeforeUtc = DateTime.UtcNow.ToString("o");
      r.BeforeTimestamp = Stopwatch.GetTimestamp();
      r.BeforeForegroundHwnd = Ptr(fg);
      r.BeforeForegroundRoot = Ptr(Root(fg));
      r.BeforeForegroundPid = fgPid;
      r.BeforeForegroundTid = fgTid;
      r.BeforeFocusHwnd = Ptr(g.hwndFocus);
      r.BeforeActiveHwnd = Ptr(g.hwndActive);
      r.BeforeCaptureHwnd = Ptr(g.hwndCapture);
      r.KeyboardBefore = Keyboard();
    } else {
      r.AfterUtc = DateTime.UtcNow.ToString("o");
      r.AfterTimestamp = Stopwatch.GetTimestamp();
      r.AfterForegroundHwnd = Ptr(fg);
      r.AfterForegroundRoot = Ptr(Root(fg));
      r.AfterForegroundPid = fgPid;
      r.AfterForegroundTid = fgTid;
      r.AfterFocusHwnd = Ptr(g.hwndFocus);
      r.AfterActiveHwnd = Ptr(g.hwndActive);
      r.AfterCaptureHwnd = Ptr(g.hwndCapture);
      r.KeyboardAfter = Keyboard();
    }
  }

  static CallResult NewCall(string phase, string kind, uint targetPid, uint targetTid, long expectedHwnd, int requested) {
    CallResult r = new CallResult();
    r.Sequence = ++seq;
    r.Phase = phase;
    r.Kind = kind;
    r.ExpectedHwnd = expectedHwnd;
    r.TargetPid = targetPid;
    r.TargetTid = targetTid;
    r.Requested = requested;
    r.InputSize = Marshal.SizeOf(typeof(INPUT));
    r.CbSize = r.InputSize;
    int harnessRid;
    r.HarnessIntegrity = Integrity(GetCurrentProcessId(), out harnessRid);
    int targetRid;
    r.TargetIntegrity = Integrity(targetPid, out targetRid);
    r.HarnessSession = Session(GetCurrentProcessId());
    r.TargetSession = Session(targetPid);
    r.HarnessWindowStation = Winsta();
    r.HarnessDesktop = Desktop(GetCurrentThreadId());
    r.TargetDesktop = Desktop(targetTid);
    r.InputDesktop = InputDesktopName();
    r.Notes = "";
    if (harnessRid < 0 || targetRid < 0) r.Notes += "integrity-unknown;";
    if (harnessRid >= 0 && targetRid >= 0 && harnessRid < targetRid) r.Notes += "integrity-lower-than-target;";
    if (r.HarnessSession != r.TargetSession) r.Notes += "session-mismatch;";
    if (r.InputDesktop != r.HarnessDesktop) r.Notes += "desktop-mismatch;";
    if (r.TargetDesktop != "null" && r.TargetDesktop != r.HarnessDesktop) r.Notes += "target-desktop-mismatch;";
    return r;
  }

  static bool ModifiersDown() {
    int[] vks = new int[] { 0x11, 0x12, 0x10, 0x5B, 0x5C };
    for (int i = 0; i < vks.Length; i++) if ((GetAsyncKeyState(vks[i]) & 0x8000) != 0) return true;
    return false;
  }

  public static bool IsReady(uint targetPid, long expectedHwnd) {
    IntPtr expected = new IntPtr(expectedHwnd);
    IntPtr fg = GetForegroundWindow();
    if (fg == IntPtr.Zero) return false;
    uint fgPid; GetWindowThreadProcessId(fg, out fgPid);
    if (fgPid != targetPid) return false;
    if (Root(fg) != expected) return false;
    uint targetPidFromWindow;
    uint targetTid = GetWindowThreadProcessId(expected, out targetPidFromWindow);
    if (targetPidFromWindow != targetPid) return false;
    GUITHREADINFO g = GuiInfo(targetTid);
    if (g.hwndFocus != expected) return false;
    if (g.hwndActive != expected) return false;
    if (g.hwndCapture != IntPtr.Zero) return false;
    if (ModifiersDown()) return false;
    return true;
  }

  static bool Blocked(CallResult r) {
    return r.Notes.IndexOf("mismatch") >= 0 || r.Notes.IndexOf("modifier-key-down") >= 0 ||
           r.Notes.IndexOf("integrity-lower-than-target") >= 0 || r.Notes.IndexOf("integrity-unknown") >= 0 ||
           r.Notes.IndexOf("capture-active") >= 0;
  }

  static CallResult Preflight(string phase, string kind, uint targetPid, uint targetTid, long expectedHwnd, int requested) {
    CallResult r = NewCall(phase, kind, targetPid, targetTid, expectedHwnd, requested);
    CaptureState(r, true, targetTid);
    if (r.BeforeForegroundPid != targetPid) r.Notes += "foreground-pid-mismatch;";
    if (r.BeforeForegroundRoot != expectedHwnd) r.Notes += "foreground-root-mismatch;";
    if (r.BeforeFocusHwnd != expectedHwnd) r.Notes += "focus-mismatch;";
    if (r.BeforeActiveHwnd != expectedHwnd) r.Notes += "active-mismatch;";
    if (r.BeforeCaptureHwnd != 0) r.Notes += "capture-active;";
    if (ModifiersDown()) r.Notes += "modifier-key-down;";
    return r;
  }

  static CallResult Finish(CallResult r, INPUT[] inputs, uint targetTid) {
    // Callers build the INPUT array and run the final preflight immediately
    // before this method so the foreground/focus validation is adjacent to
    // SendInput. GetLastError is cleared immediately before the call and read
    // immediately after it.
    SetLastError(0);
    r.SendInputCalled = true;
    uint returned = SendInput((uint)inputs.Length, inputs, Marshal.SizeOf(typeof(INPUT)));
    r.LastError = Marshal.GetLastWin32Error();
    r.Returned = (int)returned;
    CaptureState(r, false, targetTid);
    if (r.Returned == 0) r.Notes += "sendinput-zero;";
    else if (r.Returned != r.Requested) r.Notes += "sendinput-partial;";
    Calls.Add(r);
    // A partial non-Unicode call may have delivered key-down without key-up.
    // Release all possible keys once as safety cleanup; this is not a retry
    // of the failed action. All inputs in these calls are virtual keys.
    if (r.Returned > 0 && r.Returned < r.Requested && r.Kind != "keyup-cleanup" && r.Kind != "unicode" && inputs.Length > 0) {
      var cleanupKeys = new List<ushort>();
      foreach (INPUT input in inputs) {
        ushort vk = input.U.ki.wVk;
        if (vk != 0 && !cleanupKeys.Contains(vk)) cleanupKeys.Add(vk);
      }
      // Release modifiers first, then regular keys.
      cleanupKeys.Sort(delegate(ushort a, ushort b) {
        bool am = (a == 0x11 || a == 0x12 || a == 0x10 || a == 0x5B || a == 0x5C);
        bool bm = (b == 0x11 || b == 0x12 || b == 0x10 || b == 0x5B || b == 0x5C);
        if (am == bm) return 0;
        return am ? -1 : 1;
      });
      CallResult c = Preflight(r.Phase + ":partial-keyup", "keyup-cleanup", r.TargetPid, targetTid, r.ExpectedHwnd, cleanupKeys.Count);
      if (Blocked(c)) {
        Refuse(c);
        c.Notes += "cleanup-refused;";
      } else {
        INPUT[] up = new INPUT[cleanupKeys.Count];
        for (int j = 0; j < cleanupKeys.Count; j++) {
          up[j].type = 1; up[j].U.ki.wVk = cleanupKeys[j]; up[j].U.ki.dwFlags = 0x0002;
        }
        c = Finish(c, up, targetTid);
      }
      r.Notes += "cleanup-seq=" + c.Sequence + ";cleanup-returned=" + c.Returned + ";";
    }
    return r;
  }

  static CallResult Refuse(CallResult r) {
    r.Returned = 0;
    r.LastError = -1;
    r.SendInputCalled = false;
    r.Notes += "preflight-refused;";
    Calls.Add(r);
    return r;
  }

  public static CallResult SendUnicode(string text, uint targetPid, long expectedHwnd, string phase) {
    uint pidFromWindow;
    uint targetTid = GetWindowThreadProcessId(new IntPtr(expectedHwnd), out pidFromWindow);
    int chars = 0;
    foreach (char c in text) if (c != '\r' && c != '\n') chars++;
    int requested = chars * 2;
    INPUT[] inputs = new INPUT[requested];
    int i = 0;
    foreach (char c in text) {
      if (c == '\r' || c == '\n') continue;
      inputs[i].type = 1; inputs[i].U.ki.wScan = (ushort)c; inputs[i].U.ki.dwFlags = 0x0004;
      i++;
      inputs[i].type = 1; inputs[i].U.ki.wScan = (ushort)c; inputs[i].U.ki.dwFlags = 0x0004 | 0x0002;
      i++;
    }
    CallResult r = Preflight(phase, "unicode", targetPid, targetTid, expectedHwnd, requested);
    if (Blocked(r)) return Refuse(r);
    return Finish(r, inputs, targetTid);
  }

  public static CallResult SendVirtualKey(ushort vk, uint targetPid, long expectedHwnd, string phase) {
    uint pidFromWindow;
    uint targetTid = GetWindowThreadProcessId(new IntPtr(expectedHwnd), out pidFromWindow);
    INPUT[] inputs = new INPUT[2];
    inputs[0].type = 1; inputs[0].U.ki.wVk = vk; inputs[0].U.ki.dwFlags = 0;
    inputs[1].type = 1; inputs[1].U.ki.wVk = vk; inputs[1].U.ki.dwFlags = 0x0002;
    CallResult r = Preflight(phase, "vk:" + vk, targetPid, targetTid, expectedHwnd, 2);
    if (Blocked(r)) return Refuse(r);
    return Finish(r, inputs, targetTid);
  }

  // Sends a modifier chord in one SendInput call: all keys down in the given
  // order, then up in reverse order. Used for Ctrl+A in numeric fields that
  // cannot be cleared because an empty 1C decimal renders as 0.
  public static CallResult SendChord(ushort[] vks, uint targetPid, long expectedHwnd, string phase) {
    uint pidFromWindow;
    uint targetTid = GetWindowThreadProcessId(new IntPtr(expectedHwnd), out pidFromWindow);
    int requested = vks.Length * 2;
    INPUT[] inputs = new INPUT[requested];
    int i = 0;
    for (int j = 0; j < vks.Length; j++) {
      inputs[i].type = 1; inputs[i].U.ki.wVk = vks[j]; inputs[i].U.ki.dwFlags = 0;
      i++;
    }
    for (int j = vks.Length - 1; j >= 0; j--) {
      inputs[i].type = 1; inputs[i].U.ki.wVk = vks[j]; inputs[i].U.ki.dwFlags = 0x0002;
      i++;
    }
    var kindParts = new List<string>();
    foreach (ushort vk in vks) kindParts.Add(vk.ToString());
    CallResult r = Preflight(phase, "chord:" + string.Join("+", kindParts.ToArray()), targetPid, targetTid, expectedHwnd, requested);
    if (Blocked(r)) return Refuse(r);
    return Finish(r, inputs, targetTid);
  }
}
'@
}

function Get-VerityUiaControls {
  param([Parameter(Mandatory=$true)][uint32]$TargetPid)
  $root=[System.Windows.Automation.AutomationElement]::RootElement
  $cond=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ProcessIdProperty,[int]$TargetPid)
  $tops=$root.FindAll([System.Windows.Automation.TreeScope]::Children,$cond)
  $list=New-Object System.Collections.Generic.List[object]
  foreach($t in $tops){
    $desc=$t.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)
    foreach($d in $desc){$list.Add($d)}
  }
  if($list.Count -eq 0){return $null}
  return $list.ToArray()
}

function Find-VerityEdit {
  param($All,[Parameter(Mandatory=$true)][string]$Name)
  if(-not $All){return $null}
  $m=@($All|Where-Object{$_.Current.ControlType.ProgrammaticName -eq 'ControlType.Edit' -and ($_.Current.Name -eq $Name -or $_.Current.Name -eq ($Name+':'))})
  if($m.Count){return $m[0]}
  $m=@($All|Where-Object{$_.Current.ControlType.ProgrammaticName -eq 'ControlType.Edit' -and $_.Current.Name -like ($Name+'*')})
  if($m.Count){return $m[0]}
  return $null
}

function Find-VerityButton {
  param($All,[Parameter(Mandatory=$true)][string]$Name)
  if(-not $All){return $null}
  $m=@($All|Where-Object{$_.Current.ControlType.ProgrammaticName -eq 'ControlType.Button' -and $_.Current.Name -eq $Name})
  if($m.Count){return $m[0]}
  return $null
}

function Read-VerityValue {
  param($Element)
  if(-not $Element){return $null}
  try{return [string]$Element.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value}catch{return $null}
}

function Wait-VerityValue {
  param($Element,[string]$Expected,[int]$TimeoutMs=3000)
  $sw=[Diagnostics.Stopwatch]::StartNew()
  do{
    $v=Read-VerityValue $Element
    if($v -eq $Expected){return $v}
    Start-Sleep -Milliseconds 50
  }while($sw.ElapsedMilliseconds -lt $TimeoutMs)
  return (Read-VerityValue $Element)
}

function Wait-VerityHistory {
  param([uint32]$TargetPid,[scriptblock]$Predicate,[int]$TimeoutMs=8000)
  $sw=[Diagnostics.Stopwatch]::StartNew();$v=''
  do{
    $v=Read-VerityValue (Find-VerityEdit -All (Get-VerityUiaControls -TargetPid $TargetPid) -Name 'History')
    if($null -eq $v){$v=''}
    if(& $Predicate $v){return $v}
    Start-Sleep -Milliseconds 50
  }while($sw.ElapsedMilliseconds -lt $TimeoutMs)
  return $v
}

function Get-VerityMainWindow {
  param([uint32]$TargetPid)
  $best=[long]0;$bestArea=0;$bestTitle=''
  foreach($hw in [VerityGuiInput]::Wins($TargetPid)){
    $title=[VerityGuiInput]::Title([IntPtr]$hw)
    if($title -notlike '*VERITY*'){continue}
    $r=[VerityGuiInput]::R($hw)
    $area=($r.Right-$r.Left)*($r.Bottom-$r.Top)
    if($area -gt $bestArea){$bestArea=$area;$best=$hw;$bestTitle=$title}
  }
  return [pscustomobject]@{Hwnd=$best;Title=$bestTitle;Area=$bestArea;Desc=([VerityGuiInput]::Desc($best))}
}

function Start-VerityFocusGuard {
  if(-not [VerityGuiInput]::Cs2GuardActive()){return $null}
  if($script:VerityFocusGuardJob -and ($script:VerityFocusGuardJob.State -eq 'Running')){return $script:VerityFocusGuardJob}
  $helper = (Join-Path $PSScriptRoot 'VerityGuiInput.ps1')
  $script:VerityFocusGuardJob = Start-Job -ScriptBlock {
    param([string]$Path)
    . $Path
    $deadline = (Get-Date).AddHours(3)
    while((Get-Date) -lt $deadline){
      [VerityGuiInput]::DemoteVerityWindows()
      Start-Sleep -Milliseconds 200
      if(-not (Get-Process 1cv8,1cv8c -ErrorAction SilentlyContinue)){break}
    }
  } -ArgumentList $helper
  return $script:VerityFocusGuardJob
}

function Start-VerityGuiProcess {
  param([string]$FilePath,[string[]]$ArgumentList)
  $guard = [VerityGuiInput]::Cs2GuardActive()
  if($guard){ [void](Start-VerityFocusGuard) }
  $params = @{ FilePath = $FilePath; ArgumentList = $ArgumentList; PassThru = $true }
  if($guard){ $params['WindowStyle'] = 'Minimized' }
  $proc = Start-Process @params
  if($guard){ [VerityGuiInput]::DemoteVerityWindows() }
  return $proc
}

function Set-VerityMainForeground {
  param([uint32]$TargetPid,[long]$TargetHwnd)
  if([VerityGuiInput]::Cs2GuardActive()){ [VerityGuiInput]::DemoteVerityWindows(); return $false }
  if($TargetHwnd -eq 0){return $false}
  $deadline=(Get-Date).AddMilliseconds(6000)
  do{
    [VerityGuiInput]::Force($TargetHwnd)
    if(([VerityGuiInput]::FgPid() -eq $TargetPid) -and ([VerityGuiInput]::Root([VerityGuiInput]::Fg()).ToInt64() -eq $TargetHwnd)){return $true}
    Start-Sleep -Milliseconds 100
  }while((Get-Date) -lt $deadline)
  return $false
}

function Set-VerityFocus {
  param($Element,[uint32]$TargetPid,[long]$TargetHwnd,[Parameter(Mandatory=$true)][string]$What)
  if([VerityGuiInput]::Cs2GuardActive()){ [VerityGuiInput]::DemoteVerityWindows(); return $false }
  if(-not $Element){throw "element not found: $What"}
  $deadline=(Get-Date).AddMilliseconds(6000)
  do{
    if(-not [VerityGuiInput]::IsReady($TargetPid,$TargetHwnd)){ [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $TargetHwnd) }
    try{$Element.SetFocus()}catch{}
    if([VerityGuiInput]::IsReady($TargetPid,$TargetHwnd)){return $true}
    Start-Sleep -Milliseconds 50
  }while((Get-Date) -lt $deadline)
  return $false
}

function Send-VerityText {
  param([Parameter(Mandatory=$true)][string]$Text,[uint32]$TargetPid,[long]$TargetHwnd,[Parameter(Mandatory=$true)][string]$Phase)
  return [VerityGuiInput]::SendUnicode($Text,$TargetPid,$TargetHwnd,$Phase)
}

function Send-VerityKey {
  param([Parameter(Mandatory=$true)][uint16]$VirtualKey,[uint32]$TargetPid,[long]$TargetHwnd,[Parameter(Mandatory=$true)][string]$Phase)
  return [VerityGuiInput]::SendVirtualKey($VirtualKey,$TargetPid,$TargetHwnd,$Phase)
}

function Send-VeritySelectAll {
  param([uint32]$TargetPid,[long]$TargetHwnd,[Parameter(Mandatory=$true)][string]$Phase)
  return [VerityGuiInput]::SendChord([uint16[]]@(0x11,0x41),$TargetPid,$TargetHwnd,$Phase)
}

function Invoke-VerityButton {
  param($Button,[uint32]$TargetPid,[long]$TargetHwnd,[Parameter(Mandatory=$true)][string]$Name)
  if(-not $Button){throw "button not found: $Name"}
  if(-not (Set-VerityFocus -Element $Button -TargetPid $TargetPid -TargetHwnd $TargetHwnd -What "button '$Name'")){throw "foreground not verified for button '$Name'"}
  $res=Send-VerityKey -VirtualKey 0x20 -TargetPid $TargetPid -TargetHwnd $TargetHwnd -Phase "button:$Name"
  if(-not $res.SendInputCalled){
    [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $TargetHwnd)
    if(-not (Set-VerityFocus -Element $Button -TargetPid $TargetPid -TargetHwnd $TargetHwnd -What "button '$Name' retry")){throw "foreground not verified for button '$Name' retry"}
    $res=Send-VerityKey -VirtualKey 0x20 -TargetPid $TargetPid -TargetHwnd $TargetHwnd -Phase "button:$Name:retry"
  }
  return $res
}

function Clear-VerityText {
  param($Element,[uint32]$TargetPid,[long]$TargetHwnd,[Parameter(Mandatory=$true)][string]$Phase)
  $current=Read-VerityValue $Element
  if($null -eq $current){$current=''}
  if($current.Length -eq 0){return $true}
  if(-not (Set-VerityFocus -Element $Element -TargetPid $TargetPid -TargetHwnd $TargetHwnd -What 'text field before clear')){return $false}
  $end=Send-VerityKey -VirtualKey 0x23 -TargetPid $TargetPid -TargetHwnd $TargetHwnd -Phase "${Phase}:end"
  if($end.Returned -ne $end.Requested){return $false}
  for($i=0;$i -lt $current.Length;$i++){
    $back=Send-VerityKey -VirtualKey 0x08 -TargetPid $TargetPid -TargetHwnd $TargetHwnd -Phase "${Phase}:backspace"
    if($back.Returned -ne $back.Requested){return $false}
  }
  return ((Wait-VerityValue -Element $Element -Expected '' -TimeoutMs 1500) -eq '')
}
