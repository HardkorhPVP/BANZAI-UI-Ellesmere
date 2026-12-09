--[[
	BANZAI UI - EllesmereUI edition - Intent.lua

	BANZAI's visual intent: the choices a player makes about the BANZAI look, in BANZAI's own terms. No key
	here is an EllesmereUI key and no value an EllesmereUI value (Mapping.lua turns intent into EllesmereUI
	settings; a different framework would need a different Mapping and the same Intent).

	This table is the Character Sync boundary: what a later milestone sends from the master character to an
	alt is exactly Intent.Export() - never EllesmereUI's profile data.

	Where a key has the same meaning in BANZAI UI 1.5.3 (Banzai Art's Theme.DEFAULTS) it has the same name and
	values, so the two products can share a master's choices: barTexture, displayFace, displayScale,
	panelBorder, panelBackground.
]]
local _, ns = ...
local Theme = ns.Theme

local Intent = {}
ns.Intent = Intent

Intent.VERSION = 5

Intent.DEFAULTS = {
	barTexture = 'WEAVE',             -- WEAVE | SMOOTH                       the bar material, filled and empty
	displayFace = 'BANZAI_DEFAULT',   -- AUTO | BANZAI_DEFAULT | SHOJUMARU | INFORMATION
	displayScale = 1,                 -- 0.85 .. 1.2                          on top of the face's own 105 %
	panelBorder = 'HARDKORH',         -- HARDKORH | BANZAI | CLASS            the frame border's colours
	panelBackground = 'GLASS',        -- GLASS | SOLID | PARCHMENT            the material of BANZAI's own surfaces
	unitFrames = true,                -- the BANZAI treatment on Player / Target / Focus
	castBars = true,                  -- ... and on their cast bars (BANZAI cast colours, the bar material)
	groupFrames = true,               -- the same health material on party / raid frames (material only)
	panels = true,                    -- the panel material on the framework's chat, meter and objectives panels
	healthClassColor = true,          -- health in the unit's class colour (off: the framework's own choice stays)
	-- 0.2.0: the BANZAI composition and BANZAI's own presentation surfaces
	layout = true,                    -- the BANZAI composition: where the framework's frames sit and how big they are
	actionBars = true,                -- the two main action bars in the BANZAI relationship, the BANZAI border on their buttons
	chatPanel = true,                 -- the CHAT chassis
	meterPanel = true,                -- the DAMAGE / HEALING chassis
	buffsPanel = true,                -- the BUFFS panel
	minimapPanel = true,              -- the minimap chassis and the zone name
	objectivesPanel = true,           -- the OBJECTIVES presentation
	infoBar = true,                   -- the bottom information strip
	castHistory = false,              -- Cast History (1.1.0: off by default - the BANZAI look as its author plays it)
	classArt = true,                  -- the BANZAI identity hub on Player / Target
	-- 0.3.0
	minimapButtons = true,            -- 0.4.0: the BANZAI minimap button collector
	declutter = true,                 -- what BANZAI UI does not show is hidden in BANZAI's profile: the Cooldown Manager's bars, action bars 3 - 8, the micro / bag / XP / reputation bars
	-- 1.0.0: the choices of BANZAI UI 1.5.3 (the same names and meanings where the setting is the same one)
	frameStyle = 'SHOTOKANSPLIT',     -- 1.1.0 the default is Shotokan Split; CLASSIC | SPLIT | SHOTOKAN | GHOST | SHOTOKANSPLIT   the unit frame layout of Player / Target (Shotokan: the Player only)
	classicArtScale = 0.7,            -- BANZAI CLASSIC: the identity art and the bundles, of their 1.5.3 anchor size
	bambooArt = false,                -- BANZAI CLASSIC: the tied bamboo bundles on Player / Target (1.1.0: off by default)
	splitPlayerX = 0, splitPlayerY = 290,   -- BANZAI SPLIT: the Player hub's centre - right of the centre line, above the screen bottom
	splitTargetX = 0, splitTargetY = 112,   -- ... the Target hub's centre - right of the centre line, below the screen top
	splitScale = 1,                   -- BANZAI SPLIT: bar length and height
	splitHubScale = 1,                -- ... the central hubs
	splitThickness = 1,               -- ... the bars' thickness on top of the scale
	healthText = true,                -- the health value and percent on Player / Target
	powerText = true,                 -- the resource value on Player / Target
	castName = true,                  -- the spell name on the cast bars
	castTimer = true,                 -- the remaining time on the cast bars
	glassOpacity = 0.72,              -- the Glass material of BANZAI's panels
	parchmentBrightness = 1,          -- Hardkorh Parchment
	actionStyle = 'SQUARE',           -- SQUARE | CIRCLE | FRAMEWORK
	abSize = 30, abSpacing = 6,       -- the two main action bars
	abKeybind = 1, abCount = 1,       -- key binding and count text, of the framework's own size
	castEntries = 4, castOpacity = 0.9, castScale = 1, -- Cast History
	barOpacity = 0.62,                -- the bottom strip's glass (1.1.0: 0.62)
	panelTips = true,                 -- the bottom strip's tooltips
	panelTipsCombat = false,          -- ... in combat too
	panelTipAnchor = 'ITEM',          -- ITEM | CURSOR
	zoneLabel = true,                 -- the zone name over the minimap
	buffsRows = '2',                  -- '2' | '3' rows of ten in the BUFFS panel
	healthPercent = true,             -- the percent part of the health text
	specNames = true,                 -- the specialisation line on the Player frame
	unitHeight = 0, unitSpread = 18,  -- (1.1.0: spread 18) BANZAI CLASSIC: Player / Target / Focus / ToT up or down; Player and Target toward (+) or away from the centre
	castColors = true,                -- BANZAI cast colours: the player's own cast lime, an interruptible cast amber, a protected one steel
	ringIntensity = 1,                -- the strength of the BANZAI button border
	buffScale = 1, buffsX = 30, buffsY = 30, -- the BUFFS panel: icon size, the icons' top-left corner from the screen's
	-- 1.0.0-RC2: every further choice of BANZAI UI 1.5.3 (its names, its values, its limits)
	gradient = 'FORWARD',             -- FORWARD | REVERSE                    the direction of the horizontal frame gradient
	intensity = 1,                    -- the colour strength of the frames
	borderScale = 0.7,                -- the bamboo's thickness on BANZAI's panels (1 = 10 units; 1.1.0: 0.7, the slimmer bamboo)
	logo = true,                      -- the small BANZAI wordmark at the top centre (out of combat)
	combatLogo = true,                -- BANZAI CLASSIC: in combat the wordmark between Player and Target, larger, with the tree
	targetPlate = true,               -- the BANZAI outline on the targeted enemy's nameplate
	splitTargetPlate = true,          -- BANZAI SPLIT: the identity circle on it
	splitParty = true,                -- BANZAI SPLIT: the identity circle in the middle of a party member's bar
	identityCircles = true,           -- small identity circles on Focus, party and player Boss frames
	detailsStyle = 'WEAVE',           -- WEAVE | CURRENT | COMPACT            the rows of the Details meters (1.1.0-dev4: BANZAI Weave is the default)
	healthSize = 19,                  -- the health number on Player / Target (20: BANZAI's own size; 1.1.0: 19 by default)
	frameWidth = 0.5,                 -- BANZAI CLASSIC: Player / Target / Focus / ToT width, share of the full BANZAI width
	totScale = 0.72,                  -- the Target-of-Target frame's size
	barHeight = 32, barCenterSize = 22, barTextSize = 14, -- the bottom strip (1.1.0: FPS / MS / time 22, the rest 14)
	cdBars = true,                    -- BANZAI's own offensive / defensive cooldown bars
	cdScale = 1, cdOpacity = 1, cdSpread = 335, cdHeight = 54,
	cdOffensiveCount = 5, cdDefensiveCount = 5,
	afk = true,                       -- the BANZAI AFK screen
	afkModel = true, afkRotate = true, afkTurn = 24, afkOpacity = 0.8, afkBrand = 1,
	afkName = true, afkSpec = true, afkLevel = true, afkZone = true,
	previewState = 'NORMAL',          -- the unit frame preview's synthetic state
	-- 1.1.0: the class resource bar (Resource.lua)
	resourceStyle = 'CUSTOM',         -- CUSTOM | NORMAL                      BANZAI's own bar art, or the framework's own Resource Bars untouched
	resourceScale = 1,                -- 0.5 .. 2                             the bar's size
	resourceCombatOnly = false,       -- hide the bar out of combat
	ghostOpacity = 0.15,              -- 1.1.0-dev4 Shotokan Ghost: the faded class icon behind the bars (0.05 .. 0.4)
	conquestWeapon = 0,               -- 1.1.0-dev10 the CONQUEST tooltip: the season's conquest a weapon token needs (the player's own number; 0: none)
	-- 1.1.0-dev11: the target stands out (Target.lua), the meters start afresh with a match (Match.lua)
	targetFocus = true,               -- the target's and the focus' highlight on nameplates; the nameplate settings below
	targetScale = 1.5,                -- 1 .. 2: the target's nameplate
	nonTargetAlpha = 0.55,            -- 0.2 .. 1: every other nameplate while there is a target (1: not faded)
	targetGlow = 'RED',               -- WHITE | GOLD | LIME | MAGENTA | CYAN | RED   the ring and the arrow (1.1.0: red by default)
	targetArrow = true,               -- the arrow above the target's nameplate
	targetArrowStyle = 'CHEVRON',     -- 1.1.0-dev14 CHEVRON | ARROWHEAD | CLASSIC   the arrow's look (CLASSIC: dev13's block arrow)
	enemyPlates = true,               -- 1.1.0-dev14 Apply BANZAI turns the game's enemy nameplates on (out of combat): the marker needs them
	plateHeight = 24,                 -- 12 .. 40: the health bar's height on nameplates
	arenaHighlight = true,            -- the same ring on the targeted arena enemy frame, the focus' marker on the focus'
	meterAutoReset = true,            -- a new arena match or round, a battleground, a new instance: the meters start afresh
	meterExtraWindows = false,        -- false: Details windows 3 and up are closed while BANZAI's meter frame stands
	playerHealthColor = 'CLASS',      -- 1.1.0-dev12 CLASS | BANZAI: the Player's health fill (Shotokan layouts) - the class colour, or BANZAI pink on every class
	playerBarFill = 'ART',            -- 1.1.0 ART (the default: the slash sheet over the class-colour health fill and the class art's own painted fill in the resource bar - the look the author plays), WEAVE (the slashes, the resource bar clean - dev15's default), CLEAN (BANZAI Smooth alone in both - dev12 - dev14's default)
	playerFrameArt = 'CLASS',         -- 1.1.0-dev12 CLASS | NEUTRAL: the spec's frame art wherever a clean bar fits in it, or the neutral BANZAI frame on every class
	shotokanCast = 'ABOVE',           -- 1.1.0-dev9 Shotokan Split: the cast bar ABOVE the row or BELOW it
	emblemGap = 'GAP',                -- 1.1.1-dev Shotokan Split: GAP (each frame's end at the emblem's edge, as 1.1.0) or TOUCH (the frames' art against the emblem)
	splitPower = false,               -- 1.1.0-dev3: false - BANZAI's bar owns the Player's power and the BANZAI SPLIT Player frame is health only; true - that frame keeps its resource half
	resourceDeathKnight = true, resourceDemonHunter = true, resourceDruid = true, resourceEvoker = true, resourceHunter = true, resourceMage = true,
	resourceMonk = true, resourcePaladin = true, resourceRogue = true, resourceShaman = true, resourceWarlock = true, resourceWarrior = true, -- per class
}
Intent.FLAGS = { 'unitFrames', 'castBars', 'groupFrames', 'panels', 'healthClassColor', 'layout', 'actionBars', 'chatPanel', 'meterPanel', 'buffsPanel', 'minimapPanel', 'objectivesPanel', 'infoBar', 'castHistory', 'classArt', 'declutter', 'minimapButtons',
	'bambooArt', 'healthText', 'powerText', 'castName', 'castTimer', 'panelTips', 'panelTipsCombat', 'zoneLabel', 'healthPercent', 'specNames', 'castColors',
	'logo', 'combatLogo', 'targetPlate', 'splitTargetPlate', 'splitParty', 'identityCircles', 'cdBars', 'afk', 'afkModel', 'afkRotate', 'afkName', 'afkSpec', 'afkLevel', 'afkZone',
	'resourceCombatOnly', 'splitPower', 'resourceDeathKnight', 'resourceDemonHunter', 'resourceDruid', 'resourceEvoker', 'resourceHunter', 'resourceMage', 'resourceMonk', 'resourcePaladin', 'resourceRogue',
	'resourceShaman', 'resourceWarlock', 'resourceWarrior',
	'targetFocus', 'targetArrow', 'arenaHighlight', 'meterAutoReset', 'meterExtraWindows', 'enemyPlates' }
Intent.CHOICES = { frameStyle = Theme.FRAME_STYLES, actionStyle = Theme.ACTION_STYLES, panelTipAnchor = Theme.TIP_ANCHORS, buffsRows = Theme.BUFF_ROWS,
	gradient = Theme.GRADIENTS, detailsStyle = Theme.DETAILS_STYLES, previewState = Theme.PREVIEW_STATES, resourceStyle = Theme.RESOURCE_STYLES,
	shotokanCast = Theme.CAST_PLACES, emblemGap = Theme.EMBLEM_GAPS, targetGlow = Theme.TARGET_GLOWS,
	playerHealthColor = Theme.HEALTH_COLORS, playerBarFill = Theme.BAR_FILLS, playerFrameArt = Theme.FRAME_ARTS, targetArrowStyle = Theme.TARGET_ARROWS }
Intent.CHOICE_ORDER = { 'frameStyle', 'actionStyle', 'panelTipAnchor', 'buffsRows', 'gradient', 'detailsStyle', 'previewState', 'resourceStyle', 'shotokanCast', 'emblemGap', 'targetGlow',
	'playerHealthColor', 'playerBarFill', 'playerFrameArt', 'targetArrowStyle' }
Intent.RANGES = { 'classicArtScale', 'splitPlayerX', 'splitPlayerY', 'splitTargetX', 'splitTargetY', 'splitScale', 'splitHubScale', 'splitThickness', 'glassOpacity', 'parchmentBrightness',
	'abSize', 'abSpacing', 'abKeybind', 'abCount', 'castEntries', 'castOpacity', 'castScale', 'barOpacity', 'unitHeight', 'unitSpread', 'ringIntensity', 'buffScale', 'buffsX', 'buffsY',
	'intensity', 'borderScale', 'healthSize', 'frameWidth', 'totScale', 'barHeight', 'barCenterSize', 'barTextSize', 'cdScale', 'cdOpacity', 'cdSpread', 'cdHeight', 'cdOffensiveCount', 'cdDefensiveCount',
	'afkTurn', 'afkOpacity', 'afkBrand', 'resourceScale', 'ghostOpacity', 'conquestWeapon', 'targetScale', 'nonTargetAlpha', 'plateHeight' }

-- key -> { kind, ... } : what a value may be. Anything else is brought back to the default.
Intent.RULES = {
	barTexture = { 'choice', Theme.BAR_TEXTURES },
	displayFace = { 'face' },
	displayScale = { 'range', Theme.DISPLAY_SCALE.min, Theme.DISPLAY_SCALE.max },
	panelBorder = { 'choice', Theme.BORDERS },
	panelBackground = { 'choice', Theme.MATERIALS },
	unitFrames = { 'flag' },
	castBars = { 'flag' },
	groupFrames = { 'flag' },
	panels = { 'flag' },
	healthClassColor = { 'flag' },
}
for _, key in ipairs(Intent.FLAGS) do Intent.RULES[key] = { 'flag' } end
for _, key in ipairs(Intent.CHOICE_ORDER) do Intent.RULES[key] = { 'choice', Intent.CHOICES[key] } end
for _, key in ipairs(Intent.RANGES) do Intent.RULES[key] = { 'range', Theme.LIMITS[key][1], Theme.LIMITS[key][2] } end
Intent.ORDER = { 'barTexture', 'displayFace', 'displayScale', 'panelBorder', 'panelBackground' }
for _, key in ipairs(Intent.CHOICE_ORDER) do Intent.ORDER[#Intent.ORDER + 1] = key end
for _, key in ipairs(Intent.RANGES) do Intent.ORDER[#Intent.ORDER + 1] = key end
for _, key in ipairs(Intent.FLAGS) do Intent.ORDER[#Intent.ORDER + 1] = key end

-- what a choice is called on the settings pages and in a sync preview
Intent.LABELS = {
	barTexture = 'Bar texture', displayFace = 'Display font', displayScale = 'Display size', panelBorder = 'Border style', panelBackground = 'Background',
	frameStyle = 'Unit frame layout', classicArtScale = 'Classic identity art size', bambooArt = 'Bamboo bundles',
	splitPlayerX = 'Player position X', splitPlayerY = 'Player position Y', splitTargetX = 'Target position X', splitTargetY = 'Target position Y',
	splitScale = 'Frame scale', splitHubScale = 'Central icon scale', splitThickness = 'Bar thickness',
	healthText = 'Health text', powerText = 'Resource text', castName = 'Spell name', castTimer = 'Timer',
	glassOpacity = 'Glass opacity', parchmentBrightness = 'Parchment brightness',
	actionStyle = 'Button style', abSize = 'Button size', abSpacing = 'Spacing', abKeybind = 'Keybind size', abCount = 'Charge / stack count size',
	castEntries = 'Cast History entries', castOpacity = 'Cast History opacity', castScale = 'Cast History scale',
	barOpacity = 'Bar glass opacity', panelTips = 'Bottom-panel tooltips', panelTipsCombat = 'Tooltips also in combat', panelTipAnchor = 'Tooltip anchor',
	zoneLabel = 'Zone name', buffsRows = 'BUFFS maximum rows',
	healthPercent = 'Health percentage', specNames = 'Specialization in names', unitHeight = 'Height', unitSpread = 'Distance from the screen edges',
	castColors = 'Banzai cast colours', ringIntensity = 'Border intensity', buffScale = 'Buff size', buffsX = 'BUFFS position X', buffsY = 'BUFFS position Y',
	unitFrames = 'Player, Target and Focus', castBars = 'Cast bars', groupFrames = 'Party and raid health material', panels = 'Panel material on the framework\'s panels',
	healthClassColor = 'Class-coloured health', layout = 'The BANZAI composition', actionBars = 'Action bars', chatPanel = 'BANZAI chat frame', meterPanel = 'BANZAI Details frame',
	buffsPanel = 'BUFFS panel', minimapPanel = 'BANZAI minimap frame', objectivesPanel = 'BANZAI tracker', infoBar = 'Bottom bar', castHistory = 'Cast History',
	classArt = 'Identity art', declutter = 'Hide unused bars', minimapButtons = 'Minimap button collector',
	gradient = 'Frame gradient', intensity = 'Frame intensity', borderScale = 'Border scale', logo = 'BANZAI logo', combatLogo = 'Combat logo',
	targetPlate = 'Targeted enemy nameplate', splitTargetPlate = 'Enhanced target nameplate', splitParty = 'Party style', identityCircles = 'Identity circles',
	detailsStyle = 'Meter style', healthSize = 'Health number size', frameWidth = 'Player / Target / Focus / ToT width', totScale = 'Target-of-Target size',
	barHeight = 'Bar height', barCenterSize = 'FPS / MS / time size', barTextSize = 'Text size',
	cdBars = 'Cooldown bars', cdScale = 'Cooldown bar scale', cdOpacity = 'Cooldown bar opacity', cdSpread = 'Distance from the centre', cdHeight = 'Cooldown bar height',
	cdOffensiveCount = 'Offensive bars at most', cdDefensiveCount = 'Defensive bars at most',
	afk = 'AFK screen', afkModel = 'Character model', afkRotate = 'Model rotation', afkTurn = 'Seconds per turn', afkOpacity = 'Background opacity', afkBrand = 'Branding intensity',
	afkName = 'Character name', afkSpec = 'Class / spec', afkLevel = 'Level', afkZone = 'Zone', previewState = 'Preview state',
	targetFocus = 'Target and focus highlight', targetScale = 'Target nameplate scale', nonTargetAlpha = 'Other nameplates\' opacity', targetGlow = 'Target glow colour',
	targetArrow = 'Arrow above the target', plateHeight = 'Nameplate health bar height', arenaHighlight = 'Highlight on arena enemy frames',
	targetArrowStyle = 'Arrow style', enemyPlates = 'Turn enemy nameplates on with Apply BANZAI',
	meterAutoReset = 'Reset the meters with a new match or instance', meterExtraWindows = 'Allow Details windows 3 and up',
	conquestWeapon = 'Conquest for a weapon token (0: off)', ghostOpacity = 'Shotokan Ghost icon opacity', shotokanCast = 'Shotokan Split cast bar', emblemGap = 'Shotokan Split emblem gap', playerHealthColor = 'Player health colour', playerBarFill = 'Player bar fill', playerFrameArt = 'Player frame art', resourceStyle = 'Resource bar style', resourceScale = 'Resource bar scale', resourceCombatOnly = 'Hide the resource bar out of combat', splitPower = 'Keep the resource half of the split Player frame',
	resourceDeathKnight = 'Resource bar: Death Knight', resourceDemonHunter = 'Resource bar: Demon Hunter', resourceDruid = 'Resource bar: Druid', resourceEvoker = 'Resource bar: Evoker',
	resourceHunter = 'Resource bar: Hunter', resourceMage = 'Resource bar: Mage', resourceMonk = 'Resource bar: Monk', resourcePaladin = 'Resource bar: Paladin',
	resourceRogue = 'Resource bar: Rogue', resourceShaman = 'Resource bar: Shaman', resourceWarlock = 'Resource bar: Warlock', resourceWarrior = 'Resource bar: Warrior',
}

local FACE_SET = {}
for _, id in ipairs(Theme.DISPLAY_FACES) do FACE_SET[id] = true end

local function Valid(key, value)
	local rule = Intent.RULES[key]
	if not rule then return false end
	local kind = rule[1]
	if kind == 'flag' then return type(value) == 'boolean' end
	if kind == 'choice' then return type(value) == 'string' and rule[2][value] ~= nil end
	if kind == 'face' then return type(value) == 'string' and FACE_SET[value] == true end
	if kind == 'range' then return type(value) == 'number' and value == value and value >= rule[2] and value <= rule[3] end
	return false
end
Intent.Valid = Valid

-- Brings a table into shape in place: every known key present and valid, every unknown key removed.
-- Returns what it had to change: { reset = { key = old }, dropped = { key = old } }.
function Intent.Normalize(intent)
	local report = { reset = {}, dropped = {} }
	for key, value in pairs(intent) do
		if Intent.DEFAULTS[key] == nil then
			report.dropped[key] = value
			intent[key] = nil
		end
	end
	for key, default in pairs(Intent.DEFAULTS) do
		local value = intent[key]
		if value == nil then
			intent[key] = default
		elseif not Valid(key, value) then
			-- a retired display face (Want Banzai ...) is the BANZAI default, said as such
			if key == 'displayFace' and type(value) == 'string' and Theme.RETIRED_FACES[value] then
				intent[key] = 'BANZAI_DEFAULT'
			elseif Intent.RULES[key][1] == 'range' and type(value) == 'number' and value == value then
				intent[key] = math.max(Intent.RULES[key][2], math.min(Intent.RULES[key][3], value))
			else
				intent[key] = default
			end
			report.reset[key] = value
		end
	end
	return report
end

-- the character's (here: the account's) intent, whole
function Intent.Get()
	local intent = ns.B.DB().intent
	Intent.Normalize(intent)
	return intent
end

-- one choice; false and the reason when the value is not one BANZAI knows
function Intent.Set(key, value)
	if Intent.DEFAULTS[key] == nil then return false, 'unknown setting ' .. tostring(key) end
	if not Valid(key, value) then return false, 'not a value of ' .. key .. ': ' .. tostring(value) end
	ns.B.DB().intent[key] = value
	return true
end

-- The Character Sync payload (a later milestone sends it; nothing is sent in this proof): BANZAI's choices
-- and nothing of the framework.
function Intent.Export()
	local out = { intentVersion = Intent.VERSION, product = 'BANZAI', values = {} }
	local intent = Intent.Get()
	for _, key in ipairs(Intent.ORDER) do out.values[key] = intent[key] end
	return out
end

-- Takes a payload's choices (unknown keys ignored, invalid values left at what they were).
-- Returns how many were taken and the keys that were not.
function Intent.Import(payload)
	local taken, refused = 0, {}
	if type(payload) ~= 'table' or type(payload.values) ~= 'table' then return 0, refused end
	for key, value in pairs(payload.values) do
		if Intent.DEFAULTS[key] ~= nil and Valid(key, value) then
			ns.B.DB().intent[key] = value
			taken = taken + 1
		elseif Intent.DEFAULTS[key] ~= nil and key == 'displayFace' and Theme.RETIRED_FACES[value] then
			ns.B.DB().intent[key] = 'BANZAI_DEFAULT'
			taken = taken + 1
		else
			refused[#refused + 1] = key
		end
	end
	table.sort(refused)
	return taken, refused
end
