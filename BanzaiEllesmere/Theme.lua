--[[
	BANZAI UI - EllesmereUI edition - Theme.lua

	The BANZAI visual tokens, as BANZAI UI 1.5.3 defines them (Banzai Art, Theme.lua / FontBakeoff.lua):
	the lime / emerald / teal / violet / purple vocabulary, the bar textures (BANZAI Weave, BANZAI Smooth),
	the dark neutral surface of an empty bar, the panel materials, the cast colours, the display font.
	Tokens only: nothing here knows EllesmereUI.
]]
local _, ns = ...

local Theme = {}
ns.Theme = Theme

Theme.MEDIA = 'Interface\\AddOns\\BanzaiEllesmere\\media\\'
Theme.WHITE = 'Interface\\Buttons\\WHITE8X8'

Theme.COLORS = {
	lime = { 0.62, 1.00, 0.12 },
	emerald = { 0.00, 0.90, 0.42 },
	teal = { 0.00, 0.76, 0.72 },
	violet = { 0.56, 0.22, 1.00 },
	purple = { 0.62, 0.10, 0.86 },
	glass = { 0.015, 0.075, 0.045 }, -- very dark green
	hemp = { 0.56, 0.42, 0.24 },
	parchment = { 0.86, 0.78, 0.60 }, -- the paper body's mean tone (the tile itself is BanzaiParchmentTile)
}

-- The bar textures. label: the LibSharedMedia statusbar name (the same names BANZAI UI registers, so a
-- client with both installs has one "BANZAI Weave"); file: the tintable sheet.
Theme.BAR_TEXTURES = {
	WEAVE = { label = 'BANZAI Weave', file = 'BanzaiWeave', strands = 'BanzaiWeaveStrands' },
	SMOOTH = { label = 'BANZAI Smooth', file = 'BanzaiBar' },
}
Theme.BAR_TEXTURE_ORDER = { 'WEAVE', 'SMOOTH' }
Theme.BAR_TEXTURE_DEFAULT = 'WEAVE'
Theme.BAR_TEXTURE_FALLBACK = 'SMOOTH'

-- The empty part of a bar under BANZAI Weave (1.5.1-dev2): a dark neutral surface, never the bar's colour,
-- light enough that the slashes read on it. One tone here (the mean of the approved bottom -> top pair):
-- EllesmereUI tints its textured background with one colour.
Theme.WEAVE = {
	width = 256, height = 64,
	empty = { bottom = { 0.085, 0.108, 0.098 }, top = { 0.150, 0.182, 0.168 }, alpha = 1 },
}
function Theme.WeaveEmptyTone()
	local e = Theme.WEAVE.empty
	return { (e.bottom[1] + e.top[1]) / 2, (e.bottom[2] + e.top[2]) / 2, (e.bottom[3] + e.top[3]) / 2 }
end
-- BANZAI Smooth: the plain dark trough the bars always had
Theme.TROUGH = { 0.035, 0.050, 0.045 }

-- Panel materials (1.1.0): the interior of a BANZAI surface. alpha: the surface's opacity; tone: its colour.
Theme.MATERIALS = {
	GLASS = { label = 'Glass', tone = Theme.COLORS.glass, alpha = 0.72 },
	SOLID = { label = 'Solid', tone = Theme.COLORS.glass, alpha = 0.97 },
	PARCHMENT = { label = 'Hardkorh Parchment', tone = Theme.COLORS.parchment, alpha = 1, tile = 'BanzaiParchmentTile' },
}
Theme.MATERIAL_ORDER = { 'GLASS', 'SOLID', 'PARCHMENT' }
-- 1.0.0: the unit frame layouts, the action button styles, where a bottom-strip tooltip stands
-- 1.1.0-dev4: SHOTOKAN - the class resource bar on top, the class emblem, ONE health bar under it (Shotokan.lua);
-- GHOST - the same without the emblem, a large faded class icon behind both bars. The Target is BANZAI Split's.
Theme.FRAME_STYLES = { CLASSIC = { label = 'BANZAI Classic' }, SPLIT = { label = 'BANZAI Split' }, SHOTOKAN = { label = 'Shotokan' }, GHOST = { label = 'Shotokan Ghost' },
	SHOTOKANSPLIT = { label = 'Shotokan Split' } }
Theme.FRAME_STYLE_ORDER = { 'CLASSIC', 'SPLIT', 'SHOTOKAN', 'GHOST', 'SHOTOKANSPLIT' }
Theme.SHOTOKAN_STYLES = { SHOTOKAN = true, GHOST = true, SHOTOKANSPLIT = true }
-- 1.1.0-dev9: SHOTOKANSPLIT - ONE ROW: the health bar in the spec's frame art on the left, the class emblem as the hub,
-- the class resource bar on the right; the cast bar above the row or below it (intent.shotokanCast)
Theme.CAST_PLACES = { ABOVE = { label = 'Above the row' }, BELOW = { label = 'Below the row' } }
Theme.CAST_PLACE_ORDER = { 'ABOVE', 'BELOW' }
-- 1.1.1-dev THE EMBLEM GAP (Shotokan Split, Darren's list item 34): GAP - each frame's end at the emblem's edge, as 1.1.0
-- (the default); TOUCH - each frame's visible art against the round emblem (ShotokanArt hub0 / hub1)
Theme.EMBLEM_GAPS = { GAP = { label = 'Gap (as 1.1.0)' }, TOUCH = { label = 'Touching' } }
Theme.EMBLEM_GAP_ORDER = { 'GAP', 'TOUCH' }
-- 1.1.0-dev12 THE PLAYER'S BARS, CLEAN ON EVERY CLASS (Shotokan.lua's health bar, Resource.lua's skin bar).
--   HEALTH_COLORS   the health fill's colour: the class colour (the default - on a Paladin the pink it always was),
--                   or ONE BANZAI colour on every class (HEALTH_BANZAI: that same pink)
--   BAR_FILLS       CLEAN: BANZAI Smooth alone - one surface, tinted, nothing tiled or stretched in it;
--                   ART (the default since 1.1.0): the slash sheet over the health fill, the class art's own painted
--                   fill in the resource bar
--   FRAME_ARTS      CLASS (the default): the spec's frame art wherever a clean bar fits in it (Resource.FrameChoice);
--                   NEUTRAL: the neutral BANZAI frame on every class
Theme.HEALTH_COLORS = { CLASS = { label = 'Class colour' }, BANZAI = { label = 'BANZAI pink' } }
Theme.HEALTH_COLOR_ORDER = { 'CLASS', 'BANZAI' }
Theme.HEALTH_BANZAI = { 0.96, 0.55, 0.73 }
-- a fill is never lighter than this (the white value and percent stand on it): a lighter class colour (Priest white,
-- Rogue yellow) is brought down to it, its hue kept
Theme.HEALTH_LIGHT = 0.80
-- 1.1.0-dev15 WEAVE: the slash sheet over the health fill in its colour; the class resource bar keeps its clean fill.
-- 1.1.0 the default is ART (Intent.DEFAULTS): the same slashed health fill, and the class art's own painted fill in the
-- resource bar - the look of the author's own account
Theme.BAR_FILLS = { WEAVE = { label = 'Slashes' }, CLEAN = { label = 'Clean' }, ART = { label = 'Slashes and class art' } }
Theme.BAR_FILL_ORDER = { 'WEAVE', 'CLEAN', 'ART' }
Theme.FRAME_ARTS = { CLASS = { label = 'Class frames' }, NEUTRAL = { label = 'Neutral BANZAI frame' } }
Theme.FRAME_ART_ORDER = { 'CLASS', 'NEUTRAL' }
-- the colour of a power by the client's own token (UnitPowerType): BANZAI's own table - the game's hues, light enough
-- to read on the dark trough (the game's own Mana is 0 / 0 / 1). A token that is not here: the game's PowerBarColor.
Theme.POWER_COLORS = {
	MANA = { 0.25, 0.52, 1.00 }, RAGE = { 0.90, 0.16, 0.16 }, FOCUS = { 1.00, 0.55, 0.25 }, ENERGY = { 1.00, 0.90, 0.25 },
	RUNIC_POWER = { 0.00, 0.82, 1.00 }, LUNAR_POWER = { 0.45, 0.62, 1.00 }, MAELSTROM = { 0.00, 0.60, 1.00 },
	INSANITY = { 0.66, 0.32, 0.98 }, FURY = { 0.82, 0.30, 0.98 }, PAIN = { 1.00, 0.61, 0.00 }, STAGGER = { 0.52, 0.95, 0.52 },
}
function Theme.Luminance(c)
	return 0.299 * c[1] + 0.587 * c[2] + 0.114 * c[3]
end
-- the Player's health fill for a choice (HEALTH_COLORS) and a class token: never lighter than HEALTH_LIGHT
function Theme.HealthColor(choice, token)
	local c = Theme.HEALTH_BANZAI
	if choice ~= 'BANZAI' then c = Theme.ClassColor(token) end
	local light = Theme.Luminance(c)
	if light > Theme.HEALTH_LIGHT then
		local k = Theme.HEALTH_LIGHT / light
		return { c[1] * k, c[2] * k, c[3] * k }
	end
	return { c[1], c[2], c[3] }
end
function Theme.IsShotokan(style) return Theme.SHOTOKAN_STYLES[style] == true end
Theme.FRAME_STYLE_DEFAULT = 'SHOTOKANSPLIT' -- 1.1.0
Theme.ACTION_STYLES = { SQUARE = { label = 'BANZAI squares' }, CIRCLE = { label = 'Circles' }, FRAMEWORK = { label = 'EllesmereUI\'s own buttons' } }
Theme.ACTION_STYLE_ORDER = { 'SQUARE', 'CIRCLE', 'FRAMEWORK' }
Theme.TIP_ANCHORS = { ITEM = { label = 'Above the entry' }, CURSOR = { label = 'At the pointer' } }
Theme.TIP_ANCHOR_ORDER = { 'ITEM', 'CURSOR' }
Theme.BUFF_ROWS = { ['2'] = { label = '2 rows' }, ['3'] = { label = '3 rows' } }
Theme.BUFF_ROW_ORDER = { '2', '3' }
-- the sliders: { min, max, default, step } (the BANZAI UI 1.5.3 limits where the setting is the same one)
Theme.LIMITS = {
	classicArtScale = { 0.5, 1, 0.7, 0.05 },
	splitPlayerX = { -400, 400, 0, 1 }, splitPlayerY = { 150, 520, 290, 1 },
	splitTargetX = { -400, 400, 0, 1 }, splitTargetY = { 70, 320, 112, 1 },
	splitScale = { 0.8, 1.25, 1, 0.05 }, splitHubScale = { 0.8, 1.3, 1, 0.05 }, splitThickness = { 0.75, 1.3, 1, 0.05 },
	glassOpacity = { 0.3, 1, 0.72, 0.02 }, parchmentBrightness = { 0.7, 1.1, 1, 0.02 },
	unitHeight = { -120, 120, 0, 1 }, unitSpread = { -150, 150, 18, 1 },
	ringIntensity = { 0.4, 1, 1, 0.05 }, buffScale = { 0.7, 1.3, 1, 0.05 }, buffsX = { 26, 900, 30, 1 }, buffsY = { 26, 600, 30, 1 },
	abSize = { 24, 42, 30, 1 }, abSpacing = { 2, 12, 6, 1 }, abKeybind = { 0.7, 1.6, 1, 0.05 }, abCount = { 0.7, 1.6, 1, 0.05 },
	castEntries = { 1, 6, 4, 1 }, castOpacity = { 0.3, 1, 0.9, 0.05 }, castScale = { 0.7, 1.3, 1, 0.05 },
	barOpacity = { 0.3, 0.95, 0.62, 0.01 },
	-- 1.0.0-RC2: the rest of BANZAI UI 1.5.3's sliders, with its limits
	intensity = { 0.5, 1, 1, 0.05 }, borderScale = { 0.7, 1, 0.7, 0.05 },
	healthSize = { 14, 28, 19, 1 }, frameWidth = { 0.5, 1, 0.5, 0.05 }, totScale = { 0.5, 1, 0.72, 0.02 },
	barHeight = { 24, 40, 32, 1 }, barCenterSize = { 12, 22, 22, 1 }, barTextSize = { 9, 15, 14, 1 },
	cdScale = { 0.7, 1.2, 1, 0.05 }, cdOpacity = { 0.4, 1, 1, 0.05 }, cdSpread = { 280, 400, 335, 1 }, cdHeight = { 44, 160, 54, 1 },
	cdOffensiveCount = { 1, 5, 5, 1 }, cdDefensiveCount = { 1, 5, 5, 1 },
	afkTurn = { 8, 60, 24, 1 }, afkOpacity = { 0.4, 0.95, 0.8, 0.05 }, afkBrand = { 0.3, 1, 1, 0.05 },
	-- 1.1.0: the class resource bar's scale (50 - 200 %)
	resourceScale = { 0.5, 2, 1, 0.05 },
	-- 1.1.0-dev4: Shotokan Ghost - the faded class icon behind the bars (5 - 40 %)
	ghostOpacity = { 0.05, 0.4, 0.15, 0.01 },
	-- 1.1.0-dev10: the conquest a PvP weapon token needs this season - the player's own number (0: none); the game names none
	conquestWeapon = { 0, 100000, 0, 25 },
	-- 1.1.0-dev11 target visibility: the target's nameplate (100 - 200 %), every other plate while there is a target
	-- (20 - 100 %), the health bar's height on every nameplate (the framework's own units)
	targetScale = { 1, 2, 1.5, 0.05 }, nonTargetAlpha = { 0.2, 1, 0.55, 0.05 }, plateHeight = { 12, 40, 24, 1 },
}
-- 1.1.0-dev11 the colour of the target's ring and arrow (nameplates, arena frames). No class colour on purpose: in an
-- arena or a battleground the game hides an enemy's class from an addon. focus: the focus' own, distinct colour -
-- another one where the ring's is the same hue.
Theme.TARGET_GLOWS = {
	WHITE = { label = 'White', color = { 1, 1, 1 } }, GOLD = { label = 'Gold', color = { 1, 0.84, 0.1 } },
	LIME = { label = 'BANZAI lime', color = { 0.61, 1, 0.3 } }, MAGENTA = { label = 'Magenta', color = { 1, 0.25, 0.9 } },
	CYAN = { label = 'Cyan', color = { 0.25, 0.9, 1 } }, RED = { label = 'Red', color = { 1, 0.15, 0.15 } },
}
Theme.TARGET_GLOW_ORDER = { 'WHITE', 'GOLD', 'LIME', 'MAGENTA', 'CYAN', 'RED' }
Theme.TARGET_GLOW_DEFAULT = 'RED' -- 1.1.0
-- 1.1.0-dev14 the target's arrow (Target.ARROWS): a sleek chevron (the default), a notched arrowhead - both textures of
-- BANZAI's own, crisp at their size - or dev13's block arrow of rows
Theme.TARGET_ARROWS = { CHEVRON = { label = 'Chevron' }, ARROWHEAD = { label = 'Arrowhead' }, CLASSIC = { label = 'Block arrow' } }
Theme.TARGET_ARROW_ORDER = { 'CHEVRON', 'ARROWHEAD', 'CLASSIC' }
Theme.TARGET_ARROW_DEFAULT = 'CHEVRON'
Theme.FOCUS_COLORS = { usual = { 0.25, 0.9, 1 }, other = { 1, 0.25, 0.9 }, clashes = { CYAN = true } }
-- 1.1.0 the class resource bar: BANZAI's own art (Resource.lua), or EllesmereUI's own Resource Bars untouched
Theme.RESOURCE_STYLES = { CUSTOM = { label = 'BANZAI custom' }, NORMAL = { label = 'Normal' } }
Theme.RESOURCE_STYLE_ORDER = { 'CUSTOM', 'NORMAL' }
-- the size presets: { word of the slash command, label, scale }
Theme.RESOURCE_PRESETS = { { 'small', 'Small (75 %)', 0.75 }, { 'normal', 'Normal (100 %)', 1 }, { 'large', 'Large (125 %)', 1.25 }, { 'huge', 'Huge (150 %)', 1.5 } }
-- the classes with a switch of their own (the options of 1.1.0-dev1; Priest, whose bars came with 1.1.0-dev2,
-- has none and follows the style)
Theme.RESOURCE_CLASSES = {
	{ 'DEATHKNIGHT', 'resourceDeathKnight', 'Death Knight' }, { 'DEMONHUNTER', 'resourceDemonHunter', 'Demon Hunter' }, { 'DRUID', 'resourceDruid', 'Druid' },
	{ 'EVOKER', 'resourceEvoker', 'Evoker' }, { 'HUNTER', 'resourceHunter', 'Hunter' }, { 'MAGE', 'resourceMage', 'Mage' }, { 'MONK', 'resourceMonk', 'Monk' },
	{ 'PALADIN', 'resourcePaladin', 'Paladin' }, { 'ROGUE', 'resourceRogue', 'Rogue' }, { 'SHAMAN', 'resourceShaman', 'Shaman' }, { 'WARLOCK', 'resourceWarlock', 'Warlock' },
	{ 'WARRIOR', 'resourceWarrior', 'Warrior' },
}
Theme.GRADIENTS = { FORWARD = { label = 'Green to purple' }, REVERSE = { label = 'Purple to green' } }
Theme.GRADIENT_ORDER = { 'FORWARD', 'REVERSE' }
Theme.DETAILS_STYLES = { WEAVE = { label = 'BANZAI Weave' }, CURRENT = { label = 'BANZAI Current' }, COMPACT = { label = 'BANZAI Compact' } }
Theme.DETAILS_STYLE_ORDER = { 'WEAVE', 'CURRENT', 'COMPACT' }
-- a meter row that has no class (a pet, an unknown unit): a muted jade of BANZAI's palette, never white
Theme.NEUTRAL_ROW = { 0.36, 0.47, 0.42 }
-- the unit frame preview's states: synthetic visual states that show a design, never live data
Theme.PREVIEW_STATE_ORDER = { 'NORMAL', 'LOW_HEALTH', 'OUT_OF_RANGE', 'DEAD', 'CASTING', 'CAST_LOCKED', 'CHANNELING', 'INTERRUPTED', 'CC_ALLY', 'CC_ENEMY', 'DISPELLABLE', 'OFFENSIVE', 'DEFENSIVE',
	'TRINKET_READY', 'TRINKET_USED', 'TRINKET_UNKNOWN' }
Theme.PREVIEW_STATES = {
	NORMAL = { label = 'NORMAL' }, LOW_HEALTH = { label = 'LOW HEALTH' }, OUT_OF_RANGE = { label = 'OUT OF RANGE' }, DEAD = { label = 'DEAD' }, CASTING = { label = 'CASTING' },
	CAST_LOCKED = { label = 'NON-INTERRUPTIBLE CAST' }, CHANNELING = { label = 'CHANNELING' }, INTERRUPTED = { label = 'INTERRUPTED' }, CC_ALLY = { label = 'ALLY CC\'D' },
	CC_ENEMY = { label = 'ENEMY CC\'D' }, DISPELLABLE = { label = 'DISPELLABLE' }, OFFENSIVE = { label = 'OFFENSIVE ACTIVE' }, DEFENSIVE = { label = 'DEFENSIVE ACTIVE' },
	TRINKET_READY = { label = 'TRINKET AVAILABLE' }, TRINKET_USED = { label = 'TRINKET USED' }, TRINKET_UNKNOWN = { label = 'TRINKET UNKNOWN' },
}
Theme.MATERIAL_DEFAULT = 'GLASS'

-- Border styles (1.1.0 PANEL STYLE): from -> to along the frame. CLASS: the unit's class colour.
Theme.BORDERS = {
	HARDKORH = { label = 'Hardkorh', from = Theme.COLORS.lime, to = Theme.COLORS.purple },
	BANZAI = { label = 'Banzai', from = Theme.COLORS.lime, to = Theme.COLORS.emerald },
	CLASS = { label = 'Class', class = true },
}
Theme.BORDER_ORDER = { 'HARDKORH', 'BANZAI', 'CLASS' }
Theme.BORDER_DEFAULT = 'HARDKORH'

-- Cast colours (0.8.0 PvP): a cast that can be interrupted is attention amber, one that cannot restrained steel.
Theme.CAST = {
	interruptible = { 1.00, 0.70, 0.00 },
	uninterruptible = { 0.46, 0.44, 0.56 },
	own = { 0.62, 1.00, 0.12 }, -- the player's own cast: BANZAI lime
}

-- Display typography (1.3.1). BANZAI Default is Shojumaru at 105 %. AUTO: Shojumaru for the Latin-script
-- clients, the Information Font (the framework's own font) for every other. Retired private faces
-- (Want Banzai and the bake-off's others) read as the BANZAI default: they are not offered and not shipped.
Theme.FONTS = {
	SHOJUMARU = {
		label = 'Shojumaru', media = 'BANZAI Shojumaru', file = 'fonts\\Shojumaru-Regular.ttf',
		sha256 = '8607110ef45da664861c72d95fb804c3609169ebfd2a380cb47b353a7b241c75',
		license = "SIL Open Font License 1.1 (media/fonts/OFL.txt)",
		ranges = '20-7e,a0-17e,1fc-1ff,237,2c6-2c7,2d8-2dd,312,315,326,3c0,1e80-1e85,1ef2-1ef3,2013-2014,2018-201a,201c-201e,2020-2022,2026,2030,2039-203a,2044,20ac,2122,2202,220f,2212,2248,2260,2264-2265,fb01-fb02',
	},
	RYUJIN_ATTACK = {
		label = 'Ryujin Attack', media = 'BANZAI Ryujin Attack', file = 'fonts\\RyujinAttack.otf',
		sha256 = 'a6d8aa6b08da6bef1b7a94f574dd92983477b1f282c94b350956578f627c06ac',
		license = "Author's README: free to use (media/fonts/RyujinAttack-README.txt)",
		ranges = '20-7e,a0-a5,a7,a9-ab,ad-ae,b2-b3,b9-bb,bf-cf,d1-dd,df-ef,f1-fd,ff,152-153,160-161,178,17e,2013-2014,2018-201a,201c-201e,2020-2021,2026,2039-203a,20ac',
	},
	GANG_OF_THREE = {
		label = 'Gang of Three', media = 'BANZAI Gang of Three', file = 'fonts\\go3v2.ttf',
		sha256 = '8bb0d23e78dc94851b86732c28b9e0da1724893ba9301483bfdfcea50c19fac4',
		license = "Author's published terms (media/fonts/FONT-NOTICES.txt)",
		ranges = '20-7e,a0-a3,a5-17f,192,1fa-1ff,2c6-2c7,2c9,2d8-2dd,37e,384-38a,38c,38e-3a1,3a3-3ce,401-40c,40e-44f,451-45c,45e-45f,490-491,1e80-1e85,1ef2-1ef3,2013-2015,2017-201e,2020-2022,2026,2030,2032-2033,2039-203a,203c,203e,2044,207f,20a3-20a4,20a7,20ac,2105,2113,2116,2122,2126,212e,215b-215e,2190-2195,21a8,2202,2206,220f,2211-2212,2215,2219-221a,221e-221f,2229,222b,2248,2260-2261,2264-2265,2302,2310,2320-2321,2500,2502,250c,2510,2514,2518,251c,2524,252c,2534,253c,2550-256c,2580,2584,2588,258c,2590-2593,25a0-25a1,25aa-25ac,25b2,25ba,25bc,25c4,25ca-25cb,25cf,25d8-25d9,25e6,263a-263c,2640,2642,2660,2663,2665-2666,266a-266b,f001-f002,f004-f005,fb01-fb02',
	},
	OSAKA_SANS = {
		label = 'Osaka Sans', media = 'BANZAI Osaka Sans', file = 'fonts\\osaka-re.ttf',
		sha256 = '79f10ac3196dcdb5925504315c648cab9df286994da4f8d49156e016d01f5d4d',
		license = "1001Fonts Free For Commercial Use EULA (media/fonts/OsakaSans-1001fonts-FFC-EULA.txt)",
		ranges = '20-7e,a0-a3,a5-ae,b0-ff,131,141-142,152-153,160-161,178,17d-17e,192,2c6-2c7,2c9,2d8-2dd,37e,2013-2014,2018-201a,201c-201e,2020-2022,2026,2030,2039-203a,2044,20ac,2122,2126,2202,2206,220f,2211-2212,2215,2219-221a,221e,222b,2248,2260,2264-2265,25ca,f001-f002,fb01-fb02',
	},
	SEKAIWO = {
		label = 'Sekaiwo', media = 'BANZAI Sekaiwo', file = 'fonts\\Sekaiwo-Regular.otf',
		sha256 = 'c3d71f31790becff50f42292d8edcb3123ac0a165c8ff196d6795e5eae17ccb6',
		license = "READ ME: free for personal and commercial use (media/fonts/Sekaiwo-READ-ME.txt)",
		ranges = '20-7e,a0-ff,131,300-304,307-308,30a,30c,327,2013-2014,2018-201a,201c-201e,2020-2022,2026,2039-203a,2044,20a3-20a4,20a7,20ac,2116,2122,2202,2206,220f,2211-2212,2215,2219-221a,221e,222b,2248,2264-2265,fb01-fb02',
	},
	XANGDA_SHINY = {
		label = 'Xangda Shiny', media = 'BANZAI Xangda Shiny', file = 'fonts\\Xangda Shiny.ttf',
		sha256 = '13d7561e1a52658f7bbec8e12282f629c9ada5c00bc0b88b7d51ef1c9dadb87f',
		license = "Author's published terms (media/fonts/FONT-NOTICES.txt); letters only",
		ranges = '20,41-5a,61-7a',
	},
	NINJA_NARUTO = {
		label = 'Ninja Naruto', media = 'BANZAI Ninja Naruto', file = 'fonts\\njnaruto.ttf',
		sha256 = 'd7dac597f70d9e53bc6617e364c5f4e705767ea8be2c678995249cfe179d9335',
		license = "Author's readme: distribute unmodified, free of charge (media/fonts/NinjaNaruto-readme.txt)",
		ranges = '20-7e,2010',
	},
	INFORMATION = { label = 'Information Font', information = true },
}
-- The characters a face can draw (its cmap, from the BANZAI font bake-off): { first, last } code points.
for _, face in pairs(Theme.FONTS) do
	if face.ranges then
		face.cmap = {}
		for item in string.gmatch(face.ranges, '[^,]+') do
			local first, last = string.match(item, '^(%x+)%-(%x+)$')
			if first then
				face.cmap[#face.cmap + 1] = { tonumber(first, 16), tonumber(last, 16) }
			else
				local point = tonumber(item, 16)
				face.cmap[#face.cmap + 1] = { point, point }
			end
		end
	end
end

-- true when the face can draw every character of the text (UTF-8). A text BANZAI cannot read, an empty text
-- and a face without a list count as drawable: nothing is decided on a guess.
function Theme.FaceCovers(faceKey, text)
	local face = Theme.FONTS[faceKey]
	if not (face and face.cmap) then return true end
	if type(text) ~= 'string' or Theme.IsSecret(text) then return true end
	text = string.gsub(text, '|c%x%x%x%x%x%x%x%x', '')
	text = string.gsub(text, '|r', '')
	local i, n = 1, #text
	while i <= n do
		local b = string.byte(text, i)
		local code, len = b, 1
		if b >= 240 then
			code, len = (b - 240) * 262144 + ((string.byte(text, i + 1) or 128) - 128) * 4096 + ((string.byte(text, i + 2) or 128) - 128) * 64 + ((string.byte(text, i + 3) or 128) - 128), 4
		elseif b >= 224 then
			code, len = (b - 224) * 4096 + ((string.byte(text, i + 1) or 128) - 128) * 64 + ((string.byte(text, i + 2) or 128) - 128), 3
		elseif b >= 192 then
			code, len = (b - 192) * 64 + ((string.byte(text, i + 1) or 128) - 128), 2
		end
		if code >= 32 then
			local found = false
			for _, r in ipairs(face.cmap) do
				if code >= r[1] and code <= r[2] then found = true break end
			end
			if not found then return false end
		end
		i = i + len
	end
	return true
end
Theme.BANZAI_DEFAULT_FONT = 'SHOJUMARU'
Theme.BANZAI_DEFAULT_SCALE = 1.05
Theme.DISPLAY_FACES = { 'AUTO', 'BANZAI_DEFAULT', 'SHOJUMARU', 'RYUJIN_ATTACK', 'GANG_OF_THREE', 'OSAKA_SANS', 'SEKAIWO', 'XANGDA_SHINY', 'NINJA_NARUTO', 'INFORMATION' }
Theme.DISPLAY_FACE_LABELS = { AUTO = 'Automatic', BANZAI_DEFAULT = 'BANZAI Default', INFORMATION = 'Information Font' }
for id, face in pairs(Theme.FONTS) do Theme.DISPLAY_FACE_LABELS[id] = face.label end
Theme.RETIRED_FACES = { WANTBANZAI = true, WANTCOFFEE = true, CHANG_CHANG_WOODCUT = true, ROOTS_OF_CHINA = true, ODISHI = true }
Theme.DISPLAY_SCALE = { min = 0.85, max = 1.2, default = 1 }
Theme.LATIN_LOCALES = { enUS = true, enGB = true, deDE = true, esES = true, esMX = true, frFR = true, itIT = true, ptBR = true }

-- the face a choice means on this client: a key of Theme.FONTS
function Theme.ResolveFace(choice, locale)
	if choice == 'AUTO' then
		return Theme.LATIN_LOCALES[locale or 'enUS'] and Theme.BANZAI_DEFAULT_FONT or 'INFORMATION'
	end
	if choice == 'BANZAI_DEFAULT' then return Theme.BANZAI_DEFAULT_FONT end
	if Theme.FONTS[choice] then return choice end
	return Theme.BANZAI_DEFAULT_FONT -- a retired or unknown face
end

-- a BANZAI display size: the base size at the display scale, and at 105 % when the face is the BANZAI default
function Theme.DisplaySize(base, choice, scale, locale)
	local s = tonumber(scale) or 1
	if Theme.ResolveFace(choice, locale) == Theme.BANZAI_DEFAULT_FONT then s = s * Theme.BANZAI_DEFAULT_SCALE end
	return math.floor(base * s + 0.5)
end

function Theme.Hex(c)
	return string.format('%02x%02x%02x', math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5))
end

-- a per-letter gradient through several colours (ASCII / UTF-8 safe): the BANZAI name treatment
function Theme.RampText(text, colors)
	local chars = {}
	for ch in string.gmatch(text, '[%z\1-\127\194-\244][\128-\191]*') do chars[#chars + 1] = ch end
	local n = #chars
	if n == 0 then return '' end
	local out = {}
	for i, ch in ipairs(chars) do
		local t = (n > 1) and (i - 1) / (n - 1) or 0
		local pos = t * (#colors - 1)
		local a = math.min(math.floor(pos) + 1, #colors)
		local b = math.min(a + 1, #colors)
		local f = pos - (a - 1)
		local c = {
			colors[a][1] + (colors[b][1] - colors[a][1]) * f,
			colors[a][2] + (colors[b][2] - colors[a][2]) * f,
			colors[a][3] + (colors[b][3] - colors[a][3]) * f,
		}
		out[#out + 1] = '|cff' .. Theme.Hex(c) .. ch
	end
	return table.concat(out) .. '|r'
end
Theme.NAME_STOPS = { Theme.COLORS.lime, Theme.COLORS.emerald, Theme.COLORS.violet, Theme.COLORS.purple }

function Theme.Wordmark()
	return Theme.RampText('BANZAI', Theme.NAME_STOPS)
end

---------------------------------------------------------------------------
-- 0.2.0 the paint vocabulary of BANZAI's own presentation surfaces (BANZAI UI 1.5.3, Banzai Art Theme.lua):
-- ramps evaluated at any position and painted as two-stop gradients, alpha carried inside the gradient colours
-- (the game ignores SetAlpha on a texture coloured with SetGradient).
---------------------------------------------------------------------------
Theme.DESIGN_SCALE = 0.71 -- the UI scale every BANZAI number is measured at (BANZAI UI's own UI scale)

function Theme.Mix(a, b, t)
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

local C = Theme.COLORS
Theme.STOPS = {
	h = { { 0.00, C.lime }, { 0.42, C.emerald }, { 0.60, C.teal }, { 0.80, C.violet }, { 1.00, C.purple } },
	stalk = { { 0.00, C.emerald }, { 0.55, C.lime }, { 1.00, C.lime } },
	tie = { { 0.00, C.violet }, { 1.00, C.purple } },
	hardkorh = { { 0.00, C.lime }, { 0.42, C.emerald }, { 0.58, C.teal }, { 0.78, C.violet }, { 1.00, C.purple } },
	hemp = { { 0.00, { 0.56, 0.42, 0.24 } }, { 1.00, { 0.38, 0.27, 0.14 } } },
}
Theme.BANZAI_STALKS = { top = { 0.58, 0.93, 0.22 }, right = { 0.44, 0.86, 0.28 }, bottom = { 0.52, 0.90, 0.20 }, left = { 0.36, 0.84, 0.34 } }
Theme.TITLE_BACKING = { 0.01, 0.025, 0.018 }
Theme.INK = { 0.96, 0.95, 0.92 }       -- bright letters that stand on the bamboo
Theme.LABEL = { 0.62, 0.64, 0.70 }     -- a muted label
Theme.MUTED = { 0.60, 0.63, 0.68 }
Theme.SOLID_ALPHA = 0.97
-- the alpha of a BANZAI surface's dark material: Solid is fixed, Glass is the "Glass opacity" choice
function Theme.MaterialAlpha(material)
	if material == 'SOLID' then return Theme.SOLID_ALPHA end
	local intent = ns.Intent and ns.Intent.Get and ns.B and ns.Intent.Get() or nil
	local a = intent and intent.glassOpacity
	return (type(a) == 'number') and a or Theme.GLASS_ALPHA
end
Theme.GLASS_ALPHA = 0.72

function Theme.ColorAt(stops, p)
	p = math.max(0, math.min(1, p))
	local c = stops[#stops][2]
	for i = 2, #stops do
		if p <= stops[i][1] then
			local p0, a = stops[i - 1][1], stops[i - 1][2]
			local p1, b = stops[i][1], stops[i][2]
			c = Theme.Mix(a, b, (p1 > p0) and (p - p0) / (p1 - p0) or 0)
			break
		end
	end
	return { c[1], c[2], c[3] }
end

local function IsSecret(value)
	return (issecretvalue and issecretvalue(value)) and true or false
end
Theme.IsSecret = IsSecret

-- the player's class colour (white when the client does not say)
function Theme.ClassColor(token)
	if type(token) ~= 'string' or IsSecret(token) then return { 1, 1, 1 } end
	local color = C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(token)
	if not color and RAID_CLASS_COLORS then color = RAID_CLASS_COLORS[token] end
	if color and color.r then return { color.r, color.g, color.b } end
	return { 1, 1, 1 }
end
function Theme.PlayerClass()
	if not UnitClass then return nil end
	local _, token = UnitClass('player')
	if type(token) ~= 'string' or IsSecret(token) then return nil end
	return token
end
function Theme.PlayerClassColor()
	return Theme.ClassColor(Theme.PlayerClass())
end

-- The colour of a panel stalk ('top' / 'bottom' / 'left' / 'right') for a border style: `field` 0..1 is the
-- panel's own gradient direction, p 0..1 along the stalk, vary 0..1 a fixed per-segment number.
function Theme.PanelStalk(border, stalk, field, p, vary)
	local c
	if Theme.Reversed() then field = 1 - field end -- Frame gradient: the other way round
	if border == 'CLASS' then
		local base = Theme.PlayerClassColor()
		c = Theme.ColorAt({ { 0, Theme.Mix(base, { 1, 1, 1 }, 0.38) }, { 0.5, base }, { 1, Theme.Mix({ 0, 0, 0 }, base, 0.52) } }, field)
	elseif border == 'HARDKORH' then
		c = Theme.ColorAt(Theme.STOPS.hardkorh, field)
	else
		local base = Theme.BANZAI_STALKS[stalk] or Theme.BANZAI_STALKS.top
		local drift = 0.92 + 0.10 * (p or 0) + 0.05 * ((vary or 0.5) - 0.5)
		c = { math.min(1, base[1] * drift), math.min(1, base[2] * drift), math.min(1, base[3] * drift) }
	end
	return Theme.Intense(c)
end

-- Frame gradient and Frame intensity (BANZAI UI 1.5.3): the direction of the horizontal frame gradient and the
-- colour strength of the frames. Both read the choices in use; without them: forward, full strength.
local function Choices()
	return (ns.Intent and ns.Intent.Get and ns.B) and ns.Intent.Get() or nil
end
function Theme.Reversed()
	local intent = Choices()
	return intent ~= nil and intent.gradient == 'REVERSE'
end
function Theme.Intense(c)
	local intent = Choices()
	local k = intent and tonumber(intent.intensity) or 1
	return { c[1] * k, c[2] * k, c[3] * k }
end
-- the horizontal frame ramp at p (0 left .. 1 right), in the chosen direction and strength
function Theme.FrameColor(p)
	if Theme.Reversed() then p = 1 - p end
	return Theme.Intense(Theme.ColorAt(Theme.STOPS.h, p))
end

-- the rope at height p (0 top .. 1 bottom of a tie): hemp under the CLASS border, violet -> purple otherwise
function Theme.PanelRope(border, p)
	return Theme.ColorAt((border == 'CLASS') and Theme.STOPS.hemp or Theme.STOPS.tie, p)
end

-- a two-stop gradient with the alpha in the colours
function Theme.Gradient(texture, orientation, from, to, alphaFrom, alphaTo)
	local a1 = alphaFrom or from[4] or 1
	local a2 = alphaTo or to[4] or a1
	if texture.SetGradient and CreateColor then
		texture:SetGradient(orientation, CreateColor(from[1], from[2], from[3], a1), CreateColor(to[1], to[2], to[3], a2))
	else
		texture:SetVertexColor(from[1], from[2], from[3], a1)
	end
	texture.banzaiGradient = { orientation = orientation, from = { from[1], from[2], from[3], a1 }, to = { to[1], to[2], to[3], a2 } }
end

-- dark green glass: a vertical gradient, a little denser at the bottom
function Theme.Glass(texture, alpha)
	local a = alpha or Theme.GLASS_ALPHA
	local g = C.glass
	texture:SetTexture(Theme.WHITE)
	Theme.Gradient(texture, 'VERTICAL', { g[1] * 0.8, g[2] * 0.8, g[3] * 0.8 }, { g[1] * 1.25, g[2] * 1.25, g[3] * 1.25 }, math.min(1, a + 0.06), a)
end

-- the empty part of a bar under BANZAI Weave: dark and neutral, light enough that the slashes read on it
function Theme.WeaveEmpty(texture)
	local e = Theme.WEAVE.empty
	texture:SetTexture(Theme.WHITE)
	Theme.Gradient(texture, 'VERTICAL', e.bottom, e.top, e.alpha, e.alpha)
end

-- screen pixels per unit of a region (the Weave sheet is drawn one texel per screen pixel)
function Theme.PixelScale(region)
	if not GetPhysicalScreenSize then return 1 end
	local _, height = GetPhysicalScreenSize()
	local scale = region and region.GetEffectiveScale and region:GetEffectiveScale() or 1
	if type(height) ~= 'number' or IsSecret(height) or height <= 0 or type(scale) ~= 'number' or IsSecret(scale) or scale <= 0 then return 1 end
	return scale * height / 768
end

-- a per-letter gradient between two colours (a BANZAI title)
function Theme.GradientText(text, from, to)
	return Theme.RampText(text, { from, to })
end

-- the titles on BANZAI's bamboo headers: the letters' colour family
Theme.TITLES = {
	CHAT = { text = 'CHAT', bright = { 0.20, 0.64, 0.32 }, deep = { 0.70, 0.16, 0.16 } },
	BUFFS = { text = 'BUFFS', bright = { 0.55, 1.00, 0.30 }, deep = { 0.62, 0.32, 1.00 } },
	DAMAGE = { text = 'DAMAGE', bright = { 1.00, 0.40, 0.32 }, deep = { 0.80, 0.03, 0.10 }, accent = { bright = { 1.00, 0.30, 0.26 }, deep = { 0.55, 0.03, 0.08 } } },
	HEALING = { text = 'HEALING', bright = { 0.55, 1.00, 0.45 }, deep = { 0.00, 0.66, 0.30 }, accent = { bright = { 0.32, 0.96, 0.40 }, deep = { 0.02, 0.45, 0.22 } } },
	RESOURCES = { text = 'RESOURCES', bright = { 0.45, 0.80, 1.00 }, deep = { 0.10, 0.35, 0.85 } },
	UTILITY = { text = 'UTILITY', bright = { 0.80, 0.55, 1.00 }, deep = { 0.45, 0.12, 0.80 } },
	OBJECTIVES = { text = 'OBJECTIVES', bright = C.lime, deep = C.violet },
}
