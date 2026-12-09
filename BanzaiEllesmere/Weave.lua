--[[
	BANZAI UI - EllesmereUI edition - Weave.lua

	BANZAI Weave as BANZAI UI 1.5.3 draws it: the strand sheet (BanzaiWeaveStrands, the approved file) laid
	over the WHOLE bar - its coloured fill and its empty part alike - repeated at one texel per SCREEN PIXEL
	from the bar's top-left corner. A bar's length never stretches the slashes and the UI scale never blurs
	them; the fill moves under the sheet, so the fill boundary changes colour and brightness, never the
	pattern. The sheet only darkens (black with alpha): the fill keeps its class / reaction / resource colour.

	Proof 1 handed the Weave to EllesmereUI as a status-bar texture, which a status bar stretches to its own
	size (the giant diagonal bands of the live test). Here the bar's own texture is BANZAI Smooth and the
	slashes are BANZAI's: a frame of BANZAI's own, a child of the bar one frame level above it (EllesmereUI's
	guidance for drawing on its frames, PLUGINS_API.md), mouse-disabled, holding only the sheet. EllesmereUI's
	text overlay (12 levels above the bar), its border and its aura / indicator frames stay above it. No value
	of the bar is read, nothing of the bar is set, hooked or moved, and no field is written onto it.

	The empty part's dark neutral surface is EllesmereUI's own bar background colour (Mapping.lua writes
	BANZAI's tone into it); a bar BANZAI owns itself passes `track` and gets the approved two-tone surface.
]]
local _, ns = ...
local Theme = ns.Theme

local Weave = {}
ns.Weave = Weave

local entries = {}   -- every bar given to Weave.Attach, in order
local byBar = {}     -- [bar] = its entry (BANZAI's own table: nothing is written onto the bar)

local function PlainSize(bar)
	local w = bar.GetWidth and bar:GetWidth()
	local h = bar.GetHeight and bar:GetHeight()
	if type(w) ~= 'number' or type(h) ~= 'number' or Theme.IsSecret(w) or Theme.IsSecret(h) or w < 1 or h < 1 then return nil end
	return w, h
end

-- the sheet's tex coords for a bar of w x h units at px screen pixels per unit: one texel per screen pixel
function Weave.TexCoords(w, h, px)
	local W = Theme.WEAVE
	if not px or px <= 0 then px = 1 end
	return 0, w * px / W.width, 0, h * px / W.height
end

local function Build(entry)
	local bar = entry.bar
	local holder = CreateFrame('Frame', nil, bar)
	holder:SetAllPoints(bar)
	holder:EnableMouse(false)
	holder.banzaiDecoration = true
	local level = (bar.GetFrameLevel and bar:GetFrameLevel()) or 1
	if type(level) ~= 'number' or Theme.IsSecret(level) then level = 1 end
	holder:SetFrameLevel(level + 1)
	local sheet = holder:CreateTexture(nil, 'ARTWORK')
	sheet:SetAllPoints(holder)
	sheet:Hide()
	-- the holder is the bar's size: its OnSizeChanged lays the sheet out again (an event, nothing polls)
	holder:SetScript('OnSizeChanged', function() Weave.Paint(entry) end)
	entry.holder, entry.sheet = holder, sheet
	return true
end

-- 1.1.0-dev15 a mask the bar's owner hands over (Shotokan's health fill, cut to the frame's inner channel): the sheet
-- is cut to it too, whenever it is built. nil takes it off.
local function ApplyMask(entry)
	local sheet = entry.sheet
	if not sheet or entry.masked == entry.mask then return end
	if entry.masked and sheet.RemoveMaskTexture then pcall(sheet.RemoveMaskTexture, sheet, entry.masked) end
	entry.masked = nil
	if entry.mask and sheet.AddMaskTexture and pcall(sheet.AddMaskTexture, sheet, entry.mask) then entry.masked = entry.mask end
end
function Weave.Mask(entry, mask)
	if type(entry) ~= 'table' then return false end
	entry.mask = mask
	ApplyMask(entry)
	return true
end

-- Paints one bar for the texture in use. Returns true when the slashes show.
function Weave.Paint(entry)
	local on = Weave.enabled == true and Weave.key == 'WEAVE' and entry.shown ~= false
	if on and not entry.sheet then
		-- a bar the client does not let BANZAI build on is left as it is, once and quietly
		local ok, built = false, false
		if not entry.refused then
			ok, built = pcall(Build, entry)
			if not ok then entry.refused = true end
		end
		if not (ok and built == true) then on = false end
	end
	if not entry.sheet then
		entry.on = false
		return false
	end
	ApplyMask(entry)
	if on then
		local w, h = PlainSize(entry.bar)
		if not w then
			on = false -- no size yet: the holder's OnSizeChanged lays it out when there is one
		else
			local path = Theme.MEDIA .. Theme.BAR_TEXTURES.WEAVE.strands
			local ok, loaded = pcall(entry.sheet.SetTexture, entry.sheet, path, 'REPEAT', 'REPEAT', 'NEAREST')
			if not ok then loaded = entry.sheet:SetTexture(path, 'REPEAT', 'REPEAT') end
			if loaded == false then
				on = false
				entry.refusedFile = true
			else
				entry.px = Theme.PixelScale(entry.bar)
				entry.sheet:SetTexCoord(Weave.TexCoords(w, h, entry.px))
				entry.w, entry.h = w, h
			end
		end
	end
	entry.sheet:SetShown(on)
	entry.holder:SetShown(on)
	if entry.track then
		if on then Theme.WeaveEmpty(entry.track) else entry.track:SetTexture(Theme.WHITE) entry.track:SetVertexColor(Theme.TROUGH[1], Theme.TROUGH[2], Theme.TROUGH[3], 0.94) end
	end
	entry.on = on
	return on
end

-- A status bar takes the strand treatment. track: BANZAI's own dark surface under a bar BANZAI owns.
-- Asking again for the same bar returns the same entry.
function Weave.Attach(bar, track, tag)
	if not (type(bar) == 'table' and bar.GetWidth) then return nil end
	if bar.IsForbidden and bar:IsForbidden() then return nil end
	local entry = byBar[bar]
	if not entry then
		entry = { bar = bar, track = track, tag = tag }
		byBar[bar] = entry
		entries[#entries + 1] = entry
	end
	Weave.Paint(entry)
	return entry
end

-- the texture in use ('WEAVE' | 'SMOOTH') and whether the presentation layer is on: every bar again
function Weave.Refresh(enabled, key)
	Weave.enabled, Weave.key = enabled and true or false, key
	local shown = 0
	for _, entry in ipairs(entries) do
		if Weave.Paint(entry) then shown = shown + 1 end
	end
	return shown
end

function Weave.Of(bar) return byBar[bar] end
function Weave.Count() return #entries end
function Weave.Shown()
	local n = 0
	for _, entry in ipairs(entries) do if entry.on then n = n + 1 end end
	return n
end
function Weave.Entries() return entries end

do -- the sheet is counted in screen pixels: a new UI scale or resolution counts again
	local events = CreateFrame('Frame')
	for _, event in ipairs({ 'UI_SCALE_CHANGED', 'DISPLAY_SIZE_CHANGED' }) do pcall(events.RegisterEvent, events, event) end
	events:SetScript('OnEvent', function() Weave.Refresh(Weave.enabled, Weave.key) end)
end
