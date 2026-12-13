--[[
	BANZAI UI - EllesmereUI edition - Options.lua

	The BANZAI settings, as a plugin section of EllesmereUI's own options panel (PLUGINS_API.md:
	EllesmereUI.RegisterPlugin - a section of BANZAI's own, built with EllesmereUI.Widgets, nothing added to
	or changed in EllesmereUI's pages). 1.1.0-dev15: every page below is a row of its own in the left nav, under
	BANZAI (Options.MODULES) - no tab row of BANZAI's.

	  HOME         the version, the prerequisites (preflight), what is applied; Apply BANZAI,
	               Restore Pre-Banzai, Remove
	  APPEARANCE   the unit frame layout (BANZAI Classic / BANZAI Split), bar texture, border, material
	  UNIT FRAMES  what the frames show; the BANZAI SPLIT and BANZAI CLASSIC sizes and places
	  ACTION BARS  button style, size, spacing, text sizes
	  COOLDOWN BARS  BANZAI's own offensive / defensive cooldown bars and which spells they track
	  CLASS RESOURCE  the class resource bar: BANZAI custom or Normal, scale, per class, out of combat
	  PANELS       chat, Details, minimap, tracker, BUFFS, Cast History, the bottom panel
	  FONTS        the display font and its size, the font preview window
	  PREVIEW      the unit frame preview: sample frames, the layout, style and state they show
	  AFK SCREEN   the BANZAI AFK screen
	  SYNC         the master set, the transfer text, preview / take / roll back
	  ABOUT        the version, what this edition is, credits and licences

	buildPage also runs in EllesmereUI's hidden search pre-build pass (IsSearchPrebuild): nothing here has a
	side effect while a page is only being built.
]]
local _, ns = ...
local B, E, Apply, Intent, Theme = ns.B, ns.Ellesmere, ns.Apply, ns.Intent, ns.Theme

local Options = {}
ns.Options = Options

Options.PLUGIN = 'BanzaiEllesmere'
Options.PAGES = { 'HOME', 'APPEARANCE', 'UNIT FRAMES', 'ACTION BARS', 'COOLDOWN BARS', 'CLASS RESOURCE', 'PANELS', 'FONTS', 'PREVIEW', 'AFK SCREEN', 'SYNC', 'ABOUT' }
-- 1.1.0-dev15 EVERY PAGE IS A ROW OF ITS OWN in EllesmereUI's left nav, under the section BANZAI - the way
-- EllesmereUI lists its own modules (EUI_Friends_Options.lua, EUI_Minimap_Options.lua: one module, one page named as
-- it). Until dev14 the twelve pages were the tabs of ONE module, and their tab row ran past the window (Darrensmonky,
-- 2026-12-07: FONTS under the window controls). PLUGINS_API.md RegisterPlugin: a section holds 1 - 20 modules, each a
-- sidebar row with 1 - 20 pages (EllesmereUI_Panel.lua MAX_MODULES / MAX_PAGES = 20 in 9.9.6 and 10.0.5). A module's
-- page is its one tab: the row's own title. key: the module id (^%a[%w_%-]*$); title: the row text.
Options.MODULES = {
	{ page = 'HOME', key = 'Home', title = 'Home' },
	{ page = 'APPEARANCE', key = 'Appearance', title = 'Appearance' },
	{ page = 'UNIT FRAMES', key = 'UnitFrames', title = 'Unit Frames' },
	{ page = 'ACTION BARS', key = 'ActionBars', title = 'Action Bars' },
	{ page = 'COOLDOWN BARS', key = 'CooldownBars', title = 'Cooldown Bars' },
	{ page = 'CLASS RESOURCE', key = 'ClassResource', title = 'Class Resource' },
	{ page = 'PANELS', key = 'Panels', title = 'Panels' },
	{ page = 'FONTS', key = 'Fonts', title = 'Fonts' },
	{ page = 'PREVIEW', key = 'Preview', title = 'Preview' },
	{ page = 'AFK SCREEN', key = 'AfkScreen', title = 'AFK Screen' },
	{ page = 'SYNC', key = 'Sync', title = 'Sync' },
	{ page = 'ABOUT', key = 'About', title = 'About' },
}
Options.MODULE = Options.MODULES[1].key -- the first row (/banzai opens it)
Options.BY_PAGE = {}
for _, m in ipairs(Options.MODULES) do Options.BY_PAGE[m.page] = m end
Options.registered = false

local function Prebuilding()
	local eui = E.Global()
	return eui ~= nil and type(eui.IsSearchPrebuild) == 'function' and eui.IsSearchPrebuild() == true
end

-- the visible page again (after Apply / Restore, or a choice that changes what a page says): every BANZAI row's
-- cached page is dropped (a choice on one page can change what another says), the one shown is built again
local function Rebuild()
	local eui = E.Global()
	if not (eui and type(eui.GetPluginModuleKey) == 'function') then return end
	local active
	if type(eui.GetActiveModule) == 'function' then
		local ok, key = pcall(eui.GetActiveModule, eui)
		if ok then active = key end
	end
	local refresh = false
	for _, m in ipairs(Options.MODULES) do
		local key = eui.GetPluginModuleKey(Options.PLUGIN, m.key)
		if key then
			if type(eui.InvalidateModulePageCache) == 'function' then pcall(eui.InvalidateModulePageCache, eui, key) end
			if active ~= nil and active == key then refresh = true end
		end
	end
	if refresh and type(eui.RefreshPage) == 'function' then pcall(eui.RefreshPage, eui, true) end
end
Options.Rebuild = Rebuild

-- lines of plain text on a page (a frame of BANZAI's own on the page EllesmereUI hands over)
local function TextBlock(parent, y, lines)
	local pad = 24
	local width = math.max(200, (parent.GetWidth and parent:GetWidth() or 600) - pad * 2)
	local holder = CreateFrame('Frame', nil, parent)
	holder:SetPoint('TOPLEFT', parent, 'TOPLEFT', pad, y)
	local height = 6
	for _, line in ipairs(lines) do
		local fs = holder:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
		fs:SetPoint('TOPLEFT', holder, 'TOPLEFT', 0, -height)
		fs:SetWidth(width)
		fs:SetJustifyH('LEFT')
		fs:SetWordWrap(true)
		fs:SetText(line)
		height = height + math.max(14, fs:GetStringHeight() or 14) + 4
	end
	holder:SetSize(width, height)
	return holder, height + 6
end

local function Labels(order, source)
	local values = {}
	for _, key in ipairs(order) do values[key] = (type(source[key]) == 'table') and source[key].label or source[key] end
	return values
end

-- One choice of the intent. While BANZAI is applied the BANZAI profile follows (a reload shows it on
-- EllesmereUI's frames); BANZAI's own surfaces follow at once. In combat the choice is kept and the profile
-- follows when combat ends.
-- 1.1.0-dev14 the Player bars' choices made by the player (/banzaie frame, this page): kept by B.MigrateBars
Options.BAR_KEYS = { playerBarFill = true, playerHealthColor = true, playerFrameArt = true }
local function Choose(key, value)
	local ok, err = Intent.Set(key, value)
	if not ok then
		B.Print(err)
		return
	end
	if Options.BAR_KEYS[key] then
		local db = B.DB()
		if type(db.barChoices) ~= 'table' then db.barChoices = {} end
		db.barChoices[key] = B.VERSION
	end
	if B.InCombat() then
		ns.Presentation.Refresh('choice')
		B.AfterCombat('intent', function()
			local applied, result = Apply.Refresh()
			if not applied then ns.Presentation.Refresh('choice') end
			if applied and result and result.changed > 0 then
				ns.Commands.OfferReload('The BANZAI look changed. Reload the interface to see it on EllesmereUI\'s frames.')
			end
		end)
		return
	end
	local applied, result = Apply.Refresh()
	if not applied then ns.Presentation.Refresh('choice') end
	if applied and result and result.changed > 0 then
		ns.Commands.OfferReload('The BANZAI look changed. Reload the interface to see it on EllesmereUI\'s frames.')
	end
end
Options.Choose = Choose

-- the three kinds of row: a switch, a choice from a list, a slider - each one key of the intent
local function Flag(W, parent, y, key, label)
	local _, h = W:Toggle(parent, label or Intent.LABELS[key], y, function() return Intent.Get()[key] end, function(v) Choose(key, v and true or false) end)
	return y - h
end
local function Pick(W, parent, y, key, order, source, tip, label)
	local _, h = W:Dropdown(parent, label or Intent.LABELS[key], y, Labels(order, source), function() return Intent.Get()[key] end, function(v) Choose(key, v) end, order, tip)
	return y - h
end
local function Range(W, parent, y, key, label)
	local L = Theme.LIMITS[key]
	local _, h = W:Slider(parent, label or Intent.LABELS[key], y, L[1], L[2], L[4], function() return Intent.Get()[key] end, function(v) Choose(key, v) end)
	return y - h
end
local function Header(W, parent, y, text)
	local _, h = W:SectionHeader(parent, text, y)
	return y - h
end
local function Note(parent, y, lines)
	if Prebuilding() then return y end
	local _, h = TextBlock(parent, y, lines)
	return y - h
end

-- A control that is not a choice of the intent: session state (which samples the preview shows) or the player's
-- own list (which cooldowns get a bar). Options.OWN names them, so nothing mistakes them for a dead switch.
Options.OWN = {}
local function OwnFlag(W, parent, y, label, get, set)
	Options.OWN[label] = true
	local _, h = W:Toggle(parent, label, y, get, function(v) set(v and true or false) Rebuild() end)
	return y - h
end
local function OwnPick(W, parent, y, label, order, source, get, set, tip)
	Options.OWN[label] = true
	local _, h = W:Dropdown(parent, label, y, Labels(order, source), get, function(v) set(v) Rebuild() end, order, tip)
	return y - h
end
local function Press(W, parent, y, label, fn)
	local _, h = W:Button(parent, label, y, function() fn() Rebuild() end)
	return y - h
end

local function Home(W, parent, y)
	local _, h
	y = Header(W, parent, y, 'BANZAI UI')
	y = Note(parent, y, ns.Commands.StatusLines())
	-- (1.2.0 WoW Forever: what is on and off on this client)
	if ns.Forever.Active() then
		y = Header(W, parent, y, 'WOW FOREVER')
		y = Note(parent, y, ns.Forever.Lines())
	end
	y = Header(W, parent, y, 'APPLY')
	_, h = W:WideButton(parent, 'Apply BANZAI', y, function() ns.Commands.DoApply() Rebuild() end); y = y - h
	_, h = W:WideButton(parent, 'Restore Pre-Banzai', y, function() ns.Commands.DoRestore() Rebuild() end); y = y - h
	_, h = W:Button(parent, 'Remove the BANZAI profile', y, function() ns.Commands.DoRemove() Rebuild() end); y = y - h
	_, h = W:Button(parent, 'Reload UI', y, function() if ReloadUI then ReloadUI() end end); y = y - h
	return y
end

local function Appearance(W, parent, y)
	y = Header(W, parent, y, 'UNIT FRAME LAYOUT')
	y = Pick(W, parent, y, 'frameStyle', Theme.FRAME_STYLE_ORDER, Theme.FRAME_STYLES,
		'BANZAI Split: the identity hub between the health bar and the resource bar, on the centre line. BANZAI Classic: Player left and Target right, the resource under the health bar, the identity art at the outer end. Shotokan (the Player only; the Target stays BANZAI Split): the class resource bar on top, the class emblem, one health bar under it in the same art frame. Shotokan Ghost: no emblem, a large faded class icon behind both bars. Shotokan Split: one row - the health bar in the spec\'s frame art on the left, the class emblem as the hub, the class resource bar on the right; the cast bar above the row or below it. BANZAI\'s own frames change at once; a reload applies it to EllesmereUI\'s.')
	y = Range(W, parent, y, 'ghostOpacity')
	y = Pick(W, parent, y, 'shotokanCast', Theme.CAST_PLACE_ORDER, Theme.CAST_PLACES, 'Shotokan Split: the cast bar above the row (health, emblem, resource) or below it, under the name line. The same as /banzaie frame castbar above | below. A reload applies it to EllesmereUI\'s cast bar.')
	y = Pick(W, parent, y, 'emblemGap', Theme.EMBLEM_GAP_ORDER, Theme.EMBLEM_GAPS, 'Shotokan Split: the health and resource frames end at the class emblem\'s edge with the gap of 1.1.0, or their art touches the round emblem. The same as /banzaie frame emblem gap | touch.')
	y = Header(W, parent, y, 'PLAYER BARS')
	y = Pick(W, parent, y, 'playerHealthColor', Theme.HEALTH_COLOR_ORDER, Theme.HEALTH_COLORS, 'The Player health fill of the Shotokan layouts. Class colour: each class in its own colour (a Paladin pink). BANZAI pink: that pink on every class. The same as /banzaie frame health class | banzai.')
	y = Pick(W, parent, y, 'playerBarFill', Theme.BAR_FILL_ORDER, Theme.BAR_FILLS, 'Slashes and class art (the default): BANZAI\'s slash sheet over the health fill in its colour, the fill following the frame\'s inner border, and the painted fill of the class art in the resource bar. Slashes: the same health fill; the class resource bar one smooth surface in its power colour. Clean: one smooth surface in the health bar too. The same as /banzaie frame fill art | slashes | clean.')
	y = Pick(W, parent, y, 'playerFrameArt', Theme.FRAME_ART_ORDER, Theme.FRAME_ARTS, 'Class frames: the frame art of the specialisation around the Player health and resource bars wherever a clean bar fits in it. Neutral BANZAI frame: the same plain BANZAI frame on every class. The same as /banzaie frame art class | neutral.')
	y = Header(W, parent, y, 'FRAME THEME')
	y = Pick(W, parent, y, 'gradient', Theme.GRADIENT_ORDER, Theme.GRADIENTS, 'The direction of the frame gradient: BANZAI\'s bamboo, the button borders, the bottom strip\'s edge, the unit frame borders. Details keeps its own.')
	y = Range(W, parent, y, 'intensity')
	y = Header(W, parent, y, 'BAR TEXTURE')
	y = Pick(W, parent, y, 'barTexture', Theme.BAR_TEXTURE_ORDER, Theme.BAR_TEXTURES,
		'BANZAI Weave: the slashed surface, on the filled and the empty part of a bar. BANZAI Smooth: one continuous surface.')
	y = Header(W, parent, y, 'PANEL STYLE')
	y = Pick(W, parent, y, 'panelBorder', Theme.BORDER_ORDER, Theme.BORDERS, nil, 'Border')
	y = Pick(W, parent, y, 'panelBackground', Theme.MATERIAL_ORDER, Theme.MATERIALS,
		'Glass and Solid: BANZAI\'s panels and the background of EllesmereUI\'s chat panel, damage meter and quest tracker. Hardkorh Parchment is a paper that is never stretched: BANZAI\'s own panels carry it, EllesmereUI\'s panels keep their own background.', 'Material')
	y = Range(W, parent, y, 'borderScale')
	y = Range(W, parent, y, 'glassOpacity')
	y = Range(W, parent, y, 'parchmentBrightness')
	y = Header(W, parent, y, 'BRANDING')
	y = Flag(W, parent, y, 'logo')
	y = Flag(W, parent, y, 'combatLogo', 'Combat logo (BANZAI Classic)')
	y = Flag(W, parent, y, 'targetPlate')
	-- 1.1.0-dev11: the target stands out (the same as /banzaie target ...)
	y = Header(W, parent, y, 'TARGET VISIBILITY')
	y = Flag(W, parent, y, 'targetFocus', 'Target and focus highlight (nameplates)')
	y = Range(W, parent, y, 'targetScale')
	y = Range(W, parent, y, 'nonTargetAlpha')
	y = Pick(W, parent, y, 'targetGlow', Theme.TARGET_GLOW_ORDER, Theme.TARGET_GLOWS, 'The colour of the ring and glow around the target\'s nameplate (EllesmereUI\'s plate, or the game\'s own where EllesmereUI has not taken it over), of the big arrow above it and of the ring around the targeted arena enemy frame. Never the class colour: in an arena or a battleground the game hides an enemy\'s class from an addon. The focus has its own colour.')
	y = Flag(W, parent, y, 'targetArrow')
	y = Pick(W, parent, y, 'targetArrowStyle', Theme.TARGET_ARROW_ORDER, Theme.TARGET_ARROWS, 'The arrow above the target\'s nameplate, in the glow colour with a thin dark outline: a sleek chevron (the default), a notched arrowhead, or the block arrow. The same as /banzai target arrowstyle chevron | arrowhead | classic.')
	y = Flag(W, parent, y, 'enemyPlates')
	y = Range(W, parent, y, 'plateHeight')
	y = Flag(W, parent, y, 'arenaHighlight')
	y = Header(W, parent, y, 'WHAT BANZAI COVERS')
	y = Flag(W, parent, y, 'layout', 'The BANZAI composition (sizes and places)')
	y = Flag(W, parent, y, 'panels', 'Chat, damage meter and quest tracker material')
	y = Flag(W, parent, y, 'declutter', 'Hide what BANZAI UI does not show (Cooldown Manager bars, action bars 3 - 8, micro / bag / XP bars)')
	return y
end

local function UnitFrames(W, parent, y)
	local split = Intent.Get().frameStyle ~= 'CLASSIC'
	y = Header(W, parent, y, 'FRAMES')
	y = Flag(W, parent, y, 'unitFrames')
	y = Flag(W, parent, y, 'groupFrames')
	y = Flag(W, parent, y, 'healthClassColor')
	y = Flag(W, parent, y, 'classArt', 'Identity art on Player / Target')
	y = Header(W, parent, y, 'TEXT ON THE FRAMES')
	y = Flag(W, parent, y, 'healthText', 'Health text on Player / Target')
	y = Flag(W, parent, y, 'healthPercent')
	y = Range(W, parent, y, 'healthSize')
	y = Flag(W, parent, y, 'specNames')
	y = Header(W, parent, y, 'CAST BARS')
	y = Flag(W, parent, y, 'castBars', 'Bamboo cast bars')
	y = Flag(W, parent, y, 'castName', 'Spell name on the player cast bar')
	y = Flag(W, parent, y, 'castTimer')
	y = Flag(W, parent, y, 'castColors')
	y = Header(W, parent, y, split and 'BANZAI SPLIT' or 'BANZAI SPLIT (in use when the layout is BANZAI Split)')
	y = Range(W, parent, y, 'splitPlayerX')
	y = Range(W, parent, y, 'splitPlayerY')
	y = Range(W, parent, y, 'splitTargetX')
	y = Range(W, parent, y, 'splitTargetY')
	local _, h = W:Button(parent, 'Reset positions', y, function()
		for _, key in ipairs({ 'splitPlayerX', 'splitPlayerY', 'splitTargetX', 'splitTargetY' }) do Intent.Set(key, Theme.LIMITS[key][3]) end
		Choose('splitPlayerX', Theme.LIMITS.splitPlayerX[3])
		Rebuild()
	end); y = y - h
	y = Range(W, parent, y, 'splitScale')
	y = Range(W, parent, y, 'splitHubScale')
	y = Range(W, parent, y, 'splitThickness')
	y = Flag(W, parent, y, 'powerText')
	y = Flag(W, parent, y, 'splitTargetPlate')
	y = Flag(W, parent, y, 'splitParty')
	y = Press(W, parent, y, 'Preview BANZAI SPLIT', function()
		ns.Preview.SetStyle('SPLIT')
		ns.Preview.ShowSet({ 'player', 'target', 'targettarget', 'focus', 'party', 'targetNPC', 'nameplate' })
	end)
	y = Header(W, parent, y, split and 'BANZAI CLASSIC (in use when the layout is BANZAI Classic)' or 'BANZAI CLASSIC')
	y = Flag(W, parent, y, 'bambooArt')
	y = Range(W, parent, y, 'frameWidth')
	y = Press(W, parent, y, 'BANZAI 1.0 width (50 %)', function() Choose('frameWidth', Theme.LIMITS.frameWidth[3]) end)
	y = Range(W, parent, y, 'classicArtScale')
	y = Range(W, parent, y, 'unitHeight')
	y = Range(W, parent, y, 'unitSpread')
	_, h = W:Button(parent, 'Reset Classic positions', y, function()
		Intent.Set('unitHeight', 0)
		Choose('unitSpread', 0)
		Rebuild()
	end); y = y - h
	y = Header(W, parent, y, 'FOCUS, TARGET-OF-TARGET, PARTY')
	y = Range(W, parent, y, 'totScale')
	y = Press(W, parent, y, 'Reset Target-of-Target', function() Choose('totScale', Theme.LIMITS.totScale[3]) end)
	y = Flag(W, parent, y, 'identityCircles')
	y = Note(parent, y, { 'Party, raid, boss and arena frames are placed with EllesmereUI\'s own Unlock Mode. Arena enemy frames are the game\'s own. PREVIEW shows sample frames of every kind.' })
	return y
end

local function ActionBars(W, parent, y)
	y = Header(W, parent, y, 'ACTION BARS')
	y = Flag(W, parent, y, 'actionBars', 'Action bars in the BANZAI relationship')
	y = Header(W, parent, y, 'BUTTON STYLE')
	y = Pick(W, parent, y, 'actionStyle', Theme.ACTION_STYLE_ORDER, Theme.ACTION_STYLES,
		'BANZAI squares: square, readable buttons with the BANZAI border. Circles: EllesmereUI\'s circular buttons. EllesmereUI\'s own buttons: the shape your profile had. A reload applies it.')
	y = Header(W, parent, y, 'BANZAI BUTTONS')
	y = Range(W, parent, y, 'abSize')
	y = Range(W, parent, y, 'abSpacing')
	y = Range(W, parent, y, 'ringIntensity', 'Border intensity (BANZAI squares)')
	y = Header(W, parent, y, 'KEYBIND / COUNT')
	y = Range(W, parent, y, 'abKeybind')
	y = Range(W, parent, y, 'abCount')
	y = Note(parent, y, { 'Key bindings, paging, cooldowns, proc glows, the pet and stance bars are EllesmereUI\'s and are not changed.' })
	return y
end

local function Panels(W, parent, y)
	y = Header(W, parent, y, 'CHAT')
	y = Flag(W, parent, y, 'chatPanel')
	y = Header(W, parent, y, 'DETAILS')
	y = Flag(W, parent, y, 'meterPanel')
	y = Pick(W, parent, y, 'detailsStyle', Theme.DETAILS_STYLE_ORDER, Theme.DETAILS_STYLES,
		'BANZAI Weave: the rows are the unit frames\' health bars - the weave in the class colour on the dark empty tone, six rows in both windows, larger text. BANZAI Current: the meter rows as Details has them. BANZAI Compact: thin class-coloured bars with a small round class disc at the start of each row, the name above the bar, the value large at the right. Details stays the meter: only its own row settings are set, and BANZAI Current or Restore Pre-Banzai puts them back.')
	-- 1.1.0-dev11: the meters start afresh with a match; only windows 1 and 2 are BANZAI's meter (the same as /banzaie meter ...)
	y = Flag(W, parent, y, 'meterAutoReset')
	y = Flag(W, parent, y, 'meterExtraWindows')
	y = Header(W, parent, y, 'MINIMAP')
	y = Flag(W, parent, y, 'minimapPanel')
	y = Flag(W, parent, y, 'zoneLabel')
	y = Flag(W, parent, y, 'minimapButtons', 'Minimap button collector (when EllesmereUI\'s Minimap module is off)')
	y = Header(W, parent, y, 'OBJECTIVE TRACKER')
	y = Flag(W, parent, y, 'objectivesPanel')
	y = Header(W, parent, y, 'BUFFS PANEL')
	y = Flag(W, parent, y, 'buffsPanel')
	y = Pick(W, parent, y, 'buffsRows', Theme.BUFF_ROW_ORDER, Theme.BUFF_ROWS, 'Rows of ten buffs. A reload applies it.', 'Maximum rows')
	y = Range(W, parent, y, 'buffScale')
	y = Range(W, parent, y, 'buffsX', 'Position X')
	y = Range(W, parent, y, 'buffsY', 'Position Y')
	local _, bh = W:Button(parent, 'Reset position', y, function()
		Intent.Set('buffsX', Theme.LIMITS.buffsX[3])
		Choose('buffsY', Theme.LIMITS.buffsY[3])
		Rebuild()
	end); y = y - bh
	y = Header(W, parent, y, 'CAST HISTORY')
	y = Flag(W, parent, y, 'castHistory', 'Show cast history')
	y = Range(W, parent, y, 'castEntries', 'Entries')
	y = Range(W, parent, y, 'castOpacity', 'Opacity')
	y = Range(W, parent, y, 'castScale', 'Scale')
	y = Header(W, parent, y, 'BOTTOM PANEL')
	y = Flag(W, parent, y, 'infoBar', 'Show bottom bar')
	y = Range(W, parent, y, 'barHeight')
	y = Range(W, parent, y, 'barCenterSize')
	y = Range(W, parent, y, 'barTextSize')
	y = Range(W, parent, y, 'barOpacity')
	y = Flag(W, parent, y, 'panelTips')
	y = Flag(W, parent, y, 'panelTipsCombat', 'Also in combat')
	y = Pick(W, parent, y, 'panelTipAnchor', Theme.TIP_ANCHOR_ORDER, Theme.TIP_ANCHORS, nil, 'Anchor')
	-- 1.1.0-dev10: the CONQUEST tooltip's weapon token line (the same as /banzaie conquest weapon <amount>)
	y = Range(W, parent, y, 'conquestWeapon')
	if ns.Forever.Absent('conquest') then y = Note(parent, y, { 'WoW Forever has no conquest currency: the CONQUEST entry and its tooltip are left out on this client; this setting is kept for Retail.' }) end
	return y
end

local function Fonts(W, parent, y)
	y = Header(W, parent, y, 'FONTS')
	y = Pick(W, parent, y, 'displayFace', Theme.DISPLAY_FACES, Theme.DISPLAY_FACE_LABELS,
		'BANZAI Default is Shojumaru at 105%. Automatic: Shojumaru on Latin-script clients, the Information Font on every other. Information Font: EllesmereUI\'s own font. A text a font cannot draw is shown in the Information Font.')
	local _, h = W:Slider(parent, 'Banzai display size', y, Theme.DISPLAY_SCALE.min, Theme.DISPLAY_SCALE.max, 0.05,
		function() return Intent.Get().displayScale end, function(v) Choose('displayScale', v) end); y = y - h
	y = Press(W, parent, y, 'Preview display font', function() ns.Preview.ShowFontWindow() end)
	y = Note(parent, y, {
		'The display fonts are part of BANZAI UI: nothing else has to be installed for them.',
		'The small information font is EllesmereUI\'s own: choose it in EllesmereUI\'s font settings.',
	})
	return y
end

local function TrackedRows(W, parent, y, kind)
	local CB = ns.Cooldowns
	for index, id in ipairs(CB.Candidates(kind)) do
		local name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)) or ('Spell ' .. id)
		if type(name) ~= 'string' or Theme.IsSecret(name) then name = 'Spell ' .. id end
		y = OwnFlag(W, parent, y, name, function() return CB.IsTracked(kind, id, index) end, function(v) CB.SetTracked(id, v) end)
	end
	return y
end

local function CooldownBars(W, parent, y)
	y = Header(W, parent, y, 'COOLDOWN BARS')
	y = Note(parent, y, { 'Your own major cooldowns as dark bars beside the action bars: offensive on the left, defensive on the right. A bar is there only while its spell is cooling down.' })
	y = Flag(W, parent, y, 'cdBars')
	y = Range(W, parent, y, 'cdScale', 'Scale')
	y = Range(W, parent, y, 'cdOpacity', 'Opacity')
	y = Range(W, parent, y, 'cdSpread')
	y = Range(W, parent, y, 'cdHeight', 'Height')
	y = Header(W, parent, y, 'OFFENSIVE COOLDOWN BARS')
	y = Range(W, parent, y, 'cdOffensiveCount')
	y = TrackedRows(W, parent, y, 'offensive')
	y = Header(W, parent, y, 'DEFENSIVE COOLDOWN BARS')
	y = Range(W, parent, y, 'cdDefensiveCount')
	y = TrackedRows(W, parent, y, 'defensive')
	y = Note(parent, y, { 'The spells listed are the ones this character knows. Without a choice of yours BANZAI tracks the first of them, up to "bars at most".' })
	return y
end

-- 1.1.0 the class resource bar (Resource.lua). Every row is one choice of the intent; the presets and the
-- position reset are buttons over the same choices.
local function ClassResource(W, parent, y)
	y = Header(W, parent, y, 'CLASS RESOURCE BAR')
	y = Note(parent, y, ns.Resource.Lines())
	if ns.Forever.Active() then y = Note(parent, y, { 'WoW Forever: ' .. ns.Forever.RESOURCE_NOTE .. '.' }) end
	y = Pick(W, parent, y, 'resourceStyle', Theme.RESOURCE_STYLE_ORDER, Theme.RESOURCE_STYLES,
		'BANZAI custom: your class resource in BANZAI\'s own bar art - pips for a counted resource, the class art around the power bar otherwise. Normal: EllesmereUI\'s own Resource Bars, exactly as they were. A reload applies the change.')
	y = Header(W, parent, y, 'SIZE')
	y = Range(W, parent, y, 'resourceScale')
	for _, preset in ipairs(Theme.RESOURCE_PRESETS) do
		y = Press(W, parent, y, preset[2], function() Choose('resourceScale', preset[3]) end)
	end
	y = Header(W, parent, y, 'PLACE AND VISIBILITY')
	y = Note(parent, y, { 'Move the bar in EllesmereUI\'s Unlock Mode: it is the element "BANZAI Class Resource".' })
	y = Press(W, parent, y, 'Reset the resource bar position', function() ns.Resource.ResetPosition() end)
	y = Flag(W, parent, y, 'resourceCombatOnly')
	y = Flag(W, parent, y, 'splitPower')
	y = Note(parent, y, { 'Off: BANZAI\'s bar owns your power - the BANZAI SPLIT Player frame shows health on both halves, and the bar always shows the primary power (with a pip row: the power strip below). On: the split Player frame keeps its resource half.' })
	y = Header(W, parent, y, 'PRIMARY POWER WITH A PIP ROW')
	y = Note(parent, y, { 'Where a pip row shows your primary power (mana, energy): as a thin fill inside the frame\'s own trough, in a small frame of the same art below, or not at all.' })
	y = Press(W, parent, y, 'Power strip: inside the frame', function() ns.Resource.SetStrip('INSIDE') end)
	y = Press(W, parent, y, 'Power strip: small frame below', function() ns.Resource.SetStrip('BELOW') end)
	y = Press(W, parent, y, 'Power strip: off', function() ns.Resource.SetStrip('OFF') end)
	y = Press(W, parent, y, 'Small frame below: number on / off', function() ns.Resource.SetStrip(nil, not ns.Resource.StripNumber()) end)
	y = Header(W, parent, y, 'CLASSES')
	for _, row in ipairs(Theme.RESOURCE_CLASSES) do y = Flag(W, parent, y, row[2]) end
	y = Note(parent, y, { 'A class that is switched off keeps EllesmereUI\'s own class resource bar. Every specialisation has a BANZAI bar of its own: the art follows the specialisation. Priest has no switch here and follows the style.' })
	return y
end

local function PreviewPage(W, parent, y)
	local P = ns.Preview
	y = Header(W, parent, y, 'UNIT FRAME PREVIEW')
	y = Note(parent, y, { 'Sample frames in the BANZAI look, so everything can be set up without a group, an arena or a fight. Everything they show is SAMPLE DATA: a state shows a design, not live data. They are hidden in combat. The real party and raid frames stand where EllesmereUI\'s Unlock Mode put them.' })
	y = OwnPick(W, parent, y, 'Layout', P.ROLE_ORDER, P.ROLES, function() return P.Role() end, function(v) P.SetRole(v) end, 'Where the DPS or the HEALER layout puts the group samples, without changing specialisation.')
	y = Pick(W, parent, y, 'previewState', Theme.PREVIEW_STATE_ORDER, Theme.PREVIEW_STATES, 'A synthetic visual state on every sample frame.')
	y = OwnPick(W, parent, y, 'Frame style', Theme.FRAME_STYLE_ORDER, Theme.FRAME_STYLES, function() return P.Style() end, function(v) P.SetStyle(v) end, 'The samples in either layout. The live frames do not change.')
	y = Press(W, parent, y, 'SHOW ALL', function() P.ShowAll() end)
	y = Press(W, parent, y, 'HIDE ALL', function() P.HideAll() end)
	y = Press(W, parent, y, 'NEXT STATE', function() Choose('previewState', P.NextState()) end)
	y = Press(W, parent, y, 'PARTY + ARENA', function() P.ShowSet(P.ARENA_SET) end)
	y = Press(W, parent, y, 'RAID', function() P.ShowSet({ 'raid' }) end)
	y = Press(W, parent, y, 'COOLDOWN BARS', function() P.Show(P.COOLDOWNS, not P.IsShown(P.COOLDOWNS)) end)
	y = Header(W, parent, y, 'SAMPLES')
	for _, list in ipairs({ P.TYPES, P.SPLIT_TYPES }) do
		for _, key in ipairs(list) do
			y = OwnFlag(W, parent, y, P.LABELS[key] .. ' sample', function() return P.IsShown(key) end, function(v) P.Show(key, v) end)
		end
	end
	y = Note(parent, y, { 'Target NPC and Target nameplate are BANZAI SPLIT samples. Arena enemy frames are the game\'s own in this edition: that sample shows the BANZAI design only.' })
	return y
end

local function AfkPage(W, parent, y)
	y = Header(W, parent, y, 'AFK SCREEN')
	y = Note(parent, y, { 'When you go AFK out of combat: a dark green glass screen, your character turning slowly in the middle, BANZAI, your class art, name, class / spec, level and zone. The HUD is hidden while it shows and comes back exactly as it was: any key or click, moving, combat, a queue pop, a ready check or a loading screen ends it. It is a screen only: nothing keeps you from going AFK or from being logged out.' })
	y = Flag(W, parent, y, 'afk', 'Enable')
	y = Flag(W, parent, y, 'afkModel')
	y = Flag(W, parent, y, 'afkRotate')
	y = Range(W, parent, y, 'afkTurn')
	y = Range(W, parent, y, 'afkOpacity')
	y = Range(W, parent, y, 'afkBrand')
	y = Header(W, parent, y, 'SHOWN')
	y = Flag(W, parent, y, 'afkName')
	y = Flag(W, parent, y, 'afkSpec')
	y = Flag(W, parent, y, 'afkLevel')
	y = Flag(W, parent, y, 'afkZone')
	y = Header(W, parent, y, 'PREVIEW')
	local _, h = W:Button(parent, 'PREVIEW AFK SCREEN', y, function() ns.AFK.Preview() end); y = y - h
	return y
end

-- SYNC -------------------------------------------------------------------------------------------------
Options.sync = { lines = nil, text = '' }

local function TextBox(parent, y, text, onChange)
	local pad = 24
	local width = math.max(200, (parent.GetWidth and parent:GetWidth() or 600) - pad * 2)
	local box = CreateFrame('EditBox', nil, parent)
	box:SetPoint('TOPLEFT', parent, 'TOPLEFT', pad, y)
	box:SetSize(width, 22)
	box:SetAutoFocus(false)
	if _G.GameFontHighlightSmall then box:SetFontObject(_G.GameFontHighlightSmall) end
	box:SetText(text or '')
	box:SetCursorPosition(0)
	box:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
	if onChange then
		box:SetScript('OnTextChanged', function(self) onChange(self:GetText()) end)
	else
		-- a text to copy: it selects itself and cannot be edited away
		box:SetScript('OnEditFocusGained', function(self) self:HighlightText() end)
		box:SetScript('OnTextChanged', function(self) if self:GetText() ~= text then self:SetText(text) end end)
	end
	local line = box:CreateTexture(nil, 'BACKGROUND')
	line:SetTexture(Theme.WHITE)
	line:SetVertexColor(1, 1, 1, 0.08)
	line:SetAllPoints()
	return box, 30
end

Options.SYNC_WHAT = {
	'What a set carries: the unit frame layout, bar texture, frame gradient and intensity, display font and size, border, material and its opacity, the BANZAI SPLIT / CLASSIC sizes and places, the action button style and sizes, the cooldown bar, AFK screen and bottom strip choices, the Details meter style, and which BANZAI panels are shown.',
	'What it never carries: EllesmereUI settings or profile names, key bindings, the place of a frame you moved in Unlock Mode, Details or any other addon\'s settings, which cooldown spells you chose to track (they are already the same for every character of this account).',
	'On EllesmereUI every character that applies BANZAI uses the same BANZAI profile and the same choices, so nothing has to be copied between your characters. The master set is a copy you can return to; the transfer text carries your choices to another account or installation.',
}

local function ShowPreview(payload, what)
	if not payload then
		Options.sync.lines = { what }
		return
	end
	local lines = { what }
	for _, line in ipairs(ns.Sync.Lines(ns.Sync.Preview(payload))) do lines[#lines + 1] = '  ' .. line end
	Options.sync.lines = lines
end

local function Take(payload)
	if not payload then return end
	local ok, report = ns.Sync.Apply(payload)
	if not ok then
		Options.sync.lines = { report.error or 'nothing was taken' }
		return
	end
	local lines = { 'Taken: ' .. report.taken .. ' choices. The choices before it are kept: Roll back returns them.' }
	for _, line in ipairs(ns.Sync.Lines(report)) do lines[#lines + 1] = '  ' .. line end
	Options.sync.lines = lines
	if report.reload then ns.Commands.OfferReload('The BANZAI look changed. Reload the interface to see it on EllesmereUI\'s frames.') end
end

local function Pasted()
	local payload, err = ns.Sync.Decode(Options.sync.text)
	if not payload then
		Options.sync.lines = { 'The text: ' .. tostring(err) }
		return nil
	end
	return payload
end

local function SyncPage(W, parent, y)
	local _, h
	local Sync = ns.Sync
	y = Header(W, parent, y, 'CHARACTER SYNC')
	y = Note(parent, y, Sync.StatusLines())
	y = Header(W, parent, y, 'BANZAI MASTER')
	_, h = W:Button(parent, 'Save these choices as the master set', y, function() Sync.SaveMaster() Options.sync.lines = { 'The master set is saved.' } Rebuild() end); y = y - h
	_, h = W:Button(parent, 'Preview the master set (dry run)', y, function()
		local master = Sync.Master()
		ShowPreview(master and master.payload, master and 'The master set against the choices in use:' or 'No master set is saved yet.')
		Rebuild()
	end); y = y - h
	_, h = W:Button(parent, 'Take the master set', y, function()
		local master = Sync.Master()
		if master then Take(master.payload) else Options.sync.lines = { 'No master set is saved yet.' } end
		Rebuild()
	end); y = y - h
	y = Header(W, parent, y, 'TRANSFER TEXT')
	if not Prebuilding() then
		y = Note(parent, y, { 'Your choices as one line of text (click it, then copy):' })
		_, h = TextBox(parent, y, Sync.Encode()); y = y - h
		y = Note(parent, y, { 'A text from another account or installation (paste it here):' })
		_, h = TextBox(parent, y, Options.sync.text, function(text) Options.sync.text = text or '' end); y = y - h
	end
	_, h = W:Button(parent, 'Preview the pasted text (dry run)', y, function()
		local payload = Pasted()
		if payload then ShowPreview(payload, 'The pasted set (' .. tostring(payload.edition) .. ' edition) against the choices in use:') end
		Rebuild()
	end); y = y - h
	_, h = W:Button(parent, 'Take the pasted text', y, function() Take(Pasted()) Rebuild() end); y = y - h
	y = Header(W, parent, y, 'ROLL BACK')
	_, h = W:Button(parent, 'Roll back the last sync', y, function()
		local ok, back, reload = Sync.Rollback()
		Options.sync.lines = { ok and ('Rolled back: ' .. back .. ' choices returned.') or tostring(back) }
		if ok and reload then ns.Commands.OfferReload('The BANZAI look changed. Reload the interface to see it on EllesmereUI\'s frames.') end
		Rebuild()
	end); y = y - h
	if Options.sync.lines then
		y = Header(W, parent, y, 'RESULT')
		y = Note(parent, y, Options.sync.lines)
	end
	y = Header(W, parent, y, 'WHAT SYNCS')
	y = Note(parent, y, Options.SYNC_WHAT)
	return y
end

-- the switches of BANZAI's own surfaces: { intent key, label } (every one is a row on a page above)
Options.SURFACES = {
	{ 'targetFocus', 'Target and focus highlight (nameplates)' }, -- 1.1.0-dev11
	{ 'layout', 'The BANZAI composition (sizes and places)' },
	{ 'classArt', 'Identity art on Player / Target' },
	{ 'declutter', 'Hide what BANZAI UI does not show (Cooldown Manager bars, action bars 3 - 8, micro / bag / XP bars)' },
	{ 'actionBars', 'Action bars in the BANZAI relationship' },
	{ 'chatPanel', 'BANZAI chat frame' },
	{ 'meterPanel', 'BANZAI Details frame' },
	{ 'buffsPanel', 'BUFFS panel' },
	{ 'minimapPanel', 'BANZAI minimap frame' },
	{ 'minimapButtons', 'Minimap button collector (when EllesmereUI\'s Minimap module is off)' },
	{ 'objectivesPanel', 'BANZAI tracker' },
	{ 'castHistory', 'Show cast history' },
	{ 'cdBars', 'Cooldown bars' },
	{ 'identityCircles', 'Identity circles' },
	{ 'infoBar', 'Show bottom bar' },
}

Options.ABOUT = {
	'BANZAI UI by HARDKORH - the BANZAI look on EllesmereUI.',
	'This is the EllesmereUI edition of BANZAI UI. Choose one framework edition: do not run it together with ElvUI, or with the ElvUI edition of BANZAI UI.',
	'Optional: Details (the DAMAGE / HEALING meter) and BanzaiSland (the island). Arena enemy frames are the game\'s own. Not part of this edition: window skins and the tooltip skin - EllesmereUI\'s own are used.',
	'EllesmereUI is the framework: its secure unit frames, action buttons, cast, aura and chat data, fonts and profiles are its own, by Ellesmere. BANZAI changes no EllesmereUI file. It writes EllesmereUI settings into a profile of its own, named BANZAI (your profile is not written), and draws the BANZAI look - bamboo chassis, BANZAI Weave, identity art, Cast History, the bottom strip - on frames of its own, over and around EllesmereUI\'s.',
	'Restore Pre-Banzai switches EllesmereUI back to the profile that was active before and turns BANZAI\'s own surfaces off.',
	'BANZAI Weave and BANZAI Smooth: original BANZAI textures. Shojumaru: Copyright (c) 2012 Brian J. Bonislawsky DBA Astigmatic (AOETI), SIL Open Font License 1.1 (media/fonts/OFL.txt). Ryujin Attack, Gang of Three, Osaka Sans, Sekaiwo, Xangda Shiny and Ninja Naruto: each under its author\'s terms (media/fonts/FONT-NOTICES.txt).',
}
Options.LOGO = { file = 'BanzaiLogo', width = 256, height = 64 }

local function About(W, parent, y)
	y = Header(W, parent, y, 'ABOUT')
	if not Prebuilding() then
		-- the BANZAI UI logo (the one the ElvUI edition shows over its settings)
		local L = Options.LOGO
		local logo = CreateFrame('Frame', nil, parent)
		logo:SetPoint('TOPLEFT', parent, 'TOPLEFT', 24, y - 6)
		logo:SetSize(L.width, L.height)
		logo.texture = logo:CreateTexture(nil, 'ARTWORK')
		logo.texture:SetAllPoints()
		logo.texture:SetTexture(Theme.MEDIA .. L.file)
		logo.banzaiLogo = true
		y = y - L.height - 14
		local lines = { Theme.Wordmark() .. '  ' .. B.Title(), Theme.GradientText('UI BY HARDKORH', Theme.COLORS.lime, Theme.COLORS.violet) }
		local version = E.Version()
		lines[#lines + 1] = 'EllesmereUI ' .. (version or 'not loaded') .. '  (built against ' .. E.TESTED.version .. ')'
		for _, line in ipairs(Options.ABOUT) do lines[#lines + 1] = line end
		y = Note(parent, y, lines)
	end
	return y
end

Options.BUILDERS = { HOME = Home, APPEARANCE = Appearance, ['UNIT FRAMES'] = UnitFrames, ['ACTION BARS'] = ActionBars, ['COOLDOWN BARS'] = CooldownBars, ['CLASS RESOURCE'] = ClassResource, PANELS = Panels, FONTS = Fonts,
	PREVIEW = PreviewPage, ['AFK SCREEN'] = AfkPage, SYNC = SyncPage, ABOUT = About }

function Options.BuildPage(pageName, parent, yOffset)
	local eui = E.Global()
	local W = eui and eui.Widgets
	local build = Options.BUILDERS[pageName]
	if not (W and build) then return 0 end
	local y = build(W, parent, yOffset)
	return math.abs(y)
end

-- one BANZAI page as a module of the section: a row in the left nav, its one tab named as the row
function Options.Module(m)
	return {
		key = m.key,
		title = m.title,
		description = B.Title(),
		pages = { m.title },
		buildPage = function(_, parent, yOffset) return Options.BuildPage(m.page, parent, yOffset) end,
	}
end

function Options.Spec()
	local modules = {}
	for i, m in ipairs(Options.MODULES) do modules[i] = Options.Module(m) end
	return { label = 'BANZAI', modules = modules }
end

-- Registers the section once. false when this EllesmereUI has no plugin pages (then /banzai is the door).
function Options.Register()
	if Options.registered then return true end
	if not (E.Global() and E.Has('RegisterPlugin')) then return false end
	Options.registered = E.RegisterPlugin(Options.PLUGIN, Options.Spec())
	return Options.registered
end

-- opens BANZAI's row for a page (HOME ... ABOUT; anything else: HOME)
function Options.Open(page)
	if not (Options.registered and E.Has('OpenPlugin')) then return false end
	if B.InCombat() then
		B.Print('EllesmereUI\'s options do not open in combat.')
		return true
	end
	local m = Options.BY_PAGE[page] or Options.MODULES[1]
	return E.OpenPlugin(Options.PLUGIN, m.key, m.title)
end
