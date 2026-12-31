local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")
local PS = S and S.PrimeSkin
if not PS then return end

--Lua functions
local _G = _G
local ipairs, pairs, select, type, unpack = ipairs, pairs, select, type, unpack
local find = string.find
local hooksecurefunc = hooksecurefunc

--WoW API
local CreateFrame = CreateFrame

local function SkinEJPrimeBtn(btn, isPrimary, keepTex)
	if not btn or btn._elvEJPrimeBtn then return end
	btn._elvEJPrimeBtn = true
	if btn.SetNormalTexture then btn:SetNormalTexture("") end
	if btn.SetPushedTexture then btn:SetPushedTexture("") end
	if btn.SetHighlightTexture then btn:SetHighlightTexture("") end
	if btn.SetDisabledTexture then btn:SetDisabledTexture("") end
	if btn.GetNumRegions then
		for i = 1, btn:GetNumRegions() do
			local r = select(i, btn:GetRegions())
			if r and r:IsObjectType("Texture") and r ~= keepTex then
				PS.KillTexture(r)
			end
		end
	end
	btn:SetTemplate("Default")
	if isPrimary then
		btn:SetBackdropColor(unpack(PS.COL_ACTIVE_BG))
		btn:SetBackdropBorderColor(1, 0.82, 0, 0.85)
	else
		btn:SetBackdropColor(unpack(PS.COL_BTN_BG))
		btn:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
	end
	PS.ApplyButtonHover(btn)
	if btn.GetFontString and btn:GetFontString() then
		btn:GetFontString():FontTemplate()
	end
end

local function SkinNavBarDynamicButtons()
	for i = 2, 10 do
		local btn = _G["EncounterJournalNavBarButton" .. i]
		if btn and not btn._elvNavSkinned then
			btn._elvNavSkinned = true
			SkinEJPrimeBtn(btn, false)
			btn:SetHeight(26)
			for cIdx = 1, btn:GetNumChildren() do
				local sub = select(cIdx, btn:GetChildren())
				if sub and sub:IsObjectType("Button") and not sub._elvNavArrow then
					sub._elvNavArrow = true
					if sub.SetNormalTexture then sub:SetNormalTexture("") end
					if sub.SetPushedTexture then sub:SetPushedTexture("") end
					if sub.SetHighlightTexture then sub:SetHighlightTexture("") end
					if sub.SetDisabledTexture then sub:SetDisabledTexture("") end
					sub:StripTextures(true)
					sub:Size(22, 26)
					sub:ClearAllPoints()
					sub:Point("RIGHT", btn, "RIGHT", 0, 0)
					sub:SetTemplate("Default")
					sub:SetBackdropColor(0.12, 0.12, 0.12, 0.95)
					sub:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
					PS.ApplyButtonHover(sub)
					local arrow = sub:CreateTexture(nil, "OVERLAY")
					arrow:SetTexture(E.Media.Textures.ArrowUp)
					arrow:SetRotation(S.ArrowRotation.down)
					arrow:Size(10, 10)
					arrow:Point("CENTER", sub, "CENTER", 0, 0)
					arrow:SetVertexColor(0.90, 0.78, 0.35, 1)
				end
			end
		end
	end
end

local function SyncTierTabs()
	local tabs = {
		_G.EncounterJournalInstanceSelectSuggestTab,
		_G.EncounterJournalInstanceSelectDungeonTab,
		_G.EncounterJournalInstanceSelectRaidTab,
		_G.EncounterJournalInstanceSelectLootJournalTab,
	}
	local selectedId = (_G.EncounterJournal and _G.EncounterJournal.selectedTab)
		or (_G.EncounterJournalInstanceSelect and _G.EncounterJournalInstanceSelect.selectedTab)
	local anyKnownActive = false
	for _, tab in ipairs(tabs) do
		if tab and tab._elvEJTierTab then
			local isSelTex = (tab._elvSelRef and tab._elvSelRef:IsShown()) or (tab.selectedGlow and tab.selectedGlow:IsShown())
			if isSelTex or (selectedId and tab.GetID and tab:GetID() == selectedId) then
				anyKnownActive = true
				break
			end
		end
	end
	for _, tab in ipairs(tabs) do
		if tab and tab._elvEJTierTab then
			-- Keep height & label centered even when Blizzard disables/selects the tab
			tab:SetHeight(28)
			tab:SetAlpha(1)
			if tab.grayBox then
				tab.grayBox:Hide()
				tab.grayBox:SetAlpha(0)
			end
			local fs = tab:GetFontString()
			if fs then
				fs:ClearAllPoints()
				fs:Point("CENTER", tab, "CENTER", 0, 1)
			end
			local isEnabled = not tab.IsEnabled or (tab:IsEnabled() ~= false and tab:IsEnabled() ~= 0)
			local isSelTex = (tab._elvSelRef and tab._elvSelRef:IsShown()) or (tab.selectedGlow and tab.selectedGlow:IsShown())
			local isAct = isSelTex or (selectedId and tab.GetID and tab:GetID() == selectedId) or false
			if not anyKnownActive and isEnabled and fs and fs.GetTextColor then
				local r, g, b = fs:GetTextColor()
				if r and g and b and r > 0.90 and g > 0.70 and b < 0.35 then
					isAct = true
				end
			end
			if not isEnabled and not isAct then
				tab._elvToggleActive = false
				tab:SetBackdropColor(0.08, 0.08, 0.08, 0.92)
				tab:SetBackdropBorderColor(0.20, 0.20, 0.20, 0.85)
				if tab._elvActiveBar then tab._elvActiveBar:Hide() end
				if fs then fs:SetTextColor(0.42, 0.42, 0.42) end
			else
				PS.SetPrimeToggleState(tab, isAct)
				if fs then
					if isAct then
						fs:SetTextColor(1, 0.82, 0)
					else
						fs:SetTextColor(0.92, 0.92, 0.92)
					end
				end
			end
		end
	end
end

local function SyncSideTabs()
	local sideTabs = {
		_G.EncounterJournalEncounterFrameInfoOverviewTab,
		_G.EncounterJournalEncounterFrameInfoLootTab,
		_G.EncounterJournalEncounterFrameInfoBossTab,
		_G.EncounterJournalEncounterFrameInfoModelTab,
		_G.EncounterJournalEncounterFrameInfoMythicChestTab,
	}
	for _, tab in ipairs(sideTabs) do
		if tab and tab._elvEJSideTab then
			local nm = tab:GetName() or ""
			local sel = tab.selected or _G[nm .. "Select"]
			local isAct = sel and sel:IsShown() or false
			if isAct then
				tab:SetBackdropColor(unpack(PS.COL_ACTIVE_BG))
				tab:SetBackdropBorderColor(1, 0.82, 0, 0.95)
			else
				tab:SetBackdropColor(unpack(PS.COL_BTN_BG))
				tab:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
			end
		end
	end
end

local function SkinInstanceButtons(EJ)
	local scrollChild = EJ.instanceSelect and EJ.instanceSelect.scroll and EJ.instanceSelect.scroll.child
		or _G.EncounterJournalInstanceSelectScrollFrameScrollChild
	if not scrollChild then return end

	local function SkinOne(btn)
		if not btn or btn.isSkinned then return end
		for rIdx = 1, btn:GetNumRegions() do
			local r = select(rIdx, btn:GetRegions())
			if r and r:IsObjectType("Texture") and r ~= btn.bgImage then
				PS.KillTexture(r)
			end
		end
		btn:SetTemplate("Default")
		btn:SetBackdropColor(0.05, 0.05, 0.05, 0.92)
		btn:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.95)

		if btn.bgImage then
			btn.bgImage:ClearAllPoints()
			btn.bgImage:SetInside(btn, 1, 1)
			btn.bgImage:SetTexCoord(0.08, 0.6, 0.08, 0.6)
			btn.bgImage:SetDrawLayer("BORDER")
		end
		if not btn._elvVignette then
			local vig = btn:CreateTexture(nil, "ARTWORK")
			vig:SetInside(btn, 1, 1)
			vig:SetTexture(E.media.blankTex)
			vig:SetVertexColor(0, 0, 0, 0.28)
			btn._elvVignette = vig
		end
		if btn.name then
			btn.name:SetDrawLayer("OVERLAY")
			btn.name:SetTextColor(1, 0.96, 0.86)
		end
		if btn.Unavailable and btn.Unavailable.Text and btn.Unavailable.Text.FontTemplate then
			btn.Unavailable.Text:FontTemplate()
		end

		btn:HookScript("OnEnter", function(self)
			self:SetBackdropBorderColor(1, 0.82, 0, 1)
			if self._elvVignette then self._elvVignette:SetVertexColor(0, 0, 0, 0.08) end
		end)
		btn:HookScript("OnLeave", function(self)
			self:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.95)
			if self._elvVignette then self._elvVignette:SetVertexColor(0, 0, 0, 0.28) end
		end)
		btn.isSkinned = true
	end

	SkinOne(_G.EncounterJournalInstanceSelectScrollFrameScrollChildInstanceButton1)
	local index = 1
	local instanceButton = scrollChild["instance" .. index] or _G["EncounterJournalInstanceSelectScrollFrameinstance" .. index]
	while instanceButton do
		SkinOne(instanceButton)
		index = index + 1
		instanceButton = scrollChild["instance" .. index] or _G["EncounterJournalInstanceSelectScrollFrameinstance" .. index]
	end
end

local function SkinBossButtons()
	local bossIndex = 1
	local bossButton = _G["EncounterJournalBossButton" .. bossIndex]
	while bossButton do
		if not bossButton.isSkinned then
			for rIdx = 1, bossButton:GetNumRegions() do
				local r = select(rIdx, bossButton:GetRegions())
				if r and r:IsObjectType("Texture") and r ~= bossButton.creature then
					PS.KillTexture(r)
				end
			end
			bossButton:SetTemplate("Default")
			bossButton:SetBackdropColor(unpack(PS.COL_CARD_BG))
			bossButton:SetBackdropBorderColor(0.26, 0.26, 0.26, 0.90)
			if bossButton.creature then
				bossButton.creature:ClearAllPoints()
				bossButton.creature:Point("TOPLEFT", 2, -4)
			end
			if bossButton.text then
				bossButton.text:SetTextColor(1, 0.94, 0.80)
			end
			bossButton:HookScript("OnEnter", function(self)
				self:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
				self:SetBackdropBorderColor(1, 0.82, 0, 0.85)
			end)
			bossButton:HookScript("OnLeave", function(self)
				self:SetBackdropColor(unpack(PS.COL_CARD_BG))
				self:SetBackdropBorderColor(0.26, 0.26, 0.26, 0.90)
			end)
			bossButton.isSkinned = true
		end
		bossIndex = bossIndex + 1
		bossButton = _G["EncounterJournalBossButton" .. bossIndex]
	end
	if _G.EJ_CreaturesButton and not _G.EJ_CreaturesButton.isSkinned then
		SkinEJPrimeBtn(_G.EJ_CreaturesButton, false)
		_G.EJ_CreaturesButton.isSkinned = true
	end
end

local function SkinInfoHeaders()
	local headerCount = 1
	local header = _G["EncounterJournalInfoHeader" .. headerCount]
	while header do
		if not header.isSkinned then
			if header.descriptionBG then header.descriptionBG:SetAlpha(0) end
			if header.descriptionBGBottom then header.descriptionBGBottom:SetAlpha(0) end

			local hb = header.button or _G["EncounterJournalInfoHeader" .. headerCount .. "HeaderButton"]
			if hb then
				for i = 4, 18 do
					local reg = select(i, hb:GetRegions())
					if reg and reg.SetTexture then
						reg:SetTexture(nil)
					end
				end

				hb:SetTemplate("Default")
				hb:SetBackdropColor(unpack(PS.COL_CARD_INNER))
				hb:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.85)
				PS.ApplyButtonHover(hb)

				if not hb._elvGoldLine then
					local line = hb:CreateTexture(nil, "OVERLAY")
					line:SetTexture(E.media.blankTex)
					line:SetVertexColor(unpack(PS.COL_GOLD_LINE))
					line:Height(1)
					line:Point("BOTTOMLEFT", hb, "BOTTOMLEFT", 1, 1)
					line:Point("BOTTOMRIGHT", hb, "BOTTOMRIGHT", -1, 1)
					hb._elvGoldLine = line
				end

				if hb.title then
					hb.title:SetTextColor(1, 0.82, 0)
					hb.title.SetTextColor = E.noop
				end
				if hb.expandedIcon then
					hb.expandedIcon:SetTextColor(1, 0.85, 0.30)
					hb.expandedIcon.SetTextColor = E.noop
				end
				local abIcon = hb.abilityIcon or _G["EncounterJournalInfoHeader" .. headerCount .. "HeaderButtonAbilityIcon"]
				if abIcon then
					abIcon:SetTexCoord(unpack(E.TexCoords))
				end
			end

			if header.description then
				header.description:SetTextColor(0.90, 0.88, 0.84)
				header.description.SetTextColor = E.noop
			end

			header.isSkinned = true
		end
		headerCount = headerCount + 1
		header = _G["EncounterJournalInfoHeader" .. headerCount]
	end
end

local function SkinEncounterJournal(EJ)
	if not EJ or EJ._elvEJSkinned then return end
	if not PS.SkinsEnabled() then return end
	EJ._elvEJSkinned = true

	-- Main window frame (Spellbook graphite-and-gold style)
	S:HandlePortraitFrame(EJ)
	PS.CreateHeaderStrip(EJ, 26)

	if _G.EncounterJournalTitleText then
		_G.EncounterJournalTitleText:ClearAllPoints()
		_G.EncounterJournalTitleText:Point("TOP", EJ, "TOP", 0, -6)
		_G.EncounterJournalTitleText:SetTextColor(1, 0.82, 0)
	end

	-- SearchBox + preview dropdown (raised to DIALOG so it never bleeds behind TierDropDown, icons preserved!)
	local sb = EJ.searchBox or _G.EncounterJournalSearchBox
	if sb then
		S:HandleEditBox(sb)
		sb:SetBackdropColor(unpack(PS.COL_BAR_BG))
		local preview = sb.searchPreviewContainer or _G.EncounterJournalSearchBoxsearchPreviewContainer
		if preview then
			preview:StripTextures()
			preview:SetTemplate("Transparent")
			preview:SetBackdropColor(0.06, 0.06, 0.06, 0.98)
			preview:SetBackdropBorderColor(0.85, 0.68, 0.22, 0.65)
			preview:SetFrameStrata("DIALOG")
			preview:SetFrameLevel(30)
		end

		local firstBtn
		for i = 1, 5 do
			local button = sb["sbutton" .. i] or _G["EncounterJournalSearchBoxSearchButton" .. i]
			if button then
				local ic = button.icon or _G["EncounterJournalSearchBoxSearchButton" .. i .. "Icon"]
				SkinEJPrimeBtn(button, false, ic)
				button:SetFrameStrata("DIALOG")
				button:SetFrameLevel(32)
				button:SetBackdropColor(0.08, 0.08, 0.08, 0.97)
				if ic then
					ic:SetDrawLayer("ARTWORK")
					ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
					ic:SetAlpha(1)
					ic:Show()
					if not button._elvIconFrame then
						local ih = CreateFrame("Frame", nil, button)
						ih:SetOutside(ic, 1, 1)
						ih:SetTemplate("Default")
						ih:SetBackdropColor(0, 0, 0, 0)
						ih:SetBackdropBorderColor(0.32, 0.32, 0.32, 0.95)
						ih:SetFrameLevel(button:GetFrameLevel() + 1)
						button._elvIconFrame = ih
					end
				end
				local icf = _G["EncounterJournalSearchBoxSearchButton" .. i .. "IconFrame"]
				if icf then icf:Hide() end
				if i == 1 then
					firstBtn = button
					if preview then
						button:ClearAllPoints()
						button:Point("TOPLEFT", preview, "TOPLEFT", 2, -2)
						button:Point("TOPRIGHT", preview, "TOPRIGHT", -2, -2)
					end
				else
					local prev = sb["sbutton" .. (i - 1)] or _G["EncounterJournalSearchBoxSearchButton" .. (i - 1)]
					if prev then
						button:ClearAllPoints()
						button:Point("TOPLEFT", prev, "BOTTOMLEFT", 0, -1)
						button:Point("TOPRIGHT", prev, "BOTTOMRIGHT", 0, -1)
					end
				end
			end
		end

		local showAll = sb.showAllResults or _G.EncounterJournalSearchBoxShowALL
		if showAll then
			SkinEJPrimeBtn(showAll, true)
			showAll:SetFrameStrata("DIALOG")
			showAll:SetFrameLevel(32)
			local btn5 = sb.sbutton5 or _G.EncounterJournalSearchBoxSearchButton5 or firstBtn
			if btn5 then
				showAll:ClearAllPoints()
				showAll:Point("TOPLEFT", btn5, "BOTTOMLEFT", 0, -2)
				showAll:Point("TOPRIGHT", btn5, "BOTTOMRIGHT", 0, -2)
			end
		end
	end

	-- SearchResults popup
	local sr = EJ.searchResults or _G.EncounterJournalSearchResults
	if sr then
		sr:StripTextures()
		sr:CreateBackdrop("Transparent")
		if sr.backdrop then sr.backdrop:SetBackdropColor(0.06, 0.06, 0.06, 0.97) end
		sr:SetFrameStrata("DIALOG")
		sr:SetFrameLevel(35)
		if _G.EncounterJournalSearchResultsCloseButton then
			S:HandleCloseButton(_G.EncounterJournalSearchResultsCloseButton)
		end
		local srBar = (sr.scrollFrame and sr.scrollFrame.scrollBar) or _G.EncounterJournalSearchResultsScrollFrameScrollBar
		if srBar then PS.SkinScrollBarSafe(srBar) end

		local function SkinSearchResultRows()
			local btns = sr.scrollFrame and sr.scrollFrame.buttons
			local count = btns and #btns or 12
			for i = 1, count do
				local row = (btns and btns[i]) or _G["EncounterJournalSearchResultsScrollFrameButton" .. i]
				if row and not row._elvEJSRRow then
					row._elvEJSRRow = true
					local ic = row.icon or _G["EncounterJournalSearchResultsScrollFrameButton" .. i .. "Icon"]
					for rIdx = 1, row:GetNumRegions() do
						local r = select(rIdx, row:GetRegions())
						if r and r:IsObjectType("Texture") and r ~= ic then
							PS.KillTexture(r)
						end
					end
					row:SetTemplate("Default")
					row:SetBackdropColor(unpack(PS.COL_CARD_BG))
					row:SetBackdropBorderColor(0.24, 0.24, 0.24, 0.90)
					PS.ApplyButtonHover(row)
					if ic then
						ic:SetDrawLayer("ARTWORK")
						ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
						local ih = CreateFrame("Frame", nil, row)
						ih:SetOutside(ic, 1, 1)
						ih:SetTemplate("Default")
						ih:SetBackdropColor(0, 0, 0, 0)
						ih:SetFrameLevel(row:GetFrameLevel() + 1)
					end
				end
			end
		end
		SkinSearchResultRows()
		sr:HookScript("OnShow", SkinSearchResultRows)
	end

	-- NavBar (align flush left since portrait is removed; preserve AttuneParser bar inside)
	local nav = EJ.navBar or _G.EncounterJournalNavBar
	if nav then
		nav:StripTextures()
		if nav.overlay then nav.overlay:StripTextures()
		elseif _G.EncounterJournalNavBarOverlay then _G.EncounterJournalNavBarOverlay:StripTextures() end

		nav:ClearAllPoints()
		nav:Point("TOPLEFT", EJ, "TOPLEFT", 10, -30)

		local home = nav.home or _G.EncounterJournalNavBarHomeButton
		if home then
			SkinEJPrimeBtn(home, false)
			home:SetHeight(26)
			home.xoffset = 4
		end
		if _G.EncounterJournalNavBarOverflowButton then
			SkinEJPrimeBtn(_G.EncounterJournalNavBarOverflowButton, false)
			_G.EncounterJournalNavBarOverflowButton:SetHeight(26)
		end
		SkinNavBarDynamicButtons()
	end

	-- Inset container: clean subtle panel border framing the main content area
	local inset = EJ.inset or _G.EncounterJournalInset
	if inset then
		inset:StripTextures()
		inset:SetTemplate("Default")
		inset:SetBackdropColor(unpack(PS.COL_PANEL_BG))
		inset:SetBackdropBorderColor(0.24, 0.24, 0.24, 0.90)
	end

	-- InstanceSelect
	local isel = EJ.instanceSelect or _G.EncounterJournalInstanceSelect
	if isel then
		isel:StripTextures(true)

		local function SkinTierTab(tab)
			if not tab or tab._elvEJTierTab then return end
			tab._elvEJTierTab = true
			tab._elvPrimeToggleBtn = true
			tab._elvBaseBg = PS.COL_BTN_BG
			tab._elvBaseBorder = { 0.28, 0.28, 0.28, 0.90 }
			local nm = tab:GetName() or ""
			local selRef = _G[nm .. "LeftSelect"]
			tab._elvSelRef = selRef

			for rIdx = 1, tab:GetNumRegions() do
				local r = select(rIdx, tab:GetRegions())
				if r and r:IsObjectType("Texture") then
					r:SetAlpha(0)
					if r ~= selRef then r:SetTexture(nil) end
				end
			end
			if tab.SetNormalTexture then tab:SetNormalTexture("") end
			if tab.SetPushedTexture then tab:SetPushedTexture("") end
			if tab.SetDisabledTexture then tab:SetDisabledTexture("") end
			if tab.SetHighlightTexture then tab:SetHighlightTexture("") end

			for cIdx = 1, tab:GetNumChildren() do
				local c = select(cIdx, tab:GetChildren())
				if c and c:IsObjectType("Frame") then
					c:Hide()
					c:SetAlpha(0)
					c.Show = E.noop
				end
			end
			if tab.grayBox then
				tab.grayBox:Hide()
				tab.grayBox:SetAlpha(0)
				tab.grayBox.Show = E.noop
			end

			tab:SetHeight(28)
			if (tab:GetWidth() or 0) < 96 then tab:SetWidth(96) end
			tab:SetTemplate("Default")
			tab:SetBackdropColor(unpack(PS.COL_BTN_BG))
			tab:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
			PS.AddActiveBar(tab)

			tab:HookScript("OnEnter", function(self)
				local en = not self.IsEnabled or (self:IsEnabled() ~= false and self:IsEnabled() ~= 0)
				if en and not self._elvToggleActive then
					self:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
					self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				end
			end)
			tab:HookScript("OnLeave", function(self)
				local en = not self.IsEnabled or (self:IsEnabled() ~= false and self:IsEnabled() ~= 0)
				if self._elvToggleActive then
					self:SetBackdropColor(unpack(PS.COL_ACTIVE_BG))
					self:SetBackdropBorderColor(unpack(PS.COL_GOLD))
				elseif not en then
					self:SetBackdropColor(0.08, 0.08, 0.08, 0.92)
					self:SetBackdropBorderColor(0.20, 0.20, 0.20, 0.85)
				else
					self:SetBackdropColor(unpack(PS.COL_BTN_BG))
					self:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
				end
			end)

			local fs = tab:GetFontString()
			if fs then
				fs:FontTemplate()
				fs:ClearAllPoints()
				fs:Point("CENTER", tab, "CENTER", 0, 1)
			end
			tab:HookScript("OnClick", SyncTierTabs)
			tab:HookScript("OnEnable", SyncTierTabs)
			tab:HookScript("OnDisable", SyncTierTabs)
		end

		local tSug = isel.suggestTab or _G.EncounterJournalInstanceSelectSuggestTab
		local tDung = isel.dungeonsTab or _G.EncounterJournalInstanceSelectDungeonTab
		local tRaid = isel.raidsTab or _G.EncounterJournalInstanceSelectRaidTab
		local tLootJ = isel.LootJournalTab or _G.EncounterJournalInstanceSelectLootJournalTab

		SkinTierTab(tSug)
		SkinTierTab(tDung)
		SkinTierTab(tRaid)
		SkinTierTab(tLootJ)

		-- Align Dungeons & Raids tabs cleanly on the same baseline
		if tDung then
			tDung:ClearAllPoints()
			tDung:Point("TOPLEFT", isel, "TOPLEFT", 14, -10)
		end
		if tRaid and tDung then
			tRaid:ClearAllPoints()
			tRaid:Point("LEFT", tDung, "RIGHT", 6, 0)
		end

		SyncTierTabs()

		local dd = isel.tierDropDown or _G.EncounterJournalInstanceSelectTierDropDown
		if dd then
			S:HandleDropDownBox(dd, 196)
			dd:ClearAllPoints()
			dd:Point("TOPRIGHT", isel, "TOPRIGHT", -6, -8)
		end

		local sbInst = (isel.scroll and isel.scroll.ScrollBar) or _G.EncounterJournalInstanceSelectScrollFrameScrollBar
		if sbInst then PS.SkinScrollBarSafe(sbInst) end
	end

	-- Encounter / Instance Detail
	local enc = EJ.encounter or _G.EncounterJournalEncounterFrame
	if enc then
		local inst = enc.instance or _G.EncounterJournalEncounterFrameInstanceFrame
		if inst then
			local loreBG = inst.loreBG or _G.EncounterJournalEncounterFrameInstanceFrameBG
			if loreBG then
				loreBG:SetSize(350, 256)
				loreBG:ClearAllPoints()
				loreBG:SetPoint("TOP", 0, -45)
				loreBG:SetTexCoord(0.06, 0.71, 0.08, 0.582)
				loreBG:CreateBackdrop("Default")
			end
			local title = inst.title or _G.EncounterJournalEncounterFrameInstanceFrameTitle
			if title then
				title:ClearAllPoints()
				title:SetPoint("TOP", 0, -65)
				title:SetTextColor(1, 0.82, 0)
			end
			if inst.titleBG and loreBG then
				inst.titleBG:ClearAllPoints()
				inst.titleBG:SetPoint("TOP", loreBG)
			end

			local mapBtn = inst.mapButton or _G.EncounterJournalEncounterFrameInstanceFrameMapButton
			if mapBtn and not mapBtn._elvEJMapBtn then
				mapBtn._elvEJMapBtn = true
				local mapTex = mapBtn.texture or _G.EncounterJournalEncounterFrameInstanceFrameMapButtonTexture
				local mapShadow = _G.EncounterJournalEncounterFrameInstanceFrameMapButtonShadow
				if mapShadow then PS.KillTexture(mapShadow) end
				if loreBG and loreBG.backdrop then
					mapBtn:ClearAllPoints()
					mapBtn:Point("BOTTOMLEFT", loreBG.backdrop, 6, 6)
				end
				mapBtn:SetTemplate("Default")
				mapBtn:SetBackdropColor(0.08, 0.08, 0.08, 0.90)
				mapBtn:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.95)
				PS.ApplyButtonHover(mapBtn)
				if mapTex then
					mapTex:SetDrawLayer("ARTWORK")
					mapTex:ClearAllPoints()
					mapTex:SetInside(mapBtn, 1, 1)
				end
			end

			local loreBar = (inst.loreScroll and inst.loreScroll.ScrollBar) or _G.EncounterJournalEncounterFrameInstanceFrameLoreScrollFrameScrollBar
			if loreBar then PS.SkinScrollBarSafe(loreBar) end
			local loreText = (inst.loreScroll and inst.loreScroll.child and inst.loreScroll.child.lore) or _G.EncounterJournalEncounterFrameInstanceFrameLoreScrollFrameScrollChildLore
			if loreText then loreText:SetTextColor(0.90, 0.88, 0.84) end
		end

		local info = enc.info or _G.EncounterJournalEncounterFrameInfo
		if info then
			info:StripTextures(nil, true)

			-- Clean vertical divider between left (bosses) and right (loot/abilities/model) columns
			if not info._elvCenterDiv then
				local div = info:CreateTexture(nil, "BORDER")
				div:SetTexture(E.media.blankTex)
				div:SetVertexColor(0.24, 0.24, 0.24, 0.80)
				div:Width(1)
				div:Point("TOP", info, "TOP", -10, -8)
				div:Point("BOTTOM", info, "BOTTOM", -10, 8)
				info._elvCenterDiv = div
			end

			-- Clean up the round Blizzard border on InstanceButton (top-left of boss list)
			local instBtn = info.instanceButton or _G.EncounterJournalEncounterFrameInfoInstanceButton
			if instBtn and not instBtn._elvEJInstBtn then
				instBtn._elvEJInstBtn = true
				local icon = instBtn.icon or _G.EncounterJournalEncounterFrameInfoInstanceButtonIcon
				for rIdx = 1, instBtn:GetNumRegions() do
					local r = select(rIdx, instBtn:GetRegions())
					if r and r:IsObjectType("Texture") and r ~= icon then
						PS.KillTexture(r)
					end
				end
				instBtn:Size(34, 34)
				instBtn:SetTemplate("Default")
				instBtn:SetBackdropColor(0, 0, 0, 0)
				instBtn:SetBackdropBorderColor(0.85, 0.68, 0.22, 0.70)
				if icon then
					icon:SetDrawLayer("ARTWORK")
					icon:ClearAllPoints()
					icon:SetInside(instBtn, 1, 1)
					icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				end
			end

			if _G.EncounterJournalEncounterFrameInfoInstanceTitle then
				_G.EncounterJournalEncounterFrameInfoInstanceTitle:SetTextColor(1, 0.82, 0)
			end
			if _G.EncounterJournalEncounterFrameInfoEncounterTitle then
				_G.EncounterJournalEncounterFrameInfoEncounterTitle:SetTextColor(1, 0.82, 0)
			end

			-- Side tabs (Overview / Loot / Boss / Model) — compact 40x40 with gold active border
			local function SkinEncounterTab(tab)
				if not tab or tab._elvEJSideTab then return end
				tab._elvEJSideTab = true
				tab:Size(40, 40)
				tab:SetTemplate("Default")
				tab:SetBackdropColor(unpack(PS.COL_BTN_BG))
				tab:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
				tab:SetNormalTexture("")
				tab:SetPushedTexture("")
				tab:SetHighlightTexture("")
				tab:SetDisabledTexture("")

				local nm = tab:GetName() or ""
				local unsel = tab.unselected or _G[nm .. "Unselect"]
				local sel = tab.selected or _G[nm .. "Select"]
				if unsel then
					unsel:ClearAllPoints()
					unsel:SetInside(tab, 4, 4)
				end
				if sel then
					sel:ClearAllPoints()
					sel:SetInside(tab, 4, 4)
				end

				tab:HookScript("OnClick", SyncSideTabs)
				tab:HookScript("OnEnter", function(self)
					self:SetBackdropBorderColor(1, 0.82, 0, 1)
				end)
				tab:HookScript("OnLeave", SyncSideTabs)
			end

			local tOverview = info.overviewTab or _G.EncounterJournalEncounterFrameInfoOverviewTab
			local tLoot = info.lootTab or _G.EncounterJournalEncounterFrameInfoLootTab
			local tBoss = info.bossTab or _G.EncounterJournalEncounterFrameInfoBossTab
			local tModel = info.modelTab or _G.EncounterJournalEncounterFrameInfoModelTab
			local tMythic = _G.EncounterJournalEncounterFrameInfoMythicChestTab

			SkinEncounterTab(tOverview)
			if tOverview then
				tOverview:ClearAllPoints()
				tOverview:Point("TOPLEFT", info, "TOPRIGHT", 6, -30)
			end
			SkinEncounterTab(tLoot)
			if tLoot and tOverview then
				tLoot:ClearAllPoints()
				tLoot:Point("TOP", tOverview, "BOTTOM", 0, -4)
			end
			SkinEncounterTab(tBoss)
			if tBoss and tLoot then
				tBoss:ClearAllPoints()
				tBoss:Point("TOP", tLoot, "BOTTOM", 0, -4)
			end
			SkinEncounterTab(tModel)
			if tModel and tBoss then
				tModel:ClearAllPoints()
				tModel:Point("TOP", tBoss, "BOTTOM", 0, -4)
			end
			if tMythic then
				SkinEncounterTab(tMythic)
			end
			SyncSideTabs()

			local sbBosses = (info.bossesScroll and info.bossesScroll.ScrollBar) or _G.EncounterJournalEncounterFrameInfoBossesScrollFrameScrollBar
			if sbBosses then PS.SkinScrollBarSafe(sbBosses) end
			local bossesDesc = (info.bossesScroll and info.bossesScroll.child and info.bossesScroll.child.description) or _G.EncounterJournalEncounterFrameInfoBossesScrollFrameScrollChildDescription
			if bossesDesc then bossesDesc:SetTextColor(0.90, 0.88, 0.84) end

			local diffBtn = info.difficulty or _G.EncounterJournalEncounterFrameInfoDifficulty
			if diffBtn then
				SkinEJPrimeBtn(diffBtn, false)
				if (diffBtn:GetWidth() or 0) < 104 then diffBtn:SetWidth(104) end
			end
			local resetBtn = info.reset or _G.EncounterJournalEncounterFrameInfoResetButton
			if resetBtn and not resetBtn._elvEJResetBtn then
				resetBtn._elvEJResetBtn = true
				local iconTex = resetBtn.texture or _G.EncounterJournalEncounterFrameInfoResetButtonTexture
				if resetBtn.SetNormalTexture then resetBtn:SetNormalTexture("") end
				if resetBtn.SetPushedTexture then resetBtn:SetPushedTexture("") end
				if resetBtn.SetHighlightTexture then resetBtn:SetHighlightTexture("") end
				if resetBtn.SetDisabledTexture then resetBtn:SetDisabledTexture("") end
				for rIdx = 1, resetBtn:GetNumRegions() do
					local r = select(rIdx, resetBtn:GetRegions())
					if r and r:IsObjectType("Texture") and r ~= iconTex then
						PS.KillTexture(r)
					end
				end
				resetBtn:SetTemplate("Default")
				resetBtn:SetBackdropColor(unpack(PS.COL_BTN_BG))
				resetBtn:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
				PS.ApplyButtonHover(resetBtn)
				if iconTex then
					iconTex:SetDrawLayer("OVERLAY")
					iconTex:ClearAllPoints()
					iconTex:Point("CENTER", resetBtn, "CENTER", 0, 0)
				end
			end

			local sbDetails = (info.detailsScroll and info.detailsScroll.ScrollBar) or _G.EncounterJournalEncounterFrameInfoDetailsScrollFrameScrollBar
			if sbDetails then PS.SkinScrollBarSafe(sbDetails) end
			local detDesc = (info.detailsScroll and info.detailsScroll.child and info.detailsScroll.child.description) or _G.EncounterJournalEncounterFrameInfoDetailsScrollFrameScrollChildDescription
			if detDesc then detDesc:SetTextColor(0.90, 0.88, 0.84) end

			local sbOver = (info.overviewScroll and info.overviewScroll.ScrollBar) or _G.EncounterJournalEncounterFrameInfoOverviewScrollFrameScrollBar
			if sbOver then PS.SkinScrollBarSafe(sbOver) end
			local overDesc = (info.overviewScroll and info.overviewScroll.child and info.overviewScroll.child.loreDescription) or _G.EncounterJournalEncounterFrameInfoOverviewScrollFrameScrollChildLoreDescription
			if overDesc then overDesc:SetTextColor(0.90, 0.88, 0.84) end

			local lootScroll = info.lootScroll or _G.EncounterJournalEncounterFrameInfoLootScrollFrame
			if lootScroll then
				local filterBtn = lootScroll.filter or _G.EncounterJournalEncounterFrameInfoLootScrollFrameFilterToggle
				local slotBtn = lootScroll.slotFilter or _G.EncounterJournalEncounterFrameInfoLootScrollFrameSlotFilterToggle
				if filterBtn then SkinEJPrimeBtn(filterBtn, false) end
				if slotBtn then SkinEJPrimeBtn(slotBtn, false) end

				local sbLoot = lootScroll.scrollBar or _G.EncounterJournalEncounterFrameInfoLootScrollFrameScrollBar
				if sbLoot then PS.SkinScrollBarSafe(sbLoot) end

				local cfc = _G.EncounterJournalEncounterFrameInfoLootScrollFrameClassFilterClearFrame
				if cfc then
					cfc:StripTextures()
					cfc:SetTemplate("Default")
					cfc:SetBackdropColor(unpack(PS.COL_CARD_BG))
					cfc:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.85)
					local exitBtn = _G.EncounterJournalEncounterFrameInfoLootScrollFrameClassFilterClearFrameExitButton
					if exitBtn then
						S:HandleCloseButton(exitBtn)
						exitBtn:Size(20, 20)
					end
				end

				-- Loot item cards: graphite card + quality-colored 1px border ONLY on the icon (not the whole card!)
				local buttons = lootScroll.buttons
				local count = buttons and #buttons or 10
				for i = 1, count do
					local item = (buttons and buttons[i]) or _G["EncounterJournalEncounterFrameInfoLootScrollFrameButton" .. i]
					if item and not item._elvEJLootCard then
						item._elvEJLootCard = true
						local ic = item.icon or _G["EncounterJournalEncounterFrameInfoLootScrollFrameButton" .. i .. "Icon"]

						if item.bossTexture then item.bossTexture:SetAlpha(0) end
						if item.bosslessTexture then item.bosslessTexture:SetAlpha(0) end

						item:SetTemplate("Default")
						item:SetBackdropColor(unpack(PS.COL_CARD_BG))
						item:SetBackdropBorderColor(0.24, 0.24, 0.24, 0.90)
						item:HookScript("OnEnter", function(self)
							self:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
							self:SetBackdropBorderColor(0.85, 0.68, 0.22, 0.85)
						end)
						item:HookScript("OnLeave", function(self)
							self:SetBackdropColor(unpack(PS.COL_CARD_BG))
							self:SetBackdropBorderColor(0.24, 0.24, 0.24, 0.90)
						end)

						-- Dedicated 1px icon frame so quality border frames ONLY the icon cleanly
						if ic then
							ic:SetTexCoord(unpack(E.TexCoords))
							ic:SetDrawLayer("ARTWORK")
							local iconHolder = CreateFrame("Frame", nil, item)
							iconHolder:SetOutside(ic, 1, 1)
							iconHolder:SetTemplate("Default")
							iconHolder:SetBackdropColor(0, 0, 0, 0)
							iconHolder:SetFrameLevel(item:GetFrameLevel() + 1)
							item._elvIconBorder = iconHolder
						end

						if item.armorType then item.armorType:SetTextColor(0.76, 0.76, 0.76) end
						if item.slot then item.slot:SetTextColor(0.76, 0.76, 0.76) end
						if item.boss then item.boss:SetTextColor(0.72, 0.72, 0.72) end

						if item.IconBorder then
							item.IconBorder:SetAlpha(0)
							if item._elvIconBorder then
								hooksecurefunc(item.IconBorder, "SetVertexColor", function(_, r, g, b)
									item._elvIconBorder:SetBackdropBorderColor(r, g, b, 1)
								end)
								hooksecurefunc(item.IconBorder, "Hide", function()
									item._elvIconBorder:SetBackdropBorderColor(0.28, 0.28, 0.28, 1)
								end)
							end
						end
					end
				end
			end

			if _G.EncounterJournalEncounterFrameInfoModelFrameShadow then
				_G.EncounterJournalEncounterFrameInfoModelFrameShadow:SetAlpha(0)
			end
			if _G.EncounterJournalEncounterFrameInfoModelFrameTitleBG then
				_G.EncounterJournalEncounterFrameInfoModelFrameTitleBG:SetAlpha(0)
			end
		end
	end

	-- Optional SuggestFrame buttons
	if _G.EncounterJournalSuggestFrameSuggestion1Button then SkinEJPrimeBtn(_G.EncounterJournalSuggestFrameSuggestion1Button, false) end
	if _G.EncounterJournalSuggestFrameSuggestion2CenterDisplayButton then SkinEJPrimeBtn(_G.EncounterJournalSuggestFrameSuggestion2CenterDisplayButton, false) end
	if _G.EncounterJournalSuggestFrameSuggestion3CenterDisplayButton then SkinEJPrimeBtn(_G.EncounterJournalSuggestFrameSuggestion3CenterDisplayButton, false) end
	if _G.EncounterJournalSuggestFrameSuggestion1PrevButton then S:HandleNextPrevButton(_G.EncounterJournalSuggestFrameSuggestion1PrevButton) end
	if _G.EncounterJournalSuggestFrameSuggestion1NextButton then S:HandleNextPrevButton(_G.EncounterJournalSuggestFrameSuggestion1NextButton) end

	-- Bottom tabs
	for i = 1, 3 do
		local tab = _G["EncounterJournalTab" .. i]
		if tab then
			if tab.HighlightLeft and tab.HighlightLeft.StripTextures then tab.HighlightLeft:StripTextures() end
			if tab.HighlightMiddle and tab.HighlightMiddle.StripTextures then tab.HighlightMiddle:StripTextures() end
			if tab.HighlightRight and tab.HighlightRight.StripTextures then tab.HighlightRight:StripTextures() end
			S:HandleTab(tab)
		end
	end

	-- Initial pass
	SkinInstanceButtons(EJ)
	SkinBossButtons()
	SkinInfoHeaders()

	-- Dynamic hooks
	local function SkinAttuneBar()
		for _, host in ipairs({ EJ, EJ.navBar or _G.EncounterJournalNavBar }) do
			if host and host.GetNumChildren then
				for i = 1, host:GetNumChildren() do
					local c = select(i, host:GetChildren())
					if c and c:IsObjectType("StatusBar") and not c._elvEJBar then
						c._elvEJBar = true
						c:SetStatusBarTexture(E.media.normTex)
						if not c.backdrop then
							c:CreateBackdrop("Default")
							c.backdrop:SetBackdropColor(unpack(PS.COL_BAR_BG))
						end
					end
				end
			end
		end
	end
	SkinAttuneBar()

	EJ:HookScript("OnShow", function()
		SyncTierTabs()
		SyncSideTabs()
		SkinNavBarDynamicButtons()
		SkinAttuneBar()
	end)
	if type(_G.EJ_ContentTab_Select) == "function" then
		hooksecurefunc("EJ_ContentTab_Select", SyncTierTabs)
	end
	if type(_G.EncounterJournal_TierDropDown_Select) == "function" then
		hooksecurefunc("EncounterJournal_TierDropDown_Select", SyncTierTabs)
	end
	if type(_G.EncounterJournal_ListInstances) == "function" then
		hooksecurefunc("EncounterJournal_ListInstances", function()
			SkinInstanceButtons(EJ)
			SyncTierTabs()
		end)
	end
	if type(_G.EncounterJournal_DisplayInstance) == "function" then
		hooksecurefunc("EncounterJournal_DisplayInstance", function()
			SkinBossButtons()
			SkinNavBarDynamicButtons()
			SyncSideTabs()
		end)
	end
	if type(_G.EncounterJournal_DisplayEncounter) == "function" then
		hooksecurefunc("EncounterJournal_DisplayEncounter", function()
			SkinNavBarDynamicButtons()
			SyncSideTabs()
		end)
	end
	if type(_G.EncounterJournal_ToggleHeaders) == "function" then
		hooksecurefunc("EncounterJournal_ToggleHeaders", SkinInfoHeaders)
	end
	if type(_G.EncounterJournal_SetBullets) == "function" then
		hooksecurefunc("EncounterJournal_SetBullets", function(object)
			local parent = object and object:GetParent()
			if parent and parent.Bullets then
				for _, bullet in pairs(parent.Bullets) do
					if not bullet.isSkinned and bullet.Text then
						bullet.Text:SetTextColor(0.90, 0.88, 0.84)
						bullet.isSkinned = true
					end
				end
			end
		end)
	end
	if type(_G.NavBar_AddButton) == "function" then
		hooksecurefunc("NavBar_AddButton", SkinNavBarDynamicButtons)
	end
end

local function LoadSkin()
	if not PS.IsEnabled("primeEncounterJournal") then return end
	local done = false

	local function TrySkin()
		if not done and _G.EncounterJournal then
			SkinEncounterJournal(_G.EncounterJournal)
			done = true
		end
		return done
	end

	if TrySkin() then return end

	if type(_G.EncounterJournal_LoadUI) == "function" then
		hooksecurefunc("EncounterJournal_LoadUI", TrySkin)
	end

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

S:AddCallback("Prime_EncounterJournal", LoadSkin)
