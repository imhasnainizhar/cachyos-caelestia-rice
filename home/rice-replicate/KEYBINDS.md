# Keyboard shortcuts — Hasnain's CachyOS laptop (Hyprland 0.57 + Caelestia)

Omarchy-style layer added 2026-12-08. Files: `~/.config/caelestia/hypr-omarchy-binds.lua` (all the Omarchy binds),
`~/.config/caelestia/hypr-windows.lua` (gestures, minimize/restore), loaded from `hypr-user.lua`.
Super = the Windows/Command key. Spaces (workspaces) are no longer capped at 3: add/remove them in the overview, Super+1…9 reach them.
Omarchy reference: github.com/basecamp/omarchy (`default/hypr/bindings/*`, `config/hypr/bindings.conf`).
Press **Super+Ctrl+K** to read this sheet in a terminal.

## Launch apps
| Keys | Action |
|---|---|
| Super (tap) / **Super+Space** | App launcher (Caelestia) |
| **Super+Return** | Terminal (kitty) |
| **Super+Shift+B** or **Super+Shift+Return** | Brave |
| **Super+Shift+Alt+B** | Brave private window |
| **Super+E** | Thunar (files) |
| **Super+Alt+M** | Spotify (opens on workspace 3) |
| Super+M | Jump to the Spotify workspace (3) / back |
| **Super+Shift+A** | Claude desktop |
| **Super+Shift+Alt+A** | Grok (Brave app window) |
| Super+W | Chrome (kept) |
| **Super+Ctrl+T** | btop (Activity) |
| **Super+Ctrl+A** | Audio controls (pwvucontrol) |
| **Super+Ctrl+W** | Wi-Fi (nmtui) |
| **Super+Ctrl+B** | Bluetooth (bluetoothctl) |
| **Super+Ctrl+K** | This cheat sheet |

## Windows
| Keys | Action |
|---|---|
| Super+Q | Close window |
| **Super+T** | Toggle floating |
| **Super+J** | Toggle split (dwindle) |
| Super+F | Fullscreen |
| **Super+Ctrl+F** | Tiled fullscreen (keeps bar, app thinks it is not fullscreen) |
| Super+Alt+F | Maximize with border ("full width") |
| **Super+O** | Pop out: float + pin + centre (press again to undo) |
| Super+P | Pin window (always on top) |
| **Super+G** / **Super+Alt+G** | Toggle window group / move window out of group |
| Super+Arrows | Move focus |
| Super+Shift+Arrows | Move tiled window / snap floating window (left/right halves, up = maximize) |
| Super+- / Super+= | Shrink / grow window width (Super+Shift+- / = for height; Super+Alt+Arrows too) |
| Super+Left-drag / Right-drag | Move / resize with the mouse |
| Alt+Tab, Shift+Alt+Tab | Cycle windows (only on floating workspaces, as before) |
| Super+Shift+F | Toggle floating-workspace mode (title bars + snap layouts) |

## Minimize (Hyprland has no native minimize)
| Keys | Action |
|---|---|
| **3-finger swipe down** | Minimize the focused window (never closes anything) |
| **Super+Shift+M** | Restore the last window minimized FROM THE CURRENT workspace |
| Click the dock icon | Restore a minimized window (shown dimmed in the dock) |
| 4-finger grid / Super+Tab | Minimized windows of this workspace appear dimmed; click one to restore it |
| Title-bar "minimize" button | Same minimize (floating windows) |
| `hypr-minimize minimize [0xADDR]`, `restore-last`, `restore 0xADDR`, `list` | Command line |

State: `~/.local/state/caelestia/minimized` (address, origin workspace, time). Windows wait in the hidden `special:minimized` workspace and are tagged `minimized-from-<ws>`.

## Spaces (workspaces)
| Keys | Action |
|---|---|
| Super+1 … 9 | Go to space |
| **Super+Shift+1 … 9** | Move window to workspace **and follow it** |
| **Super+Shift+Alt+1 … 9** | Move window there silently (stay here) |
| Super+Alt+1 … 9 | Move window there and follow (Caelestia, same as Super+Shift+N) |
| **Super+Ctrl+Tab** | Former workspace |
| Super+Scroll, Super+PageUp/PageDown, Ctrl+Super+Left/Right | Previous / next workspace |
| **Super+Tab** / Super+Shift+Tab | Spaces overview: apps box at the top centre, row of spaces at the bottom |
| Super+S | Scratchpad (hidden workspace) show / hide |
| Super+Alt+S | Send window to scratchpad |
| Super+D / Super+R | Caelestia special workspaces (communication / todo) |
| Ctrl+Shift+Esc | System monitor workspace |

## Spaces overview (Super+Tab / 4-finger swipe)
| Action | What it does |
|---|---|
| Top-centre box | Apps of the selected space ("n apps"), centred; scrolls vertically. Minimized apps dimmed; click an app to focus/restore it |
| Bottom row | One tile per space (app icons + count); scrolls sideways (wheel or drag). Click a tile to switch to it |
| Tab / Shift+Tab, ←/→, H/L, 1–9 | Select a space (applied on Super release, or right away if Super isn't held) |
| **Ctrl+H** | Hide / unhide the hovered space (else the selected one): its preview and apps are hidden and the tile collapses. Remembered across restarts |
| **+** tile | New space (and go to it) |
| **×** on a space (hover) | Close all its apps (gracefully, so apps can ask to save), remove the space, shift later spaces down, go to the neighbour. If an app refuses to close, the space is kept and you get a notification |
| Esc / click outside | Close the overview |

State: `~/.local/state/caelestia/spaces.json` (count, hidden). The bar's space count follows automatically (`~/.local/bin/caelestia-spaces-sync`).
IPC: `qs -c overview ipc call overview open|close|create|hide <n>|remove <n>|spaces`.

## Touchpad
| Gesture | Action |
|---|---|
| 3-finger swipe left / right | Switch workspace (follows your fingers) |
| 3-finger swipe up | Maximize / restore the window under the pointer |
| 3-finger swipe down | **Minimize** the focused window |
| 4-finger swipe up / down | Open / close the overview |

## Screenshots, capture, clipboard
| Keys | Action |
|---|---|
| Print | Screenshot (Caelestia) |
| Super+Shift+S | Region screenshot (freeze); Super+Shift+Alt+S = region |
| **Super+Print** | Colour picker (Super+Shift+C works too) |
| **Alt+Print** | Screen recording (Caelestia; Ctrl+Alt+R also) |
| **Super+C / Super+V / Super+X** | Universal copy / paste / cut (works in terminals too) |
| **Super+Ctrl+V** | Clipboard history manager |
| Super+Alt+V | Delete clipboard entry |
| Super+. | Emoji picker |

## System
| Keys | Action |
|---|---|
| Super+L / **Super+Ctrl+L** | Lock screen |
| Super+Alt+L | Restore lock |
| **Super+Escape** / Ctrl+Alt+Delete | Session menu (shutdown / reboot / logout) |
| Super+Shift+L | Sleep |
| Super+N | Notification sidebar |
| Super+K | Show all Caelestia panels |
| **Super+Ctrl+Alt+T** | Show time (12-hour) |
| **Super+Ctrl+Alt+B** | Show battery |
| Super+Alt+W | Toggle live wallpaper |
| Ctrl+Super+Shift+R / Ctrl+Super+Alt+R | Kill / restart the Caelestia shell |

## Media & brightness keys
| Keys | Action |
|---|---|
| Volume / mute / mic-mute / brightness keys | Caelestia (with on-screen indicator) |
| **Alt+Volume up/down** | 1 % precise volume |
| **Alt+Brightness up/down** | 1 % precise brightness |
| **Shift+Brightness up/down** | Maximum / minimum brightness |
| Play/Pause/Next/Prev, Ctrl+Super+Space / = / - / Backspace | Media control (Caelestia) |

---

## Clashes between Omarchy and the existing setup — what won
| Key | Omarchy | Existing here | Now |
|---|---|---|---|
| Super+W | Close window | Chrome | **Chrome kept**; close is Super+Q |
| Super+T | Toggle floating | Caelestia terminal | **Float toggle** (terminal = Super+Return) |
| Super+L | Cycle layout | Lock | **Lock** (your choice) |
| Super+Tab / Shift+Tab | Next / previous workspace | Overview | **Overview kept** |
| Super+Shift+M | Music (Spotify) | Caelestia volume mute | **Restore minimized** (mute = the mute key; Spotify = Super+M / Super+Alt+M) |
| Super+Shift+F | File manager | Floating-workspace toggle | **Floating-workspace toggle kept**; Thunar = Super+E |
| Super+Shift+N | Editor | (alias for restore-last) | **Unbound** (no editor installed); alias removed |
| Super+C / V / X | Universal copy / paste / cut | Editor / clipboard history / resize | **Universal copy/paste/cut**; history moved to Super+Ctrl+V |
| Super+K | Show key bindings | Caelestia show panels | **Panels kept**; cheat sheet = Super+Ctrl+K |
| Super+P | Pseudo-tile | Pin | **Pin kept** |
| Super+Comma | Dismiss notification | Group toggle | **Group toggle kept** (also Super+G) |
| Super+Shift+Arrows | Swap window | Move window / snap | **Move/snap kept** |
| Super+Alt+Arrows | Move into group | Resize window | **Resize kept** |
| Super+Shift+1-9 | Move window and follow | Caelestia silent move | **Follow** (silent = Super+Shift+Alt+1-9) |
| Ctrl+Alt+Delete | Close all windows | Caelestia session menu | **Session menu kept** |
| Alt+Tab | Cycle windows on every workspace | Only on floating workspaces | **Floating-only kept** |
| Super+Shift+Tab | Previous workspace | Overview back | **Overview kept** |
| Super+Shift+C | Calendar web app | Colour picker | **Colour picker kept** |

Not mapped from Omarchy (no equivalent installed): theme/background menus, nightlight, idle toggle, dictation, transcode,
reminders, OCR capture, window transparency/gap toggles, zoom, keyboard-backlight keys (no backlight device).
