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
-- 1.1.0-dev4: pad - the two meter windows stand `pad` inside the bamboo on every side, and twice that apart
-- (the divider's gutter): Panels.MeterGeometry. width / gap / right place the FRAME, as they always did.
Panels.METER = { width = 224.655, height = 128, gap = 15, right = -29.995, bottom = 42, gutter = 4, top = 12, frameWidth = 493.31, frameHeight = 161, pad = 6 }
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

-- 1.1.0-dev8 A SECRET SIZE. On the Midnight client a frame's width or height can be a SECRET number (a frame sized or
-- anchored from a secret value: Details' rows and its tooltip in and after a fight or a battleground; an anchor
-- stays secret until it is set again - Details' own note, Libs/DF/cooltip.lua). Most of Details' window frames
-- carry the game's BackdropTemplate, whose size handler does arithmetic on the frame's width
-- (Blizzard_SharedXML/Backdrop.lua: SetupTextureCoordinates) and raises on a secret one - the Lua error of the dev6
-- live test, right after a battleground. "Out of combat" is not "no secrets", so BANZAI asks the frames themselves:
-- while a window, its background or one of its rows reads a secret size, BANZAI writes NOTHING to Details (no
-- place, no size, no row setting, no skin call, nothing given back), keeps what it owes, and the slow look does the
-- work once the sizes are plain again (Panels.MeterWatch). Nothing is compared or computed with such a value.
local function SecretSize(frame)
	if type(frame) ~= 'table' then return false end
	for _, method in ipairs({ 'GetWidth', 'GetHeight' }) do
		if type(frame[method]) == 'function' then
			local ok, value = pcall(frame[method], frame)
			if ok and Theme.IsSecret(value) then return true end
		end
	end
	if type(frame.IsAnchoringSecret) == 'function' then
		local ok, value = pcall(frame.IsAnchoringSecret, frame)
		if ok and (Theme.IsSecret(value) or value == true) then return true end
	end
	return false
end
Panels.SecretSize = SecretSize

-- does a Details window BANZAI would write to read a secret size now?
function Panels.DetailsSecret()
	if not Panels.DetailsLoaded() then return false end
	for index = 1, 2 do
		local instance, base = DetailsWindow(index)
		if instance then
			if SecretSize(base) or SecretSize(instance.bgdisplay) then return true end
			if type(instance.barras) == 'table' then
				for _, line in ipairs(instance.barras) do
					if type(line) == 'table' and (SecretSize(line) or SecretSize(line.border)) then return true end
				end
			end
		end
	end
	return false
end

-- may BANZAI write to Details now? Not in combat, and not while a secret size is in play (then it is owed:
-- Panels.meterHeld, met by the slow look). Every write to Details in this file asks here first.
Panels.holds, Panels.releases = 0, 0
function Panels.DetailsBusy()
	if B.InCombat() then return true end
	if Panels.DetailsSecret() then
		if not Panels.meterHeld then Panels.holds = Panels.holds + 1 end
		Panels.meterHeld = true
		return true
	end
	return false
end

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

-- 1.1.0-dev4 where the two meter windows stand inside the frame, in BANZAI units: the same padding left, right, top,
-- bottom and beside the divider, both windows the same size. inset: the bamboo's depth (Chassis.Inset).
-- right1 / right2: each window's right edge from the screen's right edge; bottom: above the frame's own place.
function Panels.MeterGeometry(inset)
	local M = Panels.METER
	inset = (type(inset) == 'number' and inset > 0) and inset or (Chassis.PANEL.outer + Chassis.PANEL.stalk)
	local frameRight = M.right - M.width - M.gap / 2 + M.frameWidth / 2
	local gap = 2 * M.pad
	local width = (M.frameWidth - 2 * inset - 2 * M.pad - gap) / 2
	local height = M.frameHeight - 2 * inset - 2 * M.pad
	local right2 = frameRight - inset - M.pad
	return { width = width, height = height, gap = gap, right2 = right2, right1 = right2 - width - gap, bottom = M.bottom + M.pad }
end

-- Places the two Details windows side by side in BANZAI's composition, through Details' own window API.
-- Where each window was before BANZAI first moved it is kept (BanzaiEllesmereDB.state.details) and put back
-- by Panels.RestoreDetails. Out of combat only; a Details without this API is left alone.
function Panels.PlaceDetails(k)
	if not Panels.DetailsLoaded() or Panels.DetailsBusy() then return 0 end
	local M = Panels.MeterGeometry(Panels.meter and Chassis.Inset(Panels.meter) or nil)
	local state = ns.Apply.State()
	state.details = state.details or {}
	local placed = 0
	for index = 1, 2 do
		local instance, base = DetailsWindow(index)
		if instance and base and base.ClearAllPoints and base.SetPoint then
			if not state.details[index] then
				local kept = { }
				local okP, point, _, relPoint, x, y = pcall(base.GetPoint, base, 1)
				if okP and type(point) == 'string' and type(x) == 'number' and type(y) == 'number' and not Theme.IsSecret(x) and not Theme.IsSecret(y) then kept.point, kept.relPoint, kept.x, kept.y = point, relPoint, x, y end
				local w, h = base:GetWidth(), base:GetHeight()
				if type(w) == 'number' and type(h) == 'number' and not Theme.IsSecret(w) and not Theme.IsSecret(h) then kept.w, kept.h = w, h end
				state.details[index] = kept
			end
			local right = (index == 2) and M.right2 or M.right1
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
Panels.DETAILS_ROW_KEYS = { 'height', 'space', 'row_offsets', 'icon_file', 'no_icon', 'start_after_icon', 'icon_size_offset', 'icon_offset', 'icon_mask', 'use_spec_icons', 'spec_file', 'texts' }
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

-- 1.1.0-dev4 BANZAI Weave (the default): the meter rows are the unit frames' health bars - BANZAI Smooth in the
-- actor's class colour under BANZAI's own 1:1 strand sheet (Weave.lua: the same file, one texel a screen pixel,
-- over the filled and the empty part alike), on the unit frames' dark empty tone. Both windows get the SAME row
-- height, spacing and row count (Panels.MeterRows, from the window's own height), larger text in BANZAI's
-- Information Font: rank and name left, total and per-second right, each `pad` clear of the bar's ends.
-- rows: how many fit; gap: between two; slack: kept free so the last row always fits; font / pad: BANZAI units.
Panels.DETAILS_WEAVE = { rows = 6, gap = 2, slack = 2, font = 12, pad = 5 }
-- 1.1.0-dev5 the row's icon: the actor's specialisation icon where Details knows it, else its class icon - Details'
-- own two sheets (64-texel cells), a square of the row's own height at the row's start, the bar after it
Panels.DETAILS_ICONS = { class = [[Interface\AddOns\Details\images\classes_small]], spec = [[Interface\AddOns\Details\images\spec_icons_normal]] }
Panels.DETAILS_WEAVE_KEYS = { 'texture', 'texture_custom', 'texture_class_colors', 'alpha', 'texture_background', 'texture_background_class_color', 'fixed_texture_background_color',
	'backdrop', 'font_size', 'textL_show_number', 'textR_show_data', 'textR_bracket', 'textR_separator', 'fixed_text_color' }
Panels.DETAILS_NEUTRAL = { 'PET', 'UNKNOW', 'UNGROUPPLAYER' } -- Details' class tokens of a row without a class

-- the row height and the gap for a window `height` high, both in the window's own units (f: BANZAI unit -> window
-- unit): exactly W.rows rows fit, whatever the window's scale
function Panels.MeterRows(height, f)
	local W = Panels.DETAILS_WEAVE
	f = (type(f) == 'number' and f > 0) and f or 1
	local gap = W.gap * f
	local pitch = (height - W.slack * f) / W.rows
	return math.max(1, pitch - gap), gap
end

local function WeaveText(point, x, justifyH, size, gap)
	return {
		anchor = { point = point, relativeTo = 'statusbar', relativePoint = point, x = x, y = 0, gap = gap },
		justifyH = justifyH, justifyV = 'middle',
		font = { size = size, face = Media.InfoFont(), outline = 'OUTLINE' },
		shadow = { color = { 0, 0, 0, 1 }, offset = { 1, -1 } },
		color = { byClass = false, fixed = { Theme.INK[1], Theme.INK[2], Theme.INK[3], 1 } },
	}
end

function Panels.DetailsWeaveRow(row, height, f)
	local W = Panels.DETAILS_WEAVE
	f = (type(f) == 'number' and f > 0) and f or 1
	local rowHeight, gap = Panels.MeterRows(height, f)
	local smooth = Theme.BAR_TEXTURES.SMOOTH.label
	local empty = Theme.WeaveEmptyTone()
	local size, pad = W.font * f, W.pad * f
	row.height = rowHeight
	row.space = type(row.space) == 'table' and B.Copy(row.space) or {}
	row.space.between, row.space.left, row.space.right = gap, 0, 0
	row.row_offsets = { left = 0, right = 0, top = 0, bottom = 0 }
	row.texture, row.texture_custom, row.texture_class_colors, row.alpha = smooth, '', true, 1
	row.texture_background, row.texture_background_class_color = smooth, false
	row.fixed_texture_background_color = { empty[1], empty[2], empty[3], 1 }
	-- 1.1.0-dev5 the class icons are back: the specialisation's icon where Details has it, a square of the row's height
	row.no_icon, row.start_after_icon = false, true
	row.icon_file, row.use_spec_icons, row.spec_file = Panels.DETAILS_ICONS.class, true, Panels.DETAILS_ICONS.spec
	row.icon_size_offset, row.icon_offset, row.icon_mask = 0, { 0, 0 }, ''
	if type(row.backdrop) == 'table' then
		row.backdrop = B.Copy(row.backdrop)
		row.backdrop.enabled = false
	end
	row.font_size = size
	row.textL_show_number = true
	row.textR_show_data = { true, true, false }
	row.textR_bracket, row.textR_separator = '(', 'NONE'
	row.fixed_text_color = { Theme.INK[1], Theme.INK[2], Theme.INK[3], 1 }
	row.texts = {
		[1] = WeaveText('left', pad, 'left', size),
		[2] = WeaveText('right', -73 * f - pad, 'right', size, -4 * f),
		[3] = WeaveText('right', -38 * f - pad, 'right', size, -4 * f),
		[4] = WeaveText('right', -pad, 'right', size),
		__version = 1,
	}
	return row
end

-- is this window's row table still what BANZAI Weave set (a Details skin or profile change writes its own)?
function Panels.DetailsWeaveHolds(row, height, f)
	local rowHeight = Panels.MeterRows(height, f)
	local text = type(row.texts) == 'table' and row.texts[4] or nil
	return type(row.height) == 'number' and math.abs(row.height - rowHeight) < 0.05 and row.texture == Theme.BAR_TEXTURES.SMOOTH.label
		and row.texture_class_colors == true and row.no_icon == false and row.use_spec_icons == true and row.icon_file == Panels.DETAILS_ICONS.class
		and type(text) == 'table' and type(text.font) == 'table' and text.font.face == Media.InfoFont()
end

-- A row without a class is a neutral BANZAI tone, never white: Details' own colour table for those tokens (its
-- profile's class_colors), what it held kept (BanzaiEllesmereDB.state.detailsColors) and given back.
function Panels.NeutralRows(on)
	local colors = type(_G.Details) == 'table' and _G.Details.class_colors or nil
	local state = ns.Apply.State()
	if type(colors) ~= 'table' then return 0 end
	local n = 0
	if on then
		state.detailsColors = state.detailsColors or {}
		for _, token in ipairs(Panels.DETAILS_NEUTRAL) do
			if state.detailsColors[token] == nil then state.detailsColors[token] = (type(colors[token]) == 'table') and B.Copy(colors[token]) or false end
			local c, tone = colors[token], Theme.NEUTRAL_ROW
			if not (type(c) == 'table' and c[1] == tone[1] and c[2] == tone[2] and c[3] == tone[3]) then
				colors[token] = { tone[1], tone[2], tone[3], 1 }
				n = n + 1
			end
		end
	elseif type(state.detailsColors) == 'table' then
		for token, kept in pairs(state.detailsColors) do
			colors[token] = (type(kept) == 'table') and B.Copy(kept) or nil
			n = n + 1
		end
		state.detailsColors = nil
	end
	return n
end

-- the strand sheet on every row a window has built so far (Details builds rows as it needs them: the meter's
-- one-second look meets the new ones). Off: the sheets BANZAI put on are put away.
function Panels.WeaveRows(on)
	if not Panels.DetailsLoaded() then return 0 end
	local n = 0
	for index = 1, 2 do
		local instance = DetailsWindow(index)
		local rows = instance and instance.barras
		if type(rows) == 'table' then
			for i, line in ipairs(rows) do
				local bar = type(line) == 'table' and line.statusbar or nil
				if type(bar) == 'table' then
					-- (a row that already carries its sheet is left alone: nothing is painted twice)
					local entry = ns.Weave.Of(bar)
					if on and not entry then entry = ns.Weave.Attach(bar, nil, 'details:' .. index .. ':' .. i) end
					if entry then
						if entry.shown ~= on then
							entry.shown = on
							ns.Weave.Paint(entry)
						end
						if on then n = n + 1 end
					end
				end
			end
		end
	end
	return n
end

local function RefreshRows(instance, row)
	if type(instance.SetBarSettings) == 'function' then
		local between = type(row.space) == 'table' and row.space.between or nil
		local class = (type(row.texture_class_colors) == 'boolean') and row.texture_class_colors or nil
		local backClass = (type(row.texture_background_class_color) == 'boolean') and row.texture_background_class_color or nil
		pcall(instance.SetBarSettings, instance, row.height, row.texture, class, nil, row.texture_background, backClass, nil, row.alpha, row.no_icon and '' or row.icon_file, row.start_after_icon, between, nil, row.icon_size_offset)
		-- 1.1.0-dev5 the specialisation icons are a switch of Details' own (it starts or stops its spec tracking)
		if type(instance.SetBarSpecIconSettings) == 'function' and type(row.use_spec_icons) == 'boolean' and not row.no_icon then
			pcall(instance.SetBarSpecIconSettings, instance, row.use_spec_icons, row.spec_file, true)
		end
	elseif type(instance.InstanceRefreshRows) == 'function' then
		pcall(instance.InstanceRefreshRows, instance)
	end
end

local function RowKeys()
	local keys = {}
	for _, key in ipairs(Panels.DETAILS_ROW_KEYS) do keys[#keys + 1] = key end
	for _, key in ipairs(Panels.DETAILS_WEAVE_KEYS) do keys[#keys + 1] = key end
	return keys
end
local function GiveBack(row, kept)
	for key, had in pairs(kept.had) do
		if had then row[key] = B.Copy(kept.values[key]) else row[key] = nil end
	end
end

-- Returns how many windows were restyled. BANZAI Weave is laid again whenever Details wrote its own rows over it
-- (a skin, a profile) or the window's height changed; what the rows were before BANZAI is kept once.
function Panels.StyleDetails(style)
	if not Panels.DetailsLoaded() or Panels.DetailsBusy() then return 0 end
	if style ~= 'WEAVE' and style ~= 'COMPACT' then style = 'CURRENT' end
	local state = ns.Apply.State()
	local k = Presentation.K() or 1
	local n = 0
	for index = 1, 2 do
		local instance, base = DetailsWindow(index)
		local row = instance and instance.row_info
		if type(row) == 'table' then
			local kept = type(state.detailsRows) == 'table' and state.detailsRows[index] or nil
			local height = base.GetHeight and base:GetHeight() or nil
			if type(height) ~= 'number' or Theme.IsSecret(height) or height < 1 then height = Panels.METER.height end
			local f = k / Panels.WindowScale(base)
			if style ~= 'CURRENT' then
				local held = kept ~= nil and (kept.style or 'COMPACT') == style
				if held and style == 'WEAVE' and not Panels.DetailsWeaveHolds(row, height, f) then held = false end
				if not held then
					if kept then
						GiveBack(row, kept) -- from one BANZAI style to the other: over the rows as they were
					else
						kept = { values = {}, had = {} }
						for _, key in ipairs(RowKeys()) do
							kept.had[key] = row[key] ~= nil
							kept.values[key] = B.Copy(row[key])
						end
						state.detailsRows = state.detailsRows or {}
						state.detailsRows[index] = kept
					end
					kept.style = style
					if style == 'WEAVE' then Panels.DetailsWeaveRow(row, height, f) else Panels.DetailsCompactRow(row) end
					RefreshRows(instance, row)
					n = n + 1
				end
			elseif kept then
				GiveBack(row, kept)
				state.detailsRows[index] = nil
				RefreshRows(instance, row)
				n = n + 1
			end
		end
	end
	if type(state.detailsRows) == 'table' and next(state.detailsRows) == nil then state.detailsRows = nil end
	Panels.NeutralRows(style == 'WEAVE')
	Panels.WeaveRows(style == 'WEAVE')
	return n
end

-- 1.1.0-dev5 THE ART OF A DETAILS WINDOW. What the live test of dev4 showed behind and above the rows was not a
-- setting dev4 had missed but the window's SKIN ART, which no Details setting switches off as a whole:
--   cabecalho.top_bg / ball / ball_r / emenda   the skin's header ("ElvUI Style II": an opaque dark strip) - it is
--                                               drawn ABOVE the window's top edge, across BANZAI's bamboo header,
--                                               its two end pieces meeting between the windows
--   wallpaper                                   the skin's wallpaper (on at 80 % in that skin): the flat dark slab
--   barra_esquerda / barra_direita / barra_fundo   the skin's side bars
--   titleBar, rodape.*                          the title bar frame and the footer art
--   cabecalho.atributo_icon                     the round attribute icon. HideMainIcon(true) hides it once; Details'
--                                               own later refreshes (ChangeIcon at the end of ChangeSkin, its window
--                                               alpha and fade code) set its texture, parent and alpha again without
--                                               asking hide_icon - and dev4 never called HideMainIcon at all where
--                                               the profile already said hide_icon = true
-- Inside BANZAI's meter frame each of these regions is put away (hidden, alpha 0) and HELD: a hook on the region's
-- own Show / SetShown / SetAlpha puts it away again the moment Details touches it - after Details' own refresh,
-- with no polling. Nothing of Details' settings is written for this: its profile keeps its wallpaper, side bars
-- and skin. Given back (Panels.ReleaseArt: Restore Pre-Banzai, the meter frame switched off): the hold is let go,
-- every region gets the visibility and alpha it had, and Details draws its skin again itself (ChangeSkin).
-- The hooks are on Details' own regions (an addon's plain textures and frames): nothing of the game is hooked.
Panels.DETAILS_ART = {
	{ 'cabecalho', 'atributo_icon' }, { 'cabecalho', 'ball' }, { 'cabecalho', 'ball_r' }, { 'cabecalho', 'emenda' }, { 'cabecalho', 'top_bg' },
	{ 'wallpaper' }, { 'barra_esquerda' }, { 'barra_direita' }, { 'barra_fundo' }, { 'titleBar' },
	{ 'rodape', 'esquerdo' }, { 'rodape', 'direita' }, { 'rodape', 'top_bg' },
}
local quiet = setmetatable({}, { __mode = 'k' }) -- [region] = { on, shown, alpha, hooked }: BANZAI's own book, nothing is written onto a region

local function ArtRegion(base, path)
	local at = base
	for _, key in ipairs(path) do
		if type(at) ~= 'table' then return nil end
		at = at[key]
	end
	return (type(at) == 'table' and type(at.SetAlpha) == 'function' and type(at.Hide) == 'function') and at or nil
end

-- is a region drawn now?
local function Loud(region)
	local okS, shown = pcall(region.IsShown, region)
	local okA, alpha = pcall(region.GetAlpha, region)
	if okS and shown == false then return false end
	if okA and type(alpha) == 'number' and not Theme.IsSecret(alpha) and alpha <= 0 then return false end
	return true
end

-- puts a held region away (also what the hooks call: Details has just shown it or given it an alpha)
local function Still(region)
	local q = quiet[region]
	if not (q and q.on) or q.busy then return end
	q.busy = true
	pcall(region.SetAlpha, region, 0)
	pcall(region.Hide, region)
	q.busy = false
end

local function Guard(region, q)
	if q.hooked ~= nil then return q.hooked end
	q.hooked = false
	if type(hooksecurefunc) ~= 'function' then return false end
	q.hooked = pcall(function()
		for _, method in ipairs({ 'Show', 'SetShown', 'SetAlpha' }) do
			if type(region[method]) == 'function' then hooksecurefunc(region, method, Still) end
		end
	end)
	return q.hooked
end

-- every art region of a window that is there, in order
function Panels.DetailsArt(instance)
	local out = {}
	local base = type(instance) == 'table' and instance.baseframe or nil
	if type(base) ~= 'table' then return out end
	for _, path in ipairs(Panels.DETAILS_ART) do
		local region = ArtRegion(base, path)
		if region then out[#out + 1] = region end
	end
	return out
end

-- how many art regions of a window are drawn now (0: BANZAI's glass is the only background)
function Panels.LoudArt(instance)
	local n = 0
	for _, region in ipairs(Panels.DetailsArt(instance)) do
		if Loud(region) then n = n + 1 end
	end
	return n
end

-- puts a window's art away and holds it there. Returns how many regions were drawn and are not any more.
function Panels.QuietArt(instance)
	local n = 0
	for _, region in ipairs(Panels.DetailsArt(instance)) do
		local q = quiet[region]
		if not q then
			local okS, shown = pcall(region.IsShown, region)
			local okA, alpha = pcall(region.GetAlpha, region)
			q = { shown = not (okS and shown == false), alpha = (okA and type(alpha) == 'number' and not Theme.IsSecret(alpha)) and alpha or 1 }
			quiet[region] = q
		end
		q.on = true
		Guard(region, q)
		if Loud(region) then
			Still(region)
			n = n + 1
		end
	end
	return n
end

-- lets a window's art go: every region as it was, then Details' own drawing of its skin
function Panels.ReleaseArt(instance)
	local n = 0
	for _, region in ipairs(Panels.DetailsArt(instance)) do
		local q = quiet[region]
		if q and q.on then
			q.on = false
			pcall(region.SetAlpha, region, q.alpha)
			pcall(region.SetShown, region, q.shown)
			n = n + 1
		end
	end
	if n > 0 and type(instance.ChangeSkin) == 'function' then pcall(instance.ChangeSkin, instance) end
	return n
end
function Panels.ArtHeld(region) local q = quiet[region] return (q and q.on) and true or false end

-- 1.1.0-dev4 what else of a Details window does not belong inside BANZAI's meter frame, each through Details' own
-- window API, what it was kept (BanzaiEllesmereDB.state.detailsWindow) and given back by Panels.UndressDetails
-- (Restore Pre-Banzai, BANZAI's meter frame switched off):
--   the round attribute icon ("orb") that hangs over the window's top-left corner   HideMainIcon(true)
--   the toolbar buttons: shown while the mouse is over the window, on its top edge  SetAutoHideMenu(true, true)
--   Details' own title bar strip (it lies over the bamboo header)                    SetTitleBarSettings(false)
--   its status bar under the rows (it cuts the bottom stalk)                         HideStatusBar()
--   its own window background (BANZAI's glass is the one background, as in CHAT)     SetBackgroundAlpha(0)
-- Laid again when Details switched one back (a skin change). Out of combat only.
function Panels.DressDetails()
	if not Panels.DetailsLoaded() or Panels.DetailsBusy() then return 0 end
	local state = ns.Apply.State()
	local n = 0
	for index = 1, 2 do
		local instance = DetailsWindow(index)
		if instance then
			state.detailsWindow = state.detailsWindow or {}
			local kept = state.detailsWindow[index]
			if not kept then
				local menu = type(instance.auto_hide_menu) == 'table' and instance.auto_hide_menu or {}
				kept = { icon = instance.hide_icon and true or false, menuLeft = menu.left and true or false, menuRight = menu.right and true or false,
					title = instance.titlebar_shown, status = instance.show_statusbar, alpha = instance.bg_alpha }
				state.detailsWindow[index] = kept
			end
			local did = false
			if instance.hide_icon ~= true and type(instance.HideMainIcon) == 'function' then pcall(instance.HideMainIcon, instance, true) did = true end
			local menu = instance.auto_hide_menu
			if type(menu) == 'table' and not menu.left and type(instance.SetAutoHideMenu) == 'function' then pcall(instance.SetAutoHideMenu, instance, true, true) did = true end
			if instance.titlebar_shown == true and type(instance.SetTitleBarSettings) == 'function' then
				pcall(instance.SetTitleBarSettings, instance, false)
				if type(instance.RefreshTitleBar) == 'function' then pcall(instance.RefreshTitleBar, instance) end
				did = true
			end
			if instance.show_statusbar == true and type(instance.HideStatusBar) == 'function' then pcall(instance.HideStatusBar, instance) did = true end
			if type(instance.bg_alpha) == 'number' and instance.bg_alpha > 0 and type(instance.SetBackgroundAlpha) == 'function' then pcall(instance.SetBackgroundAlpha, instance, 0) did = true end
			-- 1.1.0-dev5 the skin's own art (header strips, wallpaper, side bars, the icon): put away and held
			if Panels.QuietArt(instance) > 0 then did = true end
			if did then n = n + 1 end
		end
	end
	return n
end

function Panels.UndressDetails()
	local state = ns.Apply.State()
	if type(state.detailsWindow) ~= 'table' or not Panels.DetailsLoaded() or Panels.DetailsBusy() then return 0 end
	local n = 0
	for index, kept in pairs(state.detailsWindow) do
		local instance = DetailsWindow(index)
		if instance then
			Panels.ReleaseArt(instance) -- 1.1.0-dev5 the skin's art first: Details draws it again itself
			if (instance.hide_icon and true or false) ~= kept.icon and type(instance.HideMainIcon) == 'function' then pcall(instance.HideMainIcon, instance, kept.icon) end
			local menu = instance.auto_hide_menu
			if type(menu) == 'table' and ((menu.left and true or false) ~= kept.menuLeft) and type(instance.SetAutoHideMenu) == 'function' then pcall(instance.SetAutoHideMenu, instance, kept.menuLeft, kept.menuRight) end
			if kept.title == true and instance.titlebar_shown ~= true and type(instance.SetTitleBarSettings) == 'function' then
				pcall(instance.SetTitleBarSettings, instance, true)
				if type(instance.RefreshTitleBar) == 'function' then pcall(instance.RefreshTitleBar, instance) end
			end
			if kept.status == true and instance.show_statusbar ~= true and type(instance.ShowStatusBar) == 'function' then pcall(instance.ShowStatusBar, instance) end
			if type(kept.alpha) == 'number' and instance.bg_alpha ~= kept.alpha and type(instance.SetBackgroundAlpha) == 'function' then pcall(instance.SetBackgroundAlpha, instance, kept.alpha) end
			n = n + 1
		end
	end
	state.detailsWindow = nil
	return n
end

-- 1.1.0-dev3 Details' own title text ("Damage Done", "Overall Healing Done": its attribute text, a setting of
-- each window in the Details profile). BANZAI's DAMAGE / HEALING titles stand on the chassis' top stalk, so
-- inside BANZAI's meter frame Details' own is switched off - through Details' own window API
-- (instance:AttributeMenu), on every layout and again whenever Details switched it back on (a skin or profile
-- change; the meter's one-second look). That it was on is kept (BanzaiEllesmereDB.state.detailsTitles) and given
-- back by Panels.ShowDetailsTitles: Restore Pre-Banzai, and BANZAI's meter frame switched off. Out of combat only.
local function TitleLabel(instance)
	local label = instance.menu_attribute_string
	if type(label) ~= 'table' then return nil end
	return (type(label.widget) == 'table' and label.widget.SetShown) and label.widget or (label.SetShown and label or nil)
end

function Panels.HideDetailsTitles()
	if not Panels.DetailsLoaded() or Panels.DetailsBusy() then return 0 end
	local state = ns.Apply.State()
	local n = 0
	for index = 1, 2 do
		local instance = DetailsWindow(index)
		local title = instance and instance.attribute_text
		if type(title) == 'table' and title.enabled ~= false then
			state.detailsTitles = state.detailsTitles or {}
			state.detailsTitles[index] = true
			if type(instance.AttributeMenu) == 'function' then pcall(instance.AttributeMenu, instance, false) end
			-- a Details whose call failed or is not there: the setting, and its label put away
			if title.enabled ~= false then
				title.enabled = false
				local label = TitleLabel(instance)
				if label then pcall(label.SetShown, label, false) end
			end
			n = n + 1
		end
	end
	return n
end

function Panels.ShowDetailsTitles()
	local state = ns.Apply.State()
	if type(state.detailsTitles) ~= 'table' or not Panels.DetailsLoaded() or Panels.DetailsBusy() then return 0 end
	local n = 0
	for index in pairs(state.detailsTitles) do
		local instance = DetailsWindow(index)
		local title = instance and instance.attribute_text
		if type(title) == 'table' then
			if type(instance.AttributeMenu) == 'function' then pcall(instance.AttributeMenu, instance, true) end
			if title.enabled ~= true then
				title.enabled = true
				local label = TitleLabel(instance)
				if label then pcall(label.SetShown, label, true) end
			end
			n = n + 1
		end
	end
	state.detailsTitles = nil
	return n
end

-- 1.1.0-dev11 DETAILS WINDOWS 3 AND UP. BANZAI's meter is two Details windows: 1 (DAMAGE) and 2 (HEALING), inside
-- its frame. Which windows are open is not part of a Details profile - Details keeps it per character
-- (local_instances_config) - so a character that once ran a four-window layout (Darrenspala: the earlier
-- "JiberishUI - Bushido Private" Details profile had four) still opens windows 3 and 4 under the two-window
-- profile: two small Damage windows that BANZAI never placed or dressed, standing above its frame. While BANZAI's
-- meter frame stands they are closed through Details' own window call (instance:ShutDown - the window is put on
-- stand-by, nothing is deleted), and Details then remembers them closed for that character. Which ones BANZAI
-- closed is kept per character (BanzaiEllesmereDB.state.detailsExtra) and opened again by Restore Pre-Banzai,
-- by switching BANZAI's meter frame off, or by intent.meterExtraWindows. Never in combat, never while a size is
-- secret (Panels.DetailsBusy).
Panels.DETAILS_MAX = 10
local function DetailsInstance(index)
	local ok, instance = pcall(_G.Details.GetInstance, _G.Details, index)
	return (ok and type(instance) == 'table') and instance or nil
end
function Panels.CharacterKey()
	local name = UnitName and UnitName('player') or nil
	local realm = GetRealmName and GetRealmName() or nil
	if type(name) ~= 'string' or Theme.IsSecret(name) then name = '?' end
	if type(realm) ~= 'string' or Theme.IsSecret(realm) then realm = '?' end
	return name .. '-' .. realm
end
-- how many Details windows beyond the two are open now
function Panels.ExtraDetails()
	if not Panels.DetailsLoaded() then return 0 end
	local n = 0
	for index = 3, Panels.DETAILS_MAX do
		if DetailsWindow(index) then n = n + 1 end
	end
	return n
end
function Panels.CloseExtraDetails()
	if not Panels.DetailsLoaded() or ns.Intent.Get().meterExtraWindows or Panels.DetailsBusy() then return 0 end
	local state = ns.Apply.State()
	local key = Panels.CharacterKey()
	local n = 0
	for index = 3, Panels.DETAILS_MAX do
		local instance = DetailsWindow(index)
		local close = instance and (instance.ShutDown or instance.DesativarInstancia) or nil
		if type(close) == 'function' and pcall(close, instance) then
			state.detailsExtra = state.detailsExtra or {}
			state.detailsExtra[key] = state.detailsExtra[key] or {}
			state.detailsExtra[key][index] = true
			n = n + 1
		end
	end
	Panels.extraClosed = (Panels.extraClosed or 0) + n
	return n
end
function Panels.ReopenExtraDetails()
	local state = ns.Apply.State()
	local key = Panels.CharacterKey()
	local closed = type(state.detailsExtra) == 'table' and state.detailsExtra[key] or nil
	if type(closed) ~= 'table' or not Panels.DetailsLoaded() or Panels.DetailsBusy() then return 0 end
	local n = 0
	for index in pairs(closed) do
		local instance = DetailsInstance(index)
		local open = instance and (instance.EnableInstance or instance.AtivarInstancia) or nil
		if type(open) == 'function' and not DetailsWindow(index) and pcall(open, instance) then n = n + 1 end
	end
	state.detailsExtra[key] = nil
	if next(state.detailsExtra) == nil then state.detailsExtra = nil end
	return n
end
-- the two together: what the choice says now
function Panels.ExtraDetailsLook()
	if ns.Intent.Get().meterExtraWindows then return -Panels.ReopenExtraDetails() end
	return Panels.CloseExtraDetails()
end

-- 1.1.0 DAMAGE ON THE LEFT, HEALING ON THE RIGHT. What a Details window shows (its display: 1 damage, 2 healing,
-- 3 resources, 4 utility) is Details' own and kept per character (local_instances_config), as which windows are open.
-- BANZAI lays window 1 into the frame's left half and window 2 into its right one, so a character whose window 1 shows
-- Healing and window 2 Damage read HEALING | DAMAGE (Darrensmage, the 1.1.0 live test: so in Details' character data
-- since before BANZAI placed the windows; Darrensmonky, the dev14 test, has window 1 on Damage). The windows are not
-- moved between the halves: Details keeps the two grouped (Details/classes/class_instance_snap.lua) and chains window
-- 2 to the side of window 1 its saved link names on every resize and whenever it lays its windows out, which would
-- undo a window 1 put on the right. The two exchange what they show instead, through Details' own window call
-- (instance:SetDisplay, each keeps its segment): the display decides - a window that shows damage stands left, one
-- that shows healing stands right - whatever order the windows were made in. Looked at on every layout and on the
-- meter's look (a display changed by Details or by the player). Which characters BANZAI exchanged is kept
-- (BanzaiEllesmereDB.state.detailsOrder) and exchanged back by Restore Pre-Banzai and by switching BANZAI's meter
-- frame off. Never in combat, never while a size is secret (Panels.DetailsBusy).
local function DetailsDisplay(index)
	local instance = DetailsWindow(index)
	if not (instance and instance.GetDisplay) then return nil end
	local ok, attribute, sub = pcall(instance.GetDisplay, instance)
	if not ok or type(attribute) ~= 'number' or Theme.IsSecret(attribute) then return nil end
	if type(sub) ~= 'number' or Theme.IsSecret(sub) then sub = nil end
	return attribute, sub, instance
end
-- does the right half hold the damage, or the left half the healing?
function Panels.MeterReversed()
	local a, b = DetailsDisplay(1), DetailsDisplay(2)
	if not (a and b) then return false end
	return (b == 1 and a ~= 1) or (a == 2 and b ~= 2)
end
local function ShowDisplay(instance, attribute, sub)
	if type(instance.SetDisplay) ~= 'function' then return false end
	local okS, segment = pcall(instance.GetSegment, instance)
	if not okS or type(segment) ~= 'number' or Theme.IsSecret(segment) then segment = nil end
	return (pcall(instance.SetDisplay, instance, segment, attribute, sub))
end
-- windows 1 and 2 exchange what they show; true when both took it
local function ExchangeDisplays()
	local a, subA, one = DetailsDisplay(1)
	local b, subB, two = DetailsDisplay(2)
	if not (a and b) then return false end
	return ShowDisplay(one, b, subB) and ShowDisplay(two, a, subA)
end
function Panels.OrderDetails()
	if not Panels.DetailsLoaded() or not Panels.MeterReversed() or Panels.DetailsBusy() then return false end
	if not ExchangeDisplays() then return false end
	local state = ns.Apply.State()
	local key = Panels.CharacterKey()
	state.detailsOrder = state.detailsOrder or {}
	state.detailsOrder[key] = (not state.detailsOrder[key]) or nil -- exchanged twice is as Details had it
	if next(state.detailsOrder) == nil then state.detailsOrder = nil end
	Panels.ordered = (Panels.ordered or 0) + 1
	return true
end
function Panels.UnorderDetails()
	local state = ns.Apply.State()
	local key = Panels.CharacterKey()
	if type(state.detailsOrder) ~= 'table' or not state.detailsOrder[key] or not Panels.DetailsLoaded() or Panels.DetailsBusy() then return false end
	local done = ExchangeDisplays()
	state.detailsOrder[key] = nil
	if next(state.detailsOrder) == nil then state.detailsOrder = nil end
	return done
end

function Panels.RestoreDetails()
	-- (1.1.0-dev8) what cannot be given back now - combat, a secret size - is owed: the slow look gives it back
	if Panels.DetailsLoaded() and Panels.DetailsBusy() then
		Panels.meterOwesRestore, Panels.meterHeld = true, true
		return 0
	end
	Panels.meterOwesRestore = nil
	Panels.StyleDetails('CURRENT') -- the rows as they were before BANZAI Compact
	Panels.ShowDetailsTitles() -- Details' own title text as it was
	Panels.UndressDetails() -- its icon, toolbar, title bar, status bar and background as they were
	Panels.dressing = true
	pcall(Panels.ReopenExtraDetails) -- (1.1.0-dev11) the windows 3 and up BANZAI closed on this character
	pcall(Panels.UnorderDetails) -- (1.1.0) what windows 1 and 2 showed, if BANZAI exchanged it
	Panels.dressing = false
	local state = ns.Apply.State()
	if type(state.details) ~= 'table' or not Panels.DetailsLoaded() or Panels.DetailsBusy() then return 0 end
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
	-- 1.1.0-dev5 what Details changes by itself (another display, a skin, a profile, rows it builds) is met when it
	-- happens - Panels.WatchDetails hooks Details' own refresh calls - and by a slow look that only compares
	-- (Panels.MeterSignature); dev4 did the whole work once a second.
	if C_Timer and C_Timer.NewTicker then
		Panels.meterTicker = C_Timer.NewTicker(Panels.RECHECK.watch, Panels.MeterWatch)
	end
end

-- settle: after one of Details' own refresh calls the look happens this much later, once (calls in a burst - a
-- skin change makes dozens - are one look). watch: the slow look that only compares, in seconds.
Panels.RECHECK = { settle = 0.2, watch = 5 }
Panels.DETAILS_HOOKS = { 'ChangeSkin', 'ApplyProfile', 'SetBarSettings', 'SetBarSpecIconSettings', 'TrocaTabela', 'ChangeIcon', 'HideMainIcon', 'InstanceWallpaper', 'ShowSideBars',
	'ShowStatusBar', 'SetTitleBarSettings', 'SetBackgroundAlpha', 'AttributeMenu', 'AtivarInstancia' }
Panels.rechecks, Panels.watches = 0, 0

-- what BANZAI holds of the two windows, as one string: when it is what it was after the last look, there is
-- nothing to do. Cheap on purpose (a few fields and the art regions' visibility); never raises.
function Panels.MeterSignature()
	if not Panels.DetailsLoaded() then return 'no details' end
	local parts = {}
	for index = 1, 2 do
		local instance = DetailsWindow(index)
		if not instance then
			parts[#parts + 1] = index .. ':closed'
		else
			local row = type(instance.row_info) == 'table' and instance.row_info or {}
			local menu = type(instance.auto_hide_menu) == 'table' and instance.auto_hide_menu or {}
			local title = type(instance.attribute_text) == 'table' and instance.attribute_text or {}
			local rows = type(instance.barras) == 'table' and #instance.barras or 0
			local height = (type(row.height) == 'number' and not Theme.IsSecret(row.height)) and string.format('%.2f', row.height) or '?'
			parts[#parts + 1] = table.concat({ index, DetailsTitleKey(index), rows, tostring(instance.hide_icon), tostring(menu.left), tostring(instance.titlebar_shown),
				tostring(instance.show_statusbar), tostring(instance.bg_alpha), tostring(title.enabled), height, tostring(row.texture), tostring(row.no_icon),
				tostring(row.use_spec_icons), tostring(instance.skin), Panels.LoudArt(instance) }, ',')
		end
	end
	if not ns.Intent.Get().meterExtraWindows then parts[#parts + 1] = 'extra:' .. Panels.ExtraDetails() end -- (1.1.0-dev11) a window 3 that was opened
	return table.concat(parts, ';')
end

-- the whole look: titles, Details' own title text, its header pieces and art, the rows. Out of combat (in combat:
-- when it ends). Returns true when it ran.
function Panels.MeterRecheck()
	local chassis = Panels.meter
	if not (chassis and Presentation.enabled and chassis:IsShown() and chassis.details) then return false end
	return B.AfterCombat('meter:recheck', function()
		if not (Presentation.enabled and chassis:IsShown() and chassis.details) then return end
		if Panels.DetailsBusy() then return end -- (1.1.0-dev8) a secret size: nothing now, the slow look meets it
		Panels.dressing = true
		pcall(function()
			Panels.OrderDetails() -- (1.1.0) a display changed: DAMAGE left, HEALING right again
			Panels.MeterTitles(Presentation.Context())
			Panels.HideDetailsTitles() -- Details switched its own title back on (a skin, a profile): off again
			Panels.DressDetails() -- ... or its icon, toolbar, title bar, status bar, background, skin art
			Panels.ExtraDetailsLook() -- (1.1.0-dev11) ... or a window 3 and up was opened
			Panels.StyleDetails(ns.Intent.Get().detailsStyle) -- ... or its own rows over BANZAI's; rows built since get the strand sheet
		end)
		Panels.dressing = false
		Panels.meterSeen = Panels.MeterSignature()
		Panels.rechecks = Panels.rechecks + 1
	end)
end

-- one of Details' own refresh calls ran (a hook): one look, a moment later. Nothing while BANZAI itself is the
-- caller, and nothing more while a look is already on its way.
function Panels.MeterDirty()
	if Panels.dressing or Panels.meterQueued then return false end
	if not (C_Timer and C_Timer.After) then return false end
	Panels.meterQueued = true
	C_Timer.After(Panels.RECHECK.settle, function()
		Panels.meterQueued = false
		Panels.MeterRecheck()
	end)
	return true
end

-- the slow look: compares, and only does the work when something is not what it was
function Panels.MeterWatch()
	local chassis = Panels.meter
	if B.InCombat() then return false end
	local active = (chassis and Presentation.enabled and chassis:IsShown() and chassis.details) and true or false
	-- 1.1.0-dev8 what a secret size kept BANZAI from doing: done once every size is plain again - the windows'
	-- places (the frame laid out again), the rows, and what a switched-off frame still had to give back
	if Panels.meterHeld then
		if Panels.DetailsSecret() then return false end
		Panels.meterHeld = false
		Panels.meterSeen = nil
		Panels.releases = Panels.releases + 1
		if Panels.meterOwesRestore and not Presentation.enabled then
			Panels.RestoreDetails()
		elseif active then
			Presentation.Relayout(meter.id)
		elseif Panels.meterOwesHide then
			meter.Hide()
		end
		Panels.dressing = true
		pcall(Panels.StyleDetails, Presentation.enabled and ns.Intent.Get().detailsStyle or 'CURRENT')
		Panels.dressing = false
		if active then Panels.MeterRecheck() end
		return true
	end
	if not active then return false end
	Panels.watches = Panels.watches + 1
	if Panels.MeterSignature() == Panels.meterSeen then return false end
	if Panels.DetailsBusy() then return false end -- (1.1.0-dev8) a secret size: owed, nothing now
	return Panels.MeterRecheck()
end

-- hooks Details' own refresh calls (its own tables: an addon's Lua, nothing of the game), once. Returns how many.
function Panels.WatchDetails()
	if Panels.watching ~= nil then return Panels.watching end
	if not Panels.DetailsLoaded() or type(hooksecurefunc) ~= 'function' then return 0 end
	local n = 0
	for _, name in ipairs(Panels.DETAILS_HOOKS) do
		if type(_G.Details[name]) == 'function' and pcall(hooksecurefunc, _G.Details, name, Panels.MeterDirty) then n = n + 1 end
	end
	-- a row Details builds when it needs one more (its framework's own call)
	local framework = _G.Details.gump
	if type(framework) == 'table' and type(framework.CreateNewLine) == 'function' and pcall(hooksecurefunc, framework, 'CreateNewLine', Panels.MeterDirty) then n = n + 1 end
	Panels.watching = n
	return n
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
	Panels.meterOwesHide, Panels.meterOwesRestore = nil, nil
	if details then
		Panels.WatchDetails()
		Panels.dressing = true -- BANZAI's own calls into Details are not news
		local okD, errD = pcall(function()
			Panels.OrderDetails() -- (1.1.0) the window that shows damage in the left half, healing in the right
			Panels.HideDetailsTitles()
			Panels.DressDetails()
			Panels.PlaceDetails(ctx.k)
			Panels.ExtraDetailsLook() -- (1.1.0-dev11) only windows 1 and 2 are BANZAI's meter
		end)
		Panels.dressing = false
		if not okD then error(errD, 0) end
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
	Panels.meterSeen = nil -- the rows follow this layout (Presentation.Run): the next look compares afresh
	if details then return 'SHOWN', two and 'Details, two windows' or 'Details, one window' end
	return 'SHOWN', 'EllesmereUI\'s meter (Details is not loaded)'
end
function meter.Hide()
	Panels.meter:Hide()
	-- (1.1.0-dev8) what cannot be given back now - combat, a secret size - is owed: the slow look gives it back
	Panels.meterOwesHide = nil
	if Panels.DetailsLoaded() and Panels.DetailsBusy() then Panels.meterOwesHide, Panels.meterHeld = true, true end
	Panels.ShowDetailsTitles() -- without BANZAI's titles Details' own are back
	Panels.UndressDetails()
	Panels.dressing = true
	pcall(Panels.ReopenExtraDetails) -- (1.1.0-dev11) without BANZAI's frame the windows it closed are back
	pcall(Panels.UnorderDetails) -- (1.1.0) ... and what windows 1 and 2 showed
	Panels.dressing = false
end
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
	local background = E.Frame(E.FRAMES.questBackground)
	local target = background or E.Frame('ObjectiveTrackerFrame')
	-- 1.1.0-dev6 EllesmereUI builds its background with the tracker's first content - after a /reload often later than
	-- BANZAI's looks. Around the game's tracker meanwhile is a stand-in: Presentation.Late looks again for the real one.
	panel.standIn = (target ~= nil and background == nil and E.AddOnLoaded(E.FOLDERS.qt)) and true or false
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
	if panel.standIn then return 'SHOWN', 'around the game\'s tracker until EllesmereUI\'s tracker background is built' end
	-- the place is BANZAI's (Mapping.lua: questTracker.position) and the game applies it with a reload; a tracker the
	-- game still holds at its default place stands under the hidden Blizzard minimap cluster - behind BANZAI's map
	if Panels.TrackerHeld(ctx.intent) then
		return 'SHOWN', 'the tracker is still at the game\'s default place: reload once more (EllesmereUI saves BANZAI\'s place into the Edit Mode layout, the game applies it with a reload). A Blizzard preset Edit Mode layout cannot be changed: copy it in Edit Mode first.'
	end
	return 'SHOWN'
end
function objectives.Hide() Panels.objectives:Hide() end
function objectives.Late() return Panels.objectives ~= nil and Panels.objectives.standIn == true end
-- Is the tracker one BANZAI gave a place (the BANZAI tracker, the BANZAI minimap and the layout are on, EllesmereUI's
-- Quest Tracker is loaded) that the game still holds at its default place? Read only (the tracker's own answer).
function Panels.TrackerHeld(intent)
	if not (intent.objectivesPanel and intent.minimapPanel and intent.layout and E.AddOnLoaded(E.FOLDERS.qt)) then return false end
	local tracker = E.Frame('ObjectiveTrackerFrame')
	if not (tracker and type(tracker.IsInDefaultPosition) == 'function') then return false end
	local ok, held = pcall(tracker.IsInDefaultPosition, tracker)
	return (ok and held == true) and true or false
end
Presentation.Register(objectives)
