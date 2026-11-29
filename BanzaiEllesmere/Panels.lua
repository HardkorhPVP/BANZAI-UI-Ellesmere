--[[
	BANZAI UI - EllesmereUI edition - Panels.lua

	The BANZAI panels: CHAT, DAMAGE / HEALING, BUFFS, the minimap frame and OBJECTIVES. Each is a BANZAI
	chassis (Chassis.lua) of BANZAI's own that stands AROUND a surface someone else provides - the chat window,
	the meter windows, EllesmereUI's player buff icons, the minimap, the objective tracker - which keeps every
	bit of its behaviour: scrolling, links, the edit box, tabs, right-click menus, rows, tooltips, zoom,
	tracking, quest clicks. A chassis is mouse-disabled and sits behind its content (or, the minimap's, around it).

	Each chassis follows its content by anchors (Presentation.Follow), so the two stay together when the
	content moves or changes size; where the content is not there, the panel is not shown.

	  CHAT        the chassis around ChatFrame1, the CHAT title on the top stalk. The channel labels on the
	              bamboo header are BANZAI's own (the title's font at half its size, never under a readable
	              minimum on the screen; the selected window 100 %, the others 50 %): one over each docked
	              chat window's real tab. They take no clicks: every click, drag and menu is the game's own
	              tab under the label. EllesmereUI's tab text there is made transparent (Mapping.lua).
	  METER       Details is BANZAI's meter. With Details: its two windows side by side inside the chassis
	              (placed through Details' own window API, their earlier places kept for Restore), DAMAGE and
	              HEALING on the top stalk, the divider between them. Without Details: EllesmereUI's own meter
	              window fills the chassis under the one title DAMAGE. Never both meters (Mapping.lua).
	              Nothing else stands on the header: the titles only (0.4.0).
	  BUFFS       the chassis around EllesmereUI's Player Aura Bars buff container, BUFFS on the bottom stalk.
	  MINIMAP     a bare chassis hugging the map, the zone name above it in the display font.
	  OBJECTIVES  the dark glass behind the tracker with BANZAI's gradient top edge and the OBJECTIVES title
	              (BANZAI UI 1.5.3's tracker has no bamboo).
]]
local _, ns = ...
local B, E, Theme, Media, Chassis, Presentation = ns.B, ns.Ellesmere, ns.Theme, ns.Media, ns.Chassis, ns.Presentation

local Panels = {}
ns.Panels = Panels

-- gutters between a stalk's inner edge and the content (BANZAI UI 1.5.3, Compat.FILL / BUFFS / DETAILS)
Panels.CHAT = { gutter = 4, tabRow = 24, tabLift = 2, drop = 2 }
Panels.METER = { width = 224.655, height = 128, gap = 15, right = -29.995, bottom = 42, gutter = 4, top = 12, frameWidth = 493.31, frameHeight = 161 }
Panels.BUFFS = { pad = 5, padBottom = 18 }
Panels.MINIMAP = { zoneGap = 5, zoneSize = 16, zoneHeight = 18 }
Panels.OBJECTIVES = { pad = 8, top = 24, edge = 2, strips = 4, titleSize = 14 }

local function Title(chassis, key, side, onBottom)
	return Chassis.Title(chassis, Theme.TITLES[key], side, onBottom)
end

local function LayTitle(title, ctx)
	local probe = title.text
	local path, size = Media.SetDisplayFont(probe, Chassis.TITLE.size, ctx.intent.displayFace, ctx.intent.displayScale, 'OUTLINE')
	Chassis.LayoutTitle(title, path, size, 'OUTLINE')
end

-- a chassis around a target frame: laid out again whenever its size changes
local function Around(chassis, target, insets)
	Presentation.Follow(chassis, target, insets, function(self, w, h)
		Chassis.Resize(self, w, h)
		for _, t in ipairs(self.titles or {}) do
			if t.font then Chassis.LayoutTitle(t, t.font, t.fontSize, t.fontFlags) end
		end
	end)
end

---------------------------------------------------------------------------
-- CHAT: the channel labels on the bamboo header
---------------------------------------------------------------------------
-- The game's real chat tabs stay the whole interaction: every selection, right-click menu, drag and whisper
-- tab is the game's own tab doing its own work. BANZAI never selects a window, never clicks a tab from its
-- own Lua and never hooks a chat dock function - EllesmereUI's chat module measured each of those to taint
-- the chat dock and break whisper windows (its EllesmereUIChat_Tabs.lua, EUI_Chat_Init.lua).
--
-- The game sizes a docked tab for its own small font and never wider than 90 units, so a name in the CHAT
-- title's font does not fit on its tab (0.4.1: "Ge...", "Com..."). The labels therefore stand on the free
-- top rail left and right of CHAT, each as wide as its whole name:
--   label   a frame of BANZAI's own with the name. It takes no click (clicks fall through) and only watches
--           the mouse pass (hover, the full name of a name that still had to be cut).
--   piece   where a label reaches beyond its own real tab, a secure button of the game's own kind
--           (SecureActionButtonTemplate, type "click") lies under it and hands the mouse click to that real
--           tab: the game's secure code clicks its own tab, with the same button. Where a label lies over its
--           own real tab there is no piece: the mouse is on the tab itself (so a tab can be dragged there).
--   shield  where a real tab lies under no label, a plain frame of BANZAI's takes the mouse, so a click on the
--           header never selects a window whose name is not there.
-- Holding ALT sets the pieces aside (the game's own visibility driver): every real tab is then under the
-- mouse where the game put it.
-- A whisper window in a tab of its own is EllesmereUI's to draw, on its real tab: while one is docked, and
-- on a client that does not let a tab be clicked this way, the labels stand on their real tabs as before
-- (TABS), cut to the tab's width.
-- Which window is selected is read from the dock, never written.
--
-- ratio: of the CHAT title's size. minPixels: the size wanted on the screen. floorPixels: never smaller than
-- this (the display font is a brush face: its letters close up below it). cap: never so large that a label
-- competes with the title. selected / inactive / hover: the label's opacity. pad: beside the letters. gap:
-- between two labels. clear: kept free beside CHAT. minWidth: a cut label keeps this many sizes of width.
Panels.TABS = { ratio = 0.5, minPixels = 20, floorPixels = 14, cap = 0.75, selected = 1.0, inactive = 0.5, hover = 0.85,
	pad = 2, gap = 9, clear = 10, minWidth = 4.5, unknownWidth = 7, hole = 6 }

local function Num(v) return not Theme.IsSecret(v) and type(v) == 'number' end

-- the label size wanted for a title size (both in BANZAI units) and the screen pixels one unit covers
function Panels.TabSize(titleSize, pixelsPerUnit)
	local T = Panels.TABS
	local size = titleSize * T.ratio
	if type(pixelsPerUnit) == 'number' and pixelsPerUnit > 0 then size = math.max(size, T.minPixels / pixelsPerUnit) end
	return math.min(size, titleSize * T.cap)
end

-- the sizes tried in turn, largest first: the wanted size, then down to the floor (half the title, or the
-- smallest readable size where that is larger)
function Panels.TabSizes(titleSize, pixelsPerUnit)
	local T = Panels.TABS
	local wanted = Panels.TabSize(titleSize, pixelsPerUnit)
	local floor = titleSize * T.ratio
	if type(pixelsPerUnit) == 'number' and pixelsPerUnit > 0 then floor = math.max(floor, T.floorPixels / pixelsPerUnit) end
	floor = math.min(floor, wanted)
	if wanted - floor < 0.25 then return { wanted } end
	return { wanted, (wanted + floor) / 2, floor }
end

-- The docked chat windows, in the dock's order, as the game's own chat dock says: { frame, tab, name,
-- selected }, and how many whisper windows are docked in a tab of their own (temporary: left to EllesmereUI,
-- which draws them in the whisper colour whatever its tab text colour is). Reads only.
function Panels.ChatWindows()
	local out, temporary = {}, 0
	local ok = pcall(function()
		local dock = _G.GENERAL_CHAT_DOCK
		local list = dock and type(_G.FCFDock_GetChatFrames) == 'function' and _G.FCFDock_GetChatFrames(dock) or nil
		if type(list) ~= 'table' then
			list = {}
			for i = 1, (_G.NUM_CHAT_WINDOWS or 10) do
				local cf = _G['ChatFrame' .. i]
				if type(cf) == 'table' and cf.isDocked then list[#list + 1] = cf end
			end
		end
		local selected = dock and type(_G.FCFDock_GetSelectedWindow) == 'function' and _G.FCFDock_GetSelectedWindow(dock) or nil
		for _, cf in ipairs(list) do
			local frameName = cf.GetName and cf:GetName()
			local tab = type(frameName) == 'string' and _G[frameName .. 'Tab'] or nil
			local id = cf.GetID and cf:GetID()
			if type(tab) == 'table' and cf.isTemporary then
				temporary = temporary + 1
			elseif type(tab) == 'table' then
				local name = (type(id) == 'number' and type(_G.GetChatWindowInfo) == 'function') and _G.GetChatWindowInfo(id) or nil
				if Theme.IsSecret(name) or type(name) ~= 'string' or name == '' then name = tab.GetText and tab:GetText() end
				if not Theme.IsSecret(name) and type(name) == 'string' and name ~= '' then
					out[#out + 1] = { frame = cf, tab = tab, name = name, selected = (selected ~= nil and cf == selected) }
				end
			end
		end
	end)
	if not ok then return {}, 0 end
	return out, temporary
end

local function TabAlpha(label)
	local T = Panels.TABS
	if label.entry and label.entry.selected then return T.selected end
	return label.hover and T.hover or T.inactive
end

local function PaintTab(label)
	label.alpha = TabAlpha(label)
	label.text:SetTextColor(Theme.INK[1], Theme.INK[2], Theme.INK[3], label.alpha)
end

-- A label watches the mouse pass over it and lets everything through: clicks and motion both go on to what
-- lies beneath (the client's own propagation switches). A client without them: the label takes no mouse.
local function ArmLabel(label)
	if label.armed then return end
	label.armed = true
	if not (label.SetMouseClickEnabled and label.SetMouseMotionEnabled and label.SetPropagateMouseClicks and label.SetPropagateMouseMotion) then
		label:EnableMouse(false)
		return
	end
	label:SetMouseClickEnabled(false)
	label:SetMouseMotionEnabled(true)
	label:SetPropagateMouseClicks(true)
	label:SetPropagateMouseMotion(true)
	label.watches = true
	label:SetScript('OnEnter', function(self)
		self.hover = true
		Panels.ChatTabState() -- (a look at the dock while the mouse is here costs nothing)
		PaintTab(self)
		-- a name that did not fit is told in full
		local cut = self.text.IsTruncated and self.text:IsTruncated()
		if cut and not Theme.IsSecret(cut) and GameTooltip and self.entry then
			GameTooltip:SetOwner(self, 'ANCHOR_TOP')
			GameTooltip:SetText(self.entry.name)
			GameTooltip:Show()
			self.tipped = true
		end
	end)
	label:SetScript('OnLeave', function(self)
		self.hover = nil
		PaintTab(self)
		if self.tipped and GameTooltip then GameTooltip:Hide() end
		self.tipped = nil
	end)
end

local function NewLabel(holder)
	local label = CreateFrame('Frame', nil, holder)
	label.banzaiDecoration = true
	label.text = label:CreateFontString(nil, 'OVERLAY')
	label.text:SetWordWrap(false)
	label.text:SetJustifyH('CENTER')
	return label
end

-- a frame's left and right edge from the chassis' left edge, in the chassis' own units (nil: not told)
local function Span(chassis, frame)
	local ok, left, right = pcall(function()
		local fl, fr, cl = frame:GetLeft(), frame:GetRight(), chassis:GetLeft()
		local a, b = frame:GetEffectiveScale(), chassis:GetEffectiveScale()
		if not (Num(fl) and Num(fr) and Num(cl) and Num(a) and Num(b)) or b <= 0 then return nil end
		return fl * a / b - cl, fr * a / b - cl
	end)
	if ok and left and right and right > left then return left, right end
	return nil
end

-- where the chassis stands on the screen, in its own units, and its units against UIParent's
local function Seat(chassis)
	local ok, left, top, scale = pcall(function()
		local l, t = chassis:GetLeft(), chassis:GetTop()
		local a, b = chassis:GetEffectiveScale(), UIParent:GetEffectiveScale()
		if not (Num(l) and Num(t) and Num(a) and Num(b)) or a <= 0 or b <= 0 then return nil end
		return l, t, a / b
	end)
	if ok and left then return left, top, scale end
	return nil
end

-- the free top rail: left and right of CHAT, clear of the rope ties at the corners
local function Rail(chassis)
	local P, TT = Chassis.PANEL, Chassis.TITLE
	local title, width = chassis.title, chassis.bw
	if type(width) ~= 'number' or type(title.x0) ~= 'number' or type(title.x1) ~= 'number' then return {} end
	local d = Chassis.Diameter(chassis)
	local edge = P.outer + d / 2 + P.tie * d / 2 + TT.bamboo
	local clear = Panels.TABS.clear
	local zones = {}
	if title.x0 - clear > edge then zones[#zones + 1] = { edge, title.x0 - clear } end
	if width - edge > title.x1 + clear then zones[#zones + 1] = { title.x1 + clear, width - edge } end
	return zones
end

-- Labels of these widths, in order, along the zones: { left, right } each, and whether every one has a place.
function Panels.PlaceTabs(widths, zones, gap)
	local out, z = {}, 1
	local x = zones[1] and zones[1][1]
	for i, w in ipairs(widths) do
		while zones[z] and x + w > zones[z][2] + 1e-6 do
			z = z + 1
			x = zones[z] and zones[z][1]
		end
		if not zones[z] then return out, false end
		out[i] = { x, x + w }
		x = x + w + gap
	end
	return out, true
end

local function Measure(probe, windows, font, size, flags)
	local T = Panels.TABS
	local widths = {}
	probe:SetFont(font, size, flags)
	for i, entry in ipairs(windows) do
		probe:SetText(entry.name)
		-- (the name's own width, whatever width the font string has: the newer call where the client has it)
		local ok, w = pcall(function()
			local whole = probe.GetUnboundedStringWidth and probe:GetUnboundedStringWidth()
			if Num(whole) and whole > 0 then return whole end
			return probe:GetStringWidth()
		end)
		widths[i] = ((ok and Num(w) and w > 0) and w or T.unknownWidth * size) + 2 * T.pad
	end
	probe:SetText('')
	return widths
end

-- The size and the places: the largest size at which every whole name has a place; at the smallest size the
-- longest names are cut, a little at a time, until all have one. Returns size, places, widths, whole.
function Panels.FitTabs(probe, windows, sizes, zones, font, flags)
	local T = Panels.TABS
	local widths
	for _, size in ipairs(sizes) do
		widths = Measure(probe, windows, font, size, flags)
		local placed, all = Panels.PlaceTabs(widths, zones, T.gap)
		if all then return size, placed, widths, true end
	end
	local size = sizes[#sizes]
	local floor, cap = T.minWidth * size, 0
	for _, w in ipairs(widths) do cap = math.max(cap, w) end
	while true do
		local cut = {}
		for i, w in ipairs(widths) do cut[i] = math.min(w, cap) end
		local placed, all = Panels.PlaceTabs(cut, zones, T.gap)
		if all or cap <= floor then return size, placed, cut, false end
		cap = math.max(floor, cap * 0.92)
	end
end

-- the pieces and shields are set aside (out of combat: a piece is a secure button)
local function ClearPieces(holder, from)
	for i = from, #holder.pieces do
		local piece = holder.pieces[i]
		if piece.driven and UnregisterStateDriver then UnregisterStateDriver(piece, 'visibility') end
		piece.driven = nil
		piece.label = nil
		piece:Hide()
	end
end
local function ClearShields(holder, from)
	for i = from, #holder.shields do holder.shields[i]:Hide() end
end

-- may the game's secure code click this tab for the mouse? (a client that says no: the labels stay on the tabs)
local function Clickable(tab)
	local ok, refused = pcall(function()
		if tab.IsForbidden and tab:IsForbidden() then return true end
		if tab.HasAccessConstraints and tab:HasAccessConstraints() then return true end
		local scripted = Enum and Enum.ForbiddenAspect and Enum.ForbiddenAspect.ScriptedInput
		if scripted and tab.HasAnyForbiddenAspects and tab:HasAnyForbiddenAspects(scripted) then return true end
		return false
	end)
	return ok and refused == false
end

function Panels.BuildChatTabs(chassis)
	local holder = CreateFrame('Frame', nil, chassis)
	holder:SetAllPoints(chassis)
	holder:SetFrameStrata('MEDIUM')
	holder:SetFrameLevel(20)
	holder:EnableMouse(false)
	holder.labels, holder.pieces, holder.shields = {}, {}, {}
	holder.probe = holder:CreateFontString(nil, 'BACKGROUND')
	holder.probe:SetWordWrap(false)
	holder.probe:SetAlpha(0)
	chassis.tabs = holder
	-- The dock changes by itself (a tab clicked, a window added, renamed, closed, moved). BANZAI hooks nothing
	-- of it: it looks at the dock again one frame after the game's own chat-window events and after any mouse
	-- button is released (a tab was perhaps clicked, the chat perhaps moved). Nothing is polled.
	local function Changed()
		if holder.queued or not (C_Timer and C_Timer.After) then return end
		holder.queued = true
		C_Timer.After(0, function()
			holder.queued = nil
			if Presentation.enabled and chassis:IsShown() then Panels.ChatTabState() end
		end)
	end
	local events = CreateFrame('Frame')
	for _, event in ipairs({ 'UPDATE_CHAT_WINDOWS', 'UPDATE_FLOATING_CHAT_WINDOWS', 'GLOBAL_MOUSE_UP' }) do pcall(events.RegisterEvent, events, event) end
	events:SetScript('OnEvent', Changed)
	Panels.ChatTabsChanged = Changed
end

-- what the labels were laid out for: the windows, their tabs' places, where the chassis stands
local function Signature(chassis, windows, temporary)
	local parts = { tostring(temporary) }
	local left, top = Seat(chassis)
	parts[#parts + 1] = left and string.format('%.1f %.1f %.1f', left, top, chassis.bw or 0) or '?'
	for _, entry in ipairs(windows) do
		local l, r = Span(chassis, entry.tab)
		parts[#parts + 1] = entry.name .. (l and string.format(' %.1f %.1f', l, r) or ' ?')
	end
	return table.concat(parts, '\n')
end

local function NewPiece(holder)
	-- (a child of the screen, not of the chassis: a secure frame makes its parents and anchors secure too)
	local piece = CreateFrame('Button', nil, UIParent, 'SecureActionButtonTemplate')
	piece.banzaiOwned = true
	piece:SetFrameStrata('MEDIUM')
	piece:SetFrameLevel(15)
	piece:RegisterForClicks('AnyUp', 'AnyDown')
	piece:SetAttribute('type', 'click')
	piece:Hide()
	holder.pieces[#holder.pieces + 1] = piece
	return piece
end

local function NewShield(holder)
	local shield = CreateFrame('Frame', nil, holder)
	shield.banzaiDecoration = true
	shield:SetFrameStrata('MEDIUM')
	shield:SetFrameLevel(14)
	shield:EnableMouse(true)
	shield:Hide()
	holder.shields[#holder.shields + 1] = shield
	return shield
end

-- TABS: one label exactly over each real tab (anchors: the game keeps them together), cut to its width
local function LayOnTabs(holder, windows, title, size)
	local T = Panels.TABS
	for i, entry in ipairs(windows) do
		local label = holder.labels[i]
		label:ClearAllPoints()
		label:SetPoint('TOPLEFT', entry.tab, 'TOPLEFT', 0, 0)
		label:SetPoint('BOTTOMRIGHT', entry.tab, 'BOTTOMRIGHT', 0, 0)
		label.text:SetFont(title.tabFont or title.font, size, title.fontFlags)
		label.text:SetText(entry.name)
		label.entry, label.cut = entry, nil
		PaintTab(label)
		label:Show()
	end
	ClearPieces(holder, 1)
	ClearShields(holder, 1)
	return #windows
end

-- RAIL: the labels on the free rail, the pieces under them, the shields over the real tabs no label is on
local function LayOnRail(chassis, holder, windows, title, size, placed, widths, line, band)
	local T = Panels.TABS
	local shown = 0
	local hits = {}
	for i, entry in ipairs(windows) do
		local label, place = holder.labels[i], placed[i]
		if place then
			label:ClearAllPoints()
			label:SetPoint('LEFT', chassis, 'TOPLEFT', place[1], -line)
			label:SetSize(widths[i], band)
			label.text:SetFont(title.tabFont or title.font, size, title.fontFlags)
			label.text:SetText(entry.name)
			label.entry = entry
			PaintTab(label)
			label:Show()
			shown = shown + 1
			-- (two labels side by side share the gap between them: no sliver of another tab shows through)
			hits[#hits + 1] = { place[1] - T.gap / 2, place[2] + T.gap / 2, entry = entry, label = label }
		else
			label.entry = nil
			label:Hide()
		end
	end
	-- the pieces: a label's whole width, less the part that lies over its own real tab
	local left, top, scale = Seat(chassis)
	local used = 0
	local function Piece(hit, x0, x1)
		if x1 - x0 < 0.5 then return end
		used = used + 1
		local piece = holder.pieces[used] or NewPiece(holder)
		piece:SetScale(scale)
		piece:ClearAllPoints()
		piece:SetPoint('TOPLEFT', UIParent, 'BOTTOMLEFT', left + x0, top - line + band / 2)
		piece:SetSize(x1 - x0, band)
		piece:SetAttribute('clickbutton', hit.entry.tab)
		piece.label, piece.x0, piece.x1 = hit.label, x0, x1
		if RegisterStateDriver then
			RegisterStateDriver(piece, 'visibility', '[mod:alt] hide; show')
			piece.driven = true
		else
			piece:Show()
		end
	end
	if left then
		for _, hit in ipairs(hits) do
			local l, r = Span(chassis, hit.entry.tab)
			local a, b = l and math.max(l, hit[1]), r and math.min(r, hit[2])
			if a and b - a >= T.hole then
				Piece(hit, hit[1], a)
				Piece(hit, b, hit[2])
			else
				Piece(hit, hit[1], hit[2])
			end
		end
	end
	ClearPieces(holder, used + 1)
	holder.seated = left and true or false
	-- the shields: the real tabs' row, less the labels
	local shields = 0
	local first, last = windows[1], windows[#windows]
	local rowLeft = first and Span(chassis, first.tab)
	local _, rowRight = Span(chassis, (last or first).tab)
	if left and rowLeft and rowRight then
		local x = rowLeft
		local function Shield(x0, x1)
			if x1 - x0 < 0.5 then return end
			shields = shields + 1
			local shield = holder.shields[shields] or NewShield(holder)
			shield:ClearAllPoints()
			shield:SetPoint('LEFT', chassis, 'TOPLEFT', x0, -line)
			shield:SetSize(x1 - x0, band)
			shield.x0, shield.x1 = x0, x1
			shield:Show()
		end
		for _, hit in ipairs(hits) do
			if hit[1] > x then Shield(x, math.min(hit[1], rowRight)) end
			x = math.max(x, hit[2])
			if x >= rowRight then break end
		end
		if x < rowRight then Shield(x, rowRight) end
	end
	ClearShields(holder, shields + 1)
	return shown
end

-- Lays the labels out. line: the top stalk's middle line under the chassis' top edge; band: the tab row's
-- height (both in the chassis' units). Returns shown, total, a word about how. Out of combat (the caller's rule).
function Panels.LayoutChatTabs(line, band)
	local chassis = Panels.chat
	local holder, title = chassis.tabs, chassis.title
	local T = Panels.TABS
	local windows, temporary = Panels.ChatWindows()
	if not title.font then return 0, #windows end
	-- the labels are in the title's font; a face that cannot draw one of the names gives way to the Information
	-- Font for all of them (one face on the rail, never a name with holes)
	title.tabFont = nil
	do
		local intent = ns.Intent.Get()
		local face = Theme.ResolveFace(intent.displayFace, (GetLocale and GetLocale()) or 'enUS')
		for _, entry in ipairs(windows) do
			if not Theme.FaceCovers(face, entry.name) then title.tabFont = Media.InfoFont() break end
		end
	end
	for i = 1, #windows do
		local label = holder.labels[i]
		if not label then
			label = NewLabel(holder)
			holder.labels[i] = label
		end
		ArmLabel(label)
		label.text:SetShadowOffset(1, -1)
		label.text:ClearAllPoints()
		label.text:SetPoint('LEFT', label, 'LEFT', T.pad, 0)
		label.text:SetPoint('RIGHT', label, 'RIGHT', -T.pad, 0)
	end
	for i = #windows + 1, #holder.labels do
		holder.labels[i].entry = nil
		holder.labels[i]:Hide()
	end
	local pixels = Theme.PixelScale(holder)
	local zones = Rail(chassis)
	local mode = 'RAIL'
	if #zones == 0 or temporary > 0 then mode = 'TABS' end
	for _, entry in ipairs(windows) do
		if not Clickable(entry.tab) then mode = 'TABS' end
	end
	local shown, size, whole
	if mode == 'RAIL' then
		local placed, widths
		size, placed, widths, whole = Panels.FitTabs(holder.probe, windows, Panels.TabSizes(title.fontSize, pixels), zones, title.tabFont or title.font, title.fontFlags)
		shown = LayOnRail(chassis, holder, windows, title, size, placed, widths, line, band)
	else
		size = Panels.TabSize(title.fontSize, pixels)
		shown = LayOnTabs(holder, windows, title, size)
	end
	holder.mode, holder.size, holder.whole, holder.shown = mode, size, whole, shown
	holder.line, holder.band = line, band
	holder.signature = Signature(chassis, windows, temporary)
	-- (where the chassis stands is not told yet: one more look, a frame later)
	if mode == 'RAIL' and not holder.seated and not holder.retried and Panels.ChatTabsChanged then
		holder.retried = true
		Panels.ChatTabsChanged()
	end
	local how = (mode == 'TABS') and 'on their tabs' or (whole and 'whole names' or 'the longest names cut')
	return shown, #windows, how .. string.format(', %.0f px', size * pixels)
end

-- The dock may have changed: the labels' state is the dock's answer now. The same windows in the same
-- places: only the opacity changes (also in combat: BANZAI's own font strings). Anything else: the shields
-- stand down at once (a new tab is not kept from the mouse) and the labels are laid out again, out of combat.
function Panels.ChatTabState()
	local chassis = Panels.chat
	local holder = chassis and chassis.tabs
	if not holder then return end
	local windows, temporary = Panels.ChatWindows()
	if Signature(chassis, windows, temporary) ~= holder.signature then
		ClearShields(holder, 1)
		B.AfterCombat('chatTabs', function() if Presentation.enabled and chassis:IsShown() then Presentation.Relayout('chatPanel') end end)
		return
	end
	for i, entry in ipairs(windows) do
		local label = holder.labels[i]
		if label and label.entry then
			label.entry = entry
			PaintTab(label)
		end
	end
end

-- the labels' secure pieces and shields are put away with the chassis (Restore Pre-Banzai, CHAT switched off)
function Panels.HideChatTabs()
	local holder = Panels.chat and Panels.chat.tabs
	if not holder then return end
	ClearShields(holder, 1)
	holder.signature = nil
	B.AfterCombat('chatPieces', function()
		if Presentation.enabled and Panels.chat:IsShown() then return end
		ClearPieces(holder, 1)
	end)
end

---------------------------------------------------------------------------
-- CHAT
---------------------------------------------------------------------------
local chat = { id = 'chatPanel', label = 'CHAT chassis', flag = 'chatPanel' }
function chat.Build(ctx)
	local chassis = Chassis.New(ctx.root, 'chat', { shortBottom = true, topDrop = Panels.CHAT.drop, strata = 'BACKGROUND', level = 0 })
	chassis.title = Title(chassis, 'CHAT', 'CENTER')
	Panels.BuildChatTabs(chassis)
	chassis:Hide()
	Panels.chat = chassis
end
function chat.Layout(ctx)
	local chassis = Panels.chat
	local target = E.Frame('ChatFrame1')
	if not target then
		chassis:Hide()
		Panels.HideChatTabs()
		return 'WAITING', 'no chat window'
	end
	local C = Panels.CHAT
	local inset = Chassis.Inset(chassis) + C.gutter
	-- the top stalk's middle line on the middle of EllesmereUI's tab row above the chat text (its tabHeight,
	-- in BANZAI units): the tabs stand on the bamboo
	local row = C.tabRow / ctx.k
	local line = Chassis.PANEL.outer + Chassis.Diameter(chassis) / 2 + C.drop
	local top = C.tabLift / ctx.k + row / 2 + Chassis.PANEL.outer + Chassis.Diameter(chassis) / 2 + C.drop
	Around(chassis, target, { left = inset, right = inset, top = top, bottom = inset })
	-- flush with the left screen edge: nothing of the frame runs off the screen
	local left = chassis.GetLeft and chassis:GetLeft()
	local flush = (type(left) == 'number' and not Theme.IsSecret(left) and left < Chassis.PANEL.ext * Chassis.Diameter(chassis)) and left or nil
	if chassis.flushLeft ~= flush then
		chassis.flushLeft, chassis.layoutKey = flush, nil
		Chassis.Layout(chassis)
	end
	Chassis.Paint(chassis, ctx.border, ctx.material)
	-- CHAT stays in the middle: the labels take the rail beside it
	LayTitle(chassis.title, ctx)
	chassis:Show()
	local shown, total, how = Panels.LayoutChatTabs(line, row)
	return 'SHOWN', shown .. ' of ' .. total .. ' channel labels' .. (how and (' (' .. how .. ')') or '')
end
function chat.Hide()
	Panels.chat:Hide()
	Panels.HideChatTabs()
end
Presentation.Register(chat)

---------------------------------------------------------------------------
-- DAMAGE / HEALING
---------------------------------------------------------------------------
local meter = { id = 'meterPanel', label = 'DAMAGE / HEALING chassis', flag = 'meterPanel' }

function Panels.DetailsLoaded()
	return E.AddOnLoaded('Details') and type(_G.Details) == 'table' and type(_G.Details.GetInstance) == 'function'
end

-- a Details window that is open: the instance and its base frame
local function DetailsWindow(index)
	local ok, instance = pcall(_G.Details.GetInstance, _G.Details, index)
	if not ok or type(instance) ~= 'table' or type(instance.baseframe) ~= 'table' then return nil end
	if instance.IsEnabled then
		local okE, enabled = pcall(instance.IsEnabled, instance)
		if okE and not enabled then return nil end
	end
	return instance, instance.baseframe
end
Panels.DetailsWindow = DetailsWindow

-- what a Details window shows: 1 damage, 2 healing, 3 resources, 4 utility
local ATTRIBUTE_TITLES = { 'DAMAGE', 'HEALING', 'RESOURCES', 'UTILITY' }
local function DetailsTitleKey(index)
	local instance = DetailsWindow(index)
	local attribute = index
	if instance and instance.GetDisplay then
		local ok, value = pcall(instance.GetDisplay, instance)
		if ok and type(value) == 'number' and not Theme.IsSecret(value) then attribute = value end
	end
	return ATTRIBUTE_TITLES[attribute] or ATTRIBUTE_TITLES[index] or 'DAMAGE'
end

-- a window's own scale (1 when it has none, or the client does not say)
function Panels.WindowScale(base)
	local scale = base.GetScale and base:GetScale()
	if type(scale) ~= 'number' or Theme.IsSecret(scale) or scale <= 0 then return 1 end
	return scale
end

-- Places the two Details windows side by side in BANZAI's composition, through Details' own window API.
-- Where each window was before BANZAI first moved it is kept (BanzaiEllesmereDB.state.details) and put back
-- by Panels.RestoreDetails. Out of combat only; a Details without this API is left alone.
function Panels.PlaceDetails(k)
	if not Panels.DetailsLoaded() or B.InCombat() then return 0 end
	local M = Panels.METER
	local state = ns.Apply.State()
	state.details = state.details or {}
	local placed = 0
	for index = 1, 2 do
		local instance, base = DetailsWindow(index)
		if instance and base and base.ClearAllPoints and base.SetPoint then
			if not state.details[index] then
				local kept = { }
				local okP, point, _, relPoint, x, y = pcall(base.GetPoint, base, 1)
				if okP and type(point) == 'string' and type(x) == 'number' and type(y) == 'number' then kept.point, kept.relPoint, kept.x, kept.y = point, relPoint, x, y end
				local w, h = base:GetWidth(), base:GetHeight()
				if type(w) == 'number' and type(h) == 'number' then kept.w, kept.h = w, h end
				state.details[index] = kept
			end
			local right = (index == 2) and M.right or (M.right - M.width - M.gap)
			-- a Details window may carry a scale of its own (BANZAI's Details profile: 0.75): its size and its
			-- offsets are in its own units
			local own = Panels.WindowScale(base)
			local ok = pcall(function()
				base:ClearAllPoints()
				base:SetPoint('BOTTOMRIGHT', UIParent, 'BOTTOMRIGHT', right * k / own, (M.bottom + ns.Mapping.BarLift(ns.Intent.Get())) * k / own)
				if instance.SetSize then instance:SetSize(M.width * k / own, M.height * k / own) else base:SetSize(M.width * k / own, M.height * k / own) end
				if instance.SaveMainWindowPosition then instance:SaveMainWindowPosition() end
			end)
			if ok then placed = placed + 1 end
		end
	end
	return placed
end

-- Meter style (BANZAI UI 1.5.3): BANZAI Current - the Details rows as they are; BANZAI Compact - thin
-- class-coloured bars, a small round class disc at the start of each row, the name above the bar in its class
-- colour, the value large and bright at the right on the same line, the rows tight together. Details stays the
-- meter and the authority for every number: only its own row settings are set, through its own window API
-- (the row table of each open window and SetBarSettings, which re-anchors and refreshes its rows). What each
-- window's rows were before BANZAI Compact is kept (BanzaiEllesmereDB.state.detailsRows) and put back by
-- BANZAI Current and by Restore Pre-Banzai. Out of combat only.
Panels.DETAILS_COMPACT = { rowHeight = 4, rowGap = 14, rowOffset = -15, iconOffset = 14, iconX = 0, iconY = 5, nameX = 21, nameSize = 12, valueSize = 13, textY = 1 }
Panels.DETAILS_ROW_KEYS = { 'height', 'space', 'row_offsets', 'icon_file', 'no_icon', 'start_after_icon', 'icon_size_offset', 'icon_offset', 'icon_mask', 'use_spec_icons', 'texts' }
Panels.DETAILS_DISCS = Theme.MEDIA .. 'BanzaiClassDiscs'

local function CompactText(point, relativePoint, x, justifyH, size, byClass, gap)
	return {
		anchor = { point = point, relativeTo = 'statusbar', relativePoint = relativePoint, x = x, y = Panels.DETAILS_COMPACT.textY, gap = gap },
		justifyH = justifyH, justifyV = 'middle',
		font = { size = size, outline = 'OUTLINE' },
		shadow = { color = { 0, 0, 0, 1 }, offset = { 1, -1 } },
		color = { byClass = byClass },
	}
end

function Panels.DetailsCompactRow(row)
	local C = Panels.DETAILS_COMPACT
	row.height = C.rowHeight
	row.space = type(row.space) == 'table' and B.Copy(row.space) or {}
	row.space.between = C.rowGap
	row.row_offsets = { left = 0, right = 0, top = C.rowOffset, bottom = 0 }
	row.icon_file = Panels.DETAILS_DISCS
	row.no_icon = false
	row.start_after_icon = false -- the bar runs under the icon; the name starts after it
	row.icon_size_offset = C.iconOffset
	row.icon_offset = { C.iconX, C.iconY }
	row.icon_mask = ''
	row.use_spec_icons = false
	row.texts = {
		[1] = CompactText('bottomleft', 'topleft', C.nameX, 'left', C.nameSize, true),
		[2] = CompactText('bottomright', 'topright', -73, 'right', C.valueSize, false, -4),
		[3] = CompactText('bottomright', 'topright', -38, 'right', C.valueSize, false, -4),
		[4] = CompactText('bottomright', 'topright', 0, 'right', C.valueSize, false),
		__version = 1,
	}
	return row
end

local function RefreshRows(instance, row)
	if type(instance.SetBarSettings) == 'function' then
		local between = type(row.space) == 'table' and row.space.between or nil
		pcall(instance.SetBarSettings, instance, row.height, nil, nil, nil, nil, nil, nil, nil, row.no_icon and '' or row.icon_file, row.start_after_icon, between, nil, row.icon_size_offset)
	elseif type(instance.InstanceRefreshRows) == 'function' then
		pcall(instance.InstanceRefreshRows, instance)
	end
end

-- Returns how many windows were restyled.
function Panels.StyleDetails(style)
	if not Panels.DetailsLoaded() or B.InCombat() then return 0 end
	local state = ns.Apply.State()
	local n = 0
	for index = 1, 2 do
		local instance = DetailsWindow(index)
		local row = instance and instance.row_info
		if type(row) == 'table' then
			local kept = type(state.detailsRows) == 'table' and state.detailsRows[index] or nil
			if style == 'COMPACT' and not kept then
				kept = { values = {}, had = {} }
				for _, key in ipairs(Panels.DETAILS_ROW_KEYS) do
					kept.had[key] = row[key] ~= nil
					kept.values[key] = B.Copy(row[key])
				end
				state.detailsRows = state.detailsRows or {}
				state.detailsRows[index] = kept
				Panels.DetailsCompactRow(row)
				RefreshRows(instance, row)
				n = n + 1
			elseif style ~= 'COMPACT' and kept then
				for _, key in ipairs(Panels.DETAILS_ROW_KEYS) do
					if kept.had[key] then row[key] = B.Copy(kept.values[key]) else row[key] = nil end
				end
				state.detailsRows[index] = nil
				RefreshRows(instance, row)
				n = n + 1
			end
		end
	end
	if type(state.detailsRows) == 'table' and next(state.detailsRows) == nil then state.detailsRows = nil end
	return n
end

function Panels.RestoreDetails()
	Panels.StyleDetails('CURRENT') -- the rows as they were before BANZAI Compact
	local state = ns.Apply.State()
	if type(state.details) ~= 'table' or not Panels.DetailsLoaded() or B.InCombat() then return 0 end
	local restored = 0
	for index, kept in pairs(state.details) do
		local instance, base = DetailsWindow(index)
		if instance and base and kept.point then
			local ok = pcall(function()
				base:ClearAllPoints()
				base:SetPoint(kept.point, UIParent, kept.relPoint or kept.point, kept.x, kept.y)
				if kept.w and kept.h then
					if instance.SetSize then instance:SetSize(kept.w, kept.h) else base:SetSize(kept.w, kept.h) end
				end
				if instance.SaveMainWindowPosition then instance:SaveMainWindowPosition() end
			end)
			if ok then restored = restored + 1 end
		end
	end
	state.details = nil
	return restored
end

function meter.Build(ctx)
	local M = Panels.METER
	local chassis = Chassis.New(ctx.root, 'details', { shortBottom = true, strata = 'BACKGROUND', level = 0, width = M.frameWidth, height = M.frameHeight })
	chassis.titleLeft = Title(chassis, 'DAMAGE', 'LEFT')
	chassis.titleRight = Title(chassis, 'HEALING', 'RIGHT')
	-- the header carries the two titles and nothing else: what segment a window shows is Details' own business
	Chassis.Divider(chassis)
	chassis:Hide()
	Panels.meter = chassis
	-- a Details window may be switched to another display: its title follows (once a second, only while shown)
	if C_Timer and C_Timer.NewTicker then
		C_Timer.NewTicker(1, function()
			if Presentation.enabled and chassis:IsShown() and chassis.details then Panels.MeterTitles(Presentation.Context()) end
		end)
	end
end

function Panels.MeterTitles(ctx)
	local chassis = Panels.meter
	local leftKey = chassis.details and DetailsTitleKey(1) or 'DAMAGE'
	local rightKey = chassis.details and DetailsTitleKey(2) or 'HEALING'
	if chassis.leftKey ~= leftKey or chassis.titleLeft.font == nil then
		chassis.leftKey = leftKey
		chassis.titleLeft.style = Theme.TITLES[leftKey]
		LayTitle(chassis.titleLeft, ctx)
	end
	if chassis.rightKey ~= rightKey or chassis.titleRight.font == nil then
		chassis.rightKey = rightKey
		chassis.titleRight.style = Theme.TITLES[rightKey]
		LayTitle(chassis.titleRight, ctx)
	end
end

function meter.Layout(ctx)
	local chassis = Panels.meter
	local M = Panels.METER
	local details = Panels.DetailsLoaded()
	local two = false
	if details then
		Panels.PlaceDetails(ctx.k)
		two = DetailsWindow(1) ~= nil and DetailsWindow(2) ~= nil
		if not (DetailsWindow(1) or DetailsWindow(2)) then
			chassis:Hide()
			return 'WAITING', 'Details has no open window'
		end
	elseif not (E.AddOnLoaded(E.FOLDERS.dm) and E.Frame(E.FRAMES.meter1)) then
		chassis:Hide()
		return 'WAITING', 'no meter: Details is not loaded and EllesmereUI\'s meter has no window'
	end
	-- the BANZAI place: the frame's centre from the screen's lower right corner
	chassis:ClearAllPoints()
	chassis:SetPoint('CENTER', ctx.root, 'BOTTOMRIGHT', M.right - M.width - M.gap / 2, M.bottom + ns.Mapping.BarLift(ctx.intent) + M.frameHeight / 2 - Chassis.Inset(chassis))
	chassis.details = details
	chassis.dividerShown = two
	Chassis.Paint(chassis, ctx.border, ctx.material)
	chassis.titleLeft.font, chassis.titleRight.font = nil, nil
	Panels.MeterTitles(ctx)
	chassis.titleRight:SetShown(two)
	chassis:Show()
	if details then return 'SHOWN', two and 'Details, two windows' or 'Details, one window' end
	return 'SHOWN', 'EllesmereUI\'s meter (Details is not loaded)'
end
function meter.Hide() Panels.meter:Hide() end
Presentation.Register(meter)

---------------------------------------------------------------------------
-- BUFFS
---------------------------------------------------------------------------
local buffs = { id = 'buffsPanel', label = 'BUFFS panel', flag = 'buffsPanel' }
function buffs.Build(ctx)
	local chassis = Chassis.New(ctx.root, 'buffs', { strata = 'BACKGROUND', level = 0 })
	chassis.title = Title(chassis, 'BUFFS', 'CENTER', true)
	chassis:Hide()
	Panels.buffs = chassis
end
function buffs.Layout(ctx)
	local chassis = Panels.buffs
	local target = E.Frame(E.FRAMES.buffs)
	if not target then
		chassis:Hide()
		return 'WAITING', 'EllesmereUI\'s player buff bar is not there (a reload builds it)'
	end
	local Bf = Panels.BUFFS
	local side = Chassis.Inset(chassis) + Bf.pad
	Around(chassis, target, { left = side, right = side, top = side, bottom = Chassis.Inset(chassis) + Bf.padBottom })
	Chassis.Paint(chassis, ctx.border, ctx.material)
	LayTitle(chassis.title, ctx)
	chassis:Show()
	return 'SHOWN'
end
function buffs.Hide() Panels.buffs:Hide() end
Presentation.Register(buffs)

---------------------------------------------------------------------------
-- MINIMAP
---------------------------------------------------------------------------
local minimap = { id = 'minimapPanel', label = 'Minimap chassis', flag = 'minimapPanel' }

function Panels.UpdateZone()
	local chassis = Panels.minimap
	local label = chassis and chassis.zone
	if not label then return end
	local intent = ns.Intent.Get()
	local zone = (GetMinimapZoneText and GetMinimapZoneText()) or (GetZoneText and GetZoneText()) or ''
	if type(zone) ~= 'string' or Theme.IsSecret(zone) then zone = '' end
	Media.SetDisplayFont(label.text, Panels.MINIMAP.zoneSize, intent.displayFace, intent.displayScale, 'OUTLINE', string.upper(zone))
	label.text:SetText(Theme.GradientText(string.upper(zone), Theme.COLORS.lime, Theme.COLORS.violet))
	label:SetShown(zone ~= '' and intent.zoneLabel and true or false) -- Zone name
end

function minimap.Build(ctx)
	-- in BANZAI's root (not a child of the map: nothing of BANZAI's is ever among the minimap's own children)
	local chassis = Chassis.New(ctx.root, 'minimap', { bare = true, strata = 'MEDIUM' })
	local label = CreateFrame('Frame', nil, chassis)
	label:SetHeight(Panels.MINIMAP.zoneHeight)
	label:SetPoint('BOTTOMLEFT', chassis, 'TOPLEFT', 0, Panels.MINIMAP.zoneGap)
	label:SetPoint('BOTTOMRIGHT', chassis, 'TOPRIGHT', 0, Panels.MINIMAP.zoneGap)
	label:EnableMouse(false)
	label.text = label:CreateFontString(nil, 'OVERLAY')
	label.text:SetPoint('CENTER')
	label.text:SetWordWrap(false)
	chassis.zone = label
	local events = CreateFrame('Frame')
	for _, event in ipairs({ 'ZONE_CHANGED', 'ZONE_CHANGED_INDOORS', 'ZONE_CHANGED_NEW_AREA' }) do pcall(events.RegisterEvent, events, event) end
	events:SetScript('OnEvent', function() if Presentation.enabled then Panels.UpdateZone() end end)
	chassis:Hide()
	Panels.minimap = chassis
end
function minimap.Layout(ctx)
	local chassis = Panels.minimap
	local target = E.Frame('Minimap')
	if not target then
		chassis:Hide()
		return 'WAITING', 'no minimap'
	end
	local inset = Chassis.Inset(chassis)
	Presentation.Follow(chassis, target, { left = inset, right = inset, top = inset, bottom = inset }, function(self, w, h)
		Chassis.Resize(self, w, h)
		self.zone.text:SetWidth(math.max(20, w - 44)) -- a long name is cut clear of the top ties
	end)
	Chassis.Paint(chassis, ctx.border, ctx.material)
	chassis:Show()
	Panels.UpdateZone()
	return 'SHOWN'
end
function minimap.Hide() Panels.minimap:Hide() end
Presentation.Register(minimap)

---------------------------------------------------------------------------
-- OBJECTIVES
---------------------------------------------------------------------------
local objectives = { id = 'objectivesPanel', label = 'OBJECTIVES presentation', flag = 'objectivesPanel' }
function objectives.Build(ctx)
	local O = Panels.OBJECTIVES
	local panel = CreateFrame('Frame', nil, ctx.root)
	panel:SetFrameStrata('BACKGROUND')
	panel:EnableMouse(false)
	panel.banzaiDecoration = true
	panel.glass = panel:CreateTexture(nil, 'BACKGROUND')
	panel.glass:SetAllPoints()
	panel.edges = {}
	for i = 1, O.strips do
		local edge = panel:CreateTexture(nil, 'BORDER')
		edge:SetTexture(Theme.WHITE)
		edge:SetHeight(O.edge)
		panel.edges[i] = edge
	end
	panel.title = panel:CreateFontString(nil, 'OVERLAY')
	panel.title:SetPoint('TOPLEFT', panel, 'TOPLEFT', O.pad, -5)
	panel:Hide()
	Panels.objectives = panel
end
function objectives.Layout(ctx)
	local panel = Panels.objectives
	local O = Panels.OBJECTIVES
	-- EllesmereUI's own tracker background (it is the tracker's visible extent), else the game's tracker
	local target = E.Frame(E.FRAMES.questBackground) or E.Frame('ObjectiveTrackerFrame')
	if not target then
		panel:Hide()
		return 'WAITING', 'no objective tracker'
	end
	-- a child of what it stands behind (at the design scale): it shows and hides with the tracker
	if panel:GetParent() ~= target then panel:SetParent(target) end
	panel:SetFrameStrata('BACKGROUND')
	Presentation.Scale(panel, target)
	Presentation.Follow(panel, target, { left = O.pad, right = O.pad, top = O.top, bottom = O.pad }, function(self, w)
		local strips = #self.edges
		for i, edge in ipairs(self.edges) do
			edge:ClearAllPoints()
			edge:SetPoint('TOPLEFT', self, 'TOPLEFT', (i - 1) * w / strips, 0)
			edge:SetWidth(w / strips + 0.5)
		end
	end)
	Theme.Glass(panel.glass, Theme.MaterialAlpha(ctx.material))
	local strips = #panel.edges
	for i, edge in ipairs(panel.edges) do
		Theme.Gradient(edge, 'HORIZONTAL', Theme.ColorAt(Theme.STOPS.h, (i - 1) / strips), Theme.ColorAt(Theme.STOPS.h, i / strips), 0.95, 0.95)
	end
	local style = Theme.TITLES.OBJECTIVES
	Media.SetDisplayFont(panel.title, O.titleSize, ctx.intent.displayFace, ctx.intent.displayScale, 'OUTLINE')
	panel.title:SetShadowOffset(1, -1)
	panel.title:SetText(Theme.GradientText(style.text, style.bright, style.deep))
	panel:Show()
	return 'SHOWN'
end
function objectives.Hide() Panels.objectives:Hide() end
Presentation.Register(objectives)
