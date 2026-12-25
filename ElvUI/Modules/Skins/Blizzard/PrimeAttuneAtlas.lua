local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")
local PS = S and S.PrimeSkin
if not PS then return end

--Lua functions
local _G = _G
local select, unpack = select, unpack
local find = string.find
local abs = math.abs

--WoW API
local CreateFrame = CreateFrame
local hooksecurefunc = hooksecurefunc

local COL_BORDER       = { 0.24, 0.24, 0.24, 0.90 }
local COL_HOVER_BORDER = { 0.58, 0.48, 0.22, 0.95 }
local COL_STRIPE_BG    = { 0.11, 0.11, 0.11, 0.65 }
local EXTRA_W          = 76

local function MuteTex(r)
	if not r then return end
	r:SetTexture(nil)
	r:SetAlpha(0)
	r:Hide()
	r.SetTexture = E.noop
	r.SetAlpha = E.noop
	r.Show = E.noop
end

local function IsWhite8x8(r)
	return find(PS.TexLower(r), "white8x8", 1, true) ~= nil
end

local function IsAtlasTex(r)
	return find(PS.TexLower(r), "peark\\atlastexture", 1, true) ~= nil
		or find(PS.TexLower(r), "peark/atlastexture", 1, true) ~= nil
end

local function IsIconTex(r)
	local tl = PS.TexLower(r)
	return find(tl, "icons\\", 1, true) ~= nil or find(tl, "icons/", 1, true) ~= nil
end

local function GetMainLabel(btn)
	if not btn or not btn.GetNumRegions then return nil end
	for i = 1, btn:GetNumRegions() do
		local r = select(i, btn:GetRegions())
		if r and r:IsObjectType("FontString") then
			local t = r:GetText()
			if t and t ~= "" then return r end
		end
	end
	return nil
end

local function StripBoxLines(frame)
	if not frame or not frame.GetNumRegions then return end
	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") and IsWhite8x8(r) then
			local layer = r:GetDrawLayer()
			local w, h = r:GetSize()
			if layer == "OVERLAY" and (w <= 2 or h <= 2) then
				MuteTex(r)
			elseif layer == "BACKGROUND" and w <= 16 and h <= 16 then
				MuteTex(r)
			end
		end
	end
end

local function SkinStatusBarClean(bar)
	if not bar or bar._elvAaBar then return end
	bar._elvAaBar = true
	bar:SetStatusBarTexture(E.media.normTex)
	local sbTex = bar:GetStatusBarTexture()
	for i = 1, bar:GetNumRegions() do
		local r = select(i, bar:GetRegions())
		if r and r ~= sbTex and r:IsObjectType("Texture") then
			local layer = r:GetDrawLayer()
			local w, h = r:GetSize()
			if layer == "BACKGROUND" then
				r:SetTexture(E.media.blankTex)
				r:SetVertexColor(unpack(PS.COL_BAR_BG))
			elseif layer == "OVERLAY" and (w <= 2 or h <= 2) then
				r:SetTexture(E.media.blankTex)
				r:SetVertexColor(0.26, 0.26, 0.26, 0.90)
			end
		end
	end
end

-- Buttons with 3-slice AtlasTexture (main tabs, filter toggles, action buttons)
local function IsToggleStyleButton(btn, w, h)
	if h >= 23 and h <= 30 and w >= 70 then
		local fs = GetMainLabel(btn)
		if fs then
			local t = fs:GetText() or ""
			if t == "Коллекция" or t == "Прогресс и бонусы" or t == "Награды"
				or t == "Не собрано" or t == "Поглощено" or t == "Все" or t == "Слежу"
			then
				return true
			end
		end
	end
	return false
end

local function UpdateToggleVisual(btn)
	if not btn or not btn._elvAaToggle then return end
	local fs = btn._elvLabelFS
	local active = false
	if fs then
		local r, g, b = fs:GetTextColor()
		-- Active tab/filter in AttuneAtlas uses bright white text; inactive uses warm gold/grey
		if r and g and b and r > 0.90 and g > 0.90 and b > 0.85 then
			active = true
		end
	end
	local state = active and 1 or (btn._elvHover and 2 or 3)
	if btn._elvState == state then return end
	btn._elvState = state

	if state == 1 then
		btn:SetBackdropColor(unpack(PS.COL_ACTIVE_BG))
		btn:SetBackdropBorderColor(unpack(PS.COL_GOLD))
		if btn._activeBar then btn._activeBar:Show() end
	elseif state == 2 then
		btn:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
		btn:SetBackdropBorderColor(unpack(COL_HOVER_BORDER))
		if btn._activeBar then btn._activeBar:Hide() end
	else
		btn:SetBackdropColor(unpack(PS.COL_BTN_BG))
		btn:SetBackdropBorderColor(unpack(COL_BORDER))
		if btn._activeBar then btn._activeBar:Hide() end
	end
end

local function SkinAtlasActionOrToggle(btn)
	if not btn or btn._elvAaBtn then return end
	btn._elvAaBtn = true

	local w, h = btn:GetSize()
	for i = 1, btn:GetNumRegions() do
		local r = select(i, btn:GetRegions())
		if r and r:IsObjectType("Texture") and IsAtlasTex(r) then
			MuteTex(r)
		end
	end

	btn:SetTemplate("Default")
	local isToggle = IsToggleStyleButton(btn, w, h)
	if isToggle then
		btn._elvAaToggle = true
		btn._elvLabelFS = GetMainLabel(btn)
		PS.AddActiveBar(btn)
		if btn._elvLabelFS then
			hooksecurefunc(btn._elvLabelFS, "SetTextColor", function()
				UpdateToggleVisual(btn)
			end)
		end
		btn:HookScript("OnEnter", function(self)
			self._elvHover = true
			UpdateToggleVisual(self)
		end)
		btn:HookScript("OnLeave", function(self)
			self._elvHover = nil
			UpdateToggleVisual(self)
		end)
		UpdateToggleVisual(btn)
	else
		btn:SetBackdropColor(unpack(PS.COL_BTN_BG))
		btn:SetBackdropBorderColor(unpack(COL_BORDER))
		btn:HookScript("OnEnter", function(self)
			self:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
			self:SetBackdropBorderColor(unpack(PS.COL_GOLD))
		end)
		btn:HookScript("OnLeave", function(self)
			self:SetBackdropColor(unpack(PS.COL_BTN_BG))
			self:SetBackdropBorderColor(unpack(COL_BORDER))
		end)
	end
end

local function NormalizeZoneRowFonts(btn)
	local labelFS, countFS
	for i = 1, btn:GetNumRegions() do
		local r = select(i, btn:GetRegions())
		if r and r:IsObjectType("FontString") then
			if not labelFS then
				labelFS = r
			else
				countFS = r
			end
		end
	end

	-- Identify which FontString is the right-aligned counter vs left-aligned zone name
	if labelFS and countFS then
		local j1 = labelFS:GetJustifyH()
		local j2 = countFS:GetJustifyH()
		if j1 == "RIGHT" and j2 ~= "RIGHT" then
			labelFS, countFS = countFS, labelFS
		end
	end

	local function LockFont(fs, maxW)
		if not fs or fs._elvFontLocked then return end
		fs._elvFontLocked = true
		local fontPath, _, fontFlags = fs:GetFont()
		fontPath = fontPath or STANDARD_TEXT_FONT
		local function Apply()
			if fs._elvApplyingFont then return end
			fs._elvApplyingFont = true
			fs:SetFont(fontPath, 12, fontFlags)
			if maxW then fs:SetWidth(maxW) end
			if fs.SetWordWrap then fs:SetWordWrap(false) end
			fs._elvApplyingFont = nil
		end
		Apply()
		hooksecurefunc(fs, "SetFont", Apply)
		hooksecurefunc(fs, "SetText", Apply)
	end

	if labelFS then LockFont(labelFS, 192) end
	if countFS then LockFont(countFS, nil) end
end

local function SkinZoneRow(btn)
	if not btn or btn._elvAaZoneRow then return end
	btn._elvAaZoneRow = true

	btn:SetWidth(216 + EXTRA_W)
	NormalizeZoneRowFonts(btn)

	for i = 1, btn:GetNumRegions() do
		local r = select(i, btn:GetRegions())
		if r and r:IsObjectType("Texture") then
			local layer = r:GetDrawLayer()
			local rw, rh = r:GetSize()
			if IsAtlasTex(r) then
				-- Keep the 12x12 expand/collapse arrow on OVERLAY
				if layer == "OVERLAY" and rw <= 16 and rh <= 16 then
					-- keep arrow
				else
					MuteTex(r)
				end
			elseif IsWhite8x8(r) then
				if layer == "OVERLAY" and (rw <= 2 or rh <= 2) then
					r:SetVertexColor(0.22, 0.22, 0.22, 0.75)
				elseif layer == "BACKGROUND" then
					r:SetVertexColor(unpack(PS.COL_CARD_BG))
				end
			end
		end
	end

	local bg = btn:CreateTexture(nil, "BACKGROUND", nil, -2)
	bg:SetTexture(E.media.blankTex)
	bg:SetVertexColor(0.10, 0.10, 0.10, 0.65)
	bg:SetAllPoints(btn)
	btn._elvRowBg = bg

	btn:HookScript("OnEnter", function(self)
		if self._elvRowBg then self._elvRowBg:SetVertexColor(unpack(PS.COL_BTN_HOVER)) end
	end)
	btn:HookScript("OnLeave", function(self)
		if self._elvRowBg then self._elvRowBg:SetVertexColor(0.10, 0.10, 0.10, 0.65) end
	end)
end

local function SkinItemRow(btn)
	if not btn or btn._elvAaItemRow then return end
	btn._elvAaItemRow = true

	for i = 1, btn:GetNumRegions() do
		local r = select(i, btn:GetRegions())
		if r and r:IsObjectType("Texture") and IsWhite8x8(r) then
			local layer = r:GetDrawLayer()
			local rw, rh = r:GetSize()
			if layer == "BACKGROUND" then
				r:SetVertexColor(unpack(PS.COL_CARD_BG))
			elseif layer == "OVERLAY" and (rw <= 2 or rh <= 2) then
				r:SetVertexColor(0.20, 0.20, 0.20, 0.85)
			end
		end
	end

	btn:HookScript("OnEnter", function(self)
		for i = 1, self:GetNumRegions() do
			local r = select(i, self:GetRegions())
			if r and r:IsObjectType("Texture") and IsWhite8x8(r) and r:GetDrawLayer() == "OVERLAY" then
				local rw, rh = r:GetSize()
				if rw <= 2 or rh <= 2 then r:SetVertexColor(unpack(COL_HOVER_BORDER)) end
			end
		end
	end)
	btn:HookScript("OnLeave", function(self)
		for i = 1, self:GetNumRegions() do
			local r = select(i, self:GetRegions())
			if r and r:IsObjectType("Texture") and IsWhite8x8(r) and r:GetDrawLayer() == "OVERLAY" then
				local rw, rh = r:GetSize()
				if rw <= 2 or rh <= 2 then r:SetVertexColor(0.20, 0.20, 0.20, 0.85) end
			end
		end
	end)
end

local function SkinIconBox(frame)
	if not frame or frame._elvAaIconBox then return end
	frame._elvAaIconBox = true
	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") then
			if IsIconTex(r) or (r:GetDrawLayer() == "ARTWORK" and not IsWhite8x8(r)) then
				r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			elseif IsWhite8x8(r) then
				local rw, rh = r:GetSize()
				if r:GetDrawLayer() == "OVERLAY" and (rw <= 2 or rh <= 2) then
					r:SetVertexColor(0.28, 0.28, 0.28, 0.95)
				elseif r:GetDrawLayer() == "BACKGROUND" then
					r:SetVertexColor(0.04, 0.04, 0.04, 0.95)
				end
			end
		end
	end
end

local function SkinSectionHdr(frame)
	if not frame or frame._elvAaSecHdr then return end
	frame._elvAaSecHdr = true
	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") and IsAtlasTex(r) then
			MuteTex(r)
		end
	end
	local bg = frame:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(E.media.blankTex)
	bg:SetVertexColor(0.11, 0.11, 0.11, 0.94)
	bg:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
	bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)

	local line = frame:CreateTexture(nil, "ARTWORK")
	line:SetTexture(E.media.blankTex)
	line:SetVertexColor(unpack(PS.COL_GOLD_LINE))
	line:SetHeight(1)
	line:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 0)
	line:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 0)
end

local function HasRegionMatch(frame, checkFn)
	if not frame or not frame.GetNumRegions then return false end
	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") and checkFn(r) then
			return true
		end
	end
	return false
end

local function SkinTree(root, mainFrame, depth)
	if not root or depth > 6 or not root.GetNumChildren then return end
	for i = 1, root:GetNumChildren() do
		local c = select(i, root:GetChildren())
		if c then
			local ot = c:GetObjectType()
			local w, h = c:GetSize()

			if ot == "StatusBar" then
				SkinStatusBarClean(c)
			elseif ot == "ScrollFrame" then
				if c:GetName() == "AttuneAtlasZScroll" and not c._elvAaWiden then
					c._elvAaWiden = true
					c:SetWidth(218 + EXTRA_W)
				end
			elseif ot == "Slider" then
				if not c._elvAaSlider then
					c._elvAaSlider = true
					for j = 1, c:GetNumRegions() do
						local r = select(j, c:GetRegions())
						if r and r:IsObjectType("Texture") and r:GetDrawLayer() == "OVERLAY" then
							r:SetVertexColor(0.75, 0.62, 0.26, 0.85)
						end
					end
				end
			elseif ot == "Button" then
				-- Close button (32x32 top-right of mainFrame)
				if c:GetParent() == mainFrame and abs(w - 32) <= 2 and abs(h - 32) <= 2 and HasRegionMatch(c, IsAtlasTex) then
					if not c._elvAaClose then
						c._elvAaClose = true
						for j = 1, c:GetNumRegions() do
							local r = select(j, c:GetRegions())
							if r and r:IsObjectType("Texture") then MuteTex(r) end
						end
						PS.SkinCloseBtn(c, mainFrame, -6, -6)
					end
				-- Zone list rows (216x20)
				elseif abs(h - 20) <= 2 and w >= 180 and w <= 240 then
					SkinZoneRow(c)
				-- Item list rows (376x31)
				elseif abs(h - 31) <= 3 and w >= 300 and w <= 420 then
					SkinItemRow(c)
				-- Any AtlasTexture button (main tabs, filter buttons, <, >, На карте, Маршрут, etc.)
				elseif HasRegionMatch(c, IsAtlasTex) then
					SkinAtlasActionOrToggle(c)
				end
			elseif ot == "Frame" then
				-- Small icon frames (26x26, 30x30, 64x64)
				if w >= 20 and w <= 68 and abs(w - h) <= 2 and HasRegionMatch(c, IsWhite8x8) then
					SkinIconBox(c)
				-- Section headers (height 24 with AtlasTexture)
				elseif abs(h - 24) <= 2 and w >= 120 and HasRegionMatch(c, IsAtlasTex) then
					if abs(w - 232) <= 4 then
						c:SetWidth(232 + EXTRA_W)
					end
					SkinSectionHdr(c)
				-- Search box container (260x28)
				elseif abs(w - 260) <= 6 and abs(h - 28) <= 3 and HasRegionMatch(c, IsWhite8x8) then
					if not c._elvAaSearch then
						c._elvAaSearch = true
						StripBoxLines(c)
						c:SetTemplate("Default")
						c:SetBackdropColor(unpack(PS.COL_BAR_BG))
						c:SetBackdropBorderColor(unpack(COL_BORDER))
						for j = 1, c:GetNumChildren() do
							local eb = select(j, c:GetChildren())
							if eb and eb:IsObjectType("EditBox") then
								eb:HookScript("OnEditFocusGained", function()
									c:SetBackdropBorderColor(unpack(PS.COL_GOLD))
								end)
								eb:HookScript("OnEditFocusLost", function()
									c:SetBackdropBorderColor(unpack(COL_BORDER))
								end)
							end
						end
					end
				-- Panel boxes (stats bar, 3 columns, progress panels, model box, etc.)
				elseif w >= 150 and h >= 36 and w < 960 and HasRegionMatch(c, IsWhite8x8) then
					if not c._elvAaPanel then
						c._elvAaPanel = true
						-- Widen stats bar (932x46) and Zones column (232x400) together with main frame
						if abs(w - 932) <= 4 and abs(h - 46) <= 4 then
							c:SetWidth(932 + EXTRA_W)
						elseif abs(w - 232) <= 4 and abs(h - 400) <= 4 then
							c:SetWidth(232 + EXTRA_W)
						end
						StripBoxLines(c)
						c:SetTemplate("Default")
						c:SetBackdropColor(unpack(PS.COL_PANEL_BG))
						c:SetBackdropBorderColor(unpack(COL_BORDER))
						-- Dim alternating stat table rows softly
						for j = 1, c:GetNumRegions() do
							local r = select(j, c:GetRegions())
							if r and r:IsObjectType("Texture") and IsWhite8x8(r) and r:GetDrawLayer() == "BACKGROUND" then
								local rw, rh = r:GetSize()
								if rh >= 16 and rh <= 24 then
									r:SetVertexColor(unpack(COL_STRIPE_BG))
								end
							end
						end
					end
				end
			end

			if ot ~= "Slider" and ot ~= "EditBox" and ot ~= "DressUpModel" then
				SkinTree(c, mainFrame, depth + 1)
			end
		end
	end
end

local function RefreshAllToggles(root, depth)
	if not root or depth > 4 or not root.GetNumChildren then return end
	for i = 1, root:GetNumChildren() do
		local c = select(i, root:GetChildren())
		if c then
			if c._elvAaToggle then
				UpdateToggleVisual(c)
			end
			if c.GetNumChildren and c:GetNumChildren() > 0 then
				RefreshAllToggles(c, depth + 1)
			end
		end
	end
end

local function SkinAttuneAtlasFrame(frame)
	if not frame or not PS.IsEnabled("primeAttuneAtlas") then return end
	if frame._elvAaSkinned then return end
	frame._elvAaSkinned = true

	-- Mute main AtlasTexture backdrop & color title
	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") and IsAtlasTex(r) then
			MuteTex(r)
		elseif r and r:IsObjectType("FontString") then
			local t = r:GetText() or ""
			if t == "Атлас поглощения" then
				r:SetTextColor(unpack(PS.COL_GOLD))
			end
		end
	end

	PS.StripBackdropTextures(frame)
	frame:SetWidth(980 + EXTRA_W)
	frame:SetTemplate("Transparent")
	PS.CreateHeaderStrip(frame, 46)

	-- Widen full-size page containers (980x644) so right-anchored elements (e.g. search box) follow
	for i = 1, frame:GetNumChildren() do
		local ch = select(i, frame:GetChildren())
		if ch and ch:IsObjectType("Frame") then
			local cw, chh = ch:GetSize()
			if abs(cw - 980) <= 4 and abs(chh - 644) <= 4 then
				ch:SetWidth(980 + EXTRA_W)
			end
		end
	end

	SkinTree(frame, frame, 0)
	RefreshAllToggles(frame, 0)

	frame:HookScript("OnShow", function(self)
		SkinTree(self, self, 0)
		RefreshAllToggles(self, 0)
	end)

	-- Also hook OnShow on sub-pages (tabs 2 & 3) and watch for lazily created filter popups
	local lastChildren = frame:GetNumChildren()
	for i = 1, lastChildren do
		local ch = select(i, frame:GetChildren())
		if ch and ch:IsObjectType("Frame") then
			ch:HookScript("OnShow", function()
				SkinTree(frame, frame, 0)
				RefreshAllToggles(frame, 0)
			end)
		end
	end

	frame:HookScript("OnUpdate", function(self)
		local nc = self:GetNumChildren()
		if nc ~= lastChildren then
			lastChildren = nc
			SkinTree(self, self, 0)
			RefreshAllToggles(self, 0)
		end
	end)
end

local function LoadSkin()
	if not PS.IsEnabled("primeAttuneAtlas") then return end

	if _G.AttuneAtlasFrame then
		SkinAttuneAtlasFrame(_G.AttuneAtlasFrame)
		return
	end

	-- Zero-flash synchronous watcher: catches AttuneAtlasFrame on the very frame it is created
	local watcher = CreateFrame("Frame")
	watcher:SetScript("OnUpdate", function(self)
		local f = _G.AttuneAtlasFrame
		if f then
			SkinAttuneAtlasFrame(f)
			self:SetScript("OnUpdate", nil)
			self:Hide()
		end
	end)
end

S:AddCallback("Skin_PrimeAttuneAtlas", LoadSkin)
