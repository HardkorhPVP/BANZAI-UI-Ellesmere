--[[
	BANZAI UI - EllesmereUI edition - Conflicts.lua

	Data only: the frame frameworks BANZAI UI - EllesmereUI edition does not run beside. The list exists once:
	Preflight's conflicts check reads it in the game, and the deployment that installs a package reads the same
	file before it copies anything. folder: the addon's folder name; label: what Preflight calls it.
]]
local _, ns = ...

local Conflicts = {}
ns.Conflicts = Conflicts

Conflicts.ADDONS = {
	{ folder = 'ElvUI', label = 'ElvUI (EllesmereUI lists it as conflicting)' },
	{ folder = 'BushidoPrivateRestore', label = 'BANZAI UI for ElvUI' },
	{ folder = 'BushidoPrivateCompat', label = 'BANZAI UI for ElvUI' },
	-- decision D21: the other EllesmereUI editions dress the same frames
	{ folder = 'SaybrrUIEllesmere', label = 'Saybrr UI - EllesmereUI edition' },
	{ folder = 'SaybrrSaipheR', label = 'Saybrr SaipheR' },
	-- 1.1.1-dev (STATE Open work 6, registry supervillian-midnight-effect-ui): a whole UI of its own on EllesmereUI that
	-- refuses to run beside BANZAI UI - BANZAI refuses to load beside it in the same way
	{ folder = 'SuperVillianMidnightEffectUI', label = 'SuperVillian: Midnight Effect UI' },
}

-- 1.1.1-dev the suites BANZAI REFUSES TO LOAD beside (Core.lua, PLAYER_LOGIN): with one of them loaded BANZAI builds
-- nothing, claims no command and registers no options page - one line in chat says why. The others above are
-- Preflight's warning only, as before.
Conflicts.REFUSE = { SuperVillianMidnightEffectUI = true }
