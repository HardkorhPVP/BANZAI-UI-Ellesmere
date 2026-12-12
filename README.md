# BANZAI UI - EllesmereUI edition

![BANZAI UI - EllesmereUI Edition](store/media/hero-banner-banzai.png)

**BANZAI UI** by HARDKORH on **EllesmereUI**: neon bamboo panels around chat, meters, minimap and buffs, the
**Shotokan Split** Player frame with resource bar art of its own for every one of the 40 specialisations, slashed
class-colour health, a target you cannot lose, and a bottom information strip - applied in one click, undone in one click.

**Website:** [hardkorhpvp.cloud](https://hardkorhpvp.cloud) (BANZAI UI: [hardkorhpvp.cloud/banzai](https://hardkorhpvp.cloud/banzai/))
· **Discord:** [discord.gg/edwwzTbWBd](https://discord.gg/edwwzTbWBd)

> BANZAI UI comes in two editions. **Choose ONE.**
> - **BANZAI UI - EllesmereUI** (this page) - for EllesmereUI.
> - **BANZAI UI - ElvUI** - for ElvUI.
>
> Do not run ElvUI and EllesmereUI together, and do not install both editions for one character.

## What's new in 1.1.2

No more `/banzai apply` at login, and one UI per character.

- BANZAI sets itself up on every character that has it enabled: the first login makes its own EllesmereUI profile
  and asks once - **Reload now**; every later login and `/reload` keeps BANZAI on - no command.
- Fixed: characters no longer lose the BANZAI look after another EllesmereUI profile became active (EllesmereUI keeps
  one active profile for your whole account). BANZAI makes its own profile active again as it loads, before
  EllesmereUI builds its frames - one line in chat.
- One UI per character: BANZAI UI on some characters, Saybrr UI on others. Where both are enabled BANZAI asks once -
  **Use BANZAI on this character** or **Keep Saybrr** - and `/banzaie switch` moves the character you are on.
- `/banzaie autoapply on | off` switches the automatic setup (on by default); `/banzaie status` shows it and which UI
  this character plays. **Restore Pre-Banzai** still means off until you apply BANZAI again.

And from 1.1.1, the biggest update yet (1.1.0 was not released on its own; all of it is in 1.1.1):

- Every one of the 40 specialisations has resource bar art of its own - Shaman rebuilt, new frames for Death Knight,
  Frost Mage, Holy Priest and many more.
- **Shotokan Split** is the new default: health, class emblem and resource in one row, with Shadow's own emblem. The
  emblem can keep its gap (default) or touch the bars.
- Empty bars show a dim version of their own fill instead of flat black; the resource number sits at the outer end.
- Brewmaster's Stagger turns from amber to yellow to red as it rises.
- The health fill wraps the frame's border, slashed in your class colour.
- A red target glow and a chevron arrow on enemy nameplates.
- BANZAI's settings in EllesmereUI's left-hand menu; DAMAGE always on the left, HEALING on the right.
- BANZAI does not start beside SuperVillian: Midnight Effect UI (both dress the same frames); one chat line says so.

The full list: [CHANGELOG.md](CHANGELOG.md).

![All 40 specialisations in Shotokan Split](store/media/gallery-all-40-specs.png)

*All 40 specialisations in Shotokan Split, rendered from the addon's own art at in-game scale (numbers in a stand-in font).*

## What you get

- **Sets itself up / Restore Pre-Banzai.** BANZAI lives in an EllesmereUI profile of its own and sets it up at
  login on every character that has it enabled. Your profile is never written, and one button takes you back to it.
- **Five Player layouts**: Shotokan Split (default), Shotokan, Shotokan Ghost, BANZAI Split and BANZAI Classic, with
  BANZAI's identity art; BANZAI Weave health; party and raid in the same material.
- **Class resource bars** in BANZAI's own art for every specialisation: pips for Runes, Combo Points, Holy Power,
  Soul Shards, Chi, Arcane Charges, Essence, Soul Fragments, Icicles and Maelstrom Weapon; a framed bar for Mana,
  Rage, Focus, Energy, Fury, Insanity, Maelstrom, Astral Power and Stagger.
- **Target marker**: a pulsing ring and an arrow above your target's nameplate, the target's plate enlarged, the
  others faded; a focus marker; the same ring on the game's arena frames.
- **Action bars** in the compact BANZAI centre, with the BANZAI button border.
- **CHAT** in bamboo, the channel names along the top rail.
- **DAMAGE / HEALING** with Details!, in two aligned bamboo frames, fresh every match.
- **BUFFS, Cast History, OBJECTIVES, Minimap** in BANZAI presentation.
- **Bottom information strip** with real data and tooltips.
- **Cooldown bars, the unit frame preview, the AFK screen**, the BANZAI logo, identity circles.
- **BANZAI settings** in EllesmereUI's left-hand menu under BANZAI: appearance, unit frames, action bars, cooldown
  bars, class resource, panels, fonts (seven display fonts inside BANZAI, or EllesmereUI's own), preview, AFK
  screen, Sync, about.

EllesmereUI stays the framework: its secure unit frames, action buttons, auras, chat and profiles do the
work. BANZAI changes none of its files.

## Requirements

| Addon | |
|---|---|
| World of Warcraft **Retail** (Midnight, TOC 120000 - 120105) | required |
| **EllesmereUI** (official release 9.9.6 or newer) | required |
| Details! | optional, recommended (the DAMAGE / HEALING meters) |
| BanzaiSland | optional (the top-centre island and launcher) |

## Install

1. Install EllesmereUI.
2. Install BANZAI UI - EllesmereUI (CurseForge app, WowUp, or unzip so that the folder `BanzaiEllesmere` is in
   `World of Warcraft\_retail_\Interface\AddOns\`).
3. Optional: Details!, BanzaiSland.
4. Log in. BANZAI sets itself up and asks once to reload (**Reload now**). If EllesmereUI shows its own first-run
   setup, finish that first: BANZAI sets itself up at the next login.
5. That is all. Settings: type `/banzai` (or EllesmereUI options > BANZAI, or the BanzaiSland launcher).

Upgrading from 1.1.1? Nothing to do: every choice you saved is kept, and BANZAI sets itself up at your next login.
From 1.0.x: pick **Shotokan Split** under Appearance > Unit frame layout (or `/banzaie frame shotokansplit`) for the
new look.

BANZAI UI and Saybrr UI both dress EllesmereUI's frames, so each character plays one of them. If both are enabled on
a character, BANZAI asks once which one; `/banzaie switch` moves the character you are on to the other UI (never in
combat; your other characters keep their own UI).

## Do not install together

- ElvUI, its plugins, or BANZAI UI - ElvUI edition.
- SuperVillian: Midnight Effect UI (BANZAI does not start beside it).
- MinimapButtonButton (EllesmereUI already collects minimap buttons).
- sArena or another arena-frame addon.

Not part of this edition: window skins and the tooltip skin (EllesmereUI's own are used), ElvUI's role layouts,
and BANZAI arena enemy frames with trinket circles (arena uses the game's own frames).

## Pictures

Every class, every specialisation, full and empty (rendered from the addon's own art at in-game scale):

| | |
|---|---|
| ![Death Knight](store/media/gallery-class-death-knight.png) | ![Demon Hunter](store/media/gallery-class-demon-hunter.png) |
| ![Druid](store/media/gallery-class-druid.png) | ![Evoker](store/media/gallery-class-evoker.png) |
| ![Hunter](store/media/gallery-class-hunter.png) | ![Mage](store/media/gallery-class-mage.png) |
| ![Monk](store/media/gallery-class-monk.png) | ![Paladin](store/media/gallery-class-paladin.png) |
| ![Priest](store/media/gallery-class-priest.png) | ![Rogue](store/media/gallery-class-rogue.png) |
| ![Shaman](store/media/gallery-class-shaman.png) | ![Warlock](store/media/gallery-class-warlock.png) |
| ![Warrior](store/media/gallery-class-warrior.png) | ![Emblem: gap or touching](store/media/gallery-emblem-gap-touch.png) |

The BANZAI Split and BANZAI Classic layouts (1.0 screenshots, in combat):

![BANZAI Split](screenshots/01-hud-split.png)

![BANZAI Classic](screenshots/07-hud-classic.png)

| | |
|---|---|
| ![Player, cast bar, Cast History, action bars](screenshots/02-player-cast-actionbars.png) | ![Classic Player frame](screenshots/08-player-classic.png) |
| ![Target](screenshots/03-target.png) | ![BUFFS](screenshots/04-buffs.png) |

## Download

The newest release is on the [Releases](https://github.com/HardkorhPVP/BANZAI-UI-Ellesmere/releases/latest) page:
`BANZAI-UI-Ellesmere-<version>.zip`, with its SHA-256 and `release.json` beside it. WowUp can install it from this
repository's URL. CurseForge: [BANZAI UI - EllesmereUI Edition](https://www.curseforge.com/wow/addons/banzaiui-ellesmere-edition).

The addon's own documentation: [BanzaiEllesmere/docs/README.md](BanzaiEllesmere/docs/README.md) -
[changes](CHANGELOG.md) - [credits and licences](CREDITS.md).

The ElvUI edition lives at [HardkorhPVP/BANZAI-UI](https://github.com/HardkorhPVP/BANZAI-UI) (website:
[hardkorhpvp.cloud/banzai/elvui](https://hardkorhpvp.cloud/banzai/elvui/)).

## Website, Discord and GitHub

- **Website** - https://hardkorhpvp.cloud - HARDKORHPVP UIs: every UI, its downloads and pictures
- **BANZAI UI page** - https://hardkorhpvp.cloud/banzai/ - this edition: features, pictures and the download
- **Discord** - https://discord.gg/edwwzTbWBd - announcements, questions and quick help
- **GitHub** - https://github.com/HardkorhPVP/BANZAI-UI-Ellesmere - every release and its download
