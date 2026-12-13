--[[
	BANZAI UI - EllesmereUI edition - InfoBar.lua

	The BANZAI bottom information strip (BANZAI UI 1.5.3, Banzai Art Bar.lua): one full-width, very dark glass
	strip with a thin green -> purple top edge. Content and order are BANZAI's:

	  left edge -> centre   HONOR  CONQUEST  MASTERY  HASTE  VERSATILITY  DURABILITY
	  centre (larger)       FPS  MS  TIME
	  centre -> right edge  SPEC  ILVL (PVE / PVP)  PROFESSIONS  FRIENDS  GUILD  GOLD

	Every value is the player's own client data (stats, currencies, durability, frame rate, latency, friends
	and guild counts, money). A value the client does not give is a dash, never a made-up zero, and an entry
	whose data this client's game does not have at all is left out. The centre group is read once a second;
	the rest follows the game's events. Nothing here knows EllesmereUI.

	The entries are frames of BANZAI's own, over nothing of anyone else's: a click opens the matching window
	of the game (out of combat only). They are plain frames, not buttons, and nothing here is secure.

	Every entry has a tooltip (0.4.0): the game's own GameTooltip, owned by that entry's own frame (which is as
	wide as its text and no wider), filled when it is shown from the same client calls and never kept up to
	date by a timer. A line whose value the client does not give is not written.
]]
local _, ns = ...
local Theme, Media, Presentation = ns.Theme, ns.Media, ns.Presentation

local InfoBar = {}
ns.InfoBar = InfoBar

InfoBar.HEIGHT = 32
InfoBar.TEXT = { value = 11, center = 15 }
InfoBar.CENTER_SEGMENT = 104
InfoBar.LABEL_GAP = 5
InfoBar.EDGE = { strips = 8, height = 2, alpha = 0.95 }
local FPS_GREEN = { 0.16, 1.00, 0.70 }
local MS_NORMAL = { 0.84, 0.90, 1.00 }
local HONOR_ID, CONQUEST_ID = 1792, 1602
local GOLD_ICON = '|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:0:0|t'
local SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 15, 16, 17 }

local function Safe(value)
	-- (asked first: a hidden value may not even be compared with nil)
	if Theme.IsSecret(value) or value == nil then return nil end
	return value
end

-- a window of the game's own, out of combat only
local function Open(name, ...)
	if InCombatLockdown and InCombatLockdown() then return false end
	local fn = _G[name]
	if type(fn) ~= 'function' then return false end
	return (pcall(fn, ...))
end
InfoBar.Open = Open

local function Hex(c) return '|cff' .. Theme.Hex(c) end

local function Thousands(n)
	local s = tostring(math.floor(n))
	local out = string.reverse((string.gsub(string.reverse(s), '(%d%d%d)', '%1,')))
	return (string.gsub(out, '^,', ''))
end
InfoBar.Thousands = Thousands

local function Currency(id)
	local info = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(id)
	local q = type(info) == 'table' and Safe(info.quantity) or nil
	return type(q) == 'number' and Thousands(q) or '-'
end

local function Percent(v)
	v = Safe(v)
	return type(v) == 'number' and string.format('%.1f%%', v) or '-'
end

-- has(): false when this client's game does not have the data at all (the entry is then left out)
InfoBar.ITEMS = {
	left = {
		{ key = 'honor', label = 'HONOR', color = { 1.00, 0.42, 0.30 }, value = function() return Currency(HONOR_ID) end, click = function() return Open('TogglePVPUI') end },
		-- (1.2.0 WoW Forever: no conquest, mastery or versatility in that game - Forever.ABSENT: those three are left out there)
		{ key = 'conquest', label = 'CONQUEST', color = { 1.00, 0.72, 0.22 }, has = function() return not ns.Forever.Absent('conquest') end, value = function() return Currency(CONQUEST_ID) end, click = function() return Open('TogglePVPUI') end },
		{ key = 'mastery', label = 'MASTERY', color = { 0.72, 0.48, 1.00 }, has = function() return GetMasteryEffect ~= nil and not ns.Forever.Absent('mastery') end,
			value = function() return Percent(GetMasteryEffect()) end, click = function() return Open('ToggleCharacter', 'PaperDollFrame') end },
		{ key = 'haste', label = 'HASTE', color = { 0.20, 0.92, 0.85 }, has = function() return GetHaste ~= nil end,
			value = function() return Percent(GetHaste()) end, click = function() return Open('ToggleCharacter', 'PaperDollFrame') end },
		{ key = 'versatility', label = 'VERSATILITY', color = { 0.58, 1.00, 0.32 }, has = function() return GetCombatRatingBonus ~= nil and GetVersatilityBonus ~= nil and not ns.Forever.Absent('versatility') end,
			value = function()
				local id = CR_VERSATILITY_DAMAGE_DONE or 29
				local a, b = Safe(GetCombatRatingBonus(id)), Safe(GetVersatilityBonus(id))
				if type(a) ~= 'number' or type(b) ~= 'number' then return '-' end
				return Percent(a + b)
			end, click = function() return Open('ToggleCharacter', 'PaperDollFrame') end },
		{ key = 'durability', label = 'DURABILITY', color = { 0.58, 1.00, 0.32 }, has = function() return GetInventoryItemDurability ~= nil end,
			value = function(item)
				local lowest
				for _, slot in ipairs(SLOTS) do
					local cur, max = GetInventoryItemDurability(slot)
					cur, max = Safe(cur), Safe(max)
					if type(cur) == 'number' and type(max) == 'number' and max > 0 then
						local p = cur / max * 100
						if not lowest or p < lowest then lowest = p end
					end
				end
				if not lowest then item.dynamic = nil return '-' end
				item.dynamic = (lowest >= 50 and { 0.58, 1.00, 0.32 }) or (lowest >= 25 and { 1.00, 0.80, 0.20 }) or { 1.00, 0.30, 0.30 }
				return string.format('%d%%', math.floor(lowest + 0.5))
			end, click = function() return Open('ToggleCharacter', 'PaperDollFrame') end },
	},
	center = {
		{ key = 'fps', label = 'FPS', color = FPS_GREEN, labelColor = FPS_GREEN, has = function() return GetFramerate ~= nil end,
			value = function()
				local fps = Safe(GetFramerate())
				return type(fps) == 'number' and tostring(math.floor(fps + 0.5)) or '-'
			end },
		{ key = 'ms', label = 'MS', color = MS_NORMAL, has = function() return GetNetStats ~= nil end,
			value = function(item)
				local _, _, home, world = GetNetStats()
				local ms = Safe(world) or Safe(home)
				if type(ms) ~= 'number' then item.dynamic = MS_NORMAL return '-' end
				item.dynamic = (ms < 150 and MS_NORMAL) or (ms < 300 and { 1.00, 0.80, 0.20 }) or { 1.00, 0.30, 0.30 }
				return tostring(ms)
			end },
		{ key = 'time', gradient = { { 0.95, 0.97, 1.00 }, { 0.78, 0.62, 1.00 } },
			value = function()
				local text = date('%I:%M %p')
				return (string.gsub(text, '^0', ''))
			end, click = function() return Open('ToggleCalendar') end },
	},
	right = {
		{ key = 'spec', label = 'SPEC', color = { 1, 1, 1 },
			value = function(item)
				item.dynamic = Theme.PlayerClassColor()
				-- (1.2.0 WoW Forever: the leading talent tree - its name and icon are the game's own; none: a dash)
				if ns.Forever.Active() then
					local tree = ns.Forever.PlayerSpec()
					if not tree then return '-' end
					return (tree.icon and ('|T' .. tree.icon .. ':12:12:0:0:64:64:5:59:5:59|t ') or '') .. string.upper(tree.name)
				end
				local index = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization and C_SpecializationInfo.GetSpecialization()) or (GetSpecialization and GetSpecialization()) or nil
				if type(Safe(index)) ~= 'number' then return '-' end
				local info = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo) or GetSpecializationInfo
				if not info then return '-' end
				local _, name, _, icon = info(index)
				name, icon = Safe(name), Safe(icon)
				if type(name) ~= 'string' then return '-' end
				return (icon and ('|T' .. icon .. ':12:12:0:0:64:64:5:59:5:59|t ') or '') .. string.upper(name)
			end, click = function()
				if PlayerSpellsUtil and PlayerSpellsUtil.ToggleClassTalentOrSpecFrame and not (InCombatLockdown and InCombatLockdown()) then return (pcall(PlayerSpellsUtil.ToggleClassTalentOrSpecFrame)) end
				return false
			end },
		{ key = 'ilvl', label = 'ILVL', color = { 0.62, 0.80, 1.00 }, has = function() return GetAverageItemLevel ~= nil end,
			value = function()
				local _, equipped, pvp = GetAverageItemLevel()
				equipped, pvp = Safe(equipped), Safe(pvp)
				if type(equipped) ~= 'number' then return '-' end
				local text = 'PVE ' .. math.floor(equipped)
				if type(pvp) == 'number' and pvp > 0 then text = text .. '  ' .. Hex({ 1.00, 0.55, 0.40 }) .. 'PVP ' .. math.floor(pvp) .. '|r' end
				return text
			end, click = function() return Open('ToggleCharacter', 'PaperDollFrame') end },
		{ key = 'professions', label = 'PROFESSIONS', color = { 0.96, 0.86, 0.56 }, has = function() return GetProfessions ~= nil and GetProfessionInfo ~= nil end,
			value = function()
				local parts = {}
				local p1, p2 = GetProfessions()
				for _, index in ipairs({ p1, p2 }) do
					if index then
						local _, icon, level = GetProfessionInfo(index)
						icon, level = Safe(icon), Safe(level)
						if icon then parts[#parts + 1] = '|T' .. icon .. ':12:12:0:0:64:64:5:59:5:59|t ' .. (level or '') end
					end
				end
				return #parts > 0 and table.concat(parts, '  ') or '-'
			end, click = function() return Open('ToggleProfessionsBook') end },
		{ key = 'friends', label = 'FRIENDS', color = { 0.40, 0.76, 1.00 },
			value = function()
				local online = C_FriendList and C_FriendList.GetNumOnlineFriends and Safe(C_FriendList.GetNumOnlineFriends())
				local bn = BNGetNumFriends and Safe((select(2, BNGetNumFriends())))
				if type(online) ~= 'number' and type(bn) ~= 'number' then return '-' end
				return tostring((type(online) == 'number' and online or 0) + (type(bn) == 'number' and bn or 0))
			end, click = function() return Open('ToggleFriendsFrame', 1) end },
		{ key = 'guild', label = 'GUILD', color = { 0.35, 1.00, 0.50 },
			value = function()
				if not (IsInGuild and IsInGuild() and GetNumGuildMembers) then return '-' end
				local _, online = GetNumGuildMembers()
				online = Safe(online)
				return type(online) == 'number' and tostring(online) or '-'
			end, click = function() return Open('ToggleGuildFrame') end },
		{ key = 'gold', color = { 1.00, 0.82, 0.25 }, has = function() return GetMoney ~= nil end,
			value = function()
				local money = Safe(GetMoney())
				if type(money) ~= 'number' then return '-' end
				return Thousands(money / 10000) .. ' ' .. GOLD_ICON
			end, click = function() return Open('ToggleAllBags') end },
	},
}
---------------------------------------------------------------------------
-- Tooltips: InfoBar.TIPS[key] = { title, hint (what a click opens), lines = function(add) }
-- add(left [, right]): one line; a value the client does not give is simply not added.
---------------------------------------------------------------------------
local function Number(v)
	v = Safe(v)
	return type(v) == 'number' and v or nil
end
local function Text(v)
	v = Safe(v)
	return (type(v) == 'string' and v ~= '') and v or nil
end
local function Rating(id)
	return GetCombatRating and Number(GetCombatRating(id)) or nil
end
local function Coins(copper)
	local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, math.floor(copper) % 100
	return Thousands(gold) .. string.format(' g  %d s  %d c', silver, rest)
end
InfoBar.Coins = Coins

local function CurrencyTip(id, word)
	return function(add)
		local info = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(id)
		if type(info) ~= 'table' then return end
		local q, max, earned = Number(info.quantity), Number(info.maxQuantity), Number(info.totalEarned)
		if q then add(word, Thousands(q)) end
		if max and max > 0 then
			if Safe(info.useTotalEarnedForMaxQty) and earned then add('Earned this season', Thousands(earned) .. ' / ' .. Thousands(max)) else add('Most you can hold', Thousands(max)) end
		end
	end
end

-- 1.1.0-dev10 CONQUEST: the season, the week, what can be spent, the weapon token.
--   info: what C_CurrencyInfo.GetCurrencyInfo gives for Conquest; weapon: the player's own threshold (the game
--   names none: /banzaie conquest weapon <amount>), 0 for none. Every field is asked for on its own: one the client
--   does not give, or gives hidden, reads '-' and takes nothing else with it. Returns { { left, right } ... }.
--     quantity                  what can be spent now
--     totalEarned               what was earned this season
--     maxQuantity               the season's cap when useTotalEarnedForMaxQty says so (else: the most one can hold)
--     quantityEarnedThisWeek / maxWeeklyQuantity    the week; a cap of 0 is the game's "no cap"
local function Count(v) return v and Thousands(v) or '-' end
local function Cap(v)
	if not v then return '-' end
	return (v > 0) and Thousands(v) or 'no cap'
end
function InfoBar.ConquestLines(info, weapon)
	if Theme.IsSecret(info) or type(info) ~= 'table' then info = {} end
	local spend, earned, week = Number(info.quantity), Number(info.totalEarned), Number(info.quantityEarnedThisWeek)
	local max, weekMax = Number(info.maxQuantity), Number(info.maxWeeklyQuantity)
	local counts = Safe(info.useTotalEarnedForMaxQty)
	-- the season's cap: maxQuantity only when the game says it counts what was earned; without that word it is unknown
	local cap
	if counts == true then cap = max elseif counts == false and max == 0 then cap = 0 end
	local lines = {}
	local season = Count(earned) .. ' / ' .. Cap(cap)
	-- (the percent is cut, not rounded: 100 % is never shown before the cap is reached)
	if earned and cap and cap > 0 then season = season .. string.format(' (%.1f%%)', math.floor(earned / cap * 1000) / 10) end
	lines[#lines + 1] = { 'Season earned', season }
	lines[#lines + 1] = { 'This week', Count(week) .. ' / ' .. Cap(weekMax) }
	lines[#lines + 1] = { 'Spendable now', Count(spend) }
	if counts == false and max and max > 0 then lines[#lines + 1] = { 'Most you can hold', Thousands(max) } end
	weapon = Number(weapon)
	if weapon and weapon > 0 then
		lines[#lines + 1] = { 'Weapon token', Count(earned) .. ' / ' .. Thousands(weapon) .. ' conquest' }
		local left = '-'
		if earned then left = (earned >= weapon) and 'reached' or (Thousands(weapon - earned) .. ' to go') end
		lines[#lines + 1] = { 'To the weapon token', left }
	else
		lines[#lines + 1] = { 'Weapon token: set its conquest with /banzaie conquest weapon <amount>' }
	end
	return lines
end
local function ConquestTip(add)
	local ok, info = pcall(function() return C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(CONQUEST_ID) end)
	local intent = ns.Intent and ns.Intent.Get and ns.Intent.Get()
	for _, line in ipairs(InfoBar.ConquestLines(ok and info or nil, intent and intent.conquestWeapon)) do add(line[1], line[2]) end
end

InfoBar.TIPS = {
	honor = { title = 'HONOR', hint = 'the PvP window', lines = function(add)
		pcall(CurrencyTip(HONOR_ID, 'Honor'), add) -- (a failing currency call does not take the honor level with it)
		local level = UnitHonorLevel and Number(UnitHonorLevel('player'))
		if level then add('Honor level', tostring(level)) end
		local cur, max = UnitHonor and Number(UnitHonor('player')), UnitHonorMax and Number(UnitHonorMax('player'))
		if cur and max and max > 0 then add('Toward the next level', Thousands(cur) .. ' / ' .. Thousands(max)) end
	end },
	conquest = { title = 'CONQUEST', hint = 'the PvP window', lines = ConquestTip },
	mastery = { title = 'MASTERY', hint = 'the character window', lines = function(add)
		local v = GetMasteryEffect and Number(GetMasteryEffect())
		if v then add('Mastery', string.format('%.2f%%', v)) end
		local r = Rating(CR_MASTERY or 26)
		if r then add('Rating', Thousands(r)) end
	end },
	haste = { title = 'HASTE', hint = 'the character window', lines = function(add)
		local v = GetHaste and Number(GetHaste())
		if v then add('Haste', string.format('%.2f%%', v)) end
		local r = Rating(CR_HASTE_MELEE or 18)
		if r then add('Rating', Thousands(r)) end
	end },
	versatility = { title = 'VERSATILITY', hint = 'the character window', lines = function(add)
		if not (GetCombatRatingBonus and GetVersatilityBonus) then return end
		local done, taken = CR_VERSATILITY_DAMAGE_DONE or 29, CR_VERSATILITY_DAMAGE_TAKEN or 31
		local a, b = Number(GetCombatRatingBonus(done)), Number(GetVersatilityBonus(done))
		if a and b then add('Damage and healing done', string.format('+%.2f%%', a + b)) end
		local c, d = Number(GetCombatRatingBonus(taken)), Number(GetVersatilityBonus(taken))
		if c and d then add('Damage taken', string.format('-%.2f%%', c + d)) end
		local r = Rating(done)
		if r then add('Rating', Thousands(r)) end
	end },
	durability = { title = 'DURABILITY', hint = 'the character window', lines = function(add)
		if not GetInventoryItemDurability then return end
		local lowest, lowestSlot, count = nil, nil, 0
		for _, slot in ipairs(SLOTS) do
			local cur, max = GetInventoryItemDurability(slot)
			cur, max = Number(cur), Number(max)
			if cur and max and max > 0 then
				count = count + 1
				local p = cur / max * 100
				if not lowest or p < lowest then lowest, lowestSlot = p, slot end
			end
		end
		if not lowest then return end
		add('Lowest item', string.format('%d%%', math.floor(lowest + 0.5)))
		local link = GetInventoryItemLink and Text(GetInventoryItemLink('player', lowestSlot))
		if link then add(link) end
		add('Items that wear', tostring(count))
	end },
	fps = { title = 'FRAMES PER SECOND', lines = function(add)
		local v = GetFramerate and Number(GetFramerate())
		if v then add('Now', string.format('%.0f fps', v)) end
	end },
	ms = { title = 'LATENCY', lines = function(add)
		if not GetNetStats then return end
		local _, _, home, world = GetNetStats()
		home, world = Number(home), Number(world)
		if home then add('Home', home .. ' ms') end
		if world then add('World', world .. ' ms') end
	end },
	time = { title = 'TIME', hint = 'the calendar', lines = function(add)
		add('Your time', (string.gsub(date('%I:%M %p'), '^0', '')))
		if GetGameTime then
			local h, m = GetGameTime()
			h, m = Number(h), Number(m)
			if h and m then add('Realm time', string.format('%d:%02d %s', (h % 12 == 0) and 12 or (h % 12), m, (h < 12) and 'AM' or 'PM')) end
		end
		add('Date', date('%A, %d %B %Y'))
	end },
	spec = { title = 'SPECIALIZATION', hint = 'talents and specialization', lines = function(add)
		if ns.Forever.Active() then
			-- (1.2.0 WoW Forever: talent trees, no specialisation and no role)
			local tree, trees = ns.Forever.TalentTree()
			if tree then add('Talent tree', tree.name) end
			local points = ns.Forever.PointsText(trees)
			if points then add('Points', points) end
			local class = UnitClass and Text((UnitClass('player')))
			if class then add('Class', class) end
			return
		end
		local index = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization and C_SpecializationInfo.GetSpecialization()) or (GetSpecialization and GetSpecialization()) or nil
		index = Number(index)
		if not index then return end
		local info = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo) or GetSpecializationInfo
		if info then
			local _, name = info(index)
			if Text(name) then add('Specialization', name) end
		end
		local role = GetSpecializationRole and Text(GetSpecializationRole(index))
		if role then add('Role', Text(_G[role]) or role) end
		local class = UnitClass and Text((UnitClass('player')))
		if class then add('Class', class) end
	end },
	ilvl = { title = 'ITEM LEVEL', hint = 'the character window', lines = function(add)
		if not GetAverageItemLevel then return end
		local overall, equipped, pvp = GetAverageItemLevel()
		overall, equipped, pvp = Number(overall), Number(equipped), Number(pvp)
		if equipped then add('Equipped', string.format('%.1f', equipped)) end
		if overall then add('Overall (with your bags)', string.format('%.1f', overall)) end
		if pvp and pvp > 0 then add('In PvP', string.format('%.1f', pvp)) end
	end },
	professions = { title = 'PROFESSIONS', hint = 'the professions book', lines = function(add)
		if not (GetProfessions and GetProfessionInfo) then return end
		local list = { GetProfessions() }
		for i = 1, 5 do
			local index = list[i]
			if index then
				local name, _, level, max = GetProfessionInfo(index)
				name, level, max = Text(name), Number(level), Number(max)
				if name then add(name, level and (level .. ((max and max > 0) and (' / ' .. max) or '')) or nil) end
			end
		end
	end },
	friends = { title = 'FRIENDS', hint = 'the friends list', lines = function(add)
		local total = C_FriendList and C_FriendList.GetNumFriends and Number(C_FriendList.GetNumFriends())
		local online = C_FriendList and C_FriendList.GetNumOnlineFriends and Number(C_FriendList.GetNumOnlineFriends())
		if online then add('Character friends online', online .. (total and (' / ' .. total) or '')) end
		if BNGetNumFriends then
			local bnTotal, bnOnline = BNGetNumFriends()
			bnTotal, bnOnline = Number(bnTotal), Number(bnOnline)
			if bnOnline then add('Battle.net friends online', bnOnline .. (bnTotal and (' / ' .. bnTotal) or '')) end
		end
	end },
	guild = { title = 'GUILD', hint = 'the guild window', lines = function(add)
		if not (IsInGuild and Safe(IsInGuild())) then add('You are not in a guild') return end
		local name = GetGuildInfo and Text((GetGuildInfo('player')))
		if name then add(name) end
		if GetNumGuildMembers then
			local total, online = GetNumGuildMembers()
			total, online = Number(total), Number(online)
			if online then add('Online', online .. (total and (' / ' .. total) or '')) end
		end
	end },
	gold = { title = 'GOLD', hint = 'your bags', lines = function(add)
		local money = GetMoney and Number(GetMoney())
		if money then add('This character', Coins(money)) end
		-- the Warband bank's gold: only where the client has the call for it
		local account = Enum and Enum.BankType and Enum.BankType.Account
		if C_Bank and C_Bank.FetchDepositedMoney and account ~= nil then
			local ok, deposited = pcall(C_Bank.FetchDepositedMoney, account)
			deposited = ok and Number(deposited) or nil
			if deposited then add('Warband bank', Coins(deposited)) end
		end
	end },
}

-- the lines of an entry's tooltip, read now: title, { { left, right } ... }, hint
function InfoBar.Tip(key)
	local tip = InfoBar.TIPS[key]
	if not tip then return nil end
	local lines = {}
	local function add(left, right)
		if type(left) == 'string' and left ~= '' then lines[#lines + 1] = { left, (type(right) == 'string') and right or nil } end
	end
	pcall(tip.lines, add)
	return tip.title, lines, tip.hint
end

function InfoBar.ShowTip(item)
	if not GameTooltip then return false end
	-- Bottom-panel tooltips: their switch, and in combat only when asked for
	local intent = ns.Intent.Get()
	if not intent.panelTips then return false end
	if ns.B.InCombat() and not intent.panelTipsCombat then return false end
	local title, lines, hint = InfoBar.Tip(item.def.key)
	if not title then return false end
	if intent.panelTipAnchor == 'CURSOR' then GameTooltip:SetOwner(item, 'ANCHOR_CURSOR') else GameTooltip:SetOwner(item, 'ANCHOR_TOP', 0, 6) end
	GameTooltip:ClearLines()
	GameTooltip:AddLine(Theme.GradientText(title, Theme.COLORS.lime, Theme.COLORS.violet))
	for _, line in ipairs(lines) do
		if line[2] then
			GameTooltip:AddDoubleLine(line[1], line[2], Theme.LABEL[1], Theme.LABEL[2], Theme.LABEL[3], Theme.INK[1], Theme.INK[2], Theme.INK[3])
		else
			GameTooltip:AddLine(line[1], Theme.INK[1], Theme.INK[2], Theme.INK[3], true)
		end
	end
	if #lines == 0 then GameTooltip:AddLine('The game gives no value here at the moment.', Theme.LABEL[1], Theme.LABEL[2], Theme.LABEL[3], true) end
	if hint and item.def.click then GameTooltip:AddLine('Click: ' .. hint, 0.45, 0.47, 0.52) end
	GameTooltip:Show()
	InfoBar.tipOwner = item
	return true
end

function InfoBar.HideTip(item)
	if InfoBar.tipOwner == item then InfoBar.tipOwner = nil end
	if GameTooltip then GameTooltip:Hide() end
end

InfoBar.GROUPS = { 'left', 'center', 'right' }

function InfoBar.Has(def)
	if not def.has then return true end
	local ok, has = pcall(def.has)
	return ok and has and true or false
end

local function NewItem(parent, def, big)
	local item = CreateFrame('Frame', nil, parent)
	item.def, item.big = def, big
	item.value = item:CreateFontString(nil, 'OVERLAY')
	item.value:SetPoint('LEFT', item, 'LEFT', 0, 0)
	if def.label then
		item.label = item:CreateFontString(nil, 'OVERLAY')
		item.label:SetPoint('BOTTOMRIGHT', item.value, 'BOTTOMLEFT', -InfoBar.LABEL_GAP, 1)
	end
	-- its own frame is its hit region: as wide as its text (InfoBar.Flow), no wider
	local tipped = InfoBar.TIPS[def.key] ~= nil
	item:EnableMouse((def.click or tipped) and true or false)
	if def.click then item:SetScript('OnMouseUp', function() def.click(def) end) end
	if tipped then
		item:SetScript('OnEnter', function(self) InfoBar.ShowTip(self) end)
		item:SetScript('OnLeave', function(self) InfoBar.HideTip(self) end)
	end
	return item
end

local function ItemWidth(item)
	local w = item.value:GetStringWidth() or 0
	if item.label then w = w + InfoBar.LABEL_GAP + (item.label:GetStringWidth() or 0) end
	return math.ceil(w)
end

function InfoBar.Build(ctx)
	local f = CreateFrame('Frame', 'BanzaiEllesmereInfoBar', ctx.root)
	f:SetFrameStrata('LOW')
	f:SetFrameLevel(1)
	f:SetPoint('BOTTOMLEFT', ctx.root, 'BOTTOMLEFT', 0, 0)
	f:SetPoint('BOTTOMRIGHT', ctx.root, 'BOTTOMRIGHT', 0, 0)
	f:SetHeight(InfoBar.HEIGHT)
	f.glass = f:CreateTexture(nil, 'BACKGROUND')
	f.glass:SetAllPoints()
	f.edges = {}
	for i = 1, InfoBar.EDGE.strips do
		local edge = f:CreateTexture(nil, 'BORDER')
		edge:SetTexture(Theme.WHITE)
		edge:SetHeight(InfoBar.EDGE.height)
		f.edges[i] = edge
	end
	f.items = {}
	for _, group in ipairs(InfoBar.GROUPS) do
		local index = 0
		for _, def in ipairs(InfoBar.ITEMS[group]) do
			if InfoBar.Has(def) then
				index = index + 1
				local item = NewItem(f, def, group == 'center')
				item.group, item.index = group, index
				f.items[#f.items + 1] = item
			end
		end
	end
	for _, event in ipairs({ 'CURRENCY_DISPLAY_UPDATE', 'HONOR_XP_UPDATE', 'COMBAT_RATING_UPDATE', 'MASTERY_UPDATE', 'UNIT_STATS',
		'UPDATE_INVENTORY_DURABILITY', 'PLAYER_SPECIALIZATION_CHANGED', 'PLAYER_EQUIPMENT_CHANGED', 'PLAYER_AVG_ITEM_LEVEL_UPDATE',
		'SKILL_LINES_CHANGED', 'FRIENDLIST_UPDATE', 'BN_FRIEND_ACCOUNT_ONLINE', 'BN_FRIEND_ACCOUNT_OFFLINE', 'GUILD_ROSTER_UPDATE', 'PLAYER_MONEY' }) do
		pcall(f.RegisterEvent, f, event)
	end
	f:SetScript('OnEvent', function() if f:IsShown() then InfoBar.Update() end end)
	f:SetScript('OnSizeChanged', function() if f:IsShown() then InfoBar.Layout() end end)
	if C_Timer and C_Timer.NewTicker then
		InfoBar.ticker = C_Timer.NewTicker(1, function() if f:IsShown() then InfoBar.Update(true) end end)
	end
	f:Hide()
	InfoBar.frame = f
	return f
end

local function Width(f)
	local w = f.GetWidth and f:GetWidth()
	if type(w) ~= 'number' or Theme.IsSecret(w) or w < 100 then return 768 / Theme.DESIGN_SCALE * 16 / 9 end
	return w
end

-- Every item gets its own segment of its group (its text width plus an equal share of the free space) and
-- its label + value pair is centred in it: the left group from the left margin to the centre group, the
-- centre group in fixed segments around the screen centre, the right group from there to the right margin.
function InfoBar.Flow()
	local f = InfoBar.frame
	if not f then return end
	local width = Width(f)
	local margin, groupGap = 10, 24
	local groups = { left = {}, center = {}, right = {} }
	for _, item in ipairs(f.items) do table.insert(groups[item.group], item) end
	local function centre(list, x0, x1, fixed)
		local used = 0
		for _, item in ipairs(list) do item.w = ItemWidth(item) used = used + item.w end
		local share = math.max(0, (x1 - x0) - used) / math.max(1, #list)
		local x = x0
		for _, item in ipairs(list) do
			local seg = fixed or (item.w + share)
			local labelW = item.label and (math.ceil(item.label:GetStringWidth() or 0) + InfoBar.LABEL_GAP) or 0
			item:ClearAllPoints()
			item:SetWidth(math.max(1, item.w))
			item:SetPoint('LEFT', f, 'LEFT', x + seg / 2 - item.w / 2, -1)
			item.value:ClearAllPoints()
			item.value:SetPoint('LEFT', item, 'LEFT', labelW, 0)
			item.segment = { x, x + seg }
			x = x + seg
		end
	end
	local centerWidth = InfoBar.CENTER_SEGMENT * #groups.center
	local c0 = width / 2 - centerWidth / 2
	centre(groups.center, c0, c0 + centerWidth, InfoBar.CENTER_SEGMENT)
	centre(groups.left, margin, c0 - groupGap)
	centre(groups.right, c0 + centerWidth + groupGap, width - margin)
end

function InfoBar.Update(fastOnly)
	local f = InfoBar.frame
	if not f then return end
	for _, item in ipairs(f.items) do
		if not fastOnly or item.group == 'center' then
			local def = item.def
			local ok, text = pcall(def.value, def)
			if not ok or type(text) ~= 'string' then text = '-' end
			item.text = text
			if item.label then item.label:SetText(Hex(def.labelColor or Theme.LABEL) .. def.label .. '|r') end
			if def.gradient then
				item.value:SetText(Theme.GradientText((string.gsub(text, '|T.-|t', '')), def.gradient[1], def.gradient[2]))
			else
				item.value:SetText(Hex(def.dynamic or def.color) .. text .. '|r')
			end
		end
	end
	InfoBar.Flow()
end

function InfoBar.Layout()
	local f = InfoBar.frame
	if not f then return end
	local width = Width(f)
	-- Bar height, FPS / MS / time size, Text size
	local intent = ns.Intent.Get()
	local h = intent.barHeight or InfoBar.HEIGHT
	f:SetHeight(h)
	for _, item in ipairs(f.items) do
		local size = item.big and (intent.barCenterSize or InfoBar.TEXT.center) or (intent.barTextSize or InfoBar.TEXT.value)
		item:SetHeight(h - 2)
		if item.label then Media.SetInfoFont(item.label, math.max(8, size - 2), 'OUTLINE') end
		Media.SetInfoFont(item.value, size, 'OUTLINE')
	end
	local strips = #f.edges
	for i, edge in ipairs(f.edges) do
		edge:ClearAllPoints()
		edge:SetPoint('TOPLEFT', f, 'TOPLEFT', (i - 1) * width / strips, 0)
		edge:SetWidth(width / strips + 0.5)
		Theme.Gradient(edge, 'HORIZONTAL', Theme.FrameColor((i - 1) / strips), Theme.FrameColor(i / strips), InfoBar.EDGE.alpha, InfoBar.EDGE.alpha)
	end
	Theme.Glass(f.glass, ns.Intent.Get().barOpacity or Theme.GLASS_ALPHA) -- Bar glass opacity
	InfoBar.Update()
end

local surface = { id = 'infoBar', label = 'Bottom information strip', flag = 'infoBar' }
function surface.Build(ctx) InfoBar.Build(ctx) end
function surface.Layout()
	InfoBar.frame:Show()
	InfoBar.Layout()
	return 'SHOWN', #InfoBar.frame.items .. ' entries'
end
function surface.Hide() InfoBar.frame:Hide() end
Presentation.Register(surface)
