--[[
	BANZAI UI - EllesmereUI edition - Island.lua

	BanzaiSland coexistence. BanzaiSland is its own product with its own settings, fonts, materials and
	launcher; this addon reads whether it is there and touches nothing of it.

	The contract (tests/ellesmere/test_island.lua holds this addon to it):
	  - no write to BanzaiSlandDB / BanzaiSlandCharDB or to any BanzaiSland global
	  - no launcher of BANZAI Ellesmere's own: no minimap button, no LibDataBroker object, no addon
	    compartment entry, no frame at the top centre - BanzaiSland keeps the launcher and the top centre
	  - /banzai belongs to whichever BANZAI product is loaded: this addon takes it only when BANZAI UI for
	    ElvUI is not loaded, and always answers /banzaie
	  - the same goes for BanzaiOpenSettings, BANZAI's public settings entry, which the BANZAI half of
	    BanzaiSland's launcher calls: this addon answers it only when BANZAI UI for ElvUI is not loaded
	    (Commands.lua), so the launcher opens the BANZAI page instead of saying BANZAI UI is not installed
	  - BanzaiSland already knows EllesmereUI (its Movers.lua registers an EllesmereUI unlock-mode mover, its
	    Seals.lua looks for EllesmereUIUnitFrames_Player first), so its position is its own business under
	    either framework
	  - the two share LibSharedMedia names by design: one "BANZAI Weave", one "BANZAI Smooth"
]]
local _, ns = ...
local E = ns.Ellesmere

local Island = {}
ns.Island = Island

Island.ADDON = 'BanzaiSland'

function Island.Loaded()
	return E.AddOnLoaded(Island.ADDON)
end

function Island.Version()
	local meta = _G.C_AddOns and _G.C_AddOns.GetAddOnMetadata
	if not meta then return nil end
	local ok, version = pcall(meta, Island.ADDON, 'Version')
	return (ok and type(version) == 'string' and version ~= '') and version or nil
end

-- 1.2.0 BanzaiSland ships in the same download (Darren's decision D-A of 2026-12-12: its own folder, byte for byte its
-- release tree's bundle copy, 1.1.0). What BANZAI reads of it is its public API only (BanzaiSlandAPI: GetAddonVersion,
-- HostsBanzaiLauncher - the launcher hand-off, Branding.Hosted); nothing of it is written.
Island.BUNDLED = '1.1.0'
function Island.API()
	local api = _G.BanzaiSlandAPI
	return (type(api) == 'table') and api or nil
end
-- the version BanzaiSland's own API says (nil: it says none)
function Island.APIVersion()
	local api = Island.API()
	if not (api and type(api.GetAddonVersion) == 'function') then return nil end
	local ok, version = pcall(api.GetAddonVersion)
	return (ok and type(version) == 'string' and version ~= '') and version or nil
end
-- true / false as BanzaiSland says; nil when it cannot say
function Island.HostsLauncher()
	local api = Island.API()
	if not (api and type(api.HostsBanzaiLauncher) == 'function') then return nil end
	local ok, hosted = pcall(api.HostsBanzaiLauncher)
	if not ok then return nil end
	return hosted == true
end

-- one line for the status page
function Island.Report()
	if not Island.Loaded() then
		return { loaded = false, text = 'BanzaiSland ' .. Island.BUNDLED .. ' comes with BANZAI UI but is not loaded (switch it on in the AddOns list to have the island)' }
	end
	local notes = {}
	-- EllesmereUI's Minimap module gathers addon minimap buttons into its flyout: said, not changed
	if E.AddOnLoaded('EllesmereUIMinimap') then
		notes[#notes + 1] = 'EllesmereUI Minimap keeps addon minimap buttons in its flyout'
	end
	local hosts = Island.HostsLauncher()
	if hosts == true then notes[#notes + 1] = 'it hosts the BANZAI launcher (its BANZAI half opens these settings)' elseif hosts == false then notes[#notes + 1] = 'it does not host the BANZAI launcher' end
	local text = 'BanzaiSland ' .. (Island.Version() or Island.APIVersion() or '') .. ' is loaded: its launcher, settings, fonts and materials are its own'
	if #notes > 0 then text = text .. ' (' .. table.concat(notes, '; ') .. ')' end
	return { loaded = true, version = Island.Version(), text = text }
end
