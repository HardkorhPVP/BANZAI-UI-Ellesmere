--[[
	BANZAI UI - EllesmereUI edition - Presentation.lua

	BANZAI's own presentation layer: the one place that decides whether BANZAI's surfaces are on, builds them,
	lays them out and takes them away again. EllesmereUI stays the authority for gameplay data, secure unit
	and action behaviour, auras, casts and configuration; BANZAI owns what is seen where EllesmereUI's own
	settings cannot say it (Proof 1: settings alone are EllesmereUI with BANZAI colours, not BANZAI).

	The rules every surface is held to (tests/ellesmere/test_presentation.lua):
	  - a surface is made of frames BANZAI creates. It never moves, sizes, re-parents, hides, hooks or writes a
	    field onto a frame of EllesmereUI or the game; it anchors its own frames to them and reads their size.
	    The one exception is the minimap collector (Collector.lua), whose whole purpose is to hold other
	    addons' minimap buttons: only buttons it has evidence for, their first state kept and put back.
	  - every frame of a surface is mouse-disabled, except BANZAI's own controls: the bottom strip's entries and
	    the minimap collector's launcher (frames of BANZAI's). The channel labels on the CHAT header only watch
	    the mouse pass: every click goes through them to the game's own tab.
	  - nothing is built, anchored or laid out in combat: the work waits for the end of combat (B.AfterCombat).
	  - the layer is on only while BANZAI is applied AND BANZAI's EllesmereUI profile is the active one. Restore
	    Pre-Banzai turns every surface off at once (no reload needed for BANZAI's own part); so does the user
	    switching to another EllesmereUI profile - except a surface marked away = true (1.1.0-dev13: the target's
	    marker, Target.lua), which stays while BANZAI is applied whichever EllesmereUI profile is active.
	  - an error in one surface is kept (Presentation.Report, /banzaie diag) and never stops another.

	The units: BANZAI's numbers are UI units at the design scale 0.71 (BANZAI UI's own UI scale). The root
	frame covers the screen at exactly that effective scale, whatever scale EllesmereUI gives UIParent, so a
	surface placed in the root uses BANZAI's numbers as they are. A surface that is a child of one of
	EllesmereUI's frames gets the same effective scale through Presentation.Scale.

	A surface: { id, label, flag (the intent key that switches it; nil: always), Build(ctx), Layout(ctx) ->
	status [, note], Hide() }. Build runs once; Layout every refresh and returns 'SHOWN', 'WAITING' (what it
	stands around is not there yet) or 'OFF'.
]]
local _, ns = ...
local B, E, Theme = ns.B, ns.Ellesmere, ns.Theme

local Presentation = {}
ns.Presentation = Presentation

Presentation.surfaces = {}   -- in the order they registered
Presentation.status = {}     -- [id] = { state, note }
Presentation.enabled = false
Presentation.away = false    -- 1.1.0-dev13 BANZAI applied, another EllesmereUI profile active: only away surfaces run
Presentation.refreshes = 0
-- Arena enemy frames: EllesmereUI has none. One provider, never two systems: the game's own arena frames.
Presentation.PROVIDERS = { arena = 'BLIZZARD' }

function Presentation.Register(surface)
	Presentation.surfaces[#Presentation.surfaces + 1] = surface
	Presentation.status[surface.id] = { state = 'OFF' }
	return surface
end

-- the layer is wanted: BANZAI applied, and BANZAI's profile the active EllesmereUI profile
function Presentation.Wanted()
	if not E.Global() then return false end
	local status = ns.Apply.Status()
	return status.status == 'APPLIED'
end

-- 1.1.0-dev13 BANZAI is applied but another EllesmereUI profile is active (Apply.Status: AWAY)
function Presentation.Away()
	if not E.Global() then return false end
	return ns.Apply.Status().status == 'AWAY'
end

-- BANZAI unit -> EllesmereUI (UIParent) unit
function Presentation.K()
	local scale = E.UIScale()
	if not scale then return nil end
	return Theme.DESIGN_SCALE / scale
end

-- the root: BANZAI's own frame over the whole screen at the design scale
function Presentation.Root()
	local root = Presentation.root
	if not root then
		root = CreateFrame('Frame', 'BanzaiEllesmereRoot', UIParent)
		root:SetAllPoints(UIParent)
		root:EnableMouse(false)
		root.banzaiDecoration = true
		root:Hide()
		Presentation.root = root
	end
	local scale = E.UIScale()
	if scale then root:SetScale(Theme.DESIGN_SCALE / scale) end
	return root
end

-- gives a frame of BANZAI's that is a child of someone else's frame the design scale
function Presentation.Scale(frame, parent)
	local scale = parent and parent.GetEffectiveScale and parent:GetEffectiveScale()
	if type(scale) ~= 'number' or Theme.IsSecret(scale) or scale <= 0 then return false end
	frame:SetScale(Theme.DESIGN_SCALE / scale)
	return true
end

-- A frame of BANZAI's that stands around a target: its corners follow the target's corners by anchors (the
-- game keeps them together, nothing is polled), and its own OnSizeChanged tells BANZAI its size.
-- insets: { left, right, top, bottom } beyond the target, in the frame's own units.
function Presentation.Follow(frame, target, insets, onSize)
	frame:ClearAllPoints()
	frame:SetPoint('TOPLEFT', target, 'TOPLEFT', -(insets.left or 0), insets.top or 0)
	frame:SetPoint('BOTTOMRIGHT', target, 'BOTTOMRIGHT', insets.right or 0, -(insets.bottom or 0))
	frame.followed = target
	if onSize and not frame.followSized then
		frame.followSized = true
		frame:SetScript('OnSizeChanged', function(self, w, h)
			if type(w) == 'number' and type(h) == 'number' and not Theme.IsSecret(w) and not Theme.IsSecret(h) and w >= 1 and h >= 1 then onSize(self, w, h) end
		end)
	end
	local w, h = frame:GetWidth(), frame:GetHeight()
	if onSize and type(w) == 'number' and type(h) == 'number' and not Theme.IsSecret(w) and not Theme.IsSecret(h) and w >= 1 and h >= 1 then onSize(frame, w, h) end
end

-- what every surface is handed
function Presentation.Context()
	local intent = ns.Intent.Get()
	return {
		intent = intent,
		root = Presentation.Root(),
		k = Presentation.K() or 1,
		border = intent.panelBorder,
		material = intent.panelBackground,
		weave = ns.Media.BarTextureKey(intent.barTexture),
	}
end

local function Record(surface, state, note)
	local s = Presentation.status[surface.id]
	s.state, s.note = state, note
end

local function HideSurface(surface, state, note)
	if surface.built then
		local ok, err = pcall(surface.Hide)
		if not ok then note = tostring(err) state = 'ERROR' end
	end
	Record(surface, state, note)
end

-- every surface, for the state of things now
local function Run()
	local wanted = Presentation.Wanted()
	Presentation.enabled = wanted
	Presentation.away = (not wanted) and Presentation.Away()
	local root = Presentation.Root()
	root:SetShown(wanted)
	local ctx = Presentation.Context()
	for _, surface in ipairs(Presentation.surfaces) do
		if not wanted and not (Presentation.away and surface.away) then
			HideSurface(surface, 'OFF')
		elseif surface.flag and not ctx.intent[surface.flag] then
			HideSurface(surface, 'OFF', 'switched off')
		else
			local ok, state, note = true, nil, nil
			if not surface.built then
				ok, state = pcall(surface.Build, ctx)
				if ok then surface.built = true end
			end
			if ok then ok, state, note = pcall(surface.Layout, ctx) end
			if ok then Record(surface, state or 'SHOWN', note) else Record(surface, 'ERROR', tostring(state)) end
		end
	end
	ns.Weave.Refresh(wanted, ctx.weave)
	-- Meter style: Details' rows, whether or not BANZAI's chassis stands around the meter; BANZAI off, or a window
	-- that was closed when its rows should have gone back: BANZAI Current (Panels.StyleDetails keeps what it owes)
	if ns.Panels and ns.Panels.StyleDetails then pcall(ns.Panels.StyleDetails, wanted and ctx.intent.detailsStyle or 'CURRENT') end
	-- what is not a surface follows the same moment: the AFK screen, the unit frame preview
	for _, name in ipairs({ 'AFK', 'Preview' }) do
		local module = ns[name]
		if module and module.Refresh then pcall(module.Refresh, wanted) end
	end
	Presentation.refreshes = Presentation.refreshes + 1
	return wanted
end

-- One surface again (something of its own changed: a late addon button), out of combat
function Presentation.Relayout(id)
	return B.AfterCombat('presentation:' .. id, function()
		if not Presentation.enabled then return end
		-- 1.1.0-dev7 one surface again is not the look that was last asked for: its reason is its own (the class
		-- resource bar read the last Refresh's reason here - a stale "settle" or a layout event's name)
		Presentation.lastReason = 'relayout'
		local ctx = Presentation.Context()
		for _, surface in ipairs(Presentation.surfaces) do
			if surface.id == id and surface.built and not (surface.flag and not ctx.intent[surface.flag]) then
				local ok, state, note = pcall(surface.Layout, ctx)
				if ok then Record(surface, state or 'SHOWN', note) else Record(surface, 'ERROR', tostring(state)) end
			end
		end
	end)
end

-- Refresh: now, or at the end of combat. Returns false while it waits.
function Presentation.Refresh(reason)
	Presentation.lastReason = reason
	return B.AfterCombat('presentation', Run)
end

function Presentation.Enable(reason) return Presentation.Refresh(reason or 'enable') end

-- Off at once (Restore Pre-Banzai): BANZAI's surfaces are BANZAI's own frames, so hiding them needs no reload
function Presentation.Disable(reason) return Presentation.Refresh(reason or 'disable') end

-- one line per surface (/banzaie diag, HOME)
function Presentation.Report()
	local lines = {}
	lines[#lines + 1] = 'Presentation layer: ' .. (Presentation.enabled and 'ON' or 'OFF') .. '  (design scale ' .. Theme.DESIGN_SCALE .. ', UI scale ' .. tostring(E.UIScale() and string.format('%.4f', E.UIScale()) or '?') .. ')'
	for _, surface in ipairs(Presentation.surfaces) do
		local s = Presentation.status[surface.id]
		lines[#lines + 1] = '  ' .. surface.label .. ': ' .. s.state .. (s.note and (' - ' .. s.note) or '')
	end
	lines[#lines + 1] = '  BANZAI Weave: ' .. ns.Weave.Shown() .. ' of ' .. ns.Weave.Count() .. ' bars carry the 1:1 strand sheet'
	lines[#lines + 1] = '  Arena enemy frames: ' .. ((Presentation.PROVIDERS.arena == 'BLIZZARD') and 'the game\'s own (EllesmereUI has none; BANZAI adds no second system)' or Presentation.PROVIDERS.arena)
	return lines
end

function Presentation.Counts()
	local shown, waiting, errors = 0, 0, 0
	for _, surface in ipairs(Presentation.surfaces) do
		local state = Presentation.status[surface.id].state
		if state == 'SHOWN' then shown = shown + 1 elseif state == 'WAITING' then waiting = waiting + 1 elseif state == 'ERROR' then errors = errors + 1 end
	end
	return shown, waiting, errors
end

-- The moments things change by themselves: the world is entered (EllesmereUI has built its frames), the UI
-- scale or the resolution changes, the user switches EllesmereUI profile. Nothing runs per frame.
--
-- 1.1.0-dev6 AFTER A /reload (the live test of dev4: BUFFS without its frame, OBJECTIVES in the wrong place). The
-- layer used to look exactly three times - when the world is entered, 1 s and 4 s later - and never again. A
-- surface whose frame EllesmereUI builds later than that (its Player Aura Bars container, its tracker background:
-- both are made when their module is ready and has content, in an order a reload in a crowded place changes)
-- stayed WAITING for the whole session, or stood around a stand-in. Now:
--   SETTLE         the looks after the world is entered, as before
--   LATE           further looks, ONLY while a surface still waits for its frame (Presentation.Late); the chain
--                  ends with the first look that finds nothing waiting, and at its last entry at the latest
--   LAYOUT_EVENTS  the game re-applied an Edit Mode layout (login, a layout or specialisation switch), the
--                  specialisation changed, the tracked quests changed (EllesmereUI builds its tracker background
--                  with the first content); Edit Mode was left (the game's own EventRegistry callback); an
--                  EllesmereUI Unlock Mode session ended (its own listener registration). A burst of them is ONE
--                  look LAYOUT_SETTLE seconds later. Every surface follows its frame by anchors, so a look only
--                  re-anchors what changed its target: no per-frame work, no polling.
Presentation.SETTLE = { 1, 4 }
Presentation.LATE = { 8, 15, 30, 60 }
Presentation.LAYOUT_EVENTS = { 'EDIT_MODE_LAYOUTS_UPDATED', 'ACTIVE_PLAYER_SPECIALIZATION_CHANGED', 'QUEST_WATCH_LIST_CHANGED' }
Presentation.LAYOUT_SETTLE = 0.5

-- does a surface still wait for its frame (WAITING), or stand around a stand-in until the real one is built?
function Presentation.Late()
	if not Presentation.enabled then return false end
	for _, surface in ipairs(Presentation.surfaces) do
		local s = Presentation.status[surface.id]
		if s.state == 'WAITING' then return true end
		if s.state == 'SHOWN' and surface.Late then
			local ok, late = pcall(surface.Late)
			if ok and late then return true end
		end
	end
	return false
end

-- layout news: one look a moment after a burst of it
function Presentation.LayoutChanged(reason)
	if not (Presentation.enabled or Presentation.Wanted()) then return false end
	if Presentation.layoutQueued then return false end
	if not (C_Timer and C_Timer.After) then return Presentation.Refresh(reason or 'layout') end
	Presentation.layoutQueued = true
	C_Timer.After(Presentation.LAYOUT_SETTLE, function()
		Presentation.layoutQueued = false
		Presentation.Refresh(reason or 'layout')
	end)
	return true
end

-- the world was entered (a login, a /reload, a loading screen): the settling looks, then the late ones
function Presentation.Entered()
	Presentation.entered = (Presentation.entered or 0) + 1
	local generation = Presentation.entered
	if not (C_Timer and C_Timer.After) then return end
	for _, at in ipairs(Presentation.SETTLE) do
		C_Timer.After(at, function() if generation == Presentation.entered then Presentation.Refresh('settle') end end)
	end
	local function Later(index, from)
		local at = Presentation.LATE[index]
		if not at then return end
		C_Timer.After(at - from, function()
			if generation ~= Presentation.entered or not Presentation.Late() then return end
			Presentation.Refresh('late')
			Later(index + 1, at)
		end)
	end
	Later(1, 0)
end

do
	local layout = {}
	for _, event in ipairs(Presentation.LAYOUT_EVENTS) do layout[event] = true end
	local events = CreateFrame('Frame')
	for _, event in ipairs({ 'PLAYER_ENTERING_WORLD', 'UI_SCALE_CHANGED', 'DISPLAY_SIZE_CHANGED' }) do pcall(events.RegisterEvent, events, event) end
	for _, event in ipairs(Presentation.LAYOUT_EVENTS) do pcall(events.RegisterEvent, events, event) end
	events:SetScript('OnEvent', function(_, event)
		if layout[event] then
			Presentation.LayoutChanged(event)
			return
		end
		if not (Presentation.enabled or Presentation.Wanted()) then return end
		Presentation.Refresh(event)
		if event == 'PLAYER_ENTERING_WORLD' then Presentation.Entered() end
	end)
	-- Edit Mode was left: the game's own callback registry (a registration, not a hook)
	local registry = _G.EventRegistry
	if type(registry) == 'table' and type(registry.RegisterCallback) == 'function' then
		pcall(registry.RegisterCallback, registry, 'EditMode.Exit', function() Presentation.LayoutChanged('EditMode.Exit') end, Presentation)
	end
	-- an EllesmereUI Unlock Mode session ended
	E.OnUnlockClosed(function() Presentation.LayoutChanged('unlock') end)
end
