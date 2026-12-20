# The game's files, before a start and after a crash: whether every file the list of checksums
# names is there with its size (the quick check), and whether samples of each (its start, middle
# and end) are what they must be (the sample check). Read into launcher.ps1 after its other parts
# (it uses that file's window, texts, steps and lists; it is not run by itself).
#
# Players crashed within seconds because a file of the game was cut short, or filled with zeros
# at its full size, after an interrupted copy or extraction; the runtime then names the cause
# ("an extracted .rpf file may be smaller than expected or contain zeros ...") but not the file.
# - The quick check runs before every start: every file the list names must be there with the
#   size the list gives it (extra files are no matter). Only sizes and names are looked at, so it
#   takes a few milliseconds. What it finds is asked about at once, before the start.
# - The sample check reads three parts of 1 MiB of each file (one where a file is that small),
#   about 240 MB (229 MiB) in all, and compares their SHA-256 with checksums\<list>.samples.txt: a file of
#   the right size that is zeros or something else there is found. It runs once on the first start
#   with a game folder newly chosen, after a session that ended with the runtime's cause of such a
#   file (or its breakpoint in the code that mounts the packages), and before the next start after
#   such a session. What it found of a file is kept with the file's size and time
#   (gameSampleSeen), so an unchanged file is not read again.
# - The full check is the one of "Verify game files" (launcher.ps1, FileCheck): it can be begun
#   from the question, runs at a low priority, can be cancelled with Stop, and ends with the files
#   it found in the same question's look.
# All of it only where the game's program is the one a list that comes with the launcher names
# (the version check of launcher-pc.ps1 knows it): another version is asked about there, not here.
# Nothing in the game's folder is ever written, renamed or deleted.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            gfTitle = 'Spieldateien sind beschädigt'
            gfIntro = 'Im Ordner des Spiels stimmen diese Dateien nicht:'
            gfCrashIntro = 'Das Spiel wurde mit einem Fehler beendet, den die Laufzeit beschädigten .rpf-Dateien zuschreibt. Die Prüfung hat diese Dateien gefunden, die nicht stimmen:'
            gfFullIntro = 'Die genaue Prüfung ({0:n0} Dateien, {1:n1} GB) hat diese Dateien gefunden, die nicht stimmen:'
            gfMissing = '{0}: fehlt'
            gfSmall = '{0}: zu klein, {1:n0} statt {2:n0} Bytes'
            gfLarge = '{0}: zu groß, {1:n0} statt {2:n0} Bytes'
            gfZeros = '{0}: Nullen gefunden, ab Byte {1:n0}'
            gfDiffers = '{0}: Inhalt weicht ab, bei Byte {1:n0}'
            gfChanged = '{0}: Inhalt weicht ab (SHA-256)'
            gfUnreadable = '{0}: nicht lesbar ({1})'
            gfMore = '… und {0} weitere'
            gfHelp = 'Was hilft: genau diese Dateien noch einmal vom Original kopieren oder entpacken, vollständig und ohne Abbruch, oder im Store „Überprüfen“ oder „Reparieren“ wählen, wo er das anbietet. Mit beschädigten Dateien stürzt das Spiel meist nach wenigen Sekunden ab.'
            gfFullNote = '„Dateien genau prüfen“ liest jede Datei ganz (etwa {0:n0} GB) und vergleicht ihre SHA-256. Das dauert eine Weile und lässt sich mit „Stopp“ abbrechen.'
            gfFull = 'Dateien genau prüfen'; gfAnyway = 'Trotzdem starten'; gfClose = 'Schließen'; gfOpen = 'Ordner des Spiels öffnen'
            gfOkTitle = 'Die Spieldateien sehen richtig aus'
            gfOkCrash = 'Das Spiel wurde mit einem Fehler beendet, den die Laufzeit beschädigten .rpf-Dateien zuschreibt, etwa nach einem abgebrochenen Kopieren oder Entpacken. Die schnelle Prüfung (jede Datei da, mit ihrer Größe) und die Stichproben (Anfang, Mitte und Ende jeder Datei) haben nichts gefunden.{0}Eine beschädigte Stelle dazwischen findet nur die genaue Prüfung: Sie liest jede Datei ganz (etwa {1:n0} GB) und vergleicht ihre SHA-256.'
            gfOkCrashQuick = 'Das Spiel wurde mit einem Fehler beendet, den die Laufzeit beschädigten .rpf-Dateien zuschreibt, etwa nach einem abgebrochenen Kopieren oder Entpacken. Die schnelle Prüfung (jede Datei da, mit ihrer Größe) hat nichts gefunden; Stichproben gibt es für diese Version nicht.{0}Eine Datei der richtigen Größe mit falschem Inhalt findet nur die genaue Prüfung: Sie liest jede Datei ganz (etwa {1:n0} GB) und vergleicht ihre SHA-256.'
            gfFullOkTitle = 'Alle Spieldateien stimmen'
            gfFullOk = 'Die genaue Prüfung hat jede der {0:n0} Dateien ({1:n1} GB) ganz gelesen: Alle stimmen mit der Liste „{2}“ überein.{3}Stürzt das Spiel trotzdem ab, liegt es nicht an seinen Dateien. „Logs packen“ im Tab VERLAUF sammelt, was für eine Meldung gebraucht wird.'
            stepSamples = 'Stichproben der Spieldateien prüfen'
            gfSamplesOk = 'Stichproben der Spieldateien: {0:n0} Dateien stimmen ({1:n0} MB gelesen, {2:n1} s).'
            gfSaidBad = '✗ Spieldateien beschädigt: {0}'
            gfNotStarted = 'Nicht gestartet: Spieldateien sind beschädigt.'
            gfAnywaySaid = 'Gestartet, obwohl Spieldateien beschädigt sind.'
            gfCrashSaid = 'Die Laufzeit nennt beschädigte .rpf-Dateien als Ursache: Die Spieldateien werden geprüft.'
            gfBusy = 'Gerade läuft schon ein Schritt; die genaue Prüfung danach noch einmal starten.'
            hFilesBad = 'Spieldateien beschädigt: {1}'
        }
        en = @{
            gfTitle = 'Game files are damaged'
            gfIntro = 'In the game''s folder these files are not right:'
            gfCrashIntro = 'The game ended with a fault the runtime puts down to damaged .rpf files. The check found these files that are not right:'
            gfFullIntro = 'The full check ({0:n0} files, {1:n1} GB) found these files that are not right:'
            gfMissing = '{0}: missing'
            gfSmall = '{0}: too small, {1:n0} instead of {2:n0} bytes'
            gfLarge = '{0}: too large, {1:n0} instead of {2:n0} bytes'
            gfZeros = '{0}: zeros found, from byte {1:n0} on'
            gfDiffers = '{0}: content differs, at byte {1:n0}'
            gfChanged = '{0}: content differs (SHA-256)'
            gfUnreadable = '{0}: cannot be read ({1})'
            gfMore = '… and {0} more'
            gfHelp = 'What helps: copy or extract exactly these files again from the original, completely and without interruption, or choose "Verify" or "Repair" in the store where it offers that. With damaged files the game mostly crashes within seconds.'
            gfFullNote = '"Check files fully" reads every file whole (about {0:n0} GB) and compares its SHA-256. That takes a while and can be cancelled with "Stop".'
            gfFull = 'Check files fully'; gfAnyway = 'Start anyway'; gfClose = 'Close'; gfOpen = 'Open the game''s folder'
            gfOkTitle = 'The game files look right'
            gfOkCrash = 'The game ended with a fault the runtime puts down to damaged .rpf files, as after an interrupted copy or extraction. The quick check (every file there, with its size) and the samples (the start, middle and end of each file) found nothing wrong.{0}A damaged spot in between is found only by the full check: it reads every file whole (about {1:n0} GB) and compares its SHA-256.'
            gfOkCrashQuick = 'The game ended with a fault the runtime puts down to damaged .rpf files, as after an interrupted copy or extraction. The quick check (every file there, with its size) found nothing wrong; there are no samples for this version.{0}A file of the right size with the wrong content is found only by the full check: it reads every file whole (about {1:n0} GB) and compares its SHA-256.'
            gfFullOkTitle = 'All game files match'
            gfFullOk = 'The full check read each of the {0:n0} files ({1:n1} GB) whole: all of them match the list "{2}".{3}If the game still crashes, its files are not the cause. "Pack the logs" on the HISTORY tab gathers what a report needs.'
            stepSamples = 'Checking samples of the game files'
            gfSamplesOk = 'Samples of the game files: {0:n0} files are right ({1:n0} MB read, {2:n1} s).'
            gfSaidBad = '✗ Game files damaged: {0}'
            gfNotStarted = 'Not started: game files are damaged.'
            gfAnywaySaid = 'Started although game files are damaged.'
            gfCrashSaid = 'The runtime names damaged .rpf files as the cause: the game files are checked.'
            gfBusy = 'A step is running already; start the full check again after it.'
            hFilesBad = 'Game files damaged: {1}'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

$script:gameFilesOn = $true
# (For this window: the game folder whose samples were checked for the start under way, so that
# the start that follows the check does not check them again.)
$script:gameFilesPassed = ''
# (The game folder "Start anyway" was the answer for, for the start under way only: Start-Play
# clears it with each start.)
$script:gameFilesAnyway = ''
$script:gameFilesShow = $null
# What the runtime says of a session that ended on such a file: Palmline's crash classifier
# (crates/palmline-loader/src/hooks.rs, KNOWN_ENDS: "known cause: an extracted .rpf file may be
# smaller than expected or contain zeros at its expected size after an interrupted copy or
# extraction", and "the title could not mount its packages"), and its breakpoint 0x80000003 at
# the places of 1.0.2.1 those causes are known by (+0x1ce6e13 and +0x29defb1 where a package is
# read, +0x2237178 and +0x2237320 where the packages are mounted), as "palmline: unhandled
# exception 0x80000003 at <the title's image>+0x...". And Palmline's DirectStorage reader, where a
# file it reads does not come out right (a WARN: "the game's files may be damaged; let the
# launcher check them", with the file's name).
$script:gameFilesPattern = 'the\s+game''s\s+files\s+may\s+be\s+damaged|an\s+extracted\s+\.rpf\s+file\s+may\s+be\s+smaller\s+than\s+expected|could\s+not\s+mount\s+its\s+packages|unhandled\s+exception\s+0x80000003\s+at\s+\S+\+0x(?:1ce6e13|29defb1|2237178|2237320)\b'
function Test-GameFilesLine([string]$line) { [regex]::IsMatch($line, $script:gameFilesPattern, [Text.RegularExpressions.RegexOptions]'IgnoreCase, CultureInvariant') }
function Test-GameFilesLines($lines) { foreach ($l in @($lines)) { if ($null -ne $l -and (Test-GameFilesLine "$l")) { return $true } }; $false }

# ---- The list of the game's program ----
# The list that comes with the launcher (checksums\*.txt, not the lists of samples) whose
# executable is the game's program chosen, by its name, size and SHA-256 (the version check's,
# launcher-pc.ps1 Test-GameBuild, which keeps the SHA-256 with the file's size and time): the
# list, the game's folder, its list of samples beside it, and its program. $null where no list
# names that program (another version: the version check asks about it) or it cannot be read.
function Get-GameFilesList {
    $exe = "$($config.exe)".Trim()
    if (-not $exe -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) { return $null }
    $folder = Join-Path $PSScriptRoot 'checksums'
    $name = [IO.Path]::GetFileName($exe)
    $size = try { (Get-Item -LiteralPath $exe).Length } catch { return $null }
    $fits = @(foreach ($f in @(Get-ChildItem -LiteralPath $folder -Filter '*.txt' -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*.samples.txt' } | Sort-Object Name)) {
            $l = try { Read-List $f.FullName } catch { $null }
            if ($l -and $l.files.Count -and $l.files[$name] -and [long]$l.files[$name][1] -eq $size) { $l.file = $f.FullName; $l }
        })
    if (-not $fits.Count) { return $null }
    $known = @(foreach ($l in $fits) { @{ name = $name; sha = "$($l.files[$name][0])".ToLowerInvariant(); size = $size; version = $l.title } })
    $r = try { Test-GameBuild $exe $known } catch { $null }
    if (-not $r -or -not $r.ok) { return $null }
    $seen = "$($config.gameBuildSeen)"
    $sha = if ($seen.StartsWith("$($r.id)|")) { $seen.Substring($r.id.Length + 1).ToLowerInvariant() } else { '' }
    $list = @($fits | Where-Object { "$($_.files[$name][0])".ToLowerInvariant() -eq $sha }) | Select-Object -First 1
    if (-not $list) { return $null }
    @{ list = $list; game = (Split-Path -LiteralPath $exe); exe = $exe; samples = [IO.Path]::ChangeExtension($list.file, '.samples.txt') }
}
# The bytes of every file the list names, for what the full check reads.
function Get-GameFilesBytes($list) { $n = 0.0; foreach ($v in $list.files.Values) { $n += [double]$v[1] }; $n }

# ---- The quick check ----
# Every file the list names, in `$game`: there, and with the size the list gives it. What is not:
# `path` (as the list writes it), `what` (missing, small, large), `found` and `want`, by path.
function Get-GameFilesQuick($game, $list) {
    $bad = New-Object Collections.ArrayList
    foreach ($path in @($list.files.Keys | Sort-Object)) {
        $want = [long]$list.files[$path][1]
        $f = New-Object IO.FileInfo (Join-Path $game ("$path" -replace '/', '\'))
        if (-not $f.Exists) { [void]$bad.Add(@{ path = "$path"; what = 'missing'; want = $want }) }
        elseif ($f.Length -ne $want) { [void]$bad.Add(@{ path = "$path"; what = $(if ($f.Length -lt $want) { 'small' } else { 'large' }); found = [long]$f.Length; want = $want }) }
    }
    $bad.ToArray()
}

# ---- The sample check ----
# A list of samples ("# VIctory launcher samples 1", beside the list of checksums it belongs to,
# as <list>.samples.txt): lines of `<sha256> <offset> <length> <path>`, each that many bytes of a
# file the list names, read from that offset; lines that begin with # are said of the list. Read
# into `files` (by path: its samples, each `at`, `len`, `sha`); $null where there is none, or none
# in it.
function Read-GameSamples($file) {
    if (-not $file -or -not (Test-Path -LiteralPath $file -PathType Leaf)) { return $null }
    $s = @{ title = ''; file = $file; files = @{}; count = 0; bytes = 0L }
    foreach ($line in [IO.File]::ReadAllLines($file)) {
        if ($line.StartsWith('#')) { if ($line -match '^# title: (.+)$') { $s.title = $matches[1].Trim() }; continue }
        $p = $line.Split(' ', 4)
        if ($p.Count -ne 4) { continue }
        $at = 0L; $len = 0
        if ($p[0] -notmatch '^[0-9a-fA-F]{64}$' -or -not [long]::TryParse($p[1], [ref]$at) -or -not [int]::TryParse($p[2], [ref]$len) -or $at -lt 0 -or $len -le 0) { continue }
        if (-not $s.files.ContainsKey($p[3])) { $s.files[$p[3]] = New-Object Collections.ArrayList }
        [void]$s.files[$p[3]].Add(@{ at = $at; len = $len; sha = $p[0].ToLowerInvariant() })
        $s.count++; $s.bytes += $len
    }
    if (-not $s.count) { return $null }
    $s
}
# What is to be read for the sample check of `$l` (Get-GameFilesList) with `$samples`: each file
# the list names that is there with its size (not one of `$skip`, which the quick check found),
# and that was not read before as it is now. A file read before as it is now (the same size and
# time, gameSampleSeen, kept for this folder and this list of samples) keeps what was found of it.
# `files`, `ats`, `lens`, `shas` and `of` (the file's path) of each sample to read; `known`: what
# is known of the others; `seen`: the files' ids; `key`: the folder and list it was kept for.
function Get-GameSamplesPlan($l, $samples, $skip = @()) {
    $key = "$($l.game)|$([IO.Path]::GetFileName($samples.file))"
    $kept = @{}
    if ("$($config.gameSampleDir)" -eq $key) { foreach ($e in @($config.gameSampleSeen)) { $p = "$e".Split('|', 4); if ($p.Count -eq 4) { $kept[$p[0]] = $p } } }
    $plan = @{ key = $key; files = New-Object Collections.Generic.List[string]; ats = New-Object Collections.Generic.List[long]; lens = New-Object Collections.Generic.List[int]; shas = New-Object Collections.Generic.List[string]; of = New-Object Collections.Generic.List[string]; known = @{}; seen = @{}; read = 0; bytes = 0L }
    $not = @{}; foreach ($b in @($skip)) { if ($b) { $not["$($b.path)"] = $true } }
    foreach ($path in @($samples.files.Keys | Sort-Object)) {
        if (-not $l.list.files.ContainsKey($path) -or $not[$path]) { continue }
        $full = Join-Path $l.game ("$path" -replace '/', '\')
        $f = New-Object IO.FileInfo $full
        if (-not $f.Exists -or $f.Length -ne [long]$l.list.files[$path][1]) { continue }
        $id = "$($f.Length)|$($f.LastWriteTimeUtc.Ticks)"
        $plan.seen[$path] = $id
        $was = $kept[$path]
        if ($was -and "$($was[1])|$($was[2])" -eq $id) { $plan.known[$path] = "$($was[3])"; continue }
        $plan.read++
        foreach ($one in @($samples.files[$path])) {
            if ($one.at + $one.len -gt $f.Length) { continue }
            $plan.files.Add($full); $plan.ats.Add([long]$one.at); $plan.lens.Add([int]$one.len); $plan.shas.Add("$($one.sha)"); $plan.of.Add("$path"); $plan.bytes += $one.len
        }
    }
    $plan
}
# The samples read on threads of their own (the window's timer looks at how far they are), at a
# priority under the window's.
$script:gameFilesTypeText = @'
using System;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Threading;

namespace VIctoryLauncher
{
    public class SampleRead
    {
        public string[] Files = new string[0];
        public long[] Ats = new long[0];
        public int[] Lengths = new int[0];
        public string[] Expected = new string[0];
        // Of each sample: "ok", "zeros:<offset>" (zeros from there to the sample's end, or all of
        // it), "short:<offset>" (the file ends there), "differs:<offset>" or "error:<message>".
        public string[] Results = new string[0];
        public long Total, Done;
        public volatile bool Stop, Finished;
        public string Failed;
        int next = -1, running;

        public void Start(string[] files, long[] ats, int[] lengths, string[] expected, int threads)
        {
            Files = files; Ats = ats; Lengths = lengths; Expected = expected;
            Results = new string[files.Length];
            for (int i = 0; i < lengths.Length; i++) Total += lengths[i];
            if (files.Length == 0) { Finished = true; return; }
            running = Math.Max(1, Math.Min(threads, files.Length));
            for (int t = running; t > 0; t--)
            {
                Thread worker = new Thread(Work);
                worker.IsBackground = true;
                worker.Priority = ThreadPriority.BelowNormal;
                worker.Start();
            }
        }

        void Work()
        {
            int most = 1;
            foreach (int n in Lengths) most = Math.Max(most, n);
            byte[] piece = new byte[most];
            for (;;)
            {
                int i = Interlocked.Increment(ref next);
                if (i >= Files.Length || Stop) break;
                try { Results[i] = One(i, piece); }
                catch (Exception e) { Results[i] = "error:" + e.Message.Replace('\r', ' ').Replace('\n', ' ').Replace('|', '/'); }
                Interlocked.Add(ref Done, Lengths[i]);
            }
            if (Interlocked.Decrement(ref running) == 0) Finished = true;
        }

        string One(int i, byte[] piece)
        {
            int want = Lengths[i], got = 0;
            using (FileStream f = new FileStream(Files[i], FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete, 1 << 16))
            {
                f.Seek(Ats[i], SeekOrigin.Begin);
                while (got < want)
                {
                    int n = f.Read(piece, got, want - got);
                    if (n <= 0) break;
                    got += n;
                }
            }
            string sha;
            using (SHA256 h = new SHA256Cng())
            {
                byte[] d = h.ComputeHash(piece, 0, got);
                StringBuilder hex = new StringBuilder(64);
                foreach (byte b in d) hex.Append(b.ToString("x2"));
                sha = hex.ToString();
            }
            if (got == want && string.Equals(sha, Expected[i], StringComparison.OrdinalIgnoreCase)) return "ok";
            // (Zeros at the end of what was read: from where they begin, where all of it is zeros
            // or at least 64 KiB of its end are.)
            int z = got;
            while (z > 0 && piece[z - 1] == 0) z--;
            if (got > 0 && (z == 0 || got - z >= 65536)) return "zeros:" + (Ats[i] + z);
            if (got < want) return "short:" + (Ats[i] + got);
            return "differs:" + Ats[i];
        }
    }
}
'@
function Add-GameFilesType { if (-not ('VIctoryLauncher.SampleRead' -as [type])) { Add-Type -TypeDefinition $script:gameFilesTypeText } }
function Start-GameSamples($plan) {
    Add-GameFilesType
    $r = New-Object VIctoryLauncher.SampleRead
    $r.Start([string[]]$plan.files.ToArray(), [long[]]$plan.ats.ToArray(), [int[]]$plan.lens.ToArray(), [string[]]$plan.shas.ToArray(), 4)
    $r
}
# What the sample check found (`$read`: the SampleRead, $null where nothing was read): each file
# whose samples are not right, as the quick check says them (`what` zeros, differs, unreadable;
# `at`, `err`), by path; and what was found of each file kept (gameSampleSeen), unless the check
# was stopped. `bad`, `files` (how many were looked at), `bytes` read.
function Get-GameSamplesResult($plan, $read) {
    $found = @{}
    foreach ($k in $plan.known.Keys) { $found[$k] = $plan.known[$k] }
    $stopped = $read -and $read.Stop
    if ($read) {
        $mine = @{}
        for ($i = 0; $i -lt $plan.of.Count; $i++) {
            $path = $plan.of[$i]; $res = "$($read.Results[$i])"
            if (-not $res) { $res = 'error:not read' }
            if (-not $mine.ContainsKey($path)) { $mine[$path] = 'ok' }
            if ($res -ne 'ok' -and $mine[$path] -eq 'ok') { $mine[$path] = $res }
        }
        foreach ($k in $mine.Keys) { $found[$k] = $mine[$k] }
    }
    $bad = New-Object Collections.ArrayList
    foreach ($path in @($found.Keys | Sort-Object)) {
        $res = "$($found[$path])"
        if ($res -eq 'ok') { continue }
        $kind, $rest = $res.Split(':', 2)
        $at = 0L; [void][long]::TryParse("$rest", [ref]$at)
        switch ($kind) {
            'zeros' { [void]$bad.Add(@{ path = $path; what = 'zeros'; at = $at }) }
            'error' { [void]$bad.Add(@{ path = $path; what = 'unreadable'; err = "$rest" }) }
            default { [void]$bad.Add(@{ path = $path; what = 'differs'; at = $at }) }
        }
    }
    if (-not $stopped) {
        $config.gameSampleDir = $plan.key
        $config.gameSampleSeen = @(foreach ($path in @($found.Keys | Sort-Object)) { if ($plan.seen[$path]) { "$path|$($plan.seen[$path])|$($found[$path])" } })
    }
    @{ bad = $bad.ToArray(); files = $found.Count; bytes = $plan.bytes; stopped = [bool]$stopped }
}
# The sample check of `$plan` done here and waited for (for -Poke and what has nothing to read).
function Invoke-GameSamplesNow($plan) {
    if (-not $plan.files.Count) { return (Get-GameSamplesResult $plan $null) }
    $r = Start-GameSamples $plan
    while (-not $r.Finished) { Start-Sleep -Milliseconds 20 }
    Get-GameSamplesResult $plan $r
}

# ---- What is said of it ----
function Get-GameFilesLine($b) {
    $path = "$($b.path)" -replace '/', '\'
    switch ("$($b.what)") {
        'missing' { T 'gfMissing' @($path) }
        'small' { T 'gfSmall' @($path, [long]$b.found, [long]$b.want) }
        'large' { T 'gfLarge' @($path, [long]$b.found, [long]$b.want) }
        'zeros' { T 'gfZeros' @($path, [long]$b.at) }
        'differs' { T 'gfDiffers' @($path, [long]$b.at) }
        'changed' { T 'gfChanged' @($path) }
        default { T 'gfUnreadable' @($path, "$($b.err)") }
    }
}
# The files in the question: each in a line of its own, the first twelve.
function Get-GameFilesList12($bad) {
    $bad = @(@($bad) | Where-Object { $null -ne $_ })
    $lines = @($bad | Select-Object -First 12 | ForEach-Object { "•  $(Get-GameFilesLine $_)" })
    if ($bad.Count -gt 12) { $lines += "    $(T 'gfMore' @($bad.Count - 12))" }
    $lines -join "`n"
}
# The question of the files found (`$kind`: start, before a start; crash, after a session that
# ended on such a file; full, at the end of the full check) or of none found (`$bad` empty: after
# such a session, or at the end of the full check). `$facts`: `gb` (what the full check reads),
# `sampled` (whether the samples were looked at), `files`, `bytes` and `list` of a full check.
# What comes back: full (check fully), anyway (start anyway), open (the game's folder), or no.
function Show-GameFilesAsk($kind, $bad, $facts, [string]$shot = '') {
    $bad = @(@($bad) | Where-Object { $null -ne $_ })
    $gb = [math]::Max(1, [math]::Round([double]$facts.gb))
    if ($kind -eq 'full') {
        if ($bad.Count) { $answer = Show-Ask (T 'gfTitle') "$(T 'gfFullIntro' @([int]$facts.files, ([double]$facts.bytes / 1GB)))`n`n$(Get-GameFilesList12 $bad)`n`n$(T 'gfHelp')" (T 'gfOpen') (T 'gfClose') $shot; return $(if ($answer -eq $true) { 'open' } else { 'no' }) }
        $null = Show-Ask (T 'gfFullOkTitle') (T 'gfFullOk' @([int]$facts.files, ([double]$facts.bytes / 1GB), "$($facts.list)", "`n`n")) (T 'gfClose') '' $shot
        return 'no'
    }
    if (-not $bad.Count) {
        $answer = Show-Ask (T 'gfOkTitle') (T $(if ($facts.sampled) { 'gfOkCrash' } else { 'gfOkCrashQuick' }) @("`n`n", $gb)) (T 'gfFull') (T 'gfClose') $shot
        return $(if ($answer -eq $true) { 'full' } else { 'no' })
    }
    $intro = T $(if ($kind -eq 'crash') { 'gfCrashIntro' } else { 'gfIntro' })
    $text = "$intro`n`n$(Get-GameFilesList12 $bad)`n`n$(T 'gfHelp')`n`n$(T 'gfFullNote' @($gb))"
    $answer = if ($kind -eq 'start') { Show-Ask (T 'gfTitle') $text (T 'gfFull') (T 'askNo') $shot (T 'gfAnyway') } else { Show-Ask (T 'gfTitle') $text (T 'gfFull') (T 'gfClose') $shot }
    if ($answer -eq $true) { 'full' } elseif ("$answer" -eq 'other') { 'anyway' } else { 'no' }
}
# The files found, said in the lines and kept in the history (their names, the first twelve).
function Write-GameFilesBad($bad) {
    $bad = @(@($bad) | Where-Object { $null -ne $_ })
    if (-not $bad.Count) { return }
    $names = (@($bad | Select-Object -First 12 | ForEach-Object { "$($_.path)" }) -join ', ') + $(if ($bad.Count -gt 12) { ' ' + (T 'gfMore' @($bad.Count - 12)) })
    Say (T 'gfSaidBad' @($names))
    foreach ($b in $bad | Select-Object -First 12) { Say "   $(Get-GameFilesLine $b)" }
    try { Add-History 'check' 'hFilesBad' @($bad.Count, $names) } catch { }
}
# The full check, begun from the question: the step of "Verify game files", with its question at
# its end (`popup`). Not while another step runs.
function Start-GameFilesFull($from) {
    if ($script:step -or $script:queue.Count) { Say (T 'gfBusy'); return }
    Add-Step 'verify'
    $q = @($script:queue.ToArray())
    if ($q.Count) { $q[-1].popup = "$from" }
}
# A question that waits for the window's timer to be done with the step it came of, asked as
# soon as it is (a question asked within the timer's look would be asked twice).
function Request-GameFilesAsk($show) {
    $script:gameFilesShow = $show
    if ($Shot -or -not $window) { return }
    [void]$window.Dispatcher.BeginInvoke([Action] { Show-GameFilesPending }, [Windows.Threading.DispatcherPriority]::Background)
}
function Show-GameFilesPending {
    $s = $script:gameFilesShow; $script:gameFilesShow = $null
    if (-not $s) { return }
    $answer = Show-GameFilesAsk $s.kind $s.bad $s.facts
    switch ($answer) {
        'full' { Start-GameFilesFull $s.kind }
        'open' { try { Start-Process -FilePath (Join-Path $env:WINDIR 'explorer.exe') -ArgumentList (Get-Argument "$($s.facts.game)") } catch { } }
        'anyway' { Say (T 'gfAnywaySaid'); $script:gameFilesAnyway = "$($s.facts.game)"; Start-Title }
        default { if ($s.kind -eq 'start') { Say (T 'gfNotStarted') } }
    }
}

# ---- Before a start ----
# Start-Title (and Start-Play, before a preparation, with -Quick): the quick check, and asked
# about at once where it finds something; then, where it is due, the sample check as a step of
# its own, after which the start goes on by itself (or its files are asked about). $true: go on.
function Confirm-GameFiles([switch]$Quick) {
    $l = Get-GameFilesList
    if (-not $l) { return $true }
    # ("Start anyway" was the answer for this start already: before its preparation, or to the
    # question at the end of its sample check.)
    if ("$($script:gameFilesAnyway)" -eq $l.game) { if (-not $Quick) { $script:gameFilesAnyway = '' }; return $true }
    # (A MicrosoftGame.config that is not there was asked about before, on its own, and "Start
    # anyway" was said for it: launcher.ps1, Confirm-GameConfig.)
    $bad = @(Get-GameFilesQuick $l.game $l.list | Where-Object { -not ($_.what -eq 'missing' -and "$($_.path)" -ieq 'MicrosoftGame.config') })
    $facts = @{ gb = (Get-GameFilesBytes $l.list) / 1GB; game = $l.game; sampled = $false }
    if ($bad.Count) {
        Write-GameFilesBad $bad
        switch (Show-GameFilesAsk 'start' $bad $facts) {
            'anyway' { Say (T 'gfAnywaySaid'); $script:gameFilesAnyway = $(if ($Quick) { $l.game } else { '' }); return $true }
            'full' { Start-GameFilesFull 'start'; return $false }
            default { Say (T 'gfNotStarted'); return $false }
        }
    }
    if ($Quick -or $Start -or "$($script:gameFilesPassed)" -eq $l.game) { return $true }
    $samples = Read-GameSamples $l.samples
    if (-not $samples) { return $true }
    $key = "$($l.game)|$([IO.Path]::GetFileName($samples.file))"
    # (Due once for a game folder newly chosen, and after a session that ended on such a file.)
    if ("$($config.gameSampled)" -eq $key -and "$($config.gameFilesCrash)" -ne $l.game) { return $true }
    $plan = Get-GameSamplesPlan $l $samples
    if (-not $plan.files.Count) {
        $r = Get-GameSamplesResult $plan $null
        return (Complete-GameSamplesFor $r $l $samples 'start' $true)
    }
    $script:queue.Enqueue(@{ kind = 'check'; title = T 'stepSamples'; game = $l.game; samples = $plan; mode = 'start'; files = $l; sampleList = $samples })
    $false
}
# The sample check's step is over (launcher.ps1, Complete-Check): what it found, and then the
# start goes on, or its question.
function Complete-GameSamples($s) {
    if ($s.check.Failed) { Say (T 'chkFailed' @($s.check.Failed)); return }
    $r = Get-GameSamplesResult $s.samples $s.check
    $null = Complete-GameSamplesFor $r $s.files $s.sampleList $s.mode $false ((Get-Date) - $s.began).TotalSeconds
}
# What a sample check found, said, kept and acted on. `$now`: in the start itself (nothing read),
# where $true comes back for a start that goes on; else the start is begun anew, after this look
# of the timer.
function Complete-GameSamplesFor($r, $l, $samples, $mode, [bool]$now, $seconds = 0) {
    $facts = @{ gb = (Get-GameFilesBytes $l.list) / 1GB; game = $l.game; sampled = $true }
    if (-not $r.stopped) { $config.gameSampled = "$($l.game)|$([IO.Path]::GetFileName($samples.file))" }
    Save-Config
    if (@($r.bad).Count) { Write-GameFilesBad $r.bad }
    elseif (-not $r.stopped) { Say (T 'gfSamplesOk' @([int]$r.files, ([double]$r.bytes / 1MB), [double]$seconds)) }
    if ($mode -eq 'crash') { Request-GameFilesAsk @{ kind = 'crash'; bad = @($r.bad); facts = $facts }; return $false }
    if (@($r.bad).Count) {
        if ($now) {
            switch (Show-GameFilesAsk 'start' $r.bad $facts) {
                'anyway' { Say (T 'gfAnywaySaid'); $script:gameFilesPassed = $l.game; return $true }
                'full' { Start-GameFilesFull 'start'; return $false }
                default { Say (T 'gfNotStarted'); return $false }
            }
        }
        Request-GameFilesAsk @{ kind = 'start'; bad = @($r.bad); facts = $facts }
        return $false
    }
    $script:gameFilesPassed = $l.game
    if ($now) { return $true }
    if ($window -and -not $Shot) { [void]$window.Dispatcher.BeginInvoke([Action] { Start-Title }, [Windows.Threading.DispatcherPriority]::Background) }
    $false
}

# ---- After a session ----
# Complete-Session: a session whose lines (or what the runtime wrote of its crash) say such a file
# is kept for the next start (gameFilesCrash), and the files are checked at once: the quick
# check, then the samples as a step; its question is asked when it is done, with the files found,
# or that the files look right and the full check. A session without it clears that again.
function Invoke-GameFilesAfterSession($x, $lines, $crash) {
    $hint = [bool]$x.filesHint -or (Test-GameFilesLines (@($lines) + @(if ($crash) { @($crash.lines) })))
    # (A session that played without it: its files were good enough for that.)
    if (-not $hint) { if ("$($config.gameFilesCrash)" -and $null -ne $x.firstAt) { $config.gameFilesCrash = '' }; return }
    $l = Get-GameFilesList
    $config.gameFilesCrash = $(if ($l) { $l.game } else { "$(Get-Game)" })
    $script:gameFilesPassed = ''
    if (-not $l) { return }
    # (Not as the window closes, nor for a start from the command line, whose window closes now.)
    if (-not $timer.IsEnabled -or $Start) { return }
    Say (T 'gfCrashSaid')
    $bad = @(Get-GameFilesQuick $l.game $l.list)
    $samples = Read-GameSamples $l.samples
    $facts = @{ gb = (Get-GameFilesBytes $l.list) / 1GB; game = $l.game; sampled = [bool]$samples }
    if ($bad.Count -or -not $samples) {
        if ($bad.Count) { Write-GameFilesBad $bad }
        Request-GameFilesAsk @{ kind = 'crash'; bad = $bad; facts = $facts }
        return
    }
    $plan = Get-GameSamplesPlan $l $samples
    if (-not $plan.files.Count) { $null = Complete-GameSamplesFor (Get-GameSamplesResult $plan $null) $l $samples 'crash' $false; return }
    $script:queue.Enqueue(@{ kind = 'check'; title = T 'stepSamples'; game = $l.game; samples = $plan; mode = 'crash'; files = $l; sampleList = $samples })
}

# ---- For whoever changes it ----
# -Poke gamefiles=look: what the checks find of the game chosen, said (printed); with -Shot,
# gamefiles=ask: the question a start would ask (the quick check's files, else the samples'),
# gamefiles=crash: the one after a session that ended on such a file, gamefiles=full: the one at
# the end of the full check (each run here and waited for), rendered to -ShotOut. Nothing in the
# game's folder is written.
function Invoke-GameFilesPoke($value) {
    $l = Get-GameFilesList
    if (-not $l) { 'gamefiles: no list names the game''s program'; if ($Shot) { exit 3 }; return }
    $bad = @(Get-GameFilesQuick $l.game $l.list)
    $samples = Read-GameSamples $l.samples
    $facts = @{ gb = (Get-GameFilesBytes $l.list) / 1GB; game = $l.game; sampled = [bool]$samples }
    $sampleBad = $null
    $sampleRun = { if ($samples -and $null -eq $sampleBad) { $p = Get-GameSamplesPlan $l $samples $bad; $script:gfPokeResult = Invoke-GameSamplesNow $p; $script:gfPokeResult.bad } }
    switch ("$value") {
        'look' {
            $sw = [Diagnostics.Stopwatch]::StartNew(); $null = @(Get-GameFilesQuick $l.game $l.list); $ms = $sw.Elapsed.TotalMilliseconds
            "gamefiles: list=$($l.list.title) files=$($l.list.files.Count) quick=$($bad.Count) ($([math]::Round($ms, 1)) ms) $(@($bad | ForEach-Object { "$($_.path):$($_.what)" }) -join ' ')"
            if ($samples) {
                $sw = [Diagnostics.Stopwatch]::StartNew(); $sampleBad = @(& $sampleRun)
                "gamefiles: samples=$($samples.count) read=$([math]::Round($script:gfPokeResult.bytes / 1MB, 1)) MB in $([math]::Round($sw.Elapsed.TotalSeconds, 2)) s bad=$($sampleBad.Count) $(@($sampleBad | ForEach-Object { "$($_.path):$($_.what)@$($_.at)" }) -join ' ')"
            } else { 'gamefiles: samples=none' }
        }
        'ask' {
            if ($bad.Count) { $null = Show-GameFilesAsk 'start' $bad $facts $ShotOut; exit 0 }
            $sampleBad = @(& $sampleRun)
            if ($sampleBad.Count) { $null = Show-GameFilesAsk 'start' $sampleBad $facts $ShotOut; exit 0 }
            'gamefiles: nothing to ask'; exit 4
        }
        'crash' {
            $all = if ($bad.Count) { $bad } else { @(& $sampleRun) }
            $null = Show-GameFilesAsk 'crash' $all $facts $ShotOut; exit 0
        }
        'full' {
            $c = New-Object VIctoryLauncher.FileCheck
            $c.Start($l.game, 4)
            while (-not $c.Finished) { Start-Sleep -Milliseconds 20 }
            $full = Compare-GameFilesFull $c $l.list
            $f = @{ gb = $facts.gb; game = $l.game; files = $full.files; bytes = $full.bytes; list = $l.list.title }
            $null = Show-GameFilesAsk 'full' $full.bad $f $ShotOut; exit 0
        }
        default { throw '-Poke: gamefiles is look, ask, crash or full' }
    }
}
# What a full check (FileCheck) found against `$list`, as the question says it: the files changed,
# missing or unreadable; how many were read, and their bytes.
function Compare-GameFilesFull($c, $list) {
    $bad = New-Object Collections.ArrayList; $there = @{}; $bytes = 0.0; $read = 0
    for ($i = 0; $i -lt $c.Names.Count; $i++) {
        $name = $c.Names[$i]; $there[$name] = $true
        $was = $list.files[$name]
        if (-not $c.Hashes[$i]) { if ($was) { [void]$bad.Add(@{ path = $name; what = 'unreadable'; err = "$($c.Errors[$i])" }) }; continue }
        $read++; $bytes += $c.Sizes[$i]
        if ($was -and "$($was[0])" -ne $c.Hashes[$i]) { [void]$bad.Add(@{ path = $name; what = 'changed' }) }
    }
    foreach ($name in $list.files.Keys) { if (-not $there[$name]) { [void]$bad.Add(@{ path = "$name"; what = 'missing' }) } }
    @{ bad = @($bad.ToArray() | Sort-Object { $_.path }); files = $read; bytes = $bytes }
}
