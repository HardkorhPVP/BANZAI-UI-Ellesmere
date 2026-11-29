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

-- one line for the status page
function Island.Report()
	if not Island.Loaded() then
		return { loaded = false, text = 'BanzaiSland is not loaded (optional)' }
	end
	local notes = {}
	-- EllesmereUI's Minimap module gathers addon minimap buttons into its flyout: said, not changed
	if E.AddOnLoaded('EllesmereUIMinimap') then
		notes[#notes + 1] = 'EllesmereUI Minimap keeps addon minimap buttons in its flyout'
	end
	local text = 'BanzaiSland ' .. (Island.Version() or '') .. ' is loaded: its launcher, settings, fonts and materials are its own'
	if #notes > 0 then text = text .. ' (' .. table.concat(notes, '; ') .. ')' end
	return { loaded = true, version = Island.Version(), text = text }
end
