--[[
	BANZAI UI - EllesmereUI edition - Resource.lua

	1.1.0 the CLASS RESOURCE BAR in BANZAI's own art (ResourceArt.lua: sprites cut from Darren's sheets), for
	every specialisation (13 classes, 40 specialisations). 1.1.1-dev (Darren's list of 2026-12-09): EVERY specialisation
	has an art of its own (40 art keys, tools/ellesmere-resource-specs-111.js), every frame the Arcane reference's size
	(446 x 99 texels); an empty bar shows its own fill dim, never flat black; the number stands at the bar's outer end.

	Two styles (intent.resourceStyle):
	  BANZAI custom   BANZAI draws this character's class resource itself, on frames of its own. EllesmereUI's own
	                  class resource is switched off in BANZAI's profile through the mapping and its ledger
	                  (Mapping.lua: rb secondary.enabled) - nothing of EllesmereUI is hidden, moved or hooked.
	  Normal          EllesmereUI's own Resource Bars, untouched: the mapping no longer asks for that setting and
	                  Apply gives back the value the profile had (Apply.ReleasePlan).

	Every specialisation has exactly ONE rule (Resource.SPECS; Resource.CLASS_DEFAULT without a spec), and every
	rule names its ART (rule.art: a key of ResourceArt.arts) - the art follows the specialisation:
	  PIPS     a class resource the client counts: an empty frame and one sprite per point, as many as the live
	           maximum, evenly across the frame
	  SKIN     the spec's art around a bar value (the primary power; Brewmaster: Stagger), a status bar filling
	           the art's own trough
	  NORMAL   the normal bar (EllesmereUI's): only a character without a specialisation whose class has no one
	           bar (Mage, Monk, Priest), and a class BANZAI does not know.
	A rule may carry ONE fallback rule (Frost Mage: Icicles as pips, else the same frame around Mana; Brewmaster:
	Stagger, else the same frame around the primary power). The fallback is taken when the first value is withheld.

	Secret values (Midnight). A resource value is read in ONE place (the READERS below, each call protected) and
	goes straight to a status bar widget, unread: no comparison, no branch, no arithmetic, no text, no stored
	copy. A pip is a status bar from (i - 1) to i that is handed the whole value, so the client fills it. Only
	what the client's own release reads as plain numbers is calculated with (rune cooldowns, the essence timer),
	and only after it was checked not to be secret. A value the client withholds - a function that is not there, a
	call that fails, a secret where a plain number is needed - is a clean fall back: the rule's own fallback when
	it has one, else BANZAI's bar goes away and that spec shows the normal bar; one line says so
	(/banzaie resource, /banzaie diag), nothing errors.

	Frames: BANZAI's own, plain, mouse-disabled; built, sized and anchored out of combat only. In combat only
	values, alpha and textures of BANZAI's own frames change. A specialisation change lays the bar out again
	(frame, pips and rule) without a reload - out of combat at once, in combat when combat ends.
]]
local _, ns = ...
local B, E, Theme, Art = ns.B, ns.Ellesmere, ns.Theme, ns.ResourceArt

local Resource = {}
ns.Resource = Resource

local PIPS, SKIN, NORMAL = 'PIPS', 'SKIN', 'NORMAL'
Resource.PIPS, Resource.SKIN, Resource.NORMAL = PIPS, SKIN, NORMAL
Resource.MOVER = 'BANZAI_ClassResource'
Resource.MAX_PIPS = 10
Resource.TICK = 0.05
-- the client's power type numbers (Enum.PowerType; these have not moved since they were given)
Resource.POWER = { COMBO = 4, RUNES = 5, SOUL_SHARDS = 7, HOLY_POWER = 9, CHI = 12, ARCANE_CHARGES = 16, ESSENCE = 19 }
Resource.SPELLS = { soulFragments = 228477, maelstromWeapon = 344179, ragingMaelstrom = 384143, icicles = 205473 }
-- how an empty pip and the empty part of a skin look: the same sprite DIMMED IN ITS OWN COLOURS (1.1.1-dev item 32:
-- a dim, textured version of the spec's own fill - never grey, never flat black). A pip art with an empty sprite of
-- its own (art.pips.empty) shows that one as it is.
Resource.EMPTY = { shade = 0.5, alpha = 0.9, skin = 0.35, regen = 0.55 }

-- art: the key of ResourceArt.arts. source: what is read (READERS). max: the maximum when the client does not
-- say one in plain numbers. verify: what could not be confirmed from the installed EllesmereUI release's source
-- and is on the live list. fallback: the rule taken when this rule's value is withheld.
local function P(class, name, art, source, resource, max, power, verify, fallback)
	return { class = class, name = name, art = art, treatment = PIPS, source = source, resource = resource, max = max, power = power, verify = verify, fallback = fallback }
end
local function S(class, name, art, resource, verify, source, fallback)
	return { class = class, name = name, art = art, treatment = SKIN, source = source or 'primary', resource = resource, verify = verify, fallback = fallback }
end
local function N(class, name, resource, why)
	return { class = class, name = name, treatment = NORMAL, resource = resource, why = why }
end
local POWER = Resource.POWER
Resource.SPECS = {
	[250] = P('DEATHKNIGHT', 'Blood', 'DEATHKNIGHT_BLOOD', 'runes', 'Runes', 6), [251] = P('DEATHKNIGHT', 'Frost', 'DEATHKNIGHT_FROST', 'runes', 'Runes', 6),
	[252] = P('DEATHKNIGHT', 'Unholy', 'DEATHKNIGHT_UNHOLY', 'runes', 'Runes', 6),
	[577] = S('DEMONHUNTER', 'Havoc', 'DEMONHUNTER_HAVOC', 'Fury'),
	[581] = P('DEMONHUNTER', 'Vengeance', 'DEMONHUNTER_VENGEANCE', 'fragments', 'Soul Fragments', 6, nil, 'the count is a secret value: it is handed to the pips unread'),
	[1480] = S('DEMONHUNTER', 'Devourer', 'DEMONHUNTER_DEVOURER', 'Fury', 'which value this specialisation\'s bar should show (EllesmereUI shows its Soul Fragments as a second bar)'),
	[102] = S('DRUID', 'Balance', 'DRUID_BALANCE', 'Astral Power'), [103] = P('DRUID', 'Feral', 'DRUID_FERAL', 'power', 'Combo Points', 5, POWER.COMBO),
	[104] = S('DRUID', 'Guardian', 'DRUID_GUARDIAN', 'Rage (Mana out of Bear Form)', 'the art is the Feral frame with its claws covered: no Guardian bar was drawn'),
	[105] = S('DRUID', 'Restoration', 'DRUID_RESTORATION', 'Mana'),
	[1467] = P('EVOKER', 'Devastation', 'EVOKER_DEVASTATION', 'essence', 'Essence', 5, POWER.ESSENCE), [1468] = P('EVOKER', 'Preservation', 'EVOKER_PRESERVATION', 'essence', 'Essence', 5, POWER.ESSENCE),
	[1473] = P('EVOKER', 'Augmentation', 'EVOKER_AUGMENTATION', 'essence', 'Essence', 5, POWER.ESSENCE),
	[253] = S('HUNTER', 'Beast Mastery', 'HUNTER_BEASTMASTERY', 'Focus'), [254] = S('HUNTER', 'Marksmanship', 'HUNTER_MARKSMANSHIP', 'Focus'), [255] = S('HUNTER', 'Survival', 'HUNTER_SURVIVAL', 'Focus'),
	[62] = P('MAGE', 'Arcane', 'MAGE_ARCANE', 'power', 'Arcane Charges', 4, POWER.ARCANE_CHARGES),
	[63] = S('MAGE', 'Fire', 'MAGE_FIRE', 'Mana'),
	[64] = P('MAGE', 'Frost', 'MAGE_FROST', 'icicles', 'Icicles', 5, nil, 'Icicles are an aura (205473), read as EllesmereUI\'s release reads it; whether the client hands it out in combat',
		S('MAGE', 'Frost', 'MAGE_FROST', 'Mana')),
	[268] = S('MONK', 'Brewmaster', 'MONK_BREWMASTER', 'Stagger', 'Stagger against maximum health, as EllesmereUI\'s release reads it; both can be secret and are handed on unread', 'stagger',
		S('MONK', 'Brewmaster', 'MONK_BREWMASTER', 'Energy')),
	[270] = S('MONK', 'Mistweaver', 'MONK_MISTWEAVER', 'Mana'),
	[269] = P('MONK', 'Windwalker', 'MONK_WINDWALKER', 'power', 'Chi', 5, POWER.CHI),
	[65] = P('PALADIN', 'Holy', 'PALADIN_HOLY', 'power', 'Holy Power', 5, POWER.HOLY_POWER), [66] = P('PALADIN', 'Protection', 'PALADIN_PROTECTION', 'power', 'Holy Power', 5, POWER.HOLY_POWER),
	[70] = P('PALADIN', 'Retribution', 'PALADIN_RETRIBUTION', 'power', 'Holy Power', 5, POWER.HOLY_POWER),
	[256] = S('PRIEST', 'Discipline', 'PRIEST_DISCIPLINE', 'Mana'), [257] = S('PRIEST', 'Holy', 'PRIEST_HOLY', 'Mana'),
	[258] = S('PRIEST', 'Shadow', 'PRIEST_SHADOW', 'Insanity'),
	[259] = P('ROGUE', 'Assassination', 'ROGUE_ASSASSINATION', 'power', 'Combo Points', 5, POWER.COMBO), [260] = P('ROGUE', 'Outlaw', 'ROGUE_OUTLAW', 'power', 'Combo Points', 5, POWER.COMBO),
	[261] = P('ROGUE', 'Subtlety', 'ROGUE_SUBTLETY', 'power', 'Combo Points', 5, POWER.COMBO),
	[262] = S('SHAMAN', 'Elemental', 'SHAMAN_ELEMENTAL', 'Maelstrom'),
	[263] = P('SHAMAN', 'Enhancement', 'SHAMAN_ENHANCEMENT', 'maelstromWeapon', 'Maelstrom Weapon', 5, nil, 'the buff is read as EllesmereUI reads it; 10 with Raging Maelstrom'),
	[264] = S('SHAMAN', 'Restoration', 'SHAMAN_RESTORATION', 'Mana'),
	[265] = P('WARLOCK', 'Affliction', 'WARLOCK_AFFLICTION', 'shards', 'Soul Shards', 5, POWER.SOUL_SHARDS), [266] = P('WARLOCK', 'Demonology', 'WARLOCK_DEMONOLOGY', 'shards', 'Soul Shards', 5, POWER.SOUL_SHARDS),
	[267] = P('WARLOCK', 'Destruction', 'WARLOCK_DESTRUCTION', 'shards', 'Soul Shards', 5, POWER.SOUL_SHARDS, 'shard fragments fill the next shard (the raw value in tenths)'),
	[71] = S('WARRIOR', 'Arms', 'WARRIOR_ARMS', 'Rage'), [72] = S('WARRIOR', 'Fury', 'WARRIOR_FURY', 'Rage'), [73] = S('WARRIOR', 'Protection', 'WARRIOR_PROTECTION', 'Rage'),
}
Resource.SPEC_ORDER = { 250, 251, 252, 577, 581, 1480, 102, 103, 104, 105, 1467, 1468, 1473, 253, 254, 255, 62, 63, 64, 268, 270, 269, 65, 66, 70, 256, 257, 258, 259, 260, 261, 262, 263, 264, 265, 266, 267, 71, 72, 73 }
-- a character without a specialisation yet: the class's own rule, as it was (the art of the spec that shows the
-- same resource); Mage, Monk and Priest have no one bar and keep the normal bar until they have a specialisation
Resource.CLASS_DEFAULT = {
	DEATHKNIGHT = P('DEATHKNIGHT', '-', 'DEATHKNIGHT_FROST', 'runes', 'Runes', 6), DEMONHUNTER = S('DEMONHUNTER', '-', 'DEMONHUNTER_HAVOC', 'Fury'),
	DRUID = S('DRUID', '-', 'DRUID_RESTORATION', 'Mana'),
	EVOKER = P('EVOKER', '-', 'EVOKER_DEVASTATION', 'essence', 'Essence', 5, POWER.ESSENCE), HUNTER = S('HUNTER', '-', 'HUNTER_MARKSMANSHIP', 'Focus'), MAGE = N('MAGE', '-', 'Mana', 'no specialisation: no one Mage bar'),
	MONK = N('MONK', '-', 'Energy', 'no specialisation: no one Monk bar'), PALADIN = P('PALADIN', '-', 'PALADIN_RETRIBUTION', 'power', 'Holy Power', 5, POWER.HOLY_POWER),
	PRIEST = N('PRIEST', '-', 'Mana', 'no specialisation: no one Priest bar'), ROGUE = P('ROGUE', '-', 'ROGUE_ASSASSINATION', 'power', 'Combo Points', 5, POWER.COMBO),
	SHAMAN = S('SHAMAN', '-', 'SHAMAN_RESTORATION', 'Mana'),
	WARLOCK = P('WARLOCK', '-', 'WARLOCK_AFFLICTION', 'shards', 'Soul Shards', 5, POWER.SOUL_SHARDS), WARRIOR = S('WARRIOR', '-', 'WARRIOR_ARMS', 'Rage'),
}
Resource.UNKNOWN = N('?', '-', '-', 'this class has no BANZAI bar')

-- 1.2.0 WOW FOREVER (Forever.lua): the 12.1 engine with the original game's classes and content. No specialisations:
-- talent trees, the player's tree being the one with the most committed points (a tie or no points: none). A tree is
-- named by its POSITION in the game's own order (Druid: Balance 1, Feral Combat 2, Restoration 3, as the installed
-- Forever client showed it to BANZAI UI for ElvUI: docs/FOREVER-PROOF-1.md). The same map as BANZAI UI for ElvUI 1.6.0
-- (Resource.FOREVER there). A BANZAI bar only where the class and the tree leave no doubt which resource the game
-- shows, and BANZAI has art drawn for it:
--   WARRIOR  every tree: Rage - the tree's own Rage art (Arms, Fury, Protection)
--   ROGUE    every tree: Combo Points, read the way EllesmereUI 10.1.3 reads them on Forever (GetComboPoints of the
--            player on the target: EllesmereUIResourceBars.lua, onTarget) - Assassination, Combat (the Outlaw art), Subtlety
--   DRUID    Feral Combat (2): Combo Points, the same reading; Restoration (3): its Mana art around the primary power
--   MAGE     Fire (2), Frost (3): their Mana art around the primary power (Frost's is Retail's own fallback frame)
--   PRIEST   Discipline (1), Holy (2): their Mana art
--   SHAMAN   Restoration (3): its Mana art
-- NOT MAPPED - EllesmereUI's own class resource: Arcane Mage (its art is an Arcane Charges row), Shadow Priest (Insanity
-- art), Balance Druid (Astral Power art), Elemental / Enhancement Shaman (Maelstrom art), Paladin (Holy Power art),
-- Warlock (Soul Shard art), Hunter (Focus art). Death Knight, Demon Hunter, Evoker and Monk are not Forever classes.
-- No leading tree: Warrior and Rogue keep their one resource (FOREVER_CLASS); every other class EllesmereUI's own.
-- The map's values are the Retail specialisation whose art (and Shotokan frame measure) the tree draws.
Resource.FOREVER = {
	WARRIOR = { [1] = 71, [2] = 72, [3] = 73 }, ROGUE = { [1] = 259, [2] = 260, [3] = 261 }, DRUID = { [2] = 103, [3] = 105 },
	MAGE = { [2] = 63, [3] = 64 }, PRIEST = { [1] = 256, [2] = 257 }, SHAMAN = { [3] = 264 },
}
local function C(class, name, art) return P(class, name, art, 'combo', 'Combo Points', 5, POWER.COMBO) end
Resource.FOREVER_RULES = {
	[71] = S('WARRIOR', 'Arms', 'WARRIOR_ARMS', 'Rage'), [72] = S('WARRIOR', 'Fury', 'WARRIOR_FURY', 'Rage'), [73] = S('WARRIOR', 'Protection', 'WARRIOR_PROTECTION', 'Rage'),
	[259] = C('ROGUE', 'Assassination', 'ROGUE_ASSASSINATION'), [260] = C('ROGUE', 'Combat', 'ROGUE_OUTLAW'), [261] = C('ROGUE', 'Subtlety', 'ROGUE_SUBTLETY'),
	[103] = C('DRUID', 'Feral Combat', 'DRUID_FERAL'), [105] = S('DRUID', 'Restoration', 'DRUID_RESTORATION', 'Mana'),
	[63] = S('MAGE', 'Fire', 'MAGE_FIRE', 'Mana'), [64] = S('MAGE', 'Frost', 'MAGE_FROST', 'Mana'),
	[256] = S('PRIEST', 'Discipline', 'PRIEST_DISCIPLINE', 'Mana'), [257] = S('PRIEST', 'Holy', 'PRIEST_HOLY', 'Mana'),
	[264] = S('SHAMAN', 'Restoration', 'SHAMAN_RESTORATION', 'Mana'),
}
Resource.FOREVER_CLASS = { WARRIOR = S('WARRIOR', '-', 'WARRIOR_ARMS', 'Rage'), ROGUE = C('ROGUE', '-', 'ROGUE_ASSASSINATION') }
Resource.FOREVER_NO_TREE = N('?', '-', '-', 'WoW Forever: no leading talent tree yet (a tie or no points spent), and this class\'s resource depends on its tree')
Resource.FOREVER_UNMAPPED = N('?', '-', '-', 'WoW Forever: no BANZAI bar for this class and talent tree - BANZAI has no art drawn for the resource it shows there')
-- a class without a switch of its own (Priest: the options are those of 1.1.0-dev1) is on whenever the style is
Resource.CLASS_LABEL = { PRIEST = 'Priest' }

-- 1.1.0-dev12 THE PRIMARY POWER'S COLOUR. The client's own token of each specialisation's primary power (what
-- UnitPowerType names it), and of a class without a specialisation: the colour of the skin bar and of the strip when
-- the client does not say the token itself (a Druid's form does: the live token is asked first).
Resource.SPEC_POWER = {
	[250] = 'RUNIC_POWER', [251] = 'RUNIC_POWER', [252] = 'RUNIC_POWER', [577] = 'FURY', [581] = 'FURY', [1480] = 'FURY',
	[102] = 'LUNAR_POWER', [103] = 'ENERGY', [104] = 'RAGE', [105] = 'MANA', [1467] = 'MANA', [1468] = 'MANA', [1473] = 'MANA',
	[253] = 'FOCUS', [254] = 'FOCUS', [255] = 'FOCUS', [62] = 'MANA', [63] = 'MANA', [64] = 'MANA',
	[268] = 'ENERGY', [270] = 'MANA', [269] = 'ENERGY', [65] = 'MANA', [66] = 'MANA', [70] = 'MANA',
	[256] = 'MANA', [257] = 'MANA', [258] = 'INSANITY', [259] = 'ENERGY', [260] = 'ENERGY', [261] = 'ENERGY',
	[262] = 'MAELSTROM', [263] = 'MANA', [264] = 'MANA', [265] = 'MANA', [266] = 'MANA', [267] = 'MANA',
	[71] = 'RAGE', [72] = 'RAGE', [73] = 'RAGE',
}
Resource.CLASS_POWER = { DEATHKNIGHT = 'RUNIC_POWER', DEMONHUNTER = 'FURY', DRUID = 'MANA', EVOKER = 'MANA', HUNTER = 'FOCUS', MAGE = 'MANA', MONK = 'ENERGY',
	PALADIN = 'MANA', PRIEST = 'MANA', ROGUE = 'ENERGY', SHAMAN = 'MANA', WARLOCK = 'MANA', WARRIOR = 'RAGE' }

-- 1.1.0-dev12 THE FRAME AROUND A BAR: the spec's frame art, or the neutral BANZAI frame (a dark trough in BANZAI's
-- gradient border). The art stays only where a clean bar fits in it and it is drawn crisp:
--   NEUTRAL   the neutral frame's size in texels (w, h) and its border (edge): Shotokan.PLAIN's 224 x 30 units
--   FRAME     trough - a health bar's trough lower than this many texels cannot hold a readable value (Enhancement's
--             lightning frame: a 12-texel slit); crisp - the art is never drawn at more screen pixels a texel than
--             this (at 2560 x 1440 and 100 % a texel is 0.67 of a pixel: the art is made smaller, never larger)
--   UNCLEAN   art keys whose frame is painted for the art's own fill and reads wrong around a clean one: neutral there
Resource.NEUTRAL = { w = 448, h = 60, edge = 6, line = 1.5 }
Resource.FRAME = { trough = 24, crisp = 1.5 }
Resource.UNCLEAN = {}

local function Forever() return (ns.Forever and ns.Forever.Active()) and true or false end
Resource.Forever = Forever

-- the ONE rule of a class and specialisation. WoW Forever (1.2.0): specID is the map's value for the leading tree, false
-- for a leading tree the map does not name, nil without a leading tree (Resource.Player).
function Resource.Rule(class, specID)
	if Forever() then
		local rule = specID and Resource.FOREVER_RULES[specID]
		if rule and rule.class == class then return rule end
		if specID == nil and Resource.FOREVER_CLASS[class] then return Resource.FOREVER_CLASS[class] end
		return (specID == nil) and Resource.FOREVER_NO_TREE or Resource.FOREVER_UNMAPPED
	end
	local rule = Resource.SPECS[specID]
	if rule and rule.class == class then return rule end
	return Resource.CLASS_DEFAULT[class] or Resource.UNKNOWN
end

-- the intent key that switches a class (nil: Priest, which has no switch of its own, and an unknown class)
function Resource.ClassKey(class)
	for _, row in ipairs(Theme.RESOURCE_CLASSES) do
		if row[1] == class then return row[2], row[3] end
	end
	return nil, Resource.CLASS_LABEL[class]
end

-- The player's class and specialisation ID. WoW Forever (1.2.0): the leading talent tree instead (Resource.tree:
-- { index, name } or nil) and, for the specialisation, the map's value for that class and tree position, false where the
-- map names none, nil without a leading tree. The client's selected "specialisation" there is a starter ID: never read.
function Resource.Player()
	local class, specID
	if UnitClass then
		local _, token = UnitClass('player')
		if type(token) == 'string' and not Theme.IsSecret(token) then class = token end
	end
	if Forever() then
		local tree = ns.Forever.TalentTree()
		Resource.tree = tree and { index = tree.index, name = tree.name } or nil
		if not (tree and type(tree.index) == 'number') then return class, nil end
		local map = class and Resource.FOREVER[class]
		return class, (map and map[tree.index]) or false
	end
	local index = GetSpecialization and GetSpecialization()
	if type(index) == 'number' and not Theme.IsSecret(index) then
		local info = (_G.C_SpecializationInfo and _G.C_SpecializationInfo.GetSpecializationInfo) or _G.GetSpecializationInfo
		if type(info) == 'function' then
			local ok, id = pcall(info, index)
			if ok and type(id) == 'number' and not Theme.IsSecret(id) then specID = id end
		end
	end
	return class, specID
end

-- the scale: 50 - 200 %. Anything that is not a number is the default; a number outside is the nearest bound.
function Resource.ClampScale(value)
	local L = Theme.LIMITS.resourceScale
	if type(value) ~= 'number' or value ~= value then return L[3] end
	if value < L[1] then return L[1] end
	if value > L[2] then return L[2] end
	return value
end

---------------------------------------------------------------------------
-- reading: the one guarded path
---------------------------------------------------------------------------
local function Plain(value) return type(value) == 'number' and not Theme.IsSecret(value) end
-- a value a status bar can be handed: a plain number, or a secret one (never looked at)
local function Usable(value) return Theme.IsSecret(value) or type(value) == 'number' end
local function Fn(name)
	local fn = _G[name]
	return (type(fn) == 'function') and fn or nil
end

local READERS = {}
-- a counted power: the value for the pips, the live maximum when the client says it in plain numbers
function READERS.power(rule)
	local power, powerMax = Fn('UnitPower'), Fn('UnitPowerMax')
	if not (power and powerMax) then return nil, 'the client has no UnitPower' end
	local value = power('player', rule.power)
	if not Usable(value) then return nil, 'no value' end
	local max = powerMax('player', rule.power)
	if not Plain(max) or max < 1 then max = rule.max end
	return { value = value, max = max, per = 1 }
end
-- WoW Forever (1.2.0): Combo Points as EllesmereUI 10.1.3 reads them on that client - the player's points on the target
-- (GetComboPoints), handed to the pips unread; the live maximum when the client says it plainly, else 5
function READERS.combo(rule)
	local points = Fn('GetComboPoints')
	if not points then return nil, 'the client has no GetComboPoints' end
	local value = points('player', 'target')
	if value == nil then value = 0 end -- no target: no points
	if not Usable(value) then return nil, 'no value' end
	local powerMax = Fn('UnitPowerMax')
	local max = powerMax and powerMax('player', rule.power) or nil
	if not Plain(max) or max < 1 then max = rule.max end
	return { value = value, max = max, per = 1 }
end
-- Soul Shards: Destruction counts in tenths (the raw value), so a fragment fills part of the next shard
function READERS.shards(rule, specID)
	local data, why = READERS.power(rule)
	if not data then return nil, why end
	if specID == 267 then
		local raw = Fn('UnitPower')('player', rule.power, true)
		if Usable(raw) then data.value, data.per = raw, 10 end
	end
	return data
end
-- Essence: the pips, and for the next one the client's own regeneration rate (a plain number, or no timer)
function READERS.essence(rule)
	local data, why = READERS.power(rule)
	if not data then return nil, why end
	local regen = Fn('GetPowerRegenForPowerType')
	local rate = regen and regen(rule.power) or nil
	if Plain(rate) and rate > 0 then data.tick = 1 / rate end
	if Plain(data.value) then data.count = data.value end
	return data
end
-- Vengeance: the Soul Fragment count is a secret value (C_Spell.GetSpellCastCount of Soul Cleave's spell)
function READERS.fragments(rule)
	local count = _G.C_Spell and _G.C_Spell.GetSpellCastCount
	if type(count) ~= 'function' then return nil, 'the client has no C_Spell.GetSpellCastCount' end
	local value = count(Resource.SPELLS.soulFragments)
	if not Usable(value) then return nil, 'no value' end
	return { value = value, max = rule.max, per = 1 }
end
-- Enhancement: Maelstrom Weapon stacks - EllesmereUI's own reader when it has one, else the buff itself
function READERS.maelstromWeapon(rule)
	local value, max = E.MaelstromWeapon()
	if not Usable(value) then
		local aura = _G.C_UnitAuras and _G.C_UnitAuras.GetPlayerAuraBySpellID
		if type(aura) ~= 'function' then return nil, 'the client has no C_UnitAuras.GetPlayerAuraBySpellID' end
		local data = aura(Resource.SPELLS.maelstromWeapon)
		value = (type(data) == 'table') and data.applications or 0
		if not Usable(value) then return nil, 'no value' end
		max = nil
	end
	if not Plain(max) or max < 1 then
		local known = _G.C_SpellBook and _G.C_SpellBook.IsSpellKnown
		max = (type(known) == 'function' and known(Resource.SPELLS.ragingMaelstrom) == true) and 10 or rule.max
	end
	return { value = value, max = max, per = 1 }
end
-- Frost Mage: Icicles are an aura, not a power. Read as EllesmereUI's release reads it (the player's aura 205473,
-- its applications); the count goes to the pips unread. No aura: no Icicles. No such call: withheld.
function READERS.icicles(rule)
	local aura = _G.C_UnitAuras and _G.C_UnitAuras.GetPlayerAuraBySpellID
	if type(aura) ~= 'function' then return nil, 'the client has no C_UnitAuras.GetPlayerAuraBySpellID' end
	local data = aura(Resource.SPELLS.icicles)
	local value = 0
	if type(data) == 'table' then
		local count = data.applications
		if Usable(count) then value = count end
	end
	return { value = value, max = rule.max, per = 1 }
end
-- Brewmaster: Stagger against maximum health, both handed to the status bar as they are (either can be secret)
function READERS.stagger()
	local stagger, healthMax = Fn('UnitStagger'), Fn('UnitHealthMax')
	if not (stagger and healthMax) then return nil, 'the client has no UnitStagger' end
	local value, max = stagger('player'), healthMax('player')
	if not (Usable(value) and Usable(max)) then return nil, 'no value' end
	return { value = value, top = max }
end
-- Death Knight: six runes, each with its cooldown - plain numbers (the fill is calculated), or withheld
function READERS.runes(rule)
	local cooldown = Fn('GetRuneCooldown')
	if not cooldown then return nil, 'the client has no GetRuneCooldown' end
	local runes = {}
	for i = 1, rule.max do
		local start, duration, ready = cooldown(i)
		if Theme.IsSecret(start) or Theme.IsSecret(duration) or Theme.IsSecret(ready) then return nil, 'rune cooldowns are withheld' end
		if ready ~= true and not (type(start) == 'number' and type(duration) == 'number') then return nil, 'no rune cooldown' end
		runes[i] = { start = start, duration = duration, ready = ready == true }
	end
	return { runes = runes, max = rule.max, per = 1 }
end
-- a skin: the primary power, value and maximum handed to the status bar as they are
function READERS.primary()
	local power, powerMax = Fn('UnitPower'), Fn('UnitPowerMax')
	if not (power and powerMax) then return nil, 'the client has no UnitPower' end
	local value, max = power('player'), powerMax('player')
	if not (Usable(value) and Usable(max)) then return nil, 'no value' end
	return { value = value, top = max }
end
Resource.READERS = READERS

-- Reads a rule's resource. Returns the data, or nil and why it is withheld. Never raises.
function Resource.Read(rule, specID)
	local reader = rule and READERS[rule.source]
	if not reader then return nil, 'nothing to read' end
	local ok, data, why = pcall(reader, rule, specID)
	if not ok then return nil, 'the client refused the call' end
	if not data then return nil, why or 'withheld' end
	return data
end

---------------------------------------------------------------------------
-- the state: BANZAI's bar, or the normal bar and why
---------------------------------------------------------------------------
Resource.withheld = nil -- { class, specID, why }: this class / spec fell back to the normal bar this session
Resource.fallen = nil -- { class, specID, why }: this spec's rule gave way to its own fallback rule this session

-- the art of a rule (nil: a rule without art, or art that is not in this build)
local function ArtOf(rule)
	return rule and rule.art and Art and Art.arts and Art.arts[rule.art] or nil
end
Resource.ArtOf = ArtOf
local function HasArt(rule, art)
	if not art then return false end
	if rule.treatment == PIPS then return (art.pipframe and art.span and art.pips) and true or false end
	return (art.frame and art.fill and art.window) and true or false
end

-- The rule that is drawn and its reading: the specialisation's rule, or - when its value is withheld and it has
-- one - its fallback rule. Returns rule, data, why (data nil: nothing can be read), fell (why the first gave way).
local function Resolve(rule, class, specID)
	local f = Resource.fallen
	local fell = (f and f.class == class and f.specID == specID) and f.why or nil
	if not fell or not rule.fallback then
		local data, why = Resource.Read(rule, specID)
		if data or not rule.fallback then return rule, data, why, nil end
		fell = why
	end
	if not HasArt(rule.fallback, ArtOf(rule.fallback)) then return rule, nil, fell, nil end
	local data, why = Resource.Read(rule.fallback, specID)
	if data then Resource.fallen = { class = class, specID = specID, why = fell } end
	return rule.fallback, data, why, fell
end
Resource.Resolve = Resolve

-- { mode = 'CUSTOM' | 'NORMAL', why, class, specID, rule }
function Resource.State(intent)
	intent = intent or ns.Intent.Get()
	local class, specID = Resource.Player()
	local rule = Resource.Rule(class, specID)
	local state = { mode = 'NORMAL', class = class, specID = specID, rule = rule }
	local key, label = Resource.ClassKey(class)
	local art = ArtOf(rule)
	if intent.resourceStyle ~= 'CUSTOM' then
		state.why = 'style Normal: EllesmereUI\'s own Resource Bars'
	elseif rule.treatment == NORMAL then
		state.why = 'the normal bar (' .. tostring(rule.why or 'no BANZAI bar for this class') .. ')'
	elseif key and not intent[key] then
		state.why = 'switched off for ' .. label .. ': the normal bar'
	elseif not HasArt(rule, art) then
		state.why = 'the normal bar (no BANZAI art for this specialisation)'
	else
		local w = Resource.withheld
		local drawn, data, why, fell = rule, nil, nil, nil
		if w and w.class == class and w.specID == specID and w.art then
			why = w.why -- an art file the client refused stays refused this session
		else
			drawn, data, why, fell = Resolve(rule, class, specID)
		end
		if data then
			Resource.withheld = nil
			state.mode, state.data, state.rule, state.fell = 'CUSTOM', data, drawn, fell
		else
			Resource.withheld = { class = class, specID = specID, why = why, art = w and w.art or nil }
			state.why = 'the client withholds ' .. tostring(rule.resource) .. ' (' .. tostring(why) .. '): the normal bar'
		end
	end
	return state
end

-- 1.1.0-dev3 OPTION C. BANZAI's bar owns the Player's power: the BANZAI SPLIT Player frame is health only
-- (UnitArt.LayHealthHalf) and the bar always shows the primary power - a skin around it, or the slim strip under
-- a pip row / the Stagger skin. Off with intent.splitPower (/banzaie resource splitpower on), in BANZAI CLASSIC,
-- while BANZAI does not drive the unit frames, and whenever BANZAI's bar is not drawn or the primary power is
-- withheld: then the split frame's resource half is what it was.
local function OwnsPower(intent)
	-- 1.1.0-dev4 Shotokan has no resource half at all: BANZAI's bar owns the power whatever splitpower says
	if Theme.IsShotokan(intent.frameStyle) then return intent.unitFrames and true or false end
	return (not intent.splitPower and intent.frameStyle ~= 'CLASSIC' and intent.unitFrames) and true or false
end
Resource.OwnsPower = OwnsPower
Resource.stripWithheld = nil -- the primary power could not be read for the strip this session (this spec)

function Resource.SplitHealthOnly(intent)
	intent = intent or ns.Intent.Get()
	if not OwnsPower(intent) or Resource.stripWithheld then return false end
	return Resource.State(intent).mode == 'CUSTOM'
end

-- BANZAI draws this character's class resource itself (what the mapping asks: EllesmereUI's own is then off)
function Resource.WantsCustom()
	return Resource.State().mode == 'CUSTOM'
end

-- EllesmereUI's setting follows the state: only when it is not already where it belongs, only while BANZAI is
-- applied on its own profile, never in combat. A change needs a reload, as every EllesmereUI setting does.
-- A specialisation the client has not told yet (the first moments of a login) decides nothing: the look a
-- moment after the world is entered ('settle') does.
--
-- 1.1.0-dev5 THE RELOAD OFFER. dev4 offered a reload at every login ("The class resource bar of this character
-- changed (login)") although nothing had changed: it decided while the interface was still loading, when the client
-- has not yet told everything this character's bar depends on, wrote EllesmereUI's settings for that half-known
-- state, and wrote them back a second later - two writes, one offer, every login. Now:
--   - nothing is decided while the interface loads (Resource.LOAD_REASONS): the look a moment after the world is
--     entered ('settle') decides;
--   - what EllesmereUI's settings follow is ONE string (Resource.Signature). The signature BANZAI last wrote those
--     settings for is kept (BanzaiEllesmereDB.state.resourceSignature). The same signature: nothing is written and
--     nothing is offered - a plain login or reload. Another signature (the style, the layout, a specialisation with
--     another bar, the block moved or sized): the mapping again, the reload offered when it changed a setting, and
--     the new signature kept.
Resource.LOAD_REASONS = { login = true, PLAYER_ENTERING_WORLD = true }

-- what of this character's bar EllesmereUI's settings follow, as one string: whose class resource is drawn, who
-- shows the Player's power and its text, the Player layout - and in Shotokan what the block's place and size come
-- from (the specialisation's art, the scale, where the user put it, the strip). Discrete facts only: nothing that
-- is measured on the screen.
function Resource.Signature(intent)
	intent = intent or ns.Intent.Get()
	local state = Resource.State(intent)
	local parts = {
		(state.mode == 'CUSTOM') and 'custom' or 'normal',
		Resource.SplitHealthOnly(intent) and 'health-only' or 'split',
		intent.powerText and 'text' or 'no-text',
		tostring(intent.frameStyle),
		intent.unitFrames and 'frames' or 'no-frames',
	}
	if Theme.IsShotokan(intent.frameStyle) and intent.unitFrames then
		local saved = B.DB().resource
		local pos = type(saved) == 'table' and type(saved.pos) == 'table' and saved.pos or nil
		parts[#parts + 1] = tostring(state.rule and state.rule.art or 'plain')
		parts[#parts + 1] = string.format('%.2f', Resource.ClampScale(intent.resourceScale))
		parts[#parts + 1] = (pos and type(pos.x) == 'number' and type(pos.y) == 'number') and string.format('%.1f,%.1f', pos.x, pos.y) or 'own-place'
		-- (1.1.0-dev7 the strip's place: only "below" stands under the frame and moves the block; g7: the health bar's
		-- rectangle is each frame's allowed area less the safety inset - EllesmereUI's Player frame follows once)
		parts[#parts + 1] = (state.mode == 'CUSTOM' and Resource.StripWanted(intent, state.rule)) and ('strip-' .. string.lower(Resource.StripMode())) or 'no-strip'
		-- (1.1.0-dev12 g12: a frame that gave way to the neutral BANZAI frame has another size - 'nh' the health frame,
		-- 'nr' the resource frame; EllesmereUI's Player frame follows once)
		local rule = Resource.Rule(state.class, state.specID)
		parts[#parts + 1] = 'g12' .. ((Resource.FrameChoice(rule, intent, 'health') == 'NEUTRAL') and '-nh' or '') .. ((Resource.FrameChoice(rule, intent, 'resource') == 'NEUTRAL') and '-nr' or '')
		-- (1.1.0-dev9 Shotokan Split: the cast bar's place is EllesmereUI's setting too)
		if ns.Shotokan and ns.Shotokan.IsSplit(intent.frameStyle) then parts[#parts + 1] = 'cast-' .. string.lower(ns.Shotokan.CastPlace(intent)) end
		-- (1.1.1-dev the emblem gap "touching" moves the health frame: EllesmereUI's Player frame follows once; the gap of
		-- 1.1.0 adds nothing, so an update changes no signature)
		if ns.Shotokan and ns.Shotokan.IsSplit(intent.frameStyle) and ns.Shotokan.EmblemGap(intent) == 'TOUCH' then parts[#parts + 1] = 'touch' end
	end
	return table.concat(parts, '|')
end

-- 1.1.0-dev7 WHO MAY COMPARE, WHO MAY ASK. dev6 compared at every look, whatever caused it - also the look after
-- EDIT_MODE_LAYOUTS_UPDATED, which the game sends at every login and /reload, before the client has told everything
-- the bar depends on: a half-known state was taken for a change, EllesmereUI's settings were written for it, the
-- reload was asked, and the next look wrote them back. Now the signature is compared with the kept one ONLY
--   at the load       'settle' (the looks 1 s and 4 s after the world is entered): a difference is applied SILENTLY
--                     and the new signature kept - never a question (one chat line says a /reload shows it)
--   on a user action  'apply' (a choice, a slash command, Apply BANZAI), 'choice', 'command', 'user': applied, and the
--                     reload offered when a setting of EllesmereUI's changed (Commands.OfferReload, source 'user')
--   on a new spec     'specialisation': the same, source 'specialisation' (nothing in the first seconds of a load)
--   on a fallback     'withheld', 'art refused': applied silently
-- Every other reason - a layout event, a late look, a scale change, one surface laid out again - compares nothing.
Resource.COMPARE = { settle = 'load', apply = 'user', choice = 'user', command = 'user', user = 'user', specialisation = 'specialisation', withheld = 'silent', ['art refused'] = 'silent' }

function Resource.Sync(reason)
	if ns.Apply.Status().status ~= 'APPLIED' then return false end
	if Resource.LOAD_REASONS[reason] then return false end -- the interface is loading: 'settle' decides
	local kind = Resource.COMPARE[reason]
	if not kind then return false end -- a look the game caused: nothing is compared, written or asked
	local _, specID = Resource.Player()
	if specID == nil and reason ~= 'settle' and reason ~= 'specialisation' then return false end
	return B.AfterCombat('resource:sync', function()
		if ns.Apply.Status().status ~= 'APPLIED' then return end
		local saved = ns.Apply.State()
		local signature = Resource.Signature()
		local want = Resource.WantsCustom()
		local now, found = E.Read('rb', { 'secondary', 'enabled' })
		if not found then return end
			local written = ns.Apply.State().ledger['rb:secondary.enabled'] ~= nil
		-- option C: the Player frame's own resource value text follows too (Mapping: powerPercentText)
		local intent = ns.Intent.Get()
		local text, textFound = E.Read('uf', { 'player', 'powerPercentText' })
		local expected = (Resource.SplitHealthOnly(intent) or not intent.powerText) and 'none' or 'right'
		local textMoved = (textFound and intent.unitFrames and intent.frameStyle ~= 'CLASSIC' and text ~= expected) and true or false
		local settled = ((want and now == false) or (not want and not written)) and not textMoved
		-- The state EllesmereUI's settings were last written for: nothing to write, nothing to offer. Where EllesmereUI
		-- nevertheless holds something else than BANZAI wrote (it changed the value itself when it loaded, or the user
		-- did), one line says so in /banzaie resource and /banzaie diag - it is not written again here and no reload
		-- is offered for it (that was dev4's question at every login); /banzaie apply writes it.
		if saved.resourceSignature == signature then
			Resource.drift = (not settled) and ('EllesmereUI holds secondary.enabled = ' .. tostring(now) .. ', player powerPercentText = ' .. tostring(text)
				.. '; BANZAI wrote ' .. (want and 'false' or 'nothing') .. ' and ' .. expected .. ' (not written again: nothing of the bar changed)') or nil
			return
		end
		Resource.drift = nil
		if settled and not (ns.Shotokan and ns.Shotokan.Active(intent)) then
			-- EllesmereUI already is where this state wants it (a change that moves none of its settings): kept, nothing
			-- written, nothing offered. (Shotokan: the block's place is part of the mapping - always the mapping again;
			-- the reload is offered only when it changed a setting.)
			saved.resourceSignature = signature
			return
		end
		-- (the mapping lays everything out again, which asks here again: the signature is kept first, so that look
		-- finds nothing to do; a mapping that could not run - another profile - gives it back)
		local before = saved.resourceSignature
		saved.resourceSignature = signature
		local ok, result = ns.Apply.Refresh()
		if not ok then
			ns.Apply.State().resourceSignature = before
			return
		end
		ns.Apply.State().resourceSignature = signature
		if result and result.changed > 0 then
			if kind == 'user' or kind == 'specialisation' then
				ns.Commands.OfferReload((kind == 'specialisation') and 'Your specialisation changed, and with it the class resource bar. Reload the interface so EllesmereUI follows.'
					or 'The class resource bar changed. Reload the interface so EllesmereUI follows.', kind)
			else
				-- at the load, or a fallback: said once, never asked
				Resource.silent = 'EllesmereUI\'s settings were brought in line with this character\'s bar (' .. tostring(reason) .. ', ' .. result.changed .. ' written) without a reload question; they show after the next /reload'
				if kind == 'load' then B.Print('the class resource bar: ' .. Resource.silent .. '.') end
			end
		end
	end)
end

---------------------------------------------------------------------------
-- geometry (pure)
---------------------------------------------------------------------------
-- the sprites of a pip row, in order: the six rune stones, or the one pip
function Resource.PipKeys(art)
	local keys = {}
	for i = 1, Resource.MAX_PIPS do
		if art.pips['rune' .. i] then keys[#keys + 1] = 'rune' .. i end
	end
	if #keys == 0 then keys[1] = 'pip' end
	return keys
end

-- n pips evenly across the art's pip row at a scale: { key, x, y (the centre, right of and below the frame's
-- top-left corner), w, h (the sprite's whole canvas), k } - a row of more pips than the art drew gets smaller
-- pips, never a stretched one, and no pip is wider than its slot.
function Resource.PipLayout(art, n, scale)
	local unit = Art.UNIT * scale
	local x0, x1, cy = art.span[1], art.span[2], art.span[3]
	local step = (x1 - x0) / n
	local keys = Resource.PipKeys(art)
	local out = {}
	for i = 1, n do
		local key = keys[((i - 1) % #keys) + 1]
		local sprite = art.pips[key]
		local k = math.min(1, step / sprite.w)
		out[i] = { key = key, x = (x0 + (i - 0.5) * step) * unit, y = (cy - sprite.dy * k) * unit, w = sprite.cw * k * unit, h = sprite.ch * k * unit, k = k }
	end
	return out
end

-- the frame's size at a scale
function Resource.FrameSize(sprite, scale)
	return sprite.w * Art.UNIT * scale, sprite.h * Art.UNIT * scale
end

-- the bar's centre from the root's centre, in BANZAI units: where the user put it, or BANZAI's own place
-- (on the Player's centre line, over the cast bar)
function Resource.Position(height)
	local saved = B.DB().resource
	local pos = type(saved) == 'table' and saved.pos or nil
	if type(pos) == 'table' and type(pos.x) == 'number' and type(pos.y) == 'number' then return pos.x, pos.y, true end
	local M, intent = ns.Mapping, ns.Intent.Get()
	local x, bottom = 0, 290
	if intent.frameStyle ~= 'CLASSIC' then
		local player = M.SplitDef('player', intent)
		x, bottom = player.x, M.LAYOUT.classResource.bottom + (player.y - M.SPLIT.player.y) + 4
	end
	return x, bottom + (height or 0) / 2 - M.DESIGN.height / 2, false
end

function Resource.SavePosition(x, y)
	local db = B.DB()
	if type(db.resource) ~= 'table' then db.resource = {} end
	db.resource.pos = (type(x) == 'number' and type(y) == 'number') and { x = x, y = y } or nil
	if ns.Shotokan then ns.Shotokan.Moved() end -- EllesmereUI's own Player frame follows the block (the mapping)
end

---------------------------------------------------------------------------
-- the frames
---------------------------------------------------------------------------
local function File(sprite) return Theme.MEDIA .. Art.PATH .. sprite.file end

local function Slot(index)
	local holder = Resource.holder
	local slot = holder.slots[index]
	if slot then return slot end
	slot = CreateFrame('Frame', nil, holder.pipLayer)
	slot:EnableMouse(false)
	slot.empty = slot:CreateTexture(nil, 'BACKGROUND')
	slot.empty:SetAllPoints(slot)
	slot.bar = CreateFrame('StatusBar', nil, slot)
	slot.bar:SetAllPoints(slot)
	slot.bar:EnableMouse(false)
	slot.regen = CreateFrame('StatusBar', nil, slot)
	slot.regen:SetAllPoints(slot)
	slot.regen:EnableMouse(false)
	slot.regen:Hide()
	holder.slots[index] = slot
	return slot
end

local function Build(ctx)
	local holder = CreateFrame('Frame', nil, ctx.root)
	holder:EnableMouse(false)
	holder.banzaiDecoration = true
	holder:Hide()
	holder.fillBack = holder:CreateTexture(nil, 'BACKGROUND')
	holder.bar = CreateFrame('StatusBar', nil, holder)
	holder.bar:EnableMouse(false)
	holder.artLayer = CreateFrame('Frame', nil, holder)
	holder.artLayer:SetAllPoints(holder)
	holder.artLayer:EnableMouse(false)
	holder.art = holder.artLayer:CreateTexture(nil, 'ARTWORK')
	holder.art:SetAllPoints(holder.artLayer)
	holder.pipLayer = CreateFrame('Frame', nil, holder)
	holder.pipLayer:SetAllPoints(holder)
	holder.pipLayer:EnableMouse(false)
	local level = holder:GetFrameLevel() or 1
	-- (1.1.0-dev7 two levels apart: the strip "inside" lies between them - over a pip frame's painted trough and under
	-- its pips, over a skin's bar and under its art)
	holder.bar:SetFrameLevel(level + 1)
	holder.artLayer:SetFrameLevel(level + 3)
	holder.pipLayer:SetFrameLevel(level + 5)
	holder.slots = {}
	-- 1.1.0-dev12 the neutral BANZAI frame (four strips around the bar) and the skin bar's value
	holder.edges = {}
	for i = 1, 4 do
		holder.edges[i] = holder.artLayer:CreateTexture(nil, 'BORDER')
		holder.edges[i]:SetTexture(Theme.WHITE)
		holder.edges[i]:Hide()
	end
	holder.textLayer = CreateFrame('Frame', nil, holder)
	holder.textLayer:SetAllPoints(holder)
	holder.textLayer:EnableMouse(false)
	holder.textLayer:SetFrameLevel(level + 7)
	holder.text = holder.textLayer:CreateFontString(nil, 'OVERLAY')
	holder.text:SetWordWrap(false)
	holder.text:Hide()
	-- option C: the primary power of a pip row / the Stagger skin (Resource.STRIP): a thin fill inside the frame's own
	-- trough, or a small frame of the same art below
	local strip = CreateFrame('Frame', nil, holder)
	strip:EnableMouse(false)
	strip.back = strip:CreateTexture(nil, 'BACKGROUND')
	strip.bar = CreateFrame('StatusBar', nil, strip)
	strip.bar:EnableMouse(false)
	strip.back:SetAllPoints(strip.bar)
	strip.artLayer = CreateFrame('Frame', nil, strip)
	strip.artLayer:SetAllPoints(strip)
	strip.artLayer:EnableMouse(false)
	strip.art = strip.artLayer:CreateTexture(nil, 'ARTWORK')
	strip.art:SetAllPoints(strip.artLayer)
	strip.textLayer = CreateFrame('Frame', nil, strip)
	strip.textLayer:SetAllPoints(strip)
	strip.textLayer:EnableMouse(false)
	strip.text = strip.textLayer:CreateFontString(nil, 'OVERLAY')
	strip.text:SetWordWrap(false)
	strip:Hide()
	holder.strip = strip
	Resource.holder = holder

	local events = CreateFrame('Frame')
	for _, event in ipairs({ 'RUNE_POWER_UPDATE', 'UPDATE_SHAPESHIFT_FORM', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED', 'TRAIT_CONFIG_UPDATED' }) do
		pcall(events.RegisterEvent, events, event)
	end
	-- 1.1.0-dev5 unit events for the Player only: dev4 was woken for every unit's power and auras (in a city,
	-- hundreds of UNIT_AURA a second) only to look at the unit and return
	B.RegisterUnitEvents(events, { 'UNIT_POWER_FREQUENT', 'UNIT_MAXPOWER', 'UNIT_DISPLAYPOWER', 'UNIT_AURA', 'PLAYER_SPECIALIZATION_CHANGED' }, 'player')
	-- (1.2.0 WoW Forever: combo points belong to the target - a new target changes them without a power event)
	if Forever() then pcall(events.RegisterEvent, events, 'PLAYER_TARGET_CHANGED') end
	events:SetScript('OnEvent', function(_, event, unit) Resource.OnEvent(event, unit) end)
	Resource.events = events
end

-- What has no event of its own (a rune recharging, the essence timer, Soul Fragments, Stagger) is read on a ticker,
-- never a script that runs every frame. 1.1.0-dev5: the ticker exists only while the bar shows such a resource
-- (dev4 ran it twenty times a second for every character, to find nothing to do for most).
function Resource.Clock()
	local want = (Resource.active and Resource.timed) and true or false
	if want and not Resource.ticker and C_Timer and C_Timer.NewTicker then
		Resource.ticker = C_Timer.NewTicker(Resource.TICK, Resource.Tick)
	elseif not want and Resource.ticker then
		if Resource.ticker.Cancel then Resource.ticker:Cancel() end
		Resource.ticker = nil
	end
	return want
end

-- 1.1.0-dev9 how far right of its place the bar itself stands: 0, but in Shotokan Split, where the saved place is the
-- row's hub and the bar is the row's right half (Shotokan.ResourceOffset). EllesmereUI's mover moves the bar: what it
-- saves and loads is the bar's own centre, so the offset is taken off and put on there (Resource.RegisterMover).
function Resource.RowOffset()
	local holder = Resource.holder
	if not (holder and ns.Shotokan) then return 0 end
	local w = holder:GetWidth()
	return ns.Shotokan.ResourceOffset((type(w) == 'number' and not Theme.IsSecret(w)) and w or 0)
end

-- where the holder stands (BANZAI's own frame, out of combat)
function Resource.Place()
	local holder = Resource.holder
	if not holder then return end
	local x, y = Resource.Position(holder:GetHeight())
	holder:ClearAllPoints()
	-- (1.1.0-dev9 Shotokan Split: the place is the row's hub; the bar stands right of it - Resource.RowOffset)
	holder:SetPoint('CENTER', ns.Presentation.Root(), 'CENTER', x + Resource.RowOffset(), y)
	-- 1.1.0-dev4 the Shotokan block hangs on the bar: it moves with it
	if ns.Shotokan and ns.Shotokan.shown then ns.Presentation.Relayout('shotokan') end
end

local function SetSprite(texture, sprite)
	if texture:SetTexture(File(sprite)) == false then return false end
	return true
end

-- lays the pips out for a count (out of combat): size, place, sprites, the empty look
local function LayPips(art, rule, count, scale)
	local holder = Resource.holder
	local layout = Resource.PipLayout(art, count, scale)
	for i = 1, count do
		local p, slot = layout[i], Slot(i)
		local sprite = art.pips[p.key]
		slot:ClearAllPoints()
		slot:SetSize(p.w, p.h)
		slot:SetPoint('CENTER', holder, 'TOPLEFT', p.x, -p.y)
		local emptySprite = art.pips.empty or sprite -- Rogue: the art's own grey skull star
		if not SetSprite(slot.empty, emptySprite) then return false end
		if art.pips.empty then
			slot.empty:SetDesaturated(false)
			slot.empty:SetVertexColor(1, 1, 1, 1)
		else
			slot.empty:SetDesaturated(false) -- (1.1.1-dev item 32: dim in its own colours, never grey)
			slot.empty:SetVertexColor(Resource.EMPTY.shade, Resource.EMPTY.shade, Resource.EMPTY.shade, Resource.EMPTY.alpha)
		end
		slot.bar:SetStatusBarTexture(File(sprite))
		slot.bar:SetOrientation((rule.source == 'runes') and 'VERTICAL' or 'HORIZONTAL')
		-- the art's own colours: every specialisation has its own stones, nothing is tinted
		local fill = slot.bar:GetStatusBarTexture()
		if fill then fill:SetDesaturated(false) end
		slot.bar:SetStatusBarColor(1, 1, 1, 1)
		slot.regen:SetStatusBarTexture(File(sprite))
		slot.regen:SetOrientation('VERTICAL')
		slot.regen:SetAlpha(Resource.EMPTY.regen)
		slot.regen:Hide()
		-- the sprite stands in the middle of its canvas: the share of the canvas under and over it
		slot.pad = (sprite.ch - sprite.h) / 2 / sprite.ch
		slot:Show()
	end
	for i = count + 1, #holder.slots do holder.slots[i]:Hide() end
	Resource.count = count
	return true
end

-- 1.1.0-dev7 THE PRIMARY POWER OF A PIP ROW, AS PART OF THE ART. Until dev6 it was a plain bar hanging under the frame.
-- Three places (/banzaie resource strip inside | below | off; kept in BanzaiEllesmereDB.resource.strip):
--   INSIDE  (the default) a thin fill along the foot of the frame's own trough: inside the frame's inner border
--           (ShotokanArt.lua: the allowed area, less the safety inset), over the painted trough and UNDER the pips
--           (over a skin's bar and under its art). No number.
--   BELOW   a small frame of the SAME spec art under the bar (the frame sprite at STRIP.mini of its size), the power
--           filling its trough inside the same inner border; the value inside it (strip number on | off).
--   OFF     no strip: the bar shows the class resource only.
-- inside: the fill's height in texels; mini: the small frame's size, of the bar's; gap: between the bar and the small
-- frame (BANZAI units at 100 %); back: how dark the empty part is; text: the number's height, of the fill's.
Resource.STRIP = { inside = 6, mini = 0.5, gap = 2, back = 0.6, text = 0.8 }
Resource.STRIP_MODES = { INSIDE = 'inside the frame\'s trough', BELOW = 'a small frame of the same art below', OFF = 'off' }
Resource.STRIP_DEFAULT = 'INSIDE'
-- 1.1.0-dev12 the skin bar's value: its size in BANZAI units at 100 %, never more than this share of the trough
Resource.TEXT = { size = 11, share = 0.8, pad = 4 }
-- 1.1.1-dev item 33 THE NUMBER AT THE OUTER END: how far inside the bar's right end (texels) the number's right edge
-- stands - inside the frame's text room (ShotokanArt x1: the inner border less its inset; tr: an ornament at that end)
-- and TEXT.pad more. win: the bar's rectangle (texels); m: the art's measure (nil: the neutral frame - its own edge).
function Resource.NumberInset(win, m)
	local pad = Resource.TEXT.pad
	if type(win) ~= 'table' or type(m) ~= 'table' or type(m.x1) ~= 'number' then return pad end
	return math.max(0, win[3] - m.x1) + (tonumber(m.tr) or 0) + pad
end
-- 1.1.1-dev item 15 BREWMASTER'S STAGGER AS BREW, by the client's own thresholds (Stagger against maximum health): light
-- under 30 %, moderate under 60 %, heavy from there - the art's fill / fill2 / fill3, or in the clean look these colours.
-- Only plain numbers are compared; a secret Stagger stays light. No "0" stands on an empty Stagger bar.
Resource.STAGGER = { moderate = 0.3, heavy = 0.6, colors = { { 0.95, 0.62, 0.16 }, { 1.00, 0.86, 0.20 }, { 0.92, 0.18, 0.14 } }, fills = { 'fill', 'fill2', 'fill3' } }
function Resource.StaggerTier(value, top)
	if not (Plain(value) and Plain(top)) or top <= 0 then return 1 end
	local share = value / top
	if share >= Resource.STAGGER.heavy then return 3 end
	if share >= Resource.STAGGER.moderate then return 2 end
	return 1
end
local function StaggerLook(holder, art, data)
	local tier = Resource.StaggerTier(data.value, data.top)
	if tier == Resource.staggerTier then return tier end
	Resource.staggerTier = tier
	if Resource.clean then
		local c = Resource.STAGGER.colors[tier]
		holder.bar:SetStatusBarColor(c[1], c[2], c[3], 1)
	else
		local fill = art and (art[Resource.STAGGER.fills[tier]] or art.fill)
		if fill then holder.bar:SetStatusBarTexture(File(fill)) end
	end
	return tier
end

function Resource.StripMode()
	local saved = B.DB().resource
	local mode = type(saved) == 'table' and saved.strip or nil
	return Resource.STRIP_MODES[mode] and mode or Resource.STRIP_DEFAULT
end
-- the value inside the small frame ("below" only): on unless it was switched off
function Resource.StripNumber()
	local saved = B.DB().resource
	return not (type(saved) == 'table' and saved.stripNumber == false)
end
-- is there a strip for this rule at all (pure: the choices and what the client withholds, nothing laid out)
function Resource.StripWanted(intent, rule)
	if not (rule and OwnsPower(intent)) or rule.source == 'primary' or Resource.stripWithheld then return false end
	return Resource.StripMode() ~= 'OFF'
end

-- The strip's rectangles for a frame sprite and its measured inner border m (ShotokanArt), in BANZAI units from the
-- holder's top-left corner. Pure. INSIDE: x, y, w, h - the fill. BELOW: frameX, frameW, frameH, gap - the small
-- frame under the holder; x, y, w, h - the fill inside the small frame; drop - how far the block grows downward.
-- 1.1.1-dev inside: the art's own strip height in texels (ResourceArt: art.strip - Vengeance and Windwalker 9, Affliction 0:
-- no strip in its trough), else STRIP.inside
function Resource.StripGeometry(mode, sprite, m, scale, inside)
	local S, unit = Resource.STRIP, Art.UNIT * scale
	local inset = ns.ShotokanInset or 2
	if type(m) ~= 'table' or not sprite then return nil end
	if mode == 'INSIDE' then
		if type(inside) ~= 'number' then inside = S.inside end
		if inside <= 0 then return nil end
		local room = (m.ay1 - m.ay0) - 2 * inset
		if room < 2 then return nil end
		local h = math.min(inside, room)
		return { mode = mode, x = (m.ax0 + inset) * unit, y = (m.ay1 - inset - h) * unit, w = (m.ax1 - m.ax0 - 2 * inset) * unit, h = h * unit, drop = 0 }
	elseif mode == 'BELOW' then
		local k = S.mini
		local fw, fh = sprite.w * unit * k, sprite.h * unit * k
		return { mode = mode, frameX = (sprite.w * unit - fw) / 2, frameW = fw, frameH = fh, gap = S.gap * scale,
			x = (m.ax0 + inset) * unit * k, y = (m.ay0 + inset) * unit * k, w = (m.ax1 - m.ax0 - 2 * inset) * unit * k, h = (m.ay1 - m.ay0 - 2 * inset) * unit * k,
			drop = fh + S.gap * scale }
	end
	return nil
end

-- how far the bar's block reaches under its frame (the Shotokan block hangs under it): "below" only
function Resource.StripDrop()
	local g = Resource.stripGeometry
	return (Resource.active and Resource.strip and g and g.drop) or 0
end

-- /banzaie resource strip ...: the place, and the number. BANZAI's own frames follow at once (in combat: when it
-- ends); in Shotokan EllesmereUI's Player frame stands under the block, so the mapping follows (Resource.Sync).
function Resource.SetStrip(mode, number)
	local db = B.DB()
	if type(db.resource) ~= 'table' then db.resource = {} end
	if mode ~= nil and Resource.STRIP_MODES[mode] then db.resource.strip = mode end
	if number ~= nil then db.resource.stripNumber = number and true or false end
	if B.InCombat() then B.Print('in combat: the strip changes when combat ends') end
	return ns.Presentation.Refresh('command')
end
-- 1.1.0-dev12 the token of the power a bar shows: Stagger for the Stagger skin; else what the client names the
-- Player's power now (a Druid's form), else the specialisation's own, else the class's
function Resource.PowerToken(rule, class, specID)
	if rule and rule.source == 'stagger' then return 'STAGGER' end
	local kind = Fn('UnitPowerType')
	if kind then
		local ok, _, name = pcall(kind, 'player')
		if ok and type(name) == 'string' and not Theme.IsSecret(name) then return name end
	end
	return Resource.SPEC_POWER[specID] or Resource.CLASS_POWER[class]
end
-- the colour of that power: BANZAI's own table (Theme.POWER_COLORS), else the game's, else the class colour.
-- rule nil: the primary power (the strip).
function Resource.PowerColor(rule)
	local class, specID = Resource.Player()
	local token = Resource.PowerToken(rule, class, specID)
	local own = token and Theme.POWER_COLORS[token] or nil
	if own then return { own[1], own[2], own[3] }, token end
	local color = token and type(_G.PowerBarColor) == 'table' and _G.PowerBarColor[token] or nil
	if type(color) == 'table' and Plain(color.r) and Plain(color.g) and Plain(color.b) then return { color.r, color.g, color.b }, token end
	return Theme.PlayerClassColor(), token
end

-- 1.1.0-dev12 CLASS or NEUTRAL, and why: the frame around this rule's bar. part: 'health' (the Shotokan health
-- bar) or 'resource' (the class resource bar). px: screen pixels a BANZAI unit (asked of the client when not given).
function Resource.FrameChoice(rule, intent, part, px)
	intent = intent or ns.Intent.Get()
	local art = ArtOf(rule)
	if not art then return 'NEUTRAL', 'no BANZAI art for this character yet' end
	if intent.playerFrameArt == 'NEUTRAL' then return 'NEUTRAL', 'chosen: /banzai frame art class gives the class frames back' end
	if Resource.UNCLEAN[rule.art] then return 'NEUTRAL', Resource.UNCLEAN[rule.art] end
	local m = ns.ShotokanArt and ns.ShotokanArt[rule.art] or nil
	if part == 'health' and type(m) == 'table' and (m.ay1 - m.ay0) < Resource.FRAME.trough then
		return 'NEUTRAL', 'this frame\'s trough is too low for a readable health bar'
	end
	if type(px) ~= 'number' then px = Theme.PixelScale(ns.Presentation.Root()) end
	if Art.UNIT * Resource.ClampScale(intent.resourceScale) * px > Resource.FRAME.crisp then
		return 'NEUTRAL', 'at this size the frame art would be drawn larger than it is and lose its sharpness'
	end
	return 'CLASS'
end

-- the neutral BANZAI frame's border: four strips around a bar, BANZAI's frame gradient (thick: BANZAI units)
function Resource.NeutralEdges(edges, bar, thick, show)
	local top, bottom, left, right = edges[1], edges[2], edges[3], edges[4]
	top:ClearAllPoints() top:SetPoint('BOTTOMLEFT', bar, 'TOPLEFT', -thick, 0) top:SetPoint('BOTTOMRIGHT', bar, 'TOPRIGHT', thick, 0) top:SetHeight(thick)
	bottom:ClearAllPoints() bottom:SetPoint('TOPLEFT', bar, 'BOTTOMLEFT', -thick, 0) bottom:SetPoint('TOPRIGHT', bar, 'BOTTOMRIGHT', thick, 0) bottom:SetHeight(thick)
	left:ClearAllPoints() left:SetPoint('TOPRIGHT', bar, 'TOPLEFT', 0, 0) left:SetPoint('BOTTOMRIGHT', bar, 'BOTTOMLEFT', 0, 0) left:SetWidth(thick)
	right:ClearAllPoints() right:SetPoint('TOPLEFT', bar, 'TOPRIGHT', 0, 0) right:SetPoint('BOTTOMLEFT', bar, 'BOTTOMRIGHT', 0, 0) right:SetWidth(thick)
	local from, to = Theme.FrameColor(0), Theme.FrameColor(1)
	Theme.Gradient(top, 'HORIZONTAL', from, to, 1, 1)
	Theme.Gradient(bottom, 'HORIZONTAL', from, to, 1, 1)
	Theme.Gradient(left, 'HORIZONTAL', from, from, 1, 1)
	Theme.Gradient(right, 'HORIZONTAL', to, to, 1, 1)
	for i = 1, 4 do edges[i]:SetShown(show and true or false) end
end

-- lays the strip out (out of combat), in the place the user chose - always inside an inner border measured in the
-- art: the frame's own (INSIDE) or the small frame's (BELOW). No measurement for an art: no strip.
local function LayStrip(ctx, rule, art, scale)
	local holder = Resource.holder
	local strip = holder.strip
	Resource.strip, Resource.stripGeometry, Resource.stripNumber = false, nil, false
	local mode = Resource.StripMode()
	-- (1.1.0-dev12 the frame in use: the spec's art, or the neutral frame - which has no small frame of its art: inside)
	local sprite, inner = Resource.frameSprite, Resource.frameInner
	if Resource.neutral and mode == 'BELOW' then mode = 'INSIDE' end
	local g = Resource.StripWanted(ctx.intent, rule) and Resource.StripGeometry(mode, sprite, inner, scale, (not Resource.neutral and art) and art.strip or nil) or nil
	if not g then
		strip:Hide()
		return false
	end
	local S = Resource.STRIP
	local level = holder:GetFrameLevel() or 1
	local skin = rule.treatment == SKIN
	strip:ClearAllPoints()
	strip.bar:ClearAllPoints()
	if mode == 'INSIDE' then
		strip:SetPoint('TOPLEFT', holder, 'TOPLEFT', g.x, -g.y)
		strip:SetSize(g.w, g.h)
		strip.bar:SetAllPoints(strip)
		strip:SetFrameLevel(level + (skin and 2 or 4))
		strip.bar:SetFrameLevel(level + (skin and 2 or 4))
		strip.artLayer:Hide()
		strip.text:Hide()
	else
		strip:SetPoint('TOPLEFT', holder, 'BOTTOMLEFT', g.frameX, -g.gap)
		strip:SetSize(g.frameW, g.frameH)
		strip.bar:SetPoint('TOPLEFT', strip, 'TOPLEFT', g.x, -g.y)
		strip.bar:SetSize(g.w, g.h)
		-- the same order as the bar itself: a skin's fill under its art, a pip frame's over its painted trough
		strip:SetFrameLevel(level + 1)
		strip.bar:SetFrameLevel(level + (skin and 1 or 3))
		strip.artLayer:SetFrameLevel(level + 2)
		strip.textLayer:SetFrameLevel(level + 4)
		if strip.art:SetTexture(File(sprite)) == false then
			strip:Hide()
			return false
		end
		strip.art:SetTexCoord(0, sprite.w / sprite.cw, 0, sprite.h / sprite.ch)
		strip.artLayer:Show()
		-- the value inside the small frame's fill, never larger than it
		Resource.stripNumber = Resource.StripNumber()
		ns.Media.SetInfoFont(strip.text, g.h * S.text, 'OUTLINE')
		strip.text:ClearAllPoints()
		strip.text:SetPoint('CENTER', strip.bar, 'CENTER', 0, 0)
		strip.text:SetTextColor(1, 1, 1, 1)
		strip.text:SetText('')
		strip.text:SetShown(Resource.stripNumber)
	end
	strip.bar:SetStatusBarTexture(Theme.MEDIA .. Theme.BAR_TEXTURES.SMOOTH.file)
	local c = Resource.PowerColor()
	-- (1.1.1-dev item 32: the empty part is the power's own colour, dim - never flat black)
	local d = Resource.EMPTY.skin
	strip.back:SetColorTexture(c[1] * d, c[2] * d, c[3] * d, S.back + (1 - S.back) * 0.5)
	strip.bar:SetStatusBarColor(c[1], c[2], c[3], 1)
	strip:Show()
	Resource.strip, Resource.stripGeometry = true, g
	return true
end

-- the primary power into the strip, unread. Withheld: the strip goes, and with it option C for this spec - the
-- split frame's resource half is the power again (out of combat).
function Resource.ApplyStrip()
	if not Resource.strip then return false end
	local strip = Resource.holder.strip
	local data = Resource.Read({ source = 'primary' })
	local ok = data ~= nil and pcall(function()
		strip.bar:SetMinMaxValues(0, data.top)
		strip.bar:SetValue(data.value)
	end)
	if ok and Resource.stripNumber then
		-- the value through the client's own abbreviation, unread (it can be a secret value); else no number
		local short = _G.AbbreviateNumbers
		local okT, text = false, nil
		if type(short) == 'function' then okT, text = pcall(short, data.value) end
		if not (okT and pcall(strip.text.SetText, strip.text, text)) then strip.text:SetText('') end
	end
	if ok then return true end
	Resource.strip, Resource.stripWithheld = false, true
	strip:SetAlpha(0)
	B.AfterCombat('resource:strip', function()
		ns.Presentation.Relayout('classResource')
		Resource.Sync('withheld')
	end)
	return false
end

local LayoutNow
local function Layout(ctx)
	if Resource.laying then return 'SHOWN' end
	Resource.laying = true
	-- (the look's reason, as it is now: laying the bar out lays the Shotokan block out again, which is a look of its own)
	local reason = ns.Presentation.lastReason or 'layout'
	local ok, state, note = pcall(LayoutNow, ctx)
	Resource.laying = false
	Resource.Clock() -- the ticker follows what was just laid out
	-- option C: the Player's split frame follows what was just decided (its resource half, or health only)
	if ns.UnitArt and ns.UnitArt.LayHealthHalf then pcall(ns.UnitArt.LayHealthHalf, ctx.intent) end
	if not ok then error(state, 0) end
	-- EllesmereUI's own class resource follows what was just decided (nothing to do when it already does)
	Resource.Sync(reason)
	return state, note
end

LayoutNow = function(ctx)
	local holder = Resource.holder
	local state = Resource.State(ctx.intent)
	Resource.active, Resource.timed = false, false
	if state.mode ~= 'CUSTOM' then
		holder:Hide()
		Resource.strip = false
		return 'OFF', state.why
	end
	local rule, class, specID = state.rule, state.class, state.specID
	local art = ArtOf(rule)
	local scale = Resource.ClampScale(ctx.intent.resourceScale)
	local unit = Art.UNIT * scale
	local skin = rule.treatment == SKIN
	-- 1.1.0-dev12 the frame: the spec's art, or the neutral BANZAI frame (Resource.FrameChoice) - a dark trough in
	-- BANZAI's gradient border, the bar and the pip row inside it
	local N = Resource.NEUTRAL
	local neutral, whyNeutral = Resource.FrameChoice(rule, ctx.intent, 'resource')
	neutral = neutral == 'NEUTRAL'
	local sprite, inner, win, row = skin and art.frame or art.pipframe, ns.ShotokanArt and ns.ShotokanArt[rule.art] or nil, art.window, art
	if neutral then
		sprite = { w = N.w, h = N.h }
		inner = { ax0 = N.edge, ay0 = N.edge, ax1 = N.w - N.edge, ay1 = N.h - N.edge }
		win = { N.edge, N.edge, N.w - N.edge, N.h - N.edge }
		row = { span = { N.edge + 8, N.w - N.edge - 8, N.h / 2 }, pips = art.pips }
	end
	Resource.neutral, Resource.neutralWhy, Resource.frameSprite, Resource.frameInner = neutral, neutral and whyNeutral or nil, sprite, inner
	local w, h = Resource.FrameSize(sprite, scale)
	holder:SetSize(w, h)
	local refused = false
	if neutral then
		holder.art:Hide()
	else
		refused = not SetSprite(holder.art, sprite)
		holder.art:SetTexCoord(0, sprite.w / sprite.cw, 0, sprite.h / sprite.ch)
		holder.art:Show()
	end
	-- 1.1.0-dev12 THE SKIN BAR'S FILL. CLEAN (the default, and always in the neutral frame): BANZAI Smooth - one
	-- surface, never the art's painted fill stretched along the bar - in the POWER'S colour (Resource.PowerColor), over
	-- the dark trough. ART (/banzaie frame fill art): the class art's own fill, as it was until dev11.
	local clean = neutral or ctx.intent.playerBarFill ~= 'ART'
	Resource.clean = clean
	if skin or neutral then
		for _, region in ipairs({ holder.fillBack, holder.bar }) do
			region:ClearAllPoints()
			region:SetPoint('TOPLEFT', holder, 'TOPLEFT', win[1] * unit, -win[2] * unit)
			region:SetSize((win[3] - win[1]) * unit, (win[4] - win[2]) * unit)
		end
	end
	Resource.NeutralEdges(holder.edges, holder.bar, N.line * scale, neutral)
	holder.text:Hide()
	Resource.number = false
	if skin then
		-- 1.1.1-dev item 32: THE EMPTY PART is the spec's own fill, dim in its own colours - in both looks, never flat black
		-- (the art without a fill: the dark trough, as before)
		holder.fillBack:SetDesaturated(false)
		if art and art.fill then
			refused = refused or not SetSprite(holder.fillBack, art.fill)
			holder.fillBack:SetVertexColor(Resource.EMPTY.skin, Resource.EMPTY.skin, Resource.EMPTY.skin, 1)
		else
			holder.fillBack:SetVertexColor(1, 1, 1, 1)
			holder.fillBack:SetColorTexture(Theme.TROUGH[1], Theme.TROUGH[2], Theme.TROUGH[3], 1)
		end
		Resource.staggerTier = nil
		if clean then
			holder.bar:SetStatusBarTexture(Theme.MEDIA .. Theme.BAR_TEXTURES.SMOOTH.file)
			local c = Resource.PowerColor(rule)
			holder.bar:SetStatusBarColor(c[1], c[2], c[3], 1)
		else
			holder.bar:SetStatusBarTexture(File(art.fill))
			holder.bar:SetStatusBarColor(1, 1, 1, 1)
		end
		holder.fillBack:Show()
		holder.bar:Show()
		for _, slot in ipairs(holder.slots) do slot:Hide() end
		Resource.count = 0
		-- the value ("Resource text"), never higher than the trough; 1.1.1-dev item 33: at the bar's OUTER end (the right
		-- end - in Shotokan Split the end away from the emblem), inside the frame's inner border
		Resource.number = ctx.intent.powerText and true or false
		ns.Media.SetInfoFont(holder.text, math.min(Resource.TEXT.size * scale, (win[4] - win[2]) * unit * Resource.TEXT.share), 'OUTLINE')
		holder.text:SetShadowOffset(1, -1)
		holder.text:ClearAllPoints()
		if holder.text.SetJustifyH then holder.text:SetJustifyH('RIGHT') end
		holder.text:SetPoint('RIGHT', holder.bar, 'RIGHT', -Resource.NumberInset(win, (not neutral) and inner or nil) * unit, 0)
		holder.text:SetTextColor(1, 1, 1, 1)
		holder.text:SetText('')
		holder.text:SetShown(Resource.number)
	else
		-- a pip row: in the neutral frame it stands on the dark trough
		if neutral then
			holder.fillBack:SetDesaturated(false)
			holder.fillBack:SetVertexColor(1, 1, 1, 1)
			holder.fillBack:SetColorTexture(Theme.TROUGH[1], Theme.TROUGH[2], Theme.TROUGH[3], 1)
		end
		holder.fillBack:SetShown(neutral)
		holder.bar:Hide()
		local count = math.max(1, math.min(Resource.MAX_PIPS, state.data.max or rule.max))
		refused = refused or not LayPips(row, rule, count, scale)
	end
	if refused then
		-- an art file the client will not draw: the normal bar, said once
		Resource.withheld = { class = class, specID = specID, why = 'the client refuses an art file', art = true }
		holder:Hide()
		Resource.strip = false
		Resource.Sync('art refused')
		return 'OFF', 'the client refuses an art file: the normal bar'
	end
	Resource.rule, Resource.class, Resource.specID, Resource.art, Resource.scale = rule, class, specID, art, scale
	Resource.active = true
	-- what tells BANZAI by no event of its own is read on the ticker
	Resource.timed = rule.source == 'runes' or rule.source == 'essence' or rule.source == 'fragments' or rule.source == 'stagger'
	Resource.essence = nil
	holder.strip:SetAlpha(1)
	LayStrip(ctx, rule, art, scale)
	Resource.Place()
	holder:Show()
	Resource.Visibility()
	Resource.Apply(state.data)
	Resource.ApplyStrip()
	Resource.RegisterMover()
	local note = rule.resource .. ((rule.treatment == SKIN) and ' (skin)' or (' (' .. Resource.count .. ' pips)'))
	if neutral then note = note .. ' in the neutral BANZAI frame' end
	if Resource.strip then note = note .. ' + the primary power ' .. ((Resource.stripGeometry.mode == 'INSIDE') and 'inside the trough' or 'in a small frame below') end
	if state.fell then note = note .. ' - the fallback: the client withholds ' .. tostring(Resource.Rule(class, specID).resource) .. ' (' .. tostring(state.fell) .. ')' end
	return 'SHOWN', note
end

-- shown always, or in combat only (alpha: nothing is shown or hidden in combat)
function Resource.Visibility()
	local holder = Resource.holder
	if not holder then return end
	local hidden = ns.Intent.Get().resourceCombatOnly and not B.InCombat()
	holder:SetAlpha(hidden and 0 or 1)
end

local function Now() return (GetTime and GetTime()) or 0 end

-- hands a reading to the widgets. Values go to the status bars unread; only plain numbers are calculated with.
function Resource.Apply(data)
	local holder, rule = Resource.holder, Resource.rule
	if rule.treatment == SKIN then
		holder.bar:SetMinMaxValues(0, data.top)
		holder.bar:SetValue(data.value)
		local stagger = rule.source == 'stagger'
		if stagger then StaggerLook(holder, Resource.art, data) end
		if Resource.number and stagger and Plain(data.value) and data.value <= 0 then
			holder.text:SetText('') -- (1.1.1-dev item 15: no "0" on an empty Stagger bar)
		elseif Resource.number then
			-- 1.1.0-dev12 the value through the client's own abbreviation, unread (it can be a secret value); else no number
			local short = _G.AbbreviateNumbers
			local okT, text = false, nil
			if type(short) == 'function' then okT, text = pcall(short, data.value) end
			if not okT and Plain(data.value) then okT, text = true, tostring(math.floor(data.value + 0.5)) end
			if not (okT and pcall(holder.text.SetText, holder.text, text)) then holder.text:SetText('') end
		end
		return
	end
	-- the live maximum changed (a talent): the row is laid out again, out of combat (never from inside a layout)
	if data.max ~= Resource.count and data.max >= 1 and data.max <= Resource.MAX_PIPS then
		if not Resource.laying then ns.Presentation.Relayout('classResource') end
	end
	if rule.source == 'runes' then
		local now = Now()
		for i = 1, Resource.count do
			local slot, rune = holder.slots[i], data.runes[i]
			local share = 1
			if rune and not rune.ready then
				share = (rune.duration > 0) and math.max(0, math.min(1, (now - rune.start) / rune.duration)) or 0
			end
			-- a recharging rune fills from its foot to its head: inside the canvas the stone starts at slot.pad
			slot.bar:SetMinMaxValues(0, 1)
			slot.bar:SetValue((share >= 1) and 1 or (slot.pad + share * (1 - 2 * slot.pad)))
			slot.bar:SetAlpha((share >= 1) and 1 or Resource.EMPTY.regen + 0.2)
		end
		return
	end
	for i = 1, Resource.count do
		local slot = holder.slots[i]
		slot.bar:SetMinMaxValues((i - 1) * data.per, i * data.per)
		slot.bar:SetValue(data.value)
	end
	if rule.source == 'essence' then
		-- the next Essence fills on the client's own regeneration rate; a count the client keeps secret: no timer
		local essence = Resource.essence or {}
		Resource.essence = essence
		local shown = nil
		if data.count and data.tick then
			if essence.count ~= data.count then essence.count, essence.start = data.count, Now() end
			local next = data.count + 1
			if next <= Resource.count then
				local slot = holder.slots[next]
				local share = math.max(0, math.min(1, (Now() - essence.start) / data.tick))
				slot.regen:SetMinMaxValues(0, 1)
				slot.regen:SetValue(slot.pad + share * (1 - 2 * slot.pad))
				slot.regen:Show()
				shown = next
			end
		end
		for i = 1, Resource.count do
			if i ~= shown then holder.slots[i].regen:Hide() end
		end
	end
end

function Resource.Tick()
	if Resource.active and Resource.timed then Resource.Update() else Resource.Clock() end
end

-- one reading, handed on. Withheld: BANZAI's bar goes away now, the normal bar comes back out of combat.
function Resource.Update()
	if not Resource.active then return false end
	local data, why = Resource.Read(Resource.rule, Resource.specID)
	if not data then
		Resource.active, Resource.timed = false, false
		-- the layout that follows (out of combat) asks once more: a rule with a fallback of its own then gives way
		-- to it (Resolve) and the bar comes back as the same frame around the other value; any other rule is the
		-- normal bar
		Resource.withheld = { class = Resource.class, specID = Resource.specID, why = why }
		Resource.holder:SetAlpha(0)
		B.AfterCombat('resource:fallback', function()
			ns.Presentation.Relayout('classResource')
			Resource.Sync('withheld')
		end)
		return false
	end
	local ok = pcall(Resource.Apply, data)
	if ok then Resource.ApplyStrip() end
	if not ok then
		Resource.active, Resource.timed = false, false
		Resource.withheld = { class = Resource.class, specID = Resource.specID, why = 'the value could not be shown' }
		Resource.holder:SetAlpha(0)
		B.AfterCombat('resource:fallback', function()
			ns.Presentation.Relayout('classResource')
			Resource.Sync('withheld')
		end)
		return false
	end
	return true
end

Resource.AURA_SOURCES = { icicles = true, maelstromWeapon = true }
function Resource.OnEvent(event, unit)
	if event == 'PLAYER_REGEN_DISABLED' or event == 'PLAYER_REGEN_ENABLED' then
		if Resource.active then Resource.Visibility() end
		return
	end
	if event == 'PLAYER_TARGET_CHANGED' then
		-- (1.2.0 WoW Forever: the combo points on the new target)
		if Resource.active and Resource.rule and Resource.rule.source == 'combo' then Resource.Update() end
		return
	end
	if event == 'PLAYER_SPECIALIZATION_CHANGED' or event == 'TRAIT_CONFIG_UPDATED' then
		if event == 'PLAYER_SPECIALIZATION_CHANGED' and unit ~= nil and unit ~= 'player' then return end
		if not ns.Presentation.enabled then return end
		-- the art follows the specialisation: rule, frame and pips are laid out again (in combat: when it ends)
		Resource.withheld, Resource.fallen, Resource.stripWithheld = nil, nil, nil
		ns.Presentation.Relayout('classResource')
		Resource.Sync('specialisation')
		return
	end
	if (event == 'UNIT_POWER_FREQUENT' or event == 'UNIT_MAXPOWER' or event == 'UNIT_DISPLAYPOWER' or event == 'UNIT_AURA') and unit ~= 'player' then return end
	-- 1.1.0-dev7 the Player's own auras change all the time in a city or a raid; only a bar that READS an aura follows
	-- them (Icicles, Maelstrom Weapon) - every other bar was read again for nothing
	if event == 'UNIT_AURA' and not Resource.AURA_SOURCES[Resource.rule and Resource.rule.source or ''] then return end
	if event == 'UNIT_DISPLAYPOWER' and Resource.strip then
		-- another power (a Druid's form): the strip's colour is that power's (BANZAI's own frame)
		local c = Resource.PowerColor()
		Resource.holder.strip.bar:SetStatusBarColor(c[1], c[2], c[3], 1)
	end
	if event == 'UNIT_DISPLAYPOWER' and Resource.active and Resource.clean and Resource.rule and Resource.rule.treatment == SKIN then
		-- (1.1.0-dev12 the clean skin bar is in the power's colour: a Guardian out of Bear Form shows Mana in Mana's)
		local c = Resource.PowerColor(Resource.rule)
		Resource.holder.bar:SetStatusBarColor(c[1], c[2], c[3], 1)
	end
	if Resource.active then Resource.Update() end
end

-- EllesmereUI's Unlock Mode moves the bar (the same mover system EllesmereUI's own elements use). It works in
-- UIParent's units, centre to centre; BANZAI keeps the place in its own units.
function Resource.RegisterMover()
	if Resource.mover ~= nil then return Resource.mover end
	local function K() return ns.Presentation.K() or 1 end
	Resource.mover = E.RegisterMover({
		key = Resource.MOVER, label = 'BANZAI Class Resource', group = 'BANZAI', order = 950,
		noResize = true, noAnchorTo = true, noAnchorTarget = true, noInitHook = true,
		getFrame = function() return Resource.holder end,
		getSize = function()
			local holder = Resource.holder
			return holder:GetWidth() * K(), holder:GetHeight() * K()
		end,
		isHidden = function() return not Resource.active end,
		savePos = function(_, point, relPoint, x, y)
			if point == 'CENTER' and (relPoint or 'CENTER') == 'CENTER' and type(x) == 'number' and type(y) == 'number' then
				Resource.SavePosition(x / K() - Resource.RowOffset(), y / K())
				B.AfterCombat('resource:place', Resource.Place)
			end
		end,
		loadPos = function()
			local x, y = Resource.Position(Resource.holder and Resource.holder:GetHeight() or 0)
			return { point = 'CENTER', relPoint = 'CENTER', x = (x + Resource.RowOffset()) * K(), y = y * K() }
		end,
		clearPos = function()
			Resource.SavePosition(nil)
			B.AfterCombat('resource:place', Resource.Place)
		end,
		applyPos = function() B.AfterCombat('resource:place', Resource.Place) end,
	})
	return Resource.mover
end

function Resource.ResetPosition()
	Resource.SavePosition(nil)
	return B.AfterCombat('resource:place', Resource.Place)
end

-- 1.2.0 WoW Forever: the class, its leading talent tree and what the map makes of them (/banzaie resource, /banzaie
-- forever, the CLASS RESOURCE page); nil on Retail
function Resource.ForeverLine()
	if not Forever() then return nil end
	local class, specID = Resource.Player()
	local tree = Resource.tree
	local rule = Resource.Rule(class, specID)
	local _, label = Resource.ClassKey(class)
	local where = tostring(label or class or '?') .. ', ' .. (tree and ('talent tree ' .. tree.index .. ' "' .. tostring(tree.name) .. '"') or 'no leading talent tree')
	if rule.treatment == NORMAL then return 'WoW Forever: ' .. where .. ' - EllesmereUI\'s own class resource (' .. tostring(rule.why) .. ')' end
	return 'WoW Forever: ' .. where .. ' - ' .. rule.resource .. ' in the ' .. ((rule.name == '-') and 'class' or rule.name) .. ' art'
end

-- what is shown and why (/banzaie resource, /banzaie status)
function Resource.Lines()
	local intent = ns.Intent.Get()
	local state = Resource.State(intent)
	local _, label = Resource.ClassKey(state.class)
	local lines = {}
	lines[#lines + 1] = 'Class resource bar: ' .. Theme.RESOURCE_STYLES[intent.resourceStyle].label .. ', scale ' .. math.floor(Resource.ClampScale(intent.resourceScale) * 100 + 0.5) .. ' %'
		.. (intent.resourceCombatOnly and ', hidden out of combat' or '')
	local forever = Resource.ForeverLine()
	if forever then lines[#lines + 1] = '  ' .. forever end
	if state.mode == 'CUSTOM' then
		lines[#lines + 1] = '  ' .. tostring(label or state.class) .. ' ' .. state.rule.name .. ': ' .. state.rule.resource .. ' - ' .. ((state.rule.treatment == SKIN) and 'the spec\'s art around the bar' or 'pips')
		if state.fell then lines[#lines + 1] = '  the fallback: the client withholds ' .. tostring(Resource.Rule(state.class, state.specID).resource) .. ' (' .. tostring(state.fell) .. ')' end
	else
		lines[#lines + 1] = '  ' .. tostring(label or state.class or '?') .. ' ' .. tostring(state.rule.name) .. ': ' .. tostring(state.why)
	end
	-- option C: who shows the Player's power
	if Theme.IsShotokan(intent.frameStyle) and intent.unitFrames then
		lines[#lines + 1] = '  split power: not in use (Shotokan: one health bar; ' .. ((state.mode == 'CUSTOM') and 'BANZAI\'s bar owns the power' or 'EllesmereUI\'s own power bar stands in the resource slot') .. ')'
	elseif intent.frameStyle == 'CLASSIC' or not intent.unitFrames then
		lines[#lines + 1] = '  split power: not in use (the Player frame is not BANZAI SPLIT)'
	elseif intent.splitPower then
		lines[#lines + 1] = '  split power: ON - the split Player frame keeps its resource half (/banzaie resource splitpower off: BANZAI\'s bar owns the power)'
	elseif state.mode == 'CUSTOM' and not Resource.stripWithheld then
		lines[#lines + 1] = '  split power: off - the split Player frame is health only; BANZAI\'s bar shows ' .. ((state.rule.source == 'primary') and 'the primary power' or (state.rule.resource .. ' and the primary power strip'))
	else
		lines[#lines + 1] = '  split power: off, but the split Player frame keeps its resource half (' .. (Resource.stripWithheld and 'the client withholds the primary power' or 'BANZAI\'s bar is not drawn') .. ')'
	end
	if state.mode == 'CUSTOM' and state.rule.source ~= 'primary' and OwnsPower(intent) then
		lines[#lines + 1] = '  primary power strip: ' .. (Resource.stripWithheld and 'not drawn (the client withholds the primary power)' or Resource.STRIP_MODES[Resource.StripMode()])
			.. ((Resource.StripMode() == 'BELOW') and (Resource.StripNumber() and ', with its value' or ', without a number') or '') .. ' (/banzaie resource strip inside | below | off)'
	end
	local _, _, moved = Resource.Position(0)
	if Resource.drift then lines[#lines + 1] = '  note: ' .. Resource.drift end
	if Resource.silent then lines[#lines + 1] = '  note: ' .. Resource.silent end
	lines[#lines + 1] = '  place: ' .. (moved and 'where you put it (EllesmereUI Unlock Mode); /banzaie resource reset returns it' or 'BANZAI\'s own; move it in EllesmereUI\'s Unlock Mode')
	return lines
end

ns.Presentation.Register({
	id = 'classResource', label = 'Class resource bar',
	Build = Build, Layout = Layout,
	Hide = function()
		Resource.active, Resource.timed, Resource.strip, Resource.stripGeometry = false, false, false, nil
		if Resource.holder then Resource.holder:Hide() end
		Resource.Clock()
	end,
})
