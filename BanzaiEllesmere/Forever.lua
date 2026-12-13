--[[
	BANZAI UI - EllesmereUI edition - Forever.lua

	1.2.0 WOW FOREVER. One download for both clients (Darren's decision D-G of 2026-12-12: one TOC that names the
	Retail and the Forever interface). WoW Forever is Blizzard's game type "camelot": the 12.1 engine with the original
	game's classes and content, reporting a 1.60+ interface (16001). EllesmereUI 10.1.3 runs there itself and says so
	(EllesmereUI_ClientGate.lua sets EUI_CLIENT_FOREVER; EllesmereUI_Lite.lua publishes it as EllesmereUI.IS_FOREVER):
	BANZAI follows EllesmereUI's own answer, read by the adapter (Ellesmere.lua E.ForeverFlag). Only without an
	EllesmereUI to ask does BANZAI ask the client (WOW_PROJECT_ID = WOW_PROJECT_CAMELOT, or a 160xx interface).

	What differs there, and only that (everything else is the Retail code path, unchanged):
	  talent trees  no specialisations: the player's "spec" is the talent tree with the most committed points, read
	                through the documented trait API (C_Traits group display + group currency). A tie or no points: no
	                tree - nothing is guessed. The same reading as BANZAI UI for ElvUI 1.6.0 (shared/Flavor.lua), whose
	                tree order was read on the installed Forever client (docs/FOREVER-PROOF-1.md).
	  the class     by class + leading talent tree (Resource.FOREVER): a BANZAI bar only where the class and the tree
	  resource      leave no doubt which resource the game shows and BANZAI has art drawn for it; every other class or
	                tree keeps EllesmereUI's own class resource, and the reason is said. Never invented.
	  absent        what the Forever game has no data for (Forever.ABSENT): the entries for it are left out, a control
	                for it stays and says why (no option disappears silently).
	/banzaie forever says, feature by feature, what is on and what is off on WoW Forever, and why.
]]
local _, ns = ...
local Theme, E = ns.Theme, ns.Ellesmere

local Forever = {}
ns.Forever = Forever

Forever.NAME = 'WoW Forever'
-- the interfaces a Forever client reports (16001 for 1.60.1; EllesmereUI's own gate reads 16000 - 19999)
Forever.INTERFACE = { 16000, 19999 }

-- what the Forever game has no data for (BANZAI UI for ElvUI 1.6.0, shared/Flavor.lua Flavor.ABSENT: each one read
-- from the installed Forever client, docs/FOREVER-PROOF-1.md)
Forever.ABSENT = {
	specialization = true,        -- no chosen specialisation: talent trees
	specRole = true,              -- so no role comes with it
	inspectSpecialization = true,
	lootSpecialization = true,
	conquest = true,              -- no arena conquest currency
	mastery = true,               -- not a Forever stat
	versatility = true,           -- not a Forever stat
	pvpItemLevel = true,
	petBattles = true,
}

local function Secret(value) return Theme.IsSecret(value) end
local function Number(value) return (type(value) == 'number' and not Secret(value)) and value or nil end
local function Text(value) return (type(value) == 'string' and not Secret(value) and value ~= '') and value or nil end
local function Tbl(value) return (type(value) == 'table' and not Secret(value)) and value or nil end
-- the first return of a call the game may refuse; nil when it fails or keeps the value secret
local function First(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, value = pcall(fn, ...)
	if not ok or Secret(value) then return nil end
	return value
end

-- The client BANZAI runs in: WoW Forever when EllesmereUI says so; EllesmereUI's word is final (true or false).
-- Without an EllesmereUI that says either (none loaded, or one older than its Forever support): the client itself.
function Forever.Active()
	local flag = E.ForeverFlag()
	if flag ~= nil then return flag end
	local project, camelot = _G.WOW_PROJECT_ID, _G.WOW_PROJECT_CAMELOT
	if project ~= nil and camelot ~= nil and project == camelot then return true end
	if type(_G.GetBuildInfo) == 'function' then
		local ok, _, _, _, interface = pcall(_G.GetBuildInfo)
		interface = ok and Number(interface) or nil
		if interface and interface >= Forever.INTERFACE[1] and interface <= Forever.INTERFACE[2] then return true end
	end
	return false
end

-- who decided: 'EllesmereUI' (its IS_FOREVER) or 'the client'
function Forever.Source()
	return (E.ForeverFlag() ~= nil) and 'EllesmereUI' or 'the client'
end

-- true when this client's game has nothing behind `feature` (always false on Retail)
function Forever.Absent(feature)
	return (Forever.ABSENT[feature] == true) and Forever.Active() or false
end

---------------------------------------------------------------------------
-- the talent trees (WoW Forever)
---------------------------------------------------------------------------
-- the trait configuration the player fights with (nil when the game does not say)
local function ActiveConfig()
	local spec = Tbl(_G.C_SpecializationInfo)
	if spec and spec.GetActiveSpecGroup and spec.GetCombatConfigIDForSpecGroup then
		local group = Number(First(spec.GetActiveSpecGroup))
		local id = group and group > 0 and Number(First(spec.GetCombatConfigIDForSpecGroup, group))
		if id and id > 0 then return id end
	end
	local talents = Tbl(_G.C_ClassTalents)
	local id = talents and Number(First(talents.GetActiveConfigID))
	return (id and id > 0) and id or nil
end

-- The player's talent trees in the game's own order: { { index, name, icon, points }, ... } with the committed points
-- in each. nil when the game does not answer plainly (the trait API is missing, a value is secret or malformed, a tree
-- is answered twice). While talents are being edited the last committed answer for that configuration stands.
function Forever.TalentTrees()
	local traits = Tbl(_G.C_Traits)
	if not (traits and traits.GetConfigInfo and traits.GetGroupDisplayInfoByTreeID and traits.GetGroupCurrencyInfo) then return nil end
	local configID = ActiveConfig()
	if not configID then return nil end
	if traits.ConfigHasStagedChanges and First(traits.ConfigHasStagedChanges, configID) ~= false then
		local kept = Forever.committed
		return kept and kept.configID == configID and kept.trees or nil
	end
	local config = Tbl(First(traits.GetConfigInfo, configID))
	local treeID = config and Tbl(config.treeIDs) and Number(config.treeIDs[1])
	if not (treeID and treeID > 0) then return nil end
	local displays = Tbl(First(traits.GetGroupDisplayInfoByTreeID, treeID))
	if not displays or #displays == 0 then return nil end
	local trees, byGroup, groupIDs = {}, {}, {}
	for position, display in ipairs(displays) do
		local d = Tbl(display)
		local groupID, name = d and Number(d.groupID), d and Text(d.displayName)
		if not (groupID and name) or byGroup[groupID] then return nil end
		local tree = { groupID = groupID, name = name, icon = Number(d.icon), order = Number(d.orderIndex) or position, position = position, points = 0 }
		trees[#trees + 1], byGroup[groupID], groupIDs[#groupIDs + 1] = tree, tree, groupID
	end
	table.sort(trees, function(a, b)
		if a.order ~= b.order then return a.order < b.order end
		return a.position < b.position
	end)
	local groups = Tbl(First(traits.GetGroupCurrencyInfo, configID, groupIDs))
	if not groups then return nil end
	local answered = {}
	for _, group in ipairs(groups) do
		local g = Tbl(group)
		local tree = g and byGroup[Number(g.traitNodeGroupID) or false]
		local currency = tree and Tbl(g.currencyInfos) and Tbl(g.currencyInfos[1])
		local spent = currency and Number(currency.spent)
		if not (spent and spent >= 0) or answered[tree] then return nil end
		tree.points, answered[tree] = spent, true
	end
	for index, tree in ipairs(trees) do tree.index, tree.order, tree.position = index, nil, nil end
	Forever.committed = { configID = configID, trees = trees }
	return trees
end

-- the tree with the most points (nil on a tie or with no points spent), and all of them
function Forever.TalentTree()
	local trees = Forever.TalentTrees()
	if not trees then return nil, nil end
	local best, tied
	for _, tree in ipairs(trees) do
		if not best or tree.points > best.points then
			best, tied = tree, false
		elseif tree.points == best.points then
			tied = true
		end
	end
	if not best or tied or best.points <= 0 then return nil, trees end
	return best, trees
end

-- '0 / 31 / 20'
function Forever.PointsText(trees)
	if type(trees) ~= 'table' then return nil end
	local parts = {}
	for _, tree in ipairs(trees) do parts[#parts + 1] = tostring(tree.points) end
	return #parts > 0 and table.concat(parts, ' / ') or nil
end

-- The player's leading talent tree as a "spec": { name, icon, index, points } - nil on Retail (the specialisation is
-- read there) and on Forever without a leading tree
function Forever.PlayerSpec()
	if not Forever.Active() then return nil end
	local tree, trees = Forever.TalentTree()
	if not tree then return nil end
	return { name = tree.name, icon = tree.icon, index = tree.index, points = Forever.PointsText(trees) }
end

---------------------------------------------------------------------------
-- /banzaie forever: every feature, on or off on WoW Forever, and why
---------------------------------------------------------------------------
-- on: true (on), false (off) or a function returning on, note - asked on WoW Forever only (on Retail the list says what
-- the design is there: the note, and on); always: asked on every client. note: what differs there.
local Forever_RESOURCE_NOTE = 'by class + leading talent tree: Warrior (every tree) Rage, Rogue (every tree) combo points, Druid Feral Combat combo points and Restoration Mana, Mage Fire / Frost Mana, Priest Discipline / Holy Mana, Shaman Restoration Mana; every other class or tree keeps EllesmereUI\'s own class resource, and the reason is said'
Forever.RESOURCE_NOTE = Forever_RESOURCE_NOTE
Forever.FEATURES = {
	{ key = 'apply', label = 'Apply BANZAI / Restore Pre-Banzai (the BANZAI EllesmereUI profile)', on = true },
	{ key = 'setup', label = 'Automatic setup at login, the one-UI question (BANZAI / Saybrr), /banzaie switch, /banzaie autoapply', on = true },
	{ key = 'layouts', label = 'Unit frame layouts (Shotokan Split, Shotokan, Shotokan Ghost, BANZAI SPLIT, BANZAI CLASSIC)', on = true,
		note = 'the emblem and the frame art follow the class resource map below; otherwise the plain BANZAI frame' },
	{ key = 'playerBars', label = 'Player bars (health colour, fill, class frames)', on = true },
	{ key = 'resource', label = 'Class resource bar', note = Forever_RESOURCE_NOTE, on = function()
		-- (on WoW Forever: this character, now - its class, its leading tree and what the map makes of them)
		local line = ns.Resource and ns.Resource.ForeverLine and ns.Resource.ForeverLine() or nil
		local state = ns.Resource and ns.Resource.State and ns.Resource.State() or nil
		return (state and state.mode == 'CUSTOM') and true or false, Forever_RESOURCE_NOTE .. (line and ('. ' .. line) or '')
	end },
	{ key = 'target', label = 'Target visibility (target ring and arrow, focus ring, target plate scale, other plates\' opacity, plate height)', on = true },
	{ key = 'meters', label = 'Meters (BANZAI Weave rows, Details windows side by side, meter reset, extra windows)', on = true },
	{ key = 'chassis', label = 'Panels and the bamboo chassis (chat, minimap, buffs, objectives, meters)', on = true },
	{ key = 'actionBars', label = 'Action bars in the BANZAI layout, the hidden extra bars', on = true },
	{ key = 'castHistory', label = 'Cast History and the cast bars', on = true },
	{ key = 'infoBar', label = 'Bottom information bar', on = true,
		note = 'CONQUEST, MASTERY and VERSATILITY are left out (the Forever game has none of them); SPEC shows the leading talent tree' },
	{ key = 'conquest', label = 'CONQUEST tooltip and /banzaie conquest weapon', on = false, note = 'the Forever game has no conquest currency' },
	{ key = 'identity', label = 'Identity art, class colours, the AFK screen, Preview, Sync, fonts', on = true,
		note = 'the second line under the Player names the leading talent tree, never a specialisation' },
	{ key = 'banzaisland', label = 'BanzaiSland (bundled in this download)', always = true, on = function()
		local loaded = ns.Island and ns.Island.Loaded and ns.Island.Loaded() or false
		return loaded and true or false, loaded and nil or 'not loaded (switched off in the AddOns list)'
	end },
}

-- { { key, label, on, note } } as this client sees it now
function Forever.Features()
	local out = {}
	local active = Forever.Active()
	for _, f in ipairs(Forever.FEATURES) do
		local on, note = f.on, f.note
		if type(on) == 'function' and not (active or f.always) then
			on = true
		elseif type(on) == 'function' then
			local ok, value, extra = pcall(on)
			on, note = ok and value and true or false, ok and extra or note
		end
		out[#out + 1] = { key = f.key, label = f.label, on = on and true or false, note = note }
	end
	return out
end

function Forever.Lines()
	local lines = {}
	local active = Forever.Active()
	if active then
		lines[#lines + 1] = 'WoW Forever: ON (said by ' .. Forever.Source() .. '). Each feature on this client:'
	else
		lines[#lines + 1] = 'This is the Retail client: every feature is on. On WoW Forever this download runs too; there:'
	end
	for _, f in ipairs(Forever.Features()) do
		lines[#lines + 1] = '  ' .. (f.on and '|cff58ff4dON|r ' or '|cffff4d4dOFF|r ') .. f.label .. (f.note and (' - ' .. f.note) or '')
	end
	if active then
		local tree, trees = Forever.TalentTree()
		lines[#lines + 1] = '  talent trees: ' .. (Forever.PointsText(trees) or 'not answered by the game') .. (tree and ('; leading: ' .. tree.index .. ' "' .. tree.name .. '"') or '; no leading tree (a tie or no points)')
	end
	return lines
end
