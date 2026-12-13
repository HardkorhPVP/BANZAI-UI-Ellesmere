# BANZAI UI - EllesmereUI edition

BANZAI UI by HARDKORH on EllesmereUI: the BANZAI composition, bamboo chassis, BANZAI Weave health bars,
identity art, class resource bar art for every specialisation, a target marker on the nameplates and the bottom
information strip, drawn over and around EllesmereUI's own frames. For World of Warcraft Retail and, from 1.2.0,
WoW Forever (one download for both). BanzaiSland, the top-centre island, comes with it.

BANZAI UI comes in two framework editions. **Choose one.**

| Edition | Framework | Addon folders |
|---|---|---|
| BANZAI UI - ElvUI | ElvUI | `BushidoPrivateCompat`, `BushidoPrivateRestore` |
| **BANZAI UI - EllesmereUI** (this one) | EllesmereUI | `BanzaiEllesmere` (and the included `BanzaiSland`) |

Do not run ElvUI and EllesmereUI together, and do not enable both BANZAI editions on one character.

## What you need

| Addon | | Notes |
|---|---|---|
| **EllesmereUI** | required | The framework: the official release **9.9.6 or newer** (checked against 10.1.3). On WoW Forever: a release that supports it (10.1.3). Not included. BANZAI changes none of its files. |
| Details! | optional, recommended | The DAMAGE / HEALING meters. Without it, EllesmereUI's own meter stands in the DAMAGE frame. |
| BanzaiSland | included (1.2.0) | BanzaiSland 1.1.0, the top-centre island, in its own folder in the download, exactly its own release; its launcher opens BANZAI's settings. Switch it off in the AddOns list if you do not want the island. |

No custom or unreleased EllesmereUI build is needed. Where EllesmereUI has a gradient border of its own on Player, Target and Focus (builds newer than 9.9.6), BANZAI uses it; on 9.9.6 BANZAI draws the same lime-to-purple border itself.

Nothing else is needed. ElvUI, Eltruism, JiberishMedia, JiberishIcons, mMediaTag, Baganator and
MinimapButtonButton are **not** used by this edition.

## Install

1. Install EllesmereUI.
2. Install BANZAI UI - EllesmereUI edition: the folders `BanzaiEllesmere` and `BanzaiSland` go into
   `World of Warcraft\_retail_\Interface\AddOns\` (on WoW Forever: that game's own `Interface\AddOns` folder).
3. BanzaiSland comes with it (from 1.2.0). If you also had the standalone BanzaiSland from CurseForge or WowUp, you
   can remove that entry - your settings are kept. If BanzaiSland goes missing after that, update or reinstall BANZAI UI.
4. Optional: install Details!.
5. Log in. BANZAI sets itself up: it makes its own EllesmereUI profile and asks once to reload
   (**Reload now**). If EllesmereUI shows its own first-run setup, finish that first: BANZAI sets itself up at the
   next login.
6. That is all. Every later login and `/reload` keeps BANZAI by itself, on every character that has it enabled - no
   command. (**Apply BANZAI** under `/banzai` - or EllesmereUI's options > **BANZAI** - still does the same by hand.)

BANZAI writes into an EllesmereUI profile of its own, named **BANZAI**. Your own profile is not changed.

EllesmereUI keeps one active profile for your whole account. If another UI or a profile choice on another character
made a different profile active, BANZAI makes its own profile the active one again when it loads, before EllesmereUI
builds its frames, and says so in one chat line. Not after **Restore Pre-Banzai** (BANZAI stays off until you apply
it again), and not when EllesmereUI ties a profile to your specialisation (BANZAI says how to change that). Turn this
off with `/banzaie autoapply off`.

## WoW Forever (from 1.2.0)

The same download runs on WoW Forever, with an EllesmereUI release that supports it (10.1.3). BANZAI knows it is on
WoW Forever from EllesmereUI itself, or from the game's version. There:

- the class resource bar follows your class and the talent tree with the most points, in the art of the matching
  Retail specialisation: Warriors and Rogues in every tree, Feral and Restoration Druids, Fire and Frost Mages,
  Discipline and Holy Priests, Restoration Shamans. Combo points count on your target. Every other class and tree
  keeps EllesmereUI's own resource display (`/banzaie resource` says why). While BANZAI draws your resource,
  EllesmereUI's class power pips above the Player health bar are put away, so it is never shown twice;
- what the Forever game does not have is left out: the info bar shows your talent tree where Retail shows your
  specialisation, and has no conquest, mastery or versatility;
- the automatic setup at login and the one-UI-per-character question work as on Retail;
- `/banzaie forever` lists every BANZAI feature with ON or OFF on the game you are playing, and why.

WoW Forever support is new and has not been tested in the live game yet: tell us on Discord
(https://discord.gg/edwwzTbWBd) what you see.

## One UI per character (BANZAI and Saybrr)

BANZAI UI and Saybrr UI both dress EllesmereUI's frames, so each character plays one of them; your characters may
play different ones. The game's AddOns list (per character) says which:

- If both are enabled on a character, BANZAI asks once: **Use BANZAI on this character** turns Saybrr UI off for
  that character only, **Keep Saybrr** turns BANZAI off for that character only. The interface reloads once.
- `/banzaie switch` moves the character you are on to Saybrr UI (or asks again). Nothing changes in combat, and
  your other characters keep their own UI.

A new install starts in the full BANZAI look: the **Shotokan Split** Player frame (health, class emblem and class
resource in one row), the class resource bar art of your specialisation with its own painted fill, the health fill
slashed in your class colour, every BANZAI panel, and a red ring with a chevron on your target's nameplate. An
update from 1.0.x keeps every choice you saved; choose Shotokan Split under APPEARANCE > Unit frame layout (or
`/banzaie frame shotokansplit`) for the new look.

The target marker stands on your target's nameplate: the game's enemy nameplates must be on (Ctrl-V). Apply BANZAI
turns them on, out of combat. Syndicator and Baganator are optional and not used by BANZAI; EllesmereUI lists
Baganator as conflicting with its own Bags module.

## Do not install together

- **ElvUI** (and its plugins: Eltruism, mMediaTag, BANZAI UI for ElvUI) - a second framework.
- **MinimapButtonButton** - EllesmereUI already collects the minimap buttons.
- **sArena** or another arena-frame addon - this edition supports the game's own arena frames only.
- Anything EllesmereUI itself reports as conflicting with one of its modules (other action bar, chat,
  nameplate or bag addons).

## Going back

**Restore Pre-Banzai** (same page, or `/banzai restore`) switches EllesmereUI back to the profile that was
active before and turns BANZAI's own surfaces off. Then you may disable or delete `BanzaiEllesmere`.

## Settings

`/banzai` opens them, as a section of EllesmereUI's own options: every page below is a row of its own under
**BANZAI** in the left-hand list.

| Page | What is there |
|---|---|
| HOME | Status and prerequisites; Apply BANZAI, Restore Pre-Banzai, Remove the BANZAI profile |
| APPEARANCE | **Unit frame layout: Shotokan Split (the default), Shotokan, Shotokan Ghost, BANZAI Split or BANZAI Classic**; PLAYER BARS (health colour, bar fill, frame art, cast bar place); TARGET VISIBILITY (target and focus rings, arrow and its style, glow colour, nameplate scale, opacity and height, enemy nameplates, arena frames); frame gradient and intensity; bar texture (BANZAI Weave / BANZAI Smooth); border, border scale; material (Glass / Solid / Hardkorh Parchment), glass opacity, parchment brightness; the BANZAI logo, the combat logo, the targeted nameplate |
| UNIT FRAMES | Health, resource and spec texts, the health number size; cast bars, spell name, timer, cast colours; the BANZAI Split positions and scales, party style and enhanced nameplate; the BANZAI Classic bundles, art size, width, height and spread; the Target-of-Target size; identity circles |
| ACTION BARS | Button style, size, spacing, border intensity, keybind and count size |
| COOLDOWN BARS | BANZAI's own offensive / defensive cooldown bars: scale, opacity, place, how many, which spells |
| CLASS RESOURCE | The class resource bar: BANZAI custom (BANZAI's own bar art, all 40 specialisations) or Normal (EllesmereUI's own Resource Bars); scale 50 - 200 % and size presets; per-class switches; hide out of combat. Move it in EllesmereUI's Unlock Mode ("BANZAI Class Resource") |
| PANELS | Chat, Details and its meter style (BANZAI Weave by default), the meter reset with every new match, minimap and zone name, tracker, BUFFS (rows, size, place), Cast History (off by default), the bottom panel (height, text sizes, tooltips) |
| FONTS | Display font (ten choices; every font file is inside BANZAI), display size, the font preview window |
| PREVIEW | The unit frame preview: sample frames of every kind in either layout, DPS / HEALER, sixteen states - all labelled sample data |
| AFK SCREEN | The BANZAI AFK screen: model, rotation, opacity, branding, what it shows; a preview |
| SYNC | The master set and the transfer text: preview, take, roll back |
| ABOUT | Version, credits, licences |

A change of yours that EllesmereUI's frames need a reload for offers one (`/banzaie reloadprompt off`: a chat line instead). Changing the layout or any other choice
never touches your own EllesmereUI profile.

## Not in this edition

Every option of the ElvUI edition that EllesmereUI can carry is here. What is not: window skins and the
tooltip skin (EllesmereUI's own are used), the role layouts that move ElvUI's frames (party and raid frames are
placed with EllesmereUI's Unlock Mode), and BANZAI arena enemy frames with their trinket circles (EllesmereUI
has no arena enemy frames: the game's own are used as they are).

## Commands

`/banzai` opens the settings (`/banzaie` always works, also beside other BANZAI addons).
`/banzaie status` prints the version and state. `/banzai preview`, `/banzai fonts` and `/banzai afk` show the
unit frame preview, the font preview and the AFK screen preview. `/banzai resource` shows the class resource
bar's state; `/banzai resource custom`, `normal`, `scale 50-200`, `size small|normal|large|huge`,
`class <name> on|off`, `combat on|off` and `reset` change it. `/banzai target` shows how the target is made to
stand out; `scale 100-200`, `alpha 20-100`, `glow white|gold|lime|magenta|cyan|red`, `arrow on|off`,
`arrowstyle chevron|arrowhead|classic`, `plates on|off`, `height 12-40`, `arena on|off` and `on|off` change it;
`/banzai target test` says where the target's marker stands (the active EllesmereUI profile, whether the game's enemy
nameplates are on, the target's nameplate and who draws it, the marker's state). `/banzai meter` shows the meter's state; `reset` resets
it now, `autoreset on|off` switches the reset with every new match, `extra on|off` allows Details windows 3 and up.
`/banzai frame shotokansplit | shotokan | ghost | split | classic` chooses the Player layout, `castbar above|below`
the Shotokan Split cast bar's place. `/banzai frame health class|banzai`, `fill art|slashes|clean` and
`art class|neutral` choose the Player health colour, the bar fill (the slashes and the class art's painted fill - the
default -, the slashes with a clean resource bar, or clean), and the class frames or the neutral BANZAI frame.
`/banzai conquest weapon <amount>` shows weapon token progress on the CONQUEST tooltip.
`/banzai switch` moves this character between BANZAI UI and Saybrr UI (this character only, out of combat).
`/banzai autoapply on|off` switches the automatic setup at login (on by default).
`/banzai forever` lists every BANZAI feature with ON or OFF on WoW Forever, and why (on Retail: what changes there).

Website: https://hardkorhpvp.cloud/banzai/ - Discord: https://discord.gg/edwwzTbWBd

Credits and licences: [CREDITS.md](CREDITS.md). Changes: [CHANGELOG.md](CHANGELOG.md).
