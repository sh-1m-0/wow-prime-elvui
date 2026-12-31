local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")
local PS = S and S.PrimeSkin
if not PS then return end

--Lua functions
local _G = _G
local ipairs, select, unpack = ipairs, select, unpack
local find = string.find
local sin = math.sin

--WoW API
local CreateFrame = CreateFrame
local GetTime = GetTime
local hooksecurefunc = hooksecurefunc

local PERKS_W = 900
local PERKS_H = 726

local function StyleCategoryTabs(frame)
	local tabs = {}
	for i = 1, 6 do
		local tab = _G["PearkCategoryButton" .. i]
		if tab then
			tabs[#tabs + 1] = tab
		end
	end
	if #tabs == 0 then return end

	local tabW = 138
	local tabH = 28
	local gap = 8
	local totalW = (#tabs * tabW) + ((#tabs - 1) * gap)
	local startX = -totalW / 2

	local function PlaceTab(tab, idx)
		if tab._elvPlacing then return end
		tab._elvPlacing = true
		tab:Size(tabW, tabH)
		tab:ClearAllPoints()
		tab:Point("TOPLEFT", frame, "TOP", startX + (idx - 1) * (tabW + gap), -46)
		tab._elvPlacing = nil
	end

	local function RefreshTabHighlight()
		for idx, tab in ipairs(tabs) do
			PlaceTab(tab, idx)
			local active = false
			if tab._elvLabel then
				local r, g = tab._elvLabel:GetTextColor()
				if (g and r and g > 0.65 and r < 0.45) or (r and g and r > 0.95 and g > 0.75 and g < 0.90) then
					active = true
				end
			end
			if not active and tab._elvSelTex and tab._elvSelTex:IsShown() then
				active = true
			end
			tab._elvIsActive = active
			if active then
				tab:SetBackdropColor(unpack(PS.COL_ACTIVE_BG))
				tab:SetBackdropBorderColor(unpack(PS.COL_GOLD))
				if tab._elvActiveBar then tab._elvActiveBar:Show() end
			else
				tab:SetBackdropColor(unpack(PS.COL_BTN_BG))
				tab:SetBackdropBorderColor(unpack(E.media.bordercolor))
				if tab._elvActiveBar then tab._elvActiveBar:Hide() end
			end
		end
	end

	for idx, tab in ipairs(tabs) do
		if not tab._elvPerksTab then
			tab._elvPerksTab = true
			local iconTex, labelFS, selTex
			local atlasSeen = 0
			for i = 1, tab:GetNumRegions() do
				local r = select(i, tab:GetRegions())
				if r then
					if r:IsObjectType("FontString") then
						labelFS = r
					elseif r:IsObjectType("Texture") then
						local tl = PS.TexLower(r)
						if find(tl, PS.ATLAS_TEX_MATCH, 1, true) then
							atlasSeen = atlasSeen + 1
							if atlasSeen == 2 then
								selTex = r
							end
							PS.KillTexture(r)
						elseif find(tl, "icons", 1, true) then
							iconTex = r
						end
					end
				end
			end

			tab._elvLabel = labelFS
			tab._elvSelTex = selTex
			if tab.SetNormalTexture then tab:SetNormalTexture("") end
			if tab.SetPushedTexture then tab:SetPushedTexture("") end
			if tab.SetHighlightTexture then tab:SetHighlightTexture("") end
			tab:SetTemplate("Default")
			tab:SetBackdropColor(unpack(PS.COL_BTN_BG))
			PS.AddActiveBar(tab)

			if iconTex then
				iconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				iconTex:Size(18, 18)
				iconTex:ClearAllPoints()
				iconTex:Point("LEFT", tab, "LEFT", 7, 0)
			end
			if labelFS then
				labelFS:ClearAllPoints()
				if iconTex then
					labelFS:Point("LEFT", iconTex, "RIGHT", 5, 0)
				else
					labelFS:Point("LEFT", tab, "LEFT", 6, 0)
				end
				labelFS:Point("RIGHT", tab, "RIGHT", -5, 0)
				labelFS:SetJustifyH("CENTER")
			end

			local myIdx = idx
			hooksecurefunc(tab, "SetPoint", function(self)
				PlaceTab(self, myIdx)
			end)
			hooksecurefunc(tab, "SetWidth", function(self, w)
				if not self._elvPlacing and w ~= tabW then
					PlaceTab(self, myIdx)
				end
			end)

			tab:HookScript("OnEnter", function(self)
				if not self._elvIsActive then
					self:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
					self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				end
			end)
			tab:HookScript("OnLeave", RefreshTabHighlight)
			tab:HookScript("OnClick", function()
				E:Delay(0.01, RefreshTabHighlight)
			end)
		end

		PlaceTab(tab, idx)
	end

	frame._elvRefreshTabs = RefreshTabHighlight
	RefreshTabHighlight()
end

local function SkinHeaderToggleButton(btn, width, height)
	if not btn then return end
	if not btn._elvPerksHeaderBtn then
		btn._elvPerksHeaderBtn = true
		local iconTex, labelFS
		for i = 1, btn:GetNumRegions() do
			local r = select(i, btn:GetRegions())
			if r then
				if r:IsObjectType("FontString") then
					labelFS = r
				elseif r:IsObjectType("Texture") then
					local tl = PS.TexLower(r)
					if find(tl, "pearkicon_", 1, true) then
						iconTex = r
					elseif find(tl, "buttonhilight", 1, true) then
						r:SetTexture(E.Media.Textures.Highlight)
						r:SetVertexColor(1, 1, 1, 0.12)
					end
				end
			end
		end

		PS.StripBackdropTextures(btn)
		btn:SetTemplate("Default")
		btn:SetBackdropColor(unpack(PS.COL_BTN_BG))
		PS.ApplyButtonHover(btn)

		if iconTex then
			iconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			iconTex:Size(18, 18)
			iconTex:ClearAllPoints()
			iconTex:Point("LEFT", btn, "LEFT", 5, 0)
		end
		if labelFS then
			labelFS:ClearAllPoints()
			if iconTex then
				labelFS:Point("LEFT", iconTex, "RIGHT", 6, 0)
			else
				labelFS:Point("LEFT", btn, "LEFT", 6, 0)
			end
			labelFS:Point("RIGHT", btn, "RIGHT", -6, 0)
			labelFS:SetJustifyH("LEFT")
		end
	end
	btn:Size(width, height)
end

-- Shared synchronized pulse driver for all active/leveled perk rows
local skinnedPerkRows = {}
local pulseDriverHooked = false

local function EnsureRowPulseDriver()
	if pulseDriverHooked or not _G.PearkSpellListFrame then return end
	pulseDriverHooked = true
	local accum = 0
	_G.PearkSpellListFrame:HookScript("OnUpdate", function(_, dt)
		accum = accum + dt
		if accum < 0.03 then return end
		accum = 0
		local wave = 0.5 + 0.5 * sin(GetTime() * 2.4)
		local fillAlpha = 0.05 + 0.09 * wave
		local borderMix = 0.35 + 0.65 * wave
		local gr, gg, gb = PS.COL_GOLD[1], PS.COL_GOLD[2], PS.COL_GOLD[3]
		local br, bg, bb = unpack(E.media.bordercolor)

		for _, btn in ipairs(skinnedPerkRows) do
			if btn:IsShown() then
				local ov = btn._elvOrigOverlay
				local glow = btn._elvSyncGlow
				if ov and ov:IsShown() then
					if glow then
						glow:SetVertexColor(gr, gg, gb, fillAlpha)
						glow:Show()
					end
					if not btn._elvHovered then
						btn:SetBackdropBorderColor(
							br + (gr - br) * borderMix,
							bg + (gg - bg) * borderMix,
							bb + (gb - bb) * borderMix,
							1
						)
					end
				else
					if glow and glow:IsShown() then
						glow:Hide()
					end
					if not btn._elvHovered then
						btn:SetBackdropBorderColor(br, bg, bb, 1)
					end
				end
			end
		end
	end)
end

local function SkinListRows()
	EnsureRowPulseDriver()

	for i = 1, 30 do
		local sub = _G["PearkSubcategoryButton" .. i]
		if not sub then break end
		if not sub._elvPerksSub then
			sub._elvPerksSub = true
			for rIdx = 1, sub:GetNumRegions() do
				local r = select(rIdx, sub:GetRegions())
				if r and r:IsObjectType("Texture") then
					local tl = PS.TexLower(r)
					if find(tl, PS.ATLAS_TEX_MATCH, 1, true) then
						if r:GetDrawLayer() == "HIGHLIGHT" then
							r:SetTexture(E.Media.Textures.Highlight)
							r:SetVertexColor(1, 1, 1, 0.12)
						else
							PS.KillTexture(r)
						end
					end
				end
			end
			sub:SetTemplate("Default")
			sub:SetBackdropColor(0.12, 0.12, 0.12, 0.90)

			local accent = sub:CreateTexture(nil, "OVERLAY")
			accent:SetTexture(E.media.blankTex)
			accent:SetVertexColor(unpack(PS.COL_GOLD_LINE))
			accent:SetHeight(1)
			accent:SetPoint("BOTTOMLEFT", sub, "BOTTOMLEFT", 1, 1)
			accent:SetPoint("BOTTOMRIGHT", sub, "BOTTOMRIGHT", -1, 1)
		end
	end

	for i = 1, 80 do
		local btn = _G["PearkSetButton" .. i]
		if not btn then break end
		if not btn._elvPerksRow then
			btn._elvPerksRow = true
			local activeOverlay
			for rIdx = 1, btn:GetNumRegions() do
				local r = select(rIdx, btn:GetRegions())
				if r and r:IsObjectType("Texture") then
					local tl = PS.TexLower(r)
					if find(tl, PS.ATLAS_TEX_MATCH, 1, true) then
						local layer = r:GetDrawLayer()
						if layer == "HIGHLIGHT" then
							r:SetTexture(E.Media.Textures.Highlight)
							r:SetVertexColor(1, 1, 1, 0.12)
						elseif layer == "OVERLAY" then
							activeOverlay = r
							r:SetTexture(nil)
							r:SetAlpha(0)
						else
							PS.KillTexture(r)
						end
					elseif find(tl, "icons", 1, true) then
						r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
					end
				end
			end

			btn:SetTemplate("Default")
			btn:SetBackdropColor(unpack(PS.COL_CARD_BG))
			btn._elvOrigOverlay = activeOverlay

			local syncGlow = btn:CreateTexture(nil, "BORDER")
			syncGlow:SetTexture(E.media.blankTex)
			syncGlow:SetInside(btn, 1, 1)
			syncGlow:Hide()
			btn._elvSyncGlow = syncGlow

			btn:HookScript("OnEnter", function(self)
				self._elvHovered = true
				self:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
				self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
			end)
			btn:HookScript("OnLeave", function(self)
				self._elvHovered = false
				self:SetBackdropColor(unpack(PS.COL_CARD_BG))
				self:SetBackdropBorderColor(unpack(E.media.bordercolor))
			end)

			skinnedPerkRows[#skinnedPerkRows + 1] = btn
		end
	end
end

local function LayoutFooterPanel(frame)
	if not frame then return end
	local footer = frame._elvFooterPanel
	if not footer then
		footer = CreateFrame("Frame", nil, frame)
		footer:SetTemplate("Default")
		footer:SetBackdropColor(unpack(PS.COL_PANEL_BG))
		footer:ClearAllPoints()
		footer:Point("BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 12)
		footer:Point("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -14, 12)
		footer:Height(52)
		frame._elvFooterPanel = footer
	end

	local showActive = _G.PearkShowActiveOnlyCheckbox
	if showActive then
		PS.SkinCheckBoxClean(showActive)
		showActive:ClearAllPoints()
		showActive:Point("TOPLEFT", footer, "TOPLEFT", 10, -7)
	end

	local recPanel = _G.PrimeRecPanel
	if recPanel then
		recPanel:ClearAllPoints()
		recPanel:SetAllPoints(footer)
		recPanel:SetFrameLevel(footer:GetFrameLevel() + 1)

		local hlCheck = _G.PrimeRecHighlightCheck
		if hlCheck then
			PS.SkinCheckBoxClean(hlCheck)
			hlCheck:ClearAllPoints()
			hlCheck:Point("TOPLEFT", footer, "TOPLEFT", 268, -7)
		end

		local autoCheck = _G.PrimeRecAutoCheck
		if autoCheck then
			PS.SkinCheckBoxClean(autoCheck)
			autoCheck:ClearAllPoints()
			autoCheck:Point("BOTTOMLEFT", footer, "BOTTOMLEFT", 10, 7)
		end

		local talBtn = _G.PrimeRecTalentsButton
		local perkBtn = _G.PrimeRecPerksButton
		if talBtn then
			if not talBtn._elvPerksRecBtn then
				talBtn._elvPerksRecBtn = true
				S:HandleButton(talBtn, true)
				talBtn:SetBackdropColor(unpack(PS.COL_BTN_BG))
			end
			talBtn:Size(188, 26)
			talBtn:ClearAllPoints()
			talBtn:Point("RIGHT", footer, "RIGHT", -10, 0)
			local fs = talBtn:GetFontString()
			if fs then
				fs:ClearAllPoints()
				fs:Point("CENTER", talBtn, "CENTER", 0, 0)
			end
		end
		if perkBtn then
			if not perkBtn._elvPerksRecBtn then
				perkBtn._elvPerksRecBtn = true
				S:HandleButton(perkBtn, true)
				perkBtn:SetBackdropColor(unpack(PS.COL_BTN_BG))
			end
			perkBtn:Size(188, 26)
			perkBtn:ClearAllPoints()
			if talBtn then
				perkBtn:Point("RIGHT", talBtn, "LEFT", -8, 0)
			else
				perkBtn:Point("RIGHT", footer, "RIGHT", -10, 0)
			end
			local fs = perkBtn:GetFontString()
			if fs then
				fs:ClearAllPoints()
				fs:Point("CENTER", perkBtn, "CENTER", 0, 0)
			end
		end
	end
end

local function SkinDetailPanel(frame)
	local detail = _G.PearkSpellDetailFrame
	if not detail then return end

	if not detail._elvPerksDetail then
		detail._elvPerksDetail = true
		PS.StripBackdropTextures(detail)
		detail:SetTemplate("Default")
		detail:SetBackdropColor(unpack(PS.COL_PANEL_BG))

		for i = 1, detail:GetNumRegions() do
			local r = select(i, detail:GetRegions())
			if r and r:IsObjectType("Texture") then
				if find(PS.TexLower(r), "icons", 1, true) then
					r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				end
			end
		end
	end

	local list = _G.PearkSpellListFrame
	if list then
		detail:ClearAllPoints()
		detail:Point("TOPLEFT", list, "TOPRIGHT", 10, 0)
		detail:Point("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -14, 72)
	end

	PS.SkinStatusBarContainer(_G.PearkRankBar)

	local opts = _G.PearkOptionsFrame
	if opts and not opts._elvPerksOpts then
		opts._elvPerksOpts = true
		PS.StripBackdropTextures(opts)
		opts:SetTemplate("Default")
		opts:SetBackdropColor(unpack(PS.COL_CARD_BG))
		for i = 1, 10 do
			PS.SkinCheckBoxClean(_G["PearkOptionCheckbox" .. i])
		end
	end

	local eff = _G.PearkRankEffectFrame
	if eff and not eff._elvPerksEff then
		eff._elvPerksEff = true
		PS.StripBackdropTextures(eff)
		eff:SetTemplate("Default")
		eff:SetBackdropColor(unpack(PS.COL_CARD_BG))
	end
	PS.SkinScrollBarSafe(_G.PearkRankEffectScrollFrameScrollBar)

	local task = _G.PearkTaskFrame
	if task and not task._elvPerksTask then
		task._elvPerksTask = true
		PS.StripBackdropTextures(task)
		task:SetTemplate("Default")
		task:SetBackdropColor(unpack(PS.COL_CARD_BG))

		for i = 1, task:GetNumChildren() do
			local child = select(i, task:GetChildren())
			if child and child:IsObjectType("Frame") and child ~= _G.PearkTaskProgressBar then
				local bd = child.GetBackdrop and child:GetBackdrop()
				if bd and (not child._elvPrimeBarWrap) then
					local isBarWrap = false
					for j = 1, child:GetNumChildren() do
						if select(j, child:GetChildren()) == _G.PearkTaskProgressBar then
							isBarWrap = true
							break
						end
					end
					if not isBarWrap then
						PS.StripBackdropTextures(child)
						child:SetTemplate("Default")
						child:SetBackdropColor(unpack(PS.COL_CARD_INNER))
						child:SetBackdropBorderColor(0.85, 0.68, 0.22, 0.45)
					end
				end
			end
		end
	end
	PS.SkinStatusBarContainer(_G.PearkTaskProgressBar)

	local bonus = _G.PearkSubcategoryBonusFrame
	if bonus and not bonus._elvPerksBonus then
		bonus._elvPerksBonus = true
		PS.StripBackdropTextures(bonus)
		bonus:SetTemplate("Default")
		bonus:SetBackdropColor(unpack(PS.COL_CARD_BG))
	end
	PS.SkinScrollBarSafe(_G.PearkSubcategoryBonusScrollFrameScrollBar)
end

local function SkinPearkAtlasFrame(frame)
	if not frame or not PS.SkinsEnabled() then return end

	if not frame._elvPerksMain then
		frame._elvPerksMain = true

		PS.StripBackdropTextures(frame)
		frame:SetTemplate("Transparent")
		PS.CreateHeaderStrip(frame, 38)

		for i = 1, frame:GetNumRegions() do
			local r = select(i, frame:GetRegions())
			if r and r:IsObjectType("FontString") and r:GetText() == "Перки" then
				r:ClearAllPoints()
				r:Point("LEFT", frame, "TOPLEFT", 16, -20)
				break
			end
		end

		PS.SkinCloseBtn(_G.PearkAtlasFrameCloseButton, frame, -8, -8)

		local absorbBtn = _G.PearkAutoAbsorbButton
		if absorbBtn and not absorbBtn._elvPerksGear then
			absorbBtn._elvPerksGear = true
			absorbBtn:Size(24, 24)
			absorbBtn:SetTemplate("Default")
			absorbBtn:SetBackdropColor(unpack(PS.COL_BTN_BG))
			PS.ApplyButtonHover(absorbBtn)
			for i = 1, absorbBtn:GetNumRegions() do
				local r = select(i, absorbBtn:GetRegions())
				if r and r:IsObjectType("Texture") then
					r:ClearAllPoints()
					r:Point("CENTER", absorbBtn, "CENTER", 0, 0)
					r:Size(16, 16)
				end
			end
			absorbBtn:ClearAllPoints()
			absorbBtn:Point("RIGHT", _G.PearkAtlasFrameCloseButton, "LEFT", -6, 0)
			absorbBtn:HookScript("OnClick", function()
				if _G.CustomAutoAbsorbCfg then
					PS.ApplyAutoAbsorbSkin(_G.CustomAutoAbsorbCfg)
				end
			end)
		end

		local helpBtn = _G.PearkHelpButton
		if helpBtn and not helpBtn._elvPerksHelp then
			helpBtn._elvPerksHelp = true
			local iconTex
			for i = 1, helpBtn:GetNumRegions() do
				local r = select(i, helpBtn:GetRegions())
				if r and r:IsObjectType("Texture") then
					local tl = PS.TexLower(r)
					if find(tl, "pearkicon_help", 1, true) then
						iconTex = r
					elseif find(tl, "buttonhilight", 1, true) then
						r:SetTexture(E.Media.Textures.Highlight)
						r:SetVertexColor(1, 1, 1, 0.12)
					end
				end
			end
			PS.StripBackdropTextures(helpBtn)
			helpBtn:Size(24, 24)
			helpBtn:SetTemplate("Default")
			helpBtn:SetBackdropColor(unpack(PS.COL_BTN_BG))
			PS.ApplyButtonHover(helpBtn)
			if iconTex then
				iconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				iconTex:ClearAllPoints()
				iconTex:SetInside(helpBtn, 3, 3)
			end
			helpBtn:ClearAllPoints()
			if absorbBtn then
				helpBtn:Point("RIGHT", absorbBtn, "LEFT", -6, 0)
			else
				helpBtn:Point("RIGHT", _G.PearkAtlasFrameCloseButton, "LEFT", -6, 0)
			end
		end

		local anchorLeft = helpBtn or absorbBtn or _G.PearkAtlasFrameCloseButton
		local ru = GetLocale() == "ruRU"
		local function tr(a, b) return ru and a or b end

		if anchorLeft and not frame._elvCopyPerksBtn then
			local copyBtn = CreateFrame("Button", "PearkElvUICopyBuildButton", frame)
			copyBtn:Size(24, 24)
			copyBtn:SetTemplate("Default")
			copyBtn:SetBackdropColor(unpack(PS.COL_BTN_BG))
			PS.ApplyButtonHover(copyBtn)
			copyBtn:Point("RIGHT", anchorLeft, "LEFT", -6, 0)

			copyBtn.tex = copyBtn:CreateTexture(nil, "ARTWORK")
			copyBtn.tex:Size(16, 16)
			copyBtn.tex:Point("CENTER", copyBtn, "CENTER", 0, 0)
			copyBtn.tex:SetTexture([[Interface\AddOns\ElvUI\Media\Textures\copy]])
			copyBtn.tex:SetVertexColor(0.85, 0.85, 0.85)

			copyBtn:HookScript("OnEnter", function(self)
				self.tex:SetVertexColor(1, 0.82, 0)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(tr("Экспорт / Импорт перков", "Export / Import Perks"), 1, 0.82, 0)
				GameTooltip:AddLine(tr("Скопировать свои активные перки (Ctrl+C) или вставить чужой билд и применить.", "Copy your active perks (Ctrl+C) or paste a build to apply."), 1, 1, 1, true)
				GameTooltip:Show()
			end)
			copyBtn:HookScript("OnLeave", function(self)
				self.tex:SetVertexColor(0.85, 0.85, 0.85)
				if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
			end)
			copyBtn:SetScript("OnClick", function()
				if E.BuildPerkExportString and E.OpenPerkBuildPopup then
					local code = E:BuildPerkExportString()
					E:OpenPerkBuildPopup(code)
				end
			end)
			frame._elvCopyPerksBtn = copyBtn

			local linkBtn = CreateFrame("Button", "PearkElvUILinkBuildButton", frame)
			linkBtn:Size(24, 24)
			linkBtn:SetTemplate("Default")
			linkBtn:SetBackdropColor(unpack(PS.COL_BTN_BG))
			PS.ApplyButtonHover(linkBtn)
			linkBtn:Point("RIGHT", copyBtn, "LEFT", -6, 0)

			linkBtn.tex = linkBtn:CreateTexture(nil, "ARTWORK")
			linkBtn.tex:Size(16, 16)
			linkBtn.tex:Point("CENTER", linkBtn, "CENTER", 0, 0)
			linkBtn.tex:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-Chat-Up")
			linkBtn.tex:SetVertexColor(0.95, 0.82, 0.25)

			linkBtn:HookScript("OnEnter", function(self)
				self.tex:SetVertexColor(1, 1, 1)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(tr("Отправить ссылку на перки в чат", "Link Perk Build in Chat"), 1, 0.82, 0)
				GameTooltip:AddLine(tr("Игроки с ElvUI увидят кликабельную ссылку и смогут посмотреть и применить ваши перки.", "ElvUI users see a clickable link to preview and apply your perks."), 1, 1, 1, true)
				GameTooltip:Show()
			end)
			linkBtn:HookScript("OnLeave", function(self)
				self.tex:SetVertexColor(0.95, 0.82, 0.25)
				if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
			end)
			linkBtn:SetScript("OnClick", function()
				if E.BuildPerkChatLink then
					local chatLink = E:BuildPerkChatLink()
					local eb = ChatEdit_ChooseBoxForSend and ChatEdit_ChooseBoxForSend()
					if eb then
						if not eb:IsShown() and ChatEdit_ActivateChat then
							ChatEdit_ActivateChat(eb)
						end
						eb:Insert(chatLink)
					end
				end
			end)
			frame._elvLinkPerksBtn = linkBtn
		end

		local stepBtn = _G.PearkStepNotifyToggleButton
		local notifyBtn = _G.PearkNotifyToggleButton
		if stepBtn then
			SkinHeaderToggleButton(stepBtn, 212, 24)
			stepBtn:ClearAllPoints()
			stepBtn:Point("RIGHT", frame, "TOP", -4, -20)
		end
		if notifyBtn then
			SkinHeaderToggleButton(notifyBtn, 224, 24)
			notifyBtn:ClearAllPoints()
			notifyBtn:Point("LEFT", frame, "TOP", 4, -20)
		end

		local list = _G.PearkSpellListFrame
		if list then
			PS.StripBackdropTextures(list)
			list:SetTemplate("Default")
			list:SetBackdropColor(unpack(PS.COL_PANEL_BG))
		end
		PS.SkinScrollBarSafe(_G.PearkSpellListScrollFrameScrollBar)

		PS.SkinAtlasButton(_G.PearkActivateButton)
		PS.SkinAtlasButton(_G.PearkTrackButton)
		PS.SkinAtlasButton(_G.PearkToastToggleButton)
		PS.SkinAtlasButton(_G.PearkStepToggleButton)

		frame:HookScript("OnShow", function(self)
			self:Size(PERKS_W, PERKS_H)
			if _G.PearkSpellListFrame then
				_G.PearkSpellListFrame:ClearAllPoints()
				_G.PearkSpellListFrame:Point("TOPLEFT", self, "TOPLEFT", 14, -84)
				_G.PearkSpellListFrame:Point("BOTTOMLEFT", self, "BOTTOMLEFT", 14, 158)
			end
			StyleCategoryTabs(self)
			SkinDetailPanel(self)
			LayoutFooterPanel(self)
			SkinListRows()
			if self._elvRefreshTabs then self._elvRefreshTabs() end
		end)

		if _G.PearkShowActiveOnlyCheckbox then
			_G.PearkShowActiveOnlyCheckbox:HookScript("OnClick", function()
				E:Delay(0.02, SkinListRows)
			end)
		end
		for i = 1, 6 do
			local tab = _G["PearkCategoryButton" .. i]
			if tab then
				tab:HookScript("OnClick", function()
					E:Delay(0.02, SkinListRows)
				end)
			end
		end
	end

	frame:Size(PERKS_W, PERKS_H)
	if _G.PearkSpellListFrame then
		_G.PearkSpellListFrame:ClearAllPoints()
		_G.PearkSpellListFrame:Point("TOPLEFT", frame, "TOPLEFT", 14, -84)
		_G.PearkSpellListFrame:Point("BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 158)
	end
	StyleCategoryTabs(frame)
	SkinDetailPanel(frame)
	LayoutFooterPanel(frame)
	SkinListRows()
end

local function SkinToastCard(card)
	if not card or card._elvPerksToastCard then return end
	local hasBd = card.GetBackdrop and card:GetBackdrop() ~= nil
	local hasAtlasBg = false
	for i = 1, card:GetNumRegions() do
		local r = select(i, card:GetRegions())
		if r and r:IsObjectType("Texture") then
			local tl = PS.TexLower(r)
			if find(tl, "icons", 1, true) then
				r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			elseif find(tl, "peark\\atlastexture", 1, true) or find(tl, "atlastexture", 1, true) then
				hasAtlasBg = true
			end
		end
	end
	if hasBd or hasAtlasBg then
		card._elvPerksToastCard = true
		PS.StripBackdropTextures(card)
		card:SetTemplate("Transparent")
		card:SetBackdropColor(0.06, 0.06, 0.06, 0.90)
		card:SetBackdropBorderColor(0.85, 0.68, 0.22, 0.55)
	end
	for i = 1, card:GetNumChildren() do
		local child = select(i, card:GetChildren())
		if child then
			if child:IsObjectType("StatusBar") then
				child:SetStatusBarTexture(E.media.normTex)
				if not child._elvToastBarBg then
					child._elvToastBarBg = true
					local bg = child:CreateTexture(nil, "BACKGROUND")
					bg:SetAllPoints(child)
					bg:SetTexture(E.media.blankTex)
					bg:SetVertexColor(0.03, 0.03, 0.03, 0.85)
				end
			elseif child:IsObjectType("Frame") then
				SkinToastCard(child)
			end
		end
	end
end

local function SkinAuxPerksFrames()
	if not PS.SkinsEnabled() then return end
	for _, fname in ipairs({ "PearkTrackerFrame", "PearkProgressToastFrame", "PearkRankToastFrame" }) do
		local f = _G[fname]
		if f and not f._elvPerksAux then
			f._elvPerksAux = true
			-- Do NOT put a backdrop on invisible container frames (e.g. PearkProgressToastFrame 460x304);
			-- only skin frames that actually had a backdrop of their own, plus their child toast cards.
			if f.GetBackdrop and f:GetBackdrop() then
				PS.StripBackdropTextures(f)
				f:SetTemplate("Transparent")
				f:SetBackdropColor(0.06, 0.06, 0.06, 0.90)
			end
			for i = 1, f:GetNumChildren() do
				local child = select(i, f:GetChildren())
				if child and child:IsObjectType("Frame") then
					SkinToastCard(child)
				end
			end
			f:HookScript("OnShow", function(self)
				for i = 1, self:GetNumChildren() do
					local child = select(i, self:GetChildren())
					if child and child:IsObjectType("Frame") then
						SkinToastCard(child)
					end
				end
			end)
		end
	end
end

local function LoadSkin()
	if not PS.IsEnabled("primePerks") then return end
	local donePerks = false

	local function TrySkin()
		if not donePerks and _G.PearkAtlasFrame then
			SkinPearkAtlasFrame(_G.PearkAtlasFrame)
			SkinAuxPerksFrames()
			donePerks = true
		end
		if donePerks and _G.PearkAtlasFrame and _G.PrimeRecPanel and _G.PrimeRecPerksButton and not _G.PrimeRecPerksButton._elvPerksRecBtn then
			LayoutFooterPanel(_G.PearkAtlasFrame)
		end
		return donePerks and (not _G.PrimeRecPanel or (_G.PrimeRecPerksButton and _G.PrimeRecPerksButton._elvPerksRecBtn))
	end

	if TrySkin() then return end

	local watcher = CreateFrame("Frame")
	local function Check()
		if TrySkin() then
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

S:AddCallback("Prime_Perks", LoadSkin)
