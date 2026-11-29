--[[
	BANZAI UI - EllesmereUI edition - Media.lua

	BANZAI's media, given to the framework the way it takes third-party media: LibSharedMedia-3.0 (which
	EllesmereUI embeds). EllesmereUI lists every LibSharedMedia statusbar texture in its Bar Texture
	dropdowns under the key "sm:<name>" and every LibSharedMedia font in its font pickers by name, so the
	BANZAI Weave and Shojumaru are then ordinary choices of EllesmereUI's own settings.

	The approved BANZAI Weave sheets are used as they are (tools/ellesmere-build.js refuses a build whose
	files are not the approved ones); nothing is generated at run time.

	BarTextureKey: the bar texture in use - the choice, or BANZAI Smooth when the client refuses a Weave file
	(a damaged install): asked once per file, of a hidden texture of BANZAI's own.
]]
local _, ns = ...
local Theme = ns.Theme

local Media = {}
ns.Media = Media

Media.registered = false
local refused = {} -- [file] = true once the client has refused it
local probe

local function LSM()
	return _G.LibStub and _G.LibStub('LibSharedMedia-3.0', true)
end
Media.LSM = LSM

-- Registers the bar textures and the display font. Safe to call again; true once it is done.
function Media.Register()
	if Media.registered then return true end
	local media = LSM()
	if not (media and media.Register) then return false end
	for _, key in ipairs(Theme.BAR_TEXTURE_ORDER) do
		local def = Theme.BAR_TEXTURES[key]
		media:Register('statusbar', def.label, Theme.MEDIA .. def.file .. '.tga')
	end
	-- "Banzai": the name profiles written before BANZAI UI 1.5.1 (Details' BANZAI profile among them) know BANZAI Smooth by
	media:Register('statusbar', 'Banzai', Theme.MEDIA .. Theme.BAR_TEXTURES.SMOOTH.file .. '.tga')
	for _, face in pairs(Theme.FONTS) do
		if face.file then media:Register('font', face.media, Theme.MEDIA .. face.file) end
	end
	Media.registered = true
	return true
end

-- false when the client refuses one of BANZAI's texture files
function Media.TextureOK(file)
	if refused[file] ~= nil then return not refused[file] end
	refused[file] = false
	if not probe then
		local keeper = CreateFrame('Frame', nil, UIParent)
		keeper:SetSize(1, 1)
		keeper:Hide()
		probe = keeper:CreateTexture(nil, 'BACKGROUND')
	end
	if probe:SetTexture(Theme.MEDIA .. file) == false then refused[file] = true end
	return not refused[file]
end

-- the bar texture drawn for a choice: the choice itself, or the fallback when its files cannot be drawn
function Media.BarTextureKey(choice)
	local def = Theme.BAR_TEXTURES[choice]
	if not def then return Theme.BAR_TEXTURE_FALLBACK end
	if def.strands and not (Media.TextureOK(def.file) and Media.TextureOK(def.strands)) then return Theme.BAR_TEXTURE_FALLBACK end
	return choice
end

-- the name LibSharedMedia knows a bar texture by, when it is registered and resolves to BANZAI's file
function Media.StatusbarName(key)
	local def = Theme.BAR_TEXTURES[key]
	local media = LSM()
	if not (def and media and Media.registered) then return nil end
	local path = media:Fetch('statusbar', def.label, true)
	if not path then return nil end
	return def.label, path
end

-- the name LibSharedMedia knows a display face by (nil for the Information Font: the framework's own font)
function Media.FontName(faceKey)
	local face = Theme.FONTS[faceKey]
	local media = LSM()
	if not (face and face.media and media and Media.registered) then return nil end
	local path = media:Fetch('font', face.media, true)
	if not path then return nil end
	return face.media, path
end

-- As early as this file loads: EllesmereUI's core (and its LibSharedMedia) is loaded by then, its modules
-- are not (BanzaiEllesmere.toc).
Media.Register()

-- one line per BANZAI media item: what the status page shows
function Media.Report()
	local lines = {}
	for _, key in ipairs(Theme.BAR_TEXTURE_ORDER) do
		local name, path = Media.StatusbarName(key)
		lines[#lines + 1] = { id = key, label = Theme.BAR_TEXTURES[key].label, ok = name ~= nil and Media.BarTextureKey(key) == key, path = path }
	end
	for _, id in ipairs(Theme.DISPLAY_FACES) do
		local face = Theme.FONTS[id]
		if face and face.file then
			local name, path = Media.FontName(id)
			lines[#lines + 1] = { id = id, label = face.label, ok = name ~= nil, path = path }
		end
	end
	return lines
end

---------------------------------------------------------------------------
-- 0.2.0 the fonts of BANZAI's own presentation surfaces
---------------------------------------------------------------------------
Media.FALLBACK_FONT = 'Fonts\\FRIZQT__.TTF'

-- The Information Font: the framework's own font (EllesmereUI's global font, by its LibSharedMedia name), else
-- the game's standard font. Small readable text: values, labels, lists.
function Media.InfoFont()
	local framework = ns.Ellesmere and ns.Ellesmere.FontPath and ns.Ellesmere.FontPath()
	if framework then return framework end
	local media = LSM()
	local path = media and media.Fetch and media:Fetch('font', 'Expressway', true)
	if type(path) == 'string' and path ~= '' then return path end
	return _G.STANDARD_TEXT_FONT or Media.FALLBACK_FONT
end

-- The display font file for an intent (BANZAI Default: Shojumaru): nil when the choice resolves to the
-- Information Font or the face is not registered.
function Media.DisplayFont(choice)
	local face = Theme.ResolveFace(choice, (GetLocale and GetLocale()) or 'enUS')
	local def = Theme.FONTS[face]
	if not (def and def.file) then return nil end
	if not Media.FontName(face) then return nil end
	return Theme.MEDIA .. def.file
end

-- Sets a display text: the display face at the BANZAI display size, the Information Font (at the base size)
-- when the client refuses the face. Returns the file used and the size.
-- text (optional): what the font string will show. A face that cannot draw one of its characters gives way to
-- the Information Font for that text (the faces' character lists: Theme.FONTS[...].cmap).
function Media.SetDisplayFont(fontString, base, choice, scale, flags, text)
	local path = Media.DisplayFont(choice)
	local locale = (GetLocale and GetLocale()) or 'enUS'
	if path and text ~= nil and not Theme.FaceCovers(Theme.ResolveFace(choice, locale), text) then path = nil end
	local size = Theme.DisplaySize(base, path and choice or 'INFORMATION', scale, locale)
	if path then
		local ok = fontString:SetFont(path, size, flags or 'OUTLINE')
		if ok ~= false then return path, size end
		size = Theme.DisplaySize(base, 'INFORMATION', scale, locale)
	end
	local info = Media.InfoFont()
	if fontString:SetFont(info, size, flags or 'OUTLINE') == false then
		info = Media.FALLBACK_FONT
		fontString:SetFont(info, size, flags or 'OUTLINE')
	end
	return info, size
end

function Media.SetInfoFont(fontString, size, flags)
	local info = Media.InfoFont()
	if fontString:SetFont(info, size, flags or 'OUTLINE') == false then
		info = Media.FALLBACK_FONT
		fontString:SetFont(info, size, flags or 'OUTLINE')
	end
	return info
end
