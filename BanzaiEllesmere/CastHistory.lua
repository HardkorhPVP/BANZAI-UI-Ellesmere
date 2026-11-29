--[[
	BANZAI UI - EllesmereUI edition - CastHistory.lua

	BANZAI Cast History (BANZAI UI 1.5.3, Banzai Art CastHistory.lua): the player's own recent casts, newest
	on top, under the player cast bar and above the action bars - a heading with a thin gradient line on each
	side, then one row per cast: its icon, its name, three dots while it is being cast, red and greyed when
	it failed or was interrupted. Older rows fade.

	It is information only. It listens to the game's own spell-cast events of the PLAYER and reads a spell's
	name and icon from the client; it casts nothing, intercepts nothing, and has no part in what the player
	presses. Nothing here knows EllesmereUI.

	12.x: an event's values can arrive hidden. A hidden value is never compared or read: a completed cast with
	a hidden spell is listed with the name and icon the client resolves itself, anything else is skipped.
]]
local _, ns = ...
local Theme, Media, Presentation = ns.Theme, ns.Media, ns.Presentation

local CastHistory = {}
ns.CastHistory = CastHistory

CastHistory.MAX = 8          -- kept
CastHistory.SHOWN = 4        -- shown
CastHistory.SHOWN_MAX = 6
CastHistory.TOP = 250        -- top edge above the screen bottom
CastHistory.ROW = 21
CastHistory.HEADER = 14
CastHistory.WIDTH = 200
CastHistory.LINE = 72
CastHistory.OPACITY = 0.9
CastHistory.FADE = { 1, 0.78, 0.6, 0.45, 0.35, 0.28, 0.22, 0.18 }
CastHistory.EVENTS = { 'UNIT_SPELLCAST_START', 'UNIT_SPELLCAST_CHANNEL_START', 'UNIT_SPELLCAST_SUCCEEDED', 'UNIT_SPELLCAST_INTERRUPTED',
	'UNIT_SPELLCAST_FAILED', 'UNIT_SPELLCAST_STOP', 'UNIT_SPELLCAST_CHANNEL_STOP' }

local entries = {} -- newest first: { id, name, icon, state, guid, hidden }

local function Safe(value)
	if value == nil or Theme.IsSecret(value) then return nil end
	return value
end

local function SpellData(spellID)
	spellID = Safe(spellID)
	if type(spellID) ~= 'number' then return nil end
	local name, icon
	if C_Spell and C_Spell.GetSpellInfo then
		local info = C_Spell.GetSpellInfo(spellID)
		if type(info) == 'table' then name, icon = Safe(info.name), Safe(info.iconID) end
	end
	if not name and C_Spell and C_Spell.GetSpellName then name = Safe(C_Spell.GetSpellName(spellID)) end
	if not icon and C_Spell and C_Spell.GetSpellTexture then icon = Safe(C_Spell.GetSpellTexture(spellID)) end
	if type(name) ~= 'string' or name == '' or not icon then return nil end
	return spellID, name, icon
end

local function Find(guid)
	guid = Safe(guid)
	if not guid then return nil end
	for _, e in ipairs(entries) do
		if not e.hidden and e.guid == guid then return e end
	end
end

local function Add(entry)
	table.insert(entries, 1, entry)
	while #entries > CastHistory.MAX do table.remove(entries) end
	CastHistory.Update()
	return entry
end

function CastHistory.Push(spellID, guid, state)
	local id, name, icon = SpellData(spellID)
	if not id then return nil end
	local existing = Find(guid)
	if existing then
		existing.state = state
		CastHistory.Update()
		return existing
	end
	return Add({ id = id, name = name, icon = icon, state = state, guid = Safe(guid) })
end

-- a completed cast whose spell ID is hidden: name and icon resolved by the client and handed on unread
function CastHistory.PushHidden(spellID)
	if not (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellTexture) then return nil end
	local ok, entry = pcall(function()
		local name, icon = C_Spell.GetSpellName(spellID), C_Spell.GetSpellTexture(spellID)
		if name == nil or icon == nil then return nil end
		return { name = name, icon = icon, state = 'done', hidden = true }
	end)
	if ok and entry then return Add(entry) end
	return nil
end

function CastHistory.Mark(guid, state)
	local e = Find(guid)
	if e then
		e.state = state
		CastHistory.Update()
	end
end

function CastHistory.Entries() return entries end
function CastHistory.Clear() for i = #entries, 1, -1 do entries[i] = nil end end

function CastHistory.OnEvent(event, unit, guid, spellID)
	-- the events are registered for the player only; the unit itself can arrive hidden
	if not Theme.IsSecret(unit) and unit ~= 'player' then return end
	if not Presentation.enabled then return end
	if Theme.IsSecret(spellID) or Theme.IsSecret(guid) then
		if event == 'UNIT_SPELLCAST_SUCCEEDED' or event == 'UNIT_SPELLCAST_CHANNEL_START' then CastHistory.PushHidden(spellID) end
		return
	end
	if event == 'UNIT_SPELLCAST_START' or event == 'UNIT_SPELLCAST_CHANNEL_START' then
		CastHistory.Push(spellID, guid, 'casting')
	elseif event == 'UNIT_SPELLCAST_SUCCEEDED' then
		local e = Find(guid)
		if e then
			if e.state == 'casting' then e.state = 'done' end
			CastHistory.Update()
		else
			CastHistory.Push(spellID, guid, 'done')
		end
	elseif event == 'UNIT_SPELLCAST_INTERRUPTED' or event == 'UNIT_SPELLCAST_FAILED' then
		CastHistory.Mark(guid, 'failed') -- only casts already listed; failed attempts are not added
	elseif event == 'UNIT_SPELLCAST_CHANNEL_STOP' or event == 'UNIT_SPELLCAST_STOP' then
		local e = Find(guid)
		if e and e.state == 'casting' then CastHistory.Mark(guid, 'done') end
	end
end

function CastHistory.Build(ctx)
	local f = CreateFrame('Frame', 'BanzaiEllesmereCastHistory', ctx.root)
	f:SetFrameStrata('LOW')
	f:SetSize(CastHistory.WIDTH, CastHistory.HEADER + CastHistory.ROW * CastHistory.SHOWN_MAX)
	f:SetPoint('TOP', ctx.root, 'BOTTOM', 0, CastHistory.TOP)
	f:EnableMouse(false)
	f.banzaiDecoration = true
	f.header = f:CreateFontString(nil, 'OVERLAY')
	f.header:SetPoint('TOP', f, 'TOP', 0, -1)
	f.lines = {}
	for i, side in ipairs({ 'LEFT', 'RIGHT' }) do
		local line = f:CreateTexture(nil, 'ARTWORK')
		line:SetTexture(Theme.WHITE)
		line:SetSize(CastHistory.LINE, 1)
		if side == 'LEFT' then line:SetPoint('RIGHT', f.header, 'LEFT', -8, 0) else line:SetPoint('LEFT', f.header, 'RIGHT', 8, 0) end
		f.lines[i] = line
	end
	f.rows = {}
	for i = 1, CastHistory.SHOWN_MAX do
		local row = CreateFrame('Frame', nil, f)
		row:SetSize(CastHistory.WIDTH, CastHistory.ROW)
		row:SetPoint('TOP', f, 'TOP', 0, -CastHistory.HEADER - (i - 1) * CastHistory.ROW)
		row:EnableMouse(false)
		row.icon = row:CreateTexture(nil, 'ARTWORK')
		row.icon:SetSize(CastHistory.ROW - 4, CastHistory.ROW - 4)
		row.icon:SetPoint('LEFT', row, 'LEFT', 24, 0)
		row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		row.text = row:CreateFontString(nil, 'OVERLAY')
		row.text:SetPoint('LEFT', row.icon, 'RIGHT', 6, 0)
		row.text:SetJustifyH('LEFT')
		row.state = row:CreateFontString(nil, 'OVERLAY')
		row.state:SetPoint('LEFT', row.text, 'RIGHT', 4, 0)
		f.rows[i] = row
	end
	for _, event in ipairs(CastHistory.EVENTS) do
		if f.RegisterUnitEvent then pcall(f.RegisterUnitEvent, f, event, 'player') else pcall(f.RegisterEvent, f, event) end
	end
	f:SetScript('OnEvent', function(_, event, ...) CastHistory.OnEvent(event, ...) end)
	f:Hide()
	CastHistory.frame = f
	return f
end

function CastHistory.Paint()
	local f = CastHistory.frame
	if not f then return end
	local left, right = Theme.ColorAt(Theme.STOPS.h, 0), Theme.ColorAt(Theme.STOPS.h, 1)
	Theme.Gradient(f.lines[1], 'HORIZONTAL', left, left, 0, 0.7)
	Theme.Gradient(f.lines[2], 'HORIZONTAL', right, right, 0.7, 0)
	Media.SetInfoFont(f.header, 9, 'OUTLINE')
	f.header:SetText('CAST HISTORY')
	f.header:SetTextColor(Theme.MUTED[1], Theme.MUTED[2], Theme.MUTED[3])
end

function CastHistory.Update()
	local f = CastHistory.frame
	if not (f and f:IsShown()) then return end
	local intent = ns.Intent.Get()
	local count = math.max(1, math.min(CastHistory.SHOWN_MAX, math.floor((intent.castEntries or CastHistory.SHOWN) + 0.5)))
	local opacity = intent.castOpacity or CastHistory.OPACITY
	local shown = 0
	for i, row in ipairs(f.rows) do
		local e = entries[i]
		if e and i <= count then
			shown = shown + 1
			row.icon:SetTexture(e.icon)
			Media.SetInfoFont(row.text, i == 1 and 12 or 11, 'OUTLINE')
			Media.SetInfoFont(row.state, 10, 'OUTLINE')
			local color = (e.state == 'casting' and Theme.COLORS.lime) or (e.state == 'failed' and { 0.95, 0.35, 0.35 }) or { 1, 1, 1 }
			row.text:SetText(e.name)
			row.text:SetTextColor(color[1], color[2], color[3])
			row.state:SetText(e.state == 'casting' and '...' or '')
			row.state:SetTextColor(Theme.MUTED[1], Theme.MUTED[2], Theme.MUTED[3])
			row:SetAlpha((CastHistory.FADE[i] or 0.2) * opacity)
			row.icon:SetDesaturated(e.state == 'failed')
			row.entry = e
			row:Show()
		else
			row.entry = nil
			row:Hide()
		end
	end
	f.header:SetShown(shown > 0)
	for _, line in ipairs(f.lines) do line:SetShown(shown > 0) end
	f.shown = shown
end

local surface = { id = 'castHistory', label = 'Cast History', flag = 'castHistory' }
function surface.Build(ctx) CastHistory.Build(ctx) end
function surface.Layout(ctx)
	-- Scale: about the frame's top edge, which stays where it is (a scaled frame's offsets are in its own units)
	local scale = ns.Intent.Get().castScale or 1
	local f = CastHistory.frame
	if f.SetScale and ctx and ctx.root and f.banzaiScale ~= scale then
		f:SetScale(scale)
		f:ClearAllPoints()
		f:SetPoint('TOP', ctx.root, 'BOTTOM', 0, CastHistory.TOP / scale)
		f.banzaiScale = scale
	end
	CastHistory.frame:Show()
	CastHistory.Paint()
	CastHistory.Update()
	return 'SHOWN'
end
function surface.Hide() CastHistory.frame:Hide() end
Presentation.Register(surface)
