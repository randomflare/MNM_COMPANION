# ---------------------------------------------------------------
# MnM Companion - local helper
# Serves the dashboard at http://localhost:8765 and lets it read the
# files Monsters & Memories writes to disk (Ledger *.json + Player.log).
# Read-only access to the game folder. Nothing touches the game itself.
# Close this window to stop the companion.
# ---------------------------------------------------------------
param(
  [int]$Port = 8765,
  [switch]$NoHotkeys,
  [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'
$Here     = Split-Path -Parent $MyInvocation.MyCommand.Path
$GameBase = Join-Path $env:USERPROFILE 'AppData\LocalLow\Niche Worlds Cult\Monsters and Memories'
$Profiles = Join-Path $Here 'profiles.json'
$Page     = Join-Path $Here 'companion.html'
$CombatDir = Join-Path $Here 'CombatLogs'

$Host.UI.RawUI.WindowTitle = 'MnM Companion helper (close to stop)'
Write-Host ''
Write-Host '  MnM Companion helper' -ForegroundColor Cyan
Write-Host "  Game folder : $GameBase"
if (-not (Test-Path $GameBase)) {
  Write-Host '  (game folder not found yet - start the game and the dashboard will pick it up)' -ForegroundColor Yellow
}

# ---------- optional global hotkeys: Ctrl+Alt+1 .. Ctrl+Alt+0 ----------
# Lets you start spell timers while the game has focus. If anything here
# fails, the helper simply runs without global hotkeys.
$HotkeysOn = $false
if (-not $NoHotkeys) {
  try {
    Add-Type -ReferencedAssemblies System.Windows.Forms -TypeDefinition @'
using System;
using System.Threading;
using System.Collections.Concurrent;
using System.Runtime.InteropServices;
using System.Windows.Forms;
public class MnMHotkeys : NativeWindow {
  [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);
  public static ConcurrentQueue<int> Queue = new ConcurrentQueue<int>();
  public static string Registered = "";
  public static void Start() {
    Thread t = new Thread(Run);
    t.IsBackground = true;
    t.SetApartmentState(ApartmentState.STA);
    t.Start();
  }
  static void Run() {
    MnMHotkeys w = new MnMHotkeys();
    w.CreateHandle(new CreateParams());
    for (int i = 0; i < 10; i++) {
      uint vk = (uint)(i == 9 ? 0x30 : 0x31 + i);           // keys 1..9 then 0
      if (RegisterHotKey(w.Handle, i + 1, 0x0001 | 0x0002 | 0x4000, vk)) // Alt|Ctrl|NoRepeat
        Registered += (i + 1) + " ";
    }
    Application.Run();
  }
  protected override void WndProc(ref Message m) {
    if (m.Msg == 0x0312) Queue.Enqueue(m.WParam.ToInt32());
    base.WndProc(ref m);
  }
}
'@
    [MnMHotkeys]::Start()
    Start-Sleep -Milliseconds 400
    $HotkeysOn = $true
    Write-Host "  Hotkeys     : Ctrl+Alt+1..0 (slots registered: $([MnMHotkeys]::Registered))"
  } catch {
    Write-Host "  Hotkeys     : unavailable ($($_.Exception.Message))" -ForegroundColor Yellow
  }
}


# ---------- screen capture + Windows OCR (reads chat windows off the screen) ----------
$OcrFile  = Join-Path $Here 'ocr.json'
$OcrOn    = $false
$OcrError = ''
$Ocr = [ordered]@{ enabled = $false; interval = 400; scale = 2; regions = @() }
if (Test-Path $OcrFile) {
  try {
    $j = Get-Content $OcrFile -Raw | ConvertFrom-Json
    $Ocr.enabled  = [bool]$j.enabled
    if ($j.interval) { $Ocr.interval = [int]$j.interval }
    if ($j.scale)    { $Ocr.scale    = [double]$j.scale }
    $Ocr.regions  = @($j.regions | Where-Object { $_ })
  } catch {}
}
try {
  Add-Type -AssemblyName System.Drawing, System.Windows.Forms
  Add-Type -ReferencedAssemblies System.Drawing, System.Windows.Forms -TypeDefinition @'
using System;
using System.Drawing;
using System.Windows.Forms;
using System.Runtime.InteropServices;
public static class MnMScreen {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  // Full-screen translucent overlay: drag a box around a chat window, Esc cancels.
  public static int[] Pick() {
    Rectangle v = SystemInformation.VirtualScreen;
    Form f = new Form();
    f.FormBorderStyle = FormBorderStyle.None; f.StartPosition = FormStartPosition.Manual;
    f.Bounds = v; f.TopMost = true; f.ShowInTaskbar = false; f.Opacity = 0.35;
    f.BackColor = Color.Black; f.Cursor = Cursors.Cross; f.KeyPreview = true;
    Point start = Point.Empty; Rectangle sel = Rectangle.Empty; bool dragging = false; int[] result = null;
    Label tip = new Label(); tip.AutoSize = true; tip.ForeColor = Color.White; tip.BackColor = Color.FromArgb(40,40,40);
    tip.Font = new Font("Segoe UI", 14); tip.Text = "  Drag a box around the chat window.  Esc = cancel  "; tip.Location = new Point(40, 40);
    f.Controls.Add(tip);
    f.MouseDown += (s, e) => { dragging = true; start = e.Location; sel = new Rectangle(e.Location, Size.Empty); };
    f.MouseMove += (s, e) => { if (!dragging) return;
      sel = Rectangle.FromLTRB(Math.Min(start.X, e.X), Math.Min(start.Y, e.Y), Math.Max(start.X, e.X), Math.Max(start.Y, e.Y)); f.Invalidate(); };
    f.MouseUp += (s, e) => { dragging = false;
      if (sel.Width > 10 && sel.Height > 10) result = new int[] { sel.X + v.X, sel.Y + v.Y, sel.Width, sel.Height };
      f.Close(); };
    f.Paint += (s, e) => { if (sel.Width > 0) using (Pen p = new Pen(Color.Lime, 3)) e.Graphics.DrawRectangle(p, sel); };
    f.KeyDown += (s, e) => { if (e.KeyCode == Keys.Escape) f.Close(); };
    f.ShowDialog();
    return result;
  }
  public static Bitmap Grab(int x, int y, int w, int h, double scale) {
    Bitmap raw = new Bitmap(w, h);
    using (Graphics g = Graphics.FromImage(raw)) g.CopyFromScreen(x, y, 0, 0, new Size(w, h));
    if (scale <= 1.01) return raw;
    Bitmap big = new Bitmap((int)(w * scale), (int)(h * scale));
    using (Graphics g = Graphics.FromImage(big)) {
      g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
      g.DrawImage(raw, 0, 0, big.Width, big.Height);
    }
    raw.Dispose();
    return big;
  }
}
'@
  [void][MnMScreen]::SetProcessDPIAware()

  Add-Type -AssemblyName System.Runtime.WindowsRuntime
  $null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
  $null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Foundation, ContentType = WindowsRuntime]
  $null = [Windows.Graphics.Imaging.SoftwareBitmap, Windows.Foundation, ContentType = WindowsRuntime]
  $script:AsTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
      $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
  function Await($op, [Type]$type) {
    $t = $script:AsTask.MakeGenericMethod($type).Invoke($null, @($op))
    [void]$t.Wait(-1); return $t.Result
  }
  $script:Engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
  if (-not $script:Engine) { throw 'No OCR language installed in Windows' }
  $OcrOn = $true
  Write-Host '  Screen OCR  : ready'
} catch {
  $OcrError = $_.Exception.Message
  Write-Host "  Screen OCR  : unavailable ($OcrError)" -ForegroundColor Yellow
}


# XP bar measuring (kept separate so a problem here can't switch off the screen reader)
$BarOn = $false
if ($OcrOn) {
  try {
    Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Runtime.InteropServices;
public static class MnMBar {
  // XP bar: find the longest gold/yellow run in the box and how far it fills the dark bar behind it.
  static System.Collections.Generic.Dictionary<string, int[]> BarCache = new System.Collections.Generic.Dictionary<string, int[]>();
  // bright warm colour: the normal yellow bar and the orange/red fire bar of a hell level
  static bool IsYellow(byte b, byte g, byte r) { return r >= 150 && r - b >= 90 && r >= g; }
  static bool IsDark(byte b, byte g, byte r) { return r + g + b < 180; }
  public static double BarFill(int x, int y, int w, int h) { return BarFill(x, y, w, h, 0); }
  // mode 0: XP bar (bright warm colour, dark when empty); mode 1: target health (red, grey/dark when empty)
  static bool IsRed(byte b, byte g, byte r) { return r >= 110 && r - g >= 50 && r - b >= 50; }
  static bool IsEmptyBar(byte b, byte g, byte r) { int mx = Math.Max(r, Math.Max(g, b)), mn = Math.Min(r, Math.Min(g, b)); return mx - mn < 35 && r + g + b < 420; }
  public static double BarFill(int x, int y, int w, int h, int mode) {
    using (Bitmap bmp = new Bitmap(w, h, System.Drawing.Imaging.PixelFormat.Format24bppRgb)) {
      using (Graphics gr = Graphics.FromImage(bmp)) gr.CopyFromScreen(x, y, 0, 0, new Size(w, h));
      var data = bmp.LockBits(new Rectangle(0, 0, w, h), System.Drawing.Imaging.ImageLockMode.ReadOnly, System.Drawing.Imaging.PixelFormat.Format24bppRgb);
      int stride = data.Stride; byte[] px = new byte[stride * h];
      Marshal.Copy(data.Scan0, px, 0, px.Length); bmp.UnlockBits(data);
      string key = x + "," + y + "," + w + "," + h + "," + mode;
      int bestRow = -1, bestX0 = 0, bestX1 = 0, bestLen = 0;
      int[] rowLen = new int[h], rowX0 = new int[h], rowX1 = new int[h];
      for (int row = 0; row < h; row++) {
        int o = row * stride, s = -1, last = -1, gap = 0, runS = -1, runLast = -1, runLen = 0;
        for (int c = 0; c < w; c++) {
          int i = o + c * 3;
          bool on = mode == 1 ? IsRed(px[i], px[i + 1], px[i + 2]) : IsYellow(px[i], px[i + 1], px[i + 2]);
          if (on) { if (s < 0) s = c; last = c; gap = 0; }
          else if (s >= 0) { gap++; if (gap > 8) { int len = last - s + 1; if (len > runLen) { runLen = len; runS = s; runLast = last; } s = -1; gap = 0; } }
        }
        if (s >= 0) { int len = last - s + 1; if (len > runLen) { runLen = len; runS = s; runLast = last; } }
        rowLen[row] = runLen; rowX0[row] = runS; rowX1[row] = runLast;
        if (runLen > bestLen) { bestLen = runLen; bestRow = row; bestX0 = runS; bestX1 = runLast; }
      }
      int[] cache; BarCache.TryGetValue(key, out cache);
      if (bestLen >= 6) {
        int end = bestX1;
        for (int row = 0; row < h; row++) {          // rows of the same bar (skip the highlight edge / text rows)
          if (Math.Abs(rowLen[row] - bestLen) > 3 || Math.Abs(rowX0[row] - bestX0) > 3) continue;
          int o = row * stride, e = rowX1[row], g2 = 0;
          for (int c = rowX1[row] + 1; c < w; c++) { int i = o + c * 3; bool em = mode == 1 ? IsEmptyBar(px[i], px[i + 1], px[i + 2]) : IsDark(px[i], px[i + 1], px[i + 2]); if (em) { e = c; g2 = 0; } else { g2++; if (g2 > 4) break; } }
          if (e > end) end = e;
        }
        if (cache != null && Math.Abs(cache[0] - bestRow) <= 4 && Math.Abs(cache[1] - bestX0) <= 4 && cache[2] > end) end = cache[2];   // a full bar has no dark part: remember the widest seen
        BarCache[key] = new int[] { bestRow, bestX0, end };
        if (end <= bestX0) return -1;
        return Math.Min(1.0, (bestX1 - bestX0 + 1.0) / (end - bestX0 + 1.0));
      }
      if (cache != null) {   // just levelled: the bar's spot is all dark
        int o = cache[0] * stride, dark = 0, n = 0;
        for (int c = cache[1]; c <= cache[2] && c < w; c++) { int i = o + c * 3; n++; if (IsDark(px[i], px[i + 1], px[i + 2])) dark++; }
        if (n > 0 && dark > n * 0.8) return 0;
      }
      return -1;
    }
  }
}
'@
    $BarOn = $true
    Write-Host '  XP bar      : ready'
  } catch { Write-Host "  XP bar      : unavailable ($($_.Exception.Message))" -ForegroundColor Yellow }
}

# Party window health/mana bars (its own block: a problem here can't switch off the XP bar or the reader)
$PartyBarsOn = $false
if ($OcrOn) {
  try {
    Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Runtime.InteropServices;
public static class MnMParty {
  // Party window: every red (health) and blue (mana) bar, as "#PBAR h|m y x0 x1" lines. y is in the text
  // reader's (scaled) coordinates so the dashboard can match each bar to the name written on it.
  static bool IsBlue(byte b, byte g, byte r) { return b >= 120 && b - r >= 60 && b - g >= 40; }
  public static string[] PartyBars(int x, int y, int w, int h, double scale) {
    var res = new System.Collections.Generic.List<string>();
    using (Bitmap bmp = new Bitmap(w, h, System.Drawing.Imaging.PixelFormat.Format24bppRgb)) {
      using (Graphics gr = Graphics.FromImage(bmp)) gr.CopyFromScreen(x, y, 0, 0, new Size(w, h));
      var data = bmp.LockBits(new Rectangle(0, 0, w, h), System.Drawing.Imaging.ImageLockMode.ReadOnly, System.Drawing.Imaging.PixelFormat.Format24bppRgb);
      int stride = data.Stride; byte[] px = new byte[stride * h];
      Marshal.Copy(data.Scan0, px, 0, px.Length); bmp.UnlockBits(data);
      for (int kind = 0; kind < 2; kind++) {
        int[] x0s = new int[h], x1s = new int[h]; bool[] on = new bool[h];
        for (int row = 0; row < h; row++) {
          int o = row * stride, a = -1, z = -1, n = 0;
          for (int c = 0; c < w; c++) { int i = o + c * 3; bool hit = kind == 0 ? (px[i + 2] >= 110 && px[i + 2] - px[i + 1] >= 50 && px[i + 2] - px[i] >= 50) : IsBlue(px[i], px[i + 1], px[i + 2]); if (hit) { if (a < 0) a = c; z = c; n++; } }
          on[row] = n >= 4; x0s[row] = a; x1s[row] = z;
        }
        int r0 = -1, last = -1; var rows = new System.Collections.Generic.List<int>();
        System.Action flush = () => {
          if (r0 >= 0 && last - r0 >= 2) {
            var a0 = new System.Collections.Generic.List<int>(); var a1 = new System.Collections.Generic.List<int>();
            foreach (int k in rows) { a0.Add(x0s[k]); a1.Add(x1s[k]); }
            a0.Sort(); a1.Sort();
            int yc = (int)(((r0 + last) / 2.0) * scale);
            res.Add("#PBAR " + (kind == 0 ? "h " : "m ") + yc + " " + a0[a0.Count / 2] + " " + a1[a1.Count / 2]);
          }
          r0 = -1; last = -1; rows.Clear();
        };
        for (int row = 0; row < h; row++) {
          if (on[row]) {
            if (r0 >= 0 && (row - last > 8 || Math.Abs(x1s[row] - x1s[last]) > 8)) flush();
            if (r0 < 0) r0 = row;
            last = row; rows.Add(row);
          } else if (r0 >= 0 && row - last > 8) flush();
        }
        flush();
      }
    }
    return res.ToArray();
  }
}
'@
    $PartyBarsOn = $true
    Write-Host '  Party bars  : ready'
  } catch { Write-Host "  Party bars  : unavailable ($($_.Exception.Message))" -ForegroundColor Yellow }
}

function BitmapToPng($bmp) {
  $ms = New-Object System.IO.MemoryStream
  $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
  return $ms
}
function OcrRegion($r) {
  $bmp = [MnMScreen]::Grab([int]$r.x, [int]$r.y, [int]$r.w, [int]$r.h, [double]$Ocr.scale)
  try {
    $ms = BitmapToPng $bmp
    $ms.Position = 0
    $ras = [System.IO.WindowsRuntimeStreamExtensions]::AsRandomAccessStream($ms)
    $dec = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($ras)) ([Windows.Graphics.Imaging.BitmapDecoder])
    $sb  = Await ($dec.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
    $res = Await ($script:Engine.RecognizeAsync($sb)) ([Windows.Media.Ocr.OcrResult])
    if ([string]$r.name -match 'party|player') {
      # windows laid out in columns (name left, class + level right): send each line's position so the
      # dashboard can put each row back together
      # (a WinRT word list can't be indexed with [0] in PowerShell: take the first word by enumerating it)
      $lines = @($res.Lines | ForEach-Object { $w = $null; foreach ($x in $_.Words) { $w = $x; break }
        if ($w) { $b = $w.BoundingRect; '#L ' + [int][double]$b.Y + ' ' + [int][double]$b.X + ' ' + [int][double]$b.Height + ' ' + $_.Text } else { $_.Text } })
    } else { $lines = @($res.Lines | ForEach-Object { $_.Text }) }
    $sb.Dispose(); $ms.Dispose()
    return ,$lines
  } finally { $bmp.Dispose() }
}

# Recent OCR snapshots, newest last. The dashboard diffs them to find new chat lines.
$Snaps   = New-Object System.Collections.ArrayList
$SnapId  = 0
$LastText = @{}
$LastOcr = [DateTime]::MinValue
function OcrTick {
  if (-not ($OcrOn -and $Ocr.enabled -and $Ocr.regions.Count)) { return }
  if (([DateTime]::Now - $script:LastOcr).TotalMilliseconds -lt $Ocr.interval) { return }
  $script:LastOcr = [DateTime]::Now
  foreach ($r in $Ocr.regions) {
    if (-not $r.w -or -not $r.h) { continue }
    try {
      $lines = OcrRegion $r
      if ($BarOn -and [string]$r.name -match 'stat|xp|exp') {   # character window: also measure the XP bar
        try { $f = [MnMBar]::BarFill([int]$r.x, [int]$r.y, [int]$r.w, [int]$r.h); if ($f -ge 0) { $lines = @($lines) + ('#XPBAR ' + $f.ToString('0.0000', [Globalization.CultureInfo]::InvariantCulture)) } } catch { }
      }
      if ($PartyBarsOn -and [string]$r.name -match 'party') {   # party window: health and mana bars
        try { $lines = @($lines) + @([MnMParty]::PartyBars([int]$r.x, [int]$r.y, [int]$r.w, [int]$r.h, [double]$Ocr.scale)) } catch { }
      }
      if ($BarOn -and [string]$r.name -match 'target') {   # target window: measure its health bar
        try { $f = [MnMBar]::BarFill([int]$r.x, [int]$r.y, [int]$r.w, [int]$r.h, 1); if ($f -ge 0) { $lines = @($lines) + ('#TGTBAR ' + $f.ToString('0.0000', [Globalization.CultureInfo]::InvariantCulture)) } } catch { }
      }
      $script:SnapId++
      $sameAsLast = $false
      if ([string]$r.name -notmatch 'stat|xp|exp|target|party|player') {
        $key = ($lines -join "`n"); if ($script:LastText[[string]$r.name] -eq $key) { $sameAsLast = $true } else { $script:LastText[[string]$r.name] = $key }
      }
      if (-not $sameAsLast) {
      [void]$Snaps.Add([ordered]@{ id = $script:SnapId; region = [string]$r.name; t = [long]([DateTimeOffset]::Now.ToUnixTimeMilliseconds()); lines = @($lines) })
      while ($Snaps.Count -gt 3000) { $Snaps.RemoveAt(0) }   # ~3 minutes, so a minimised dashboard can catch up
      }
    } catch { $script:OcrError = $_.Exception.Message }
  }
}
function SaveOcr { ($Ocr | ConvertTo-Json -Depth 5) | Set-Content -Path $OcrFile -Encoding UTF8 }

# ---------- auction feeds (proxy, because hiney.fun sends no CORS header) ----------
$WebCache = @{}
function WebGet([string]$url, [int]$ttl) {
  $now = [DateTime]::UtcNow
  $c = $WebCache[$url]
  if ($c -and ($now - $c.at).TotalSeconds -lt $ttl) { return $c.body }
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $r = [System.Net.HttpWebRequest]::Create($url)
  $r.Timeout = 8000; $r.ReadWriteTimeout = 8000
  $r.UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36 MnM-Companion'
  $r.Accept = 'application/json'
  $r.AutomaticDecompression = [System.Net.DecompressionMethods]::GZip -bor [System.Net.DecompressionMethods]::Deflate
  $resp = $r.GetResponse()
  $sr = New-Object System.IO.StreamReader($resp.GetResponseStream(), [System.Text.Encoding]::UTF8)
  $body = $sr.ReadToEnd(); $sr.Close(); $resp.Close()
  $WebCache[$url] = @{ at = $now; body = $body }
  return $body
}

# ---------- helpers ----------
function Send($ctx, [int]$code, [string]$type, [byte[]]$bytes) {
  $r = $ctx.Response
  $r.StatusCode = $code
  $r.ContentType = $type
  $r.Headers.Add('Cache-Control', 'no-store')
  $r.ContentLength64 = $bytes.Length
  $r.OutputStream.Write($bytes, 0, $bytes.Length)
  $r.OutputStream.Close()
}
function SendText($ctx, [int]$code, [string]$type, [string]$text) {
  Send $ctx $code $type ([System.Text.Encoding]::UTF8.GetBytes($text))
}
function SendJson($ctx, $obj) {
  SendText $ctx 200 'application/json; charset=utf-8' ($obj | ConvertTo-Json -Depth 6 -Compress)
}
function JsonStr([string]$s) { return ($s | ConvertTo-Json -Compress) }

# Resolve a path relative to the game folder and refuse anything outside it.
function SafePath([string]$rel) {
  if (-not $rel) { return $null }
  $full = [System.IO.Path]::GetFullPath((Join-Path $GameBase $rel))
  $root = [System.IO.Path]::GetFullPath($GameBase).TrimEnd('\') + '\'
  if ($full.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) { return $full }
  return $null
}

# Read bytes [from, end) of a file the game may have open for writing.
function ReadShared([string]$full, [long]$from, [long]$max) {
  $fs = [System.IO.File]::Open($full, 'Open', 'Read', ([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
  try {
    $len = $fs.Length
    if ($from -lt 0 -or $from -gt $len) { $from = 0 }
    $count = [Math]::Min($len - $from, $max)
    $buf = New-Object byte[] $count
    $fs.Position = $from
    $read = 0
    while ($read -lt $count) {
      $n = $fs.Read($buf, $read, $count - $read)
      if ($n -le 0) { break }
      $read += $n
    }
    return @{ bytes = $buf; size = $len; from = $from; to = $from + $read }
  } finally { $fs.Close() }
}

function ListFiles {
  $files = @()
  if (Test-Path $GameBase) {
    $root = [System.IO.Path]::GetFullPath($GameBase).TrimEnd('\') + '\'
    Get-ChildItem -Path $GameBase -Recurse -File -ErrorAction SilentlyContinue |
      Where-Object { $_.Name -match '_(Character|Social)_[\d-]+\.json$' -or $_.Name -eq 'Player.log' } |
      ForEach-Object {
        $files += [ordered]@{
          path  = $_.FullName.Substring($root.Length)
          size  = $_.Length
          mtime = [long]([DateTimeOffset]$_.LastWriteTimeUtc).ToUnixTimeMilliseconds()
        }
      }
  }
  return [ordered]@{ base = $GameBase; exists = (Test-Path $GameBase); hotkeys = $HotkeysOn; ocr = $OcrOn; files = $files }
}

# ---------- server ----------
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$Port/")
try { $listener.Start() } catch {
  # Already running (e.g. started twice from the Start menu): just open the dashboard window again.
  $up = $false
  try { $null = Invoke-WebRequest "http://localhost:$Port/" -UseBasicParsing -TimeoutSec 3; $up = $true } catch {}
  if ($up) {
    if (-not $NoBrowser) { try { Start-Process 'msedge.exe' "--app=http://localhost:$Port/ --window-size=1600,1000" -ErrorAction Stop } catch { Start-Process "http://localhost:$Port/" } }
    exit 0
  }
  Add-Type -AssemblyName System.Windows.Forms
  [void][System.Windows.Forms.MessageBox]::Show("MnM Companion couldn't start: port $Port is used by another program.`n`n$($_.Exception.Message)", 'MnM Companion')
  exit 1
}
$Url = "http://localhost:$Port/"
Write-Host "  Dashboard   : $Url" -ForegroundColor Green
Write-Host ''
Write-Host '  Leave this window open while you play. Close it to stop.'

if (-not $NoBrowser) {
  # Edge's app mode gives a clean, borderless window for the second monitor.
  try { Start-Process 'msedge.exe' "--app=$Url --window-size=1600,1000" -ErrorAction Stop }
  catch { Start-Process $Url }
}

$pending = $listener.GetContextAsync()
$burst = 0
while ($listener.IsListening) {
  # Read the screen only when no requests are waiting, so the dashboard never times out.
  if ($burst -eq 0) { OcrTick }
  if (-not $pending.Wait(30)) { $burst = 0; continue }
  try { $ctx = $pending.Result } catch { break }
  $pending = $listener.GetContextAsync()
  $burst = ($burst + 1) % 25
  try {
    $req  = $ctx.Request
    $path = $req.Url.AbsolutePath
    $q    = $req.QueryString

    switch -Regex ($path) {
      '^/$|^/index\.html$|^/companion\.html$' {
        Send $ctx 200 'text/html; charset=utf-8' ([System.IO.File]::ReadAllBytes($Page)); break
      }
      '^/api/list$' { SendJson $ctx (ListFiles); break }
      '^/api/read$' {
        $full = SafePath $q['p']
        if (-not $full -or -not (Test-Path -LiteralPath $full)) { SendText $ctx 404 'text/plain' 'not found'; break }
        [long]$from = 0; [void][long]::TryParse([string]$q['from'], [ref]$from)
        [long]$max = 8MB; if ($q['max']) { [void][long]::TryParse([string]$q['max'], [ref]$max) }
        $res  = ReadShared $full $from $max
        $r = $ctx.Response
        $r.Headers.Add('X-File-Size', [string]$res.size)
        $r.Headers.Add('X-Read-From', [string]$res.from)
        $r.Headers.Add('X-Read-To',   [string]$res.to)
        Send $ctx 200 'text/plain; charset=utf-8' $res.bytes
        break
      }
      '^/api/profiles$' {
        if ($req.HttpMethod -eq 'POST') {
          $sr = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
          $body = $sr.ReadToEnd(); $sr.Close()
          $tmp = "$Profiles.tmp"
          [System.IO.File]::WriteAllText($tmp, $body, (New-Object System.Text.UTF8Encoding($false)))
          if (Test-Path $Profiles) { Copy-Item $Profiles "$Profiles.bak" -Force }
          Move-Item $tmp $Profiles -Force
          SendText $ctx 200 'application/json' '{"ok":true}'
        } else {
          if (Test-Path $Profiles) { Send $ctx 200 'application/json; charset=utf-8' ([System.IO.File]::ReadAllBytes($Profiles)) }
          else { SendText $ctx 200 'application/json' '{}' }
        }
        break
      }
      '^/api/hotkeys$' {
        $keys = @()
        if ($HotkeysOn) {
          $k = 0
          while ([MnMHotkeys]::Queue.TryDequeue([ref]$k)) { $keys += $k }
        }
        SendText $ctx 200 'application/json' ('{"enabled":' + ($HotkeysOn.ToString().ToLower()) + ',"keys":[' + ($keys -join ',') + ']}')
        break
      }
      '^/api/ocr$' {
        if ($req.HttpMethod -eq 'POST') {
          $sr = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
          $j = $sr.ReadToEnd() | ConvertFrom-Json; $sr.Close()
          $Ocr.enabled  = [bool]$j.enabled
          if ($j.interval) { $Ocr.interval = [Math]::Max(150, [int]$j.interval) }
          if ($j.scale)    { $Ocr.scale    = [Math]::Min(4, [Math]::Max(1, [double]$j.scale)) }
          $Ocr.regions  = @($j.regions | Where-Object { $_ })
          SaveOcr
        }
        SendJson $ctx ([ordered]@{ available = $OcrOn; error = $OcrError; config = $Ocr }); break
      }
      '^/api/ocr/pick$' {
        if (-not $OcrOn) { SendJson $ctx @{ ok = $false; error = 'OCR unavailable' }; break }
        $rect = [MnMScreen]::Pick()
        if ($rect) { SendJson $ctx @{ ok = $true; x = $rect[0]; y = $rect[1]; w = $rect[2]; h = $rect[3] } }
        else { SendJson $ctx @{ ok = $false } }
        break
      }
      '^/api/ocr/preview$' {
        $i = 0; [void][int]::TryParse([string]$q['i'], [ref]$i)
        if (-not $OcrOn -or $i -ge $Ocr.regions.Count) { SendText $ctx 404 'text/plain' 'no region'; break }
        $r = $Ocr.regions[$i]
        $bmp = [MnMScreen]::Grab([int]$r.x, [int]$r.y, [int]$r.w, [int]$r.h, [double]$Ocr.scale)
        $ms = BitmapToPng $bmp; $bmp.Dispose()
        Send $ctx 200 'image/png' $ms.ToArray(); $ms.Dispose(); break
      }
      '^/api/ocr/snaps$' {
        $since = 0; [void][int]::TryParse([string]$q['since'], [ref]$since)
        $first = $Snaps.Count; while ($first -gt 0 -and $Snaps[$first - 1].id -gt $since) { $first-- }
        if ($since -le 0) { $first = [Math]::Max(0, $Snaps.Count - 60) }   # first poll: just the newest, as a baseline
        $n = [Math]::Min($Snaps.Count - $first, 300)                         # catch up in chunks of 300
        $out = @(); $last = $SnapId
        if ($n -gt 0) { $out = @($Snaps.GetRange($first, $n)); if ($first + $n -lt $Snaps.Count) { $last = $out[$n - 1].id } }
        SendJson $ctx ([ordered]@{ last = $last; enabled = ($OcrOn -and $Ocr.enabled); error = $OcrError; snaps = $out }); break
      }
      '^/api/clog$' {
        # Combat log files in the mm-combat-log format (one JSON message per line), in .\CombatLogs
        $f = [string]$q['f']
        if ($f -and $f -notmatch '^[A-Za-z0-9_\-]{1,80}\.jsonl$') { SendText $ctx 400 'text/plain' 'bad name'; break }
        if (-not (Test-Path $CombatDir)) { New-Item -ItemType Directory -Path $CombatDir | Out-Null }
        if ($req.HttpMethod -eq 'POST') {
          $sr = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
          $body = $sr.ReadToEnd(); $sr.Close()
          [System.IO.File]::AppendAllText((Join-Path $CombatDir $f), $body, (New-Object System.Text.UTF8Encoding($false)))
          SendText $ctx 200 'application/json' '{"ok":true}'
        } elseif ($f) {
          $full = Join-Path $CombatDir $f
          if (Test-Path $full) {
            $ctx.Response.Headers.Add('Content-Disposition', "attachment; filename=`"$f`"")
            $fs = [System.IO.File]::Open($full, 'Open', 'Read', 'ReadWrite'); $ms = New-Object System.IO.MemoryStream; $fs.CopyTo($ms); $fs.Close()
            Send $ctx 200 'application/x-ndjson; charset=utf-8' $ms.ToArray(); $ms.Dispose()
          } else { SendText $ctx 404 'text/plain' 'not found' }
        } else {
          $list = @(Get-ChildItem -Path $CombatDir -Filter '*.jsonl' | Sort-Object LastWriteTime -Descending | Select-Object -First 200 | ForEach-Object { [ordered]@{ name = $_.Name; bytes = $_.Length; t = [long]($_.LastWriteTimeUtc - [datetime]'1970-01-01').TotalMilliseconds } })
          SendJson $ctx ([ordered]@{ dir = $CombatDir; files = $list })
        }
        break
      }
      '^/api/update$' {
        # One-click update: download the new release zip from the app's own GitHub repository, check it,
        # replace the program files (never profiles.json / ocr.json / CombatLogs), then restart.
        if ($req.HttpMethod -ne 'POST') { SendText $ctx 405 'text/plain' 'POST only'; break }
        try {
          $sr = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
          $j = $sr.ReadToEnd() | ConvertFrom-Json; $sr.Close()
          $url = [string]$j.url
          if ($url -notmatch '^https://github\.com/randomflare/mnm_companion/releases/download/[A-Za-z0-9._\-]+/[A-Za-z0-9._\-]+\.zip$') { throw 'That download is not from the MnM Companion repository.' }
          [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
          $tmp = Join-Path $env:TEMP ('mnm-update-' + [guid]::NewGuid().ToString('N'))
          New-Item -ItemType Directory -Path $tmp | Out-Null
          $zip = Join-Path $tmp 'update.zip'
          (New-Object System.Net.WebClient).DownloadFile($url, $zip)
          if ($j.sha256) {
            $h = (Get-FileHash $zip -Algorithm SHA256).Hash
            if ($h -ne ([string]$j.sha256).ToUpper()) { throw "The download is damaged (checksum mismatch). Nothing was changed." }
          }
          Expand-Archive -Path $zip -DestinationPath (Join-Path $tmp 'x') -Force
          $srv = Get-ChildItem (Join-Path $tmp 'x') -Recurse -Filter 'server.ps1' | Select-Object -First 1
          if (-not $srv) { throw 'The update has no program files in it. Nothing was changed.' }
          $appDir = $srv.DirectoryName; $pkgDir = Split-Path -Parent $appDir
          foreach ($f in Get-ChildItem $appDir -File) { if ($f.Name -notmatch '^(profiles\.json|ocr\.json)$') { Copy-Item $f.FullName -Destination $Here -Force } }
          foreach ($n in 'Install.ps1', 'Uninstall.ps1', 'README.txt') { $f = Join-Path $pkgDir $n; if (Test-Path $f) { Copy-Item $f -Destination $Here -Force } }
          Get-ChildItem $Here -File | Unblock-File -ErrorAction SilentlyContinue
          $ver = [string]$j.version
          $uk = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\MnMCompanion'
          if ($ver -and (Test-Path $uk)) { Set-ItemProperty -Path $uk -Name 'DisplayVersion' -Value $ver }
          Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
          SendText $ctx 200 'application/json' '{"ok":true}'
          # start the new helper a moment after this one has let go of the port
          $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
          $cmd = "Start-Sleep -Seconds 2; & '" + (Join-Path $Here 'server.ps1') + "' -NoBrowser"
          Start-Process $ps -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-Command', $cmd) -WindowStyle Hidden
          $listener.Stop()
        } catch {
          SendText $ctx 500 'text/plain' ([string]$_.Exception.Message)
        }
        break
      }
      '^/api/quit$' { SendText $ctx 200 'application/json' '{"ok":true}'; $listener.Stop(); break }
      '^/api/open-clog$' { if (-not (Test-Path $CombatDir)) { New-Item -ItemType Directory -Path $CombatDir | Out-Null }; Start-Process explorer.exe $CombatDir; SendText $ctx 200 'application/json' '{"ok":true}'; break }
      '^/api/web$' {
        # Only two fixed sites are allowed: hiney.fun API paths (Tilustra/main) and the mnm-db Trem feed.
        $src = [string]$q['src']; $p = [string]$q['p']
        if ($src -eq 'hiney' -and $p -match '^/api/[A-Za-z0-9/_\-]+(\?[A-Za-z0-9=&_\-%.]*)?$') { $url = 'https://hiney.fun' + $p; $ttl = 10 }
        elseif ($src -eq 'mnmdb') { $url = 'https://mnm-db.com/auctions.json'; $ttl = 300 }
        elseif ($src -eq 'drops' -and $p -match '^/api/search\?[A-Za-z0-9=&_\-]+$') { $url = 'https://mnmdrops.com' + $p; $ttl = 3600 }
        elseif ($src -eq 'wtc' -and $p -match '^/dps\?band=[a-z0-9\-]+$') { $url = 'https://worththecamp.com' + $p; $ttl = 3600 }
        else { SendText $ctx 400 'text/plain' 'bad source'; break }
        try { SendText $ctx 200 'application/json; charset=utf-8' (WebGet $url $ttl) }
        catch { SendText $ctx 502 'text/plain' ('fetch failed: ' + $_.Exception.Message) }
        break
      }
      default { SendText $ctx 404 'text/plain' 'not found' }
    }
  } catch {
    try { SendText $ctx 500 'text/plain' $_.Exception.Message } catch {}
  }
}
