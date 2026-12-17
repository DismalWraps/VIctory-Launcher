# The tab "Social": Palmline Social (profile, friends, sessions, crews and the opt-in sync) and the
# local channel the game's overlay talks to. Read into launcher.ps1 after the other parts (it uses
# that file's window, texts, settings and functions; it is not run by itself). What has no window
# is in launcher-social-net.ps1, read here.
#
# Social is the player's choice: off until it is turned on (the switch in this tab, in the first
# tab's settings, or the one question at the start while it is undecided). Off, nothing goes to the
# social server: no address is asked, no token refreshed, no presence, no sync, no channel.
#   - The server: VICTORY_SOCIAL_SERVER in the environment (tests, one's own server), else the
#     address the player saves here, else the package's social-source.txt (one line), else the
#     project's server ($script:projectServer in launcher.ps1). https always; http only for this
#     PC itself (local tests). Its /v1/meta is asked while the tab is open and signed out: an
#     answer that does not come is said calmly in the tab, and sign-in waits for the server.
#   - Sign-in: the access token lives in memory only; the refresh token too, unless "Stay signed in"
#     is ticked: then it is kept for this Windows user alone (DPAPI) in social-<server>.bin in the
#     launcher's folder. Sign-out deletes it. Nothing else is written unless the player acts.
#   - The calls run in background runspaces; a timer of the window takes their answers, keeps the
#     presence heartbeat (online, away while minimised, story while the game runs) and the event
#     stream (long poll) going while signed in.
#   - A session hosted or joined here starts the game through the usual start with <KIN>_MP=hub and
#     <KIN>_MP_TICKET=<bundle> for that start only. A direct session (LAN/VPN) shows the host's IP
#     address to all players: the tab says so and asks for a tick first.
#   - The channel (design §8.5): a named pipe for the current user only, its name and key new each
#     launcher start, passed to the game as PALMLINE_SOCIAL_PIPE and PALMLINE_SOCIAL_KEY while signed in.
#   - Sync (each switch off until turned on, only with Social on): settings (allowlisted keys of the
#     launcher, the radio, F1's settings.ini and controls.ini), the save slots of the save in use, the
#     story's achievements. Before a start and after the game exits; a conflict is always asked.
#
# For whoever changes it (-Poke social=<verb>): fake:<file.json> shows recorded answers with no
# network; tab:<profile|friends|sessions|crews|sync|signin|signup|recover|discord|off>; server:<url>
# (this run only); ask, codes, conflict, preview, report (a dialog or screen as a picture); emblem
# (the crew editor); channel (prints the channel's name); meta (asks /v1/meta now and prints it);
# resume (takes up a kept sign-in now and waits for it).

. (Join-Path $PSScriptRoot 'launcher-social-net.ps1')
$script:socNet = Join-Path $PSScriptRoot 'launcher-social-net.ps1'

foreach ($language in 'de', 'en') {
    $more = @{
        en = @{
            tabSocial = 'SOCIAL'; hSocial = 'PALMLINE SOCIAL'
            socIntro = 'Play online with friends: profile, friends, invites, sessions and crews. Needs an account on the session server (made here in the launcher). Off until you turn it on; off, the launcher sends nothing to the server.'
            socOn = 'Palmline Social on'; socOnTag = 'Profile, friends, sessions, crews and the optional sync. Off: no connection to the social server at all.'
            socAskTitle = 'Join Palmline Social?'
            socAskText = 'Profile, friends, invites, sessions and crews; needs an account on the session server.{0}{0}You can change this any time in the Social tab or in the settings.'
            socAskNever = 'Don''t show again'; socAskYes = 'Yes'; socAskNo = 'No'
            socSubProfile = 'Profile'; socSubFriends = 'Friends'; socSubSessions = 'Sessions'; socSubCrews = 'Crews'; socSubSync = 'Sync'
            hSocServer = 'SERVER'; socServerFrom = '{0}   (set by the package)'; socServerOwn = '{0}   (your choice)'; socServerNone = 'The package names no social server (social-source.txt). Type the address of one:'
            socServerProject = '{0}   (Palmline''s server)'; socServerEnv = '{0}   (set by VICTORY_SOCIAL_SERVER)'
            socServerDown = 'The server cannot be reached right now. Social waits and tries again by itself; the rest of the launcher works as usual.'
            socServerOld = 'This server needs a newer launcher ({0} or later). Update the launcher to use Social.'
            socAccountWeb = 'Manage your account on the web'
            socServerChange = 'Change…'; socServerSave = 'Save'; socServerReset = 'Use the standard server'; socServerBad = 'Not usable: https://… only (http only for this PC itself).'
            hSocSignIn = 'SIGN IN'; socLogin = 'Login ID'; socPassword = 'Password'; socPassword2 = 'Password again'; socStay = 'Stay signed in on this PC'
            socStayTag = 'Kept for this Windows user only (encrypted by Windows). Off: you sign in again at the next start.'
            socSignIn = 'Sign in'; socOr = '— or —'; socDiscord = 'Sign in with Discord'; socForgot = 'Forgot the password? Use a recovery code →'
            hSocNew = 'NEW HERE?'; socNewText = 'No email needed. You get recovery codes instead; keep them safe. Without them and without a linked Discord a lost password cannot be recovered: nobody can help then, the admin neither.'
            socName = 'Display name'; socCreate = 'Create account'; socDiscordNew = 'Continue with Discord'; socDiscordOnly = 'Only your Discord ID is used.'
            socBadLogin = 'Login ID: 3 to 32 of a-z, 0-9, dot, _ and -.'; socBadName = 'Display name: 3 to 16 letters, digits, _, - or dot.'; socBadPassword = 'Password: 10 to 128 characters.'; socBadPassword2 = 'The two passwords differ.'
            socWorking = 'Working…'; socPow = 'A small proof of work against mass sign-ups: a few seconds…'
            hSocCodes = 'YOUR RECOVERY CODES'; socCodesText = 'Shown this once. With one of them you get back in if you forget the password; each works once. Keep them where you keep passwords.'
            socCodesCopy = 'Copy'; socCodesSave = 'Save as text file…'; socCodesPrint = 'Print'; socCodesType = 'To finish, type code no. {0}:'; socCodesConfirm = 'Finish sign-up'
            socCodesOptional = 'Recovery codes for your account (optional with Discord; shown this once):'; socCodesDone = 'Done'
            socCodesCopied = 'Copied.'; socCodesSaved = 'Saved to {0}'
            hSocRecover = 'RECOVER WITH A CODE'; socCode = 'Recovery code'; socNewPassword = 'New password'; socRecover = 'Set new password and sign in'; socBack = '← Back'
            socRecoverText = 'Each code works once. All other devices are signed out.'
            hSocDiscord = 'DISCORD'; socDiscordCode = 'Your code: {0}'; socDiscordCheck = 'Check that the browser page shows the same code. If it shows another, close it: someone else started that sign-in.'
            socDiscordOpen = 'Open Discord in the browser'; socDiscordWait = 'Waiting for the browser…'; socDiscordName = 'Pick a display name for your new account:'; socDiscordFinish = 'Create account'
            socDiscordFailed = 'Discord sign-in failed: {0}'; socCancel = 'Cancel'
            socSignedAs = 'Signed in as {0}'; socSignOut = 'Sign out'; socCopyId = 'Copy ID'
            socLevel = 'Level {0}'; socPlay = '{0} h online'; socSessionsN = '{0} sessions'; socCrewOf = 'Crew [{0}] {1}'
            hSocLook = 'APPEARANCE'; socAvatar = 'Avatar'; socUseDiscord = 'Use Discord avatar'; socRename = 'Change name'; socRenameWhen = 'Once in 30 days.'
            hSocPrivacy = 'PRIVACY'; socPrivProfile = 'Level and stats seen by'; socPrivOnline = 'Show me online to'; socPrivRequests = 'Friend requests from'; socPrivInvites = 'Invites from'
            socPrivOffline = 'Appear offline'; socPrivSearch = 'Others can find me by name'
            socAud_everyone = 'Everyone'; socAud_friends = 'Friends'; socAud_nobody = 'Nobody'
            hSocSecurity = 'SECURITY'; socPwSet = 'Password: set'; socPwNone = 'Password: none'; socDiscordLinked = 'Discord: linked'; socDiscordNone = 'Discord: not linked'
            socCodesLeft = 'Recovery codes: {0} left'; socCodesNew = 'New codes'; socCodesLow = 'Fewer than 3 codes left: make new ones.'
            hSocDevices = 'SIGNED-IN DEVICES'; socDeviceThis = '(this one)'; socDeviceOut = 'Sign out'
            hSocAch = 'ACHIEVEMENTS'; socAchStory = 'Story (reported by the game)'; socAchMp = 'Online (granted by the server)'; socAchNone = 'None yet.'; socAchOff = 'Turn on "Sync achievements" under Sync to see them here.'
            socAchRow = '{0}   {1} %   {2}'
            hSocAdd = 'ADD A FRIEND'; socAddHint = 'Name or player ID (P-…)'; socAddSend = 'Send request'; socSearch = 'Search'; socAdd = 'Add'
            hSocRequests = 'REQUESTS ({0})'; socAccept = 'Accept'; socDecline = 'Decline'; socBlock = 'Block'; socWithdraw = 'Withdraw'; socSentTo = 'Sent to {0}'
            hSocOnline = 'ONLINE ({0})'; hSocOffline = 'OFFLINE ({0})'; socNoFriends = 'No friends yet: send a request above.'
            socSt_online = 'Online'; socSt_away = 'Away'; socSt_story = 'Playing story'; socSt_session = 'In session "{0}" {1}/{2}'; socSt_offline = 'Offline'; socSeen_today = 'last seen today'; socSeen_this_week = 'last seen this week'
            socInvite = 'Invite'; socJoin = 'Join'; socRemove = 'Remove'; socReport = 'Report'; hSocBlocks = 'BLOCKED'; socUnblock = 'Unblock'
            socReportTitle = 'Report {0}'; socReportText = 'Why? The report goes to the server''s moderators with a copy of what is reported.'; socReportSend = 'Send report'; socReportNote = 'Note (optional, up to 500 characters)'
            socReason_cheating = 'Cheating'; socReason_harassment = 'Harassment'; socReason_hate = 'Hate'; socReason_sexual = 'Sexual content'; socReason_spam = 'Spam'; socReason_name = 'Offensive name'; socReason_impersonation = 'Impersonation'; socReason_other = 'Other'
            hSocInvites = 'INVITES'; socInviteRow = '{0} invites you to "{1}" ({2}/{3})'; socNoInvites = 'No invites.'
            hSocHost = 'HOST A SESSION'; socSessionName = 'Name'; socWho = 'Who may join'; socLobby_public = 'Public'; socLobby_friends = 'Friends'; socLobby_crew = 'Crew'; socLobby_private = 'Invited only'
            socPlayers = 'Players'; socMods = 'Allow mods (not in public sessions)'; socHostStart = 'Host and start game'
            socHostNote = 'The game starts in multiplayer; your story saves are not touched (the session plays in a copy).'
            hSocYours = 'YOUR SESSION'; socYoursRow = '"{0}" · {1} · {2} players'; socInviteFriend = 'Invite friend'; socEnd = 'End session'; socKick = 'Remove'
            hSocJoinable = 'JOINABLE (friends'' and crew sessions)'; socJoinRow = '"{0}" by {1}  {2}/{3}'; socBuildOk = 'same game build ✓'; socBuildNo = 'other game build ✗'; socNoJoinable = 'Nothing to join right now.'
            socNoIp = 'No IP address is shown or shared: everything goes through the session server.'
            socNoRuntime = 'Choose a Palmline runtime and the game first (Play tab): a session needs both.'
            socRunningJoin = 'Close the game and join?'; socRunningJoinText = 'The game is running. To join "{0}" it is closed (like the Stop button) and started again in the session.'
            socRunningYes = 'Close and join'
            hSocDirect = 'DIRECT CONNECTION (LAN OR VPN)'; socDirectWarn = 'Everyone who joins sees the host''s IP address. Use it only with people you trust, on a LAN or a VPN.'
            socDirectHost = 'Host'; socDirectJoin = 'Join'; socDirectPort = 'Port'; socDirectAddr = 'Address of the host (IP or name, optional :port)'; socDirectPw = 'Password (optional)'
            socDirectName = 'Your name in the session'; socDirectOk = 'I understand that my IP address is visible to the players'; socDirectStart = 'Start game'
            socDirectNote = 'Works without Social and without the session server.'
            hSocMyCrews = 'MY CREWS'; socActive = 'active'; socMakeActive = 'Make active'; socNoCrews = 'You are in no crew yet.'; socCrewInvite = '{0} invites you to [{1}] {2}'
            hSocCreate = 'CREATE A CREW'; socCrewName = 'Name (3–24)'; socCrewTag = 'Tag (2–4, A–Z 0–9)'; socCrewMotto = 'Motto'; socJoinMode = 'Joining'; socJoin_invite = 'Invite only'; socJoin_request = 'On request'; socJoin_open = 'Open'
            socCrewCreate = 'Create crew'; socCrewSave = 'Save emblem'; socEmblem = 'Emblem'; socLookLocked = 'Crew look can be changed from {0}'; socCrewRequest = 'Ask to join a crew by its ID (C-…)'; socCrewRequestGo = 'Ask'
            hSocChat = 'CHAT'; socChatSend = 'Send'; socChatHint = 'Message, up to 500 characters'; socChatDeleted = '(deleted)'; socDelete = 'Delete'
            hSocMembers = 'MEMBERS ({0})'; socRole_leader = 'leader'; socRole_officer = 'officer'; socRole_member = 'member'; socLeave = 'Leave crew'; socMakeOfficer = 'Make officer'; socMakeMember = 'Make member'
            socInviteById = 'Invite (name or P-ID)'; socRequests = 'Requests'
            socEmBackground = 'Background'; socEmColour = 'Colour'; socEmLayers = 'Layers ({0} of 8)'; socEmAdd = 'Add layer'; socEmText = 'Text'; socEmFont = 'Font'; socEmFlip = 'Mirror'
            socEmShape = 'Shape'; socEmX = 'Left/right'; socEmY = 'Up/down'; socEmScale = 'Size'; socEmRot = 'Turn'
            hSocSync = 'SYNC'; socSyncText = 'Each one is off until you turn it on. The launcher syncs before a start and after the game ends, never while it runs. Nothing specific to this PC is synced (paths, graphics card, resolution, monitor, devices).'
            socSyncSettings = 'Sync settings'; socSyncSettingsTag = 'Launcher choices, F1 options, controls and radio settings: only keys that are the same on every PC.'
            socSyncSaves = 'Sync saves'; socSyncSavesTag = 'The story save slots of the save in use. Versions are kept on the server; a conflict is always asked, never overwritten silently.'
            socSyncAch = 'Sync achievements'; socSyncAchTag = 'The story''s achievements (reported by the game, worth nothing) and the online ones (granted by the server).'
            socSyncAuto = 'Take newer saves without asking when nothing is lost'; socSyncNow = 'Sync now'; socSyncLast = 'Last sync: {0}'; socSyncNever = 'Not synced yet.'
            socSyncBusy = 'Syncing…'; socSyncDone = 'Synced: {0} settings sent, {1} taken; {2} saves sent, {3} taken; achievements {4}.'; socSyncFailed = 'Sync failed: {0}'
            socSyncQuota = 'Cloud saves: {0} of {1} MB used.'; socSyncOffNote = 'Sync works only with Social on and signed in.'
            socPreviewTitle = 'First sync on this PC'; socPreviewText = 'The cloud has other values for these settings:'; socPreviewApply = 'Apply the cloud''s'; socPreviewKeep = 'Keep this PC''s'
            socPreviewRow = '{0} · {1}: this PC {2} → cloud {3}'
            socNewerTitle = 'A newer save in the cloud'; socNewerText = 'Take the newer save from {0}?{1}{1}{2}{1}{3} · {4} %{1}{1}This PC''s copy of the slot has not changed since the last sync.'; socNewerTake = 'Take it'; socNewerKeep = 'Keep this PC''s'
            socConflictTitle = 'Two versions of a save'; socConflictText = 'This slot changed on this PC and on another one since the last sync. Which do you keep? The one not kept stays on the server as a version.'
            socConflictThis = 'THIS PC'; socConflictOther = 'THE OTHER PC'; socConflictKeep = 'Keep this PC''s'; socConflictTake = 'Take the other'; socConflictBoth = 'Keep both'
            socConflictSide = '{0}{3}saved {1}{3}{2} % done'
            socError = '{0}'; socOffline = 'The social server does not answer: {0}'; socSignedOutNote = 'You were signed out. Sign in again.'
            socNoServerYet = 'Set a server first.'; socLoading = 'Loading…'; socRefresh = 'Refresh'; socSent = 'Done.'
            socNote_friend_online = '{0} is online'; socNote_friend_request = 'Friend request from {0}'; socNote_invite = '{0} invites you to "{1}"'; socNote_invite_gone = 'An invite ended'; socNote_crew_message = '[{0}] {1}: {2}'
            socNote_social_offline = 'Social offline'
        }
        de = @{
            tabSocial = 'SOCIAL'; hSocial = 'PALMLINE SOCIAL'
            socIntro = 'Online mit Freunden spielen: Profil, Freunde, Einladungen, Sitzungen und Crews. Braucht ein Konto auf dem Sitzungsserver (hier im Launcher angelegt). Aus, bis du es einschaltest; aus schickt der Launcher nichts an den Server.'
            socOn = 'Palmline Social an'; socOnTag = 'Profil, Freunde, Sitzungen, Crews und der wahlweise Abgleich. Aus: gar keine Verbindung zum Social-Server.'
            socAskTitle = 'Bei Palmline Social mitmachen?'
            socAskText = 'Profil, Freunde, Einladungen, Sitzungen und Crews; braucht ein Konto auf dem Sitzungsserver.{0}{0}Das lässt sich jederzeit im Tab Social oder in den Einstellungen ändern.'
            socAskNever = 'Nicht mehr fragen'; socAskYes = 'Ja'; socAskNo = 'Nein'
            socSubProfile = 'Profil'; socSubFriends = 'Freunde'; socSubSessions = 'Sitzungen'; socSubCrews = 'Crews'; socSubSync = 'Abgleich'
            hSocServer = 'SERVER'; socServerFrom = '{0}   (vom Paket genannt)'; socServerOwn = '{0}   (deine Wahl)'; socServerNone = 'Das Paket nennt keinen Social-Server (social-source.txt). Gib die Adresse eines Servers ein:'
            socServerProject = '{0}   (Palmlines Server)'; socServerEnv = '{0}   (von VICTORY_SOCIAL_SERVER)'
            socServerDown = 'Der Server ist gerade nicht erreichbar. Social wartet und versucht es von selbst wieder; der Rest des Launchers geht wie gewohnt.'
            socServerOld = 'Dieser Server braucht einen neueren Launcher ({0} oder neuer). Aktualisiere den Launcher, um Social zu nutzen.'
            socAccountWeb = 'Konto im Web verwalten'
            socServerChange = 'Ändern…'; socServerSave = 'Speichern'; socServerReset = 'Standardserver nehmen'; socServerBad = 'Nicht verwendbar: nur https://… (http nur für diesen PC selbst).'
            hSocSignIn = 'ANMELDEN'; socLogin = 'Login-ID'; socPassword = 'Passwort'; socPassword2 = 'Passwort noch einmal'; socStay = 'Auf diesem PC angemeldet bleiben'
            socStayTag = 'Nur für diesen Windows-Benutzer aufbewahrt (von Windows verschlüsselt). Aus: Beim nächsten Start meldest du dich neu an.'
            socSignIn = 'Anmelden'; socOr = '— oder —'; socDiscord = 'Mit Discord anmelden'; socForgot = 'Passwort vergessen? Mit einem Wiederherstellungscode →'
            hSocNew = 'NEU HIER?'; socNewText = 'Keine E-Mail nötig. Du bekommst stattdessen Wiederherstellungscodes; bewahre sie gut auf. Ohne sie und ohne verknüpftes Discord ist ein vergessenes Passwort verloren: Dann kann niemand helfen, auch der Betreiber nicht.'
            socName = 'Anzeigename'; socCreate = 'Konto anlegen'; socDiscordNew = 'Mit Discord weiter'; socDiscordOnly = 'Nur deine Discord-ID wird verwendet.'
            socBadLogin = 'Login-ID: 3 bis 32 Zeichen aus a-z, 0-9, Punkt, _ und -.'; socBadName = 'Anzeigename: 3 bis 16 Buchstaben, Ziffern, _, - oder Punkt.'; socBadPassword = 'Passwort: 10 bis 128 Zeichen.'; socBadPassword2 = 'Die beiden Passwörter unterscheiden sich.'
            socWorking = 'Einen Moment…'; socPow = 'Ein kleiner Rechennachweis gegen Massen-Anmeldungen: ein paar Sekunden…'
            hSocCodes = 'DEINE WIEDERHERSTELLUNGSCODES'; socCodesText = 'Nur dieses eine Mal zu sehen. Mit einem davon kommst du wieder hinein, wenn du das Passwort vergisst; jeder gilt einmal. Bewahre sie auf wie Passwörter.'
            socCodesCopy = 'Kopieren'; socCodesSave = 'Als Textdatei speichern…'; socCodesPrint = 'Drucken'; socCodesType = 'Zum Abschluss Code Nr. {0} eintippen:'; socCodesConfirm = 'Anmeldung abschließen'
            socCodesOptional = 'Wiederherstellungscodes für dein Konto (mit Discord freiwillig; nur dieses eine Mal zu sehen):'; socCodesDone = 'Fertig'
            socCodesCopied = 'Kopiert.'; socCodesSaved = 'Gespeichert unter {0}'
            hSocRecover = 'MIT EINEM CODE WIEDERHERSTELLEN'; socCode = 'Wiederherstellungscode'; socNewPassword = 'Neues Passwort'; socRecover = 'Neues Passwort setzen und anmelden'; socBack = '← Zurück'
            socRecoverText = 'Jeder Code gilt einmal. Alle anderen Geräte werden abgemeldet.'
            hSocDiscord = 'DISCORD'; socDiscordCode = 'Dein Code: {0}'; socDiscordCheck = 'Prüfe, dass die Seite im Browser denselben Code zeigt. Zeigt sie einen anderen, schließ sie: Dann hat jemand anderes diese Anmeldung gestartet.'
            socDiscordOpen = 'Discord im Browser öffnen'; socDiscordWait = 'Warte auf den Browser…'; socDiscordName = 'Wähle einen Anzeigenamen für dein neues Konto:'; socDiscordFinish = 'Konto anlegen'
            socDiscordFailed = 'Anmeldung mit Discord fehlgeschlagen: {0}'; socCancel = 'Abbrechen'
            socSignedAs = 'Angemeldet als {0}'; socSignOut = 'Abmelden'; socCopyId = 'ID kopieren'
            socLevel = 'Stufe {0}'; socPlay = '{0} Std. online'; socSessionsN = '{0} Sitzungen'; socCrewOf = 'Crew [{0}] {1}'
            hSocLook = 'AUSSEHEN'; socAvatar = 'Avatar'; socUseDiscord = 'Discord-Avatar nehmen'; socRename = 'Namen ändern'; socRenameWhen = 'Einmal in 30 Tagen.'
            hSocPrivacy = 'PRIVATSPHÄRE'; socPrivProfile = 'Stufe und Werte sehen'; socPrivOnline = 'Online-Status sehen'; socPrivRequests = 'Freundschaftsanfragen von'; socPrivInvites = 'Einladungen von'
            socPrivOffline = 'Offline erscheinen'; socPrivSearch = 'Andere können mich über den Namen finden'
            socAud_everyone = 'Alle'; socAud_friends = 'Freunde'; socAud_nobody = 'Niemand'
            hSocSecurity = 'SICHERHEIT'; socPwSet = 'Passwort: gesetzt'; socPwNone = 'Passwort: keins'; socDiscordLinked = 'Discord: verknüpft'; socDiscordNone = 'Discord: nicht verknüpft'
            socCodesLeft = 'Wiederherstellungscodes: noch {0}'; socCodesNew = 'Neue Codes'; socCodesLow = 'Weniger als 3 Codes übrig: mach neue.'
            hSocDevices = 'ANGEMELDETE GERÄTE'; socDeviceThis = '(dieses)'; socDeviceOut = 'Abmelden'
            hSocAch = 'ERFOLGE'; socAchStory = 'Story (vom Spiel gemeldet)'; socAchMp = 'Online (vom Server vergeben)'; socAchNone = 'Noch keine.'; socAchOff = 'Schalte unter Abgleich „Erfolge abgleichen“ ein, dann stehen sie hier.'
            socAchRow = '{0}   {1} %   {2}'
            hSocAdd = 'FREUND HINZUFÜGEN'; socAddHint = 'Name oder Spieler-ID (P-…)'; socAddSend = 'Anfrage senden'; socSearch = 'Suchen'; socAdd = 'Hinzufügen'
            hSocRequests = 'ANFRAGEN ({0})'; socAccept = 'Annehmen'; socDecline = 'Ablehnen'; socBlock = 'Blockieren'; socWithdraw = 'Zurückziehen'; socSentTo = 'An {0} gesendet'
            hSocOnline = 'ONLINE ({0})'; hSocOffline = 'OFFLINE ({0})'; socNoFriends = 'Noch keine Freunde: Schick oben eine Anfrage.'
            socSt_online = 'Online'; socSt_away = 'Abwesend'; socSt_story = 'Spielt die Story'; socSt_session = 'In der Sitzung „{0}“ {1}/{2}'; socSt_offline = 'Offline'; socSeen_today = 'zuletzt heute gesehen'; socSeen_this_week = 'zuletzt diese Woche gesehen'
            socInvite = 'Einladen'; socJoin = 'Beitreten'; socRemove = 'Entfernen'; socReport = 'Melden'; hSocBlocks = 'BLOCKIERT'; socUnblock = 'Freigeben'
            socReportTitle = '{0} melden'; socReportText = 'Warum? Die Meldung geht mit einer Kopie des Gemeldeten an die Moderation des Servers.'; socReportSend = 'Meldung senden'; socReportNote = 'Anmerkung (freiwillig, bis 500 Zeichen)'
            socReason_cheating = 'Schummeln'; socReason_harassment = 'Belästigung'; socReason_hate = 'Hass'; socReason_sexual = 'Sexuelle Inhalte'; socReason_spam = 'Spam'; socReason_name = 'Anstößiger Name'; socReason_impersonation = 'Ausgeben als jemand anderes'; socReason_other = 'Anderes'
            hSocInvites = 'EINLADUNGEN'; socInviteRow = '{0} lädt dich zu „{1}“ ein ({2}/{3})'; socNoInvites = 'Keine Einladungen.'
            hSocHost = 'SITZUNG ERÖFFNEN'; socSessionName = 'Name'; socWho = 'Wer darf beitreten'; socLobby_public = 'Öffentlich'; socLobby_friends = 'Freunde'; socLobby_crew = 'Crew'; socLobby_private = 'Nur Eingeladene'
            socPlayers = 'Spieler'; socMods = 'Mods erlauben (nicht in öffentlichen Sitzungen)'; socHostStart = 'Eröffnen und Spiel starten'
            socHostNote = 'Das Spiel startet im Mehrspielermodus; deine Story-Spielstände bleiben unberührt (die Sitzung spielt in einer Kopie).'
            hSocYours = 'DEINE SITZUNG'; socYoursRow = '„{0}“ · {1} · {2} Spieler'; socInviteFriend = 'Freund einladen'; socEnd = 'Sitzung beenden'; socKick = 'Entfernen'
            hSocJoinable = 'BEITRETBAR (Sitzungen von Freunden und Crew)'; socJoinRow = '„{0}“ von {1}  {2}/{3}'; socBuildOk = 'gleiche Spielversion ✓'; socBuildNo = 'andere Spielversion ✗'; socNoJoinable = 'Gerade nichts zum Beitreten.'
            socNoIp = 'Keine IP-Adresse wird gezeigt oder weitergegeben: Alles läuft über den Sitzungsserver.'
            socNoRuntime = 'Wähle zuerst eine Palmline-Laufzeit und das Spiel (Tab Spielen): Eine Sitzung braucht beides.'
            socRunningJoin = 'Spiel schließen und beitreten?'; socRunningJoinText = 'Das Spiel läuft. Um „{0}“ beizutreten, wird es geschlossen (wie mit dem Stopp-Knopf) und in der Sitzung neu gestartet.'
            socRunningYes = 'Schließen und beitreten'
            hSocDirect = 'DIREKTE VERBINDUNG (LAN ODER VPN)'; socDirectWarn = 'Alle, die beitreten, sehen die IP-Adresse des Gastgebers. Nur mit Leuten nutzen, denen du vertraust, im LAN oder über ein VPN.'
            socDirectHost = 'Gastgeber'; socDirectJoin = 'Beitreten'; socDirectPort = 'Port'; socDirectAddr = 'Adresse des Gastgebers (IP oder Name, wahlweise :Port)'; socDirectPw = 'Passwort (wahlweise)'
            socDirectName = 'Dein Name in der Sitzung'; socDirectOk = 'Mir ist klar, dass meine IP-Adresse für die Spieler sichtbar ist'; socDirectStart = 'Spiel starten'
            socDirectNote = 'Geht ohne Social und ohne den Sitzungsserver.'
            hSocMyCrews = 'MEINE CREWS'; socActive = 'aktiv'; socMakeActive = 'Aktiv setzen'; socNoCrews = 'Du bist noch in keiner Crew.'; socCrewInvite = '{0} lädt dich zu [{1}] {2} ein'
            hSocCreate = 'CREW GRÜNDEN'; socCrewName = 'Name (3–24)'; socCrewTag = 'Kürzel (2–4, A–Z 0–9)'; socCrewMotto = 'Motto'; socJoinMode = 'Beitritt'; socJoin_invite = 'Nur mit Einladung'; socJoin_request = 'Auf Anfrage'; socJoin_open = 'Offen'
            socCrewCreate = 'Crew gründen'; socCrewSave = 'Emblem speichern'; socEmblem = 'Emblem'; socLookLocked = 'Aussehen der Crew änderbar ab {0}'; socCrewRequest = 'Einer Crew über ihre ID (C-…) Beitritt anfragen'; socCrewRequestGo = 'Anfragen'
            hSocChat = 'CHAT'; socChatSend = 'Senden'; socChatHint = 'Nachricht, bis 500 Zeichen'; socChatDeleted = '(gelöscht)'; socDelete = 'Löschen'
            hSocMembers = 'MITGLIEDER ({0})'; socRole_leader = 'Anführer'; socRole_officer = 'Offizier'; socRole_member = 'Mitglied'; socLeave = 'Crew verlassen'; socMakeOfficer = 'Zum Offizier'; socMakeMember = 'Zum Mitglied'
            socInviteById = 'Einladen (Name oder P-ID)'; socRequests = 'Anfragen'
            socEmBackground = 'Hintergrund'; socEmColour = 'Farbe'; socEmLayers = 'Ebenen ({0} von 8)'; socEmAdd = 'Ebene hinzufügen'; socEmText = 'Text'; socEmFont = 'Schrift'; socEmFlip = 'Spiegeln'
            socEmShape = 'Form'; socEmX = 'Links/rechts'; socEmY = 'Hoch/runter'; socEmScale = 'Größe'; socEmRot = 'Drehen'
            hSocSync = 'ABGLEICH'; socSyncText = 'Jeder ist aus, bis du ihn einschaltest. Der Launcher gleicht vor einem Start und nach dem Spielende ab, nie während es läuft. Nichts, was nur für diesen PC gilt, wird abgeglichen (Pfade, Grafikkarte, Auflösung, Monitor, Geräte).'
            socSyncSettings = 'Einstellungen abgleichen'; socSyncSettingsTag = 'Launcher-Auswahl, F1-Optionen, Steuerung und Radio: nur Werte, die auf jedem PC gleich sind.'
            socSyncSaves = 'Spielstände abgleichen'; socSyncSavesTag = 'Die Story-Speicherplätze des gewählten Spielstands. Versionen bleiben auf dem Server; ein Konflikt wird immer gefragt, nie still überschrieben.'
            socSyncAch = 'Erfolge abgleichen'; socSyncAchTag = 'Die Erfolge der Story (vom Spiel gemeldet, ohne Wert) und die Online-Erfolge (vom Server vergeben).'
            socSyncAuto = 'Neuere Spielstände ohne Frage nehmen, wenn nichts verloren geht'; socSyncNow = 'Jetzt abgleichen'; socSyncLast = 'Letzter Abgleich: {0}'; socSyncNever = 'Noch nicht abgeglichen.'
            socSyncBusy = 'Gleiche ab…'; socSyncDone = 'Abgeglichen: {0} Einstellungen gesendet, {1} übernommen; {2} Spielstände gesendet, {3} übernommen; Erfolge {4}.'; socSyncFailed = 'Abgleich fehlgeschlagen: {0}'
            socSyncQuota = 'Cloud-Spielstände: {0} von {1} MB belegt.'; socSyncOffNote = 'Der Abgleich geht nur mit Social an und angemeldet.'
            socPreviewTitle = 'Erster Abgleich auf diesem PC'; socPreviewText = 'In der Cloud stehen für diese Einstellungen andere Werte:'; socPreviewApply = 'Die der Cloud übernehmen'; socPreviewKeep = 'Die dieses PCs behalten'
            socPreviewRow = '{0} · {1}: dieser PC {2} → Cloud {3}'
            socNewerTitle = 'Ein neuerer Spielstand in der Cloud'; socNewerText = 'Den neueren Spielstand von {0} nehmen?{1}{1}{2}{1}{3} · {4} %{1}{1}Die Kopie dieses PCs hat sich seit dem letzten Abgleich nicht geändert.'; socNewerTake = 'Nehmen'; socNewerKeep = 'Den dieses PCs behalten'
            socConflictTitle = 'Zwei Fassungen eines Spielstands'; socConflictText = 'Dieser Platz hat sich seit dem letzten Abgleich auf diesem PC und auf einem anderen geändert. Welchen behältst du? Der andere bleibt als Version auf dem Server.'
            socConflictThis = 'DIESER PC'; socConflictOther = 'DER ANDERE PC'; socConflictKeep = 'Den dieses PCs behalten'; socConflictTake = 'Den anderen nehmen'; socConflictBoth = 'Beide behalten'
            socConflictSide = '{0}{3}gespeichert {1}{3}{2} % geschafft'
            socError = '{0}'; socOffline = 'Der Social-Server antwortet nicht: {0}'; socSignedOutNote = 'Du wurdest abgemeldet. Melde dich neu an.'
            socNoServerYet = 'Zuerst einen Server festlegen.'; socLoading = 'Lade…'; socRefresh = 'Neu laden'; socSent = 'Erledigt.'
            socNote_friend_online = '{0} ist online'; socNote_friend_request = 'Freundschaftsanfrage von {0}'; socNote_invite = '{0} lädt dich zu „{1}“ ein'; socNote_invite_gone = 'Eine Einladung ist beendet'; socNote_crew_message = '[{0}] {1}: {2}'
            socNote_social_offline = 'Social offline'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# ---- Settings (launcher.json: only what the player chose) ----
if ($null -ne $config.socialOn -and $config.socialOn -isnot [bool]) { $config.socialOn = $null }
if ($config.socialAskNever -isnot [bool]) { $config.socialAskNever = $false }
if ($config.socialStay -isnot [bool]) { $config.socialStay = $false }
if ($config.socialSavesAuto -isnot [bool]) { $config.socialSavesAuto = $false }
$config.socialServer = "$($config.socialServer)".Trim()
$config.socialSync = ConvertTo-Table $config.socialSync
foreach ($k in 'snapshot', 'slots') { $config.socialSync[$k] = ConvertTo-Table $config.socialSync[$k] }
foreach ($k in @($config.socialSync.slots.Keys)) { $config.socialSync.slots[$k] = ConvertTo-Table $config.socialSync.slots[$k] }

# ---- State ----
$script:soc = @{ base = ''; access = ''; accessUntil = 0.0; refresh = ''; account = $null; me = $null; screen = 'signin'; sub = 'profile'; note = $null
    friends = $null; blocks = $null; invites = $null; joinable = $null; crews = $null; crewId = ''; crew = $null; messages = $null; devices = $null; ach = $null; quota = $null
    loaded = @{}; next = 0; polling = $false; beatAt = -1000.0; codes = $null; discord = $null; own = $null; refreshing = $false; refreshAt = 0.0
    fake = $null; pokeServer = ''; search = $null; crewSearch = $null; started = $false; gameState = ''; mpStart = $null; restartWith = $null; preDone = $false; lastSync = ''; syncBusy = $false
    form = @{}; build = @{}; seen = @{}; held = (New-Object Collections.ArrayList)
    meta = $null; metaAt = -1000.0; metaBase = ''; metaBusy = $false }
$script:socJobs = New-Object Collections.ArrayList
$script:socChannel = $null
$script:socEmblem = $null
$script:socDirect = @{ mode = 'join'; port = '27650'; addr = ''; pw = ''; name = ''; ok = $false }
function Get-SocialNow { $script:clock.Elapsed.TotalSeconds }
function Test-SocialOn { $config.socialOn -eq $true }
function Test-SocialSignedIn { (Test-SocialOn) -and [bool]$script:soc.access -or [bool]$script:soc.fake }
function Get-SocialDevice { "$(if ($script:edition) { 'Palmline Launcher' } else { 'VIctory Launcher' }) (Windows)" }
function Get-SocialKin { if ($script:kin) { "$($script:kin)" } else { 'PALMLINE' } }
# The package's folder for social-source.txt: the runtime's package, the runtime's folder, the launcher's.
function Get-SocialPackageServer {
    $dirs = @()
    if ($script:kinPackage) { $dirs += $script:kinPackage }
    if ($script:victory) { $d = Split-Path "$($script:victory)"; $dirs += $d; $dirs += (Split-Path $d) }
    $dirs += @($PSScriptRoot, (Split-Path $PSScriptRoot))
    foreach ($d in @($dirs | Where-Object { $_ } | Select-Object -Unique)) { $u = Read-SocialSource $d; if ($u) { return $u } }
    ''
}
# The server in use: this run's (a poke), VICTORY_SOCIAL_SERVER, the player's, the package's, else
# the project's (each only where usable; one that is named but not usable is not passed over).
function Get-SocialServer {
    if ($script:soc.pokeServer) { return @{ url = (Get-SocialUrl $script:soc.pokeServer); from = 'own' } }
    if ("$env:VICTORY_SOCIAL_SERVER".Trim()) { return @{ url = (Get-SocialUrl "$env:VICTORY_SOCIAL_SERVER"); from = 'env' } }
    if ($config.socialServer) { return @{ url = (Get-SocialUrl $config.socialServer); from = 'own' } }
    $package = Get-SocialPackageServer
    if ($package) { return @{ url = (Get-SocialUrl $package); from = 'package' } }
    @{ url = (Get-SocialUrl "$script:projectServer"); from = 'project' }
}
# A page of the project's website (/account/, /reports/): only where the server in use is the
# project's own; '' elsewhere (another server need not have these pages).
function Get-SocialWebPage([string]$path) {
    $u = "$((Get-SocialServer).url)"
    if (-not $u -or -not $script:projectServer -or $u -ne (Get-SocialUrl "$script:projectServer")) { return '' }
    "$u$path"
}
# The server's /v1/meta, asked beside the window (at most once a minute while the tab shows the
# signed-out side, and after a change of server). $script:soc.meta: $null not asked yet, else
# @{ ok; json; message }.
function Update-SocialMeta([switch]$Force) {
    if ($script:soc.fake -or $script:soc.metaBusy -or -not $script:soc.base) { return }
    $now = Get-SocialNow
    if (-not $Force -and $script:soc.metaBase -eq $script:soc.base -and $now - $script:soc.metaAt -lt 60) { return }
    if ($script:soc.metaBase -ne $script:soc.base) { $script:soc.meta = $null }
    $script:soc.metaBusy = $true; $script:soc.metaAt = $now; $script:soc.metaBase = $script:soc.base
    Start-SocialCall 'GET' '/meta' $null {
        param($r, $base)
        $script:soc.metaBusy = $false
        if ($base -ne $script:soc.base) { Update-SocialMeta; return }
        $was = if ($script:soc.meta) { [bool]$script:soc.meta.ok } else { $null }
        $script:soc.meta = @{ ok = ($r.status -eq 200 -and $null -ne $r.json); json = $r.json; message = "$($r.message)" }
        if ($was -ne $script:soc.meta.ok -and $script:soc.screen -ne 'in') { Show-Social }
    } $script:soc.base -NoAuth -seconds 10
}
# The launcher's version is below what the server asks for (its min_launcher): that version, else ''.
function Get-SocialTooOld {
    $want = if ($script:soc.meta -and $script:soc.meta.json) { "$($script:soc.meta.json.min_launcher)" } else { '' }
    $a = $null; $b = $null
    if (-not $want -or -not [Version]::TryParse($want, [ref]$a) -or -not [Version]::TryParse("$launcherVersion", [ref]$b)) { return '' }
    if ($b -lt $a) { return $want }
    ''
}
# Discord sign-in only where the server has it (meta's discord_enabled; offered while not known).
function Test-SocialDiscord { -not ($script:soc.meta -and $script:soc.meta.ok -and $script:soc.meta.json -and $script:soc.meta.json.discord_enabled -eq $false) }
function Get-SocialTokenFile($url) { Join-Path $state "social-$(Get-SocialHostKey $url).bin" }
function Set-SocialNote($text, $colour = '#ffd166') { $script:soc.note = if ($text) { @{ text = "$text"; colour = $colour } } else { $null } }
function Get-SocialErrorText($r) { if ($r.status -eq 0) { T 'socOffline' @($r.message) } elseif ($r.error -eq 'crew_look_locked' -and $r.json.retry_at) { T 'socLookLocked' @(Format-SocialWhen $r.json.retry_at) } elseif ($r.message) { "$($r.message)" } else { "$($r.error)" } }

# ---- Background calls ----
$script:socPool = $null
function Get-SocialPool {
    if (-not $script:socPool) {
        $script:socPool = [RunspaceFactory]::CreateRunspacePool(1, 4)
        $script:socPool.ApartmentState = 'MTA'; $script:socPool.Open()
    }
    $script:socPool
}
$script:socCall = 'param($a) Invoke-SocialApi $a.base $a.method $a.path $a.body $a.token $a.seconds'
# A job: `$code` (a script's text with param($a)) runs in the background with `$arg`; `$then` gets
# its last output on the window's thread. With -Auth it is given the access token, and a 401 is
# met by one refresh (never two at once) and one more try.
function Start-SocialJob([string]$code, $arg, [scriptblock]$then, $ctx = $null, [switch]$Auth) {
    $job = @{ code = $code; arg = $arg; then = $then; ctx = $ctx; auth = [bool]$Auth; tries = 0 }
    if ($Auth -and $script:soc.refreshing) { [void]$script:soc.held.Add($job); return }
    Invoke-SocialJobNow $job
}
function Invoke-SocialJobNow($job) {
    if ($job.auth) { $job.arg.token = $script:soc.access }
    $ps = [PowerShell]::Create(); $ps.RunspacePool = Get-SocialPool
    # (Every job's code begins with param($a); the net part is read into its runspace first.)
    $head = "param(`$a)`nif (-not (Get-Command Invoke-SocialApi -ErrorAction SilentlyContinue)) { . '$($script:socNet.Replace("'", "''"))' }`n"
    [void]$ps.AddScript($head + ($job.code -replace '^\s*param\(\$a\)', '')).AddArgument($job.arg)
    $job.ps = $ps; $job.handle = $ps.BeginInvoke()
    [void]$script:socJobs.Add($job)
}
function Start-SocialCall([string]$method, [string]$path, $body, [scriptblock]$then, $ctx = $null, [switch]$NoAuth, [int]$seconds = 30) {
    if ($script:soc.fake) { & $then (Get-SocialFakeAnswer $method $path) $ctx; return }
    Start-SocialJob $script:socCall @{ base = $script:soc.base; method = $method; path = $path; body = $body; seconds = $seconds } $then $ctx -Auth:(-not $NoAuth)
}
function Step-SocialJobs {
    foreach ($job in @($script:socJobs)) {
        if (-not $job.handle.IsCompleted) { continue }
        [void]$script:socJobs.Remove($job)
        $res = $null
        try { $out = $job.ps.EndInvoke($job.handle); if ($out.Count) { $res = $out[$out.Count - 1]; if ($res -is [Management.Automation.PSObject]) { $res = $res.psobject.BaseObject } } }
        catch { $res = @{ status = 0; error = 'offline'; message = $_.Exception.Message; json = $null } }
        finally { $job.ps.Dispose() }
        # (A call sent with a token that a refresh has replaced since: once more with the new one, no
        # second refresh.)
        if ($job.auth -and $res -is [hashtable] -and $res.status -eq 401 -and "$($res.error)" -in 'unauthorized', 'invalid_token' -and $job.tries -eq 0 -and $script:soc.access -and -not $script:soc.refreshing -and "$($job.arg.token)" -ne "$($script:soc.access)") {
            $job.tries++; Invoke-SocialJobNow $job; continue
        }
        if ($job.auth -and $res -is [hashtable] -and $res.status -eq 401 -and "$($res.error)" -in 'unauthorized', 'invalid_token' -and $job.tries -eq 0 -and $script:soc.refresh) {
            $job.tries++; [void]$script:soc.held.Add($job); Start-SocialRefresh; continue
        }
        if ($job.auth -and $res -is [hashtable] -and $res.status -eq 401 -and "$($res.error)" -eq 'signed_out') { Clear-SocialSignIn -Note; continue }
        try { & $job.then $res $job.ctx } catch { Say "! Social: $($_.Exception.Message)" }
    }
}
# The refresh token traded for new tokens (single-flight); what waited runs after it.
function Start-SocialRefresh {
    if ($script:soc.refreshing -or -not $script:soc.refresh) { return }
    $script:soc.refreshing = $true
    Start-SocialJob $script:socCall @{ base = $script:soc.base; method = 'POST'; path = '/auth/refresh'; body = @{ refresh_token = $script:soc.refresh }; seconds = 30 } {
        param($r)
        $script:soc.refreshing = $false
        $held = @($script:soc.held); $script:soc.held.Clear()
        if ($r.status -eq 200) { Set-SocialTokens $r.json; foreach ($j in $held) { Invoke-SocialJobNow $j }; return }
        if ($r.status -eq 401 -or $r.status -eq 400) { Clear-SocialSignIn -Note; Show-Social; return }
        # (No answer: tried again in half a minute; what waited hears it.)
        $script:soc.refreshAt = (Get-SocialNow) + 30
        foreach ($j in $held) { try { & $j.then $r $j.ctx } catch { } }
    }
}

# ---- Signing in and out ----
function Set-SocialTokens($t) {
    $first = -not $script:soc.access
    $script:soc.access = "$($t.access_token)"; $script:soc.refresh = "$($t.refresh_token)"
    $script:soc.accessUntil = (Get-SocialNow) + [double]$t.access_expires_in
    if ($t.account) { $script:soc.account = $t.account }
    if ($config.socialStay) { try { [IO.File]::WriteAllBytes((Get-SocialTokenFile $script:soc.base), (Protect-SocialToken $script:soc.refresh)) } catch { } }
    if ($first) { Start-SocialSession }
}
# Signed in: the state loaded, the event stream and the heartbeat begin, the channel opens.
function Start-SocialSession {
    $script:soc.screen = 'in'; $script:soc.next = 0; $script:soc.loaded = @{}; $script:soc.beatAt = -1000.0
    if (-not $script:soc.fake -and -not $script:socChannel -and -not $Shot -and -not $PrintStart) {
        try { $script:socChannel = Start-SocialChannel (New-SocialChannel) } catch { $script:socChannel = $null }
    }
    Update-SocialData -All
    Show-Social
}
function Clear-SocialSignIn([switch]$Note, [switch]$Server) {
    if ($Server -and $script:soc.refresh -and $script:soc.base) {
        Start-SocialJob $script:socCall @{ base = $script:soc.base; method = 'POST'; path = '/auth/logout'; body = @{ refresh_token = $script:soc.refresh }; token = $script:soc.access; seconds = 10 } { param($r) }
    }
    if ($script:soc.base) { Remove-Item -LiteralPath (Get-SocialTokenFile $script:soc.base) -ErrorAction SilentlyContinue }
    foreach ($k in 'access', 'refresh') { $script:soc[$k] = '' }
    foreach ($k in 'account', 'me', 'friends', 'blocks', 'invites', 'joinable', 'crews', 'crew', 'messages', 'devices', 'ach', 'own', 'codes', 'discord', 'quota') { $script:soc[$k] = $null }
    $script:soc.screen = 'signin'; $script:soc.held.Clear(); $script:soc.refreshing = $false
    if ($script:socChannel) { Push-SocialNote $script:socChannel 'social_offline' (T 'socNote_social_offline') @{}; Stop-SocialChannel $script:socChannel; $script:socChannel = $null }
    if ($Note) { Set-SocialNote (T 'socSignedOutNote') }
}
# At the window's start with Social on and a kept sign-in: the token refreshed (no write but the new token).
function Start-SocialResume {
    if (-not (Test-SocialOn) -or $script:soc.access -or $script:soc.fake) { return }
    $s = Get-SocialServer; if (-not $s.url) { return }
    $script:soc.base = $s.url
    $file = Get-SocialTokenFile $s.url
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return }
    $token = Unprotect-SocialToken ([IO.File]::ReadAllBytes($file))
    if (-not $token) { return }
    $script:soc.refresh = $token
    Start-SocialRefresh
}
function Set-SocialOn([bool]$on) {
    $config.socialOn = $on
    if (-not $on) { Clear-SocialSignIn; $script:soc.note = $null } else { Start-SocialResume }
    Save-Config
    Show-Social; Show-SocialSettingsSwitch
}

# ---- The window's timer: answers, the token, the heartbeat, the events, the channel ----
function Step-Social {
    Step-SocialJobs
    if (-not (Test-SocialOn) -or $script:soc.fake) { return }
    $now = Get-SocialNow
    # (A server that did not answer is asked again once a minute while the tab shows it.)
    if (-not $script:soc.access -and $script:tab -eq 'social' -and $script:soc.meta -and -not $script:soc.meta.ok) { Update-SocialMeta }
    # (A kept sign-in whose refresh found no server at the start: tried again every half minute.)
    if (-not $script:soc.access -and $script:soc.refresh -and -not $script:soc.refreshing -and $now -gt $script:soc.refreshAt) { Start-SocialRefresh }
    if ($script:soc.access) {
        if (-not $script:soc.refreshing -and $now -gt $script:soc.accessUntil - 120 -and $now -gt $script:soc.refreshAt) { Start-SocialRefresh }
        if ($now - $script:soc.beatAt -ge 60) { $script:soc.beatAt = $now; Send-SocialBeat }
        if (-not $script:soc.polling -and -not $script:soc.refreshing) { Start-SocialPoll }
    }
    if ($script:socChannel) {
        if ($script:socChannel.closed) { Stop-SocialChannel $script:socChannel; $script:socChannel = $null }
        else { Step-SocialChannel $script:socChannel { param($op, $req, $reply) Invoke-SocialChannelOp $op $req $reply } $(if ($script:soc.access -and $script:soc.account) { [ordered]@{ id = "$($script:soc.account.id)"; name = "$($script:soc.account.name)"; crew_tag = "$(if ($script:soc.me -and $script:soc.me.active_crew) { $script:soc.me.active_crew.tag })" } }) $now }
    }
}
function Get-SocialBeatState {
    if ($script:soc.gameState -eq 'mp' -or $script:soc.mpStart) { return 'online' }
    if ((Test-Running) -or $script:soc.gameState -eq 'story') { return 'story' }
    if ($window.WindowState -eq 'Minimized') { return 'away' }
    'online'
}
function Send-SocialBeat { Start-SocialCall 'POST' '/presence' @{ state = (Get-SocialBeatState) } { param($r) } }
function Start-SocialPoll {
    $script:soc.polling = $true
    Start-SocialCall 'GET' "/events/poll?after=$($script:soc.next)&wait=25" $null {
        param($r)
        $script:soc.polling = $false
        if (-not $script:soc.access) { return }
        if ($r.status -ne 200) { $script:soc.polling = $true; $t = New-Object Windows.Threading.DispatcherTimer; $t.Interval = [TimeSpan]::FromSeconds(10); $t.Add_Tick({ param($s) $s.Stop(); $script:soc.polling = $false }); $t.Start(); return }
        $script:soc.next = [long]$r.json.next
        if ($r.json.reset) { Update-SocialData -All }
        foreach ($e in @($r.json.events)) { Use-SocialEvent $e }
    } -seconds 40
}
# An event: the lists that change are loaded again, and the game hears what it shows.
function Use-SocialEvent($e) {
    $d = $e.data; $ch = $script:socChannel
    switch ("$($e.type)") {
        'presence' {
            $f = @($script:soc.friends.friends | Where-Object { $_.id -eq $d.account }) | Select-Object -First 1
            if ($f) {
                $was = "$($f.presence.state)"
                if (($was -eq 'offline' -or -not $was) -and "$($d.state)" -ne 'offline') { Push-SocialNote $ch 'friend_online' (T 'socNote_friend_online' @($f.name)) @{ id = $f.id; name = $f.name; state = "$($d.state)" } }
                $f.presence = $d
            }
            Show-SocialIf 'friends'
        }
        'friend_request' { Push-SocialNote $ch 'friend_request' (T 'socNote_friend_request' @($d.from.name)) $d; Request-SocialAttention; Update-SocialData 'friends' }
        { $_ -in 'friend_added', 'friend_removed' } { Update-SocialData 'friends' }
        'invite' { Push-SocialNote $ch 'invite' (T 'socNote_invite' @($d.from.name, $d.session.name)) $d; Request-SocialAttention; Update-SocialData 'sessions' }
        'invite_gone' { Push-SocialNote $ch 'invite_gone' (T 'socNote_invite_gone') $d; Update-SocialData 'sessions' }
        { $_ -in 'session', 'kicked' } { Update-SocialData 'sessions' }
        { $_ -in 'crew_update', 'crew_invite' } { if ($_ -eq 'crew_invite') { Request-SocialAttention }; Update-SocialData 'crews' }
        'crew_message' {
            $m = $d.message; if (-not $m) { $m = $d }
            if ($m.author -and "$($m.author.id)" -ne "$($script:soc.account.id)") { Push-SocialNote $ch 'crew_message' (T 'socNote_crew_message' @("$($d.crew.tag)", $m.author.name, $m.body)) $d }
            if ($script:soc.crewId -and "$($d.crew.id)" -eq $script:soc.crewId) { Update-SocialData 'chat' }
        }
        'crew_message_deleted' { if ($script:soc.crewId) { Update-SocialData 'chat' } }
        'achievement' { Push-SocialNote $ch 'achievement' "$($d.name)" $d }
        'notice' { Push-SocialNote $ch 'notice' "$($d.text)$($d.message)" $d; Set-SocialNote "$($d.text)$($d.message)"; Show-Social }
        'signed_out' { Clear-SocialSignIn -Note; Show-Social }
    }
}
# The taskbar's button marked while the window is not in front (no program of its own is compiled for it).
function Request-SocialAttention {
    if ($window.IsActive) { return }
    try {
        if (-not $window.TaskbarItemInfo) { $window.TaskbarItemInfo = New-Object Windows.Shell.TaskbarItemInfo }
        $window.TaskbarItemInfo.ProgressState = 'Paused'; $window.TaskbarItemInfo.ProgressValue = 1.0
    } catch { }
}
function Show-SocialIf($sub) { if ($script:tab -eq 'social' -and $script:soc.sub -eq $sub) { Show-Social } }
# What the tab shows, loaded (all, or one part).
function Update-SocialData([string]$what = '', [switch]$All) {
    if (-not $script:soc.access -and -not $script:soc.fake) { return }
    $parts = if ($All) { @('me', 'friends', 'sessions', 'crews') } else { @($what) }
    foreach ($p in $parts) {
        switch ($p) {
            'me' {
                Start-SocialCall 'GET' '/me' $null { param($r) if ($r.status -eq 200) { $script:soc.me = $r.json; $script:soc.account = @{ id = $r.json.id; name = $r.json.name }; Show-SocialIf 'profile'; Show-SocialIf 'sync'; if ($r.json.sync.achievements) { Update-SocialData 'ach' } } }
                Start-SocialCall 'GET' '/me/devices' $null { param($r) if ($r.status -eq 200) { $script:soc.devices = $r.json.devices; Show-SocialIf 'profile' } }
            }
            'ach' { Start-SocialCall 'GET' '/sync/achievements' $null { param($r) if ($r.status -eq 200) { $script:soc.ach = $r.json; Show-SocialIf 'profile' } } }
            'friends' {
                Start-SocialCall 'GET' '/friends' $null { param($r) if ($r.status -eq 200) { $script:soc.friends = $r.json; Show-SocialIf 'friends'; Show-SocialIf 'sessions' } }
                Start-SocialCall 'GET' '/blocks' $null { param($r) if ($r.status -eq 200) { $script:soc.blocks = $r.json.blocks; Show-SocialIf 'friends' } }
            }
            'sessions' {
                Start-SocialCall 'GET' '/invites' $null { param($r) if ($r.status -eq 200) { $script:soc.invites = $r.json.invites; Show-SocialIf 'sessions' } }
                $b = $script:soc.build.values
                $q = if ($b) { "?game_build=$($b.game_build)&protocol_version=$($b.protocol_version)" } else { '' }
                Start-SocialCall 'GET' "/sessions/joinable$q" $null { param($r) if ($r.status -eq 200) { $script:soc.joinable = $r.json.sessions; Show-SocialIf 'sessions' } }
                if ($script:soc.own) { Start-SocialCall 'GET' "/sessions/$($script:soc.own.session_id)" $null { param($r) if ($r.status -eq 200 -and "$($r.json.state)" -ne 'ended') { $script:soc.own.live = $r.json } elseif ($r.status -in 200, 404) { $script:soc.own = $null }; Show-SocialIf 'sessions' } }
            }
            'crews' {
                Start-SocialCall 'GET' '/me/crews' $null {
                    param($r)
                    if ($r.status -ne 200) { return }
                    $script:soc.crews = $r.json
                    $ids = @($r.json.crews | ForEach-Object { "$($_.id)" })
                    if (-not $script:soc.crewId -or $ids -notcontains $script:soc.crewId) { $script:soc.crewId = if ($ids.Count) { $ids[0] } else { '' } }
                    if ($script:soc.crewId) { Update-SocialData 'crew' } else { $script:soc.crew = $null; $script:soc.messages = $null }
                    Show-SocialIf 'crews'
                }
            }
            'crew' {
                if (-not $script:soc.crewId) { return }
                Start-SocialCall 'GET' "/crews/$($script:soc.crewId)" $null { param($r) if ($r.status -eq 200) { $script:soc.crew = $r.json; Show-SocialIf 'crews' } }
                Update-SocialData 'chat'
            }
            'chat' { if ($script:soc.crewId) { Start-SocialCall 'GET' "/crews/$($script:soc.crewId)/messages?limit=50" $null { param($r) if ($r.status -eq 200) { $script:soc.messages = $r.json.messages; Show-SocialIf 'crews' } } } }
        }
    }
}

# ---- The game's build and the start into a session ----
# palmline_version, protocol_version and game_build as the server compares them. The game's BLAKE3
# comes from the runtime's own `inspect` (read once for each file, size and time).
function Get-SocialVersion {
    foreach ($d in @($script:kinPackage, $(if ($script:victory) { Split-Path "$($script:victory)" })) | Where-Object { $_ }) {
        $f = Join-Path $d 'VERSION'
        if (Test-Path -LiteralPath $f -PathType Leaf) { $v = "$(Get-Content -LiteralPath $f -TotalCount 1)".Trim(); if ($v) { return $(if ($v.Length -gt 32) { $v.Substring(0, 32) } else { $v }) } }
    }
    '0.0.0'
}
function Use-SocialBuild([scriptblock]$then, $ctx = $null) {
    $game = "$($config.exe)"
    if (-not $script:victory -or -not $game -or -not (Test-Path -LiteralPath $game -PathType Leaf)) { Set-SocialNote (T 'socNoRuntime'); Show-Social; return }
    $file = Get-Item -LiteralPath $game
    $key = "$($file.FullName)|$($file.Length)|$($file.LastWriteTimeUtc.Ticks)|$($script:victory)"
    if ($script:soc.build.key -eq $key -and $script:soc.build.values) { & $then $script:soc.build.values $ctx; return }
    Start-SocialJob @'
param($a)
$out = & $a.runtime inspect $a.game 2>$null
$line = @($out | Where-Object { "$_" -match '^blake3\s+([0-9a-f]{64})' }) | Select-Object -First 1
$meta = Invoke-SocialApi $a.base 'GET' '/meta'
@{ hash = $(if ("$line" -match '([0-9a-f]{64})') { $matches[1].Substring(0, 16) } else { '' }); proto = $(if ($meta.status -eq 200) { [int]$meta.json.min_protocol } else { 0 }) }
'@ @{ runtime = $script:victory; game = $game; base = $script:soc.base } {
        param($r, $c)
        if (-not $r -or -not $r.hash -or -not $r.proto) { Set-SocialNote (T 'socError' @('the game''s build could not be read')); Show-Social; if ($c.ctx -and $c.ctx.reply) { Complete-SocialChannel $c.ctx.reply $null 'no_build' 'the game''s build could not be read' }; return }
        $script:soc.build = @{ key = $c.key; values = @{ palmline_version = (Get-SocialVersion); protocol_version = $r.proto; game_build = $r.hash } }
        & $c.then $script:soc.build.values $c.ctx
    } @{ key = $key; then = $then; ctx = $ctx }
}
# A start into a hub session with `$bundle` (asked first where the game runs, unless the game asked).
function Start-SocialHub([string]$bundle, [string]$name, [switch]$NoAsk) {
    if (Test-Running) {
        if (-not $NoAsk) {
            if (-not (Show-Ask (T 'socRunningJoin') (T 'socRunningJoinText' @($name)) (T 'socRunningYes') (T 'askNo'))) { return }
        }
        $script:soc.restartWith = @{ bundle = $bundle; name = $name }
        if ($script:session) { Stop-Session $script:session 'social' }
        return
    }
    $script:soc.mpStart = @{ env = [ordered]@{ "$(Get-SocialKin)_MP" = 'hub'; "$(Get-SocialKin)_MP_TICKET" = $bundle }; at = (Get-SocialNow) }
    Start-Title
    if (-not $script:session -and -not $script:startAfterDll) { $script:soc.mpStart = $null }
}
# What a start passes for Social: the hub session's two switches (for that start only, and only
# within two minutes of the click), a direct session's, and the channel's pipe and key while signed
# in. They go to the started process as variables of its environment only (launcher.ps1,
# Start-Title): never into the start line the window shows or the launcher's lines say.
function Get-SocialSwitches {
    $out = [ordered]@{}
    if ($script:soc.mpStart -and (Get-SocialNow) - $script:soc.mpStart.at -lt 120) { foreach ($k in $script:soc.mpStart.env.Keys) { $out[$k] = $script:soc.mpStart.env[$k] } }
    if ($script:socChannel -and $script:soc.access -and -not $script:socChannel.closed) { $out['PALMLINE_SOCIAL_PIPE'] = "\\.\pipe\$($script:socChannel.name)"; $out['PALMLINE_SOCIAL_KEY'] = $script:socChannel.key }
    $out
}

# ---- The channel's requests, forwarded with the launcher's own sign-in ----
function Complete-SocialChannelFail($reply, $r) { Complete-SocialChannel $reply $null $(if ($r.status -eq 0) { 'offline' } else { "$($r.error)" }) "$($r.message)" }
function Get-SocialChannelCrew($req) { if ($req.crew) { "$($req.crew)" } elseif ($script:soc.me -and $script:soc.me.active_crew) { "$($script:soc.me.active_crew.id)" } else { '' } }
function Invoke-SocialChannelOp($op, $req, $reply) {
    switch ($op) {
        'friends' {
            Start-SocialCall 'GET' '/friends' $null {
                param($r, $reply)
                if ($r.status -ne 200) { Complete-SocialChannelFail $reply $r; return }
                $list = @(foreach ($f in @($r.json.friends)) { if (-not $f) { continue }; $o = [ordered]@{ id = "$($f.id)"; name = "$($f.name)"; state = "$($f.presence.state)" }; if ($f.presence.session) { $o.session = $f.presence.session }; $o })
                Complete-SocialChannel $reply ([ordered]@{ friends = $list })
            } $reply
        }
        'invites' {
            Start-SocialCall 'GET' '/invites' $null {
                param($r, $reply)
                if ($r.status -ne 200) { Complete-SocialChannelFail $reply $r; return }
                $list = @(foreach ($i in @($r.json.invites)) { if (-not $i) { continue }; [ordered]@{ id = "$($i.id)"; from = [ordered]@{ id = "$($i.from.id)"; name = "$($i.from.name)" }; session = [ordered]@{ name = "$($i.session.name)"; lobby = "$($i.session.lobby)"; players = $i.session.players; max = $i.session.max }; expires_at = "$($i.expires_at)" } })
                Complete-SocialChannel $reply ([ordered]@{ invites = $list })
            } $reply
        }
        'invite_decline' { Start-SocialCall 'POST' "/invites/$($req.invite)/decline" @{} { param($r, $reply) if ($r.status -in 200, 204) { Complete-SocialChannel $reply @{} } else { Complete-SocialChannelFail $reply $r } } $reply }
        'invite_accept' {
            Use-SocialBuild {
                param($b, $c)
                Start-SocialCall 'POST' "/invites/$($c.invite)/accept" $b {
                    param($r, $reply)
                    if ($r.status -ne 200) { Complete-SocialChannelFail $reply $r; return }
                    $join = [ordered]@{ session_id = "$($r.json.session_id)"; bundle = "$($r.json.bundle)"; restart = $true }
                    Complete-SocialChannel $reply ([ordered]@{ join = $join })
                    Update-SocialData 'sessions'
                    # (The game is closed and started again in the session: v1 has no switch without a restart.)
                    Start-SocialHub $join.bundle '' -NoAsk
                } $c.reply
            } @{ invite = "$($req.invite)"; reply = $reply }
        }
        'crew_messages' {
            $crew = Get-SocialChannelCrew $req
            if (-not $crew) { Complete-SocialChannel $reply $null 'no_crew' 'no active crew'; return }
            $q = '?limit=50'; if ("$($req.before)" -match '^\d+$') { $q += "&before=$($req.before)" }
            Start-SocialCall 'GET' "/crews/$crew/messages$q" $null {
                param($r, $c)
                if ($r.status -ne 200) { Complete-SocialChannelFail $c.reply $r; return }
                $msgs = @(foreach ($m in @($r.json.messages)) { if (-not $m) { continue }; [ordered]@{ id = "$($m.id)"; author = [ordered]@{ id = "$($m.author.id)"; name = "$($m.author.name)" }; body = $m.body; deleted = [bool]$m.deleted; created_at = "$($m.created_at)" } })
                $a = if ($script:soc.me) { $script:soc.me.active_crew } else { $null }
                Complete-SocialChannel $c.reply ([ordered]@{ crew = [ordered]@{ id = $c.crew; tag = "$(if ($a -and "$($a.id)" -eq $c.crew) { $a.tag })"; name = "$(if ($a -and "$($a.id)" -eq $c.crew) { $a.name })" }; messages = $msgs })
            } @{ reply = $reply; crew = $crew }
        }
        'crew_send' {
            $crew = Get-SocialChannelCrew $req
            if (-not $crew) { Complete-SocialChannel $reply $null 'no_crew' 'no active crew'; return }
            Start-SocialCall 'POST' "/crews/$crew/messages" @{ body = "$($req.body)" } { param($r, $reply) if ($r.status -in 200, 201) { Complete-SocialChannel $reply ([ordered]@{ message = $r.json }) } else { Complete-SocialChannelFail $reply $r } } $reply
        }
        'set_state' { $script:soc.gameState = "$($req.state)"; $script:soc.beatAt = -1000.0; Complete-SocialChannel $reply @{} }
    }
}

# ---- Sync ----
# The story's data folder of the save in use, and its title folder.
function Get-SocialData { try { "$(Get-ProfileData $config.save)" } catch { '' } }
function Get-SocialTitleDir($data) {
    if (-not $data -or -not [IO.Directory]::Exists($data)) { return '' }
    $t = @([IO.Directory]::GetDirectories($data) | Where-Object { [IO.Path]::GetFileName($_) -match '^[0-9A-Fa-f]{8}$' -and ((Test-Path -LiteralPath (Join-Path $_ 'saves')) -or (Test-Path -LiteralPath (Join-Path $_ 'settings.ini'))) }) | Select-Object -First 1
    "$t"
}
function ConvertTo-SocialFlag($v) { if ($v) { '1' } else { '0' } }
# This PC's values of every synced key ("scope:key" -> value), and where each lives.
function Get-SocialLocalSettings {
    $out = [ordered]@{}
    $out['launcher:language'] = "$($config.language)"
    $out['launcher:skip_intro'] = ConvertTo-SocialFlag $config.skipIntro
    $out['launcher:skip_prologue'] = ConvertTo-SocialFlag $config.skipPrologue
    $out['launcher:no_nudity'] = ConvertTo-SocialFlag $config.noNudity
    $out['launcher:fps_panel'] = ConvertTo-SocialFlag $config.panel
    if ($null -ne $config.radioOn) {
        $out['radio:on'] = ConvertTo-SocialFlag $config.radioOn; $out['radio:volume'] = "$($config.radioVolume)"; $out['radio:dj_every'] = "$($config.radioDjEvery)"
        $out['radio:key'] = "$($config.radioKey)"; $out['radio:game_radio'] = ConvertTo-SocialFlag $config.radioGameRadio
    }
    $title = Get-SocialTitleDir (Get-SocialData)
    if ($title) { $ini = Read-SocialIni (Join-Path $title 'settings.ini'); foreach ($k in $script:socialF1Keys) { if ($ini.Contains($k)) { $out["f1:$k"] = "$($ini[$k])" } } }
    $cf = Get-SocialControlsFile
    if ($cf) { $ini = Read-SocialIniSections $cf; foreach ($k in $ini.Keys) { if (Test-SocialControlKey $k) { $out["controls:$k"] = "$($ini[$k])" } } }
    $out
}
function Get-SocialControlsFile { if (Get-Command Get-BindingsSwitch -ErrorAction SilentlyContinue) { $s = Get-BindingsSwitch; if ($s -and (Test-Path -LiteralPath $s.file -PathType Leaf)) { return $s.file } }; '' }
# controls.ini as both launchers read it: keys before the first section as they are, keys under [x] as x.<key>.
function Read-SocialIniSections([string]$file) {
    $out = [ordered]@{}; $sec = ''
    foreach ($line in [IO.File]::ReadAllLines($file)) {
        $t = $line.Trim().TrimStart([char]0xFEFF)
        if ($t -match '^\[([^\]]+)\]$') { $sec = $matches[1].Trim(); continue }
        if (-not $t -or $t.StartsWith(';') -or $t.StartsWith('#')) { continue }
        $i = $t.IndexOf('='); if ($i -le 0) { continue }
        $k = $t.Substring(0, $i).Trim(); if ($sec) { $k = "$sec.$k" }
        if (-not $out.Contains($k)) { $out[$k] = ($t.Substring($i + 1) -split '[;#]', 2)[0].Trim() }
    }
    $out
}
function Set-SocialIniSections([string]$file, $values) {
    $lines = New-Object 'Collections.Generic.List[string]'; foreach ($l in [IO.File]::ReadAllLines($file)) { $lines.Add($l) }
    $left = [ordered]@{}; foreach ($k in $values.Keys) { $left[$k] = "$($values[$k])" }
    $sec = ''; $ends = @{ '' = -1 }
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $t = $lines[$i].Trim()
        if ($t -match '^\[([^\]]+)\]$') { $sec = $matches[1].Trim(); $ends[$sec] = $i; continue }
        if (-not $t -or $t.StartsWith(';') -or $t.StartsWith('#')) { continue }
        $eq = $lines[$i].IndexOf('='); if ($eq -le 0) { continue }
        $ends[$sec] = $i
        $k = $lines[$i].Substring(0, $eq).Trim(); if ($sec) { $k = "$sec.$k" }
        if (-not $left.Contains($k)) { continue }
        $after = $lines[$i].Substring($eq + 1); $c = $after.IndexOfAny([char[]]';#')
        $lines[$i] = $lines[$i].Substring(0, $eq).TrimEnd() + ' = ' + $left[$k] + $(if ($c -ge 0) { ' ' + $after.Substring($c).TrimEnd() } else { '' })
        $left.Remove($k)
    }
    # (A key the file lacks: after the last entry of its section, a section it lacks at the end.)
    foreach ($k in @($left.Keys)) {
        $s = ''; $name = $k
        foreach ($known in @($ends.Keys | Where-Object { $_ })) { if ($k.StartsWith("$known.")) { $s = $known; $name = $k.Substring($known.Length + 1) } }
        if (-not $s -and $k.Contains('.') -and @($ends.Keys | Where-Object { $_ }).Count -eq 0) { }
        if ($s -or $ends.Contains('')) {
            $at = $ends[$s] + 1
            if (-not $s -and $at -le 0) { $at = 0; while ($at -lt $lines.Count -and $lines[$at].Trim().StartsWith('[') -eq $false -and $lines[$at].Trim() -match '^(;|#|$)') { $at++ } }
            $lines.Insert($at, "$name = $($left[$k])")
            foreach ($e in @($ends.Keys)) { if ($ends[$e] -ge $at) { $ends[$e]++ } }; $ends[$s] = $at
        }
    }
    $new = "$file.$PID.new"; [IO.File]::WriteAllText($new, (($lines -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding $false))
    [IO.File]::Replace($new, $file, [NullString]::Value)
}
# Values taken from the cloud put where they live (only allowlisted keys).
function Set-SocialLocalSettings($take) {
    $f1 = [ordered]@{}; $controls = [ordered]@{}; $lang = ''
    foreach ($k in $take.Keys) {
        $scope, $key = $k -split ':', 2; $v = "$($take[$k])"
        switch ($scope) {
            'launcher' {
                switch ($key) {
                    'language' { if ($v -in 'de', 'en') { $lang = $v } }
                    'skip_intro' { $config.skipIntro = ($v -eq '1') } 'skip_prologue' { $config.skipPrologue = ($v -eq '1') }
                    'no_nudity' { $config.noNudity = ($v -eq '1') } 'fps_panel' { $config.panel = ($v -eq '1'); $ui.Panel.IsChecked = $config.panel }
                }
            }
            'radio' {
                $n = 0
                switch ($key) {
                    'on' { $config.radioOn = ($v -eq '1') } 'game_radio' { $config.radioGameRadio = ($v -eq '1') }
                    'volume' { if ([int]::TryParse($v, [ref]$n)) { $config.radioVolume = [math]::Max(0, [math]::Min(100, $n)) } }
                    'dj_every' { if ([int]::TryParse($v, [ref]$n)) { $config.radioDjEvery = [math]::Max(0, [math]::Min(10, $n)) } }
                    'key' { if ($v -match '^(\.|,|[A-Za-z][A-Za-z0-9]{0,15}|0x[0-9A-Fa-f]{2})$') { $config.radioKey = $v } }
                }
            }
            'f1' { if ($script:socialF1Keys -contains $key -and $v -notmatch '[\r\n;#]') { $f1[$key] = $v } }
            'controls' { if ((Test-SocialControlKey $key) -and $v -notmatch '[\r\n;#]') { $controls[$key] = $v } }
        }
    }
    if ($f1.Count) { $title = Get-SocialTitleDir (Get-SocialData); if ($title) { Set-SocialIni (Join-Path $title 'settings.ini') $f1 } }
    if ($controls.Count) { $cf = Get-SocialControlsFile; if ($cf) { Set-SocialIniSections $cf $controls; if (Get-Command Reset-BindRead -ErrorAction SilentlyContinue) { Reset-BindRead } } }
    Save-Config
    if ($lang -and $lang -ne $config.language) { Set-Language $lang }
}
# One sync of the settings (async): plan, push, take; a first sync asks first. `$done` gets @{ sent; taken } or @{ error }.
function Start-SocialSettingsSync([scriptblock]$done) {
    $sync = $config.socialSync
    $since = if ($sync.snapshot.Count) { [long]$sync.rev } else { 0 }
    Start-SocialCall 'GET' "/sync/settings?since=$since" $null {
        param($r, $done)
        if ($r.status -ne 200) { & $done @{ error = (Get-SocialErrorText $r) }; return }
        $local = Get-SocialLocalSettings; $snap = $config.socialSync.snapshot
        $first = $snap.Count -eq 0
        $plan = Get-SocialSettingsPlan $local $snap $r.json.entries
        if ($first -and $plan.take.Count) {
            $rows = @(foreach ($k in $plan.take.Keys) { $s, $n = $k -split ':', 2; T 'socPreviewRow' @($s, $n, $(if ($local.Contains($k)) { $local[$k] } else { '–' }), $plan.take[$k]) })
            if (-not (Show-SocialPreview $rows)) { $plan.changes = @($local.Keys); $plan.take = [ordered]@{} } else { $plan.changes = @($plan.changes | Where-Object { -not $plan.take.Contains($_) }) }
        }
        if ($plan.take.Count) { Set-SocialLocalSettings $plan.take; $local = Get-SocialLocalSettings }
        $now = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')
        $changes = @(foreach ($k in $plan.changes) { $s, $n = $k -split ':', 2; @{ scope = $s; key = $n; value = "$($local[$k])"; changed_at = $now } })
        $c = @{ done = $done; local = $local; sent = $changes.Count; taken = $plan.take.Count }
        if (-not $changes.Count) { Complete-SocialSettingsSync ([long]$r.json.rev) $c; return }
        Start-SocialCall 'PUT' '/sync/settings' @{ device = (Get-SocialDevice); changes = $changes } { param($p, $c) if ($p.status -eq 200) { Complete-SocialSettingsSync ([long]$p.json.rev) $c } else { & $c.done @{ error = (Get-SocialErrorText $p) } } } $c
    } $done
}
function Complete-SocialSettingsSync([long]$rev, $c) {
    $config.socialSync.rev = $rev; $config.socialSync.snapshot = @{}; foreach ($k in $c.local.Keys) { $config.socialSync.snapshot[$k] = "$($c.local[$k])" }
    Save-Config
    & $c.done @{ sent = $c.sent; taken = $c.taken }
}
# The saves of the save in use: upload what changed (after the game), or take what is newer (before a start).
function Get-SocialSlotKey($profile, $slot) { "$profile/$slot" }
$script:socSavesCode = @'
param($a)
$out = @{ sent = 0; taken = 0; conflicts = @(); newer = @(); error = ''; states = @{}; quota = $null }
$list = Invoke-SocialApi $a.base 'GET' '/sync/saves' $null $a.token
if ($list.status -ne 200) { $out.error = "$($list.message)$(if (-not $list.message) { $list.error })"; $out.status = $list.status; $out.err = $list.error; return $out }
$out.quota = @{ used = $list.json.used_bytes; quota = $list.json.quota_bytes }
$server = @{}; foreach ($s in @($list.json.slots)) { if ("$($s.profile)" -eq $a.profile) { $server["$($s.slot)"] = $s.latest } }
$local = @{}; foreach ($s in @(Get-SocialSlots $a.data)) { $local[$s.id] = $s }
foreach ($id in @($local.Keys)) {
    $s = $local[$id]; $hash = Get-SocialSlotHash $s.dir; $st = $a.states[$id]
    $srv = $server[$id]
    $changed = -not $st -or "$($st.hash)" -ne $hash
    if (-not $changed) { if ($srv -and "$($srv.version)" -ne "$($st.version)") { $out.newer += @{ id = $id; server = $srv; localChanged = $false } }; continue }
    if ($srv -and "$($srv.blake3)" -eq $hash) { $out.states[$id] = @{ version = "$($srv.version)"; hash = $hash }; continue }
    if ($a.mode -eq 'before') { if ($srv -and (-not $st -or "$($srv.version)" -ne "$($st.version)")) { $out.conflicts += @{ id = $id; server = $srv; local = (Read-SocialSlotHead $s.dir); dir = $s.dir } }; continue }
    $head = Read-SocialSlotHead $s.dir
    $zip = New-SocialSlotZip $s.dir
    $q = "?blake3=$hash&base=$(if ($st) { $st.version })&title=$(Get-SocialQuery $head.title)&saved_at=$($head.saved_at)&autosave=$("$($head.autosave)".ToLowerInvariant())&device=$(Get-SocialQuery $a.device)"
    if ($null -ne $head.progress) { $q += "&progress=$(([double]$head.progress).ToString([Globalization.CultureInfo]::InvariantCulture))" }
    $up = Invoke-SocialHttp 'PUT' "$($a.base)/v1/sync/saves/$(Get-SocialQuery $a.profile)/$(Get-SocialQuery $id)$q" $null $a.token $zip 'application/octet-stream'
    if ($up.status -in 200, 201) { $out.sent++; $out.states[$id] = @{ version = "$($up.json.version.version)"; hash = $hash } }
    elseif ($up.status -eq 409) { $out.conflicts += @{ id = $id; server = $up.json.server; local = $head; dir = $s.dir } }
    else { $out.error = "$($up.message)" }
}
foreach ($id in @($server.Keys)) {
    if ($local.ContainsKey($id)) { continue }
    $st = $a.states[$id]
    if (-not $st -or "$($st.version)" -ne "$($server[$id].version)") { $out.newer += @{ id = $id; server = $server[$id]; localChanged = $false; missing = $true } }
}
$out
'@
# `$again`: once more after a conflict kept as this PC's (then it goes up with the server's as its base).
function Start-SocialSavesSync([string]$mode, [scriptblock]$done, [int]$sentBefore = 0, [int]$takenBefore = 0) {
    $data = Get-SocialData
    if (-not $data) { & $done @{ sent = 0; taken = 0 }; return }
    $profile = Get-SocialProfileName $config.save
    $states = @{}; foreach ($k in @($config.socialSync.slots.Keys)) { if ($k.StartsWith("$profile/")) { $states[$k.Substring($profile.Length + 1)] = $config.socialSync.slots[$k] } }
    Start-SocialJob $script:socSavesCode @{ base = $script:soc.base; data = $data; profile = $profile; states = $states; mode = $mode; device = (Get-SocialDevice) } {
        param($r, $c)
        if (-not $r) { & $c.done @{ error = 'no answer' }; return }
        if ($r.err -eq 'sync_off') { & $c.done @{ sent = 0; taken = 0 }; return }
        foreach ($id in @($r.states.Keys)) { $config.socialSync.slots[(Get-SocialSlotKey $c.profile $id)] = $r.states[$id] }
        if ($r.quota) { $script:soc.quota = $r.quota }
        Save-Config
        $taken = 0; $keptHere = 0
        foreach ($n in @($r.newer)) { if ($n -and (Resolve-SocialNewer $c.data $c.profile $n)) { $taken++ } }
        foreach ($x in @($r.conflicts)) {
            if (-not $x) { continue }
            $a = "$(Resolve-SocialConflict $c.data $c.profile $x)"
            if ($a -ceq 'keep' -or $a -ceq 'both') { $keptHere++ }
            if ($a -ceq 'take' -or $a -ceq 'both') { $taken++ }
        }
        if ($keptHere -and $c.mode -eq 'after' -and -not $c.again) { Start-SocialSavesSync 'again' $c.done ([int]$r.sent) $taken; return }
        & $c.done @{ sent = [int]$r.sent + $c.sentBefore; taken = $taken + $c.takenBefore; error = $r.error }
    } @{ done = $done; data = $data; profile = $profile; mode = $mode; again = ($mode -eq 'again'); sentBefore = $sentBefore; takenBefore = $takenBefore } -Auth
}
function Get-SocialSlotDir($data, $id) { $t, $u, $c, $box = $id -split '~', 4; [IO.Path]::Combine($data, $t, 'saves', $u, $c, $box) }
function Get-SocialDownload($profile, $id, $version) {
    $r = Invoke-SocialHttp 'GET' "$($script:soc.base)/v1/sync/saves/$(Get-SocialQuery $profile)/$(Get-SocialQuery $id)/$version" $null $script:soc.access -seconds 60
    if ($r.status -ne 200) { throw (Get-SocialErrorText $r) }
    $r.bytes
}
# A slot moved aside into saves\conflicts\ (never deleted).
function Move-SocialSlotAside($data, $id) {
    $dir = Get-SocialSlotDir $data $id
    if (-not [IO.Directory]::Exists($dir)) { return }
    $t = ($id -split '~')[0]
    $aside = [IO.Path]::Combine($data, $t, 'saves', 'conflicts', "$([IO.Path]::GetFileName($dir))-$((Get-Date).ToString('yyyyMMdd-HHmmss'))")
    [void][IO.Directory]::CreateDirectory((Split-Path $aside)); [IO.Directory]::Move($dir, $aside)
}
function Set-SocialSlotFrom($data, $profile, $id, $server) {
    $bytes = Get-SocialDownload $profile $id $server.version
    $dir = Get-SocialSlotDir $data $id
    Move-SocialSlotAside $data $id
    Expand-SocialSlotZip $bytes $dir
    $config.socialSync.slots[(Get-SocialSlotKey $profile $id)] = @{ version = "$($server.version)"; hash = (Get-SocialSlotHash $dir) }
    Save-Config
}
function Format-SocialWhen($v) { if (-not $v) { return '–' }; try { ([DateTimeOffset]::Parse("$v", $inv)).LocalDateTime.ToString((T 'date')) } catch { "$v" } }
# The crew's name, tag and emblem stay as they are until the card's look_editable_at (the server's
# lock after the crew was made and after each change): that time while it is ahead, else ''.
function Get-SocialLookLocked($crew) { $v = "$($crew.look_editable_at)"; if (-not $v) { return '' }; try { if ([DateTimeOffset]::Parse($v, $inv) -gt [DateTimeOffset]::UtcNow) { return $v } } catch { }; '' }
function Resolve-SocialNewer($data, $profile, $n) {
    $s = $n.server
    if (-not $config.socialSavesAuto) {
        $pct = if ($null -ne $s.progress) { [math]::Round([double]$s.progress, 1) } else { '?' }
        if (-not (Show-Ask (T 'socNewerTitle') (T 'socNewerText' @("$($s.device)", "`n", "$($s.title)", (Format-SocialWhen $s.saved_at), $pct)) (T 'socNewerTake') (T 'socNewerKeep'))) { return $false }
    }
    try { $null = Set-SocialSlotFrom $data $profile $n.id $s; $true } catch { Say "! Social: $($_.Exception.Message)"; $false }
}
# The player's answer to a conflict, done: 'keep' (this PC's goes up next, the server's as its base),
# 'take' (the other's in its place; this PC's moved aside into saves\conflicts\), 'both' (the
# other's into a free slot, this PC's goes up), '' (closed or failed: nothing changed).
function Resolve-SocialConflict($data, $profile, $c) {
    $answer = Show-SocialConflict $c.local $c.server
    try {
        switch ($answer) {
            'keep' {
                # (This PC's goes up as the newest, with the server's as its base: the other stays as a version.)
                $config.socialSync.slots[(Get-SocialSlotKey $profile $c.id)] = @{ version = "$($c.server.version)"; hash = '' }
                Save-Config; return 'keep'
            }
            'take' { $null = Set-SocialSlotFrom $data $profile $c.id $c.server; return 'take' }
            'both' {
                $bytes = Get-SocialDownload $profile $c.id $c.server.version
                # (Unpacked beside the slot, in the save's own folder.)
                $stage = Join-Path (Split-Path (Get-SocialSlotDir $data $c.id)) ".social-$PID-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
                $null = Expand-SocialSlotZip $bytes $stage
                $v = @([IO.Directory]::GetDirectories($stage) | Where-Object { [IO.Path]::GetFileName($_) -match '^v\d+$' } | Sort-Object { [long][IO.Path]::GetFileName($_).Substring(1) } -Descending) | Select-Object -First 1
                $dir = Get-SocialSlotDir $data $c.id; $conf = Split-Path $dir
                $taken = @([IO.Directory]::GetDirectories($conf) | ForEach-Object { [IO.Path]::GetFileName($_) } | Where-Object { $_ -match '^SARC(\d{4})~' } | ForEach-Object { [int]$_.Substring(4, 4) })
                $free = @(0..14 | Where-Object { $taken -notcontains $_ }) | Select-Object -First 1
                $own = [int]([IO.Path]::GetFileName($dir).Substring(4, 4))
                if ($null -ne $free -and $v) { [void](Copy-PrologueSlot $conf @{ version = $v } $free $own) }
                else { $t = ($c.id -split '~')[0]; $to = [IO.Path]::Combine($data, $t, 'saves', 'conflicts', "$([IO.Path]::GetFileName($dir))-cloud-$((Get-Date).ToString('yyyyMMdd-HHmmss'))"); [void][IO.Directory]::CreateDirectory((Split-Path $to)); [IO.Directory]::Move($stage, $to); $stage = '' }
                if ($stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
                $config.socialSync.slots[(Get-SocialSlotKey $profile $c.id)] = @{ version = "$($c.server.version)"; hash = '' }
                Save-Config; return 'both'
            }
        }
    } catch { Say "! Social: $($_.Exception.Message)" }
    ''
}
function Start-SocialAchSync([scriptblock]$done) {
    $title = Get-SocialTitleDir (Get-SocialData)
    $file = if ($title) { Join-Path $title 'achievements.txt' } else { '' }
    $entries = if ($file) { @(Get-SocialAchievementEntries (Read-SocialAchievements $file)) } else { @() }
    $c = @{ done = $done; file = $file }
    if ($entries.Count) { Start-SocialCall 'PUT' '/sync/achievements/story' @{ entries = $entries } { param($p, $c) Get-SocialAchAfter $c } $c } else { Get-SocialAchAfter $c }
}
function Get-SocialAchAfter($c) {
    Start-SocialCall 'GET' '/sync/achievements' $null {
        param($g, $c)
        if ($g.status -ne 200) { & $c.done @{ ach = (Get-SocialErrorText $g) }; return }
        $script:soc.ach = $g.json
        $wrote = $false; if ($c.file) { try { $wrote = Merge-SocialAchievements $c.file $g.json.story } catch { } }
        & $c.done @{ ach = "$(@($g.json.story | Where-Object { $_ }).Count)$(if ($wrote) { ' ↓' })" }
    } $c
}
# Every sync switched on, one after the other; `$then` at the end with what was done.
function Start-SocialSync([string]$mode, [scriptblock]$then) {
    $flags = if ($script:soc.me) { $script:soc.me.sync } else { $null }
    if (-not $script:soc.access -or -not $flags -or $script:soc.syncBusy) { if ($then) { & $then }; return }
    $script:soc.syncBusy = $true; $res = @{ sent = 0; taken = 0; ssent = 0; staken = 0; ach = '–'; errors = @() }
    $steps = New-Object Collections.ArrayList
    if ($flags.settings) { [void]$steps.Add('settings') }
    if ($flags.saves) { [void]$steps.Add('saves') }
    if ($flags.achievements -and $mode -ne 'before') { [void]$steps.Add('ach') }
    $script:soc.syncSteps = $steps; $script:soc.syncRes = $res; $script:soc.syncThen = $then; $script:soc.syncMode = $mode
    Step-SocialSyncNext
}
function Step-SocialSyncNext {
    $steps = $script:soc.syncSteps; $res = $script:soc.syncRes
    if (-not $steps.Count) {
        $script:soc.syncBusy = $false
        $script:soc.lastSync = (Get-Date).ToString((T 'date'))
        $text = T 'socSyncDone' @($res.sent, $res.taken, $res.ssent, $res.staken, $res.ach)
        if ($res.errors.Count) { $text = T 'socSyncFailed' @(($res.errors -join '; ')) }
        Set-SocialNote $text $(if ($res.errors.Count) { '#ff7a8a' } else { '#7ee0a0' }); Say "Social: $text"
        Show-SocialIf 'sync'
        if ($script:soc.syncThen) { & $script:soc.syncThen }
        return
    }
    $step = $steps[0]; $steps.RemoveAt(0)
    switch ($step) {
        'settings' { Start-SocialSettingsSync { param($r) if ($r.error) { $script:soc.syncRes.errors += $r.error } else { $script:soc.syncRes.sent = $r.sent; $script:soc.syncRes.taken = $r.taken }; Step-SocialSyncNext } }
        'saves' { Start-SocialSavesSync $script:soc.syncMode { param($r) if ($r.error) { $script:soc.syncRes.errors += $r.error }; $script:soc.syncRes.ssent = [int]$r.sent; $script:soc.syncRes.staken = [int]$r.taken; Step-SocialSyncNext } }
        'ach' { Start-SocialAchSync { param($r) $script:soc.syncRes.ach = $r.ach; Step-SocialSyncNext } }
    }
}
# (launcher.ps1, Start-Title.) Before a story start: the sync first, then the start again. $true: go on now.
function Invoke-SocialBeforeStart {
    if ($script:soc.mpStart -or $script:soc.preDone -or -not $script:soc.access -or -not $script:soc.me) { $script:soc.preDone = $false; return $true }
    $f = $script:soc.me.sync
    if (-not ($f.settings -or $f.saves)) { return $true }
    Say (T 'socSyncBusy')
    Start-SocialSync 'before' { $script:soc.preDone = $true; [void]$window.Dispatcher.BeginInvoke([Action] { Start-Title }, [Windows.Threading.DispatcherPriority]::Background) }
    $false
}
# (launcher.ps1, Complete-Session.) After the game: a hub start is over; a story one is synced; a
# restart into a session the game asked for begins.
function Invoke-SocialAfterGame {
    $wasMp = [bool]$script:soc.mpStart
    $script:soc.mpStart = $null; $script:soc.gameState = ''; $script:soc.beatAt = -1000.0
    if ($script:soc.restartWith) {
        $script:soc.restartNow = $script:soc.restartWith; $script:soc.restartWith = $null
        [void]$window.Dispatcher.BeginInvoke([Action] { $w = $script:soc.restartNow; $script:soc.restartNow = $null; if ($w) { Start-SocialHub $w.bundle $w.name -NoAsk } }, [Windows.Threading.DispatcherPriority]::Background)
        return
    }
    if (-not $wasMp -and $script:soc.access) { Start-SocialSync 'after' $null }
}

# ---- Dialogs ----
# A card like the launcher's questions, with elements of its own and buttons (text, value, go).
function Show-SocialDialog($title, $elements, $buttons, [string]$shot = '') {
    [xml]$form = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        SizeToContent="WidthAndHeight" ResizeMode="NoResize" WindowStartupLocation="CenterOwner" ShowInTaskbar="False"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" FontFamily="Segoe UI Variable Text, Segoe UI" Foreground="#f5eef7" UseLayoutRounding="True">
  <Border x:Name="Card" Margin="30" CornerRadius="16" Background="#fb1b1224" BorderBrush="#99e2cce8" BorderThickness="1" Padding="26,22,26,20" Width="600">
    <Border.Effect><DropShadowEffect Color="#fd8ab4" BlurRadius="36" ShadowDepth="0" Opacity="0.4"/></Border.Effect>
    <StackPanel>
      <TextBlock x:Name="Head" FontSize="18" FontWeight="Bold" TextWrapping="Wrap" Margin="0,0,0,10"/>
      <StackPanel x:Name="Body"/>
      <StackPanel x:Name="Buttons" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,20,0,0"/>
    </StackPanel>
  </Border>
</Window>
'@
    $box = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $form))
    $box.Title = $script:appName
    $card = $box.FindName('Card'); $box.FindName('Head').Text = "$title"
    foreach ($e in $elements) { [void]$box.FindName('Body').Children.Add($e) }
    foreach ($b in $buttons) {
        $btn = New-Object Windows.Controls.Button
        $btn.Style = $window.FindResource($(if ($b.go) { 'Go' } else { 'Quiet' })); $btn.Content = "$($b.text)"; $btn.FontSize = $(if ($b.go) { 13.5 } else { 13 }); $btn.Margin = New-Object Windows.Thickness 10, 0, 0, 0; $btn.VerticalAlignment = 'Center'; $btn.Tag = $b.value
        if ($b.cancel) { $btn.IsCancel = $true }
        $btn.Add_Click({ param($from, $e) $w = [Windows.Window]::GetWindow($from); $w.Tag = $from.Tag; $w.DialogResult = $true })
        [void]$box.FindName('Buttons').Children.Add($btn)
    }
    $card.Add_MouseLeftButtonDown({ param($from, $e) try { [Windows.Window]::GetWindow($from).DragMove() } catch { } })
    if ($shot) {
        $card.Measure((New-Object Windows.Size 2000, 2000)); $card.Arrange((New-Object Windows.Rect $card.DesiredSize)); $card.UpdateLayout()
        $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$card.DesiredSize.Width), ([int]$card.DesiredSize.Height), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
        $bmp.Render($card)
        $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
        $f = [IO.File]::Create($shot); try { $enc.Save($f) } finally { $f.Close() }
        return $null
    }
    if ($script:scale -lt 1) { $card.LayoutTransform = New-Object Windows.Media.ScaleTransform $script:scale, $script:scale }
    try { $box.Owner = $window } catch { $box.WindowStartupLocation = 'CenterScreen'; $box.Topmost = $true }
    $ui.Shade.Visibility = 'Visible'
    try { if ($box.ShowDialog()) { $box.Tag } else { $null } } finally { $ui.Shade.Visibility = 'Collapsed' }
}
# The one question at the start while Social is undecided.
function Show-SocialAsk([string]$shot = '') {
    $text = New-Text (T 'socAskText' @("`n")) 13 0.92 $null -Wrap
    $never = New-Object Windows.Controls.CheckBox; $never.Content = T 'socAskNever'; $never.Foreground = Get-Brush '#f5eef7'; $never.Margin = New-Object Windows.Thickness 0, 14, 0, 0; $never.FontSize = 12.5
    $answer = Show-SocialDialog (T 'socAskTitle') @($text, $never) @(@{ text = (T 'socAskNo'); value = 'no'; cancel = $true }, @{ text = (T 'socAskYes'); value = 'yes'; go = $true }) $shot
    if ($shot) { return }
    if ($answer -eq 'yes') { $config.socialOn = $true; Save-Config; Start-SocialResume }
    elseif ($never.IsChecked) { $config.socialOn = $false; $config.socialAskNever = $true; Save-Config }
    Show-Social; Show-SocialSettingsSwitch
}
function Show-SocialPreview($rows, [string]$shot = '') {
    $els = @((New-Text (T 'socPreviewText') 13 0.92 $null -Wrap))
    $list = New-Object Windows.Controls.StackPanel; $list.Margin = New-Object Windows.Thickness 0, 10, 0, 0
    foreach ($r in @($rows | Select-Object -First 30)) { $t = New-Text $r 12 0.9 '#ffd166' -Wrap; $t.FontFamily = 'Consolas'; [void]$list.Children.Add($t) }
    $els += $list
    $a = Show-SocialDialog (T 'socPreviewTitle') $els @(@{ text = (T 'socPreviewKeep'); value = 'keep'; cancel = $true }, @{ text = (T 'socPreviewApply'); value = 'apply'; go = $true }) $shot
    $a -eq 'apply'
}
function New-SocialSide($head, $title, $when, $pct, $device) {
    $b = New-Object Windows.Controls.Border; $b.CornerRadius = 10; $b.Background = Get-Brush '#281a35'; $b.BorderBrush = Get-Brush '#3a2a44'; $b.BorderThickness = 1; $b.Padding = New-Object Windows.Thickness 14, 10, 14, 12; $b.Margin = New-Object Windows.Thickness 0, 0, 8, 0
    $p = New-Object Windows.Controls.StackPanel
    [void]$p.Children.Add((New-Text $head 11 0.7 '#fd8ab4' -Bold))
    $t = New-Text "$title" 14 1 $null -Bold -Wrap; $t.Margin = New-Object Windows.Thickness 0, 4, 0, 2; [void]$p.Children.Add($t)
    [void]$p.Children.Add((New-Text "$when" 12 0.85)); [void]$p.Children.Add((New-Text "$pct %" 12 0.85))
    if ($device) { [void]$p.Children.Add((New-Text "$device" 11.5 0.6)) }
    $b.Child = $p; $b
}
function Show-SocialConflict($local, $server, [string]$shot = '') {
    $grid = New-Object Windows.Controls.Grid; $grid.Margin = New-Object Windows.Thickness 0, 12, 0, 0
    foreach ($i in 0, 1) { $c = New-Object Windows.Controls.ColumnDefinition; $grid.ColumnDefinitions.Add($c) }
    $lw = if ($local.saved_at) { [DateTimeOffset]::FromUnixTimeSeconds([long]$local.saved_at).LocalDateTime.ToString((T 'date')) } else { '–' }
    $lp = if ($null -ne $local.progress) { [math]::Round([double]$local.progress, 1) } else { '?' }
    $sp = if ($null -ne $server.progress) { [math]::Round([double]$server.progress, 1) } else { '?' }
    Add-Cell $grid 0 (New-SocialSide (T 'socConflictThis') $local.title $lw $lp (Get-SocialDevice))
    Add-Cell $grid 1 (New-SocialSide (T 'socConflictOther') $server.title (Format-SocialWhen $server.saved_at) $sp "$($server.device)")
    Show-SocialDialog (T 'socConflictTitle') @((New-Text (T 'socConflictText') 13 0.92 $null -Wrap), $grid) @(@{ text = (T 'socConflictBoth'); value = 'both' }, @{ text = (T 'socConflictTake'); value = 'take' }, @{ text = (T 'socConflictKeep'); value = 'keep'; go = $true }) $shot
}
function Show-SocialReport($who, $context, $extra, [string]$shot = '') {
    $combo = New-Object Windows.Controls.ComboBox; $combo.Style = $window.FindResource('Drop'); $combo.Margin = New-Object Windows.Thickness 0, 10, 0, 8
    foreach ($r in 'cheating', 'harassment', 'hate', 'sexual', 'spam', 'name', 'impersonation', 'other') { $i = New-Object Windows.Controls.ComboBoxItem; $i.Content = T "socReason_$r"; $i.Tag = $r; [void]$combo.Items.Add($i) }
    $combo.SelectedIndex = 1
    $note = New-SocialBox ''; $note.MaxLength = 500
    $a = Show-SocialDialog (T 'socReportTitle' @("$($who.name)")) @((New-Text (T 'socReportText') 13 0.92 $null -Wrap), $combo, (New-Text (T 'socReportNote') 11 0.7), $note) @(@{ text = (T 'askNo'); value = 'no'; cancel = $true }, @{ text = (T 'socReportSend'); value = 'send'; go = $true }) $shot
    if ($a -ne 'send') { return }
    $body = @{ context = $context; reason = "$($combo.SelectedItem.Tag)" }
    if ("$($who.id)") { $body.target = "$($who.id)" }
    if ($note.Text.Trim()) { $body.note = $note.Text.Trim() }
    foreach ($k in @($extra.Keys)) { $body[$k] = $extra[$k] }
    Start-SocialCall 'POST' '/reports' $body { param($r) Set-SocialNote $(if ($r.status -eq 201) { T 'socSent' } else { Get-SocialErrorText $r }) $(if ($r.status -eq 201) { '#7ee0a0' } else { '#ff7a8a' }); Show-Social }
}

# ---- The emblem (drawn as the Linux launcher draws it: social_emblem.rs) ----
$script:socPalette = @('#1E1E1E', '#FFFFFF', '#9E9E9E', '#E53935', '#FF7043', '#FFB300', '#FDD835', '#7CB342', '#2E7D32', '#26C6DA', '#1E88E5', '#3949AB', '#8E24AA', '#EC407A', '#FD8AB4', '#6D4C41')
function Get-SocialRegular([int]$n, [double]$r, [double]$start) { @(for ($i = 0; $i -lt $n; $i++) { $a = ($start + 360.0 * $i / $n) * [math]::PI / 180; , @(($r * [math]::Cos($a)), ($r * [math]::Sin($a))) }) }
function Get-SocialStar([int]$n, [double]$outer, [double]$inner) { @(for ($i = 0; $i -lt $n * 2; $i++) { $r = if ($i % 2) { $inner } else { $outer }; $a = (-90.0 + 180.0 * $i / $n) * [math]::PI / 180; , @(($r * [math]::Cos($a)), ($r * [math]::Sin($a))) }) }
function Get-SocialBackground([int]$shape) {
    switch ($shape) {
        1 { return @(@(-46, -46), @(46, -46), @(46, 46), @(-46, 46)) }
        2 { $v = @(); foreach ($c in @(@(30, -30, -90), @(30, 30, 0), @(-30, 30, 90), @(-30, -30, 180))) { for ($k = 0; $k -le 8; $k++) { $a = ($c[2] + 90.0 * $k / 8) * [math]::PI / 180; $v += , @(($c[0] + 16 * [math]::Cos($a)), ($c[1] + 16 * [math]::Sin($a))) } }; return $v }
        3 {
            $v = @(@(-40, -42), @(40, -42), @(40, 0))
            $q = { param($p0, $c, $p1, $t) $u = 1 - $t; , @(($u * $u * $p0[0] + 2 * $u * $t * $c[0] + $t * $t * $p1[0]), ($u * $u * $p0[1] + 2 * $u * $t * $c[1] + $t * $t * $p1[1])) }
            for ($k = 1; $k -le 10; $k++) { $v += , (& $q @(40, 0) @(40, 32) @(0, 46) ($k / 10)) }
            for ($k = 1; $k -le 10; $k++) { $v += , (& $q @(0, 46) @(-40, 32) @(-40, 0) ($k / 10)) }
            return $v
        }
        4 { return Get-SocialRegular 6 48 -90 } 5 { return Get-SocialRegular 4 48 -90 } 6 { return Get-SocialRegular 8 48 -67.5 } 7 { return Get-SocialStar 12 48 40 }
        default { return Get-SocialRegular 48 48 0 }
    }
}
function Get-SocialLayerShape([int]$shape) {
    $rect = { param($w, $h) @(@((-$w / 2), (-$h / 2)), @(($w / 2), (-$h / 2)), @(($w / 2), ($h / 2)), @((-$w / 2), ($h / 2))) }
    switch ($shape) {
        1 { return @{ outer = (& $rect 1.0 1.0) } }
        2 { return @{ outer = @(@(0, -0.5), @(0.5, 0.43), @(-0.5, 0.43)) } }
        3 { return @{ outer = (Get-SocialRegular 4 0.5 -90) } }
        4 { return @{ outer = (Get-SocialStar 5 0.5 0.2) } }
        5 { return @{ outer = (Get-SocialRegular 48 0.5 0); cut = (Get-SocialRegular 48 0.32 0) } }
        6 { return @{ outer = (& $rect 1.0 0.22) } }
        7 { $t = 0.14; return @{ outer = @(@(-$t, -0.5), @($t, -0.5), @($t, -$t), @(0.5, -$t), @(0.5, $t), @($t, $t), @($t, 0.5), @(-$t, 0.5), @(-$t, $t), @(-0.5, $t), @(-0.5, -$t), @(-$t, -$t)) } }
        8 { return @{ outer = @(@(0, -0.3), @(0.5, 0.2), @(0.5, 0.45), @(0, -0.05), @(-0.5, 0.45), @(-0.5, 0.2)) } }
        9 { return @{ outer = (Get-SocialRegular 6 0.5 -90) } }
        10 { return @{ outer = (Get-SocialRegular 48 0.5 0); cut = @(Get-SocialRegular 48 0.5 0 | ForEach-Object { , @(($_[0] + 0.25), $_[1]) }) } }
        11 { return @{ outer = @(@(0.1, -0.5), @(-0.3, 0.05), @(0, 0.05), @(-0.1, 0.5), @(0.3, -0.1), @(0, -0.1)) } }
        default { return @{ outer = (Get-SocialRegular 48 0.5 0) } }
    }
}
function New-SocialPolygon($points, $colour) {
    $p = New-Object Windows.Shapes.Polygon; $p.Fill = Get-Brush $colour
    $pc = New-Object Windows.Media.PointCollection; foreach ($pt in $points) { $pc.Add((New-Object Windows.Point ([double]$pt[0]), ([double]$pt[1]))) }
    $p.Points = $pc; $p
}
function Get-SocialPlaced($points, $l) {
    $size = 40.0 * [double]$l.scale / 100; $cx = 50 + [double]$l.x / 2; $cy = 50 + [double]$l.y / 2; $a = [double]$l.rotation * [math]::PI / 180
    @(foreach ($pt in $points) { $x = $(if ($l.flip) { - $pt[0] } else { $pt[0] }) * $size; $y = $pt[1] * $size; , @(($cx + $x * [math]::Cos($a) - $y * [math]::Sin($a)), ($cy + $x * [math]::Sin($a) + $y * [math]::Cos($a))) })
}
function Test-SocialColour($c) { "$c" -match '^#[0-9A-Fa-f]{6}$' }
# The emblem as a picture of `$px` pixels.
function New-SocialEmblem($e, [double]$px = 96) {
    $canvas = New-Object Windows.Controls.Canvas; $canvas.Width = 100; $canvas.Height = 100
    if (-not $e -or -not $e.background) { $e = @{ v = 1; background = @{ shape = 0; color = '#1E1E1E' }; layers = @(); text = $null } }
    $bgc = if (Test-SocialColour $e.background.color) { "$($e.background.color)" } else { '#1E1E1E' }
    [void]$canvas.Children.Add((New-SocialPolygon @(Get-SocialBackground ([int]$e.background.shape) | ForEach-Object { , @(($_[0] + 50), ($_[1] + 50)) }) $bgc))
    foreach ($l in @($e.layers | Select-Object -First 8)) {
        if (-not $l) { continue }
        $s = Get-SocialLayerShape ([int]$l.shape)
        [void]$canvas.Children.Add((New-SocialPolygon (Get-SocialPlaced $s.outer $l) $(if (Test-SocialColour $l.color) { "$($l.color)" } else { '#FFFFFF' })))
        if ($s.cut) { [void]$canvas.Children.Add((New-SocialPolygon (Get-SocialPlaced $s.cut $l) $bgc)) }
    }
    if ($e.text -and "$($e.text.value)") {
        $t = New-Object Windows.Controls.TextBlock; $t.Text = "$($e.text.value)"; $t.Foreground = Get-Brush $(if (Test-SocialColour $e.text.color) { "$($e.text.color)" } else { '#FFFFFF' })
        $t.FontWeight = 'Bold'; $t.FontSize = 28
        switch ([int]$e.text.font) { 1 { $t.FontFamily = 'Bahnschrift Condensed'; $t.FontSize = 30 } 2 { $t.FontFamily = 'Georgia'; $t.FontSize = 30 } 3 { $t.FontFamily = 'Consolas'; $t.FontSize = 26 } default { $t.FontFamily = 'Segoe UI' } }
        $t.Width = 100; $t.TextAlignment = 'Center'
        $t.Measure((New-Object Windows.Size 100, 100)); [Windows.Controls.Canvas]::SetLeft($t, 0); [Windows.Controls.Canvas]::SetTop($t, 52 - $t.DesiredSize.Height / 2)
        [void]$canvas.Children.Add($t)
    }
    $vb = New-Object Windows.Controls.Viewbox; $vb.Width = $px; $vb.Height = $px; $vb.Child = $canvas
    $vb
}
function New-SocialEmblemDefault($tag) { @{ v = 1; background = @{ shape = 0; color = '#1E1E1E' }; layers = (New-Object Collections.ArrayList); text = @{ value = "$tag"; color = '#FFFFFF'; font = 0 } } }
function ConvertTo-SocialEmblem($e) {
    if (-not $e) { return New-SocialEmblemDefault '' }
    $out = @{ v = 1; background = @{ shape = [int]$e.background.shape; color = "$($e.background.color)" }; layers = (New-Object Collections.ArrayList); text = $null }
    foreach ($l in @($e.layers)) { if ($l) { [void]$out.layers.Add(@{ shape = [int]$l.shape; color = "$($l.color)"; x = [int]$l.x; y = [int]$l.y; scale = [int]$l.scale; rotation = [int]$l.rotation; flip = [bool]$l.flip }) } }
    if ($e.text) { $out.text = @{ value = "$($e.text.value)"; color = "$($e.text.color)"; font = [int]$e.text.font } }
    $out
}
function Get-SocialEmblemJson($e) {
    $o = [ordered]@{ v = 1; background = [ordered]@{ shape = [int]$e.background.shape; color = "$($e.background.color)".ToUpperInvariant() }; layers = @(foreach ($l in $e.layers) { [ordered]@{ shape = [int]$l.shape; color = "$($l.color)".ToUpperInvariant(); x = [int]$l.x; y = [int]$l.y; scale = [int]$l.scale; rotation = [int]$l.rotation; flip = [bool]$l.flip } }) }
    if ($e.text -and "$($e.text.value)") { $o.text = [ordered]@{ value = "$($e.text.value)".ToUpperInvariant(); color = "$($e.text.color)".ToUpperInvariant(); font = [int]$e.text.font } }
    $o
}

# ---- Little pieces of the tab ----
function New-SocialBox([string]$text, [switch]$Password, [string]$hint = '') {
    if ($Password) { $b = New-Object Windows.Controls.PasswordBox; $b.Password = $text } else { $b = New-Object Windows.Controls.TextBox; $b.Text = $text }
    $b.FontSize = 12.5; $b.Padding = New-Object Windows.Thickness 8, 6, 8, 6
    $b.Background = Get-Brush '#1a1121'; $b.Foreground = Get-Brush '#f5eef7'; $b.BorderBrush = Get-Brush '#3d2c48'; $b.CaretBrush = Get-Brush '#f5eef7'
    if ($hint) { $b.ToolTip = New-Tip $hint }
    $b
}
# A text box whose text is kept in the form while the tab is drawn again.
function New-SocialField($key, [switch]$Password, [string]$hint = '') {
    $b = New-SocialBox "$($script:soc.form[$key])" -Password:$Password $hint; $b.Tag = $key
    if ($Password) { $b.Add_PasswordChanged({ param($f, $e) $script:soc.form["$($f.Tag)"] = $f.Password }) } else { $b.Add_TextChanged({ param($f, $e) $script:soc.form["$($f.Tag)"] = $f.Text }) }
    $b
}
function New-SocialButton($text, [scriptblock]$click, [switch]$Go, $tag = $null, $tip = '') {
    $b = New-Object Windows.Controls.Button
    $b.Style = $window.FindResource($(if ($Go) { 'Go' } else { 'Quiet' })); $b.Content = "$text"; $b.Margin = New-Object Windows.Thickness 0, 0, 6, 0; $b.VerticalAlignment = 'Center'; $b.Tag = $tag
    if ($Go) { $b.FontSize = 14; $b.Padding = New-Object Windows.Thickness 0 }
    if ($tip) { $b.ToolTip = New-Tip $tip }
    $b.Add_Click($click)
    $b
}
function New-SocialRow { $r = New-Object Windows.Controls.WrapPanel; $r.Margin = New-Object Windows.Thickness 0, 0, 0, 0; $r }
function Add-SocialPart($panel, $element, $below = 8) { $m = $element.Margin; $element.Margin = New-Object Windows.Thickness $m.Left, $m.Top, $m.Right, $below; [void]$panel.Children.Add($element) }
function New-SocialHead($text, $above = 0) { $h = New-Object Windows.Controls.TextBlock; $h.Style = $window.FindResource('Head'); $h.Text = $text; $h.Margin = New-Object Windows.Thickness 0, $above, 0, 6; $h }
function New-SocialLabel($text) { New-Text $text 11 0.7 }
function New-SocialSwitch($text, $tag, [bool]$on, [scriptblock]$click) {
    $c = New-Object Windows.Controls.CheckBox; $c.Style = $window.FindResource('Switch'); $c.Content = $text; $c.Tag = $tag; $c.IsChecked = $on; $c.Add_Click($click); $c
}
function New-SocialCard { $b = New-Object Windows.Controls.Border; $b.CornerRadius = 9; $b.Padding = New-Object Windows.Thickness 12, 8, 12, 9; $b.Background = Get-Brush '#281a35'; $b.BorderBrush = Get-Brush '#3a2a44'; $b.BorderThickness = 1; $b }
# A line with text on the left and buttons on the right.
function New-SocialLine($left, $buttons) {
    $row = New-SocialCard
    $g = New-Object Windows.Controls.Grid
    foreach ($w in 0, 1) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { [Windows.GridLength]::Auto } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
    Add-Cell $g 0 $left
    $bar = New-Object Windows.Controls.StackPanel; $bar.Orientation = 'Horizontal'; $bar.VerticalAlignment = 'Center'
    foreach ($b in @($buttons)) { if ($b) { $b.Margin = New-Object Windows.Thickness 6, 0, 0, 0; [void]$bar.Children.Add($b) } }
    Add-Cell $g 1 $bar
    $row.Child = $g; $row
}
function New-SocialDot($state) {
    $e = New-Object Windows.Shapes.Ellipse; $e.Width = 9; $e.Height = 9; $e.Margin = New-Object Windows.Thickness 0, 0, 8, 0; $e.VerticalAlignment = 'Center'
    $e.Fill = Get-Brush $(switch ("$state") { 'online' { '#7ee0a0' } 'story' { '#7ec8ff' } 'session' { '#fd8ab4' } 'away' { '#ffd166' } default { '#5d4d66' } })
    $e
}
function New-SocialAvatar($p, [double]$size = 40) {
    $g = New-Object Windows.Controls.Grid; $g.Width = $size; $g.Height = $size; $g.Margin = New-Object Windows.Thickness 0, 0, 10, 0; $g.VerticalAlignment = 'Center'
    $n = 0; if ("$($p.avatar)" -match '^p:(\d+)$') { $n = [int]$matches[1] }
    $hue = @('#fd8ab4', '#ffb38a', '#ffd166', '#7ee0a0', '#7ec8ff', '#b39dff', '#ff7a8a', '#26C6DA')[$n % 8]
    $e = New-Object Windows.Shapes.Ellipse; $e.Fill = Get-Brush $(if ("$($p.avatar)" -eq 'discord') { '#5865F2' } else { $hue })
    [void]$g.Children.Add($e)
    $t = New-Text "$(if ("$($p.name)") { "$($p.name)".Substring(0, 1).ToUpperInvariant() } else { '?' })" ($size * 0.45) 1 '#1b1224' -Bold; $t.HorizontalAlignment = 'Center'; $t.VerticalAlignment = 'Center'
    [void]$g.Children.Add($t)
    $g
}
function Get-SocialStateText($pr) {
    $s = "$($pr.state)"
    if ($s -eq 'session' -and $pr.session) { return T 'socSt_session' @($pr.session.name, $pr.session.players, $pr.session.max) }
    if ($s -eq 'offline' -or -not $s) { if ($pr.last_seen) { return T "socSeen_$($pr.last_seen)" }; return T 'socSt_offline' }
    T "socSt_$s"
}
function Invoke-SocialAction([string]$method, [string]$path, $body, [string]$reload, [switch]$Quiet) {
    Start-SocialCall $method $path $body {
        param($r, $c)
        if ($r.status -ge 200 -and $r.status -lt 300) { if (-not $c.quiet) { Set-SocialNote (T 'socSent') '#7ee0a0' } } else { Set-SocialNote (Get-SocialErrorText $r) '#ff7a8a' }
        if ($c.reload) { foreach ($p in $c.reload -split ',') { Update-SocialData $p } }
        Show-Social
    } @{ quiet = [bool]$Quiet; reload = $reload }
}

# ---- The tab ----
function New-SocialCardPanel($column) {
    $card = New-Object Windows.Controls.Border; $card.Style = $window.FindResource('Card'); $card.Padding = New-Object Windows.Thickness 22, 16, 22, 14
    [Windows.Controls.Grid]::SetColumn($card, $column)
    $scroll = New-Object Windows.Controls.ScrollViewer; $scroll.VerticalScrollBarVisibility = 'Auto'; $scroll.HorizontalScrollBarVisibility = 'Disabled'; $scroll.Focusable = $false
    $panel = New-Object Windows.Controls.StackPanel; $panel.Margin = New-Object Windows.Thickness 0, 0, 12, 0
    $scroll.Content = $panel; $card.Child = $scroll
    @{ card = $card; panel = $panel; scroll = $scroll }
}
$script:socSubs = @('profile', 'friends', 'sessions', 'crews', 'sync')
# The tab and its switch in the first tab's settings, put into the window (in a function: its
# names stay its own).
function Add-SocialTab {
    if ($ui.TabModsPick -and $ui.TabMods) {
        $pick = New-Object Windows.Controls.RadioButton
        $pick.GroupName = 'tab'; $pick.Style = $window.FindResource('Tab'); $pick.Tag = 'M9,11 A3.2,3.2 0 1 0 9,4.6 A3.2,3.2 0 1 0 9,11 M3,20 C3,15.5 5.5,13.5 9,13.5 C12.5,13.5 15,15.5 15,20 M16,10.5 A2.6,2.6 0 1 0 16,5.3 M17.5,13.6 C19.8,14.2 21,16.2 21,19'
        $pick.Add_Click({ Set-Tab 'social' })
        $pick.Add_Checked({ if ($ui.HeroTitle) { $ui.HeroTitle.Text = "$($ui.TabSocialPick.Content)".ToUpper() } })
        $parent = $ui.TabModsPick.Parent; $parent.Children.Insert($parent.Children.IndexOf($ui.TabModsPick) + 1, $pick)
        $grid = New-Object Windows.Controls.Grid; $grid.Visibility = 'Collapsed'; $grid.Margin = $ui.TabMods.Margin
        [Windows.Controls.Grid]::SetRow($grid, [Windows.Controls.Grid]::GetRow($ui.TabMods))
        $r0 = New-Object Windows.Controls.RowDefinition; $r0.Height = [Windows.GridLength]::Auto; $grid.RowDefinitions.Add($r0); $grid.RowDefinitions.Add((New-Object Windows.Controls.RowDefinition))
        $top = New-Object Windows.Controls.DockPanel; $top.Margin = New-Object Windows.Thickness 4, 0, 0, 8
        $subs = New-Object Windows.Controls.StackPanel; $subs.Orientation = 'Horizontal'
        $ui.SocialStatus = New-Text '' 12 0.75; $ui.SocialStatus.VerticalAlignment = 'Center'; $ui.SocialStatus.Margin = New-Object Windows.Thickness 12, 0, 0, 0
        [Windows.Controls.DockPanel]::SetDock($ui.SocialStatus, 'Right'); [void]$top.Children.Add($ui.SocialStatus); [void]$top.Children.Add($subs)
        [void]$grid.Children.Add($top)
        foreach ($s in $script:socSubs) {
            $b = New-Object Windows.Controls.RadioButton; $b.GroupName = 'socialTab'; $b.Style = $window.FindResource('SubTab'); $b.Tag = $s
            $b.Add_Click({ param($f, $e) $script:soc.sub = "$($f.Tag)"; $script:soc.note = $null; Update-SocialData $(if ($script:soc.sub -eq 'sessions') { 'sessions' } elseif ($script:soc.sub -eq 'crews') { 'crews' } elseif ($script:soc.sub -eq 'friends') { 'friends' } else { 'me' }); Show-Social })
            [void]$subs.Children.Add($b); $ui["SocialSub$s"] = $b
        }
        $ui.SocialSubs = $subs
        $cards = New-Object Windows.Controls.Grid; [Windows.Controls.Grid]::SetRow($cards, 1)
        foreach ($w in 760, 16, 616) { $col = New-Object Windows.Controls.ColumnDefinition; $col.Width = if ($w -eq 16) { New-Object Windows.GridLength 16 } else { New-Object Windows.GridLength $w, ([Windows.GridUnitType]::Star) }; $cards.ColumnDefinitions.Add($col) }
        $left = New-SocialCardPanel 0; $right = New-SocialCardPanel 2
        [void]$cards.Children.Add($left.card); [void]$cards.Children.Add($right.card)
        [void]$grid.Children.Add($cards)
        $ui.TabMods.Parent.Children.Add($grid) | Out-Null
        $ui.TabSocial = $grid; $ui.TabSocialPick = $pick
        $ui.SocialLeft = $left.panel; $ui.SocialRight = $right.panel; $ui.SocialRightCard = $right.card; $ui.SocialLeftScroll = $left.scroll; $ui.SocialRightScroll = $right.scroll
        $pick.Content = T 'tabSocial'
    }
    # The switch in the first tab's settings (under the session's switches).
    if ($ui.GuardWarn -and $ui.GuardWarn.Parent -and $ui.GuardWarn.Parent.Parent -is [Windows.Controls.Panel]) {
        $host2 = $ui.GuardWarn.Parent.Parent
        $line = New-Object Windows.Controls.Border; $line.Height = 1; $line.Background = Get-Brush '#3d2c48'; $line.Margin = New-Object Windows.Thickness 0, 16, 0, 16
        [void]$host2.Children.Add($line)
        $ui.SocialSettingsHead = New-SocialHead 'SOCIAL'; [void]$host2.Children.Add($ui.SocialSettingsHead)
        $ui.SocialSettingsSwitch = New-SocialSwitch '' '' $false { param($f, $e) Set-SocialOn ([bool]$f.IsChecked) }
        [void]$host2.Children.Add($ui.SocialSettingsSwitch)
    }
}
Add-SocialTab
function Show-SocialSettingsSwitch {
    if (-not $ui.SocialSettingsSwitch) { return }
    $ui.SocialSettingsHead.Text = T 'hSocial'
    $ui.SocialSettingsSwitch.Content = T 'socOn'; $ui.SocialSettingsSwitch.Tag = T 'socOnTag'; $ui.SocialSettingsSwitch.IsChecked = (Test-SocialOn)
}
function Set-SocialTexts {
    if ($ui.TabSocialPick) { $ui.TabSocialPick.Content = T 'tabSocial'; if ($ui.TabSocialPick.IsChecked -and $ui.HeroTitle) { $ui.HeroTitle.Text = "$($ui.TabSocialPick.Content)".ToUpper() } }
    foreach ($s in $script:socSubs) { if ($ui["SocialSub$s"]) { $ui["SocialSub$s"].Content = T "socSub$($s.Substring(0, 1).ToUpperInvariant())$($s.Substring(1))" } }
    Show-SocialSettingsSwitch
    Show-Social
}
# The tab as it is now (only while it is shown).
function Show-Social {
    if (-not $ui.TabSocial -or $script:tab -ne 'social') { return }
    $l = $ui.SocialLeft; $r = $ui.SocialRight
    $l.Children.Clear(); $r.Children.Clear()
    $signed = Test-SocialSignedIn
    $ui.SocialSubs.Visibility = if ($signed -and $script:soc.screen -eq 'in') { 'Visible' } else { 'Collapsed' }
    foreach ($s in $script:socSubs) { $ui["SocialSub$s"].IsChecked = ($script:soc.sub -eq $s) }
    $ui.SocialStatus.Text = if ($signed -and $script:soc.account) { T 'socSignedAs' @("$($script:soc.account.name)") } else { '' }
    if (-not (Test-SocialOn) -and -not $script:soc.fake) { Show-SocialOff $l $r; return }
    $server = Get-SocialServer
    if (-not $script:soc.fake) { $script:soc.base = $server.url }
    if (-not $signed -or $script:soc.screen -ne 'in') { Show-SocialSignedOut $l $r $server; return }
    switch ($script:soc.sub) {
        'friends' { Show-SocialFriends $l $r }
        'sessions' { Show-SocialSessions $l $r }
        'crews' { Show-SocialCrews $l $r }
        'sync' { Show-SocialSync $l $r $server }
        default { Show-SocialProfile $l $r }
    }
}
function Add-SocialNote($panel) { if ($script:soc.note) { Add-SocialPart $panel (New-Text $script:soc.note.text 12 1 $script:soc.note.colour -Wrap) 10 } }
function Show-SocialOff($l, $r) {
    Add-SocialPart $l (New-SocialHead (T 'hSocial')) 4
    Add-SocialPart $l (New-Text (T 'socIntro') 12.5 0.85 $null -Wrap) 14
    Add-SocialPart $l (New-SocialSwitch (T 'socOn') (T 'socOnTag') $false { param($f, $e) Set-SocialOn ([bool]$f.IsChecked) }) 10
    Show-SocialDirect $r
}
function Show-SocialServer($panel, $server) {
    Add-SocialPart $panel (New-SocialHead (T 'hSocServer'))
    if ($server.url -and -not $script:soc.form.serverEdit) {
        $row = New-SocialRow
        $key = switch ("$($server.from)") { 'own' { 'socServerOwn' } 'env' { 'socServerEnv' } 'project' { 'socServerProject' } default { 'socServerFrom' } }
        $t = New-Text (T $key @($server.url)) 12 0.9; $t.VerticalAlignment = 'Center'; $t.Margin = New-Object Windows.Thickness 0, 0, 10, 0
        [void]$row.Children.Add($t)
        [void]$row.Children.Add((New-SocialButton (T 'socServerChange') { $script:soc.form.serverEdit = $true; $script:soc.form.server = "$($config.socialServer)"; Show-Social }))
        Add-SocialPart $panel $row 12
        return
    }
    if (-not $server.url) { Add-SocialPart $panel (New-Text (T 'socServerNone') 12 0.9 '#ffd166' -Wrap) 4 }
    $line = New-Object Windows.Controls.DockPanel
    $save = New-SocialButton (T 'socServerSave') {
        $u = Get-SocialUrl "$($script:soc.form.server)"
        if ("$($script:soc.form.server)".Trim() -and -not $u) { Set-SocialNote (T 'socServerBad'); Show-Social; return }
        Clear-SocialSignIn; $config.socialServer = $u; Save-Config; $script:soc.form.serverEdit = $false; $script:soc.note = $null; Start-SocialResume; Show-Social
    }
    $save.Margin = New-Object Windows.Thickness 8, 0, 0, 0; [Windows.Controls.DockPanel]::SetDock($save, 'Right'); [void]$line.Children.Add($save)
    if ($config.socialServer) { $reset = New-SocialButton (T 'socServerReset') { Clear-SocialSignIn; $config.socialServer = ''; Save-Config; $script:soc.form.serverEdit = $false; Start-SocialResume; Show-Social }; $reset.Margin = New-Object Windows.Thickness 8, 0, 0, 0; [Windows.Controls.DockPanel]::SetDock($reset, 'Right'); [void]$line.Children.Add($reset) }
    [void]$line.Children.Add((New-SocialField 'server'))
    Add-SocialPart $panel $line 12
}
function Show-SocialSignedOut($l, $r, $server) {
    Add-SocialPart $l (New-SocialHead (T 'hSocial')) 4
    Add-SocialPart $l (New-Text (T 'socIntro') 12 0.8 $null -Wrap) 10
    Show-SocialServer $l $server
    # (Whether the server answers: said calmly, the form stays; sign-in waits for the server.)
    if ($server.url -and -not $script:soc.fake) {
        Update-SocialMeta
        $old = Get-SocialTooOld
        if ($old) { Add-SocialPart $l (New-Text (T 'socServerOld' @($old)) 12 0.9 '#ffd166' -Wrap) 10 }
        elseif ($script:soc.meta -and -not $script:soc.meta.ok) { Add-SocialPart $l (New-Text (T 'socServerDown') 12 0.85 '#ffd166' -Wrap) 10 }
    }
    Add-SocialNote $l
    if (-not $server.url -and -not $script:soc.fake) { Show-SocialDirect $r; return }
    switch ($script:soc.screen) {
        'codes' { Show-SocialCodes $l $r; return }
        'recover' { Show-SocialRecover $l $r; return }
        'discord' { Show-SocialDiscordWait $l $r; return }
    }
    # Sign in (left) and new here (right).
    Add-SocialPart $l (New-SocialHead (T 'hSocSignIn') 4)
    Add-SocialPart $l (New-SocialLabel (T 'socLogin')) 2; Add-SocialPart $l (New-SocialField 'login') 6
    Add-SocialPart $l (New-SocialLabel (T 'socPassword')) 2; $pw = New-SocialField 'password' -Password; $pw.Add_KeyDown({ param($f, $e) if ($e.Key -eq 'Return') { Invoke-SocialSignIn } }); Add-SocialPart $l $pw 8
    Add-SocialPart $l (New-SocialSwitch (T 'socStay') (T 'socStayTag') $config.socialStay { param($f, $e) $config.socialStay = [bool]$f.IsChecked; Save-Config }) 8
    $row = New-SocialRow; [void]$row.Children.Add((New-SocialButton (T 'socSignIn') { Invoke-SocialSignIn } -Go)); Add-SocialPart $l $row 10
    $discord = Test-SocialDiscord
    if ($discord) {
        Add-SocialPart $l (New-Text (T 'socOr') 11.5 0.6) 6
        $row = New-SocialRow; [void]$row.Children.Add((New-SocialButton (T 'socDiscord') { Start-SocialDiscord })); Add-SocialPart $l $row 8
    }
    $forgot = New-SocialButton (T 'socForgot') { $script:soc.screen = 'recover'; $script:soc.note = $null; Show-Social }; $forgot.HorizontalAlignment = 'Left'; Add-SocialPart $l $forgot 0
    Add-SocialPart $r (New-SocialHead (T 'hSocNew'))
    Add-SocialPart $r (New-Text (T 'socNewText') 12 0.85 $null -Wrap) 10
    foreach ($f in @(@('newLogin', 'socLogin', $false), @('newName', 'socName', $false), @('newPassword', 'socPassword', $true), @('newPassword2', 'socPassword2', $true))) {
        Add-SocialPart $r (New-SocialLabel (T $f[1])) 2; Add-SocialPart $r (New-SocialField $f[0] -Password:$f[2]) 6
    }
    $row = New-SocialRow; [void]$row.Children.Add((New-SocialButton (T 'socCreate') { Invoke-SocialSignUp } -Go)); Add-SocialPart $r $row 12
    if ($discord) {
        $row = New-SocialRow; [void]$row.Children.Add((New-SocialButton (T 'socDiscordNew') { Start-SocialDiscord })); Add-SocialPart $r $row 4
        Add-SocialPart $r (New-Text (T 'socDiscordOnly') 11.5 0.6) 0
    }
}
function Invoke-SocialSignIn {
    $f = $script:soc.form
    if (-not "$($f.login)" -or -not "$($f.password)") { return }
    Set-SocialNote (T 'socWorking') '#a89cae'; Show-Social
    Start-SocialCall 'POST' '/auth/login' @{ login_id = "$($f.login)".Trim(); password = "$($f.password)"; device_label = (Get-SocialDevice) } {
        param($r)
        if ($r.status -eq 200) { $script:soc.form.password = ''; $script:soc.note = $null; Set-SocialTokens $r.json } else { Set-SocialNote (Get-SocialErrorText $r) '#ff7a8a' }
        Show-Social
    } -NoAuth
}
function Invoke-SocialSignUp {
    $f = $script:soc.form
    $why = Test-SocialLogin "$($f.newLogin)"; if (-not $why) { $why = Test-SocialName "$($f.newName)" }; if (-not $why) { $why = Test-SocialPassword "$($f.newPassword)" }
    if (-not $why -and "$($f.newPassword)" -cne "$($f.newPassword2)") { $why = 'socBadPassword2' }
    if ($why) { Set-SocialNote (T $why); Show-Social; return }
    Set-SocialNote (T 'socPow') '#a89cae'; Show-Social
    Start-SocialJob 'param($a) Invoke-SocialRegister $a.base $a.login $a.password $a.name $a.device' @{ base = $script:soc.base; login = "$($f.newLogin)".Trim(); password = "$($f.newPassword)"; name = "$($f.newName)".Trim(); device = (Get-SocialDevice) } {
        param($r)
        if ($r.status -eq 201) { $script:soc.codes = $r.json; $script:soc.screen = 'codes'; $script:soc.note = $null; $script:soc.form.newPassword = ''; $script:soc.form.newPassword2 = '' } else { Set-SocialNote (Get-SocialErrorText $r) '#ff7a8a' }
        Show-Social
    }
}
function Show-SocialCodes($l, $r) {
    $c = $script:soc.codes
    Add-SocialPart $l (New-SocialHead (T 'hSocCodes') 4)
    Add-SocialPart $l (New-Text $(if ($c.recovery_codes_optional) { T 'socCodesOptional' } else { T 'socCodesText' }) 12.5 0.9 $null -Wrap) 10
    $grid = New-Object Windows.Controls.Primitives.UniformGrid; $grid.Columns = 2
    $i = 0
    foreach ($code in @($c.recovery_codes)) { $i++; $t = New-Text ('{0,2}.  {1}' -f $i, $code) 15 1 '#ffd166'; $t.FontFamily = 'Consolas'; $t.Margin = New-Object Windows.Thickness 0, 3, 0, 3; [void]$grid.Children.Add($t) }
    $card = New-SocialCard; $card.Child = $grid; Add-SocialPart $l $card 10
    $row = New-SocialRow
    $all = (@($c.recovery_codes) | ForEach-Object -Begin { $n = 0 } -Process { $n++; "$n. $_" }) -join "`r`n"
    [void]$row.Children.Add((New-SocialButton (T 'socCodesCopy') { try { [Windows.Clipboard]::SetText($this.Tag) ; Set-SocialNote (T 'socCodesCopied') '#7ee0a0' } catch { }; Show-Social } -tag $all))
    [void]$row.Children.Add((New-SocialButton (T 'socCodesSave') {
                $d = New-Object Microsoft.Win32.SaveFileDialog; $d.FileName = 'palmline-recovery-codes.txt'; $d.Filter = 'Text|*.txt'
                if ($d.ShowDialog()) { [IO.File]::WriteAllText($d.FileName, $this.Tag + "`r`n"); Set-SocialNote (T 'socCodesSaved' @($d.FileName)) '#7ee0a0'; Show-Social }
            } -tag $all))
    [void]$row.Children.Add((New-SocialButton (T 'socCodesPrint') {
                try { $doc = New-Object Windows.Documents.FlowDocument (New-Object Windows.Documents.Paragraph (New-Object Windows.Documents.Run $this.Tag)); $doc.FontFamily = 'Consolas'; $p = New-Object Windows.Controls.PrintDialog; if ($p.ShowDialog()) { $p.PrintDocument(([Windows.Documents.IDocumentPaginatorSource]$doc).DocumentPaginator, 'Recovery codes') } } catch { }
            } -tag $all))
    Add-SocialPart $l $row 10
    if ($c.recovery_codes_optional) { $row = New-SocialRow; [void]$row.Children.Add((New-SocialButton (T 'socCodesDone') { $script:soc.codes = $null; $script:soc.screen = 'in'; Show-Social } -Go)); Add-SocialPart $r $row 0; return }
    Add-SocialPart $r (New-SocialHead (T 'hSocSignIn'))
    Add-SocialPart $r (New-Text (T 'socCodesType' @($c.confirm_number)) 13 0.95 $null -Wrap) 6
    $box = New-SocialField 'confirmCode'; $box.FontFamily = 'Consolas'; $box.FontSize = 15; Add-SocialPart $r $box 10
    $row = New-SocialRow
    [void]$row.Children.Add((New-SocialButton (T 'socCodesConfirm') {
                $c = $script:soc.codes
                Start-SocialCall 'POST' '/auth/register/confirm' @{ confirm_token = "$($c.confirm_token)"; code_index = [int]$c.confirm_index; code = "$($script:soc.form.confirmCode)".Trim() } {
                    param($r)
                    if ($r.status -eq 200) { $script:soc.codes = $null; $script:soc.form.confirmCode = ''; $script:soc.note = $null; Set-SocialTokens $r.json } else { Set-SocialNote (Get-SocialErrorText $r) '#ff7a8a' }
                    Show-Social
                } -NoAuth
            } -Go))
    Add-SocialPart $r $row 0
}
function Show-SocialRecover($l, $r) {
    Add-SocialPart $l (New-SocialHead (T 'hSocRecover') 4)
    Add-SocialPart $l (New-Text (T 'socRecoverText') 12 0.8 $null -Wrap) 8
    foreach ($f in @(@('recLogin', 'socLogin', $false), @('recCode', 'socCode', $false), @('recPassword', 'socNewPassword', $true), @('recPassword2', 'socPassword2', $true))) { Add-SocialPart $l (New-SocialLabel (T $f[1])) 2; Add-SocialPart $l (New-SocialField $f[0] -Password:$f[2]) 6 }
    $row = New-SocialRow
    [void]$row.Children.Add((New-SocialButton (T 'socRecover') {
                $f = $script:soc.form
                $why = Test-SocialPassword "$($f.recPassword)"; if (-not $why -and "$($f.recPassword)" -cne "$($f.recPassword2)") { $why = 'socBadPassword2' }
                if ($why) { Set-SocialNote (T $why); Show-Social; return }
                Start-SocialCall 'POST' '/auth/recover' @{ login_id = "$($f.recLogin)".Trim(); recovery_code = "$($f.recCode)".Trim(); new_password = "$($f.recPassword)"; device_label = (Get-SocialDevice) } {
                    param($r)
                    if ($r.status -eq 200) { foreach ($k in 'recCode', 'recPassword', 'recPassword2') { $script:soc.form[$k] = '' }; $script:soc.note = $null; Set-SocialTokens $r.json } else { Set-SocialNote (Get-SocialErrorText $r) '#ff7a8a' }
                    Show-Social
                } -NoAuth
            } -Go))
    [void]$row.Children.Add((New-SocialButton (T 'socBack') { $script:soc.screen = 'signin'; $script:soc.note = $null; Show-Social }))
    Add-SocialPart $l $row 0
    Show-SocialDirect $r
}
# Discord: begin, show the code, open the browser only on the click, poll until it is decided.
function Start-SocialDiscord {
    Start-SocialCall 'POST' '/auth/discord/begin' @{ device_label = (Get-SocialDevice) } {
        param($r)
        if ($r.status -ne 200) { Set-SocialNote (Get-SocialErrorText $r) '#ff7a8a'; Show-Social; return }
        $script:soc.discord = @{ begin = $r.json; state = 'waiting' }; $script:soc.screen = 'discord'; $script:soc.note = $null
        Step-SocialDiscordPoll
        Show-Social
    } -NoAuth
}
function Step-SocialDiscordPoll {
    $d = $script:soc.discord
    if (-not $d -or $script:soc.screen -ne 'discord' -or $d.state -ne 'waiting') { return }
    $t = New-Object Windows.Threading.DispatcherTimer; $t.Interval = [TimeSpan]::FromSeconds([math]::Max(2, [int]$d.begin.poll_every))
    $t.Add_Tick({
            param($s) $s.Stop()
            $d = $script:soc.discord; if (-not $d -or $script:soc.screen -ne 'discord') { return }
            Start-SocialCall 'POST' '/auth/discord/poll' @{ pending_id = "$($d.begin.pending_id)"; poll_secret = "$($d.begin.poll_secret)" } {
                param($r)
                $d = $script:soc.discord; if (-not $d) { return }
                if ($r.status -eq 200 -and $r.json.access_token) { $script:soc.discord = $null; Set-SocialTokens $r.json; Show-Social; return }
                if ($r.status -eq 200 -and "$($r.json.state)" -eq 'needs_name') { $d.state = 'name'; $d.signup = "$($r.json.signup_token)"; Show-Social; return }
                if ($r.status -eq 200 -and "$($r.json.state)" -eq 'failed') { $script:soc.discord = $null; $script:soc.screen = 'signin'; Set-SocialNote (T 'socDiscordFailed' @("$($r.json.reason)")) '#ff7a8a'; Show-Social; return }
                if ($r.status -eq 404) { $script:soc.discord = $null; $script:soc.screen = 'signin'; Set-SocialNote (T 'socDiscordFailed' @((Get-SocialErrorText $r))) '#ff7a8a'; Show-Social; return }
                Step-SocialDiscordPoll
            } -NoAuth
        })
    $t.Start()
}
function Show-SocialDiscordWait($l, $r) {
    $d = $script:soc.discord
    Add-SocialPart $l (New-SocialHead (T 'hSocDiscord') 4)
    $code = New-Text (T 'socDiscordCode' @("$($d.begin.confirm_code)")) 22 1 '#ffd166' -Bold; Add-SocialPart $l $code 6
    Add-SocialPart $l (New-Text (T 'socDiscordCheck') 12 0.85 $null -Wrap) 10
    if ($d.state -eq 'name') {
        Add-SocialPart $l (New-Text (T 'socDiscordName') 12.5 0.95 $null -Wrap) 4
        Add-SocialPart $l (New-SocialField 'discordName') 8
        $row = New-SocialRow
        [void]$row.Children.Add((New-SocialButton (T 'socDiscordFinish') {
                    $why = Test-SocialName "$($script:soc.form.discordName)"; if ($why) { Set-SocialNote (T $why); Show-Social; return }
                    Start-SocialCall 'POST' '/auth/discord/finish' @{ signup_token = $script:soc.discord.signup; display_name = "$($script:soc.form.discordName)".Trim() } {
                        param($r)
                        if ($r.status -eq 200) { $script:soc.discord = $null; $script:soc.codes = $r.json; Set-SocialTokens $r.json; $script:soc.screen = 'codes' } else { Set-SocialNote (Get-SocialErrorText $r) '#ff7a8a' }
                        Show-Social
                    } -NoAuth
                } -Go))
        Add-SocialPart $l $row 0
        return
    }
    $row = New-SocialRow
    [void]$row.Children.Add((New-SocialButton (T 'socDiscordOpen') { try { Start-Process -FilePath "$($script:soc.discord.begin.browser_url)" } catch { } } -Go))
    [void]$row.Children.Add((New-SocialButton (T 'socCancel') { $script:soc.discord = $null; $script:soc.screen = 'signin'; Show-Social }))
    Add-SocialPart $l $row 8
    Add-SocialPart $l (New-Text (T 'socDiscordWait') 12 0.7) 0
}

function Show-SocialProfile($l, $r) {
    $me = $script:soc.me
    if (-not $me) { Add-SocialPart $l (New-Text (T 'socLoading') 12 0.7); return }
    $head = New-Object Windows.Controls.DockPanel
    [void]$head.Children.Add((New-SocialAvatar $me 56))
    $info = New-Object Windows.Controls.StackPanel
    $nm = New-SocialRow; $n = New-Text "$($me.name)" 20 1 $null -Bold; $n.Margin = New-Object Windows.Thickness 0, 0, 12, 0; [void]$nm.Children.Add($n)
    $id = New-Text "$($me.id)" 12 0.7 '#ffd166'; $id.FontFamily = 'Consolas'; $id.VerticalAlignment = 'Center'; $id.Margin = New-Object Windows.Thickness 0, 0, 8, 0; [void]$nm.Children.Add($id)
    [void]$nm.Children.Add((New-SocialButton (T 'socCopyId') { try { [Windows.Clipboard]::SetText("$($this.Tag)") } catch { } } -tag "$($me.id)"))
    [void]$info.Children.Add($nm)
    $bits = @((T 'socLevel' @($me.level)), (T 'socPlay' @([math]::Round([double]$me.stats.mp_play_seconds / 3600, 1))), (T 'socSessionsN' @([int]$me.stats.sessions_joined + [int]$me.stats.sessions_hosted)))
    if ($me.active_crew) { $bits += T 'socCrewOf' @($me.active_crew.tag, $me.active_crew.name) }
    [void]$info.Children.Add((New-Text ($bits -join '  ·  ') 12.5 0.85))
    [void]$head.Children.Add($info)
    Add-SocialPart $l $head 12
    Add-SocialNote $l
    # Appearance
    Add-SocialPart $l (New-SocialHead (T 'hSocLook') 6)
    Add-SocialPart $l (New-SocialLabel (T 'socAvatar')) 4
    $wrap = New-Object Windows.Controls.WrapPanel
    for ($i = 0; $i -lt 24; $i++) {
        $b = New-Object Windows.Controls.Button; $b.Style = $window.FindResource('Quiet'); $b.Padding = New-Object Windows.Thickness 2; $b.Margin = New-Object Windows.Thickness 0, 0, 4, 4; $b.Tag = "p:$i"
        $av = New-SocialAvatar @{ avatar = "p:$i"; name = "$($me.name)" } 26; $av.Margin = New-Object Windows.Thickness 0
        if ("$($me.avatar)" -eq "p:$i") { $b.BorderBrush = Get-Brush '#fd8ab4'; $b.BorderThickness = 2 }
        $b.Content = $av; $b.ToolTip = "$i"
        $b.Add_Click({ param($f, $e) Invoke-SocialAction 'PATCH' '/me' @{ avatar = "$($f.Tag)" } 'me' -Quiet })
        [void]$wrap.Children.Add($b)
    }
    Add-SocialPart $l $wrap 4
    if ($me.logins.discord) { $row = New-SocialRow; [void]$row.Children.Add((New-SocialButton (T 'socUseDiscord') { Invoke-SocialAction 'PATCH' '/me' @{ avatar = 'discord' } 'me' -Quiet })); Add-SocialPart $l $row 8 }
    $line = New-Object Windows.Controls.DockPanel
    $go = New-SocialButton (T 'socRename') { Invoke-SocialAction 'PATCH' '/me' @{ display_name = "$($script:soc.form.rename)".Trim() } 'me' }; $go.Margin = New-Object Windows.Thickness 8, 0, 0, 0; [Windows.Controls.DockPanel]::SetDock($go, 'Right'); [void]$line.Children.Add($go)
    if (-not $script:soc.form.Contains('rename')) { $script:soc.form.rename = "$($me.name)" }
    [void]$line.Children.Add((New-SocialField 'rename'))
    Add-SocialPart $l $line 2
    Add-SocialPart $l (New-Text (T 'socRenameWhen') 11 0.6) 10
    # Privacy
    Add-SocialPart $l (New-SocialHead (T 'hSocPrivacy') 6)
    foreach ($p in @(@('profile', 'socPrivProfile', @('everyone', 'friends', 'nobody')), @('online', 'socPrivOnline', @('friends', 'nobody')), @('friend_requests', 'socPrivRequests', @('everyone', 'nobody')), @('invites', 'socPrivInvites', @('friends', 'nobody')))) {
        $row = New-SocialRow; $t = New-Text (T $p[1]) 12 0.85; $t.Width = 200; $t.VerticalAlignment = 'Center'; [void]$row.Children.Add($t)
        foreach ($v in $p[2]) {
            $chip = New-Object Windows.Controls.RadioButton; $chip.Style = $window.FindResource('Chip'); $chip.GroupName = "socPriv$($p[0])"; $chip.Content = T "socAud_$v"; $chip.Tag = @($p[0], $v); $chip.IsChecked = ("$($me.privacy.($p[0]))" -eq $v)
            $chip.Add_Click({ param($f, $e) Invoke-SocialAction 'PATCH' '/me' @{ privacy = @{ "$($f.Tag[0])" = "$($f.Tag[1])" } } 'me' -Quiet })
            [void]$row.Children.Add($chip)
        }
        Add-SocialPart $l $row 2
    }
    Add-SocialPart $l (New-SocialSwitch (T 'socPrivOffline') '' ([bool]$me.privacy.appear_offline) { param($f, $e) Invoke-SocialAction 'PATCH' '/me' @{ privacy = @{ appear_offline = [bool]$f.IsChecked } } 'me' -Quiet }) 4
    Add-SocialPart $l (New-SocialSwitch (T 'socPrivSearch') '' ([bool]$me.privacy.searchable) { param($f, $e) Invoke-SocialAction 'PATCH' '/me' @{ privacy = @{ searchable = [bool]$f.IsChecked } } 'me' -Quiet }) 10
    # Right: security, devices, achievements, sign out.
    Add-SocialPart $r (New-SocialHead (T 'hSocSecurity'))
    Add-SocialPart $r (New-Text $(if ($me.logins.password) { T 'socPwSet' } else { T 'socPwNone' }) 12 0.85) 2
    Add-SocialPart $r (New-Text $(if ($me.logins.discord) { T 'socDiscordLinked' } else { T 'socDiscordNone' }) 12 0.85) 2
    $row = New-SocialRow; $t = New-Text (T 'socCodesLeft' @($me.recovery_codes_left)) 12 0.85; $t.VerticalAlignment = 'Center'; $t.Margin = New-Object Windows.Thickness 0, 0, 10, 0; [void]$row.Children.Add($t)
    if ($me.logins.password) {
        [void]$row.Children.Add((New-SocialButton (T 'socCodesNew') {
                    Start-SocialCall 'POST' '/me/recovery-codes' @{ password = "$($script:soc.form.codesPassword)" } { param($r) if ($r.status -eq 200) { $script:soc.codes = @{ recovery_codes = $r.json.recovery_codes; recovery_codes_optional = $true }; $script:soc.screen = 'codes'; $script:soc.form.codesPassword = '' } else { Set-SocialNote (Get-SocialErrorText $r) '#ff7a8a' }; Show-Social }
                } -tip (T 'socPassword')))
        $pw = New-SocialField 'codesPassword' -Password (T 'socPassword'); $pw.Width = 150; [void]$row.Children.Add($pw)
    }
    Add-SocialPart $r $row 2
    if ([int]$me.recovery_codes_left -lt 3) { Add-SocialPart $r (New-Text (T 'socCodesLow') 11.5 1 '#ffd166') 4 }
    Add-SocialPart $r (New-SocialHead (T 'hSocDevices') 10)
    foreach ($d in @($script:soc.devices)) {
        if (-not $d) { continue }
        $txt = New-Object Windows.Controls.StackPanel
        [void]$txt.Children.Add((New-Text "$($d.label) $(if ($d.current) { T 'socDeviceThis' })" 12.5 1 $null -Bold))
        [void]$txt.Children.Add((New-Text "$($d.method) · $(Format-SocialWhen $d.last_used_at)" 11 0.65))
        $btn = if ($d.current) { $null } else { New-SocialButton (T 'socDeviceOut') { param($f, $e) Invoke-SocialAction 'DELETE' "/me/devices/$($f.Tag)" $null 'me' } -tag "$($d.id)" }
        Add-SocialPart $r (New-SocialLine $txt @($btn)) 4
    }
    Add-SocialPart $r (New-SocialHead (T 'hSocAch') 10)
    if (-not $me.sync.achievements) { Add-SocialPart $r (New-Text (T 'socAchOff') 11.5 0.7 $null -Wrap) 6 }
    elseif ($script:soc.ach) {
        foreach ($kind in @(@('story', 'socAchStory'), @('mp', 'socAchMp'))) {
            Add-SocialPart $r (New-Text (T $kind[1]) 12 0.9 '#fd8ab4' -Bold) 2
            $list = @($script:soc.ach.($kind[0]))
            if (-not $list.Count -or -not $list[0]) { Add-SocialPart $r (New-Text (T 'socAchNone') 11.5 0.6) 4; continue }
            foreach ($a in $list) { $p = if ($null -ne $a.percent) { $a.percent } else { [math]::Round([double]$a.progress * $(if ([double]$a.progress -le 1) { 100 } else { 1 })) }; Add-SocialPart $r (New-Text (T 'socAchRow' @($(if ($a.name) { $a.name } else { "#$($a.id)" }), $p, (Format-SocialWhen $a.unlocked_at))) 11.5 0.85) 1 }
        }
    }
    $row = New-SocialRow; [void]$row.Children.Add((New-SocialButton (T 'socSignOut') { Clear-SocialSignIn -Server; Show-Social }))
    # (The project's account page: devices, saves, export and deletion on the web; its own server only.)
    $web = Get-SocialWebPage '/account/'
    if ($web) { $b = New-SocialButton (T 'socAccountWeb') { try { Start-Process -FilePath "$($this.Tag)" } catch { } } -tag $web -tip $web; $b.Margin = New-Object Windows.Thickness 8, 0, 0, 0; [void]$row.Children.Add($b) }
    Add-SocialPart $r $row 0
    $row.Margin = New-Object Windows.Thickness 0, 14, 0, 0
}

function Show-SocialFriends($l, $r) {
    Add-SocialPart $l (New-SocialHead (T 'hSocAdd'))
    $line = New-Object Windows.Controls.DockPanel
    $send = New-SocialButton (T 'socAddSend') { $to = "$($script:soc.form.addFriend)".Trim(); if ($to) { Invoke-SocialAction 'POST' '/friends/requests' @{ to = $to } 'friends' } }; $send.Margin = New-Object Windows.Thickness 8, 0, 0, 0
    $find = New-SocialButton (T 'socSearch') {
        $q = "$($script:soc.form.addFriend)".Trim(); if ($q.Length -lt 3) { return }
        Start-SocialCall 'GET' "/players?name=$(Get-SocialQuery $q)" $null { param($r) if ($r.status -eq 200) { $script:soc.search = $r.json.players } else { Set-SocialNote (Get-SocialErrorText $r) '#ff7a8a' }; Show-Social }
    }; $find.Margin = New-Object Windows.Thickness 8, 0, 0, 0
    foreach ($b in $send, $find) { [Windows.Controls.DockPanel]::SetDock($b, 'Right'); [void]$line.Children.Add($b) }
    [void]$line.Children.Add((New-SocialField 'addFriend' -hint (T 'socAddHint')))
    Add-SocialPart $l $line 4
    Add-SocialPart $l (New-Text (T 'socAddHint') 11 0.55) 8
    foreach ($p in @($script:soc.search)) { if ($p) { $t = New-Object Windows.Controls.DockPanel; [void]$t.Children.Add((New-SocialAvatar $p 28)); [void]$t.Children.Add((New-Text "$($p.name)  ·  $($p.id)" 12.5 1)); Add-SocialPart $l (New-SocialLine $t @((New-SocialButton (T 'socAdd') { param($f, $e) Invoke-SocialAction 'POST' '/friends/requests' @{ to = "$($f.Tag)" } 'friends' } -tag "$($p.id)"))) 4 } }
    Add-SocialNote $l
    $fr = $script:soc.friends
    if (-not $fr) { Add-SocialPart $l (New-Text (T 'socLoading') 12 0.7); return }
    $inc = @($fr.incoming | Where-Object { $_ }); $out = @($fr.outgoing | Where-Object { $_ })
    if ($inc.Count -or $out.Count) {
        Add-SocialPart $l (New-SocialHead (T 'hSocRequests' @($inc.Count)) 8)
        foreach ($q in $inc) {
            $t = New-Object Windows.Controls.DockPanel; [void]$t.Children.Add((New-SocialAvatar $q.from 28)); [void]$t.Children.Add((New-Text "$($q.from.name)" 13 1 $null -Bold))
            Add-SocialPart $l (New-SocialLine $t @(
                    (New-SocialButton (T 'socAccept') { param($f, $e) Invoke-SocialAction 'POST' "/friends/requests/$($f.Tag)/accept" @{} 'friends' } -tag "$($q.id)"),
                    (New-SocialButton (T 'socDecline') { param($f, $e) Invoke-SocialAction 'POST' "/friends/requests/$($f.Tag)/decline" @{} 'friends' } -tag "$($q.id)"),
                    (New-SocialButton (T 'socBlock') { param($f, $e) Invoke-SocialAction 'PUT' "/blocks/$($f.Tag)" @{} 'friends' } -tag "$($q.from.id)"))) 4
        }
        foreach ($q in $out) { Add-SocialPart $l (New-SocialLine (New-Text (T 'socSentTo' @("$($q.to.name)")) 12 0.8) @((New-SocialButton (T 'socWithdraw') { param($f, $e) Invoke-SocialAction 'DELETE' "/friends/requests/$($f.Tag)" $null 'friends' } -tag "$($q.id)"))) 4 }
    }
    $friends = @($fr.friends | Where-Object { $_ })
    $on = @($friends | Where-Object { "$($_.presence.state)" -notin '', 'offline' }); $off = @($friends | Where-Object { "$($_.presence.state)" -in '', 'offline' })
    $own = $script:soc.own
    foreach ($grp in @(@('hSocOnline', $on, $r), @('hSocOffline', $off, $r))) {
        Add-SocialPart $grp[2] (New-SocialHead (T $grp[0] @($grp[1].Count)) 4)
        foreach ($f in $grp[1]) {
            $t = New-Object Windows.Controls.DockPanel; [void]$t.Children.Add((New-SocialDot $f.presence.state)); [void]$t.Children.Add((New-SocialAvatar $f 28))
            $s = New-Object Windows.Controls.StackPanel; [void]$s.Children.Add((New-Text "$($f.name)" 13 1 $null -Bold)); [void]$s.Children.Add((New-Text (Get-SocialStateText $f.presence) 11.5 0.7)); [void]$t.Children.Add($s)
            $btns = @()
            if ($f.presence.session -and $f.presence.session.id -and $f.presence.session.joinable) { $btns += New-SocialButton (T 'socJoin') { param($x, $e) Start-SocialJoin "$($x.Tag.id)" "$($x.Tag.name)" } -tag $f.presence.session }
            if ($own) { $btns += New-SocialButton (T 'socInvite') { param($x, $e) Invoke-SocialAction 'POST' "/sessions/$($script:soc.own.session_id)/invite" @{ to = "$($x.Tag)" } 'sessions' } -tag "$($f.id)" }
            $btns += New-SocialButton (T 'socRemove') { param($x, $e) Invoke-SocialAction 'DELETE' "/friends/$($x.Tag)" $null 'friends' } -tag "$($f.id)"
            $btns += New-SocialButton (T 'socBlock') { param($x, $e) Invoke-SocialAction 'PUT' "/blocks/$($x.Tag)" @{} 'friends' } -tag "$($f.id)"
            $btns += New-SocialButton (T 'socReport') { param($x, $e) Show-SocialReport $x.Tag 'profile' @{} } -tag $f
            Add-SocialPart $grp[2] (New-SocialLine $t $btns) 4
        }
    }
    if (-not $friends.Count) { Add-SocialPart $r (New-Text (T 'socNoFriends') 12 0.7) 6 }
    $bl = @($script:soc.blocks | Where-Object { $_ })
    if ($bl.Count) {
        Add-SocialPart $r (New-SocialHead (T 'hSocBlocks') 8)
        foreach ($b in $bl) { Add-SocialPart $r (New-SocialLine (New-Text "$($b.name)" 12.5 0.9) @((New-SocialButton (T 'socUnblock') { param($x, $e) Invoke-SocialAction 'DELETE' "/blocks/$($x.Tag)" $null 'friends' } -tag "$($b.id)"))) 4 }
    }
}

# Hosting and joining, with the game's build values.
function Start-SocialHost {
    $f = $script:soc.form
    $lobby = if ("$($f.lobby)") { "$($f.lobby)" } else { 'friends' }
    $max = if ("$($f.max)" -match '^\d+$') { [int]$f.max } else { 8 }
    $name = if ("$($f.sessionName)".Trim()) { "$($f.sessionName)".Trim() } else { "$($script:soc.account.name)" }
    Use-SocialBuild {
        param($b, $c)
        $body = @{ name = $c.name; lobby = $c.lobby; max_players = $c.max; mods_allowed = ([bool]$script:soc.form.mods -and $c.lobby -ne 'public'); palmline_version = $b.palmline_version; protocol_version = $b.protocol_version; game_build = $b.game_build }
        Start-SocialCall 'POST' '/sessions' $body {
            param($r, $c)
            if ($r.status -ne 201) { Set-SocialNote (Get-SocialErrorText $r) '#ff7a8a'; Show-Social; return }
            $script:soc.own = @{ session_id = "$($r.json.session_id)"; name = $c.name; lobby = $c.lobby; max = $c.max }
            Update-SocialData 'sessions'; Show-Social
            Start-SocialHub "$($r.json.bundle)" $c.name
        } $c
    } @{ name = $name; lobby = $lobby; max = $max }
}
function Start-SocialJoin([string]$session, [string]$name, [string]$invite = '') {
    Use-SocialBuild {
        param($b, $c)
        $path = if ($c.invite) { "/invites/$($c.invite)/accept" } else { "/sessions/$($c.session)/join" }
        Start-SocialCall 'POST' $path $b {
            param($r, $c)
            if ($r.status -ne 200) { Set-SocialNote (Get-SocialErrorText $r) '#ff7a8a'; Show-Social; return }
            Update-SocialData 'sessions'
            Start-SocialHub "$($r.json.bundle)" $c.name
        } $c
    } @{ session = $session; name = $name; invite = $invite }
}
function Show-SocialSessions($l, $r) {
    Add-SocialNote $l
    Add-SocialPart $l (New-SocialHead (T 'hSocInvites'))
    $invs = @($script:soc.invites | Where-Object { $_ })
    if (-not $invs.Count) { Add-SocialPart $l (New-Text (T 'socNoInvites') 12 0.65) 8 }
    foreach ($i in $invs) {
        $t = New-Object Windows.Controls.StackPanel; [void]$t.Children.Add((New-Text (T 'socInviteRow' @($i.from.name, $i.session.name, $i.session.players, $i.session.max)) 12.5 1 $null -Wrap)); [void]$t.Children.Add((New-Text "$(T "socLobby_$($i.session.lobby)") · $(Format-SocialWhen $i.expires_at)" 11 0.6))
        Add-SocialPart $l (New-SocialLine $t @(
                (New-SocialButton (T 'socJoin') { param($x, $e) Start-SocialJoin "$($x.Tag.session.id)" "$($x.Tag.session.name)" "$($x.Tag.id)" } -tag $i),
                (New-SocialButton (T 'socDecline') { param($x, $e) Invoke-SocialAction 'POST' "/invites/$($x.Tag)/decline" @{} 'sessions' } -tag "$($i.id)"))) 4
    }
    # Host
    Add-SocialPart $l (New-SocialHead (T 'hSocHost') 10)
    if (-not $script:soc.form.Contains('sessionName')) { $script:soc.form.sessionName = "$($script:soc.account.name)" }
    Add-SocialPart $l (New-SocialLabel (T 'socSessionName')) 2; Add-SocialPart $l (New-SocialField 'sessionName') 6
    Add-SocialPart $l (New-SocialLabel (T 'socWho')) 2
    $row = New-SocialRow; $lobby = if ("$($script:soc.form.lobby)") { "$($script:soc.form.lobby)" } else { 'friends' }
    foreach ($v in 'private', 'friends', 'crew', 'public') { $c = New-Object Windows.Controls.RadioButton; $c.Style = $window.FindResource('Chip'); $c.GroupName = 'socLobby'; $c.Content = T "socLobby_$v"; $c.Tag = $v; $c.IsChecked = ($lobby -eq $v); $c.Add_Click({ param($f, $e) $script:soc.form.lobby = "$($f.Tag)"; Show-Social }); [void]$row.Children.Add($c) }
    Add-SocialPart $l $row 4
    Add-SocialPart $l (New-SocialLabel (T 'socPlayers')) 2
    $row = New-SocialRow; $max = if ("$($script:soc.form.max)") { "$($script:soc.form.max)" } else { '8' }
    foreach ($v in 2, 4, 6, 8, 12, 16) { $c = New-Object Windows.Controls.RadioButton; $c.Style = $window.FindResource('Chip'); $c.GroupName = 'socMax'; $c.Content = "$v"; $c.Tag = "$v"; $c.IsChecked = ($max -eq "$v"); $c.Add_Click({ param($f, $e) $script:soc.form.max = "$($f.Tag)" }); [void]$row.Children.Add($c) }
    Add-SocialPart $l $row 4
    if ($lobby -ne 'public') { Add-SocialPart $l (New-SocialSwitch (T 'socMods') '' ([bool]$script:soc.form.mods) { param($f, $e) $script:soc.form.mods = [bool]$f.IsChecked }) 6 }
    $row = New-SocialRow; [void]$row.Children.Add((New-SocialButton (T 'socHostStart') { Start-SocialHost } -Go)); Add-SocialPart $l $row 4
    Add-SocialPart $l (New-Text (T 'socHostNote') 11.5 0.65 $null -Wrap) 8
    if (-not $script:victory -or -not $config.exe) { Add-SocialPart $l (New-Text (T 'socNoRuntime') 11.5 1 '#ffd166' -Wrap) 6 }
    # Own session
    $own = $script:soc.own
    if ($own) {
        Add-SocialPart $l (New-SocialHead (T 'hSocYours') 10)
        $live = $own.live
        $members = @($live.members | Where-Object { $_ })
        Add-SocialPart $l (New-Text (T 'socYoursRow' @($own.name, (T "socLobby_$($own.lobby)"), "$($members.Count)/$($own.max)")) 12.5 1) 4
        foreach ($m in $members) { if ("$($m.id)" -ne "$($script:soc.account.id)") { Add-SocialPart $l (New-SocialLine (New-Text "$($m.name)$(if ($m.in_session) { ' ●' })" 12 0.9) @((New-SocialButton (T 'socKick') { param($x, $e) Invoke-SocialAction 'POST' "/sessions/$($script:soc.own.session_id)/kick" @{ account = "$($x.Tag)" } 'sessions' } -tag "$($m.id)"))) 3 } }
        $row = New-SocialRow
        $combo = New-Object Windows.Controls.ComboBox; $combo.Style = $window.FindResource('Drop'); $combo.MinWidth = 200
        foreach ($f in @($script:soc.friends.friends | Where-Object { $_ })) { $it = New-Object Windows.Controls.ComboBoxItem; $it.Content = "$($f.name)"; $it.Tag = "$($f.id)"; [void]$combo.Items.Add($it) }
        [void]$row.Children.Add($combo)
        [void]$row.Children.Add((New-SocialButton (T 'socInviteFriend') { param($x, $e) if ($x.Tag.SelectedItem) { Invoke-SocialAction 'POST' "/sessions/$($script:soc.own.session_id)/invite" @{ to = "$($x.Tag.SelectedItem.Tag)" } 'sessions' } } -tag $combo))
        [void]$row.Children.Add((New-SocialButton (T 'socEnd') { Invoke-SocialAction 'DELETE' "/sessions/$($script:soc.own.session_id)" $null 'sessions'; $script:soc.own = $null }))
        Add-SocialPart $l $row 6
    }
    # Joinable
    Add-SocialPart $r (New-SocialHead (T 'hSocJoinable'))
    $j = @($script:soc.joinable | Where-Object { $_ })
    if (-not $j.Count) { Add-SocialPart $r (New-Text (T 'socNoJoinable') 12 0.65) 6 }
    foreach ($s in $j) {
        $t = New-Object Windows.Controls.StackPanel; [void]$t.Children.Add((New-Text (T 'socJoinRow' @($s.name, $s.host.name, $s.players, $s.max)) 12.5 1 $null -Bold))
        if ($null -ne $s.build_ok) { [void]$t.Children.Add((New-Text $(if ($s.build_ok) { T 'socBuildOk' } else { T 'socBuildNo' }) 11 0.7 $(if ($s.build_ok) { '#7ee0a0' } else { '#ff7a8a' }))) }
        $b = New-SocialButton (T 'socJoin') { param($x, $e) Start-SocialJoin "$($x.Tag.id)" "$($x.Tag.name)" "$($x.Tag.invite_id)" } -tag $s
        if ($s.build_ok -eq $false) { $b.IsEnabled = $false }
        Add-SocialPart $r (New-SocialLine $t @($b)) 4
    }
    Add-SocialPart $r (New-Text (T 'socNoIp') 11.5 0.6 $null -Wrap) 12
    Show-SocialDirect $r
}
# The direct session (LAN/VPN): the host's IP address is seen by all; a tick first.
function Show-SocialDirect($r) {
    $d = $script:socDirect
    Add-SocialPart $r (New-SocialHead (T 'hSocDirect') 8)
    Add-SocialPart $r (New-Text (T 'socDirectWarn') 12 1 '#ffd166' -Wrap) 6
    $row = New-SocialRow
    foreach ($v in 'join', 'host') { $c = New-Object Windows.Controls.RadioButton; $c.Style = $window.FindResource('Chip'); $c.GroupName = 'socDirect'; $c.Content = T $(if ($v -eq 'host') { 'socDirectHost' } else { 'socDirectJoin' }); $c.Tag = $v; $c.IsChecked = ($d.mode -eq $v); $c.Add_Click({ param($f, $e) $script:socDirect.mode = "$($f.Tag)"; Show-Social }); [void]$row.Children.Add($c) }
    Add-SocialPart $r $row 4
    $field = { param($key, $label) Add-SocialPart $r (New-SocialLabel (T $label)) 2; $b = New-SocialBox "$($script:socDirect[$key])"; $b.Tag = $key; $b.Add_TextChanged({ param($f, $e) $script:socDirect["$($f.Tag)"] = $f.Text }); Add-SocialPart $r $b 4 }
    if ($d.mode -eq 'host') { & $field 'port' 'socDirectPort' } else { & $field 'addr' 'socDirectAddr' }
    & $field 'pw' 'socDirectPw'; & $field 'name' 'socDirectName'
    $ok = New-Object Windows.Controls.CheckBox; $ok.Content = T 'socDirectOk'; $ok.Foreground = Get-Brush '#f5eef7'; $ok.IsChecked = $d.ok; $ok.Margin = New-Object Windows.Thickness 0, 4, 0, 6
    $start = New-SocialButton (T 'socDirectStart') { Start-SocialDirect }
    $start.IsEnabled = [bool]$d.ok
    $ok.Tag = $start; $ok.Add_Click({ param($f, $e) $script:socDirect.ok = [bool]$f.IsChecked; $f.Tag.IsEnabled = $script:socDirect.ok })
    Add-SocialPart $r $ok 4
    $row = New-SocialRow; [void]$row.Children.Add($start); Add-SocialPart $r $row 4
    Add-SocialPart $r (New-Text (T 'socDirectNote') 11 0.55 $null -Wrap) 0
}
function Get-SocialDirectSwitches {
    $d = $script:socDirect; $k = Get-SocialKin; $out = [ordered]@{}
    if ($d.mode -eq 'host') { $p = "$($d.port)".Trim(); $out["$($k)_MP"] = if ($p -match '^\d{1,5}$' -and [int]$p -ne 27650 -and [int]$p -gt 0 -and [int]$p -lt 65536) { "host:$p" } else { 'host' } }
    else { $a = "$($d.addr)".Trim(); if ($a -notmatch '^[A-Za-z0-9.:\[\]-]{1,253}$') { return $null }; $out["$($k)_MP"] = "join:$a" }
    if ("$($d.pw)".Trim()) { $out["$($k)_MP_PASSWORD"] = "$($d.pw)".Trim() }
    if ("$($d.name)".Trim()) { $out["$($k)_MP_NAME"] = "$($d.name)".Trim() }
    $out
}
function Start-SocialDirect {
    if (-not $script:socDirect.ok) { return }
    $sw = Get-SocialDirectSwitches; if (-not $sw) { Set-SocialNote (T 'socDirectAddr'); Show-Social; return }
    if (Test-Running) { Say (T 'running'); return }
    $script:soc.mpStart = @{ env = $sw; at = (Get-SocialNow) }
    Start-Title
    if (-not $script:session -and -not $script:startAfterDll) { $script:soc.mpStart = $null }
}

function Show-SocialCrews($l, $r) {
    Add-SocialNote $l
    $cs = $script:soc.crews
    Add-SocialPart $l (New-SocialHead (T 'hSocMyCrews'))
    $mine = @($cs.crews | Where-Object { $_ })
    if (-not $mine.Count) { Add-SocialPart $l (New-Text (T 'socNoCrews') 12 0.65) 6 }
    $row = New-Object Windows.Controls.WrapPanel
    foreach ($c in $mine) {
        $b = New-Object Windows.Controls.RadioButton; $b.Style = $window.FindResource('Chip'); $b.GroupName = 'socCrew'; $b.Tag = "$($c.id)"; $b.IsChecked = ("$($c.id)" -eq $script:soc.crewId)
        $b.Content = "[$($c.tag)] $($c.name)$(if ($c.active) { " ★" })"
        $b.Add_Click({ param($f, $e) $script:soc.crewId = "$($f.Tag)"; $script:soc.crew = $null; $script:soc.messages = $null; Update-SocialData 'crew'; Show-Social })
        [void]$row.Children.Add($b)
    }
    Add-SocialPart $l $row 6
    foreach ($i in @($cs.invites | Where-Object { $_ })) {
        Add-SocialPart $l (New-SocialLine (New-Text (T 'socCrewInvite' @($i.by.name, $i.crew.tag, $i.crew.name)) 12 0.95 $null -Wrap) @(
                (New-SocialButton (T 'socAccept') { param($x, $e) Invoke-SocialAction 'POST' "/crews/invites/$($x.Tag)/accept" @{} 'crews,me' } -tag "$($i.id)"),
                (New-SocialButton (T 'socDecline') { param($x, $e) Invoke-SocialAction 'POST' "/crews/invites/$($x.Tag)/decline" @{} 'crews' } -tag "$($i.id)"))) 4
    }
    $crew = $script:soc.crew
    if ($crew -and "$($crew.id)" -eq $script:soc.crewId) {
        $head = New-Object Windows.Controls.DockPanel; $head.Margin = New-Object Windows.Thickness 0, 8, 0, 0
        [void]$head.Children.Add((New-SocialEmblem $crew.emblem 72))
        $info = New-Object Windows.Controls.StackPanel; $info.Margin = New-Object Windows.Thickness 14, 0, 0, 0
        [void]$info.Children.Add((New-Text "$($crew.name)  [$($crew.tag)]" 17 1 $null -Bold))
        [void]$info.Children.Add((New-Text "`"$($crew.motto)`"  ·  $($crew.member_count)  ·  $(T "socJoin_$($crew.join_mode)")" 12 0.75 $null -Wrap))
        $acts = New-SocialRow
        $mc = @($mine | Where-Object { "$($_.id)" -eq $script:soc.crewId }) | Select-Object -First 1
        if ($mc -and -not $mc.active) { [void]$acts.Children.Add((New-SocialButton (T 'socMakeActive') { Invoke-SocialAction 'PUT' '/me/active-crew' @{ crew = $script:soc.crewId } 'crews,me' })) }
        [void]$acts.Children.Add((New-SocialButton (T 'socLeave') { Invoke-SocialAction 'DELETE' "/crews/$($script:soc.crewId)/members/$($script:soc.account.id)" $null 'crews,me' }))
        [void]$acts.Children.Add((New-SocialButton (T 'socReport') { Show-SocialReport @{ id = ''; name = "$($script:soc.crew.name)" } 'crew' @{ crew = $script:soc.crewId } }))
        $acts.Margin = New-Object Windows.Thickness 0, 6, 0, 0; [void]$info.Children.Add($acts)
        [void]$head.Children.Add($info)
        Add-SocialPart $l $head 8
        # Chat
        Add-SocialPart $l (New-SocialHead (T 'hSocChat') 6)
        $chat = New-Object Windows.Controls.StackPanel
        foreach ($m in @(@($script:soc.messages | Where-Object { $_ }) | Sort-Object { [long]$_.id })) {
            $t = New-Text "$($m.author.name): $(if ($m.deleted) { T 'socChatDeleted' } else { $m.body })" 12.5 $(if ($m.deleted) { 0.5 } else { 0.95 }) $null -Wrap
            $btns = @()
            if (-not $m.deleted -and ("$($m.author.id)" -eq "$($script:soc.account.id)" -or "$($crew.my_role)" -in 'leader', 'officer')) { $btns += New-SocialButton (T 'socDelete') { param($x, $e) Invoke-SocialAction 'DELETE' "/crews/$($script:soc.crewId)/messages/$($x.Tag)" $null 'chat' -Quiet } -tag "$($m.id)" }
            if (-not $m.deleted -and "$($m.author.id)" -ne "$($script:soc.account.id)") { $btns += New-SocialButton (T 'socReport') { param($x, $e) Show-SocialReport $x.Tag.author 'crew_chat' @{ crew_message_id = "$($x.Tag.id)"; crew = $script:soc.crewId } } -tag $m }
            $line = New-SocialLine $t $btns; $line.Padding = New-Object Windows.Thickness 10, 4, 6, 4; $line.Margin = New-Object Windows.Thickness 0, 0, 0, 3
            [void]$chat.Children.Add($line)
        }
        Add-SocialPart $l $chat 6
        $line = New-Object Windows.Controls.DockPanel
        $send = New-SocialButton (T 'socChatSend') { $b = "$($script:soc.form.chat)".Trim(); if ($b) { $script:soc.form.chat = ''; Invoke-SocialAction 'POST' "/crews/$($script:soc.crewId)/messages" @{ body = $b } 'chat' -Quiet } }
        $send.Margin = New-Object Windows.Thickness 8, 0, 0, 0; [Windows.Controls.DockPanel]::SetDock($send, 'Right'); [void]$line.Children.Add($send)
        $box = New-SocialField 'chat' -hint (T 'socChatHint'); $box.MaxLength = 500; $box.Add_KeyDown({ param($f, $e) if ($e.Key -eq 'Return') { $b = "$($script:soc.form.chat)".Trim(); if ($b) { $script:soc.form.chat = ''; Invoke-SocialAction 'POST' "/crews/$($script:soc.crewId)/messages" @{ body = $b } 'chat' -Quiet } } })
        [void]$line.Children.Add($box)
        Add-SocialPart $l $line 8
        # Members (right)
        $members = @($crew.members | Where-Object { $_ })
        Add-SocialPart $r (New-SocialHead (T 'hSocMembers' @($members.Count)))
        $lead = "$($crew.my_role)" -eq 'leader'; $off = "$($crew.my_role)" -in 'leader', 'officer'
        foreach ($m in $members) {
            $t = New-Object Windows.Controls.DockPanel
            [void]$t.Children.Add((New-SocialDot $(if ($m.presence) { $m.presence.state } else { 'offline' })))
            [void]$t.Children.Add((New-Text "$(switch ("$($m.role)") { 'leader' { '★ ' } 'officer' { '◆ ' } default { '' } })$($m.name)  ($(T "socRole_$($m.role)"))" 12.5 0.95))
            $btns = @()
            if ("$($m.id)" -ne "$($script:soc.account.id)") {
                if ($lead -and "$($m.role)" -eq 'member') { $btns += New-SocialButton (T 'socMakeOfficer') { param($x, $e) Invoke-SocialAction 'PUT' "/crews/$($script:soc.crewId)/members/$($x.Tag)" @{ role = 'officer' } 'crew' } -tag "$($m.id)" }
                if ($lead -and "$($m.role)" -eq 'officer') { $btns += New-SocialButton (T 'socMakeMember') { param($x, $e) Invoke-SocialAction 'PUT' "/crews/$($script:soc.crewId)/members/$($x.Tag)" @{ role = 'member' } 'crew' } -tag "$($m.id)" }
                if ($off -and "$($m.role)" -ne 'leader') { $btns += New-SocialButton (T 'socKick') { param($x, $e) Invoke-SocialAction 'DELETE' "/crews/$($script:soc.crewId)/members/$($x.Tag)" $null 'crew' } -tag "$($m.id)" }
            }
            Add-SocialPart $r (New-SocialLine $t $btns) 3
        }
        if ($off) {
            $line = New-Object Windows.Controls.DockPanel; $line.Margin = New-Object Windows.Thickness 0, 6, 0, 0
            $go = New-SocialButton (T 'socInvite') { $to = "$($script:soc.form.crewInvite)".Trim(); if ($to) { Invoke-SocialAction 'POST' "/crews/$($script:soc.crewId)/invites" @{ to = $to } 'crew' } }; $go.Margin = New-Object Windows.Thickness 8, 0, 0, 0
            [Windows.Controls.DockPanel]::SetDock($go, 'Right'); [void]$line.Children.Add($go); [void]$line.Children.Add((New-SocialField 'crewInvite' -hint (T 'socInviteById')))
            Add-SocialPart $r $line 2; Add-SocialPart $r (New-Text (T 'socInviteById') 11 0.55) 8
            foreach ($q in @($cs.requests | Where-Object { $_ -and "$($_.crew.id)" -eq $script:soc.crewId })) {
                Add-SocialPart $r (New-SocialLine (New-Text "$($q.by.name)" 12.5 0.95) @(
                        (New-SocialButton (T 'socAccept') { param($x, $e) Invoke-SocialAction 'POST' "/crews/invites/$($x.Tag)/accept" @{} 'crews' } -tag "$($q.id)"),
                        (New-SocialButton (T 'socDecline') { param($x, $e) Invoke-SocialAction 'POST' "/crews/invites/$($x.Tag)/decline" @{} 'crews' } -tag "$($q.id)"))) 3
            }
        }
        if ($lead) {
            Add-SocialPart $r (New-SocialHead (T 'socEmblem') 12)
            $locked = Get-SocialLookLocked $crew
            if ($locked) { Add-SocialPart $r (New-Text (T 'socLookLocked' @(Format-SocialWhen $locked)) 12 0.75 $null -Wrap) 6 }
            else {
                if (-not $script:socEmblem -or $script:socEmblem.crew -ne $script:soc.crewId) { $script:socEmblem = ConvertTo-SocialEmblem $crew.emblem; $script:socEmblem.crew = $script:soc.crewId }
                Show-SocialEmblemEditor $r
                $row = New-SocialRow; [void]$row.Children.Add((New-SocialButton (T 'socCrewSave') { Invoke-SocialAction 'PATCH' "/crews/$($script:soc.crewId)" @{ emblem = (Get-SocialEmblemJson $script:socEmblem) } 'crew' })); Add-SocialPart $r $row 6
            }
        }
    }
    # Create, and ask to join.
    $panel = if ($crew) { $r } else { $r }
    Add-SocialPart $panel (New-SocialHead (T 'hSocCreate') 14)
    foreach ($f in @(@('crewName', 'socCrewName'), @('crewTag', 'socCrewTag'), @('crewMotto', 'socCrewMotto'))) { Add-SocialPart $panel (New-SocialLabel (T $f[1])) 2; $b = New-SocialField $f[0]; if ($f[0] -eq 'crewTag') { $b.MaxLength = 4; $b.CharacterCasing = 'Upper'; $b.Add_TextChanged({ param($x, $e) if ($script:socEmblem -and -not $script:socEmblem.crew -and $script:socEmblem.text) { $script:socEmblem.text.value = $x.Text; Update-SocialEmblemPreview } }) }; Add-SocialPart $panel $b 6 }
    Add-SocialPart $panel (New-SocialLabel (T 'socJoinMode')) 2
    $row = New-SocialRow; $jm = if ("$($script:soc.form.joinMode)") { "$($script:soc.form.joinMode)" } else { 'invite' }
    foreach ($v in 'invite', 'request', 'open') { $c = New-Object Windows.Controls.RadioButton; $c.Style = $window.FindResource('Chip'); $c.GroupName = 'socJoinMode'; $c.Content = T "socJoin_$v"; $c.Tag = $v; $c.IsChecked = ($jm -eq $v); $c.Add_Click({ param($f, $e) $script:soc.form.joinMode = "$($f.Tag)" }); [void]$row.Children.Add($c) }
    Add-SocialPart $panel $row 6
    if (-not ($crew -and "$($crew.my_role)" -eq 'leader')) {
        if (-not $script:socEmblem -or $script:socEmblem.crew) { $script:socEmblem = New-SocialEmblemDefault "$($script:soc.form.crewTag)"; $script:socEmblem.crew = '' }
        Add-SocialPart $panel (New-SocialLabel (T 'socEmblem')) 2
        Show-SocialEmblemEditor $panel
    }
    $row = New-SocialRow
    [void]$row.Children.Add((New-SocialButton (T 'socCrewCreate') {
                $f = $script:soc.form
                $e = if ($script:socEmblem -and -not $script:socEmblem.crew) { Get-SocialEmblemJson $script:socEmblem } else { $null }
                $body = @{ name = "$($f.crewName)".Trim(); tag = "$($f.crewTag)".Trim().ToUpperInvariant(); motto = "$($f.crewMotto)".Trim(); join_mode = $(if ($f.joinMode) { "$($f.joinMode)" } else { 'invite' }) }
                if ($e) { if ($e.text) { $e.text.value = $body.tag }; $body.emblem = $e }
                Invoke-SocialAction 'POST' '/crews' $body 'crews,me'
            } -Go))
    Add-SocialPart $panel $row 10
    Add-SocialPart $panel (New-SocialLabel (T 'socCrewRequest')) 2
    $line = New-Object Windows.Controls.DockPanel
    $go = New-SocialButton (T 'socCrewRequestGo') { $id = "$($script:soc.form.crewAsk)".Trim(); if ($id) { Invoke-SocialAction 'POST' "/crews/$id/requests" @{} 'crews' } }; $go.Margin = New-Object Windows.Thickness 8, 0, 0, 0
    [Windows.Controls.DockPanel]::SetDock($go, 'Right'); [void]$line.Children.Add($go); [void]$line.Children.Add((New-SocialField 'crewAsk'))
    Add-SocialPart $panel $line 0
}
# The editor: background, up to 8 layers, the text; the preview follows each change.
function Update-SocialEmblemPreview { if ($script:socEmblemHost) { $script:socEmblemHost.Children.Clear(); [void]$script:socEmblemHost.Children.Add((New-SocialEmblem $script:socEmblem 120)) } }
function New-SocialColours($get, [scriptblock]$set) {
    $row = New-Object Windows.Controls.WrapPanel
    foreach ($c in $script:socPalette) {
        $b = New-Object Windows.Controls.Button; $b.Width = 18; $b.Height = 18; $b.Margin = New-Object Windows.Thickness 0, 0, 3, 3; $b.Background = Get-Brush $c; $b.Tag = $c; $b.Cursor = 'Hand'
        $b.BorderBrush = Get-Brush $(if ("$get" -eq $c) { '#fd8ab4' } else { '#3d2c48' }); $b.BorderThickness = $(if ("$get" -eq $c) { 2 } else { 1 })
        $b.Template = [Windows.Markup.XamlReader]::Parse('<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" TargetType="Button"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="4"/></ControlTemplate>')
        $b.Add_Click($set)
        [void]$row.Children.Add($b)
    }
    $row
}
function New-SocialSlider($label, $min, $max, $value, $layer, $key) {
    $p = New-Object Windows.Controls.DockPanel; $p.Margin = New-Object Windows.Thickness 0, 0, 0, 2
    $t = New-Text $label 11 0.7; $t.Width = 90; $t.VerticalAlignment = 'Center'; [void]$p.Children.Add($t)
    $s = New-Object Windows.Controls.Slider; $s.Minimum = $min; $s.Maximum = $max; $s.Value = $value; $s.IsSnapToTickEnabled = $true; $s.TickFrequency = 1; $s.Tag = @($layer, $key)
    $s.Add_ValueChanged({ param($f, $e) $f.Tag[0][$f.Tag[1]] = [int]$f.Value; Update-SocialEmblemPreview })
    [void]$p.Children.Add($s); $p
}
function Show-SocialEmblemEditor($panel) {
    $e = $script:socEmblem
    $wrap = New-Object Windows.Controls.DockPanel
    $script:socEmblemHost = New-Object Windows.Controls.Grid; $script:socEmblemHost.Margin = New-Object Windows.Thickness 0, 0, 14, 0; $script:socEmblemHost.VerticalAlignment = 'Top'
    [void]$wrap.Children.Add($script:socEmblemHost)
    $side = New-Object Windows.Controls.StackPanel
    [void]$side.Children.Add((New-SocialLabel (T 'socEmBackground')))
    $row = New-Object Windows.Controls.WrapPanel
    for ($i = 0; $i -lt 8; $i++) { $c = New-Object Windows.Controls.RadioButton; $c.Style = $window.FindResource('Chip'); $c.GroupName = 'socEmBg'; $c.Content = (New-SocialEmblem @{ v = 1; background = @{ shape = $i; color = '#9E9E9E' }; layers = @() } 18); $c.Tag = $i; $c.IsChecked = ([int]$e.background.shape -eq $i); $c.Add_Click({ param($f, $x) $script:socEmblem.background.shape = [int]$f.Tag; Update-SocialEmblemPreview }); [void]$row.Children.Add($c) }
    [void]$side.Children.Add($row)
    [void]$side.Children.Add((New-SocialColours $e.background.color { param($f, $x) $script:socEmblem.background.color = "$($f.Tag)"; Show-Social }))
    [void]$wrap.Children.Add($side)
    Add-SocialPart $panel $wrap 6
    Update-SocialEmblemPreview
    Add-SocialPart $panel (New-SocialLabel (T 'socEmLayers' @($e.layers.Count))) 2
    $n = 0
    foreach ($ly in @($e.layers)) {
        $box = New-SocialCard; $p = New-Object Windows.Controls.StackPanel
        $row = New-Object Windows.Controls.WrapPanel
        for ($i = 0; $i -lt 12; $i++) { $c = New-Object Windows.Controls.RadioButton; $c.Style = $window.FindResource('Chip'); $c.GroupName = "socEmL$n"; $c.Content = (New-SocialEmblem @{ v = 1; background = @{ shape = 1; color = '#281a35' }; layers = @(@{ shape = $i; color = '#FFFFFF'; x = 0; y = 0; scale = 200; rotation = 0; flip = $false }) } 18); $c.Tag = @($ly, $i); $c.IsChecked = ([int]$ly.shape -eq $i); $c.Add_Click({ param($f, $x) $f.Tag[0].shape = [int]$f.Tag[1]; Update-SocialEmblemPreview }); [void]$row.Children.Add($c) }
        [void]$p.Children.Add($row)
        [void]$p.Children.Add((New-SocialColours $ly.color ({ param($f, $x) $f.Parent.Tag.color = "$($f.Tag)"; Show-Social })))
        $p.Children[$p.Children.Count - 1].Tag = $ly
        foreach ($s in @(@('socEmX', -100, 100, 'x'), @('socEmY', -100, 100, 'y'), @('socEmScale', 10, 200, 'scale'), @('socEmRot', 0, 359, 'rotation'))) { [void]$p.Children.Add((New-SocialSlider (T $s[0]) $s[1] $s[2] ([int]$ly[$s[3]]) $ly $s[3])) }
        $bar = New-SocialRow
        $flip = New-Object Windows.Controls.CheckBox; $flip.Content = T 'socEmFlip'; $flip.Foreground = Get-Brush '#f5eef7'; $flip.IsChecked = [bool]$ly.flip; $flip.Tag = $ly; $flip.Margin = New-Object Windows.Thickness 0, 4, 12, 0; $flip.Add_Click({ param($f, $x) $f.Tag.flip = [bool]$f.IsChecked; Update-SocialEmblemPreview })
        [void]$bar.Children.Add($flip)
        [void]$bar.Children.Add((New-SocialButton (T 'socRemove') { param($f, $x) $script:socEmblem.layers.Remove($f.Tag); Show-Social } -tag $ly))
        [void]$p.Children.Add($bar)
        $box.Child = $p; Add-SocialPart $panel $box 4; $n++
    }
    if ($e.layers.Count -lt 8) { $row = New-SocialRow; [void]$row.Children.Add((New-SocialButton (T 'socEmAdd') { [void]$script:socEmblem.layers.Add(@{ shape = 4; color = '#FFB300'; x = 0; y = 0; scale = 80; rotation = 0; flip = $false }); Show-Social })); Add-SocialPart $panel $row 6 }
    Add-SocialPart $panel (New-SocialLabel (T 'socEmText')) 2
    if (-not $e.text) { $e.text = @{ value = ''; color = '#FFFFFF'; font = 0 } }
    $row = New-SocialRow
    $tb = New-SocialBox "$($e.text.value)"; $tb.MaxLength = 4; $tb.Width = 80; $tb.CharacterCasing = 'Upper'; $tb.Add_TextChanged({ param($f, $x) $script:socEmblem.text.value = ($f.Text -replace '[^A-Z0-9]', ''); Update-SocialEmblemPreview })
    [void]$row.Children.Add($tb)
    for ($i = 0; $i -lt 4; $i++) { $c = New-Object Windows.Controls.RadioButton; $c.Style = $window.FindResource('Chip'); $c.GroupName = 'socEmFont'; $c.Content = "$(T 'socEmFont') $($i + 1)"; $c.Tag = $i; $c.IsChecked = ([int]$e.text.font -eq $i); $c.Add_Click({ param($f, $x) $script:socEmblem.text.font = [int]$f.Tag; Update-SocialEmblemPreview }); [void]$row.Children.Add($c) }
    Add-SocialPart $panel $row 2
    Add-SocialPart $panel (New-SocialColours $e.text.color { param($f, $x) $script:socEmblem.text.color = "$($f.Tag)"; Show-Social }) 6
}

function Show-SocialSync($l, $r, $server) {
    $me = $script:soc.me
    Add-SocialPart $l (New-SocialHead (T 'hSocSync'))
    Add-SocialPart $l (New-Text (T 'socSyncText') 12 0.85 $null -Wrap) 10
    Add-SocialNote $l
    $flags = if ($me) { $me.sync } else { @{ settings = $false; saves = $false; achievements = $false } }
    foreach ($s in @(@('settings', 'socSyncSettings', 'socSyncSettingsTag'), @('saves', 'socSyncSaves', 'socSyncSavesTag'), @('achievements', 'socSyncAch', 'socSyncAchTag'))) {
        $sw = New-SocialSwitch (T $s[1]) (T $s[2]) ([bool]$flags.($s[0])) { param($f, $e) Invoke-SocialAction 'PUT' '/me/sync' @{ "$($f.Name)" = [bool]$f.IsChecked } 'me' -Quiet }
        $sw.Name = $s[0]; Add-SocialPart $l $sw 8
    }
    Add-SocialPart $l (New-SocialSwitch (T 'socSyncAuto') '' $config.socialSavesAuto { param($f, $e) $config.socialSavesAuto = [bool]$f.IsChecked; Save-Config }) 10
    $row = New-SocialRow
    $now = New-SocialButton (T 'socSyncNow') { if (Test-Running) { Say (T 'running'); return }; Set-SocialNote (T 'socSyncBusy') '#a89cae'; Show-Social; Start-SocialSync 'after' { Start-SocialSync 'before' $null } }
    $now.IsEnabled = -not $script:soc.syncBusy
    [void]$row.Children.Add($now); Add-SocialPart $l $row 6
    Add-SocialPart $l (New-Text $(if ($script:soc.lastSync) { T 'socSyncLast' @($script:soc.lastSync) } else { T 'socSyncNever' }) 11.5 0.65) 4
    if ($script:soc.quota) { Add-SocialPart $l (New-Text (T 'socSyncQuota' @([math]::Round([double]$script:soc.quota.used / 1MB, 1), [math]::Round([double]$script:soc.quota.quota / 1MB))) 11.5 0.65) 4 }
    Add-SocialPart $r (New-SocialHead (T 'hSocial'))
    Add-SocialPart $r (New-SocialSwitch (T 'socOn') (T 'socOnTag') (Test-SocialOn) { param($f, $e) Set-SocialOn ([bool]$f.IsChecked) }) 10
    Show-SocialServer $r $server
    Add-SocialPart $r (New-SocialSwitch (T 'socStay') (T 'socStayTag') $config.socialStay {
            param($f, $e) $config.socialStay = [bool]$f.IsChecked; Save-Config
            if (-not $config.socialStay) { Remove-Item -LiteralPath (Get-SocialTokenFile $script:soc.base) -ErrorAction SilentlyContinue } elseif ($script:soc.refresh) { try { [IO.File]::WriteAllBytes((Get-SocialTokenFile $script:soc.base), (Protect-SocialToken $script:soc.refresh)) } catch { } }
        }) 8
}

# ---- Shots and pokes: recorded answers with no network ----
function Get-SocialFakeAnswer($method, $path) {
    $f = $script:soc.fake; $p = ($path -split '\?')[0]
    $json = switch -Regex ($p) {
        '^/me$' { $f.me } '^/me/devices$' { $f.devices } '^/friends$' { $f.friends } '^/blocks$' { @{ blocks = @() } } '^/invites$' { $f.invites }
        '^/sessions/joinable$' { $f.joinable } '^/me/crews$' { $f.crews } '^/crews/[^/]+$' { $f.crew } '^/crews/[^/]+/messages$' { $f.messages }
        '^/sync/achievements$' { $f.achievements } '^/me/sync$' { $f.sync } '^/sync/saves$' { $f.saves }
        default { @{} }
    }
    @{ status = 200; json = $json; error = ''; message = '' }
}
# (For -Poke: the calls under way taken in until none is left, at most `$seconds`.)
function Wait-SocialJobs([int]$seconds = 30) {
    $until = (Get-SocialNow) + $seconds
    while ((Get-SocialNow) -lt $until -and ($script:socJobs.Count -or $script:soc.refreshing)) { Start-Sleep -Milliseconds 100; Step-SocialJobs }
}
function Use-SocialFake([string]$file) {
    $script:soc.fake = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
    $script:soc.access = 'fake'; $script:soc.account = @{ id = $script:soc.fake.me.id; name = $script:soc.fake.me.name }
    $script:soc.me = $script:soc.fake.me; $script:soc.screen = 'in'; $config.socialOn = $true
    if ($script:soc.fake.saves) { $script:soc.quota = @{ used = $script:soc.fake.saves.used_bytes; quota = $script:soc.fake.saves.quota_bytes } }
    Update-SocialData -All
    if ($script:soc.fake.own) { $script:soc.own = @{ session_id = '1'; name = "$($script:soc.fake.own.name)"; lobby = "$($script:soc.fake.own.lobby)"; max = $script:soc.fake.own.max_players; live = $script:soc.fake.own } }
    if ($script:soc.fake.me.sync.achievements) { Update-SocialData 'ach' }
}
function Invoke-SocialPoke($value) {
    $verb, $arg = "$value" -split ':', 2
    switch ($verb) {
        'fake' { Use-SocialFake ($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath("$arg")); Set-Tab 'social' }
        'server' { $script:soc.pokeServer = "$arg"; Show-Social }
        'tab' {
            if ($arg -eq 'off') { $config.socialOn = $false }
            elseif ($arg -in 'signin', 'signup', 'recover', 'discord') { if ($null -eq $config.socialOn -or -not $config.socialOn) { $config.socialOn = $true }; $script:soc.screen = $(if ($arg -eq 'signup') { 'signin' } else { $arg }); if ($arg -eq 'discord') { $script:soc.discord = @{ begin = @{ confirm_code = 'K7Q-2MX'; poll_every = 2 }; state = 'waiting' } } }
            else { $script:soc.sub = $arg }
            Set-Tab 'social'; Show-Social
        }
        'codes' {
            $config.socialOn = $true; $script:soc.screen = 'codes'
            $script:soc.codes = @{ recovery_codes = @('7KX2-9QMD-4H1P', 'B3TN-0VWE-8ZQA', 'M6RD-2XKF-5CJS', 'Q9HP-7AWB-1NTE', 'D4ZG-6YVM-3RKX', 'H8CJ-1TQS-9PWD', 'N2FV-5BKE-7XMA', 'T7WQ-3GDH-0JZN', 'X5MK-8RPA-2VCE', 'E1YS-4NJT-6HGB'); confirm_number = 4; confirm_index = 3; confirm_token = 'x' }
            Set-Tab 'social'; Show-Social
        }
        'emblem' { $script:soc.sub = 'crews'; Set-Tab 'social'; Show-Social }
        'ask' { if ($Shot) { Show-SocialAsk $ShotOut; exit 0 } else { Show-SocialAsk } }
        'conflict' { $null = Show-SocialConflict @{ title = 'Company Cars'; saved_at = 1797170000; progress = 70.29 } @{ title = 'Fishing Trip'; saved_at = '2026-12-13T18:40:00Z'; progress = 71.5; device = 'VIctory Launcher (Linux)' } $ShotOut; if ($Shot) { exit 0 } }
        'preview' { $null = Show-SocialPreview @((T 'socPreviewRow' @('radio', 'volume', '70', '40')), (T 'socPreviewRow' @('f1', 'hud_scale', '1.0', '0.9')), (T 'socPreviewRow' @('controls', 'move_up', 'W', 'Up'))) $ShotOut; if ($Shot) { exit 0 } }
        'report' { Show-SocialReport @{ id = 'P-0000-0000'; name = 'Leo_77' } 'profile' @{} $ShotOut; if ($Shot) { exit 0 } }
        'channel' { if ($script:socChannel) { "channel: \\.\pipe\$($script:socChannel.name)" } else { 'channel: none (not signed in)' } }
        # (The server's /v1/meta asked now and waited for; the tab as it shows it.)
        'meta' {
            $script:soc.base = "$((Get-SocialServer).url)"; Update-SocialMeta -Force; Wait-SocialJobs 15
            $m = $script:soc.meta
            if ($m -and $m.ok) { "meta: $($script:soc.base) api $($m.json.api_version), min_launcher $($m.json.min_launcher), discord $($m.json.discord_enabled), log_reports $($m.json.log_reports)" } else { "meta: $($script:soc.base) no answer $(if ($m) { $m.message })" }
            Show-Social
        }
        # (A kept sign-in taken up now, as at the window's start, and waited for with what it loads.)
        'resume' { Start-SocialResume; Wait-SocialJobs 30; "resume: $(if ($script:soc.access) { "signed in as $($script:soc.account.name)" } else { 'not signed in' })"; Show-Social }
        default { throw '-Poke: social is fake:<file>, tab:<name>, server:<url>, ask, codes, conflict, preview, report, emblem, channel, meta or resume' }
    }
}

# ---- The window: the timer, the start question, the end ----
$script:socTimer = New-Object Windows.Threading.DispatcherTimer
$script:socTimer.Interval = [TimeSpan]::FromMilliseconds(100)
$script:socTimer.Add_Tick({ try { Step-Social } catch { } })
if (-not ($Shot -or $PrintStart -or $PrintBuild -or $SelfUpdate)) {
    $script:socTimer.Start()
    $window.Add_ContentRendered({
            if ($script:soc.started) { return }
            $script:soc.started = $true
            if ($null -eq $config.socialOn -and -not $config.socialAskNever -and -not $Poke) { Show-SocialAsk } else { Start-SocialResume }
        })
    $window.Add_Activated({ try { if ($window.TaskbarItemInfo) { $window.TaskbarItemInfo.ProgressState = 'None' } } catch { } })
    $window.Add_Closed({ try { if ($script:socChannel) { Push-SocialNote $script:socChannel 'social_offline' (T 'socNote_social_offline') @{}; Start-Sleep -Milliseconds 100; Stop-SocialChannel $script:socChannel } } catch { } })
}
