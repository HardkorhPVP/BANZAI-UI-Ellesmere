--[[
	BANZAI UI - EllesmereUI edition - Commands.lua

	/banzai (and always /banzaie):
	  /banzai            the BANZAI page in EllesmereUI's options (or the status, when there is no page)
	  /banzai status     version, prerequisites, what is applied
	  /banzai apply      Apply BANZAI
	  /banzai restore    Restore Pre-Banzai
	  /banzai remove     after a restore: delete BANZAI's EllesmereUI profile
	  /banzai check      how much of BANZAI is in place / how much of the baseline came back
	  /banzai frame      the Player / Target layout: split | shotokan | ghost | shotokansplit | classic | opacity <5-40> | castbar above|below | emblem gap|touch | health class|banzai | fill clean|art | art class|neutral
  /banzai resource   the class resource bar: custom | normal | scale <50-200> | size <preset> |
	                     class <name> on|off | combat on|off | reset
	  /banzai switch     1.1.2-dev this character's UI: BANZAI or Saybrr (Setup.lua - this character only, one reload)
	  /banzai autoapply  1.1.2-dev on | off: BANZAI applies itself at login (on by default)

	The same actions and texts serve the options page (Options.lua): one implementation, two doors.
]]
local _, ns = ...
local B, E, Apply, Intent, Island, Media, Preflight, Theme = ns.B, ns.Ellesmere, ns.Apply, ns.Intent, ns.Island, ns.Media, ns.Preflight, ns.Theme

local Commands = {}
ns.Commands = Commands

Commands.RELOAD_POPUP = 'BANZAI_ELLESMERE_RELOAD'

-- 1.1.0-dev7 THE RELOAD QUESTION, ONE GATE. Four live tests met a reload question right after every login or /reload
-- although nothing had changed (dev4 "(login)", dev5 "(settle)", dev6 "(EDIT_MODE_LAYOUTS_UPDATED)"): each time the
-- question was asked from a look the GAME caused while the interface was still loading. Now every question passes
-- here, and it is asked only
--   - for something the USER did (a slash command, a choice on the options page, Apply / Restore, a moved block:
--     source 'user') or a change of specialisation after the load (source 'specialisation') - never for a look the
--     game or BANZAI itself caused (a layout event, a settling look, a withheld value): those have no source here;
--   - never in the first LOAD_QUIET seconds after the world is entered (a user action in that time gets one chat
--     line instead; a specialisation event of the load itself gets nothing);
--   - never while the kill switch is off (/banzaie reloadprompt off: one chat line instead of the question).
Commands.LOAD_QUIET = 10
Commands.USER_SOURCES = { user = true, specialisation = true }
local function Clock() return (GetTime and GetTime()) or 0 end

-- the kill switch (BanzaiEllesmereDB.reloadPrompt; on unless it was switched off)
function Commands.ReloadPrompt() return B.DB().reloadPrompt ~= false end

-- what a reload offer from this source becomes now: 'POPUP', 'CHAT' (one line), or nil (nothing) - and why
function Commands.OfferKind(source)
	source = source or 'user'
	if not Commands.USER_SOURCES[source] then return nil, 'not a user action' end
	local entered = Commands.enteredAt
	if source ~= 'user' and not entered then return nil, 'the interface is loading' end
	if entered and Clock() - entered < Commands.LOAD_QUIET then
		return (source == 'user') and 'CHAT' or nil, 'the interface was just loaded'
	end
	if not Commands.ReloadPrompt() then return 'CHAT', 'the reload question is switched off' end
	return 'POPUP'
end

-- "Reload now / Later": a reload builds EllesmereUI's frames from the profile that was just made active.
-- Returns true when the question was shown.
function Commands.OfferReload(text, source)
	local kind, why = Commands.OfferKind(source)
	Commands.lastOffer = { text = text, source = source or 'user', kind = kind, why = why }
	if not kind then return false end
	local dialogs = _G.StaticPopupDialogs
	if kind == 'CHAT' or not (dialogs and _G.StaticPopup_Show) then
		B.Print(text .. ' Type /reload.')
		return false
	end
	dialogs[Commands.RELOAD_POPUP] = dialogs[Commands.RELOAD_POPUP] or {
		text = '%s',
		button1 = 'Reload now',
		button2 = 'Later',
		OnAccept = function() if _G.ReloadUI then _G.ReloadUI() end end,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}
	_G.StaticPopup_Show(Commands.RELOAD_POPUP, text)
	return true
end

do -- when the world was last entered (a login, a /reload, a loading screen): the quiet time counts from here
	local events = CreateFrame('Frame')
	pcall(events.RegisterEvent, events, 'PLAYER_ENTERING_WORLD')
	events:SetScript('OnEvent', function() Commands.enteredAt = Clock() end)
end

-- /banzaie reloadprompt on | off: the kill switch of the reload question
function Commands.ReloadPromptCommand(rest)
	local arg = string.lower(string.match(rest or '', '^%s*(%S*)') or '')
	if arg == 'on' or arg == 'off' then B.DB().reloadPrompt = (arg == 'on') end
	B.Print('Reload question: ' .. (Commands.ReloadPrompt() and 'ON - asked only after a change of yours that needs a reload (never at a login or /reload)' or 'OFF - one chat line instead of the question')
		.. '. /banzaie reloadprompt on | off')
end

local STATUS_TEXT = {
	APPLIED = 'BANZAI is applied',
	AWAY = 'BANZAI is applied, but another EllesmereUI profile is active',
	RESTORED = 'restored to Pre-Banzai (the BANZAI profile is kept)',
	NEVER = 'BANZAI has not been applied',
}

-- the status, as lines of text (chat and the HOME page)
function Commands.StatusLines()
	local lines = {}
	lines[#lines + 1] = Theme.Wordmark() .. '  ' .. B.Title()
	local pre = Preflight.Run()
	lines[#lines + 1] = 'EllesmereUI prerequisites: ' .. (pre.ready and '|cff58ff4dREADY|r' or '|cffff4d4dNOT READY|r')
	for _, check in ipairs(pre.checks) do
		lines[#lines + 1] = '  ' .. Preflight.Line(check)
	end
	local s = Apply.Status()
	lines[#lines + 1] = 'State: ' .. (STATUS_TEXT[s.status] or s.status)
	if s.profile then lines[#lines + 1] = '  BANZAI profile: ' .. s.profile .. '   Pre-Banzai profile: ' .. tostring(s.baseline) end
	if s.status == 'APPLIED' and pre.byId.unitframes and pre.byId.unitframes.status == 'READY' then
		local v = Apply.Verify()
		lines[#lines + 1] = '  settings in place: ' .. v.inPlace .. ' / ' .. v.total
	end
	if s.status == 'RESTORED' and pre.byId.saved and pre.byId.saved.status == 'READY' then
		local c = Apply.BaselineCheck()
		lines[#lines + 1] = '  baseline values present: ' .. c.same .. ' / ' .. c.total
	end
	if #s.skipped > 0 then
		lines[#lines + 1] = '  left out (' .. #s.skipped .. '):'
		for _, item in ipairs(s.skipped) do lines[#lines + 1] = '    ' .. item.what .. ' - ' .. item.why end
	end
	if s.reloadPending then lines[#lines + 1] = '  |cffffb300a reload is pending|r' end
	local intent = Intent.Get()
	lines[#lines + 1] = 'Unit frame layout: ' .. Theme.FRAME_STYLES[intent.frameStyle].label
	if Theme.IsShotokan(intent.frameStyle) then
		local shotokan = ns.Shotokan.Lines()
		for i = 2, #shotokan do lines[#lines + 1] = shotokan[i] end
	end
	lines[#lines + 1] = 'Look: ' .. Theme.BAR_TEXTURES[intent.barTexture].label .. ', ' .. Theme.DISPLAY_FACE_LABELS[intent.displayFace]
		.. ', border ' .. Theme.BORDERS[intent.panelBorder].label .. ', material ' .. Theme.MATERIALS[intent.panelBackground].label
	for _, line in ipairs(ns.Resource.Lines()) do lines[#lines + 1] = line end
	for _, line in ipairs(ns.Setup.Lines()) do lines[#lines + 1] = line end -- 1.1.2-dev the automatic setup, this character's UI
	-- 1.2.0 WoW Forever: said where it is the client (feature by feature: /banzaie forever)
	if ns.Forever.Active() then lines[#lines + 1] = 'WoW Forever: ON (said by ' .. ns.Forever.Source() .. '); what is on and off there: /banzaie forever' end
	lines[#lines + 1] = Island.Report().text
	for _, line in ipairs(ns.Presentation.Report()) do lines[#lines + 1] = line end
	return lines
end

-- runtime diagnostics: the presentation layer, surface by surface, and every bar that carries the Weave
function Commands.DiagLines()
	local lines = { Theme.Wordmark() .. '  ' .. B.Title() .. '  - diagnostics' }
	for _, line in ipairs(ns.Presentation.Report()) do lines[#lines + 1] = line end
	for _, entry in ipairs(ns.Weave.Entries()) do
		lines[#lines + 1] = '    ' .. tostring(entry.tag or '?') .. ': ' .. (entry.on and string.format('1:1 sheet, %.2f px per unit', entry.px or 0) or (entry.refused and 'refused by the client' or 'not drawn'))
	end
	-- 1.1.0-dev3: the class resource bar and who shows the Player's power (option C), Details' own title text
	for _, line in ipairs(ns.Resource.Lines()) do lines[#lines + 1] = line end
	local kept = Apply.State().detailsTitles
	lines[#lines + 1] = 'Details title text: ' .. ((type(kept) == 'table' and next(kept) ~= nil) and 'switched off by BANZAI (its own DAMAGE / HEALING titles stand on the frame); Restore gives it back' or 'not changed by BANZAI')
	local s = Apply.Status()
	lines[#lines + 1] = 'State: ' .. tostring(s.status) .. ', applied by ' .. tostring(s.appliedVersion or '-') .. ', refreshes ' .. ns.Presentation.refreshes
	return lines
end

-- 1.1.0-dev13 what Apply BANZAI says beyond its counts: the EllesmereUI profile that is active now (the one
-- EllesmereUI builds its frames from), what was written, and the nameplate settings - EllesmereUI's, acting on its
-- own plates only (BANZAI's target marker needs none of them)
Commands.APPLY_SHOWN = 8
function Commands.ApplyLines(result)
	local lines = {}
	local active = ns.Ellesmere.ActiveProfile()
	lines[#lines + 1] = 'Active EllesmereUI profile now: "' .. tostring(active or '-') .. '"' .. ((active == result.profile) and ' - BANZAI\'s, the one written' or (' - NOT the one written ("' .. tostring(result.profile) .. '")'))
	if ns.Ellesmere.SpecProfilesAssigned() then
		lines[#lines + 1] = '  EllesmereUI switches profile by specialisation on this account: a specialisation tied to another profile leaves BANZAI\'s (BANZAI\'s target marker stays)'
	end
	local written = result.written or {}
	if #written == 0 then
		lines[#lines + 1] = 'Changed: nothing - every BANZAI setting was already in "' .. tostring(result.profile) .. '"'
	else
		local shown = {}
		for i = 1, math.min(#written, Commands.APPLY_SHOWN) do shown[i] = written[i] end
		lines[#lines + 1] = 'Changed: ' .. table.concat(shown, ', ') .. ((#written > Commands.APPLY_SHOWN) and (' and ' .. (#written - Commands.APPLY_SHOWN) .. ' more') or '')
	end
	local np = {}
	for _, key in ipairs(ns.Mapping.NAMEPLATE_KEYS) do
		local value, found = ns.Ellesmere.Read('np', { key })
		if found and value ~= nil then np[#np + 1] = key .. ' ' .. tostring(value) end
	end
	if #np > 0 then
		lines[#lines + 1] = 'EllesmereUI Nameplates in "' .. tostring(active) .. '": ' .. table.concat(np, ', ') .. ' (EllesmereUI\'s own plates only; BANZAI\'s target marker needs none of them - /banzai target test)'
	end
	-- 1.1.0-dev14 the game's enemy nameplates (Commands.DoApply: Target.EnsureEnemyPlates)
	if result.enemyPlates then lines[#lines + 1] = ns.Target.PLATE_STATES[result.enemyPlates] or tostring(result.enemyPlates) end
	return lines
end

function Commands.DoApply()
	local ok, result = Apply.Apply()
	if not ok then
		if result.blockers then
			B.Print('Apply BANZAI did not start. Nothing was changed:')
			for _, text in ipairs(result.blockers) do B.Print('  ' .. text) end
		else
			B.Print('Apply BANZAI failed: ' .. tostring(result.error))
		end
		return false, result
	end
	B.Print('BANZAI applied to the EllesmereUI profile "' .. result.profile .. '" (' .. (result.created and 'a new copy of' or 'beside') .. ' "' .. tostring(result.baseline) .. '", which is untouched): '
		.. result.changed .. ' settings written, ' .. result.unchanged .. ' already in place' .. ((#result.skipped > 0) and (', ' .. #result.skipped .. ' left out') or '') .. '.')
	for _, item in ipairs(result.skipped) do B.Print('  left out: ' .. item.what .. ' - ' .. item.why) end
	-- 1.1.0-dev14 the game's enemy nameplates on (out of combat; intent.enemyPlates): BANZAI's target marker needs them
	result.enemyPlates = ns.Target.EnsureEnemyPlates()
	for _, line in ipairs(Commands.ApplyLines(result)) do B.Print(line) end
	if result.reload then Commands.OfferReload('BANZAI is applied. Reload the interface so EllesmereUI builds its frames from the BANZAI profile.') end
	return true, result
end

function Commands.DoRestore()
	local ok, result = Apply.Restore()
	if not ok then
		B.Print('Restore Pre-Banzai: ' .. tostring(result.error))
		return false, result
	end
	B.Print('Restored: the EllesmereUI profile "' .. result.profile .. '" is active again (' .. result.checked .. ' recorded values checked'
		.. ((result.repaired > 0) and (', ' .. result.repaired .. ' put back') or ', all as they were') .. '). BANZAI\'s own surfaces are off. The BANZAI profile is kept; /banzai remove deletes it.')
	Commands.OfferReload('Your Pre-Banzai profile is active again. Reload the interface so EllesmereUI builds its frames from it.')
	return true, result
end

function Commands.DoRemove()
	local ok, result = Apply.Remove()
	if not ok then
		B.Print('Remove: ' .. tostring(result.error))
		return false, result
	end
	B.Print('The BANZAI profile' .. (result.profile and (' "' .. result.profile .. '"') or '') .. ' is deleted. EllesmereUI is as it was before BANZAI.')
	return true, result
end

function Commands.DoCheck()
	local s = Apply.Status()
	if not E.Global() then
		B.Print('EllesmereUI is not loaded.')
	elseif s.status == 'APPLIED' then
		local v = Apply.Verify()
		B.Print('BANZAI settings in place: ' .. v.inPlace .. ' / ' .. v.total)
		for _, key in ipairs(v.drift) do B.Print('  differs: ' .. key) end
	elseif s.status == 'RESTORED' then
		local c = Apply.BaselineCheck()
		B.Print('Pre-Banzai values present: ' .. c.same .. ' / ' .. c.total)
	else
		B.Print(STATUS_TEXT[s.status] or s.status)
	end
end

-- /banzaie resource ...: the same choices the CLASS RESOURCE page has (Options.Choose: one implementation)
Commands.RESOURCE_HELP = '/banzai resource custom | normal | scale <50-200> | size small|normal|large|huge | class <name> on|off | combat on|off | splitpower on|off | strip inside|below|off | strip number on|off | reset'
function Commands.Resource(rest)
	local Resource, Choose = ns.Resource, ns.Options.Choose
	local sub, arg, arg2 = string.match(string.lower(rest or ''), '^(%S*)%s*(%S*)%s*(%S*)')
	if sub == 'custom' or sub == 'normal' then
		Choose('resourceStyle', string.upper(sub))
	elseif sub == 'scale' then
		-- percent; anything that is not a number is the default, a number outside 50 - 200 the nearest bound
		local percent = tonumber((string.gsub(arg, '%%', '')))
		Choose('resourceScale', Resource.ClampScale(percent and percent / 100 or nil))
	elseif sub == 'size' then
		local found
		for _, preset in ipairs(Theme.RESOURCE_PRESETS) do
			if preset[1] == arg then found = preset end
		end
		if not found then B.Print(Commands.RESOURCE_HELP) return end
		Choose('resourceScale', found[3])
	elseif sub == 'class' then
		local key
		for _, row in ipairs(Theme.RESOURCE_CLASSES) do
			if string.lower(row[1]) == arg or string.lower((string.gsub(row[3], ' ', ''))) == arg then key = row[2] end
		end
		if not key or (arg2 ~= 'on' and arg2 ~= 'off') then B.Print(Commands.RESOURCE_HELP) return end
		Choose(key, arg2 == 'on')
	elseif sub == 'combat' then
		-- "combat on": the bar is shown in combat only (hidden out of combat)
		if arg ~= 'on' and arg ~= 'off' then B.Print(Commands.RESOURCE_HELP) return end
		Choose('resourceCombatOnly', arg == 'on')
	elseif sub == 'splitpower' then
		-- off (the default): BANZAI's bar owns the power, the split Player frame is health only; on: it keeps its resource half
		if arg ~= 'on' and arg ~= 'off' then B.Print(Commands.RESOURCE_HELP) return end
		Choose('splitPower', arg == 'on')
	elseif sub == 'strip' then
		-- the primary power of a pip row: inside the frame's own trough, a small frame of the same art below, or off
		if arg == 'number' then
			if arg2 ~= 'on' and arg2 ~= 'off' then B.Print(Commands.RESOURCE_HELP) return end
			Resource.SetStrip(nil, arg2 == 'on')
		elseif Resource.STRIP_MODES[string.upper(arg)] then
			Resource.SetStrip(string.upper(arg))
		else
			B.Print(Commands.RESOURCE_HELP)
			return
		end
	elseif sub == 'reset' then
		Resource.ResetPosition()
	elseif sub ~= '' then
		B.Print(Commands.RESOURCE_HELP)
		return
	end
	for _, line in ipairs(Resource.Lines()) do B.Print(line) end
	if sub == '' then B.Print(Commands.RESOURCE_HELP) end
end

-- /banzaie frame ...: the unit frame layout (the same choice as APPEARANCE > UNIT FRAME LAYOUT). In combat the
-- choice is kept and laid out when combat ends (Options.Choose); nothing of a secure frame is touched here.
Commands.FRAME_HELP = '/banzai frame split | shotokan | ghost | shotokansplit | classic | opacity <5-40> | castbar above|below | emblem gap|touch | health class|banzai | fill slashes|clean|art | art class|neutral'
Commands.FRAME_WORDS = { split = 'SPLIT', shotokan = 'SHOTOKAN', ghost = 'GHOST', classic = 'CLASSIC', shotokansplit = 'SHOTOKANSPLIT' }
Commands.CAST_WORDS = { above = 'ABOVE', below = 'BELOW' }
Commands.GAP_WORDS = { gap = 'GAP', touch = 'TOUCH', touching = 'TOUCH' }
-- 1.1.0-dev12 the Player's bars: /banzaie frame health | fill | art <word> - { the intent key, its words }
Commands.BAR_WORDS = {
	health = { 'playerHealthColor', { class = 'CLASS', banzai = 'BANZAI', pink = 'BANZAI' } },
	fill = { 'playerBarFill', { slashes = 'WEAVE', slash = 'WEAVE', weave = 'WEAVE', clean = 'CLEAN', art = 'ART' } }, -- (1.1.0-dev15: weave is the slashes, art the slashes and the class art)
	art = { 'playerFrameArt', { class = 'CLASS', neutral = 'NEUTRAL', plain = 'NEUTRAL' } },
}
function Commands.Frame(rest)
	local sub, arg = string.match(string.lower(rest or ''), '^(%S*)%s*(%S*)')
	local style = Commands.FRAME_WORDS[sub]
	if style then
		if B.InCombat() then B.Print('in combat: the layout changes when combat ends') end
		ns.Options.Choose('frameStyle', style)
	elseif sub == 'opacity' then
		-- percent; anything that is not a number is the default, a number outside 5 - 40 the nearest bound
		local percent = tonumber((string.gsub(arg, '%%', '')))
		ns.Options.Choose('ghostOpacity', ns.Shotokan.ClampOpacity(percent and percent / 100 or nil))
	elseif sub == 'castbar' and Commands.CAST_WORDS[arg] then
		-- 1.1.0-dev9 Shotokan Split: the cast bar above the row or below it (kept in any layout; in combat: when it ends)
		if B.InCombat() then B.Print('in combat: the cast bar moves when combat ends') end
		ns.Options.Choose('shotokanCast', Commands.CAST_WORDS[arg])
		if not ns.Shotokan.IsSplit(ns.Intent.Get().frameStyle) then B.Print('the cast bar ' .. arg .. ' the row: kept for Shotokan Split (/banzai frame shotokansplit)') end
	elseif sub == 'emblem' and Commands.GAP_WORDS[arg] then
		-- 1.1.1-dev Shotokan Split: the frames at the emblem's edge with the 1.1.0 gap, or touching it (in combat: when it ends)
		if B.InCombat() then B.Print('in combat: the row changes when combat ends') end
		ns.Options.Choose('emblemGap', Commands.GAP_WORDS[arg])
		if not ns.Shotokan.IsSplit(ns.Intent.Get().frameStyle) then B.Print('the emblem gap: kept for Shotokan Split (/banzai frame shotokansplit)') end
	elseif Commands.BAR_WORDS[sub] and Commands.BAR_WORDS[sub][2][arg] then
		-- 1.1.0-dev12 the Player's health colour, the bars' fill, the frame art (BANZAI's own frames: in combat when it ends)
		if B.InCombat() then B.Print('in combat: the bars change when combat ends') end
		ns.Options.Choose(Commands.BAR_WORDS[sub][1], Commands.BAR_WORDS[sub][2][arg])
	elseif sub ~= '' then
		B.Print(Commands.FRAME_HELP)
		return
	end
	for _, line in ipairs(ns.Shotokan.Lines()) do B.Print(line) end
	if sub == '' then B.Print(Commands.FRAME_HELP) end
end

-- 1.1.0-dev10 /banzaie conquest | conquest weapon <amount> | conquest weapon off: the CONQUEST tooltip's weapon token
-- line. The game names no conquest threshold for a weapon token, so the number is the player's own.
Commands.CONQUEST_HELP = '/banzai conquest weapon <amount> | off: the season conquest a PvP weapon token needs (shown on the CONQUEST tooltip)'
function Commands.Conquest(rest)
	local sub, arg = string.match(string.lower(rest or ''), '^(%S*)%s*(.-)%s*$')
	if sub == 'weapon' and arg ~= '' then
		local L = ns.Theme.LIMITS.conquestWeapon
		local amount = (arg == 'off' or arg == 'none') and 0 or tonumber((string.gsub(arg, '[,%.%s]', '')))
		if not amount or amount ~= amount or amount < L[1] or amount > L[2] then
			B.Print('not an amount of conquest: ' .. arg .. ' (a whole number up to ' .. ns.InfoBar.Thousands(L[2]) .. ', or off)')
			return
		end
		ns.Options.Choose('conquestWeapon', math.floor(amount))
	elseif sub ~= '' and sub ~= 'weapon' then
		B.Print(Commands.CONQUEST_HELP)
		return
	end
	local weapon = ns.Intent.Get().conquestWeapon
	local ok, info = pcall(function() return C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(1602) end)
	for _, line in ipairs(ns.InfoBar.ConquestLines(ok and info or nil, weapon)) do
		if line[2] then B.Print(line[1] .. ': ' .. line[2]) end
	end
	if not (weapon and weapon > 0) then B.Print(Commands.CONQUEST_HELP) end
end

-- 1.1.0-dev11 /banzaie target ...: the choices of APPEARANCE > TARGET VISIBILITY (Options.Choose: one implementation)
Commands.TARGET_HELP = '/banzai target on | off | test | scale <100-200> | alpha <20-100> | glow white|gold|lime|magenta|cyan|red | arrow on|off | arrowstyle chevron|arrowhead|classic | plates on|off | height <12-40> | arena on|off'
local function Percent(arg, limit)
	local percent = tonumber((string.gsub(arg or '', '%%', '')))
	if not percent or percent ~= percent then return nil end
	return math.max(limit[1], math.min(limit[2], percent / 100))
end
function Commands.TargetLines()
	local intent = ns.Intent.Get()
	local glow = ns.Theme.TARGET_GLOWS[intent.targetGlow] or ns.Theme.TARGET_GLOWS[ns.Theme.TARGET_GLOW_DEFAULT]
	return {
		'Target visibility: ' .. (intent.targetFocus and 'ON' or 'off') .. '  (BANZAI\'s marker: on EllesmereUI\'s plate, else on the game\'s own nameplate; arena enemy frames: the game\'s own)',
		string.format('Target nameplate %d %%, every other nameplate %d %% while there is a target, health bar height %d', math.floor(intent.targetScale * 100 + 0.5), math.floor(intent.nonTargetAlpha * 100 + 0.5), intent.plateHeight),
		'Glow: ' .. glow.label .. ', arrow ' .. (intent.targetArrow and 'on' or 'off') .. ', arena enemy frames ' .. (intent.arenaHighlight and 'on' or 'off'),
		-- 1.1.0-dev14 the arrow's look; the game's enemy nameplates and whether Apply BANZAI turns them on
		'Arrow style: ' .. ns.Theme.TARGET_ARROWS[ns.Target.ArrowStyle(intent)].label .. '; ' .. ns.Target.PlatesLine() .. '; Apply BANZAI turns them on: ' .. (intent.enemyPlates and 'yes' or 'no'),
	}
end
function Commands.Target(rest)
	local Choose, L = ns.Options.Choose, ns.Theme.LIMITS
	local sub, arg = string.match(string.lower(rest or ''), '^(%S*)%s*(%S*)')
	local function Switch(key)
		if arg ~= 'on' and arg ~= 'off' then B.Print(Commands.TARGET_HELP) return false end
		Choose(key, arg == 'on')
		return true
	end
	if sub == 'test' then
		-- 1.1.0-dev13 one live look proves where the marker stands (Target.TestLines)
		for _, line in ipairs(ns.Target.TestLines()) do B.Print(line) end
		return
	elseif sub == 'on' or sub == 'off' then
		Choose('targetFocus', sub == 'on')
	elseif sub == 'scale' or sub == 'alpha' then
		local key = (sub == 'scale') and 'targetScale' or 'nonTargetAlpha'
		local value = Percent(arg, L[key])
		if not value then B.Print(Commands.TARGET_HELP) return end
		Choose(key, value)
	elseif sub == 'height' then
		local value = tonumber(arg)
		if not value or value ~= value then B.Print(Commands.TARGET_HELP) return end
		Choose('plateHeight', math.max(L.plateHeight[1], math.min(L.plateHeight[2], math.floor(value + 0.5))))
	elseif sub == 'glow' or sub == 'color' or sub == 'colour' then
		if not ns.Theme.TARGET_GLOWS[string.upper(arg)] then B.Print(Commands.TARGET_HELP) return end
		Choose('targetGlow', string.upper(arg))
	elseif sub == 'arrow' then
		if not Switch('targetArrow') then return end
	elseif sub == 'arrowstyle' or sub == 'style' then
		-- 1.1.0-dev14 the arrow's look: chevron (the default), arrowhead, classic (dev13's block arrow)
		if not ns.Target.ARROWS[string.upper(arg)] then B.Print(Commands.TARGET_HELP) return end
		Choose('targetArrowStyle', string.upper(arg))
	elseif sub == 'plates' then
		-- 1.1.0-dev14 whether Apply BANZAI turns the game's enemy nameplates on (out of combat)
		if not Switch('enemyPlates') then return end
	elseif sub == 'arena' then
		if not Switch('arenaHighlight') then return end
	elseif sub ~= '' then
		B.Print(Commands.TARGET_HELP)
		return
	end
	ns.Target.Update() -- BANZAI's own rings follow at once; EllesmereUI's plates after the reload it is offered
	for _, line in ipairs(Commands.TargetLines()) do B.Print(line) end
	if sub == '' then B.Print(Commands.TARGET_HELP) end
end

-- 1.1.0-dev11 /banzaie meter ...: reset now, the automatic reset, Details windows 3 and up
Commands.METER_HELP = '/banzai meter reset | autoreset on|off | extra on|off'
function Commands.Meter(rest)
	local sub, arg = string.match(string.lower(rest or ''), '^(%S*)%s*(%S*)')
	if sub == 'reset' then
		ns.Match.Reset('by hand', true)
		return
	elseif sub == 'autoreset' or sub == 'extra' then
		if arg ~= 'on' and arg ~= 'off' then B.Print(Commands.METER_HELP) return end
		ns.Options.Choose((sub == 'autoreset') and 'meterAutoReset' or 'meterExtraWindows', arg == 'on')
	elseif sub ~= '' then
		B.Print(Commands.METER_HELP)
		return
	end
	for _, line in ipairs(ns.Match.Lines()) do B.Print(line) end
	if sub == '' then B.Print(Commands.METER_HELP) end
end

function Commands.Run(message)
	-- 1.1.1-dev refused at login (Core: B.RefusedBeside): /banzaie does nothing but say why
	if B.refused then
		B.Print(B.RefusedLine(B.refused))
		return
	end
	local word = string.lower(string.match(message or '', '^%s*(%S*)') or '')
	if word == 'status' then
		for _, line in ipairs(Commands.StatusLines()) do B.Print(line) end
	elseif word == 'apply' then
		Commands.DoApply()
	elseif word == 'restore' then
		Commands.DoRestore()
	elseif word == 'remove' then
		Commands.DoRemove()
	elseif word == 'check' then
		Commands.DoCheck()
	elseif word == 'diag' or word == 'diagnostics' then
		for _, line in ipairs(Commands.DiagLines()) do B.Print(line) end
	elseif word == 'minimap' then
		for _, line in ipairs(ns.Collector.Lines()) do B.Print(line) end
	elseif word == 'frame' or word == 'layout' then
		Commands.Frame(string.match(message or '', '^%s*%S+%s*(.-)%s*$') or '')
	elseif word == 'resource' then
		Commands.Resource(string.match(message or '', '^%s*%S+%s*(.-)%s*$') or '')
	elseif word == 'target' then
		Commands.Target(string.match(message or '', '^%s*%S+%s*(.-)%s*$') or '')
	elseif word == 'meter' or word == 'meters' then
		Commands.Meter(string.match(message or '', '^%s*%S+%s*(.-)%s*$') or '')
	elseif word == 'forever' then
		-- 1.2.0 WoW Forever: every feature, on or off on that client, and why
		for _, line in ipairs(ns.Forever.Lines()) do B.Print(line) end
	elseif word == 'conquest' then
		Commands.Conquest(string.match(message or '', '^%s*%S+%s*(.-)%s*$') or '')
	elseif word == 'reloadprompt' then
		Commands.ReloadPromptCommand(string.match(message or '', '^%s*%S+%s*(.-)%s*$') or '')
	elseif word == 'switch' then
		-- 1.1.2-dev this character's UI: BANZAI or Saybrr (Setup.lua; this character only, out of combat, one reload)
		ns.Setup.Command()
	elseif word == 'autoapply' then
		-- 1.1.2-dev the automatic setup at login (on by default; off: Apply BANZAI by hand, as 1.1.1)
		ns.Setup.AutoCommand(string.match(message or '', '^%s*%S+%s*(.-)%s*$') or '')
	elseif word == 'sync' then
		-- /banzaie sync | sync save | sync preview [text] | sync take [text] | sync rollback | sync text
		local Sync = ns.Sync
		local sub, rest = string.match(message or '', '^%s*%S+%s+(%S+)%s*(.-)%s*$')
		sub = string.lower(sub or '')
		local function Set()
			if rest and rest ~= '' then
				local payload, err = Sync.Decode(rest)
				if not payload then B.Print('the text: ' .. tostring(err)) end
				return payload
			end
			local master = Sync.Master()
			if not master then B.Print('no master set is saved yet (/banzaie sync save)') end
			return master and master.payload
		end
		if sub == 'save' then
			Sync.SaveMaster()
			B.Print('the master set is saved')
		elseif sub == 'preview' then
			local payload = Set()
			if payload then for _, line in ipairs(Sync.Lines(Sync.Preview(payload))) do B.Print(line) end end
		elseif sub == 'take' then
			local payload = Set()
			if payload then
				local ok, report = Sync.Apply(payload)
				B.Print(ok and ('taken: ' .. report.taken .. ' choices (/banzaie sync rollback returns the ones before)') or tostring(report.error))
				if ok and report.reload then Commands.OfferReload('The BANZAI look changed. Reload the interface to see it on EllesmereUI\'s frames.') end
			end
		elseif sub == 'rollback' then
			local ok, back = Sync.Rollback()
			B.Print(ok and ('rolled back: ' .. back .. ' choices returned') or tostring(back))
		elseif sub == 'text' then
			B.Print(Sync.Encode())
		else
			for _, line in ipairs(Sync.StatusLines()) do B.Print(line) end
			B.Print('/banzaie sync save | preview [text] | take [text] | rollback | text')
		end
	elseif word == 'preview' then
		-- /banzaie preview | preview all | preview hide | preview <sample> (the unit frame preview: sample frames)
		local P = ns.Preview
		local sub = string.lower(string.match(message or '', '^%s*%S+%s+(%S+)') or '')
		if sub == '' or sub == 'all' then
			P.ShowAll()
		elseif sub == 'hide' or sub == 'off' then
			P.HideAll()
		else
			local found
			for key in pairs(P.LABELS) do
				if string.lower(key) == sub then found = key end
			end
			if found then P.Show(found, not P.IsShown(found)) else B.Print('/banzai preview all | hide | player | target | targettarget | focus | pet | party | raid | arenaallies | arenaenemies | boss | targetnpc | nameplate') end
		end
	elseif word == 'fonts' then
		ns.Preview.ShowFontWindow()
	elseif word == 'afk' then
		ns.AFK.Preview()
	elseif word == 'refresh' then
		if not ns.Presentation.Refresh('command') then B.Print('in combat: BANZAI\'s surfaces are laid out when combat ends') end
	elseif word == '' or word == 'options' or word == 'config' then
		if not ns.Options.Open() then
			for _, line in ipairs(Commands.StatusLines()) do B.Print(line) end
			B.Print('/banzai apply | restore | remove | status | check | diag | minimap | sync | preview | fonts | afk | refresh | resource | frame | conquest | reloadprompt | switch | autoapply | forever')
		end
	else
		B.Print('/banzai apply | restore | remove | status | check | diag | minimap | sync | preview | fonts | afk | refresh | resource | frame | conquest | reloadprompt | switch | autoapply | forever')
	end
end

-- /banzaie always. /banzai belongs to whichever BANZAI product is loaded: BANZAI UI for ElvUI registers it
-- as SlashCmdList.BANZAI, and loads after this addon, so the question is asked at login (Commands.Claim).
_G.SLASH_BANZAIELLESMERE1 = '/banzaie'
_G.SlashCmdList = _G.SlashCmdList or {}
_G.SlashCmdList.BANZAIELLESMERE = function(message) Commands.Run(message) end

function Commands.OwnsBanzai()
	return not (E.AddOnLoaded('BushidoPrivateRestore') or _G.SlashCmdList.BANZAI ~= nil)
end

-- BANZAI's public settings entry, BanzaiOpenSettings(page): what the BANZAI half of BanzaiSland's launcher
-- calls (its Launcher.lua: present = the global is a function; absent = "BANZAI UI is not installed.").
-- BANZAI UI for ElvUI defines it for its own settings; where that is not loaded, this addon answers it
-- with the BANZAI page in EllesmereUI's options (or the status in chat, when there is no page).
function Commands.OpenSettings(page)
	local name = (type(page) == 'string') and string.upper(page) or nil
	local known = false
	for _, p in ipairs(ns.Options.PAGES) do
		if p == name then known = true end
	end
	if ns.Options.Open(known and name or 'HOME') then return true end
	for _, line in ipairs(Commands.StatusLines()) do B.Print(line) end
	B.Print('/banzai apply | restore | remove | status | check')
	return true
end

function Commands.Claim()
	if Commands.OwnsBanzai() then
		_G.SLASH_BANZAIELLESMERE2 = '/banzai'
		if _G.BanzaiOpenSettings == nil then _G.BanzaiOpenSettings = Commands.OpenSettings end
		return true
	end
	_G.SLASH_BANZAIELLESMERE2 = nil
	return false
end
