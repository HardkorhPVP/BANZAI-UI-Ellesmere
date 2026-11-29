--[[
	BANZAI UI - EllesmereUI edition - Commands.lua

	/banzai (and always /banzaie):
	  /banzai            the BANZAI page in EllesmereUI's options (or the status, when there is no page)
	  /banzai status     version, prerequisites, what is applied
	  /banzai apply      Apply BANZAI
	  /banzai restore    Restore Pre-Banzai
	  /banzai remove     after a restore: delete BANZAI's EllesmereUI profile
	  /banzai check      how much of BANZAI is in place / how much of the baseline came back

	The same actions and texts serve the options page (Options.lua): one implementation, two doors.
]]
local _, ns = ...
local B, E, Apply, Intent, Island, Media, Preflight, Theme = ns.B, ns.Ellesmere, ns.Apply, ns.Intent, ns.Island, ns.Media, ns.Preflight, ns.Theme

local Commands = {}
ns.Commands = Commands

Commands.RELOAD_POPUP = 'BANZAI_ELLESMERE_RELOAD'

-- "Reload now / Later": a reload builds EllesmereUI's frames from the profile that was just made active
function Commands.OfferReload(text)
	local dialogs = _G.StaticPopupDialogs
	if not (dialogs and _G.StaticPopup_Show) then
		B.Print(text .. ' Type /reload.')
		return
	end
	dialogs[Commands.RELOAD_POPUP] = dialogs[Commands.RELOAD_POPUP] or {
		text = '%s',
		button1 = 'Reload now',
		button2 = 'Later',
		OnAccept = function() if _G.ReloadUI then _G.ReloadUI() end end,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}
	_G.StaticPopup_Show(Commands.RELOAD_POPUP, text)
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
	lines[#lines + 1] = 'Look: ' .. Theme.BAR_TEXTURES[intent.barTexture].label .. ', ' .. Theme.DISPLAY_FACE_LABELS[intent.displayFace]
		.. ', border ' .. Theme.BORDERS[intent.panelBorder].label .. ', material ' .. Theme.MATERIALS[intent.panelBackground].label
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
	local s = Apply.Status()
	lines[#lines + 1] = 'State: ' .. tostring(s.status) .. ', applied by ' .. tostring(s.appliedVersion or '-') .. ', refreshes ' .. ns.Presentation.refreshes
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

function Commands.Run(message)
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
			B.Print('/banzai apply | restore | remove | status | check | diag | minimap | sync | preview | fonts | afk | refresh')
		end
	else
		B.Print('/banzai apply | restore | remove | status | check | diag | minimap | sync | preview | fonts | afk | refresh')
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
