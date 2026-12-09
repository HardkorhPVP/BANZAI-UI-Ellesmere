--[[
	BANZAI UI - EllesmereUI edition - Shotokan.lua

	1.1.0-dev4 the SHOTOKAN Player layout (opt-in; the default stays BANZAI Split). One block, top to bottom:

	  the class resource bar     BANZAI's own (Resource.lua), where and as it always was
	  the class emblem           BANZAI's own identity art (media/BanzaiIdentity: the emblem with its bamboo ring)
	  ONE health bar             the whole block wide, in the SAME art frame as the resource bar: the spec's frame
	                             sprite at its own size, never stretched. A skin frame's own trough holds the health
	                             bar; a pip frame holds it over its painted trough (Shotokan.Window; 1.1.0-dev6:
	                             each frame's own measured rectangle, ShotokanArt.lua).

	SHOTOKAN GHOST is the same block without the emblem: a large faded class emblem stands behind both bars
	(intent.ghostOpacity, 5 - 40 %), on a strata under them, so bars and texts stay as they are.

	Whose frames. Everything here is BANZAI's own, plain and mouse-disabled: built, sized and placed out of combat
	only; in combat only values and texts change. The block hangs on the resource bar's place (Resource.Position),
	so EllesmereUI's Unlock Mode moves it as one (the element "BANZAI Class Resource") and
	/banzaie resource scale sizes it as one. EllesmereUI's own Player frame stays the secure unit frame: the
	mapping (Mapping.lua, env.shotokan) puts it exactly under the health bar's trough - clicks on the bar reach
	it - with its own texts off; BANZAI's custom bar owns the power (EllesmereUI's power bar: "none"), and with
	"Resource bar style: Normal" EllesmereUI's own power bar stands in the resource slot instead. Like every
	EllesmereUI setting BANZAI writes, that part follows with a reload; BANZAI's own block switches at once.
	The Target and the Focus are BANZAI Split's, untouched.

	Health goes from the game straight into the status bar, unread (it can be a secret value); the value text
	through the client's own AbbreviateNumbers, the percent through the client's own UnitHealthPercent - where
	the client has neither, and the numbers are plain, BANZAI calculates; otherwise that text stays empty.
]]
local _, ns = ...
local B, Theme, Media, Art = ns.B, ns.Theme, ns.Media, ns.ResourceArt

local Shotokan = {}
ns.Shotokan = Shotokan

-- gap: between the block's parts; emblem: its diameter; band: the health bar's height over a pip row, of the
-- pip's own height; plain: the frame of a character without BANZAI art (no specialisation yet); ghost: the faded
-- emblem's size, of the block's height. All BANZAI units at 100 %.
-- 1.1.0-dev5 emblem: 48 units are 64 screen pixels at 2560 x 1440 - one texel of the emblem's 64-texel sheet a pixel
-- (UnitArt.SnapSize draws it at exactly a sheet's size whenever it is close to one).
-- cast: dim - the emblem's opacity while the player casts or channels; fade - how long the change takes (seconds).
-- name: floor - the name is never drawn smaller than this share of its size; gap - between the name and the spec.
Shotokan.GAP = 4
Shotokan.EMBLEM = 48
Shotokan.CAST = { dim = 0.25, fade = 0.15 }
Shotokan.NAME = { floor = 0.6, gap = 6, share = 0.62 }
Shotokan.CAST_EVENTS = { 'UNIT_SPELLCAST_START', 'UNIT_SPELLCAST_STOP', 'UNIT_SPELLCAST_FAILED', 'UNIT_SPELLCAST_INTERRUPTED', 'UNIT_SPELLCAST_CHANNEL_START',
	'UNIT_SPELLCAST_CHANNEL_STOP', 'UNIT_SPELLCAST_EMPOWER_START', 'UNIT_SPELLCAST_EMPOWER_STOP' }
Shotokan.BAND = 0.62
Shotokan.PLAIN = { w = 224, h = 30, edge = 3 }
Shotokan.GHOST = 1.3
Shotokan.TEXT = { value = 11, name = 12, pad = 5, gap = 2 }
Shotokan.SLOT = 12 -- "Normal": the height of EllesmereUI's own power bar in the resource slot
-- 1.1.0-dev9 SHOTOKAN SPLIT: one ROW - the health bar in the spec's frame art on the left, the class emblem as the
-- hub, the class resource bar in the same art on the right; the cast bar above the row (or below it:
-- intent.shotokanCast), the name and the specialisation under the row.
-- tuck: how far each frame's end reaches under the hub (0: the frames' ends touch the emblem's edge, both the same);
-- mirror: a frame whose inner border stands more than this many texels off its sprite's middle is ASYMMETRIC (an
-- ornament at one end) - the health frame is then drawn mirrored, so both frames turn the same end to the hub.
Shotokan.SPLIT = { tuck = 0, mirror = 8 }
function Shotokan.IsSplit(style) return style == 'SHOTOKANSPLIT' end

-- 1.1.1-dev THE EMBLEM GAP (Darren's list item 34; intent.emblemGap, /banzaie frame emblem gap | touch). GAP (the
-- default): every frame's sprite end at the emblem's edge (EMBLEM / 2 less SPLIT.tuck), as 1.1.0. TOUCH: each frame's
-- visible art against the round emblem - how far from the emblem's centre that end stands is measured in each art
-- (ShotokanArt hub0: the frame's left end at the hub, hub1: its right end; texels). A frame without that measure (the
-- neutral frame, the plain one) keeps the gap.
function Shotokan.EmblemGap(intent)
	intent = intent or ns.Intent.Get()
	return (intent.emblemGap == 'TOUCH') and 'TOUCH' or 'GAP'
end
-- from the hub's centre to a frame's end, in BANZAI units at a scale: key - the art key; side - 'left' (the frame's
-- left end is at the hub: the resource bar, a mirrored health frame) or 'right' (the health frame)
function Shotokan.Reach(intent, scale, key, side)
	local gap = (Shotokan.EMBLEM / 2 - Shotokan.SPLIT.tuck) * scale
	if Shotokan.EmblemGap(intent) ~= 'TOUCH' then return gap end
	local m = key and ns.ShotokanArt and ns.ShotokanArt[key] or nil
	local hub = type(m) == 'table' and ((side == 'left') and m.hub0 or m.hub1) or nil
	if type(hub) ~= 'number' or hub <= 0 then return gap end
	return hub * Art.UNIT * scale
end
-- the resource bar's own art key while BANZAI draws it in its art (nil: the neutral frame, EllesmereUI's bar)
function Shotokan.ResourceKey()
	local Resource = ns.Resource
	if not (Resource and Resource.active and not Resource.neutral and Resource.rule) then return nil end
	return Resource.rule.art
end

-- does the health frame of the row stand mirrored? allowed: the sprite's inner border { x0, y0, x1, y1 } in texels
function Shotokan.NeedsMirror(sprite, allowed)
	if type(sprite) ~= 'table' or type(allowed) ~= 'table' then return false end
	return math.abs(allowed[1] - (sprite.w - allowed[3])) > Shotokan.SPLIT.mirror
end

-- a rectangle of a sprite w texels wide, mirrored left to right: x0, x1 (the text insets change ends with it)
function Shotokan.Mirror(w, x0, x1)
	return w - x1, w - x0
end

-- how far right of the block's place (Resource.Position: in the row, the HUB's centre) the resource bar's centre
-- stands: half the hub, then half the bar. 0 in every other layout - the bar stands on its place itself.
function Shotokan.ResourceOffset(width, intent)
	intent = intent or ns.Intent.Get()
	if not (Shotokan.IsSplit(intent.frameStyle) and intent.unitFrames) then return 0 end
	local scale = ns.Resource.ClampScale(intent.resourceScale)
	return Shotokan.Reach(intent, scale, Shotokan.ResourceKey(), 'left') + (width or 0) / 2
end

-- the cast bar's place in the row layout: 'ABOVE' (the default) or 'BELOW'
function Shotokan.CastPlace(intent)
	intent = intent or ns.Intent.Get()
	return (intent.shotokanCast == 'BELOW') and 'BELOW' or 'ABOVE'
end

function Shotokan.Active(intent)
	intent = intent or ns.Intent.Get()
	return (Theme.IsShotokan(intent.frameStyle) and intent.unitFrames) and true or false
end

-- the ghost's opacity: 5 - 40 %. Anything that is not a number is the default; a number outside the nearest bound.
function Shotokan.ClampOpacity(value)
	local L = Theme.LIMITS.ghostOpacity
	if type(value) ~= 'number' or value ~= value then return L[3] end
	if value < L[1] then return L[1] end
	if value > L[2] then return L[2] end
	return value
end

-- the art of this character's specialisation, whatever the resource bar's style (nil: none - the plain frame)
-- 1.1.0-dev12 nil also where the art gave way to the neutral BANZAI frame (Resource.FrameChoice: chosen, a trough too
-- low for a readable bar, art that would be drawn larger than it is) - then also why
function Shotokan.Art(intent)
	local Resource = ns.Resource
	local class, specID = Resource.Player()
	local rule = Resource.Rule(class, specID)
	local art = Resource.ArtOf(rule)
	if art then
		local choice, why = Resource.FrameChoice(rule, intent, 'health')
		if choice == 'NEUTRAL' then return nil, rule, why end
	end
	return art, rule
end

-- The health bar's place in an art: the frame sprite and the bar's rectangle in its texels (x0, y0, x1, y1), and
-- whether the bar lies OVER the frame art (a pip frame's interior is painted) or under it (a skin's trough is open).
-- 1.1.0-dev6 key: the art's key. The rectangle is the one MEASURED in that frame's own art (ShotokanArt.lua: a
-- skin's clear trough, a pip frame's painted trough between its rails and end posts) - dev5 took the pip row's
-- extent, which in Arcane left the frame's background standing at both ends of the bar. Then also: how far inside
-- the bar's left / right end the value / the percent begins (a rope crossing the trough stays clear of the text).
-- An art without a measurement (none today) keeps the resource bar's own window, as before.
function Shotokan.Window(art, key)
	if type(art) ~= 'table' then return nil end
	local m = key and ns.ShotokanArt and ns.ShotokanArt[key] or nil
	local sprite = (art.frame and art.window) and art.frame or art.pipframe
	if type(m) == 'table' and sprite and m.x1 > m.x0 and m.y1 > m.y0 and m.x0 >= 0 and m.y0 >= 0 and m.x1 <= sprite.w and m.y1 <= sprite.h then
		-- 1.1.0-dev7 the fill is INSIDE the frame's inner border (the allowed area ax0 .. ay1): a fill that is not - a
		-- table written by hand - is brought inside it
		local a = (type(m.ax0) == 'number' and type(m.ay0) == 'number' and type(m.ax1) == 'number' and type(m.ay1) == 'number') and { m.ax0, m.ay0, m.ax1, m.ay1 } or { m.x0, m.y0, m.x1, m.y1 }
		local x0, y0, x1, y1 = math.max(m.x0, a[1]), math.max(m.y0, a[2]), math.min(m.x1, a[3]), math.min(m.y1, a[4])
		if x1 > x0 and y1 > y0 then
			return sprite, x0, y0, x1, y1, m.over and true or false, m.tl or 0, m.tr or 0, a, Shotokan.Fill(m, sprite)
		end
	end
	if art.frame and art.window then
		local w = art.window
		return art.frame, w[1], w[2], w[3], w[4], false
	end
	if art.pipframe and art.span and art.pips then
		local tall = 0
		for _, key in ipairs(ns.Resource.PipKeys(art)) do
			local sprite = art.pips[key]
			if sprite and sprite.h > tall then tall = sprite.h end
		end
		local half = tall * Shotokan.BAND / 2
		return art.pipframe, art.span[1], art.span[3] - half, art.span[2], art.span[3] + half, true
	end
	return nil
end

-- 1.1.0-dev15 THE FILL FOLLOWS THE FRAME'S INNER BORDER. Until dev14 the health fill was the measured rectangle x0 ..
-- y1 (ShotokanArt.lua: the largest rectangle wholly inside the trough, less 2 texels) on a dark floor of the inner
-- border's rectangle - square corners and a gap to the frame all round (Darren, Darrensmonky 2026-12-07). The resource
-- bar lies in the art's whole window under the frame, whose border is its edge. Now: a SKIN frame's fill is that same
-- window (fx0 .. fy1), under the art; a PIP frame's fill is its painted channel's extent, over the art, cut to the
-- channel by its mask (media/BanzaiChannel: drawn at the sprite's own scale; the mirrored file for a mirrored frame).
-- x0 .. y1 stay the room the value and the percent stand in, and EllesmereUI's Player frame stands under it.
-- Returns { x0, y0, x1, y1 [, mask = { file, x, y, w, h, mirror }] } in texels, or nil (no measurement: the fill is x0 .. y1).
function Shotokan.Fill(m, sprite)
	if type(m) ~= 'table' or type(m.fx0) ~= 'number' or type(m.fy0) ~= 'number' or type(m.fx1) ~= 'number' or type(m.fy1) ~= 'number' then return nil end
	if not (m.fx1 > m.fx0 and m.fy1 > m.fy0 and m.fx0 >= -1 and m.fy0 >= -1 and m.fx1 <= sprite.w + 1 and m.fy1 <= sprite.h + 1) then return nil end
	local f = { m.fx0, m.fy0, m.fx1, m.fy1 }
	if type(m.mask) == 'string' and type(m.mx) == 'number' and type(m.my) == 'number' and type(m.mw) == 'number' and type(m.mh) == 'number' then
		f.mask = { file = m.mask, x = m.mx, y = m.my, w = m.mw, h = m.mh, mirror = m.mirror }
	end
	return f
end

-- The block, in BANZAI units from the root's centre: the resource bar's place and size (the slot), the emblem,
-- the health frame and the health bar's own rectangle (wx, wy its centre; ww, wh), and the cast bar's place
-- (1.1.0-dev5: slot - the room between the bars: the emblem's, in Ghost the cast bar's own outline; castY - its
-- centre; castW - the cast bar's outline width, the health bar's). Pure but for the resource bar's saved place.
function Shotokan.Geometry(intent)
	intent = intent or ns.Intent.Get()
	local Resource = ns.Resource
	local scale = Resource.ClampScale(intent.resourceScale)
	local unit = Art.UNIT * scale
	local art, rule, whyNeutral = Shotokan.Art(intent)
	local sprite, x0, y0, x1, y1, over, tl, tr, allowed, fill = Shotokan.Window(art, rule and rule.art)
	local fw, fh
	if sprite then
		fw, fh = sprite.w * unit, sprite.h * unit
	else
		local P = Shotokan.PLAIN
		fw, fh = P.w * scale, P.h * scale
		x0, y0, x1, y1, over = P.edge / Art.UNIT, P.edge / Art.UNIT, (P.w - P.edge) / Art.UNIT, (P.h - P.edge) / Art.UNIT, true
	end
	-- the resource slot: BANZAI's bar when it is drawn, else the same frame's size (EllesmereUI's bar stands there)
	local holder = Resource.holder
	local resW, resH = fw, fh
	if Resource.active and holder then
		local w, h = holder:GetWidth(), holder:GetHeight()
		if type(w) == 'number' and type(h) == 'number' and w >= 1 and h >= 1 then resW, resH = w, h end
	end
	local x, resY = Resource.Position(resH)
	if Shotokan.IsSplit(intent.frameStyle) then
		return Shotokan.RowGeometry(intent, { scale = scale, unit = unit, art = art, sprite = sprite, over = over, x = x, y = resY, fw = fw, fh = fh, resW = resW, resH = resH,
			x0 = x0, y0 = y0, x1 = x1, y1 = y1, tl = tl or 0, tr = tr or 0, allowed = allowed, neutralWhy = whyNeutral, fill = sprite and fill or nil, key = rule and rule.art or nil })
	end
	local ghost = intent.frameStyle == 'GHOST'
	local gap = Shotokan.GAP * scale
	local emblem = ghost and 0 or Shotokan.EMBLEM * scale
	-- 1.1.0-dev5 the slot between the bars: the emblem's, and the cast bar's (its whole bamboo outline fits in it)
	local cast = ns.Mapping.CastGeometry(ns.Mapping.SplitDef('player', intent))
	local slot = math.max(emblem, cast.height)
	local under = resY - resH / 2 - gap -- the resource bar's foot (a pip row's power strip hangs in this gap's place)
	under = under - Resource.StripDrop() -- (1.1.0-dev7: only the strip "below" stands under the frame)
	local frameY = under - (slot + gap) - fh / 2
	local g = {
		scale = scale, unit = unit, ghost = ghost, art = art, sprite = sprite, over = over,
		x = x, resY = resY, resW = resW, resH = resH, neutralWhy = whyNeutral,
		emblem = emblem, emblemY = under - slot / 2,
		slot = slot, castY = under - slot / 2, castH = cast.height,
		frameW = fw, frameH = fh, frameY = frameY,
		ww = (x1 - x0) * unit, wh = (y1 - y0) * unit,
		wx = x - fw / 2 + (x0 + x1) / 2 * unit, wy = frameY + fh / 2 - (y0 + y1) / 2 * unit,
		x0 = x0 * unit, y0 = y0 * unit,
		textL = (tl or 0) * unit, textR = (tr or 0) * unit,
	}
	-- the allowed area (the frame's inner border), from the frame's top-left corner; no measurement: the fill's own
	allowed = allowed or { x0, y0, x1, y1 }
	g.ax0, g.ay0, g.aw, g.ah = allowed[1] * unit, allowed[2] * unit, (allowed[3] - allowed[1]) * unit, (allowed[4] - allowed[2]) * unit
	Shotokan.FillGeometry(g, sprite and fill or nil, { x0, y0, x1, y1 }, sprite, false)
	g.top, g.bottom = resY + resH / 2, frameY - fh / 2
	g.castW = g.ww
	return g
end

-- 1.1.0-dev15 the fill's rectangle in g (fx0, fy0, fw, fh: BANZAI units from the frame's top-left corner) and its mask
-- (g.mask: file, x, y, w, h - the same units), from Shotokan.Fill's texels; room: the text room x0 .. y1 (no fill
-- measured: the fill is the room, as until dev14). A mirrored frame: the rectangle and the mask mirrored with it - a
-- frame without a mirrored mask file keeps the room (never a mask the wrong way round).
function Shotokan.FillGeometry(g, fill, room, sprite, mirrored)
	local unit = g.unit
	local f, mask = fill or room, fill and fill.mask or nil
	local fx0, fx1 = f[1], f[3]
	if mirrored and sprite then
		if fill and mask and not mask.mirror then
			f, mask = room, nil
			fx0, fx1 = Shotokan.Mirror(sprite.w, room[1], room[3])
		else
			fx0, fx1 = Shotokan.Mirror(sprite.w, f[1], f[3])
		end
	end
	g.fx0, g.fy0, g.fw, g.fh = fx0 * unit, f[2] * unit, (fx1 - fx0) * unit, (f[4] - f[2]) * unit
	g.mask = nil
	if mask then
		local mx, file = mask.x, mask.file
		if mirrored then mx, file = sprite.w - (mask.x + mask.w), mask.mirror end
		g.mask = { file = file, x = mx * unit, y = mask.y * unit, w = mask.w * unit, h = mask.h * unit }
	end
	return g
end

---------------------------------------------------------------------------
-- 1.1.0-dev9 THE ROW (Shotokan Split), in BANZAI units from the root's centre. p: what Shotokan.Geometry measured -
-- the scale, the health frame's sprite and size (fw, fh), the fill x0 .. y1 and the allowed area in texels, the
-- resource slot's size, and the block's place (x, y: in the row the HUB's centre - the row is centred on it).
--   health frame | hub | resource bar      each frame's end touches the emblem's edge (less SPLIT.tuck), both the
--                                          same; both frames stand on the row's centre line, so two frames of the
--                                          same art meet the hub at the same height
-- The fill and the texts are dev7's: the frame's allowed area less the safety inset (ShotokanArt.lua), mirrored with
-- the frame when the art is asymmetric. The cast bar: over the row's top or under the name line, on the hub's
-- centre line, as wide as the health fill (Shotokan's). The name stands under the row's left end, the
-- specialisation under its right end: the whole row is theirs.
function Shotokan.RowGeometry(intent, p)
	local Resource = ns.Resource
	local scale, unit = p.scale, p.unit
	local x0, y0, x1, y1, tl, tr, allowed = p.x0, p.y0, p.x1, p.y1, p.tl, p.tr, p.allowed
	local mirrored = false
	if p.sprite and allowed and Shotokan.NeedsMirror(p.sprite, allowed) then
		mirrored = true
		x0, x1 = Shotokan.Mirror(p.sprite.w, x0, x1)
		tl, tr = tr, tl
		local a0, a1 = Shotokan.Mirror(p.sprite.w, allowed[1], allowed[3])
		allowed = { a0, allowed[2], a1, allowed[4] }
	end
	allowed = allowed or { x0, y0, x1, y1 }
	local gap = Shotokan.GAP * scale
	local emblem = Shotokan.EMBLEM * scale
	-- from the hub's centre to each frame's inner end (1.1.1-dev: the emblem gap - Shotokan.Reach)
	local reachL = Shotokan.Reach(intent, scale, p.sprite and p.key or nil, mirrored and 'left' or 'right')
	local reachR = Shotokan.Reach(intent, scale, Shotokan.ResourceKey(), 'left')
	local x, y, fw, fh = p.x, p.y, p.fw, p.fh
	local frameX = x - reachL - fw / 2
	local resX = x + reachR + p.resW / 2
	local left, right = frameX - fw / 2, resX + p.resW / 2
	local half = math.max(fh, p.resH, emblem) / 2
	local top = y + half
	-- (a pip row's power strip "below" hangs under the resource frame: the name line and a cast bar below stand under it)
	local bottom = y - half - Resource.StripDrop()
	local T = Shotokan.TEXT
	local cast = ns.Mapping.CastGeometry(ns.Mapping.SplitDef('player', intent))
	local place = Shotokan.CastPlace(intent)
	local lines = (T.gap + T.name + T.gap) * scale -- the name line under the row
	local castY
	if place == 'BELOW' then
		castY = bottom - lines - gap - cast.height / 2
	else
		castY = top + gap + cast.height / 2
	end
	local g = {
		split = true, mirrored = mirrored, castPlace = place, neutralWhy = p.neutralWhy,
		scale = scale, unit = unit, ghost = false, art = p.art, sprite = p.sprite, over = p.over,
		x = x, resX = resX, resY = y, resW = p.resW, resH = p.resH,
		emblem = emblem, emblemY = y,
		slot = cast.height, castX = x, castY = castY, castH = cast.height,
		frameW = fw, frameH = fh, frameX = frameX, frameY = y,
		ww = (x1 - x0) * unit, wh = (y1 - y0) * unit,
		wx = frameX - fw / 2 + (x0 + x1) / 2 * unit, wy = y + fh / 2 - (y0 + y1) / 2 * unit,
		x0 = x0 * unit, y0 = y0 * unit,
		textL = tl * unit, textR = tr * unit,
		left = left, right = right, rowW = right - left,
	}
	g.ax0, g.ay0, g.aw, g.ah = allowed[1] * unit, allowed[2] * unit, (allowed[3] - allowed[1]) * unit, (allowed[4] - allowed[2]) * unit
	Shotokan.FillGeometry(g, p.fill, { p.x0, p.y0, p.x1, p.y1 }, p.sprite, mirrored) -- (1.1.0-dev15)
	g.top, g.bottom = top, bottom
	g.castW = g.ww
	-- the name line: from the health frame's bottom corners - the name under the fill's left end, the specialisation
	-- under the resource frame's right end, both drop under the row's foot; the room between them is the row's
	g.nameX = g.x0
	g.specX = (right - (frameX + fw / 2)) - g.x0
	g.labelDrop = (y - fh / 2) - bottom
	g.lineRoom = (right - g.x0) - (left + g.x0)
	return g
end

---------------------------------------------------------------------------
-- the frames
---------------------------------------------------------------------------
-- (built with the first Shotokan layout, not before: BANZAI Split and BANZAI Classic carry no frame of this)
local function BuildFrames(ctx)
	local holder = CreateFrame('Frame', nil, ctx.root)
	holder:EnableMouse(false)
	holder.banzaiDecoration = true
	holder:SetFrameStrata('MEDIUM')
	holder:SetFrameLevel(40) -- over EllesmereUI's own Player health bar, which stands under the trough
	holder:Hide()
	holder.back = holder:CreateTexture(nil, 'BACKGROUND')
	-- 1.1.0-dev7 an open (skin) trough's floor: the fill is the safety inset smaller than the trough, and nothing behind
	-- the block shows in between
	holder.floor = holder:CreateTexture(nil, 'BACKGROUND')
	if holder.floor.SetDrawLayer then pcall(holder.floor.SetDrawLayer, holder.floor, 'BACKGROUND', -2) end
	holder.bar = CreateFrame('StatusBar', nil, holder)
	holder.bar:EnableMouse(false)
	holder.back:SetAllPoints(holder.bar)
	holder.artLayer = CreateFrame('Frame', nil, holder)
	holder.artLayer:SetAllPoints(holder)
	holder.artLayer:EnableMouse(false)
	holder.art = holder.artLayer:CreateTexture(nil, 'ARTWORK')
	holder.art:SetAllPoints(holder.artLayer)
	holder.edges = {}
	for i = 1, 4 do
		holder.edges[i] = holder.artLayer:CreateTexture(nil, 'BORDER')
		holder.edges[i]:SetTexture(Theme.WHITE)
	end
	holder.textLayer = CreateFrame('Frame', nil, holder)
	holder.textLayer:SetAllPoints(holder)
	holder.textLayer:EnableMouse(false)
	holder.textLayer:SetFrameLevel(holder:GetFrameLevel() + 8)
	-- 1.1.0-dev15 the room the value and the percent stand in (the fill now reaches the frame's inner border, the texts
	-- keep their place inside it); nothing drawn, mouse-disabled
	holder.room = CreateFrame('Frame', nil, holder)
	holder.room:EnableMouse(false)
	for _, key in ipairs({ 'value', 'percent', 'name', 'spec' }) do
		local text = holder.textLayer:CreateFontString(nil, 'OVERLAY')
		text:SetWordWrap(false)
		holder[key .. 'Text'] = text
	end
	-- the emblem between the bars
	holder.emblem = ns.UnitArt.NewIdentity(ctx.root)
	holder.emblem.banzaiDecoration = true
	holder.emblem:SetFrameStrata('LOW') -- 1.1.0-dev5: under the cast bar that stands in its slot while a cast runs
	holder.emblem:Hide()
	-- the ghost: behind both bars (a strata under them)
	holder.ghost = CreateFrame('Frame', nil, ctx.root)
	holder.ghost:EnableMouse(false)
	holder.ghost.banzaiDecoration = true
	holder.ghost:SetFrameStrata('BACKGROUND')
	holder.ghost.icon = holder.ghost:CreateTexture(nil, 'ARTWORK')
	holder.ghost.icon:SetAllPoints(holder.ghost)
	holder.ghost:Hide()
	Shotokan.holder = holder

	-- 1.1.0-dev5 the emblem's fade is the client's own animation: no script of BANZAI's runs per frame, and nothing
	-- runs at all while no cast starts or ends
	local emblem = holder.emblem
	if emblem.CreateAnimationGroup then
		local okA, group = pcall(emblem.CreateAnimationGroup, emblem)
		local alpha = okA and type(group) == 'table' and group.CreateAnimation and group:CreateAnimation('Alpha') or nil
		if type(alpha) == 'table' and alpha.SetFromAlpha and alpha.SetToAlpha then
			alpha:SetDuration(Shotokan.CAST.fade)
			if alpha.SetSmoothing then alpha:SetSmoothing('OUT') end
			if group.SetToFinalAlpha then group:SetToFinalAlpha(true) end
			group:SetScript('OnFinished', function() emblem:SetAlpha(Shotokan.emblemAlpha or 1) end)
			emblem.fade = { group = group, alpha = alpha }
		end
	end

	local events = CreateFrame('Frame')
	-- 1.1.0-dev5 unit events for the Player only: nobody else's health wakes BANZAI
	B.RegisterUnitEvents(events, { 'UNIT_HEALTH', 'UNIT_MAXHEALTH', 'UNIT_NAME_UPDATE', 'PLAYER_SPECIALIZATION_CHANGED' }, 'player')
	B.RegisterUnitEvents(events, Shotokan.CAST_EVENTS, 'player')
	events:SetScript('OnEvent', function(_, event, unit)
		if not (ns.Presentation.enabled and Shotokan.shown) then return end
		if Theme.IsSecret(unit) or (unit ~= nil and unit ~= 'player') then return end
		if string.sub(event, 1, 14) == 'UNIT_SPELLCAST' then
			Shotokan.Dim(Shotokan.dims and Shotokan.Casting())
		elseif event == 'UNIT_HEALTH' or event == 'UNIT_MAXHEALTH' then
			Shotokan.Update()
		else
			-- the art follows the specialisation, the name line the name: laid out again (in combat: when it ends)
			ns.Presentation.Relayout('shotokan')
		end
	end)
	Shotokan.events = events
end

-- 1.1.0-dev15 THE CHANNEL MASK on the health fill's textures - the status bar's own, the trough under it, the floor
-- (the slash sheet takes it through Weave.Mask). mask: g.mask (BANZAI units from the frame's top-left corner; the file
-- in media/BanzaiChannel) or nil: taken off. One mask texture of BANZAI's own frame, placed at the sprite's own scale.
-- Returns true when the mask is on (a client that draws no mask, or refuses the file: false - the caller keeps the
-- measured rectangle).
Shotokan.MASK_DIR = 'BanzaiChannel\\'
function Shotokan.Mask(holder, mask)
	local regions = { holder.back, holder.floor }
	local status = holder.bar.GetStatusBarTexture and holder.bar:GetStatusBarTexture() or nil
	if status then regions[#regions + 1] = status end
	holder.masked = holder.masked or {}
	local object = holder.channel
	if mask and not object and holder.CreateMaskTexture then
		local ok, made = pcall(holder.CreateMaskTexture, holder)
		if ok and made then object, holder.channel = made, made end
	end
	local on = false
	if mask and object then
		local ok, loaded = pcall(object.SetTexture, object, Theme.MEDIA .. Shotokan.MASK_DIR .. mask.file, 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
		if ok and loaded ~= false then
			object:ClearAllPoints()
			object:SetPoint('TOPLEFT', holder, 'TOPLEFT', mask.x, -mask.y)
			object:SetSize(mask.w, mask.h)
			on = true
		end
	end
	for _, region in ipairs(regions) do
		local had = holder.masked[region]
		if had and not on then
			if region.RemoveMaskTexture then pcall(region.RemoveMaskTexture, region, had) end
			holder.masked[region] = nil
		elseif on and not had and region.AddMaskTexture then
			if pcall(region.AddMaskTexture, region, object) then holder.masked[region] = object end
		end
	end
	Shotokan.masked = on
	Shotokan.maskFile = on and mask.file or nil
	return on
end

local function HideAll()
	Shotokan.shown = false
	local holder = Shotokan.holder
	if not holder then return end
	holder:Hide()
	holder.emblem:Hide()
	holder.ghost:Hide()
end

-- health and its maximum into the widgets, as the game hands them (either can be a secret value)
function Shotokan.Update()
	local holder = Shotokan.holder
	if not (holder and Shotokan.shown) then return false end
	if not (UnitHealth and UnitHealthMax) then return false end
	local value, max = UnitHealth('player'), UnitHealthMax('player')
	local ok = pcall(function()
		holder.bar:SetMinMaxValues(0, max)
		holder.bar:SetValue(value)
	end)
	if Shotokan.showValue then
		local short = _G.AbbreviateNumbers
		local okT, text = false, nil
		if type(short) == 'function' then okT, text = pcall(short, value) end
		pcall(holder.valueText.SetText, holder.valueText, okT and text or value)
	end
	if Shotokan.showPercent then
		local percent = _G.UnitHealthPercent
		local done = false
		if type(percent) == 'function' then
			local curve = type(_G.CurveConstants) == 'table' and _G.CurveConstants.ScaleTo100 or nil
			local okP, share = pcall(percent, 'player', true, curve)
			if okP and (Theme.IsSecret(share) or type(share) == 'number') then done = pcall(holder.percentText.SetFormattedText, holder.percentText, '%.0f%%', share) end
		end
		if not done then
			local plain = type(value) == 'number' and type(max) == 'number' and not Theme.IsSecret(value) and not Theme.IsSecret(max) and max > 0
			holder.percentText:SetText(plain and (math.floor(value / max * 100 + 0.5) .. '%') or '')
		end
	end
	return ok
end

-- 1.1.0-dev5 THE EMBLEM AS A LIGHT. Is the player casting or channelling now? Asked of the client when a cast event
-- arrives (a failed second spell during a cast does not end the cast: the client still names the running one).
function Shotokan.Casting()
	for _, name in ipairs({ 'UnitCastingInfo', 'UnitChannelInfo' }) do
		local info = _G[name]
		if type(info) == 'function' then
			local ok, spell = pcall(info, 'player')
			if ok and type(spell) ~= 'nil' then return true end
		end
	end
	return false
end

-- the emblem's opacity for a state: dimmed while a cast runs, full otherwise
function Shotokan.EmblemAlpha(casting)
	return casting and Shotokan.CAST.dim or 1
end

-- Brings the emblem to its state: a short fade (the client's animation), or at once (instant, a client without the
-- animation, an emblem that is not shown). Returns true when the state changed; nothing happens when it did not.
function Shotokan.Dim(casting, instant)
	local holder = Shotokan.holder
	if not holder then return false end
	local target = Shotokan.EmblemAlpha(casting and true or false)
	if Shotokan.emblemAlpha == target then return false end
	local from = Shotokan.emblemAlpha or 1
	Shotokan.emblemAlpha = target
	local emblem = holder.emblem
	local fade = emblem.fade
	if fade and not instant and emblem:IsShown() then
		fade.group:Stop()
		emblem:SetAlpha(from)
		fade.alpha:SetFromAlpha(from)
		fade.alpha:SetToAlpha(target)
		fade.group:Play()
	else
		if fade then fade.group:Stop() end
		emblem:SetAlpha(target)
	end
	return true
end

-- 1.1.0-dev7 the name line: the share of their size at which a name and a specialisation (nameW and specW wide, gap
-- between them) are room wide together - 1 when they fit, never under floor
function Shotokan.FitLine(nameW, specW, gap, room, floor)
	local between = (nameW > 0 and specW > 0) and gap or 0
	if nameW + specW <= 0 or nameW + specW + between <= room then return 1 end
	return math.max(floor or Shotokan.NAME.floor, math.min(1, (room - between) / (nameW + specW)))
end

-- a specialisation's name in the name line: whole up to SPEC_WHOLE letters ("ARCANE", "RESTORATION",
-- "MARKSMANSHIP"); a longer one is abbreviated cleanly when asked (short) - every word but the last to its initial
-- ("BEAST MASTERY" - "B. MASTERY"); one long word stays whole
Shotokan.SPEC_WHOLE = 12
function Shotokan.SpecLabel(spec, short)
	if type(spec) ~= 'string' then return nil end
	local length = (type(_G.strlenutf8) == 'function') and _G.strlenutf8(spec) or #spec
	if not short or length <= Shotokan.SPEC_WHOLE then return spec end
	local words = {}
	for word in string.gmatch(spec, '%S+') do words[#words + 1] = word end
	if #words < 2 then return spec end
	for i = 1, #words - 1 do words[i] = string.sub(words[i], 1, 1) .. '.' end
	return table.concat(words, ' ')
end

-- 1.1.0-dev5 the size at which a text that is width wide at size is room wide: never larger than size, never under
-- floor x size (a text that fits keeps its size)
function Shotokan.FitSize(width, size, room, floor)
	if type(width) ~= 'number' or type(room) ~= 'number' or width <= 0 or room <= 0 or width <= room then return size end
	return math.max(size * (floor or Shotokan.NAME.floor), size * room / width)
end

local function Font(text, size, intent, display, sample)
	local face = Theme.ResolveFace(intent.displayFace, GetLocale and GetLocale() or nil)
	if display and face ~= 'INFORMATION' and (sample == nil or Theme.FaceCovers(face, sample)) then
		Media.SetDisplayFont(text, size, intent.displayFace, intent.displayScale, 'OUTLINE', sample)
	else
		Media.SetInfoFont(text, size, 'OUTLINE')
	end
	text:SetShadowOffset(1, -1)
end

local function Layout(ctx)
	local intent = ctx.intent
	if not Shotokan.Active(intent) then
		HideAll()
		return 'OFF', 'the Player layout is ' .. Theme.FRAME_STYLES[intent.frameStyle].label
	end
	if not Shotokan.holder then BuildFrames(ctx) end
	local holder = Shotokan.holder
	local g = Shotokan.Geometry(intent)
	local root = ctx.root
	Shotokan.geometry = g
	Shotokan.dims = not g.split -- (1.1.0-dev9 the row: the cast bar is never on the hub - the emblem keeps its light)
	-- the health frame
	holder:ClearAllPoints()
	holder:SetSize(g.frameW, g.frameH)
	holder:SetPoint('CENTER', root, 'CENTER', g.frameX or g.x, g.frameY)
	-- 1.1.0-dev15 the fill reaches the frame's inner border (Shotokan.Fill); a pip frame's mask cuts it to the channel.
	-- A mask the client does not draw: the fill stays the measured rectangle, as until dev14 (never a square over art).
	local masked = Shotokan.Mask(holder, g.mask)
	local fx0, fy0, fw, fh = g.fx0, g.fy0, g.fw, g.fh
	if g.mask and not masked then fx0, fy0, fw, fh = g.x0, g.y0, g.ww, g.wh end
	Shotokan.fillRect = { fx0, fy0, fw, fh }
	holder.bar:ClearAllPoints()
	holder.bar:SetPoint('TOPLEFT', holder, 'TOPLEFT', fx0, -fy0)
	holder.bar:SetSize(fw, fh)
	holder.room:ClearAllPoints()
	holder.room:SetPoint('TOPLEFT', holder, 'TOPLEFT', g.x0, -g.y0)
	holder.room:SetSize(g.ww, g.wh)
	local level = holder:GetFrameLevel() or 40
	-- a skin's trough is open: the bar lies under the art; a pip frame's interior is painted: the bar lies over it
	-- (1.1.0-dev15 under a skin the slash sheet - a level over the bar - stays under the art too: the art a level higher)
	holder.bar:SetFrameLevel(level + (g.over and 4 or 1))
	holder.artLayer:SetFrameLevel(level + (g.over and 2 or 3))
	local class = Theme.PlayerClassColor()
	local drawn = false
	if g.sprite then
		drawn = holder.art:SetTexture(Theme.MEDIA .. Art.PATH .. g.sprite.file) ~= false
		-- (1.1.0-dev9 the row: an asymmetric frame stands mirrored - the texture read from its right end to its left)
		if g.mirrored then
			holder.art:SetTexCoord(g.sprite.w / g.sprite.cw, 0, 0, g.sprite.h / g.sprite.ch)
		else
			holder.art:SetTexCoord(0, g.sprite.w / g.sprite.cw, 0, g.sprite.h / g.sprite.ch)
		end
	end
	holder.art:SetShown(drawn)
	holder.floor:ClearAllPoints()
	holder.floor:SetPoint('TOPLEFT', holder, 'TOPLEFT', fx0, -fy0) -- (1.1.0-dev15 under the whole fill: the trough, edge to edge)
	holder.floor:SetSize(fw, fh)
	holder.floor:SetColorTexture(Theme.TROUGH[1], Theme.TROUGH[2], Theme.TROUGH[3], 1)
	holder.floor:SetShown(drawn and not g.over)
	-- no art (no specialisation yet, a file the client refuses, 1.1.0-dev12: art that gave way - Resource.FrameChoice):
	-- the neutral BANZAI frame, the dark trough in BANZAI's gradient border
	ns.Resource.NeutralEdges(holder.edges, holder.bar, ns.Resource.NEUTRAL.line * g.scale, not drawn)
	Shotokan.plain = not drawn
	Shotokan.plainWhy = (not drawn) and (g.neutralWhy or 'no BANZAI art for this character yet') or nil
	-- 1.1.0-dev12 THE FILL: BANZAI Smooth - one clean surface, the same file on every class - in the health colour the
	-- user chose (Theme.HealthColor: the class colour, or BANZAI pink on every class; never too light for the white
	-- texts), on the dark trough. The slash sheet lies over it only with "Slashes and class art" (/banzaie frame fill
	-- art): until dev11 it lay over every class's fill, and on a dark class colour it read as smeared streaks.
	-- 1.1.0-dev15 the slash sheet is the default again ("Slashes": WEAVE; "Slashes and class art": ART); only "Clean"
	-- leaves the fill alone. The sheet follows the texture choice (BANZAI Weave) as every BANZAI bar does.
	local fill = Theme.HealthColor(intent.playerHealthColor, Theme.PlayerClass())
	Shotokan.fill, Shotokan.clean = fill, intent.playerBarFill == 'CLEAN'
	holder.bar:SetStatusBarTexture(Theme.MEDIA .. Theme.BAR_TEXTURES.SMOOTH.file)
	holder.bar:SetStatusBarColor(fill[1], fill[2], fill[3], 1)
	Shotokan.Mask(holder, masked and g.mask or nil) -- (the status bar's texture: cut with the rest)
	local okW, entry = pcall(ns.Weave.Attach, holder.bar, holder.back, 'shotokan:health')
	if okW and type(entry) == 'table' then
		entry.shown = not Shotokan.clean
		ns.Weave.Mask(entry, masked and holder.channel or nil)
		ns.Weave.Paint(entry)
		if entry.holder then entry.holder:SetFrameLevel(holder.bar:GetFrameLevel() + 1) end
	end
	-- (the empty part: without the sheet the Weave leaves the surface alone - the plain dark trough)
	if Shotokan.clean then
		holder.back:SetTexture(Theme.WHITE)
		holder.back:SetVertexColor(Theme.TROUGH[1], Theme.TROUGH[2], Theme.TROUGH[3], 0.94)
	end
	-- the texts: value and percent in the bar, the name and the specialisation under the frame
	local T = Shotokan.TEXT
	local s = g.scale
	Shotokan.showValue = intent.healthText and true or false
	Shotokan.showPercent = (intent.healthText and intent.healthPercent) and true or false
	local size = math.min(T.value * s * ((intent.healthSize or 20) / 20), g.ah * 0.8) -- (1.1.0-dev7: never higher than the inner border allows)
	Font(holder.valueText, size, intent, false)
	Font(holder.percentText, size, intent, false)
	holder.valueText:ClearAllPoints()
	holder.valueText:SetPoint('LEFT', holder.room, 'LEFT', T.pad * s + g.textL, 0)
	holder.valueText:SetJustifyH('LEFT')
	holder.percentText:ClearAllPoints()
	holder.percentText:SetPoint('RIGHT', holder.room, 'RIGHT', -(T.pad * s + g.textR), 0)
	holder.percentText:SetJustifyH('RIGHT')
	holder.valueText:SetTextColor(1, 1, 1, 1)
	holder.percentText:SetTextColor(1, 1, 1, 1)
	holder.valueText:SetShown(Shotokan.showValue)
	holder.percentText:SetShown(Shotokan.showPercent)
	local name = UnitName and UnitName('player') or nil
	local readable = type(name) == 'string' and not Theme.IsSecret(name)
	local upper = readable and string.upper(name) or nil
	local nameSize = T.name * s
	Font(holder.nameText, nameSize, intent, true, upper)
	Font(holder.specText, nameSize, intent, true)
	-- (1.1.0-dev9 the row: the name under the row's left end, the specialisation under its right end, under its foot)
	local nameX, specX, drop = g.x0, -(g.frameW - g.x0 - g.ww), 0
	if g.split then nameX, specX, drop = g.nameX, g.specX, g.labelDrop end
	for key, point in pairs({ nameText = 'LEFT', specText = 'RIGHT' }) do
		holder[key]:ClearAllPoints()
		holder[key]:SetPoint('TOP' .. point, holder, 'BOTTOM' .. point, (point == 'LEFT') and nameX or specX, -(drop + T.gap * s))
		holder[key]:SetJustifyH(point)
		holder[key]:SetWidth(0) -- its text's own width: nothing is cut
	end
	holder.nameText:SetTextColor(Theme.INK[1], Theme.INK[2], Theme.INK[3], 1)
	if readable then holder.nameText:SetText(Theme.RampText(upper, Theme.NAME_STOPS)) else holder.nameText:SetText(name) end
	local spec = intent.specNames and ns.UnitArt.PlayerSpec() or nil
	holder.specText:SetText(spec and Theme.GradientText(spec, Theme.Mix(class, { 1, 1, 1 }, 0.35), class) or '')
	-- 1.1.0-dev5 the name is never cut (dev4 gave it half the bar: "DARRENS..."). It has the whole line but the
	-- spec's own width; a name that still does not fit is drawn smaller (never under NAME.floor of its size), and
	-- only then the spec gives way: smaller too, and - the last resort - cut. A player's name has 12 letters at most.
	local N = Shotokan.NAME
	local function Wide(text)
		local w = text:GetStringWidth()
		return (type(w) == 'number' and not Theme.IsSecret(w)) and w or 0
	end
	-- 1.1.0-dev7 NEITHER is cut (dev6: "ARCA..." beside a name that had taken the line). Name and specialisation share
	-- the line; when they do not fit they get smaller TOGETHER (never under NAME.floor of their size); then a
	-- specialisation of more than SPEC_WHOLE letters is abbreviated cleanly (Shotokan.SpecLabel); and when even that
	-- does not fit, the specialisation stands whole on a line of its own under the name. No width is ever set on
	-- either text, so the client never cuts one.
	local nameW, specW = Wide(holder.nameText), spec and Wide(holder.specText) or 0
	local gap, room = N.gap * s, g.split and g.lineRoom or g.ww
	local function Total() return nameW + specW + ((nameW > 0 and specW > 0) and gap or 0) end
	Shotokan.nameSize, Shotokan.specSize, Shotokan.specLabel, Shotokan.specStacked, Shotokan.lineRoom = nameSize, nameSize, spec, false, room
	if Total() > room then
		local size = nameSize * Shotokan.FitLine(nameW, specW, gap, room, N.floor)
		for _ = 1, 4 do
			Font(holder.nameText, size, intent, true, upper)
			Font(holder.specText, size, intent, true)
			nameW, specW = Wide(holder.nameText), spec and Wide(holder.specText) or 0
			Shotokan.nameSize, Shotokan.specSize = size, size
			if Total() <= room or size <= nameSize * N.floor then break end
			size = math.max(nameSize * N.floor, size * 0.95)
		end
	end
	if spec and Total() > room then
		local short = Shotokan.SpecLabel(spec, true)
		if short ~= spec then
			holder.specText:SetText(Theme.GradientText(short, Theme.Mix(class, { 1, 1, 1 }, 0.35), class))
			Shotokan.specLabel = short
			specW = Wide(holder.specText)
		end
	end
	if spec and Total() > room then
		Shotokan.specStacked = true
		holder.specText:ClearAllPoints()
		holder.specText:SetPoint('TOPRIGHT', holder, 'BOTTOMRIGHT', specX, -(drop + T.gap * s + Shotokan.nameSize + T.gap * s))
	end
	Shotokan.nameWidth, Shotokan.specWidth = nameW, specW
	-- the emblem between the bars, or the ghost behind them
	local token = Theme.PlayerClass()
	local _, specID = ns.Resource.Player() -- (1.1.1-dev a specialisation's own emblem: Shadow)
	local file = ns.UnitArt.ClassArt(token, nil, specID)
	local emblem, ghost = holder.emblem, holder.ghost
	if not g.ghost and file and intent.classArt then
		emblem:ClearAllPoints()
		emblem:SetPoint('CENTER', root, 'CENTER', g.x, g.emblemY)
		-- 1.1.0-dev5 one texel a screen pixel: the emblem alone (no disc, no ring, no overlay), from the sheet of its
		-- own size, at exactly that size when it is close to it (48 units are 64 pixels at 2560 x 1440)
		local size, sheet = ns.UnitArt.SnapSize(g.emblem, Theme.PixelScale(emblem))
		Shotokan.emblemSize, Shotokan.emblemSheet = size, sheet
		ns.UnitArt.SizeIdentity(emblem, size, { art = 1, disc = 1, portrait = 1, ring = 1 })
		ns.UnitArt.PaintClass(emblem, token, specID)
		emblem:Show()
		-- the light: as it is now (a layout during a cast), at once
		Shotokan.emblemAlpha = nil
		Shotokan.Dim(Shotokan.dims and Shotokan.Casting(), true)
	else
		emblem:Hide()
	end
	if g.ghost and file then
		local side = (g.top - g.bottom) * Shotokan.GHOST
		ghost:ClearAllPoints()
		ghost:SetSize(side, side)
		ghost:SetPoint('CENTER', root, 'CENTER', g.x, (g.top + g.bottom) / 2)
		ghost.icon:SetTexture(ns.UnitArt.ClassArt(token, side * Theme.PixelScale(ghost)) or file)
		Shotokan.opacity = Shotokan.ClampOpacity(intent.ghostOpacity)
		ghost:SetAlpha(Shotokan.opacity)
		ghost:Show()
	else
		ghost:Hide()
	end
	holder:Show()
	Shotokan.shown = true
	Shotokan.Update()
	-- 1.1.0-dev7 the value and the percent stand INSIDE the fill, the padding at each end and between them: too wide
	-- together they get smaller (never under NAME.floor of their size), and a percent that still does not fit goes
	local pad = T.pad * s
	local inner = g.ww - 2 * pad - g.textL - g.textR
	Shotokan.textSize, Shotokan.textRoom = size, inner
	local function Texts() return (Shotokan.showValue and Wide(holder.valueText) or 0), (Shotokan.showPercent and Wide(holder.percentText) or 0) end
	local vw, pw = Texts()
	if vw > 0 and pw > 0 and vw + pw + pad > inner then
		local fitted = math.max(size * N.floor, size * (inner - pad) / (vw + pw))
		Font(holder.valueText, fitted, intent, false)
		Font(holder.percentText, fitted, intent, false)
		Shotokan.textSize = fitted
		vw, pw = Texts()
		if vw + pw + pad > inner then
			Shotokan.showPercent = false
			holder.percentText:Hide()
		end
	end
	local how = Shotokan.plain and ('the neutral BANZAI frame (' .. tostring(Shotokan.plainWhy) .. ')') or (g.over and 'the pip frame, the health bar over its pip row' or 'the skin frame, the health bar in its trough')
	return 'SHOWN', (g.split and ('Shotokan Split (the cast bar ' .. string.lower(g.castPlace) .. (g.mirrored and '; the health frame mirrored' or '') .. ')') or (g.ghost and 'Shotokan Ghost' or 'Shotokan')) .. ': ' .. how .. ((ns.Resource.active) and '' or '; EllesmereUI\'s own power bar in the resource slot')
end

-- the resource bar was moved (EllesmereUI's Unlock Mode) or sized: BANZAI's block follows at once, EllesmereUI's
-- own Player frame through the mapping (a reload, offered once a session)
function Shotokan.Moved()
	if not Shotokan.Active() then return false end
	return B.AfterCombat('shotokan:moved', function()
		if not Shotokan.Active() then return end
		local ok, result = ns.Apply.Refresh()
		if ok and result and result.changed > 0 and not Shotokan.offered then
			Shotokan.offered = true
			ns.Commands.OfferReload('The Shotokan block was moved. Reload the interface so EllesmereUI\'s Player frame stands under it again.', 'user')
		end
	end)
end

-- what is shown and why (/banzaie frame, /banzaie status)
function Shotokan.Lines()
	local intent = ns.Intent.Get()
	local lines = { 'Player layout: ' .. Theme.FRAME_STYLES[intent.frameStyle].label }
	if Shotokan.Active(intent) then
		local art, rule, whyNeutral = Shotokan.Art(intent)
		local sprite, _, _, _, _, over = Shotokan.Window(art, rule and rule.art)
		lines[#lines + 1] = '  health frame: ' .. (sprite and ((rule.art or '?') .. (over and ' (the pip frame, the health bar over its pip row)' or ' (the skin frame, the health bar in its trough)')) or ('the neutral BANZAI frame (' .. (whyNeutral or 'no BANZAI art for this character yet') .. ')'))
		lines[#lines + 1] = '  health fill: ' .. Theme.HEALTH_COLORS[intent.playerHealthColor].label .. ', ' .. Theme.BAR_FILLS[intent.playerBarFill].label .. '; frame art: ' .. Theme.FRAME_ARTS[intent.playerFrameArt].label .. ' (/banzai frame health class | banzai, fill slashes | clean | art, art class | neutral)'
		lines[#lines + 1] = '  fill edge: ' .. (Shotokan.masked and ('cut to the frame\'s inner channel (' .. tostring(Shotokan.maskFile) .. ')') or (Shotokan.plain and 'the neutral BANZAI frame' or 'the frame\'s inner border (the art\'s own trough over it)'))
		if Shotokan.IsSplit(intent.frameStyle) then lines[#lines + 1] = '  row: health left, emblem hub, resource right; cast bar ' .. string.lower(Shotokan.CastPlace(intent)) .. ' the row (/banzai frame castbar above | below)' end
		if intent.frameStyle == 'GHOST' then lines[#lines + 1] = '  ghost opacity: ' .. math.floor(Shotokan.ClampOpacity(intent.ghostOpacity) * 100 + 0.5) .. ' %' end
		lines[#lines + 1] = '  power: ' .. (ns.Resource.active and 'BANZAI\'s class resource bar' or 'EllesmereUI\'s own power bar in the resource slot (the resource bar style is Normal, or BANZAI\'s bar is not drawn)')
	elseif Theme.IsShotokan(intent.frameStyle) then
		lines[#lines + 1] = '  not drawn: BANZAI does not drive the unit frames'
	end
	return lines
end

ns.Presentation.Register({
	id = 'shotokan', label = 'Shotokan Player frame',
	Build = function() end, Layout = Layout, Hide = HideAll,
})
