# BANZAI UI - EllesmereUI edition

BANZAI UI by HARDKORH on EllesmereUI: the BANZAI composition, bamboo chassis, BANZAI Weave health bars,
identity art, Cast History and the bottom information strip, drawn over and around EllesmereUI's own frames.
For World of Warcraft Retail.

BANZAI UI comes in two framework editions. **Choose one.**

| Edition | Framework | Addon folders |
|---|---|---|
| BANZAI UI - ElvUI | ElvUI | `BushidoPrivateCompat`, `BushidoPrivateRestore` |
| **BANZAI UI - EllesmereUI** (this one) | EllesmereUI | `BanzaiEllesmere` |

Do not run ElvUI and EllesmereUI together, and do not enable both BANZAI editions on one character.

## What you need

| Addon | | Notes |
|---|---|---|
| **EllesmereUI** | required | The framework: the official release **9.9.6 or newer**. Not included. BANZAI changes none of its files. |
| Details! | optional, recommended | The DAMAGE / HEALING meters. Without it, EllesmereUI's own meter stands in the DAMAGE frame. |
| BanzaiSland | optional, recommended | The top-centre island; its launcher opens BANZAI's settings. |

No custom or unreleased EllesmereUI build is needed. Where EllesmereUI has a gradient border of its own on Player, Target and Focus (builds newer than 9.9.6), BANZAI uses it; on 9.9.6 BANZAI draws the same lime-to-purple border itself.

Nothing else is needed. ElvUI, Eltruism, JiberishMedia, JiberishIcons, mMediaTag, Baganator and
MinimapButtonButton are **not** used by this edition.

## Install

1. Install EllesmereUI.
2. Install BANZAI UI - EllesmereUI edition: the folder `BanzaiEllesmere` goes into
   `World of Warcraft\_retail_\Interface\AddOns\`.
3. Optional: install BanzaiSland.
4. Optional: install Details!.
5. Log in.
6. Open BANZAI: type `/banzai`, or EllesmereUI's options > **BANZAI**, or the BANZAI half of the BanzaiSland launcher.
7. Press **Apply BANZAI**.
8. Accept the reload.

BANZAI writes into an EllesmereUI profile of its own, named **BANZAI**. Your own profile is not changed.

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

`/banzai` opens them, as a section of EllesmereUI's own options.

| Page | What is there |
|---|---|
| HOME | Status and prerequisites; Apply BANZAI, Restore Pre-Banzai, Remove the BANZAI profile |
| APPEARANCE | **Unit frame layout: BANZAI Classic or BANZAI Split**; frame gradient and intensity; bar texture (BANZAI Weave / BANZAI Smooth); border, border scale; material (Glass / Solid / Hardkorh Parchment), glass opacity, parchment brightness; the BANZAI logo, the combat logo, the targeted nameplate |
| UNIT FRAMES | Health, resource and spec texts, the health number size; cast bars, spell name, timer, cast colours; the BANZAI Split positions and scales, party style and enhanced nameplate; the BANZAI Classic bundles, art size, width, height and spread; the Target-of-Target size; identity circles |
| ACTION BARS | Button style, size, spacing, border intensity, keybind and count size |
| COOLDOWN BARS | BANZAI's own offensive / defensive cooldown bars: scale, opacity, place, how many, which spells |
| PANELS | Chat, Details and its meter style, minimap and zone name, tracker, BUFFS (rows, size, place), Cast History, the bottom panel (height, text sizes, tooltips) |
| FONTS | Display font (ten choices; every font file is inside BANZAI), display size, the font preview window |
| PREVIEW | The unit frame preview: sample frames of every kind in either layout, DPS / HEALER, sixteen states - all labelled sample data |
| AFK SCREEN | The BANZAI AFK screen: model, rotation, opacity, branding, what it shows; a preview |
| SYNC | The master set and the transfer text: preview, take, roll back |
| ABOUT | Version, credits, licences |

A change that EllesmereUI's frames need a reload for offers one. Changing the layout or any other choice
never touches your own EllesmereUI profile.

## Not in this edition

Every option of the ElvUI edition that EllesmereUI can carry is here. What is not: window skins and the
tooltip skin (EllesmereUI's own are used), the role layouts that move ElvUI's frames (party and raid frames are
placed with EllesmereUI's Unlock Mode), and BANZAI arena enemy frames with their trinket circles (EllesmereUI
has no arena enemy frames: the game's own are used as they are).

## Commands

`/banzai` opens the settings (`/banzaie` always works, also beside other BANZAI addons).
`/banzaie status` prints the version and state. `/banzai preview`, `/banzai fonts` and `/banzai afk` show the
unit frame preview, the font preview and the AFK screen preview.

Credits and licences: [CREDITS.md](CREDITS.md). Changes: [CHANGELOG.md](CHANGELOG.md).
