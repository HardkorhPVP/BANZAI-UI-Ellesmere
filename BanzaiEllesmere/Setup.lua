--[[
	BANZAI UI - EllesmereUI edition - Setup.lua (1.1.2-dev)

	BANZAI ON EVERY CHARACTER WITHOUT A COMMAND. Darren, 2026-12-10 06:12:58 UTC, after logging in on his druid:
	"I had to /banzaie apply when I logged in. Do I have to do that every time? Or someone who downloads it? I want
	both UIs playable on all toons." (job BZB-20261210-061500-BZAP)

	Why it happened (his Retail saved files, read only): EllesmereUI keeps ONE active profile for the whole account
	(EllesmereUIDB.activeProfile). Saybrr, run on another character on 2026-12-09 at 23:39 UTC, made its own profile
	"Saybrr" the active one. BANZAI's own state is account-wide as well and still said "applied"; at the next BANZAI
	login (the druid, 2026-12-10 05:52 UTC) 1.1.1 found another profile active and only said so in chat - its surfaces
	stayed off until /banzai apply. A new install was never applied by itself either: Apply BANZAI was a step of its own.

	The rule now: BANZAI LOADED ON A CHARACTER IS THAT CHARACTER'S UI. The game's AddOns list is kept per character and
	the two EllesmereUI editions are never on together, so the list says which UI a character plays.
	  early   ADDON_LOADED (EllesmereUI's core is loaded, its modules are not: B sorts before E). BANZAI applied, its
	          profile there, another one active: EllesmereUI's own SwitchProfile makes BANZAI's profile the active one
	          before any module reads its settings (EUILite.NewDB reads activeProfile when a module loads), so
	          EllesmereUI builds its frames from it - no reload, no question. (EllesmereUI resolves its specialisation
	          profiles the same way, just before its modules start.)
	  login   PLAYER_LOGIN. Never applied on this account (a new install), or BANZAI's profile could not be made
	          active early: Apply BANZAI by itself, out of combat, then ONE question - reload now, so EllesmereUI builds
	          its frames from the BANZAI profile. Asked once: every later login and /reload finds BANZAI in place.
	          While EllesmereUI's own first-run setup is still to come (EllesmereUIDB.firstInstallPopupShown not set:
	          its module picker always ends in a reload of its own) BANZAI waits for that reload.
	  left alone   Restore Pre-Banzai (the account went back on purpose: one chat line says how to come back);
	          EllesmereUI profiles tied to specialisations (EllesmereUI's own choice wins, as before);
	          /banzaie autoapply off (1.1.1's way: Apply BANZAI by hand).
	  choice  Saybrr UI - EllesmereUI edition enabled for this character as well: nothing is switched or applied; a
	          BANZAI question - Use BANZAI on this character (Saybrr's two addons off for THIS character) or Keep
	          Saybrr (BANZAI and BanzaiSland off for this character), then one reload. /banzaie switch asks the same
	          at any time and, with Saybrr installed but off here, offers to move this character to it.
	          Out of combat only. Only this character: every AddOns-list call names it (C_AddOns.EnableAddOn /
	          DisableAddOn without a character change EVERY character).
]]
local _, ns = ...
local B, E, Media, Theme = ns.B, ns.Ellesmere, ns.Media, ns.Theme

local Setup = {}
ns.Setup = Setup

-- the other EllesmereUI edition (decision D21: never on together with BANZAI) and BANZAI's own two addons
Setup.SAYBRR_MAIN = 'SaybrrUIEllesmere'
Setup.SAYBRR = { 'SaybrrUIEllesmere', 'SaybrrSaipheR' }
Setup.BANZAI = { 'BanzaiEllesmere', 'BanzaiSland' }

-- the automatic setup (BanzaiEllesmereDB.autoApply: on unless it was switched off)
function Setup.Auto() return B.DB().autoApply ~= false end

---------------------------------------------------------------------------
-- The game's AddOns list, for THIS character
---------------------------------------------------------------------------

-- this character's name as the AddOns list takes it (nil: the client does not say yet - nothing is then changed)
function Setup.Character()
	local name = UnitName and UnitName('player') or nil
	if issecretvalue and issecretvalue(name) then return nil end
	if type(name) ~= 'string' or name == '' or name == UNKNOWNOBJECT then return nil end
	return name
end

-- the addon is installed (in the AddOns folder), whether it is enabled or not
function Setup.Installed(folder)
	local C = _G.C_AddOns
	if not C then return false end
	if C.DoesAddOnExist then
		local ok, exists = pcall(C.DoesAddOnExist, folder)
		if ok then return exists and true or false end
	end
	if C.GetAddOnInfo then
		local ok, name, _, _, _, reason = pcall(C.GetAddOnInfo, folder)
		if ok then return name ~= nil and reason ~= 'MISSING' end
	end
	return E.AddOnLoaded(folder)
end

-- the addon is enabled for this character (loaded or not: the list can be asked about any addon at any time)
function Setup.Enabled(folder)
	local C = _G.C_AddOns
	if not (C and C.GetAddOnEnableState) then return E.AddOnLoaded(folder) end
	if not Setup.Installed(folder) then return false end
	local who = Setup.Character()
	if not who then return E.AddOnLoaded(folder) end
	local ok, state = pcall(C.GetAddOnEnableState, folder, who)
	if ok and type(state) == 'number' then return state > 0 end
	return E.AddOnLoaded(folder)
end

-- Saybrr UI is enabled for this character as well (BANZAI is: this file runs)
function Setup.SaybrrHere() return Setup.Enabled(Setup.SAYBRR_MAIN) end

-- a suite BANZAI refuses to start beside (Conflicts.REFUSE) is enabled for this character: nothing is switched
function Setup.RefusedHere()
	for folder in pairs(ns.Conflicts.REFUSE or {}) do
		if Setup.Enabled(folder) then return folder end
	end
	return nil
end

-- Turns `on` on and `off` off in THIS character's AddOns list (an addon that is not installed is left out).
-- Returns ok, why. Never in combat; never without the character's name (no name = every character).
function Setup.SetAddOns(on, off)
	if B.InCombat() then return false, 'in combat: nothing is changed' end
	local C = _G.C_AddOns
	if not (C and C.EnableAddOn and C.DisableAddOn) then return false, 'this client has no AddOns list functions' end
	local who = Setup.Character()
	if not who then return false, 'the game does not name this character yet: nothing is changed' end
	local changed = {}
	for _, folder in ipairs(off or {}) do
		if Setup.Installed(folder) then
			if not pcall(C.DisableAddOn, folder, who) then return false, 'the game refused to turn ' .. folder .. ' off' end
			changed[#changed + 1] = folder .. ' off'
		end
	end
	for _, folder in ipairs(on or {}) do
		if Setup.Installed(folder) then
			if not pcall(C.EnableAddOn, folder, who) then return false, 'the game refused to turn ' .. folder .. ' on' end
			changed[#changed + 1] = folder .. ' on'
		end
	end
	if C.SaveAddOns then pcall(C.SaveAddOns) end
	return true, changed
end

-- the three ways out of the question. BANZAI: Saybrr's two off here. KEEP_SAYBRR: BANZAI's two off here (Saybrr is on
-- already). SAYBRR: this character moves to Saybrr - BANZAI's two off, Saybrr's two on.
Setup.CHOICES = {
	BANZAI = { on = {}, off = Setup.SAYBRR, say = 'BANZAI UI is this character\'s UI: Saybrr UI and Saybrr SaipheR are off for %s.' },
	KEEP_SAYBRR = { on = {}, off = Setup.BANZAI, say = 'Saybrr UI is this character\'s UI: BANZAI UI and BanzaiSland are off for %s.' },
	SAYBRR = { on = Setup.SAYBRR, off = Setup.BANZAI, say = 'Saybrr UI is this character\'s UI now: BANZAI UI and BanzaiSland are off for %s.' },
}

-- A choice, from the question's buttons or a test. Returns ok, why. The reload follows at once.
function Setup.Choose(key)
	local choice = Setup.CHOICES[key]
	if not choice then return false, 'unknown choice' end
	if B.InCombat() then
		B.Print('in combat: nothing is changed. Choose again when combat ends (/banzaie switch).')
		return false, 'combat'
	end
	local ok, why = Setup.SetAddOns(choice.on, choice.off)
	if not ok then
		B.Print('the switch did not happen: ' .. tostring(why) .. '.')
		return false, why
	end
	Setup.Hide()
	B.Print(string.format(choice.say, Setup.Character() or 'this character') .. ' Your other characters keep their own UI. Reloading.')
	Setup.chosen = key
	if _G.ReloadUI then _G.ReloadUI() end
	return true
end

---------------------------------------------------------------------------
-- early: BANZAI's profile active before EllesmereUI's modules read their settings (Core.lua, ADDON_LOADED)
---------------------------------------------------------------------------
function Setup.Early()
	Setup.early = nil
	if not Setup.Auto() then return nil end
	-- another UI enabled here (Saybrr: the question decides; a refused suite: BANZAI does not start) - nothing switched
	if Setup.SaybrrHere() or Setup.RefusedHere() then
		Setup.early = { skipped = true }
		return nil
	end
	local state = ns.Apply.State()
	local name = state.banzaiProfile
	if not (state.applied and state.ownsProfile and name) then return nil end
	if not (E.Global() and E.Has('SwitchProfile') and E.Has('GetActiveProfileName')) then return nil end
	local active = E.ActiveProfile()
	if active == name or not E.ProfileExists(name) then return nil end
	local ok, err = E.SwitchProfile(name)
	-- EllesmereUI sets the active profile before it lays out what follows a switch: a refusal after that still switched
	if not ok and E.ActiveProfile() == name then ok = true end
	Setup.early = { from = active, to = name, ok = ok and true or false, err = (not ok) and err or nil }
	return Setup.early.ok
end

---------------------------------------------------------------------------
-- login: the question, the first setup, the lines (Core.lua, PLAYER_LOGIN, after Apply.OnLogin)
---------------------------------------------------------------------------
function Setup.Login()
	Setup.state = nil
	-- Saybrr enabled here as well: the question, and nothing else (no profile switch, no Apply)
	if Setup.SaybrrHere() then
		Setup.state = 'CHOICE'
		B.AfterCombat('setup', function() Setup.Show('CHOICE') end)
		return Setup.state
	end
	if not Setup.Auto() then return nil end
	local s = ns.Apply.Status()
	if s.status == 'RESTORED' then
		Setup.state = 'RESTORED'
		B.Print('BANZAI is restored to your own EllesmereUI profile on this account and stays off. /banzai apply turns it on again.')
	elseif s.status == 'APPLIED' then
		Setup.state = 'APPLIED'
		local early = Setup.early
		if early and early.ok then
			B.Print('the EllesmereUI profile "' .. tostring(early.from) .. '" was active (another UI or character used it). This character plays BANZAI: "' .. tostring(early.to) .. '" is active again - nothing to do.')
		end
	elseif s.status == 'AWAY' and E.SpecProfilesAssigned() then
		-- EllesmereUI's own specialisation profiles chose another one: theirs to decide, as before
		Setup.state = 'SPEC'
		B.Print('EllesmereUI ties the profile "' .. tostring(s.active) .. '" to this specialisation, so BANZAI\'s surfaces are off. /banzai apply returns to BANZAI; /banzai restore keeps this one.')
	elseif E.Global() and E.FirstRunPending() then
		-- EllesmereUI's own first-run setup comes first and ends in a reload of its own: BANZAI sets up after it
		Setup.state = 'WAIT'
		B.Print('BANZAI sets itself up after EllesmereUI\'s own first-run setup and its reload (or now: /banzai apply).')
	else
		-- a new install (NEVER), or BANZAI's profile could not be made active early (AWAY): Apply BANZAI now
		Setup.state = 'SETUP'
		B.AfterCombat('setup', Setup.ApplyNow)
	end
	return Setup.state
end

-- Apply BANZAI by itself (out of combat), then the one question. Returns ok, result.
function Setup.ApplyNow()
	local ok, result = ns.Apply.Apply()
	if not ok then
		local why = result.blockers and table.concat(result.blockers, '; ') or tostring(result.error)
		B.Print('BANZAI could not set itself up - nothing was changed: ' .. why .. '. /banzai status')
		Setup.state = 'FAILED'
		return false, result
	end
	result.enemyPlates = ns.Target and ns.Target.EnsureEnemyPlates and ns.Target.EnsureEnemyPlates() or nil
	B.Print('BANZAI is set up: the EllesmereUI profile "' .. tostring(result.profile) .. '" (' .. (result.created and 'a new copy of' or 'beside') .. ' "' .. tostring(result.baseline) .. '", which is untouched).')
	Setup.applied = result
	if result.reload then Setup.Show('SETUP', result) end
	return true, result
end

-- /banzaie switch: the question again - both enabled: which one; Saybrr installed but off here: move to it
function Setup.Command()
	if Setup.SaybrrHere() then return Setup.Show('CHOICE') end
	if Setup.Installed(Setup.SAYBRR_MAIN) then return Setup.Show('MOVE') end
	B.Print('this character plays BANZAI UI. Saybrr UI is not installed, so there is nothing to switch to. Each character keeps its own UI in the game\'s AddOns list.')
	return false
end

---------------------------------------------------------------------------
-- The question: one BANZAI frame (glass, the lime-to-violet edge, the BANZAI logo, the display font), never named
---------------------------------------------------------------------------
-- the buttons hold their longest label ('Use BANZAI on this character', 28 letters) in the display font: about 0.7 em
-- a letter in Shojumaru, so 13 px x 0.72 x 28 = 262 of the 284 units (the render tools/ellesmere-setup-prompt.js shows it)
Setup.PROMPT = { w = 640, pad = 24, logo = { 176, 44 }, title = 20, text = 13, line = 18, wrap = 80, footer = 11,
	button = { w = 284, h = 36, gap = 24, label = 12 }, edge = 2, y = 150, alpha = 0.95 }
Setup.TEXT = { 0.92, 0.96, 0.92 }
Setup.MUTED = { 0.60, 0.66, 0.62 }

-- the words of each question (who: this character's name)
function Setup.Words(kind, who, result)
	who = who or 'this character'
	if kind == 'CHOICE' then
		return {
			title = 'ONE UI FOR ' .. string.upper(who),
			text = 'BANZAI UI and Saybrr UI are both enabled for ' .. who .. '. They dress the same EllesmereUI frames, so each character plays one of them. Choose ' .. who .. '\'s UI - the interface reloads once.',
			buttons = { { 'Use BANZAI on this character', 'BANZAI', Theme.COLORS.lime }, { 'Keep Saybrr', 'KEEP_SAYBRR', Theme.COLORS.violet } },
			footer = 'Only ' .. who .. ' changes - your other characters keep their own UI. /banzaie switch asks again.',
		}
	elseif kind == 'MOVE' then
		return {
			title = 'SWITCH ' .. string.upper(who) .. '?',
			text = who .. ' plays BANZAI UI. Saybrr UI is installed too: move ' .. who .. ' to Saybrr? BANZAI UI and BanzaiSland are turned off for ' .. who .. ' only, and the interface reloads once.',
			buttons = { { 'Use Saybrr on this character', 'SAYBRR', Theme.COLORS.violet }, { 'Keep BANZAI', 'CLOSE', Theme.COLORS.lime } },
			footer = 'Only ' .. who .. ' changes - your other characters keep their own UI. /banzaie switch asks again.',
		}
	end
	local profile = result and result.profile or ns.B.PROFILE
	local baseline = result and result.baseline or nil
	return {
		title = 'BANZAI UI IS SET UP',
		text = 'BANZAI made its own EllesmereUI profile "' .. tostring(profile) .. '"' .. (baseline and (' (your "' .. tostring(baseline) .. '" is untouched)') or '') .. '. Reload once so EllesmereUI builds its frames from it. Every later login and /reload keeps BANZAI by itself, on every character that has it enabled.',
		buttons = { { 'Reload now', 'RELOAD', Theme.COLORS.lime }, { 'Later', 'CLOSE', Theme.COLORS.violet } },
		footer = 'Asked once. /banzai restore goes back to your own profile.',
	}
end

-- words cut into lines of at most `width` characters (each line one font string: the same lines in the game and in a render)
function Setup.Wrap(text, width)
	local lines, line = {}, ''
	for word in string.gmatch(text or '', '%S+') do
		if line == '' then
			line = word
		elseif #line + 1 + #word <= width then
			line = line .. ' ' .. word
		else
			lines[#lines + 1] = line
			line = word
		end
	end
	if line ~= '' then lines[#lines + 1] = line end
	return lines
end

-- The question's layout, a pure function of its words (the frame is built from it; tools/ellesmere-setup-prompt.js
-- draws it): every rectangle from the frame's top-left corner, y downwards.
function Setup.Layout(kind, who, result)
	local P = Setup.PROMPT
	local words = Setup.Words(kind, who, result)
	local lines = Setup.Wrap(words.text, P.wrap)
	local out = { kind = kind, w = P.w, words = words, lines = {}, buttons = {} }
	local y = P.pad
	out.logo = { x = math.floor((P.w - P.logo[1]) / 2), y = y, w = P.logo[1], h = P.logo[2] }
	y = y + P.logo[2] + 8
	out.title = { x = P.pad, y = y, w = P.w - 2 * P.pad, h = P.title + 6, text = words.title }
	y = y + P.title + 6 + 6
	out.rule = { x = P.pad, y = y, w = P.w - 2 * P.pad, h = 1 }
	y = y + 1 + 12
	for i, text in ipairs(lines) do
		out.lines[i] = { x = P.pad, y = y, w = P.w - 2 * P.pad, h = P.line, text = text }
		y = y + P.line
	end
	y = y + 16
	local bw, gap = P.button.w, P.button.gap
	local x0 = math.floor((P.w - (2 * bw + gap)) / 2)
	for i, b in ipairs(words.buttons) do
		out.buttons[i] = { x = x0 + (i - 1) * (bw + gap), y = y, w = bw, h = P.button.h, label = b[1], action = b[2], color = b[3] }
	end
	y = y + P.button.h + 14
	out.footer = { x = P.pad, y = y, w = P.w - 2 * P.pad, h = P.footer + 4, text = words.footer }
	y = y + P.footer + 4 + P.pad - 6
	out.close = { x = P.w - 26, y = 8, w = 18, h = 18 }
	out.h = y
	return out
end

local function Solid(parent, layer, color, alpha)
	local t = parent:CreateTexture(nil, layer or 'BACKGROUND')
	t:SetTexture(Theme.WHITE)
	t:SetVertexColor(color[1], color[2], color[3], alpha or 1)
	return t
end
local function Place(region, frame, r)
	region:ClearAllPoints()
	region:SetPoint('TOPLEFT', frame, 'TOPLEFT', r.x, -r.y)
	region:SetSize(r.w, r.h)
end

-- the frame, built once (unnamed: BANZAI adds no global for it); laid out again for each question
function Setup.Frame()
	if Setup.frame then return Setup.frame end
	local P = Setup.PROMPT
	local f = CreateFrame('Frame', nil, UIParent)
	f:SetFrameStrata('DIALOG')
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetClampedToScreen(true)
	f.banzaiOwned = true
	f:Hide()
	f.glass = f:CreateTexture(nil, 'BACKGROUND')
	f.glass:SetAllPoints()
	Theme.Glass(f.glass, P.alpha)
	-- the edge: lime at the left, violet at the right (the BANZAI name's colours), as BANZAI's own panels
	f.edges = {}
	for i, side in ipairs({ 'TOP', 'BOTTOM', 'LEFT', 'RIGHT' }) do
		local e = f:CreateTexture(nil, 'BORDER')
		e:SetTexture(Theme.WHITE)
		if side == 'TOP' or side == 'BOTTOM' then
			e:SetPoint(side .. 'LEFT', f, side .. 'LEFT', 0, 0)
			e:SetPoint(side .. 'RIGHT', f, side .. 'RIGHT', 0, 0)
			e:SetHeight(P.edge)
			Theme.Gradient(e, 'HORIZONTAL', Theme.COLORS.lime, Theme.COLORS.violet, 1, 1)
		else
			e:SetPoint('TOP' .. side, f, 'TOP' .. side, 0, 0)
			e:SetPoint('BOTTOM' .. side, f, 'BOTTOM' .. side, 0, 0)
			e:SetWidth(P.edge)
			local c = (side == 'LEFT') and Theme.COLORS.lime or Theme.COLORS.violet
			e:SetVertexColor(c[1], c[2], c[3], 1)
		end
		f.edges[i] = e
	end
	f.logo = f:CreateTexture(nil, 'ARTWORK')
	f.logo:SetTexture(Theme.MEDIA .. 'BanzaiLogo')
	f.title = f:CreateFontString(nil, 'OVERLAY')
	f.title:SetJustifyH('CENTER')
	f.rule = f:CreateTexture(nil, 'ARTWORK')
	f.rule:SetTexture(Theme.WHITE)
	Theme.Gradient(f.rule, 'HORIZONTAL', Theme.COLORS.lime, Theme.COLORS.violet, 0.9, 0.9)
	f.lines = {}
	f.footer = f:CreateFontString(nil, 'OVERLAY')
	f.footer:SetJustifyH('CENTER')
	f.buttons = {}
	for i = 1, 2 do
		local b = CreateFrame('Button', nil, f)
		b.back = Solid(b, 'BACKGROUND', Theme.COLORS.glass, 0.9)
		b.back:SetAllPoints()
		b.edge = {}
		for j, side in ipairs({ 'TOP', 'BOTTOM', 'LEFT', 'RIGHT' }) do
			local e = b:CreateTexture(nil, 'BORDER')
			e:SetTexture(Theme.WHITE)
			if side == 'TOP' or side == 'BOTTOM' then
				e:SetPoint(side .. 'LEFT', b, side .. 'LEFT', 0, 0)
				e:SetPoint(side .. 'RIGHT', b, side .. 'RIGHT', 0, 0)
				e:SetHeight(1)
			else
				e:SetPoint('TOP' .. side, b, 'TOP' .. side, 0, 0)
				e:SetPoint('BOTTOM' .. side, b, 'BOTTOM' .. side, 0, 0)
				e:SetWidth(1)
			end
			b.edge[j] = e
		end
		b.glow = Solid(b, 'ARTWORK', Theme.COLORS.lime, 0.16)
		b.glow:SetAllPoints()
		b.glow:Hide()
		b.label = b:CreateFontString(nil, 'OVERLAY')
		b.label:SetPoint('CENTER', b, 'CENTER', 0, 0)
		b:SetScript('OnEnter', function(self) self.glow:Show() end)
		b:SetScript('OnLeave', function(self) self.glow:Hide() end)
		b:SetScript('OnClick', function(self) Setup.Press(self.action) end)
		f.buttons[i] = b
	end
	f.close = CreateFrame('Button', nil, f)
	f.close.label = f.close:CreateFontString(nil, 'OVERLAY')
	f.close.label:SetPoint('CENTER', f.close, 'CENTER', 0, 0)
	f.close:SetScript('OnClick', function() Setup.Press('CLOSE') end)
	Setup.frame = f
	return f
end

-- Shows a question (CHOICE | MOVE | SETUP). Out of combat only: in combat it waits for the end of combat.
function Setup.Show(kind, result)
	if B.InCombat() then
		B.AfterCombat('setup', function() Setup.Show(kind, result) end)
		return false
	end
	local P = Setup.PROMPT
	local L = Setup.Layout(kind, Setup.Character(), result)
	local f = Setup.Frame()
	f.kind, f.layout = kind, L
	f:SetSize(L.w, L.h)
	f:ClearAllPoints()
	f:SetPoint('TOP', UIParent, 'CENTER', 0, P.y + math.floor(L.h / 2))
	Place(f.logo, f, L.logo)
	Place(f.title, f, L.title)
	Media.SetDisplayFont(f.title, P.title, 'BANZAI_DEFAULT', 1, 'OUTLINE', L.title.text)
	f.title:SetText(Theme.RampText(L.title.text, Theme.NAME_STOPS))
	Place(f.rule, f, L.rule)
	for i, line in ipairs(L.lines) do
		local fs = f.lines[i]
		if not fs then
			fs = f:CreateFontString(nil, 'OVERLAY')
			fs:SetJustifyH('CENTER')
			f.lines[i] = fs
		end
		Place(fs, f, line)
		Media.SetInfoFont(fs, P.text, '')
		fs:SetTextColor(Setup.TEXT[1], Setup.TEXT[2], Setup.TEXT[3], 1)
		fs:SetText(line.text)
		fs:Show()
	end
	for i = #L.lines + 1, #f.lines do f.lines[i]:Hide() end
	for i, spec in ipairs(L.buttons) do
		local b = f.buttons[i]
		Place(b, f, spec)
		b.action = spec.action
		for _, e in ipairs(b.edge) do e:SetVertexColor(spec.color[1], spec.color[2], spec.color[3], 1) end
		b.glow:SetVertexColor(spec.color[1], spec.color[2], spec.color[3], 0.16)
		Media.SetDisplayFont(b.label, P.button.label, 'BANZAI_DEFAULT', 1, 'OUTLINE', spec.label)
		b.label:SetTextColor(spec.color[1], spec.color[2], spec.color[3], 1)
		b.label:SetText(spec.label)
		b:Show()
	end
	Place(f.footer, f, L.footer)
	Media.SetInfoFont(f.footer, P.footer, '')
	f.footer:SetTextColor(Setup.MUTED[1], Setup.MUTED[2], Setup.MUTED[3], 1)
	f.footer:SetText(L.footer.text)
	Place(f.close, f, L.close)
	Media.SetInfoFont(f.close.label, 14, 'OUTLINE')
	f.close.label:SetTextColor(Setup.MUTED[1], Setup.MUTED[2], Setup.MUTED[3], 1)
	f.close.label:SetText('x')
	f:Show()
	Setup.shown = kind
	return true
end

function Setup.Hide()
	if Setup.frame then Setup.frame:Hide() end
	Setup.shown = nil
end

-- a button of the question
function Setup.Press(action)
	if action == 'RELOAD' then
		Setup.Hide()
		if _G.ReloadUI then _G.ReloadUI() end
		return true
	elseif action == 'CLOSE' then
		local kind = Setup.shown
		Setup.Hide()
		if kind == 'SETUP' then
			B.Print('BANZAI is applied: type /reload when you are ready, so EllesmereUI builds its frames from the BANZAI profile.')
		elseif kind == 'CHOICE' then
			B.Print('nothing is changed: both UIs stay enabled for this character, and the question comes back at the next login. /banzaie switch asks now.')
		end
		return true
	end
	return Setup.Choose(action)
end

-- /banzaie autoapply on | off
function Setup.AutoCommand(rest)
	local arg = string.lower(string.match(rest or '', '^%s*(%S*)') or '')
	if arg == 'on' or arg == 'off' then B.DB().autoApply = (arg == 'on') end
	B.Print('Automatic setup: ' .. (Setup.Auto() and 'ON - BANZAI applies itself at login on every character that has it enabled (a new install once, with one reload; afterwards with no question)' or 'OFF - Apply BANZAI by hand (/banzai apply), as in 1.1.1')
		.. '. /banzaie autoapply on | off')
end

-- the status lines (Commands.StatusLines)
function Setup.Lines()
	local who = Setup.Character() or 'this character'
	local lines = { 'Automatic setup: ' .. (Setup.Auto() and 'ON' or 'OFF (/banzaie autoapply on)') }
	if Setup.SaybrrHere() then
		lines[#lines + 1] = '  ' .. who .. ': BANZAI UI and Saybrr UI are both enabled - /banzaie switch chooses one'
	else
		lines[#lines + 1] = '  ' .. who .. ' plays BANZAI UI' .. (Setup.Installed(Setup.SAYBRR_MAIN) and ' (Saybrr UI is installed: /banzaie switch moves this character to it)' or '')
	end
	local early = Setup.early
	if early and early.from then
		lines[#lines + 1] = '  at this login: "' .. tostring(early.from) .. '" -> "' .. tostring(early.to) .. '" ' .. (early.ok and 'before EllesmereUI built its frames' or ('refused: ' .. tostring(early.err)))
	end
	return lines
end
