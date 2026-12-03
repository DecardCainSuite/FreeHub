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
