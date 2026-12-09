--[[
	BANZAI UI - EllesmereUI edition - Preflight.lua

	What must be true before Apply BANZAI writes anything. Preflight reads only; a check that fails stops
	Apply before any state - BANZAI's or EllesmereUI's - is written, and says exactly what is missing.
	BANZAI never installs, enables or loads a prerequisite itself.

	Each check: { id, status, text }
	  READY     as BANZAI needs it
	  MISSING   required and not there: Apply refuses
	  BLOCKED   there, but not now (combat): Apply refuses
	  WARN      Apply goes ahead; the text says what to expect
	  INFO      nothing to do with Apply; shown for the record
]]
local _, ns = ...
local B, E, Media, Theme = ns.B, ns.Ellesmere, ns.Media, ns.Theme

local Preflight = {}
ns.Preflight = Preflight

Preflight.ORDER = { 'ellesmere', 'version', 'functions', 'saved', 'unitframes', 'media', 'weave', 'combat', 'raidframes', 'scale', 'meter', 'specprofiles', 'conflicts', 'plugin' }

local function UnitTables()
	local store = E.ModuleStore('uf')
	if not store then return false, 'no Unit Frames settings in the active EllesmereUI profile' end
	local missing = {}
	for _, unit in ipairs(ns.Mapping.UNITS) do
		if type(store[unit]) ~= 'table' then missing[#missing + 1] = unit end
	end
	if #missing > 0 then return false, 'Unit Frames settings have no table for: ' .. table.concat(missing, ', ') end
	return true
end

function Preflight.Run()
	local checks, byId = {}, {}
	local function Add(id, status, text)
		local c = { id = id, status = status, text = text }
		checks[#checks + 1] = c
		byId[id] = c
	end

	local present = E.Global() ~= nil
	if present then
		Add('ellesmere', 'READY', 'EllesmereUI is loaded')
	else
		Add('ellesmere', 'MISSING', 'EllesmereUI is not loaded: install and enable EllesmereUI (BANZAI does not install it)')
	end

	if present then
		local version, major = E.Version(), E.MajorVersion()
		if not version then
			Add('version', 'WARN', 'EllesmereUI does not report a version (tested with ' .. E.TESTED.version .. ')')
		elseif major ~= E.TESTED.major then
			Add('version', 'WARN', 'EllesmereUI ' .. version .. ': this version was built against ' .. E.TESTED.version)
		else
			Add('version', 'READY', 'EllesmereUI ' .. version)
		end

		local missing = {}
		for _, fn in ipairs(E.REQUIRED_FUNCTIONS) do
			if not E.Has(fn) then missing[#missing + 1] = 'EllesmereUI.' .. fn end
		end
		if #missing > 0 then
			Add('functions', 'MISSING', 'this EllesmereUI lacks: ' .. table.concat(missing, ', '))
		else
			Add('functions', 'READY', 'profile and font functions present')
		end

		local active = E.SavedRoot() and E.ActiveProfile()
		if active then
			Add('saved', 'READY', 'active EllesmereUI profile: ' .. active)
		else
			Add('saved', 'MISSING', 'EllesmereUI has no saved settings yet (no active profile): log in once with EllesmereUI enabled')
		end

		if not E.AddOnLoaded(E.FOLDERS.uf) then
			Add('unitframes', 'MISSING', 'EllesmereUI Unit Frames (EllesmereUIUnitFrames) is not loaded: enable it')
		else
			local ok, why = UnitTables()
			if ok then Add('unitframes', 'READY', 'Unit Frames: Player, Target and Focus settings found')
			else Add('unitframes', 'MISSING', why) end
		end

		if E.AddOnLoaded(E.FOLDERS.rf) and E.ModuleStore('rf') then
			Add('raidframes', 'READY', 'Raid & Party Frames: the health material can follow')
		else
			Add('raidframes', 'INFO', 'Raid & Party Frames is not loaded: party / raid are left alone')
		end

		-- the composition is written in EllesmereUI's units: its UI scale must be known
		local scale = E.UIScale()
		if scale then
			Add('scale', 'READY', string.format('UI scale %.4f: the BANZAI composition can be written (design scale %s)', scale, tostring(Theme.DESIGN_SCALE)))
		else
			Add('scale', 'WARN', 'the UI scale is not known: the look is applied, sizes and places are left as they are')
		end

		-- one meter: Details when it is loaded (EllesmereUI's own is then hidden), otherwise EllesmereUI's
		if E.AddOnLoaded('Details') then
			Add('meter', 'INFO', 'Details is loaded: it is the DAMAGE / HEALING meter (EllesmereUI\'s own meter is hidden in the BANZAI profile)')
		elseif E.AddOnLoaded(E.FOLDERS.dm) then
			Add('meter', 'INFO', 'Details is not loaded: EllesmereUI\'s meter stands in the DAMAGE chassis (BANZAI\'s meter is Details)')
		else
			Add('meter', 'INFO', 'no meter is loaded: the DAMAGE / HEALING chassis is not shown')
		end

		if E.SpecProfilesAssigned() then
			Add('specprofiles', 'WARN', 'EllesmereUI profiles are assigned to specialisations: a spec change will switch away from the BANZAI profile')
		else
			Add('specprofiles', 'READY', 'no profile is tied to a specialisation')
		end

		if E.Has('RegisterPlugin') then Add('plugin', 'READY', 'EllesmereUI plugin page available')
		else Add('plugin', 'INFO', 'this EllesmereUI has no plugin pages: BANZAI is driven by /banzai') end
	end

	if Media.LSM() and Media.Register() then
		Add('media', 'READY', 'BANZAI media registered with LibSharedMedia')
	else
		Add('media', 'MISSING', 'LibSharedMedia-3.0 is not available (EllesmereUI embeds it): the BANZAI textures and font cannot be offered')
	end

	if Media.BarTextureKey('WEAVE') == 'WEAVE' then
		Add('weave', 'READY', 'BANZAI Weave can be drawn')
	else
		Add('weave', 'WARN', 'the client refuses a BANZAI Weave file: ' .. Theme.BAR_TEXTURES[Theme.BAR_TEXTURE_FALLBACK].label .. ' will be used')
	end

	if B.InCombat() then
		Add('combat', 'BLOCKED', 'in combat: Apply and Restore wait until combat ends')
	else
		Add('combat', 'READY', 'out of combat')
	end

	-- the frame frameworks of Conflicts.lua (the one list; the deployment reads the same file): each named once
	local loaded, said = {}, {}
	for _, addon in ipairs(ns.Conflicts.ADDONS) do
		if not said[addon.label] and E.AddOnLoaded(addon.folder) then
			said[addon.label] = true
			loaded[#loaded + 1] = addon.label
		end
	end
	if #loaded > 0 then
		Add('conflicts', 'WARN', 'also loaded: ' .. table.concat(loaded, ', ') .. '. Two frameworks draw two sets of frames')
	else
		Add('conflicts', 'READY', 'no other frame framework loaded')
	end

	local ready = true
	for _, c in ipairs(checks) do
		if c.status == 'MISSING' or c.status == 'BLOCKED' then ready = false end
	end
	-- in the fixed order of the status page
	local ordered = {}
	for _, id in ipairs(Preflight.ORDER) do
		if byId[id] then ordered[#ordered + 1] = byId[id] end
	end
	return { ready = ready, checks = ordered, byId = byId }
end

-- the reasons Apply would refuse, as one list of texts (empty when ready)
function Preflight.Blockers(result)
	local out = {}
	for _, c in ipairs(result.checks) do
		if c.status == 'MISSING' or c.status == 'BLOCKED' then out[#out + 1] = c.text end
	end
	return out
end

Preflight.COLORS = { READY = 'ff58ff4d', MISSING = 'ffff4d4d', BLOCKED = 'ffffb300', WARN = 'ffffb300', INFO = 'ff9aa0aa' }
function Preflight.Line(check)
	return '|c' .. (Preflight.COLORS[check.status] or 'ffffffff') .. check.status .. '|r  ' .. check.text
end
