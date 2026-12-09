--[[
	BANZAI UI - EllesmereUI edition - Target.lua

	1.1.0-dev11 TARGET VISIBILITY (Darren, 2026-12-06, arena and a battleground on Darrenspala: "I need something
	that shows the other enemies in the arena, but my target plates should be sticking out like a sore thumb").

	1.1.0-dev13 (Darren, 2026-12-06 21:09, an arena skirmish on Darrendemon with dev12: "I still can't tell whos the
	target"). What the live client showed (job BZB-20261207-031200-T9QP): the enemies' nameplates in that arena were
	the GAME's own (a portrait with the level, the spec, a power bar, the range, "FEAR IMMUNE 5s", "Def 20%") -
	EllesmereUI Nameplates had not taken them over (it hides the game's frame on every plate it takes:
	EUI_Nameplates_Plate.lua HideBlizzardFrame). dev11 looked the target's plate up ONLY through EllesmereUI's plates
	(Ellesmere.lua E.Nameplate) and so had nothing to stand on; EllesmereUI's own 150 % / 55 % / height act on its
	own plates only. The active EllesmereUI profile WAS BANZAI's, with those values in it. Since dev13 BANZAI's marker
	stands on EllesmereUI's plate where there is one, else on the game's own nameplate, and needs none of EllesmereUI's
	settings; /banzaie target test says where it stands.

	Who draws what on this setup:
	  nameplates          EllesmereUI Nameplates where it has taken a plate over; else the game's own
	  arena enemy frames  the game's own (CompactArenaFrame, its member frames) - EllesmereUI has none
	                      (Presentation.PROVIDERS.arena)

	Two halves:
	  EllesmereUI's own settings (Mapping.Nameplates, written into BANZAI's profile): the target's plate at 150 %,
	  every other plate at 55 % while there is a target (the focus kept whole), a thicker health bar, enemy
	  players in their class colour. EllesmereUI applies them to ITS OWN plates, in and out of combat.

	  BANZAI's own frames (this file): around the target's plate a thick bright ring with a dark outline on both
	  sides and a soft pulsing glow outside it, its top above the plate's name; a big arrow above that; a thinner
	  ring in another colour and a small diamond on the focus; the same ring around the targeted arena enemy frame
	  and the focus' marker on the focus' frame. They stand while BANZAI is applied, whichever EllesmereUI profile is
	  active (Presentation: surface.away).

	Taint and combat. Nothing of the game or of EllesmereUI is hooked, moved, sized, shown, hidden, faded or written.
	Every frame here is BANZAI's own, never protected, with the mouse off. On a nameplate it is a child of
	EllesmereUI's plate or of the game's nameplate (as EllesmereUI's own plate is), laid around it as a whole
	(SetAllPoints) - nothing of the plate is read but its frame level. Every texture of it is held by two opposite
	corners, never one point and a size: inside the game's 12.1 restricted nameplate subtree such a region is drawn
	displaced (EllesmereUINameplatesFriendly.lua). The game's arena member frames ARE protected, so BANZAI's frame is
	given to one only out of combat (owed until combat ends) and in combat only BANZAI's own frame is shown, hidden
	or faded. Events: PLAYER_TARGET_CHANGED, PLAYER_FOCUS_CHANGED, NAME_PLATE_UNIT_ADDED / REMOVED,
	ARENA_OPPONENT_UPDATE, ARENA_PREP_OPPONENT_SPECIALIZATIONS - one look a frame later, however many arrive. No
	script runs per frame: the pulse and the arrow's bob are the client's own animations.

	What BANZAI does not do: fade the other plates where the game draws its own (that is writing to the game's
	frames). EllesmereUI's own opacity does it on EllesmereUI's plates.

	What the game hides. In an arena or a battleground an enemy's class is hidden from an addon, so the ring has a
	colour of its own (intent.targetGlow), never the class'. Whether an arena unit IS the target may be told as a
	hidden boolean: it is then handed to the frame as it is (SetAlphaFromBoolean), never read.

	1.1.0-dev14 (Darren, 2026-12-07 12:13 on Darrenshuntr with dev13: "I like it. I just want it a LITTLE bit more
	subtle"; the arrow a "blocky 16 bit upside down triangle"). The ring 4 pixels (was 6) with a 1-pixel dark line on
	both sides (was 2), the glow 5 pixels (was 8), a softer pulse; the arrow a texture of BANZAI's own - a sleek chevron
	by default, a notched arrowhead, or dev13's block arrow (intent.targetArrowStyle) - 128 x 64 texels drawn at 64 x 32
	screen pixels (never magnified), tinted in the ring's colour with its thin dark outline, bobbing 3 pixels, slower.
	And the case of the first dev13 test: with the game's enemy nameplates switched off (Ctrl-V) there is no plate to
	stand on - said once a session when an enemy is targeted, in /banzaie target test and /banzaie apply; Apply BANZAI
	turns them on out of combat (intent.enemyPlates, on by default). No CVar is ever changed in combat.
]]
local _, ns = ...
local B, E, Theme, Presentation = ns.B, ns.Ellesmere, ns.Theme, ns.Presentation

local Target = {}
ns.Target = Target

-- screen pixels. gap: between the frame and the ring; px: the ring; outline: the dark line on both sides of it;
-- glow: a soft band of the ring's colour outside the outline (halo: its opacity), pulsing
-- (1.1.0-dev14: px 6 -> 4, outline 2 -> 1, glow 8 -> 5 - about 40 % less in all)
Target.LOOK = {
	target = { px = 4, gap = 3, outline = 1, glow = 5, halo = 0.45, pulse = true, marker = 'ARROW' },
	focus = { px = 2, gap = 0, outline = 1, glow = 0, halo = 0, pulse = false, marker = 'DIAMOND' },
}
-- on EllesmereUI's plate the ring stands around the health bar, its top this far above it: the plate's name inside
Target.HEAD = 18
-- the markers above a plate: rows of `row` pixels, each `step` pixels wider than the one before; lift: above the ring
-- (dev13's block arrow, CLASSIC: 64 x 32 screen pixels, its tip down at the plate; the focus' diamond)
Target.MARKERS = { ARROW = { rows = 8, step = 8, row = 4, lift = 6 }, DIAMOND = { rows = 5, step = 4, row = 2, lift = 4 } }
-- 1.1.0-dev14 the target's arrow as a texture (media/BanzaiTarget, tools/ellesmere-target-arrows.js): w x h screen
-- pixels from a file of texels x its half (never magnified); its own soft glow is in the file, so it lifts less
Target.ARROWS = {
	CHEVRON = { file = 'BanzaiTarget\\Chevron', w = 64, h = 32, texels = 128, lift = 1 },
	ARROWHEAD = { file = 'BanzaiTarget\\Arrowhead', w = 64, h = 32, texels = 128, lift = 1 },
	CLASSIC = { rows = 'ARROW' },
}
Target.PULSE = { low = 0.55, seconds = 0.45 }
Target.BOB = { pixels = 3, seconds = 0.7 }
Target.ARENA_MAX = 5
Target.DARK = { 0, 0, 0 }
Target.looks = 0

---------------------------------------------------------------------------
-- what is shown (plain functions: tests/ellesmere/test_dev11.lua, test_dev13.lua)
---------------------------------------------------------------------------
-- one unit, one role: the target's highlight wins where the target is the focus too
function Target.Role(isTarget, isFocus)
	if isTarget == true then return 'target' end
	if isFocus == true then return 'focus' end
	return nil
end

-- the colour of a role: the chosen glow for the target; the focus' own, another one where the two would be alike
function Target.Color(role, intent)
	local key = (intent and Theme.TARGET_GLOWS[intent.targetGlow]) and intent.targetGlow or Theme.TARGET_GLOW_DEFAULT
	if role == 'focus' then
		return Theme.FOCUS_COLORS.clashes[key] and Theme.FOCUS_COLORS.other or Theme.FOCUS_COLORS.usual
	end
	return Theme.TARGET_GLOWS[key].color
end

-- has a role a marker above the plate? The focus' diamond always; the target's arrow by its switch
function Target.HasMarker(role, intent)
	if role == 'focus' then return true end
	return role == 'target' and intent ~= nil and intent.targetArrow == true
end

-- 1.1.0-dev14 the target arrow's look: the chosen one, else the default (the chevron)
function Target.ArrowStyle(intent)
	local style = intent and intent.targetArrowStyle
	if Target.ARROWS[style] then return style end
	return Theme.TARGET_ARROW_DEFAULT
end

-- the widths of a marker's rows from the bottom up, in steps: an arrow pointing down (1, 2, 3 ...), a diamond
-- (1, 2, 3, 2, 1)
function Target.MarkerRows(kind)
	local M = Target.MARKERS[kind]
	local rows = {}
	if not M then return rows end
	for i = 1, M.rows do
		if kind == 'DIAMOND' then
			local half = (M.rows + 1) / 2
			rows[i] = math.floor(half - math.abs(i - half) + 0.5)
		else
			rows[i] = i
		end
	end
	return rows
end

-- the highlight runs while BANZAI's layer is on, or BANZAI is applied and another EllesmereUI profile is active
function Target.On()
	return (Presentation.enabled or Presentation.away) and ns.Intent.Get().targetFocus == true
end

---------------------------------------------------------------------------
-- what the client says
---------------------------------------------------------------------------
-- is `unit` the same as `other`? true / false, or the client's hidden answer exactly as it came (never read)
local function Same(unit, other)
	if not UnitIsUnit then return false end
	local ok, same = pcall(UnitIsUnit, unit, other)
	if not ok then return false end
	if Theme.IsSecret(same) then return same end
	return same and true or false
end
Target.Same = Same

local function Exists(unit)
	if not UnitExists then return true end
	local ok, exists = pcall(UnitExists, unit)
	if not ok or Theme.IsSecret(exists) then return true end -- not said plainly: looked up all the same
	return exists and true or false
end

-- an enemy? What the client does not say plainly counts as one: being seen is the point
local function Hostile(unit)
	if not UnitCanAttack then return true end
	local ok, can = pcall(UnitCanAttack, 'player', unit)
	if not ok or Theme.IsSecret(can) then return true end
	return can and true or false
end

-- 1.1.0-dev14 THE GAME'S ENEMY NAMEPLATES. The client's own setting 'nameplateShowEnemies' (its "Show Enemy
-- Nameplates" key, Ctrl-V; EllesmereUI Nameplates' "Hide Enemy Nameplates Out of Combat" drives the same one): off,
-- the game makes no enemy nameplate and BANZAI's marker has nothing to stand on (the first dev13 test on Darrenshuntr,
-- 2026-12-07 12:05). true / false, or nil where the client does not say plainly.
Target.CVAR = 'nameplateShowEnemies'
local function CVarApi(name)
	local api = _G.C_CVar
	if type(api) == 'table' and type(api[name]) == 'function' then return api[name] end
	if type(_G[name]) == 'function' then return _G[name] end
	return nil
end
function Target.EnemyPlates()
	local get = CVarApi('GetCVar')
	if not get then return nil end
	local ok, value = pcall(get, Target.CVAR)
	if not ok or value == nil or Theme.IsSecret(value) then return nil end
	return value ~= '0' and value ~= 0 and value ~= false
end

-- one line a session, when an enemy is targeted while the marker is on and the enemy nameplates are off
Target.PLATES_OFF = 'Enemy nameplates are off (Ctrl-V) - BANZAI\'s target marker needs them'
function Target.CheckPlates()
	if Target.platesWarned or not Target.On() then return false end
	if not (UnitExists and Exists('target') and Hostile('target')) then return false end
	if Target.EnemyPlates() ~= false then return false end
	Target.platesWarned = true
	B.Print(Target.PLATES_OFF)
	return true
end

-- Apply BANZAI: the enemy nameplates on (intent.enemyPlates), out of combat only - never a CVar in combat. Returns what
-- was found or done: ON (they were on), TURNED_ON, COMBAT (off; nothing changed in combat), KEPT (off; the setting is
-- off), REFUSED (the client did not take it), UNKNOWN (the client does not say)
function Target.EnsureEnemyPlates(intent)
	intent = intent or ns.Intent.Get()
	local on = Target.EnemyPlates()
	if on == nil then return 'UNKNOWN' end
	if on then return 'ON' end
	if not intent.enemyPlates then return 'KEPT' end
	if B.InCombat() then return 'COMBAT' end
	local set = CVarApi('SetCVar')
	if not set then return 'UNKNOWN' end
	local ok = pcall(set, Target.CVAR, '1')
	if ok and Target.EnemyPlates() == true then return 'TURNED_ON' end
	return 'REFUSED'
end
Target.PLATE_STATES = {
	ON = 'Enemy nameplates: on',
	TURNED_ON = 'Enemy nameplates were off: turned on, out of combat (APPEARANCE > TARGET VISIBILITY > Turn enemy nameplates on with Apply BANZAI; Ctrl-V switches them)',
	COMBAT = Target.PLATES_OFF .. ' - not changed in combat: /banzai apply again when combat ends',
	KEPT = Target.PLATES_OFF .. ' - left off: "Turn enemy nameplates on with Apply BANZAI" is off',
	REFUSED = Target.PLATES_OFF .. ' - the client did not take BANZAI\'s change',
	UNKNOWN = 'Enemy nameplates: the client does not say whether they are on',
}
-- what /banzaie target test says of them
function Target.PlatesLine()
	local on = Target.EnemyPlates()
	if on == nil then return Target.PLATE_STATES.UNKNOWN end
	if on then return Target.PLATE_STATES.ON end
	return Target.PLATES_OFF .. ' (/banzai apply turns them on out of combat)'
end

-- 1.1.0-dev13 where a unit's marker stands, or nil and why. A spot:
--   kind    'ellesmere' (EllesmereUI's plate: around its health bar, the name inside the ring's top) or 'game' (the
--           game's own nameplate, as a whole)
--   parent  the frame BANZAI's is a child of; around: what it is laid around; base: the game's nameplate; head: the
--           room above `around` for the plate's name (screen pixels)
function Target.Spot(unit)
	if not Exists(unit) then return nil, 'no ' .. unit end
	local base, why = E.GameNameplate(unit)
	if not base then return nil, why end
	if not Hostile(unit) then return nil, 'not an enemy' end
	local plate, health = E.EllesmerePlateOn(base)
	if plate and health then
		return { kind = 'ellesmere', parent = plate, around = health, base = base, head = Target.HEAD }
	end
	return { kind = 'game', parent = base, around = base, base = base, head = 0 }
end

-- the game's own arena enemy frame of an index (nil: none yet, or one the client forbids)
function Target.ArenaFrame(index)
	local host = _G.CompactArenaFrame
	local members = type(host) == 'table' and host.memberUnitFrames or nil
	local frame = type(members) == 'table' and members[index] or _G['CompactArenaFrameMember' .. index]
	if type(frame) ~= 'table' or type(frame.GetObjectType) ~= 'function' then return nil end
	if frame.IsForbidden and frame:IsForbidden() then return nil end
	return frame
end

---------------------------------------------------------------------------
-- a ring: BANZAI's own frame around something
---------------------------------------------------------------------------
local function Bar(parent, layer)
	local t = parent:CreateTexture(nil, layer)
	t:SetTexture(Theme.WHITE)
	return t
end

-- a looping animation of the client's own on a frame: an Alpha pulse or a Translation bob (nil: not offered)
local function Animate(frame, kind, setup)
	if not frame.CreateAnimationGroup then return nil end
	local okG, group = pcall(frame.CreateAnimationGroup, frame)
	if not (okG and type(group) == 'table' and group.CreateAnimation) then return nil end
	local okA, anim = pcall(group.CreateAnimation, group, kind)
	if not (okA and type(anim) == 'table') or not setup(anim) then return nil end
	if anim.SetSmoothing then anim:SetSmoothing('IN_OUT') end
	if group.SetLooping then group:SetLooping('BOUNCE') end
	return group
end

local function NewRing(parent, name)
	local f = CreateFrame('Frame', name, parent)
	f:EnableMouse(false)
	f.banzaiDecoration = true
	-- the soft glow on a frame of its own: the pulse is on it, the ring itself stays fully bright
	f.glow = CreateFrame('Frame', nil, f)
	f.glow:SetAllPoints(f)
	f.glow:EnableMouse(false)
	-- the marker on a frame of its own: it bobs towards the plate
	f.mark = CreateFrame('Frame', nil, f)
	f.mark:SetAllPoints(f)
	f.mark:EnableMouse(false)
	f.edges, f.outline, f.halo, f.rows, f.rowsBack = {}, {}, {}, {}, {}
	for i = 1, 4 do
		f.outline[i] = Bar(f, 'BACKGROUND')
		f.edges[i] = Bar(f, 'ARTWORK')
		f.halo[i] = Bar(f.glow, 'BACKGROUND')
	end
	f.pulse = Animate(f.glow, 'Alpha', function(anim)
		if not (anim.SetFromAlpha and anim.SetToAlpha) then return false end
		anim:SetFromAlpha(1)
		anim:SetToAlpha(Target.PULSE.low)
		anim:SetDuration(Target.PULSE.seconds)
		return true
	end)
	f.bob = Animate(f.mark, 'Translation', function(anim)
		if not anim.SetOffset then return false end
		anim:SetOffset(0, -Target.BOB.pixels)
		anim:SetDuration(Target.BOB.seconds)
		return true
	end)
	f:Hide()
	return f
end

local function Pulse(f, on)
	on = on and true or false
	if f.pulsing == on then return end
	f.pulsing = on
	for _, group in ipairs({ f.pulse or false, f.bob or false }) do
		if group then
			if on then
				if group.Play then group:Play() end
			elseif group.Stop then
				group:Stop()
			end
		end
	end
	if not on then f.glow:SetAlpha(1) end
end

local function Tint(t, c, a) t:SetVertexColor(c[1], c[2], c[3], a or 1) end

-- a texture held by two opposite corners on points of `f` (never one point and a size - see the header)
local function Corners(t, f, from, x1, y1, to, x2, y2)
	t:ClearAllPoints()
	t:SetPoint('TOPLEFT', f, from, x1, y1)
	t:SetPoint('BOTTOMRIGHT', f, to, x2, y2)
end

-- four bars all around `f` from `inner` to `outer` outside its edges; the top ones `head` higher
local function Band(bars, f, inner, outer, head)
	Corners(bars[1], f, 'TOPLEFT', -outer, head + outer, 'TOPRIGHT', outer, head + inner)
	Corners(bars[2], f, 'BOTTOMLEFT', -outer, -inner, 'BOTTOMRIGHT', outer, -outer)
	Corners(bars[3], f, 'TOPLEFT', -outer, head + inner, 'BOTTOMLEFT', -inner, -inner)
	Corners(bars[4], f, 'TOPRIGHT', inner, head + inner, 'BOTTOMRIGHT', outer, -inner)
end
Target.Band = Band

-- UI units per screen pixel where the ring stands (1 where the client does not say it plainly)
function Target.Unit(f)
	local ok, scale = pcall(Theme.PixelScale, f)
	if not ok or type(scale) ~= 'number' or Theme.IsSecret(scale) or scale <= 0 then return 1 end
	return 1 / scale
end

-- the ring's parts for a role, in whole screen pixels of where it stands now. head: room above for the name
function Target.Dress(f, role, intent, withMarker, head)
	local L = Target.LOOK[role]
	local color = Target.Color(role, intent)
	local unit = Target.Unit(f)
	local g, t, o, glow = L.gap * unit, L.px * unit, L.outline * unit, (L.glow or 0) * unit
	local h = (head or 0) * unit
	f.role, f.color, f.px, f.head = role, color, L.px, head or 0
	Band(f.edges, f, g, g + t, h)
	-- the dark line: a wider band behind the bright one
	Band(f.outline, f, g - o, g + t + o, h)
	for i = 1, 4 do
		Tint(f.edges[i], color)
		Tint(f.outline[i], Target.DARK)
	end
	-- the glow: the colour again, fainter, outside the dark line (the pulsing frame)
	if glow > 0 then
		Band(f.halo, f, g + t + o, g + t + o + glow, h)
		for i = 1, 4 do
			Tint(f.halo[i], color, L.halo)
			f.halo[i]:Show()
		end
	else
		for i = 1, 4 do f.halo[i]:Hide() end
	end
	-- the marker above. 1.1.0-dev14 the target's arrow: a texture of BANZAI's own in the ring's colour (its outline
	-- stays dark), held by two corners at its own size's half - or, for the block arrow and the focus' diamond (or a
	-- file the client refuses), rows of BANZAI's own with a dark row behind each
	local kind = (withMarker and Target.HasMarker(role, intent)) and L.marker or nil
	local style = (kind == 'ARROW') and Target.ArrowStyle(intent) or nil
	local A = style and Target.ARROWS[style] or nil
	local drawn = false
	if A and A.file then
		if not f.arrow then f.arrow = f.mark:CreateTexture(nil, 'ARTWORK') end
		drawn = f.arrow:SetTexture(Theme.MEDIA .. A.file, 'CLAMP', 'CLAMP', 'TRILINEAR') ~= false
		if drawn then
			local half, bottom = A.w * unit / 2, h + g + t + o + glow + A.lift * unit
			Corners(f.arrow, f, 'TOP', -half, bottom + A.h * unit, 'TOP', half, bottom)
			Tint(f.arrow, color)
			f.arrow:Show()
		else
			style = 'CLASSIC'
		end
	end
	if f.arrow and not drawn then f.arrow:Hide() end
	local M = (kind and not drawn) and Target.MARKERS[kind] or nil
	local rows = M and Target.MarkerRows(kind) or {}
	local base = M and (h + g + t + o + glow + M.lift * unit) or 0
	for i = 1, math.max(#rows, #f.rows) do
		local steps = rows[i]
		if steps then
			if not f.rows[i] then
				f.rowsBack[i] = Bar(f.mark, 'BACKGROUND')
				f.rows[i] = Bar(f.mark, 'ARTWORK')
			end
			local row, back = f.rows[i], f.rowsBack[i]
			local half, tall = steps * M.step * unit / 2, M.row * unit
			local bottom = base + (i - 1) * tall
			Corners(row, f, 'TOP', -half, bottom + tall, 'TOP', half, bottom)
			Corners(back, f, 'TOP', -(half + o), bottom + tall + o, 'TOP', half + o, bottom - o)
			Tint(row, color)
			Tint(back, Target.DARK)
			row:Show()
			back:Show()
		else
			f.rows[i]:Hide()
			f.rowsBack[i]:Hide()
		end
	end
	f.marker, f.arrowStyle = kind, style
	return f
end

local function PutAway(f)
	if not f then return end
	Pulse(f, false)
	f:Hide()
	f.on, f.base, f.kind, f.role, f.marker, f.state = nil, nil, nil, nil, nil, nil
end

---------------------------------------------------------------------------
-- nameplates
---------------------------------------------------------------------------
-- a frame level read plainly, or 1
local function Level(frame)
	local ok, level = pcall(frame.GetFrameLevel, frame)
	if not ok or type(level) ~= 'number' or Theme.IsSecret(level) then return 1 end
	return level
end

local function Attach(f, role, spot, intent, why)
	if not spot then
		PutAway(f)
		f.why = why
		return false
	end
	if f.on ~= spot.around or f.base ~= spot.base then
		if not pcall(f.SetParent, f, spot.parent) then
			PutAway(f)
			f.why = 'the client refused BANZAI\'s frame on that nameplate'
			return false
		end
		f:ClearAllPoints()
		f:SetAllPoints(spot.around)
		f:SetFrameLevel(Level(spot.around) + 3)
		f.on, f.base, f.kind = spot.around, spot.base, spot.kind
	end
	f.why = nil
	Target.Dress(f, role, intent, true, spot.head)
	f:SetAlpha(1)
	f:Show()
	Pulse(f, Target.LOOK[role].pulse)
	f.state = true
	return true
end

-- the target's and the focus' ring, each on its plate or put away. Returns target shown, focus shown.
function Target.UpdatePlates()
	local rings = Target.plates
	if not rings then return false, false end
	local intent = ns.Intent.Get()
	local targetSpot, focusSpot, targetWhy, focusWhy = nil, nil, 'the highlight is off', 'the highlight is off'
	if Target.On() then
		targetSpot, targetWhy = Target.Spot('target')
		focusSpot, focusWhy = Target.Spot('focus')
	end
	-- the target is the focus too: one plate, the target's highlight (Target.Role)
	if focusSpot ~= nil and targetSpot ~= nil and Target.Role(focusSpot.base == targetSpot.base, true) == 'target' then
		focusSpot, focusWhy = nil, 'the focus is the target'
	end
	return Attach(rings.target, 'target', targetSpot, intent, targetWhy), Attach(rings.focus, 'focus', focusSpot, intent, focusWhy)
end

---------------------------------------------------------------------------
-- arena enemy frames
---------------------------------------------------------------------------
Target.arena = {}

-- one ring of an arena frame: shown for true, put away for false, and for the client's hidden answer shown and
-- faded by the client itself
local function Mark(f, answer, role, intent)
	if Theme.IsSecret(answer) then
		if not f.SetAlphaFromBoolean then
			PutAway(f)
			return false
		end
		Target.Dress(f, role, intent, false)
		f:Show()
		f:SetAlphaFromBoolean(answer, 1, 0)
		Pulse(f, Target.LOOK[role].pulse)
		f.state = 'hidden'
		return true
	end
	if answer ~= true then
		Pulse(f, false)
		f:Hide()
		f.state, f.role = nil, nil
		return false
	end
	Target.Dress(f, role, intent, false)
	f:SetAlpha(1)
	f:Show()
	Pulse(f, Target.LOOK[role].pulse)
	f.state = true
	return true
end

-- BANZAI's two rings on one arena frame. The frame is the game's and protected: given only out of combat.
local function Stand(index, frame)
	local holder = Target.arena[index]
	if holder and holder.on == frame then return holder end
	if B.InCombat() then return nil end
	if not holder then
		-- (unnamed: BANZAI has no arena frame of its own - these are two rings around the game's)
		holder = { target = NewRing(frame), focus = NewRing(frame) }
		Target.arena[index] = holder
	end
	for _, role in ipairs({ 'target', 'focus' }) do
		local f = holder[role]
		f:SetParent(frame)
		f:ClearAllPoints()
		f:SetAllPoints(frame)
		f:SetFrameLevel(((frame.GetFrameLevel and frame:GetFrameLevel()) or 1) + 5)
	end
	holder.on = frame
	return holder
end

-- every arena enemy frame: the ring on the target's, the focus' marker on the focus'. Returns how many of each show.
function Target.UpdateArena()
	local intent = ns.Intent.Get()
	local on = Target.On() and intent.arenaHighlight
	local targets, focuses, owed = 0, 0, false
	for index = 1, Target.ARENA_MAX do
		local frame = on and Target.ArenaFrame(index) or nil
		local holder = Target.arena[index]
		if frame then
			-- (in combat a frame BANZAI does not stand on yet is owed; what stood on the one before is put away below)
			local stood = Stand(index, frame)
			if stood then holder = stood else owed = true end
		end
		if holder then
			local unit = 'arena' .. index
			local here = frame ~= nil and holder.on == frame
			-- (the answer may be hidden: it is handed on as it came, never tested here)
			local isTarget, isFocus = false, false
			if here then isTarget, isFocus = Same(unit, 'target'), Same(unit, 'focus') end
			if Mark(holder.target, isTarget, 'target', intent) then targets = targets + 1 end
			if Mark(holder.focus, isFocus, 'focus', intent) then focuses = focuses + 1 end
		end
	end
	Target.arenaOwed = owed
	if owed then B.AfterCombat('target:arena', Target.UpdateArena) end
	return targets, focuses
end

---------------------------------------------------------------------------
-- the look, and when it happens
---------------------------------------------------------------------------
function Target.Update()
	Target.looks = Target.looks + 1
	local target, focus = Target.UpdatePlates()
	-- (1.1.0-dev14 an enemy targeted with the enemy nameplates off: said once a session)
	if not target then Target.CheckPlates() end
	local arenaTargets, arenaFocuses = Target.UpdateArena()
	return target, focus, arenaTargets, arenaFocuses
end

-- a plate that comes or goes matters only when it can be the target's or the focus' (a crowd: Branding.lua,
-- 1.1.0-dev7) - or, going, when it is the nameplate a ring stands on (1.1.0-dev13: its token may no longer say
-- whose it was, and a plate EllesmereUI lets go of is used again for another unit); a target, a focus or an arena
-- event always does
Target.PLATE_EVENTS = { NAME_PLATE_UNIT_ADDED = true, NAME_PLATE_UNIT_REMOVED = true }
function Target.EventMatters(event, unit)
	if not Target.PLATE_EVENTS[event] then return true end
	local rings = Target.plates
	local standing = rings ~= nil and (rings.target.on ~= nil or rings.focus.on ~= nil)
	if event == 'NAME_PLATE_UNIT_REMOVED' and standing and type(unit) == 'string' and not Theme.IsSecret(unit) then
		local base = E.GameNameplate(unit)
		if base ~= nil and (base == rings.target.base or base == rings.focus.base) then return true end
	end
	if not standing and UnitExists then
		local okT, target = pcall(UnitExists, 'target')
		local okF, focus = pcall(UnitExists, 'focus')
		if okT and okF and not Theme.IsSecret(target) and not Theme.IsSecret(focus) and not target and not focus then return false end
	end
	if type(unit) == 'string' and not Theme.IsSecret(unit) and UnitIsUnit then
		if Same(unit, 'target') == false and Same(unit, 'focus') == false then return false end
	end
	return true
end

Target.EVENTS = { 'PLAYER_TARGET_CHANGED', 'PLAYER_FOCUS_CHANGED', 'NAME_PLATE_UNIT_ADDED', 'NAME_PLATE_UNIT_REMOVED', 'ARENA_OPPONENT_UPDATE',
	'ARENA_PREP_OPPONENT_SPECIALIZATIONS' }

-- one look a frame later, however many events arrive (EllesmereUI gives a plate its unit in its own handler of
-- the same event)
function Target.Schedule()
	if Target.scheduled then return false end
	if not (C_Timer and C_Timer.After) then
		Target.Update()
		return true
	end
	Target.scheduled = true
	C_Timer.After(0, function()
		Target.scheduled = false
		Target.Update()
	end)
	return true
end

---------------------------------------------------------------------------
-- 1.1.0-dev13 /banzaie target test: where the marker stands, in words - one live look proves it
---------------------------------------------------------------------------
-- a number the client may hide: its text, never compared
local function Said(value, format)
	if Theme.IsSecret(value) then return 'hidden by the client' end
	if type(value) ~= 'number' then return tostring(value) end
	return string.format(format or '%.0f', value)
end
local function Read(f, method)
	if not (f and f[method]) then return nil end
	local ok, value = pcall(f[method], f)
	return ok and value or nil
end
Target.WHY = {
	unavailable = 'the client offers no nameplates to addons here', refused = 'the client refused to say',
	none = 'no nameplate on the screen for it (out of range, behind you, or nameplates switched off)',
	forbidden = 'the client keeps that nameplate from addons here',
}
function Target.TestLines()
	Target.Update() -- a fresh look, as an event would ask for
	local lines = {}
	local status = ns.Apply.Status()
	local active, own = status.active, status.profile
	local profileLine = 'EllesmereUI profile: "' .. tostring(active or '-') .. '" is active'
	if not own then
		profileLine = profileLine .. ' (BANZAI is not applied)'
	elseif active == own then
		profileLine = profileLine .. ' - BANZAI\'s own profile'
	else
		profileLine = profileLine .. ' - NOT BANZAI\'s "' .. tostring(own) .. '": EllesmereUI\'s own target size and fading are that profile\'s; BANZAI\'s marker does not depend on them'
	end
	lines[#lines + 1] = profileLine
	local facts = E.NameplateFacts()
	if facts.loaded then
		lines[#lines + 1] = 'EllesmereUI Nameplates: ' .. facts.plates .. ' enemy plate(s) of its own now; its target scale '
			.. (facts.targetScale and (Said(facts.targetScale) .. ' %') or '?') .. ', other plates '
			.. (facts.nonTargetAlpha and (Said(facts.nonTargetAlpha * 100) .. ' %') or '?') .. ' while there is a target (on its own plates only)'
	else
		lines[#lines + 1] = 'EllesmereUI Nameplates: not loaded - the game draws every nameplate'
	end
	local hasTarget = Exists('target')
	local base, why = E.GameNameplate('target')
	local plate = base and E.EllesmerePlateOn(base) or nil
	-- (1.1.0-dev14 the game's enemy nameplates: off, there is no plate for the marker)
	lines[#lines + 1] = Target.PlatesLine()
	local off = Target.EnemyPlates() == false
	lines[#lines + 1] = 'Target: ' .. (hasTarget and (Hostile('target') and 'an enemy' or 'not an enemy (no marker)') or 'none')
		.. '; its nameplate: ' .. (base and 'there' or ((why == 'none' and off) and 'none - the enemy nameplates are off (Ctrl-V)' or (Target.WHY[why] or tostring(why))))
		.. (base and ('; drawn by ' .. (plate and 'EllesmereUI (its plate on the game\'s)' or 'the game itself (EllesmereUI has not taken it over)')) or '')
	local f = Target.plates and Target.plates.target
	if not f then
		lines[#lines + 1] = 'Marker: not built - ' .. (Target.On() and 'BANZAI\'s layer has not run yet' or 'the highlight is off or BANZAI is not applied')
	else
		local where = (f.kind == 'ellesmere' and 'on EllesmereUI\'s plate, around its health bar and the name')
			or (f.kind == 'game' and 'on the game\'s own nameplate, around it as a whole')
			or ('on no plate: ' .. tostring(f.why or 'no enemy target with a nameplate'))
		lines[#lines + 1] = 'Marker: ' .. where
		local w, h = Read(f, 'GetWidth'), Read(f, 'GetHeight')
		lines[#lines + 1] = 'Marker shown ' .. tostring(f:IsShown() and true or false) .. ', visible ' .. tostring(Read(f, 'IsVisible') and true or false)
			.. ', size ' .. Said(w) .. ' x ' .. Said(h) .. ' (the plate\'s; ring ' .. tostring(f.px or Target.LOOK.target.px) .. ' px, glow ' .. tostring(Target.LOOK.target.glow) .. ' px)'
			.. ', alpha ' .. Said(Read(f, 'GetAlpha'), '%.2f') .. ', level ' .. Said(Read(f, 'GetFrameLevel'))
			.. ', arrow ' .. (f.marker and ('on (' .. string.lower(tostring(f.arrowStyle or 'classic')) .. ')') or 'off') .. ', pulsing ' .. tostring(f.pulsing == true)
	end
	local marked = 0
	for _, holder in pairs(Target.arena) do
		if holder.target.state then marked = marked + 1 end
	end
	lines[#lines + 1] = 'Arena enemy frames: ' .. marked .. ' marked as the target' .. (Target.arenaOwed and ' (one is owed until combat ends)' or '')
	return lines
end

local surface = { id = 'targetFocus', label = 'Target and focus highlight (nameplates, arena enemy frames)', flag = 'targetFocus', away = true }
function surface.Build(ctx)
	Target.plates = { target = NewRing(ctx.root), focus = NewRing(ctx.root) } -- (unnamed: no new global)
	local events = CreateFrame('Frame')
	for _, event in ipairs(Target.EVENTS) do pcall(events.RegisterEvent, events, event) end
	events:SetScript('OnEvent', function(_, event, unit)
		if not (Presentation.enabled or Presentation.away) then return end
		if not Target.EventMatters(event, unit) then return end
		Target.Schedule()
	end)
	Target.events = events
end
function surface.Layout(ctx)
	local target, focus, arenaTargets, arenaFocuses = Target.Update()
	if not _G.C_NamePlate then
		return 'WAITING', 'the client offers no nameplates (arena frames: ' .. tostring(arenaTargets) .. ' target, ' .. tostring(arenaFocuses) .. ' focus)'
	end
	local kind = target and Target.plates.target.kind or nil
	local where = (kind == 'ellesmere' and 'target ring on EllesmereUI\'s plate') or (kind == 'game' and 'target ring on the game\'s nameplate') or 'no enemy target with a nameplate'
	return 'SHOWN', where .. (focus and ', focus ring on its nameplate' or '')
		.. ((ctx.intent.arenaHighlight and (arenaTargets + arenaFocuses) > 0) and ', arena frames marked' or '')
		.. (Presentation.away and ' (another EllesmereUI profile is active: only this highlight runs)' or '')
end
function surface.Hide()
	if Target.plates then
		PutAway(Target.plates.target)
		PutAway(Target.plates.focus)
	end
	for _, holder in pairs(Target.arena) do
		PutAway(holder.target)
		PutAway(holder.focus)
	end
end
Target.surface = surface
Presentation.Register(surface)
