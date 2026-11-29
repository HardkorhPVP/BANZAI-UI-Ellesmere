--[[
	BANZAI UI - EllesmereUI edition - Cooldowns.lua

	BANZAI's own cooldown bars (BANZAI UI 1.5.3, Banzai Art CooldownBars.lua): two compact groups for the PLAYER'S
	OWN major cooldowns - OFFENSIVE left of the centre, between the chat and the action bars; DEFENSIVE right of
	it, between the action bars and the meters. Each bar is a dark pill: the spell icon, the name, a gradient that
	runs down with the cooldown, the remaining seconds. A bar is there only while its spell is cooling down; an
	empty group is not drawn at all.

	The hierarchy of BANZAI's bars: unit bars carry BANZAI Weave; cooldowns are dark pills (no Weave here); Cast
	History is its own light history; the action bars are the ability icons.

	Data - the player's own spells only, nothing about anyone else, no combat log, no auras:
	  known       C_SpellBook.IsSpellKnown / IsPlayerSpell: the first known spell of each entry in
	              Cooldowns.SPELLS (the talent variants of one cooldown are one entry)
	  shown       C_Spell.GetSpellCooldown(spell).isActive and not .isOnGCD; when the game keeps even that to
	              itself the bar is not shown
	  bar / time  C_Spell.GetSpellCooldownDuration(spell): a duration object the game hands to the bar
	              (StatusBar:SetTimerDuration) and to the time text; BANZAI never computes with it

	Nothing here casts, queues or suggests a spell. The bars are mouse-disabled frames of BANZAI's own; they are
	placed out of combat and only shown, hidden and filled in combat.
]]
local _, ns = ...
local B, Theme, Media, Presentation = ns.B, ns.Theme, ns.Media, ns.Presentation

local CB = {}
ns.Cooldowns = CB

CB.MAX = 5
CB.BAR = { w = 178, h = 14, gap = 3, icon = 14 }
CB.PILL = { 0.030, 0.042, 0.038, 0.94 } -- the dark pill a bar runs in
CB.KINDS = { 'offensive', 'defensive' }
CB.GROUPS = {
	offensive = { side = -1, title = 'OFFENSIVE', countKey = 'cdOffensiveCount', from = { 0.62, 1.00, 0.12 }, to = { 1.00, 0.48, 0.10 } },
	defensive = { side = 1, title = 'DEFENSIVE', countKey = 'cdDefensiveCount', from = { 0.15, 0.85, 1.00 }, to = { 0.56, 0.22, 1.00 } },
}
-- major cooldowns per class, priority order; { a, b } = one cooldown in its talent variants (first known wins)
CB.SPELLS = {
	DRUID = {
		offensive = { { 102560, 194223 }, { 391528 }, { 205636 }, { 202770 }, { 102543, 106951 }, { 5217 }, { 274837 }, { 102558, 50334 }, { 33891 }, { 740 }, { 132158 } },
		defensive = { { 22812 }, { 61336 }, { 22842 }, { 108238 }, { 102342 }, { 124974 } },
	},
	WARRIOR = {
		offensive = { { 107574 }, { 1719 }, { 227847 }, { 262161, 167105 }, { 384318 }, { 376079 }, { 228920 } },
		defensive = { { 118038 }, { 184364 }, { 871 }, { 12975 }, { 97462 }, { 23920 } },
	},
	PALADIN = {
		offensive = { { 231895, 216331, 389539, 31884 }, { 343721 }, { 343527 }, { 375576 }, { 31821 } },
		defensive = { { 642 }, { 498, 403876 }, { 184662 }, { 31850 }, { 86659, 212641 }, { 633 }, { 1022 }, { 6940 } },
	},
	HUNTER = {
		offensive = { { 19574 }, { 359844 }, { 288613 }, { 360952, 266779 }, { 321530 }, { 360966 } },
		defensive = { { 186265 }, { 109304 }, { 264735 }, { 388035, 272679 }, { 53480 } },
	},
	ROGUE = {
		offensive = { { 121471 }, { 185313 }, { 212283 }, { 13750 }, { 360194 }, { 385627 }, { 51690 } },
		defensive = { { 31224 }, { 5277 }, { 1966 }, { 185311 }, { 1856 } },
	},
	PRIEST = {
		offensive = { { 10060 }, { 391109, 228260 }, { 200174, 123040, 34433 }, { 200183 }, { 246287 }, { 47536 }, { 64843 } },
		defensive = { { 47585 }, { 19236 }, { 33206 }, { 47788 }, { 62618 }, { 15286 }, { 586 } },
	},
	MAGE = {
		offensive = { { 190319 }, { 12472 }, { 365350 }, { 321507 }, { 84714 }, { 382440 }, { 205021 } },
		defensive = { { 414658, 45438 }, { 110959 }, { 342245, 108978 }, { 55342 }, { 414660 } },
	},
	WARLOCK = {
		offensive = { { 1122 }, { 205180 }, { 265187 }, { 386997 }, { 111898 } },
		defensive = { { 104773 }, { 108416 }, { 212295 } },
	},
	SHAMAN = {
		offensive = { { 114050, 114051, 114052 }, { 191634 }, { 51533 }, { 384352 }, { 198067, 192249 }, { 375982 }, { 108280 } },
		defensive = { { 108271 }, { 98008 }, { 198103 }, { 409293 }, { 108270 }, { 207399 } },
	},
	MONK = {
		offensive = { { 123904 }, { 137639 }, { 322118, 325197 }, { 115310 }, { 116680 }, { 132578 } },
		defensive = { { 122470 }, { 115203 }, { 122783 }, { 122278 }, { 116849 }, { 115176 } },
	},
	DEATHKNIGHT = {
		offensive = { { 51271 }, { 47568 }, { 63560 }, { 275699 }, { 42650 }, { 207289 }, { 383269 }, { 49028 }, { 152279 }, { 49206 } },
		defensive = { { 48792 }, { 48707 }, { 51052 }, { 49039 }, { 48743 }, { 55233 } },
	},
	DEMONHUNTER = {
		offensive = { { 191427, 187827 }, { 370965 }, { 258860 }, { 198013 }, { 212084 } },
		defensive = { { 198589 }, { 196555 }, { 196718 }, { 204021 } },
	},
	EVOKER = {
		offensive = { { 375087 }, { 357210, 433874 }, { 370553 }, { 403631 }, { 395152 }, { 363534 }, { 359816 }, { 370960 } },
		defensive = { { 363916 }, { 374348 }, { 357170 }, { 374227 } },
	},
}
-- the preview: SAMPLE bars (icons and names only, nothing read from the game)
CB.SAMPLE = {
	offensive = { { 'Celestial Alignment', 'Spell_Nature_Natureguardian', 0.72, '92' }, { 'Convoke the Spirits', 'Ability_Ardenweald_Druid', 0.40, '48' }, { 'Force of Nature', 'Ability_Druid_ForceofNature', 0.15, '9' } },
	defensive = { { 'Barkskin', 'Spell_Nature_StoneClawTotem', 0.55, '33' }, { 'Renewal', 'Spell_Nature_NatureBlessing', 0.30, '27' } },
}

local groups = {}

local function Plain(value)
	if Theme.IsSecret(value) then return nil end
	return value
end

local function Call(fn, ...)
	if not fn then return nil end
	local ok, value = pcall(fn, ...)
	if ok then return Plain(value) end
	return nil
end

function CB.Known(spellID)
	if C_SpellBook and Call(C_SpellBook.IsSpellKnown, spellID) == true then return true end
	if Call(IsPlayerSpell, spellID) == true then return true end
	return Call(IsSpellKnown, spellID) == true
end

-- the known spells of a group for this character, priority order
function CB.Candidates(kind)
	local list = {}
	for _, entry in ipairs((CB.SPELLS[Theme.PlayerClass()] or {})[kind] or {}) do
		for _, id in ipairs(entry) do
			if CB.Known(id) then
				list[#list + 1] = id
				break
			end
		end
	end
	return list
end

local function Count(kind)
	return ns.Intent.Get()[CB.GROUPS[kind].countKey] or CB.MAX
end
CB.Count = Count

-- the selection: the player's saved choices per class, else the first `count` candidates
local function Choices(create)
	local db = B.DB()
	if type(db.cdTracked) ~= 'table' then
		if not create then return nil end
		db.cdTracked = {}
	end
	return db.cdTracked
end

function CB.IsTracked(kind, spellID, index)
	local choices = Choices()
	local class = Theme.PlayerClass()
	local own
	if choices and class and type(choices[class]) == 'table' then own = choices[class][spellID] end
	if own ~= nil then return own and true or false end
	return (index or 1) <= Count(kind)
end

function CB.SetTracked(spellID, on)
	local choices = Choices(true)
	local class = Theme.PlayerClass() or 'UNKNOWN'
	choices[class] = choices[class] or {}
	choices[class][spellID] = on and true or false
	CB.Refresh()
end

function CB.Tracked(kind)
	local out = {}
	for i, id in ipairs(CB.Candidates(kind)) do
		if CB.IsTracked(kind, id, i) then out[#out + 1] = id end
	end
	return out
end

-- cooling down now (the readable state); nil when the game keeps it to itself
function CB.OnCooldown(spellID)
	if not (C_Spell and C_Spell.GetSpellCooldown) then return nil end
	local ok, info = pcall(C_Spell.GetSpellCooldown, spellID)
	if not ok or type(info) ~= 'table' then return nil end
	local active, gcd = Plain(info.isActive), Plain(info.isOnGCD)
	if active == nil then return nil end
	return active == true and gcd ~= true
end

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------
local function Bar(group, index)
	local D = CB.BAR
	local bar = CreateFrame('Frame', nil, group)
	bar:EnableMouse(false)
	bar:SetSize(D.w, D.h)
	bar:SetPoint('BOTTOMLEFT', group, 'BOTTOMLEFT', 0, (index - 1) * (D.h + D.gap))
	bar.icon = bar:CreateTexture(nil, 'ARTWORK')
	bar.icon:SetSize(D.icon, D.icon)
	bar.icon:SetPoint('LEFT', bar, 'LEFT', 0, 0)
	bar.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	-- the dark pill: never the Weave, never the bar's colour
	bar.track = bar:CreateTexture(nil, 'BACKGROUND')
	bar.track:SetPoint('TOPLEFT', bar, 'TOPLEFT', D.icon + 1, 0)
	bar.track:SetPoint('BOTTOMRIGHT', bar, 'BOTTOMRIGHT', 0, 0)
	bar.track:SetTexture(Theme.WHITE)
	bar.track:SetVertexColor(CB.PILL[1], CB.PILL[2], CB.PILL[3], CB.PILL[4])
	bar.status = CreateFrame('StatusBar', nil, bar)
	bar.status:EnableMouse(false)
	bar.status:SetPoint('TOPLEFT', bar, 'TOPLEFT', D.icon + 1, 0)
	bar.status:SetPoint('BOTTOMRIGHT', bar, 'BOTTOMRIGHT', 0, 0)
	bar.status:SetStatusBarTexture(Theme.MEDIA .. 'BanzaiBar')
	bar.status:SetMinMaxValues(0, 1)
	bar.status:SetValue(1)
	local text = CreateFrame('Frame', nil, bar)
	text:EnableMouse(false)
	text:SetAllPoints(bar)
	text:SetFrameLevel(bar.status:GetFrameLevel() + 2)
	bar.spell = text:CreateFontString(nil, 'OVERLAY')
	bar.spell:SetPoint('LEFT', bar.status, 'LEFT', 3, 0)
	bar.spell:SetJustifyH('LEFT')
	bar.time = text:CreateFontString(nil, 'OVERLAY')
	bar.time:SetPoint('RIGHT', bar.status, 'RIGHT', -3, 0)
	bar.spell:SetPoint('RIGHT', bar.time, 'LEFT', -3, 0)
	if bar.CreateAnimationGroup then -- a short, quiet fade in
		local fade = bar:CreateAnimationGroup()
		local a = fade and fade.CreateAnimation and fade:CreateAnimation('Alpha')
		if a then
			a:SetFromAlpha(0)
			a:SetToAlpha(1)
			a:SetDuration(0.15)
			bar.fade = fade
		end
	end
	bar:Hide()
	return bar
end

local function Paint(group)
	local def = CB.GROUPS[group.group]
	for _, bar in ipairs(group.bars) do
		local fill = bar.status:GetStatusBarTexture()
		if fill then Theme.Gradient(fill, 'HORIZONTAL', def.from, def.to, 1, 1) end
		Media.SetInfoFont(bar.spell, 9, 'OUTLINE')
		Media.SetInfoFont(bar.time, 9, 'OUTLINE')
	end
	Media.SetInfoFont(group.heading, 9, 'OUTLINE')
end

function CB.Group(kind)
	if groups[kind] then return groups[kind] end
	local D = CB.BAR
	local g = CreateFrame('Frame', 'BanzaiEllesmereCooldowns_' .. kind, Presentation.Root())
	g:SetSize(D.w, CB.MAX * (D.h + D.gap) - D.gap)
	g:SetFrameStrata('MEDIUM')
	g:EnableMouse(false)
	g.banzaiDecoration = true
	g.group = kind
	g.bars = {}
	for i = 1, CB.MAX do g.bars[i] = Bar(g, i) end
	g.heading = g:CreateFontString(nil, 'OVERLAY')
	g.heading:SetPoint('BOTTOMLEFT', g, 'TOPLEFT', 0, 3)
	g.heading:Hide()
	g:Hide()
	groups[kind] = g
	return g
end

-- never over wider action bars (Button size / Spacing)
function CB.Spread(intent, scale)
	local spread = intent.cdSpread
	if intent.actionStyle == 'FRAMEWORK' then return spread end
	local half = (12 * intent.abSize + 11 * intent.abSpacing) / 2
	return math.max(spread, half + CB.BAR.w * (scale or 1) / 2 + 6)
end

-- a group's place (out of combat: Layout): its centre `Distance from the centre` left / right of the centre
-- line, its lowest bar `Height` above the screen bottom, whatever its scale
function CB.Place(g)
	local intent = ns.Intent.Get()
	local scale = intent.cdScale
	g:SetScale(scale)
	g:SetAlpha(intent.cdOpacity)
	g:ClearAllPoints()
	g:SetPoint('BOTTOM', Presentation.Root(), 'BOTTOM', CB.GROUPS[g.group].side * CB.Spread(intent, scale) / scale, intent.cdHeight / scale)
	Paint(g)
end

local function SetDuration(bar, spellID)
	local duration = C_Spell and C_Spell.GetSpellCooldownDuration and select(2, pcall(C_Spell.GetSpellCooldownDuration, spellID))
	local kind = type(duration)
	bar.duration = (kind == 'table' or kind == 'userdata') and duration or nil
	if bar.duration and bar.status.SetTimerDuration and Enum and Enum.StatusBarTimerDirection then
		bar.status:SetTimerDuration(bar.duration, Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate or 0, Enum.StatusBarTimerDirection.RemainingTime)
	else
		bar.status:SetValue(1)
	end
end

-- the remaining seconds, as the game reports them: in combat they can be a value BANZAI may not read, so the
-- font string formats them - never Lua
local function UpdateTime(bar)
	local d = bar.duration
	if d and d.GetRemainingDuration then
		local ok, remaining = pcall(d.GetRemainingDuration, d)
		if ok and (Theme.IsSecret(remaining) or type(remaining) == 'number') then
			bar.time:SetFormattedText('%.0f', remaining)
			return
		end
	end
	bar.time:SetText('')
end
CB.UpdateTime = UpdateTime

function CB.Wanted()
	return Presentation.enabled == true and ns.Intent.Get().cdBars == true
end

function CB.UpdateGroup(kind)
	local g = groups[kind]
	if not g then return 0 end
	g.heading:Hide()
	if CB.preview then return CB.ShowSample(g) end
	local shown = 0
	if CB.Wanted() then
		local limit = Count(kind)
		for _, id in ipairs(CB.Tracked(kind)) do
			if shown >= limit then break end
			if CB.OnCooldown(id) then
				shown = shown + 1
				local bar = g.bars[shown]
				local fresh = not bar:IsShown() or bar.spellID ~= id
				bar.spellID = id
				bar.icon:SetTexture(C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id))
				bar.spell:SetText(C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id) or '')
				SetDuration(bar, id)
				UpdateTime(bar)
				bar:SetAlpha(1)
				bar:Show()
				if fresh and bar.fade then bar.fade:Play() end
			end
		end
	end
	for i = shown + 1, CB.MAX do
		g.bars[i].spellID, g.bars[i].duration = nil, nil
		g.bars[i]:Hide()
	end
	g:SetShown(shown > 0)
	g.count = shown
	return shown
end

-- the preview: labelled SAMPLE bars
function CB.ShowSample(g)
	local samples = CB.SAMPLE[g.group]
	local state = ns.Intent.Get().previewState
	local active = (g.group == 'offensive' and state == 'OFFENSIVE') or (g.group == 'defensive' and state == 'DEFENSIVE')
	local n = 0
	for i, bar in ipairs(g.bars) do
		local s = samples[i]
		if s and i <= Count(g.group) then
			bar.spellID, bar.duration = nil, nil
			bar.icon:SetTexture('Interface\\Icons\\' .. s[2])
			bar.spell:SetText(s[1])
			bar.status:SetValue(s[3])
			bar.time:SetText(s[4])
			bar:SetAlpha((active or i == 1) and 1 or 0.8)
			bar:Show()
			n = n + 1
		else
			bar:Hide()
		end
	end
	g.heading:SetText(Theme.GradientText(CB.GROUPS[g.group].title .. ' COOLDOWNS', CB.GROUPS[g.group].from, CB.GROUPS[g.group].to)
		.. '|cff8c919a  -  ' .. (active and 'ACTIVE  -  ' or '') .. 'SAMPLE DATA|r')
	g.heading:Show()
	g:Show()
	g.count = n
	return n
end

-- the sample bars on or off (never in combat; they go when combat starts)
function CB.SetPreview(on)
	if on and (B.InCombat() or not Presentation.enabled) then return false end
	CB.preview = on and true or nil
	if on then
		for _, kind in ipairs(CB.KINDS) do CB.Place(CB.Group(kind)) end
	end
	CB.Refresh()
	return CB.preview == true
end
function CB.IsPreview() return CB.preview == true end

function CB.Refresh()
	for _, kind in ipairs(CB.KINDS) do CB.UpdateGroup(kind) end
end

function CB.Get(kind) return groups[kind] end

local surface = { id = 'cooldowns', label = 'Cooldown bars (the player\'s own offensive / defensive cooldowns)', flag = 'cdBars' }
function surface.Build()
	for _, kind in ipairs(CB.KINDS) do CB.Group(kind) end
	-- the time texts: four times a second, and only while a bar shows (a ticker: nothing runs per frame)
	local ticker = C_Timer and C_Timer.NewTicker and C_Timer.NewTicker(0.25, function()
		if CB.preview then return end
		for _, g in pairs(groups) do
			if g:IsShown() then
				for _, bar in ipairs(g.bars) do
					if bar:IsShown() then UpdateTime(bar) end
				end
			end
		end
	end) or nil
	local events = CreateFrame('Frame')
	for _, event in ipairs({ 'SPELL_UPDATE_COOLDOWN', 'SPELL_UPDATE_CHARGES', 'SPELLS_CHANGED', 'PLAYER_SPECIALIZATION_CHANGED',
		'PLAYER_TALENT_UPDATE', 'TRAIT_CONFIG_UPDATED', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED' }) do
		pcall(events.RegisterEvent, events, event)
	end
	events:SetScript('OnEvent', function(_, event)
		if event == 'PLAYER_REGEN_DISABLED' and CB.preview then CB.preview = nil end -- the preview never stays in combat
		if CB.scheduled then return end
		CB.scheduled = true
		C_Timer.After(0.05, function()
			CB.scheduled = false
			CB.Refresh()
		end)
	end)
	CB.events, CB.ticker = events, ticker
end
function surface.Layout()
	local shown = 0
	for _, kind in ipairs(CB.KINDS) do
		CB.Place(CB.Group(kind))
		shown = shown + CB.UpdateGroup(kind)
	end
	local tracked = #CB.Tracked('offensive') + #CB.Tracked('defensive')
	return 'SHOWN', tracked .. ' cooldowns tracked, ' .. shown .. ' cooling down'
end
function surface.Hide()
	CB.preview = nil
	for _, g in pairs(groups) do g:Hide() end
end
Presentation.Register(surface)
