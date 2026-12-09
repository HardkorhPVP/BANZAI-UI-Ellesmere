--[[
	BANZAI UI - EllesmereUI edition - Match.lua

	1.1.0-dev11 THE METERS START AFRESH WITH A MATCH (Darren, 2026-12-06: a new arena match at full health, and
	DAMAGE / HEALING still showed the last match's players and totals; back in Silvermoon they still held it).

	Who draws the meters: Details (its windows 1 and 2 inside BANZAI's DAMAGE / HEALING frame, Panels.lua).

	Why the last match stayed (Details' installed source, read only, #Details.20261124.15450.172): on this client
	Details does not count the fight itself - it shows the GAME's own meter sessions (C_DamageMeter), and the game
	keeps a session until something resets them. Details leaves that reset out when an arena or a battleground is
	joined (core/parser_nocleu1.lua, onEnterPvpArea: the reset line is commented out), its "erase on a new
	instance" is asked only for a dungeon or a raid and is "never" in the profile in use (segments_auto_erase = 1).
	So a window on Current keeps the last fight until the next one is counted, and one on Overall keeps adding.

	What BANZAI does: when the player ARRIVES in an arena, a battleground, a dungeon, a raid or a scenario (the
	loading screen into it), and when a new ROUND of an arena match starts (the match state StartUp), it asks
	Details for its own reset (Details:ResetSegmentData - Details clears its segments and then the game's sessions)
	and puts BANZAI's two windows on the current segment. Without Details: the game's own reset
	(C_DamageMeter.ResetAllCombatSessions), which EllesmereUI's meter shows too.

	  - never in combat (the end of combat does it), never while a Details frame reads a secret size (1.1.0-dev8:
	    looked again each RETRY.seconds, RETRY.tries times), never twice for nothing: after a reset nothing is
	    reset again until the player has been in combat
	  - not after a /reload or a login inside an instance: that is the same match
	  - intent.meterAutoReset (on by default), /banzaie meter reset by hand

	History: on this client the game offers one reset, of every session - an addon cannot open an empty segment
	and keep the earlier ones. The earlier matches are therefore gone from the meter after the reset.
]]
local _, ns = ...
local B, Theme = ns.B, ns.Theme

local Match = {}
ns.Match = Match

-- the places a fight belongs to: GetInstanceInfo's instance type
Match.KINDS = { arena = 'arena match', pvp = 'battleground', party = 'dungeon', raid = 'raid', scenario = 'scenario' }
Match.ROUND = 2 -- Enum.PvPMatchState.StartUp where the client names it: the gates of a round are about to open
Match.RETRY = { seconds = 1.5, tries = 20 }
Match.resets, Match.skips = 0, 0

---------------------------------------------------------------------------
-- plain functions (tests/ellesmere/test_dev11.lua)
---------------------------------------------------------------------------
-- where the player stands, as one word: nil in the open world, else '<kind>:<instance id>'
function Match.Key(inInstance, kind, instanceID)
	if inInstance ~= true or type(kind) ~= 'string' or not Match.KINDS[kind] then return nil end
	return kind .. ':' .. tostring((type(instanceID) == 'number') and instanceID or 0)
end

-- did the player arrive somewhere the meters start afresh? previous: the key before (nil: the open world)
function Match.Arrived(previous, key)
	return key ~= nil and key ~= previous
end

-- is this match state the start of a round, coming from another state?
function Match.RoundStarts(previousState, state)
	local startUp = (type(Enum) == 'table' and type(Enum.PvPMatchState) == 'table' and Enum.PvPMatchState.StartUp) or Match.ROUND
	return state == startUp and previousState ~= startUp
end

---------------------------------------------------------------------------
-- what the client says
---------------------------------------------------------------------------
function Match.Here()
	local inInstance, kind, id = false, nil, nil
	if IsInInstance then
		local ok, a, b = pcall(IsInInstance)
		if ok and not Theme.IsSecret(a) and not Theme.IsSecret(b) then inInstance, kind = a and true or false, b end
	end
	if GetInstanceInfo then
		local ok, _, infoKind, _, _, _, _, _, instanceID = pcall(GetInstanceInfo)
		if ok then
			if type(infoKind) == 'string' and not Theme.IsSecret(infoKind) and Match.KINDS[infoKind] then kind = infoKind end
			if type(instanceID) == 'number' and not Theme.IsSecret(instanceID) then id = instanceID end
		end
	end
	return Match.Key(inInstance, kind, id), kind
end

local function MatchState()
	local pvp = _G.C_PvP
	if not (type(pvp) == 'table' and type(pvp.GetActiveMatchState) == 'function') then return nil end
	local ok, state = pcall(pvp.GetActiveMatchState)
	if not ok or Theme.IsSecret(state) or type(state) ~= 'number' then return nil end
	return state
end

---------------------------------------------------------------------------
-- the reset
---------------------------------------------------------------------------
-- BANZAI's two windows on the current segment (Details on the game's sessions: session type 1; a Details that
-- counts itself: segment 0)
local function ShowCurrent()
	local Panels = ns.Panels
	local n = 0
	for index = 1, 2 do
		local instance = Panels.DetailsWindow(index)
		if instance then
			if type(instance.GetSegmentType) == 'function' and type(instance.SetSegmentType) == 'function' then
				local ok, kind = pcall(instance.GetSegmentType, instance)
				if ok and not Theme.IsSecret(kind) and kind ~= 1 and pcall(instance.SetSegmentType, instance, 1, true) then n = n + 1 end
			elseif type(instance.GetSegment) == 'function' and type(instance.TrocaTabela) == 'function' then
				local ok, segment = pcall(instance.GetSegment, instance)
				if ok and not Theme.IsSecret(segment) and segment ~= 0 and pcall(instance.TrocaTabela, instance, 0) then n = n + 1 end
			end
		end
	end
	return n
end

-- which meter there is to reset: 'details', 'game' (the game's own sessions: EllesmereUI's meter, the game's), nil
function Match.Meter()
	local Panels = ns.Panels
	if Panels and Panels.DetailsLoaded() and type(_G.Details.ResetSegmentData) == 'function' then return 'details' end
	local meter = _G.C_DamageMeter
	if type(meter) == 'table' and type(meter.ResetAllCombatSessions) == 'function' then return 'game' end
	return nil
end

-- the reset itself, now. Returns true and the meter, or false and why not.
function Match.Do(reason)
	local which = Match.Meter()
	if not which then return false, 'no meter' end
	if B.InCombat() then return false, 'combat' end
	local Panels = ns.Panels
	if which == 'details' then
		if Panels.DetailsSecret() then return false, 'secret' end
		Panels.dressing = true -- BANZAI's own calls into Details are not news (Panels.MeterDirty)
		local ok, err = pcall(_G.Details.ResetSegmentData, _G.Details)
		local moved = ok and ShowCurrent() or 0
		Panels.dressing = false
		if not ok then return false, tostring(err) end
		Match.moved = moved
	else
		local ok, err = pcall(_G.C_DamageMeter.ResetAllCombatSessions)
		if not ok then return false, tostring(err) end
	end
	Match.fresh = true
	Match.resets = Match.resets + 1
	Match.last = { reason = reason, meter = which }
	return true, which
end

-- asks for a reset: at once, at the end of combat, or once Details' sizes are plain again. Returns true when one
-- is done or on its way.
function Match.Reset(reason, byHand)
	if not byHand then
		if not ns.Intent.Get().meterAutoReset then return false, 'off' end
		-- nothing was fought since the last reset: there is nothing of an earlier match to take away
		if Match.fresh then
			Match.skips = Match.skips + 1
			return false, 'fresh'
		end
	end
	Match.generation = (Match.generation or 0) + 1
	local generation, tries = Match.generation, 0
	local function Try()
		if generation ~= Match.generation then return end
		local done, why = Match.Do(reason)
		if done then
			B.Print('the meters start afresh: ' .. tostring(reason) .. ((why == 'game') and ' (the game\'s own meter data)' or ''))
			return
		end
		if why == 'combat' then
			B.AfterCombat('match:reset', Try)
		elseif why == 'secret' and tries < Match.RETRY.tries and C_Timer and C_Timer.After then
			tries = tries + 1
			Match.held = true
			C_Timer.After(Match.RETRY.seconds, Try)
		else
			Match.last = { reason = reason, failed = why }
			if byHand then B.Print('the meters could not be reset: ' .. tostring(why)) end
		end
	end
	Try()
	return true
end

---------------------------------------------------------------------------
-- when
---------------------------------------------------------------------------
-- the loading screen is over. isLogin / isReload: the same match as before, whatever the place is
function Match.Entered(isLogin, isReload)
	local key, kind = Match.Here()
	local previous = Match.key
	local known = Match.known
	Match.key, Match.known = key, true
	Match.state = MatchState()
	if isLogin == true or isReload == true or not known then return false end
	if not Match.Arrived(previous, key) then return false end
	return Match.Reset('a new ' .. (Match.KINDS[kind] or 'instance'))
end

-- the match state changed: a round of an arena match is about to begin
function Match.StateChanged()
	local state = MatchState()
	local previous = Match.state
	Match.state = state
	if state == nil or not Match.RoundStarts(previous, state) then return false end
	local _, kind = Match.Here()
	if kind ~= 'arena' then return false end
	return Match.Reset('a new arena round')
end

do
	local events = CreateFrame('Frame')
	for _, event in ipairs({ 'PLAYER_ENTERING_WORLD', 'PVP_MATCH_STATE_CHANGED', 'PLAYER_REGEN_DISABLED' }) do pcall(events.RegisterEvent, events, event) end
	events:SetScript('OnEvent', function(_, event, a, b)
		if event == 'PLAYER_REGEN_DISABLED' then
			Match.fresh = nil -- something is fought: the next match has something to take away
		elseif event == 'PLAYER_ENTERING_WORLD' then
			Match.Entered(a, b)
		else
			Match.StateChanged()
		end
	end)
	Match.events = events
end

-- /banzaie meter: what is, in words
function Match.Lines()
	local intent = ns.Intent.Get()
	local lines = {}
	local which = Match.Meter()
	lines[#lines + 1] = 'Meter: ' .. ((which == 'details') and 'Details (its windows 1 and 2 in BANZAI\'s DAMAGE / HEALING frame)' or (which == 'game') and 'the game\'s own meter data (EllesmereUI\'s meter)' or 'none')
	lines[#lines + 1] = 'Reset with a new arena match or round, a battleground, a new instance: ' .. (intent.meterAutoReset and 'ON' or 'off') .. '  (resets this session: ' .. Match.resets .. ')'
	lines[#lines + 1] = 'Details windows 3 and up: ' .. (intent.meterExtraWindows and 'allowed' or 'closed while BANZAI\'s meter frame stands')
	if Match.last then
		lines[#lines + 1] = 'Last: ' .. tostring(Match.last.reason) .. (Match.last.failed and (' - not done: ' .. tostring(Match.last.failed)) or '')
	end
	return lines
end
