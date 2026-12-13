--[[
	BANZAI UI - EllesmereUI edition - Core.lua

	The BANZAI look on EllesmereUI. EllesmereUI is the framework (its own unit frames, cast bars, profiles,
	fonts and textures); BANZAI is the visual identity, given to it through what EllesmereUI supports:
	LibSharedMedia media, its saved settings, its profile functions and its plugin page. No EllesmereUI file
	is changed and none of its functions is replaced or hooked.

	Two kinds of state, kept apart (BanzaiEllesmereDB):
	  intent   BANZAI's own semantic choices - bar texture, display font, border style, material, cast bar.
	           Nothing in it names an EllesmereUI key. This is what Character Sync will carry.
	  state    what was done to EllesmereUI on this account - the profile that was active before BANZAI
	           (Restore Pre-Banzai goes back to it), the BANZAI profile's name, the ledger of what was written.

	Files: Theme (the BANZAI tokens), Intent (the choices and their limits), Media (LibSharedMedia),
	Ellesmere (the only file that touches EllesmereUI), Forever (1.2.0: WoW Forever), Preflight, Mapping (intent -> EllesmereUI settings,
	a pure function), Apply (Apply BANZAI / Restore Pre-Banzai), Island (BanzaiSland), Options, Commands.
]]
local ADDON, ns = ...

local B = {}
ns.B = B
_G.BanzaiEllesmere = B

B.ADDON = ADDON
B.VERSION = '1.2.0'
B.PRODUCT = 'BANZAI UI - EllesmereUI edition'
B.NAME = 'BANZAI Ellesmere'
B.CHANNEL = string.find(B.VERSION, '-dev', 1, true) and 'PRIVATE PROOF' or (string.find(B.VERSION, '-RC', 1, true) and 'RELEASE CANDIDATE' or 'release')
B.SCHEMA = 1
B.PROFILE = 'BANZAI' -- the EllesmereUI profile BANZAI lives in (the user's own profiles are never written)
B.ns = ns

function B.Title()
	return B.NAME .. ' ' .. B.VERSION .. ((B.CHANNEL ~= 'release') and (' (' .. B.CHANNEL .. ')') or '')
end

function B.Print(text)
	print('|cff9cff4dBANZAI|r ' .. tostring(text))
end

-- The saved table, made whole. intent: Intent.lua brings every value into its limits; state: Apply.lua.
function B.DB()
	local db = _G.BanzaiEllesmereDB
	if type(db) ~= 'table' then
		db = {}
		_G.BanzaiEllesmereDB = db
	end
	if type(db.intent) ~= 'table' then db.intent = {} end
	if type(db.state) ~= 'table' then db.state = {} end
	if type(db.sync) ~= 'table' then db.sync = {} end -- Sync.lua: the master set, the backup before the last sync
	db.schema = B.SCHEMA
	-- 1.1.0-dev4: the meter rows' default is BANZAI Weave. A saved "BANZAI Current" from before was the old default,
	-- not a choice: it becomes the new default once (choosing BANZAI Current afterwards stays).
	if db.meterDefault ~= 2 then
		if db.intent.detailsStyle == 'CURRENT' then db.intent.detailsStyle = nil end
		db.meterDefault = 2
	end
	B.MigrateBars(db)
	return db
end

-- 1.1.0-dev14 THE PLAYER BARS' DEFAULTS, ONCE. On the live client (Darrenshuntr, Darrendemon, 2026-12-07) the dev12
-- fix never showed: the ACCOUNT-wide intent held playerBarFill = 'ART' (written before dev14 - by `/banzaie frame fill
-- art`, the dev12 live checklist's item 6, or the options page; dev12 and dev13 kept no record of which), and with it
-- Shotokan.lua and Resource.lua draw the slash sheet over the health fill and the class art's painted resource fill on
-- EVERY character. A value an earlier version stored is brought to the dev12 default once, said in chat at login. A
-- choice made since (/banzaie frame, the options page: db.barChoices) is never touched.
-- 1.1.0-dev15 THE SLASHES ARE THE DEFAULT AGAIN (Darren, 2026-12-07, on dev14: "the slashed textured bars in the unit
-- frames should be default"). The new marker 15 runs the same rule once more: a fill no choice of the player's put
-- there (barChoices) - dev14's migration wrote CLEAN into every account that had ART, and Intent.Normalize stores the
-- default of the day in every other - becomes the slashed default; a choice recorded in db.barChoices is kept.
B.BARS_DEFAULT = 15
B.BAR_DEFAULTS = { { 'playerBarFill', 'WEAVE' }, { 'playerHealthColor', 'CLASS' } }
function B.MigrateBars(db)
	if db.barsDefault == B.BARS_DEFAULT then return nil end
	local chosen = (type(db.barChoices) == 'table') and db.barChoices or {}
	local moved = {}
	for _, row in ipairs(B.BAR_DEFAULTS) do
		local key, want = row[1], row[2]
		local had = db.intent[key]
		if had ~= nil and had ~= want and not chosen[key] then
			db.intent[key] = want
			moved[#moved + 1] = { key = key, from = had, to = want }
		end
	end
	db.barsDefault = B.BARS_DEFAULT
	if #moved > 0 then B.barsMoved = moved end
	return moved
end

-- the line said at login when the defaults were brought back (nil: nothing was)
function B.BarsMovedLine()
	local moved = B.barsMoved
	if not moved then return nil end
	local Theme, parts = ns.Theme, {}
	for _, m in ipairs(moved) do
		local source = (m.key == 'playerBarFill') and Theme.BAR_FILLS or Theme.HEALTH_COLORS
		local from = source[m.from] and source[m.from].label or tostring(m.from)
		parts[#parts + 1] = ((m.key == 'playerBarFill') and 'fill ' or 'health colour ') .. from .. ' -> ' .. source[m.to].label
	end
	return B.VERSION .. ': the Player health bar is slashed in the class colour again - the BANZAI default (' .. table.concat(parts, ', ') .. '). Your own choice is kept from now on: /banzai frame fill clean | art | health banzai.'
end

function B.InCombat()
	return (InCombatLockdown and InCombatLockdown()) and true or false
end

-- a shallow-recursive copy of plain data (colours, small tables)
function B.Copy(value)
	if type(value) ~= 'table' then return value end
	local out = {}
	for k, v in pairs(value) do out[k] = B.Copy(v) end
	return out
end

-- plain-data equality (what a ledger compares)
function B.Same(a, b)
	if type(a) ~= type(b) then return false end
	if type(a) ~= 'table' then return a == b end
	for k, v in pairs(a) do
		if not B.Same(v, b[k]) then return false end
	end
	for k in pairs(b) do
		if a[k] == nil then return false end
	end
	return true
end

-- 1.1.0-dev5 unit events for the named units only: the client then never wakes BANZAI for anyone else's health,
-- power, auras or casts (in a city that is hundreds of events a second). A client without RegisterUnitEvent, or
-- an event it refuses that way: the plain event, as before (every handler still checks the unit).
function B.RegisterUnitEvents(frame, list, ...)
	for _, event in ipairs(list) do
		if not (frame.RegisterUnitEvent and pcall(frame.RegisterUnitEvent, frame, event, ...)) then pcall(frame.RegisterEvent, frame, event) end
	end
end

-- Work that must wait for the end of combat: one frame of BANZAI's own, one pending job per key.
do
	local pending, order = {}, {}
	local frame
	function B.AfterCombat(key, fn)
		if not B.InCombat() then
			fn()
			return true
		end
		if not pending[key] then order[#order + 1] = key end
		pending[key] = fn
		if not frame then
			frame = CreateFrame('Frame')
			frame:SetScript('OnEvent', function(self)
				self:UnregisterEvent('PLAYER_REGEN_ENABLED')
				local jobs, keys = pending, order
				pending, order = {}, {}
				for _, k in ipairs(keys) do
					local ok, err = pcall(jobs[k])
					if not ok then B.Print('could not finish ' .. tostring(k) .. ': ' .. tostring(err)) end
				end
			end)
		end
		frame:RegisterEvent('PLAYER_REGEN_ENABLED')
		return false
	end
	function B.PendingAfterCombat(key) return pending[key] ~= nil end
end

-- 1.1.1-dev the label of a loaded suite BANZAI refuses to run beside (Conflicts.REFUSE), or nil
function B.RefusedBeside()
	local C, E = ns.Conflicts, ns.Ellesmere
	if not (C and C.REFUSE and C.ADDONS and E and E.AddOnLoaded) then return nil end
	for _, entry in ipairs(C.ADDONS) do
		if C.REFUSE[entry.folder] and E.AddOnLoaded(entry.folder) then return entry.label end
	end
	return nil
end
function B.RefusedLine(label)
	return 'does not load beside ' .. tostring(label) .. ': both dress the same EllesmereUI frames. Disable one of the two and /reload.'
end

-- Start-up: the media first (EllesmereUI resolves "sm:" textures and fonts by name when it builds its
-- frames), the settings page when EllesmereUI is there, and a line in chat for a private build.
do
	local events = CreateFrame('Frame')
	events:RegisterEvent('ADDON_LOADED')
	events:RegisterEvent('PLAYER_LOGIN')
	events:SetScript('OnEvent', function(_, event, name)
		if event == 'ADDON_LOADED' then
			if name ~= ADDON then return end
			B.DB()
			ns.Intent.Normalize(B.DB().intent)
			ns.Media.Register()
			-- 1.1.2-dev BANZAI's profile active again before EllesmereUI's modules read their settings (Setup.lua): another
			-- UI or character left another one active - EllesmereUI keeps one active profile for the whole account
			local ok, err = pcall(ns.Setup.Early)
			if not ok then ns.Setup.early = { ok = false, err = tostring(err) } end
		elseif event == 'PLAYER_LOGIN' then
			-- 1.1.1-dev a suite BANZAI refuses to run beside (Conflicts.REFUSE): nothing of BANZAI starts, one line says why
			local refused = B.RefusedBeside()
			if refused then
				B.refused = refused
				B.Print(B.RefusedLine(refused))
				return
			end
			ns.Media.Register() -- again: a no-op when it is done, the whole of it when LibSharedMedia came late
			ns.Commands.Claim() -- /banzai, unless BANZAI UI for ElvUI is loaded and has it
			ns.Options.Register()
			-- 1.1.0-dev14 the Player bars' defaults brought back once (B.MigrateBars): said once, in chat
			local moved = B.BarsMovedLine()
			if moved then
				B.Print(moved)
				B.barsMoved = nil
			end
			ns.Apply.OnLogin()
			-- 1.1.2-dev every character with no command: the first setup and its one question, the BANZAI / Saybrr question
			ns.Setup.Login()
		end
	end)
end
