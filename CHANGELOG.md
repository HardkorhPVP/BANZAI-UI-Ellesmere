# BANZAI UI - EllesmereUI edition: changes

Website: https://hardkorhpvp.cloud (BANZAI UI: https://hardkorhpvp.cloud/banzai/) · Discord: https://discord.gg/edwwzTbWBd

## 1.2.0 - 2026-12-13

BANZAI UI now runs on World of Warcraft Retail 12.1.7 and on WoW Forever, is checked against EllesmereUI 10.1.3, and BanzaiSland now comes in the same download.

### Changed

**Retail 12.1.7 and EllesmereUI 10.1.3**

- Ready for Retail patch 12.1.7 (and 12.1.5).
- Checked against EllesmereUI 10.1.3, its newest public release: every EllesmereUI setting BANZAI uses is still there under the same name, so nothing in your setup changes. EllesmereUI 9.9.6 or newer still works.

**WoW Forever**

- The same download now runs on WoW Forever too, with an EllesmereUI release that supports it (10.1.3). BANZAI knows it is on WoW Forever from EllesmereUI itself, or from the game's version.
- The class resource bar follows your class and the talent tree with the most points, in the art of the matching Retail specialisation: Warriors (Rage) and Rogues (Combo Points) in every tree, Feral Druids (Combo Points), and Restoration Druids, Fire and Frost Mages, Discipline and Holy Priests and Restoration Shamans (Mana). Combo points count on your current target.
- Every other class and talent tree keeps EllesmereUI's own resource display, and `/banzaie resource` says why. While BANZAI draws your resource, EllesmereUI's class power pips above the Player health bar are put away so it is never shown twice; switching BANZAI's resource bar off, or **Restore Pre-Banzai**, gives them back.
- What the Forever game does not have is left out: the info bar shows your talent tree where Retail shows your specialisation, and has no conquest, mastery or versatility there.
- `/banzaie forever` lists every BANZAI feature with ON or OFF on the game you are playing, and why. `/banzaie status` says when you are on WoW Forever.
- The automatic setup at login and the one-UI-per-character question work on WoW Forever as on Retail.
- WoW Forever support is new and has not been tested in the live game yet. Tell us on Discord what you see.

**BanzaiSland included**

- BanzaiSland 1.1.0, the top-centre island, now comes in the download as a second folder, `BanzaiSland`, beside `BanzaiEllesmere` - exactly its own release. It runs on Retail and on WoW Forever.
- Its launcher opens BANZAI's settings, and `/banzaie status` says whether BanzaiSland is loaded and holds the launcher. If you do not want the island, switch BanzaiSland off in the game's AddOns list.
- If you also had the standalone BanzaiSland from CurseForge or WowUp, you can remove that entry - your settings are kept. If BanzaiSland goes missing after that, update or reinstall BANZAI UI.

**Where to find BANZAI**

- Website: https://hardkorhpvp.cloud/banzai/ - Discord: https://discord.gg/edwwzTbWBd

## 1.1.2 - 2026-12-12

BANZAI now sets itself up on every character that has it enabled: no `/banzai apply` at login. Play BANZAI UI on some characters and Saybrr UI on others - one UI per character.

### Changed

**Setup at login**

- The first login sets BANZAI up by itself: it makes its own EllesmereUI profile and asks once - **Reload now**. Pressing **Apply BANZAI** is no longer an install step.
- Every later login and `/reload` keeps BANZAI on, on every character that has it enabled - no command.
- If EllesmereUI's own first-run setup is still to come, finish it first: BANZAI sets itself up at the next login.
- **Restore Pre-Banzai** still means off: BANZAI stays off until you apply it again. EllesmereUI profiles tied to your specialisation are left alone.
- `/banzaie autoapply on | off` switches the automatic setup (on by default; off is the 1.1.1 way, Apply BANZAI by hand).
- `/banzaie status` shows the automatic setup and which UI this character plays.

**One UI per character**

- When BANZAI UI and Saybrr UI are both enabled on a character, BANZAI asks once: **Use BANZAI on this character** or **Keep Saybrr**. It turns the other one off for that character only, then reloads.
- `/banzaie switch` moves the character you are on to the other UI. Never in combat, and your other characters keep their own UI.

### Fixed

- Characters no longer lose the BANZAI look after another EllesmereUI profile became active. EllesmereUI keeps one active profile for your whole account, so Saybrr UI, another EllesmereUI-based UI or a profile change on another character left BANZAI off at every login until `/banzai apply`. BANZAI now makes its own profile active again as it loads, before EllesmereUI builds its frames - no command, no reload, one line in chat.

## 1.1.1

The first public update since 1.0.1. It brings everything of 1.1.0 (below; 1.1.0 was not released on its own) and gives every specialisation its own resource-bar art.

### Changed

**Player frame & resources**

- Every one of the 40 specialisations now has its own resource-bar art, and every frame is the same size as the Arcane frame. Specs that already had their own art keep it.
- Death Knight: blood-red bone (Blood), icy runes (Frost) and rotting green (Unholy).
- Demon Hunter: fel fire and tattoo runes (Havoc), a spiked frame with soul-flame orbs (Vengeance) and a void frame with tendrils (Devourer).
- Druid: a torn-hide frame around the claw combo points (Feral) and a bear-hide frame with a solid red Rage fill (Guardian).
- Evoker: the teal base, with the dragon-scale coils at the ends red with fire (Devastation), green with leaves (Preservation) or bronze with hourglasses (Augmentation).
- Hunter: a fur mantle, pelts and claws (Beast Mastery) and spear and hatchet (Survival). Marksmanship's trough icons now sit on the frame, not over the number.
- Mage: Arcane's charge orbs glow when lit, and Frost has an icy frame.
- Monk: Brewmaster's Stagger is amber, then yellow from 30 % and red from 60 % of your health, with no "0" when there is none. Windwalker has wind swirls, fist wraps and jade Chi orbs.
- Paladin: Retribution's shields glow gold when lit, Holy has radiant wings and Protection has shield and steel.
- Priest: Holy is gold and white, distinct from Discipline. Shadow has void tentacles, a purple Insanity fill and its own emblem in the Shotokan Split hub.
- Rogue: rope and coins (Outlaw) and shadow smoke (Subtlety).
- Shaman: all three are rebuilt at the standard size, with the frame on both halves of Shotokan Split: storm and lightning (Elemental), totems and wolf pelts (Enhancement) and water and tide (Restoration).
- Warlock: no spec has the thin line along the bottom of its trough any more. Demonology has horns and fel green, and Destruction has chaos fire with orange-red shards.
- Warrior: Arms' rope knot is moved off the Rage fill. Fury has blood red and axes, and Protection a shield wall and steel.
- An empty bar shows a dim version of the spec's own fill, never flat black. Empty pips stay in their own colours, dimmed.
- The resource number sits at the outer end of the resource bar.
- A new Shotokan Split option sets the emblem gap: the gap as in 1.1.0 (default) or touching (`/banzaie frame emblem gap | touch`).

### Fixed

- BANZAI does not start beside SuperVillian: Midnight Effect UI, because both dress the same EllesmereUI frames. One line in chat says so.

## 1.1.0 (part of 1.1.1)

Every 1.1.0 change since 1.0.1. A new install starts in the look below; an update from 1.0.x keeps every choice you saved.

### Added

**Player frame & resources**

- Class resource bars in BANZAI's own art for every class and all 40 specialisations, following your specialisation without a reload.
- Pips for Runes, Combo Points, Holy Power, Soul Shards (with Destruction's fragments), Chi, Arcane Charges, Essence, Soul Fragments, Icicles and Maelstrom Weapon, and a framed bar for Mana, Rage, Focus, Energy, Fury, Insanity, Maelstrom, Astral Power and Stagger.
- Three new Player layouts: Shotokan, Shotokan Ghost (a faded class icon behind the bars) and Shotokan Split.
- Shotokan Split puts your health bar on the left, your class emblem in the middle and your class resource on the right, with your name and specialisation under the row.
- The Shotokan Split cast bar stands above or below the row (`/banzaie frame castbar above | below`).
- A pip row shows your mana, energy or runic power as a thin strip inside its own frame, or in a small frame of the same art below it (`/banzaie resource strip inside | below | off`).
- Player bar choices: health in your class colour or BANZAI pink, the bar fill (slashes and class art, slashes, or clean), and the class frames or a neutral BANZAI frame.
- The resource bar style can be BANZAI's own art or EllesmereUI's own Resource Bars, untouched.

**Targeting & nameplates**

- A BANZAI target marker: a pulsing ring with a dark outline and an arrow above your target's nameplate, in six colours.
- Three arrow styles: chevron, arrowhead and block arrow (`/banzaie target arrowstyle`).
- Your focus gets a thinner ring in a colour of its own and a small diamond.
- The target's and the focus' rings also mark the game's arena enemy frames.
- The target's nameplate is drawn at 150 % and every other plate fades to 55 % while you have a target, with thicker nameplate health bars and enemy players in class colour.
- `/banzaie target test` tells you which profile is active, whether your target has a nameplate, who draws it and where the marker stands.

**Panels & meters**

- The BANZAI Weave meter style: Details! rows in class colour on the unit frames' material, six even rows in both windows, with class and specialisation icons.
- DAMAGE and HEALING start afresh with a new arena match or round, a battleground or a new instance (`/banzaie meter autoreset on | off`, `/banzaie meter reset`).
- The CONQUEST tooltip shows what you earned this season and this week against their caps, and what you can spend now.
- Weapon token progress on the CONQUEST tooltip against the amount you set (`/banzaie conquest weapon <amount>`).

**Options**

- A Class Resource page: scale 50 - 200 % with size presets, a switch per class and hide out of combat; the bar moves in EllesmereUI's Unlock Mode as "BANZAI Class Resource".
- Target Visibility and Player Bars sections on the Appearance page.
- `/banzaie reloadprompt on | off` turns the reload question into a chat line.

**Under the hood**

- Saybrr UI and Saybrr SaipheR are listed among the addons BANZAI does not run beside.

### Changed

**Player frame & resources**

- A new install starts in Shotokan Split with the class art on every specialisation, slashed class-colour health and the class art's own fill in the resource bar.
- The health fill now reaches the frame's inner border on all 40 specialisations: under the art on the open frames, cut to the painted channel by a mask on the pip frames.
- With BANZAI's resource bar showing your power, the BANZAI Split Player frame shows health only (`/banzaie resource splitpower on` keeps the old resource half).
- A very light class colour (Priest white, Rogue yellow) is drawn a little darker so the white numbers always stand out.
- A frame too narrow for a readable bar (the Enhancement Shaman's health bar) uses a neutral BANZAI frame instead.
- Your name under the Shotokan frames is never cut, and a long specialisation name is shortened cleanly.
- Class emblems are drawn from a texture of the size they are shown at, so they stay crisp.

**Targeting & nameplates**

- The target glow is red by default, with a slimmer ring, a softer pulse and a smaller bob of the arrow.
- Apply BANZAI turns the game's enemy nameplates on out of combat, and BANZAI tells you once a session when they are off (`/banzaie target plates on | off`).

**Panels & meters**

- A new install has the slimmer bamboo (border scale 0.7), a 62 % bottom bar with larger text, and Cast History off.
- The OBJECTIVES tracker has a place of its own under BANZAI's minimap.
- Inside BANZAI's meter frame Details' own skin art, round icon and title text are put away; Restore Pre-Banzai gives them back.
- Details windows 3 and up are closed while BANZAI's meter frame stands (`/banzaie meter extra on` allows them).

**Options**

- BANZAI's twelve settings pages are rows of EllesmereUI's left-hand menu under BANZAI, and every page fits the window at 1920 and 2560 wide.
- The reload question appears only after a change of yours that needs it, never at a login or a /reload.
- A new install shows the health number at size 19 and, in BANZAI Classic, Player and Target 18 further apart without the bamboo bundles.

**Under the hood**

- BANZAI listens only to your own units' events, no longer polls the meters every second and does less work among many nameplates.

### Fixed

**Player frame & resources**

- The Player health fill no longer shows square corners and a dark gap inside its frame.
- The Shotokan health bar stays between the frame's end posts and rails on every frame art.

**Targeting & nameplates**

- The target marker now shows in arenas where the enemies' nameplates are the game's own.

**Panels & meters**

- A Lua error after battlegrounds (a secret width on a Details frame): BANZAI no longer touches Details while its sizes are secret.
- BUFFS keeps its frame and OBJECTIVES its place after a /reload.
- Details' own title text no longer shows a second time under the DAMAGE and HEALING titles.
- The two stray Details windows above the meters are gone.
- DAMAGE is always on the left and HEALING on the right, whichever Details window shows which.

**Options**

- The settings pages no longer run off the side of the EllesmereUI window.
- No reload question at every login.

### Removed

**Player frame & resources**

- The plain power strip that hung under a pip frame (now inside the frame, or in a small frame of the same art).

**Targeting & nameplates**

- The flat triangle arrow as the default (it stays on offer as the block arrow).

**Options**

- The row of twelve tabs across the top of BANZAI's settings.

### Known issues

**Player frame & resources**

- An update from 1.0.x keeps your saved layout: choose Shotokan Split under Appearance or with `/banzaie frame shotokansplit`.
- Where the game withholds Icicles or Stagger from addons, the Frost Mage and Brewmaster frames show Mana or Energy instead.
- The Devourer Demon Hunter's frame shows Fury; its Soul Fragments are not drawn in BANZAI's frame.
- A client that refuses the mask textures draws the pip frames' health fill as a rectangle.

**Targeting & nameplates**

- With enemy nameplates off there is no plate for the target marker.

**Panels & meters**

- A meter reset clears everything Details counted: earlier matches are not kept in its history.
- Details can still raise its own secret-number error from its tooltip or its own resizing.

## 1.0.1

- Works with the official EllesmereUI 9.9.6 release: where EllesmereUI has no gradient border of its own on
  Player, Target and Focus, BANZAI draws the same lime-to-purple border itself. On a newer EllesmereUI that has
  one, EllesmereUI's own is used.

## 1.0.0

The first release of BANZAI UI on EllesmereUI.

- **Two unit frame layouts: BANZAI Split and BANZAI Classic**, chosen under APPEARANCE. Split is the default.
- **Apply BANZAI / Restore Pre-Banzai.** BANZAI lives in an EllesmereUI profile of its own; your profile is
  never written, and Restore returns to it.
- **Unit frames.** Player, Target, Focus, Target of Target, Pet and Boss in the BANZAI composition with
  the identity art; BANZAI Weave health with a dark textured depleted side; party and raid health in the
  same material. EllesmereUI's secure frames stay the gameplay authority.
- **Casts and action bars.** BANZAI cast presentation; the compact central action-bar composition with the
  BANZAI button border. Bindings, paging, cooldowns and proc glows are EllesmereUI's.
- **CHAT.** Bamboo chassis; the channel names stand whole on the top rail in the title's font, the selected
  one bright, the others dimmed. They are the game's own tabs: click, right-click and drag work as always.
- **DAMAGE / HEALING.** Details! in two aligned bamboo frames, when Details! is installed.
- **BUFFS, Cast History, OBJECTIVES, Minimap.** BANZAI presentation around EllesmereUI's own modules.
  EllesmereUI stays the one minimap-button collector.
- **Bottom information strip** with real data and tooltips.
- **BanzaiSland** (optional): its launcher opens BANZAI's settings.
- **Cooldown bars.** Your own offensive and defensive cooldowns as dark bars beside the action bars.
- **Unit frame preview.** Sample frames of every kind, in either layout, for DPS or HEALER, in sixteen
  states - to set everything up without a group or a fight.
- **AFK screen.** The BANZAI AFK screen, with its preview.
- **BANZAI logo, combat logo, targeted nameplate, identity circles, party style.**
- **Settings** in BANZAI's own grouping: appearance, unit frames, action bars, cooldown bars, panels, fonts
  (ten display fonts, all inside BANZAI), preview, AFK screen, sync.
- **Sync**: your BANZAI choices as a master set and as a transfer text, with preview and roll back.

Works with the official EllesmereUI 9.9.6 release and newer: the gradient border on Player, Target and Focus is
EllesmereUI's own where it has one, and BANZAI's own where it has none.

Not part of this edition: window skins and the tooltip skin (EllesmereUI's own), ElvUI's role layouts, and
BANZAI arena enemy frames with trinket circles (EllesmereUI has none: the game's own are used).
