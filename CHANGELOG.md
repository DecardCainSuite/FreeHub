## Free Hub 1.7.0 (in progress, not published)

- With Free UI installed, the setup wizard no longer opens by itself: Free UI's window (modules, layout, game settings) does the same in one go. The wizard stays in the sidebar and `/free setup`.
- Sidebar switches: each change is checked with the game's own state; on this server (names with a space) the game may refuse a change for one character, and Free Hub then says so after the reload.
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
