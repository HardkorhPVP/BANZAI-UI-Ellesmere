--[[
	BANZAI UI - EllesmereUI edition - Apply.lua

	Apply BANZAI and Restore Pre-Banzai.

	The user's own EllesmereUI profile is never written. Apply BANZAI:
	  1. preflight (Preflight.lua) - anything missing stops here, before any state is written
	  2. records the baseline: the name of the profile that is active, and the present value of every
	     setting the mapping is about to express (BANZAI's snapshot - only what BANZAI changes)
	  3. makes a copy of that profile named BANZAI and switches to it (EllesmereUI.SaveCurrentAsProfile),
	     or switches to the BANZAI profile that already exists
	  4. writes the mapping (Mapping.lua) into the BANZAI profile, keeping a ledger: for each setting the
	     value it had and the value BANZAI gave it. A setting this EllesmereUI does not have is left out
	     and reported, never invented.
	A reload then lets EllesmereUI build its frames from the BANZAI profile (the way its own profile copy does).

	Restore Pre-Banzai switches back to the baseline profile and then checks every snapshot value in it,
	putting back any that differs (none should: the profile was never written). The BANZAI profile stays, so
	Apply BANZAI again returns to it; Remove deletes it.

	Applying twice changes nothing the second time: the ledger keeps the first "before" of every setting, and
	a value that is already BANZAI's is not written again.
]]
local _, ns = ...
local B, E, Intent, Mapping, Media, Preflight, Theme = ns.B, ns.Ellesmere, ns.Intent, ns.Mapping, ns.Media, ns.Preflight, ns.Theme

local Apply = {}
ns.Apply = Apply

local function State()
	local state = B.DB().state
	if type(state.ledger) ~= 'table' then state.ledger = {} end
	if type(state.baseline) ~= 'table' then state.baseline = {} end
	return state
end
Apply.State = State

-- what the mapping needs to know about this client
function Apply.Env()
	local rbCast = E.Read('rb', { 'castBar', 'enabled' })
	return {
		weaveOK = Media.BarTextureKey('WEAVE') == 'WEAVE',
		fontOK = Media.FontName(Theme.BANZAI_DEFAULT_FONT) ~= nil,
		locale = (GetLocale and GetLocale()) or 'enUS',
		modules = {
			uf = E.AddOnLoaded(E.FOLDERS.uf) and E.ModuleStore('uf') ~= nil,
			rf = E.AddOnLoaded(E.FOLDERS.rf) and E.ModuleStore('rf') ~= nil,
			rb = E.AddOnLoaded(E.FOLDERS.rb) and E.ModuleStore('rb') ~= nil,
			chat = E.AddOnLoaded(E.FOLDERS.chat) and E.ModuleStore('chat') ~= nil,
			dm = E.AddOnLoaded(E.FOLDERS.dm) and E.ModuleStore('dm') ~= nil,
			qt = E.AddOnLoaded(E.FOLDERS.qt) and E.ModuleStore('qt') ~= nil,
			ab = E.AddOnLoaded(E.FOLDERS.ab) and E.ModuleStore('ab') ~= nil,
			mm = E.AddOnLoaded(E.FOLDERS.mm) and E.ModuleStore('mm') ~= nil,
			cdm = E.AddOnLoaded(E.FOLDERS.cdm) and E.ModuleStore('cdm') ~= nil,
			np = E.AddOnLoaded(E.FOLDERS.np) and E.ModuleStore('np') ~= nil,
		},
		-- where the Cooldown Manager keeps each of its bars, and whether the buff bar has its own settings table yet
		cooldownBars = E.CooldownBars(),
		buffTable = select(1, E.Read('uf', { 'playerAuraBars', 'defaultBuffs' })) ~= nil,
		partySync = select(1, E.Read('rf', { 'partySyncSections' })) ~= nil,
		borderGradient = E.NativeBorderGradient(),
		rbCastEnabled = rbCast ~= false,
		-- BANZAI unit -> EllesmereUI unit (the composition is written in EllesmereUI's units)
		k = E.UIScale() and (Theme.DESIGN_SCALE / E.UIScale()) or nil,
		-- Details is BANZAI's meter: while it is loaded EllesmereUI's own meter stays hidden
		details = E.AddOnLoaded('Details'),
		-- 1.1.0: BANZAI draws this character's class resource itself (style BANZAI custom, a class / spec with art, nothing withheld)
		resourceCustom = (ns.Resource ~= nil and ns.Resource.WantsCustom()) and true or false,
		-- 1.1.0-dev3 option C: BANZAI's bar owns the Player's power, the BANZAI SPLIT Player frame is health only
		splitHealthOnly = (ns.Resource ~= nil and ns.Resource.SplitHealthOnly()) and true or false,
		shotokan = (ns.Shotokan ~= nil and ns.Shotokan.Active()) and ns.Shotokan.Geometry() or nil, -- 1.1.0-dev4: the Shotokan block's geometry
		forever = (ns.Forever ~= nil and ns.Forever.Active()) and true or false, -- 1.2.0: WoW Forever (EllesmereUI's own answer)
	}
end

function Apply.Plan()
	return Mapping.Build(Intent.Get(), Apply.Env())
end

-- Why a mapped setting cannot be written into this EllesmereUI (nil: it can).
local function Unsupported(entry, before, found)
	if not found then return 'EllesmereUI has no settings table there' end
	if before == nil and not entry.optional then return 'this EllesmereUI has no such setting' end
	if before ~= nil and entry.value ~= nil and type(before) ~= type(entry.value) then
		return 'EllesmereUI keeps a ' .. type(before) .. ' there, BANZAI has a ' .. type(entry.value)
	end
	return nil
end
Apply.Unsupported = Unsupported

-- The baseline snapshot: the value of every mapped setting in the profile that is active NOW.
-- { [path text] = { store, path, value } } - only what BANZAI is about to change, nothing else.
local function Snapshot(plan)
	local snap = {}
	for _, entry in ipairs(plan.writes) do
		local value, found = E.Read(entry.store, entry.path)
		if found then
			snap[Mapping.PathText(entry)] = { store = entry.store, path = B.Copy(entry.path), value = B.Copy(value), had = value ~= nil }
		end
	end
	return snap
end
Apply.Snapshot = Snapshot

-- Writes a plan into the active profile. Returns the counts and the list of what was left out.
local function WritePlan(plan, ledger, written)
	local changed, unchanged, skipped = 0, 0, {}
	for _, entry in ipairs(plan.writes) do
		local key = Mapping.PathText(entry)
		local before, found = E.Read(entry.store, entry.path)
		local why = Unsupported(entry, before, found)
		if why then
			skipped[#skipped + 1] = { what = key, why = why }
		elseif B.Same(before, entry.value) then
			unchanged = unchanged + 1
			if ledger[key] then
				ledger[key].after = B.Copy(entry.value)
				ledger[key].store, ledger[key].path = entry.store, B.Copy(entry.path)
			end
		else
			local ok, err = E.Write(entry.store, entry.path, entry.value)
			if ok then
				changed = changed + 1
				if written then written[#written + 1] = key end -- 1.1.0-dev13 what was written, for the report
				if not ledger[key] then ledger[key] = { before = B.Copy(before), had = before ~= nil } end
				ledger[key].after = B.Copy(entry.value)
				ledger[key].store, ledger[key].path = entry.store, B.Copy(entry.path)
			else
				skipped[#skipped + 1] = { what = key, why = err }
			end
		end
	end
	return changed, unchanged, skipped
end

-- What an earlier plan wrote and this plan no longer asks for (another unit frame layout, a surface switched
-- off): the value the BANZAI profile had there before BANZAI wrote it comes back, and the entry leaves the
-- ledger. Only where BANZAI's own value still stands - a value the user changed since is the user's.
-- Returns how many were given back.
-- keep: a second plan whose settings stay although this plan leaves them out (the same choices with every
-- EllesmereUI module loaded: a module that is switched off for a session keeps what BANZAI wrote for it).
local function ReleasePlan(plan, ledger, keep)
	local wanted = {}
	for _, entry in ipairs(plan.writes) do wanted[Mapping.PathText(entry)] = true end
	for _, entry in ipairs(keep and keep.writes or {}) do wanted[Mapping.PathText(entry)] = true end
	local released = 0
	local keys = {}
	for key in pairs(ledger) do keys[#keys + 1] = key end
	table.sort(keys)
	-- a setting the plan still writes a part of (a table BANZAI first wrote whole, then key by key) is wanted too
	local function PartWanted(key)
		local prefix = key .. '.'
		for other in pairs(wanted) do
			if string.sub(other, 1, #prefix) == prefix then return true end
		end
		return false
	end
	for _, key in ipairs(keys) do
		local item = ledger[key]
		-- an entry written by an earlier version carries no place: its key says it ("store:a.b.c")
		if type(item) == 'table' and not (item.store and item.path) then
			local store, rest = string.match(key, '^([^:]+):(.+)$')
			if store then
				local path = {}
				for part in string.gmatch(rest, '[^%.]+') do path[#path + 1] = tonumber(part) or part end
				item.store, item.path = store, path
			end
		end
		if not wanted[key] and type(item) == 'table' and item.store and item.path and not PartWanted(key) then
			local now, found = E.Read(item.store, item.path)
			if found and B.Same(now, item.after) and not B.Same(now, item.before) then
				local value = nil
				if item.had then value = B.Copy(item.before) end
				if E.Write(item.store, item.path, value) then released = released + 1 end
			end
			ledger[key] = nil
		end
	end
	return released
end
Apply.ReleasePlan = ReleasePlan
Apply.MODULES = { 'uf', 'rf', 'rb', 'ab', 'chat', 'dm', 'qt', 'mm', 'cdm', 'np' }

-- The name BANZAI's profile takes: BANZAI, unless the user already has a profile of that name that BANZAI
-- did not make (then "BANZAI 2", ...).
local function ProfileName(state)
	if state.ownsProfile and state.banzaiProfile and E.ProfileExists(state.banzaiProfile) then
		return state.banzaiProfile -- the profile BANZAI made earlier
	end
	local name, n = B.PROFILE, 1
	while E.ProfileExists(name) do
		n = n + 1
		name = B.PROFILE .. ' ' .. n
	end
	return name
end

-- Apply BANZAI. Returns ok, result:
--   ok = false: result.blockers (preflight) or result.error; nothing was written
--   ok = true : result.changed / unchanged / skipped, result.profile, result.baseline, result.created
function Apply.Apply()
	local pre = Preflight.Run()
	if not pre.ready then
		return false, { blockers = Preflight.Blockers(pre), preflight = pre }
	end
	local state = State()
	local active = E.ActiveProfile()
	local onBanzai = state.ownsProfile and state.banzaiProfile ~= nil and active == state.banzaiProfile
	local result = { created = false, switched = false }

	if not onBanzai then
		-- the baseline: this profile, and what it holds where BANZAI is about to write
		local plan = Apply.Plan()
		local baselineSnap = Snapshot(plan)
		local name = ProfileName(state)
		if E.ProfileExists(name) then
			local ok, err = E.SwitchProfile(name)
			if not ok then return false, { error = err } end
		else
			local before = E.AccountBookkeeping()
			local ok, err = E.CreateProfileFromCurrent(name)
			if not ok then return false, { error = err } end
			E.TidyNewProfile(name, before)
			result.created = true
			state.ledger = {} -- a new profile: nothing written to it yet
		end
		result.switched = true
		state.baselineProfile = active
		state.baseline = baselineSnap
		state.banzaiProfile = name
		state.ownsProfile = true
		state.createdProfile = state.createdProfile or result.created
	end

	-- the mapping, for the profile that is active now (the BANZAI profile)
	local plan = Apply.Plan()
	local written = {}
	local changed, unchanged, skipped = WritePlan(plan, state.ledger, written)
	local whole = Apply.Env()
	for _, key in ipairs(Apply.MODULES) do whole.modules[key] = true end
	whole.k = whole.k or 1 -- an unknown UI scale this session does not take the composition back either
	local released = ReleasePlan(plan, state.ledger, Mapping.Build(Intent.Get(), whole))
	changed = changed + released
	result.released = released
	for _, s in ipairs(plan.skipped) do skipped[#skipped + 1] = s end

	state.applied = true
	state.appliedVersion = B.VERSION
	state.appliedAt = time and time() or 0
	state.skipped = skipped
	state.reloadPending = (changed > 0 or result.switched) and true or state.reloadPending or false

	result.changed, result.unchanged, result.skipped = changed, unchanged, skipped
	result.written = written
	result.total = #plan.writes
	result.profile, result.baseline = state.banzaiProfile, state.baselineProfile
	result.barTexture, result.face = plan.barTexture, plan.face
	result.reload = state.reloadPending
	ns.Presentation.Refresh('apply') -- BANZAI's own surfaces follow the choices at once; EllesmereUI's frames with the reload
	return true, result
end

-- Restore Pre-Banzai. Returns ok, result (result.error when it could not).
function Apply.Restore()
	if B.InCombat() then return false, { error = 'in combat: Restore Pre-Banzai waits until combat ends' } end
	local state = State()
	if not state.applied then return false, { error = 'BANZAI is not applied: there is nothing to restore', nothing = true } end
	if not (E.Global() and E.Has('SwitchProfile') and E.Has('GetActiveProfileName')) then
		return false, { error = 'EllesmereUI is not loaded: its profile cannot be switched back (your profile ' .. tostring(state.baselineProfile) .. ' is untouched)' }
	end
	local baseline = state.baselineProfile
	if not (baseline and E.ProfileExists(baseline)) then
		return false, { error = 'the EllesmereUI profile that was active before BANZAI (' .. tostring(baseline) .. ') no longer exists. Profiles: ' .. table.concat(E.ProfileNames(), ', ') }
	end
	local result = { switched = false, repaired = 0, checked = 0, profile = baseline }
	if E.ActiveProfile() ~= baseline then
		local ok, err = E.SwitchProfile(baseline)
		if not ok then return false, { error = err } end
		result.switched = true
	end
	-- the snapshot against the profile now active: every value BANZAI recorded must be there
	for _, snap in pairs(state.baseline) do
		local value, found = E.Read(snap.store, snap.path)
		if found then
			result.checked = result.checked + 1
			if not B.Same(value, snap.value) then
				if E.Write(snap.store, snap.path, snap.value) then result.repaired = result.repaired + 1 end
			end
		end
	end
	state.applied = false
	state.restoredAt = time and time() or 0
	state.reloadPending = true
	result.reload = true
	-- BANZAI's own presentation: off at once, and what BANZAI moved outside EllesmereUI put back
	result.details = ns.Panels.RestoreDetails()
	ns.Presentation.Disable('restore')
	return true, result
end

-- Remove: after Restore, deletes BANZAI's profile and forgets the ledger. The account is then as before BANZAI.
function Apply.Remove()
	if B.InCombat() then return false, { error = 'in combat' } end
	local state = State()
	if state.applied then return false, { error = 'BANZAI is applied: Restore Pre-Banzai first' } end
	local name = state.banzaiProfile
	if name and state.ownsProfile and E.ProfileExists(name) then
		local ok, err = E.DeleteProfile(name)
		if not ok then return false, { error = err or ('could not delete the profile ' .. name) } end
	end
	local db = B.DB()
	db.state = {}
	ns.Presentation.Disable('remove')
	return true, { profile = name }
end

-- How much of the mapping is in place in the active profile: { inPlace, total, drift = { path text ... } }
function Apply.Verify()
	local plan = Apply.Plan()
	local inPlace, total, drift = 0, 0, {}
	for _, entry in ipairs(plan.writes) do
		local before, found = E.Read(entry.store, entry.path)
		if not Unsupported(entry, before, found) then
			total = total + 1
			if B.Same(before, entry.value) then inPlace = inPlace + 1 else drift[#drift + 1] = Mapping.PathText(entry) end
		end
	end
	return { inPlace = inPlace, total = total, drift = drift }
end

-- How much of the baseline snapshot the active profile holds: { same, total } (after Restore: all of it)
function Apply.BaselineCheck()
	local state = State()
	local same, total = 0, 0
	for _, snap in pairs(state.baseline) do
		local value, found = E.Read(snap.store, snap.path)
		if found then
			total = total + 1
			if B.Same(value, snap.value) then same = same + 1 end
		end
	end
	return { same = same, total = total }
end

-- APPLIED (on the BANZAI profile) | AWAY (applied, but another profile is active) | RESTORED | NEVER
function Apply.Status()
	local state = State()
	local active = E.Global() and E.ActiveProfile() or nil
	local status
	if state.applied then
		status = (active ~= nil and active == state.banzaiProfile) and 'APPLIED' or 'AWAY'
	elseif state.banzaiProfile then
		status = 'RESTORED'
	else
		status = 'NEVER'
	end
	return {
		status = status, active = active, profile = state.banzaiProfile, baseline = state.baselineProfile,
		reloadPending = state.reloadPending and true or false, appliedVersion = state.appliedVersion,
		skipped = state.skipped or {},
	}
end

-- A change of intent while BANZAI is applied: the mapping again (on the BANZAI profile only).
function Apply.Refresh()
	local state = State()
	if not state.applied or B.InCombat() then return false end
	if E.ActiveProfile() ~= state.banzaiProfile then return false end
	local ok, result = Apply.Apply()
	return ok, result
end

function Apply.OnLogin()
	local state = State()
	state.reloadPending = false -- the interface was just loaded: whatever was pending is built now
	ns.Presentation.Enable('login') -- on only while BANZAI is applied and its profile is the active one
	if ns.Resource then ns.Resource.Sync('login') end -- this character's class resource: BANZAI's bar or EllesmereUI's
	if B.CHANNEL ~= 'release' then
		B.Print(B.Title() .. ' - /banzai')
	end
	-- (1.1.2-dev with the automatic setup on, Setup.Login says what happens instead - Setup.lua)
	if state.applied and E.Global() and E.ActiveProfile() ~= state.banzaiProfile and not (ns.Setup and ns.Setup.Auto()) then
		B.Print('the EllesmereUI profile "' .. tostring(E.ActiveProfile()) .. '" is active, not "' .. tostring(state.banzaiProfile) .. '". /banzai apply returns to BANZAI; /banzai restore keeps this one.')
	end
end
