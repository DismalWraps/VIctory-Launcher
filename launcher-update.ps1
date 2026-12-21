# The launcher's ways to the web, and its own update. Read into launcher.ps1 (it uses that file's
# window, texts, question and steps; it is not run by itself).
#
# A text from the web is asked for without the window waiting (Start-Web, looked at on each tick
# with Step-Web): first by .NET, and where that fails by Windows' own curl.exe, which does not go
# through the proxy set for the system and does its own handshake.
#
# The update: when the window opens, the launcher looks whether its project on GitHub ($selfRepo)
# has another state than the files here, and shows a button at the top right if so. Nothing is
# changed before the question behind that button is answered with yes. The look at the start can
# be turned off (the switch on the Forks tab, `updateCheck` in launcher.json): then nothing is
# asked of the network when the window opens, and "Check for updates" on the Forks tab looks for
# the launcher's own update too when it is pressed, whatever the switch says.
#   - A folder of plain files (a download). Which state is looked at depends on what was
#     downloaded: the finished package of a release (the program, without what it is built from)
#     follows the project's latest release; the code (build.ps1 and launcher-host.cs are there)
#     follows the project's newest state, as it does where there is no release. Files that are
#     that newest state are ahead of the release and left alone. GitHub's list of that state's files is
#     fetched, with the checksum Git has of each; a file here that Git would give another
#     checksum is one to fetch, and so is a missing one that the launcher runs or reads
#     (launcher*.ps1, its list launcher-forks.json, launcher.cmd, checksums\*). What a download need not have (pictures of the README, what the
#     program is built from) is not missed. Each file is fetched, checked against that checksum,
#     and only when all of them are there and right are they put in place. A file the project no
#     longer has is left.
#     A release's package first asks without GitHub's API (api.github.com answers each internet
#     address 60 times an hour, and people who share an address run out of that): the address
#     <project>/releases/latest on github.com answers with the address of the latest release,
#     which names its tag. That answer is read; the page is not gone to. A tag that is this
#     launcher's version, or an older one, ends the look there: one request, and nothing after
#     it. For a newer one the release's own list of files is fetched by its name from the
#     files that hang on that release ($selfManifest; it is written when a release is packed,
#     and names each file of the launcher with its size, its SHA-256 and the checksum Git has
#     of it, and holds the release's text). The files here are compared with it as with
#     GitHub's list, and each file fetched for the update, from the same address as before, is
#     taken only if its size, its SHA-256 and the checksum Git has of it are the ones the list
#     names: no check is weaker than it was, and one is added. The list is trusted as GitHub's
#     list is: it comes from the same release as the files, as that one comes from the same
#     repository, and whoever could change the one could change the other.
#     Where the answer names no tag, the tag is no version number, or the release has no such
#     list or one that cannot be read (the releases before 1.6.0 have none), the look goes the
#     way through the API, as it always did. The code, which follows the newest state, asks
#     the API alone.
#   - A Git checkout (.git beside this file): its remote is asked for its newest commit, and the
#     update is `git pull --ff-only`. A checkout that is ahead of its remote needs none, and one
#     with changes of its own is left to its owner.
#   - The launcher inside a fork (scripts\ of a checkout with a Cargo.toml): nothing; it comes
#     with that fork.
# What a release says of itself (its text on GitHub) is shown with the question, the part in the
# language the window is in: a release's text has a part under "## Deutsch" and one under
# "## English"; one without such parts is shown whole.
# What is sent for it is the request itself: the project's name, nothing of this computer.
# -SelfUpdate check says what there is without a window; -SelfUpdate apply does it without asking.

$script:selfRepo = 'DismalWraps/VIctory-Launcher'
# (Where that project is asked: its releases, its files as they are in one state, and GitHub's API.)
$script:selfWeb = @{ releases = "https://github.com/$($script:selfRepo)/releases"; raw = "https://raw.githubusercontent.com/$($script:selfRepo)"; api = "https://api.github.com/repos/$($script:selfRepo)" }
# (A release's own list of its files: of the same name on every release, since it is asked for by name.)
$script:selfManifest = 'VIctory-Launcher-manifest.json'
$script:self = $null      # what the last look found: kind, files (path and checksum each), theirs, error
$script:selfAsk = $null   # the look on its way
$script:selfDone = $null  # an update a step made, to be said once that step is over
$script:selfAsked = $false  # the look on its way was asked for with a button: what it finds is said in the lines

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            selfButton = 'Launcher-Update'; selfTipFiles = 'Im neuesten Stand auf GitHub sind {0} Dateien des Launchers anders als hier. Klicken, um sie zu holen.'; selfTipGit = 'Auf GitHub liegt ein neuerer Stand des Launchers ({0}). Klicken, um ihn zu holen.'
            askSelfTitle = 'Launcher aktualisieren?'
            askSelfFiles = 'Auf GitHub ({0}) sind {1} Dateien des Launchers anders als hier:{4}{2}{4}{4}Sie werden heruntergeladen, geprüft und in {3} ersetzt; eigene Änderungen an diesen Dateien gehen dabei verloren. Einstellungen, Spielstände, Verlauf und Forks bleiben, wie sie sind.'
            askSelfNotes = '{0}{4}{4}{1}{4}{4}{2} Dateien werden heruntergeladen, geprüft und in {3} ersetzt; eigene Änderungen an ihnen gehen dabei verloren. Einstellungen, Spielstände, Verlauf und Forks bleiben, wie sie sind.'
            askSelfGit = 'Auf GitHub liegt ein neuerer Stand des Launchers ({0}). Er wird mit „git pull“ nach {1} geholt. Einstellungen, Spielstände, Verlauf und Forks bleiben, wie sie sind.'
            askSelfYes = 'Aktualisieren'; askSelfNo = 'Nicht jetzt'; selfMore = '… und {0} weitere'
            selfGet = 'Hole {0} …'; selfDone = 'Launcher aktualisiert: {0} Dateien ersetzt.'; selfFailed = 'Das Update des Launchers ist nicht gelungen: {0} Es wurde nichts verändert.'
            selfDirty = 'Der Launcher hier ist ein Git-Checkout mit eigenen Änderungen: bitte selbst mit Git aktualisieren.'; selfBusy = 'Das Update des Launchers geht erst, wenn kein Schritt und kein Spiel mehr läuft.'
            selfNoGit = 'Git wurde nicht gefunden: der Launcher hier ist ein Git-Checkout und wird mit Git aktualisiert.'
            askRestartTitle = 'Launcher neu starten?'; askRestart = 'Der neue Stand gilt ab dem nächsten Start des Launchers.'; askRestartYes = 'Jetzt neu starten'; askRestartNo = 'Später'
            hPad = 'CONTROLLER'; pad = 'PlayStation-Controller als Xbox-Controller'
            padTag = 'Für DualShock 4 und DualSense: Vor jedem Start legt der Launcher einen quelloffenen Zusatz aus einem anderen Projekt (xinput1_4.dll, GPL-3.0-or-later) neben das Programm des Forks. Er wird beim ersten Einschalten nach einer Frage einmal von den Releases des Launchers geholt und geprüft. Forks, die PlayStation-Controller selbst lesen, brauchen ihn nicht; mehr sagt der Tooltip.'
            padTip = 'Der Zusatz ist pad-bridge aus dem Projekt VILauncher (GPL-3.0-or-later), unverändert aus dessen Quelltext gebaut; er hängt als pad-bridge-2.zip an den Releases des Launchers auf GitHub und wird mit seiner Prüfsumme (SHA-256) verglichen. Er hilft nur bei PS4- und PS5-Controllern (USB oder Bluetooth): Xbox-Controller gehen ohne ihn, Tastatur und Maus sind Sache des Forks, und Forks, die PlayStation-Controller selbst lesen, brauchen ihn nicht. Manche Virenscanner sehen bei einer DLL dieses Namens neben einem Programm genauer hin. Ausschalten nimmt die Datei überall wieder weg, wo der Launcher sie hingelegt hat.'
            padRemove = 'Zusatz entfernen'; padRemoveTip = 'Löscht das geholte Paket aus {0} (und schaltet die Einstellung vorher aus).'
            askPadTitle = 'Zusatz für PlayStation-Controller holen?'
            askPad = 'Der Launcher holt einmal {0} von{3}{1}{3}{3}und nimmt die Datei nur an, wenn ihre Prüfsumme (SHA-256) stimmt. Sie enthält xinput1_4.dll: einen quelloffenen Zusatz aus einem anderen Projekt (pad-bridge aus VILauncher, GPL-3.0-or-later; Lizenz, Hinweise und Quelltext liegen im Paket). Ausgepackt wird nach{3}{2}{3}{3}Vor jedem Start legt der Launcher die DLL dann neben das Programm des gewählten Forks; sie zeigt dem Spiel DualShock 4, DualSense und DualSense Edge als Xbox-Controller. Manche Virenscanner sehen bei einer DLL dieses Namens neben einem Programm genauer hin. Ausschalten nimmt sie überall wieder weg.'
            askPadYes = 'Holen und einschalten'; padPick = '{0} wählen'
            padFetching = 'Hole {0} …'; padFetchFailed = '! Der Controller-Zusatz wurde nicht angenommen: {0}'
            padFetchingBar = 'Controller-Zusatz holen: {0}'; padFetchingTag = 'Wird gerade geholt; der Schalter lässt sich erst danach wieder umlegen. Das Fenster bleibt währenddessen bedienbar.'
            webSlow = 'keine Antwort innerhalb von {0} Sekunden'
            askPadPickTitle = 'Paket von Hand wählen?'
            askPadPick = 'Der Zusatz ließ sich nicht holen:{3}{0}{3}{3}Das kann am Netz liegen, an einer Firewall-Regel für den Launcher, oder das Paket hängt an diesem Release nicht. Wenn du {1} schon hast (es hängt an den Releases unter {2}), kannst du die Datei jetzt wählen. Sie wird mit derselben Prüfsumme geprüft.'
            askPadPickYes = 'Datei wählen'
            padBadZip = 'Die Datei hat nicht die erwartete Prüfsumme (SHA-256 {0}, erwartet {1}).'; padBadDll = 'Die xinput1_4.dll des Pakets hat nicht die erwartete Prüfsumme.'; padBadEntry = 'Ein Eintrag des Pakets führt aus seinem Ordner hinaus: {0}'
            padOn = 'PlayStation-Controller als Xbox-Controller: eingeschaltet. Vor jedem Start legt der Launcher xinput1_4.dll neben das Programm des Forks.'
            padNotOn = 'PlayStation-Controller als Xbox-Controller: nicht eingeschaltet, nichts wurde hingelegt.'
            padOff = 'PlayStation-Controller als Xbox-Controller: ausgeschaltet. xinput1_4.dll aus {0} Ordnern entfernt.'; padOffLeft = 'Nicht entfernt (nicht die Datei des Launchers, oder gerade in Benutzung): {0}'
            padPackGone = 'Controller-Zusatz entfernt: {0}'
            padLaid = 'Controller-Zusatz: xinput1_4.dll neben {0} gelegt.'; padThere = 'Controller-Zusatz: xinput1_4.dll liegt schon neben {0}.'; padLeft = 'Controller-Zusatz: nichts hingelegt. {0}'
            padWhyGone = 'Das geholte Paket ist nicht mehr da, oder nicht mehr, wie es geholt wurde: die Einstellung aus- und wieder einschalten.'
            padWhyNew = 'Es gibt ein neues Paket des Zusatzes ({0}): die Einstellung aus- und wieder einschalten, dann wird es geholt.'
            padWhy64 = '{0} ist kein 64-Bit-Programm (x64).'; padWhyNoName = '{0} nennt xinput1_4.dll nirgends: Die Datei hätte dort keine Wirkung.'
            padWhyOwn = '{0} liest PlayStation-Controller selbst und braucht den Zusatz nicht.'; padWhyOther = 'Dort liegt schon eine andere xinput1_4.dll, und die ersetzt der Launcher nicht: {0}'
            padWhyNo = 'Für diesen Ordner hast du es abgelehnt.'
            askPadLocalTitle = 'xinput1_4.dll in diesen Ordner legen?'
            askPadLocal = 'Dieser Fork liegt in einem Ordner von dir, den der Launcher nicht angelegt hat:{1}{0}{1}{1}Soll der Launcher den Controller-Zusatz (xinput1_4.dll) dort neben das Programm legen? Gefragt wird für diesen Ordner nur dieses eine Mal. Ausschalten der Einstellung nimmt die Datei wieder weg.'
            askPadLocalYes = 'Hinlegen'; sumPad = 'PlayStation-Controller als Xbox-Controller'
            hPadFetched = 'Controller-Zusatz geholt: {0}'; hPadOn = 'PlayStation-Controller als Xbox-Controller: ein'; hPadOff = 'PlayStation-Controller als Xbox-Controller: aus ({0} Dateien entfernt)'
            stepSelf = 'Launcher aktualisieren'; hSelf = 'Launcher aktualisiert: {0} Dateien ersetzt'; hSelfGit = 'Launcher aktualisiert (git pull)'
            hUpdates = 'LAUNCHER-UPDATES'; updateCheck = 'Beim Start nach Updates sehen'
            updateCheckTag = 'Wenn das Fenster aufgeht, fragt der Launcher GitHub, ob es von ihm einen neueren Stand gibt (er nennt dabei nur das Projekt; welche Adressen er fragt, sagt der Tooltip). Aus: Beim Start geht nichts ins Netz; „Auf Updates prüfen“ oben sieht nach, wenn du es drückst.'
            updateCheckTip = 'Das fertige Paket eines Releases fragt zuerst https://github.com/{0}/releases/latest: Die Antwort nennt das neueste Release. Ist es nicht neuer als diese Version ({1}), folgt keine weitere Anfrage. Ist es neuer, wird von den Dateien dieses Releases die Liste {2} geholt: Sie nennt die Dateien des Launchers mit ihren Prüfsummen und enthält den Text des Releases. Erst wenn du das Update annimmst, werden die Dateien selbst von raw.githubusercontent.com geholt und gegen diese Prüfsummen geprüft. Wo das nicht geht (ein Release ohne diese Liste, keine lesbare Antwort), geht es wie bisher über GitHubs Schnittstelle api.github.com, die jeder Internetadresse 60 Anfragen in der Stunde erlaubt; der Code als ZIP fragt nur sie, ein Git-Checkout fragt mit Git. Jede Anfrage nennt nur das Projekt, nichts von dir oder deinem PC.'
            selfNews = 'Vom Launcher gibt es auf GitHub einen neueren Stand: Der Knopf „Launcher-Update“ oben rechts holt ihn.'; selfCurrent = 'Der Launcher ist auf dem Stand von GitHub.'
            selfNotChecked = 'Ob es ein Update des Launchers gibt, ließ sich nicht prüfen: {0}'; selfInFork = 'Der Launcher liegt in einem Fork und kommt mit ihm: Er aktualisiert sich nicht selbst.'
        }
        en = @{
            selfButton = 'Launcher update'; selfTipFiles = '{0} of the launcher''s files are different in the latest state on GitHub. Click to fetch them.'; selfTipGit = 'GitHub has a newer state of the launcher ({0}). Click to fetch it.'
            askSelfTitle = 'Update the launcher?'
            askSelfFiles = 'On GitHub ({0}), {1} of the launcher''s files are different from those here:{4}{2}{4}{4}They are downloaded, checked and replaced in {3}; changes of your own to these files are lost. Settings, saves, history and forks stay as they are.'
            askSelfNotes = '{0}{4}{4}{1}{4}{4}{2} files are downloaded, checked and replaced in {3}; changes of your own to them are lost. Settings, saves, history and forks stay as they are.'
            askSelfGit = 'GitHub has a newer state of the launcher ({0}). It is fetched with "git pull" into {1}. Settings, saves, history and forks stay as they are.'
            askSelfYes = 'Update'; askSelfNo = 'Not now'; selfMore = '… and {0} more'
            selfGet = 'Fetching {0} …'; selfDone = 'Launcher updated: {0} files replaced.'; selfFailed = 'The launcher''s update did not work: {0} Nothing was changed.'
            selfDirty = 'The launcher here is a Git checkout with changes of its own: please update it with Git yourself.'; selfBusy = 'The launcher can be updated once no step and no game is running.'
            selfNoGit = 'Git was not found: the launcher here is a Git checkout and is updated with Git.'
            askRestartTitle = 'Restart the launcher?'; askRestart = 'The new state is used from the launcher''s next start.'; askRestartYes = 'Restart now'; askRestartNo = 'Later'
            hPad = 'PADS'; pad = 'PlayStation pads as Xbox pads'
            padTag = 'For DualShock 4 and DualSense: before each start the launcher lays an open-source add-on of another project (xinput1_4.dll, GPL-3.0-or-later) beside the fork''s program. It is fetched once from the launcher''s releases, after a question, when this is first turned on, and checked. Forks that read PlayStation pads themselves do not need it; the tooltip says more.'
            padTip = 'The add-on is pad-bridge of the project VILauncher (GPL-3.0-or-later), built from its source unchanged; it hangs on the launcher''s releases on GitHub as pad-bridge-2.zip and is compared with its checksum (SHA-256). It only helps PS4 and PS5 pads (USB or Bluetooth): Xbox pads work without it, keyboard and mouse are the fork''s own matter, and forks that read PlayStation pads themselves do not need it. Some virus scanners look twice at a DLL of that name beside a program. Turning this off removes the file wherever the launcher laid it.'
            padRemove = 'Remove add-on'; padRemoveTip = 'Deletes the package fetched from {0} (and turns the setting off first).'
            askPadTitle = 'Fetch the add-on for PlayStation pads?'
            askPad = 'The launcher fetches {0} once from{3}{1}{3}{3}and takes the file only if its checksum (SHA-256) is right. It holds xinput1_4.dll: an open-source add-on of another project (pad-bridge of VILauncher, GPL-3.0-or-later; its licence, notice and source are in the package). It is unpacked to{3}{2}{3}{3}Before each start the launcher then lays the DLL beside the program of the fork chosen; it shows the game a DualShock 4, DualSense or DualSense Edge as an Xbox pad. Some virus scanners look twice at a DLL of that name beside a program. Turning the setting off removes it everywhere again.'
            askPadYes = 'Fetch and turn on'; padPick = 'Choose {0}'
            padFetching = 'Fetching {0} …'; padFetchFailed = '! The pad add-on was not taken: {0}'
            padFetchingBar = 'Fetching the pad add-on: {0}'; padFetchingTag = 'Being fetched; the switch can be turned again once that is done. The window can be used meanwhile.'
            webSlow = 'no answer within {0} seconds'
            askPadPickTitle = 'Choose the package by hand?'
            askPadPick = 'The add-on could not be fetched:{3}{0}{3}{3}That may be the network, a firewall rule for the launcher, or the package does not hang on this release. If you have {1} already (it hangs on the releases at {2}), you can choose the file now. It is checked with the same checksum.'
            askPadPickYes = 'Choose the file'
            padBadZip = 'The file does not have the checksum expected (SHA-256 {0}, expected {1}).'; padBadDll = 'The package''s xinput1_4.dll does not have the checksum expected.'; padBadEntry = 'An entry of the package leads out of its folder: {0}'
            padOn = 'PlayStation pads as Xbox pads: on. Before each start the launcher lays xinput1_4.dll beside the fork''s program.'
            padNotOn = 'PlayStation pads as Xbox pads: not turned on, nothing was laid anywhere.'
            padOff = 'PlayStation pads as Xbox pads: off. xinput1_4.dll removed from {0} folders.'; padOffLeft = 'Not removed (not the launcher''s file, or in use just now): {0}'
            padPackGone = 'Pad add-on removed: {0}'
            padLaid = 'Pad add-on: xinput1_4.dll laid beside {0}.'; padThere = 'Pad add-on: xinput1_4.dll lies beside {0} already.'; padLeft = 'Pad add-on: nothing laid. {0}'
            padWhyGone = 'The package fetched is not there any more, or not as it was fetched: turn the setting off and on again.'
            padWhyNew = 'There is a new package of the add-on ({0}): turn the setting off and on again, and it is fetched.'
            padWhy64 = '{0} is not a 64-bit program (x64).'; padWhyNoName = '{0} names xinput1_4.dll nowhere: the file would do nothing there.'
            padWhyOwn = '{0} reads PlayStation pads itself and does not need the add-on.'; padWhyOther = 'Another xinput1_4.dll lies there already, and the launcher does not replace it: {0}'
            padWhyNo = 'You said no for this folder.'
            askPadLocalTitle = 'Lay xinput1_4.dll in this folder?'
            askPadLocal = 'This fork lies in a folder of your own that the launcher did not make:{1}{0}{1}{1}Shall the launcher lay the pad add-on (xinput1_4.dll) beside the program there? It asks this once for this folder. Turning the setting off removes the file again.'
            askPadLocalYes = 'Lay it there'; sumPad = 'PlayStation pads as Xbox pads'
            hPadFetched = 'Pad add-on fetched: {0}'; hPadOn = 'PlayStation pads as Xbox pads: on'; hPadOff = 'PlayStation pads as Xbox pads: off ({0} files removed)'
            stepSelf = 'Update the launcher'; hSelf = 'Launcher updated: {0} files replaced'; hSelfGit = 'Launcher updated (git pull)'
            hUpdates = 'LAUNCHER UPDATES'; updateCheck = 'Look for updates at start'
            updateCheckTag = 'When the window opens, the launcher asks GitHub whether there is a newer state of it (naming the project and nothing else; the tooltip says which addresses it asks). Off: nothing goes to the network at the start; "Check for updates" above looks when you press it.'
            updateCheckTip = 'The finished package of a release first asks https://github.com/{0}/releases/latest: the answer names the latest release. If that is not newer than this version ({1}), no further request follows. If it is newer, the list {2} is fetched from that release''s files: it names the launcher''s files with their checksums and holds the release''s text. Only when you take the update are the files themselves fetched from raw.githubusercontent.com and checked against those checksums. Where that does not work (a release without that list, no answer that can be read), it goes as before through GitHub''s interface api.github.com, which allows each internet address 60 requests an hour; the code as a ZIP asks that alone, and a Git checkout asks with Git. Each request names the project, and nothing of you or your PC.'
            selfNews = 'GitHub has a newer state of the launcher: the button "Launcher update" at the top right fetches it.'; selfCurrent = 'The launcher is at the state GitHub has.'
            selfNotChecked = 'Whether there is an update of the launcher could not be looked up: {0}'; selfInFork = 'The launcher lies in a fork and comes with it: it does not update itself.'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}
$historyColour.launcher = '#f6eef8'

# ---- The web ----
function Set-WebClient($client) {
    # TLS 1.2 and nothing older beside it: the servers asked take nothing older, and a system set
    # to offer the old ones first is one thing less that can go wrong.
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    # (A request made by hand keeps the name in a place of its own.)
    if ($client -is [Net.HttpWebRequest]) { $client.UserAgent = 'VIctory-Launcher' } else { $client.Headers['User-Agent'] = 'VIctory-Launcher' }
    if ($client.Proxy) { $client.Proxy.Credentials = [Net.CredentialCache]::DefaultCredentials }
}
# (The file is named without its folder: curl is started in that folder. An older curl.exe of
# Windows reads its arguments in the system's code page and loses letters such as ä or Cyrillic in
# a folder's name, as a user's name puts them into %LOCALAPPDATA%; the file's own name is plain.)
function Get-CurlLine($url, $file) {
    @('--silent', '--fail', '--location', '--max-time', '60', '--user-agent', 'VIctory-Launcher', '--output', ('"{0}"' -f (Split-Path -Leaf $file)), ('"{0}"' -f $url))
}
function Get-Curl {
    $curl = Join-Path ([Environment]::SystemDirectory) 'curl.exe'
    if (Test-Path -LiteralPath $curl) { $curl }
}
# A text asked for: what Step-Web looks at. `done` once it is there (`text`) or is not (`error`).
# With -Bytes a file's bytes in place of a text (in `text` as well), and a first way that is given
# up after `$most` seconds (the second way has its own end).
function Start-Web($url, [switch]$Bytes, $most = 0) {
    $w = @{ url = $url; text = $null; error = ''; done = $false; bytes = [bool]$Bytes; most = $most; clock = [Diagnostics.Stopwatch]::StartNew() }
    try {
        $client = New-Object Net.WebClient
        $client.Encoding = [Text.Encoding]::UTF8; Set-WebClient $client
        $w.client = $client; $w.task = if ($Bytes) { $client.DownloadDataTaskAsync($url) } else { $client.DownloadStringTaskAsync($url) }
    } catch { $w.error = $_.Exception.Message; $w.client = $null; if (-not (Start-WebOther $w)) { $w.done = $true } }
    $w
}
# The second way, where the first failed. Whether it was started.
function Start-WebOther($w) {
    $curl = Get-Curl
    if (-not $curl) { return $false }
    try {
        $w.file = Join-Path $state ('web-' + [guid]::NewGuid().ToString('n') + '.tmp')
        $p = Start-Process -FilePath $curl -ArgumentList (Get-CurlLine $w.url $w.file) -WorkingDirectory (Get-Literal $state) -WindowStyle Hidden -PassThru
        # (Asked for now, so that the exit code can be read once it has ended.)
        $null = $p.Handle
        $w.process = $p
        return $true
    } catch { return $false }
}
# Whether what was asked for with Start-Web has ended.
function Step-Web($w) {
    if ($w.done) { return $true }
    if ($w.process) {
        if (-not $w.process.HasExited) { return $false }
        # (Its failure says less than the first way's did: that one is kept.)
        if ($w.process.ExitCode -eq 0 -and (Test-Path -LiteralPath $w.file)) { try { $w.text = if ($w.bytes) { , [IO.File]::ReadAllBytes($w.file) } else { [IO.File]::ReadAllText($w.file) }; $w.error = '' } catch { $w.error = $_.Exception.Message } }
        Remove-Item -LiteralPath $w.file -ErrorAction SilentlyContinue
        $w.done = $true
        return $true
    }
    if (-not $w.task.IsCompleted) {
        # (An answer that does not come in the time given is given up: the second way is tried.)
        if ($w.most -and $w.clock -and $w.clock.Elapsed.TotalSeconds -gt $w.most) { try { $w.client.CancelAsync() } catch { } }
        return $false
    }
    if ($w.task.Status -eq 'RanToCompletion') { $w.text = $w.task.Result }
    else {
        $e = $w.task.Exception; while ($e.InnerException) { $e = $e.InnerException }; $w.error = "$($e.Message)"
        if (-not $w.error -and $w.task.IsCanceled) { $w.error = T 'webSlow' @([int]$w.most) }
    }
    $w.client.Dispose(); $w.client = $null
    if ($null -eq $w.text -and (Start-WebOther $w)) { return $false }
    $w.done = $true
    $true
}
# A file's bytes, waited for (small ones: the launcher's own).
function Get-WebBytes($url) {
    $first = ''
    try {
        $client = New-Object Net.WebClient
        try { Set-WebClient $client; return , $client.DownloadData($url) } finally { $client.Dispose() }
    } catch { $first = $_.Exception.Message; if ($_.Exception.InnerException) { $first = $_.Exception.InnerException.Message } }
    $curl = Get-Curl
    if ($curl) {
        $file = Join-Path $state ('web-' + [guid]::NewGuid().ToString('n') + '.tmp')
        try {
            $p = Start-Process -FilePath $curl -ArgumentList (Get-CurlLine $url $file) -WorkingDirectory (Get-Literal $state) -WindowStyle Hidden -PassThru -Wait
            if ($p.ExitCode -eq 0 -and (Test-Path -LiteralPath $file)) { return , [IO.File]::ReadAllBytes($file) }
        } catch { } finally { Remove-Item -LiteralPath $file -ErrorAction SilentlyContinue }
    }
    throw $first
}
# Where an address leads, asked without the window waiting and without going there (looked at on
# each tick with Step-WebWhere): `done` once it is known; `to` is the address the answer names,
# '' where it names none or there was no answer (`error`). The same two ways as for a text.
function Start-WebWhere($url) {
    $w = @{ url = $url; to = ''; error = ''; done = $false; clock = [Diagnostics.Stopwatch]::StartNew() }
    try {
        $request = [Net.WebRequest]::Create($url)
        $request.AllowAutoRedirect = $false; Set-WebClient $request
        $w.request = $request; $w.task = $request.GetResponseAsync()
    } catch { $w.error = $_.Exception.Message; $w.request = $null; if (-not (Start-WebWhereOther $w)) { $w.done = $true } }
    $w
}
# (curl does not go there either: it writes down the lines the answer begins with, which name the address.)
function Get-CurlWhereLine($url, $file) {
    @('--silent', '--max-time', '30', '--user-agent', 'VIctory-Launcher', '--output', 'NUL', '--dump-header', ('"{0}"' -f (Split-Path -Leaf $file)), ('"{0}"' -f $url))
}
# The second way, where the first got no answer. Whether it was started.
function Start-WebWhereOther($w) {
    $curl = Get-Curl
    if (-not $curl) { return $false }
    try {
        $w.file = Join-Path $state ('web-' + [guid]::NewGuid().ToString('n') + '.tmp')
        $p = Start-Process -FilePath $curl -ArgumentList (Get-CurlWhereLine $w.url $w.file) -WorkingDirectory (Get-Literal $state) -WindowStyle Hidden -PassThru
        $null = $p.Handle
        $w.process = $p
        return $true
    } catch { return $false }
}
# Whether what was asked for with Start-WebWhere has ended.
function Step-WebWhere($w) {
    if ($w.done) { return $true }
    if ($w.process) {
        if (-not $w.process.HasExited) { return $false }
        if ($w.process.ExitCode -eq 0 -and (Test-Path -LiteralPath $w.file)) {
            try { $named = @([IO.File]::ReadAllLines($w.file) | Where-Object { $_ -match '^Location:\s*\S' }); if ($named.Count) { $w.to = ($named[-1] -replace '^Location:\s*', '').Trim() }; $w.error = '' } catch { }
        }
        Remove-Item -LiteralPath $w.file -ErrorAction SilentlyContinue
        $w.done = $true
        return $true
    }
    if (-not $w.task.IsCompleted) {
        # (This way of asking has no end of its own: an answer that does not come is given up.)
        if ($w.clock.Elapsed.TotalSeconds -gt 30) { try { $w.request.Abort() } catch { } }
        return $false
    }
    $answered = $false
    if ($w.task.Status -eq 'RanToCompletion') {
        $answer = $w.task.Result
        try { $w.to = "$($answer.Headers['Location'])"; $answered = $true } finally { $answer.Close() }
    } else {
        $e = $w.task.Exception; while ($e.InnerException) { $e = $e.InnerException }
        $w.error = "$($e.Message)"
        # (A server that answered, if with an error, has said what there is to say: not asked a second time.)
        if ($e -is [Net.WebException] -and $e.Response) { $answered = $true; $e.Response.Close() }
    }
    $w.request = $null
    if (-not $answered -and (Start-WebWhereOther $w)) { return $false }
    $w.done = $true
    $true
}
# The same, waited for (for the lines without a window).
function Get-WebWhere($url) {
    $w = Start-WebWhere $url
    while (-not (Step-WebWhere $w)) { Start-Sleep -Milliseconds 50 }
    $w.to
}

# ---- What there is ----
# How the launcher lies here: 'fork' (a part of a fork), 'git' (a checkout of its own) or 'files'.
function Get-SelfKind {
    $above = Split-Path $PSScriptRoot
    if ((Split-Path $PSScriptRoot -Leaf) -eq 'scripts' -and (Test-Path -LiteralPath (Join-Path $above 'Cargo.toml'))) { return 'fork' }
    if (Test-Path -LiteralPath (Join-Path $PSScriptRoot '.git')) { return 'git' }
    'files'
}
# Whether the files here are the code (what the program is built from is there), not the finished
# package of a release.
function Test-SelfSource { -not (@('build.ps1', 'launcher-host.cs') | Where-Object { -not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $_) -PathType Leaf) }) }
function Get-SelfGit {
    if ($script:tools -and $script:tools.git) { return $script:tools.git }
    $c = Get-Command 'git.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($c) { return $c.Source }
    foreach ($p in "$env:ProgramFiles\Git\cmd\git.exe", "${env:ProgramFiles(x86)}\Git\cmd\git.exe", "$env:LOCALAPPDATA\Programs\Git\cmd\git.exe") { if (Test-Path -LiteralPath $p -PathType Leaf) { return $p } }
}
# The checksum Git has of a file with these bytes.
function Get-BlobId([byte[]]$bytes) {
    $head = [Text.Encoding]::ASCII.GetBytes("blob $($bytes.Length)`0")
    $sha = [Security.Cryptography.SHA1]::Create()
    try {
        [void]$sha.TransformBlock($head, 0, $head.Length, $null, 0)
        [void]$sha.TransformFinalBlock($bytes, 0, $bytes.Length)
        -join ($sha.Hash | ForEach-Object { $_.ToString('x2') })
    } finally { $sha.Dispose() }
}
# Whether a path a list names is a plain one inside the launcher's folder.
function Test-SelfPath($path) { "$path" -match '^[A-Za-z0-9_.][A-Za-z0-9_. /-]*$' -and -not "$path".Contains('..') -and "$path" -notmatch '(^|/)\.git(/|$)' }
# Which of the files a list names (each with its path and, as `sha`, the checksum Git has of it)
# are not here as they are there: the list's own entries of those files.
function Compare-SelfList($entries) {
    $differs = @()
    foreach ($e in @($entries)) {
        $path = "$($e.path)"
        if (-not (Test-SelfPath $path) -or "$($e.sha)" -notmatch '^[0-9a-f]{40}$') { continue }
        $file = Join-Path $PSScriptRoot ($path -replace '/', '\')
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
            # (Missing: fetched if the launcher runs or reads it; a download need not have the rest.)
            if ($path -match '^launcher[^/]*\.ps1$|^launcher-forks\.json$|^launcher\.cmd$|^checksums/[^/]+$') { $differs += $e }
            continue
        }
        $same = $false
        try { $same = (Get-BlobId ([IO.File]::ReadAllBytes($file))) -eq "$($e.sha)" } catch { }
        if (-not $same) { $differs += $e }
    }
    $differs
}
# The same for the project's files in one state (GitHub's list of them, as its API answers).
function Compare-Self($json) {
    $tree = ConvertFrom-Json $json
    if ($null -eq $tree.tree) { throw 'GitHub''s answer is not a list of files.' }
    if ($tree.truncated) { throw 'GitHub''s list of files came cut off.' }
    Compare-SelfList @(@($tree.tree) | Where-Object { $_.type -eq 'blob' } | ForEach-Object { @{ path = "$($_.path)"; sha = "$($_.sha)" } })
}
function Get-SelfTreeUrl($ref) { "$($script:selfWeb.api)/git/trees/$($ref)?recursive=1" }
function Get-SelfReleaseUrl { "$($script:selfWeb.api)/releases/latest" }
# Without the API: the address that answers with the latest release's own, and the two a
# release's list of files is asked for at (that release's files first, then the latest one's).
function Get-SelfLatestUrl { "$($script:selfWeb.releases)/latest" }
function Get-SelfManifestUrls($tag) { "$($script:selfWeb.releases)/download/$tag/$($script:selfManifest)", "$($script:selfWeb.releases)/latest/download/$($script:selfManifest)" }
# The tag in the address of a release's page (…/releases/tag/<tag>): '' where it is not such an address.
function Read-SelfTag($to) {
    if ("$to" -match '/releases/tag/([A-Za-z0-9][A-Za-z0-9._-]*)$' -and -not $matches[1].Contains('..')) { $matches[1] } else { '' }
}
# Whether the release with that tag is newer than the launcher here. Nothing ($null) where one of
# the two is not a version number: then it cannot be told this way, and the files are compared.
function Test-SelfNewer($tag) {
    $theirs = $null; $ours = $null
    if (-not [version]::TryParse(("$tag" -replace '^v', ''), [ref]$theirs) -or -not [version]::TryParse("$launcherVersion", [ref]$ours)) { return $null }
    $theirs -gt $ours
}
# A release's own list of its files, from its text: the release's text (`notes`) and the files,
# each with its path, its size, its SHA-256 and the checksum Git has of it (`sha`, as in GitHub's
# list). Nothing ($null) where it is not the list of the release asked for, or not such a list in
# every part: a list is used whole or not at all.
function Read-SelfManifest($json, $tag) {
    try { $list = ConvertFrom-Json ("$json".TrimStart([char]0xFEFF)) } catch { return $null }
    if (-not $list -or "$($list.tag)" -cne "$tag" -or -not @($list.files).Count) { return $null }
    $files = @()
    foreach ($e in @($list.files)) {
        if (-not (Test-SelfPath "$($e.path)") -or "$($e.blob)" -cnotmatch '^[0-9a-f]{40}$' -or "$($e.sha256)" -cnotmatch '^[0-9a-f]{64}$' -or "$($e.size)" -notmatch '^[0-9]{1,9}$') { return $null }
        $files += @{ path = "$($e.path)"; sha = "$($e.blob)"; sha256 = "$($e.sha256)"; size = [int]"$($e.size)" }
    }
    @{ tag = "$tag"; notes = "$($list.notes)"; files = $files }
}
# The same fetched and waited for (for the lines without a window): from the first of its
# addresses that has one that can be read; nothing where none has.
function Get-SelfManifest($tag) {
    foreach ($url in @(Get-SelfManifestUrls $tag)) {
        $list = try { Read-SelfManifest ([Text.Encoding]::UTF8.GetString((Get-WebBytes $url))) $tag } catch { $null }
        if ($list) { return $list }
    }
}
# Whether the bytes fetched for a file are the file its list names: by the checksum Git has of it,
# and where the list is a release's own, by its size and its SHA-256 as well.
function Test-SelfFile($f, [byte[]]$bytes) {
    if ((Get-BlobId $bytes) -ne $f.sha) { return $false }
    if ($f.sha256 -and ($bytes.Length -ne $f.size -or (Get-BytesSha256 $bytes) -ne $f.sha256)) { return $false }
    $true
}
# The state to look at, from GitHub's answer about the latest release: its tag, or the newest
# state of all (HEAD) where there is no release or no answer.
# What the latest release says of itself, from the same answer ('' if nothing).
function Read-SelfNotes($json) { try { "$((ConvertFrom-Json $json).body)" } catch { '' } }
# A release's text for the question: the part in the language shown (under "## Deutsch" or
# "## English"; all of it where it has no such parts), as plain lines, and not more than fits.
function Format-SelfNotes($body) {
    $text = "$body" -replace "`r", ''
    if (-not $text.Trim()) { return '' }
    $parts = [ordered]@{}; $name = ''
    foreach ($line in $text -split "`n") {
        if ($line -match '^\s*##\s+([^#].*?)\s*$') { $name = $matches[1] }
        elseif ($parts.Contains($name)) { $parts[$name] += , $line }
        else { $parts[$name] = @($line) }
        if (-not $parts.Contains($name)) { $parts[$name] = @() }
    }
    $want = if ($config.language -eq 'de') { '^(deutsch|german)\b' } else { '^(english|englisch)\b' }
    $pick = @($parts.Keys | Where-Object { $_ -match $want }) | Select-Object -First 1
    $lines = if ($pick) { @($parts[$pick]) } else { @($parts.Keys | ForEach-Object { $parts[$_] }) }
    $out = New-Object Collections.Generic.List[string]
    foreach ($line in $lines) {
        $plain = "$line" -replace '\*\*', '' -replace '`', '' -replace '^\s*#+\s*', '' -replace '^\s*[-*]\s+', '• ' -replace '\[([^\]]+)\]\([^)]+\)', '$1'
        $plain = $plain.TrimEnd()
        # (No two empty lines one after the other, none at the start.)
        if (-not $plain -and (-not $out.Count -or -not $out[$out.Count - 1])) { continue }
        $out.Add($plain)
    }
    while ($out.Count -and -not $out[$out.Count - 1]) { $out.RemoveAt($out.Count - 1) }
    $cut = $false
    while ($out.Count -gt 14) { $out.RemoveAt($out.Count - 1); $cut = $true }
    $said = $out -join "`n"
    if ($said.Length -gt 1100) { $said = $said.Substring(0, 1100).TrimEnd(); $cut = $true }
    if ($cut) { $said += "`n…" }
    $said
}
function Read-SelfRelease($json) {
    try { $tag = "$((ConvertFrom-Json $json).tag_name)" } catch { $tag = '' }
    if ($tag -match '^[A-Za-z0-9][A-Za-z0-9._-]*$' -and -not $tag.Contains('..')) { $tag } else { 'HEAD' }
}
# A Git checkout against its remote's newest commit (`$theirs`): '' if there is nothing to fetch.
function Compare-SelfGit($git, $theirs) {
    if ($theirs -notmatch '^[0-9a-f]{40}$') { return '' }
    $ours = "$(& $git -C $PSScriptRoot rev-parse HEAD 2>$null)".Trim()
    if (-not $ours -or $ours -eq $theirs) { return '' }
    # (A checkout that already has that commit behind it is ahead, not behind.)
    & $git -C $PSScriptRoot merge-base --is-ancestor $theirs HEAD 2>$null
    if ($LASTEXITCODE -eq 0) { return '' }
    $theirs.Substring(0, 7)
}
# The look. When the window opens: not for a picture, a printed line or a run that closes by
# itself, and not where it is turned off (`updateCheck` in launcher.json, the switch on the Forks
# tab): nothing is asked of the network then. With -Asked ("Check for updates" was pressed) it
# looks whatever that switch says, and what it finds is said in the lines as well (Step-Self).
function Start-SelfCheck([switch]$Asked) {
    # (The Palmline Launcher comes with its package and is updated with it: launcher-edition.ps1.)
    if ($script:edition) { return }
    if (-not $keep -or $Shot) { return }
    # (A look that is on its way already is the one whose answer is said.)
    if ($script:selfAsk) { if ($Asked) { $script:selfAsked = $true }; return }
    if (-not $Asked -and (-not $config.updateCheck -or $Prepare -or $Verify -or $MakeList -or $Start -or $Install -or $Run)) { return }
    $kind = Get-SelfKind
    if ($Asked -and $kind -eq 'fork') { Say (T 'selfInFork'); return }
    if ($Asked -and $kind -eq 'git' -and -not (Get-SelfGit)) { Say (T 'selfNoGit'); return }
    if ($kind -eq 'files') {
        # (The code follows the newest state; a release's package is first asked which release is
        # the latest, by where the address of the latest release leads: without the API.)
        $script:selfAsk = if (Test-SelfSource) { @{ kind = 'files'; ref = 'HEAD'; web = Start-Web (Get-SelfTreeUrl 'HEAD') } } else { @{ kind = 'files'; ref = ''; where = Start-WebWhere (Get-SelfLatestUrl) } }
    }
    elseif ($kind -eq 'git') {
        $git = Get-SelfGit
        if (-not $git) { return }
        try {
            $out = Join-Path $state ('web-' + [guid]::NewGuid().ToString('n') + '.tmp')
            $p = Start-Process -FilePath $git -ArgumentList '-C', ('"{0}"' -f (Get-Quotable $PSScriptRoot)), 'ls-remote', 'origin', 'HEAD' -WindowStyle Hidden -PassThru -RedirectStandardOutput $out -RedirectStandardError "$out.err"
            $null = $p.Handle
            $script:selfAsk = @{ kind = 'git'; git = $git; process = $p; out = $out }
        } catch { }
    }
    $script:selfAsked = [bool]$Asked -and [bool]$script:selfAsk
}
# (Each look of the window's timer.)
function Step-Self {
    # (What a step that updated has to ask is asked once that step is over: the question waits
    # for its answer while the timer goes on looking.)
    if ($script:selfDone -and -not $script:step) { $d = $script:selfDone; $script:selfDone = $null; Complete-Self $d.key $d.values; return }
    $a = $script:selfAsk
    if (-not $a) { return }
    if ($a.kind -eq 'files' -and $a.where) {
        # (A release's package, without the API. First which release is the latest: one that is
        # not newer than the launcher here ends the look, and nothing more is asked.)
        if (-not (Step-WebWhere $a.where)) { return }
        $tag = Read-SelfTag $a.where.to; $a.where = $null
        $newer = if ($tag) { Test-SelfNewer $tag } else { $null }
        # (No tag in the answer, or not a version number: the way through the API, as before.)
        if ($null -eq $newer) { $a.web = Start-Web (Get-SelfReleaseUrl); return }
        if ($newer) { $a.tag = $tag; $a.lists = @(Get-SelfManifestUrls $tag); $a.web = Start-Web $a.lists[0]; return }
        $script:selfAsk = $null; $script:self = @{ kind = 'files'; files = @(); theirs = ''; error = ''; ref = $tag; notes = '' }
    } elseif ($a.kind -eq 'files' -and $a.tag) {
        # (Then the newer release's own list of its files.)
        if (-not (Step-Web $a.web)) { return }
        $list = Read-SelfManifest "$($a.web.text)" $a.tag
        if (-not $list) {
            # (Not there, or not to be read: its second address, and after that the way through the API.)
            $a.lists = @($a.lists | Select-Object -Skip 1)
            if ($a.lists.Count) { $a.web = Start-Web $a.lists[0] } else { $a.tag = ''; $a.web = Start-Web (Get-SelfReleaseUrl) }
            return
        }
        $script:selfAsk = $null; $script:self = @{ kind = 'files'; files = @(Compare-SelfList $list.files); theirs = ''; error = ''; ref = $a.tag; notes = $list.notes }
    } elseif ($a.kind -eq 'files') {
        if (-not (Step-Web $a.web)) { return }
        # (First which state, then that state's files.)
        if (-not $a.ref) { $a.ref = Read-SelfRelease "$($a.web.text)"; $a.notes = Read-SelfNotes "$($a.web.text)"; $a.web = Start-Web (Get-SelfTreeUrl $a.ref); return }
        if ($a.found) {
            # (The files here differ from the release: if they are the project's newest state,
            # they are ahead of that release, and there is nothing to fetch.)
            if ($null -ne $a.web.text) { try { if (-not @(Compare-Self $a.web.text).Count) { $a.found.files = @() } } catch { } }
            $script:selfAsk = $null; $script:self = $a.found
        } else {
            $found = @{ kind = 'files'; files = @(); theirs = ''; error = $a.web.error; ref = $a.ref; notes = "$($a.notes)" }
            if ($null -ne $a.web.text) { try { $found.files = @(Compare-Self $a.web.text) } catch { $found.error = $_.Exception.Message } }
            if ($found.files.Count -and $a.ref -ne 'HEAD') { $a.found = $found; $a.web = Start-Web (Get-SelfTreeUrl 'HEAD'); return }
            $script:selfAsk = $null; $script:self = $found
        }
    } else {
        if (-not $a.process.HasExited) { return }
        $script:selfAsk = $null
        $found = @{ kind = 'git'; files = @(); theirs = ''; error = ''; git = $a.git }
        try { if ($a.process.ExitCode -eq 0) { $found.theirs = Compare-SelfGit $a.git ("$(Get-Content -LiteralPath $a.out -TotalCount 1)" -split '\s+')[0] } } catch { $found.error = $_.Exception.Message }
        Remove-Item -LiteralPath $a.out, "$($a.out).err" -ErrorAction SilentlyContinue
        $script:self = $found
    }
    Show-Self
    # (Asked for with a button: what came of it is said, also where that is nothing new.)
    if ($script:selfAsked) {
        $script:selfAsked = $false
        Say $(if (Test-SelfNews) { T 'selfNews' } elseif ($script:self.error) { T 'selfNotChecked' @($script:self.error) } else { T 'selfCurrent' })
    }
}
# (The switch on the Forks tab: whether the launcher looks for its own update when the window opens.)
function Show-UpdateCheck {
    $ui.HUpdates.Text = T 'hUpdates'
    $ui.UpdateCheck.Content = T 'updateCheck'; $ui.UpdateCheck.Tag = T 'updateCheckTag'; $ui.UpdateCheck.ToolTip = New-Tip (T 'updateCheckTip' @($script:selfRepo, $launcherVersion, $script:selfManifest)); $ui.UpdateCheck.IsChecked = [bool]$config.updateCheck
}
function Test-SelfNews { $script:self -and ($script:self.files.Count -or $script:self.theirs) }
function Show-Self {
    $b = $ui.SelfUpdate
    if (-not (Test-SelfNews)) { $b.Visibility = 'Collapsed'; return }
    $b.Content = T 'selfButton'
    $b.ToolTip = if ($script:self.kind -eq 'git') { T 'selfTipGit' @($script:self.theirs) } else { T 'selfTipFiles' @($script:self.files.Count) }
    $b.Visibility = 'Visible'
}

# ---- The update ----
# The files named are fetched and checked, and only then put in place, all of them or none: each
# new file is written beside the one it replaces (<name>.<process>.new, so on the same drive),
# then each old one is moved aside (<name>.<process>.old) and the new one takes its name. Where
# one of these fails, what was done is undone and the files are as they were; no launcher is left
# half new. Every path goes through .NET, which takes any letter in a user's or a folder's name
# (ä, ö, ü, Cyrillic). A file that runs can be moved aside but not removed: its .old stays until
# the next update finds it. How many.
function Update-SelfFiles($files, $ref, $say = $null) {
    $mark = ".$PID"
    $plan = New-Object Collections.Generic.List[object]
    try {
        foreach ($f in $files) {
            if ($say) { & $say $f.path }
            $bytes = Get-WebBytes ("$($script:selfWeb.raw)/$ref/" + [Uri]::EscapeUriString($f.path))
            if (-not (Test-SelfFile $f $bytes)) { throw $(if ($f.sha256) { "$($f.path) came other than the release's list of its files says." } else { "$($f.path) came other than GitHub's list says (the project may just have changed: try again)." }) }
            $to = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot ($f.path -replace '/', '\')))
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($to))
            # (What an update before left of this file, where it was running then.)
            $leaf = [IO.Path]::GetFileName($to)
            foreach ($left in @(Get-ChildItem -LiteralPath ([IO.Path]::GetDirectoryName($to)) -File -Filter "$leaf.*.old" -ErrorAction SilentlyContinue)) { if ($left.Name -match "^$([regex]::Escape($leaf))\.\d+\.old$") { try { $left.Delete() } catch { } } }
            $one = @{ to = $to; new = "$to$mark.new"; old = "$to$mark.old"; had = [IO.File]::Exists($to); moved = $false; placed = $false }
            $plan.Add($one)
            [IO.File]::WriteAllBytes($one.new, $bytes)
        }
        try {
            foreach ($one in $plan) {
                if ($one.had) { if ([IO.File]::Exists($one.old)) { [IO.File]::Delete($one.old) }; [IO.File]::Move($one.to, $one.old); $one.moved = $true }
                [IO.File]::Move($one.new, $one.to); $one.placed = $true
            }
        } catch {
            # (Undone, the last first.)
            for ($i = $plan.Count - 1; $i -ge 0; $i--) {
                $one = $plan[$i]
                try { if ($one.placed) { [IO.File]::Delete($one.to) }; if ($one.moved) { [IO.File]::Move($one.old, $one.to) } } catch { }
            }
            throw
        }
        foreach ($one in $plan) { if ($one.moved) { try { [IO.File]::Delete($one.old) } catch { } } }
    } finally { foreach ($one in $plan) { try { if ([IO.File]::Exists($one.new)) { [IO.File]::Delete($one.new) } } catch { } } }
    @($files).Count
}
# The launcher again, once this one has closed: its program is made anew first if there is one
# and what it is built from (it cannot be while it runs), then launcher.cmd opens what there is.
function Restart-Self {
    $root = $PSScriptRoot -replace "'", "''"
    $do = "Wait-Process -Id $PID -ErrorAction SilentlyContinue; "
    if (-not (@('VIctory-Launcher.exe', 'build.ps1', 'launcher-host.cs') | Where-Object { -not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $_)) })) { $do += "try { & '$root\build.ps1' | Out-Null } catch { }; " }
    $do += "Start-Process -FilePath '$root\launcher.cmd' -WorkingDirectory ([Management.Automation.WildcardPattern]::Escape('$root')) -WindowStyle Hidden"
    # (As -EncodedCommand: the folder goes over whole, whatever letters, quotes or signs its name has.)
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($do))
    Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-EncodedCommand', $encoded -WindowStyle Hidden
    $window.Close()
}
function Complete-Self($key, $values) {
    $script:self = $null; Show-Self
    Add-History 'launcher' $key $values
    if (Show-Ask (T 'askRestartTitle') (T 'askRestart') (T 'askRestartYes') (T 'askRestartNo')) { Restart-Self }
}
# The button: asks, and does it.
function Invoke-SelfUpdate {
    if (-not (Test-SelfNews)) { return }
    if ($script:session -or $script:step -or $script:queue.Count) { Say (T 'selfBusy'); return }
    $s = $script:self
    $where = "github.com/$($script:selfRepo)"
    if ($s.ref -and $s.ref -ne 'HEAD') { $where += ", $($s.ref)" }
    if ($s.kind -eq 'git') {
        if ("$(& $s.git -C $PSScriptRoot status --porcelain --untracked-files=no 2>$null)".Trim()) { Say (T 'selfDirty'); return }
        if (-not (Show-Ask (T 'askSelfTitle') (T 'askSelfGit' @($s.theirs, $PSScriptRoot)) (T 'askSelfYes') (T 'askSelfNo'))) { return }
        $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepSelf'; exe = $s.git; args = @('pull', '--ff-only', '--progress'); dir = $PSScriptRoot; then = { param($step) $script:selfDone = @{ key = 'hSelfGit'; values = @() } } })
        return
    }
    $names = @($s.files | Select-Object -First 8 | ForEach-Object { "  $($_.path)" })
    if ($s.files.Count -gt 8) { $names += '  ' + (T 'selfMore' @($s.files.Count - 8)) }
    # (With what the release says of itself, if it says something: that is why to update.)
    $notes = Format-SelfNotes $s.notes
    $asked = if ($notes) { T 'askSelfNotes' @($where, $notes, $s.files.Count, $PSScriptRoot, "`n") } else { T 'askSelfFiles' @($where, $s.files.Count, ($names -join "`n"), $PSScriptRoot, "`n") }
    if (-not (Show-Ask (T 'askSelfTitle') $asked (T 'askSelfYes') (T 'askSelfNo'))) { return }
    $window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        $n = Update-SelfFiles $s.files $s.ref { param($path) Say (T 'selfGet' @($path)); $window.Dispatcher.Invoke([Action] { }, [Windows.Threading.DispatcherPriority]::Background) }
        Say (T 'selfDone' @($n))
    } catch { Say (T 'selfFailed' @($_.Exception.Message)); return } finally { $window.Cursor = $null }
    Complete-Self 'hSelf' @($n)
}
# -SelfUpdate check | apply: the same without a window, said in lines.
function Invoke-SelfLine($what) {
    $kind = Get-SelfKind
    if ($kind -eq 'fork') { 'part of a fork: it is updated with that fork'; return }
    if ($kind -eq 'git') {
        $git = Get-SelfGit
        if (-not $git) { 'a Git checkout, and Git was not found'; return }
        $theirs = Compare-SelfGit $git ("$(& $git -C $PSScriptRoot ls-remote origin HEAD 2>$null | Select-Object -First 1)" -split '\s+')[0]
        if (-not $theirs) { 'up to date (a Git checkout)'; return }
        "newer on the remote: $theirs"
        if ($what -ne 'apply') { return }
        if ("$(& $git -C $PSScriptRoot status --porcelain --untracked-files=no 2>$null)".Trim()) { 'not updated: the checkout has changes of its own'; return }
        & $git -C $PSScriptRoot pull --ff-only 2>&1 | ForEach-Object { "$_" }
        return
    }
    $source = Test-SelfSource
    "the files here are $(if ($source) { 'the code: they follow the newest state' } else { 'the package of a release: they follow the latest release' })"
    $list = $null
    if (-not $source) {
        # (A release's package, without the API: which release is the latest, and if it is newer, its own list of its files.)
        $tag = Read-SelfTag (Get-WebWhere (Get-SelfLatestUrl))
        $newer = if ($tag) { Test-SelfNewer $tag } else { $null }
        if ($null -ne $newer -and -not $newer) { "up to date: the latest release is $tag, and the launcher here is $launcherVersion"; return }
        if ($newer) { $list = Get-SelfManifest $tag }
    }
    if ($list) {
        $ref = $list.tag; $notes = $list.notes
        $where = "github.com/$($script:selfRepo), release $ref"
        $files = @(Compare-SelfList $list.files)
        if (-not $files.Count) { "up to date with $where"; return }
    } else {
        # (The way through the API: for the code, and where the other one led nowhere.)
        $release = if ($source) { '' } else { try { [Text.Encoding]::UTF8.GetString((Get-WebBytes (Get-SelfReleaseUrl))) } catch { '' } }
        $ref = if ($release) { Read-SelfRelease $release } else { 'HEAD' }
        $notes = Read-SelfNotes $release
        $where = "github.com/$($script:selfRepo), $(if ($ref -eq 'HEAD') { 'its newest state' } else { "release $ref" })"
        try { $files = @(Compare-Self ([Text.Encoding]::UTF8.GetString((Get-WebBytes (Get-SelfTreeUrl $ref))))) } catch { "not checked: $($_.Exception.Message)"; return }
        if (-not $files.Count) { "up to date with $where"; return }
        if ($ref -ne 'HEAD') {
            $newest = try { @(Compare-Self ([Text.Encoding]::UTF8.GetString((Get-WebBytes (Get-SelfTreeUrl 'HEAD'))))) } catch { @(1) }
            if (-not $newest.Count) { "ahead of $($where): the files here are the project's newest state"; return }
        }
    }
    "against $where"
    foreach ($f in $files) { "differs: $($f.path)" }
    foreach ($line in ((Format-SelfNotes $notes) -split "`n")) { if ($line) { "says: $line" } }
    if ($what -ne 'apply') { return }
    try { "replaced $(Update-SelfFiles $files $ref) files" } catch { "not updated, nothing changed: $($_.Exception.Message)" }
}

$ui.SelfUpdate = $window.FindName('SelfUpdate')
$ui.SelfUpdate.Add_Click({ Invoke-SelfUpdate })
$ui.UpdateCheck.Add_Click({ param($from, $e) $config.updateCheck = [bool]$from.IsChecked; Save-Config })

# ---- PlayStation pads as Xbox pads: an add-on fetched on request ----
# A runtime of this family reads pads through Windows' XInput, which knows Xbox pads only. The
# add-on is a file xinput1_4.dll that a program loads from its own folder in place of Windows'
# own: Xbox pads go through to Windows' XInput as they are, and a DualShock 4, DualSense or
# DualSense Edge (USB or Bluetooth) is read from HID and shown as an Xbox pad in a slot that is
# free. It is another project's work (pad-bridge of VILauncher, GPL-3.0-or-later), built from its
# source unchanged, and no part of the launcher's files: the package (the DLL, its licence, its
# notice and its source) hangs on the launcher's releases on GitHub and is fetched once, when the
# setting is turned on for the first time and the question then is answered with yes. Nothing is
# fetched before that. The package is taken only if its SHA-256 is the one written down here,
# and the DLL in it only if its SHA-256 is; it is unpacked to pad-bridge\<version> in the
# launcher's own folder. Where the fetch fails, the package can be chosen by hand, and is checked
# the same.
# While the setting is on, a start lays the DLL beside the program that is about to be started
# (Set-Pad): only beside a 64-bit program that names xinput1_4.dll (in another one it would do
# nothing), not beside one that reads Sony pads itself, never in place of a file of that name
# that is not this one, and in a folder of the user's own only after a question asked once for
# that folder. It is written under another name and renamed, and nothing that goes wrong with it
# stops the start. The folders it was laid in are kept (padDirs in launcher.json); turning the
# setting off removes the file from each of them, if it is still this file. The package stays
# until "Remove add-on" is pressed.
$script:padPack = @{ file = 'pad-bridge-2.zip'; version = '2'; zip = '3e3ef7e370f02d49564f614c370177bffd73b0ac6b2e14fbe66e5f690e930289'; name = 'xinput1_4.dll'; dll = 'e4de88cc7112462dcb1fc2f914c70710c35c9efe3a7a4d7e56057de930ba319f'; size = 226304 }
# (The DLLs of earlier packages, by their size and SHA-256: one of them beside a program still counts as
# the add-on's, so a start puts the new one in its place and turning the setting off removes it.)
$script:padOlder = @(@{ version = '1'; dll = '39ceb6078ef93c943d74fa5aa6f41f2f577ceeecae2a83d81fb863ffa88e2075'; size = 226816 })
# (Where the launcher's releases are: the package is asked for from the release of this version first, then from the latest.)
$script:padBase = "https://github.com/$($script:selfRepo)/releases"
foreach ($k in 'padDirs', 'padAsked', 'padNot') { $config[$k] = @($config[$k] | Where-Object { "$_" } | ForEach-Object { "$_" }) }
$config.pad = [bool]$config.pad
function Get-PadDir { Join-Path $state "pad-bridge\$($script:padPack.version)" }
function Get-PadUrls { "$($script:padBase)/download/v$launcherVersion/$($script:padPack.file)", "$($script:padBase)/latest/download/$($script:padPack.file)" }
function Get-BytesSha256([byte[]]$bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant() } finally { $sha.Dispose() }
}
# Whether `$file` is the add-on's DLL as it is written down here (its size and SHA-256); with -Older,
# also the DLL of an earlier package ($script:padOlder).
function Test-PadOurs($file, [switch]$Older) {
    $known = @($script:padPack); if ($Older) { $known += @($script:padOlder) }
    try {
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return $false }
        $length = (New-Object IO.FileInfo $file).Length
        $fits = @($known | Where-Object { $_.size -eq $length })
        if (-not $fits.Count) { return $false }
        $has = Get-BytesSha256 ([IO.File]::ReadAllBytes($file))
        [bool]@($fits | Where-Object { $_.dll -eq $has }).Count
    } catch { $false }
}
function Test-PadThere { Test-PadOurs (Join-Path (Get-PadDir) $script:padPack.name) }
# The package's bytes checked and unpacked into the launcher's folder ('' if that worked, else why
# not). Nothing of it is trusted before its SHA-256 is the one written down; no entry may leave
# the folder it is unpacked to, and the DLL in it has to have its SHA-256 too.
function Install-PadPack([byte[]]$bytes) {
    $stage = ''
    try {
        $has = Get-BytesSha256 $bytes
        if ($has -ne $script:padPack.zip) { return T 'padBadZip' @($has, $script:padPack.zip) }
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
        $final = Get-PadDir; $stage = "$final.new-$PID"
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction Stop }
        [void][IO.Directory]::CreateDirectory($stage)
        $full = [IO.Path]::GetFullPath($stage).TrimEnd('\') + '\'; $unfit = [IO.Path]::GetInvalidFileNameChars()
        $archive = New-Object IO.Compression.ZipArchive (New-Object IO.MemoryStream (, $bytes)), ([IO.Compression.ZipArchiveMode]::Read)
        try {
            foreach ($entry in $archive.Entries) {
                $path = "$($entry.FullName)".Replace('\', '/')
                if (-not $path -or $path.EndsWith('/')) { continue }
                $parts = @($path -split '/')
                if ($path.StartsWith('/') -or $path.Contains(':') -or @($parts | Where-Object { -not "$_".Trim() -or "$_".Trim('.') -eq '' -or "$_".IndexOfAny($unfit) -ge 0 }).Count) { throw (T 'padBadEntry' @($entry.FullName)) }
                $to = [IO.Path]::GetFullPath([IO.Path]::Combine($stage, ($parts -join '\')))
                if (-not $to.StartsWith($full, [StringComparison]::OrdinalIgnoreCase)) { throw (T 'padBadEntry' @($entry.FullName)) }
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($to))
                [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $to, $false)
            }
        } finally { $archive.Dispose() }
        if (-not (Test-PadOurs (Join-Path $stage $script:padPack.name))) { throw (T 'padBadDll') }
        if (Test-Path -LiteralPath $final) { Remove-Item -LiteralPath $final -Recurse -Force -ErrorAction Stop }
        [IO.Directory]::Move($stage, $final); $stage = ''
        ''
    } catch {
        $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }
        "$($e.Message)".Trim()
    } finally {
        # (What was unpacked and not taken goes, and with it the folder around it if nothing else is in it.)
        try {
            if ($stage -and (Test-Path -LiteralPath $stage)) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction Stop }
            $around = Join-Path $state 'pad-bridge'
            if ((Test-Path -LiteralPath $around -PathType Container) -and -not @([IO.Directory]::GetFileSystemEntries($around)).Count) { [IO.Directory]::Delete($around) }
        } catch { }
    }
}
# The package chosen by hand: the file's path ('' if none was chosen).
function Get-PadPick {
    $d = New-Object System.Windows.Forms.OpenFileDialog
    $d.Filter = T 'zipFilter'; $d.Title = T 'padPick' @($script:padPack.file); $d.FileName = $script:padPack.file
    if ($d.ShowDialog() -eq 'OK') { $d.FileName } else { '' }
}
# The switch turned on. With the package there already: on. Else the question what is fetched and
# from where; then the fetch, beside the window (Start-PadFetch): the window goes on meanwhile,
# and the switch waits for it.
function Enable-Pad {
    if ($script:padFetch) { Show-Pad; return }
    if (Test-PadThere) { Complete-PadOn; return }
    # (A picture or a printed line asks nobody and fetches nothing.)
    if ($Shot -or $PrintStart) { $config.pad = $false; Show-Pad; return }
    $urls = @(Get-PadUrls)
    if (-not (Show-Ask (T 'askPadTitle') (T 'askPad' @($script:padPack.file, $urls[0], (Get-PadDir), "`n")) (T 'askPadYes') (T 'askNo'))) { $config.pad = $false; Show-Pad; return }
    Say (T 'padFetching' @($script:padPack.file))
    Start-PadFetch
}
# The package asked for from its addresses one after the other, as the launcher's other texts are
# (Start-Web, two ways each): the timer looks at it (Step-PadFetch), and the bar under the steps
# says that it is fetched. What came is checked and unpacked as before (Install-PadPack); a
# package that is not the one written down, or no answer, leads to the next address.
$script:padFetch = $null
function Start-PadFetch {
    # (The Palmline Launcher has no pad add-on: it lives on the Forks tab, which it does not have.)
    if ($script:edition) { return }
    $urls = @(Get-PadUrls)
    $script:padFetch = @{ urls = $urls; at = 0; why = ''; web = (Start-Web $urls[0] -Bytes -most 120); began = Get-Date }
    Show-Pad
}
# (Each look of the window's timer.) Whether nothing is being fetched (any more).
function Step-PadFetch {
    $f = $script:padFetch
    if (-not $f) { return $true }
    if (-not (Step-Web $f.web)) {
        # (The bar is the steps' own while a step runs: it shows this only when none does.)
        if ($null -eq $script:step -and -not $script:queue.Count) { Show-Progress (T 'padFetchingBar' @($script:padPack.file)) 0 0 ((Get-Date) - $f.began).TotalSeconds }
        return $false
    }
    $why = if ($null -ne $f.web.text) { Install-PadPack ([byte[]]$f.web.text) } else { "$($f.web.error)".Trim() }
    if (-not $why) { $why = '' }
    if ($why -and $f.at + 1 -lt $f.urls.Count) {
        $f.at++; $f.why = $why
        $f.web = Start-Web $f.urls[$f.at] -Bytes -most 120
        return $false
    }
    $script:padFetch = $null
    if ($null -eq $script:step -and -not $script:queue.Count) { Hide-Progress }
    Complete-PadFetch $why
    $true
}
# The fetch has ended ('' if the package is there now, else why not, of the last address): on;
# or said, with the offer to choose the package by hand.
function Complete-PadFetch($why) {
    if ($why) {
        Say (T 'padFetchFailed' @($why))
        $file = if (Show-Ask (T 'askPadPickTitle') (T 'askPadPick' @($why, $script:padPack.file, "https://github.com/$($script:selfRepo)/releases", "`n")) (T 'askPadPickYes') (T 'askNo')) { Get-PadPick } else { '' }
        if ($file) { $why = try { Install-PadPack ([IO.File]::ReadAllBytes($file)) } catch { "$($_.Exception.Message)" } }
        if ($why) { if ($file) { Say (T 'padFetchFailed' @($why)) }; Say (T 'padNotOn'); $config.pad = $false; Show-Pad; return }
    }
    Add-History 'launcher' 'hPadFetched' @($script:padPack.file)
    Complete-PadOn
}
function Complete-PadOn {
    $config.pad = $true; Save-Config
    Say (T 'padOn'); Add-History 'launcher' 'hPadOn' @()
    Update-Form; Show-Pad
}
# The add-on's file removed from the folder `$dir`, if the file there is the add-on's: 'gone',
# 'none' (no such file there), 'other' (a file of that name that is not this one: left), 'failed'.
function Remove-PadFrom($dir) {
    $file = Join-Path "$dir" $script:padPack.name
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return 'none' }
    if (-not (Test-PadOurs $file -Older)) { return 'other' }
    try { [IO.File]::Delete($file); 'gone' } catch { 'failed' }
}
# The same for every folder remembered that is `$folder` or lies in it (a fork taken off the
# launcher's list, or removed): those folders are remembered no longer. How many files went.
function Remove-PadUnder($folder) {
    $gone = 0; $rest = @()
    foreach ($dir in @($config.padDirs)) {
        if (Test-Within $dir $folder) { if ((Remove-PadFrom $dir) -eq 'gone') { $gone++ } } else { $rest += $dir }
    }
    $config.padDirs = @($rest)
    $gone
}
# The switch turned off: the file goes from every folder it was laid in, and how many went is said.
function Disable-Pad {
    $gone = 0; $left = @()
    foreach ($dir in @($config.padDirs)) { $did = Remove-PadFrom $dir; if ($did -eq 'gone') { $gone++ } elseif ($did -ne 'none') { $left += $dir } }
    $config.padDirs = @(); $config.pad = $false; Save-Config
    Say (T 'padOff' @($gone)); foreach ($dir in $left) { Say (T 'padOffLeft' @((Join-Path $dir $script:padPack.name))) }
    Add-History 'launcher' 'hPadOff' @($gone)
    Update-Form; Show-Pad
}
# "Remove add-on": the package goes from the launcher's folder (and the setting is turned off first).
function Remove-PadPack {
    if ($config.pad) { Disable-Pad }
    $dir = Join-Path $state 'pad-bridge'
    try { if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction Stop }; Say (T 'padPackGone' @($dir)) } catch { Say "! $($_.Exception.Message)" }
    Show-Pad
}
# Before a start, with the setting on: the DLL laid beside the program that is about to be
# started, where that is right; one line says what was done. Nothing here stops the start.
function Set-Pad {
    if (-not $config.pad -or -not $script:victory -or $script:edition) { return }
    $left = { param($why) Say (T 'padLeft' @($why)) }
    try {
        $program = $script:victory; $dir = Split-Path -LiteralPath $program; $name = Split-Path $program -Leaf
        $ours = Join-Path (Get-PadDir) $script:padPack.name
        if (-not (Test-PadOurs $ours)) {
            # (The package of an earlier version is there and this one not: it is fetched only after the question.)
            $earlier = @($script:padOlder | Where-Object { Test-PadOurs (Join-Path $state "pad-bridge\$($_.version)\$($script:padPack.name)") -Older })
            & $left $(if ($earlier.Count) { T 'padWhyNew' @($script:padPack.file) } else { T 'padWhyGone' }); return
        }
        $bytes = [IO.File]::ReadAllBytes($program)
        # (A 64-bit x86 program: `MZ`, the place of `PE`, and the machine it is for.)
        $at = if ($bytes.Length -gt 0x40 -and $bytes[0] -eq 0x4D -and $bytes[1] -eq 0x5A) { [BitConverter]::ToInt32($bytes, 0x3C) } else { -1 }
        if ($at -lt 0 -or $at + 6 -gt $bytes.Length -or $bytes[$at] -ne 0x50 -or $bytes[$at + 1] -ne 0x45 -or [BitConverter]::ToUInt16($bytes, $at + 4) -ne 0x8664) { & $left (T 'padWhy64' @($name)); return }
        $text = [Text.Encoding]::GetEncoding(28591).GetString($bytes); $bytes = $null
        if ($text.IndexOf($script:padPack.name, [StringComparison]::OrdinalIgnoreCase) -lt 0) { & $left (T 'padWhyNoName' @($name)); return }
        # (What a program that reads Sony pads from HID itself says when it finds one: such a one needs no add-on,
        # and with it the pad would be read twice, once through the add-on's XInput and once from HID.)
        if ($text.Contains('a Sony pad on raw HID') -or $text.Contains("own HID reader reads it")) {
            # (The launcher's own DLL laid there by an earlier version goes; another one stays.)
            if ((Remove-PadFrom $dir) -eq 'gone') { $config.padDirs = @(@($config.padDirs) | Where-Object { $_ -ne $dir }); Save-Config }
            & $left (T 'padWhyOwn' @($name)); return
        }
        $text = $null
        $target = Join-Path $dir $script:padPack.name
        # (The DLL of an earlier package there: the new one is laid in its place below.)
        $replace = (Test-Path -LiteralPath $target) -and -not (Test-PadOurs $target) -and (Test-PadOurs $target -Older)
        if (-not $replace -and (Test-Path -LiteralPath $target)) {
            if (-not (Test-PadOurs $target)) { & $left (T 'padWhyOther' @($target)); return }
            if (@($config.padDirs) -notcontains $dir) { $config.padDirs = @($config.padDirs) + $dir; Save-Config }
            Say (T 'padThere' @($name)); return
        }
        # (A folder of the user's own: asked once, and the answer kept.)
        if ($script:fork.local -or -not $script:forkKey) {
            if (@($config.padNot) -contains $dir) { & $left (T 'padWhyNo'); return }
            if (@($config.padAsked) -notcontains $dir) {
                $yes = Show-Ask (T 'askPadLocalTitle') (T 'askPadLocal' @($dir, "`n")) (T 'askPadLocalYes') (T 'askNo')
                if ($yes) { $config.padAsked = @($config.padAsked) + $dir } else { $config.padNot = @($config.padNot) + $dir }
                Save-Config
                if (-not $yes) { & $left (T 'padWhyNo'); return }
            }
        }
        $new = "$target.$PID.new"
        try {
            [IO.File]::Copy($ours, $new, $true)
            if (-not (Test-PadOurs $new)) { throw (T 'padBadDll') }
            if ($replace) { [IO.File]::Delete($target) }
            [IO.File]::Move($new, $target)
        } finally { try { if ([IO.File]::Exists($new)) { [IO.File]::Delete($new) } } catch { } }
        if (@($config.padDirs) -notcontains $dir) { $config.padDirs = @($config.padDirs) + $dir }; Save-Config
        Say (T 'padLaid' @($name))
    } catch {
        $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }
        try { & $left "$($e.Message)".Trim() } catch { }
    }
}
# The switch and the button beside it, as they are to be shown.
function Show-Pad {
    if (-not $ui.Pad) { return }
    $ui.HPad.Text = T 'hPad'; $ui.Pad.Content = T 'pad'; $ui.Pad.ToolTip = T 'padTip'
    # (While the package is fetched the switch stands on and waits: Step-PadFetch.)
    $ui.Pad.Tag = $(if ($script:padFetch) { T 'padFetchingTag' } else { T 'padTag' })
    $ui.Pad.IsChecked = [bool]$config.pad -or [bool]$script:padFetch; $ui.Pad.IsEnabled = -not $script:padFetch
    $ui.PadRemove.Content = T 'padRemove'; $ui.PadRemove.ToolTip = T 'padRemoveTip' @((Join-Path $state 'pad-bridge'))
    $ui.PadRemove.Visibility = $(if (Test-Path -LiteralPath (Join-Path $state 'pad-bridge')) { 'Visible' } else { 'Collapsed' })
}
foreach ($n in 'HPad', 'Pad', 'PadRemove') { $ui[$n] = $window.FindName($n) }
if ($ui.Pad) {
    $ui.Pad.Add_Click({ param($from, $e) if ($from.IsChecked) { Enable-Pad } else { Disable-Pad } })
    $ui.PadRemove.Add_Click({ Remove-PadPack })
}
