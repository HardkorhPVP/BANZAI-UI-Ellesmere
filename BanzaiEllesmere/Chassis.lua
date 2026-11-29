--[[
	BANZAI UI - EllesmereUI edition - Chassis.lua

	The BANZAI bamboo chassis: four stalks, four rope ties, the material inside, and the title that stands on
	a stalk. The construction and every number are BANZAI UI 1.5.3's (Banzai Art, Compat.lua: PANEL, PARCHMENT,
	LayoutBamboo, ParchmentLayout, PaintBamboo, DetailsTitle), drawn here on frames of BANZAI's own.

	A chassis is decoration: its holder and every frame on it are mouse-disabled, it never parents, moves,
	sizes or hooks anything of EllesmereUI or the game, and nothing of it is a protected frame.

	  Chassis.New(parent, kind, opts)   a holder with the bamboo frame (and, unless opts.bare, a material)
	  Chassis.Resize(holder, w, h)      lays it out again for a new size
	  Chassis.Paint(holder, border, material)
	  Chassis.Title(holder, style, side, onBottom) / Chassis.LayoutTitle(title, font, size)
	  Chassis.Divider(holder) / Chassis.LayoutDivider / Chassis.PaintDivider      the DAMAGE | HEALING line

	Sizes are multiples of the stalk diameter d (PANEL.stalk, or opts.stalk for a slim chassis such as the
	cast bar's): the stalk's outer edge sits PANEL.outer inside the holder, the stalks run PANEL.ext x d past
	the corners, a node every PANEL.period x d, a rope tie of PANEL.tie x d over each crossing.
]]
local _, ns = ...
local Theme = ns.Theme

local Chassis = {}
ns.Chassis = Chassis

Chassis.PANEL = { stalk = 10, outer = 0.5, ext = 1.0, extBottom = 0, period = 3.6, tie = 2.6, parchment = 0.55, parchmentCorner = 2.4,
	texD = 88, texH = 128, tipPx = 256, periodPx = 256, periods = 4, tipGap = 6 }
-- HARDKORH PARCHMENT: one material that is never stretched - the body tile at `density` texels per unit on
-- both axes of every panel, the worn edge strips and corners at the stalk's scale; phase: where a panel
-- starts in the tile
Chassis.PARCHMENT = { tileW = 1024, tileH = 512, density = 2, edgeW = 512, edgeH = 256, corners = 128, period = 8,
	phase = { chat = { 0, 0 }, details = { 0.46, 0.38 }, buffs = { 0.23, 0.71 }, objectives = { 0.61, 0.17 } } }
-- each panel's own gradient direction over the frame (x, y 0..1 from the top-left)
Chassis.FIELD = {
	minimap = function(x) return x end,
	chat = function(x, y) return 0.5 * x + 0.5 * y end,
	details = function(x, y) return 1 - (0.5 * x + 0.5 * y) end,
	buffs = function(x, y) return 0.5 * x + 0.5 * y end,
	objectives = function(x, y) return 1 - (0.5 * x + 0.5 * y) end,
	cast = function(x) return x end,
}
Chassis.TITLE = { size = 22, pad = 7, fade = 9, accent = 2, gap = 2, inset = 4, bamboo = 6, half = 215 }
Chassis.DIVIDER = { px = 2, pad = 0.8, fade = 14, alpha = 0.5, parchment = 0.72 }
Chassis.DIVIDER_STOPS = { Theme.COLORS.lime, Theme.Mix(Theme.COLORS.lime, Theme.COLORS.emerald, 0.5), Theme.COLORS.emerald, Theme.COLORS.violet, Theme.COLORS.purple }

local STALK = Theme.MEDIA .. 'BanzaiStalk'
local STALK_END = Theme.MEDIA .. 'BanzaiStalkEnd'
local ROPE = Theme.MEDIA .. 'BanzaiRopeTie'
local PARCHMENT_TEXTURES = {
	tile = { Theme.MEDIA .. 'BanzaiParchmentTile', 'REPEAT', 'REPEAT' },
	edge = { Theme.MEDIA .. 'BanzaiParchmentEdge', 'REPEAT', 'CLAMP' },
	corners = { Theme.MEDIA .. 'BanzaiParchmentCorners', 'CLAMP', 'CLAMP' },
}

Chassis.all = {} -- every chassis made, in order (the presentation layer repaints them together)

-- the stalk diameter of a holder
function Chassis.Diameter(holder)
	return holder.stalk or Chassis.PANEL.stalk
end

-- the diameter the bamboo is drawn at: a panel's stalk at the "Border scale" (BANZAI UI 1.5.3: 70 - 100 %; the
-- content keeps its place, 10 units inside); a slim chassis (a cast bar's) keeps its own
function Chassis.Drawn(holder)
	if holder.stalk then return holder.stalk end
	local intent = ns.Intent and ns.Intent.Get and ns.B and ns.Intent.Get() or nil
	return Chassis.PANEL.stalk * ((intent and tonumber(intent.borderScale)) or 1)
end

-- how far the content of a chassis sits inside its outer edge: the stalk and its margin
function Chassis.Inset(holder)
	return Chassis.PANEL.outer + Chassis.Diameter(holder)
end

-- The game takes eight tex coords (upper-left, lower-left, upper-right, lower-right). A horizontal piece
-- reads the texture as it is; a vertical piece turns it, so the highlight stays on the upper / left side.
local function Coords(horizontal, u0, u1, flip)
	local a, b = u0, u1
	if flip then a, b = u1, u0 end
	if horizontal then return a, 0, a, 1, b, 0, b, 1 end
	return a, 0, b, 0, a, 1, b, 1
end

local function PanelTexture(holder, sublevel, path)
	local t = holder:CreateTexture(nil, 'ARTWORK', nil, sublevel)
	t:SetTexture(path, 'CLAMP', 'CLAMP', 'TRILINEAR')
	return t
end

-- The parchment's pieces for a pw x ph rectangle at stalk diameter d (x right, y down from its top-left):
-- the body in one piece (the tile repeating, never stretched), four corners, each side in two mirrored halves.
function Chassis.ParchmentLayout(pw, ph, d, kind)
	local M = Chassis.PARCHMENT
	local c = math.min(Chassis.PANEL.parchmentCorner * d, pw / 2, ph / 2)
	local period = M.period * c
	local phase = M.phase[kind] or M.phase.chat
	local pieces = {}
	local function add(name, texture, x0, y0, x1, y1, ...)
		pieces[#pieces + 1] = { name = name, texture = texture, x0 = x0, y0 = y0, x1 = x1, y1 = y1, coords = { ... } }
	end
	local u0, v0 = phase[1], phase[2]
	local u1, v1 = u0 + pw * M.density / M.tileW, v0 + ph * M.density / M.tileH
	add('body', 'tile', 0, 0, pw, ph, u0, v0, u0, v1, u1, v0, u1, v1)
	add('TOPLEFT', 'corners', 0, 0, c, c, 0, 0, 0, 0.5, 0.5, 0, 0.5, 0.5)
	add('TOPRIGHT', 'corners', pw - c, 0, pw, c, 0.5, 0, 0.5, 0.5, 1, 0, 1, 0.5)
	add('BOTTOMLEFT', 'corners', 0, ph - c, c, ph, 0, 0.5, 0, 1, 0.5, 0.5, 0.5, 1)
	add('BOTTOMRIGHT', 'corners', pw - c, ph - c, pw, ph, 0.5, 0.5, 0.5, 1, 1, 0.5, 1, 1)
	local mx, my = pw / 2, ph / 2
	local uw, uh = (mx - c) / period, (my - c) / period
	add('top1', 'edge', c, 0, mx, c, 0, 0, 0, 0.25, uw, 0, uw, 0.25)
	add('top2', 'edge', mx, 0, pw - c, c, uw, 0, uw, 0.25, 0, 0, 0, 0.25)
	add('bottom1', 'edge', c, ph - c, mx, ph, 0, 0.75, 0, 0.5, uw, 0.75, uw, 0.5)
	add('bottom2', 'edge', mx, ph - c, pw - c, ph, uw, 0.75, uw, 0.5, 0, 0.75, 0, 0.5)
	add('left1', 'edge', 0, c, c, my, 0, 1, uh, 1, 0, 0.75, uh, 0.75)
	add('left2', 'edge', 0, my, c, ph - c, uh, 1, 0, 1, uh, 0.75, 0, 0.75)
	add('right1', 'edge', pw - c, c, pw, my, 0, 0.25, uh, 0.25, 0, 0.5, uh, 0.5)
	add('right2', 'edge', pw - c, my, pw, ph - c, uh, 0.25, 0, 0.25, uh, 0.5, 0, 0.5)
	return pieces, c, period
end

-- Lays the frame out for the holder's size: body segments (one node period each, cycling through the
-- texture's four periods), a tip piece on each end, the ties on the crossings, the material inside.
-- Textures are made on the first layout and reused.
function Chassis.Layout(holder)
	local P = Chassis.PANEL
	local W, H = holder.bw, holder.bh
	local d = Chassis.Drawn(holder)
	local drop = holder.topDrop or 0
	local key = d .. ':' .. W .. ':' .. H .. ':' .. drop
	if holder.layoutKey == key then return false end
	holder.layoutKey = key
	local half = d / 2
	local strip = (P.texH / P.texD) * d
	local tip = (P.tipPx / P.texD) * d
	local extBottom = holder.shortBottom and P.extBottom or P.ext
	-- a frame flush with the left screen edge: its horizontal stalks start on the edge, nothing runs off the screen
	local flush = type(holder.flushLeft) == 'number'
	local startLeft = flush and math.max(0, -holder.flushLeft) or -P.ext * d
	local axis = { top = P.outer + half + drop, bottom = H - P.outer - half, left = P.outer + half, right = W - P.outer - half }
	holder.axis = axis
	local stalks = {
		{ name = 'top', horizontal = true, at = axis.top, from = startLeft, to = W + P.ext * d, cutEnd = 'end', sub = 2 },
		{ name = 'bottom', horizontal = true, at = axis.bottom, from = startLeft, to = W + P.ext * d, cutEnd = flush and 'end' or 'start', sub = 0 },
		{ name = 'left', horizontal = false, at = axis.left, from = -P.ext * d, to = H + extBottom * d, cutEnd = 'start', sub = 1 },
		{ name = 'right', horizontal = false, at = axis.right, from = -P.ext * d, to = H + extBottom * d, cutEnd = 'end', sub = 1 },
	}
	holder.pieces = holder.pieces or {}
	local used = 0
	local function put(st, a, b, path, u0, u1, flip)
		used = used + 1
		local piece = holder.pieces[used]
		if not piece then
			piece = { texture = PanelTexture(holder, st.sub, path) }
			holder.pieces[used] = piece
		end
		local t = piece.texture
		if piece.path ~= path then t:SetTexture(path, 'CLAMP', 'CLAMP', 'TRILINEAR') piece.path = path end
		if piece.sub ~= st.sub and t.SetDrawLayer then t:SetDrawLayer('ARTWORK', st.sub) end
		piece.sub = st.sub
		t:SetTexCoord(Coords(st.horizontal, u0, u1, flip))
		t:ClearAllPoints()
		if st.horizontal then
			t:SetPoint('TOPLEFT', holder, 'TOPLEFT', a, -(st.at - strip / 2))
			t:SetSize(b - a, strip)
		else
			t:SetPoint('TOPLEFT', holder, 'TOPLEFT', st.at - strip / 2, -a)
			t:SetSize(strip, b - a)
		end
		t:Show()
		piece.stalk, piece.horizontal, piece.from, piece.to = st.name, st.horizontal, a, b
		local function at(v)
			local f = math.max(0, math.min(1, v / (st.horizontal and W or H)))
			if st.name == 'top' then return f, 0 elseif st.name == 'bottom' then return f, 1 elseif st.name == 'left' then return 0, f end
			return 1, f
		end
		piece.xa, piece.ya = at(a)
		piece.xb, piece.yb = at(b)
		piece.pa, piece.pb = (a - st.from) / (st.to - st.from), (b - st.from) / (st.to - st.from)
		piece.vary = ((used * 7919) % 97) / 97
	end
	local gap = P.tipGap / (2 * P.tipPx)
	local cutU, plainU = { 0, 0.5 - gap }, { 0.5 + gap, 1 }
	for _, st in ipairs(stalks) do
		local length = st.to - st.from
		local tipLen = math.min(tip, length / 3) -- a short stalk (a slim chassis) keeps a body between its tips
		local bodyFrom, bodyTo = st.from + tipLen, st.to - tipLen
		local n = math.max(1, math.floor((bodyTo - bodyFrom) / (P.period * d) + 0.5))
		local seg = (bodyTo - bodyFrom) / n
		for i = 0, n - 1 do
			local k = i % P.periods
			put(st, bodyFrom + i * seg, bodyFrom + (i + 1) * seg + ((i < n - 1) and 0.25 or 0), STALK, k / P.periods, (k + 1) / P.periods, false)
		end
		local cutStart = st.cutEnd == 'start'
		local first, last = cutStart and cutU or plainU, cutStart and plainU or cutU
		put(st, st.from, bodyFrom, STALK_END, first[1], first[2], true)
		put(st, bodyTo, st.to, STALK_END, last[1], last[2], false)
	end
	for i = used + 1, #holder.pieces do holder.pieces[i].texture:Hide() end
	holder.pieceCount = used
	-- the rope ties over the four crossings; the right-hand ones mirrored
	local tie = P.tie * d
	holder.ties = holder.ties or {}
	local leftTie = flush and math.max(axis.left, tie / 2 - holder.flushLeft) or axis.left
	for i, corner in ipairs({ { 'TOPLEFT', leftTie, axis.top }, { 'TOPRIGHT', axis.right, axis.top }, { 'BOTTOMLEFT', leftTie, axis.bottom }, { 'BOTTOMRIGHT', axis.right, axis.bottom } }) do
		local t = holder.ties[i]
		if not t then
			t = PanelTexture(holder, 3, ROPE)
			holder.ties[i] = t
		end
		t.corner = corner[1]
		local top = corner[3] - tie / 2
		local v1 = 1
		if holder.shortBottom and top + tie > H then v1 = (H - top) / tie end -- the rope passes behind the bottom strip: cut at its top line
		if string.find(corner[1], 'RIGHT', 1, true) then t:SetTexCoord(1, 0, 1, v1, 0, 0, 0, v1) else t:SetTexCoord(0, 0, 0, v1, 1, 0, 1, v1) end
		t:ClearAllPoints()
		t:SetPoint('TOPLEFT', holder, 'TOPLEFT', corner[2] - tie / 2, -top)
		t:SetSize(tie, tie * v1)
	end
	-- the material: glass / solid up to the stalk axis (under the stalk), the parchment a little inside
	if holder.glass then
		local inset = P.outer + half
		holder.glass:ClearAllPoints()
		holder.glass:SetPoint('TOPLEFT', holder, 'TOPLEFT', inset, -inset)
		holder.glass:SetSize(math.max(1, W - 2 * inset), math.max(1, H - 2 * inset))
	end
	if holder.parchment then
		local inset = P.outer + P.parchment * d
		local pieces = Chassis.ParchmentLayout(W - 2 * inset, H - 2 * inset, d, holder.artKind)
		for i, piece in ipairs(pieces) do
			local t = holder.parchment[i]
			t:SetTexCoord(unpack(piece.coords))
			t:ClearAllPoints()
			t:SetPoint('TOPLEFT', holder, 'TOPLEFT', inset + piece.x0, -(inset + piece.y0))
			t:SetPoint('BOTTOMRIGHT', holder, 'TOPLEFT', inset + piece.x1, -(inset + piece.y1))
			t.piece, t.coords = piece.name, piece.coords
		end
	end
	return true
end

local function Background(holder)
	holder.glass = holder:CreateTexture(nil, 'BACKGROUND')
	holder.parchment = {}
	for i, piece in ipairs(Chassis.ParchmentLayout(100, 100, Chassis.PANEL.stalk, 'chat')) do
		local tex = PARCHMENT_TEXTURES[piece.texture]
		local t = holder:CreateTexture(nil, 'BACKGROUND', nil, piece.texture == 'tile' and 0 or 1)
		t:SetTexture(tex[1], tex[2], tex[3], 'TRILINEAR')
		t.sheet = piece.texture
		holder.parchment[i] = t
	end
end

-- Paints the frame: every segment a two-stop gradient along the stalk from the panel's colour field, the
-- rope its own ramp, the interior the chosen material (GLASS / SOLID: the dark green; PARCHMENT: the paper).
function Chassis.Paint(holder, border, material)
	holder.border, holder.material = border, material
	Chassis.Layout(holder) -- (a new Border scale: the pieces again; nothing when the geometry is the same)
	local field = Chassis.FIELD[holder.artKind] or Chassis.FIELD.minimap
	for i = 1, holder.pieceCount or 0 do
		local piece = holder.pieces[i]
		local from = Theme.PanelStalk(border, piece.stalk, field(piece.xa, piece.ya), piece.pa, piece.vary)
		local to = Theme.PanelStalk(border, piece.stalk, field(piece.xb, piece.yb), piece.pb, piece.vary)
		-- a vertical gradient takes its first colour at the bottom: a vertical piece's `from` is its upper end
		if piece.horizontal then Theme.Gradient(piece.texture, 'HORIZONTAL', from, to, 1, 1) else Theme.Gradient(piece.texture, 'VERTICAL', to, from, 1, 1) end
	end
	for _, t in ipairs(holder.ties or {}) do
		Theme.Gradient(t, 'VERTICAL', Theme.PanelRope(border, 1), Theme.PanelRope(border, 0), 1, 1)
	end
	if holder.glass then
		local parchment = material == 'PARCHMENT'
		holder.glass:SetShown(not parchment)
		Theme.Glass(holder.glass, Theme.MaterialAlpha(material))
		local tone = math.min(1, 0.91 * ((ns.Intent.Get().parchmentBrightness) or 1)) -- Parchment brightness
		for _, t in ipairs(holder.parchment) do
			t:SetShown(parchment)
			t:SetVertexColor(tone, tone, tone, 1)
		end
	end
	if holder.divider then Chassis.PaintDivider(holder) end
end

-- A chassis holder. opts: bare (no material: the content is its own interior), shortBottom (the side stalks
-- end on the holder's bottom line), flushLeft (the holder's x on the screen: nothing runs off the left edge),
-- topDrop, stalk (a slim chassis' diameter), strata, level.
function Chassis.New(parent, kind, opts)
	opts = opts or {}
	local holder = CreateFrame('Frame', nil, parent)
	holder:SetFrameStrata(opts.strata or 'BACKGROUND')
	if opts.level then holder:SetFrameLevel(opts.level) end
	holder:EnableMouse(false)
	holder.banzaiDecoration = true
	holder.artKind = kind
	holder.shortBottom, holder.flushLeft, holder.topDrop, holder.stalk = opts.shortBottom, opts.flushLeft, opts.topDrop, opts.stalk
	holder.bw, holder.bh = opts.width or 100, opts.height or 100
	holder:SetSize(holder.bw, holder.bh)
	if not opts.bare then Background(holder) end
	Chassis.Layout(holder)
	Chassis.all[#Chassis.all + 1] = holder
	return holder
end

function Chassis.Resize(holder, w, h)
	if type(w) ~= 'number' or type(h) ~= 'number' or w < 1 or h < 1 then return false end
	if holder.bw == w and holder.bh == h then return false end
	holder.bw, holder.bh = w, h
	-- a chassis that follows its content takes its size from its two anchors: only its pieces are laid out
	-- (pieces of BANZAI's own frame - this is the one thing that may happen in combat, when the content grows)
	if not holder.followed then holder:SetSize(w, h) end
	Chassis.Layout(holder)
	if holder.border then Chassis.Paint(holder, holder.border, holder.material) end
	if holder.divider then Chassis.LayoutDivider(holder) end
	return true
end

---------------------------------------------------------------------------
-- The title on a stalk: the letters (the display font, a per-letter gradient in the title's colour family)
-- over a dark backing with soft ends, an accent line under them. Nothing is cut out of the bamboo.
---------------------------------------------------------------------------
function Chassis.Title(holder, style, side, onBottom)
	local T = Chassis.TITLE
	local t = CreateFrame('Frame', nil, holder)
	t:SetFrameStrata('MEDIUM')
	t:SetSize(10, T.size)
	t:EnableMouse(false)
	t.banzaiDecoration = true
	t.style, t.side, t.onBottom, t.chassis = style, side or 'CENTER', onBottom and true or false, holder
	t.text = t:CreateFontString(nil, 'OVERLAY')
	t.text:SetPoint('CENTER', t, 'CENTER', 0, 0)
	t.backing = {}
	for i = 1, 3 do
		local b = t:CreateTexture(nil, 'BACKGROUND')
		b:SetTexture(Theme.WHITE)
		t.backing[i] = b
	end
	t.accent = t:CreateTexture(nil, 'ARTWORK')
	t.accent:SetTexture(Theme.WHITE)
	holder.titles = holder.titles or {}
	holder.titles[#holder.titles + 1] = t
	return t
end

-- lays a title out on its stalk for a font and a size; sets t.x0 / t.x1 (its ends from the chassis' left edge)
function Chassis.LayoutTitle(t, fontPath, size, flags)
	local T, P = Chassis.TITLE, Chassis.PANEL
	local chassis, style = t.chassis, t.style
	t.text:SetFont(fontPath, size, flags or 'OUTLINE')
	t.text:SetShadowOffset(1, -1)
	t.text:SetText(Theme.GradientText(style.text, style.bright, style.deep))
	t.font, t.fontSize, t.fontFlags = fontPath, size, flags or 'OUTLINE'
	local width = (t.text:GetStringWidth() or 0) + 2 * T.pad
	t:SetSize(width, T.size)
	local d = Chassis.Diameter(chassis)
	local line = P.outer + d / 2
	local center = chassis.bw / 2
	t:ClearAllPoints()
	if t.onBottom then
		t:SetPoint('CENTER', chassis, 'TOPLEFT', center, -(chassis.bh - line))
		t.x0 = center - width / 2
	elseif t.side == 'CENTER' then
		t:SetPoint('CENTER', chassis, 'TOPLEFT', center, -line)
		t.x0 = center - width / 2
	elseif t.side == 'LEFT' then
		-- its backing starts clear of the top-left rope tie
		t.x0 = math.max(P.outer + d / 2 + P.tie * d / 2 + T.bamboo - T.pad, center - T.half + T.inset - T.pad)
		t:SetPoint('LEFT', chassis, 'TOPLEFT', t.x0, -line)
	else
		local right = math.min(center + T.half - T.inset + T.pad, chassis.bw - P.outer - d / 2 - P.tie * d / 2 - T.bamboo + T.pad)
		t:SetPoint('RIGHT', chassis, 'TOPLEFT', right, -line)
		t.x0 = right - width
	end
	t.x1 = t.x0 + width
	-- backing: soft ends, solid middle (alpha in the gradient colours)
	local glass = Theme.TITLE_BACKING
	local h = T.size * 0.78
	local a = math.min(1, Theme.GLASS_ALPHA + 0.25)
	local b1, b2, b3 = t.backing[1], t.backing[2], t.backing[3]
	b1:ClearAllPoints() b1:SetPoint('LEFT', t, 'LEFT', 0, 0) b1:SetSize(T.fade, h)
	b3:ClearAllPoints() b3:SetPoint('RIGHT', t, 'RIGHT', 0, 0) b3:SetSize(T.fade, h)
	b2:ClearAllPoints() b2:SetPoint('LEFT', b1, 'RIGHT', 0, 0) b2:SetSize(math.max(1, width - 2 * T.fade), h)
	Theme.Gradient(b1, 'HORIZONTAL', glass, glass, 0, a)
	Theme.Gradient(b2, 'HORIZONTAL', glass, glass, a, a)
	Theme.Gradient(b3, 'HORIZONTAL', glass, glass, a, 0)
	-- the accent line under the letters, fading away from the title's aligned side
	local accent = style.accent or style
	t.accent:ClearAllPoints()
	t.accent:SetSize(math.max(1, width - 2 * T.pad + 18), T.accent)
	if t.side == 'LEFT' and not t.onBottom then
		t.accent:SetPoint('TOPLEFT', t, 'BOTTOMLEFT', T.pad, T.size / 2 - h / 2 - T.gap)
		Theme.Gradient(t.accent, 'HORIZONTAL', accent.bright, accent.deep, 1, 0)
	elseif t.side == 'RIGHT' and not t.onBottom then
		t.accent:SetPoint('TOPRIGHT', t, 'BOTTOMRIGHT', -T.pad, T.size / 2 - h / 2 - T.gap)
		Theme.Gradient(t.accent, 'HORIZONTAL', accent.deep, accent.bright, 0, 1)
	else
		t.accent:SetPoint('TOP', t, 'BOTTOM', 0, T.size / 2 - h / 2 - T.gap)
		Theme.Gradient(t.accent, 'HORIZONTAL', accent.bright, accent.deep, 1, 1)
	end
	return width
end

---------------------------------------------------------------------------
-- The divider between DAMAGE and HEALING: one thin vertical line on the frame's centre, in the interior only,
-- both ends fading out; top to bottom lime -> green -> emerald -> violet -> purple.
---------------------------------------------------------------------------
function Chassis.Divider(holder)
	local parts = {}
	for i = 1, #Chassis.DIVIDER_STOPS + 1 do
		local t = holder:CreateTexture(nil, 'BORDER')
		t:SetTexture(Theme.WHITE)
		if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(true) end
		if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
		parts[i] = t
	end
	holder.divider = parts
	Chassis.LayoutDivider(holder)
	return parts
end

function Chassis.LayoutDivider(holder)
	local parts = holder.divider
	if not parts then return end
	local V, P = Chassis.DIVIDER, Chassis.PANEL
	local d = Chassis.Diameter(holder)
	local width = V.px / Theme.PixelScale(holder)
	local top = P.outer + d + V.pad * d
	local bottom = holder.bh - (P.outer + d + V.pad * d)
	local fade = math.min(V.fade, (bottom - top) / 4)
	local section = (bottom - top - 2 * fade) / (#Chassis.DIVIDER_STOPS - 1)
	local x, y = holder.bw / 2 - width / 2, top
	for i, t in ipairs(parts) do
		local h = (i == 1 or i == #parts) and fade or section
		t:ClearAllPoints()
		t:SetPoint('TOPLEFT', holder, 'TOPLEFT', x, -y)
		t:SetSize(width, h)
		y = y + h
	end
	holder.dividerTop, holder.dividerBottom, holder.dividerWidth = top, bottom, width
end

function Chassis.PaintDivider(holder)
	local parts = holder.divider
	if not parts then return end
	local V, S = Chassis.DIVIDER, Chassis.DIVIDER_STOPS
	local a = (holder.material == 'PARCHMENT') and V.parchment or V.alpha
	for i, t in ipairs(parts) do
		t:SetShown(holder.dividerShown ~= false)
		if i == 1 then
			Theme.Gradient(t, 'VERTICAL', S[1], S[1], a, 0)
		elseif i == #parts then
			Theme.Gradient(t, 'VERTICAL', S[#S], S[#S], 0, a)
		else
			Theme.Gradient(t, 'VERTICAL', S[i], S[i - 1], a, a)
		end
	end
end

---------------------------------------------------------------------------
-- The end bundle of a Player / Target frame: three tied stalks (BanzaiBundle, six strips each a vertical
-- gradient of the stalk ramp) and their cord.
---------------------------------------------------------------------------
Chassis.BUNDLE = { strips = 6, w = 140, h = 135 }
function Chassis.Bundle(parent, flipH, scale)
	local Bn = Chassis.BUNDLE
	local w, h = Bn.w * (scale or 1), Bn.h * (scale or 1)
	local holder = CreateFrame('Frame', nil, parent)
	holder:SetSize(w, h)
	holder:EnableMouse(false)
	holder.banzaiDecoration = true
	local l, r = 0, 1
	if flipH then l, r = 1, 0 end
	holder.stalks = {}
	for i = 1, Bn.strips do
		local p0, p1 = (i - 1) / Bn.strips, i / Bn.strips
		local strip = holder:CreateTexture(nil, 'ARTWORK', nil, 1)
		strip:SetTexture(Theme.MEDIA .. 'BanzaiBundle')
		strip:SetTexCoord(l, r, 1 - p1, 1 - p0)
		strip:SetPoint('BOTTOMLEFT', holder, 'BOTTOMLEFT', 0, p0 * h)
		strip:SetSize(w, (p1 - p0) * h + ((i < Bn.strips) and 0.25 or 0))
		Theme.Gradient(strip, 'VERTICAL', Theme.ColorAt(Theme.STOPS.stalk, p0), Theme.ColorAt(Theme.STOPS.stalk, p1), 1, 1)
		holder.stalks[i] = strip
	end
	local tie = holder:CreateTexture(nil, 'ARTWORK', nil, 2)
	tie:SetTexture(Theme.MEDIA .. 'BanzaiBundleTie')
	tie:SetAllPoints()
	tie:SetTexCoord(l, r, 0, 1)
	Theme.Gradient(tie, 'VERTICAL', Theme.ColorAt(Theme.STOPS.tie, 0), Theme.ColorAt(Theme.STOPS.tie, 1), 1, 1)
	holder.tie = tie
	return holder
end
