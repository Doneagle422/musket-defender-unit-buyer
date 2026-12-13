# Musket Defender Unit Buyer

**Made by Doneagle422** · free · Windows only · [Join the Discord](https://discord.gg/7PBnQnzqJp)

An [AutoHotkey v2](https://www.autohotkey.com/) macro that buys the soldier rarities you tick from the SOLDIERS stall in the Roblox game Musket Defender. It checks the shop again every few seconds (the shop restocks every 5 minutes) and keeps buying until you press F6, or until it stops itself for safety.

> [!WARNING]
> **The risk: read this.** Roblox's rules ban cheating and "bots or other automation" that run disruptive tasks. They don't name macros, but a macro that plays for you **can get your account warned or banned**. Musket Defender doesn't say anything about macros either way, so check the game's own rules and Discord too, since that can change.
>
> Nobody can promise a macro is safe or "undetectable", and this one isn't either. Use it at your own risk, and not on an account you can't afford to lose.

It only uses your keyboard, your mouse and what's on the screen. It does not touch Roblox's files or memory.

**About Robux:** it's built to never click FASTER RESTOCK or other Robux buttons, and to stop if a pop-up covers the shop after a buy. But it can't spot every possible pop-up. Watch your first few runs, and don't leave it running alone on an account with lots of Robux.

## Download

Get the newest `Musket Defender Unit Buyer.ahk` from the [**Releases**](../../releases/latest) page (under **Assets**), or from the `#musket-defender` channel on the [Discord](https://discord.gg/7PBnQnzqJp).

Only download it from this GitHub page or the official Discord. Never run a copy someone sends you in DMs, and never run a `.exe` that says it's this macro: the real one is a `.ahk` file. You can open the `.ahk` in Notepad to see every line it runs. Your browser may warn about `.ahk` files. That's normal for scripts, so check it in Notepad before you run it.

## Quick start

1. Install **AutoHotkey v2** from [autohotkey.com](https://www.autohotkey.com/) (v2, not v1).
2. Put `Musket Defender Unit Buyer.ahk` in its own new folder and double-click it.
3. Open Musket Defender. Zoom out a bit and turn Shift Lock **off**.
4. Tick the rarities you want and press **START** (or F6 in Roblox).
5. Press F6 to stop, F8 to close it.

Read the rest if anything goes wrong.

## What you need

- A Windows PC (not Mac, phone or console).
- Roblox from roblox.com. The Microsoft Store version of Roblox will **not** work (the macro looks for the normal Roblox app, `RobloxPlayerBeta.exe`).
- AutoHotkey v2 (free). Version 1 will **not** work.

## Install (2 minutes)

1. Go to autohotkey.com, click **Download** and pick v2.0. Run the installer and keep the normal options.
2. Make a new folder, for example "Unit Buyer" on your Desktop, and put `Musket Defender Unit Buyer.ahk` in it. The macro saves these files next to itself, and they're all normal:
   - `MusketDefender-UnitBuyer.ini` (your ticks)
   - `MusketDefender-UnitBuyer-log.txt` (what it did, for bug reports)
   - `MusketDefender-card-....bmp` (pictures of cards it couldn't read; you can delete them)
3. Double-click `Musket Defender Unit Buyer.ahk`. A dark window opens. (If Windows asks how to open it, pick AutoHotkey.)

**To update:** put the new `.ahk` in the same folder and delete the old one. Your ticks are kept. (GitHub may name the download `Musket.Defender.Unit.Buyer.ahk`, with dots. That's fine.)

## How to use it

1. Open Musket Defender. Keep the MARKET button visible on the screen.
2. Zoom the camera out a bit (not first person) and turn Shift Lock off. If Roblox locks your mouse to the middle of the screen, the macro can't click.
3. In the macro window, tick the rarities you want to buy.
4. Press **START** in the window, or press F6 while you're in Roblox. With the START button, keep your hands off the mouse for the 3-second countdown.
5. Leave it alone. It clicks MARKET, walks into the SOLDIERS stall, and buys every ticked rarity it can see.
6. Press F6 to stop. Press F8 to close the macro completely.

**First try:** tick only Common (cheap), press START and watch one round. Then tick what you really want.

## Hotkeys

| Key | What it does |
|-----|--------------|
| F6 | Start / Stop. Only works while you're in Roblox. |
| F3 | Test scan. Open the SOLDIERS window and press F3 in Roblox: the macro window shows what it would buy. It never clicks. Only works while the macro is stopped. |
| F8 | Close the macro. Works from any window. |

## The window

- **Rarity rows** (Common to Mythic): tick the ones to buy. The % is the chance per shop slot in the game.
- **START / STOP:** same as F6.
- **Console:** the box at the bottom that shows what it's doing right now.
- **Join the Discord:** opens the Discord invite in your browser.
- Drag the top bar to move the window. "-" hides it, "X" closes it.

## Good to know

- Moving the mouse or pressing keys only **pauses** it. It carries on 2 seconds after you stop. To stop it yourself, press F6.
- Roblox must be the window you clicked last. If you click Discord or a browser, it stops.
- Don't change the size of the Roblox window while it runs. Windowed or fullscreen are both fine.
- Out of cash? It waits 1 minute and tries again (waves earn you more), so it doesn't stop on its own.
- Keep Roblox's normal controls: it walks with W, turns the camera with the arrow keys and zooms out with O.
- Rare cards haven't been checked live yet. Press F3 to make sure Rare reads right on your screen, and report it if not.
- Made and tested on a 1920x1080 screen. Other sizes should work but are less tested. Super-wide screens may not work.

## Troubleshooting

**Nothing happens when I double-click the file**
Install AutoHotkey v2 (not v1). Right-click the file, choose Open with, then AutoHotkey.

**"Open Roblox first"**
Start Roblox from roblox.com (not the Microsoft Store app).

**"Roblox has locked the mouse pointer to the middle of the screen"**
Turn Shift Lock off and zoom the camera out, then press START.

**"could not reach the SOLDIERS stall"**
Make sure MARKET is on screen and nothing covers Roblox. After MARKET teleports you, point the camera at the SOLDIERS stall.

**"... window is covering Roblox at the click spot"**
Move Discord, the macro window, or whatever it names, away from the middle of the Roblox window.

**"Roblox window size changed"**
Keep the window the same size while it runs, then press START.

**"stuck at step ..."**
Usually lag or a menu in the way. Close menus and press START.

**"screen changed after a buy click" / "something appeared over the list" / "refused a click outside the soldier list"**
It stopped on purpose to keep you safe. Check the game for a pop-up, close it, and press START. If it keeps happening, report it.

**It doesn't buy a rarity it should**
Open the SOLDIERS window, press F3 in Roblox, and check each line names the right rarity. If one is wrong, report it.

**It keeps pausing**
A shaky mouse or a key you're holding counts as "touching". Leave both alone.

## Reporting a bug

Post in `#bug-reports` on the [Discord](https://discord.gg/7PBnQnzqJp) with:

- what you saw (a screenshot of the macro window helps),
- your screen size,
- the file `MusketDefender-UnitBuyer-log.txt` from the macro's folder.

Never share your Roblox password or account with anyone, including me. Nobody needs to screen-share or log in to your account to fix it.

## License

Free to use, share and change under the [MIT License](LICENSE). If you share it, keep the LICENSE text with the Doneagle422 credit. MIT also lets others re-upload it, so only trust this page and the official Discord.

This is a fan project. It is not made by, or connected to, Roblox or the makers of Musket Defender.
