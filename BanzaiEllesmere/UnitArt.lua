--[[
	BANZAI UI - EllesmereUI edition - UnitArt.lua

	The surfaces that stand on EllesmereUI's unit frames, cast bars and action bars. EllesmereUI's frames stay
	the secure unit and action frames they are (Mapping.lua gives them BANZAI's sizes and places through their
	own settings); these surfaces add what makes them BANZAI's:

	  unitFrames   BANZAI Weave on every unit frame's health and resource bar (Weave.lua), and on Player and
	               Target the BANZAI SPLIT composition (BANZAI UI 1.5.3, Split.lua): the identity hub between
	               the two bars - the BANZAI class emblem with its own bamboo ring (a target that is not a
	               player: its portrait in the BANZAI ring) - the name under the health bar from its outer end
	               in the display font and the BANZAI gradient, the specialisation under the resource bar to
	               its outer end. The hub is the bars' size, not larger: it joins them, it does not lead.
	  castBars     the slim bamboo chassis around the player cast bar and around a target's / focus's cast bar
	               (the Player's stalk 4.5, the Target's 3.75), BANZAI Weave on the player cast bar's fill.
	  actionBars   the BANZAI border on the buttons of the two main bars: square, the row running lime -> purple.

	Every frame here is a mouse-disabled child of the frame it decorates (or of the unit frame), one frame
	level or more above it, at the design scale. Nothing of EllesmereUI's is moved, sized, hidden, hooked or
	written to; a unit name the client keeps to itself goes from the game straight into a font string, unread.
]]
local _, ns = ...
local B, E, Theme, Media, Chassis, Weave, Presentation, Mapping = ns.B, ns.Ellesmere, ns.Theme, ns.Media, ns.Chassis, ns.Weave, ns.Presentation, ns.Mapping

local UnitArt = {}
ns.UnitArt = UnitArt

UnitArt.WEAVE_UNITS = { 'player', 'target', 'focus', 'pet', 'targettarget', 'focustarget', 'boss1', 'boss2', 'boss3', 'boss4', 'boss5' }
-- the dressed frames and their geometry: Mapping.SPLIT (the hub's diameter, its centre from the bars' inner ends)
UnitArt.DRESSED = { 'player', 'target' }
-- the class emblem fills the hub (its own bamboo ring is the hub's ring); a portrait sits inside the BANZAI ring
UnitArt.HUB = { art = 0.98, disc = 1.0, portrait = 0.80, ring = 1.0 }
UnitArt.LINE_GAP = 2 -- the name / spec lines this far under the bars
-- BANZAI CLASSIC (BANZAI UI 1.5.3: the 105-unit identity anchor and the 140 x 135 bundle part of Player / Target):
-- the emblem's edge 0.75 from the frame's outer end and 11 lower, the bundle centred 5 past the inner end and
-- 3 higher, the name 12 in from the outer end. Both are drawn at the "Classic identity art size" (the intent's
-- classicArtScale) of those numbers, about their own anchor points.
UnitArt.CLASSIC = {
	player = { outer = 'LEFT', inner = 'RIGHT', emblem = 105, emblemX = 0.75, emblemY = -11, bundleX = 5.01, bundleY = 3, nameX = 12 },
	target = { outer = 'RIGHT', inner = 'LEFT', emblem = 105, emblemX = 0.75, emblemY = -11, bundleX = 5.01, bundleY = 3, nameX = 12 },
}
UnitArt.CLASSIC_NAME = { size = 12, spec = 10, gap = 5, line = 14, plate = 36, plateAlpha = 0.6 }
UnitArt.CLASSIC_PARTS = { disc = 0.86, portrait = 0.74, ring = 0.86 }
UnitArt.CLASS_FILES = {
	DEATHKNIGHT = 'deathknight', DEMONHUNTER = 'demonhunter', DRUID = 'druid', EVOKER = 'evoker', HUNTER = 'hunter', MAGE = 'mage',
	MONK = 'monk', PALADIN = 'paladin', PRIEST = 'priest', ROGUE = 'rogue', SHAMAN = 'shaman', WARLOCK = 'warlock', WARRIOR = 'warrior',
}

local art = {}       -- [unit] = BANZAI's art holder on that unit frame, of the layout in use
local artOf = {}     -- [unit frame] = { SPLIT = holder, CLASSIC = holder } (a rebuilt frame gets new ones)

-- the unit frame layout in use: 'CLASSIC' or 'SPLIT'
function UnitArt.Style()
	return (ns.Intent.Get().frameStyle == 'CLASSIC') and 'CLASSIC' or 'SPLIT'
end

function UnitArt.ClassArt(token)
	local file = type(token) == 'string' and not Theme.IsSecret(token) and UnitArt.CLASS_FILES[token] or nil
	return file and (Theme.MEDIA .. 'BanzaiIdentity\\' .. file) or nil
end

-- the class of a unit when it is a player and the client says so plainly
local function PlayerClassOf(unit)
	if not (UnitIsPlayer and UnitClass) then return nil end
	local ok, isPlayer = pcall(UnitIsPlayer, unit)
	if not ok or Theme.IsSecret(isPlayer) or not isPlayer then return nil end
	local _, token = UnitClass(unit)
	if type(token) ~= 'string' or Theme.IsSecret(token) then return nil end
	return token
end

-- the round identity: the class emblem, or (a unit that is not a player) its portrait cut round in the BANZAI ring
local function Identity(parent)
	local id = CreateFrame('Frame', nil, parent)
	id:EnableMouse(false)
	id.class = id:CreateTexture(nil, 'ARTWORK', nil, 1)
	id.class:SetPoint('CENTER')
	id.disc = id:CreateTexture(nil, 'BACKGROUND')
	id.disc:SetPoint('CENTER')
	id.disc:SetTexture(Theme.MEDIA .. 'BanzaiIdentityMask')
	id.disc:SetVertexColor(0.02, 0.05, 0.035, 0.92)
	id.portrait = id:CreateTexture(nil, 'ARTWORK', nil, 0)
	id.portrait:SetPoint('CENTER')
	if id.CreateMaskTexture and id.portrait.AddMaskTexture then
		local mask = id:CreateMaskTexture()
		mask:SetTexture(Theme.MEDIA .. 'BanzaiIdentityMask', 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
		mask:SetAllPoints(id.portrait)
		id.portrait:AddMaskTexture(mask)
		id.mask = mask
	end
	id.ring = id:CreateTexture(nil, 'ARTWORK', nil, 2)
	id.ring:SetPoint('CENTER')
	id.ring:SetTexture(Theme.MEDIA .. 'BanzaiIdentityRing')
	return id
end

UnitArt.NewIdentity = Identity
local function SizeIdentity(id, size, parts)
	id:SetSize(size, size)
	id.class:SetSize(size * parts.art, size * parts.art)
	id.disc:SetSize(size * parts.disc, size * parts.disc)
	id.portrait:SetSize(size * parts.portrait, size * parts.portrait)
	id.ring:SetSize(size * parts.ring, size * parts.ring)
end

UnitArt.SizeIdentity = SizeIdentity
-- what the identity shows for the unit now
local function ShowIdentity(id, holder, unit)
	local token = (unit == 'player') and Theme.PlayerClass() or PlayerClassOf(unit)
	local file = UnitArt.ClassArt(token)
	holder.classToken = token
	if file then
		id.class:SetTexture(file)
		id.class:Show()
		id.portrait:Hide()
		id.disc:Hide()
		id.ring:Hide()
	else
		id.class:Hide()
		id.disc:Show()
		id.portrait:Show()
		id.ring:Show()
		if SetPortraitTexture then pcall(SetPortraitTexture, id.portrait, unit) end
		Theme.Gradient(id.ring, 'VERTICAL', Theme.COLORS.violet, Theme.COLORS.lime, 1, 1)
	end
end

UnitArt.ShowIdentity = ShowIdentity
-- a class emblem alone (a sample, the AFK screen): true when BANZAI has art for that class
function UnitArt.PaintClass(id, token)
	local file = UnitArt.ClassArt(token)
	id.portrait:Hide()
	id.disc:Hide()
	id.ring:Hide()
	if file then
		id.class:SetTexture(file)
		id.class:Show()
	else
		id.class:Hide()
	end
	return file ~= nil
end

local function NewHolder(unit, frame, style)
	local holder = CreateFrame('Frame', nil, frame)
	holder:SetSize(1, 1)
	holder:SetPoint('CENTER', frame, 'CENTER', 0, 0)
	holder:EnableMouse(false)
	holder.banzaiDecoration = true
	holder.unit, holder.style = unit, style
	holder:SetFrameLevel(((frame.GetFrameLevel and frame:GetFrameLevel()) or 1) + 30)
	return holder
end

local function BuildSplit(unit, frame)
	local holder = NewHolder(unit, frame, 'SPLIT')
	holder.frame = frame
	holder.hub = Identity(holder)
	holder.nameText = holder:CreateFontString(nil, 'OVERLAY')
	holder.nameText:SetJustifyH((unit == 'target') and 'RIGHT' or 'LEFT')
	holder.nameText:SetWordWrap(false)
	holder.second = holder:CreateFontString(nil, 'OVERLAY')
	holder.second:SetJustifyH('RIGHT')
	holder.second:SetWordWrap(false)
	return holder
end

-- The split art at the geometry in use (Mapping.SplitDef: the chosen scales): the identity hub with its centre
-- `inner` past the health bar's inner (right) end, on the bar's middle line; the name under the health bar from
-- its outer end; the spec under the resource bar to its outer end (the Target's name stands under its resource
-- bar instead: EllesmereUI hangs a target's debuffs under the health bar).
local function LaySplit(holder, intent)
	local unit, frame = holder.unit, holder.frame
	local def = Mapping.SplitDef(unit, intent)
	holder.def = def
	holder.hub:ClearAllPoints()
	holder.hub:SetPoint('CENTER', frame, 'RIGHT', def.inner, 0)
	SizeIdentity(holder.hub, def.hub, UnitArt.HUB)
	holder.nameText:ClearAllPoints()
	if unit == 'target' then
		holder.nameText:SetPoint('TOPRIGHT', frame, 'BOTTOMRIGHT', 2 * def.inner + def.bar, -UnitArt.LINE_GAP)
	else
		holder.nameText:SetPoint('TOPLEFT', frame, 'BOTTOMLEFT', 0, -UnitArt.LINE_GAP)
	end
	holder.nameText:SetWidth(def.bar)
	-- the resource bar's outer end: the hub's centre, `inner` and the bar's length right of it
	holder.second:ClearAllPoints()
	holder.second:SetPoint('TOPRIGHT', frame, 'BOTTOMRIGHT', 2 * def.inner + def.bar, -UnitArt.LINE_GAP)
	holder.second:SetWidth(def.bar)
end

local function BuildClassic(unit, frame)
	local def = UnitArt.CLASSIC[unit]
	local holder = NewHolder(unit, frame, 'CLASSIC')
	holder.def = def
	holder.frame = frame
	-- the identity art at the outer end, the tied bamboo bundle at the inner end (both placed in LayClassic)
	holder.hub = Identity(holder)
	holder.bundle = Chassis.Bundle(holder, def.inner == 'LEFT')
	holder.bundle:SetFrameStrata('MEDIUM')
	-- the name line under the bar, on a dark plate that fades toward the inner end
	local sign = (def.outer == 'LEFT') and -1 or 1
	local N = UnitArt.CLASSIC_NAME
	local plate = holder:CreateTexture(nil, 'BACKGROUND')
	plate:SetTexture(Theme.WHITE)
	plate:SetPoint('TOPLEFT', frame, 'BOTTOMLEFT', 0, 0)
	plate:SetPoint('TOPRIGHT', frame, 'BOTTOMRIGHT', 0, 0)
	plate:SetHeight(N.plate)
	local g = Theme.TITLE_BACKING
	if def.outer == 'LEFT' then Theme.Gradient(plate, 'HORIZONTAL', g, g, N.plateAlpha, 0) else Theme.Gradient(plate, 'HORIZONTAL', g, g, 0, N.plateAlpha) end
	holder.plate = plate
	holder.nameText = holder:CreateFontString(nil, 'OVERLAY')
	holder.nameText:SetPoint('TOP' .. def.outer, frame, 'BOTTOM' .. def.outer, -sign * def.nameX, -N.gap)
	holder.nameText:SetJustifyH(def.outer)
	holder.nameText:SetWordWrap(false)
	holder.second = holder:CreateFontString(nil, 'OVERLAY')
	holder.second:SetPoint('TOP' .. def.outer, frame, 'BOTTOM' .. def.outer, -sign * def.nameX, -N.gap - N.line)
	holder.second:SetJustifyH(def.outer)
	holder.second:SetWordWrap(false)
	return holder
end

-- the Classic identity art and bundle at the chosen size, about their anchor points on the frame's ends
local function LayClassic(holder, scale)
	local def, frame = holder.def, holder.frame
	local sign = (def.outer == 'LEFT') and -1 or 1
	local P = UnitArt.CLASSIC_PARTS
	holder.hub:ClearAllPoints()
	holder.hub:SetPoint((def.outer == 'LEFT') and 'RIGHT' or 'LEFT', frame, def.outer, sign * def.emblemX, def.emblemY * scale)
	SizeIdentity(holder.hub, def.emblem * scale, { art = 1, disc = P.disc, portrait = P.portrait, ring = P.ring })
	-- a scaled frame's anchor offsets are in its own units
	holder.bundle:SetScale(scale)
	holder.bundle:ClearAllPoints()
	holder.bundle:SetPoint('CENTER', frame, def.inner, -sign * def.bundleX / scale, def.bundleY)
	holder.artScale = scale
end

-- the player's specialisation ("AFFLICTION"); nil when the client does not say
function UnitArt.PlayerSpec()
	local index = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization and C_SpecializationInfo.GetSpecialization()) or (GetSpecialization and GetSpecialization()) or nil
	if type(index) ~= 'number' or Theme.IsSecret(index) then return nil end
	local info = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo) or GetSpecializationInfo
	if not info then return nil end
	local ok, _, name = pcall(info, index)
	if ok and type(name) == 'string' and not Theme.IsSecret(name) and name ~= '' then return string.upper(name) end
	return nil
end

-- the player's specialisation and class in one line ("AFFLICTION WARLOCK"); nil when the client does not say
function UnitArt.PlayerLine()
	local className = UnitClass and select(1, UnitClass('player')) or nil
	if type(className) ~= 'string' or Theme.IsSecret(className) then className = nil end
	local spec = UnitArt.PlayerSpec()
	if not (className or spec) then return nil end
	return string.upper((spec and (spec .. ' ') or '') .. (className or ''))
end

-- the texts and the identity art of one dressed unit, for the unit it shows now
function UnitArt.Update(unit)
	local holder = art[unit]
	if not holder then return end
	local intent = ns.Intent.Get()
	if holder.style ~= 'CLASSIC' then LaySplit(holder, intent) end
	local def = holder.def
	local name = UnitName and UnitName(unit) or nil
	local readable = type(name) == 'string' and not Theme.IsSecret(name)
	holder.nameText:SetTextColor(Theme.INK[1], Theme.INK[2], Theme.INK[3], 1)
	holder.nameText:SetShadowOffset(1, -1)
	holder.second:SetShadowOffset(1, -1)
	local show = intent.classArt and true or false
	if holder.style == 'CLASSIC' then
		local N = UnitArt.CLASSIC_NAME
		Media.SetInfoFont(holder.nameText, N.size, 'OUTLINE')
		Media.SetInfoFont(holder.second, N.spec, 'OUTLINE')
		-- the name: from the game straight into the font string (it may be a value BANZAI cannot read)
		if unit == 'player' and readable then
			holder.nameText:SetText(Theme.RampText(name, Theme.NAME_STOPS))
		else
			holder.nameText:SetText(name)
		end
		local second = (unit == 'player' and intent.specNames) and UnitArt.PlayerLine() or nil
		holder.second:SetText(second and Theme.GradientText(second, Theme.COLORS.lime, Theme.COLORS.emerald) or '')
		LayClassic(holder, intent.classicArtScale or 1)
		holder.bundle:SetShown(intent.bambooArt and true or false) -- Bamboo bundles: their own switch
	else
		local upper = readable and string.upper(name) or nil
		Media.SetDisplayFont(holder.nameText, def.name, intent.displayFace, intent.displayScale, 'OUTLINE', upper)
		Media.SetDisplayFont(holder.second, def.name, intent.displayFace, intent.displayScale, 'OUTLINE')
		-- the name in the BANZAI gradient, in capitals - when the client lets BANZAI read it; a name it keeps to
		-- itself goes into the font string as it is
		if readable then
			holder.nameText:SetText(Theme.RampText(upper, Theme.NAME_STOPS))
		else
			holder.nameText:SetText(name)
		end
		-- the spec in the class colour family (the player only: the game does not tell another unit's reliably)
		local spec = (unit == 'player' and intent.specNames) and UnitArt.PlayerSpec() or nil
		if spec then
			local class = Theme.PlayerClassColor()
			holder.second:SetText(Theme.GradientText(spec, Theme.Mix(class, { 1, 1, 1 }, 0.35), class))
		else
			holder.second:SetText('')
		end
	end
	-- the identity
	holder.hub:SetShown(show)
	if show then ShowIdentity(holder.hub, holder, unit) end
end

function UnitArt.Art(unit) return art[unit] end
function UnitArt.ArtOf(frame) return artOf[frame] end

local unitSurface = { id = 'unitFrames', label = 'Unit frames (Weave, Player / Target in BANZAI SPLIT or BANZAI CLASSIC)', flag = 'unitFrames' }
function unitSurface.Build()
	local events = CreateFrame('Frame')
	for _, event in ipairs({ 'PLAYER_TARGET_CHANGED', 'PLAYER_SPECIALIZATION_CHANGED', 'UNIT_NAME_UPDATE', 'UNIT_PORTRAIT_UPDATE' }) do pcall(events.RegisterEvent, events, event) end
	events:SetScript('OnEvent', function(_, event, unit)
		if not Presentation.enabled then return end
		if event == 'PLAYER_TARGET_CHANGED' then
			UnitArt.Update('target')
		elseif event == 'PLAYER_SPECIALIZATION_CHANGED' then
			UnitArt.Update('player')
		elseif not Theme.IsSecret(unit) and (unit == 'player' or unit == 'target') then
			UnitArt.Update(unit)
		end
	end)
	unitSurface.events = events
end
function unitSurface.Layout()
	local found, bars = 0, 0
	for _, unit in ipairs(UnitArt.WEAVE_UNITS) do
		local frame, health, power = E.UnitFrame(unit)
		if frame then
			found = found + 1
			if health and Weave.Attach(health, nil, unit .. ':health') then bars = bars + 1 end
			if power and Weave.Attach(power, nil, unit .. ':power') then bars = bars + 1 end
		end
	end
	local style = UnitArt.Style()
	for _, unit in ipairs(UnitArt.DRESSED) do
		local frame = E.UnitFrame(unit)
		if frame then
			local set = artOf[frame]
			if not set then
				set = {}
				artOf[frame] = set
			end
			-- one layout's art at a time: the other layout's holder on this frame is put away
			for other, holder in pairs(set) do
				if other ~= style then holder:Hide() end
			end
			local holder = set[style]
			if not holder then
				holder = (style == 'CLASSIC') and BuildClassic(unit, frame) or BuildSplit(unit, frame)
				set[style] = holder
			end
			art[unit] = holder
			Presentation.Scale(holder, frame)
			holder:Show()
			UnitArt.Update(unit)
		else
			art[unit] = nil
		end
	end
	if found == 0 then return 'WAITING', 'EllesmereUI has built no unit frame yet' end
	return 'SHOWN', found .. ' unit frames, ' .. bars .. ' bars, ' .. ((style == 'CLASSIC') and 'BANZAI CLASSIC' or 'BANZAI SPLIT')
end
function unitSurface.Hide()
	for _, set in pairs(artOf) do
		for _, holder in pairs(set) do holder:Hide() end
	end
end
Presentation.Register(unitSurface)

---------------------------------------------------------------------------
-- Cast bars: the slim bamboo chassis
---------------------------------------------------------------------------
UnitArt.CAST = { stalk = 4.5, gutter = 0, classicGutter = 1 }
local castOf = {} -- [cast bar holder frame] = BANZAI's chassis around it

-- the bamboo of a unit's cast bar: BANZAI SPLIT's own stalk for that unit (the Player's 4.5, the Target's 3.75)
function UnitArt.CastStalk(id)
	local def = Mapping.SPLIT[id]
	return def and def.castStalk or UnitArt.CAST.stalk
end

-- the frames that hold a cast bar BANZAI frames: the player's (Resource Bars) and the Target's (Unit Frames).
-- A focus's cast bar hangs directly under the small Focus frame: a chassis there would cover its resource bar.
function UnitArt.CastHolders()
	local list = {}
	local player = E.Frame(E.FRAMES.castBar)
	if player then list[#list + 1] = { id = 'player', frame = player, status = E.Frame(E.FRAMES.castStatus) } end
	for _, unit in ipairs({ 'target' }) do
		local _, _, _, castbar = E.UnitFrame(unit)
		local holder = castbar and castbar.GetParent and castbar:GetParent() or nil
		if type(holder) == 'table' and not (holder.IsForbidden and holder:IsForbidden()) then list[#list + 1] = { id = unit, frame = holder } end
	end
	return list
end

local castSurface = { id = 'castBars', label = 'Cast bars (bamboo chassis)', flag = 'castBars' }
function castSurface.Build() end
function castSurface.Layout(ctx)
	local C = UnitArt.CAST
	local n = 0
	for _, item in ipairs(UnitArt.CastHolders()) do
		local chassis = castOf[item.frame]
		if not chassis then
			-- a child of the cast bar's own holder: it shows and hides with the cast
			chassis = Chassis.New(item.frame, 'cast', { bare = true, stalk = UnitArt.CastStalk(item.id), strata = 'MEDIUM' })
			chassis.castId = item.id
			castOf[item.frame] = chassis
		end
		Presentation.Scale(chassis, item.frame)
		-- the interior starts 1.1 stalks inside the outline (Split.CAST_BAR): EllesmereUI's bar is the interior
		-- (BANZAI CLASSIC: the bamboo hugs the bar, one unit of air)
		local inset = (UnitArt.Style() == 'CLASSIC') and (Chassis.Inset(chassis) + C.classicGutter) or (Mapping.CAST_INNER * Chassis.Diameter(chassis) + C.gutter)
		Presentation.Follow(chassis, item.frame, { left = inset, right = inset, top = inset, bottom = inset }, function(self, w, h) Chassis.Resize(self, w, h) end)
		Chassis.Paint(chassis, ctx.border, ctx.material)
		chassis:Show()
		if item.status then Weave.Attach(item.status, nil, 'cast:' .. item.id) end
		n = n + 1
	end
	if n == 0 then return 'WAITING', 'no cast bar frame yet' end
	return 'SHOWN', n .. ' cast bars'
end
function castSurface.Hide()
	for _, chassis in pairs(castOf) do chassis:Hide() end
end
function UnitArt.CastChassis() return castOf end
Presentation.Register(castSurface)

---------------------------------------------------------------------------
-- Action bars: the BANZAI border on EllesmereUI's own secure buttons
---------------------------------------------------------------------------
-- px: the border's thickness in SCREEN pixels (0.3.0: 2; 0.4.0: 3), whatever the UI scale: whole pixels, so it is
-- crisp at every scale and never a fraction that shimmers. The buttons and their spacing are EllesmereUI's.
UnitArt.ACTION = { bars = { 'MainBar', 'Bar2' }, buttons = 12, px = 3, alpha = 0.95, span = 0.4, reach = 0.6 }
local actionOf = {} -- [bar frame] = BANZAI's border holder on it

-- the colours of button `index` of `count`: the row runs through the BANZAI ramp, lime -> purple
function UnitArt.ActionColors(index, count)
	local A = UnitArt.ACTION
	local t = (count > 1) and (index - 1) / (count - 1) * A.reach or 0
	return Theme.FrameColor(t), Theme.FrameColor(t + A.span)
end

local actionSurface = { id = 'actionBars', label = 'Action bars (BANZAI button border)', flag = 'actionBars' }
function actionSurface.Build() end
function actionSurface.Layout()
	local A = UnitArt.ACTION
	local n = 0
	-- Button style: the BANZAI border belongs to the BANZAI squares; circles and the framework's own buttons carry none
	if ns.Intent.Get().actionStyle ~= 'SQUARE' then
		actionSurface.Hide()
		return 'SHOWN', 'no BANZAI border (button style: ' .. tostring(ns.Intent.Get().actionStyle) .. ')'
	end
	for _, key in ipairs(A.bars) do
		local bar = E.Frame(E.BARS[key].frame)
		if bar then
			local holder = actionOf[bar]
			if not holder then
				holder = CreateFrame('Frame', nil, bar)
				holder:SetAllPoints(bar)
				holder:EnableMouse(false)
				holder.banzaiDecoration = true
				holder:SetFrameLevel(((bar.GetFrameLevel and bar:GetFrameLevel()) or 1) + 20)
				holder.borders = {}
				actionOf[bar] = holder
			end
			local thick = A.px / Theme.PixelScale(holder)
			local alpha = A.alpha * (ns.Intent.Get().ringIntensity or 1) -- Border intensity
			for i = 1, A.buttons do
				local button = E.ActionButton(key, i)
				local set = holder.borders[i]
				if button and not set then
					set = {}
					for e = 1, 4 do
						local t = holder:CreateTexture(nil, 'OVERLAY')
						t:SetTexture(Theme.WHITE)
						set[e] = t
					end
					holder.borders[i] = set
				end
				if button and set then
					local from, to = UnitArt.ActionColors(i, A.buttons)
					local top, bottom, left, right = set[1], set[2], set[3], set[4]
					top:ClearAllPoints() top:SetPoint('TOPLEFT', button, 'TOPLEFT', 0, 0) top:SetPoint('TOPRIGHT', button, 'TOPRIGHT', 0, 0) top:SetHeight(thick)
					bottom:ClearAllPoints() bottom:SetPoint('BOTTOMLEFT', button, 'BOTTOMLEFT', 0, 0) bottom:SetPoint('BOTTOMRIGHT', button, 'BOTTOMRIGHT', 0, 0) bottom:SetHeight(thick)
					left:ClearAllPoints() left:SetPoint('TOPLEFT', button, 'TOPLEFT', 0, 0) left:SetPoint('BOTTOMLEFT', button, 'BOTTOMLEFT', 0, 0) left:SetWidth(thick)
					right:ClearAllPoints() right:SetPoint('TOPRIGHT', button, 'TOPRIGHT', 0, 0) right:SetPoint('BOTTOMRIGHT', button, 'BOTTOMRIGHT', 0, 0) right:SetWidth(thick)
					Theme.Gradient(top, 'HORIZONTAL', from, to, alpha, alpha)
					Theme.Gradient(bottom, 'HORIZONTAL', from, to, alpha, alpha)
					Theme.Gradient(left, 'HORIZONTAL', from, from, alpha, alpha)
					Theme.Gradient(right, 'HORIZONTAL', to, to, alpha, alpha)
					for e = 1, 4 do set[e]:Show() end
					n = n + 1
				elseif set then
					for e = 1, 4 do set[e]:Hide() end
				end
			end
			holder:Show()
		end
	end
	if n == 0 then return 'WAITING', 'no action bar frame yet' end
	return 'SHOWN', n .. ' buttons'
end
function actionSurface.Hide()
	for _, holder in pairs(actionOf) do holder:Hide() end
end
function UnitArt.ActionHolders() return actionOf end
Presentation.Register(actionSurface)
