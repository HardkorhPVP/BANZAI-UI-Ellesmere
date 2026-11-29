--[[
	BANZAI UI - EllesmereUI edition - Collector.lua

	The BANZAI Minimap Button Collector: one restrained BANZAI launcher beside the minimap, and a compact BANZAI
	flyout that holds other addons' minimap buttons. The buttons themselves are untouched: their icons, their
	clicks, their right-clicks and their tooltips are their own.

	ONE COLLECTOR, NEVER TWO. EllesmereUI's Minimap module has a button group of its own: it gathers every
	addon button, hides it, hooks its Show / Hide and re-parents it into its own flyout (its "Addon Buttons"
	toggle at the minimap). A button its hook has seen is made transparent again whenever it is shown outside
	EllesmereUI's flyout - so a second collector cannot hold the same buttons. Where that module manages the
	minimap, IT is the collector (Collector.Provider() == 'ELLESMERE'): BANZAI collects nothing, shows no second
	launcher, and /banzaie minimap says so. Where it does not (the module is not loaded, or its minimap is
	switched off), BANZAI's collector is the one (Collector.Provider() == 'BANZAI'). In practice that means the
	module is disabled in the addon list: while it is loaded it always manages the minimap.

	Every named control on the minimap is one of three things (Collector.Classify, /banzaie minimap):
	  COLLECT      a third-party addon button that belongs in the one Addon Buttons group. Where EllesmereUI's
	               group is the collector: what its own scan takes - a named button on the minimap, 20 units
	               wide or more, whose name does not end in a number (LibDBIcon's always count). Where BANZAI is:
	               LibDBIcon buttons only (plain, unprotected buttons made to be placed by someone else).
	  NATIVE       the game's own controls (tracking, calendar, zoom, mail, queue, difficulty, landing page,
	               addon compartment) and BANZAI's own. They stay on or beside the minimap.
	  UNSUPPORTED  map pins, protected or forbidden frames, and any button there is no evidence for. Left alone;
	               never forced into the group.

	EllesmereUI's own row buttons (its Addon Buttons toggle, Great Vault, M+ portals, its tracking / calendar /
	mail icons) have no names: they are EllesmereUI's, counted in the diagnostics and never touched. BANZAI's
	profile only tells EllesmereUI, through its own settings, to stand its two rows clear of the bamboo frame
	(Mapping.lua) - in 0.4.0 they stood flush against the map and half under BANZAI's stalk.

	Before a button is collected its parent, anchors, scale, strata, level and shown state are kept; Restore
	Pre-Banzai (and switching the collector off, and leaving BANZAI's profile) puts every one of them back.
	Where putting back fails, the button is shown on the minimap rather than left hidden.

	Buttons that appear after login are met by events (ADDON_LOADED, LibDBIcon's own "icon created" callback),
	gathered into one look half a second later. Nothing is scanned per frame.
]]
local _, ns = ...
local B, E, Theme, Media, Chassis, Presentation = ns.B, ns.Ellesmere, ns.Theme, ns.Media, ns.Chassis, ns.Presentation

local Collector = {}
ns.Collector = Collector

Collector.SIZE = { launcher = 26, cell = 34, gap = 4, columns = 4, pad = 8, offset = 6, count = 11 }
Collector.kept = {}     -- [button] = its state before BANZAI collected it
Collector.order = {}    -- the collected buttons, in the order they were collected
Collector.report = { collected = {}, native = {}, unsupported = {}, unnamed = 0 }
Collector.MIN_WIDTH = 20 -- EllesmereUI's own scan takes a button of this width or more
Collector.failed = {}   -- [button] = true: it would not be held once; it is not tried again
Collector.open = false

-- the game's own controls on and around the minimap
Collector.GAME = { '^MiniMap', '^Minimap', '^GameTime', '^TimeManager', '^QueueStatus', '^ExpansionLandingPage', '^GarrisonLandingPage', '^AddonCompartment', '^LFG', '^Tracking' }
Collector.PINS = { '^HandyNotes', '^TomTom', '^HereBeDragons', '^Questie', '^GatherMate', '^[Pp]in' }
Collector.OWN = { '^LibDBIcon10_Banzai', '^Banzai', '^BANZAI' }
Collector.LIBDBICON = '^LibDBIcon10_(.+)$'

local function Matches(name, patterns)
	for _, pattern in ipairs(patterns) do
		if string.match(name, pattern) then return true end
	end
	return false
end

-- who holds the addon buttons: 'ELLESMERE' (its Minimap module's own button group) or 'BANZAI'
function Collector.Provider()
	if E.AddOnLoaded(E.FOLDERS.mm) then
		local enabled = E.Read('mm', { 'minimap', 'enabled' })
		if enabled ~= false then return 'ELLESMERE' end
	end
	return 'BANZAI'
end

-- a frame's verdict: 'COLLECT' | 'NATIVE' | 'UNSUPPORTED', why, the addon it belongs to (where its name says
-- so). nil: not a candidate at all (no frame, a nameless part of the minimap, a named frame that is no button).
function Collector.Classify(frame, provider)
	if type(frame) ~= 'table' or type(frame.GetObjectType) ~= 'function' then return nil end
	if frame.IsForbidden and frame:IsForbidden() then return 'UNSUPPORTED', 'the client forbids it' end
	local name = frame.GetName and frame:GetName()
	if Theme.IsSecret(name) or type(name) ~= 'string' or name == '' then return nil end
	local dbicon = string.match(name, Collector.LIBDBICON)
	local owner = dbicon or Collector.Owner(name)
	if frame.banzaiOwned or frame.banzaiDecoration then return 'NATIVE', 'BANZAI\'s own', 'BANZAI' end
	if Matches(name, Collector.PINS) then return 'UNSUPPORTED', 'a map pin', owner end
	if frame.IsProtected and frame:IsProtected() then return 'UNSUPPORTED', 'a protected frame', owner end
	if not dbicon and Matches(name, Collector.GAME) then return 'NATIVE', 'the game\'s own control', 'the game' end
	local kind = frame:GetObjectType()
	local button = kind == 'Button' or kind == 'CheckButton'
	if provider == 'ELLESMERE' then
		-- EllesmereUI's own rule (its EUI_Minimap_Buttons.lua): a named button, not numbered, wide enough
		if not button and not dbicon then return nil end
		if not dbicon and string.match(name, '%d+$') then return 'UNSUPPORTED', 'EllesmereUI skips numbered frames', owner end
		local width = frame.GetWidth and frame:GetWidth()
		if button and not Theme.IsSecret(width) and type(width) == 'number' and width < Collector.MIN_WIDTH and Collector.State(frame) == 'ON_MAP' then
			return 'UNSUPPORTED', 'smaller than EllesmereUI collects', owner
		end
		return 'COLLECT', dbicon and 'a LibDBIcon button' or 'an addon\'s minimap button', owner
	end
	-- BANZAI is the collector: a BANZAI launcher stays where it is; LibDBIcon buttons only
	if Matches(name, Collector.OWN) then return 'NATIVE', 'a BANZAI launcher stays where it is', owner end
	if dbicon then return 'COLLECT', 'a LibDBIcon button', owner end
	if not button then return nil end
	return 'UNSUPPORTED', 'no evidence that it may be moved', owner
end

-- the addon a button's name points at: "BanzaiSlandMinimapButton" -> "BanzaiSland" (nil: the name does not say)
function Collector.Owner(name)
	local owner = string.match(name, '^(.-)_?[Mm]ini[Mm]ap') or string.match(name, '^(.-)_?Button$')
	if owner and owner ~= '' then return owner end
	return nil
end

-- where a button is now: 'GROUPED' (no longer a child of the minimap, or hidden / transparent on it: inside
-- EllesmereUI's group or BANZAI's flyout), 'ON_MAP' (a child of the minimap, shown and visible: either its
-- collector has not taken it yet, or the user chose in EllesmereUI to keep it out of the group), 'UNKNOWN'.
function Collector.State(frame)
	local ok, state = pcall(function()
		local map = E.Frame('Minimap')
		if frame:GetParent() ~= map then return 'GROUPED' end
		local shown, alpha = frame:IsShown(), frame:GetAlpha()
		if Theme.IsSecret(shown) or Theme.IsSecret(alpha) then return 'UNKNOWN' end
		if not shown or (type(alpha) == 'number' and alpha <= 0) then return 'GROUPED' end
		return 'ON_MAP'
	end)
	return ok and state or 'UNKNOWN'
end

-- one line of facts about a control, for the diagnostics: parent, first anchor, protected, shown
function Collector.Facts(frame)
	local ok, text = pcall(function()
		local parent = frame:GetParent()
		local parentName = parent and parent.GetName and parent:GetName()
		if Theme.IsSecret(parentName) or type(parentName) ~= 'string' then parentName = parent and '(unnamed frame)' or 'none' end
		local point, to, rel = frame:GetPoint(1)
		local anchor = 'no anchor'
		if type(point) == 'string' and not Theme.IsSecret(point) then
			local toName = type(to) == 'table' and to.GetName and to:GetName()
			if Theme.IsSecret(toName) or type(toName) ~= 'string' then toName = to and '(unnamed frame)' or 'screen' end
			anchor = point .. ' to ' .. toName .. ((type(rel) == 'string' and not Theme.IsSecret(rel)) and (' ' .. rel) or '')
		end
		local protected = frame.IsProtected and frame:IsProtected()
		return 'parent ' .. parentName .. ', ' .. anchor .. ((protected and not Theme.IsSecret(protected)) and ', protected' or '')
	end)
	return ok and text or 'not readable'
end

local function LibDBIcon()
	local stub = _G.LibStub
	if not stub then return nil end
	local ok, lib = pcall(stub, 'LibDBIcon-1.0', true)
	return (ok and type(lib) == 'table') and lib or nil
end

-- every candidate, once: the minimap's children, LibDBIcon's own list, and what BANZAI already holds
function Collector.Candidates()
	local seen, list = {}, {}
	local function take(frame)
		if type(frame) == 'table' and not seen[frame] then
			seen[frame] = true
			list[#list + 1] = frame
		end
	end
	for _, button in ipairs(Collector.order) do take(button) end
	local map = E.Frame('Minimap')
	if map and map.GetChildren then
		local ok, children = pcall(function() return { map:GetChildren() } end)
		if ok then for _, child in ipairs(children) do take(child) end end
	end
	local lib = LibDBIcon()
	if lib and type(lib.GetButtonList) == 'function' and type(lib.GetMinimapButton) == 'function' then
		local ok, names = pcall(lib.GetButtonList, lib)
		if ok and type(names) == 'table' then
			for _, name in ipairs(names) do
				local okB, button = pcall(lib.GetMinimapButton, lib, name)
				if okB then take(button) end
			end
		end
	end
	return list
end

-- the look: every candidate classified. Returns the frames BANZAI itself may hold (none while EllesmereUI's
-- group is the collector: it holds them).
function Collector.Scan(provider)
	provider = provider or Collector.Provider()
	local report = { collected = {}, native = {}, unsupported = {}, unnamed = 0, provider = provider }
	local allowed = {}
	local map = E.Frame('Minimap')
	for _, frame in ipairs(Collector.Candidates()) do
		local verdict, why, owner = Collector.Classify(frame, provider)
		if verdict == 'COLLECT' and Collector.failed[frame] then verdict, why = 'UNSUPPORTED', 'it could not be moved' end
		if verdict then
			local row = { name = frame:GetName(), why = why, owner = owner, frame = frame, state = Collector.State(frame) }
			if verdict == 'COLLECT' then
				if provider == 'BANZAI' then allowed[#allowed + 1] = frame end
				report.collected[#report.collected + 1] = row
			elseif verdict == 'NATIVE' then
				report.native[#report.native + 1] = row
			else
				report.unsupported[#report.unsupported + 1] = row
			end
		elseif type(frame) == 'table' and frame.GetObjectType and frame.GetParent and frame:GetParent() == map then
			-- a nameless button on the minimap: EllesmereUI's own row buttons (or a part of the map itself)
			local okK, kind = pcall(frame.GetObjectType, frame)
			local okN, name = pcall(frame.GetName, frame)
			if okK and (kind == 'Button' or kind == 'CheckButton') and okN and name == nil then report.unnamed = report.unnamed + 1 end
		end
	end
	Collector.report = report
	return allowed
end

---------------------------------------------------------------------------
-- holding a button, and letting it go
---------------------------------------------------------------------------
local function Keep(button)
	local kept = { parent = button:GetParent(), scale = button:GetScale(), shown = button:IsShown(), points = {} }
	kept.strata = button.GetFrameStrata and button:GetFrameStrata() or nil
	kept.level = button.GetFrameLevel and button:GetFrameLevel() or nil
	kept.effective = button.GetEffectiveScale and button:GetEffectiveScale() or nil
	-- (LibDBIcon fixes its buttons' strata and level, so that a new parent does not change them)
	if button.HasFixedFrameStrata then kept.fixedStrata = button:HasFixedFrameStrata() and true or false end
	if button.HasFixedFrameLevel then kept.fixedLevel = button:HasFixedFrameLevel() and true or false end
	for i = 1, (button.GetNumPoints and button:GetNumPoints() or 0) do kept.points[i] = { button:GetPoint(i) } end
	return kept
end

-- Collects one button. False (and the button exactly as it was) when it cannot be held.
function Collector.Collect(button)
	if Collector.kept[button] then return true end
	local grid = Collector.flyout and Collector.flyout.grid
	if not grid then return false end
	local okK, kept = pcall(Keep, button)
	if not okK then return false end
	local ok = pcall(function()
		-- above the flyout and the click-catcher: unfixed for the move, then fixed where it now is
		if button.SetFixedFrameStrata then button:SetFixedFrameStrata(false) end
		if button.SetFixedFrameLevel then button:SetFixedFrameLevel(false) end
		button:SetParent(grid)
		button:SetFrameStrata('DIALOG')
		button:SetFrameLevel((grid:GetFrameLevel() or 10) + 2)
		if button.SetFixedFrameStrata then button:SetFixedFrameStrata(true) end
		if button.SetFixedFrameLevel then button:SetFixedFrameLevel(true) end
		-- the size it had on the screen
		local gridScale = grid:GetEffectiveScale()
		if type(kept.effective) == 'number' and type(gridScale) == 'number' and gridScale > 0 then button:SetScale(kept.effective / gridScale) end
	end)
	Collector.kept[button] = kept
	Collector.order[#Collector.order + 1] = button
	if not ok then
		Collector.Release(button)
		return false
	end
	return true
end

-- Puts one button back as it was. A button that cannot be put back is shown on the minimap: never left hidden.
function Collector.Release(button)
	local kept = Collector.kept[button]
	if not kept then return false end
	Collector.kept[button] = nil
	for i, held in ipairs(Collector.order) do
		if held == button then table.remove(Collector.order, i) break end
	end
	local ok = pcall(function()
		if button.SetFixedFrameStrata then button:SetFixedFrameStrata(false) end
		if button.SetFixedFrameLevel then button:SetFixedFrameLevel(false) end
		button:SetParent(kept.parent)
		if kept.scale then button:SetScale(kept.scale) end
		if kept.strata and button.SetFrameStrata then button:SetFrameStrata(kept.strata) end
		if kept.level and button.SetFrameLevel then button:SetFrameLevel(kept.level) end
		if kept.fixedStrata ~= nil and button.SetFixedFrameStrata then button:SetFixedFrameStrata(kept.fixedStrata) end
		if kept.fixedLevel ~= nil and button.SetFixedFrameLevel then button:SetFixedFrameLevel(kept.fixedLevel) end
		button:ClearAllPoints()
		for _, point in ipairs(kept.points) do button:SetPoint(unpack(point)) end
		if #kept.points == 0 then error('no anchor was kept') end
		button:SetShown(kept.shown)
	end)
	if not ok then
		-- functional rather than hidden: on the minimap's edge, shown
		pcall(function()
			local map = E.Frame('Minimap') or UIParent
			button:SetParent(map)
			button:ClearAllPoints()
			button:SetPoint('CENTER', map, 'BOTTOMLEFT', 0, 0)
			button:Show()
		end)
	end
	return ok
end

function Collector.ReleaseAll()
	local n = 0
	for i = #Collector.order, 1, -1 do
		Collector.Release(Collector.order[i])
		n = n + 1
	end
	return n
end

---------------------------------------------------------------------------
-- the launcher and the flyout
---------------------------------------------------------------------------
function Collector.Close()
	Collector.open = false
	if Collector.flyout then Collector.flyout:Hide() end
	if Collector.catcher then Collector.catcher:Hide() end
end

-- the buttons in their grid. Done on every opening: an addon may have moved its button meanwhile. A button
-- its own addon hides (its minimap icon is switched off there) takes no cell and stays hidden. Returns how many
-- are in the grid.
function Collector.Arrange()
	local flyout = Collector.flyout
	local S = Collector.SIZE
	local shown = {}
	for _, button in ipairs(Collector.order) do
		local ok, visible = pcall(button.IsShown, button)
		if ok and visible then shown[#shown + 1] = button end
	end
	local n = #shown
	local columns = math.max(1, math.min(S.columns, n))
	local rows = math.max(1, math.ceil(n / S.columns))
	local inset = Chassis.Inset(flyout) + S.pad
	local w, h = columns * S.cell + (columns - 1) * S.gap, rows * S.cell + (rows - 1) * S.gap
	flyout:SetSize(w + 2 * inset, h + 2 * inset)
	Chassis.Resize(flyout, w + 2 * inset, h + 2 * inset)
	for i, button in ipairs(shown) do
		local column, row = (i - 1) % S.columns, math.floor((i - 1) / S.columns)
		pcall(function()
			local scale = button:GetScale()
			if type(scale) ~= 'number' or scale <= 0 then scale = 1 end
			button:ClearAllPoints()
			-- (a button's offsets are in its own units)
			button:SetPoint('CENTER', flyout.grid, 'TOPLEFT', (column * (S.cell + S.gap) + S.cell / 2) / scale, -(row * (S.cell + S.gap) + S.cell / 2) / scale)
		end)
	end
	return n
end

function Collector.Open()
	if not Collector.flyout or Collector.Arrange() == 0 then return false end
	Collector.catcher:Show()
	Collector.flyout:Show()
	Collector.open = true
	return true
end

function Collector.Toggle()
	if Collector.open then Collector.Close() return false end
	return Collector.Open()
end

local surface = { id = 'minimapButtons', label = 'Minimap button collector', flag = 'minimapButtons' }

function surface.Build(ctx)
	local S = Collector.SIZE
	-- the launcher: BANZAI's bamboo ring (the ring of the identity hub) around the number of buttons it holds
	local launcher = CreateFrame('Button', 'BanzaiEllesmereCollectorLauncher', ctx.root)
	launcher.banzaiOwned = true
	launcher:SetFrameStrata('MEDIUM')
	launcher:SetFrameLevel(30)
	launcher:SetSize(S.launcher, S.launcher)
	launcher.disc = launcher:CreateTexture(nil, 'BACKGROUND')
	launcher.disc:SetAllPoints()
	launcher.disc:SetTexture(Theme.MEDIA .. 'BanzaiIdentityMask')
	launcher.disc:SetVertexColor(Theme.COLORS.glass[1], Theme.COLORS.glass[2], Theme.COLORS.glass[3], 0.92)
	launcher.ring = launcher:CreateTexture(nil, 'ARTWORK')
	launcher.ring:SetAllPoints()
	launcher.ring:SetTexture(Theme.MEDIA .. 'BanzaiIdentityRing')
	launcher.count = launcher:CreateFontString(nil, 'OVERLAY')
	launcher.count:SetPoint('CENTER', launcher, 'CENTER', 0, 0)
	if launcher.RegisterForClicks then launcher:RegisterForClicks('LeftButtonUp') end
	launcher:SetScript('OnClick', function() Collector.Toggle() end)
	launcher:SetScript('OnEnter', function(self)
		self.ring:SetVertexColor(1, 1, 1, 1)
		if GameTooltip and not Collector.open then
			GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
			GameTooltip:SetText(Theme.GradientText('ADDON BUTTONS', Theme.COLORS.lime, Theme.COLORS.violet))
			GameTooltip:AddLine(#Collector.order .. ' collected. Click to open, click again or click away to close.', Theme.INK[1], Theme.INK[2], Theme.INK[3], true)
			GameTooltip:Show()
		end
	end)
	launcher:SetScript('OnLeave', function(self)
		self.ring:SetVertexColor(0.86, 0.86, 0.86, 1)
		if GameTooltip then GameTooltip:Hide() end
	end)
	launcher.ring:SetVertexColor(0.86, 0.86, 0.86, 1)
	launcher:Hide()
	Collector.launcher = launcher

	-- a click anywhere else closes the flyout: this frame exists on the screen only while the flyout is open
	local catcher = CreateFrame('Frame', nil, ctx.root)
	catcher.banzaiOwned = true
	catcher:SetAllPoints(ctx.root)
	catcher:SetFrameStrata('DIALOG')
	catcher:SetFrameLevel(1)
	catcher:EnableMouse(true)
	catcher:SetScript('OnMouseDown', function() Collector.Close() end)
	catcher:Hide()
	Collector.catcher = catcher

	local flyout = Chassis.New(ctx.root, 'collector', { strata = 'DIALOG', level = 5 })
	flyout:SetPoint('TOPRIGHT', launcher, 'BOTTOMRIGHT', 0, -S.offset)
	flyout.grid = CreateFrame('Frame', nil, flyout)
	flyout.grid:SetFrameLevel(10)
	flyout.grid:EnableMouse(false)
	flyout:Hide()
	Collector.flyout = flyout

	-- buttons that come later
	local events = CreateFrame('Frame')
	pcall(events.RegisterEvent, events, 'ADDON_LOADED')
	events:SetScript('OnEvent', function() Collector.Queue() end)
	Collector.Listen()
end

-- LibDBIcon's own callback for a new button (its public CallbackHandler registry): asked for once it is there
function Collector.Listen()
	if Collector.listening then return true end
	local lib = LibDBIcon()
	if not (lib and type(lib.RegisterCallback) == 'function') then return false end
	local ok = pcall(lib.RegisterCallback, Collector, 'LibDBIcon_IconCreated', function() Collector.Queue() end)
	Collector.listening = ok or nil
	return ok
end

-- one look, half a second after the last thing that asked for it
function Collector.Queue()
	Collector.Listen()
	if Collector.queued or not (C_Timer and C_Timer.After) then return false end
	Collector.queued = true
	C_Timer.After(0.5, function()
		Collector.queued = nil
		if Presentation.enabled then Presentation.Relayout(surface.id) end
	end)
	return true
end

function surface.Layout(ctx)
	local S = Collector.SIZE
	local launcher, flyout = Collector.launcher, Collector.flyout
	local provider = Collector.Provider()
	local allowed = Collector.Scan(provider)
	if provider ~= 'BANZAI' then
		Collector.Close()
		Collector.ReleaseAll()
		launcher:Hide()
		return 'STANDBY', 'EllesmereUI\'s own button group holds the addon buttons (one collector, not two)'
	end
	-- what is no longer allowed is let go; what is new is held
	local want = {}
	for _, button in ipairs(allowed) do want[button] = true end
	for i = #Collector.order, 1, -1 do
		if not want[Collector.order[i]] then Collector.Release(Collector.order[i]) end
	end
	local inset = Chassis.Inset(flyout) + S.pad
	flyout.grid:ClearAllPoints()
	flyout.grid:SetPoint('TOPLEFT', flyout, 'TOPLEFT', inset, -inset)
	flyout.grid:SetPoint('BOTTOMRIGHT', flyout, 'BOTTOMRIGHT', -inset, inset)
	for _, button in ipairs(allowed) do
		if not Collector.Collect(button) then
			-- it would not be held: said so, left where it is, and not tried again
			Collector.failed[button] = true
			for i, row in ipairs(Collector.report.collected) do
				if row.frame == button then
					table.remove(Collector.report.collected, i)
					row.why = 'it could not be moved'
					Collector.report.unsupported[#Collector.report.unsupported + 1] = row
					break
				end
			end
		end
	end
	Chassis.Paint(flyout, ctx.border, ctx.material)
	local n = Collector.Arrange()
	if not Collector.open then flyout:Hide() end
	if n == 0 then
		Collector.Close()
		launcher:Hide()
		return 'WAITING', 'no addon button to collect'
	end
	-- beside the minimap's lower left corner (BANZAI's minimap chassis where it is shown)
	local anchor = (ns.Panels.minimap and ns.Panels.minimap:IsShown() and ns.Panels.minimap) or nil
	launcher:ClearAllPoints()
	if anchor then
		launcher:SetPoint('BOTTOMRIGHT', anchor, 'BOTTOMLEFT', -S.offset, 0)
	else
		local map = E.Frame('Minimap')
		if not map then launcher:Hide() return 'WAITING', 'no minimap' end
		launcher:SetPoint('BOTTOMRIGHT', map, 'BOTTOMLEFT', -S.offset, 0)
	end
	Media.SetInfoFont(launcher.count, S.count, 'OUTLINE')
	launcher.count:SetTextColor(Theme.INK[1], Theme.INK[2], Theme.INK[3], 1)
	launcher.count:SetText(tostring(n))
	launcher:Show()
	return 'SHOWN', n .. ' collected'
end

-- off (the switch, Restore Pre-Banzai, another EllesmereUI profile): every button back as it was
function surface.Hide()
	Collector.Close()
	Collector.ReleaseAll()
	if Collector.launcher then Collector.launcher:Hide() end
end
Presentation.Register(surface)
Collector.surface = surface

-- EllesmereUI's Addon Buttons toggle, as its own settings and rule say (the toggle itself has no name):
-- 'SHOWN' | 'HIDDEN', why
function Collector.EllesmereLauncher(grouped)
	if E.Read('mm', { 'minimap', 'hideExtraBtns', 'groupButton' }) == true then return 'HIDDEN', 'switched off in EllesmereUI\'s Minimap options' end
	if grouped == 0 then return 'HIDDEN', 'no addon button to group' end
	if grouped == 1 then return 'HIDDEN', 'EllesmereUI shows a single addon button by itself, without a group' end
	return 'SHOWN', 'beside the minimap\'s lower left corner'
end

-- /banzaie minimap: asked for, never printed by itself
function Collector.Lines()
	local lines = { Theme.Wordmark() .. '  ' .. B.Title() .. '  - minimap buttons' }
	local on = Presentation.enabled and ns.Intent.Get().minimapButtons
	local provider = Collector.Provider()
	Collector.Scan(provider)
	local report = Collector.report
	local grouped, onMap = 0, 0
	for _, row in ipairs(report.collected) do
		if row.state == 'ON_MAP' then onMap = onMap + 1 else grouped = grouped + 1 end
	end
	if provider == 'ELLESMERE' then
		local state, why = Collector.EllesmereLauncher(#report.collected)
		lines[#lines + 1] = 'Collector: EllesmereUI\'s Addon Buttons group (one collector, not two). Launcher: ' .. state .. ' - ' .. why .. '.'
	elseif not Presentation.enabled then
		lines[#lines + 1] = 'Collector: none. BANZAI is not applied and EllesmereUI\'s Minimap module is not loaded: every button is where its addon put it.'
	elseif not on then
		lines[#lines + 1] = 'Collector: none. BANZAI\'s collector is switched off: every button is where its addon put it.'
	else
		lines[#lines + 1] = 'Collector: BANZAI. Launcher: ' .. ((Collector.launcher and Collector.launcher:IsShown()) and 'SHOWN' or 'HIDDEN') .. ', the flyout is ' .. (Collector.open and 'open' or 'closed') .. '.'
	end
	lines[#lines + 1] = #report.collected .. ' collected, ' .. #report.native .. ' native, ' .. #report.unsupported .. ' unsupported'
		.. ((report.unnamed > 0) and ('; ' .. report.unnamed .. ' nameless buttons on the minimap (EllesmereUI\'s own row buttons)') or '')
	local function section(title, rows, states)
		lines[#lines + 1] = title .. ' (' .. #rows .. ')'
		for _, row in ipairs(rows) do
			local state = ''
			if states then
				if provider == 'BANZAI' and on then
					state = Collector.kept[row.frame] and ' - in BANZAI\'s flyout' or ' - not held yet'
				elseif provider == 'ELLESMERE' then
					state = (row.state == 'ON_MAP') and ' - STILL ON THE MINIMAP (kept out of the group in EllesmereUI\'s options, or not taken yet: /reload)' or ' - in the group'
				end
			end
			lines[#lines + 1] = '  ' .. tostring(row.name) .. '  [' .. tostring(row.owner or 'owner not in its name') .. '] - ' .. tostring(row.why) .. state
			lines[#lines + 1] = '      ' .. Collector.Facts(row.frame)
		end
	end
	section('COLLECTED', report.collected, true)
	section('NATIVE', report.native)
	section('UNSUPPORTED', report.unsupported)
	return lines
end
