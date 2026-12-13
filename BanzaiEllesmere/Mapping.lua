--[[
	BANZAI UI - EllesmereUI edition - Mapping.lua

	BANZAI SEMANTIC INTENT  ->  ELLESMEREUI NATIVE CAPABILITY.
	A pure function: Mapping.Build(intent, env) returns the EllesmereUI settings that express an intent. It
	reads nothing and writes nothing (Apply.lua writes the result through Ellesmere.lua), so it is tested as
	a table of inputs and outputs.

	EllesmereUI's settings carry what they can carry - the BANZAI COMPOSITION (where its frames sit and how
	big they are) and the native side of the materials - and BANZAI's own presentation layer
	(Presentation.lua and the surface files) draws the rest over and around them.

	0.3.0: the composition is BANZAI SPLIT - the approved BANZAI UI 1.5.3 frame style (Banzai Art Split.lua,
	BushidoPrivateRestore T.SPLIT; the same numbers): a central identity hub, the health bar running left
	from it and the resource bar right, the values above the bars, the name under the health bar and the
	spec under the resource bar. The Player's hub sits on the centre line 290 above the screen bottom, over
	Cast History and the two action bars; the Target's 112 under the screen top.

	  the composition      Mapping.SPLIT / Mapping.LAYOUT, in BANZAI units (UI units at the design scale 0.71),
	                       written into EllesmereUI's own size and position settings in ITS units
	                       (env.k = design scale / EllesmereUI's UI scale).
	  Player / Target      the unit button is the health bar (frameWidth x healthHeight, no portrait); the
	                       resource bar is EllesmereUI's own detached power bar, placed right of the hub at
	                       the health bar's height (powerPosition "detached_bottom" with powerX / powerY),
	                       in the class colour; the health value and percent above the bar's two ends
	                       (leftTextY / rightTextY), the resource value above its outer end.
	  the bar material     filled: EllesmereUI's bar texture is BANZAI Smooth and BANZAI lays the Weave's strand
	                       sheet over the bar itself at one texel per screen pixel (Weave.lua). Empty:
	                       EllesmereUI's own bar background in BANZAI's dark neutral tone.
	                       Party / raid bars keep "sm:BANZAI Weave" and EllesmereUI's textured background.
	  the cast bars        one player cast bar (Resource Bars' when it is on, else Unit Frames'), the whole
	                       composition wide, directly above the values; the Target's the same over its hub;
	                       BANZAI's cast colours; each inside BANZAI's slim bamboo chassis.
	  the class resource   Resource Bars' class resource above the Player's resource bar; its duplicate power
	                       bar off (the unit frame shows the resource).
	  the centre           what BANZAI UI does not have is hidden in BANZAI's profile (intent.declutter):
	                       the Cooldown Manager's bars, action bars 3 - 8 (their key bindings stay live), the
	                       micro and bag bars, the XP and reputation bars.
	  the buffs            EllesmereUI's Player Aura Bars, in its per-bar table (defaultBuffs wins over the
	                       module keys): ten per row, two rows, growing right from the top-left.
	  the meter            Details is BANZAI's meter: while Details is loaded EllesmereUI's meter windows are
	                       hidden (dm.visibility = "never"); without Details its one window fills the chassis.
	  positions            an element with an unlock anchor ignores its saved position, and one with a width
	                       match its own width: the entries of the elements BANZAI places are cleared (stores
	                       'anchor' and 'match'; EllesmereUI keeps both per profile).

	Each entry: { store, path, value, optional }
	  store     'uf' Unit Frames | 'rf' Raid & Party Frames | 'rb' Resource Bars | 'ab' Action Bars |
	            'chat' Chat | 'dm' Damage Meters | 'qt' Quest Tracker | 'mm' Minimap | 'cdm' Cooldown Manager |
	            'font' a module's font | 'anchor' an unlock anchor entry | 'match' an unlock width match
	  optional  true when EllesmereUI itself leaves the key unset until a user first changes it (nil is then
	            a normal "before" value); for every other key a missing value means this EllesmereUI no longer
	            has the setting, and Apply leaves it out and says so.
]]
local _, ns = ...
local Theme = ns.Theme

local Mapping = {}
ns.Mapping = Mapping

local function RGB(c) return { r = c[1], g = c[2], b = c[3] } end
Mapping.RGB = RGB

-- BANZAI's base text sizes (before the display scale and the unit conversion)
Mapping.TEXT = { small = 10, castName = 16, castTime = 12, tab = 11 }
Mapping.UNITS = { 'player', 'target', 'focus' } -- the frames with settings of their own; the mini frames inherit
Mapping.CAST_HEIGHT = 14
-- EllesmereUI's own panels that carry a background colour and opacity: { store, the settings table in it, the
-- BANZAI chassis that replaces it }
Mapping.PANELS = {
	{ store = 'chat', key = 'chat', chassis = 'chatPanel' },
	{ store = 'dm', key = 'dm', chassis = 'meterPanel' },
	{ store = 'qt', key = 'questTracker', chassis = 'objectivesPanel' },
}

-- The BANZAI composition (BANZAI UI 1.5.3, UI units at scale 0.71; the screen is 768 / 0.71 units high).
Mapping.DESIGN = { height = 768 / Theme.DESIGN_SCALE, bar = 32 }
-- BANZAI SPLIT (Split.UNITS / T.SPLIT): bar - each bar's length; height; hub - the identity circle's diameter;
-- inner - the hub's centre to each bar's inner end; x, y - the hub's centre from the centre line and from the
-- screen bottom; value / percent / name - text sizes; the bamboo cast bar: its interior height, its stalk, and
-- lift - its bottom edge above the hub's centre.
Mapping.SPLIT = {
	player = { bar = 180, height = 24, hub = 62.5, inner = 21, x = 0, y = 290, value = 15, percent = 11, name = 14,
		castInterior = 22.5, castStalk = 4.5, castLift = 35 },
	target = { bar = 170, height = 21, hub = 57.5, inner = 20, x = 0, y = 768 / Theme.DESIGN_SCALE - 112, value = 14, percent = 10, name = 13,
		castInterior = 19.5, castStalk = 3.75, castLift = 32 },
}
Mapping.SPLIT_ORDER = { 'player', 'target' }
-- The split geometry of a unit for an intent: the table above at the chosen positions and scales (BANZAI UI
-- 1.5.3: Frame scale - bar length and height; Bar thickness - the height again; Central icon scale - the hub,
-- with it the bars' inner ends and the cast bar's lift). Without an intent: the table as it stands.
function Mapping.SplitDef(unit, intent)
	local base = Mapping.SPLIT[unit]
	if not base then return nil end
	if type(intent) ~= 'table' then return base end
	local scale, hub, thick = intent.splitScale or 1, intent.splitHubScale or 1, intent.splitThickness or 1
	local def = {}
	for k, v in pairs(base) do def[k] = v end
	def.bar = base.bar * scale
	def.height = base.height * scale * thick
	def.hub = base.hub * hub
	def.inner = base.inner * hub
	def.castLift = base.castLift * hub
	if unit == 'player' then
		def.x, def.y = intent.splitPlayerX or base.x, intent.splitPlayerY or base.y
	else
		def.x, def.y = intent.splitTargetX or base.x, Mapping.DESIGN.height - (intent.splitTargetY or 112)
	end
	def.scale = scale
	return def
end
-- BANZAI CLASSIC (BANZAI UI 1.5.3, the frames of its ElvUI profile): one frame per unit, the resource bar under
-- the health bar, the health value and percent inside the bar, the identity art at the frame's outer end and
-- the tied bundle at its inner end (UnitArt.CLASSIC). cx: the frame's centre from the centre line; bottom: its
-- bottom edge above the screen bottom. cast: the player's cast bar on the centre line.
Mapping.CLASSIC = {
	units = {
		player = { width = 151, health = 22, power = 7, cx = -324, bottom = 324 },
		target = { width = 151, health = 22, power = 7, cx = 324, bottom = 324 },
		focus = { width = 105, health = 14, power = 5, cx = -347, bottom = 413 },
		pet = { width = 105, health = 12, cx = -494, bottom = 219 },
		targettarget = { width = 76, health = 12, cx = 285.5, bottom = 251 },
		boss = { width = 160, health = 20, power = 5, cx = 823.5, bottom = 300 },
	},
	order = { 'player', 'target', 'focus', 'pet', 'targettarget', 'boss' },
	cast = { width = 250, height = 18, center = 272 },
	text = { value = 17, percent = 11, small = 11, castName = 12, castTime = 11 },
}
Mapping.FRAME_STYLE_DEFAULT = 'SHOTOKANSPLIT' -- 1.1.0
-- The Classic geometry of a unit for an intent (BANZAI UI 1.5.3): "Player / Target / Focus / ToT width" is a share
-- of the full BANZAI width (the table above is the 50 % share) and a frame keeps its inner end; "Target-of-Target
-- size" sizes that frame about its inner end; Height and Distance from the screen edges move them.
Mapping.CLASSIC_SHARE = { player = 1, target = -1, focus = 1, targettarget = -1 } -- the side a frame grows to: its outer end
Mapping.TOT_SCALE = 0.72
function Mapping.ClassicUnit(unit, intent)
	local base = Mapping.CLASSIC.units[unit]
	if not base then return nil end
	local g = { width = base.width, health = base.health, power = base.power, cx = base.cx, bottom = base.bottom }
	if type(intent) ~= 'table' then return g end
	local side = Mapping.CLASSIC_SHARE[unit]
	if side then
		local width = base.width * (intent.frameWidth or 0.5) / 0.5
		if unit == 'targettarget' then
			local s = (intent.totScale or Mapping.TOT_SCALE) / Mapping.TOT_SCALE
			width, g.health = width * s, base.health * s
		end
		g.cx = base.cx - side * (width - base.width) / 2
		g.width = width
	end
	local spread, height = intent.unitSpread or 0, intent.unitHeight or 0
	if unit == 'player' or unit == 'focus' then g.cx = g.cx + spread elseif unit == 'target' or unit == 'targettarget' then g.cx = g.cx - spread end
	if unit ~= 'pet' and unit ~= 'boss' then g.bottom = g.bottom + height end
	return g
end
-- the bottom strip's height moves what stands on it (BANZAI UI 1.5.3: 32)
function Mapping.BarLift(intent)
	return ((type(intent) == 'table' and intent.barHeight) or Mapping.DESIGN.bar) - Mapping.DESIGN.bar
end
Mapping.SHOTOKAN_SLOT = 12 -- Shotokan with the resource bar style Normal: the height of EllesmereUI's power bar in the resource slot
Mapping.CAST_INNER = 1.1 -- the cast bar's interior starts this many stalks inside its outline
-- EllesmereUI's detached power bar hangs 15 of its own units from the health bar before powerY is added
Mapping.DETACH_GAP = 15
Mapping.LAYOUT = {
	-- the frames beside the two hubs: cx - the frame's centre from the centre line, cy - from the screen bottom
	units = {
		focus = { width = 110, health = 12, power = 7, cx = -395, cy = 360 },
		pet = { width = 105, health = 12, cx = -494, cy = 225 },
		targettarget = { width = 90, health = 10, cx = 249, cy = 768 / Theme.DESIGN_SCALE - 112 },
		boss = { width = 160, health = 20, power = 5, cx = 823.5, cy = 312 },
	},
	classResource = { width = 124, height = 6, cx = 131, bottom = 290 + 70 },
	bars = {
		{ key = 'MainBar', bottom = 78, size = 30, spacing = 6, icons = 12 },
		{ key = 'Bar2', bottom = 42, size = 30, spacing = 6, icons = 12 },
		{ key = 'PetBar', bottom = 114 },
		{ key = 'StanceBar', bottom = 114, cx = -337.5 },
	},
	queue = { cx = 600, cy = 215 },
	chat = { x = 14, y = 46, width = 464, height = 127 },
	-- rows: how far EllesmereUI's two rows of minimap buttons stand from the map's edge - outside BANZAI's bamboo
	-- (the chassis is 10.5 units deep), with 2 units of air
	minimap = { size = 185, x = -21, y = -48, rows = 12.5 },
	buffs = { x = 30, y = -30, size = 25, perRow = 10, rows = 2, spacing = 6, rowGap = 10 },
	-- 1.1.0-dev6 the tracker under BANZAI's minimap: right - its right edge from the map's (EllesmereUI's background
	-- and BANZAI's glass reach on to the bamboo's outer edge); below - its top under the map's lower edge (the bamboo,
	-- EllesmereUI's rows of minimap buttons, the OBJECTIVES header)
	objectives = { right = -6, below = 75 },
	meter = { width = 224.655, height = 128, gap = 15, right = -29.995, bottom = 42 },
}
Mapping.UNIT_ORDER = { 'focus', 'pet', 'targettarget', 'boss' }
-- a frame beside the hubs for an intent: the Target of Target stands beside the Target's resource bar and follows
-- it, at the "Target-of-Target size"
function Mapping.SplitMini(unit, intent)
	local base = Mapping.LAYOUT.units[unit]
	if not base then return nil end
	local g = { width = base.width, health = base.health, power = base.power, cx = base.cx, cy = base.cy }
	if unit == 'targettarget' then
		local target = Mapping.SplitDef('target', intent)
		local s = ((type(intent) == 'table' and intent.totScale) or Mapping.TOT_SCALE) / Mapping.TOT_SCALE
		g.width, g.health = base.width * s, base.health * s
		g.cx, g.cy = target.x + base.cx + (target.bar - Mapping.SPLIT.target.bar), target.y
	end
	return g
end
-- what BANZAI UI does not show, hidden in BANZAI's profile (a hidden action bar's key bindings stay live)
Mapping.HIDDEN_BARS = { 'Bar3', 'Bar4', 'Bar5', 'Bar6', 'Bar7', 'Bar8', 'MicroBar', 'BagBar', 'XPBar', 'RepBar' }
Mapping.HIDDEN_COOLDOWN_BARS = { 'cooldowns', 'utility', 'buffs' }
-- the unlock elements BANZAI gives a place of their own (EllesmereUI's mover keys)
Mapping.ANCHORED = {
	unitFrames = { 'player', 'target', 'focus', 'pet', 'targettarget', 'boss' },
	castBars = { 'ERB_CastBar', 'targetCastbar' },
	classResource = { 'ERB_ClassResource' },
	actionBars = { 'MainBar', 'Bar2', 'PetBar', 'StanceBar' },
	chatPanel = { 'ECHAT_MainChat' },
	minimapPanel = { 'EBS_Minimap' },
	buffsPanel = { 'PAB_Buffs' },
	meterPanel = { 'EDM_Win1' },
	objectivesPanel = { 'EQT_Tracker' },
}
-- ... and whose width BANZAI sets itself
Mapping.MATCHED = { castBars = { 'targetCastbar', 'ERB_CastBar' }, classResource = { 'ERB_ClassResource' } }

-- the cast bar of a split unit: the whole composition wide (health end to resource end); its outline height
function Mapping.CastGeometry(def)
	local height = def.castInterior + 2 * Mapping.CAST_INNER * def.castStalk
	return { width = 2 * (def.inner + def.bar), height = height, interior = def.castInterior,
		inset = Mapping.CAST_INNER * def.castStalk, center = def.y + def.castLift + height / 2 }
end

-- env: { weaveOK, fontOK, locale, k (BANZAI unit -> EllesmereUI unit; nil: no layout can be written),
--        details (Details is loaded), rbCastEnabled, resourceCustom (BANZAI draws this character's class resource itself), splitHealthOnly (option C: the split Player frame is health only), cooldownBars = { [key] = index }, buffTable (the buff bar's
--        own settings table exists), borderGradient (false: this EllesmereUI draws no gradient border), partySync (the party's own section table exists), modules = { uf, rf, rb, ab, chat, dm, qt, mm, cdm = boolean },
--        forever (1.2.0: the client is WoW Forever - Forever.lua) }
-- 1.2.0 WoW Forever: every key BANZAI writes exists in EllesmereUI 10.1.3 on both clients (its defaults tables are the
-- same there; only some default VALUES differ by client). tests/ellesmere/test_eui_release.js checks the Forever
-- mapping against the release's own defaults as well.
function Mapping.Build(intent, env)
	env = env or {}
	local modules = env.modules or {}
	local writes, skipped = {}, {}
	local function W(store, path, value, optional)
		writes[#writes + 1] = { store = store, path = path, value = value, optional = optional or nil }
	end
	local function Skip(what, why) skipped[#skipped + 1] = { what = what, why = why } end

	-- the bar texture in use: the choice, or BANZAI Smooth when the Weave's files cannot be drawn
	local barKey = intent.barTexture
	if not Theme.BAR_TEXTURES[barKey] then barKey = Theme.BAR_TEXTURE_DEFAULT end
	if Theme.BAR_TEXTURES[barKey].strands and env.weaveOK == false then
		Skip('barTexture', 'BANZAI Weave cannot be drawn on this install: BANZAI Smooth is used')
		barKey = Theme.BAR_TEXTURE_FALLBACK
	end
	local weave = Theme.BAR_TEXTURES[barKey].strands ~= nil
	-- under BANZAI's own strand sheet the bar's texture is the smooth one; a stretched Weave is never asked for
	local smoothKey = 'sm:' .. Theme.BAR_TEXTURES.SMOOTH.label
	local groupKey = 'sm:' .. Theme.BAR_TEXTURES[barKey].label
	local empty = RGB(weave and Theme.WeaveEmptyTone() or Theme.TROUGH)

	-- the display face
	local face = Theme.ResolveFace(intent.displayFace, env.locale)
	local fontName = Theme.FONTS[face] and Theme.FONTS[face].media or nil
	if fontName and env.fontOK == false then
		Skip('displayFace', Theme.FONTS[face].label .. ' is not registered: the Information Font is used')
		fontName, face = nil, 'INFORMATION'
	end

	-- the composition: BANZAI units into EllesmereUI's
	local k = (type(env.k) == 'number' and env.k > 0) and env.k or nil
	local layout = intent.layout and k ~= nil
	if intent.layout and not k then Skip('layout', 'the UI scale is not known: sizes and positions are left as they are') end
	local half = Mapping.DESIGN.height / 2
	local function U(v) return math.max(1, math.floor(v * (k or 1) + 0.5)) end       -- a size
	local function P(v) return math.floor(v * (k or 1) * 10 + 0.5) / 10 end         -- an offset
	local function Size(base)
		local size = Theme.DisplaySize(base, (face == 'INFORMATION') and 'INFORMATION' or intent.displayFace, intent.displayScale, env.locale)
		return math.max(6, math.floor(size * (k or 1) + 0.5))
	end
	local function Center(cx, cy) return { point = 'CENTER', relPoint = 'CENTER', x = P(cx), y = P(cy - half) } end
	local function Release(group)
		for _, key in ipairs(Mapping.ANCHORED[group] or {}) do W('anchor', { key }, nil, true) end
		for _, key in ipairs(Mapping.MATCHED[group] or {}) do W('match', { key }, nil, true) end
	end

	local border = Theme.BORDERS[intent.panelBorder] or Theme.BORDERS[Theme.BORDER_DEFAULT]
	-- Frame gradient and Frame intensity: the border's two colours the other way round, at the chosen strength
	local strength = intent.intensity or 1
	local function Strong(c) return { c[1] * strength, c[2] * strength, c[3] * strength } end
	local borderFrom, borderTo = border.from, border.to
	if intent.gradient == 'REVERSE' then borderFrom, borderTo = borderTo, borderFrom end
	-- Health number size: 20 is BANZAI's own size
	local healthScale = (intent.healthSize or 20) / 20
	local nativeGradient = env.borderGradient ~= false
	local lift = Mapping.BarLift(intent)
	-- the unit frame layout: BANZAI SPLIT or BANZAI CLASSIC (anything else reads as the default)
	local classic = intent.frameStyle == 'CLASSIC'
	local shotokan = (not classic and Theme.IsShotokan(intent.frameStyle) and type(env.shotokan) == 'table') and env.shotokan or nil
	local TX = classic and Mapping.CLASSIC.text or Mapping.TEXT

	if intent.unitFrames and modules.uf then
		W('uf', { 'healthBarTexture' }, smoothKey)
		W('uf', { 'darkTheme' }, false)
		for _, unit in ipairs(Mapping.UNITS) do
			W('uf', { unit, 'healthBarTexture' }, smoothKey, true)
			W('uf', { unit, 'textureBg' }, false, true)
			W('uf', { unit, 'darkTheme' }, false, true)
			W('uf', { unit, 'healthBarOpacity' }, 100)
			W('uf', { unit, 'powerBarOpacity' }, 100)
			W('uf', { unit, 'customBgColor' }, empty)
			W('uf', { unit, 'bgClassColored' }, false)
			if intent.healthClassColor then W('uf', { unit, 'healthClassColored' }, true) end
			-- the BANZAI border
			if border.class then
				W('uf', { unit, 'borderClassColored' }, true)
				if nativeGradient then W('uf', { unit, 'borderGradientEnabled' }, false) end
			else
				W('uf', { unit, 'borderClassColored' }, false)
				W('uf', { unit, 'borderColor' }, RGB(Strong(borderFrom)))
				-- the gradient: EllesmereUI's own where it has one (an optional native enhancement, newer than 9.9.6);
				-- otherwise BANZAI draws the same border itself (Branding.lua) over this one-colour border
				if nativeGradient then
					W('uf', { unit, 'borderGradientEnabled' }, true)
					W('uf', { unit, 'borderGradientDir' }, 'HORIZONTAL')
					W('uf', { unit, 'borderGradientColor' }, RGB(Strong(borderTo)))
				end
			end
		end
		-- (a face that cannot draw numbers stays on BANZAI's own titles and names: EllesmereUI's unit texts are values)
		local unitFont = fontName
		if unitFont and not Theme.FaceCovers(face, '0123456789.,%:/- kKmM') then
			unitFont = nil
			Skip('displayFace', Theme.FONTS[face].label .. ' has no digits: EllesmereUI\'s unit texts keep its own font')
		end
		W('font', { ns.Ellesmere.FOLDERS.uf }, unitFont, true) -- nil: the module follows EllesmereUI's global font
		-- BANZAI's identity hub stands between the bars: no portrait of EllesmereUI's
		for _, unit in ipairs(Mapping.UNITS) do W('uf', { unit, 'showPortrait' }, false) end
		W('uf', { 'focus', 'leftTextSize' }, Size(TX.small))
		W('uf', { 'focus', 'rightTextSize' }, Size(TX.small))
		if classic then
			-- BANZAI CLASSIC: the texts inside the bars - the value at the outer end, the percent at the inner end
			local Cc = Mapping.CLASSIC
			local value, percent = intent.healthText and 'curhpshort' or 'none', (intent.healthText and intent.healthPercent) and 'perhp' or 'none'
			W('uf', { 'player', 'leftTextContent' }, value)
			W('uf', { 'player', 'rightTextContent' }, percent)
			W('uf', { 'target', 'leftTextContent' }, percent)
			W('uf', { 'target', 'rightTextContent' }, value)
			W('uf', { 'player', 'leftTextSize' }, Size(Cc.text.value * healthScale))
			W('uf', { 'player', 'rightTextSize' }, Size(Cc.text.percent))
			W('uf', { 'target', 'leftTextSize' }, Size(Cc.text.percent))
			W('uf', { 'target', 'rightTextSize' }, Size(Cc.text.value * healthScale))
			if layout then
				Release('unitFrames')
				for _, unit in ipairs(Cc.order) do
					local g = Mapping.ClassicUnit(unit, intent)
					local height = U(g.health) + (g.power and U(g.power) or 0)
					W('uf', { unit, 'frameWidth' }, U(g.width))
					W('uf', { unit, 'healthHeight' }, U(g.health))
					if g.power then
						W('uf', { unit, 'powerHeight' }, U(g.power))
						W('uf', { unit, 'powerPosition' }, 'below')
					end
					-- (Mapping.ClassicUnit: the width share, the Target-of-Target size, Height and Distance from the screen edges)
					W('uf', { 'positions', unit }, { point = 'CENTER', relPoint = 'CENTER', x = P(g.cx), y = P(g.bottom - half) + height / 2 }, true)
				end
			end
		else
		-- The Target's auras clear of BANZAI's texts: its buffs beside the health bar's outer end (above it stands
		-- the health value), its debuffs under the health bar (BANZAI draws the Target's name under the resource bar)
		W('uf', { 'target', 'buffAnchor' }, 'left', true)
		W('uf', { 'target', 'debuffAnchor' }, 'bottomleft', true)
		-- BANZAI SPLIT: Player and Target
		for _, unit in ipairs(Mapping.SPLIT_ORDER) do
			local def = Mapping.SplitDef(unit, intent)
			-- 1.1.0-dev4 SHOTOKAN (the Player only): BANZAI's own block shows health and its texts; EllesmereUI's frame
			-- stands under the health bar's trough (clicks), its own texts off
			local sk = (unit == 'player') and shotokan or nil
			-- the health value above the bar's outer end, the percent above its inner end
			W('uf', { unit, 'leftTextContent' }, (intent.healthText and not sk) and 'curhpshort' or 'none')
			W('uf', { unit, 'rightTextContent' }, (intent.healthText and intent.healthPercent and not sk) and 'perhp' or 'none')
			W('uf', { unit, 'leftTextSize' }, Size(def.value * healthScale))
			W('uf', { unit, 'rightTextSize' }, Size(def.percent))
			-- the resource in the class colour, its value above its outer end
			W('uf', { unit, 'powerClassColored' }, true, true)
			-- (1.1.0-dev3 option C: BANZAI's own bar carries the Player's power and that half shows health - no resource value over it)
			-- (1.1.0-dev7 Shotokan with BANZAI's bar: EllesmereUI's Player power bar is not drawn, so its value text has no bar
			-- to stand on - the dev6 live test met that number over the pip frame's lower edge)
			W('uf', { unit, 'powerPercentText' }, (intent.powerText and not (unit == 'player' and (env.splitHealthOnly or (sk and env.resourceCustom)))) and 'right' or 'none')
			W('uf', { unit, 'powerTextFormat' }, 'curpp')
			W('uf', { unit, 'powerPercentSize' }, Size(def.value))
			if layout and sk then
				local h = U(sk.wh)
				W('uf', { unit, 'frameWidth' }, U(sk.ww))
				W('uf', { unit, 'healthHeight' }, h)
				if env.resourceCustom then
					-- BANZAI's bar owns the power: EllesmereUI's own Player power bar is not drawn
					W('uf', { unit, 'powerPosition' }, 'none')
				else
					-- "Normal": EllesmereUI's own power bar stands in the resource slot, over the emblem (a detached bar:
					-- its top hangs DETACH_GAP under the health bar's bottom, then powerY up)
					local slot = Mapping.SHOTOKAN_SLOT * sk.scale
					W('uf', { unit, 'powerPosition' }, 'detached_bottom')
					W('uf', { unit, 'powerWidth' }, U(sk.ww))
					W('uf', { unit, 'powerHeight' }, U(slot))
					-- (1.1.0-dev9 Shotokan Split: the resource slot is the row's right half - the bar right of the health bar)
					W('uf', { unit, 'powerX' }, sk.split and P(sk.resX - sk.wx) or 0)
					W('uf', { unit, 'powerY' }, Mapping.DETACH_GAP + P((sk.resY + slot / 2) - (sk.wy - sk.wh / 2)))
				end
				W('uf', { 'positions', unit }, { point = 'CENTER', relPoint = 'CENTER', x = P(sk.wx), y = P(sk.wy) }, true)
			elseif layout then
				local w, h = U(def.bar), U(def.height)
				W('uf', { unit, 'frameWidth' }, w)
				W('uf', { unit, 'healthHeight' }, h)
				-- the resource bar right of the hub, level with the health bar (EllesmereUI's detached power bar:
				-- its top hangs DETACH_GAP under the health bar's bottom, then powerX right and powerY up)
				W('uf', { unit, 'powerPosition' }, 'detached_bottom')
				W('uf', { unit, 'powerWidth' }, w)
				W('uf', { unit, 'powerHeight' }, h)
				W('uf', { unit, 'powerX' }, w + P(2 * def.inner))
				W('uf', { unit, 'powerY' }, Mapping.DETACH_GAP + h)
				W('uf', { 'positions', unit }, Center(def.x - def.inner - def.bar / 2, def.y), true)
				-- the texts above the bars (a text slot's middle starts on the bar's middle)
				local lift = h / 2 + P(2) -- (the texts' lift, not the bottom strip's)
				W('uf', { unit, 'leftTextX' }, -5)
				W('uf', { unit, 'leftTextY' }, lift + Size(def.value * healthScale) / 2)
				W('uf', { unit, 'rightTextX' }, 5)
				W('uf', { unit, 'rightTextY' }, lift + Size(def.percent) / 2)
				W('uf', { unit, 'powerPercentX' }, 2)
				W('uf', { unit, 'powerPercentY' }, lift + Size(def.value) / 2)
			end
		end
		if layout then
			Release('unitFrames')
			for _, unit in ipairs(Mapping.UNIT_ORDER) do
				local g = Mapping.SplitMini(unit, intent)
				W('uf', { unit, 'frameWidth' }, U(g.width))
				W('uf', { unit, 'healthHeight' }, U(g.health))
				if g.power then
					W('uf', { unit, 'powerHeight' }, U(g.power))
					W('uf', { unit, 'powerPosition' }, 'below')
				end
				W('uf', { 'positions', unit }, Center(g.cx, g.cy), true)
			end
		end
		end
	elseif intent.unitFrames then
		Skip('unitFrames', 'EllesmereUI Unit Frames is not loaded')
	end

	if intent.castBars and intent.unitFrames and modules.uf then
		local player, target = Mapping.SplitDef('player', intent), Mapping.SplitDef('target', intent)
		W('uf', { 'castBarTexture' }, 'inherit')
		W('uf', { 'castTextureBg' }, false, true)
		-- The player's own cast. EllesmereUI has two player cast bars: the Resource Bars one (on by default)
		-- and the Unit Frames one (off by default). BANZAI never turns on a second: it styles the one in use,
		-- and turns the Unit Frames one on only when Resource Bars does not provide one.
		if modules.rb and env.rbCastEnabled ~= false then
			local e = empty
			W('rb', { 'castBar', 'texture' }, smoothKey)
			W('rb', { 'castBar', 'textureBg' }, false)
			W('rb', { 'castBar', 'fillOpacity' }, 100)
			if intent.castColors then
				W('rb', { 'castBar', 'classColored' }, false)
				W('rb', { 'castBar', 'fillR' }, Theme.CAST.own[1])
				W('rb', { 'castBar', 'fillG' }, Theme.CAST.own[2])
				W('rb', { 'castBar', 'fillB' }, Theme.CAST.own[3])
			end
			W('rb', { 'castBar', 'bgR' }, e.r)
			W('rb', { 'castBar', 'bgG' }, e.g)
			W('rb', { 'castBar', 'bgB' }, e.b)
			W('rb', { 'castBar', 'bgA' }, 1)
			W('rb', { 'castBar', 'showIcon' }, true)
			W('rb', { 'castBar', 'showTimer' }, intent.castTimer and true or false)
			W('rb', { 'castBar', 'timerSize' }, Size(TX.castTime))
			W('rb', { 'castBar', 'showSpellText' }, intent.castName and true or false)
			W('rb', { 'castBar', 'spellTextSize' }, Size(TX.castName))
			W('uf', { 'player', 'showPlayerCastbar' }, false) -- never two player cast bars
			if layout and classic then
				-- BANZAI CLASSIC: the player's cast bar on the centre line under the frames (the Target's hangs under its frame, EllesmereUI's own place)
				local c = Mapping.CLASSIC.cast
				W('anchor', { 'ERB_CastBar' }, nil, true)
				W('match', { 'ERB_CastBar' }, nil, true)
				W('rb', { 'castBar', 'width' }, U(c.width))
				W('rb', { 'castBar', 'height' }, U(c.height))
				W('rb', { 'castBar', 'unlockPos' }, { point = 'CENTER', relPoint = 'CENTER', x = 0, y = P(c.center - half) }, true)
			elseif layout then
				local c = Mapping.CastGeometry(player)
				Release('castBars')
				-- EllesmereUI's frame is the bar plus its icon (a square of the bar's height)
				W('rb', { 'castBar', 'height' }, U(c.interior))
				-- (1.1.0-dev5 Shotokan: the cast bar's outline is the health bar's width)
				W('rb', { 'castBar', 'width' }, U(((shotokan and shotokan.castW) or c.width) - 2 * c.inset) - U(c.interior))
				-- (1.1.0-dev5 Shotokan and Shotokan Ghost: the cast bar stands in the emblem slot, between the resource bar and
				-- the health bar; dev4 had it under the block's name line)
				if shotokan then
					W('rb', { 'castBar', 'unlockPos' }, { point = 'CENTER', relPoint = 'CENTER', x = P(shotokan.castX or shotokan.x), y = P(shotokan.castY) }, true)
				else
					W('rb', { 'castBar', 'unlockPos' }, Center(player.x, c.center), true)
				end
			end
		else
			W('uf', { 'player', 'showPlayerCastbar' }, true)
		end
		W('uf', { 'player', 'showPlayerCastIcon' }, true)
		W('uf', { 'player', 'showCastDuration' }, intent.castTimer and true or false)
		W('uf', { 'player', 'castFillOpacity' }, 100)
		if intent.castColors then
			W('uf', { 'player', 'castbarClassColored' }, false)
			W('uf', { 'player', 'castbarFillColor' }, RGB(Theme.CAST.own))
		end
		W('uf', { 'player', 'playerCastbarHeight' }, U(Mapping.CAST_HEIGHT))
		W('uf', { 'player', 'castSpellNameSize' }, Size(TX.castName))
		W('uf', { 'player', 'castDurationSize' }, Size(TX.castTime))
		-- a target's / focus's cast: amber when it can be interrupted, steel when it cannot
		for _, unit in ipairs({ 'target', 'focus' }) do
			W('uf', { unit, 'showCastbar' }, true)
			W('uf', { unit, 'showCastIcon' }, true)
			W('uf', { unit, 'showCastDuration' }, intent.castTimer and true or false)
			W('uf', { unit, 'castFillOpacity' }, 100)
			if intent.castColors then
				W('uf', { unit, 'castbarClassColored' }, false)
				W('uf', { unit, 'castbarFillColor' }, RGB(Theme.CAST.interruptible))
				W('uf', { unit, 'castbarUninterruptibleColor' }, RGB(Theme.CAST.uninterruptible))
			end
			W('uf', { unit, 'castbarHeight' }, U((unit == 'target' and not classic) and target.castInterior or Mapping.CAST_HEIGHT))
			W('uf', { unit, 'castSpellNameSize' }, Size(TX.castName - 1))
			W('uf', { unit, 'castDurationSize' }, Size(TX.castTime - 1))
		end
		if layout and not classic then
			-- the Target's cast bar over its hub, the whole composition wide (its own place and width: it no
			-- longer hangs under the frame or takes the frame's width)
			local c = Mapping.CastGeometry(target)
			if not (modules.rb and env.rbCastEnabled ~= false) then Release('castBars') end
			-- (Unit Frames' castbarWidth is the whole holder, its icon included - unlike Resource Bars' width)
			W('uf', { 'target', 'castbarWidth' }, U(c.width - 2 * c.inset))
			W('uf', { 'positions', 'targetCastbar' }, Center(target.x, c.center), true)
		end
	end

	-- Resource Bars: the class resource above the Player's resource bar; its own power bar off - the Player's
	-- resource bar is the unit frame's
	if intent.unitFrames and modules.rb and layout then W('rb', { 'primary', 'enabled' }, false) end
	if intent.unitFrames and modules.rb and layout and not classic then
		local c = Mapping.LAYOUT.classResource
		Release('classResource')
		W('rb', { 'secondary', 'pipWidth' }, U(c.width))
		W('rb', { 'secondary', 'pipHeight' }, U(c.height))
		local pd = Mapping.SplitDef('player', intent)
		if shotokan then
			-- (Shotokan with the style Normal: EllesmereUI's own class resource on the block's centre line, over the slot)
			W('rb', { 'secondary', 'unlockPos' }, { point = 'CENTER', relPoint = 'CENTER', x = P(shotokan.resX or shotokan.x), y = P(shotokan.resY + Mapping.SHOTOKAN_SLOT * shotokan.scale + c.height) }, true)
		else
			W('rb', { 'secondary', 'unlockPos' }, Center(pd.x + c.cx + (pd.bar - Mapping.SPLIT.player.bar), c.bottom + (pd.y - Mapping.SPLIT.player.y) + c.height / 2), true)
		end
	end

	-- 1.1.0 BANZAI custom class resource bar (Resource.lua): while BANZAI draws this character's class resource
	-- itself, EllesmereUI's own is switched off in BANZAI's profile - one setting, kept in the ledger, so
	-- "Normal" (or a class / spec without BANZAI art, or a resource the client withholds) gives it back exactly.
	if env.resourceCustom and modules.rb then W('rb', { 'secondary', 'enabled' }, false) end
	-- 1.2.0 WOW FOREVER: there EllesmereUI shows the class resource on the Player unit frame itself (EllesmereUI 10.1.3
	-- EllesmereUIUnitFrames.lua: player.showClassPowerBar defaults to true on Forever - "the client's own combo point art is
	-- stood down there" - while Resource Bars' secondary defaults to off). While BANZAI draws this character's class
	-- resource, that one is switched off too: one setting of the Player's, a key EllesmereUI has on both clients, kept in
	-- the ledger like the other (Normal, a class / tree without a BANZAI bar: given back exactly). Retail: never written.
	if env.forever and env.resourceCustom and intent.unitFrames and modules.uf then W('uf', { 'player', 'showClassPowerBar' }, false) end

	if intent.groupFrames and modules.rf then
		for _, prefix in ipairs({ '', 'party_' }) do
			local optional = prefix ~= ''
			W('rf', { prefix .. 'healthBarTexture' }, groupKey, optional)
			W('rf', { prefix .. 'textureBg' }, weave, optional)
			W('rf', { prefix .. 'healthBarOpacity' }, 100, optional)
			W('rf', { prefix .. 'customBgColor' }, empty, optional)
			W('rf', { prefix .. 'bgClassColored' }, false, optional)
		end
		-- Party style (BANZAI SPLIT): the identity circle stands in the middle of a party member's bar (Branding.lua),
		-- so the name runs across the bar's lower part - EllesmereUI's own name position, for the party only (its
		-- "text" section unsynced from the raid's, the one key overridden)
		if not classic and intent.splitParty and intent.identityCircles then
			if env.partySync then
				W('rf', { 'partySyncSections', 'textDisplay' }, false, true)
			else
				W('rf', { 'partySyncSections' }, { textDisplay = false }, true)
			end
			W('rf', { 'party_namePosition' }, 'bottom', true)
		end
	elseif intent.groupFrames then
		Skip('groupFrames', 'EllesmereUI Raid & Party Frames is not loaded')
	end

	-- the two main action bars in the BANZAI relationship (one above the other, on the centre line, clear of
	-- the bottom strip), the pet and stance bars above them; buttons stay EllesmereUI's secure buttons
	if intent.actionBars and modules.ab and layout then
		Release('actionBars')
		-- Button size and Spacing (BANZAI UI 1.5.3: 30 and 6): a larger button or gap lifts the rows above it by as much
		local size, spacing = intent.abSize or 30, intent.abSpacing or 6
		local grow = (size + spacing) - 36
		local style = intent.actionStyle
		for index, base in ipairs(Mapping.LAYOUT.bars) do
			local bar = { key = base.key, cx = base.cx, size = base.size and size, spacing = base.spacing and spacing, icons = base.icons,
				bottom = base.bottom + lift + ((index == 1) and grow or (index >= 3) and 2 * grow or 0) }
			if bar.size then
				W('ab', { 'bars', bar.key, 'buttonWidth' }, U(bar.size))
				W('ab', { 'bars', bar.key, 'buttonHeight' }, U(bar.size))
				W('ab', { 'bars', bar.key, 'buttonPadding' }, U(bar.spacing))
				W('ab', { 'bars', bar.key, 'numIcons' }, bar.icons)
				W('ab', { 'bars', bar.key, 'numRows' }, 1)
				-- Button style: BANZAI squares (square, readable, BANZAI's border), circles (EllesmereUI's own
				-- circle shape), or EllesmereUI's own buttons as the profile had them
				if style == 'CIRCLE' then
					W('ab', { 'bars', bar.key, 'buttonShape' }, 'circle')
				elseif style ~= 'FRAMEWORK' then
					W('ab', { 'bars', bar.key, 'buttonShape' }, 'none')
				end
				if (intent.abKeybind or 1) ~= 1 then W('ab', { 'bars', bar.key, 'keybindFontSize' }, math.max(6, math.floor(12 * intent.abKeybind + 0.5)), true) end
				if (intent.abCount or 1) ~= 1 then W('ab', { 'bars', bar.key, 'countFontSize' }, math.max(6, math.floor(12 * intent.abCount + 0.5)), true) end
			end
			-- the mover's own form: the bar's growth edge from the screen's centre
			W('ab', { 'barPositions', bar.key }, { point = 'BOTTOM', relPoint = 'CENTER', x = P(bar.cx or 0), y = P(bar.bottom - half) }, true)
		end
	elseif intent.actionBars and not modules.ab then
		Skip('actionBars', 'EllesmereUI Action Bars is not loaded')
	end

	-- What BANZAI UI does not show, hidden in BANZAI's profile only: the further action bars (EllesmereUI keeps
	-- a hidden bar's key bindings live), the micro and bag bars (the micro menu stays on the minimap's middle
	-- click and on its keys), the XP and reputation bars, the Cooldown Manager's bars.
	if intent.declutter then
		if modules.ab then
			for _, key in ipairs(Mapping.HIDDEN_BARS) do
				W('ab', { 'bars', key, 'barVisibility' }, 'never')
				W('ab', { 'bars', key, 'alwaysHidden' }, true)
			end
			if layout then
				local q = Mapping.LAYOUT.queue
				W('ab', { 'barPositions', 'QueueStatus' }, Center(q.cx, q.cy), true) -- the queue eye clear of the meter and the strip
			end
		end
		if modules.cdm then
			for _, key in ipairs(Mapping.HIDDEN_COOLDOWN_BARS) do
				local index = env.cooldownBars and env.cooldownBars[key]
				if index then W('cdm', { 'cdmBars', 'bars', index, 'barVisibility' }, 'never') end
			end
		end
	end

	-- the chat inside the BANZAI CHAT chassis: its place and size, its own background transparent, its own
	-- tabs as the labels on the bamboo header (the title's font at half its size, selected 100 %, the rest 50 %)
	if intent.chatPanel and modules.chat then
		W('chat', { 'chat', 'hideBorders' }, true)
		W('chat', { 'chat', 'activeUnderline' }, false)
		W('chat', { 'chat', 'activeTabBorder' }, false)
		W('chat', { 'chat', 'inputOnTop' }, true)
		W('chat', { 'chat', 'sidebarVisibility' }, 'never') -- BANZAI's chat has no icon column beside it
		W('chat', { 'chat', 'tabFontSize' }, Size(Mapping.TEXT.tab))
		-- the channel labels on the bamboo are BANZAI's own (Panels.lua): EllesmereUI's tab text under them is
		-- transparent, so no name is seen twice. Its tabs stay what they are: the real, clickable tabs.
		W('chat', { 'chat', 'tabFontColor' }, { r = Theme.INK[1], g = Theme.INK[2], b = Theme.INK[3], a = 0 })
		W('chat', { 'chat', 'tabFontColorActive' }, { r = Theme.INK[1], g = Theme.INK[2], b = Theme.INK[3], a = 0 })
		W('chat', { 'chat', 'tabBackgroundColor' }, { r = 0.03, g = 0.045, b = 0.05, a = 0 })
		W('chat', { 'chat', 'tabBackgroundColorActive' }, { r = 0.03, g = 0.045, b = 0.05, a = 0 })
		if fontName then W('chat', { 'chat', 'tabFont' }, fontName) end
		if layout then
			local c = Mapping.LAYOUT.chat
			Release('chatPanel')
			W('chat', { 'chat', 'chatPosition' }, { point = 'BOTTOMLEFT', relPoint = 'BOTTOMLEFT', x = P(c.x), y = P(c.y + lift) }, true)
			W('chat', { 'chat', 'chatSize' }, { w = U(c.width), h = U(c.height) }, true)
		end
	end

	-- the meter: Details when it is there (EllesmereUI's own windows hidden, never two meters); otherwise
	-- EllesmereUI's window inside the BANZAI chassis
	if modules.dm then
		if env.details then
			W('dm', { 'dm', 'visibility' }, 'never')
		elseif intent.meterPanel and layout then
			local m = Mapping.LAYOUT.meter
			Release('meterPanel')
			W('dm', { 'dm', 'windows', 1, 'width' }, U(2 * m.width + m.gap))
			W('dm', { 'dm', 'windows', 1, 'height' }, U(m.height))
			W('dm', { 'dm', 'windows', 1, 'position' }, { point = 'BOTTOMRIGHT', relPoint = 'BOTTOMRIGHT', x = P(m.right), y = P(m.bottom + lift) }, true)
		end
	end

	if intent.minimapPanel and modules.mm then
		W('mm', { 'minimap', 'shape' }, 'square')
		W('mm', { 'minimap', 'borderSize' }, 0) -- the bamboo is the border
		W('mm', { 'minimap', 'locationMode' }, 'none') -- BANZAI draws the zone name above the frame
		-- EllesmereUI's own rows of buttons (the Addon Buttons toggle and its extra buttons; tracking, calendar,
		-- mail) stand flush against the map by default - half under the bamboo. Its own "Distance from Map".
		W('mm', { 'minimap', 'btnRowDistance' }, U(Mapping.LAYOUT.minimap.rows))
		W('mm', { 'minimap', 'elementRowDistance' }, U(Mapping.LAYOUT.minimap.rows))
		-- the friends-online button doubles FRIENDS on BANZAI's bottom strip
		if intent.declutter and intent.infoBar then W('mm', { 'minimap', 'hideExtraBtns', 'friendsOnline' }, true) end
		if layout then
			local m = Mapping.LAYOUT.minimap
			Release('minimapPanel')
			W('mm', { 'minimap', 'mapSize' }, U(m.size), true)
			W('mm', { 'minimap', 'position' }, { point = 'TOPRIGHT', relPoint = 'TOPRIGHT', x = P(m.x), y = P(m.y) }, true)
		end
	end

	-- The player's buffs: EllesmereUI's own Player Aura Bars (its icons, tooltips, cancelling). Its per-bar
	-- table (defaultBuffs) is what its grid reads - the module-level keys of the same names are not read - so
	-- BANZAI's rows go there: ten per row, two rows, growing right from the top-left corner, which fills the
	-- BUFFS chassis (the container is the size of the whole grid).
	if intent.buffsPanel and modules.uf then
		local b = Mapping.LAYOUT.buffs
		local rows = (intent.buffsRows == '3') and 3 or b.rows
		local grid = { growDirection = 'RIGHT', iconsPerRow = b.perRow, maxRows = rows, maxTotal = b.perRow * rows }
		if layout then grid.iconSize, grid.padding, grid.rowSpacing = U(b.size * (intent.buffScale or 1)), U(b.spacing), U(b.rowGap) end
		W('uf', { 'playerAuraBars', 'enabled' }, true, true)
		W('uf', { 'playerAuraBars', 'pabEditModeSeeded' }, true, true) -- its place is BANZAI's, not seeded from the game's buff frame
		if env.buffTable then
			for _, key in ipairs({ 'growDirection', 'iconsPerRow', 'maxRows', 'maxTotal', 'iconSize', 'padding', 'rowSpacing' }) do
				if grid[key] ~= nil then W('uf', { 'playerAuraBars', 'defaultBuffs', key }, grid[key], true) end
			end
		else
			W('uf', { 'playerAuraBars', 'defaultBuffs' }, grid, true) -- EllesmereUI makes this table only when the bar is first built
		end
		if layout then
			Release('buffsPanel')
			W('uf', { 'playerAuraBars', 'buffsPos' }, { point = 'TOPLEFT', relPoint = 'TOPLEFT', x = P(intent.buffsX or b.x), y = P(-(intent.buffsY or -b.y)), design = true }, true)
		end
	end

	if intent.objectivesPanel and modules.qt then
		W('qt', { 'questTracker', 'showTopLine' }, false) -- BANZAI's gradient edge is the top line
		-- 1.1.0-dev6 the tracker's PLACE. BANZAI's profile never said one, so the game's Edit Mode layout placed it: by
		-- default in the game's right-hand column under its own minimap cluster - which EllesmereUI only makes
		-- invisible and which is lower on the screen than BANZAI's larger map. A tracker there is tucked behind
		-- BANZAI's minimap; where it stood depended on the Edit Mode layout of the moment, not on BANZAI. With the
		-- BANZAI minimap the place is now BANZAI's: EllesmereUI's own "position" (what its Unlock Mode saves),
		-- which it writes into the active Edit Mode layout and re-asserts after every layout apply.
		if layout and intent.minimapPanel and modules.mm then
			local m, o = Mapping.LAYOUT.minimap, Mapping.LAYOUT.objectives
			Release('objectivesPanel')
			W('qt', { 'questTracker', 'position' }, { point = 'TOPRIGHT', relPoint = 'TOPRIGHT', x = P(m.x + o.right), y = P(m.y - m.size - o.below) }, true)
		end
	end

	-- 1.1.0-dev11 TARGET VISIBILITY, the part EllesmereUI Nameplates does itself (its own settings, on its own plates,
	-- in and out of combat): the target's plate larger, every other plate fainter while there is a target (the focus
	-- kept whole), a thicker health bar, enemy players in their class colour. A profile keeps only what differs from
	-- EllesmereUI's defaults, so every one of these may be absent before BANZAI writes it (optional).
	if intent.targetFocus and modules.np then
		local np = Mapping.Nameplates(intent)
		for _, key in ipairs(Mapping.NAMEPLATE_KEYS) do W('np', { key }, np[key], true) end
	end

	-- The panel material. Where a BANZAI chassis stands around a panel it carries the material itself (Glass,
	-- Solid, and Hardkorh Parchment - a paper that is never stretched), and EllesmereUI's own background is
	-- transparent. A panel without a chassis takes Glass / Solid as its colour and opacity; Parchment cannot be
	-- said as a colour, so such a panel keeps its own background and it is said.
	local material = Theme.MATERIALS[intent.panelBackground] or Theme.MATERIALS[Theme.MATERIAL_DEFAULT]
	local saidParchment = false
	for _, panel in ipairs(Mapping.PANELS) do
		if modules[panel.store] and not (panel.store == 'dm' and env.details) then
			if intent[panel.chassis] then
				W(panel.store, { panel.key, 'bgAlpha' }, 0)
			elseif intent.panels then
				if material.tile then
					if not saidParchment then
						saidParchment = true
						Skip('panelBackground', 'Hardkorh Parchment is a paper that is never stretched: a panel without its BANZAI chassis keeps its own background')
					end
				else
					W(panel.store, { panel.key, 'bgR' }, material.tone[1])
					W(panel.store, { panel.key, 'bgG' }, material.tone[2])
					W(panel.store, { panel.key, 'bgB' }, material.tone[3])
					W(panel.store, { panel.key, 'bgAlpha' }, (intent.panelBackground == 'GLASS') and (intent.glassOpacity or material.alpha) or material.alpha)
				end
			end
		end
	end

	return { writes = writes, skipped = skipped, barTexture = barKey, textureKey = smoothKey, groupTextureKey = groupKey, face = face, fontName = fontName, layout = layout, k = k, frameStyle = classic and 'CLASSIC' or (shotokan and intent.frameStyle or 'SPLIT') }
end

-- 1.1.0-dev11 BANZAI's target visibility as EllesmereUI Nameplates says it: its scale and its opacity are whole
-- percents (targetScale 100 - 200, nonTargetAlpha 0 - 100: 100 is its "off"), its health bar's height a whole number.
Mapping.NAMEPLATE_KEYS = { 'targetScale', 'nonTargetAlpha', 'nonTargetKeepFocus', 'healthBarHeight', 'enemyPlayerEnemyColor' }
function Mapping.Nameplates(intent)
	local L = Theme.LIMITS
	local function In(value, limit) return math.max(limit[1], math.min(limit[2], (type(value) == 'number' and value == value) and value or limit[3])) end
	return {
		targetScale = math.floor(In(intent.targetScale, L.targetScale) * 100 + 0.5),
		nonTargetAlpha = math.floor(In(intent.nonTargetAlpha, L.nonTargetAlpha) * 100 + 0.5),
		nonTargetKeepFocus = true,      -- the focus is never faded: it has its own highlight
		healthBarHeight = math.floor(In(intent.plateHeight, L.plateHeight) + 0.5),
		enemyPlayerEnemyColor = false,  -- enemy players in their class colour, not one enemy colour
	}
end

function Mapping.PathText(entry)
	local parts = {}
	for i, key in ipairs(entry.path) do parts[i] = tostring(key) end
	return entry.store .. ':' .. table.concat(parts, '.')
end
