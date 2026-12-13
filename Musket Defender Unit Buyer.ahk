#Requires AutoHotkey v2.0
#SingleInstance Force
; =====================================================================
;  Musket Defender - Unit Buyer  v1.17  (2026-12-13)
;  Free release. Made by Doneagle422. Use at your own risk (Roblox bans automation).
;
;  Buys soldiers of the rarities ticked in its window from the SOLDIERS
;  stall, waits for the 5-minute restock, and buys again. When cash runs
;  out it waits a minute and tries again, so it keeps going until you stop it. Works on any Windows PC with no setup:
;  built-in spots are scaled to each player's window size.
;
;  Safety: it only clicks the MARKET button and green $ buttons inside
;  the soldier list. It refuses any click near FASTER RESTOCK or above
;  the list. Anything unexpected = release keys and stop.
;  Keyboard, mouse and screen reading only.
; =====================================================================

; ============================ SETTINGS ===============================
DiscordUrl := "https://discord.gg/7PBnQnzqJp"   ; the Discord server (link in the window)
KeyStartStop := "F6"      ; start / stop       (only while Roblox is the active window)
KeySetup     := "F5"      ; setup start/cancel (only while Roblox is the active window)
KeyRecord    := "F7"      ; record a spot during setup
KeyBack      := "F4"      ; go back one setup step
KeyTest      := "F3"      ; test scan: shows what it would buy, never clicks
KeyQuit      := "F8"      ; quit the script, works in any window
KeyForward   := "sc011"   ; walk forward. Scan code = the W key spot (Z on AZERTY)
CamTurnKey   := "Right"   ; Roblox default: arrow keys turn the camera
KeyZoomOut   := "sc018"   ; Roblox default zoom out (the O key spot); frees a pointer locked by first person
CamTurnMs    := 375       ; one camera turn (~45 deg if Roblox turns 120 deg/s: unverified)

TickMs           := 100    ; one small step every 100 ms
HoldMs           := 60     ; click hold
SettleMs         := 80     ; pause after moving onto a button, before clicking
BuyHoverMs       := 120    ; same, for buy buttons
BuyHoldMs        := 100    ; how long a buy click is held down
BuyClickDX       := 97     ; buy clicks land this far right of the button's detection column (1920 px wide)
BuyGapMs         := 500    ; at least this long between two buy clicks
BuyAfterUpMs     := 150    ; stay on the button this long after releasing the click
BuyConfirmMs     := 3000   ; how long a buy may take to show on screen (game can lag)
ConfirmGapMs     := 100    ; a screen must look right twice, this far apart
TeleportWaitMs   := 1200   ; wait after clicking MARKET (then it also waits for the HUD)
WalkMaxMs        := 3000   ; longest walk toward the SOLDIERS stall
ScrollNotches    := 3      ; mouse-wheel notches per scroll step
ScrollSettleMs   := 250    ; wait after scrolling
RewindNotches    := 8      ; wheel-up notches per rewind step (stops once the list stops moving; the
                           ;   notches past the top zoom the camera in, so it then presses zoom-out as often)
MaxRewindSteps   := 10     ; rewind steps at most
MaxScrollSteps   := 30     ; scroll steps per pass (the end of the list is found by itself)
RescanEveryS     := 10     ; seconds between passes (the shop restocks every 5 min)
NoCashFails      := 3      ; this many buy clicks in a row that do nothing = out of cash: wait, then try again
BrokeWaitS       := 60     ; seconds to wait after running out of cash (waves earn more)
MaxClicksPerCard := 10     ; per pass; past this a card is skipped until the next pass
MaxRunMinutes    := 0      ; 0 = no time limit (keep going until stopped)
MaxOpenTries     := 8      ; MARKET + walk attempts before giving up
StateTimeoutMs   := 15000  ; any step (except waiting) taking longer = stop
PauseOnUserInput := true   ; touching the mouse or keyboard pauses it (only F6 stops it)
ResumeAfterMs    := 2000   ; carry on this long after you last touched them
UserMoveSlack    := 40     ; px the mouse may drift on its own before that counts as touching it
ColorMargin      := 20     ; added to the colour spread measured in setup
MinVariation     := 16
ButtonVariation  := 40     ; the green $ button has a gradient
PixelTolerance   := 24     ; for "did this area change" checks
TextBright       := 160    ; stock text is white on dark blue (#4D5169): brighter than this = text
StockChangeBits  := 6      ; this many fingerprint samples must flip to count as a buy
CommonMaxSat     := 0.22   ; picture this grey or greyer = Common
MinColorSat      := 0.35   ; picture this colourful or more = a coloured rarity
MinPictureBright := 0.40   ; darker than this = not a picture
TipKeepOutW      := 520    ; status tip sits in the screen's top-left corner;
TipKeepOutH      := 60     ;   setup refuses spots under it
IniFile := A_ScriptDir "\MusketDefender-UnitBuyer.ini"
LogFile := A_ScriptDir "\MusketDefender-UnitBuyer-log.txt"
; =====================================================================

CoordMode "Mouse", "Client"
CoordMode "Pixel", "Client"
CoordMode "ToolTip", "Screen"
SendMode "Input"
InstallKeybdHook
InstallMouseHook
DpiAware()
GameWin := "ahk_exe RobloxPlayerBeta.exe"   ; the Roblox app from roblox.com

UnsureSeen := Map(), LastUnsure := -20000
Rarities := ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"]
Want := Map()
Cal := Map()                 ; spots saved by setup
CalW := 0, CalH := 0, ButtonHalfH := 0, UsingPreset := false, ExpMX := 0, ExpMY := 0, LastWheel := 0, LastBuyClick := 0, TurnCount := 0, StableSnap := "", RewindSteps := 0, PausedAt := 0, PassStart := 0, NoMove := 0, LastTouch := 0, ClickHow := "", UseMouseEvent := false
Running := false, State := "idle", StateSince := A_TickCount, StartedAt := 0
Buys := 0, OpenTries := 0, ScanY := 0, ScrollSteps := 0, LastPass := 0, Broke := false
FailsInRow := 0, PendingY := 0, PendingSig := "", PendingRar := ""
LastSig := "", LastGreen := true, Snap := "", PreSnap := "", CardClicks := Map()
SetupActive := false, SetupStep := 0, StatusText := "", ConsoleBox := "", StartBtn := "", MainGui := "", StoppedAt := -10000
SetupSteps := [
    {name: "Park",       kind: "pos",     text: "Hover plain GROUND near the right edge of the screen,`nsomewhere the Soldiers window never covers."},
    {name: "Market",     kind: "color",   text: "Hover the YELLOW part of the MARKET button, beside the letters`n(bottom left, NOT the Store button)."},
    {name: "Header",     kind: "color",   text: "Open the SOLDIERS window, scrolled to the top.`nHover the red part of the SOLDIERS label (not the letters)."},
    {name: "Restock",    kind: "pos",     text: "Hover the green FASTER RESTOCK button.`n(The macro learns where it is so it NEVER clicks there.)"},
    {name: "ListTop",    kind: "line",    text: "Hover ON the thin gold line under the header (it marks the top of the list)."},
    {name: "ListBottom", kind: "pos",     text: "Hover just ABOVE the 'Odds per slot' line (bottom of the list)."},
    {name: "Button",     kind: "button",  text: "Hover a plain GREEN part of a $ price button, left of the white price`n(not SOLD OUT, not FASTER RESTOCK)."},
    {name: "Stock",      kind: "offset",  text: "Hover the MIDDLE of the 'X left' text above that same button (between the number and 'left')."},
    {name: "Picture",    kind: "picture", text: "Hover the plain coloured background of that soldier's picture,`nnear its LEFT edge, level with the green button."}
]

LoadSettings()
BuildGui()

HotIfWinActive GameWin
Hotkey KeyStartStop, (*) => ToggleRun(), "P5"
; Setup is hidden from players (v1.6: preset spots only). Developers: uncomment these three and set
; UsingPreset := !CalOK() in LoadSettings to use your own spots again.
; Hotkey KeySetup, (*) => ToggleSetup()
; Hotkey KeyRecord, (*) => RecordStep()
; Hotkey KeyBack, (*) => SetupBack()
Hotkey KeyTest, (*) => TestScan()
HotIfWinActive
Hotkey KeyQuit, (*) => ExitApp(), "P10 S"   ; quit: any window, top priority
Hotkey "~WheelUp", WheelSeen          ; the player's own scrolling (the macro's scrolls don't fire these)
Hotkey "~WheelDown", WheelSeen
WheelSeen(*) {
    global LastWheel := A_TickCount
}
OnExit ExitFn
Status("Ready" (UsingPreset ? "" : " (your own setup)")
    . ". Tick rarities, then press Start (or " KeyStartStop " in Roblox).")
ConsoleAdd("Loaded v1.17, ready (buying " WantedList() ")")

; ============================ RUNNING ================================
ToggleRun() {
    global Running, StartedAt, Buys, OpenTries, FailsInRow, Broke, PausedAt
    DpiAware()
    if Running
        return StopMacro("stop key")
    if SetupActive
        return Status("Finish or cancel setup first (" KeySetup ").")
    if UsingPreset
        FitPreset()
    if !CalOK()
        return Status("Spots not loaded. Restart the macro.")
    if !SizeOK(&w, &h)
        return Status("Roblox is " w "x" h " but your setup was done at " CalW "x" CalH ".`nPut the window back to that size.")
    if (WantedList() = "")
        return Status("Tick at least one rarity in the Unit Buyer window.")
    Running := true, StartedAt := A_TickCount
    Buys := 0, OpenTries := 0, FailsInRow := 0, Broke := false, PausedAt := 0
    ParkMouse()
    LogMsg("started, buying: " WantedList() ", window " CalW "x" CalH ", DPI " A_ScreenDPI)
    SetState("check")
    SetTimer Tick, TickMs
}

Tick() {
    global State, OpenTries, ScanY, ScrollSteps, LastPass, Buys, FailsInRow
    global PendingY, PendingSig, PendingRar, LastSig, LastGreen, Snap, PreSnap, Broke, LastBuyClick, TurnCount, UseMouseEvent, StableSnap, RewindSteps, PausedAt, LastTouch, LastUnsure, PassStart, NoMove, ExpMX, ExpMY, StateSince
    DpiAware()
    if !Running
        return
    if !WinActive(GameWin)
        return StopMacro("Roblox is not the active window")
    ; Touching the mouse or keyboard pauses it (only F6 stops it). It carries on once
    ; you have left them alone for ResumeAfterMs. A pause never clicks or scrolls.
    if (PauseOnUserInput && A_TickCount - StartedAt > 1500 && (why := UserTouched())) {
        if !PausedAt {
            PausedAt := A_TickCount
            Send "{" KeyForward " up}{" CamTurnKey " up}{" KeyZoomOut " up}"
            if (State = "walk")         ; W was let go: redo the walk from a clean look at the screen
                SetState("check")
            LogMsg("paused: you used the mouse or keyboard (" why "); it carries on when you stop")
            Status("Paused while you use the mouse or keyboard. F6 stops it.")
        }
        LastTouch := A_TickCount
        MouseGetPos &mx, &my
        ExpMX := mx, ExpMY := my        ; your pointer spot is the new normal
        return
    }
    if PausedAt {
        if (A_TickCount - LastTouch < ResumeAfterMs)
            return
        PausedAt := 0
        LogMsg("carrying on")
        if (State != "wait")            ; you may have scrolled or bought: start from a fresh look
            return SetState("check")
    }
    if (MaxRunMinutes > 0 && A_TickCount - StartedAt > MaxRunMinutes * 60000)
        return StopMacro("time limit reached")
    if !SizeOK(&w, &h)
        return StopMacro("Roblox window size changed. Keep it the same size while it runs, then press Start again.")
    if (State != "wait" && A_TickCount - StateSince > StateTimeoutMs)
        return StopMacro("stuck at step '" State "'" (UsingPreset ? ". If this keeps happening, send MusketDefender-UnitBuyer-log.txt to whoever gave you the macro." : ""))

    switch State {
    case "check":                       ; is the SOLDIERS window open?
        RewindSteps := 0                ; a fresh rewind (resets the scan) each time we get here
        SetState(WindowOpen() ? "rewind" : "open")

    case "open":                        ; click MARKET to teleport to the stalls
        if (OpenTries >= MaxOpenTries)
            return StopMacro("could not reach the SOLDIERS stall, even after turning the camera all the way round. Point the camera at the stall after MARKET, or check that MARKET is visible and nothing covers Roblox.")
        if !SpotConfirmed(Cal["Market"])
            return                      ; not visible: no clicking; the step timeout stops it
        OpenTries++
        if !SafeClick(Cal["Market"].x, Cal["Market"].y)
            return
        SetState("teleport")

    case "teleport":
        if (A_TickCount - StateSince < TeleportWaitMs)
            return
        if !SpotConfirmed(Cal["Market"])    ; HUD hidden: still loading, or another screen. Wait;
            return                          ;   the step timeout stops a lasting problem
        if (TurnCount && Running && WinActive(GameWin)) {   ; after the teleport, so a teleport can't undo it
            Send "{" CamTurnKey " down}"
            Sleep CamTurnMs * TurnCount
            Send "{" CamTurnKey " up}"
            TurnCount := 0
        }
        Critical                        ; so a stop key can't slip in between check and key-down
        if Running
            Send "{" KeyForward " down}"
        Critical "Off"
        SetState("walk")

    case "walk":                        ; walk into the stall until the window opens
        if WindowOpen() {
            Send "{" KeyForward " up}"
            OpenTries := 0
            SetState("rewind")
        } else if (A_TickCount - StateSince > WalkMaxMs) {
            Send "{" KeyForward " up}"
            ; walked but no shop: the camera probably faces the wrong way (W walks where the camera
            ; looks). Turn it a bit after the next teleport; 8 tries of ~45 deg = a full circle.
            TurnCount++
            LogMsg("walked but the shop didn't open: will turn the camera after the next MARKET (try " OpenTries "/" MaxOpenTries ")")
            SetState("open")            ; MARKET again (teleporting twice is harmless)
        }

    case "rewind":                      ; back to the top of the list
        ; In small steps, stopping once the list stops moving: wheel notches past the top zoom the
        ; camera in (into first person, which pins the pointer: v1.10 sent 25 at once, every pass).
        if (RewindSteps = 0)
            ScanY := 0, ScrollSteps := 0, CardClicks.Clear(), UnsureSeen.Clear()
        Snap := ListSnapshot()
        if !Scroll("Up", RewindNotches)
            return
        RewindSteps++, StableSnap := ""
        SetState("rewind_wait")

    case "rewind_wait":                 ; wait until the list has stopped moving: at the top yet?
        if (A_TickCount - StateSince < ScrollSettleMs || !ListStill())
            return
        if (SigDiff(StableSnap, Snap) <= 1 || RewindSteps >= MaxRewindSteps) {
            RewindSteps := 0
            ZoomOut(2 * RewindNotches, false)  ; undo the zoom-in from notches past the top (up to 2 steps; extra is harmless)
            PassStart := A_TickCount, NoMove := 0
            SetState("scan")
        } else
            SetState("rewind")

    case "scan":                        ; find the next wanted soldier on screen
        if !WindowOpen()
            return SetState("check")
        y := NextButton(ScanY)
        while y {
            rar := ReadRarity(Cal["Button"].x + Cal["Picture"].x, y + Cal["Picture"].y, &rgb)
            key := CardKey(y)
            n := CardClicks.Get(key, 0)
            if (rar = "" && !UnsureSeen.Has(key) && A_TickCount - LastUnsure > 20000) {   ; can't tell the rarity:
                UnsureSeen[key] := 1, LastUnsure := A_TickCount                             ;   keep the evidence (rate-limited)
                SaveCardShot(y, "MusketDefender-card-unsure")
                LogMsg("couldn't tell the rarity of the card at y=" y " (picture " rgb "; card picture saved)")
            }
            if (rar != "" && Want[rar] && n < MaxClicksPerCard && A_TickCount - LastBuyClick < BuyGapMs)
                return                          ; let the game catch up between buy clicks (try again next tick)
            if (rar != "" && Want[rar] && n < MaxClicksPerCard
                && ButtonAt(y) && (Sleep(ConfirmGapMs), ButtonAt(y))) {
                PendingY := y, PendingRar := rar, PendingSig := StockSig(y)
                if !InStr(PendingSig, "1")
                    LogMsg("warning: no stock text found above the button at y=" y " (Stock spot off, or screen grab failed)")
                PreSnap := ListSnapshot(y - 2 * ButtonHalfH - 10, y + 2 * ButtonHalfH + 10)
                LastSig := "", LastGreen := true
                CardClicks[key] := n + 1
                LastBuyClick := A_TickCount
                if !SafeClick(Cal["Button"].x, y, true)
                    return
                LogMsg("clicked buy (" ClickHow "): " rar " (picture " rgb ") at y=" y)
                SetState("after_click")
                return
            }
            if (rar != "" && Want[rar] && n = MaxClicksPerCard) {
                CardClicks[key] := n + 1
                FailsInRow++
                LogMsg("skipping card at y=" y ": " n " clicks without selling out (" FailsInRow "/" NoCashFails ")")
                if (FailsInRow >= NoCashFails)
                    return OutOfCash()
            }
            y := NextButton(y + ButtonHalfH + 4)
        }
        SetState("scroll")

    case "after_click":                 ; did the buy go through? (waits for a steady change)
        if (A_TickCount - StateSince < 250)
            return
        if !WindowOpen()
            return StopMacro("screen changed after a buy click (purchase prompt?). Check the game.")
        if (SigDiff(ListSnapshot(PendingY - 2 * ButtonHalfH - 10, PendingY + 2 * ButtonHalfH + 10), PreSnap) > 2)
            return StopMacro("something appeared over the list after a buy click (purchase prompt?). Check the game.")
        sig := StockSig(PendingY)
        bc := PixelGetColor(Cal["Button"].x, PendingY)
        green := ButtonAt(PendingY)
        diff := BitDiff(sig, PendingSig)
        changed := (!green && SoldOutAt(PendingY)) || (sig != "" && diff >= StockChangeBits && diff < 999)
        steady := (LastSig != "" && green = LastGreen && BitDiff(sig, LastSig) <= 2)
        LastSig := sig, LastGreen := green
        if (changed && steady) {
            FailsInRow := 0, Buys++, Broke := false
            LogMsg("bought #" Buys " (" PendingRar ", " (diff < 999 ? "stock text changed by " diff " samples" : "button went grey") ")")
            ScanY := PendingY - ButtonHalfH - 2   ; look at the same card again
            return SetState("scan")
        }
        if (A_TickCount - StateSince < BuyConfirmMs)
            return
        FailsInRow++
        UseMouseEvent := !UseMouseEvent   ; try the other way of sending the click next time
        SaveCardShot(PendingY, "MusketDefender-card-after")
        LogMsg("buy click did nothing (" FailsInRow "/" NoCashFails ", stock text changed by " diff " samples, need " StockChangeBits ", button " Format("{:06X}", bc) "; card picture saved)")
        if (FailsInRow >= NoCashFails)
            return OutOfCash()
        ScanY := PendingY - ButtonHalfH - 2
        SetState("scan")

    case "scroll":
        if !WindowOpen()
            return SetState("check")
        if (ScrollSteps >= MaxScrollSteps) {
            LastPass := A_TickCount
            return SetState("wait")
        }
        Snap := ListSnapshot()
        if !Scroll("Down", ScrollNotches)
            return
        ScrollSteps++, StableSnap := ""
        SetState("scroll_check")

    case "scroll_check":                ; once the list has stopped moving: did it move at all?
        if (A_TickCount - StateSince < ScrollSettleMs || !ListStill())
            return
        if (SigDiff(StableSnap, Snap) <= 1) {   ; nothing moved: the end of the list, if it happens twice
            if (++NoMove < 2)           ;   in a row (one scroll can get lost while the game is busy)
                return SetState("scroll")
            LastPass := A_TickCount
            LogMsg("pass done: " ScrollSteps " scroll steps in " Round((A_TickCount - PassStart) / 1000, 1) " s")
            SetState("wait")
        } else {
            NoMove := 0
            ScanY := 0, CardClicks.Clear(), UnsureSeen.Clear()
            SetState("scan")
        }

    case "wait":                        ; wait for the next pass, keep an eye on the window
        if (A_TickCount - LastPass >= (Broke ? BrokeWaitS : RescanEveryS) * 1000)
            SetState("check")
        else if (Mod(A_TickCount - StateSince, 1000) < TickMs && !WindowOpen())
            SetState("check")
    }
}

; Buys stopped working (out of cash, or the game is lagging): don't quit, wait and try again.
OutOfCash() {
    global FailsInRow, LastPass, Broke
    FailsInRow := 0, LastPass := A_TickCount, Broke := true
    LogMsg("3 buy clicks in a row did nothing (out of cash, or the game ignored them): waiting " BrokeWaitS " s, then trying again")
    SetState("wait")
}

StopMacro(reason := "") {
    global Running, StoppedAt
    Critical                            ; lasts until this thread ends: always called last
    Running := false, StoppedAt := A_TickCount
    SetTimer Tick, 0
    Send "{" KeyForward " up}"
    Send "{" CamTurnKey " up}"
    Send "{" KeyZoomOut " up}"
    if GetKeyState("LButton")
        Click "Up"
    SetState("idle")
    LogMsg("stopped: " reason " (bought " Buys ")")
    Status("Stopped: " reason "`nBought " Buys " this run.")
}

ExitFn(reason, code) {
    if Running
        StopMacro("script closed")
    return 0
}

; ============================ SCREEN =================================
; The SOLDIERS window counts as open only if the red label AND the gold line
; are where expected (two spots, each confirmed twice).
WindowOpen() {                          ; both spots, one shared confirm wait
    if !(SpotMatches(Cal["Header"]) && SpotMatches(Cal["Line"]))
        return false
    Sleep ConfirmGapMs
    return SpotMatches(Cal["Header"]) && SpotMatches(Cal["Line"])
}

; The list counts as still when two snapshots in a row match (Roblox scrolling glides a little).
ListStill() {
    global StableSnap
    s := ListSnapshot()
    still := (StableSnap != "" && SigDiff(s, StableSnap) <= 1)
    StableSnap := s
    return still
}

; Is there green button colour across the button's row at y? Checks the whole width, not one
; column: a long price like $400,000 (Mythic) covers the old single column with white text, so
; the Mythic button never counted as a button (v1.14, measured live 2026-12-13).
ButtonAt(y) {
    b := Cal["Button"]
    try return PixelSearch(&fx, &fy, b.x - 3, y - 2, b.x + ButtonHalfH * 6, y + 2, b.c, b.v)
    return false
}

; The grey SOLD OUT button (#A09A8F, seen 2026-12-13) anywhere across the button's row at y.
SoldOutAt(y) {
    b := Cal["Button"]
    try return PixelSearch(&fx, &fy, b.x - 3, y - 2, b.x + ButtonHalfH * 6, y + 2, 0xA09A8F, 24)
    return false
}

; Next fully visible green $ button at or below fromY; returns its centre y, or 0.
NextButton(fromY) {
    b := Cal["Button"], top := Cal["ListTop"].y, bottom := Cal["ListBottom"].y
    y := Max(fromY, top)
    while (y < bottom) {
        try found := PixelSearch(&fx, &fy, b.x - 3, y, b.x + ButtonHalfH * 6, bottom, b.c, b.v)
        catch
            return 0
        if !found
            return 0
        cy := fy + ButtonHalfH
        if (fy > top + 1 && cy + ButtonHalfH < bottom && ButtonAt(cy) && ButtonAt(cy - ButtonHalfH // 2))   ; button-shaped
            return cy
        y := fy + 2 * ButtonHalfH + 4   ; partly hidden or not a button: skip past it
    }
    return 0
}

; Rarity from the colour behind the soldier's picture: 4 of 5 samples must agree.
ReadRarity(px, py, &rgb := "") {
    votes := Map(), rgb := ""
    for dy in [-16, -8, 0, 8, 16] {
        c := Integer(PixelGetColor(px, py + dy)), ch := Chan(c)
        r := Classify(ch[1], ch[2], ch[3])
        votes[r] := votes.Get(r, 0) + 1
        rgb .= (rgb = "" ? "" : " ") Format("{:06X}", c)
    }
    for r, n in votes
        if (r != "" && n >= 4)
            return r
    return ""
}

; Grey = Common; otherwise by hue. Unsure = "" (never bought).
Classify(r, g, b) {
    mx := Max(r, g, b), mn := Min(r, g, b)
    if (mx < MinPictureBright * 255)
        return ""
    s := (mx - mn) / mx
    if (s < CommonMaxSat)
        return "Common"
    if (s < MinColorSat)
        return ""
    d := mx - mn
    if (mx = r)
        h := Mod(60 * (g - b) / d + 360, 360)
    else if (mx = g)
        h := 60 * (b - r) / d + 120
    else
        h := 60 * (r - g) / d + 240
    if (h < 15 || h >= 330)     ; Epic's pink-to-purple gradient reads about 305 at the left edge (Lancer, 2026-12-12)
        return "Mythic"        ; pink / red   (screenshot: hue about 350)
    if (h < 65)
        return "Legendary"     ; gold / orange
    if (h < 170)
        return "Uncommon"      ; green        (screenshot: hue about 90)
    if (h < 245)
        return "Rare"          ; blue
    return "Epic"              ; purple
}

; Black-and-white fingerprint of the "X left" text above a button (changes when stock drops).
; One screen grab of the whole text, every 2nd pixel: a thin digit change (3 -> 2) flips
; about 13 samples (**unverified** estimate from one pixel map; the log shows the real count).
; (v1.4 read 39 loose pixels and only 2 landed on the digit, so buys were missed.)
StockSig(btnY) {
    s := Cal["Stock"], b := Cal["Button"]
    hw := Max(16, ButtonHalfH * 3 // 2), hh := Max(5, ButtonHalfH // 3)   ; box ~87 x 19 px at 1080p (44 x 10 samples)
    try WinGetClientPos &wx, &wy, , , GameWin
    catch
        return ""
    x0 := wx + b.x + s.x - hw, y0 := wy + btnY + s.y - hh, w := 2 * hw + 1, h := 2 * hh + 1
    sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
    bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", w, "Int", -h, "UShort", 1, "UShort", 32, bi)   ; top-down 32-bit
    hbm := DllCall("CreateDIBSection", "Ptr", mdc, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
    old := DllCall("SelectObject", "Ptr", mdc, "Ptr", hbm, "Ptr")
    ok := DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", x0, "Int", y0, "UInt", 0x00CC0020)
    sig := ""
    if (bits && ok) {
        y := 0
        while (y < h) {
            x := 0
            while (x < w) {
                c := NumGet(bits, (y * w + x) * 4, "UInt")
                sig .= (Max((c >> 16) & 0xFF, (c >> 8) & 0xFF, c & 0xFF) > TextBright) ? "1" : "0"
                x += 2
            }
            y += 2
        }
    }
    DllCall("SelectObject", "Ptr", mdc, "Ptr", old)
    DllCall("DeleteObject", "Ptr", hbm)
    DllCall("DeleteDC", "Ptr", mdc)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    return sig
}

; Saves a picture of one card (client y = button centre) as a .bmp next to the script, for debugging.
SaveCardShot(btnY, name) {
    sdc := mdc := hbm := old := 0
    try {
        WinGetClientPos &wx, &wy, &cw, , GameWin
        x0 := wx + Max(0, Cal["Button"].x + Cal["Picture"].x - 60), x1 := wx + Min(cw, Cal["Button"].x + 260)
        w := x1 - x0, h := ButtonHalfH * 11, y0 := wy + btnY - ButtonHalfH * 13 // 2   ; whole card (~btnY-188 .. +130 at 1080p)
        sdc := DllCall("GetDC", "Ptr", 0, "Ptr"), mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
        bi := Buffer(40, 0), NumPut("UInt", 40, "Int", w, "Int", -h, "UShort", 1, "UShort", 32, bi)
        hbm := DllCall("CreateDIBSection", "Ptr", mdc, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
        old := DllCall("SelectObject", "Ptr", mdc, "Ptr", hbm, "Ptr")
        DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", x0, "Int", y0, "UInt", 0x00CC0020)
        size := w * h * 4
        f := FileOpen(A_ScriptDir "\" name ".bmp", "w")
        hdr := Buffer(14, 0), NumPut("UShort", 0x4D42, "UInt", 54 + size, "UInt", 0, "UInt", 54, hdr)
        f.RawWrite(hdr, 14), f.RawWrite(bi, 40), f.RawWrite(bits, size), f.Close()
    } catch {
        ; a debug picture is optional: never let it stop the macro
    } finally {
        if old
            DllCall("SelectObject", "Ptr", mdc, "Ptr", old)
        if hbm
            DllCall("DeleteObject", "Ptr", hbm)
        if mdc
            DllCall("DeleteDC", "Ptr", mdc)
        if sdc
            DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    }
}

; How many samples differ between two StockSig fingerprints.
BitDiff(a, b) {
    if (a = "" || StrLen(a) != StrLen(b))
        return (a = b) ? 0 : 999
    n := 0
    loop parse a
        if (A_LoopField != SubStr(b, A_Index, 1))
            n++
    return n
}

; Pixels down the button column and the text column (no animated pictures).
; Points between skipLo and skipHi are left empty (the card just clicked).
ListSnapshot(skipLo := 0, skipHi := -1) {
    top := Cal["ListTop"].y, bottom := Cal["ListBottom"].y
    xs := [Cal["Button"].x, Cal["Button"].x + Cal["Picture"].x // 2]
    cols := [GrabColumn(xs[1], top, bottom - top + 1), GrabColumn(xs[2], top, bottom - top + 1)]
    s := ""
    loop 16 {
        y := top + (bottom - top) * A_Index // 17
        for i, x in xs
            s .= ((y >= skipLo && y <= skipHi) ? ""
                : cols[i] ? NumGet(cols[i], (y - top) * 4, "UInt") & 0xFFFFFF : PixelGetColor(x, y)) ","
    }
    return s
}

; One screen copy of a 1-px-wide column (client coords): 2 grabs instead of 32 PixelGetColor calls.
GrabColumn(cx, cy, h) {
    out := 0, sdc := mdc := hbm := old := 0
    try {
        WinGetClientPos &wx, &wy, , , GameWin
        sdc := DllCall("GetDC", "Ptr", 0, "Ptr"), mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
        bi := Buffer(40, 0), NumPut("UInt", 40, "Int", 1, "Int", -h, "UShort", 1, "UShort", 32, bi)
        hbm := DllCall("CreateDIBSection", "Ptr", mdc, "Ptr", bi, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
        old := DllCall("SelectObject", "Ptr", mdc, "Ptr", hbm, "Ptr")
        if (bits && DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", 1, "Int", h, "Ptr", sdc, "Int", wx + cx, "Int", wy + cy, "UInt", 0x00CC0020)) {
            out := Buffer(h * 4)
            DllCall("RtlMoveMemory", "Ptr", out, "Ptr", bits, "UPtr", h * 4)
        }
    } catch {
        out := 0                        ; fall back to PixelGetColor
    } finally {
        if old
            DllCall("SelectObject", "Ptr", mdc, "Ptr", old)
        if hbm
            DllCall("DeleteObject", "Ptr", hbm)
        if mdc
            DllCall("DeleteDC", "Ptr", mdc)
        if sdc
            DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    }
    return out
}

; SOLD OUT button: light and grey (screenshot #A09A8F). A red "no cash" flash is not.
SoldOutGrey(c) {
    ch := Chan(c), mx := Max(ch*), mn := Min(ch*)
    return (mx >= 100 && (mx - mn) / mx < 0.25)
}

; Same card as an earlier click this pass (within half a button)? Then reuse its key.
CardKey(y) {
    for k in CardClicks
        if (Abs(k - y) <= ButtonHalfH)
            return k
    return y
}

; How many pixels in two fingerprints differ by more than PixelTolerance.
SigDiff(a, b) {
    pa := StrSplit(a, ","), pb := StrSplit(b, ",")
    if (pa.Length != pb.Length)
        return 999
    n := 0
    for i, c in pa
        if (c != "" && pb[i] != "" && !ColorNear(Integer(c), Integer(pb[i]), PixelTolerance))
            n++
    return n
}

Chan(c) => [(c >> 16) & 0xFF, (c >> 8) & 0xFF, c & 0xFF]

ColorNear(c, ref, var) {
    a := Chan(c), b := Chan(ref)
    loop 3
        if (Abs(a[A_Index] - b[A_Index]) > var)
            return false
    return true
}

SpotMatches(s) => ColorNear(PixelGetColor(s.x, s.y), s.c, s.v)

SpotConfirmed(s) {
    if !SpotMatches(s)
        return false
    Sleep ConfirmGapMs
    return SpotMatches(s)
}

ColorConfirmed(x, y, ref) {
    if !ColorNear(PixelGetColor(x, y), ref.c, ref.v)
        return false
    Sleep ConfirmGapMs
    return ColorNear(PixelGetColor(x, y), ref.c, ref.v)
}

SizeOK(&w, &h) {
    w := 0, h := 0
    try WinGetClientPos , , &w, &h, GameWin
    return (Abs(w - CalW) <= 2 && Abs(h - CalH) <= 2)
}

; ============================ INPUT ==================================
; Name of the program whose window is on top at this client spot, or "" if it is Roblox.
CoveredBy(cx, cy) {
    try {
        WinGetClientPos &wx, &wy, , , GameWin
        pt := Buffer(8), NumPut("Int", wx + cx, "Int", wy + cy, pt)
        h := DllCall("WindowFromPoint", "Int64", NumGet(pt, "Int64"), "Ptr")
        root := DllCall("GetAncestor", "Ptr", h, "UInt", 2, "Ptr")
        name := WinGetProcessName("ahk_id " root)
        return (name = "RobloxPlayerBeta.exe") ? "" : name
    }
    return ""
}

; isBuy = true: the spot must be inside the list and away from FASTER RESTOCK.
SafeClick(x, y, isBuy := false) {
    global ClickHow
    if (!Running || !WinActive(GameWin))
        return false
    if isBuy {
        x += Round(BuyClickDX * CalW / 1920)   ; middle of the button, not its left edge (buttons shrink when pressed)
        r := Cal["Restock"]
        if (y <= Cal["ListTop"].y + ButtonHalfH || y >= Cal["ListBottom"].y
            || (Abs(y - r.y) < ButtonHalfH + 15))
        {
            StopMacro("refused a click outside the soldier list")
            return false
        }
    }
    if (cover := CoveredBy(x, y)) {      ; another app's window would get the click
        StopMacro("a " cover " window is covering Roblox at the click spot. Move or close it.")
        return false
    }
    if !PointerFree()
        return false
    if isBuy {                          ; glide in like a hand, so the game sees the pointer arrive
        loop 4 {
            MoveMouse(x - (4 - A_Index) * 15, y + (4 - A_Index) * 4)
            Sleep 10
        }
    }
    MoveMouse(x + 1, y)                 ; hover, nudge, settle
    MoveMouse(x, y)
    Sleep isBuy ? BuyHoverMs : SettleMs
    if (!Running || !WinActive(GameWin))
        return false
    MouseGetPos &mx, &my                ; you grabbed the mouse during the hover: don't click
    if (Abs(mx - x) > 3 || Abs(my - y) > 3 || A_TimeIdleKeyboard < 150
        || GetKeyState("LButton", "P") || GetKeyState("RButton", "P")) {
        LogMsg("skipped a click: you were using the mouse or keyboard")
        ParkMouse()
        return false
    }
    if (isBuy && UseMouseEvent) {        ; switched after a missed buy; kept while it works
        DllCall("mouse_event", "UInt", 0x0002, "Int", 0, "Int", 0, "UInt", 0, "UPtr", 0)   ; left down
        Sleep BuyHoldMs
        DllCall("mouse_event", "UInt", 0x0004, "Int", 0, "Int", 0, "UInt", 0, "UPtr", 0)   ; left up
        ClickHow := "mouse_event"
    } else {
        Click "Down"
        Sleep isBuy ? BuyHoldMs : HoldMs
        Click "Up"
        ClickHow := "SendInput"
    }
    if !Running
        return false
    Sleep isBuy ? BuyAfterUpMs : SettleMs   ; stay on the button: Roblox reads the release position once per frame,
    ParkMouse()                           ;   and moving away at once made every buy click miss (v1.7)
    return true
}

; Zoomed into first person (or Shift Lock), Roblox pins the pointer to the screen centre: clicks
; land there, moves turn the camera and the wheel zooms instead of scrolling the list (v1.9: this
; made every buy miss and every pass end early). Probe from the Park spot, zoom out if pinned.
PointerFree() {
    if PointerAt(Cal["Park"].x, Cal["Park"].y)
        return true
    ZoomOut()
    if PointerAt(Cal["Park"].x, Cal["Park"].y) {
        LogMsg("the camera was zoomed in all the way (pointer locked): zoomed out")
        return true
    }
    StopMacro("Roblox has locked the mouse pointer to the middle of the screen. Turn Shift Lock off (or this game forces first person) and press Start.")
    return false
}

; Does the pointer really go where we put it?
PointerAt(x, y) {
    MoveMouse(x, y)
    Sleep 80
    MouseGetPos &mx, &my
    return (Abs(mx - x) <= 3 && Abs(my - y) <= 3)
}

; Zoom the camera out (O, a Roblox default key) so the pointer is free again.
ZoomOut(n := 12, settle := true) {
    loop n {
        if !Running
            return
        Send "{" KeyZoomOut " down}"
        Sleep HoldMs
        Send "{" KeyZoomOut " up}"
        Sleep 40
    }
    if settle                           ; let the camera settle
        Sleep 400
}
Scroll(dir, notches) {
    x := Cal["Button"].x + Cal["Picture"].x // 2           ; over the list's text column
    y := (Cal["ListTop"].y + Cal["ListBottom"].y) // 2
    if !PointerFree()                   ; a pinned pointer would zoom the camera instead of scrolling
        return false
    loop 4 {                            ; glide in, so Roblox sees the pointer arrive over the list
        MoveMouse(x - (4 - A_Index) * 20, y + (4 - A_Index) * 5)   ;   (a jump can leave the wheel
        Sleep 15                                                 ;   going to the camera instead)
    }
    Sleep SettleMs
    loop notches {
        if (!Running || !WinActive(GameWin))
            break
        Click "Wheel" dir
        Sleep 60                        ; a few frames apart, so none get lost
    }
    Sleep 60                            ; stay over the list until the game has read the last notch
    ParkMouse()
    return true
}

ParkMouse() => MoveMouse(Cal["Park"].x, Cal["Park"].y)

; Every mouse move the macro makes goes through here, so a player's move can be told apart.
MoveMouse(x, y) {
    global ExpMX := x, ExpMY := y
    MouseMove x, y, 0
}

; Did the player really touch something? Any physical key or click counts. A mouse move
; counts only if it took the pointer more than UserMoveSlack px from where the macro left it:
; a sensitive gaming mouse drifts a few px on its own (v1.6 stopped right after the walk).
UserTouched() {
    for k in ["LButton", "RButton", "MButton", "XButton1", "XButton2"]
        if GetKeyState(k, "P")
            return "clicked " k
    if (A_TimeIdleKeyboard < 300)
        return "pressed a key"
    if (A_TickCount - LastWheel < 300)
        return "scrolled the mouse wheel"
    if (A_TimeIdleMouse < 300) {
        MouseGetPos &mx, &my
        if (Abs(mx - ExpMX) > UserMoveSlack || Abs(my - ExpMY) > UserMoveSlack)
            return "moved the mouse to " mx "," my " (macro left it at " ExpMX "," ExpMY ")"
        if ((mx != ExpMX || my != ExpMY) && Abs(mx - ExpMX) <= 5 && Abs(my - ExpMY) <= 5)
            MoveMouse(ExpMX, ExpMY)       ; tiny drift (5 px or less): put it back; bigger moves add up to UserMoveSlack
    }
    return ""
}

; ============================ SETUP ==================================
ToggleSetup() {
    global SetupActive, SetupStep
    DpiAware()
    if Running
        return Status("Stop the macro first (" KeyStartStop ").")
    SetupActive := !SetupActive
    if !SetupActive {
        LoadSettings()                  ; throw away a half-done setup
        return Status("Setup cancelled. Your old setup (if any) is kept.")
    }
    SetupStep := 1
    ShowStep("9 quick steps: hover a spot, press " KeyRecord ". The keys only work while Roblox is in front.`nKeep Roblox at the size you will play at; don't resize it later.")
}

SetupBack() {
    global SetupStep
    if (!SetupActive || SetupStep <= 1)
        return
    SetupStep--
    ShowStep("Went back one step.")
}

ShowStep(extra := "") {
    st := SetupSteps[SetupStep]
    Status((extra != "" ? extra "`n`n" : "") "Setup " SetupStep "/" SetupSteps.Length ": " st.text
        . "`nThen press " KeyRecord ".   " KeyBack " = back,  " KeySetup " = cancel")
}

RecordStep() {
    global SetupStep, SetupActive, ButtonHalfH
    DpiAware()
    if !SetupActive
        return
    st := SetupSteps[SetupStep]
    MouseGetPos &mx, &my
    ToolTip                             ; the tip must not cover what we read
    if (st.kind != "pos" && SetupStep > 1) {
        ParkMouse()                     ; the pointer would spoil colour reads
        Sleep 150
    }
    err := "", note := ""
    if UnderTip(mx, my)
        err := "That spot is under the status tip (top-left corner). Pick another spot."
    else switch st.kind {
    case "pos":
        Cal[st.name] := {x: mx, y: my, c: 0, v: 0}
        if (st.name = "Restock" && Abs(my - Cal["Header"].y) > 150)
            err := "FASTER RESTOCK is in the header row, next to the timer."
        if (st.name = "ListBottom" && my < Cal["ListTop"].y + 100)
            err := "The bottom of the list must be well below the top."
    case "color":
        t := SampleSpot(mx, my)
        Cal[st.name] := {x: mx, y: my, c: t.c, v: t.v}
        ch := Chan(t.c), kind := Classify(ch[1], ch[2], ch[3])
        if (st.name = "Market" && kind != "Legendary")      ; "Legendary" = yellow/gold hue
            err := "That isn't the yellow part of MARKET. Hover the yellow, not the white letters."
        if (st.name = "Header" && kind != "Mythic")         ; "Mythic" = red hue
            err := "That isn't bright red. Hover the red part of the label (wait until the window has fully opened)."

    case "line":                        ; gold line: a static spot for the window check
        loop 9 {                        ; snap to the nearest gold pixel within 4 px
            dy := (A_Index & 1 ? 1 : -1) * (A_Index // 2)
            ch := Chan(Integer(PixelGetColor(mx, my + dy)))
            if (Classify(ch[1], ch[2], ch[3]) = "Legendary") {   ; "Legendary" = gold hue
                my += dy
                break
            }
        }
        t := SampleSpot(mx, my)
        ch := Chan(t.c)
        if (Classify(ch[1], ch[2], ch[3]) != "Legendary")
            err := "That doesn't look like the gold line. Hover exactly on it."
        else if (my <= Cal["Header"].y || my <= Cal["Restock"].y)
            err := "The gold line is below the SOLDIERS label and FASTER RESTOCK."
        Cal["Line"] := {x: mx, y: my, c: t.c, v: t.v}
        Cal["ListTop"] := {x: mx, y: my + 4, c: 0, v: 0}
    case "button":
        t := SampleSpot(mx, my)
        v := Max(t.v, ButtonVariation)
        y := my                         ; measure half the button height
        while (y > Cal["ListTop"].y && ColorNear(PixelGetColor(mx, y - 1), t.c, v))
            y--
        ButtonHalfH := my - y
        Cal["Button"] := {x: mx, y: my, c: t.c, v: v}
        ch := Chan(t.c)
        if (Classify(ch[1], ch[2], ch[3]) != "Uncommon")   ; "Uncommon" = green hue
            err := "That doesn't look like a green $ button."
        else if (my <= Cal["ListTop"].y || my >= Cal["ListBottom"].y)
            err := "The button must be inside the list."
        else if (ButtonHalfH < 6 || ButtonHalfH > 150)
            err := "Couldn't measure the button. Hover its exact middle."
    case "offset":
        Cal[st.name] := {x: mx - Cal["Button"].x, y: my - Cal["Button"].y, c: 0, v: 0}
        if (my >= Cal["Button"].y || my <= Cal["ListTop"].y)
            err := "The 'X left' text should be above the button, inside the list."
    case "picture":
        Cal["Picture"] := {x: mx - Cal["Button"].x, y: my - Cal["Button"].y, c: 0, v: 0}
        rar := ReadRarity(mx, my)
        if (mx >= Cal["Button"].x)
            err := "The picture is left of the button."
        else if (rar = "")
            err := "Couldn't read a rarity colour there. Try a plainer part of the picture background."
        else
            note := "Rarity read here: " rar ". Check it matches the card."
    }
    if (st.kind != "pos" && SetupStep > 1)
        MouseMove mx, my, 0
    if (err != "")
        return ShowStep("Not saved: " err)
    SetupStep++
    if (SetupStep <= SetupSteps.Length)
        return ShowStep(note)
    SetupActive := false
    SaveSettings()
    global UsingPreset := false
    LogMsg("setup saved at " CalW "x" CalH ", DPI " A_ScreenDPI)
    Status("Setup saved. " note "`nPress " KeyTest " with the Soldiers window open to test, then Start.")
}

; True if a client spot would sit under the status tip at the screen's top-left.
UnderTip(cx, cy) {
    try WinGetClientPos &wx, &wy, , , GameWin
    catch
        return false
    return (wx + cx < TipKeepOutW && wy + cy < TipKeepOutH)
}

SampleSpot(x, y) {
    samples := []
    loop 5 {
        samples.Push(PixelGetColor(x, y))
        Sleep 60
    }
    return PickTolerance(samples)
}

; Middle of the samples, and their largest spread plus a margin.
PickTolerance(samples) {
    lo := [255, 255, 255], hi := [0, 0, 0]
    for c in samples {
        ch := Chan(c)
        loop 3 {
            lo[A_Index] := Min(lo[A_Index], ch[A_Index])
            hi[A_Index] := Max(hi[A_Index], ch[A_Index])
        }
    }
    mid := [], spread := 0
    loop 3 {
        mid.Push((lo[A_Index] + hi[A_Index]) // 2)
        spread := Max(spread, Ceil((hi[A_Index] - lo[A_Index]) / 2))
    }
    return {c: (mid[1] << 16) | (mid[2] << 8) | mid[3], v: Min(255, Max(MinVariation, spread + ColorMargin))}
}

TestScan() {
    DpiAware()
    if UsingPreset
        FitPreset()
    if (Running || SetupActive || !CalOK())
        return Status("Test scan needs the macro stopped (and setup not running).")
    if !SizeOK(&w, &h)
        return Status("Window size differs from setup (" CalW "x" CalH "). Keep Roblox the same size.")
    MouseGetPos &mx, &my
    ToolTip
    ParkMouse()
    Sleep 150
    out := ""
    if !WindowOpen()
        out := "SOLDIERS window not seen. Open it first (scrolled to the top)."
    else {
        y := NextButton(0), n := 0
        while (y && n < 10) {
            rar := ReadRarity(Cal["Button"].x + Cal["Picture"].x, y + Cal["Picture"].y)
            txt := StrLen(StrReplace(StockSig(y), "0"))   ; lit samples of the "X left" text (0 = not found)
            out .= "Button at y=" y ": " (rar = "" ? "rarity unclear -> skip" : rar (Want[rar] ? " -> BUY" : " -> skip"))
                . (txt ? "" : "  (stock text NOT found: send the log)") "`n"
            n++
            y := NextButton(y + ButtonHalfH + 4)
        }
        if (out = "")
            out := "No green $ buttons in view (all sold out?)."
    }
    MouseMove mx, my, 0
    Status("Test scan (no clicks):`n" out)
}

; ============================ SETTINGS FILE ==========================
LoadSettings() {
    global CalW, CalH, ButtonHalfH
    for r in Rarities
        Want[r] := (IniRead(IniFile, "Buy", r, 0) = 1)   ; nothing ticked until the player ticks it
    CalW := ReadInt("Window", "W"), CalH := ReadInt("Window", "H")
    ButtonHalfH := ReadInt("Button", "HalfH")
    Cal.Clear()
    for name in ["Park", "Market", "Header", "Restock", "Line", "ListTop", "ListBottom", "Button", "Stock", "Picture"]
        if (IniRead(IniFile, name, "X", "") != "")
            Cal[name] := {x: ReadInt(name, "X"), y: ReadInt(name, "Y"), c: ReadInt(name, "C"), v: ReadInt(name, "V")}
    global UsingPreset := true          ; always the built-in spots (an old setup in the .ini is ignored)
    if UsingPreset
        FitPreset()
}

; Built-in spots, measured on a 1920x1080 Roblox window (2026-12-12), scaled to the
; current window (setup is hidden from players since v1.6)
; (very different shape, or the game moves its UI). Scaling per axis is **unverified**
; for non-16:9 screens.
FitPreset() {
    global CalW, CalH, ButtonHalfH
    w := 1920, h := 1080
    try WinGetClientPos , , &w, &h, GameWin
    if (w < 200 || h < 200)
        w := 1920, h := 1080
    sx := w / 1920, sy := h / 1080
    P(x, y, c := 0, v := 0) => {x: Round(x * sx), y: Round(y * sy), c: c, v: v}
    Cal.Clear()
    Cal["Park"]       := P(1714, 554)
    Cal["Market"]     := P(398, 1040, 0xF6C94C, 30)
    Cal["Header"]     := P(481, 202, 0xF05D66, 24)
    Cal["Restock"]    := P(1302, 211)
    Cal["Line"]       := P(791, 240, 0xE0AF41, 30)
    Cal["ListTop"]    := P(791, 244)
    Cal["ListBottom"] := P(923, 807)
    Cal["Button"]     := P(1229, 430, 0x81D955, 40)
    Cal["Stock"]      := P(94, -95)          ; offset from the button
    Cal["Picture"]    := P(-738, 0)          ; offset from the button
    ButtonHalfH := Max(6, Round(29 * sy))
    CalW := w, CalH := h
}

; Forget this player's own setup and go back to the built-in spots.
UsePreset() {
    global UsingPreset
    if (Running || SetupActive)
        return Status("Stop the macro / finish setup first.")
    for name in ["Window", "Park", "Market", "Header", "Restock", "Line", "ListTop", "ListBottom", "Button", "Stock", "Picture"]
        try IniDelete IniFile, name
    UsingPreset := true
    FitPreset()
    Status("Using the built-in spots again. Your rarity ticks are kept.")
}

SaveSettings() {
    global CalW, CalH
    WinGetClientPos , , &CalW, &CalH, GameWin
    IniWrite CalW, IniFile, "Window", "W"
    IniWrite CalH, IniFile, "Window", "H"
    IniWrite A_ScreenDPI, IniFile, "Window", "DPI"
    for name, s in Cal {
        IniWrite s.x, IniFile, name, "X"
        IniWrite s.y, IniFile, name, "Y"
        IniWrite Format("0x{:06X}", s.c), IniFile, name, "C"
        IniWrite s.v, IniFile, name, "V"
    }
    IniWrite ButtonHalfH, IniFile, "Button", "HalfH"
}

ReadInt(sec, key) {
    v := IniRead(IniFile, sec, key, "")
    return IsInteger(v) ? Integer(v) : 0
}

CalOK() {
    for st in SetupSteps
        if !Cal.Has(st.name)
            return false
    if !Cal.Has("Line")
        return false
    return (CalW > 0 && CalH > 0 && ButtonHalfH > 0)
}

WantedList() {
    s := ""
    for r in Rarities
        if Want[r]
            s .= (s = "" ? "" : ", ") r
    return s
}

; ============================ WINDOW + LOG ===========================
; Dark window with its own title bar, hotkey list, one boxed row per rarity, a big Start button
; and a console that shows the latest log lines (v1.16).
BuildGui() {
    global StatusText, ConsoleBox, StartBtn, MainGui
    try DllCall("SetThreadDpiAwarenessContext", "ptr", -2, "ptr")   ; let Windows scale this window
    W := 420                                 ; inner width
    g := Gui("-Caption +Border +MinimizeBox", "Musket Defender - Unit Buyer")
    MainGui := g
    g.BackColor := "0E1016"
    g.MarginX := 14, g.MarginY := 10

    ; title bar (drag it to move the window)
    g.SetFont("s12 Bold cFFFFFF", "Segoe UI")
    title := g.AddText("xm ym w" (W - 56) " h26 0x200 0x100", "Musket Defender Unit Buyer  v1.17")   ; 0x100 = SS_NOTIFY: gets mouse presses
    OnMessage(0x201, (wp, lp, msg, hwnd) => ((hwnd = title.Hwnd || hwnd = g.Hwnd) ? PostMessage(0xA1, 2, , , "ahk_id " g.Hwnd) : ""))   ; press on the title = drag the window
    g.SetFont("s12 Bold cB8BCC8")
    g.AddText("x+4 yp w24 h26 Center 0x200", "—").OnEvent("Click", (*) => g.Minimize())
    g.AddText("x+4 yp w24 h26 Center 0x200", "✕").OnEvent("Click", (*) => ExitApp())
    g.AddProgress("xm y+6 w" W " h2 Background2E6BD6 Disabled")

    ; hotkeys
    g.SetFont("s9 Norm cC9CDD6")
    g.AddText("xm y+8 w" W, KeyStartStop ": Start / Stop        " KeyTest ": Test scan (no clicks)        " KeyQuit ": Quit")
    g.SetFont("s8 c7D8392")
    g.AddText("xm y+2 w" W, "Using the mouse or keyboard pauses it (it carries on 2 s later). Built to avoid Robux buttons.")

    ; rarity rows
    g.SetFont("s10 Bold cFFFFFF")
    g.AddText("xm y+12 w" W, "Buy these rarities")
    colours := Map("Common", "A4A9B7", "Uncommon", "9CE055", "Rare", "4FA3FF",
                   "Epic", "C970FF", "Legendary", "FFC83D", "Mythic", "FF5A71")
    odds := Map("Common", "51%", "Uncommon", "25%", "Rare", "12%", "Epic", "6%", "Legendary", "4%", "Mythic", "2%")
    for r in Rarities {
        g.AddProgress("xm y+6 w" W " h30 Background1A1E28 Disabled")
        g.AddProgress("xp yp w4 h30 Background" colours[r] " Disabled")                ; colour stripe
        cb := g.AddCheckbox("xp+14 yp+8 w14 h14 v" r (Want[r] ? " Checked" : ""))
        cb.OnEvent("Click", RarityClicked)
        g.SetFont("s10 Bold c" colours[r])
        lab := g.AddText("x+8 yp-3 w200 h20 0x200 Background1A1E28", r)
        lab.OnEvent("Click", RarityLabelClicked.Bind(cb))                             ; the name ticks it too
        g.SetFont("s8 Norm c7D8392")
        g.AddText("xm+" (W - 120) " yp w108 h20 Right 0x200 Background1A1E28", odds[r] " per slot")
    }

    ; start / stop
    g.SetFont("s12 Bold cFFFFFF")
    StartBtn := g.AddText("xm y+14 w" W " h40 Center 0x200 Background2FA84F", "START  (" KeyStartStop ")")
    StartBtn.OnEvent("Click", StartClicked)

    ; console
    g.SetFont("s11 Bold cFFFFFF")
    g.AddText("xm y+14 w" W " Center", "Console")
    g.SetFont("s9 Norm c6FB3FF")
    StatusText := g.AddText("xm y+4 w" W " r3", "")
    g.SetFont("s9 Norm cD6D9E0", "Consolas")
    ConsoleBox := g.AddEdit("xm y+4 w" W " r8 ReadOnly -VScroll -E0x200 Background14171F")
    g.SetFont("s9 Bold c6FB3FF", "Segoe UI")
    g.AddText("xm y+8 w" W " Center", "Made by Doneagle422")
    g.SetFont("s9 Underline c8C9EFF", "Segoe UI")                 ; Discord blurple, looks like a link
    link := g.AddText("xm y+2 w" W " Center", "Join the Discord: discord.gg/7PBnQnzqJp")
    link.OnEvent("Click", (*) => OpenDiscord())                ; opens in the default browser

    g.OnEvent("Close", (*) => ExitApp())
    g.Show("AutoSize")
    SetTimer UpdateStartBtn, 250
    DpiAware()
}

; Clicking the window takes focus from Roblox, which already stops a run: a click right after a stop
; must not start it again.
StartClicked(*) {
    if Running
        return ToggleRun()
    if (A_TickCount - StoppedAt < 1500)
        return
    InRoblox(ToggleRun, 3)
}

OpenDiscord() {
    try Run(DiscordUrl)
    catch
        Status("Couldn't open the browser. Go to " DiscordUrl)
}

RarityLabelClicked(cb, *) {
    cb.Value := !cb.Value
    RarityClicked(cb)
}

UpdateStartBtn() {
    static was := ""
    if (Running = was)
        return
    was := Running
    try {
        StartBtn.Value := (Running ? "STOP" : "START") "  (" KeyStartStop ")"
        StartBtn.Opt("Background" (Running ? "C0392B" : "2FA84F"))
        StartBtn.Redraw()
    }
}

; Show a log line in the console (newest at the bottom; the last 6 fit the box).
ConsoleAdd(msg) {
    static lines := []
    mark := (InStr(msg, "stopped") || InStr(msg, "did nothing") || InStr(msg, "couldn't")) ? "! "
        : (InStr(msg, "bought") || InStr(msg, "started") || InStr(msg, "carrying on")) ? "✓ " : "• "
    lines.Push(FormatTime(, "HH:mm:ss") " " mark msg)
    if (lines.Length > 6)        ; long lines wrap, so keep a few less than the box rows
        lines.RemoveAt(1)
    out := ""
    for l in lines
        out .= (out = "" ? "" : "`r`n") l
    try ConsoleBox.Value := out
}

; GUI buttons: bring Roblox to the front first, then act.
InRoblox(fn, countdown := 0) {
    if !WinExist(GameWin)
        return Status("Open Roblox first.")
    WinActivate GameWin
    if !WinWaitActive(GameWin, , 2)
        return Status("Couldn't bring Roblox to the front. Click it, then use the keys.")
    loop countdown {
        Status("Starting in " (countdown - A_Index + 1) "...  (hands off the mouse)")
        Sleep 1000
        if !WinActive(GameWin)
            return Status("Cancelled: Roblox is no longer in front.")
    }
    Sleep 300
    fn()
}

RarityClicked(ctrl, *) {
    Want[ctrl.Name] := (ctrl.Value = 1)
    IniWrite ctrl.Value, IniFile, "Buy", ctrl.Name
}

SetState(name) {
    global State, StateSince
    State := name, StateSince := A_TickCount
    if Running
        Status("Running: " (Broke && name = "wait" ? "buys not going through (cash?), waiting" : name) "  |  bought " Buys "  |  " KeyStartStop " stops")
}

; Status goes to the window and a tip in the screen's top-left corner.
Status(msg) {
    try StatusText.Value := msg
    ToolTip msg, 0, 0
}

LogMsg(msg) {
    try {
        if (FileExist(LogFile) && FileGetSize(LogFile) > 1000000)
            FileDelete LogFile
        FileAppend FormatTime(, "yyyy-MM-dd HH:mm:ss") " " msg "`n", LogFile
    }
    ConsoleAdd(msg)
}

DpiAware() {
    try DllCall("SetThreadDpiAwarenessContext", "ptr", -3, "ptr")   ; real pixels on any scale %
}
