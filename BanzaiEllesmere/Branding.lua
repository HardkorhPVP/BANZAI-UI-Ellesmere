--[[
	BANZAI UI - EllesmereUI edition - Branding.lua

	Three small surfaces of BANZAI UI 1.5.3 (Banzai Art: Compat.lua's wordmark, Identity.lua, TargetPlate.lua):

	  logo             BANZAI logo: the small wordmark at the top centre, out of combat; a click opens the BANZAI
	                   settings. It steps aside while BanzaiSland presents the identity there.
	                   Combat logo (BANZAI CLASSIC): in combat the wordmark stands between Player and Target,
	                   larger, the BANZAI tree behind it; back to the top after combat. Both frames are placed
	                   out of combat; combat only shows one and hides the other.
	  identityCircles  Identity circles: a small circle with the BANZAI class art on Focus, on party members and on
	                   Boss frames that are players (a focus that is not a player: its portrait in the BANZAI ring).
	                   Party style (BANZAI SPLIT): a party member's circle stands in the middle of its bar.
	                   EllesmereUI's buttons stay the secure buttons they are; the circles are BANZAI's own frames
	                   on them.
	  targetPlate      Targeted enemy nameplate: on the nameplate EllesmereUI draws for the current target, a class
	                   or reaction gradient over the health fill (anchored to the bar's own fill texture: it follows
	                   the health without reading it) and a thin green -> purple outline.
	                   Enhanced target nameplate (BANZAI SPLIT): the identity circle at the bar's left end.
	                   The plate's name, health number and percentage are EllesmereUI's own nameplate texts.
	                   The treatment is one frame of BANZAI's own, moved to whichever plate is the target's - also
	                   in combat (it is not a protected frame and stands on EllesmereUI's unprotected plate).

	Nothing of EllesmereUI's or the game's is moved, sized, hidden, hooked or written to.
]]
local _, ns = ...
local B, E, Theme, Presentation, Mapping = ns.B, ns.Ellesmere, ns.Theme, ns.Presentation, ns.Mapping

local Branding = {}
ns.Branding = Branding

---------------------------------------------------------------------------
-- BANZAI logo / Combat logo
---------------------------------------------------------------------------
Branding.LOGO = { height = 24, top = -10, pad = 6, glow = 0.35 } -- the wordmark texture is 512 x 128
Branding.COMBAT = { scale = 1.75, tree = 132, lift = 26 }
local WORDMARK = Theme.MEDIA .. 'BanzaiWordmark'

-- BanzaiSland presents the top-centre identity itself (its own wordmark opens these settings)
function Branding.Hosted()
	local api = _G.BanzaiSlandAPI
	if type(api) == 'table' and type(api.HostsBanzaiLauncher) == 'function' then
		local ok, hosted = pcall(api.HostsBanzaiLauncher)
		return ok and hosted == true
	end
	-- a BanzaiSland that cannot say: the island stands at the top centre, so BANZAI's wordmark steps aside
	return ns.Island.Loaded()
end

function Branding.LogoClick(mouse)
	if mouse and mouse ~= 'LeftButton' then return false end
	if B.InCombat() then
		B.Print('The BANZAI settings do not open in combat.')
		return false
	end
	return ns.Commands.OpenSettings('HOME')
end

local function LogoHover(button, on)
	local logo = Branding.logo
	if logo and logo.glow then logo.glow:SetShown(on and true or false) end
	local tip = _G.GameTooltip
	if not tip then return end
	if on then
		tip:SetOwner(button, 'ANCHOR_BOTTOM')
		tip:SetText('Open BANZAI Settings')
		tip:AddLine('Left-click: BANZAI > HOME', 0.62, 1.00, 0.12)
		tip:Show()
	else
		tip:Hide()
	end
end

local logoSurface = { id = 'logo', label = 'BANZAI logo (top centre; in combat between Player and Target)' }
function logoSurface.Build(ctx)
	local L, C = Branding.LOGO, Branding.COMBAT
	local frame = CreateFrame('Frame', 'BanzaiEllesmereLogo', ctx.root)
	frame:SetFrameStrata('BACKGROUND')
	frame:SetSize(L.height * 4, L.height)
	frame:EnableMouse(false)
	frame.banzaiDecoration = true
	frame.texture = frame:CreateTexture(nil, 'ARTWORK')
	frame.texture:SetAllPoints()
	frame.texture:SetTexture(WORDMARK)
	frame.glow = frame:CreateTexture(nil, 'ARTWORK', nil, 1) -- hover: the same letters once more, added, faint
	frame.glow:SetAllPoints()
	frame.glow:SetTexture(WORDMARK)
	if frame.glow.SetBlendMode then frame.glow:SetBlendMode('ADD') end
	frame.glow:SetAlpha(L.glow)
	frame.glow:Hide()
	-- BANZAI's own control: the click area a little larger than the letters
	local button = CreateFrame('Button', 'BanzaiEllesmereLogoButton', frame)
	button:SetPoint('TOPLEFT', frame, 'TOPLEFT', -L.pad, L.pad)
	button:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', L.pad, -L.pad)
	button:RegisterForClicks('LeftButtonUp')
	button:SetScript('OnClick', function(_, mouse) Branding.LogoClick(mouse) end)
	button:SetScript('OnEnter', function(b) LogoHover(b, true) end)
	button:SetScript('OnLeave', function(b) LogoHover(b, false) end)
	button.banzaiOwned = true
	frame.button = button
	frame:Hide()
	Branding.logo = frame

	local w, h = L.height * 4 * C.scale, L.height * C.scale
	local combat = CreateFrame('Frame', 'BanzaiEllesmereCombatLogo', ctx.root)
	combat:SetFrameStrata('BACKGROUND')
	combat:SetSize(math.max(w, C.tree), C.tree)
	combat:EnableMouse(false)
	combat.banzaiDecoration = true
	combat.tree = combat:CreateTexture(nil, 'ARTWORK', nil, 0)
	combat.tree:SetTexture(Theme.MEDIA .. 'BanzaiBonsai')
	combat.tree:SetSize(C.tree, C.tree)
	combat.tree:SetPoint('CENTER', combat, 'CENTER', 0, 0)
	combat.wordmark = combat:CreateTexture(nil, 'ARTWORK', nil, 3) -- above the tree: the letters are never covered
	combat.wordmark:SetTexture(WORDMARK)
	combat.wordmark:SetSize(w, h)
	combat.wordmark:SetPoint('CENTER', combat, 'CENTER', 0, -C.lift)
	combat:Hide()
	Branding.combatLogo = combat

	local events = CreateFrame('Frame')
	pcall(events.RegisterEvent, events, 'PLAYER_REGEN_DISABLED')
	pcall(events.RegisterEvent, events, 'PLAYER_REGEN_ENABLED')
	events:SetScript('OnEvent', function(_, event)
		Branding.inCombat = (event == 'PLAYER_REGEN_DISABLED')
		Branding.UpdateLogo()
	end)
	Branding.logoEvents = events
end

-- which of the two shows now (nothing is placed here: this also runs when combat starts)
function Branding.UpdateLogo()
	local logo, combat = Branding.logo, Branding.combatLogo
	if not logo then return end
	local intent = ns.Intent.Get()
	local on = Presentation.enabled == true
	-- the combat wordmark stands between side-by-side frames: BANZAI SPLIT keeps the small one at the top
	local inCombat = on and intent.combatLogo and Branding.inCombat == true and intent.frameStyle == 'CLASSIC'
	logo:SetShown(on and intent.logo and not inCombat and not Branding.Hosted())
	combat:SetShown(inCombat and true or false)
end

function logoSurface.Layout(ctx)
	local L, C = Branding.LOGO, Branding.COMBAT
	Branding.logo:ClearAllPoints()
	Branding.logo:SetPoint('TOP', ctx.root, 'TOP', 0, L.top)
	-- the letters centred between the Player and Target health bars (the BANZAI CLASSIC geometry in use)
	local player, target = Mapping.ClassicUnit('player', ctx.intent), Mapping.ClassicUnit('target', ctx.intent)
	local x = (player.cx + target.cx) / 2
	local y = player.bottom + (player.power or 0) + player.health / 2
	Branding.combatLogo:ClearAllPoints()
	Branding.combatLogo:SetPoint('CENTER', ctx.root, 'BOTTOM', x, y + C.lift)
	Branding.inCombat = B.InCombat()
	Branding.UpdateLogo()
	if not (ctx.intent.logo or ctx.intent.combatLogo) then return 'OFF', 'switched off' end
	if Branding.Hosted() and ctx.intent.logo then return 'SHOWN', 'BanzaiSland presents the wordmark' end
	return 'SHOWN', (ctx.intent.logo and 'wordmark' or 'no wordmark') .. (ctx.intent.combatLogo and ', combat logo in BANZAI CLASSIC' or '')
end
function logoSurface.Hide()
	if Branding.logo then Branding.logo:Hide() end
	if Branding.combatLogo then Branding.combatLogo:Hide() end
end
Presentation.Register(logoSurface)

---------------------------------------------------------------------------
-- The unit frame border: BANZAI's own gradient where EllesmereUI has none
---------------------------------------------------------------------------
-- EllesmereUI 9.9.6 draws a one-colour border on its unit frames; later builds have a gradient border of their
-- own (E.NativeBorderGradient). With the native one BANZAI draws nothing here. Without it BANZAI lays the same
-- border - the border style's two colours, left to right, as many screen pixels thick as EllesmereUI's own
-- border - over the edge of Player, Target and Focus: four strips on a mouse-disabled frame of BANZAI's own.
Branding.BORDER_UNITS = { 'player', 'target', 'focus' }
local borderOf = {} -- [EllesmereUI's unit frame] = BANZAI's border holder on it

function Branding.Borders() return borderOf end

local borderSurface = { id = 'unitBorder', label = 'Unit frame border (BANZAI\'s gradient where EllesmereUI has none)', flag = 'unitFrames' }
function borderSurface.Build() end
function borderSurface.Layout(ctx)
	local style = Theme.BORDERS[ctx.intent.panelBorder] or Theme.BORDERS[Theme.BORDER_DEFAULT]
	if E.NativeBorderGradient() or style.class then
		borderSurface.Hide()
		return 'SHOWN', E.NativeBorderGradient() and 'EllesmereUI\'s own gradient border' or 'class-coloured border (EllesmereUI\'s own)'
	end
	local from, to = style.from, style.to
	if Theme.Reversed() then from, to = to, from end
	from, to = Theme.Intense(from), Theme.Intense(to)
	local n = 0
	for _, unit in ipairs(Branding.BORDER_UNITS) do
		local frame = E.UnitFrame(unit)
		if frame then
			local holder = borderOf[frame]
			if not holder then
				holder = CreateFrame('Frame', nil, frame)
				holder:SetAllPoints(frame)
				holder:EnableMouse(false)
				holder.banzaiDecoration = true
				holder.edges = {}
				for i = 1, 4 do
					local t = holder:CreateTexture(nil, 'OVERLAY')
					t:SetTexture(Theme.WHITE)
					holder.edges[i] = t
				end
				borderOf[frame] = holder
			end
			holder:SetFrameLevel(((frame.GetFrameLevel and frame:GetFrameLevel()) or 1) + 25)
			-- EllesmereUI's border is "border size" screen pixels thick (1 by default); the Border scale applies
			local size = E.Read('uf', { unit, 'borderSize' })
			if type(size) ~= 'number' then size = 1 end
			local px = math.max(1, math.floor(size * (ctx.intent.borderScale or 1) + 0.5))
			local thick = px / Theme.PixelScale(holder)
			holder.px = px
			local top, bottom, left, right = holder.edges[1], holder.edges[2], holder.edges[3], holder.edges[4]
			top:ClearAllPoints() top:SetPoint('TOPLEFT', holder, 'TOPLEFT', 0, 0) top:SetPoint('TOPRIGHT', holder, 'TOPRIGHT', 0, 0) top:SetHeight(thick)
			bottom:ClearAllPoints() bottom:SetPoint('BOTTOMLEFT', holder, 'BOTTOMLEFT', 0, 0) bottom:SetPoint('BOTTOMRIGHT', holder, 'BOTTOMRIGHT', 0, 0) bottom:SetHeight(thick)
			left:ClearAllPoints() left:SetPoint('TOPLEFT', holder, 'TOPLEFT', 0, 0) left:SetPoint('BOTTOMLEFT', holder, 'BOTTOMLEFT', 0, 0) left:SetWidth(thick)
			right:ClearAllPoints() right:SetPoint('TOPRIGHT', holder, 'TOPRIGHT', 0, 0) right:SetPoint('BOTTOMRIGHT', holder, 'BOTTOMRIGHT', 0, 0) right:SetWidth(thick)
			Theme.Gradient(top, 'HORIZONTAL', from, to, 1, 1)
			Theme.Gradient(bottom, 'HORIZONTAL', from, to, 1, 1)
			Theme.Gradient(left, 'HORIZONTAL', from, from, 1, 1)
			Theme.Gradient(right, 'HORIZONTAL', to, to, 1, 1)
			holder:Show()
			n = n + 1
		end
	end
	if n == 0 then return 'WAITING', 'no unit frame yet' end
	return 'SHOWN', 'BANZAI\'s own gradient border on ' .. n .. ' frames (this EllesmereUI has none)'
end
function borderSurface.Hide()
	for _, holder in pairs(borderOf) do holder:Hide() end
end
Presentation.Register(borderSurface)

---------------------------------------------------------------------------
-- Identity circles (and the BANZAI SPLIT party style)
---------------------------------------------------------------------------
Branding.CIRCLE = { size = 27, gap = 4, party = 32 } -- BANZAI UI 1.5.3: Identity.SIZE / GAP, Split.PARTY.circle
Branding.PARTY_UNITS = { 'player', 'party1', 'party2', 'party3', 'party4' }
Branding.BOSS_UNITS = { 'boss1', 'boss2', 'boss3', 'boss4', 'boss5' }
local circleOf = {} -- [EllesmereUI's frame] = BANZAI's circle holder on it

local function IsPlayerUnit(unit)
	if not UnitIsPlayer then return false end
	local ok, isPlayer = pcall(UnitIsPlayer, unit)
	return ok and not Theme.IsSecret(isPlayer) and isPlayer == true
end

local function Circle(frame)
	local holder = circleOf[frame]
	if not holder then
		holder = CreateFrame('Frame', nil, frame)
		holder:EnableMouse(false)
		holder.banzaiDecoration = true
		holder:SetFrameLevel(((frame.GetFrameLevel and frame:GetFrameLevel()) or 1) + 30)
		holder.art = ns.UnitArt.NewIdentity(holder)
		holder.art:SetAllPoints(holder)
		circleOf[frame] = holder
	end
	return holder
end

-- kind: 'focus' | 'boss' | 'party'; anchor: the frame's health bar where EllesmereUI names one, else the frame
local function PlaceCircle(frame, anchor, unit, kind, centred)
	local C = Branding.CIRCLE
	local holder = Circle(frame)
	holder.unit, holder.what, holder.on = unit, kind, frame
	Presentation.Scale(holder, frame)
	local size = centred and C.party or C.size
	holder:SetSize(size, size)
	ns.UnitArt.SizeIdentity(holder.art, size, ns.UnitArt.HUB)
	holder:ClearAllPoints()
	if centred then
		holder:SetPoint('CENTER', anchor, 'CENTER', 0, 0)
	else
		holder:SetPoint('RIGHT', anchor, 'LEFT', -C.gap, 0)
	end
	holder.centred = centred and true or false
	return holder
end

-- what a circle shows for its unit now (art only: this also runs when a focus or a roster changes in combat)
local function PaintCircle(holder)
	local unit = holder.unit
	-- a party button's unit is the secure header's to give, also in combat: the button says whose it is now
	if holder.what == 'party' and holder.on and holder.on.GetAttribute then
		local now = holder.on:GetAttribute('unit')
		if type(now) == 'string' and not Theme.IsSecret(now) then unit = now end
	end
	if holder.what == 'boss' and not IsPlayerUnit(unit) then
		holder:Hide() -- a boss that is not a player keeps EllesmereUI's frame as it is
		return false
	end
	holder:Show()
	ns.UnitArt.ShowIdentity(holder.art, holder, unit)
	return true
end

function Branding.UpdateCircles()
	for _, holder in pairs(circleOf) do
		if holder.active then PaintCircle(holder) end
	end
end
function Branding.Circles() return circleOf end

-- 1.1.0-dev7 A CROWD. The game sends UNIT_PORTRAIT_UPDATE for every unit that comes into view - in a city, all the
-- time - and every one of them painted every circle again. A circle stands for the Focus, a party member or a Boss
-- frame: only their portraits (and the Player's, whom a party frame can show) are followed. A unit the client does
-- not name plainly is followed as before.
function Branding.CircleUnit(unit)
	if type(unit) ~= 'string' or Theme.IsSecret(unit) then return true end
	return unit == 'focus' or unit == 'player' or string.find(unit, '^party%d') ~= nil or string.find(unit, '^boss%d') ~= nil
end

local circleSurface = { id = 'identityCircles', label = 'Identity circles (Focus, party, player Boss frames)', flag = 'identityCircles' }
function circleSurface.Build()
	local events = CreateFrame('Frame')
	for _, event in ipairs({ 'PLAYER_FOCUS_CHANGED', 'GROUP_ROSTER_UPDATE', 'INSTANCE_ENCOUNTER_ENGAGE_UNIT', 'UNIT_PORTRAIT_UPDATE' }) do pcall(events.RegisterEvent, events, event) end
	events:SetScript('OnEvent', function(_, event, unit)
		if not Presentation.enabled then return end
		if event == 'UNIT_PORTRAIT_UPDATE' and not Branding.CircleUnit(unit) then return end
		Branding.UpdateCircles()
		-- a new member has a button BANZAI has not stood a circle on yet: out of combat
		-- (one frame later: EllesmereUI's header gives the button its unit in its own handling of the same event)
		if event == 'GROUP_ROSTER_UPDATE' and C_Timer and C_Timer.After then C_Timer.After(0, function() Presentation.Relayout('identityCircles') end) end
	end)
	Branding.circleEvents = events
end
function circleSurface.Layout(ctx)
	for _, holder in pairs(circleOf) do holder.active = false end
	local n = 0
	local frame, health = E.UnitFrame('focus')
	if frame then
		PlaceCircle(frame, health or frame, 'focus', 'focus', false).active = true
		n = n + 1
	end
	for _, unit in ipairs(Branding.BOSS_UNITS) do
		frame, health = E.UnitFrame(unit)
		if frame then
			PlaceCircle(frame, health or frame, unit, 'boss', false).active = true
			n = n + 1
		end
	end
	-- Party style: in BANZAI SPLIT the circle stands in the middle of the member's bar
	local centred = ctx.intent.frameStyle ~= 'CLASSIC' and ctx.intent.splitParty
	local party = 0
	local raid = IsInRaid and IsInRaid() -- (a raid's compact frames carry no circles, as in the ElvUI edition)
	if ctx.intent.groupFrames and not (raid == true) then
		for _, unit in ipairs(Branding.PARTY_UNITS) do
			frame = E.GroupFrame(unit)
			if frame and not (circleOf[frame] and circleOf[frame].active) then
				PlaceCircle(frame, frame, unit, 'party', centred).active = true
				party = party + 1
			end
		end
	end
	for _, holder in pairs(circleOf) do
		if holder.active then PaintCircle(holder) else holder:Hide() end
	end
	if n + party == 0 then return 'WAITING', 'no Focus, party or Boss frame yet' end
	return 'SHOWN', n .. ' unit frames, ' .. party .. ' party members' .. (centred and ' (BANZAI SPLIT party style)' or '')
end
function circleSurface.Hide()
	for _, holder in pairs(circleOf) do
		holder.active = false
		holder:Hide()
	end
end
Presentation.Register(circleSurface)

---------------------------------------------------------------------------
-- Targeted enemy nameplate
---------------------------------------------------------------------------
Branding.PLATE = { px = 2, alpha = 0.92, hub = 1.7 }
Branding.REACTION = { hostile = { 0.94, 0.16, 0.14 }, neutral = { 1.00, 0.72, 0.12 } }

-- the colour of the target's bar: its class (an enemy player the game names), else its reaction; nil for a
-- friendly target or one the game says nothing plain about
function Branding.PlateColor()
	if UnitCanAttack then
		local ok, can = pcall(UnitCanAttack, 'player', 'target')
		if not ok or Theme.IsSecret(can) or not can then return nil end
	end
	if IsPlayerUnit('target') and UnitClass then
		local _, token = UnitClass('target')
		if type(token) == 'string' and not Theme.IsSecret(token) then return Theme.ClassColor(token) end
	end
	local reaction = UnitReaction and select(2, pcall(UnitReaction, 'target', 'player')) or nil
	if type(reaction) ~= 'number' or Theme.IsSecret(reaction) then return Branding.REACTION.hostile end
	if reaction >= 5 then return nil end
	return (reaction == 4) and Branding.REACTION.neutral or Branding.REACTION.hostile
end

-- 1.1.0-dev7 A CROWD. Nameplates come and go every frame while one rides through a city, and every such frame looked
-- the target's plate up and laid the treatment out again - with no target at all, too. Now a plate event is followed
-- only when it can change anything: the target changed; or it is about the TARGET's own unit; never while there is no
-- target and no treatment stands. What the client does not say plainly is followed as before.
function Branding.PlateEventMatters(event, unit)
	if event == 'PLAYER_TARGET_CHANGED' then return true end
	local f = Branding.plate
	local standing = (f and f.on) and true or false
	if not standing and UnitExists then
		local ok, exists = pcall(UnitExists, 'target')
		if ok and not Theme.IsSecret(exists) and not exists then return false end
	end
	if type(unit) == 'string' and not Theme.IsSecret(unit) and unit ~= 'target' and UnitIsUnit then
		local ok, same = pcall(UnitIsUnit, unit, 'target')
		if ok and not Theme.IsSecret(same) and same == false then return false end
	end
	return true
end

local plateSurface = { id = 'targetPlate', label = 'Targeted enemy nameplate (gradient, outline, identity circle)' }
function plateSurface.Build(ctx)
	local f = CreateFrame('Frame', 'BanzaiEllesmereTargetPlate', ctx.root)
	f:EnableMouse(false)
	f.banzaiDecoration = true
	f.tintFill = f:CreateTexture(nil, 'ARTWORK')
	f.tintFill:SetTexture(Theme.MEDIA .. 'BanzaiBar')
	f.edges = {}
	for i = 1, 4 do
		local t = f:CreateTexture(nil, 'OVERLAY')
		t:SetTexture(Theme.WHITE)
		f.edges[i] = t
	end
	f.hub = ns.UnitArt.NewIdentity(f)
	f.hub:Hide()
	f:Hide()
	Branding.plate = f
	local events = CreateFrame('Frame')
	for _, event in ipairs({ 'PLAYER_TARGET_CHANGED', 'NAME_PLATE_UNIT_ADDED', 'NAME_PLATE_UNIT_REMOVED', 'UNIT_FACTION' }) do pcall(events.RegisterEvent, events, event) end
	events:SetScript('OnEvent', function(_, event, unit)
		if not Presentation.enabled then return end
		if not Branding.PlateEventMatters(event, unit) then return end
		-- EllesmereUI gives a plate its unit in its own handler of the same event: one frame later it has
		if Branding.plateScheduled then return end
		Branding.plateScheduled = true
		C_Timer.After(0, function()
			Branding.plateScheduled = false
			Branding.UpdatePlate()
		end)
	end)
	Branding.plateEvents = events
end

-- The treatment on the target's plate, or put away. Returns true when it shows.
function Branding.UpdatePlate()
	local f = Branding.plate
	if not f then return false end
	local intent = ns.Intent.Get()
	local plate, health = nil, nil
	-- the two switches are each other's equals: the treatment, and (BANZAI SPLIT) the circle
	local treated = intent.targetPlate
	local enhanced = intent.splitTargetPlate and intent.frameStyle ~= 'CLASSIC'
	if Presentation.enabled and (treated or enhanced) then plate, health = E.Nameplate('target') end
	local color = plate and Branding.PlateColor() or nil
	if not (plate and health and color) then
		f:Hide()
		f.on = nil
		return false
	end
	local P = Branding.PLATE
	if f.on ~= health then
		f:SetParent(plate)
		f:ClearAllPoints()
		f:SetAllPoints(health)
		f:SetFrameLevel(((health.GetFrameLevel and health:GetFrameLevel()) or 1) + 1)
		f.on = health
	end
	-- the gradient on the bar's own fill texture: it is exactly as long as the health
	local fill = health.GetStatusBarTexture and health:GetStatusBarTexture() or nil
	f.tintFill:ClearAllPoints()
	if type(fill) == 'table' then f.tintFill:SetAllPoints(fill) end
	f.tintFill:SetShown(treated and type(fill) == 'table') -- (no fill texture: no guess at the health)
	for i = 1, 4 do f.edges[i]:SetShown(treated) end
	Theme.Gradient(f.tintFill, 'HORIZONTAL', { color[1] * 0.72, color[2] * 0.72, color[3] * 0.72 }, Theme.Mix(color, { 1, 1, 1 }, 0.22), P.alpha, P.alpha)
	-- the outline: whole screen pixels, green -> purple
	local thick = P.px / Theme.PixelScale(f)
	local top, bottom, left, right = f.edges[1], f.edges[2], f.edges[3], f.edges[4]
	top:ClearAllPoints() top:SetPoint('BOTTOMLEFT', f, 'TOPLEFT', -thick, 0) top:SetPoint('BOTTOMRIGHT', f, 'TOPRIGHT', thick, 0) top:SetHeight(thick)
	bottom:ClearAllPoints() bottom:SetPoint('TOPLEFT', f, 'BOTTOMLEFT', -thick, 0) bottom:SetPoint('TOPRIGHT', f, 'BOTTOMRIGHT', thick, 0) bottom:SetHeight(thick)
	left:ClearAllPoints() left:SetPoint('TOPRIGHT', f, 'TOPLEFT', 0, 0) left:SetPoint('BOTTOMRIGHT', f, 'BOTTOMLEFT', 0, 0) left:SetWidth(thick)
	right:ClearAllPoints() right:SetPoint('TOPLEFT', f, 'TOPRIGHT', 0, 0) right:SetPoint('BOTTOMLEFT', f, 'BOTTOMRIGHT', 0, 0) right:SetWidth(thick)
	Theme.Gradient(top, 'HORIZONTAL', Theme.FrameColor(0), Theme.FrameColor(1), 1, 1)
	Theme.Gradient(bottom, 'HORIZONTAL', Theme.FrameColor(0), Theme.FrameColor(1), 1, 1)
	Theme.Gradient(left, 'HORIZONTAL', Theme.FrameColor(0), Theme.FrameColor(0), 1, 1)
	Theme.Gradient(right, 'HORIZONTAL', Theme.FrameColor(1), Theme.FrameColor(1), 1, 1)
	-- Enhanced target nameplate (BANZAI SPLIT): the identity circle at the bar's left end
	local h = health.GetHeight and health:GetHeight() or nil
	if enhanced and type(h) == 'number' and not Theme.IsSecret(h) and h > 0 then
		ns.UnitArt.SizeIdentity(f.hub, h * P.hub, ns.UnitArt.HUB)
		f.hub:ClearAllPoints()
		f.hub:SetPoint('CENTER', f, 'LEFT', 0, 0)
		f.hub:Show()
		ns.UnitArt.ShowIdentity(f.hub, f, 'target')
	else
		f.hub:Hide()
	end
	f.enhanced = enhanced and true or false
	f:Show()
	return true
end

function plateSurface.Layout(ctx)
	if not (ctx.intent.targetPlate or ctx.intent.splitTargetPlate) then
		Branding.UpdatePlate()
		return 'OFF', 'switched off'
	end
	if not (_G.C_NamePlate and type(_G.EllesmereNameplates_NS) == 'table') then
		Branding.UpdatePlate()
		return 'WAITING', 'EllesmereUI Nameplates is not loaded'
	end
	local shown = Branding.UpdatePlate()
	return 'SHOWN', shown and 'on the target\'s nameplate' or 'no enemy target with a nameplate'
end
function plateSurface.Hide()
	if Branding.plate then
		Branding.plate:Hide()
		Branding.plate.on = nil
	end
end
Presentation.Register(plateSurface)
