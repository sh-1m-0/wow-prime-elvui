local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local ipairs, select, type, unpack = ipairs, select, type, unpack
local find, lower = string.find, string.lower

--WoW API
local CreateFrame = CreateFrame

--------------------------------------------------------------------------------
-- Shared Spellbook / PrimeProfessions ElvUI Skin Helpers (S.PrimeSkin)
--------------------------------------------------------------------------------

local ATLAS_TEX_MATCH = "atlastexture"
local TOOLTIP_BG_MATCH = "ui-tooltip-background"
local TOOLTIP_EDGE_MATCH = "ui-tooltip-border"
local PAPERDOLL_H_MATCH = "char-paperdoll-horizontal"

local PS = {
	ATLAS_TEX_MATCH = ATLAS_TEX_MATCH,
	COL_HEADER_BG = { 0.09, 0.09, 0.09, 0.95 },
	COL_HEADER_LINE = { 0.28, 0.28, 0.28, 0.90 },
	COL_PANEL_BG = { 0.07, 0.07, 0.07, 0.78 },
	COL_CARD_BG = { 0.09, 0.09, 0.09, 0.74 },
	COL_CARD_INNER = { 0.11, 0.11, 0.11, 0.84 },
	COL_BTN_BG = { 0.10, 0.10, 0.10, 0.88 },
	COL_BTN_HOVER = { 0.16, 0.16, 0.16, 0.92 },
	COL_ACTIVE_BG = { 0.15, 0.14, 0.10, 0.95 },
	COL_GOLD = { 1, 0.82, 0, 1 },
	COL_GOLD_LINE = { 0.85, 0.68, 0.22, 0.42 },
	COL_BAR_BG = { 0.03, 0.03, 0.03, 0.95 },
}

function PS.SkinsEnabled()
	if not E.private or not E.private.skins or not E.private.skins.blizzard then return true end
	if E.private.skins.enable == false then return false end
	if E.private.skins.blizzard.enable == false then return false end
	return true
end

function PS.IsEnabled(key)
	if not PS.SkinsEnabled() then return false end
	local p = E.private and E.private.skins and E.private.skins.prime
	if p then
		if p.enable == false then return false end
		if key and p[key] == false then return false end
	end
	return true
end

function PS.TexLower(region)
	if not region or not region.GetTexture then return "" end
	local t = region:GetTexture()
	return type(t) == "string" and lower(t) or ""
end

function PS.KillTexture(tex)
	if not tex then return end
	if tex.SetTexture then tex:SetTexture(nil) end
	if tex.SetAlpha then tex:SetAlpha(0) end
	if tex.Hide then tex:Hide() end
end

function PS.StripBackdropTextures(frame)
	if not frame then return end
	if frame.SetBackdrop then
		frame:SetBackdrop(nil)
	end
	if not frame.GetNumRegions then return end
	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r.IsObjectType and r:IsObjectType("Texture") then
			local tl = PS.TexLower(r)
			if find(tl, TOOLTIP_BG_MATCH, 1, true)
				or find(tl, TOOLTIP_EDGE_MATCH, 1, true)
				or find(tl, ATLAS_TEX_MATCH, 1, true)
				or find(tl, PAPERDOLL_H_MATCH, 1, true)
			then
				PS.KillTexture(r)
			end
		end
	end
end

function PS.StripWhiteBorders(frame, keepDivider)
	if not frame or not frame.GetNumRegions then return end
	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") then
			local tl = PS.TexLower(r)
			if find(tl, "white8x8", 1, true) then
				local w, h = r:GetSize()
				if keepDivider and w > 100 and h <= 2 and r:GetDrawLayer() == "ARTWORK" then
					r:SetVertexColor(unpack(PS.COL_HEADER_LINE))
				else
					PS.KillTexture(r)
				end
			end
		end
	end
end

function PS.HasAtlasTexture(frame)
	if not frame or not frame.GetNumRegions then return false end
	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") and find(PS.TexLower(r), ATLAS_TEX_MATCH, 1, true) then
			return true
		end
	end
	return false
end

function PS.GetButtonLabelFS(btn)
	if not btn or not btn.GetNumRegions then return nil, "" end
	for i = 1, btn:GetNumRegions() do
		local r = select(i, btn:GetRegions())
		if r and r:IsObjectType("FontString") then
			local t = r:GetText()
			if t and t ~= "" then return r, t end
		end
	end
	return nil, ""
end

function PS.CreateHeaderStrip(parent, height)
	if parent._elvHeaderBg then return end
	local bg = parent:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(E.media.blankTex)
	bg:SetVertexColor(unpack(PS.COL_HEADER_BG))
	bg:SetPoint("TOPLEFT", parent, "TOPLEFT", 1, -1)
	bg:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -1, -1)
	bg:SetHeight(height)
	parent._elvHeaderBg = bg

	local line = parent:CreateTexture(nil, "ARTWORK")
	line:SetTexture(E.media.blankTex)
	line:SetVertexColor(unpack(PS.COL_HEADER_LINE))
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", bg, "BOTTOMLEFT", 0, 0)
	line:SetPoint("TOPRIGHT", bg, "BOTTOMRIGHT", 0, 0)
	parent._elvHeaderDivider = line
end

function PS.ApplyButtonHover(btn)
	btn:HookScript("OnEnter", function(self)
		self:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
		self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
	end)
	btn:HookScript("OnLeave", function(self)
		self:SetBackdropColor(unpack(self._elvBaseBg or PS.COL_BTN_BG))
		self:SetBackdropBorderColor(unpack(self._elvBaseBorder or E.media.bordercolor))
	end)
end

function PS.SkinCloseBtn(btn, parent, xOff, yOff)
	if not btn then return end
	if not btn._elvPrimeClose then
		PS.StripBackdropTextures(btn)
		S:HandleCloseButton(btn)
		btn:SetHitRectInsets(0, 0, 0, 0)
		btn:Size(24, 24)
		btn._elvPrimeClose = true
	end
	if parent and xOff and yOff then
		btn:ClearAllPoints()
		btn:Point("TOPRIGHT", parent, "TOPRIGHT", xOff, yOff)
	end
end

function PS.SkinScrollBarSafe(sb)
	if not sb or sb._elvPrimeSB then return end
	sb._elvPrimeSB = true
	local name = sb:GetName()
	if name then
		for _, suffix in ipairs({ "BG", "Top", "Bottom", "Middle", "Track" }) do
			local reg = _G[name .. suffix]
			if reg then PS.KillTexture(reg) end
		end
	end
	S:HandleScrollBar(sb)
	if sb.backdrop then
		sb.backdrop:SetBackdropColor(unpack(PS.COL_BAR_BG))
	end
end

function PS.SkinCheckBoxClean(cb)
	if not cb or cb._elvPrimeCB then return end
	cb._elvPrimeCB = true
	S:HandleCheckBox(cb, true)
	cb:Size(16, 16)
	if cb.GetNumRegions then
		for i = 1, cb:GetNumRegions() do
			local r = select(i, cb:GetRegions())
			if r and r:IsObjectType("FontString") then
				local txt = r:GetText()
				if txt and txt ~= "" then
					r:ClearAllPoints()
					r:Point("LEFT", cb, "RIGHT", 6, 0)
				end
			end
		end
	end
end

function PS.SkinAtlasButton(btn)
	if not btn or btn._elvPrimeBtn then return end
	btn._elvPrimeBtn = true
	PS.StripBackdropTextures(btn)
	if btn.SetNormalTexture then btn:SetNormalTexture("") end
	if btn.SetPushedTexture then btn:SetPushedTexture("") end
	if btn.SetDisabledTexture then btn:SetDisabledTexture("") end
	if btn.SetHighlightTexture then btn:SetHighlightTexture("") end
	btn:SetTemplate("Default")
	btn:SetBackdropColor(unpack(PS.COL_BTN_BG))
	PS.ApplyButtonHover(btn)
end

function PS.SkinPrimeButton(btn, isPrimary)
	if not btn or btn._elvPrimeToggleBtn then return end
	btn._elvPrimeToggleBtn = true
	PS.StripBackdropTextures(btn)
	if btn.SetNormalTexture then btn:SetNormalTexture("") end
	if btn.SetPushedTexture then btn:SetPushedTexture("") end
	if btn.SetDisabledTexture then btn:SetDisabledTexture("") end
	if btn.SetHighlightTexture then btn:SetHighlightTexture("") end
	btn:SetTemplate("Default")

	local baseBg = isPrimary and PS.COL_ACTIVE_BG or PS.COL_BTN_BG
	local baseBorder = isPrimary and PS.COL_GOLD_LINE or E.media.bordercolor
	btn._elvBaseBg = baseBg
	btn._elvBaseBorder = baseBorder
	btn:SetBackdropColor(unpack(baseBg))
	btn:SetBackdropBorderColor(unpack(baseBorder))

	btn:HookScript("OnEnter", function(self)
		if not self._elvToggleActive then
			self:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
			self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
		end
	end)
	btn:HookScript("OnLeave", function(self)
		if self._elvToggleActive then
			self:SetBackdropColor(unpack(PS.COL_ACTIVE_BG))
			self:SetBackdropBorderColor(unpack(PS.COL_GOLD))
		else
			self:SetBackdropColor(unpack(self._elvBaseBg or PS.COL_BTN_BG))
			self:SetBackdropBorderColor(unpack(self._elvBaseBorder or E.media.bordercolor))
		end
	end)
end

function PS.SetPrimeToggleState(btn, active)
	if not btn or not btn._elvPrimeToggleBtn then return end
	btn._elvToggleActive = active and true or false
	if active then
		btn:SetBackdropColor(unpack(PS.COL_ACTIVE_BG))
		btn:SetBackdropBorderColor(unpack(PS.COL_GOLD))
		if btn._elvActiveBar then btn._elvActiveBar:Show() end
	else
		btn:SetBackdropColor(unpack(btn._elvBaseBg or PS.COL_BTN_BG))
		btn:SetBackdropBorderColor(unpack(btn._elvBaseBorder or E.media.bordercolor))
		if btn._elvActiveBar then btn._elvActiveBar:Hide() end
	end
end

function PS.AddActiveBar(btn)
	if not btn or btn._elvActiveBar then return end
	local bar = btn:CreateTexture(nil, "OVERLAY")
	bar:SetTexture(E.media.blankTex)
	bar:SetVertexColor(unpack(PS.COL_GOLD))
	bar:SetHeight(2)
	bar:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 1, 1)
	bar:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
	bar:Hide()
	btn._elvActiveBar = bar
end

function PS.SkinStatusBarContainer(bar)
	if not bar or bar._elvPrimeBar then return end
	bar._elvPrimeBar = true
	bar:SetStatusBarTexture(E.media.normTex)
	local container = bar:GetParent()
	if container and not container._elvPrimeBarWrap then
		container._elvPrimeBarWrap = true
		PS.StripBackdropTextures(container)
		container:SetTemplate("Default")
		container:SetBackdropColor(unpack(PS.COL_BAR_BG))
		bar:ClearAllPoints()
		bar:SetInside(container, 1, 1)
	end
end

function PS.SkinSectionHeader(hdr, shiftLeftMin, shiftLeftMax, targetLeftX)
	if not hdr or hdr._elvPrimeSecHdr then return end
	hdr._elvPrimeSecHdr = true
	PS.StripBackdropTextures(hdr)
	if hdr.SetNormalTexture then hdr:SetNormalTexture("") end
	if hdr.SetPushedTexture then hdr:SetPushedTexture("") end
	if hdr.SetHighlightTexture then hdr:SetHighlightTexture("") end
	hdr:SetTemplate("Default")
	hdr:SetBackdropColor(0.12, 0.12, 0.12, 0.92)

	local accent = hdr:CreateTexture(nil, "OVERLAY")
	accent:SetTexture(E.media.blankTex)
	accent:SetVertexColor(unpack(PS.COL_GOLD_LINE))
	accent:SetHeight(1)
	accent:SetPoint("BOTTOMLEFT", hdr, "BOTTOMLEFT", 1, 1)
	accent:SetPoint("BOTTOMRIGHT", hdr, "BOTTOMRIGHT", -1, 1)

	if shiftLeftMin then
		for i = 1, hdr:GetNumRegions() do
			local r = select(i, hdr:GetRegions())
			if r and r:IsObjectType("FontString") then
				local p, _, _, x = r:GetPoint(1)
				local nx = tonumber(x) or 0
				if p == "LEFT" and nx >= shiftLeftMin and (not shiftLeftMax or nx <= shiftLeftMax) then
					r:ClearAllPoints()
					r:Point("LEFT", hdr, "LEFT", targetLeftX or 10, 0)
				end
			end
		end
	end
end

S.PrimeSkin = PS

--------------------------------------------------------------------------------
-- CustomAutoAbsorbCfg ("Авто-поглощение" Side Panel)
--------------------------------------------------------------------------------

local TARGET_FRAME_WIDTH = 420
local TARGET_BUTTON_WIDTH = 372
local MAX_TEXT_WIDTH = 370

local function SkinAutoAbsorbChildren(frame, isRoot)
	if not frame then return end

	if frame.GetRegions then
		for _, region in ipairs({ frame:GetRegions() }) do
			if region and region.IsObjectType and region:IsObjectType("FontString") then
				if region:GetStringWidth() > MAX_TEXT_WIDTH then
					region:SetWidth(MAX_TEXT_WIDTH)
					region:SetJustifyH("LEFT")
				end
			end
		end
	end

	if not frame.GetChildren then return end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child and child.GetObjectType then
			local otype = child:GetObjectType()
			if otype == "CheckButton" then
				PS.SkinCheckBoxClean(child)
			elseif otype == "Button" then
				local w, h = child:GetSize()
				local txt = child.GetText and child:GetText()
				local hasText = txt and txt ~= ""
				if not hasText and child.GetRegions then
					for _, r in ipairs({ child:GetRegions() }) do
						if r and r:IsObjectType("FontString") and r:GetText() and r:GetText() ~= "" then
							hasText = true
							break
						end
					end
				end

				if isRoot and not hasText and w <= 30 and h <= 30 then
					PS.SkinCloseBtn(child, frame, -8, -8)
				else
					if w >= 250 then
						child:SetWidth(TARGET_BUTTON_WIDTH)
					end
					if not child._elvAbsorbBtn then
						child._elvAbsorbBtn = true
						PS.StripBackdropTextures(child)
						S:HandleButton(child)
						child:SetBackdropColor(unpack(PS.COL_BTN_BG))
					end
				end
			elseif otype == "Frame" then
				local bd = child.GetBackdrop and child:GetBackdrop()
				if bd and not child._elvAbsorbCard then
					child._elvAbsorbCard = true
					PS.StripBackdropTextures(child)
					child:SetTemplate("Default")
					child:SetBackdropColor(unpack(PS.COL_CARD_BG))
				end
				SkinAutoAbsorbChildren(child, false)
			end
		end
	end
end

function PS.ApplyAutoAbsorbSkin(frame)
	if not frame or not PS.IsEnabled("autoAbsorb") then return end

	frame:SetWidth(TARGET_FRAME_WIDTH)

	if PS.SkinsEnabled() and not frame._elvAbsorbMain then
		frame._elvAbsorbMain = true
		PS.StripBackdropTextures(frame)
		frame:SetTemplate("Transparent")
		PS.CreateHeaderStrip(frame, 38)

		for i = 1, frame:GetNumRegions() do
			local r = select(i, frame:GetRegions())
			if r and r:IsObjectType("FontString") and r:GetText() == "Авто-поглощение" then
				r:ClearAllPoints()
				r:Point("LEFT", frame, "TOPLEFT", 16, -20)
				break
			end
		end
	end

	SkinAutoAbsorbChildren(frame, true)

	if not frame.__elvuiAbsorbHooked then
		frame:HookScript("OnShow", function(self)
			self:SetWidth(TARGET_FRAME_WIDTH)
			SkinAutoAbsorbChildren(self, true)
		end)
		frame.__elvuiAbsorbHooked = true
	end
end

local function LoadSkin()
	if not PS.IsEnabled("autoAbsorb") then return end
	if _G.CustomAutoAbsorbCfg then
		PS.ApplyAutoAbsorbSkin(_G.CustomAutoAbsorbCfg)
		return
	end

	-- Zero-flash instant watcher for CustomAutoAbsorbCfg
	local watcher = CreateFrame("Frame")
	local function Check()
		if _G.CustomAutoAbsorbCfg then
			PS.ApplyAutoAbsorbSkin(_G.CustomAutoAbsorbCfg)
			watcher:UnregisterAllEvents()
			watcher:SetScript("OnUpdate", nil)
			watcher:SetScript("OnEvent", nil)
			watcher:Hide()
		end
	end
	watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
	watcher:RegisterEvent("ADDON_LOADED")
	watcher:SetScript("OnEvent", Check)
	watcher:SetScript("OnUpdate", Check)
end

S:AddCallback("Prime_AutoAbsorb", LoadSkin)
