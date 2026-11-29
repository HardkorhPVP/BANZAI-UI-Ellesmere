--[[
	BANZAI UI - EllesmereUI edition - Preview.lua

	The unit frame preview (BANZAI UI 1.5.3, Banzai Art Preview.lua): a VISUAL TEST MODE, so Player, Target, Target
	of Target, Focus, Pet, Party, Raid, Arena allies / enemies and Boss - and in BANZAI SPLIT the Target NPC and the
	target nameplate - can be looked at and configured without a group, an arena, a boss or a fight.

	Every sample is a plain, non-interactive frame of BANZAI's own (no secure template, no unit, nothing
	clickable) drawn with the choices in use: the bar texture (BANZAI Weave / BANZAI Smooth), the identity art,
	the BANZAI SPLIT or BANZAI CLASSIC geometry (Mapping.lua: the very numbers BANZAI writes into EllesmereUI),
	the cast presentation, the display font.

	Everything shown is SAMPLE DATA and says so: every title reads "PREVIEW: <state> - SAMPLE DATA", the names
	are PLAYER PREVIEW, PARTY 1, ENEMY 2, the classes, numbers and spells are samples. The only real data is the
	player's own class and specialisation on PLAYER PREVIEW. A state shown here shows a design: it does not say
	that the live game exposes that data, and it simulates no gameplay. Group samples stand where BANZAI's
	design puts them for the layout shown (DPS / HEALER); the real party and raid frames are EllesmereUI's and
	stand where its Unlock Mode put them. Arena enemy frames are the game's own in this edition: their sample
	shows the BANZAI design only.

	The samples never show in combat and are hidden when combat starts. They are session state: nothing of the
	preview is saved except the state shown (the "Preview state" choice).

	Also here: the display font preview window (BANZAI UI 1.5.3: FONTS > Preview display font).
]]
local _, ns = ...
local B, Theme, Media, Chassis, Weave, Presentation, Mapping = ns.B, ns.Theme, ns.Media, ns.Chassis, ns.Weave, ns.Presentation, ns.Mapping

local Preview = {}
ns.Preview = Preview

Preview.TYPES = { 'player', 'target', 'targettarget', 'focus', 'pet', 'party', 'raid', 'arenaAllies', 'arenaEnemies', 'boss' }
Preview.SPLIT_TYPES = { 'targetNPC', 'nameplate' } -- shown only in the BANZAI SPLIT style
Preview.LABELS = {
	player = 'Player', target = 'Target', targettarget = 'Target of Target', focus = 'Focus', pet = 'Pet',
	party = 'Party', raid = 'Raid', arenaAllies = 'Arena Allies', arenaEnemies = 'Arena Enemies', boss = 'Boss',
	targetNPC = 'Target NPC', nameplate = 'Target nameplate',
}
Preview.COOLDOWNS = 'cooldowns' -- the cooldown-bar samples (Cooldowns.lua)
Preview.ROLES = { DPS = { label = 'DPS' }, HEALER = { label = 'HEALER' } }
Preview.ROLE_ORDER = { 'DPS', 'HEALER' }
Preview.ARENA_SET = { 'party', 'arenaAllies', 'arenaEnemies' }
Preview.RANGE_ALPHA = 0.45
Preview.CAST = { open = Theme.CAST.interruptible, locked = Theme.CAST.uninterruptible, own = Theme.CAST.own, interrupted = { 0.86, 0.14, 0.12 } }
Preview.DISPEL = { Magic = { 0.20, 0.60, 1.00 }, Curse = { 0.60, 0.00, 1.00 }, Disease = { 0.60, 0.40, 0.00 }, Poison = { 0.00, 0.60, 0.00 } }
Preview.CC = { STUN = { 1.00, 0.30, 0.25 }, INCAP = { 0.80, 0.40, 1.00 } }
Preview.OFFENSIVE = { 1.00, 0.38, 0.12 }
Preview.DEFENSIVE = { 0.25, 0.85, 1.00 }
Preview.TRINKET = { READY = { 0.62, 1.00, 0.12 }, USED = { 0.45, 0.47, 0.50 }, UNKNOWN = { 0.86, 0.72, 0.20 } }
-- BANZAI's sample places of the groups per layout (BANZAI UI 1.5.3, T.ROLE_LAYOUTS): from = the root's point,
-- x / y = the group's first unit from it (grow DOWN: its top-left corner), grow = the next unit, w / h = one unit,
-- gap = between units
Preview.GROUPS = {
	party = { count = 5, label = 'PARTY %d', title = 'PARTY', kind = 'friendly', circle = true, trinket = 'RIGHT',
		DPS = { from = 'BOTTOMLEFT', x = 54, y = 362, grow = 'UP', w = 100, h = 39, gap = 26 },
		HEALER = { from = 'BOTTOM', x = 0, y = 454, grow = 'RIGHT', w = 100, h = 27, gap = 70, centred = true } },
	arenaAllies = { count = 3, label = 'ALLY %d', title = 'ARENA ALLIES', kind = 'friendly', circle = true, trinket = 'RIGHT', arena = true,
		DPS = { from = 'BOTTOMLEFT', x = 54, y = 362, grow = 'UP', w = 100, h = 39, gap = 26 },
		HEALER = { from = 'BOTTOM', x = 0, y = 454, grow = 'RIGHT', w = 100, h = 27, gap = 70, centred = true } },
	arenaEnemies = { count = 3, label = 'ENEMY %d', title = 'ARENA ENEMIES', kind = 'enemy', circle = true, circleSide = 'RIGHT', trinket = 'LEFT', offset = 3,
		note = 'BANZAI DESIGN - THE GAME\'S OWN ARENA FRAMES ARE USED LIVE',
		DPS = { from = 'BOTTOMRIGHT', x = -54, y = 362, grow = 'UP', w = 100, h = 39, gap = 26, right = true },
		HEALER = { from = 'BOTTOMRIGHT', x = -54, y = 454, grow = 'UP', w = 100, h = 27, gap = 26, right = true } },
	raid = { count = 20, perGroup = 5, label = 'RAID %d', title = 'RAID', kind = 'raid',
		DPS = { from = 'BOTTOMLEFT', x = 230, y = 520, grow = 'DOWN', w = 70, h = 28, gap = 3 },
		HEALER = { from = 'BOTTOMLEFT', x = 560, y = 609, grow = 'DOWN', w = 70, h = 28, gap = 3 } },
	boss = { count = 4, label = 'BOSS %d', title = 'BOSS', kind = 'boss', hostile = true },
}
-- single units beside Player / Target
Preview.SINGLE = {
	player = { label = 'PLAYER PREVIEW', health = 1.00, max = 571000, own = true },
	target = { label = 'TARGET PREVIEW', health = 0.64, max = 1000000, class = 'MAGE' },
	targetNPC = { label = 'TARGET NPC', health = 0.71, max = 4200000, hostile = true, npc = true },
	targettarget = { label = 'TARGET OF TARGET', health = 0.18, max = 643000, class = 'PRIEST', percentOnly = true },
	focus = { label = 'FOCUS PREVIEW', health = 0.42, max = 812000, class = 'ROGUE', circle = true, cast = true },
	pet = { label = 'PET PREVIEW', health = 0.88, max = 240000, friendly = true },
}

local ICONS = 'Interface\\Icons\\'
local SAMPLE_CLASSES = { 'PALADIN', 'PRIEST', 'MAGE', 'ROGUE', 'SHAMAN', 'WARRIOR', 'HUNTER', 'DRUID', 'WARLOCK', 'DEATHKNIGHT', 'MONK', 'EVOKER', 'DEMONHUNTER' }
local SAMPLE_SPECS = {
	PALADIN = 'HOLY', PRIEST = 'DISCIPLINE', MAGE = 'FROST', ROGUE = 'SUBTLETY', SHAMAN = 'RESTORATION', WARRIOR = 'ARMS', HUNTER = 'MARKSMANSHIP',
	DRUID = 'BALANCE', WARLOCK = 'AFFLICTION', DEATHKNIGHT = 'UNHOLY', MONK = 'MISTWEAVER', EVOKER = 'PRESERVATION', DEMONHUNTER = 'HAVOC',
}
local HEALERS = { HOLY = true, DISCIPLINE = true, RESTORATION = true, MISTWEAVER = true, PRESERVATION = true }
local POWER_COLORS = {
	mana = { 0.00, 0.55, 1.00 }, energy = { 1.00, 0.85, 0.10 }, rage = { 1.00, 0.22, 0.22 }, focus = { 1.00, 0.55, 0.25 },
	runic = { 0.00, 0.82, 1.00 }, fury = { 0.79, 0.26, 0.99 },
}
local CLASS_POWER = {
	PALADIN = 'mana', PRIEST = 'mana', MAGE = 'mana', ROGUE = 'energy', SHAMAN = 'mana', WARRIOR = 'rage', HUNTER = 'focus', DRUID = 'mana',
	WARLOCK = 'mana', DEATHKNIGHT = 'runic', MONK = 'energy', EVOKER = 'mana', DEMONHUNTER = 'fury',
}
local LEVELS = { 1.00, 0.76, 0.52, 0.23, 0.08 }
local HOSTILE = { 0.86, 0.12, 0.12 }
local FRIENDLY = { 0.20, 0.82, 0.30 }
local ROLE_ICONS = 'Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES'
local ROLE_COORDS = { TANK = { 0, 19 / 64, 22 / 64, 41 / 64 }, HEALER = { 20 / 64, 39 / 64, 1 / 64, 20 / 64 }, DAMAGER = { 20 / 64, 39 / 64, 22 / 64, 41 / 64 } }
local DEBUFF_ICONS = { Magic = ICONS .. 'Spell_Frost_FrostNova', Poison = ICONS .. 'Ability_Rogue_DualWeild', Curse = ICONS .. 'Spell_Shadow_CurseOfTounges', Disease = ICONS .. 'Spell_Shadow_AbominationExplosion' }
local SHIELD = 'Interface\\CastingBar\\UI-CastingBar-Small-Shield'
-- sample spells (names and icons only: nothing here is read from the game)
local SAMPLE = {
	casts = { { 'Chaos Bolt', 'Ability_Warlock_ChaosBolt' }, { 'Greater Heal', 'Spell_Holy_GreaterHeal' }, { 'Lightning Bolt', 'Spell_Nature_Lightning' } },
	channel = { 'Drain Life', 'Spell_Shadow_LifeDrain02' },
	bossCast = { 'Cataclysm', 'Spell_Shadow_RainOfFire' },
	cc = { friendly = { 'Spell_Nature_Polymorph', 'INCAP' }, raid = { 'Ability_Rogue_KidneyShot', 'STUN' }, enemy = { 'Spell_Shadow_Possess', 'INCAP' }, focus = { 'Ability_Rogue_KidneyShot', 'STUN' } },
	offensive = 'Spell_Holy_AvengineWrath', defensive = 'Spell_Holy_DivineShield', trinket = 'INV_Jewelry_TrinketPVP_01',
}
-- which sample units show what, per state (index = the unit's place in its group)
local DEMO = {
	NORMAL = { dispel = { party = { [2] = 'Magic' }, arenaAllies = { [3] = 'Magic' }, raid = { [3] = 'Magic', [9] = 'Disease', [16] = 'Curse' } },
		range = { party = { [5] = true }, raid = { [7] = true, [13] = true } }, cast = { arenaEnemies = { [1] = true }, boss = { [1] = true } } },
	DEAD = { party = { [2] = 'Dead' }, arenaAllies = { [2] = 'Dead' }, raid = { [4] = 'Dead', [11] = 'Offline' }, arenaEnemies = { [3] = 'Dead' } },
	CC_ALLY = { party = { true, true, true }, arenaAllies = { true, true, true }, raid = { [3] = true } },
	CC_ENEMY = { arenaEnemies = { true, true, true }, focus = { true } },
	CC_TIME = { '8.0', '1.4', '' },
	DISPELLABLE = { party = { [2] = 'Magic', [4] = 'Poison' }, arenaAllies = { [2] = 'Magic', [3] = 'Curse' }, raid = { [3] = 'Magic', [9] = 'Disease', [16] = 'Curse' } },
	TRINKET_USED = { [1] = true, [3] = true },
}
Preview.DEMO = DEMO

local wanted = {} -- [key] = true: the samples asked for this session
local frames = {} -- [key] = container

---------------------------------------------------------------------------
-- The choices of the preview (session state)
---------------------------------------------------------------------------
-- the layout shown: the one chosen here, else the specialisation's
function Preview.Role()
	if Preview.role then return Preview.role end
	local index = GetSpecialization and GetSpecialization() or nil
	local role = (type(index) == 'number' and not Theme.IsSecret(index) and GetSpecializationRole) and GetSpecializationRole(index) or nil
	return (role == 'HEALER') and 'HEALER' or 'DPS'
end

-- the style the samples are drawn in: chosen here, else the layout in use (live frames do not change)
function Preview.Style()
	return Preview.style or ns.UnitArt.Style()
end

function Preview.State()
	return ns.Intent.Get().previewState
end

---------------------------------------------------------------------------
-- Pieces: every piece is made once and laid out again on every refresh
---------------------------------------------------------------------------
local function Short(n)
	if n >= 1e6 then return (string.format('%.1fM', n / 1e6):gsub('%.0M', 'M')) end
	if n >= 1e3 then return string.format('%dK', math.floor(n / 1e3 + 0.5)) end
	return tostring(math.floor(n))
end

local function Child(parent, slot, kind, level)
	local f = parent[slot]
	if not f then
		f = CreateFrame(kind or 'Frame', nil, parent)
		f:EnableMouse(false)
		parent[slot] = f
	end
	if level then f:SetFrameLevel(level) end
	return f
end

local function Texture(parent, slot, layer, sub)
	local t = parent[slot]
	if not t then
		t = parent:CreateTexture(nil, layer or 'ARTWORK', nil, sub)
		parent[slot] = t
	end
	return t
end

local function Text(parent, slot, size, display)
	local fs = parent[slot]
	if not fs then
		fs = parent:CreateFontString(nil, 'OVERLAY')
		fs:SetWordWrap(false)
		parent[slot] = fs
	end
	if display then
		local intent = ns.Intent.Get()
		Media.SetDisplayFont(fs, size, intent.displayFace, intent.displayScale, 'OUTLINE')
	else
		Media.SetInfoFont(fs, size, 'OUTLINE')
	end
	return fs
end

local function Place(region, point, to, toPoint, x, y)
	region:ClearAllPoints()
	region:SetPoint(point, to, toPoint, x or 0, y or 0)
end

-- a bar of BANZAI's own in the texture in use: the dark track under it, the Weave's sheet over both
local function Bar(u, slot, level)
	local bar = u[slot]
	if not bar then
		bar = CreateFrame('StatusBar', nil, u)
		bar:EnableMouse(false)
		bar:SetStatusBarTexture(Theme.MEDIA .. 'BanzaiBar')
		bar:SetMinMaxValues(0, 1)
		bar.track = u:CreateTexture(nil, 'BACKGROUND', nil, 1)
		bar.track:SetAllPoints(bar)
		-- (BANZAI Smooth's plain dark trough until the Weave paints its own empty surface)
		bar.track:SetTexture(Theme.WHITE)
		bar.track:SetVertexColor(Theme.TROUGH[1], Theme.TROUGH[2], Theme.TROUGH[3], 0.94)
		u[slot] = bar
	end
	bar:SetFrameLevel(level)
	Weave.Attach(bar, bar.track, 'preview')
	return bar
end

local function Fill(bar, color, value)
	bar:SetValue(value)
	bar.sampleValue, bar.sampleColor = value, color
	local fill = bar:GetStatusBarTexture()
	if fill then Theme.Gradient(fill, 'HORIZONTAL', { color[1] * 0.72, color[2] * 0.72, color[3] * 0.72 }, Theme.Mix(color, { 1, 1, 1 }, 0.22), 1, 1) end
end

-- an icon in a 1-unit border of a colour, an optional text on it
local function Square(parent, slot, size, level, icon, color, textSize)
	local f = Child(parent, slot, 'Frame', level)
	f:SetSize(size, size)
	local border = Texture(f, 'border', 'BACKGROUND')
	border:SetAllPoints()
	border:SetTexture(Theme.WHITE)
	border:SetVertexColor(color[1], color[2], color[3], 1)
	local tex = Texture(f, 'icon', 'ARTWORK')
	Place(tex, 'TOPLEFT', f, 'TOPLEFT', 1, -1)
	tex:SetSize(size - 2, size - 2)
	tex:SetTexture(icon)
	tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local text = Text(f, 'count', textSize or math.max(8, math.floor(size * 0.38)))
	Place(text, 'CENTER', f, 'CENTER')
	f:Hide()
	return f
end

-- a thin outline around a region, `inset` outside it
local function Outline(parent, slot, region, color, thickness, inset, level)
	local o = Child(parent, slot, 'Frame', level)
	o:ClearAllPoints()
	o:SetPoint('TOPLEFT', region, 'TOPLEFT', -inset, inset)
	o:SetPoint('BOTTOMRIGHT', region, 'BOTTOMRIGHT', inset, -inset)
	for i, side in ipairs({ { 'TOPLEFT', 'TOPRIGHT', true }, { 'BOTTOMLEFT', 'BOTTOMRIGHT', true }, { 'TOPLEFT', 'BOTTOMLEFT', false }, { 'TOPRIGHT', 'BOTTOMRIGHT', false } }) do
		local t = Texture(o, 'edge' .. i, 'OVERLAY')
		t:SetTexture(Theme.WHITE)
		t:ClearAllPoints()
		t:SetPoint(side[1], o, side[1], 0, 0)
		t:SetPoint(side[2], o, side[2], 0, 0)
		if side[3] then t:SetHeight(thickness) else t:SetWidth(thickness) end
		t:SetVertexColor(color[1], color[2], color[3], 1)
	end
	o.tint = color
	o:Hide()
	return o
end

-- a readable cast bar: icon, spell, time; amber when it can be interrupted, steel with a shield when it cannot
local function CastBar(u, w, h)
	local cast = Child(u, 'cast', 'Frame', u:GetFrameLevel() + 3)
	cast:SetSize(w, h)
	local icon = Texture(cast, 'icon', 'ARTWORK')
	icon:SetSize(h, h)
	Place(icon, 'LEFT', cast, 'LEFT')
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local bar = Bar(cast, 'bar', cast:GetFrameLevel() + 1)
	Place(bar, 'TOPLEFT', cast, 'TOPLEFT', h + 1, 0)
	bar:SetSize(w - h - 1, h)
	local layer = Child(cast, 'textLayer', 'Frame', cast:GetFrameLevel() + 4)
	layer:SetAllPoints(cast)
	local size = math.max(8, math.min(14, math.floor(h * 0.62)))
	Place(Text(layer, 'spell', size), 'LEFT', bar, 'LEFT', 3, 0)
	Place(Text(layer, 'time', size), 'RIGHT', bar, 'RIGHT', -3, 0)
	local shield = Texture(layer, 'shield', 'OVERLAY')
	shield:SetTexture(SHIELD)
	shield:SetSize(h + 6, h + 6)
	Place(shield, 'CENTER', icon, 'CENTER')
	cast:Hide()
	return cast
end

-- kind: 'open' | 'locked' | 'own' | 'interrupted'
function Preview.SetCast(cast, spell, kind, progress)
	local intent = ns.Intent.Get()
	local color = Preview.CAST[kind] or Preview.CAST.open
	if not intent.castColors and kind ~= 'interrupted' then color = Theme.PlayerClassColor() end -- Banzai cast colours off: the framework's class colour stands in
	cast.icon:SetTexture(ICONS .. spell[2])
	cast.textLayer.spell:SetText(kind == 'interrupted' and 'INTERRUPTED' or spell[1])
	cast.textLayer.spell:SetShown(intent.castName or kind == 'interrupted')
	cast.textLayer.time:SetText(kind == 'interrupted' and '' or string.format('%.1f', 2.5 * (1 - progress)))
	cast.textLayer.time:SetShown(intent.castTimer)
	Fill(cast.bar, color, kind == 'interrupted' and 1 or progress)
	cast.textLayer.shield:SetShown(kind == 'locked')
	cast.how = kind
	cast:Show()
	if cast.chassis then cast.chassis:Show() end
end

local function HideCast(u)
	if u.cast then
		u.cast:Hide()
		if u.cast.chassis then u.cast.chassis:Hide() end
	end
end

local function Circle(u, slot, size, token, npc)
	local id = u[slot]
	if not id then
		id = ns.UnitArt.NewIdentity(u)
		u[slot] = id
	end
	id:SetFrameLevel(u:GetFrameLevel() + 6)
	ns.UnitArt.SizeIdentity(id, size, ns.UnitArt.HUB)
	if npc or not ns.UnitArt.PaintClass(id, token) then
		-- no class: BANZAI's own crest in the BANZAI ring (a sample has no unit and so no portrait)
		id.class:Hide()
		id.disc:Show()
		id.portrait:SetTexture(Theme.MEDIA .. 'BanzaiIcon')
		id.portrait:Show()
		id.ring:Show()
		Theme.Gradient(id.ring, 'VERTICAL', Theme.COLORS.violet, Theme.COLORS.lime, 1, 1)
	end
	id:SetShown(ns.Intent.Get().classArt)
	return id
end

---------------------------------------------------------------------------
-- Sample data
---------------------------------------------------------------------------
local function Sample(def, index)
	local class, spec = def.class, nil
	if def.own then
		class = Theme.PlayerClass() or 'DRUID'
		spec = ns.UnitArt.PlayerSpec()
	end
	if not class and not (def.hostile or def.friendly) then class = SAMPLE_CLASSES[((index - 1 + (def.offset or 0)) % #SAMPLE_CLASSES) + 1] end
	if class and not spec then spec = SAMPLE_SPECS[class] end
	local color = def.hostile and HOSTILE or def.friendly and FRIENDLY or Theme.ClassColor(class)
	local label = def.label
	if string.find(label, '%d', 1, true) then label = string.format(label, index) end
	return {
		label = label, class = class, spec = spec, color = color, health = def.health or LEVELS[((index - 1) % #LEVELS) + 1], max = def.max or 500000,
		power = 0.35 + 0.6 * ((index * 37) % 10) / 10, powerColor = POWER_COLORS[(class and CLASS_POWER[class]) or 'mana'],
		role = (spec and HEALERS[spec]) and 'HEALER' or ((index == 1 and class == 'WARRIOR') and 'TANK' or 'DAMAGER'), index = index, npc = def.npc,
	}
end

---------------------------------------------------------------------------
-- The designs
---------------------------------------------------------------------------
local function NewUnit(c, index)
	local u = c.units[index]
	if not u then
		u = CreateFrame('Frame', nil, c)
		u:EnableMouse(false)
		c.units[index] = u
	end
	u:SetFrameLevel(c:GetFrameLevel() + 1)
	u.textLayer = Child(u, 'textLayer', 'Frame', u:GetFrameLevel() + 10)
	u.textLayer:SetAllPoints(u)
	u:SetAlpha(1)
	u:Show()
	return u
end

-- BANZAI SPLIT Player / Target: the identity hub between the health bar and the resource bar, the values above
-- the bars, the name under the health bar, the spec under the resource bar, the bamboo cast bar above
local function LaySplit(c, key, unit, dy)
	local intent = ns.Intent.Get()
	local def = Mapping.SplitDef(unit, intent)
	local u = NewUnit(c, 1)
	local s = Sample(Preview.SINGLE[key], 1)
	u.sample, u.design, u.def = s, 'split', def
	u:SetSize(2 * (def.inner + def.bar), def.height)
	Place(u, 'CENTER', c.root, 'BOTTOM', def.x, def.y + (dy or 0))
	local level = u:GetFrameLevel()
	local health = Bar(u, 'health', level + 2)
	Place(health, 'LEFT', u, 'LEFT')
	health:SetSize(def.bar, def.height)
	local power = Bar(u, 'power', level + 2)
	Place(power, 'RIGHT', u, 'RIGHT')
	power:SetSize(def.bar, def.height)
	power:Show()
	power.track:Show()
	Fill(power, intent.healthClassColor and s.color or s.powerColor, s.power)
	u.circle = Circle(u, 'hub', def.hub, s.class, s.npc)
	Place(u.circle, 'CENTER', u, 'CENTER')
	local healthScale = intent.healthSize / 20
	u.value = Text(u.textLayer, 'value', def.value * healthScale)
	Place(u.value, 'BOTTOMLEFT', health, 'TOPLEFT', -5, 2)
	u.percent = Text(u.textLayer, 'percent', def.percent)
	Place(u.percent, 'BOTTOMRIGHT', health, 'TOPRIGHT', 5, 2)
	u.powerValue = Text(u.textLayer, 'powerValue', def.value)
	Place(u.powerValue, 'BOTTOMRIGHT', power, 'TOPRIGHT', 2, 2)
	u.powerValue:SetText(Short(s.max * 0.4 * s.power))
	u.powerValue:SetShown(intent.powerText)
	u.nameLine = Text(u.textLayer, 'name', def.name, true)
	u.nameLine:SetJustifyH((unit == 'target') and 'RIGHT' or 'LEFT')
	if unit == 'target' then Place(u.nameLine, 'TOPRIGHT', power, 'BOTTOMRIGHT', 0, -2) else Place(u.nameLine, 'TOPLEFT', health, 'BOTTOMLEFT', 0, -2) end
	if u.bundle then u.bundle:Hide() end -- (BANZAI CLASSIC's bundle on the same sample)
	u.spec = Text(u.textLayer, 'spec', def.name, true)
	Place(u.spec, 'TOPRIGHT', power, 'BOTTOMRIGHT', 0, -2)
	u.spec:SetText((unit == 'player' and intent.specNames and s.spec) and Theme.GradientText(s.spec, Theme.Mix(s.color, { 1, 1, 1 }, 0.35), s.color) or '')
	u.nameText = Theme.RampText(s.label, Theme.NAME_STOPS)
	-- the bamboo cast bar, the whole composition wide, above the hub
	local g = Mapping.CastGeometry(def)
	local cast = CastBar(u, g.width - 2 * g.inset, g.interior)
	Place(cast, 'CENTER', u, 'CENTER', 0, g.center - def.y)
	cast.bamboo = cast.bamboo or Chassis.New(u, 'cast', { bare = true, stalk = def.castStalk, strata = 'DIALOG' })
	cast.chassis = cast.bamboo
	c.titleLift = (g.center - def.y) + g.height / 2 + 8
	cast.chassis:SetFrameLevel(level + 5)
	Place(cast.chassis, 'CENTER', cast, 'CENTER')
	Chassis.Resize(cast.chassis, g.width, g.height)
	Chassis.Paint(cast.chassis, intent.panelBorder, intent.panelBackground)
	cast.chassis:Hide()
	cast.own = (unit == 'player')
	u.castBars = intent.castBars
	return 1
end

-- BANZAI CLASSIC Player / Target: one frame, the resource under the health bar, the texts inside the bar, the
-- identity art at the outer end, the tied bundle at the inner end, the name on its plate under the frame
local function LayClassic(c, key, unit)
	local intent = ns.Intent.Get()
	local g = Mapping.ClassicUnit(unit, intent)
	local A = ns.UnitArt.CLASSIC[unit]
	local u = NewUnit(c, 1)
	local s = Sample(Preview.SINGLE[key], 1)
	u.sample, u.design = s, 'classic'
	u:SetSize(g.width, g.health + (g.power or 0))
	Place(u, 'BOTTOMLEFT', c.root, 'BOTTOM', g.cx - g.width / 2, g.bottom)
	local level = u:GetFrameLevel()
	local health = Bar(u, 'health', level + 2)
	Place(health, 'TOPLEFT', u, 'TOPLEFT')
	health:SetSize(g.width, g.health)
	local power = Bar(u, 'power', level + 2)
	Place(power, 'BOTTOMLEFT', u, 'BOTTOMLEFT')
	power:SetSize(g.width, g.power or 1)
	power:SetShown(g.power ~= nil)
	power.track:SetShown(g.power ~= nil)
	Fill(power, s.powerColor, s.power)
	local sign = (A.outer == 'LEFT') and -1 or 1
	local scale = intent.classicArtScale
	u.circle = Circle(u, 'hub', A.emblem * scale, s.class, s.npc)
	Place(u.circle, (A.outer == 'LEFT') and 'RIGHT' or 'LEFT', u, A.outer, sign * A.emblemX, A.emblemY * scale)
	if not u.bundle then u.bundle = Chassis.Bundle(u, A.inner == 'LEFT') end
	u.bundle:SetScale(scale)
	Place(u.bundle, 'CENTER', u, A.inner, -sign * A.bundleX / scale, A.bundleY)
	u.bundle:SetShown(intent.bambooArt)
	local T = Mapping.CLASSIC.text
	local inner = A.inner
	u.value = Text(u.textLayer, 'value', T.value * intent.healthSize / 20)
	Place(u.value, A.outer, health, A.outer, -sign * 6, 0)
	u.percent = Text(u.textLayer, 'percent', T.percent)
	Place(u.percent, inner, health, inner, sign * 6, 0)
	local N = ns.UnitArt.CLASSIC_NAME
	u.nameLine = Text(u.textLayer, 'name', N.size)
	u.nameLine:SetJustifyH(A.outer)
	Place(u.nameLine, 'TOP' .. A.outer, u, 'BOTTOM' .. A.outer, -sign * A.nameX, -N.gap)
	u.spec = Text(u.textLayer, 'spec', N.spec)
	Place(u.spec, 'TOP' .. A.outer, u, 'BOTTOM' .. A.outer, -sign * A.nameX, -N.gap - N.line)
	u.spec:SetText((unit == 'player' and intent.specNames and s.spec) and Theme.GradientText(s.spec .. ' ' .. (s.class or ''), Theme.COLORS.lime, Theme.COLORS.emerald) or '')
	if u.powerValue then u.powerValue:Hide() end
	u.nameText = Theme.RampText(s.label, Theme.NAME_STOPS)
	-- the player's cast bar on the centre line; the Target's under its frame
	local C = Mapping.CLASSIC.cast
	local cast
	if unit == 'player' then
		cast = CastBar(u, C.width, C.height)
		Place(cast, 'CENTER', c.root, 'BOTTOM', 0, C.center)
	else
		cast = CastBar(u, g.width, Mapping.CAST_HEIGHT)
		Place(cast, 'TOPLEFT', u, 'BOTTOMLEFT', 0, -N.plate)
	end
	if cast.bamboo then cast.bamboo:Hide() end
	cast.chassis = nil
	cast.own = (unit == 'player')
	u.castBars = intent.castBars
	return 1
end

-- the furniture of a plain sample, hidden until a state shows it
local function Furnish(u, def, w, h, role)
	local level = u:GetFrameLevel() + 6
	local kind = def.kind
	local C = ns.Branding.CIRCLE
	local raid = (kind == 'raid')
	if kind == 'friendly' or raid then
		local size = raid and 10 or 14
		local icon = Texture(u.textLayer, 'roleIcon', 'OVERLAY')
		icon:SetTexture(ROLE_ICONS)
		local c = ROLE_COORDS[u.sample.role] or ROLE_COORDS.DAMAGER
		icon:SetTexCoord(c[1], c[2], c[3], c[4])
		icon:SetSize(size, size)
		if raid then Place(icon, 'LEFT', u.health, 'LEFT', 2, 0) else Place(icon, 'RIGHT', u.health, 'RIGHT', -2, 0) end
		u.roleIcon = icon
		u.dispel = Outline(u, 'dispel', u.health, Preview.DISPEL.Magic, raid and 1 or 3, raid and 2 or 1, level)
		u.debuff = Square(u, 'debuff', 14, level + 1, DEBUFF_ICONS.Magic, Preview.DISPEL.Magic)
		if raid then Place(u.debuff, 'RIGHT', u.health, 'RIGHT', -31, 0) else Place(u.debuff, 'TOPRIGHT', u, 'BOTTOMRIGHT', 0, -2) end
		local cc = raid and (h - 4) or math.min((role == 'HEALER') and 22 or 30, h - 4)
		u.cc = Square(u, 'cc', cc, level + 2, ICONS .. SAMPLE.cc[raid and 'raid' or 'friendly'][1], Preview.CC[SAMPLE.cc[raid and 'raid' or 'friendly'][2]], raid and 8 or 11)
		Place(u.cc, 'RIGHT', u.health, 'RIGHT', -3, 0)
		if not raid then u.ccBorder = Outline(u, 'ccBorder', u.health, Preview.CC.STUN, 3, 3, level + 1) end
		if def.arena then -- arena context: a violet accent along the top of the bar
			local accent = Texture(u.textLayer, 'arenaAccent', 'OVERLAY')
			accent:SetTexture(Theme.WHITE)
			accent:ClearAllPoints()
			accent:SetPoint('TOPLEFT', u.health, 'TOPLEFT', 0, 0)
			accent:SetPoint('TOPRIGHT', u.health, 'TOPRIGHT', 0, 0)
			accent:SetHeight(2)
			Theme.Gradient(accent, 'HORIZONTAL', Theme.COLORS.violet, Theme.COLORS.purple, 1, 0.2)
		end
	end
	if def.trinket then
		u.trinket = Square(u, 'trinket', C.size, level, ICONS .. SAMPLE.trinket, Preview.TRINKET.READY, 8)
		if def.trinket == 'RIGHT' then Place(u.trinket, 'LEFT', u.health, 'RIGHT', C.gap, 0) else Place(u.trinket, 'RIGHT', u.health, 'LEFT', -C.gap, 0) end
	end
	if kind == 'enemy' or kind == 'boss' or def.cast then
		local cast = CastBar(u, w, 11)
		if kind == 'boss' or kind == 'enemy' then Place(cast, 'BOTTOMLEFT', u, 'TOPLEFT', 0, 2) else Place(cast, 'TOPLEFT', u, 'BOTTOMLEFT', 0, -3) end
	end
	if kind == 'enemy' or def.cast then
		local which = (kind == 'enemy') and 'enemy' or 'focus'
		u.cc = Square(u, 'cc', C.size - 2, level + 3, ICONS .. SAMPLE.cc[which][1], Preview.CC[SAMPLE.cc[which][2]], 10)
		if u.circle then Place(u.cc, 'CENTER', u.circle, 'CENTER') else Place(u.cc, 'RIGHT', u.health, 'LEFT', -C.gap, 0) end
		if kind == 'enemy' then u.ccBorder = Outline(u, 'ccBorder', u.health, Preview.CC.STUN, 3, 3, level + 1) end
	end
	if kind == 'enemy' then
		local anchor = u.trinket or u.health
		u.offensive = Square(u, 'offensive', 20, level + 1, ICONS .. SAMPLE.offensive, Preview.OFFENSIVE, 7)
		Place(u.offensive, 'RIGHT', anchor, 'LEFT', -C.gap, 0)
		u.defensive = Square(u, 'defensive', 20, level + 1, ICONS .. SAMPLE.defensive, Preview.DEFENSIVE, 7)
		Place(u.defensive, 'RIGHT', anchor, 'LEFT', -C.gap, 0)
		u.targetMark = Outline(u, 'targetMark', u.health, Theme.COLORS.lime, 2, 2, level + 1)
		u.focusMark = Outline(u, 'focusMark', u.health, Theme.COLORS.violet, 2, 5, level + 1)
	end
	u.dead = Text(u.textLayer, 'dead', raid and 8 or 11)
	Place(u.dead, 'CENTER', u.health, 'CENTER')
end

-- a plain sample: a health bar, an optional resource line, the name over the bar, the values inside it
-- o: { w, h, power, def (kind, circle, ...), sample }
local function LayPlain(c, index, o)
	local u = NewUnit(c, index)
	local s, def = o.sample, o.def
	u.sample, u.design, u.def, u.percentOnly = s, def.kind or 'single', def, def.percentOnly or def.kind == 'raid'
	u:SetSize(o.w, o.h)
	local level = u:GetFrameLevel()
	local powerH = o.power or 0
	local health = Bar(u, 'health', level + 2)
	Place(health, 'TOPLEFT', u, 'TOPLEFT')
	health:SetSize(o.w, o.h - powerH - (powerH > 0 and 1 or 0))
	local power = Bar(u, 'power', level + 2)
	Place(power, 'BOTTOMLEFT', u, 'BOTTOMLEFT')
	power:SetSize(o.w, math.max(1, powerH))
	power:SetShown(powerH > 0)
	power.track:SetShown(powerH > 0)
	Fill(power, s.powerColor, s.power)
	local raid = def.kind == 'raid'
	u.nameLine = Text(u.textLayer, 'name', raid and 9 or 10)
	if raid then Place(u.nameLine, 'LEFT', health, 'LEFT', 14, 0) else Place(u.nameLine, 'BOTTOMLEFT', health, 'TOPLEFT', 2, 2) end
	u.value = Text(u.textLayer, 'value', raid and 8 or 11)
	Place(u.value, 'LEFT', health, 'LEFT', 6, 0)
	u.percent = Text(u.textLayer, 'percent', 8)
	Place(u.percent, 'RIGHT', health, 'RIGHT', -3, 0)
	local spec = (def.circle or def.kind == 'enemy') and s.spec or nil
	u.nameText = raid and s.label or (spec and (s.label .. '|cff8c919a - |r' .. Theme.GradientText(spec, Theme.COLORS.lime, Theme.COLORS.emerald)) or s.label)
	local circles = ns.Intent.Get().identityCircles
	if def.circle and s.class and circles then
		local C = ns.Branding.CIRCLE
		local centred = def.kind == 'friendly' and Preview.Style() == 'SPLIT' and ns.Intent.Get().splitParty -- Party style
		u.circle = Circle(u, 'hub', centred and C.party or C.size, s.class)
		if centred then
			Place(u.circle, 'CENTER', health, 'CENTER')
		elseif def.circleSide == 'RIGHT' then
			Place(u.circle, 'LEFT', health, 'RIGHT', C.gap, 0)
		else
			Place(u.circle, 'RIGHT', health, 'LEFT', -C.gap, 0)
		end
		u.circle:Show()
	elseif u.hub then
		u.hub:Hide()
		u.circle = nil
	end
	Furnish(u, def, o.w, o.h, c.role)
	return u
end

local function LaySingle(c, key)
	local intent = ns.Intent.Get()
	local style = c.style
	if key == 'player' or key == 'target' then
		if style == 'SPLIT' then return LaySplit(c, key, key) end
		return LayClassic(c, key, key)
	elseif key == 'targetNPC' then
		return LaySplit(c, key, 'target', -70) -- under the Target sample: the two can be compared
	end
	local def = Preview.SINGLE[key]
	local g
	if style == 'SPLIT' then
		local m = Mapping.SplitMini(key, intent)
		g = { width = m.width, health = m.health, power = m.power, cx = m.cx, bottom = m.cy - (m.health + (m.power or 0)) / 2 }
	else
		g = Mapping.ClassicUnit(key, intent)
	end
	local u = LayPlain(c, 1, { w = g.width, h = g.health + (g.power or 0), power = g.power, def = def, sample = Sample(def, 1) })
	Place(u, 'BOTTOMLEFT', c.root, 'BOTTOM', g.cx - g.width / 2, g.bottom)
	return 1
end

local function LayGroup(c, key)
	local intent = ns.Intent.Get()
	local def = Preview.GROUPS[key]
	local L = def[c.role]
	if key == 'boss' then
		local g = (c.style == 'SPLIT') and Mapping.SplitMini('boss', intent) or Mapping.ClassicUnit('boss', intent)
		local bottom = (c.style == 'SPLIT') and (g.cy - (g.health + (g.power or 0)) / 2) or g.bottom
		L = { w = g.width, h = g.health + (g.power or 0), power = g.power, gap = 22, from = 'BOTTOM', x = g.cx - g.width / 2, y = bottom, grow = 'UP' }
	end
	local w, h = L.w, L.h
	local per = def.perGroup or def.count
	local totalW = (L.grow == 'RIGHT') and (def.count * w + (def.count - 1) * L.gap) or (math.ceil(def.count / per) * (w + L.gap) - L.gap)
	for i = 1, def.count do
		local u = LayPlain(c, i, { w = w, h = h, power = L.power or ((def.kind == 'raid' or def.kind == 'boss') and 0 or 4), def = def, sample = Sample(def, i) })
		local group, k = math.floor((i - 1) / per), (i - 1) % per
		local x, y = L.x, L.y
		if L.grow == 'RIGHT' then
			x = L.x - (L.centred and totalW / 2 or 0) + (i - 1) * (w + L.gap)
		elseif L.grow == 'DOWN' then
			x, y = L.x + group * (w + L.gap), L.y - k * (h + L.gap) - h
		else
			y = L.y + k * (h + L.gap)
		end
		if L.right then x = x - w end
		Place(u, 'BOTTOMLEFT', c.root, L.from, x, y)
	end
	-- arena allies are the party's frames in the game: shown together, the allies stand above the party
	c.stacked = nil
	if key == 'arenaAllies' and frames.party and frames.party:IsShown() then
		c.stacked = true
		local lift = (c.role == 'HEALER') and (h + 52) or (5 * (h + L.gap) + 18)
		for i = 1, def.count do
			local u = c.units[i]
			local point, to, toPoint, x, y = u:GetPoint(1)
			Place(u, point, to, toPoint, x, y + lift)
		end
	end
	return def.count
end

-- the enhanced target nameplate sample (BANZAI SPLIT): the gradient on the fill, the green -> purple outline,
-- the identity circle at the bar's left end
local function LayNameplate(c)
	local intent = ns.Intent.Get()
	local s = Sample(Preview.SINGLE.target, 1)
	s.label = 'TARGET NAMEPLATE'
	local u = LayPlain(c, 1, { w = 156, h = 17, def = { kind = 'single', label = 'TARGET NAMEPLATE' }, sample = s })
	Place(u, 'CENTER', c.root, 'CENTER', 0, 120)
	u.plateOutline = Outline(u, 'plateOutline', u.health, Theme.FrameColor(0), 2 / Theme.PixelScale(u), 2 / Theme.PixelScale(u), u:GetFrameLevel() + 7)
	Theme.Gradient(u.plateOutline.edge1, 'HORIZONTAL', Theme.FrameColor(0), Theme.FrameColor(1), 1, 1)
	Theme.Gradient(u.plateOutline.edge2, 'HORIZONTAL', Theme.FrameColor(0), Theme.FrameColor(1), 1, 1)
	Theme.Gradient(u.plateOutline.edge4, 'HORIZONTAL', Theme.FrameColor(1), Theme.FrameColor(1), 1, 1)
	u.plateOutline:SetShown(intent.targetPlate)
	u.circle = Circle(u, 'hub', 17 * ns.Branding.PLATE.hub, s.class)
	Place(u.circle, 'CENTER', u.health, 'LEFT')
	u.circle:SetShown(intent.splitTargetPlate)
	return 1
end

---------------------------------------------------------------------------
-- States
---------------------------------------------------------------------------
local function SetHealth(u, level, dead)
	local s = u.sample
	Fill(u.health, s.color, level)
	local intent = ns.Intent.Get()
	local value = (dead or u.percentOnly or not intent.healthText) and '' or Short(s.max * level)
	local percent = (dead or not (intent.healthText and intent.healthPercent)) and '' or string.format('%d%%', math.floor(level * 100 + 0.5))
	u.value:SetText(value)
	u.percent:SetText(percent)
	u.shownHealth = level
end

local function Reset(u)
	local s = u.sample
	SetHealth(u, s.health)
	u.nameLine:SetText(u.nameText)
	if u.design ~= 'split' and u.design ~= 'classic' then u.nameLine:SetTextColor(s.color[1], s.color[2], s.color[3]) end
	u:SetAlpha(1)
	for _, key in ipairs({ 'dispel', 'debuff', 'cc', 'ccBorder', 'offensive', 'defensive' }) do
		if u[key] then u[key]:Hide() end
	end
	HideCast(u)
	if u.dead then u.dead:SetText('') end
	if u.trinket then
		u.trinket:Show()
		local t = Preview.TRINKET.READY
		u.trinket.border:SetVertexColor(t[1], t[2], t[3], 1)
		u.trinket.count:SetText('')
		u.trinket.state = 'READY'
	end
	u.state = nil
end

local function ShowDispel(u, dispelType)
	if not u.dispel then return end
	local color = Preview.DISPEL[dispelType] or Preview.DISPEL.Magic
	for i = 1, 4 do u.dispel['edge' .. i]:SetVertexColor(color[1], color[2], color[3], 1) end
	u.dispel:Show()
	u.debuff.icon:SetTexture(DEBUFF_ICONS[dispelType] or DEBUFF_ICONS.Magic)
	u.debuff.border:SetVertexColor(color[1], color[2], color[3], 1)
	u.debuff:Show()
	u.dispelType = dispelType
end

local function ShowCC(u, i)
	if not u.cc then return end
	u.cc.count:SetText(DEMO.CC_TIME[i] or '')
	u.cc:Show()
	if u.ccBorder then u.ccBorder:Show() end
end

-- one sample in a state
function Preview.ApplyUnitState(key, u, i, state)
	Reset(u)
	u.state = state
	local kind = u.design
	local casting = state == 'CASTING' or state == 'CAST_LOCKED' or state == 'CHANNELING' or state == 'INTERRUPTED'
	if state == 'NORMAL' then
		local dispel = DEMO.NORMAL.dispel[key] and DEMO.NORMAL.dispel[key][i]
		if dispel then ShowDispel(u, dispel) end
		if DEMO.NORMAL.range[key] and DEMO.NORMAL.range[key][i] then u:SetAlpha(Preview.RANGE_ALPHA) end
		if DEMO.NORMAL.cast[key] and DEMO.NORMAL.cast[key][i] and u.cast then Preview.SetCast(u.cast, kind == 'boss' and SAMPLE.bossCast or SAMPLE.casts[1], 'open', 0.62) end
	elseif state == 'LOW_HEALTH' then
		SetHealth(u, 0.12 + 0.03 * ((i - 1) % 3))
	elseif state == 'OUT_OF_RANGE' then
		if kind == 'friendly' or kind == 'raid' or kind == 'enemy' then u:SetAlpha(Preview.RANGE_ALPHA) end
	elseif state == 'DEAD' then
		local label = DEMO.DEAD[key] and DEMO.DEAD[key][i]
		if label then
			SetHealth(u, 0, true)
			u.dead:SetText(label)
			u.dead:SetTextColor(0.72, 0.74, 0.76)
			u.nameLine:SetTextColor(0.55, 0.57, 0.60)
		end
	elseif casting then
		if u.cast and (kind ~= 'boss' or i == 1) and u.castBars ~= false then
			local spell = (kind == 'boss') and SAMPLE.bossCast or (state == 'CHANNELING') and SAMPLE.channel or SAMPLE.casts[((i - 1) % #SAMPLE.casts) + 1]
			local how = (state == 'INTERRUPTED') and 'interrupted' or (state == 'CAST_LOCKED' and not u.cast.own) and 'locked' or u.cast.own and 'own' or 'open'
			-- a cast bar on Player / Target is the BANZAI SPLIT bamboo bar: an interrupt is its own moment there
			if state ~= 'INTERRUPTED' or kind == 'split' then Preview.SetCast(u.cast, spell, how, (state == 'CHANNELING') and 0.7 or (0.35 + 0.15 * i)) end
		end
	elseif state == 'CC_ALLY' or state == 'CC_ENEMY' then
		if DEMO[state][key] and DEMO[state][key][i] then ShowCC(u, i) end
	elseif state == 'DISPELLABLE' then
		local dispel = DEMO.DISPELLABLE[key] and DEMO.DISPELLABLE[key][i]
		if dispel then ShowDispel(u, dispel) end
	elseif state == 'OFFENSIVE' then
		if u.offensive and i == 1 then u.offensive:Show() end
	elseif state == 'DEFENSIVE' then
		if u.defensive and i == 2 then u.defensive:Show() end
	elseif state == 'TRINKET_USED' or state == 'TRINKET_UNKNOWN' then
		if u.trinket then
			local how = (state == 'TRINKET_UNKNOWN') and 'UNKNOWN' or (DEMO.TRINKET_USED[i] and 'USED' or 'READY')
			local t = Preview.TRINKET[how]
			u.trinket.border:SetVertexColor(t[1], t[2], t[3], 1)
			u.trinket.count:SetText(how == 'USED' and '90' or how == 'UNKNOWN' and '?' or '')
			u.trinket.state = how
		end
	end
	-- arena enemies: who is targeted / focused is part of every state
	if u.targetMark then
		u.targetMark:SetShown(i == 1 or i == 3)
		u.focusMark:SetShown(i == 2 or i == 3)
	end
end

---------------------------------------------------------------------------
-- Containers
---------------------------------------------------------------------------
function Preview.Root()
	local root = Preview.root
	if not root then
		root = CreateFrame('Frame', 'BanzaiEllesmerePreview', Presentation.Root())
		root:SetAllPoints(Presentation.Root())
		root:SetFrameStrata('DIALOG')
		root:SetFrameLevel(20)
		root:EnableMouse(false)
		root.banzaiDecoration = true
		Preview.root = root
	end
	return root
end

local function Title(c)
	local def = Preview.GROUPS[c.key]
	local label = string.upper(def and def.title or Preview.LABELS[c.key])
	local top = c.units[1]
	if not top then return end
	c.heading = Text(c, 'titleText', 10)
	-- above the highest sample of the set (they share one anchor), clear of a cast bar that stands over it
	local topY = select(5, top:GetPoint(1)) or 0
	for i = 2, c.count do
		local y = select(5, c.units[i]:GetPoint(1)) or 0
		if y > topY then top, topY = c.units[i], y end
	end
	local up = c.titleLift or ((c.key == 'boss' or c.key == 'arenaEnemies') and 30 or 16)
	Place(c.heading, 'BOTTOMLEFT', top, 'TOPLEFT', 0, up)
	c.titleString = label .. '  -  ' .. ((c.style == 'SPLIT') and 'BANZAI SPLIT' or 'BANZAI CLASSIC') .. (def and ('  -  ' .. c.role .. ' LAYOUT') or '')
		.. '  -  PREVIEW: ' .. Theme.PREVIEW_STATES[Preview.State()].label .. '  -  SAMPLE DATA'
		.. (c.stacked and '  -  SHOWN ABOVE PARTY (SAME PLACE IN THE GAME)' or '') .. ((def and def.note) and ('  -  ' .. def.note) or '')
	c.heading:SetText(Theme.GradientText(label, Theme.COLORS.lime, Theme.COLORS.emerald) .. '|cff8c919a' .. string.sub(c.titleString, #label + 1) .. '|r')
end

-- a sample set, laid out for the choices in use
local function Lay(key)
	local c = frames[key]
	if not c then
		c = CreateFrame('Frame', 'BanzaiEllesmerePreview_' .. key, Preview.Root())
		c:SetAllPoints(Preview.Root())
		c:EnableMouse(false)
		c.banzaiDecoration = true
		c.units, c.key = {}, key
		frames[key] = c
	end
	c.root, c.role, c.style = Preview.Root(), Preview.Role(), Preview.Style()
	c:SetFrameLevel(Preview.Root():GetFrameLevel() + 1)
	c.titleLift = nil
	local n
	if key == 'nameplate' then n = LayNameplate(c) elseif Preview.GROUPS[key] then n = LayGroup(c, key) else n = LaySingle(c, key) end
	c.count = n
	for i = n + 1, #c.units do c.units[i]:Hide() end
	local state = Preview.State()
	for i = 1, n do Preview.ApplyUnitState(key, c.units[i], i, state) end
	Title(c)
	c:Show()
	return c
end

local function Known(key)
	return Preview.LABELS[key] ~= nil
end

-- a key that is drawn in the style shown (the BANZAI SPLIT samples only in BANZAI SPLIT)
local function Drawn(key)
	if key == 'targetNPC' or key == 'nameplate' then return Preview.Style() == 'SPLIT' end
	return true
end

-- every sample asked for, for the choices in use; none while BANZAI is off or in combat
function Preview.Refresh()
	local on = Presentation.enabled == true and not B.InCombat()
	if not on then
		for _, c in pairs(frames) do c:Hide() end
		if ns.Cooldowns.IsPreview() then ns.Cooldowns.SetPreview(false) end
		if Preview.fontWindow and not Presentation.enabled then Preview.fontWindow:Hide() end
		return false
	end
	Preview.RefreshFontWindow()
	local any = false
	for _, key in ipairs({ 'player', 'target', 'targetNPC', 'targettarget', 'focus', 'pet', 'party', 'arenaAllies', 'arenaEnemies', 'raid', 'boss', 'nameplate' }) do
		if wanted[key] and Drawn(key) then
			Lay(key)
			any = true
		elseif frames[key] then
			frames[key]:Hide()
		end
	end
	return any
end

function Preview.Get(key) return frames[key] end

function Preview.IsShown(key)
	if key == Preview.COOLDOWNS then return ns.Cooldowns.IsPreview() end
	local c = frames[key]
	return (wanted[key] and c and c:IsShown()) and true or false
end

-- one sample on or off. false when it cannot show now (combat, BANZAI not applied).
function Preview.Show(key, show)
	if show and B.InCombat() then
		B.Print('The unit frame preview is not available in combat.')
		return false
	end
	if show and not Presentation.enabled then
		B.Print('The unit frame preview shows the BANZAI frames: apply BANZAI first.')
		return false
	end
	if key == Preview.COOLDOWNS then
		ns.Cooldowns.SetPreview(show)
		return true
	end
	if not Known(key) then return false end
	wanted[key] = show and true or nil
	Preview.Refresh()
	return true
end

function Preview.ShowAll()
	if B.InCombat() or not Presentation.enabled then return Preview.Show('player', true) end
	for _, key in ipairs(Preview.TYPES) do wanted[key] = true end
	for _, key in ipairs(Preview.SPLIT_TYPES) do wanted[key] = true end
	Preview.Refresh()
	ns.Cooldowns.SetPreview(true)
	return true
end

function Preview.ShowSet(keys)
	if B.InCombat() or not Presentation.enabled then return Preview.Show(keys[1], true) end
	for _, key in ipairs(keys) do wanted[key] = true end
	Preview.Refresh()
	return true
end

function Preview.HideAll()
	for key in pairs(wanted) do wanted[key] = nil end
	for _, c in pairs(frames) do c:Hide() end
	if ns.Cooldowns.IsPreview() then ns.Cooldowns.SetPreview(false) end
	return true
end

function Preview.AnyShown()
	for key in pairs(wanted) do
		if frames[key] and frames[key]:IsShown() then return true end
	end
	return ns.Cooldowns.IsPreview()
end

-- Layout: the samples where the DPS or HEALER layout puts them, without a spec change (nil: the spec's own)
function Preview.SetRole(role)
	Preview.role = Preview.ROLES[role] and role or nil
	Preview.Refresh()
	return Preview.Role()
end

-- Frame style: the samples in either style (nil: the layout in use); live frames do not change
function Preview.SetStyle(style)
	Preview.style = (style == 'SPLIT' or style == 'CLASSIC') and style or nil
	Preview.Refresh()
	return Preview.Style()
end

-- the next state in the selector's order
function Preview.NextState()
	local current = Preview.State()
	local order = Theme.PREVIEW_STATE_ORDER
	for i, state in ipairs(order) do
		if state == current then return order[i % #order + 1] end
	end
	return 'NORMAL'
end

do -- the preview never stays in combat
	local events = CreateFrame('Frame')
	pcall(events.RegisterEvent, events, 'PLAYER_REGEN_DISABLED')
	events:SetScript('OnEvent', function()
		if Preview.AnyShown() then
			Preview.HideAll()
			B.Print('The unit frame preview is hidden (combat).')
		end
	end)
	Preview.events = events
end

---------------------------------------------------------------------------
-- The display font preview (FONTS > Preview display font)
---------------------------------------------------------------------------
Preview.FONT_SAMPLES = {
	'BANZAI   SLAND',
	'BUFFS   CHAT',
	'DAMAGE   HEALING',
	'READY CHECK',
	'CRACKLING JADE LIGHTNING',
	'MISTWEAVER   UNHOLY',
	'100%   +250   +9,800 XP',
	'12:40   1.4s   18%',
}

-- what the window says about the face in use: its name, its file and licence, whether a sample needs the fallback
function Preview.FontInfo()
	local intent = ns.Intent.Get()
	local key = Theme.ResolveFace(intent.displayFace, GetLocale and GetLocale() or 'enUS')
	local face = Theme.FONTS[key] or {}
	local fallback = false
	for _, sample in ipairs(Preview.FONT_SAMPLES) do
		if not Theme.FaceCovers(key, sample) then fallback = true end
	end
	return { key = key, name = face.label or key, choice = Theme.DISPLAY_FACE_LABELS[intent.displayFace] or intent.displayFace,
		file = face.file or 'EllesmereUI\'s own font', license = face.license or 'EllesmereUI\'s own', fallback = fallback }
end

function Preview.RefreshFontWindow()
	local frame = Preview.fontWindow
	if not frame then return end
	local intent = ns.Intent.Get()
	local info = Preview.FontInfo()
	frame.info:SetText(info.choice .. ': ' .. info.name .. '  |  ' .. math.floor(intent.displayScale * 100 + 0.5) .. '%  |  Information Font needed for a sample: ' .. (info.fallback and 'yes' or 'no'))
	frame.source:SetText('File: ' .. tostring(info.file) .. '  |  Licence: ' .. tostring(info.license))
	for i, sample in ipairs(Preview.FONT_SAMPLES) do
		Media.SetDisplayFont(frame.samples[i], 18, intent.displayFace, intent.displayScale, 'OUTLINE', sample)
		frame.samples[i]:SetText(sample)
	end
end

function Preview.ShowFontWindow()
	if B.InCombat() then
		B.Print('The display font preview is not available in combat.')
		return false
	end
	local frame = Preview.fontWindow
	if not frame then
		frame = CreateFrame('Frame', 'BanzaiEllesmereFontPreview', UIParent)
		Preview.fontWindow = frame
		frame:SetSize(690, 390)
		frame:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
		frame:SetFrameStrata('DIALOG')
		frame:EnableMouse(true)
		frame:SetMovable(true)
		frame:RegisterForDrag('LeftButton')
		frame:SetScript('OnDragStart', frame.StartMoving)
		frame:SetScript('OnDragStop', frame.StopMovingOrSizing)
		frame.background = frame:CreateTexture(nil, 'BACKGROUND')
		frame.background:SetAllPoints(frame)
		frame.background:SetTexture(Theme.WHITE)
		frame.background:SetVertexColor(0.015, 0.075, 0.045, 0.97)
		frame.heading = frame:CreateFontString(nil, 'OVERLAY')
		Media.SetInfoFont(frame.heading, 16, 'OUTLINE')
		frame.heading:SetPoint('TOPLEFT', frame, 'TOPLEFT', 20, -18)
		frame.heading:SetText('DISPLAY FONT PREVIEW')
		frame.banzaiOwned = true
		frame.close = CreateFrame('Button', nil, frame)
		frame.close.banzaiOwned = true
		frame.close:SetSize(24, 24)
		frame.close:SetPoint('TOPRIGHT', frame, 'TOPRIGHT', -10, -10)
		frame.close.mark = frame.close:CreateFontString(nil, 'OVERLAY')
		Media.SetInfoFont(frame.close.mark, 14, 'OUTLINE')
		frame.close.mark:SetPoint('CENTER')
		frame.close.mark:SetText('X')
		frame.close:SetScript('OnClick', function() frame:Hide() end)
		frame.info = frame:CreateFontString(nil, 'OVERLAY')
		Media.SetInfoFont(frame.info, 11, 'OUTLINE')
		frame.info:SetPoint('TOPLEFT', frame, 'TOPLEFT', 20, -48)
		frame.info:SetWidth(650)
		frame.source = frame:CreateFontString(nil, 'OVERLAY')
		Media.SetInfoFont(frame.source, 10, 'OUTLINE')
		frame.source:SetPoint('TOPLEFT', frame, 'TOPLEFT', 20, -68)
		frame.source:SetWidth(650)
		frame.samples = {}
		for i in ipairs(Preview.FONT_SAMPLES) do
			local text = frame:CreateFontString(nil, 'OVERLAY')
			text:SetPoint('TOPLEFT', frame, 'TOPLEFT', 22, -100 - (i - 1) * 28)
			text:SetWidth(645)
			text:SetJustifyH('LEFT')
			frame.samples[i] = text
		end
	end
	Preview.RefreshFontWindow()
	frame:Show()
	return true
end
