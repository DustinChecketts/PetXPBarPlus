# Pet XP Bar Plus

Your Hunter has an XP bar. Why shouldn't your pet?

PetXPBarPlus adds a compact, customizable experience bar and level badge for your Hunter's pet, so you can track its progress without opening the Pet window. Designed to complement Blizzard's UI, it is lightweight and can also be positioned independently for custom unit-frame layouts.

## Features

- Live pet experience bar and current pet level.
- Rounded Blizzard-style XP bar border and Forever-style level badge.
- Centered XP percentage on mouseover by default, with an always-visible option.
- Independently configurable visibility, colors, dimensions, and level badge appearance.
- Drag, lock, and save the display's position between sessions.
- Native, scrollable addon settings with a Defaults button.

## Settings and customization

Open **Options > AddOns > PetXPBarPlus**, or type `/pxp options`.

### Visibility

| Option | Behavior |
| --- | --- |
| Show XP Bar | Enable or disable the experience bar. |
| Show Pet Level | Enable or disable the level badge independently. |
| Always Show XP Bar | Keep the enabled bar visible even when the pet has caught up to your Hunter's level or reached the level cap. |
| Always Show Pet Level | Keep the enabled level badge visible at the level cap. |

By default, the XP bar hides when the pet cannot earn experience due to its level, and the level badge hides at the level cap. The display requires an active Hunter pet.

### XP bar appearance

| Option | Choices |
| --- | --- |
| XP Bar Color | Forever purple (`#6C00BB`), Classic blue (`#0824A1`), or a custom color using the color picker. |
| Always Show XP Percentage | Off by default: hover over the bar to see its percentage. Enable to keep it visible whenever valid XP data is available and the bar is shown. |
| Percentage precision | Whole percent (67%) or one decimal place (67.4%). |
| Bar width | 30–300 UI units. |
| Bar height | 4–32 UI units. |
| Border thickness | 0–5; zero removes the border. |

Percentage text is centered inside the bar and can be displayed on hover even when the position is locked.

### Pet level appearance

| Option | Choices |
| --- | --- |
| Show badge background | Toggle the background independently of the level text. |
| Badge size | 12–64 UI units. |
| Level font size | 6–32. |
| Level Text Color | Choose a custom text color. |
| Horizontal offset | −100 to +100 relative to the bar. |
| Vertical offset | −100 to +100 relative to the bar. |

### Positioning and saved settings

1. Uncheck **Lock Position** or type `/pxp unlock`.
2. Left-drag the display to your preferred location.
3. Enable **Lock Position** or type `/pxp lock`.

Position and appearance settings are saved between sessions. **Reset Position** restores the default placement without resetting appearance settings. **Defaults** restores all display settings and position.

### Default appearance

| Setting | Forever | Classic |
| --- | --- | --- |
| XP color | Purple | Blue |
| Bar width × height | 102 × 9 | 46 × 8 |
| Border thickness | 1 | 1 |
| Badge size | 24 | 23 |
| Level font size | 10 | 10 |
| Badge background | On | Off |
| Level text color | White | Gold |
| Badge horizontal / vertical offset | −7 / −15 | +7 / 0 |
| XP percentage | Hover, whole percent | Hover, whole percent |

## Compatibility

- **WoW Forever:** Tested with v1.4.0.
- **EllesmereUI (Forever):** Tested with v1.4.0. Unlock and manually position the display, then customize its appearance to match your UI. Automatic alignment with replacement unit frames is not provided.
- **Classic Anniversary (TBC) and Classic Era:** Supported targets; v1.4.0 regression testing is not yet confirmed. Classic Era variants include Hardcore and seasonal clients where compatible.
- **Classic (MoP):** Not tested.

The display is independent of Blizzard's pet frame. When the native frame is available, it is used as a hint for default placement; otherwise, the display uses a screen-relative fallback. Other replacement UIs may work with manual positioning but have not been verified.

## Commands

| Command | Action |
| --- | --- |
| `/pxp` | List available commands. |
| `/pxp options` or `/pxp config` | Open settings. |
| `/pxp lock` | Lock the display. |
| `/pxp unlock` | Unlock for repositioning. |
| `/pxp reset` | Reset position. |
| `/pxp debug` or `/pxp diag` | Print client and pet XP diagnostics for troubleshooting. |

## Acknowledgements

Inspired by [PetXPBar](https://www.curseforge.com/wow/addons/petxpbar) by [weryis](https://legacy.curseforge.com/members/weryis/projects) and [PetXP](https://www.curseforge.com/wow/addons/petxp) by [waggz81](https://legacy.curseforge.com/members/waggz81/projects).

PetXPBarPlus is maintained by [StormtrooperTK421](https://discordapp.com/users/237746068844969994) on [GitHub](https://github.com/DustinChecketts/PetXPBarPlus). Please report bugs or suggest features through [GitHub Issues](https://github.com/DustinChecketts/PetXPBarPlus/issues).

[Download on CurseForge](https://www.curseforge.com/wow/addons/petxpbarplus).
