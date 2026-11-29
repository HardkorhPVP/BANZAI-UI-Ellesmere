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
	Ellesmere (the only file that touches EllesmereUI), Preflight, Mapping (intent -> EllesmereUI settings,
	a pure function), Apply (Apply BANZAI / Restore Pre-Banzai), Island (BanzaiSland), Options, Commands.
]]
local ADDON, ns = ...

local B = {}
ns.B = B
_G.BanzaiEllesmere = B

B.ADDON = ADDON
B.VERSION = '1.0.1'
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
	return db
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
		elseif event == 'PLAYER_LOGIN' then
			ns.Media.Register() -- again: a no-op when it is done, the whole of it when LibSharedMedia came late
			ns.Commands.Claim() -- /banzai, unless BANZAI UI for ElvUI is loaded and has it
			ns.Options.Register()
			ns.Apply.OnLogin()
		end
	end)
end
