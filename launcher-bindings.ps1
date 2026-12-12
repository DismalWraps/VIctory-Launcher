# The keys and pad buttons: the part "Controls" of the first tab. Read into launcher.ps1 when this
# file lies beside it (it uses that file's window, texts, question and timer; it is not run by
# itself). Without it the part is not offered.
#
# Which runtime has it. Palmline, and a runtime of larp's family ($script:kin) whose `--help` names
# the command `controls`. The file is handed to it by <KIN>_CONTROLS_INI where its help names that
# (PALMLINE_CONTROLS_INI for Palmline). For every other runtime the part stays hidden.
#
# What can be bound is read from the runtime, never written down here: `<program> controls --list`
# (Palmline's docs\controls-list.md). Tab-separated records: `palmline-controls  1` first, `end`
# last; `group`, `action` (the keyboard and mouse actions with their groups, default key, default
# mouse button and the pad buttons they press), `key` and `mouse` (every name with its Windows
# virtual-key code), `pad` (every pad button with its XInput and SDL codes), `option`, `unbind`. A
# list without `end`, of another version or not a list at all is said so, and nothing is offered.
#
# The bindings. Keyboard and mouse per action, in the main part of the file (`sprint = Shift`,
# several split by commas, `none` for no key). An action's default mouse button does it too,
# unless that button is bound to an action. The pad is a remap of the buttons as pressed, in
# `[pad]`: `<button pressed> = <button the game sees>` (`a = b`, `lt = none`, `rb = ls, rs`), and
# swap_sticks, invert_left_y, invert_right_y. The pad's two views (PlayStation and Xbox) show the
# same remap with their own buttons: each row is a button in the player's hands, at its right the
# button the game sees for it, and what that does in the game.
#
# The file. The launcher writes it itself, into its own folder (controls\<kin>-controls.ini beside
# its settings), with only what differs from the runtime's defaults; `[pad]` only where the list
# was read. Nothing changed: no file, and nothing handed over. With a file, a start hands it over
# by the variable (launcher.ps1, Get-StartSwitches: Get-BindingsSwitch), and after each change the
# runtime is asked what it makes of it (`<program> controls` with the variable set): one line.
#
# Taking a key. A row clicked opens a card over the window: the next key pressed in the launcher's
# own window, or mouse button clicked on it, is taken (there is no keyboard hook: what is pressed
# elsewhere is not seen); on the pad's views the next pad button pressed, read only while the card
# is open, by polling XInput (xinput1_4.dll, else xinput9_1_0.dll) and, where SDL3.dll lies beside
# the runtime's program, SDL3 for PlayStation pads. A button can also be picked from a list. Esc or
# ten seconds without a press leave everything as it was. An input that is in use already asks:
# swap the two, or replace.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            bindView_keys = 'Maus und Tastatur'; bindView_ps = 'PlayStation-Controller'; bindView_xbox = 'Xbox-Controller'
            bindGroup_movement = 'BEWEGUNG'; bindGroup_combat = 'KAMPF'; bindGroup_vehicle = 'FAHRZEUG'; bindGroup_menu_map = 'MENÜ / KARTE'; bindGroup_dpad = 'D-PAD'
            bindAct_move_up = 'Vorwärts / Gas geben'; bindAct_move_down = 'Rückwärts / Bremsen'; bindAct_move_left = 'Links / Links lenken'; bindAct_move_right = 'Rechts / Rechts lenken'
            bindAct_sprint = 'Sprinten / Handbremse'; bindAct_jump = 'Springen / Nahkampf'; bindAct_crouch = 'Ducken / Hupe'; bindAct_interact = 'Interagieren'
            bindAct_view = 'Kamera wechseln'; bindAct_look_behind = 'Nach hinten schauen'; bindAct_right_stick_mouse = 'Maus als rechter Stick (halten)'
            bindAct_aim_key = 'Zielen'; bindAct_shoot_key = 'Schießen'; bindAct_reload = 'Nachladen'; bindAct_weapon_wheel = 'Waffenrad'; bindAct_cover = 'In Deckung gehen'
            bindAct_focus = 'Fokus / Spezialfähigkeit'; bindAct_enter_vehicle = 'Einsteigen / Aussteigen'; bindAct_handbrake = 'Handbremse (Fahren mit der Tastatur)'
            bindAct_menu = 'Pausenmenü'; bindAct_pause = 'Pause'; bindAct_map = 'Karte'; bindAct_confirm = 'Bestätigen'; bindAct_cancel = 'Zurück'
            bindAct_dpad_up = 'D-Pad hoch (Handy)'; bindAct_dpad_down = 'D-Pad runter'; bindAct_dpad_left = 'D-Pad links'; bindAct_dpad_right = 'D-Pad rechts'
            bindPadX_a = 'A'; bindPadX_b = 'B'; bindPadX_x = 'X'; bindPadX_y = 'Y'; bindPadX_lb = 'LB'; bindPadX_rb = 'RB'; bindPadX_lt = 'LT'; bindPadX_rt = 'RT'
            bindPadX_ls = 'Linker Stick drücken (LS)'; bindPadX_rs = 'Rechter Stick drücken (RS)'; bindPadX_view = 'Ansicht'; bindPadX_menu = 'Menü'
            bindPadX_dpad_up = 'Steuerkreuz hoch'; bindPadX_dpad_down = 'Steuerkreuz runter'; bindPadX_dpad_left = 'Steuerkreuz links'; bindPadX_dpad_right = 'Steuerkreuz rechts'
            bindPadP_a = 'Kreuz'; bindPadP_b = 'Kreis'; bindPadP_x = 'Quadrat'; bindPadP_y = 'Dreieck'; bindPadP_lb = 'L1'; bindPadP_rb = 'R1'; bindPadP_lt = 'L2'; bindPadP_rt = 'R2'
            bindPadP_ls = 'Linker Stick drücken (L3)'; bindPadP_rs = 'Rechter Stick drücken (R3)'; bindPadP_view = 'Create'; bindPadP_menu = 'Options'
            bindPadP_dpad_up = 'Steuerkreuz hoch'; bindPadP_dpad_down = 'Steuerkreuz runter'; bindPadP_dpad_left = 'Steuerkreuz links'; bindPadP_dpad_right = 'Steuerkreuz rechts'
            bindPadGroup_face = 'AKTIONSTASTEN'; bindPadGroup_shoulder = 'SCHULTERTASTEN UND TRIGGER'; bindPadGroup_middle = 'STICKS UND MITTLERE TASTEN'; bindPadGroup_dpad = 'STEUERKREUZ'
            bindOpt_enabled = 'Maus und Tastatur an'; bindOptTip_enabled = 'Aus: die Laufzeit liest nur Controller.'
            bindOpt_invert_y = 'Maus vertikal umkehren'; bindOptTip_invert_y = 'Die Maus nach vorn schaut nach unten.'
            bindOpt_wheel_invert = 'Mausrad umkehren'; bindOptTip_wheel_invert = 'Das Rad schaltet die Waffen andersherum durch.'
            bindOpt_keyboard_driving = 'Fahren mit der Tastatur'; bindOptTip_keyboard_driving = 'Am Steuer geben die Tasten für vorwärts und rückwärts Gas und Bremse; rechte und linke Maustaste sind LB und RB.'
            bindOpt_swap_sticks = 'Sticks tauschen'; bindOptTip_swap_sticks = 'Der linke Stick bewegt die Kamera, der rechte die Figur.'
            bindOpt_invert_left_y = 'Linken Stick vertikal umkehren'; bindOptTip_invert_left_y = 'Für den Stick, den das Spiel als linken liest (nach dem Tausch).'
            bindOpt_invert_right_y = 'Rechten Stick vertikal umkehren'; bindOptTip_invert_right_y = 'Die Kamera geht andersherum hoch und runter.'
            bindOptions = 'OPTIONEN'; bindSticks = 'STICKS'
            bindMouse_Mouse1 = 'links'; bindMouse_Mouse2 = 'rechts'; bindMouse_Mouse3 = 'Mitte'; bindMouse_Mouse4 = 'Seite 4'; bindMouse_Mouse5 = 'Seite 5'
            bindIntroKeys = 'Eine Zeile anklicken, dann die neue Taste drücken oder eine Maustaste klicken. Geänderte Zeilen sind markiert. Es gilt ab dem nächsten Start.'
            bindIntroPad = 'Jede Zeile ist ein Knopf am Controller, rechts der Knopf, den das Spiel dafür bekommt. Eine Zeile anklicken, dann den Knopf drücken, dessen Aufgabe sie übernehmen soll. Gilt für jeden Controller, ab dem nächsten Start.'
            bindResetAll = 'Alle zurücksetzen'; bindResetAllTip = 'Alle Tasten, Controller-Knöpfe und Schalter dieser Seite auf die Standards der Laufzeit.'
            bindReset = 'Zurücksetzen'; bindResetTip = 'Zurück auf den Standard: {0}'; bindChangedTip = 'Geändert. Standard: {0}'
            bindNone = 'keine'; bindPadNothing = 'nichts'; bindPadDoes = 'tut nichts'; bindPadOwn = 'Stick-Richtung oder eigene Aktion der Laufzeit'
            bindPress = 'Taste/Knopf drücken …'; bindPressFor = 'für „{0}“'
            bindPressKeys = 'Eine Taste drücken oder eine Maustaste klicken. Esc bricht ab.'
            bindPressPad = 'Einen Knopf am Controller drücken oder einen aus der Liste wählen. Esc bricht ab.'
            bindPickHead = 'ODER AUS DER LISTE'; bindLeft = 'Bricht in {0} s ab.'; bindCancel = 'Abbrechen'; bindUnbindKey = 'Keine Taste'; bindUnbindPad = 'Nichts'
            bindUnknownKey = 'Diese Taste kennt die Laufzeit nicht. Bitte eine andere drücken.'
            bindPadNoSdl = 'PlayStation-Controller kann der Launcher nicht lesen: neben {0} liegt keine SDL3.dll. Den Knopf aus der Liste wählen.'
            bindPadSdlFailed = 'SDL3.dll ließ sich nicht laden ({0}): PlayStation-Controller kann der Launcher nicht lesen. Den Knopf aus der Liste wählen.'
            bindPadNoXinput = 'XInput ist nicht da: Xbox-Controller kann der Launcher nicht lesen. Den Knopf aus der Liste wählen.'
            bindPadReading = 'Gelesen wird: {0}.'
            askBindTitle = '{0} ist schon belegt'; askBindSwap = 'Tauschen'; askBindReplace = 'Ersetzen'
            askBindKey = '{0} liegt schon auf {1}.{2}{2}Tauschen: Dafür geht {3} an {1}.{2}Ersetzen: {0} wird bei {1} entfernt.'
            askBindPad = '{1} ({2}) kommt schon von {0}.{3}{3}Tauschen: {0} übernimmt dafür, was {4} bisher gab ({5}).{3}Ersetzen: {0} und {4} geben beide {1}; {4} gibt nicht mehr {5}.'
            askBindResetTitle = 'Alles zurücksetzen?'; askBindResetYes = 'Zurücksetzen'
            askBindReset = 'Alle Tasten, Controller-Knöpfe und Schalter dieser Seite gehen auf die Standards der Laufzeit zurück. Die Datei des Launchers wird gelöscht:{1}{0}'
            bindListFailed = 'Was sich belegen lässt, nennt die Laufzeit nicht: {0}. Ohne diese Liste ist hier nichts zu ändern.'
            bindListKept = 'Die gespeicherte Belegung wird beim Start weiter übergeben ({0}). „Alle zurücksetzen“ löscht sie.'
            bindWhy_run = '„{0} controls --list“ lief nicht'; bindWhy_empty = 'die Liste ist leer'; bindWhy_header = 'die Antwort ist keine Liste der Steuerung'
            bindWhy_version = 'die Liste hat die Version {0}, der Launcher liest 1'; bindWhy_cut = 'die Liste ist abgeschnitten (die Zeile „end“ fehlt)'
            bindCheckNone = 'Nichts geändert: die Laufzeit nimmt ihre Standards, und ihr wird keine Datei übergeben.'
            bindCheckOk = '✓ Geprüft: {0} liest die Datei, {1} Tastenzeilen und {2} umgelegte Controller-Knöpfe. Beim Start wird sie als {3} übergeben.'
            bindCheckWarn = '⚠ {0} meldet zur Datei: {1}'; bindCheckFailed = '⚠ Nicht geprüft: „{0} controls“ antwortete nicht wie erwartet.'
            bindCheckShot = 'Geändert, nicht gespeichert.'; bindFileTip = 'Datei des Launchers: {0}'
            bindSaveFailed = 'Die Belegung ließ sich nicht speichern ({0}): {1}'
        }
        en = @{
            bindView_keys = 'Mouse and keyboard'; bindView_ps = 'PlayStation controller'; bindView_xbox = 'Xbox controller'
            bindGroup_movement = 'MOVEMENT'; bindGroup_combat = 'COMBAT'; bindGroup_vehicle = 'VEHICLE'; bindGroup_menu_map = 'MENU / MAP'; bindGroup_dpad = 'D-PAD'
            bindAct_move_up = 'Move forward / Accelerate'; bindAct_move_down = 'Move back / Brake'; bindAct_move_left = 'Move left / Steer left'; bindAct_move_right = 'Move right / Steer right'
            bindAct_sprint = 'Sprint / Handbrake'; bindAct_jump = 'Jump / Melee'; bindAct_crouch = 'Crouch / Horn'; bindAct_interact = 'Interact'
            bindAct_view = 'Change camera'; bindAct_look_behind = 'Look behind'; bindAct_right_stick_mouse = 'Mouse as right stick (hold)'
            bindAct_aim_key = 'Aim'; bindAct_shoot_key = 'Shoot'; bindAct_reload = 'Reload'; bindAct_weapon_wheel = 'Weapon wheel'; bindAct_cover = 'Take cover'
            bindAct_focus = 'Focus / Special ability'; bindAct_enter_vehicle = 'Enter / Exit vehicle'; bindAct_handbrake = 'Handbrake (keyboard driving)'
            bindAct_menu = 'Pause menu'; bindAct_pause = 'Pause'; bindAct_map = 'Map'; bindAct_confirm = 'Confirm'; bindAct_cancel = 'Back'
            bindAct_dpad_up = 'D-pad up (phone)'; bindAct_dpad_down = 'D-pad down'; bindAct_dpad_left = 'D-pad left'; bindAct_dpad_right = 'D-pad right'
            bindPadX_a = 'A'; bindPadX_b = 'B'; bindPadX_x = 'X'; bindPadX_y = 'Y'; bindPadX_lb = 'LB'; bindPadX_rb = 'RB'; bindPadX_lt = 'LT'; bindPadX_rt = 'RT'
            bindPadX_ls = 'Left stick click (LS)'; bindPadX_rs = 'Right stick click (RS)'; bindPadX_view = 'View'; bindPadX_menu = 'Menu'
            bindPadX_dpad_up = 'D-pad up'; bindPadX_dpad_down = 'D-pad down'; bindPadX_dpad_left = 'D-pad left'; bindPadX_dpad_right = 'D-pad right'
            bindPadP_a = 'Cross'; bindPadP_b = 'Circle'; bindPadP_x = 'Square'; bindPadP_y = 'Triangle'; bindPadP_lb = 'L1'; bindPadP_rb = 'R1'; bindPadP_lt = 'L2'; bindPadP_rt = 'R2'
            bindPadP_ls = 'Left stick click (L3)'; bindPadP_rs = 'Right stick click (R3)'; bindPadP_view = 'Create'; bindPadP_menu = 'Options'
            bindPadP_dpad_up = 'D-pad up'; bindPadP_dpad_down = 'D-pad down'; bindPadP_dpad_left = 'D-pad left'; bindPadP_dpad_right = 'D-pad right'
            bindPadGroup_face = 'FACE BUTTONS'; bindPadGroup_shoulder = 'BUMPERS AND TRIGGERS'; bindPadGroup_middle = 'STICKS AND CENTRE BUTTONS'; bindPadGroup_dpad = 'D-PAD'
            bindOpt_enabled = 'Mouse and keyboard on'; bindOptTip_enabled = 'Off: the runtime reads controllers only.'
            bindOpt_invert_y = 'Invert mouse Y axis'; bindOptTip_invert_y = 'Moving the mouse forward looks down.'
            bindOpt_wheel_invert = 'Invert mouse wheel'; bindOptTip_wheel_invert = 'The wheel cycles the weapons the other way round.'
            bindOpt_keyboard_driving = 'Keyboard driving'; bindOptTip_keyboard_driving = 'At the wheel the keys for forward and back are gas and brake; the right and left mouse buttons are LB and RB.'
            bindOpt_swap_sticks = 'Swap sticks'; bindOptTip_swap_sticks = 'The left stick moves the camera, the right one the character.'
            bindOpt_invert_left_y = 'Invert left stick Y axis'; bindOptTip_invert_left_y = 'For the stick the game reads as its left one (after a swap).'
            bindOpt_invert_right_y = 'Invert right stick Y axis'; bindOptTip_invert_right_y = 'The camera goes up and down the other way round.'
            bindOptions = 'OPTIONS'; bindSticks = 'STICKS'
            bindMouse_Mouse1 = 'left'; bindMouse_Mouse2 = 'right'; bindMouse_Mouse3 = 'middle'; bindMouse_Mouse4 = 'side 4'; bindMouse_Mouse5 = 'side 5'
            bindIntroKeys = 'Click a row, then press the new key or click a mouse button. Changed rows are marked. It applies from the next start.'
            bindIntroPad = 'Each row is a button on the controller; at its right, the button the game gets for it. Click a row, then press the button whose job it is to take over. Applies to every controller, from the next start.'
            bindResetAll = 'Reset all'; bindResetAllTip = 'Every key, controller button and switch of this page back to the runtime''s defaults.'
            bindReset = 'Reset'; bindResetTip = 'Back to the default: {0}'; bindChangedTip = 'Changed. Default: {0}'
            bindNone = 'none'; bindPadNothing = 'nothing'; bindPadDoes = 'does nothing'; bindPadOwn = 'a stick direction or the runtime''s own action'
            bindPress = 'Press a key or button …'; bindPressFor = 'for “{0}”'
            bindPressKeys = 'Press a key or click a mouse button. Esc cancels.'
            bindPressPad = 'Press a button on the controller, or pick one from the list. Esc cancels.'
            bindPickHead = 'OR FROM THE LIST'; bindLeft = 'Cancels in {0} s.'; bindCancel = 'Cancel'; bindUnbindKey = 'No key'; bindUnbindPad = 'Nothing'
            bindUnknownKey = 'The runtime does not know this key. Please press another one.'
            bindPadNoSdl = 'The launcher cannot read PlayStation controllers: there is no SDL3.dll beside {0}. Pick the button from the list.'
            bindPadSdlFailed = 'SDL3.dll could not be loaded ({0}): the launcher cannot read PlayStation controllers. Pick the button from the list.'
            bindPadNoXinput = 'XInput is not there: the launcher cannot read Xbox controllers. Pick the button from the list.'
            bindPadReading = 'Reading: {0}.'
            askBindTitle = '{0} is already in use'; askBindSwap = 'Swap'; askBindReplace = 'Replace'
            askBindKey = '{0} is already on {1}.{2}{2}Swap: {3} goes to {1} instead.{2}Replace: {0} is taken from {1}.'
            askBindPad = '{1} ({2}) already comes from {0}.{3}{3}Swap: {0} takes over what {4} gave so far ({5}).{3}Replace: {0} and {4} both give {1}; {4} no longer gives {5}.'
            askBindResetTitle = 'Reset everything?'; askBindResetYes = 'Reset'
            askBindReset = 'Every key, controller button and switch of this page goes back to the runtime''s defaults. The launcher''s file is deleted:{1}{0}'
            bindListFailed = 'The runtime does not say what can be bound: {0}. Without that list there is nothing to change here.'
            bindListKept = 'The bindings saved are still handed over at the start ({0}). “Reset all” deletes them.'
            bindWhy_run = '“{0} controls --list” did not run'; bindWhy_empty = 'the list is empty'; bindWhy_header = 'the answer is no list of controls'
            bindWhy_version = 'the list is version {0}; the launcher reads 1'; bindWhy_cut = 'the list is cut off (the line “end” is missing)'
            bindCheckNone = 'Nothing changed: the runtime takes its defaults, and no file is handed to it.'
            bindCheckOk = '✓ Checked: {0} reads the file, {1} key lines and {2} controller buttons moved. At the start it is handed over as {3}.'
            bindCheckWarn = '⚠ {0} says of the file: {1}'; bindCheckFailed = '⚠ Not checked: “{0} controls” did not answer as expected.'
            bindCheckShot = 'Changed, not saved.'; bindFileTip = 'The launcher''s file: {0}'
            bindSaveFailed = 'The bindings could not be saved ({0}): {1}'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# ---- What the runtime has ----
# What was looked at last (the runtime, its family, the language: Step-Bindings), whether the part
# is offered, the help of programs asked (by file, size and time), their lists, the list and the
# player's changes for the runtime in use, the view shown, the key that waits, the line of the
# last check.
$script:bindSeen = $null; $script:bindFor = $null; $script:bindShown = $false
$script:bindHelp = @{}; $script:bindLists = @{}; $script:bindList = $null; $script:bindState = $null
$script:bindView = 'keys'; $script:bindCatch = $null; $script:bindCheck = $null; $script:bindSwallow = $false
$script:bindLayer = $null; $script:bindTimer = $null; $script:bindPadOn = $false; $script:bindPadHeld = @(); $script:bindPadNote = ''

# A program of the runtime's asked something, without a window: whether it answered within
# `$wait` ms, its code and what it printed (UTF-8). `$vars`: variables set for it alone.
function Invoke-BindTool($exe, [string[]]$arguments, $vars = @{}, $wait = 8000) {
    $r = @{ ok = $false; code = $null; out = '' }
    try {
        $info = New-Object Diagnostics.ProcessStartInfo "$exe"
        $info.Arguments = ($arguments -join ' '); $info.UseShellExecute = $false; $info.CreateNoWindow = $true
        $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true; $info.StandardOutputEncoding = New-Object Text.UTF8Encoding $false
        $info.WorkingDirectory = Split-Path "$exe"
        foreach ($k in @($vars.Keys)) { $info.EnvironmentVariables["$k"] = "$($vars[$k])" }
        $p = [Diagnostics.Process]::Start($info)
        try {
            $null = $p.StandardError.ReadToEndAsync(); $out = $p.StandardOutput.ReadToEndAsync()
            if (-not $p.WaitForExit($wait)) { try { $p.Kill() } catch { }; return $r }
            $p.WaitForExit()
            $r.code = $p.ExitCode; $r.out = "$($out.Result)"; $r.ok = $true
        } finally { $p.Dispose() }
    } catch { }
    $r
}
function Get-BindProgramKey($exe) { $f = New-Object IO.FileInfo "$exe"; "$exe|$($f.Length)|$($f.LastWriteTimeUtc.Ticks)" }
# What the runtime's program says of itself (--help), asked once for each build of it.
function Get-BindHelp {
    $exe = "$($script:victory)"
    if (-not $exe -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) { return '' }
    $key = Get-BindProgramKey $exe
    if (-not $script:bindHelp.Contains($key)) { $script:bindHelp[$key] = "$((Invoke-BindTool $exe @('--help')).out)" }
    $script:bindHelp[$key]
}
# The variable the runtime reads the file by: PALMLINE_CONTROLS_INI for Palmline, <KIN>_CONTROLS_INI
# for another of larp's family where its help names that ('' where none is named).
function Get-BindEnvName {
    if (-not $script:kin) { return '' }
    if ($script:kin -eq 'PALMLINE') { return 'PALMLINE_CONTROLS_INI' }
    $help = Get-BindHelp
    foreach ($name in "$($script:kin)_CONTROLS_INI", 'PALMLINE_CONTROLS_INI') { if ($help.Contains($name)) { return $name } }
    ''
}
# Whether the part is offered: Palmline, or one of larp's family whose help names `controls`.
function Test-BindingsShown {
    if (-not $script:victory -or -not $script:kin) { return $false }
    if ($script:kin -ne 'PALMLINE' -and (Get-BindHelp) -notmatch '(?m)^\s+controls\s') { return $false }
    [bool](Get-BindEnvName)
}
# The launcher's file of bindings for the runtime's family ('' where there is none).
function Get-BindFile {
    if (-not $script:kin -or -not "$($script:controlsDir)") { return '' }
    Join-Path $script:controlsDir "$($script:kin.ToLowerInvariant())-controls.ini"
}
# What a start hands over (launcher.ps1, Get-StartSwitches): the variable and the file, where the
# part is offered and the player changed something (the file is there); else nothing.
# Palmline is given the file whether it is there yet or not: its in-game menu (F1) saves the
# controls into the file it is given (and takes the defaults while there is none), and the launcher
# reads that file back (Reset-BindRead). Another runtime only once the file is there.
function Get-BindingsSwitch {
    if (-not (Test-BindingsShown)) { return $null }
    $file = Get-BindFile; $name = Get-BindEnvName
    if (-not $file -or -not $name) { return $null }
    if ($script:kin -ne 'PALMLINE') {
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return $null }
        if ((Get-Item -LiteralPath $file).Length -le 0) { return $null }
    }
    @{ name = $name; file = $file }
}
# The file read again the next time the part is made (after a session: the game's menu may have
# changed it), and at once where the part is shown.
function Reset-BindRead {
    if ($script:bindCatch) { return }
    $script:bindState = $null; $script:bindCheck = $null
    if ($ui.PlayControls -and $ui.PlayControls.Visibility -eq 'Visible') { Show-Bindings }
}

# ---- The list ----
# `<program> controls --list` read (docs\controls-list.md). `ok` only for a whole list of version 1
# with actions in it; else `why`: empty, header, version, cut.
function Read-BindList([string]$text) {
    $r = @{ ok = $false; why = ''; version = ''; groups = [ordered]@{}; actions = [ordered]@{}; inputs = [ordered]@{}; byVk = @{}; pads = [ordered]@{}; options = [ordered]@{}; unbind = @('none') }
    $lines = @("$text".TrimStart([char]0xFEFF) -split "`r?`n")
    $first = @($lines | Where-Object { $_.Trim() } | Select-Object -First 1)
    if (-not $first.Count) { $r.why = 'empty'; return $r }
    $head = @($first[0].Trim() -split "`t")
    if ($head[0] -cne 'palmline-controls') { $r.why = 'header'; return $r }
    $r.version = if ($head.Count -gt 1) { $head[1] } else { '' }
    if ($r.version -ne '1') { $r.why = 'version'; return $r }
    $list = { param($word) @(if ("$word" -and "$word" -ne '-') { "$word" -split ' ' | Where-Object { $_ } }) }
    $number = { param($word) $n = 0; [void][int]::TryParse("$word", [ref]$n); $n }
    $ended = $false; $past = $false
    foreach ($line in $lines) {
        if (-not $line.Trim()) { continue }
        if (-not $past) { $past = $true; continue }
        if ($line.Trim() -ceq 'end') { $ended = $true; break }
        $f = @($line -split "`t")
        switch -exact ($f[0]) {
            'group' { if ($f.Count -ge 5) { $r.groups[$f[1]] = @{ id = $f[1]; order = (& $number $f[2]); en = $f[3]; de = $f[4] } } }
            'action' {
                if ($f.Count -ge 10) { $r.actions[$f[1]] = @{ id = $f[1]; group = $f[2]; order = (& $number $f[3]); en = $f[4]; de = $f[5]; key = $f[6]; mouse = $f[7]; pads = @(if ($f[8] -ne '-') { $f[8] -split '\+' }); aliases = @(& $list $f[9]) } }
            }
            { $_ -ceq 'key' -or $_ -ceq 'mouse' } {
                if ($f.Count -ge 4 -and $f[2] -match '^0x([0-9A-Fa-f]{2})$') {
                    $vk = [Convert]::ToInt32($matches[1], 16)
                    $r.inputs[$f[1]] = @{ name = $f[1]; kind = $f[0]; vk = $vk; aliases = @(& $list $f[3]) }
                    if (-not $r.byVk.Contains($vk)) { $r.byVk[$vk] = $f[1] }
                }
            }
            'pad' { if ($f.Count -ge 11) { $r.pads[$f[1]] = @{ id = $f[1]; order = (& $number $f[2]); xbox = $f[3]; ps = $f[4]; en = $f[5]; de = $f[6]; gameinput = $f[7]; xinput = $f[8]; sdl = $f[9]; aliases = @(& $list $f[10]) } } }
            'option' { if ($f.Count -ge 7) { $r.options[$f[1]] = @{ id = $f[1]; section = $f[2]; kind = $f[3]; default = $f[4]; en = $f[5]; de = $f[6] } } }
            'unbind' { if ($f.Count -ge 2) { $r.unbind = @($f[1..($f.Count - 1)] | ForEach-Object { $_ -split ' ' } | Where-Object { $_ -and $_ -ne '-' }) } }
        }
    }
    if (-not $ended) { $r.why = 'cut'; return $r }
    if (-not $r.actions.Count) { $r.why = 'empty'; return $r }
    $r.ok = $true
    $r
}
# The list of the runtime in use, asked once for each build of its program (why 'run' where the
# program did not answer).
function Get-BindList {
    $exe = "$($script:victory)"
    if (-not $exe -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) { return @{ ok = $false; why = 'run' } }
    $key = Get-BindProgramKey $exe
    if (-not $script:bindLists.Contains($key)) {
        $got = Invoke-BindTool $exe @('controls', '--list')
        $script:bindLists[$key] = if ($got.ok) { Read-BindList $got.out } else { @{ ok = $false; why = 'run' } }
    }
    $script:bindLists[$key]
}
# A name as the file compares pad buttons: any case, with or without `_`, `-` or spaces.
function Get-BindNorm($word) { "$word".ToLowerInvariant() -replace '[_\-\s]', '' }
function Find-BindAction($list, $word) {
    $w = "$word".Trim()
    foreach ($a in $list.actions.Values) { if ($a.id -ieq $w -or @($a.aliases) -icontains $w) { return $a.id } }
    ''
}
function Find-BindPad($list, $word) {
    $w = Get-BindNorm $word
    if (-not $w) { return '' }
    foreach ($p in $list.pads.Values) { if ((Get-BindNorm $p.id) -eq $w -or @($p.aliases | ForEach-Object { Get-BindNorm $_ }) -contains $w) { return $p.id } }
    ''
}
# A key or mouse button as the file names it (its name in the list; `0x` and two hex digits for a
# key of no name are kept as they are); '' for what is none.
function Find-BindInput($list, $word) {
    $w = "$word".Trim()
    if (-not $w) { return '' }
    if ($w -match '^0x([0-9A-Fa-f]{2})$') { $vk = [Convert]::ToInt32($matches[1], 16); if ($list.byVk.Contains($vk)) { return $list.byVk[$vk] }; return $w }
    foreach ($i in $list.inputs.Values) { if ($i.name -ieq $w -or @($i.aliases) -icontains $w) { return $i.name } }
    ''
}
function Test-BindUnbind($list, $word) { @($list.unbind) -icontains "$word".Trim() }
function ConvertTo-BindInputs($list, $value) {
    $got = @()
    foreach ($w in @("$value" -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
        if (Test-BindUnbind $list $w) { continue }
        $n = Find-BindInput $list $w
        if (-not $n) { $n = $w }
        if ($got -inotcontains $n) { $got += $n }
    }
    , $got
}
function ConvertTo-BindPads($list, $value) {
    $got = @()
    foreach ($w in @("$value" -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
        if (Test-BindUnbind $list $w) { continue }
        $n = Find-BindPad $list $w
        if ($n -and $got -notcontains $n) { $got += $n }
    }
    , $got
}

# ---- The player's changes ----
# Only what differs from the runtime's defaults: `keys` (action -> its keys and mouse buttons, an
# empty list for none), `pad` (button pressed -> the buttons the game sees, empty for none),
# `opts` (option -> its value).
function New-BindState { @{ keys = [ordered]@{}; pad = [ordered]@{}; opts = [ordered]@{} } }
# The launcher's file read back (only what the list knows; aliases as the ids they stand for).
function Read-BindIni([string]$text, $list) {
    $s = New-BindState
    if (-not $list -or -not $list.ok) { return $s }
    $section = ''
    foreach ($raw in @("$text".TrimStart([char]0xFEFF) -split "`r?`n")) {
        $line = $raw.Trim()
        if (-not $line -or $line.StartsWith(';') -or $line.StartsWith('#')) { continue }
        if ($line -match '^\[(.+)\]$') { $section = $matches[1].Trim().ToLowerInvariant(); continue }
        if ($line -notmatch '^([^=]+)=(.*)$') { continue }
        $k = $matches[1].Trim(); $v = $matches[2].Trim()
        $opt = @($list.options.Values | Where-Object { $_.id -ieq $k -and $_.section -eq $(if ($section) { $section } else { 'main' }) }) | Select-Object -First 1
        if ($opt) { $s.opts[$opt.id] = $v; continue }
        if (-not $section) { $id = Find-BindAction $list $k; if ($id) { $s.keys[$id] = ConvertTo-BindInputs $list $v } }
        elseif ($section -eq 'pad') { $id = Find-BindPad $list $k; if ($id) { $s.pad[$id] = ConvertTo-BindPads $list $v } }
    }
    Optimize-BindState $s $list
    $s
}
function Read-BindFile($list) {
    $file = Get-BindFile
    if (-not $file -or -not (Test-Path -LiteralPath $file -PathType Leaf)) { return New-BindState }
    try { Read-BindIni ([IO.File]::ReadAllText($file)) $list } catch { New-BindState }
}
# The file's text: the main options and the actions changed, then `[pad]` (only where the list was
# read); '' where nothing differs.
function Get-BindIniText($s, $list) {
    $words = @($list.unbind | Where-Object { $_ })
    $none = if ($words.Count) { $words[0] } else { 'none' }
    $known = if ($list.actions) { $list.actions } else { [ordered]@{} }
    $options = if ($list.options) { $list.options } else { [ordered]@{} }
    $main = @(); $pad = @()
    foreach ($o in $options.Values) { if ($o.section -eq 'main' -and $s.opts.Contains($o.id)) { $main += "$($o.id) = $($s.opts[$o.id])" } }
    foreach ($id in @(@($known.Keys | Where-Object { $s.keys.Contains($_) }) + @($s.keys.Keys | Where-Object { -not $known.Contains($_) }))) {
        $v = @($s.keys[$id])
        $main += "$id = $(if ($v.Count) { $v -join ', ' } else { $none })"
    }
    if ($list.ok) {
        foreach ($p in $list.pads.Keys) { if ($s.pad.Contains($p)) { $v = @($s.pad[$p]); $pad += "$p = $(if ($v.Count) { $v -join ', ' } else { $none })" } }
        foreach ($o in $options.Values) { if ($o.section -eq 'pad' -and $s.opts.Contains($o.id)) { $pad += "$($o.id) = $($s.opts[$o.id])" } }
    }
    if (-not $main.Count -and -not $pad.Count) { return '' }
    $lines = @('; Controls of the runtime, made on the launcher''s page "Controls" and written anew there.') + $main
    # (No empty line before `[pad]`: the runtime warns of one.)
    if ($pad.Count) { $lines += '[pad]'; $lines += $pad }
    ($lines -join "`r`n") + "`r`n"
}
function Get-BindDefault($list, $id) { $a = $list.actions[$id]; if ($a -and $a.key -and $a.key -ne '-') { $a.key } }
function Get-BindExplicit($s, $list, $id) { if ($s.keys.Contains($id)) { $s.keys[$id] } else { Get-BindDefault $list $id } }
# The keys and mouse buttons that do an action: its own, and its default mouse button as long as
# no action has that button.
function Get-BindInputs($s, $list, $id) {
    $own = @(Get-BindExplicit $s $list $id)
    $m = "$($list.actions[$id].mouse)"
    if ($m -and $m -ne '-' -and $own -inotcontains $m) {
        $taken = $false
        foreach ($a in $list.actions.Keys) { if (@(Get-BindExplicit $s $list $a) -icontains $m) { $taken = $true; break } }
        if (-not $taken) { $own += $m }
    }
    $own
}
# The other actions an input does (none where the action has it already): of the action's own group
# only, as the runtime's own defaults share keys between groups (walking and flying are never at
# once: W moves and also noses down). A mouse button in any group: the runtime gives one mouse
# button to one action.
function Get-BindConflicts($s, $list, $id, $press) {
    if (-not $press -or @(Get-BindInputs $s $list $id) -icontains $press) { return }
    $group = "$($list.actions[$id].group)"
    $named = @($list.inputs.Values | Where-Object { $_.name -ieq "$press" }) | Select-Object -First 1
    $mouse = [bool]($named -and $named.kind -eq 'mouse')
    @($list.actions.Keys | Where-Object { $_ -ne $id -and ($mouse -or "$($list.actions[$_].group)" -eq $group) -and @(Get-BindInputs $s $list $_) -icontains $press })
}
# An action given one input ('' for none). `$mode` for the others that have it: 'swap' (they get
# what the action had), 'replace' (they lose it), '' (left as they are).
function Set-BindKey($s, $list, $id, $press, $mode = '') {
    $old = @(Get-BindExplicit $s $list $id)
    if ($press -and $mode) {
        foreach ($b in @(Get-BindConflicts $s $list $id $press)) {
            $theirs = @(Get-BindExplicit $s $list $b | Where-Object { $_ -ine $press })
            if ($mode -eq 'swap') { foreach ($o in $old) { if ($o -ine $press -and $theirs -inotcontains $o) { $theirs += $o } } }
            $s.keys[$b] = $theirs
        }
    }
    $s.keys[$id] = @(if ($press) { $press })
    Optimize-BindState $s $list
}
# The buttons the game sees for a button pressed.
function Get-BindPadSeen($s, $id) { if ($s.pad.Contains($id)) { $s.pad[$id] } else { $id } }
# The other buttons pressed that give the game button `$game` (none where `$id` gives it already).
function Get-BindPadConflicts($s, $list, $id, $game) {
    if (-not $game -or @(Get-BindPadSeen $s $id) -contains $game) { return }
    @($list.pads.Keys | Where-Object { $_ -ne $id -and @(Get-BindPadSeen $s $_) -contains $game })
}
# A button pressed given the game button `$game` ('' for none). 'swap': the others that gave it
# give what this one gave; 'replace' or '': they keep it.
function Set-BindPad($s, $list, $id, $game, $mode = '') {
    $old = @(Get-BindPadSeen $s $id)
    if ($game -and $mode -eq 'swap') {
        foreach ($q in @(Get-BindPadConflicts $s $list $id $game)) {
            $theirs = @(Get-BindPadSeen $s $q | Where-Object { $_ -ne $game })
            foreach ($o in $old) { if ($o -ne $game -and $theirs -notcontains $o) { $theirs += $o } }
            $s.pad[$q] = $theirs
        }
    }
    $s.pad[$id] = @(if ($game) { $game })
    Optimize-BindState $s $list
}
function Set-BindOption($s, $list, $id, [bool]$on) { $s.opts[$id] = $(if ($on) { '1' } else { '0' }); Optimize-BindState $s $list }
function Get-BindOption($s, $list, $id) { if ($s.opts.Contains($id)) { "$($s.opts[$id])" } else { "$($list.options[$id].default)" } }
# What equals the default is no change.
function Optimize-BindState($s, $list) {
    foreach ($id in @($s.keys.Keys)) {
        if (-not $list.actions.Contains($id)) { continue }
        $d = @(Get-BindDefault $list $id); $v = @($s.keys[$id])
        if ($d.Count -eq $v.Count -and -not @(for ($i = 0; $i -lt $d.Count; $i++) { if ($d[$i] -ine $v[$i]) { $i } }).Count) { $s.keys.Remove($id) }
    }
    foreach ($id in @($s.pad.Keys)) { $v = @($s.pad[$id]); if ($v.Count -eq 1 -and $v[0] -eq $id) { $s.pad.Remove($id) } }
    foreach ($id in @($s.opts.Keys)) { if ($list.options.Contains($id) -and "$($s.opts[$id])" -eq "$($list.options[$id].default)") { $s.opts.Remove($id) } }
    # (In the list's order, whatever order they were set in.)
    foreach ($part in @(@('keys', $list.actions), @('pad', $list.pads))) {
        $was = $s[$part[0]]; $order = [ordered]@{}
        if ($part[1]) { foreach ($id in $part[1].Keys) { if ($was.Contains($id)) { $order[$id] = $was[$id] } } }
        foreach ($id in $was.Keys) { if (-not $order.Contains($id)) { $order[$id] = $was[$id] } }
        $s[$part[0]] = $order
    }
}
function Reset-Binding($s, $kind, $id) { switch ($kind) { 'key' { $s.keys.Remove($id) } 'pad' { $s.pad.Remove($id) } 'opt' { $s.opts.Remove($id) } } }
function Reset-AllBindings($s) { $s.keys.Clear(); $s.pad.Clear(); $s.opts.Clear() }
function Test-BindChanged($s) { [bool]($s -and ($s.keys.Count -or $s.pad.Count -or $s.opts.Count)) }

# ---- Checking the file ----
# `<program> controls` read: whether the answer is whole, and its numbers and warnings.
function Read-BindCheck([string]$text) {
    $c = @{ ok = $false; read = ''; entries = '0'; pads = '0'; warnings = @() }
    $lines = @("$text".TrimStart([char]0xFEFF) -split "`r?`n" | Where-Object { $_.Trim() })
    if ($lines.Count -lt 2 -or $lines[0] -notmatch '^palmline-controls-check\t') { return $c }
    foreach ($line in $lines[1..($lines.Count - 1)]) {
        if ($line.Trim() -ceq 'end') { $c.ok = $true; break }
        $f = @($line -split "`t", 2)
        switch ($f[0]) { 'read' { $c.read = $f[1] } 'entries' { $c.entries = $f[1] } 'pad_remaps' { $c.pads = $f[1] } 'warning' { $c.warnings += $f[1] } }
    }
    $c
}
# The line of the check: the runtime asked what it makes of the launcher's file.
function Test-BindFile {
    $file = Get-BindFile; $exe = [IO.Path]::GetFileName("$($script:victory)")
    if (-not $file -or -not (Test-Path -LiteralPath $file -PathType Leaf)) { $script:bindCheck = @{ key = 'bindCheckNone'; values = @(); warn = $false }; return }
    $name = Get-BindEnvName
    $got = Invoke-BindTool $script:victory @('controls') @{ $name = $file }
    $c = Read-BindCheck $got.out
    $script:bindCheck = if (-not $got.ok -or -not $c.ok) { @{ key = 'bindCheckFailed'; values = @($exe); warn = $true } }
        elseif ($c.warnings.Count) { @{ key = 'bindCheckWarn'; values = @($exe, ($c.warnings -join '; ')); warn = $true } }
        else { @{ key = 'bindCheckOk'; values = @($exe, $c.entries, $c.pads, $name); warn = $false } }
}
# The changes written (a picture or a printed line writes nothing), and checked.
function Save-BindState {
    $file = Get-BindFile
    $text = Get-BindIniText $script:bindState $script:bindList
    if (-not $keep -or $Shot -or -not $file) { $script:bindCheck = if ($text) { @{ key = 'bindCheckShot'; values = @(); warn = $false } } else { @{ key = 'bindCheckNone'; values = @(); warn = $false } }; return }
    try {
        if ($text) { [void][IO.Directory]::CreateDirectory((Split-Path $file)); Write-Whole $file $text -NoMark }
        elseif (Test-Path -LiteralPath $file -PathType Leaf) { Remove-Item -LiteralPath $file -Force }
    } catch { $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }; Say (T 'bindSaveFailed' @($file, "$($why.Message)".Trim())) }
    Test-BindFile
}

# ---- Names ----
function Test-BindText($key) { $script:texts.de.ContainsKey($key) -and $script:texts.en.ContainsKey($key) }
function Get-BindLabel($record) { if (-not $record) { return '' }; if ($config.language -eq 'de') { "$($record.de)" } else { "$($record.en)" } }
function Get-BindActionText($list, $id) { if (Test-BindText "bindAct_$id") { T "bindAct_$id" } else { Get-BindLabel $list.actions[$id] } }
function Get-BindGroupText($list, $id) { if (Test-BindText "bindGroup_$id") { T "bindGroup_$id" } else { (Get-BindLabel $list.groups[$id]).ToUpperInvariant() } }
function Get-BindOptionText($list, $id) { if (Test-BindText "bindOpt_$id") { T "bindOpt_$id" } else { Get-BindLabel $list.options[$id] } }
function Get-BindPadText($list, $id, $style) {
    $key = if ($style -eq 'ps') { "bindPadP_$id" } else { "bindPadX_$id" }
    if (Test-BindText $key) { return T $key }
    $p = $list.pads[$id]
    if (-not $p) { return "$id" }
    if ($style -eq 'ps') { "$($p.ps)" } else { "$($p.xbox)" }
}
# A key or mouse button as it is said (the launcher's names of keys: launcher-forks.ps1, keyNames);
# `-Short` a mouse button's short name, for its cap.
function Get-BindKeyText($list, $name, [switch]$Short) {
    $i = if ($list.inputs) { $list.inputs["$name"] } else { $null }
    if (-not $i) { if ("$name" -match '^0x([0-9A-Fa-f]{2})$') { return Get-KeyName ([Convert]::ToInt32($matches[1], 16)) }; return "$name" }
    if ($i.kind -eq 'mouse') { if ($Short -and (Test-BindText "bindMouse_$name")) { return T "bindMouse_$name" }; return Get-KeyName $i.vk }
    $named = Get-TextTable 'keyNames'; $code = '{0:X2}' -f $i.vk
    if ($named.ContainsKey($code)) { return $named[$code] }
    if ($i.vk -ge 0x60 -and $i.vk -le 0x69) { return "Num $($i.vk - 0x60)" }
    $i.name
}
function Get-BindKeysText($list, $names) { $n = @($names); if ($n.Count) { (@($n | ForEach-Object { Get-BindKeyText $list $_ }) -join ', ') } else { T 'bindNone' } }
# What the game buttons `$games` do in the game: the actions that press them.
function Get-BindPadActs($list, $games) {
    $g = @($games)
    if (-not $g.Count) { return T 'bindPadDoes' }
    $acts = @($list.actions.Values | Where-Object { $a = $_; @($a.pads | Where-Object { $g -contains $_ }).Count } | ForEach-Object { Get-BindActionText $list $_.id })
    if ($acts.Count) { $acts -join ' · ' } else { T 'bindPadOwn' }
}
# The pad's groups of buttons on its views.
function Get-BindPadGroup($id) { if ($id -in 'a', 'b', 'x', 'y') { 'face' } elseif ($id -in 'lb', 'rb', 'lt', 'rt') { 'shoulder' } elseif ("$id" -like 'dpad_*') { 'dpad' } else { 'middle' } }

# ---- Pads, read while a button waits ----
# The buttons down in the readings: XInput's (one value a pad: its buttons, the left trigger in
# bits 16-23, the right one in 24-31; -1 for none) and SDL3's (one a pad: bit n for SDL button n,
# bit 28+a for trigger axis a beyond a quarter), by the codes of the list. The DualSense's touchpad
# (SDL button 20) counts as view, as Palmline reads it.
function Get-BindPadPressed($list, [long[]]$xinput, [long[]]$sdl) {
    $down = @()
    foreach ($p in $list.pads.Values) {
        $hit = $false
        foreach ($r in @($xinput | Where-Object { $_ -ge 0 })) {
            if ($p.xinput -match '^button:0x([0-9A-Fa-f]+)$') { if ($r -band [Convert]::ToInt64($matches[1], 16)) { $hit = $true } }
            elseif ($p.xinput -eq 'trigger:bLeftTrigger') { if ((($r -shr 16) -band 0xFF) -ge 64) { $hit = $true } }
            elseif ($p.xinput -eq 'trigger:bRightTrigger') { if ((($r -shr 24) -band 0xFF) -ge 64) { $hit = $true } }
        }
        foreach ($r in @($sdl)) {
            if ($p.sdl -match '^button:(\d+)$') { if ($r -band ([long]1 -shl [int]$matches[1])) { $hit = $true } }
            elseif ($p.sdl -match '^axis:(\d+)$') { if ($r -band ([long]1 -shl (28 + [int]$matches[1]))) { $hit = $true } }
            if ($p.id -eq 'view' -and ($r -band ([long]1 -shl 20))) { $hit = $true }
        }
        if ($hit) { $down += $p.id }
    }
    $down
}
$script:bindPadSource = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class LauncherPadReader
{
    [StructLayout(LayoutKind.Sequential)] public struct XPad { public ushort Buttons; public byte LeftTrigger; public byte RightTrigger; public short LX; public short LY; public short RX; public short RY; }
    [StructLayout(LayoutKind.Sequential)] public struct XState { public uint Packet; public XPad Pad; }
    [DllImport("xinput1_4.dll", EntryPoint = "XInputGetState")] static extern uint GetState14(uint user, out XState state);
    [DllImport("xinput9_1_0.dll", EntryPoint = "XInputGetState")] static extern uint GetState910(uint user, out XState state);
    static int xinput = 0;
    public static string XInputDll { get { return xinput == 1 ? "xinput1_4.dll" : (xinput == 2 ? "xinput9_1_0.dll" : ""); } }
    static uint GetState(uint user, out XState s)
    {
        s = new XState();
        if (xinput == 0 || xinput == 1) { try { uint r = GetState14(user, out s); xinput = 1; return r; } catch (DllNotFoundException) { xinput = 2; } catch (EntryPointNotFoundException) { xinput = 2; } }
        if (xinput == 2) { try { return GetState910(user, out s); } catch (DllNotFoundException) { xinput = -1; } catch (EntryPointNotFoundException) { xinput = -1; } }
        return 1167;
    }
    public static long[] ReadXInput()
    {
        long[] all = new long[4];
        for (uint i = 0; i < 4; i++) { XState s; all[i] = GetState(i, out s) == 0 ? ((long)s.Pad.Buttons | ((long)s.Pad.LeftTrigger << 16) | ((long)s.Pad.RightTrigger << 24)) : -1; }
        return all;
    }
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr LoadLibraryW(string file);
    [DllImport("kernel32.dll", CharSet = CharSet.Ansi, ExactSpelling = true)] static extern IntPtr GetProcAddress(IntPtr module, string name);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] [return: MarshalAs(UnmanagedType.I1)] delegate bool InitFn(uint flags);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void QuitFn(uint flags);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] [return: MarshalAs(UnmanagedType.I1)] delegate bool HintFn([MarshalAs(UnmanagedType.LPStr)] string name, [MarshalAs(UnmanagedType.LPStr)] string value);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate IntPtr ListFn(out int count);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate IntPtr OpenFn(uint id);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void CloseFn(IntPtr pad);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void UpdateFn();
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] [return: MarshalAs(UnmanagedType.I1)] delegate bool ButtonFn(IntPtr pad, int button);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate short AxisFn(IntPtr pad, int axis);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void FreeFn(IntPtr mem);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate IntPtr ErrorFn();
    static IntPtr sdl = IntPtr.Zero;
    static InitFn init; static QuitFn quit; static HintFn hint; static ListFn list; static OpenFn open; static CloseFn close; static UpdateFn update; static ButtonFn button; static AxisFn axis; static FreeFn free; static ErrorFn error;
    static bool sdlOn = false;
    static Dictionary<uint, IntPtr> pads = new Dictionary<uint, IntPtr>();
    const uint Gamepad = 0x2000;
    static T Fn<T>(string name) where T : class
    {
        IntPtr p = GetProcAddress(sdl, name);
        if (p == IntPtr.Zero) throw new EntryPointNotFoundException(name);
        return Marshal.GetDelegateForFunctionPointer(p, typeof(T)) as T;
    }
    public static string StartSdl(string file)
    {
        if (sdlOn) return "";
        try
        {
            if (sdl == IntPtr.Zero)
            {
                IntPtr h = LoadLibraryW(file);
                if (h == IntPtr.Zero) return "LoadLibrary " + Marshal.GetLastWin32Error();
                sdl = h;
                init = Fn<InitFn>("SDL_InitSubSystem"); quit = Fn<QuitFn>("SDL_QuitSubSystem"); hint = Fn<HintFn>("SDL_SetHint");
                list = Fn<ListFn>("SDL_GetGamepads"); open = Fn<OpenFn>("SDL_OpenGamepad"); close = Fn<CloseFn>("SDL_CloseGamepad");
                update = Fn<UpdateFn>("SDL_UpdateGamepads"); button = Fn<ButtonFn>("SDL_GetGamepadButton"); axis = Fn<AxisFn>("SDL_GetGamepadAxis");
                free = Fn<FreeFn>("SDL_free"); error = Fn<ErrorFn>("SDL_GetError");
            }
            hint("SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS", "1");
            hint("SDL_JOYSTICK_ENHANCED_REPORTS", "0");
            if (!init(Gamepad)) return Marshal.PtrToStringAnsi(error());
            sdlOn = true;
            return "";
        }
        catch (Exception e) { sdl = IntPtr.Zero; return e.Message; }
    }
    public static void StopSdl()
    {
        if (!sdlOn) return;
        foreach (IntPtr p in pads.Values) close(p);
        pads.Clear();
        quit(Gamepad);
        sdlOn = false;
    }
    public static long[] ReadSdl()
    {
        if (!sdlOn) return new long[0];
        update();
        int n;
        IntPtr ids = list(out n);
        List<long> all = new List<long>();
        if (ids != IntPtr.Zero)
        {
            for (int i = 0; i < n; i++)
            {
                uint id = (uint)Marshal.ReadInt32(ids, i * 4);
                IntPtr pad;
                if (!pads.TryGetValue(id, out pad)) { pad = open(id); if (pad == IntPtr.Zero) continue; pads[id] = pad; }
                long bits = 0;
                for (int b = 0; b < 26; b++) if (button(pad, b)) bits |= 1L << b;
                if (axis(pad, 4) > 8192) bits |= 1L << 32;
                if (axis(pad, 5) > 8192) bits |= 1L << 33;
                all.Add(bits);
            }
            free(ids);
        }
        return all.ToArray();
    }
}
'@
# The pads read from now on (the card is open on a pad's view): XInput, and SDL3 where SDL3.dll lies
# beside the runtime's program. What cannot be read is said on the card. The buttons held now are
# not taken until let go.
function Start-BindPads {
    $notes = @(); $reading = @()
    try { if (-not ('LauncherPadReader' -as [type])) { Add-Type -TypeDefinition $script:bindPadSource -ErrorAction Stop } } catch { $script:bindPadNote = T 'bindPadNoXinput'; Show-BindCatch; return }
    $null = [LauncherPadReader]::ReadXInput()
    if ([LauncherPadReader]::XInputDll) { $reading += 'XInput' } elseif ($script:bindCatch.view -eq 'xbox') { $notes += T 'bindPadNoXinput' }
    $sdl = Join-Path (Split-Path "$($script:victory)") 'SDL3.dll'
    if (Test-Path -LiteralPath $sdl -PathType Leaf) {
        $why = [LauncherPadReader]::StartSdl($sdl)
        if ($why) { if ($script:bindCatch.view -eq 'ps') { $notes += T 'bindPadSdlFailed' @($why) } } else { $reading += 'SDL3' }
    } elseif ($script:bindCatch.view -eq 'ps') { $notes += T 'bindPadNoSdl' @([IO.Path]::GetFileName("$($script:victory)")) }
    if ($reading.Count) { $notes = @(T 'bindPadReading' @($reading -join ', ')) + $notes }
    $script:bindPadNote = $notes -join ' '
    $script:bindPadOn = $true
    $script:bindPadHeld = @(Read-BindPads)
    Show-BindCatch
}
function Read-BindPads {
    if (-not $script:bindPadOn -or -not $script:bindList) { return }
    try { Get-BindPadPressed $script:bindList ([LauncherPadReader]::ReadXInput()) ([LauncherPadReader]::ReadSdl()) } catch { }
}
function Stop-BindPads {
    if ($script:bindPadOn) { try { [LauncherPadReader]::StopSdl() } catch { } }
    $script:bindPadOn = $false; $script:bindPadHeld = @()
}

# ---- Drawn here: key caps, the mouse, the pads' buttons ----
function New-BindPath($data, $stroke = '', $fill = '', $thick = 1.4) {
    $p = New-Object Windows.Shapes.Path
    $p.Data = [Windows.Media.Geometry]::Parse($data); $p.HorizontalAlignment = 'Left'; $p.VerticalAlignment = 'Top'
    if ($stroke) { $p.Stroke = Get-Brush $stroke; $p.StrokeThickness = $thick; $p.StrokeStartLineCap = 'Round'; $p.StrokeEndLineCap = 'Round'; $p.StrokeLineJoin = 'Round' }
    if ($fill) { $p.Fill = Get-Brush $fill }
    $p
}
function New-BindRing($d, $stroke, $fill = '', $thick = 1.4) {
    $e = New-Object Windows.Shapes.Ellipse
    $e.Width = $d; $e.Height = $d; $e.Stroke = Get-Brush $stroke; $e.StrokeThickness = $thick; $e.HorizontalAlignment = 'Center'; $e.VerticalAlignment = 'Center'
    if ($fill) { $e.Fill = Get-Brush $fill }
    $e
}
function New-BindLetter($text, $size, $colour, $top = 0) {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $text; $t.FontSize = $size; $t.FontWeight = [Windows.FontWeights]::Bold; $t.Foreground = Get-Brush $colour
    $t.HorizontalAlignment = 'Center'; $t.VerticalAlignment = 'Center'; $t.Margin = New-Edge 0 $top 0 0
    $t
}
# A drawing of `$w` x `$h` units, `$size` pixels high.
function New-BindDrawing($w, $h, [object[]]$parts, $size) {
    $g = New-Object Windows.Controls.Grid
    $g.Width = $w; $g.Height = $h
    foreach ($p in $parts) { [void]$g.Children.Add($p) }
    $v = New-Object Windows.Controls.Viewbox
    $v.Child = $g; $v.Stretch = 'Uniform'; $v.Height = $size; $v.Width = $size * $w / $h; $v.VerticalAlignment = 'Center'
    $v
}
# A pad's button as its pad shows it (`$style`: 'ps' or 'xbox').
function New-BindPadGlyph($id, $style, $size = 22) {
    $ps = $style -eq 'ps'; $line = '#cbbcd0'; $body = '#281a35'
    if ($id -in 'a', 'b', 'x', 'y') {
        $colour = if ($ps) { @{ a = '#86a9ff'; b = '#ff6f7d'; x = '#ef8fd0'; y = '#41d6a5' }[$id] } else { @{ a = '#6cc04a'; b = '#ea4a50'; x = '#4a90e8'; y = '#f2c230' }[$id] }
        $parts = @(New-BindRing 22 $colour $body 1.4)
        if (-not $ps) { $parts += New-BindLetter $id.ToUpperInvariant() 12 $colour }
        else {
            switch ($id) {
                'a' { $parts += New-BindPath 'M7.5,7.5 L16.5,16.5 M16.5,7.5 L7.5,16.5' $colour '' 1.8 }
                'b' { $parts += New-BindRing 10 $colour '' 1.8 }
                'x' { $parts += New-BindPath 'M7.5,7.5 H16.5 V16.5 H7.5 Z' $colour '' 1.7 }
                'y' { $parts += New-BindPath 'M12,6.5 L17.5,16 H6.5 Z' $colour '' 1.7 }
            }
        }
        return New-BindDrawing 24 24 $parts $size
    }
    if ($id -in 'lb', 'rb') { return New-BindDrawing 34 22 @((New-BindPath 'M3,20 V9 Q3,3 11,3 H23 Q31,3 31,9 V20 Z' $line $body 1.3), (New-BindLetter $(if ($ps) { @{ lb = 'L1'; rb = 'R1' }[$id] } else { $id.ToUpperInvariant() }) 9.5 '#f5eef7' 2)) $size }
    if ($id -in 'lt', 'rt') { return New-BindDrawing 28 26 @((New-BindPath 'M4,25 V11 Q4,2 14,2 Q24,2 24,11 V25 Z' $line $body 1.3), (New-BindLetter $(if ($ps) { @{ lt = 'L2'; rt = 'R2' }[$id] } else { $id.ToUpperInvariant() }) 9.5 '#f5eef7' 5)) $size }
    if ($id -in 'ls', 'rs') { return New-BindDrawing 24 24 @((New-BindRing 22 $line $body 1.3), (New-BindRing 15 '#6e4c78' '' 1), (New-BindLetter $(if ($ps) { @{ ls = 'L3'; rs = 'R3' }[$id] } else { $id.ToUpperInvariant() }) 8 '#f5eef7')) $size }
    if ($id -eq 'view') {
        if ($ps) { return New-BindDrawing 30 20 @((New-BindPath 'M9,3 H21 A7,7 0 0 1 21,17 H9 A7,7 0 0 1 9,3 Z' $line $body 1.3), (New-BindPath 'M15,13.5 V6.5 M12,9 L15,6 L18,9' '#f5eef7' '' 1.4)) $size }
        return New-BindDrawing 24 24 @((New-BindRing 22 $line $body 1.3), (New-BindPath 'M7,10 H13 V16 H7 Z M10,10 V8 H16 V14 H13' '#f5eef7' '' 1.3)) $size
    }
    if ($id -eq 'menu') {
        if ($ps) { return New-BindDrawing 30 20 @((New-BindPath 'M9,3 H21 A7,7 0 0 1 21,17 H9 A7,7 0 0 1 9,3 Z' $line $body 1.3), (New-BindPath 'M11,7 H19 M11,10 H19 M11,13 H19' '#f5eef7' '' 1.4)) $size }
        return New-BindDrawing 24 24 @((New-BindRing 22 $line $body 1.3), (New-BindPath 'M7.5,8.5 H16.5 M7.5,12 H16.5 M7.5,15.5 H16.5' '#f5eef7' '' 1.4)) $size
    }
    if ("$id" -like 'dpad_*') {
        $arm = @{ dpad_up = 'M9,2 H15 V9 H9 Z'; dpad_down = 'M9,15 H15 V22 H9 Z'; dpad_left = 'M2,9 H9 V15 H2 Z'; dpad_right = 'M15,9 H22 V15 H15 Z' }["$id"]
        $parts = @(New-BindPath 'M9,2 H15 V9 H22 V15 H15 V22 H9 V15 H2 V9 H9 Z' $line $body 1.2)
        if ($arm) { $parts += New-BindPath $arm '' '#ffb27a' }
        return New-BindDrawing 24 24 $parts $size
    }
    New-BindDrawing 24 24 @((New-BindRing 22 $line $body 1.3), (New-BindLetter "$id" 8 '#f5eef7')) $size
}
# The mouse, with the button `$name` (Mouse1 ... Mouse5) lit.
function New-BindMouseGlyph($name, $size = 16) {
    $lit = '#ffb27a'
    $parts = @((New-BindPath 'M8,1 C12.5,1 15,4 15,8.5 V14 C15,18.5 12.5,21 8,21 C3.5,21 1,18.5 1,14 V8.5 C1,4 3.5,1 8,1 Z' '#cbbcd0' '#281a35' 1.3))
    switch ("$name") {
        'Mouse1' { $parts += New-BindPath 'M8,1 C3.5,1 1,4 1,8.5 V9 H8 Z' '' $lit }
        'Mouse2' { $parts += New-BindPath 'M8,1 C12.5,1 15,4 15,8.5 V9 H8 Z' '' $lit }
        'Mouse3' { $parts += New-BindPath 'M6.8,3 H9.2 V7.5 H6.8 Z' '' $lit }
        'Mouse4' { $parts += New-BindPath 'M1,11 H4.5 V13.6 H1 Z' '' $lit }
        'Mouse5' { $parts += New-BindPath 'M1,14.6 H4.5 V17.2 H1 Z' '' $lit }
    }
    $parts += New-BindPath 'M1,9 H15 M8,1 V9' '#cbbcd0' '' 1.1
    New-BindDrawing 16 22 $parts $size
}
# A cap at the right of a row: a key's name, or what is put in (a drawing).
function New-BindCap($content, [bool]$changed, [bool]$dim = $false) {
    $b = New-Object Windows.Controls.Border
    $b.CornerRadius = New-Object Windows.CornerRadius 5; $b.BorderThickness = New-Object Windows.Thickness 1, 1, 1, 2.5
    $b.Background = Get-Brush '#281a35'; $b.BorderBrush = Get-Brush $(if ($changed) { '#ffb27a' } else { '#6e4c78' })
    $b.Padding = New-Edge 8 1 8 1; $b.MinWidth = 30; $b.Height = 25; $b.Margin = New-Edge 5 0 0 0; $b.VerticalAlignment = 'Center'
    if ($content -is [string]) { $t = New-Text $content 12 $(if ($dim) { 0.55 } else { 1 }) $null -Bold; $t.HorizontalAlignment = 'Center'; $b.Child = $t } else { $b.Child = $content }
    $b
}
# A key or mouse button of the list as a cap.
function New-BindInputCap($list, $name, [bool]$changed) {
    $i = $list.inputs["$name"]
    if ($i -and $i.kind -eq 'mouse') {
        $p = New-Object Windows.Controls.StackPanel; $p.Orientation = 'Horizontal'
        [void]$p.Children.Add((New-BindMouseGlyph $name 16))
        $t = New-Text (Get-BindKeyText $list $name -Short) 11.5 1 $null -Bold; $t.Margin = New-Edge 5 0 0 0; [void]$p.Children.Add($t)
        $c = New-BindCap $p $changed
    } else { $c = New-BindCap (Get-BindKeyText $list $name) $changed }
    $c.ToolTip = Get-BindKeyText $list $name
    $c
}
# A pad's game button as a cap (none: "nothing").
function New-BindPadCap($list, $games, $style, [bool]$changed) {
    $g = @($games)
    if (-not $g.Count) { return New-BindCap (T 'bindPadNothing') $changed $true }
    $p = New-Object Windows.Controls.StackPanel; $p.Orientation = 'Horizontal'
    foreach ($id in $g) { $glyph = New-BindPadGlyph $id $style 20; $glyph.Margin = New-Edge 2 0 2 0; [void]$p.Children.Add($glyph) }
    $c = New-BindCap $p $changed
    $c.Padding = New-Edge 4 1 4 1; $c.ToolTip = (@($g | ForEach-Object { Get-BindPadText $list $_ $style }) -join ', ')
    $c
}

# ---- The part ----
# One row: a marker for what is changed, what it is (`$left`), "Reset" where changed, and what it
# is bound to (`$caps`). Clicked, the input waits (Open-BindCatch).
function New-BindRow($tag, [bool]$changed, $left, $caps, $tip) {
    $row = New-Object Windows.Controls.Border
    $row.Tag = $tag; $row.CornerRadius = New-Object Windows.CornerRadius 7; $row.Padding = New-Edge 0 3 6 3; $row.Margin = New-Edge -6 0 -6 1; $row.Cursor = 'Hand'
    $row.Background = Get-Brush '#00000000'
    if ($tip) { $row.ToolTip = $tip }
    $g = New-Object Windows.Controls.Grid
    foreach ($w in 3, 0, -1, -1) { $col = New-Object Windows.Controls.ColumnDefinition; $col.Width = if ($w -gt 0) { New-Object Windows.GridLength $w } elseif ($w -eq 0) { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) } else { [Windows.GridLength]::Auto }; $g.ColumnDefinitions.Add($col) }
    $mark = New-Object Windows.Controls.Border; $mark.CornerRadius = New-Object Windows.CornerRadius 1.5; $mark.Margin = New-Edge 0 2 0 2
    $mark.Background = if ($changed) { $window.FindResource('Glow') } else { Get-Brush '#00000000' }
    Add-Cell $g 0 $mark
    $left.Margin = New-Edge 9 0 8 0; $left.VerticalAlignment = 'Center'; Add-Cell $g 1 $left
    if ($changed) {
        $r = New-Text (T 'bindReset') 11 0.9 '#e2cce8'; $r.Cursor = 'Hand'; $r.Margin = New-Edge 0 0 10 0; $r.Tag = $tag; $r.TextDecorations = [Windows.TextDecorations]::Underline
        $r.Add_MouseLeftButtonUp({ param($from, $x) $x.Handled = $true; Invoke-BindReset "$($from.Tag)" })
        Add-Cell $g 2 $r
    }
    $caps.HorizontalAlignment = 'Right'; $caps.VerticalAlignment = 'Center'; Add-Cell $g 3 $caps
    $row.Child = $g
    $row.Add_MouseEnter({ param($from, $x) $from.Background = Get-Brush '#22e2cce8' })
    $row.Add_MouseLeave({ param($from, $x) $from.Background = Get-Brush '#00000000' })
    $row.Add_MouseLeftButtonUp({ param($from, $x) Open-BindCatch "$($from.Tag)" })
    $row
}
function New-BindHead($text, $first) {
    $t = New-Object Windows.Controls.TextBlock
    $t.Style = $window.FindResource('Head'); $t.Text = $text; $t.Margin = New-Edge 0 $(if ($first) { 0 } else { 14 }) 0 6
    $t
}
function New-BindSwitch($list, $s, $id) {
    $cb = New-Object Windows.Controls.CheckBox
    $cb.Style = $window.FindResource('Switch'); $cb.Content = Get-BindOptionText $list $id
    $cb.Tag = if (Test-BindText "bindOptTip_$id") { T "bindOptTip_$id" } else { '' }
    $cb.IsChecked = (Get-BindOption $s $list $id) -eq '1'; $cb.Margin = New-Edge 0 2 0 8
    $cb.Resources['bind'] = "$id"
    $cb.Add_Click({ param($from, $x) Set-BindOption $script:bindState $script:bindList "$($from.Resources['bind'])" ([bool]$from.IsChecked); Save-BindState; Show-Bindings })
    $cb
}
# The groups of the keyboard's actions in two columns, each group whole: the next goes where there
# are fewer rows so far; the switches of the main part under the shorter one.
function Add-BindKeyColumns($list, $s, $cols) {
    $count = @(0, 0); $first = @($true, $true)
    foreach ($group in @($list.groups.Values | Sort-Object { $_.order })) {
        $acts = @($list.actions.Values | Where-Object { $_.group -eq $group.id } | Sort-Object { $_.order })
        if (-not $acts.Count) { continue }
        $c = if ($count[1] -lt $count[0]) { 1 } else { 0 }
        [void]$cols[$c].Children.Add((New-BindHead (Get-BindGroupText $list $group.id) $first[$c])); $first[$c] = $false
        foreach ($a in $acts) {
            $changed = $s.keys.Contains($a.id)
            $caps = New-Object Windows.Controls.StackPanel; $caps.Orientation = 'Horizontal'
            $bound = @(Get-BindInputs $s $list $a.id)
            if ($bound.Count) { foreach ($n in $bound) { [void]$caps.Children.Add((New-BindInputCap $list $n $changed)) } } else { [void]$caps.Children.Add((New-BindCap (T 'bindNone') $changed $true)) }
            $default = @(Get-BindDefault $list $a.id) + @(if ($a.mouse -and $a.mouse -ne '-') { $a.mouse })
            $label = New-Text (Get-BindActionText $list $a.id) 12.5 0.95
            [void]$cols[$c].Children.Add((New-BindRow $a.id $changed $label $caps $(if ($changed) { T 'bindChangedTip' @((Get-BindKeysText $list $default)) } else { '' })))
        }
        $count[$c] += $acts.Count + 1
    }
    $opts = @($list.options.Values | Where-Object { $_.section -eq 'main' -and $_.kind -eq 'bool' })
    if ($opts.Count) {
        $c = if ($count[1] -lt $count[0]) { 1 } else { 0 }
        [void]$cols[$c].Children.Add((New-BindHead (T 'bindOptions') $first[$c]))
        foreach ($o in $opts) { [void]$cols[$c].Children.Add((New-BindSwitch $list $s $o.id)) }
    }
}
# The pad's buttons, as the view's pad has them: face buttons and bumpers on the left, the sticks,
# centre buttons and d-pad on the right, with the switches of the sticks.
function Add-BindPadColumns($list, $s, $cols, $style) {
    $at = @{ face = 0; shoulder = 0; middle = 1; dpad = 1 }; $first = @($true, $true)
    foreach ($group in 'face', 'shoulder', 'middle', 'dpad') {
        $ids = @($list.pads.Values | Sort-Object { $_.order } | Where-Object { (Get-BindPadGroup $_.id) -eq $group } | ForEach-Object { $_.id })
        if (-not $ids.Count) { continue }
        $c = $at[$group]
        [void]$cols[$c].Children.Add((New-BindHead (T "bindPadGroup_$group") $first[$c])); $first[$c] = $false
        foreach ($id in $ids) {
            $changed = $s.pad.Contains($id); $seen = @(Get-BindPadSeen $s $id)
            $left = New-Object Windows.Controls.Grid
            foreach ($w in 44, 164, 0) { $col = New-Object Windows.Controls.ColumnDefinition; $col.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $left.ColumnDefinitions.Add($col) }
            # (Centred in a column wider than the widest glyph, the bumpers', so no name touches it.)
            $glyph = New-BindPadGlyph $id $style 22; $glyph.HorizontalAlignment = 'Center'; Add-Cell $left 0 $glyph
            Add-Cell $left 1 (New-Text (Get-BindPadText $list $id $style) 12.5 0.95)
            $acts = Get-BindPadActs $list $seen
            $does = New-Text $acts 11 0.62; $does.ToolTip = $acts; Add-Cell $left 2 $does
            $caps = New-Object Windows.Controls.StackPanel; $caps.Orientation = 'Horizontal'
            $arrow = New-Text '→' 13 0.45; $arrow.Margin = New-Edge 0 0 2 0; [void]$caps.Children.Add($arrow)
            [void]$caps.Children.Add((New-BindPadCap $list $seen $style $changed))
            [void]$cols[$c].Children.Add((New-BindRow $id $changed $left $caps $(if ($changed) { T 'bindChangedTip' @((Get-BindPadText $list $id $style)) } else { '' })))
        }
    }
    $opts = @($list.options.Values | Where-Object { $_.section -eq 'pad' -and $_.kind -eq 'bool' })
    if ($opts.Count) {
        [void]$cols[1].Children.Add((New-BindHead (T 'bindSticks') $first[1]))
        foreach ($o in $opts) { [void]$cols[1].Children.Add((New-BindSwitch $list $s $o.id)) }
    }
}
# The part made anew: the three views and "Reset all", the line of the check, and the rows.
function Show-Bindings {
    $panel = $ui.ControlsHost
    if (-not $panel) { return }
    $panel.Children.Clear()
    if (-not $script:bindShown) { return }
    $list = Get-BindList
    $script:bindList = $list
    if ($list.ok -and -not $script:bindState) { $script:bindState = Read-BindFile $list; Test-BindFile }
    if (-not $script:bindState) { $script:bindState = New-BindState }
    $s = $script:bindState
    $file = Get-BindFile; $there = $file -and (Test-Path -LiteralPath $file -PathType Leaf)
    # (The bar: the views, and "Reset all".)
    $bar = New-Object Windows.Controls.DockPanel; $bar.Margin = New-Edge 0 0 0 8; $bar.LastChildFill = $false
    $all = New-Object Windows.Controls.Button
    $all.Style = $window.FindResource('Quiet'); $all.Content = T 'bindResetAll'; $all.ToolTip = T 'bindResetAllTip'; $all.Margin = New-Edge 0 0 0 0
    $all.IsEnabled = (Test-BindChanged $s) -or $there
    $all.Add_Click({ Invoke-BindReset '*' })
    [Windows.Controls.DockPanel]::SetDock($all, 'Right'); [void]$bar.Children.Add($all)
    $views = New-Object Windows.Controls.StackPanel; $views.Orientation = 'Horizontal'
    foreach ($v in 'keys', 'ps', 'xbox') {
        $chip = New-Object Windows.Controls.RadioButton
        $chip.Style = $window.FindResource('Chip'); $chip.GroupName = 'bindView'; $chip.Tag = $v; $chip.IsChecked = ($script:bindView -eq $v); $chip.Margin = New-Edge 0 0 6 0
        $in = New-Object Windows.Controls.StackPanel; $in.Orientation = 'Horizontal'
        $glyph = if ($v -eq 'keys') { New-BindMouseGlyph 'Mouse1' 16 } elseif ($v -eq 'ps') { New-BindPadGlyph 'a' 'ps' 17 } else { New-BindPadGlyph 'a' 'xbox' 17 }
        [void]$in.Children.Add($glyph)
        $t = New-Text (T "bindView_$v") 12.5 1 $null -Bold; $t.Margin = New-Edge 7 0 2 0; [void]$in.Children.Add($t)
        $chip.Content = $in
        $chip.Add_Click({ param($from, $x) Set-BindView "$($from.Tag)" })
        [void]$views.Children.Add($chip)
    }
    [void]$bar.Children.Add($views)
    [void]$panel.Children.Add($bar)
    if (-not $list.ok) {
        $card = New-Object Windows.Controls.Border; $card.Style = $window.FindResource('Card')
        $p = New-Object Windows.Controls.StackPanel
        $exe = [IO.Path]::GetFileName("$($script:victory)")
        $why = switch ("$($list.why)") { 'version' { T 'bindWhy_version' @("$($list.version)") } 'run' { T 'bindWhy_run' @($exe) } 'cut' { T 'bindWhy_cut' } 'header' { T 'bindWhy_header' } default { T 'bindWhy_empty' } }
        [void]$p.Children.Add((New-Text (T 'bindListFailed' @($why)) 12.5 1 '#ffd166' -Wrap))
        if ($there) { $k = New-Text (T 'bindListKept' @($file)) 11.5 0.75 $null -Wrap; $k.Margin = New-Edge 0 8 0 0; [void]$p.Children.Add($k) }
        $card.Child = $p
        [void]$panel.Children.Add($card)
        return
    }
    # (What it says: how it is used, and what the runtime made of the file.)
    $intro = New-Text (T $(if ($script:bindView -eq 'keys') { 'bindIntroKeys' } else { 'bindIntroPad' })) 11.5 0.72 $null -Wrap; $intro.Margin = New-Edge 2 0 0 3
    [void]$panel.Children.Add($intro)
    if (-not $script:bindCheck) { $script:bindCheck = @{ key = 'bindCheckNone'; values = @(); warn = $false } }
    $check = New-Text (T $script:bindCheck.key $script:bindCheck.values) 11.5 $(if ($script:bindCheck.warn) { 1 } else { 0.85 }) $(if ($script:bindCheck.warn) { '#ffd166' } else { $null }) -Wrap
    $check.Margin = New-Edge 2 0 0 10
    if ($file) { $check.ToolTip = T 'bindFileTip' @($file) }
    [void]$panel.Children.Add($check)
    # (The rows in two cards side by side, as on the part "Settings".)
    $grid = New-Object Windows.Controls.Grid
    foreach ($w in 1, 16, 1) { $col = New-Object Windows.Controls.ColumnDefinition; $col.Width = if ($w -eq 1) { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) } else { New-Object Windows.GridLength $w }; $grid.ColumnDefinitions.Add($col) }
    $cols = @()
    foreach ($at in 0, 2) {
        $card = New-Object Windows.Controls.Border; $card.Style = $window.FindResource('Card'); $card.Padding = New-Edge 18 12 18 8
        $p = New-Object Windows.Controls.StackPanel; $card.Child = $p; $cols += $p
        Add-Cell $grid $at $card
    }
    if ($script:bindView -eq 'keys') { Add-BindKeyColumns $list $s $cols } else { Add-BindPadColumns $list $s $cols $script:bindView }
    [void]$panel.Children.Add($grid)
}
function Set-BindView($view) {
    if ($view -notin 'keys', 'ps', 'xbox') { $view = 'keys' }
    $script:bindView = $view
    Show-Bindings
}
# "Reset" of a row (the action or the pad button, by the view), or of everything ('*', after a question).
function Invoke-BindReset($id) {
    $s = $script:bindState
    if (-not $s) { return }
    if ($id -eq '*') {
        $file = Get-BindFile
        if (-not $Shot -and -not (Show-Ask (T 'askBindResetTitle') (T 'askBindReset' @($file, "`n")) (T 'askBindResetYes') (T 'bindCancel'))) { return }
        Reset-AllBindings $s
    } else { Reset-Binding $s $(if ($script:bindView -eq 'keys') { 'key' } else { 'pad' }) $id }
    Save-BindState
    Show-Bindings
}

# ---- Taking an input ----
# The card over the window, made once; filled for the row that waits (Show-BindCatch).
function New-BindOverlay {
    $layer = New-Object Windows.Controls.Grid
    $layer.Background = Get-Brush '#c80c0710'; $layer.Visibility = 'Collapsed'
    [Windows.Controls.Grid]::SetRowSpan($layer, 3); [Windows.Controls.Panel]::SetZIndex($layer, 40)
    $card = New-Object Windows.Controls.Border
    $card.Width = 600; $card.HorizontalAlignment = 'Center'; $card.VerticalAlignment = 'Center'
    $card.CornerRadius = New-Object Windows.CornerRadius 16; $card.Background = Get-Brush '#fb1b1224'; $card.BorderBrush = Get-Brush '#99e2cce8'; $card.BorderThickness = New-Object Windows.Thickness 1
    $card.Padding = New-Edge 26 22 26 20
    $glow = New-Object Windows.Media.Effects.DropShadowEffect; $glow.Color = [Windows.Media.ColorConverter]::ConvertFromString('#fd8ab4'); $glow.BlurRadius = 36; $glow.ShadowDepth = 0; $glow.Opacity = 0.4
    $card.Effect = $glow
    [void]$layer.Children.Add($card)
    $layer.Add_PreviewMouseDown({ param($from, $x) Receive-BindMouse $x })
    $ui.Root.Children.Insert($ui.Root.Children.Count - 1, $layer)
    $script:bindLayer = $layer
    $t = New-Object Windows.Threading.DispatcherTimer
    $t.Interval = [TimeSpan]::FromMilliseconds(40)
    $t.Add_Tick({ Step-BindCatch })
    $script:bindTimer = $t
}
function New-BindButton($text, $tag, $style = 'Quiet') {
    $b = New-Object Windows.Controls.Button
    $b.Style = $window.FindResource($style); $b.Content = $text; $b.Tag = $tag; $b.Margin = New-Edge 8 0 0 0
    $b.Add_Click({ param($from, $x) Invoke-BindButton "$($from.Tag)" })
    $b
}
function Show-BindCatch {
    $c = $script:bindCatch
    if (-not $c -or -not $script:bindLayer) { return }
    $list = $script:bindList; $pad = $c.view -ne 'keys'
    $p = New-Object Windows.Controls.StackPanel
    $icons = New-Object Windows.Controls.StackPanel; $icons.Orientation = 'Horizontal'; $icons.Margin = New-Edge 0 0 0 12
    if ($pad) { foreach ($id in 'a', 'b', 'x', 'y') { $g = New-BindPadGlyph $id $c.view 30; $g.Margin = New-Edge 0 0 8 0; [void]$icons.Children.Add($g) } }
    else { $k = New-BindCap 'W' $false; $k.Margin = New-Edge 0 0 8 0; [void]$icons.Children.Add($k); $m = New-BindMouseGlyph 'Mouse1' 28; [void]$icons.Children.Add($m) }
    [void]$p.Children.Add($icons)
    $title = New-Text (T 'bindPress') 20 1 $null -Bold; [void]$p.Children.Add($title)
    $what = if ($pad) { "$(Get-BindPadText $list $c.id $c.view)" } else { Get-BindActionText $list $c.id }
    $for = New-Text (T 'bindPressFor' @($what)) 14 0.92 '#ffb27a' -Wrap; $for.Margin = New-Edge 0 4 0 8; [void]$p.Children.Add($for)
    $hint = New-Text (T $(if ($pad) { 'bindPressPad' } else { 'bindPressKeys' })) 12.5 0.8 $null -Wrap; [void]$p.Children.Add($hint)
    # (What cannot be read, and a key the runtime does not know.)
    $note = "$($c.note)"
    if ($pad) {
        if ($script:bindPadNote) { $note = (@($script:bindPadNote, $note) | Where-Object { $_ }) -join ' ' }
        elseif ($c.view -eq 'ps' -and -not (Test-Path -LiteralPath (Join-Path (Split-Path "$($script:victory)") 'SDL3.dll') -PathType Leaf)) { $note = (@((T 'bindPadNoSdl' @([IO.Path]::GetFileName("$($script:victory)"))), $note) | Where-Object { $_ }) -join ' ' }
    }
    if ($note) { $n = New-Text $note 12 1 '#ffd166' -Wrap; $n.Margin = New-Edge 0 8 0 0; [void]$p.Children.Add($n) }
    if ($pad) {
        $h = New-BindHead (T 'bindPickHead') $false; $h.Margin = New-Edge 0 14 0 6; [void]$p.Children.Add($h)
        $wrap = New-Object Windows.Controls.WrapPanel; $wrap.Margin = New-Edge -4 0 0 0
        foreach ($id in @($list.pads.Values | Sort-Object { $_.order } | ForEach-Object { $_.id })) {
            $b = New-Object Windows.Controls.Button
            $b.Style = $window.FindResource('Quiet'); $b.Content = New-BindPadGlyph $id $c.view 20; $b.Tag = "pick:$id"; $b.ToolTip = Get-BindPadText $list $id $c.view
            $b.Margin = New-Edge 4 0 0 6; $b.MinWidth = 44
            $b.Add_Click({ param($from, $x) Invoke-BindButton "$($from.Tag)" })
            [void]$wrap.Children.Add($b)
        }
        [void]$p.Children.Add($wrap)
    }
    $foot = New-Object Windows.Controls.DockPanel; $foot.Margin = New-Edge 0 16 0 0; $foot.LastChildFill = $false
    $buttons = New-Object Windows.Controls.StackPanel; $buttons.Orientation = 'Horizontal'
    [void]$buttons.Children.Add((New-BindButton (T $(if ($pad) { 'bindUnbindPad' } else { 'bindUnbindKey' })) 'none'))
    [void]$buttons.Children.Add((New-BindButton (T 'bindCancel') 'cancel'))
    [Windows.Controls.DockPanel]::SetDock($buttons, 'Right'); [void]$foot.Children.Add($buttons)
    $left = New-Text (T 'bindLeft' @([int]$c.left)) 11.5 0.6; $left.VerticalAlignment = 'Center'; $script:bindLeftText = $left
    [void]$foot.Children.Add($left)
    [void]$p.Children.Add($foot)
    $script:bindLayer.Children[0].Child = $p
}
# A row clicked: its input waits (the view's: an action, or a pad's button pressed).
function Open-BindCatch($id) {
    $list = $script:bindList
    if (-not $list -or -not $list.ok -or -not $script:bindLayer) { return }
    if ($script:bindView -eq 'keys') { if (-not $list.actions.Contains("$id")) { return } } elseif (-not $list.pads.Contains("$id")) { return }
    $script:bindCatch = @{ view = $script:bindView; id = "$id"; until = (Get-Date).AddSeconds(10); left = 10; note = '' }
    $script:bindPadNote = ''
    Show-BindCatch
    $script:bindLayer.Visibility = 'Visible'
    if ($Shot) { return }
    if ($script:bindView -ne 'keys') { [void]$window.Dispatcher.BeginInvoke([Action] { if ($script:bindCatch) { Start-BindPads } }, [Windows.Threading.DispatcherPriority]::Background) }
    $script:bindTimer.Start()
}
function Close-BindCatch {
    if ($script:bindTimer) { $script:bindTimer.Stop() }
    Stop-BindPads
    if ($script:bindLayer) { $script:bindLayer.Visibility = 'Collapsed' }
    $script:bindCatch = $null
}
# The card's clock: ten seconds without an input leave everything as it was; on a pad's view the
# pads are read.
function Step-BindCatch {
    $c = $script:bindCatch
    if (-not $c) { $script:bindTimer.Stop(); return }
    $left = [int][math]::Ceiling(($c.until - (Get-Date)).TotalSeconds)
    if ($left -le 0) { Close-BindCatch; return }
    if ($left -ne $c.left) { $c.left = $left; if ($script:bindLeftText) { $script:bindLeftText.Text = T 'bindLeft' @($left) } }
    if ($c.view -ne 'keys' -and $script:bindPadOn) {
        $now = @(Read-BindPads)
        $new = @($now | Where-Object { $script:bindPadHeld -notcontains $_ })
        $script:bindPadHeld = $now
        if ($new.Count) { Complete-BindCatch $new[0] }
    }
}
# A key pressed in the window while an input waits: Esc cancels; on the keyboard's view the key is
# taken (Shift, Ctrl and Alt as either side: Get-KeyCode); it goes no further.
function Receive-BindKey($x) {
    $c = $script:bindCatch
    if (-not $c) { return }
    $x.Handled = $true
    $key = if ($x.Key -eq [Windows.Input.Key]::System) { $x.SystemKey } else { $x.Key }
    if ($key -eq [Windows.Input.Key]::Escape) { Close-BindCatch; return }
    if ($c.view -ne 'keys') { return }
    $vk = Get-KeyCode $key
    if (-not $vk) { return }
    $name = $script:bindList.byVk[[int]$vk]
    if (-not $name) { $c.note = T 'bindUnknownKey'; Show-BindCatch; return }
    Complete-BindCatch $name
}
# A mouse button pressed on the card or around it while a key waits: taken (not on the card's buttons).
function Receive-BindMouse($x) {
    $c = $script:bindCatch
    if (-not $c -or $c.view -ne 'keys') { return }
    $d = $x.OriginalSource
    while ($d) {
        if ($d -is [Windows.Controls.Primitives.ButtonBase]) { return }
        $up = if ($d -is [Windows.Media.Visual] -or $d -is [Windows.Media.Media3D.Visual3D]) { [Windows.Media.VisualTreeHelper]::GetParent($d) } else { $null }
        if (-not $up) { $up = [Windows.LogicalTreeHelper]::GetParent($d) }
        $d = $up
    }
    $vk = switch ("$($x.ChangedButton)") { 'Left' { 1 } 'Right' { 2 } 'Middle' { 4 } 'XButton1' { 5 } 'XButton2' { 6 } default { 0 } }
    if (-not $vk) { return }
    $x.Handled = $true; $script:bindSwallow = $true
    $name = $script:bindList.byVk[[int]$vk]
    if ($name) { Complete-BindCatch $name }
}
function Invoke-BindButton($what) {
    $c = $script:bindCatch
    if (-not $c) { return }
    if ($what -eq 'cancel') { Close-BindCatch; return }
    if ($what -eq 'none') { Complete-BindCatch ''; return }
    if ($what -like 'pick:*') { Complete-BindCatch $what.Substring(5) }
}
# The question when the input is in use already ($null where it is not): its title and text.
function Get-BindQuestion($view, $id, $press) {
    $list = $script:bindList; $s = $script:bindState
    if (-not $press) { return $null }
    if ($view -eq 'keys') {
        $others = @(Get-BindConflicts $s $list $id $press)
        if (-not $others.Count) { return $null }
        $name = Get-BindKeyText $list $press
        $theirs = (@($others | ForEach-Object { '„' + (Get-BindActionText $list $_) + '“' }) -join ', ')
        if ($config.language -ne 'de') { $theirs = (@($others | ForEach-Object { '“' + (Get-BindActionText $list $_) + '”' }) -join ', ') }
        return @{ title = (T 'askBindTitle' @($name)); text = (T 'askBindKey' @($name, $theirs, "`n", (Get-BindKeysText $list @(Get-BindExplicit $s $list $id)))) }
    }
    $others = @(Get-BindPadConflicts $s $list $id $press)
    if (-not $others.Count) { return $null }
    $game = Get-BindPadText $list $press $view
    $old = @(Get-BindPadSeen $s $id)
    $oldText = if ($old.Count) { (@($old | ForEach-Object { Get-BindPadText $list $_ $view }) -join ', ') } else { T 'bindPadNothing' }
    @{ title = (T 'askBindTitle' @($game)); text = (T 'askBindPad' @((@($others | ForEach-Object { Get-BindPadText $list $_ $view }) -join ', '), $game, (Get-BindPadActs $list @($press)), "`n", (Get-BindPadText $list $id $view), $oldText)) }
}
# The input taken (a key's or mouse button's name, a pad button's id, '' for none): where it is in
# use already, after the question; then written and checked.
function Complete-BindCatch($press) {
    $c = $script:bindCatch
    if (-not $c) { return }
    Close-BindCatch
    if (-not $script:bindState) { $script:bindState = New-BindState }
    $q = Get-BindQuestion $c.view $c.id $press
    $mode = ''
    if ($q) {
        $answer = Show-Ask $q.title $q.text (T 'askBindSwap') (T 'bindCancel') '' (T 'askBindReplace')
        if ("$answer" -eq 'other') { $mode = 'replace' } elseif ($answer -eq $true) { $mode = 'swap' } else { Show-Bindings; return }
    }
    if ($c.view -eq 'keys') { Set-BindKey $script:bindState $script:bindList $c.id $press $mode } else { Set-BindPad $script:bindState $script:bindList $c.id $press $mode }
    Save-BindState
    Show-Bindings
}

# ---- Kept up to date ----
# Whether the part is offered, looked at anew when the runtime, its family or the language is
# another (Step-Bindings, on the window's timer): its pick shown or hidden, and the part made anew
# where it is shown.
function Update-BindingsShown {
    $runtime = "$($script:victory)|$($script:kin)"
    $script:bindSeen = "$runtime|$($config.language)"
    if ($runtime -ne $script:bindFor) { $script:bindFor = $runtime; $script:bindList = $null; $script:bindState = $null; $script:bindCheck = $null }
    $script:bindShown = [bool](Test-BindingsShown)
    if ($ui.PlayControlsPick) { $ui.PlayControlsPick.Visibility = $(if ($script:bindShown) { 'Visible' } else { 'Collapsed' }) }
    if (-not $script:bindShown -and $script:playTab -eq 'controls') { Set-PlayTab 'main' }
    if ($ui.PlayControls -and $ui.PlayControls.Visibility -eq 'Visible') { Show-Bindings }
}
function Step-Bindings { if ("$($script:victory)|$($script:kin)|$($config.language)" -ne $script:bindSeen) { Update-BindingsShown } }
# For whoever changes it (launcher.ps1, -Poke): bindview=keys|ps|xbox, the part on that view;
# bindcatch=<action or pad button>, the card of that row waiting (nothing is read); bindset=<row>:<input>,
# a row set as if taken (nothing is written with -Shot); bindask=<row>:<input>, with -Shot the
# question of that input as a picture; bindstate, a line of what the part is.
function Invoke-BindingsPoke($key, $value) {
    Step-Bindings
    $row, $press = "$value" -split ':', 2
    switch ($key) {
        'bindview' { Set-Tab 'play'; Set-PlayTab 'controls'; Set-BindView $value }
        'bindcatch' { Set-Tab 'play'; Set-PlayTab 'controls'; Open-BindCatch $value }
        'bindset' {
            Set-Tab 'play'; Set-PlayTab 'controls'
            if (-not $script:bindState) { Show-Bindings }
            $list = $script:bindList
            if (-not $list -or -not $list.ok) { throw "-Poke: bindset needs the runtime's list of controls" }
            if ($list.actions.Contains($row)) { $script:bindView = 'keys'; Set-BindKey $script:bindState $list $row $(if ($press -eq 'none') { '' } else { Find-BindInput $list $press }) 'replace' }
            elseif ($list.pads.Contains($row)) { if ($script:bindView -eq 'keys') { $script:bindView = 'ps' }; Set-BindPad $script:bindState $list $row $(if ($press -eq 'none') { '' } else { $press }) 'swap' }
            elseif ($list.options.Contains($row)) { Set-BindOption $script:bindState $list $row ($press -eq '1') }
            else { throw "-Poke: bindset: no row '$row'" }
            Save-BindState; Show-Bindings
        }
        'bindask' {
            Set-Tab 'play'; Set-PlayTab 'controls'
            if (-not $script:bindState) { Show-Bindings }
            if (-not $script:bindList -or -not $script:bindList.ok) { throw "-Poke: bindask needs the runtime's list of controls" }
            $view = if ($script:bindList.actions.Contains($row)) { 'keys' } else { if ($script:bindView -eq 'keys') { 'ps' } else { $script:bindView } }
            $q = Get-BindQuestion $view $row $(if ($view -eq 'keys') { Find-BindInput $script:bindList $press } else { $press })
            if (-not $q) { throw "-Poke: bindask: '$press' is not in use elsewhere" }
            if ($Shot) { $null = Show-Ask $q.title $q.text (T 'askBindSwap') (T 'bindCancel') $ShotOut (T 'askBindReplace'); exit 0 }
        }
        'bindstate' {
            $list = if ($script:bindShown) { Get-BindList } else { $null }
            "bindings: shown=$($script:bindShown) env=$(Get-BindEnvName) file=$(Get-BindFile) list=$(if (-not $list) { '-' } elseif ($list.ok) { 'ok' } else { $list.why })"
        }
        default { throw "-Poke: $key is none of bindview, bindcatch, bindset, bindask, bindstate" }
    }
}

if ($ui.ControlsHost -and $ui.PlayControls -and $ui.Root) {
    New-BindOverlay
    $window.Add_PreviewKeyDown({ param($from, $x) Receive-BindKey $x })
    # (The mouse button that was taken is let go of without its click.)
    $window.Add_PreviewMouseUp({ param($from, $x) if ($script:bindSwallow) { $script:bindSwallow = $false; $x.Handled = $true } })
    $timer.Add_Tick({ Step-Bindings })
    # (The part is made when it is shown: by its pick, or by Set-PlayTab from anywhere.)
    $bindShownWatch = [ComponentModel.DependencyPropertyDescriptor]::FromProperty([Windows.UIElement]::VisibilityProperty, [Windows.UIElement])
    # (Each time it is shown its file is read again: the game's menu may have changed it meanwhile.)
    $bindShownWatch.AddValueChanged($ui.PlayControls, { if ($ui.PlayControls.Visibility -eq 'Visible') { if (-not $script:bindCatch) { $script:bindState = $null; $script:bindCheck = $null }; Show-Bindings } })
    Update-BindingsShown
}
