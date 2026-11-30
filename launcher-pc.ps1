# The launcher's third tab: what this computer has, and what it is likely to manage. Read into
# launcher.ps1 (it uses that file's window, texts and choices; it is not run by itself).
#
# What it reads: Windows, the processor (its name, cores, whether it has AVX2, which the title's
# code uses), the memory, the graphics card and its own memory (from the registry: Windows'
# other figure stops at 4 GB), the room left on the drives the launcher writes to. It asks
# Windows whether a Direct3D 12 device of feature level 12_0 could be made on the card it takes
# first (asked with no place to put one, so none is made); the mesh shaders the runtime needs
# beyond that are not asked for. It then runs one thread for about a second (copying and summing
# memory, what the runtime's own threads mostly do) to compare this processor with the one the
# figures below were measured on.
#
# What it says is an estimate from one set of measurements, and says so: the fork this launcher
# was made in, on a GeForce RTX 5090 (32 GB) with a Ryzen 7 9800X3D, 2026-11-28. There the
# graphics card waited for the processor (2 to 6 ms of a frame's 40 to 70), so the frame rates
# are scaled by the processor's measure and the profile is chosen by the card's memory. Another
# fork runs differently; what a fork really ran at here is on the Forks tab and, once there are
# readings, is said here in place of the estimate.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            hPc = 'DIESER RECHNER'; hAdvice = 'EMPFEHLUNG'; pcAgain = 'Neu prüfen'; pcApply = 'Empfehlung übernehmen'; pcMeasuring = 'Der Prozessor wird etwa eine Sekunde lang gemessen …'
            pcWindows = 'Windows'; pcCpu = 'Prozessor'; pcRam = 'Arbeitsspeicher'; pcCard = 'Grafikkarte'; pcDisk = 'Freier Platz'; pcSpeed = 'Tempo eines Kerns'
            pcCores = '{0} Kerne, {1} Threads'; pcGb = '{0:n0} GB'; pcVram = '{0:n0} GB eigener Speicher'; pcDriver = 'Treiber {0}'
            pcSpeedSaid = '{0:n0} % des Vergleichsrechners (Ryzen 7 9800X3D)'; pcDiskSaid = '{0}  {1:n0} GB frei'
            okWindows = 'Windows 10 oder 11, 64 Bit'; badWindows = 'Die Laufzeit braucht Windows 10 oder 11 mit 64 Bit.'; noteWindows10 = 'Unter Windows 10 fehlen neuere Direct3D-12-Teile, die manche Forks nachladen müssen; Windows 11 ist der einfachere Weg.'
            okAvx2 = 'hat AVX2'; badAvx2 = 'Ohne AVX2 läuft der Code des Spiels nicht (er ist für den Prozessor der Konsole gebaut).'
            noteThreads = 'Die Laufzeit verteilt ihre Arbeit auf etwa 8 bis 12 Threads; mit weniger wird es enger.'
            okRam = 'reicht'; tightRam = 'knapp: gemessen wurden rund 29 GB allein für die Laufzeit (Series X, 4K, Raytracing). Andere Programme schließen.'; badRam = 'zu wenig für das Series-X-Profil (gemessen: rund 29 GB allein für die Laufzeit).'
            vram32 = 'reicht für Series X in 4K mit Raytracing (gemessen: 27 GB).'; vram24 = 'reicht für Series S (gemessen: 19 bis 20 GB), nicht für Series X in 4K (27 GB).'
            vramLow = 'unter den 19 bis 20 GB, die dieser Fork als Series S belegt: was nicht passt, lagert der Treiber in den Arbeitsspeicher aus, und das wird sehr langsam. Forks mit Sparmodus für kleinere Karten stehen im Tab FORKS.'
            noteAmd = 'Die Messwerte stammen von einer NVIDIA-Karte. Für AMD- und Intel-Karten gibt es eigene Forks (Tab FORKS, Spalte „gemacht für“).'
            okDisk = 'reicht für Shader-Cache und einen gebauten Fork (zusammen rund 15 GB).'; badDisk = 'knapp: Shader-Cache und ein gebauter Fork brauchen zusammen rund 15 GB.'
            adviceProfile = 'Profil: {0}'; adviceRt = 'Raytracing: {0}'; adviceOn = 'an'; adviceOff = 'aus'
            adviceFps = 'Zu erwarten, grob: {0} Bilder/s in Zwischensequenzen und Innenräumen, {1} beim Fahren durch die offene Welt.'
            adviceFpsNote = 'Geschätzt aus den Messungen am Vergleichsrechner, umgerechnet mit dem Tempo deines Prozessors; die Grafikkarte war dort nicht die Bremse. Das Spiel selbst geht höchstens mit 30 Bildern/s.'
            adviceWhy4k = 'Deine Karte hat genug eigenen Speicher für das Bild der Konsole in voller Größe.'
            adviceWhyS = 'Der eigene Speicher deiner Karte reicht für das Series-S-Profil, nicht für Series X in 4K.'
            adviceWhyLow = 'Der eigene Speicher deiner Karte liegt unter dem, was dieser Fork braucht. Am ehesten geht Series S in kleinster Ausgabegröße ohne Raytracing – oder ein Fork mit Sparmodus (Tab FORKS).'
            adviceRtCost = 'Raytracing kostet etwa ein Drittel der Bildrate, beleuchtet Räume und Schatten aber erst richtig. Wird es zu langsam, zuerst das abschalten.'
            adviceMine = 'Bei dir schon gemessen ({0}):'; adviceMineRun = 'Ø {0:n1} fps · {1} · {2}'; adviceMineBest = 'Am schnellsten lief bisher: {0}'
            adviceDlss = 'Der gewählte Fork hat DLSS und Frame Generation (Tab SPIELEN, Karte BILD): das macht das Bild flüssiger, als die Schätzung oben sagt.'
            adviceOther = 'Der gewählte Fork ist nicht der, an dem gemessen wurde: die Zahlen sind für ihn nur ein Anhalt. Was er hier wirklich schafft, steht nach der ersten Sitzung im Tab FORKS.'
            pcBasis = 'Grundlage: Messungen mit dem Fork dieses Launchers auf GeForce RTX 5090 (32 GB) und Ryzen 7 9800X3D, 28.11.2026. Eine Schätzung, keine Zusage.'
            pcApplied = 'Empfehlung übernommen: {0}'
            fpsRange = '{0}–{1}'
            hOutside = 'ZWISCHENBILDER UND HOCHSKALIEREN VON AUSSEN'
            outsideSay = 'Geht mit jedem Fork, auch wenn er weder DLSS noch Frame Generation eingebaut hat: Der Treiber oder ein Programm rechnet Zwischenbilder aus dem fertigen Bild. Das wirkt flüssiger, das Spiel reagiert aber nicht schneller, und bei niedriger Grundbildrate sieht man Fehler. Mit dieser Laufzeit haben wir es nicht selbst gemessen.'
            outNvidia = 'NVIDIA Smooth Motion: Zwischenbilder des Treibers für GeForce RTX 40 und 50. Einschalten in der NVIDIA App unter Grafik → Programm victory.exe → Smooth Motion.'
            outAmd = 'AMD Fluid Motion Frames (AFMF): Zwischenbilder des Treibers für Radeon RX 6000 und neuer. Einschalten in AMD Software: Adrenalin unter Gaming → Grafik. Zum Hochskalieren gibt es dort Radeon Super Resolution.'
            outNoDriver = 'Für diese Karte hat der Treiber keine eigenen Zwischenbilder.'
            outLossless = 'Lossless Scaling (bei Steam, kostenpflichtig): Zwischenbilder und Hochskalieren für jedes Fenster, auf Karten aller Hersteller.'
            outLosslessNot = 'Auf diesem Rechner nicht gefunden.'
            pcStart = 'PC prüfen'; pcWorking = 'Der Rechner wird geprüft …'; pcFrom = 'Stand der Prüfung: {0}'
            pcNotYet = 'Der Rechner wurde noch nicht geprüft. „PC prüfen“ liest aus, was er hat (Windows, Prozessor, Arbeitsspeicher, Grafikkarte, freier Platz), und misst etwa eine Sekunde lang das Tempo eines Prozessorkerns. Es wird nichts verändert und nichts gesendet.'
            adviceNone = 'Nach der Prüfung steht hier, welches Profil dieser Rechner voraussichtlich schafft.'; pcFailed = 'Die Prüfung ist nicht gelungen: {0}'
            pcAt_type = 'Vorbereiten'; pcAt_windows = 'Windows'; pcAt_cpu = 'Prozessor'; pcAt_ram = 'Arbeitsspeicher'; pcAt_cards = 'Grafikkarten'; pcAt_disks = 'Laufwerke'; pcAt_speed = 'Tempo eines Prozessorkerns messen'
            cardPick = 'Karte für die Laufzeit'; cardAuto = 'Automatisch'; cardSay = 'Die Laufzeit nimmt die gewählte Karte (Schalter {0} dieses Forks). Automatisch: sie sucht sich die stärkste selbst.'
            cardNoSwitch = 'Dieser Fork hat keinen Schalter für die Wahl der Karte. Windows kann sie je Programm festlegen (Einstellungen › Anzeige › Grafik).'; cardOpen = 'Grafikeinstellungen von Windows öffnen'
            lossless = 'Lossless Scaling mit dem Spiel starten'; losslessTag = 'Der Launcher öffnet es vor dem Spiel. Skaliert wird mit seiner Tastenkombination (Standard: Strg+Alt+S), sobald das Spielfenster vorn ist, oder über ein Profil für victory.exe darin.'
            losslessStarted = 'Lossless Scaling geöffnet.'; outOpenNvidia = 'NVIDIA App öffnen'; outOpenAmd = 'AMD Software öffnen'
            pcD3d = 'Direct3D 12'; pcAt_d3d = 'Direct3D 12'; okD3d = 'Funktionsebene 12_0 verfügbar'; badD3d = 'Funktionsebene 12_0 nicht verfügbar ({0})'; d3dNoDll = 'd3d12.dll fehlt'
            noteD3d = 'Die Mesh-Shader, die die Laufzeit auch braucht, prüft das nicht.'
            hintD3d = 'Grafiktreiber und Windows aktualisieren. Die Laufzeit braucht eine Karte, die Direct3D 12 mit Mesh-Shadern kann.'
            d3dOpen = '✗ Direct3D 12 war beim PC-Check nicht verfügbar: Grafiktreiber und Windows aktualisieren, dann im Tab PC-CHECK neu prüfen.'
        }
        en = @{
            hPc = 'THIS COMPUTER'; hAdvice = 'RECOMMENDATION'; pcAgain = 'Check again'; pcApply = 'Apply the recommendation'; pcMeasuring = 'Measuring the processor for about a second …'
            pcWindows = 'Windows'; pcCpu = 'Processor'; pcRam = 'Memory'; pcCard = 'Graphics card'; pcDisk = 'Room left'; pcSpeed = 'Speed of one core'
            pcCores = '{0} cores, {1} threads'; pcGb = '{0:n0} GB'; pcVram = '{0:n0} GB of its own memory'; pcDriver = 'driver {0}'
            pcSpeedSaid = '{0:n0} % of the reference computer (Ryzen 7 9800X3D)'; pcDiskSaid = '{0}  {1:n0} GB free'
            okWindows = 'Windows 10 or 11, 64-bit'; badWindows = 'The runtime needs 64-bit Windows 10 or 11.'; noteWindows10 = 'Windows 10 lacks newer parts of Direct3D 12 that some forks have to fetch; Windows 11 is the easier way.'
            okAvx2 = 'has AVX2'; badAvx2 = 'Without AVX2 the game''s code does not run (it is built for the console''s processor).'
            noteThreads = 'The runtime spreads its work over about 8 to 12 threads; with fewer it gets tight.'
            okRam = 'enough'; tightRam = 'tight: about 29 GB were measured for the runtime alone (Series X, 4K, ray tracing). Close other programs.'; badRam = 'too little for the Series X profile (measured: about 29 GB for the runtime alone).'
            vram32 = 'enough for Series X at 4K with ray tracing (measured: 27 GB).'; vram24 = 'enough for Series S (measured: 19 to 20 GB), not for Series X at 4K (27 GB).'
            vramLow = 'below the 19 to 20 GB this fork takes as Series S: what does not fit the driver moves to the PC''s memory, and that gets very slow. Forks with a saving mode for smaller cards are on the FORKS tab.'
            noteAmd = 'The figures were measured on an NVIDIA card. There are forks of their own for AMD and Intel cards (FORKS tab, "made for").'
            okDisk = 'enough for the shader cache and one built fork (about 15 GB together).'; badDisk = 'tight: the shader cache and one built fork need about 15 GB together.'
            adviceProfile = 'Profile: {0}'; adviceRt = 'Ray tracing: {0}'; adviceOn = 'on'; adviceOff = 'off'
            adviceFps = 'To expect, roughly: {0} frames a second in cut scenes and rooms, {1} driving through the open world.'
            adviceFpsNote = 'Estimated from the measurements on the reference computer, scaled by your processor''s speed; the graphics card was not what held it back there. The game itself goes at 30 frames a second at most.'
            adviceWhy4k = 'Your card has enough memory of its own for the console''s picture at full size.'
            adviceWhyS = 'Your card''s own memory is enough for the Series S profile, not for Series X at 4K.'
            adviceWhyLow = 'Your card''s own memory is below what this fork needs. Series S at the smallest output size without ray tracing is the most likely to work, or a fork with a saving mode (FORKS tab).'
            adviceRtCost = 'Ray tracing costs about a third of the frame rate, but only it lights rooms and shadows as they should be. If it gets too slow, turn that off first.'
            adviceMine = 'Already measured on your PC ({0}):'; adviceMineRun = '{0:n1} fps avg · {1} · {2}'; adviceMineBest = 'The fastest so far: {0}'
            adviceDlss = 'The fork chosen has DLSS and frame generation (PLAY tab, PICTURE card): that makes the picture smoother than the estimate above says.'
            adviceOther = 'The fork chosen is not the one the measurements are of: for it the figures are only a hint. What it really manages here is on the FORKS tab after the first session.'
            pcBasis = 'Basis: measurements with this launcher''s fork on a GeForce RTX 5090 (32 GB) and a Ryzen 7 9800X3D, 2026-11-28. An estimate, not a promise.'
            pcApplied = 'Recommendation applied: {0}'
            fpsRange = '{0}–{1}'
            hOutside = 'FRAMES IN BETWEEN AND UPSCALING FROM OUTSIDE'
            outsideSay = 'Works with any fork, even one with neither DLSS nor frame generation built in: the driver or a program makes frames in between from the finished picture. It looks smoother, but the game does not react sooner, and at a low frame rate underneath the faults show. We have not measured it ourselves with this runtime.'
            outNvidia = 'NVIDIA Smooth Motion: the driver''s frames in between for GeForce RTX 40 and 50. Turned on in the NVIDIA app under Graphics → program victory.exe → Smooth Motion.'
            outAmd = 'AMD Fluid Motion Frames (AFMF): the driver''s frames in between for Radeon RX 6000 and newer. Turned on in AMD Software: Adrenalin under Gaming → Graphics. For upscaling there is Radeon Super Resolution there.'
            outNoDriver = 'This card''s driver has no frames in between of its own.'
            outLossless = 'Lossless Scaling (on Steam, paid): frames in between and upscaling for any window, on any maker''s cards.'
            outLosslessNot = 'Not found on this computer.'
            pcStart = 'Check the PC'; pcWorking = 'Checking the computer …'; pcFrom = 'Checked: {0}'
            pcNotYet = 'The computer has not been checked yet. "Check the PC" reads what it has (Windows, processor, memory, graphics card, free room) and measures the speed of one processor core for about a second. Nothing is changed and nothing is sent.'
            adviceNone = 'After the check, this is where the profile this computer is likely to manage is said.'; pcFailed = 'The check did not work: {0}'
            pcAt_type = 'Getting ready'; pcAt_windows = 'Windows'; pcAt_cpu = 'Processor'; pcAt_ram = 'Memory'; pcAt_cards = 'Graphics cards'; pcAt_disks = 'Drives'; pcAt_speed = 'Measuring the speed of one processor core'
            cardPick = 'Card for the runtime'; cardAuto = 'Automatic'; cardSay = 'The runtime takes the card chosen (this fork''s switch {0}). Automatic: it looks for the strongest itself.'
            cardNoSwitch = 'This fork has no switch for choosing the card. Windows can set it for each program (Settings › Display › Graphics).'; cardOpen = 'Open Windows'' graphics settings'
            lossless = 'Start Lossless Scaling with the game'; losslessTag = 'The launcher opens it before the game. It scales with its key combination (Ctrl+Alt+S by default) once the game''s window is in front, or through a profile for victory.exe in it.'
            losslessStarted = 'Lossless Scaling opened.'; outOpenNvidia = 'Open the NVIDIA app'; outOpenAmd = 'Open AMD Software'
            pcD3d = 'Direct3D 12'; pcAt_d3d = 'Direct3D 12'; okD3d = 'feature level 12_0 available'; badD3d = 'feature level 12_0 not available ({0})'; d3dNoDll = 'd3d12.dll is missing'
            noteD3d = 'The mesh shaders the runtime needs as well are not checked by this.'
            hintD3d = 'Update the graphics driver and Windows. The runtime needs a card that can do Direct3D 12 with mesh shaders.'
            d3dOpen = '✗ Direct3D 12 was not available in the PC check: update the graphics driver and Windows, then check again on the PC CHECK tab.'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# What was measured on the reference computer (docs\findings-nvidia.md of the fork this was made
# in): frames a second in cut scenes and rooms, and driving through the open world; the card's
# memory in GB; `speed`: what the measure below came to there.
$pcReference = @{
    speed = 10100.0
    x4k = @{ scenes = 20, 24; world = 14, 20; memory = 27 }
    s = @{ scenes = 27, 30; world = 15, 30; memory = 20 }
    rtCost = 0.75   # without ray tracing: frame rates divided by this
}
$script:pc = $null; $script:pcAdvice = $null; $script:losslessAt = $null

# Lossless Scaling, where Steam put it ('' if it is not there). Looked for once.
function Find-Lossless {
    if ($null -ne $script:losslessAt) { return $script:losslessAt }
    $script:losslessAt = ''
    $roots = @()
    foreach ($key in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam') {
        try { $p = Get-ItemProperty -LiteralPath $key -ErrorAction Stop; foreach ($n in 'SteamPath', 'InstallPath') { if ($p.$n) { $roots += "$($p.$n)".Replace('/', '\') } } } catch { }
    }
    $libraries = @()
    foreach ($root in $roots | Select-Object -Unique) {
        $libraries += $root
        $list = Join-Path $root 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $list) { foreach ($m in [regex]::Matches((Get-Content -LiteralPath $list -Raw), '"path"\s+"([^"]+)"')) { $libraries += $m.Groups[1].Value.Replace('\\', '\') } }
    }
    foreach ($library in $libraries | Select-Object -Unique) {
        $program = Join-Path $library 'steamapps\common\Lossless Scaling\LosslessScaling.exe'
        if (Test-Path -LiteralPath $program -PathType Leaf) { $script:losslessAt = $program; break }
    }
    $script:losslessAt
}

# The check's work: what the computer has, and the measure of one core. It runs on a thread of its
# own (a runspace: nothing of the window is touched in it) and says how far it is in `$say`, which
# the window's timer reads. `$folders`: where the launcher writes; `$typeText`: the type above.
$script:pcWork = {
    param($say, $folders, $typeText, $speed)
    $at = { param($part, $what) $say.part = $part; $say.at = $what }
    & $at 0.04 'type'
    if (-not ('VIctoryLauncher.Pc' -as [type])) { Add-Type -TypeDefinition $typeText }
    $pc = @{ cards = @(); disks = @() }
    & $at 0.18 'windows'
    try { $os = Get-CimInstance Win32_OperatingSystem; $pc.os = "$($os.Caption) ($($os.Version))".Replace('Microsoft ', ''); $pc.build = [int]$os.BuildNumber } catch { $pc.os = [Environment]::OSVersion.VersionString; $pc.build = [Environment]::OSVersion.Version.Build }
    $pc.x64 = [Environment]::Is64BitOperatingSystem
    & $at 0.34 'cpu'
    try {
        $cpus = @(Get-CimInstance Win32_Processor)
        $pc.cpu = "$($cpus[0].Name)".Trim() -replace '\s+', ' '
        $pc.cores = ($cpus | Measure-Object NumberOfCores -Sum).Sum; $pc.threads = ($cpus | Measure-Object NumberOfLogicalProcessors -Sum).Sum
    } catch { $pc.cpu = "$env:PROCESSOR_IDENTIFIER"; $pc.cores = [Environment]::ProcessorCount; $pc.threads = [Environment]::ProcessorCount }
    $pc.avx2 = try { [VIctoryLauncher.Pc]::Has(40) } catch { $true }
    & $at 0.5 'ram'
    try { $pc.ram = [double](Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory } catch { $pc.ram = 0.0 }
    & $at 0.6 'cards'
    # The cards, with the memory their drivers say (64 bits of it).
    try {
        foreach ($k in Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}' -ErrorAction SilentlyContinue) {
            $p = Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction SilentlyContinue
            if ($p -and $p.DriverDesc -and $null -ne $p.'HardwareInformation.qwMemorySize') { $pc.cards += @{ name = "$($p.DriverDesc)"; memory = [double]$p.'HardwareInformation.qwMemorySize'; driver = "$($p.DriverVersion)" } }
        }
    } catch { }
    if (-not $pc.cards.Count) { try { foreach ($v in Get-CimInstance Win32_VideoController) { $pc.cards += @{ name = "$($v.Name)"; memory = [double]$v.AdapterRAM; driver = "$($v.DriverVersion)" } } } catch { } }
    $pc.card = $pc.cards | Sort-Object { -$_.memory } | Select-Object -First 1
    & $at 0.66 'd3d'
    # Direct3D 12 on the card Windows takes first: 'yes', or 'no' with Windows' number for why
    # (none where there is no d3d12.dll to ask); '' where it could not be asked at all. Only
    # asked: no device is made.
    $pc.d3d12 = ''; $pc.d3d12Why = ''
    try { $answer = [VIctoryLauncher.Pc]::Direct3D12(); if ($answer -ge 0) { $pc.d3d12 = 'yes' } else { $pc.d3d12 = 'no'; $pc.d3d12Why = '0x' + $answer.ToString('X8') } }
    catch { $why = $_.Exception; if ($why.InnerException) { $why = $why.InnerException }; if ($why -is [DllNotFoundException] -or $why -is [EntryPointNotFoundException]) { $pc.d3d12 = 'no' } }
    & $at 0.7 'disks'
    # The drives the launcher writes to: its own folder (caches, saves) and where forks are built.
    $seen = @{}
    foreach ($folder in $folders) {
        try { $root = [IO.Path]::GetPathRoot([IO.Path]::GetFullPath($folder)); if (-not $seen[$root]) { $seen[$root] = $true; $pc.disks += @{ root = $root; free = [double](New-Object IO.DriveInfo $root).AvailableFreeSpace } } } catch { }
    }
    & $at 0.78 'speed'
    # (For a picture the measure is given, and nothing is run.)
    if ($speed) { $pc.speed = [double]$speed }
    else {
        [VIctoryLauncher.Pc]::Measure()
        while (-not [VIctoryLauncher.Pc]::Done) { Start-Sleep -Milliseconds 40 }
        $pc.speed = [VIctoryLauncher.Pc]::Score
    }
    $pc.at = (Get-Date).ToString('yyyy-MM-dd HH:mm', [Globalization.CultureInfo]::InvariantCulture)
    & $at 1.0 'speed'
    $pc
}

# What it comes to: the profile by the card's memory, the frame rates by the processor's measure.
function Get-PcAdvice($pc) {
    $gb = if ($pc.card) { $pc.card.memory / 1GB } else { 0 }
    $a = @{ profile = 'x4k'; rayTracing = $true; output = ''; why = 'adviceWhy4k'; memory = 'vram32' }
    if ($gb -lt 30) { $a.profile = 's'; $a.why = 'adviceWhyS'; $a.memory = 'vram24' }
    if ($gb -lt 22) { $a.rayTracing = $false; $a.output = '1280x720'; $a.why = 'adviceWhyLow'; $a.memory = 'vramLow' }
    $ref = $pcReference[$a.profile]
    $part = if ($pc.speed) { [math]::Max(0.3, [math]::Min(1.15, $pc.speed / $pcReference.speed)) } else { 1.0 }
    if (-not $a.rayTracing) { $part /= $pcReference.rtCost }
    $range = { param($pair) T 'fpsRange' @([int][math]::Round([math]::Min(30, $pair[0] * $part)), [int][math]::Round([math]::Min(30, $pair[1] * $part))) }
    $a.scenes = & $range $ref.scenes; $a.world = & $range $ref.world
    $a.label = "$(if ($a.profile -eq 's') { T 'pS' } else { T 'p4k' })$(if ($a.output) { ' · ' + $a.output.Replace('x', '×') })"
    $a
}

function Show-Pc {
    if ($script:tab -ne 'pc') { return }
    $facts = $ui.PcFacts; $facts.Children.Clear(); $advice = $ui.PcAdvice; $advice.Children.Clear()
    $pc = $script:pc
    $ui.PcAgain.Content = T $(if ($pc) { 'pcAgain' } else { 'pcStart' }); $ui.PcAgain.IsEnabled = -not $script:pcWorking
    $script:pcBar = $null
    if (-not $ui.PcWhen) { $ui.PcWhen = $window.FindName('PcWhen') }
    $ui.PcWhen.Text = ''
    if ($script:pcWorking) {
        # How far the check is: what it looks at, and a bar (Step-Pc moves it).
        $what = New-Text (T 'pcWorking') 13 1 $null -Bold; $what.Margin = New-Edge 0 4 0 4
        $stage = New-Text '' 11.5 0.72
        $track = New-Object Windows.Controls.Border; $track.Height = 8; $track.CornerRadius = New-Object Windows.CornerRadius 4; $track.Background = Get-Brush '#2a1b4a'; $track.Margin = New-Edge 0 8 0 0
        $fill = New-Object Windows.Controls.Border; $fill.CornerRadius = New-Object Windows.CornerRadius 4; $fill.Background = $window.FindResource('Glow'); $fill.HorizontalAlignment = 'Left'; $fill.Width = 0
        $track.Child = $fill
        foreach ($e in $what, $stage, $track) { [void]$facts.Children.Add($e) }
        $script:pcBar = @{ track = $track; fill = $fill; stage = $stage; shown = -1.0 }
        Show-PcProgress
        [void]$advice.Children.Add((New-Text (T 'adviceNone') 12.5 0.7 $null -Wrap))
        $ui.PcApply.IsEnabled = $false
        return
    }
    if (-not $pc) {
        [void]$facts.Children.Add((New-Text $(if ($script:pcFailed) { T 'pcFailed' @($script:pcFailed) } else { T 'pcNotYet' }) 12.5 0.85 $null -Wrap))
        [void]$advice.Children.Add((New-Text (T 'adviceNone') 12.5 0.7 $null -Wrap))
        $ui.PcApply.IsEnabled = $false
        return
    }
    # One fact: what it is, what this computer has, and what that means (✓, !, ✗).
    $fact = {
        param($name, $has, $mark, $note)
        $g = New-Object Windows.Controls.Grid; $g.Margin = New-Edge 0 0 0 9
        foreach ($w in 26, 124, 0) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
        $sign = New-Text $mark 15 1 $(switch ($mark) { '✓' { '#7ef0b0' } '✗' { '#ff6a8a' } default { '#ffd166' } }) -Bold; $sign.VerticalAlignment = 'Top'
        $label = New-Text $name 12 0.7; $label.VerticalAlignment = 'Top'; $label.Margin = New-Edge 0 2 0 0
        $text = New-Object Windows.Controls.StackPanel
        [void]$text.Children.Add((New-Text $has 13 1 $null -Bold -Wrap))
        if ($note) { [void]$text.Children.Add((New-Text $note 11.5 0.72 $null -Wrap)) }
        Add-Cell $g 0 $sign; Add-Cell $g 1 $label; Add-Cell $g 2 $text
        [void]$facts.Children.Add($g)
    }
    $windows = $pc.x64 -and $pc.build -ge 17763
    # (Under Windows 10, of the fork in use: that the newer Direct3D 12 it needs is not beside its
    # program, in place of the general note, and as short: the whole of it is said with the fork.
    # Looked for now, not at the check: launcher-forks.ps1.)
    $lacks = if ($windows -and $script:victory -and (Get-AgilityNote $script:victory)) { T 'w10Open' } else { '' }
    & $fact (T 'pcWindows') $pc.os $(if (-not $windows) { '✗' } elseif ($pc.build -lt 22000 -or $lacks) { '!' } else { '✓' }) $(if (-not $windows) { T 'badWindows' } elseif ($lacks) { $lacks } elseif ($pc.build -lt 22000) { T 'noteWindows10' } else { T 'okWindows' })
    $cpuNote = @($(if ($pc.avx2) { T 'okAvx2' } else { T 'badAvx2' })) + @($(if ($pc.threads -lt 8) { T 'noteThreads' })) | Where-Object { $_ }
    & $fact (T 'pcCpu') "$($pc.cpu)  ·  $(T 'pcCores' @($pc.cores, $pc.threads))" $(if (-not $pc.avx2) { '✗' } elseif ($pc.threads -lt 8) { '!' } else { '✓' }) ($cpuNote -join ' ')
    & $fact (T 'pcSpeed') $(if ($pc.speed) { T 'pcSpeedSaid' @(100 * [double]$pc.speed / $pcReference.speed) } else { T 'pcMeasuring' }) $(if (-not $pc.speed) { '…' } elseif ($pc.speed / $pcReference.speed -lt 0.6) { '!' } else { '✓' }) ''
    $ram = $pc.ram / 1GB
    & $fact (T 'pcRam') (T 'pcGb' @([math]::Round($ram))) $(if ($ram -ge 46) { '✓' } elseif ($ram -ge 30) { '!' } else { '✗' }) $(if ($ram -ge 46) { T 'okRam' } elseif ($ram -ge 30) { T 'tightRam' } else { T 'badRam' })
    $a = Get-PcAdvice $pc; $script:pcAdvice = $a
    if ($pc.card) {
        $gb = $pc.card.memory / 1GB
        $note = @((T $a.memory)) + @($(if ($pc.card.name -notmatch 'NVIDIA|GeForce|RTX|Quadro') { T 'noteAmd' })) | Where-Object { $_ }
        & $fact (T 'pcCard') "$($pc.card.name)  ·  $(T 'pcVram' @([math]::Round($gb)))$(if ($pc.card.driver) { '  ·  ' + (T 'pcDriver' @($pc.card.driver)) })" $(if ($gb -ge 30) { '✓' } elseif ($gb -ge 22) { '!' } else { '✗' }) ($note -join ' ')
    }
    # Which card the runtime uses, where there is more than one to choose from.
    if (@($pc.cards).Count -gt 1 -and $script:victory) {
        $g = New-Object Windows.Controls.Grid; $g.Margin = New-Edge 0 0 0 9
        foreach ($w in 26, 124, 0) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
        $label = New-Text (T 'cardPick') 12 0.7; $label.VerticalAlignment = 'Top'; $label.Margin = New-Edge 0 6 0 0
        $side = New-Object Windows.Controls.StackPanel
        $switch = Get-AdapterSwitch
        if ($switch) {
            $wrap = New-Object Windows.Controls.WrapPanel
            foreach ($name in @('') + @($pc.cards | ForEach-Object { "$($_.name)" } | Select-Object -Unique)) {
                $chip = New-Object Windows.Controls.RadioButton
                $chip.Style = $window.FindResource('Chip'); $chip.GroupName = 'card'; $chip.Tag = $name; $chip.Content = $(if ($name) { $name } else { T 'cardAuto' })
                $chip.IsChecked = ("$($config.adapter)" -eq $name); $chip.ToolTip = T 'cardSay' @($switch)
                $chip.Add_Click({ param($from, $e) $config.adapter = "$($from.Tag)"; Update-Form; Save-Config })
                [void]$wrap.Children.Add($chip)
            }
            [void]$side.Children.Add($wrap)
        } else {
            # (Why it is only this button is said when the mouse is over it: the tab has no room to spare.)
            $open = New-Object Windows.Controls.Button
            $open.Style = $window.FindResource('Quiet'); $open.Content = T 'cardOpen'; $open.HorizontalAlignment = 'Left'; $open.Margin = New-Edge 0 0 0 0; $open.ToolTip = T 'cardNoSwitch'
            $open.Add_Click({ try { Start-Process 'ms-settings:display-advancedgraphics' } catch { Say "! $($_.Exception.Message)" } })
            [void]$side.Children.Add($open)
        }
        Add-Cell $g 1 $label; Add-Cell $g 2 $side
        [void]$facts.Children.Add($g)
    }
    # Direct3D 12, as the check asked Windows (a result kept from before it asked says nothing of it).
    if ("$($pc.d3d12)") {
        $can = "$($pc.d3d12)" -eq 'yes'
        & $fact (T 'pcD3d') $(if ($can) { T 'okD3d' } else { T 'badD3d' @($(if ("$($pc.d3d12Why)") { "$($pc.d3d12Why)" } else { T 'd3dNoDll' })) }) $(if ($can) { '✓' } else { '✗' }) $(if ($can) { T 'noteD3d' } else { T 'hintD3d' })
    }
    foreach ($d in $pc.disks) { $free = $d.free / 1GB; & $fact (T 'pcDisk') (T 'pcDiskSaid' @($d.root, $free)) $(if ($free -ge 25) { '✓' } else { '!' }) $(if ($free -ge 25) { T 'okDisk' } else { T 'badDisk' }) }
    if ($pc.at) { $ui.PcWhen.Text = T 'pcFrom' @($(try { [datetime]::ParseExact("$($pc.at)", 'yyyy-MM-dd HH:mm', $inv).ToString((T 'date')) } catch { "$($pc.at)" })) }
    # Frames in between from outside the runtime: what this card's driver has, and Lossless Scaling.
    $below = { param($element, $gap = 6) $element.Margin = New-Edge 0 0 0 $gap; [void]$facts.Children.Add($element) }
    $title = New-Object Windows.Controls.TextBlock; $title.Style = $window.FindResource('Head'); $title.Text = T 'hOutside'; $title.Margin = New-Edge 0 10 0 6; [void]$facts.Children.Add($title)
    & $below (New-Text (T 'outsideSay') 11.5 0.72 $null -Wrap) 8
    $name = if ($pc.card) { "$($pc.card.name)" } else { '' }
    $driver = if ($name -match 'RTX\s*[45]0\d\d') { 'Nvidia' } elseif ($name -match 'Radeon.*RX\s*(6|7|9)\d{3}') { 'Amd' } else { '' }
    & $below (New-Text $(if ($driver) { T "out$driver" } else { T 'outNoDriver' }) 12 0.95 $null -Wrap)
    $app = if ($driver -eq 'Nvidia') { Join-Path $env:ProgramFiles 'NVIDIA Corporation\NVIDIA app\CEF\NVIDIA app.exe' } elseif ($driver -eq 'Amd') { Join-Path $env:ProgramFiles 'AMD\CNext\CNext\RadeonSoftware.exe' } else { '' }
    if ($app -and (Test-Path -LiteralPath $app)) {
        $open = New-Object Windows.Controls.Button
        $open.Style = $window.FindResource('Quiet'); $open.Content = T "outOpen$driver"; $open.Tag = $app; $open.HorizontalAlignment = 'Left'
        $open.Add_Click({ param($from, $e) try { Start-Process -FilePath ([string]$from.Tag) } catch { Say "! $($_.Exception.Message)" } })
        & $below $open 8
    }
    $lossless = Find-Lossless
    & $below (New-Text "$(T 'outLossless')$(if (-not $lossless) { ' ' + (T 'outLosslessNot') })" 12 0.95 $null -Wrap)
    if ($lossless) {
        $switch = New-Object Windows.Controls.CheckBox
        $switch.Style = $window.FindResource('Switch'); $switch.Content = T 'lossless'; $switch.Tag = T 'losslessTag'; $switch.IsChecked = [bool]$config.lossless
        $switch.Add_Click({ param($from, $e) $config.lossless = [bool]$from.IsChecked; Update-Form; Save-Config })
        & $below $switch 0
    }

    $say = { param($text, $size = 12.5, $opacity = 0.95, $colour = $null, $below = 8, [switch]$Bold) $t = New-Text $text $size $opacity $colour -Wrap -Bold:$Bold; $t.Margin = New-Edge 0 0 0 $below; [void]$advice.Children.Add($t) }
    & $say (T 'adviceProfile' @($a.label)) 20 1 $null 2 -Bold
    & $say (T 'adviceRt' @($(if ($a.rayTracing) { T 'adviceOn' } else { T 'adviceOff' }))) 15 1 '#ffb27a' 10 -Bold
    & $say (T $a.why)
    if ($pc.speed) { & $say (T 'adviceFps' @($a.scenes, $a.world)) 13.5 1 $null 4 -Bold; & $say (T 'adviceFpsNote') 11.5 0.7 }
    if ($a.rayTracing) { & $say (T 'adviceRtCost') 12 0.85 }
    if ((Test-Row 'dlss') -or (Test-Row 'frameGen')) { & $say (T 'adviceDlss') 12 1 '#9df0c0' }
    if ($script:victory -and -not $script:ours) { & $say (T 'adviceOther') 12 1 '#ffd166' }
    # What was really measured here goes before any estimate.
    $f = $script:fork
    $runs = @($f.runs.Keys | Where-Object { [int]$f.runs[$_].samples -ge 6 } | Sort-Object { -[double]$f.runs[$_].mean })
    if ($runs.Count) {
        & $say (T 'adviceMine' @($(if ($f.name) { $f.name } else { $script:root }))) 12.5 1 '#ff8ac0' 4 -Bold
        foreach ($k in $runs | Select-Object -First 4) { $run = $f.runs[$k]; & $say (T 'adviceMineRun' @([double]$run.mean, (Format-Time $run.seconds), $(try { Get-SummaryOf $run.set } catch { $k }))) 11.5 0.9 $null 3 }
    }
    $ui.PcApply.IsEnabled = [bool]$pc.card
}
function Set-PcTexts {
    foreach ($n in 'HPc', 'HAdvice', 'PcBasis') { $ui[$n].Text = T ($n.Substring(0, 1).ToLowerInvariant() + $n.Substring(1)) }
    $ui.PcApply.Content = T 'pcApply'
    Show-Pc
}
# The measure of one core, the look for a processor feature and the question about Direct3D 12,
# as a type of its own. Its text is kept, since the check adds it on a thread of its own.
$script:pcTypeText = @'
using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;

namespace VIctoryLauncher
{
    public static class Pc
    {
        [DllImport("kernel32.dll")] static extern bool IsProcessorFeaturePresent(uint feature);
        public static bool Has(uint feature) { return IsProcessorFeaturePresent(feature); }

        // Whether a Direct3D 12 device of feature level 12_0 could be made on the card Windows takes
        // first: asked with no place to put the device, so none is made. 0 or more says yes (1 is
        // what Windows answers then), less than 0 is its number for why not.
        [DllImport("d3d12.dll", ExactSpelling = true)] static extern int D3D12CreateDevice(IntPtr card, int level, ref Guid kind, IntPtr device);
        public static int Direct3D12()
        {
            Guid device = new Guid("189819f1-1db6-4b57-be54-1821339b85f7");
            return D3D12CreateDevice(IntPtr.Zero, 0xc000, ref device, IntPtr.Zero);
        }
        public static volatile bool Done;
        public static double Score;

        // MB a second through one core: copied between two blocks larger than its caches, then summed.
        public static void Measure()
        {
            Done = false;
            Thread thread = new Thread(delegate ()
            {
                const int size = 64 << 20;
                byte[] a = new byte[size], b = new byte[size];
                for (int i = 0; i < size; i += 4096) a[i] = (byte)i;
                double best = 0;
                for (int round = 0; round < 4; round++)
                {
                    Stopwatch watch = Stopwatch.StartNew();
                    Buffer.BlockCopy(a, 0, b, 0, size);
                    Buffer.BlockCopy(b, 0, a, 0, size);
                    ulong sum = 1469598103934665603UL;
                    for (int i = 0; i < size; i += 8) sum = (sum ^ BitConverter.ToUInt64(b, i)) * 1099511628211UL;
                    a[0] = (byte)sum;
                    double took = watch.Elapsed.TotalSeconds;
                    if (took > 0) best = Math.Max(best, 3.0 * (size >> 20) / took);
                }
                Score = best;
                Done = true;
            });
            thread.IsBackground = true;
            thread.Priority = ThreadPriority.AboveNormal;
            thread.Start();
        }
    }
}
'@
function Add-PcType { if (-not ('VIctoryLauncher.Pc' -as [type])) { Add-Type -TypeDefinition $script:pcTypeText } }
# The check is begun: on a thread of its own, so that the window goes on answering.
function Start-PcCheck {
    if ($script:pcWorking) { return }
    $say = [hashtable]::Synchronized(@{ part = 0.0; at = 'type' })
    $folders = @($state, (Get-InstallDir))
    $script:pcFailed = ''
    # (For a picture it is done here and at once: the measure is given, no window waits.)
    if ($PcSpeed) { Add-PcType; $script:pc = Use-PcResult (& $script:pcWork $say $folders $script:pcTypeText ([double]::Parse($PcSpeed, $inv))); Show-Pc; return }
    try {
        $shell = [powershell]::Create()
        [void]$shell.AddScript($script:pcWork.ToString()).AddArgument($say).AddArgument($folders).AddArgument($script:pcTypeText).AddArgument($null)
        $script:pcWorking = @{ shell = $shell; handle = $shell.BeginInvoke(); say = $say }
        $script:pcMeasuring = $true
    } catch { $script:pcFailed = $_.Exception.Message; $script:pcWorking = $null }
    Show-Pc
}
# What the check gave back, as the tab reads it (a table; from the file it is kept in, an object).
function Use-PcResult($result) {
    $pc = ConvertTo-Table $result
    if (-not $pc.Count -or $null -eq $pc.cards) { return $null }
    $pc.cards = @($pc.cards | ForEach-Object { ConvertTo-Table $_ }); $pc.disks = @($pc.disks | ForEach-Object { ConvertTo-Table $_ })
    $pc.card = $pc.cards | Sort-Object { -[double]$_.memory } | Select-Object -First 1
    foreach ($c in $pc.cards) { $c.memory = [double]$c.memory }
    foreach ($d in $pc.disks) { $d.free = [double]$d.free }
    $pc.ram = [double]$pc.ram; $pc.speed = [double]$pc.speed; $pc.build = [int]$pc.build
    $pc
}
# The bar of the check, moved to where the check says it is.
function Show-PcProgress {
    $bar = $script:pcBar; $w = $script:pcWorking
    if (-not $bar -or -not $w) { return }
    $part = [double]$w.say.part
    $bar.stage.Text = T "pcAt_$($w.say.at)"
    if ($part -eq $bar.shown -or $bar.track.ActualWidth -le 0) { return }
    $bar.shown = $part
    $move = New-Object Windows.Media.Animation.DoubleAnimation
    $move.To = $bar.track.ActualWidth * $part; $move.Duration = New-Object Windows.Duration ([TimeSpan]::FromMilliseconds(350))
    $bar.fill.BeginAnimation([Windows.FrameworkElement]::WidthProperty, $move)
}
# (Each look of the window's timer.)
function Step-Pc {
    $w = $script:pcWorking
    if (-not $w) { return }
    if (-not $w.handle.IsCompleted) { Show-PcProgress; return }
    $script:pcWorking = $null; $script:pcMeasuring = $false
    try {
        $found = Use-PcResult (@($w.shell.EndInvoke($w.handle)) | Select-Object -Last 1)
        # (PREPARATION says it too where Direct3D 12 is not to be had: its lines are made anew.)
        if ($found) { $script:pc = $found; $config.pcFacts = $found; Save-Config; Show-Ready }
        elseif ($w.shell.Streams.Error.Count) { $script:pcFailed = "$($w.shell.Streams.Error[0])" }
    } catch { $script:pcFailed = $_.Exception.Message } finally { $w.shell.Dispose() }
    Show-Pc
}
# The tab is shown: what the last check found, if there was one. Nothing is checked by itself.
function Open-Pc {
    if (-not $script:pc -and $config.pcFacts) { $script:pc = Use-PcResult $config.pcFacts }
    # (For a picture the check is made, with the measure given.)
    if (-not $script:pc -and $PcSpeed) { Start-PcCheck; return }
    Show-Pc
}
$ui.PcAgain.Add_Click({ Start-PcCheck })
# The recommendation, set as the mouse would set it on the first tab.
$ui.PcApply.Add_Click({
    $a = $script:pcAdvice; if (-not $a) { return }
    $click = New-Object Windows.RoutedEventArgs -ArgumentList ([Windows.Controls.Primitives.ButtonBase]::ClickEvent)
    $pill = if ($a.profile -eq 's') { $ui.PS } else { $ui.P4k }
    $pill.IsChecked = $true; $pill.RaiseEvent($click)
    if ($a.output -and (Test-Row 'output')) { Set-Choice 'output' $a.output }
    $ui.Rt.IsChecked = [bool]$a.rayTracing
    Update-Form; Save-Config
    Add-History 'pc' 'hPcApplied' @("$($a.label) · $(T 'adviceRt' @($(if ($a.rayTracing) { T 'adviceOn' } else { T 'adviceOff' })))")
    Say (T 'pcApplied' @("$($a.label) · $(T 'adviceRt' @($(if ($a.rayTracing) { T 'adviceOn' } else { T 'adviceOff' })))"))
    Set-Tab 'play'
})
