--[[
	BANZAI UI - EllesmereUI edition - Ellesmere.lua

	The adapter: the ONLY file that reads or writes anything of EllesmereUI. Everything else in BANZAI speaks
	to EllesmereUI through these functions, so what BANZAI assumes about EllesmereUI is in one place
	(tests/ellesmere/test_source.js checks each assumption against the pinned EllesmereUI source).

	What it uses, and nothing else (EllesmereUI 9.9.6):
	  functions   EllesmereUI.GetActiveProfileName, GetProfileList, SaveCurrentAsProfile, SwitchProfile,
	              DeleteProfile (EllesmereUI_Profiles.lua: its profile management, also its Wago UI Packs
	              surface), GetFontsDB, InvalidateFontCache (EllesmereUI_Fonts.lua), RegisterPlugin,
	              OpenPlugin (PLUGINS_API.md)
	  saved data  EllesmereUIDB.profiles[<profile>].addons[<module folder>] - the module's settings table of
	              that profile (EllesmereUI_Lite.lua NewDB: db.profile IS this table), and the fonts table
	              GetFontsDB returns (its moduleFonts list)
	  media       LibSharedMedia-3.0 (Media.lua)
	Not used: any field whose name starts with "_", any hook or replacement of an EllesmereUI function, any
	frame of EllesmereUI's.

	EllesmereUI has no setter API for a module's settings; its own options pages write the same tables and
	then refresh. BANZAI writes them only inside the BANZAI profile and lets a reload apply them, the way
	EllesmereUI's own "copy profile" does.
]]
local _, ns = ...

local E = {}
ns.Ellesmere = E

E.FOLDERS = {
	core = 'EllesmereUI', uf = 'EllesmereUIUnitFrames', rf = 'EllesmereUIRaidFrames', rb = 'EllesmereUIResourceBars',
	chat = 'EllesmereUIChat', dm = 'EllesmereUIDamageMeters', qt = 'EllesmereUIQuestTracker',
	ab = 'EllesmereUIActionBars', mm = 'EllesmereUIMinimap', cdm = 'EllesmereUICooldownManager',
	np = 'EllesmereUINameplates', -- 1.1.0-dev11: the target's scale, the other plates' opacity, the health bar's height
}
E.TESTED = { version = '9.9.6', major = 9, commit = '2830965a2f6bc81517df37aac27f6fb4860b88be' }
-- 1.2.0 the official releases the same contract was run against as well (tests/ellesmere/test_eui_release.js: every
-- setting BANZAI writes, every function it calls, the frames it stands around): 10.0.9 (BANZAI 1.1.2) and 10.1.3 (the
-- release on the Retail client at 1.2.0, which lists Interface 120107 and WoW Forever's 16001)
E.CHECKED = { '10.0.9', '10.1.3' }
-- the functions Apply BANZAI / Restore Pre-Banzai cannot work without
E.REQUIRED_FUNCTIONS = { 'GetActiveProfileName', 'GetProfileList', 'SaveCurrentAsProfile', 'SwitchProfile', 'GetFontsDB', 'InvalidateFontCache' }
E.OPTIONAL_FUNCTIONS = { 'DeleteProfile', 'RegisterPlugin', 'OpenPlugin', 'GetFontPath', 'RegisterUnlockElements', 'MakeUnlockElement', 'GetMaelstromWeapon', 'RegisterUnlockModeListener' }

function E.Global()
	local eui = _G.EllesmereUI
	return (type(eui) == 'table') and eui or nil
end

function E.Has(fn)
	local eui = E.Global()
	return eui ~= nil and type(eui[fn]) == 'function'
end

local function Call(fn, ...)
	local eui = E.Global()
	if not (eui and type(eui[fn]) == 'function') then return false, 'EllesmereUI.' .. fn .. ' is missing' end
	return pcall(eui[fn], ...)
end

function E.AddOnLoaded(folder)
	local loaded = _G.C_AddOns and _G.C_AddOns.IsAddOnLoaded
	if not loaded then return false end
	local ok, state = pcall(loaded, folder)
	return ok and state and true or false
end

function E.Version()
	local eui = E.Global()
	if eui and type(eui.VERSION) == 'string' and eui.VERSION ~= '' then return eui.VERSION end
	local meta = _G.C_AddOns and _G.C_AddOns.GetAddOnMetadata
	if not meta then return nil end
	local ok, version = pcall(meta, E.FOLDERS.core, 'Version')
	return (ok and type(version) == 'string' and version ~= '') and version or nil
end

-- 1.2.0 WoW Forever as EllesmereUI itself decides it (EllesmereUI_ClientGate.lua -> EllesmereUI.IS_FOREVER, a public
-- field of EllesmereUI_Lite.lua): true or false; nil when there is no EllesmereUI or it does not say (older than its
-- Forever support) - Forever.lua then asks the client
function E.ForeverFlag()
	local eui = E.Global()
	if not eui or type(eui.IS_FOREVER) ~= 'boolean' then return nil end
	return eui.IS_FOREVER
end

function E.MajorVersion()
	local version = E.Version()
	return version and tonumber(string.match(version, '^(%d+)')) or nil
end

function E.SavedRoot()
	local root = _G.EllesmereUIDB
	return (type(root) == 'table') and root or nil
end

function E.ActiveProfile()
	local ok, name = Call('GetActiveProfileName')
	return (ok and type(name) == 'string' and name ~= '') and name or nil
end

function E.ProfileExists(name)
	local root = E.SavedRoot()
	return root ~= nil and type(root.profiles) == 'table' and type(root.profiles[name]) == 'table'
end

-- the names of the saved profiles, sorted
function E.ProfileNames()
	local out = {}
	local root = E.SavedRoot()
	if root and type(root.profiles) == 'table' then
		for name in pairs(root.profiles) do out[#out + 1] = name end
	end
	table.sort(out)
	return out
end

-- true when the user has tied a profile to a specialisation (a spec change then switches profile by itself)
function E.SpecProfilesAssigned()
	local root = E.SavedRoot()
	return root ~= nil and type(root.specProfiles) == 'table' and next(root.specProfiles) ~= nil
end

-- 1.1.2-dev EllesmereUI's own first-run setup is still to come (EllesmereUI_FirstInstall.lua: the module picker shows at
-- the first login of a new install and always ends in a reload of its own; it then sets EllesmereUIDB
-- .firstInstallPopupShown, which an upgrade from an earlier session has stamped already at EllesmereUI's ADDON_LOADED)
function E.FirstRunPending()
	local root = E.SavedRoot()
	return E.Global() ~= nil and not (root and root.firstInstallPopupShown)
end

-- A copy of the profile now active under a new name, made active (EllesmereUI.SaveCurrentAsProfile does both).
function E.CreateProfileFromCurrent(name)
	local ok, err = Call('SaveCurrentAsProfile', name)
	if not ok then return false, tostring(err) end
	if E.ActiveProfile() ~= name then return false, 'EllesmereUI did not switch to the profile ' .. name end
	return true
end

function E.SwitchProfile(name)
	if not E.ProfileExists(name) then return false, 'the EllesmereUI profile ' .. tostring(name) .. ' does not exist' end
	local ok, err = Call('SwitchProfile', name)
	if not ok then return false, tostring(err) end
	if E.ActiveProfile() ~= name then return false, 'EllesmereUI did not switch to the profile ' .. name end
	return true
end

function E.DeleteProfile(name)
	if E.ActiveProfile() == name then return false, 'the profile ' .. name .. ' is active' end
	if not E.ProfileExists(name) then return true end
	local ok, err = Call('DeleteProfile', name)
	if not ok then return false, tostring(err) end
	return not E.ProfileExists(name)
end

-- The settings table of a module in the ACTIVE profile (nil: the module has none - it is not installed).
function E.ModuleStore(storeId)
	local folder = E.FOLDERS[storeId]
	local root, name = E.SavedRoot(), E.ActiveProfile()
	if not (folder and root and name and type(root.profiles) == 'table') then return nil end
	local profile = root.profiles[name]
	local addons = type(profile) == 'table' and profile.addons
	local store = type(addons) == 'table' and addons[folder]
	return (type(store) == 'table') and store or nil
end

-- the per-module font override of a module folder (EllesmereUIDB.fonts.moduleFonts), made when asked
local function FontEntry(folder, create)
	local ok, fonts = Call('GetFontsDB')
	if not (ok and type(fonts) == 'table') then return nil end
	if type(fonts.moduleFonts) ~= 'table' then
		if not create then return nil end
		fonts.moduleFonts = {}
	end
	for _, entry in ipairs(fonts.moduleFonts) do
		if type(entry) == 'table' and entry.folder == folder then return entry end
	end
	if not create then return nil end
	local entry = { folder = folder, display = E.MODULE_LABELS[folder] or folder, font = '__global', outline = '__global' }
	fonts.moduleFonts[#fonts.moduleFonts + 1] = entry
	return entry
end
E.MODULE_LABELS = { EllesmereUIUnitFrames = 'Unit Frames', EllesmereUIRaidFrames = 'Raid & Party Frames' }
E.FONT_GLOBAL = '__global' -- "use the global font": what an untouched module-font entry holds

-- One setting, read. store: a key of E.FOLDERS (a module's settings; path = the keys down to the value) or
-- 'font' (path = { <module folder> }: that module's font name, nil when it follows the global font).
-- Returns value, found - found is false when a table on the way does not exist.
-- EllesmereUI's unlock anchors (EllesmereUIDB.unlockAnchors[<mover key>]): an element with an entry follows
-- its anchor and ignores its saved position. EllesmereUI keeps the table per profile (the outgoing profile's
-- copy is written on a switch, the incoming one's put back), so clearing an entry while BANZAI's profile is
-- active is a change of BANZAI's profile only.
-- 'anchor': unlockAnchors; 'match': unlockWidthMatch (an element whose width follows another's ignores its own)
E.UNLOCK_TABLES = { anchor = 'unlockAnchors', match = 'unlockWidthMatch' }
local function Anchors(create, store)
	local root = E.SavedRoot()
	if not root then return nil end
	local key = E.UNLOCK_TABLES[store or 'anchor']
	if type(root[key]) ~= 'table' then
		if not create then return nil end
		root[key] = {}
	end
	return root[key]
end

function E.Read(store, path)
	if E.UNLOCK_TABLES[store] then
		if not E.SavedRoot() then return nil, false end
		local anchors = Anchors(false, store)
		return anchors and anchors[path[1]] or nil, true
	end
	if store == 'font' then
		local entry = FontEntry(path[1], false)
		if not entry or entry.font == nil or entry.font == E.FONT_GLOBAL then return nil, true end
		return entry.font, true
	end
	local node = E.ModuleStore(store)
	if not node then return nil, false end
	for i = 1, #path - 1 do
		node = node[path[i]]
		if type(node) ~= 'table' then return nil, false end
	end
	return node[path[#path]], true
end

-- One setting, written (a table value is copied in: BANZAI's tokens are never shared with EllesmereUI).
-- Returns false and the reason when the place to write it does not exist.
function E.Write(store, path, value)
	if E.UNLOCK_TABLES[store] then
		local anchors = Anchors(value ~= nil, store)
		if anchors then anchors[path[1]] = ns.B.Copy(value) elseif value ~= nil then return false, 'EllesmereUI has no saved settings' end
		return true
	end
	if store == 'font' then
		local entry = FontEntry(path[1], true)
		if not entry then return false, 'EllesmereUI has no fonts table' end
		entry.font = (value == nil) and E.FONT_GLOBAL or value
		Call('InvalidateFontCache') -- EllesmereUI_Fonts.lua: whoever writes the fonts table must drop its cache
		return true
	end
	local node = E.ModuleStore(store)
	if not node then return false, 'no settings table for ' .. tostring(E.FOLDERS[store] or store) end
	for i = 1, #path - 1 do
		node = node[path[i]]
		if type(node) ~= 'table' then return false, 'no table at ' .. table.concat(path, '.', 1, i) end
	end
	node[path[#path]] = ns.B.Copy(value)
	return true
end

-- Two things EllesmereUI.SaveCurrentAsProfile does to the ACCOUNT, outside the new profile, that would
-- otherwise outlive Restore Pre-Banzai. Both are bookkeeping in EllesmereUIDB, put back as they were:
--   profileOrder   the new name is inserted FIRST, and the first profile is where every profile's class /
--                  power colours are read from while none is chosen (EllesmereUI_Colors.lua,
--                  ColorSectionPullFrom). BANZAI's name goes last: the user's first profile stays first.
--   Bags sync      the new profile joins the Bags sync group, which is created when a second profile first
--                  exists. BANZAI's profile leaves it, and a group that did not exist before is removed.
-- before: E.AccountBookkeeping() taken before the profile was made.
function E.AccountBookkeeping()
	local root = E.SavedRoot()
	local sm = root and root.syncedModules
	local group = type(sm) == 'table' and sm.EllesmereUIBags
	local members = nil
	if type(group) == 'table' then
		members = {}
		for name, on in pairs(group) do members[name] = on end
	end
	return { bagsGroup = members }
end

function E.TidyNewProfile(name, before)
	local root = E.SavedRoot()
	if not root then return end
	local order = root.profileOrder
	if type(order) == 'table' and #order > 1 then
		for i = #order, 1, -1 do
			if order[i] == name then table.remove(order, i) end
		end
		order[#order + 1] = name
	end
	local sm = root.syncedModules
	if type(sm) == 'table' and type(sm.EllesmereUIBags) == 'table' then
		if before and before.bagsGroup == nil then
			sm.EllesmereUIBags = nil -- the group did not exist before BANZAI's profile
		else
			sm.EllesmereUIBags[name] = nil
		end
	end
end

---------------------------------------------------------------------------
-- 0.2.0 the frames BANZAI's presentation layer stands around. They are looked up by their global names (and,
-- for a unit frame's bars, by EllesmereUI's public fields .Health / .Power / .Castbar) every time they are
-- needed - never cached across a rebuild - and only ever READ here: BANZAI anchors frames of its own to them.
---------------------------------------------------------------------------
E.UNIT_FRAMES = {
	player = 'EllesmereUIUnitFrames_Player', target = 'EllesmereUIUnitFrames_Target', focus = 'EllesmereUIUnitFrames_Focus',
	pet = 'EllesmereUIUnitFrames_Pet', targettarget = 'EllesmereUIUnitFrames_TargetTarget', focustarget = 'EllesmereUIUnitFrames_FocusTarget',
	boss1 = 'EllesmereUIUnitFrames_Boss1', boss2 = 'EllesmereUIUnitFrames_Boss2', boss3 = 'EllesmereUIUnitFrames_Boss3',
	boss4 = 'EllesmereUIUnitFrames_Boss4', boss5 = 'EllesmereUIUnitFrames_Boss5',
}
E.FRAMES = {
	castBar = 'ERB_CastBarFrame', castStatus = 'ERB_CastBar', classResource = 'ERB_SecondaryFrame',
	buffs = 'EllesmereUIPlayerAuraBars_Buffs', questBackground = 'EllesmereUIQTBackground',
	meter1 = 'EllesmereUIDMFrame1', meter2 = 'EllesmereUIDMFrame2',
}
E.BARS = { MainBar = { frame = 'EABBar_MainBar', first = 1 }, Bar2 = { frame = 'EABBar_Bar2', first = 61 } }

-- a frame by its global name: nil when it is not there, is not a frame, or the client forbids it
function E.Frame(name)
	local frame = type(name) == 'string' and _G[name] or nil
	if type(frame) ~= 'table' or type(frame.GetObjectType) ~= 'function' then return nil end
	if frame.IsForbidden and frame:IsForbidden() then return nil end
	return frame
end

-- a unit frame and its bars: frame, health, power, castbar (each nil when EllesmereUI has none there)
function E.UnitFrame(unit)
	local frame = E.Frame(E.UNIT_FRAMES[unit])
	if not frame then return nil end
	local function Part(key)
		local part = frame[key]
		if type(part) ~= 'table' or type(part.GetObjectType) ~= 'function' then return nil end
		if part.IsForbidden and part:IsForbidden() then return nil end
		return part
	end
	return frame, Part('Health'), Part('Power'), Part('Castbar')
end

-- Does this EllesmereUI draw a gradient border on Player / Target / Focus itself? The capability came after the
-- 9.9.6 release, together with its public painter (EllesmereUI.GetBorderGradientPainter): a saved setting says
-- nothing (a profile keeps the keys an earlier build wrote), the function does.
function E.NativeBorderGradient()
	return E.Has('GetBorderGradientPainter')
end

-- A group member's secure button, through EllesmereUI's own public lookup (EllesmereUI.GetUnitFrame: the party
-- first, then the raid). nil without Raid & Party Frames, or while that unit has no visible button.
function E.GroupFrame(unit)
	local eui = E.Global()
	if not (eui and type(eui.GetUnitFrame) == 'function') then return nil end
	local ok, frame = pcall(eui.GetUnitFrame, unit)
	if not ok or type(frame) ~= 'table' or type(frame.GetObjectType) ~= 'function' then return nil end
	if frame.IsForbidden and frame:IsForbidden() then return nil end
	return frame
end

-- 1.1.0-dev13 the game's own nameplate of a unit (C_NamePlate.GetNamePlateForUnit), or nil and why: 'unavailable'
-- (no C_NamePlate), 'refused' (the call failed), 'none' (no plate on the screen for that unit), 'forbidden' (the
-- client keeps that plate from addons)
function E.GameNameplate(unit)
	local names = _G.C_NamePlate
	if not (names and type(names.GetNamePlateForUnit) == 'function') then return nil, 'unavailable' end
	local ok, base = pcall(names.GetNamePlateForUnit, unit)
	if not ok then return nil, 'refused' end
	if type(base) ~= 'table' or type(base.GetObjectType) ~= 'function' then return nil, 'none' end
	if base.IsForbidden and base:IsForbidden() then return nil, 'forbidden' end
	return base
end

-- EllesmereUI's own plate on one of the game's nameplates and its health bar (EllesmereUINameplates publishes its
-- plates as EllesmereNameplates_NS.plates, each with .nameplate = the game's nameplate it stands on). nil: none -
-- EllesmereUI Nameplates is not loaded, or it has not taken that nameplate over (the game draws its own there).
function E.EllesmerePlateOn(base)
	local module = _G.EllesmereNameplates_NS
	if not (type(base) == 'table' and type(module) == 'table' and type(module.plates) == 'table') then return nil end
	for _, plate in pairs(module.plates) do
		if type(plate) == 'table' and plate.nameplate == base and type(plate.GetObjectType) == 'function' and not (plate.IsForbidden and plate:IsForbidden()) then
			local health = plate.health
			if type(health) == 'table' and type(health.GetObjectType) == 'function' then return plate, health end
			return nil
		end
	end
	return nil
end

-- EllesmereUI's own nameplate of a unit and its health bar: the plate it parents to the game's nameplate. nil when
-- that unit has none.
function E.Nameplate(unit)
	local base = E.GameNameplate(unit)
	if not base then return nil end
	return E.EllesmerePlateOn(base)
end

-- 1.1.0-dev13 what EllesmereUI Nameplates says of itself, read only: loaded, how many enemy plates of its own stand
-- now, and the target scale / other plates' opacity it works with (its own public functions and cached values -
-- they come from the ACTIVE EllesmereUI profile).
function E.NameplateFacts()
	local module = _G.EllesmereNameplates_NS
	local facts = { loaded = type(module) == 'table', plates = 0 }
	if not facts.loaded then return facts end
	if type(module.plates) == 'table' then
		for _ in pairs(module.plates) do facts.plates = facts.plates + 1 end
	end
	local function Number(fn)
		if type(fn) ~= 'function' then return nil end
		local ok, value = pcall(fn)
		return (ok and type(value) == 'number') and value or nil
	end
	facts.targetScale = Number(module.GetTargetScale)            -- a percent (100 = off)
	facts.healthBarHeight = Number(module.GetHealthBarHeight)
	facts.nonTargetAlpha = type(module._ntAlpha) == 'number' and module._ntAlpha or nil -- 0..1 (1 = off)
	return facts
end

-- an action button of one of the two main bars: EABButton<slot>
function E.ActionButton(barKey, index)
	local bar = E.BARS[barKey]
	if not bar then return nil end
	return E.Frame('EABButton' .. (bar.first + index - 1))
end

-- The Cooldown Manager keeps its bars in a list; each names itself by .key (cooldowns, utility, buffs).
-- { [key] = index } for the active profile (empty when the module has none).
function E.CooldownBars()
	local out = {}
	local store = E.ModuleStore('cdm')
	local bars = type(store) == 'table' and type(store.cdmBars) == 'table' and store.cdmBars.bars or nil
	if type(bars) ~= 'table' then return out end
	for index, bar in ipairs(bars) do
		if type(bar) == 'table' and type(bar.key) == 'string' then out[bar.key] = index end
	end
	return out
end

-- EllesmereUI's own (global) font file: BANZAI's Information Font
function E.FontPath()
	local eui = E.Global()
	if not (eui and type(eui.GetFontPath) == 'function') then return nil end
	local ok, path = pcall(eui.GetFontPath)
	return (ok and type(path) == 'string' and path ~= '') and path or nil
end

-- EllesmereUI sets UIParent's scale itself (its pixel-perfect scale): the scale BANZAI's units are converted with
function E.UIScale()
	local parent = _G.UIParent
	local scale = parent and parent.GetEffectiveScale and parent:GetEffectiveScale()
	if type(scale) ~= 'number' or scale <= 0 then return nil end
	return scale
end

-- 1.1.0 EllesmereUI's Unlock Mode: a mover for a frame of BANZAI's own (EUI_UnlockMode.lua:
-- EllesmereUI:RegisterUnlockElements(elements, folder), the element made whole by EllesmereUI.MakeUnlockElement).
-- false when this EllesmereUI has no Unlock Mode: the frame then keeps the place BANZAI gave it.
function E.RegisterMover(element)
	local eui = E.Global()
	if not (eui and type(eui.RegisterUnlockElements) == 'function') then return false end
	local made = element
	if type(eui.MakeUnlockElement) == 'function' then
		local ok, result = pcall(eui.MakeUnlockElement, element)
		if ok and type(result) == 'table' then made = result end
	end
	return (pcall(eui.RegisterUnlockElements, eui, { made }, ns.B.ADDON)) and true or false
end

-- 1.1.0-dev6 told when an Unlock Mode session ends (EUI_UnlockMode.lua: EllesmereUI:RegisterUnlockModeListener(owner,
-- listener); the listener is called with true when a session opens and false when it closes). EllesmereUI's own
-- public registration - nothing is hooked. false when this EllesmereUI has none: the layout events still tell.
function E.OnUnlockClosed(fn)
	local eui = E.Global()
	if not (eui and type(eui.RegisterUnlockModeListener) == 'function') then return false end
	return (pcall(eui.RegisterUnlockModeListener, eui, ns.B.ADDON, function(active)
		if not active then pcall(fn) end
	end)) and true or false
end

-- 1.1.0 Enhancement's Maelstrom Weapon stacks as EllesmereUI reads them (EllesmereUI.GetMaelstromWeapon: current,
-- maximum): an optional native enhancement - nil without it, and BANZAI then reads the buff itself (Resource.lua).
function E.MaelstromWeapon()
	local eui = E.Global()
	if not (eui and type(eui.GetMaelstromWeapon) == 'function') then return nil end
	local ok, current, maximum = pcall(eui.GetMaelstromWeapon)
	if not ok then return nil end
	return current, maximum
end

function E.RegisterPlugin(id, spec)
	local ok, result = Call('RegisterPlugin', id, spec)
	return ok and result == true
end

function E.OpenPlugin(id, moduleKey, page)
	local ok, result = Call('OpenPlugin', id, moduleKey, page)
	return ok and result == true
end
