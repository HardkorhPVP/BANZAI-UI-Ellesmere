--[[
	BANZAI UI - EllesmereUI edition - Sync.lua

	Character Sync, in this edition's terms. What travels is BANZAI's visual intent (Intent.lua) and nothing
	else: the unit frame layout, the material, the bar texture, the display font and its size, the border, and
	which BANZAI surfaces are shown. No EllesmereUI setting, profile name, key binding, position of a frame the
	user moved, or setting of another addon is ever part of it - the receiving side turns the intent into
	EllesmereUI settings itself (Mapping.lua), in its own BANZAI profile.

	On EllesmereUI every character that applies BANZAI uses the same BANZAI profile and the same choices (they
	are saved for the account), so there is nothing to copy from character to character. Sync therefore does
	the two things that are left:

	  the master set   a named copy of the choices ("Save as master"), which can be previewed against the
	                   choices in use and taken back at any time
	  a transfer text  the same choices as one line of text, to carry to another account or installation
	                   (and to read the choices written by the ElvUI edition's semantic keys of the same name)

	Always in this order: Preview (a dry run: what would change, what stays, what is adapted, what is skipped)
	-> Apply (the choices in use are backed up first) -> Roll back (the backup returns). Never in combat.
]]
local _, ns = ...
local B, Intent, Theme = ns.B, ns.Intent, ns.Theme

local Sync = {}
ns.Sync = Sync

Sync.FORMAT = 'BANZAI-SYNC'
Sync.VERSION = 1
Sync.EDITION = 'EllesmereUI'
-- how a row of a preview reads
Sync.STATUS = {
	CHANGE = 'changes', SAME = 'already the same', ADAPTED = 'adapted', SKIPPED = 'skipped', PRESERVED = 'kept (not in the set)',
}

local function Store()
	local db = B.DB()
	if type(db.sync) ~= 'table' then db.sync = {} end
	return db.sync
end
Sync.Store = Store

-- the choices in use, as a set: BANZAI's own keys and values only
function Sync.Payload()
	local payload = Intent.Export()
	payload.format, payload.formatVersion, payload.edition = Sync.FORMAT, Sync.VERSION, Sync.EDITION
	return payload
end

local function Text(value)
	if type(value) == 'boolean' then return value and 'true' or 'false' end
	if type(value) == 'number' then return (string.gsub(string.format('%.3f', value), '%.?0+$', '')) end
	return tostring(value)
end
Sync.Text = Text

-- one line of text: BANZAI-SYNC:1:EllesmereUI:<intent version>:key=value;key=value
function Sync.Encode(payload)
	payload = payload or Sync.Payload()
	local parts = {}
	for _, key in ipairs(Intent.ORDER) do
		local value = payload.values[key]
		if value ~= nil then parts[#parts + 1] = key .. '=' .. Text(value) end
	end
	return table.concat({ Sync.FORMAT, tostring(Sync.VERSION), payload.edition or Sync.EDITION, tostring(payload.intentVersion or Intent.VERSION) }, ':') .. ':' .. table.concat(parts, ';')
end

-- a value as its key wants it: 'true' -> true for a switch, '1.05' -> 1.05 for a size, the word for a choice
local function Typed(key, raw)
	local rule = Intent.RULES[key]
	local kind = rule and rule[1]
	if kind == 'flag' then
		if raw == 'true' then return true end
		if raw == 'false' then return false end
		return raw
	end
	if kind == 'range' then return tonumber(raw) or raw end
	return raw
end

-- Reads a transfer text. Returns the set, or nil and why. Every key=value pair is kept as it stands (a key
-- BANZAI does not know is reported by the preview, not dropped here).
function Sync.Decode(text)
	if type(text) ~= 'string' then return nil, 'no text' end
	text = string.gsub(text, '^%s+', '')
	text = string.gsub(text, '%s+$', '')
	local format, version, edition, intentVersion, body = string.match(text, '^([%w%-]+):(%d+):([%w ]+):(%d+):(.*)$')
	if format ~= Sync.FORMAT then return nil, 'this is not a BANZAI sync text' end
	if tonumber(version) ~= Sync.VERSION then return nil, 'a sync text of another version (' .. tostring(version) .. ')' end
	local payload = { format = format, formatVersion = tonumber(version), edition = edition, intentVersion = tonumber(intentVersion), product = 'BANZAI', values = {}, order = {} }
	for pair in string.gmatch(body, '[^;]+') do
		local key, raw = string.match(pair, '^%s*([%w_%.]+)%s*=%s*(.-)%s*$')
		if key then
			payload.values[key] = Typed(key, raw)
			payload.order[#payload.order + 1] = key
		end
	end
	return payload
end

-- what a value would become here: the value, and whether it had to be adapted; nil when it cannot be taken
local function Adapt(key, value)
	if Intent.Valid(key, value) then return value, false end
	if key == 'displayFace' and type(value) == 'string' and Theme.RETIRED_FACES[value] then return 'BANZAI_DEFAULT', true end
	local rule = Intent.RULES[key]
	if rule and rule[1] == 'range' and type(value) == 'number' and value == value then
		return math.max(rule[2], math.min(rule[3], value)), true
	end
	return nil
end
Sync.Adapt = Adapt

-- The dry run. Nothing is written. Returns { rows = { { key, label, now, incoming, result, status, why } },
-- counts = { CHANGE, SAME, ADAPTED, SKIPPED, PRESERVED }, edition }.
function Sync.Preview(payload)
	local report = { rows = {}, counts = { CHANGE = 0, SAME = 0, ADAPTED = 0, SKIPPED = 0, PRESERVED = 0 }, edition = payload and payload.edition }
	if type(payload) ~= 'table' or type(payload.values) ~= 'table' then
		report.error = 'no set to preview'
		return report
	end
	local intent = Intent.Get()
	local function Row(key, incoming, result, status, why)
		report.rows[#report.rows + 1] = { key = key, label = Intent.LABELS[key] or key, now = intent[key], incoming = incoming, result = result, status = status, why = why }
		report.counts[status] = report.counts[status] + 1
	end
	for _, key in ipairs(Intent.ORDER) do
		local incoming = payload.values[key]
		if incoming == nil then
			Row(key, nil, intent[key], 'PRESERVED')
		else
			local value, adapted = Adapt(key, incoming)
			if value == nil then
				Row(key, incoming, intent[key], 'SKIPPED', 'not a value of this setting')
			elseif adapted then
				Row(key, incoming, value, 'ADAPTED', (key == 'displayFace') and 'a font that is no longer shipped: BANZAI Default' or 'brought into its limits')
			elseif value == intent[key] then
				Row(key, incoming, value, 'SAME')
			else
				Row(key, incoming, value, 'CHANGE')
			end
		end
	end
	-- what the set carries that is not a BANZAI choice of this edition: named, never taken
	local extra = {}
	for key in pairs(payload.values) do
		if Intent.DEFAULTS[key] == nil then extra[#extra + 1] = key end
	end
	table.sort(extra)
	for _, key in ipairs(extra) do
		report.rows[#report.rows + 1] = { key = key, label = key, incoming = payload.values[key], status = 'SKIPPED', why = 'not a BANZAI choice of the EllesmereUI edition' }
		report.counts.SKIPPED = report.counts.SKIPPED + 1
	end
	-- how many choices would really be different afterwards (an adapted value may be the one already in use)
	report.willChange = 0
	for _, row in ipairs(report.rows) do
		if (row.status == 'CHANGE' or row.status == 'ADAPTED') and row.result ~= row.now then report.willChange = report.willChange + 1 end
	end
	return report
end

-- the lines of a preview, for the page and for chat
function Sync.Lines(report)
	local lines = {}
	if report.error then return { report.error } end
	local c = report.counts
	lines[#lines + 1] = string.format('%d change, %d adapted, %d already the same, %d kept, %d skipped', c.CHANGE, c.ADAPTED, c.SAME, c.PRESERVED, c.SKIPPED)
	for _, row in ipairs(report.rows) do
		if row.status == 'CHANGE' or row.status == 'ADAPTED' then
			lines[#lines + 1] = string.format('%s: %s -> %s%s', row.label, Text(row.now), Text(row.result), row.why and (' (' .. row.why .. ')') or '')
		elseif row.status == 'SKIPPED' then
			lines[#lines + 1] = string.format('%s = %s: skipped (%s)', row.label, Text(row.incoming), row.why or '')
		end
	end
	return lines
end

-- Takes a set: the choices in use are backed up, then every row of the preview that changes is written.
-- Returns ok, the report (report.error when nothing was done).
function Sync.Apply(payload)
	local report = Sync.Preview(payload)
	if report.error then return false, report end
	if B.InCombat() then
		report.error = 'in combat: nothing was taken. Take the set again when combat ends.'
		return false, report
	end
	report.taken = 0
	if report.willChange == 0 then return true, report end -- nothing to take: the backup that is there stays
	local store = Store()
	store.backup = { values = B.Copy(Intent.Export().values), at = time and time() or 0, version = B.VERSION }
	for _, row in ipairs(report.rows) do
		if (row.status == 'CHANGE' or row.status == 'ADAPTED') and row.result ~= row.now then
			if Intent.Set(row.key, row.result) then report.taken = report.taken + 1 end
		end
	end
	if report.taken > 0 then
		local applied, result = ns.Apply.Refresh()
		if not applied then ns.Presentation.Refresh('sync') end
		report.reload = applied and result and result.changed > 0 or false
	end
	return true, report
end

-- The choices as they were before the last Sync.Apply. Returns ok, how many came back (or why not).
function Sync.Rollback()
	if B.InCombat() then return false, 'in combat' end
	local store = Store()
	local backup = store.backup
	if type(backup) ~= 'table' or type(backup.values) ~= 'table' then return false, 'there is no backup: nothing was taken yet' end
	local back = 0
	for _, key in ipairs(Intent.ORDER) do
		local value = backup.values[key]
		if value ~= nil and Intent.Valid(key, value) and Intent.Get()[key] ~= value then
			if Intent.Set(key, value) then back = back + 1 end
		end
	end
	store.backup = nil
	local reload = false
	if back > 0 then
		local applied, result = ns.Apply.Refresh()
		if not applied then ns.Presentation.Refresh('sync') end
		reload = applied and result and result.changed > 0 or false
	end
	return true, back, reload
end

-- The master set: a copy of the choices in use, kept until it is saved again.
function Sync.SaveMaster()
	local store = Store()
	local name = UnitName and UnitName('player') or nil
	if type(name) ~= 'string' or Theme.IsSecret(name) then name = nil end
	store.master = { payload = Sync.Payload(), at = time and time() or 0, by = name, version = B.VERSION }
	return store.master
end

function Sync.Master()
	local master = Store().master
	if type(master) ~= 'table' or type(master.payload) ~= 'table' or type(master.payload.values) ~= 'table' then return nil end
	return master
end

function Sync.HasBackup()
	local backup = Store().backup
	return type(backup) == 'table' and type(backup.values) == 'table'
end

-- what the SYNC page and /banzaie sync say about the state
function Sync.StatusLines()
	local lines = {}
	local master = Sync.Master()
	if master then
		local report = Sync.Preview(master.payload)
		lines[#lines + 1] = 'Master set: saved' .. (master.by and (' by ' .. master.by) or '') .. ' with ' .. tostring(master.version) .. '. Against the choices in use: ' .. report.willChange .. ' would change.'
	else
		lines[#lines + 1] = 'Master set: none saved yet.'
	end
	lines[#lines + 1] = Sync.HasBackup() and 'Backup: the choices before the last sync are kept (Roll back returns them).' or 'Backup: none.'
	return lines
end
