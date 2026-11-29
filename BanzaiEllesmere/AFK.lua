--[[
	BANZAI UI - EllesmereUI edition - AFK.lua

	The BANZAI AFK screen (BANZAI UI 1.5.3, Banzai Art AFK.lua; the same screen, the same choices). When the game
	flags the character AFK - out of combat, not in a pet battle, no cinematic - the HUD is hidden (UIParent, the
	way the game's own Alt+Z does it) and a screen of BANZAI's own shows:

	  background   dark translucent green-black glass, a soft green light from the left, a purple one from the right
	  centre       the character itself (a PlayerModel of 'player'), turning slowly; without the model the BANZAI
	               class art
	  bottom band  the class art, name, class / spec, level and zone on the left; BANZAI, UI BY HARDKORH and the
	               version in the middle; the BANZAI tree on the right; a thin green -> purple edge on top

	It ends - the HUD back exactly as it was (shown again only if this screen hid it) - on any key or click, when
	the AFK flag clears, and at once on combat (before the lockdown starts), a loading screen, a queue pop, a ready
	check, an invite, a summon, a duel, a trade, a pet battle or a cinematic. If anything else shows the HUD, the
	screen goes. A key press while still AFK: the screen comes back after a minute if the character is still AFK.

	This is a screen only. It reads the game's AFK flag (UnitIsAFK, PLAYER_FLAGS_CHANGED) and never changes it:
	nothing here moves the character, presses a key or keeps a session alive.

	UIParent is the one frame of the game this file shows and hides - its whole purpose, as on every AFK screen;
	never in combat, and only shown again when this screen was the one that hid it.
]]
local _, ns = ...
local B, Theme, Media = ns.B, ns.Theme, ns.Media

local AFK = {}
ns.AFK = AFK

AFK.MODEL = { w = 620, h = 760, y = 40, camera = 1.12 } -- the model frame, centred (BANZAI units)
AFK.BAND = 150
AFK.CIRCLE = 84      -- the class art in the band
AFK.BIG_CIRCLE = 230 -- in the model's place when the model is off
AFK.SPEC_SIZE = 18
AFK.RECHECK = 60     -- seconds: back after a key press if still AFK
AFK.STRATA = 'FULLSCREEN_DIALOG'
AFK.EXIT_EVENTS = { 'PLAYER_REGEN_DISABLED', 'LOADING_SCREEN_ENABLED', 'PLAYER_LEAVING_WORLD', 'LFG_PROPOSAL_SHOW', 'UPDATE_BATTLEFIELD_STATUS',
	'READY_CHECK', 'LFG_ROLE_CHECK_SHOW', 'PVP_ROLE_CHECK_UPDATED', 'RESURRECT_REQUEST', 'PARTY_INVITE_REQUEST', 'CONFIRM_SUMMON', 'DUEL_REQUESTED',
	'TRADE_SHOW', 'PET_BATTLE_OPENING_START', 'CINEMATIC_START', 'PLAY_MOVIE' }
-- keys that never end it on their own (alt-tab back into the game, modifiers)
AFK.IGNORED_KEYS = { LALT = true, RALT = true, LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LMETA = true, RMETA = true }

local state = { shown = false, preview = false, hidUI = false, facing = 0, token = 0 }
AFK.state = state

local function Safe(value)
	if Theme.IsSecret(value) then return nil end
	return value
end

local function Call(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a, b, c, d = pcall(fn, ...)
	if not ok then return nil end
	return Safe(a), Safe(b), Safe(c), Safe(d)
end

-- BANZAI is applied and its profile is the one in use
local function Active()
	return ns.Presentation.Wanted() and true or false
end

local function Text(parent, size)
	local fs = parent:CreateFontString(nil, 'OVERLAY')
	Media.SetInfoFont(fs, size, 'OUTLINE')
	fs:SetShadowOffset(1, -1)
	return fs
end

local function Solid(parent, layer, sublevel)
	local t = parent:CreateTexture(nil, layer or 'BACKGROUND', nil, sublevel)
	t:SetTexture(Theme.WHITE)
	return t
end

local function ClassCircle(parent, size)
	local id = ns.UnitArt.NewIdentity(parent)
	ns.UnitArt.SizeIdentity(id, size, ns.UnitArt.HUB)
	return id
end

-- The screen (built once, on first use)
function AFK.Build()
	if AFK.frame then return AFK.frame end
	local f = CreateFrame('Frame', 'BanzaiEllesmereAFKScreen') -- no parent: it stays up while the HUD (UIParent) is hidden
	f:SetFrameStrata(AFK.STRATA)
	f:SetAllPoints(UIParent)
	f:SetScale(Theme.DESIGN_SCALE) -- BANZAI's numbers, whatever scale EllesmereUI gives the HUD
	f:EnableMouse(true)
	f.banzaiOwned = true
	f:Hide()

	f.glass = Solid(f, 'BACKGROUND', -8)
	f.glass:SetAllPoints()
	f.left = Solid(f, 'BACKGROUND', -6)
	f.left:SetPoint('TOPLEFT')
	f.left:SetPoint('BOTTOMRIGHT', f, 'BOTTOM', 0, 0)
	f.right = Solid(f, 'BACKGROUND', -6)
	f.right:SetPoint('TOPRIGHT')
	f.right:SetPoint('BOTTOMLEFT', f, 'BOTTOM', 0, 0)

	local model = CreateFrame('PlayerModel', nil, f)
	model:SetSize(AFK.MODEL.w, AFK.MODEL.h)
	model:SetPoint('CENTER', f, 'CENTER', 0, AFK.MODEL.y)
	f.model = model
	f.bigArt = ClassCircle(f, AFK.BIG_CIRCLE)
	f.bigArt:SetPoint('CENTER', f, 'CENTER', 0, AFK.MODEL.y)

	local band = CreateFrame('Frame', nil, f)
	band:SetPoint('BOTTOMLEFT')
	band:SetPoint('BOTTOMRIGHT')
	band:SetHeight(AFK.BAND)
	band.glass = Solid(band, 'BACKGROUND', -4)
	band.glass:SetAllPoints()
	band.edges = {}
	for i = 1, 8 do
		local e = Solid(band, 'BORDER')
		e:SetHeight(2)
		band.edges[i] = e
	end
	f.band = band

	f.art = ClassCircle(band, AFK.CIRCLE)
	f.art:SetPoint('LEFT', band, 'LEFT', 56, 0)
	f.who = Text(band, 26)
	f.who:SetPoint('BOTTOMLEFT', band, 'LEFT', 56 + AFK.CIRCLE + 18, 8)
	f.spec = Text(band, 15)
	f.spec:SetPoint('TOPLEFT', f.who, 'BOTTOMLEFT', 0, -6)
	f.where = Text(band, 13)
	f.where:SetPoint('TOPLEFT', f.spec, 'BOTTOMLEFT', 0, -5)

	f.logo = band:CreateTexture(nil, 'ARTWORK')
	f.logo:SetTexture(Theme.MEDIA .. 'BanzaiLogo')
	f.logo:SetSize(320, 80)
	f.logo:SetPoint('CENTER', band, 'CENTER', 0, 16)
	f.brand = Text(band, 12)
	f.brand:SetPoint('TOP', f.logo, 'BOTTOM', 0, -2)
	f.version = Text(band, 10)
	f.version:SetPoint('TOP', f.brand, 'BOTTOM', 0, -4)

	f.tree = band:CreateTexture(nil, 'ARTWORK')
	f.tree:SetTexture(Theme.MEDIA .. 'BanzaiBonsai')
	f.tree:SetSize(124, 124)
	f.tree:SetPoint('RIGHT', band, 'RIGHT', -56, 8)

	f.caption = Text(f, 13)
	f.caption:SetPoint('TOP', f, 'TOP', 0, -28)

	f:SetScript('OnUpdate', function(_, elapsed) AFK.OnUpdate(elapsed) end)
	f:SetScript('OnKeyDown', function(_, key) AFK.OnKey(key) end)
	f:SetScript('OnMouseDown', function() AFK.Close('click') end)
	AFK.frame = f
	return f
end

-- texts, art and colours for this character and the choices in use
function AFK.Fill(preview)
	local f = AFK.Build()
	local intent = ns.Intent.Get()
	local brand, alpha = intent.afkBrand, intent.afkOpacity
	Theme.Glass(f.glass, alpha)
	local green, purple = Theme.COLORS.emerald, Theme.COLORS.purple
	Theme.Gradient(f.left, 'HORIZONTAL', green, green, 0.16 * brand, 0)
	Theme.Gradient(f.right, 'HORIZONTAL', purple, purple, 0, 0.16 * brand)
	Theme.Glass(f.band.glass, math.min(1, alpha + 0.1))
	local strips = #f.band.edges
	local width = f:GetWidth()
	if type(width) ~= 'number' or width < 1 then width = 1920 end
	for i, e in ipairs(f.band.edges) do
		e:ClearAllPoints()
		e:SetPoint('TOPLEFT', f.band, 'TOPLEFT', (i - 1) * width / strips, 0)
		e:SetWidth(width / strips + 0.5)
		Theme.Gradient(e, 'HORIZONTAL', Theme.ColorAt(Theme.STOPS.h, (i - 1) / strips), Theme.ColorAt(Theme.STOPS.h, i / strips), 0.9 * brand, 0.9 * brand)
	end

	local name = Call(UnitName, 'player')
	local className, token = Call(UnitClass, 'player')
	local specName = ns.UnitArt.PlayerSpec()
	local level = Call(UnitLevel, 'player')
	local zone = Call(GetZoneText)
	local classColor = Theme.ClassColor(token)

	Media.SetDisplayFont(f.who, 26, intent.displayFace, intent.displayScale, 'OUTLINE', name)
	Media.SetDisplayFont(f.spec, AFK.SPEC_SIZE, intent.displayFace, intent.displayScale, 'OUTLINE', (className or '') .. (specName or ''))
	f.who:SetText(name or '')
	f.who:SetTextColor(classColor[1], classColor[2], classColor[3])
	f.who:SetShown(intent.afkName)
	local spec = {}
	if className then spec[#spec + 1] = '|cff' .. Theme.Hex(classColor) .. string.upper(className) .. '|r' end
	if specName then spec[#spec + 1] = Theme.GradientText(specName, Theme.COLORS.lime, Theme.COLORS.emerald) end
	f.spec:SetText(table.concat(spec, '|cff8c919a  -  |r'))
	f.spec:SetShown(intent.afkSpec)
	local where = {}
	if intent.afkLevel and level then where[#where + 1] = 'LEVEL ' .. level end
	if intent.afkZone and zone and zone ~= '' then where[#where + 1] = string.upper(zone) end
	f.where:SetText('|cff9aa0aa' .. table.concat(where, '   ') .. '|r')
	f.where:SetShown(#where > 0)

	f.brand:SetText(Theme.GradientText('UI BY HARDKORH', Theme.COLORS.lime, Theme.COLORS.violet))
	f.version:SetText('|cff8c919aBANZAI ' .. tostring(B.VERSION) .. '  -  EllesmereUI edition|r')
	f.logo:SetAlpha(brand)
	f.tree:SetAlpha(0.9 * brand)
	f.brand:SetAlpha(math.max(0.6, brand))

	ns.UnitArt.PaintClass(f.art, token)
	local useModel = intent.afkModel
	f.model:SetShown(useModel)
	f.bigArt:SetShown(not useModel)
	if not useModel then ns.UnitArt.PaintClass(f.bigArt, token) end
	if preview then
		f.caption:SetText(Theme.GradientText('PREVIEW', Theme.COLORS.lime, Theme.COLORS.violet) .. '|cff9aa0aa  -  AFK SCREEN  -  ANY KEY OR CLICK CLOSES IT|r')
	else
		f.caption:SetText('|cff9aa0aa' .. string.upper(type(_G.AFK) == 'string' and _G.AFK or 'AFK') .. '|r')
	end
	return f
end

-- the model: the player as they look now, facing the camera, then turning
function AFK.StartModel()
	local m = AFK.frame and AFK.frame.model
	if not (m and m:IsShown()) then return end
	pcall(m.SetUnit, m, 'player')
	if m.SetPortraitZoom then pcall(m.SetPortraitZoom, m, 0) end
	if m.SetCamDistanceScale then pcall(m.SetCamDistanceScale, m, AFK.MODEL.camera) end
	if m.SetPosition then pcall(m.SetPosition, m, 0, 0, 0) end
	state.facing = 0
	if m.SetFacing then pcall(m.SetFacing, m, 0) end
end

function AFK.OnUpdate(elapsed)
	if not state.shown then return end
	-- the HUD came back from somewhere else (Escape, Alt+Z): this screen goes
	if state.hidUI and UIParent:IsShown() then
		state.hidUI = false
		return AFK.Close('ui shown')
	end
	local intent = ns.Intent.Get()
	local m = AFK.frame.model
	if intent.afkRotate and m:IsShown() and m.SetFacing then
		state.facing = (state.facing + (elapsed or 0) * 2 * math.pi / intent.afkTurn) % (2 * math.pi)
		m:SetFacing(state.facing)
	end
end

function AFK.OnKey(key)
	if AFK.IGNORED_KEYS[key] then return end
	if key == 'PRINTSCREEN' then
		if _G.Screenshot then pcall(_G.Screenshot) end
		return
	end
	AFK.Close('key')
end

-- can the screen show now?
function AFK.Allowed()
	if B.InCombat() then return false end
	if C_PetBattles and C_PetBattles.IsInBattle and Call(C_PetBattles.IsInBattle) then return false end
	local cinematic, movie = _G.CinematicFrame, _G.MovieFrame
	if (cinematic and cinematic.IsShown and cinematic:IsShown()) or (movie and movie.IsShown and movie:IsShown()) then return false end
	return true
end

function AFK.Open(preview)
	if state.shown or not AFK.Allowed() then return false end
	local f = AFK.Fill(preview)
	state.shown, state.preview = true, preview and true or false
	f:Show()
	f:EnableKeyboard(true)
	if UIParent:IsShown() then
		UIParent:Hide()
		state.hidUI = true
	end
	AFK.StartModel()
	return true
end

-- the HUD back exactly as it was: shown again only if this screen hid it
function AFK.Close(reason)
	if not state.shown then return false end
	state.shown, state.preview = false, false
	local f = AFK.frame
	if f then
		f:EnableKeyboard(false)
		f:Hide()
		if f.model and f.model.ClearModel then pcall(f.model.ClearModel, f.model) end
	end
	if state.hidUI then
		state.hidUI = false
		if not UIParent:IsShown() then UIParent:Show() end
	end
	AFK.lastReason = reason
	-- a key or a click while still AFK: back after a minute if still AFK
	if reason == 'key' or reason == 'click' then
		state.token = state.token + 1
		local token = state.token
		if C_Timer and C_Timer.After then C_Timer.After(AFK.RECHECK, function() if token == state.token then AFK.Check() end end) end
	end
	return true
end

function AFK.Preview()
	if B.InCombat() then
		B.Print('The AFK screen preview is not available in combat.')
		return false
	end
	return AFK.Open(true)
end

function AFK.IsShown() return state.shown end

-- the game's AFK flag decides (the BANZAI AFK screen on, BANZAI applied)
function AFK.Check()
	if state.preview then return false end
	local afk = Call(UnitIsAFK, 'player') == true
	if afk and ns.Intent.Get().afk and Active() then return AFK.Open(false) end
	if not afk then return AFK.Close('back') end
	return false
end

-- switched off in the settings, or BANZAI restored: a screen that is up goes; a preview follows the choices
function AFK.Refresh()
	if not state.shown then return end
	if state.preview then
		AFK.Fill(true)
	elseif not (ns.Intent.Get().afk and Active()) then
		AFK.Close('off')
	else
		AFK.Fill(false)
	end
end

local EXIT = {}
for _, event in ipairs(AFK.EXIT_EVENTS) do EXIT[event] = true end

function AFK.OnEvent(event, arg1)
	if event == 'PLAYER_FLAGS_CHANGED' then
		if arg1 == 'player' then state.token = state.token + 1 AFK.Check() end
	elseif event == 'PLAYER_REGEN_ENABLED' then
		AFK.Check() -- went AFK during combat: the screen shows now
	elseif event == 'UPDATE_BATTLEFIELD_STATUS' then
		local status = arg1 and GetBattlefieldStatus and Call(GetBattlefieldStatus, arg1)
		if status == 'confirm' then AFK.Close(event) end
	elseif EXIT[event] then
		AFK.Close(event)
	end
end

local events = CreateFrame('Frame')
pcall(events.RegisterEvent, events, 'PLAYER_FLAGS_CHANGED')
pcall(events.RegisterEvent, events, 'PLAYER_REGEN_ENABLED')
for _, event in ipairs(AFK.EXIT_EVENTS) do pcall(events.RegisterEvent, events, event) end
events:SetScript('OnEvent', function(_, event, arg1) AFK.OnEvent(event, arg1) end)
AFK.events = events
