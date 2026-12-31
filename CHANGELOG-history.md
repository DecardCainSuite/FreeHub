# Free Hub — changelog

Newest first. Each release's notes come from `CHANGELOG.md` at the time it was published.

## Free Hub 1.13.1

- **New icons**: Free Hub and every addon of the Free suite have a new icon, one object each in the same colours, easier to tell apart in the sidebar and in the catalogue.

## Free Hub 1.13.0

- **Height**: the bottom-right corner now changes the height too. When the window is low, the options and the addon list scroll, and the settings under the list fold behind one line.
- **Scale**: a new list at the bottom of the sidebar makes the whole window smaller or larger, from 60 % to 130 %. Only Free Hub changes, not the rest of the interface.
- **Small screens**: the first opening picks a scale that leaves room around the window. The window never gets larger than the screen, also after a change of resolution or interface scale.
- **Default size**: right-click the corner, choose "Default size" in the scale list, or type /free reset.
- **Wide options**: their left part could be cut when they reached past the edge of the screen.
- **Catalogue**: FreeRank, FreeBiS and Free Bugs have their page. The texts and pictures of the other Free addons follow their latest versions.

## Free Hub 1.12.2

- **Menu font list**: its lines keep taking clicks, also after other windows were opened.

## Free Hub 1.12.1

- **Addon that fails to open**: when an addon stops with an error while its options open, Free Hub shows its product page alone, no longer mixed with half of the options, and the error is passed on to the error catcher.

## Free Hub 1.12.0

- **Narrower window**: the window can be reduced to about half its old minimum width. When an addon's page needs more room, a scroll bar appears at the bottom of the right part (drag it, click beside it, or use the mouse wheel over it).
- **Sidebar button**: the arrow at the top of the list reduces it to the addon names, without the switches; click it again to bring them back.
- **Windows in front**: a window opened from the options of an addon shows in front of Free Hub, not behind it.
- **Product pages** follow the width of the window: summary, tags and pictures no longer overlap.

## Free Hub 1.11.1

- Replaces 1.11.0, which was packaged with the previous version number and an unfinished changelog.
- **Search**: a search box above the sidebar finds text in the options of the Free addons shown so far (accents ignored); a result opens the addon on that text.
- **Sidebar overflow**: the addon list stops above the settings block at the bottom, so long lists no longer run under the checkboxes and buttons. The minimap checkbox label is shorter ("One minimap button (hide own)") so it stays on one line.
- Catalogue: Free Auction has its page and icon, every addon links to its CurseForge page, and the texts of the other Free addons follow their latest versions.

## Free Hub 1.10.0

- **Page tabs measured again**: a hub page's tabs are measured again on each refresh, and its overview on the next frame, so the layout stays right after a font or size change.

## Free Hub 1.8.1

- Catalogue: the pages of Free Bags (categories), Free LFG (Create tab), Free Auras (native slots in combat, draining bars), Free Unit Frames (healer tools), Free UI (game menu, layout), Free Guild (mains and alts) and Free Tooltip updated.

## Free Hub 1.8.0

- **Windows in combat**: the Free Hub window and the setup wizard close when a fight starts and open again when it ends, on the same page (open in a fight they could not be closed, and Escape only emptied them).
- Catalogue: the pages of the other Free addons show their new features (Channels and Create tabs of Free LFG, Alts of Free Guild, channel list of Free Chat...).
- **Unlock all frames** (button at the bottom of the side list, or /free unlock and /free lock): every Free addon's move mode at once: unit frames, bars, swing timers, minimap, data bar, chat edit box, threat meter. Each addon keeps its own unlock too.

## Free Hub 1.7.3

- **Menu font**: texts no longer flicker between the chosen font (Expressway…) and Arial Narrow when an addon repaints its options; the font is put back in the same frame.

## Free Hub 1.7.2

- Catalogue: Free Bags, Free QoL and Free Data Bars pages updated (bag slots, reagent bag and keyring; faster auto loot; side bar, block order and clicks, XP bar).
- With Free UI installed, the "Setup wizard" button and `/free setup` open Free UI's setup: one setup for the whole suite (the two windows used to set different things). Without Free UI, the wizard stays as it was and says what Free UI adds.

## Free Hub 1.7.1

- Free UI has its product page in the catalogue, with its gallery (modules, layout, game settings, interface scale).

## Free Hub 1.7.3

- **Menu font**: texts no longer flicker between the chosen font (Expressway…) and Arial Narrow when an addon repaints its options; the font is put back in the same frame.

## Free Hub 1.7.2

- Catalogue: Free Bags, Free QoL and Free Data Bars pages updated (bag slots, reagent bag and keyring; faster auto loot; side bar, block order and clicks, XP bar).
- With Free UI installed, the "Setup wizard" button and `/free setup` open Free UI's setup: one setup for the whole suite (the two windows used to set different things). Without Free UI, the wizard stays as it was and says what Free UI adds.

## Free Hub 1.7.1

- Free UI has its product page in the catalogue, with its gallery (modules, layout, game settings, interface scale).

## Free Hub 1.7.2

- Catalogue: Free Bags, Free QoL and Free Data Bars pages updated (bag slots, reagent bag and keyring; faster auto loot; side bar, block order and clicks, XP bar).
- With Free UI installed, the "Setup wizard" button and `/free setup` open Free UI's setup: one setup for the whole suite (the two windows used to set different things). Without Free UI, the wizard stays as it was and says what Free UI adds.

## Free Hub 1.7.1

- Free UI has its product page in the catalogue, with its gallery (modules, layout, game settings, interface scale).

## Free Hub 1.7.0

- `/rl` reloads the interface, like `/reload` (unless another addon already gives `/rl`).
- With Free UI installed, the setup wizard no longer opens by itself: Free UI's window (modules, layout, game settings) does the same in one go. The wizard stays in the sidebar and `/free setup`.
- Sidebar switches turn addons on or off for this character only, under its full name ("First Last"), and switching an addon back on works again. The state shown is this character's own (an addon off for this character no longer shows "on reload"). Free Hub says after the reload if the game did not take a change; `/free debug` shows the name used and each addon's state.
- **Sidebar**: a compact tree that fits without scrolling: groups (Interface, Combat, Group & guild, Tools) that fold with a click, small icons, names without "Free", the state ("loaded") and a switch per addon to turn it on or off; "Apply and reload" appears when something changed.
- **Setup wizard** for the whole Free suite: interface scale (sharp, pixel-perfect for your screen, or a 1080p look), the game settings most players change, the game's nameplates, and chat (with Free Chat: one window with tabs or separate windows placed for your screen). Every setting shows its current and recommended value and can be unticked; settings this client does not have are left out. Nothing changes until "Apply & reload".
- "Restore my settings" (first page of the wizard) puts back every setting the wizard changed.
- The wizard opens once by itself; afterwards: the new "Setup wizard" button under the Free Hub sidebar, or `/free setup`.
- The wizard finds your screen size even when the game does not report it (window size, resolution settings); if nothing answers, you pick your screen height in one click.
- "Apply & reload" and "Enable and reload" reload through a secure button: the game no longer blocks the reload.
- The catalogue lists the new Free addons: Free Chat, Free Data Bars, Free Bags, Free Tooltip, Free Nameplates, Free Threat and Free QoL.
- Any other installed Free addon now shows in the sidebar with its own name, icon and summary, even before Free Hub knows about it.
- The sidebar scrolls with the mouse wheel when the list is taller than the window.

## Free Hub 1.6.1

- Free Auras joins the catalogue: its product page (ready-made ForeverAuras packs, installed in one click) with its gallery shows even before you install it, with a link to its CurseForge page.

## Free Hub 1.6.0

- New "Menu font" setting at the bottom of the sidebar: shows the whole Free Hub window, including the options of every Free addon opened in it, in the font of your choice (each font previewed in the list), with a size offset (-3 to +3). Font previews and in-game elements keep their own fonts; an addon's options opened on their own keep Arial Narrow.

## Free Hub 1.5.6

- Free Minimap's product page: your quests and other addons' icons (Questie, RestedXP, TomTom…) on the region map.

## Free Hub 1.5.5

- Free Guild's product page: new gallery from in-game screenshots (roster, stats, rules, queue).

## Free Hub 1.5.4

- On a fresh install the window now opens in the middle of the screen (it could open off screen on smaller monitors).
- Product pages: Free Swing's class tag is shown whole, and the descriptions follow the latest versions of the Free addons (combo point styles and pet happiness in Free Unit Frames, Stats and Raids in Free Guild, free positioning in Free Minimap, Custom message in Free LFG).
- The sidebar no longer creates a hidden extra entry for Free Hub itself.

## Free Hub 1.5.3

- Version 1.5.3, as published on CurseForge.

Older versions: see the file list on CurseForge.
