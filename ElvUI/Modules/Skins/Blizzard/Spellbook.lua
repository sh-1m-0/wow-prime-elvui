local E, L, V, P, G = unpack(select(2, ...))
local S
if E and E.GetModule then
    S = E:GetModule("Skins")
end
if not S then return end

local function SkinsEnabled()
    local priv = E.private or {}
    local skins = priv.skins or {}
    local blizz = skins.blizzard or {}
    if skins.enable == false then return false end
    if blizz.enable == false then return false end
    return true
end

local function LoadSkin()
    if not SkinsEnabled() or not SpellBookFrame then return end

	if SpellBookFrame.StripTextures then SpellBookFrame:StripTextures(true) end
	if not SpellBookFrame.backdrop and SpellBookFrame.CreateBackdrop then
		SpellBookFrame:CreateBackdrop("Transparent", nil, nil, nil, true)
	end
	if SpellBookFrame.backdrop and SpellBookFrame.backdrop.SetAllPoints then
		SpellBookFrame.backdrop:SetAllPoints(SpellBookFrame)
	end

    if SpellBookPageText and SpellBookPageText.SetTextColor then
        SpellBookPageText:SetTextColor(0.8, 0.8, 0.8)
    end

    if S.HandleEditBox and SpellBookFrameSearchBox then
        S:HandleEditBox(SpellBookFrameSearchBox)
    end

	local SkinPrimeRetinueTab, SkinPrimeRetinueTabCover, SkinPrimeRetinueFrame
	local dimmedSpellBookChildren = {}

	local function ShouldKeepSpellBookChild(child)
		if not child then return true end
		if child == SpellBookFrame.backdrop
			or child == _G["ElvUI_PrimeSpellbook"]
			or child == _G["ElvUI_PrimeProfessions"]
			or child == _G["ElvUI_PrimeCompanions"]
			or child == _G["PrimeRetinueFrame"]
			or child == _G["PrimeRetinueTab"]
			or child == _G["PrimeRetinueTabCover"]
			or child == _G["SpellBookFrameCloseButton"]
			or child == _G["SpellBookCloseButton"] then
			return true
		end
		local name = child.GetName and child:GetName()
		if type(name) == "string" and name:find("^SpellBookFrameTabButton%d+$") then
			return true
		end
		return false
	end

	local function UpdatePrimeRetinueContentVisibility()
		if not SpellBookFrame then return end
		local retinue = _G["PrimeRetinueFrame"]
		local isRetinueShown = retinue and retinue.IsShown and retinue:IsShown()

		if isRetinueShown then
			for i = 1, SpellBookFrame:GetNumChildren() do
				local child = select(i, SpellBookFrame:GetChildren())
				if child and not ShouldKeepSpellBookChild(child) and child.SetAlpha then
					if dimmedSpellBookChildren[child] == nil and child.GetAlpha then
						dimmedSpellBookChildren[child] = child:GetAlpha()
					end
					child:SetAlpha(0)
				end
			end
			if SpellBookPageText and SpellBookPageText.SetAlpha then
				SpellBookPageText:SetAlpha(0)
			end
		else
			for child, prevAlpha in pairs(dimmedSpellBookChildren) do
				if child and child.SetAlpha then
					child:SetAlpha(prevAlpha or 1)
				end
				dimmedSpellBookChildren[child] = nil
			end
			if SpellBookPageText and SpellBookPageText.SetAlpha then
				SpellBookPageText:SetAlpha(1)
			end
		end
	end

	local function GetLastVisibleSpellBookTab()
		local lastVisible, lastAny
		local i = 1
		while true do
			local t = _G["SpellBookFrameTabButton"..i]
			if not t then break end
			lastAny = t
			if t.IsShown and t:IsShown() then
				lastVisible = t
			end
			i = i + 1
		end
		return lastVisible or lastAny
	end

	local function AnchorPrimeRetinueTab(tab)
		if not tab or tab.isFixingPoint then return end
		tab.isFixingPoint = true

		if tab.Size then
			tab:Size(100, 30)
		else
			tab:SetWidth(100)
			tab:SetHeight(30)
		end

		tab:ClearAllPoints()
		local prevTab = GetLastVisibleSpellBookTab()
		if prevTab and prevTab ~= tab then
			tab:SetPoint("LEFT", prevTab, "RIGHT", 0, 0)
		else
			tab:SetPoint("BOTTOMLEFT", SpellBookFrame, "BOTTOMLEFT", 0, -30)
		end

		local fs = tab.GetFontString and tab:GetFontString()
		if fs and fs.ClearAllPoints and fs.SetPoint then
			fs:ClearAllPoints()
			fs:SetPoint("CENTER", tab, "CENTER", 0, 0)
		end

		tab.isFixingPoint = nil
	end

	SkinPrimeRetinueTabCover = function()
		local cover = _G["PrimeRetinueTabCover"]
		if not cover then return end

		if not cover.isPrimeSkinned then
			for i = 1, cover:GetNumChildren() do
				local child = select(i, cover:GetChildren())
				if child and child ~= cover.backdrop then
					for j = 1, child:GetNumRegions() do
						local region = select(j, child:GetRegions())
						local tex = region and region.GetTexture and region:GetTexture()
						if type(tex) == "string" and tex:find("CalloutGlow", 1, true) then
							if child.StripTextures then child:StripTextures() end
							if child.Hide then child:Hide() end
							break
						end
					end
				end
			end

			if cover.StripTextures then cover:StripTextures() end
			if cover.GetBackdrop and cover:GetBackdrop() and cover.SetBackdrop then
				cover:SetBackdrop(nil)
			end

			local n = cover.GetNormalTexture and cover:GetNormalTexture()
			if n and n.SetTexture then n:SetTexture(nil) end
			local p = cover.GetPushedTexture and cover:GetPushedTexture()
			if p and p.SetTexture then p:SetTexture(nil) end
			local d = cover.GetDisabledTexture and cover:GetDisabledTexture()
			if d and d.SetTexture then d:SetTexture(nil) end
			local h = cover.GetHighlightTexture and cover:GetHighlightTexture()
			if h and h.SetTexture then h:SetTexture(nil) end

			if S.HandleTab then S:HandleTab(cover) end

			if cover.backdrop and cover.backdrop.SetInside then
				cover.backdrop:SetInside(cover, 0, 0)
			end
			if cover.SetHitRectInsets then
				cover:SetHitRectInsets(0, 0, 0, 0)
			end

			if hooksecurefunc then
				if cover.SetNormalTexture then
					hooksecurefunc(cover, "SetNormalTexture", function(self, tex)
						if tex and tex ~= "" then self:SetNormalTexture("") end
					end)
				end
				if cover.SetPushedTexture then
					hooksecurefunc(cover, "SetPushedTexture", function(self, tex)
						if tex and tex ~= "" then self:SetPushedTexture("") end
					end)
				end
				if cover.SetDisabledTexture then
					hooksecurefunc(cover, "SetDisabledTexture", function(self, tex)
						if tex and tex ~= "" then self:SetDisabledTexture("") end
					end)
				end
				if cover.SetHighlightTexture then
					hooksecurefunc(cover, "SetHighlightTexture", function(self, tex)
						if tex and tex ~= "" then self:SetHighlightTexture("") end
					end)
				end
			end

			if cover.HookScript then
				cover:HookScript("OnShow", SkinPrimeRetinueTabCover)
			end

			cover.isPrimeSkinned = true
		end

		if cover.Size then
			cover:Size(100, 30)
		else
			cover:SetWidth(100)
			cover:SetHeight(30)
		end

		local fs = cover.GetFontString and cover:GetFontString()
		if fs and fs.ClearAllPoints and fs.SetPoint then
			fs:ClearAllPoints()
			fs:SetPoint("CENTER", cover, "CENTER", 0, 0)
		end
	end

	SkinPrimeRetinueFrame = function()
		local frame = _G["PrimeRetinueFrame"]
		if not frame then
			UpdatePrimeRetinueContentVisibility()
			return
		end

		if frame.GetBackdrop and frame:GetBackdrop() and frame.SetBackdrop then
			frame:SetBackdrop(nil)
		end

		local function StripBookTextures(f)
			if not f or f == frame.backdrop then return end
			for i = 1, f:GetNumRegions() do
				local region = select(i, f:GetRegions())
				if region and region.IsObjectType then
					if region:IsObjectType("Texture") then
						local tex = region.GetTexture and region:GetTexture()
						if type(tex) == "string" then
							local lowerTex = tex:lower()
							if lowerTex:find("rt_bk1", 1, true) or lowerTex:find("rt_bk2", 1, true) then
								region:SetTexture(nil)
								if region.SetAlpha then region:SetAlpha(0) end
								if region.Hide then region:Hide() end
								if hooksecurefunc and region.SetTexture and not region.isPrimeBkHooked then
									hooksecurefunc(region, "SetTexture", function(self, newTex)
										if type(newTex) == "string" then
											local lt = newTex:lower()
											if lt:find("rt_bk1", 1, true) or lt:find("rt_bk2", 1, true) then
												self:SetTexture(nil)
												if self.SetAlpha then self:SetAlpha(0) end
												if self.Hide then self:Hide() end
											end
										end
									end)
									region.isPrimeBkHooked = true
								end
							end
						end
					elseif region:IsObjectType("FontString") and region.GetTextColor and region.SetTextColor then
						local r, g, b = region:GetTextColor()
						if r and g and b and r < 0.35 and g < 0.25 and b < 0.15 then
							region:SetTextColor(0.9, 0.9, 0.9)
						end
					end
				end
			end
		end

		StripBookTextures(frame)
		for i = 1, frame:GetNumChildren() do
			local child = select(i, frame:GetChildren())
			if child and child ~= frame.backdrop then
				if child.GetBackdrop and child:GetBackdrop() and child.SetBackdrop then
					child:SetBackdrop(nil)
				end
				StripBookTextures(child)
				if child.HookScript and not child.isPrimeBkHooked then
					child:HookScript("OnShow", SkinPrimeRetinueFrame)
					child.isPrimeBkHooked = true
				end
			end
		end

		if frame.HookScript and not frame.isPrimeFrameHooked then
			frame:HookScript("OnShow", SkinPrimeRetinueFrame)
			frame:HookScript("OnHide", UpdatePrimeRetinueContentVisibility)
			frame.isPrimeFrameHooked = true
		end

		UpdatePrimeRetinueContentVisibility()
	end

	SkinPrimeRetinueTab = function()
		local tab = _G["PrimeRetinueTab"]
		if not tab then return end

		if not tab.isPrimeSkinned then
			if tab.StripTextures then tab:StripTextures() end
			if tab.GetBackdrop and tab:GetBackdrop() and tab.SetBackdrop then
				tab:SetBackdrop(nil)
			end

			local n = tab.GetNormalTexture and tab:GetNormalTexture()
			if n and n.SetTexture then n:SetTexture(nil) end
			local p = tab.GetPushedTexture and tab:GetPushedTexture()
			if p and p.SetTexture then p:SetTexture(nil) end
			local d = tab.GetDisabledTexture and tab:GetDisabledTexture()
			if d and d.SetTexture then d:SetTexture(nil) end
			local h = tab.GetHighlightTexture and tab:GetHighlightTexture()
			if h and h.SetTexture then h:SetTexture(nil) end

			if S.HandleTab then S:HandleTab(tab) end

			if tab.backdrop and tab.backdrop.SetInside then
				tab.backdrop:SetInside(tab, 0, 0)
			end
			if tab.SetHitRectInsets then
				tab:SetHitRectInsets(0, 0, 0, 0)
			end

			if hooksecurefunc then
				if tab.SetNormalTexture then
					hooksecurefunc(tab, "SetNormalTexture", function(self, tex)
						if tex and tex ~= "" then self:SetNormalTexture("") end
					end)
				end
				if tab.SetPushedTexture then
					hooksecurefunc(tab, "SetPushedTexture", function(self, tex)
						if tex and tex ~= "" then self:SetPushedTexture("") end
					end)
				end
				if tab.SetDisabledTexture then
					hooksecurefunc(tab, "SetDisabledTexture", function(self, tex)
						if tex and tex ~= "" then self:SetDisabledTexture("") end
					end)
				end
				if tab.SetHighlightTexture then
					hooksecurefunc(tab, "SetHighlightTexture", function(self, tex)
						if tex and tex ~= "" then self:SetHighlightTexture("") end
					end)
				end
				hooksecurefunc(tab, "SetPoint", function(self)
					AnchorPrimeRetinueTab(self)
				end)
			end

			if tab.HookScript then
				tab:HookScript("OnShow", function()
					AnchorPrimeRetinueTab(tab)
					SkinPrimeRetinueTabCover()
					SkinPrimeRetinueFrame()
				end)
				tab:HookScript("OnClick", function()
					AnchorPrimeRetinueTab(tab)
					SkinPrimeRetinueTabCover()
					SkinPrimeRetinueFrame()
				end)
			end

			tab.isPrimeSkinned = true
		end

		AnchorPrimeRetinueTab(tab)
		SkinPrimeRetinueTabCover()
		SkinPrimeRetinueFrame()
	end

	do
		local i, prev = 1, nil
		while true do
			local tab = _G["SpellBookFrameTabButton"..i]
			if not tab then break end
	
			tab:Size(100, 30)
			tab:ClearAllPoints()
			if i == 1 then
				tab:SetPoint("BOTTOMLEFT", SpellBookFrame, "BOTTOMLEFT", 0, -30)
			else
				tab:SetPoint("LEFT", prev, "RIGHT", 0, 0)                       
			end
	
			local n = tab.GetNormalTexture and tab:GetNormalTexture()
			if n and n.SetTexture then n:SetTexture(nil) end
			local d = tab.GetDisabledTexture and tab:GetDisabledTexture()
			if d and d.SetTexture then d:SetTexture(nil) end
			if S.HandleTab then S:HandleTab(tab) end
	
			if tab.backdrop and tab.backdrop.SetInside then
				tab.backdrop:SetInside(tab, 0, 0)
			end

			if tab.HookScript and not tab.isPrimeCoverHooked then
				tab:HookScript("OnClick", function()
					SkinPrimeRetinueTab()
					SkinPrimeRetinueTabCover()
					SkinPrimeRetinueFrame()
				end)
				tab.isPrimeCoverHooked = true
			end
	
			prev = tab
			i = i + 1
		end
	end

	SkinPrimeRetinueTab()
	SkinPrimeRetinueFrame()
	if SpellBookFrame and SpellBookFrame.HookScript and not SpellBookFrame.isPrimeRetinueHooked then
		SpellBookFrame:HookScript("OnShow", function()
			SkinPrimeRetinueTab()
			SkinPrimeRetinueTabCover()
			SkinPrimeRetinueFrame()
		end)
		if hooksecurefunc and type(SpellBookFrame_Update) == "function" then
			hooksecurefunc("SpellBookFrame_Update", function()
				SkinPrimeRetinueTab()
				SkinPrimeRetinueTabCover()
				SkinPrimeRetinueFrame()
			end)
		end
		SpellBookFrame.isPrimeRetinueHooked = true
	end

    if S.HandleNextPrevButton then
        if SpellBookPrevPageButton then S:HandleNextPrevButton(SpellBookPrevPageButton, nil, nil, true) end
        if SpellBookNextPageButton then S:HandleNextPrevButton(SpellBookNextPageButton, nil, nil, true) end
    end

    if S.HandleCloseButton and SpellBookCloseButton then
        local parentForClose = (SpellBookFrame and SpellBookFrame.backdrop) or SpellBookFrame
        S:HandleCloseButton(SpellBookCloseButton, parentForClose)
    end

    if ShowAllSpellRanksCheckBox and S.HandleCheckBox then
        S:HandleCheckBox(ShowAllSpellRanksCheckBox)
    end

    do
        local i = 1
        while true do
            local sideTab = _G["SpellBookSkillLineTab"..i]
            if not sideTab then break end
            if sideTab.StripTextures then sideTab:StripTextures() end
            if not sideTab.backdrop and sideTab.CreateBackdrop then
                sideTab:CreateBackdrop("Default")
                if sideTab.backdrop.SetInside then sideTab.backdrop:SetInside(sideTab, 6, 6) end
            end
            local icon = sideTab.GetNormalTexture and sideTab:GetNormalTexture()
            if icon and icon.SetTexCoord then
                icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                if sideTab.backdrop and icon.SetParent then icon:SetParent(sideTab.backdrop) end
                if icon.SetPoint then icon:SetPoint("TOPLEFT", sideTab.backdrop, "TOPLEFT", 1, -1) end
                if icon.SetPoint then icon:SetPoint("BOTTOMRIGHT", sideTab.backdrop, "BOTTOMRIGHT", -1, 1) end
            end
            local p = sideTab.GetPushedTexture and sideTab:GetPushedTexture()
            if p and p.SetTexture then p:SetTexture(nil) end
            local h = sideTab.GetHighlightTexture and sideTab:GetHighlightTexture()
            if h and h.SetTexture then h:SetTexture(nil) end
            i = i + 1
        end
    end

    do
        local i = 1
        while true do
            local btn = _G["SpellButton"..i]
            if not btn then break end
            local icon = btn.iconTexture or btn.Icon
            if icon and icon.SetTexCoord then
                icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end
            if btn.GetHighlightTexture then
                local hl = btn:GetHighlightTexture()
                if hl and hl.SetTexture then hl:SetTexture(nil) end
            end
            if btn.SetCheckedTexture then
                btn:SetCheckedTexture(nil)
            end
            i = i + 1
        end
    end

	-- Профессии WoW Prime (SpellBookProfessionFrame: PrimaryRow1..12 + SecondaryProfession1..3)
	-- Если подключён новый модуль PrimeProfessions.lua, старую 2-колоночную раскладку пропускаем.
	if not _G.ElvUI_PrimeProfessionsEnabled then
		local profFrame = _G["SpellBookProfessionFrame"]
		if profFrame then
			local normTex = (E and E.media and E.media.normTex) or "Interface\\TargetingFrame\\UI-StatusBar"
			local blankTex = (E and E.media and E.media.blankTex) or "Interface\\Buttons\\WHITE8x8"
			local primeFillsTex = "Interface\\AddOns\\PrimeMicroMenu\\Art\\Professions\\Fills"
			local hasPrimeFills = (type(GetAddOnInfo) == "function" and GetAddOnInfo("PrimeMicroMenu") ~= nil)

			local profBands = {}
			local function RegisterProfBand(idx, globalName, ruName, enName)
				local y0 = (idx - 1) * 36
				if globalName and globalName ~= "" then profBands[globalName] = y0 end
				if ruName then profBands[ruName] = y0 end
				if enName then profBands[enName] = y0 end
			end
			RegisterProfBand(1,  _G.TRADESKILL_ALCHEMY,       "Алхимия",              "Alchemy")
			RegisterProfBand(2,  _G.TRADESKILL_BLACKSMITHING, "Кузнечное дело",       "Blacksmithing")
			RegisterProfBand(3,  _G.PROFESSION_COOKING,       "Кулинария",            "Cooking")
			RegisterProfBand(4,  _G.TRADESKILL_ENCHANTING,    "Наложение чар",        "Enchanting")
			RegisterProfBand(5,  _G.TRADESKILL_ENGINEERING,   "Инженерное дело",      "Engineering")
			RegisterProfBand(6,  _G.PROFESSION_FIRST_AID,     "Первая помощь",        "First Aid")
			RegisterProfBand(7,  _G.PROFESSION_FISHING,       "Рыбная ловля",         "Fishing")
			RegisterProfBand(8,  _G.TRADESKILL_HERBALISM,     "Травничество",         "Herbalism")
			RegisterProfBand(9,  _G.TRADESKILL_INSCRIPTION,   "Начертание",           "Inscription")
			RegisterProfBand(10, _G.TRADESKILL_JEWELCRAFTING, "Ювелирное дело",       "Jewelcrafting")
			RegisterProfBand(11, _G.TRADESKILL_LEATHERWORKING,"Кожевничество",        "Leatherworking")
			RegisterProfBand(12, _G.TRADESKILL_MINING,        "Горное дело",          "Mining")
			RegisterProfBand(13, _G.TRADESKILL_SKINNING,      "Снятие шкур",          "Skinning")
			RegisterProfBand(14, _G.TRADESKILL_TAILORING,     "Портняжное дело",      "Tailoring")
			profBands["Расщепление эссенций"] = 108 -- Магическая полоса (как в PrimeMicroMenu)

			local function StripFrameTextures(frame, keepTexA, keepTexB, keepTexC)
				if not frame or not frame.GetNumRegions then return end
				for i = 1, frame:GetNumRegions() do
					local region = select(i, frame:GetRegions())
					if region and region.IsObjectType and region:IsObjectType("Texture") and region ~= keepTexA and region ~= keepTexB and region ~= keepTexC then
						region:SetTexture(nil)
						if region.SetAlpha then region:SetAlpha(0) end
						if region.Hide then region:Hide() end
					end
				end
			end

			local function StyleProfCard(frame)
				if not frame then return end
				if not frame.elvProfCardSkinned then
					StripFrameTextures(frame)
					if not frame.backdrop and frame.CreateBackdrop then
						frame:CreateBackdrop("Default")
					end
					if frame.backdrop then
						frame.backdrop:ClearAllPoints()
						frame.backdrop:SetAllPoints(frame)
						frame.backdrop:SetBackdropColor(0.08, 0.08, 0.08, 0.62)
					end
					frame.elvProfCardSkinned = true
				end
			end

			local function SkinProfButton(btn, size)
				if not btn then return end
				btn:SetSize(size, size)

				local icon = btn.iconTexture or btn.Icon
				if not btn.elvProfBtnSkinned then
					StripFrameTextures(btn, icon)

					local n = btn.GetNormalTexture and btn:GetNormalTexture()
					if n and n ~= icon then n:SetTexture(nil); n:SetAlpha(0) end
					local p = btn.GetPushedTexture and btn:GetPushedTexture()
					if p and p ~= icon then p:SetTexture(nil); p:SetAlpha(0) end
					local c = btn.GetCheckedTexture and btn:GetCheckedTexture()
					if c and c ~= icon then c:SetTexture(nil); c:SetAlpha(0) end
					local h = btn.GetHighlightTexture and btn:GetHighlightTexture()
					if h and h ~= icon then
						h:SetTexture(1, 1, 1, 0.25)
						h:ClearAllPoints()
						h:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
						h:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
					end

					if not btn.backdrop and btn.CreateBackdrop then
						btn:CreateBackdrop("Default")
					end
					if btn.backdrop then
						btn.backdrop:ClearAllPoints()
						btn.backdrop:SetAllPoints(btn)
					end

					btn.elvProfBtnSkinned = true
				end

				if icon then
					if icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
					icon:ClearAllPoints()
					icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
					icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
				end
			end

			local function UpdatePrimeBarFill(sb)
				if not sb or not sb.elvPrimeFill then return end
				local barW = sb:GetWidth() or 0
				local _, maxVal = sb:GetMinMaxValues()
				local curVal = sb:GetValue() or 0
				local ratio = (maxVal and maxVal > 0) and math.min(1, math.max(0, curVal / maxVal)) or 0
				if ratio > 0 and barW > 1 then
					local y0 = profBands[sb.elvProfName or ""] or 108
					sb.elvPrimeFill:SetWidth(math.max(1, barW * ratio))
					sb.elvPrimeFill:SetTexCoord(2 / 1024, (2 + 854 * ratio) / 1024, (y0 + 2) / 512, (y0 + 34) / 512)
					sb.elvPrimeFill:Show()
				else
					sb.elvPrimeFill:Hide()
				end
				if sb.rankText and maxVal and maxVal > 0 then
					sb.rankText:SetFormattedText("%d / %d", curVal, maxVal)
				end
			end

			local function SkinProfStatusBar(sb, profName)
				if not sb then return end
				local barTex = sb.GetStatusBarTexture and sb:GetStatusBarTexture()
				sb.elvProfName = profName

				if not sb.elvProfBarSkinned then
					StripFrameTextures(sb, barTex, sb.capRight, sb.elvPrimeFill)

					if sb.SetStatusBarTexture then
						sb:SetStatusBarTexture(normTex)
					end
					barTex = sb.GetStatusBarTexture and sb:GetStatusBarTexture()

					if not sb.backdrop and sb.CreateBackdrop then
						sb:CreateBackdrop("Default")
					end
					if sb.backdrop then
						sb.backdrop:ClearAllPoints()
						sb.backdrop:SetPoint("TOPLEFT", sb, "TOPLEFT", -1, 1)
						sb.backdrop:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", 1, -1)
						sb.backdrop:SetBackdropColor(0.03, 0.03, 0.03, 0.94)
					end

					if hasPrimeFills then
						if barTex and barTex.SetAlpha then
							barTex:SetAlpha(0)
						end
						local fill = sb:CreateTexture(nil, "ARTWORK")
						fill:SetTexture(primeFillsTex)
						fill:SetPoint("TOPLEFT", sb, "TOPLEFT", 0, 0)
						fill:SetPoint("BOTTOMLEFT", sb, "BOTTOMLEFT", 0, 0)
						sb.elvPrimeFill = fill

						if sb.HookScript then
							sb:HookScript("OnValueChanged", UpdatePrimeBarFill)
							sb:HookScript("OnSizeChanged", UpdatePrimeBarFill)
						end
					end

					if sb.rankText then
						if sb.rankText.FontTemplate then
							sb.rankText:FontTemplate(nil, 11, "OUTLINE")
						end
						sb.rankText:SetTextColor(1, 1, 1)
						if sb.rankText.SetDrawLayer then sb.rankText:SetDrawLayer("OVERLAY") end
					end

					if sb.capRight then
						if hasPrimeFills then
							sb.capRight:SetAlpha(0)
							sb.capRight:Hide()
						else
							sb.capRight:ClearAllPoints()
							sb.capRight:SetSize(12, 12)
							sb.capRight:SetPoint("RIGHT", sb, "RIGHT", -4, 0)
							if sb.capRight.SetDrawLayer then sb.capRight:SetDrawLayer("OVERLAY") end
						end
					end

					sb.elvProfBarSkinned = true
				end

				if sb.rankText then
					sb.rankText:ClearAllPoints()
					sb.rankText:SetPoint("CENTER", sb, "CENTER", 0, 0)
				end

				if hasPrimeFills then
					if barTex and barTex.SetAlpha then
						barTex:SetAlpha(0)
					end
					if sb.capRight then
						sb.capRight:SetAlpha(0)
						sb.capRight:Hide()
					end
					UpdatePrimeBarFill(sb)
				else
					if sb.SetStatusBarTexture then
						sb:SetStatusBarTexture(normTex)
					end
					if sb.capRight then
						sb.capRight:ClearAllPoints()
						sb.capRight:SetSize(12, 12)
						sb.capRight:SetPoint("RIGHT", sb, "RIGHT", -4, 0)
					end
					if sb.GetMinMaxValues and sb.GetValue and sb.SetStatusBarColor then
						local _, maxVal = sb:GetMinMaxValues()
						local curVal = sb:GetValue() or 0
						if maxVal and maxVal > 0 and curVal >= maxVal then
							sb:SetStatusBarColor(0.20, 0.72, 0.28)
						else
							sb:SetStatusBarColor(0.18, 0.54, 0.24)
						end
					end
				end
			end

			local function FitTitleAndTier(nameFS, tierFS, parent, leftX, rightX, topY, availW, isSecondary)
				if not nameFS then return end

				local baseNameSize = isSecondary and 12 or 11
				local baseTierSize = 10

				if nameFS.SetWordWrap then nameFS:SetWordWrap(false) end
				if nameFS.SetNonSpaceWrap then nameFS:SetNonSpaceWrap(false) end
				nameFS:SetJustifyH("LEFT")
				nameFS:SetJustifyV("MIDDLE")

				local tierText = tierFS and tierFS.GetText and tierFS:GetText() or ""
				if tierFS and tierText ~= "" then
					if tierFS.SetWordWrap then tierFS:SetWordWrap(false) end
					if tierFS.SetNonSpaceWrap then tierFS:SetNonSpaceWrap(false) end
					tierFS:SetJustifyH("RIGHT")
					tierFS:SetJustifyV("MIDDLE")

					if nameFS.FontTemplate then nameFS:FontTemplate(nil, baseNameSize) end
					if tierFS.FontTemplate then tierFS:FontTemplate(nil, baseTierSize) end

					nameFS:SetWidth(0)
					tierFS:SetWidth(0)
					local nameW = nameFS:GetStringWidth() or 0
					local tierW = tierFS:GetStringWidth() or 0

					if nameW + tierW + 8 > availW then
						if nameFS.FontTemplate then nameFS:FontTemplate(nil, 10) end
						if tierFS.FontTemplate then tierFS:FontTemplate(nil, 9) end
						nameFS:SetWidth(0)
						tierFS:SetWidth(0)
						nameW = nameFS:GetStringWidth() or 0
						tierW = tierFS:GetStringWidth() or 0
					end

					local tierReserve = math.min(math.ceil(tierW) + 4, math.floor(availW * 0.46))
					local nameAvail = math.max(50, availW - tierReserve - 6)

					tierFS:ClearAllPoints()
					tierFS:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -rightX, -topY)
					tierFS:SetSize(tierReserve, 14)

					nameFS:ClearAllPoints()
					nameFS:SetPoint("TOPLEFT", parent, "TOPLEFT", leftX, -topY)
					nameFS:SetSize(nameAvail, 14)
				else
					if nameFS.FontTemplate then nameFS:FontTemplate(nil, baseNameSize) end
					nameFS:ClearAllPoints()
					nameFS:SetPoint("TOPLEFT", parent, "TOPLEFT", leftX, -topY)
					nameFS:SetSize(availW, 14)
				end
			end

			local function StyleMissingSecondary(missingFrame, cardW)
				if not missingFrame then return end

				if not missingFrame.elvProfMissingSkinned then
					StripFrameTextures(missingFrame)
					missingFrame.elvProfMissingSkinned = true
				end

				local headerFS = missingFrame.missingHeader or missingFrame.professionName
				local descFS = missingFrame.missingText or missingFrame.missingDesc
				local allStrings = {}

				for i = 1, missingFrame:GetNumRegions() do
					local region = select(i, missingFrame:GetRegions())
					if region and region.IsObjectType and region:IsObjectType("FontString") then
						allStrings[#allStrings + 1] = region
					end
				end

				if not headerFS or not descFS then
					for i = 1, #allStrings do
						local fs = allStrings[i]
						local text = fs:GetText() or ""
						if fs ~= headerFS and fs ~= descFS then
							if not headerFS and #text > 0 and #text <= 40 then
								headerFS = fs
							elseif not descFS and #text > 40 then
								descFS = fs
							end
						end
					end
				end

				if not headerFS and #allStrings >= 1 then headerFS = allStrings[1] end
				if not descFS and #allStrings >= 2 then
					descFS = (allStrings[1] == headerFS) and allStrings[2] or allStrings[1]
				end

				if headerFS then
					if headerFS.FontTemplate then headerFS:FontTemplate(nil, 12) end
					headerFS:SetTextColor(0.85, 0.72, 0.32)
					headerFS:ClearAllPoints()
					headerFS:SetPoint("LEFT", missingFrame, "LEFT", 14, 0)
					headerFS:SetWidth(145)
					headerFS:SetJustifyH("LEFT")
					headerFS:SetJustifyV("MIDDLE")
				end

				if descFS and descFS ~= headerFS then
					if descFS.FontTemplate then descFS:FontTemplate(nil, 10) end
					descFS:SetTextColor(0.75, 0.75, 0.75)
					descFS:ClearAllPoints()
					descFS:SetPoint("LEFT", missingFrame, "LEFT", 166, 0)
					descFS:SetPoint("RIGHT", missingFrame, "RIGHT", -14, 0)
					descFS:SetJustifyH("LEFT")
					descFS:SetJustifyV("MIDDLE")
				end

				for i = 1, #allStrings do
					local fs = allStrings[i]
					if fs ~= headerFS and fs ~= descFS and fs.GetTextColor and fs.SetTextColor then
						local r, g, b = fs:GetTextColor()
						if r and g and b and r < 0.35 and g < 0.35 and b < 0.35 then
							fs:SetTextColor(0.78, 0.78, 0.78)
						end
					end
				end
			end

			local function UpdateProfessionsLayout()
				if not SpellBookFrame or not profFrame then return end
				if InCombatLockdown and InCombatLockdown() then return end

				if SpellBookFrame.TitleText then
					SpellBookFrame.TitleText:ClearAllPoints()
					SpellBookFrame.TitleText:SetPoint("TOP", SpellBookFrame, "TOP", 0, -9)
				end

				if not profFrame:IsShown() then return end

				local sw = SpellBookFrame:GetWidth() or 550
				local sh = SpellBookFrame:GetHeight() or 525
				if sw < 300 or sh < 300 then return end

				if not profFrame.elvProfRootSkinned then
					StripFrameTextures(profFrame)
					local div = profFrame:CreateTexture(nil, "ARTWORK")
					div:SetTexture(blankTex)
					div:SetVertexColor(0.32, 0.32, 0.32, 0.7)
					div:SetHeight(1)
					profFrame.elvDivider = div
					profFrame.elvProfRootSkinned = true
				end

				local padX = 14
				local topY = 34
				local bottomY = 12
				local colGap = 10
				local rowGap = 6
				local secGap = 6
				local sectionGap = 13

				local usableW = sw - padX * 2
				local usableH = sh - topY - bottomY
				local colW = math.floor((usableW - colGap) / 2)

				-- Равномерная сетка: 6 строк основных профессий (2 колонки) + 3 строки вспомогательных
				local availForRows = usableH - sectionGap - rowGap * 5 - secGap * 2
				local unitH = math.floor(availForRows / 9)
				local primaryH = math.max(40, math.min(52, unitH + 1))
				local primaryTotalH = primaryH * 6 + rowGap * 5
				local secondaryH = math.max(38, math.min(48, math.floor((usableH - sectionGap - primaryTotalH - secGap * 2) / 3)))

				local iconSize = math.min(34, primaryH - 10)
				local btn2Size = 20

				for i = 1, 12 do
					local row = _G["PrimaryRow"..i]
					if row and row:IsShown() then
						StyleProfCard(row)

						local col = (i - 1) % 2
						local r = math.floor((i - 1) / 2)
						local x = padX + col * (colW + colGap)
						local y = topY + r * (primaryH + rowGap)

						row:ClearAllPoints()
						row:SetPoint("TOPLEFT", SpellBookFrame, "TOPLEFT", x, -y)
						row:SetSize(colW, primaryH)

						local leftContentX = 6 + iconSize + 7
						if row.button1 then
							SkinProfButton(row.button1, iconSize)
							row.button1:ClearAllPoints()
							row.button1:SetPoint("LEFT", row, "LEFT", 6, 0)
						end

						local hasBtn2 = row.button2 and row.button2:IsShown()
						if row.button2 then
							SkinProfButton(row.button2, btn2Size)
							row.button2:ClearAllPoints()
							row.button2:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -6, 4)
						end

						-- Верхняя строка (название + ранг) занимает всю ширину карточки без наложения на button2
						FitTitleAndTier(row.professionName, row.tier, row, leftContentX, 8, 5, colW - leftContentX - 8, false)

						if row.statusBar then
							local barRight = hasBtn2 and (6 + btn2Size + 6) or 8
							local barW = math.max(80, colW - leftContentX - barRight)
							row.statusBar:ClearAllPoints()
							row.statusBar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", leftContentX, 5)
							row.statusBar:SetSize(barW, 16)
							local profName = (row.professionName and row.professionName.GetText and row.professionName:GetText()) or row.skillName or ""
							SkinProfStatusBar(row.statusBar, profName)
						end

						-- Поддержка интерактива профессии «Расщепление эссенций» (dspOwn)
						if row.dspOwn then
							if row.dspRankup and row.statusBar then
								row.dspRankup:ClearAllPoints()
								row.dspRankup:SetPoint("TOPLEFT", row.statusBar, "TOPLEFT", 0, 0)
								row.dspRankup:SetPoint("BOTTOMRIGHT", row.statusBar, "BOTTOMRIGHT", 0, 0)
								row.dspRankup:SetFrameLevel(row:GetFrameLevel() + 5)
							end
							if row.dspHover then
								row.dspHover:ClearAllPoints()
								row.dspHover:SetPoint("TOPLEFT", row, "TOPLEFT", leftContentX, -2)
								row.dspHover:SetPoint("BOTTOMRIGHT", row, "TOPRIGHT", -6, -(primaryH - 22))
								row.dspHover:SetFrameLevel(row:GetFrameLevel() + 5)
							end
						end
					end
				end

				local dividerY = topY + primaryTotalH + math.floor(sectionGap / 2)
				if profFrame.elvDivider then
					profFrame.elvDivider:ClearAllPoints()
					profFrame.elvDivider:SetPoint("TOPLEFT", SpellBookFrame, "TOPLEFT", padX, -dividerY)
					profFrame.elvDivider:SetPoint("TOPRIGHT", SpellBookFrame, "TOPRIGHT", -padX, -dividerY)
				end

				local secStartY = topY + primaryTotalH + sectionGap
				local secIconSize = math.min(34, secondaryH - 10)
				local secBtn2Size = math.min(28, secondaryH - 14)

				for i = 1, 3 do
					local slot = _G["SecondaryProfession"..i]
					if slot then
						StyleProfCard(slot)

						local y = secStartY + (i - 1) * (secondaryH + secGap)
						slot:ClearAllPoints()
						slot:SetPoint("TOPLEFT", SpellBookFrame, "TOPLEFT", padX, -y)
						slot:SetSize(usableW, secondaryH)

						if slot.Learn then
							if not slot.Learn.elvProfLearnSkinned then
								StripFrameTextures(slot.Learn)
								slot.Learn.elvProfLearnSkinned = true
							end
							slot.Learn:ClearAllPoints()
							slot.Learn:SetAllPoints(slot)

							local secLeftX = 6 + secIconSize + 8
							if slot.Learn.button1 then
								SkinProfButton(slot.Learn.button1, secIconSize)
								slot.Learn.button1:ClearAllPoints()
								slot.Learn.button1:SetPoint("LEFT", slot.Learn, "LEFT", 6, 0)
							end

							local hasBtn2 = slot.Learn.button2 and slot.Learn.button2:IsShown()
							if slot.Learn.button2 then
								SkinProfButton(slot.Learn.button2, secBtn2Size)
								slot.Learn.button2:ClearAllPoints()
								slot.Learn.button2:SetPoint("RIGHT", slot.Learn, "RIGHT", -6, 0)
							end

							local secRightX = hasBtn2 and (6 + secBtn2Size + 8) or 10
							FitTitleAndTier(slot.Learn.professionName, slot.Learn.rank, slot.Learn, secLeftX, secRightX, 5, usableW - secLeftX - secRightX, true)

							if slot.Learn.statusBar then
								local secBarW = math.max(120, usableW - secLeftX - secRightX)
								slot.Learn.statusBar:ClearAllPoints()
								slot.Learn.statusBar:SetPoint("BOTTOMLEFT", slot.Learn, "BOTTOMLEFT", secLeftX, 5)
								slot.Learn.statusBar:SetSize(secBarW, 16)
								local secProfName = slot.Learn.skillName or (slot.Learn.professionName and slot.Learn.professionName.GetText and slot.Learn.professionName:GetText()) or ""
								SkinProfStatusBar(slot.Learn.statusBar, secProfName)
							end
						end

						if slot.Missing then
							slot.Missing:ClearAllPoints()
							slot.Missing:SetAllPoints(slot)
							StyleMissingSecondary(slot.Missing, usableW)
						end
					end
				end
			end

			local profUpdater = CreateFrame("Frame")
			profUpdater:Hide()
			profUpdater:SetScript("OnUpdate", function(self)
				self:Hide()
				UpdateProfessionsLayout()
			end)

			local function ScheduleProfessionsLayout()
				UpdateProfessionsLayout()
				profUpdater:Show()
			end

			profFrame:HookScript("OnShow", ScheduleProfessionsLayout)
			SpellBookFrame:HookScript("OnShow", ScheduleProfessionsLayout)
			if hooksecurefunc then
				if type(_G.SpellBookFrame_Update) == "function" then
					hooksecurefunc("SpellBookFrame_Update", ScheduleProfessionsLayout)
				end
				if type(_G.PrimaryProfession_Update) == "function" then
					hooksecurefunc("PrimaryProfession_Update", ScheduleProfessionsLayout)
				end
				if type(_G.PrimaryProfGrid_Update) == "function" then
					hooksecurefunc("PrimaryProfGrid_Update", ScheduleProfessionsLayout)
				end
			end

			ScheduleProfessionsLayout()
		end
	end
end

S:AddCallback("Spellbook", LoadSkin)

-- Современная вкладка «Заклинания» в стиле WoW Prime + ElvUI
local function LoadPrimeSpellbook()
	if not SkinsEnabled() or not SpellBookFrame then return end

	local floor, max, min = math.floor, math.max, math.min
	local char = string.char
	local ru = GetLocale() == "ruRU"
	local function tr(a, b) return ru and a or b end

	local blankTex = (E and E.media and E.media.blankTex) or "Interface\\Buttons\\WHITE8x8"
	local hasPrimeClassIcons = (type(GetAddOnInfo) == "function" and GetAddOnInfo("PrimeMicroMenu") ~= nil)

	-- Регистронезависимый поиск для UTF-8 (кириллица + Ё/ё)
	local TWO_BYTE_LOWER = { ["\208\129"] = "\209\145" }
	for byte = 128, 158 do
		if byte ~= 151 then TWO_BYTE_LOWER["\195"..char(byte)] = "\195"..char(byte + 32) end
	end
	for byte = 144, 159 do
		TWO_BYTE_LOWER["\208"..char(byte)] = "\208"..char(byte + 32)
	end
	for byte = 160, 175 do
		TWO_BYTE_LOWER["\208"..char(byte)] = "\209"..char(byte - 32)
	end

	local function FoldCase(text)
		if not text then return "" end
		return text:gsub("[\195\208][\128-\191]", TWO_BYTE_LOWER):lower()
	end

	local function LinkSpellID(link)
		return link and tonumber(link:match("spell:(%d+)"))
	end

	local function IsRankText(sub)
		return sub ~= nil and sub:find("%d") ~= nil
	end

	local CAT_GENERAL, CAT_CLASS, CAT_PERKS, CAT_GUILD, CAT_PET = 1, 2, 3, 4, 5
	local TAB_ORDER = { CAT_GENERAL, CAT_CLASS, CAT_PERKS, CAT_GUILD, CAT_PET }
	local SPECIAL_LINES = {
		["Перки"] = CAT_PERKS,
		["Perks"] = CAT_PERKS,
		["Гильдейские бонусы"] = CAT_GUILD,
		["Бонусы гильдии"] = CAT_GUILD,
		["Guild Bonuses"] = CAT_GUILD,
	}

	local function GetDB()
		E.private.skins = E.private.skins or {}
		E.private.skins.blizzard = E.private.skins.blizzard or {}
		local cfg = E.private.skins.blizzard.primeSpellbook
		if type(cfg) ~= "table" then
			cfg = {
				wide = false,
				hidePassives = false,
				highlightUnbound = false,
			}
			E.private.skins.blizzard.primeSpellbook = cfg
		end
		return cfg
	end

	local NARROW_W = 550
	local WIDE_W   = 960
	local BOOK_H   = 525
	local ROWS     = 6
	local COLS     = 2
	local MAX_CARDS = ROWS * COLS * 2
	local MAX_HEADERS = ROWS * 2

	local state = {
		cat = CAT_CLASS,
		specTab = nil,
		pages = { [1] = 1, [2] = 1, [3] = 1, [4] = 1, [5] = 1 },
		query = nil,
		models = {},
		boundByID = {},
		boundByName = {},
		active = false,
	}

	local ui = nil
	local UpdateView

	local function ScanActionBars()
		local byID, byName = {}, {}
		for slot = 1, 120 do
			local kind, id = GetActionInfo(slot)
			if kind == "spell" and id then
				byID[id] = true
				local spellName = GetSpellInfo(id)
				if spellName then byName[spellName] = true end
			elseif kind == "macro" and id then
				local spellName = GetMacroSpell and GetMacroSpell(id)
				if spellName then byName[spellName] = true end
			end
		end
		state.boundByID = byID
		state.boundByName = byName
	end

	local function IsSpellBound(entry)
		if not entry or entry.passive or entry.book == "pet" then return true end
		if entry.spellID and state.boundByID[entry.spellID] then return true end
		if entry.name and state.boundByName[entry.name] then return true end
		return false
	end

	local function PetBookCount()
		local count, token = HasPetSpells()
		if count and count > 0 then return count, token end
		return nil, nil
	end

	local function CategoryForTab(tab)
		if tab == 1 then return CAT_GENERAL end
		local name = GetSpellTabInfo(tab)
		return (name and SPECIAL_LINES[name]) or CAT_CLASS
	end

	local function FindSkillLine(cat)
		for tab = 2, GetNumSpellTabs() do
			if CategoryForTab(tab) == cat then return tab end
		end
		return nil
	end

	local function CategoryExists(cat)
		if cat == CAT_PET then return PetBookCount() ~= nil end
		if cat == CAT_PERKS or cat == CAT_GUILD then return FindSkillLine(cat) ~= nil end
		return true
	end

	local function CategoryLabel(cat)
		if cat == CAT_CLASS then return (UnitClass("player")) or tr("Класс", "Class") end
		if cat == CAT_GENERAL then return (GetSpellTabInfo(1)) or tr("Общие", "General") end
		if cat == CAT_PERKS then return tr("Перки", "Perks") end
		if cat == CAT_GUILD then return tr("Гильдия", "Guild") end
		local _, token = PetBookCount()
		return _G["PET_TYPE_"..(token or "PET")] or PET or tr("Питомец", "Pet")
	end

	local function ReadSlot(index, book)
		local name, sub = GetSpellName(index, book)
		local texture = name and GetSpellTexture(index, book)
		if not texture then return nil end
		local link = GetSpellLink(index, book)
		local spellID = LinkSpellID(link)
		local passive = IsPassiveSpell(index, book) and true or false
		local entry = {
			book = book,
			index = index,
			name = name,
			sub = sub or "",
			icon = texture,
			passive = passive,
			spellID = spellID,
			link = link,
		}
		if not passive and book == "pet" and GetSpellAutocast then
			local autocastable, autostate = GetSpellAutocast(index, book)
			entry.autocastable = autocastable and true or false
			entry.autostate = autostate and true or false
		end
		return entry
	end

	local function CollectLowerRanks(entry, firstSlot)
		if not entry or entry.passive or not IsRankText(entry.sub) then return nil end
		local ranks = {}
		for slot = entry.index - 1, firstSlot, -1 do
			local name, rank = GetSpellName(slot, "spell")
			if name ~= entry.name then break end
			if IsRankText(rank) then
				local link = GetSpellLink(slot, "spell")
				ranks[#ranks + 1] = {
					book = "spell",
					index = slot,
					name = name,
					sub = rank,
					icon = GetSpellTexture(slot, "spell"),
					spellID = LinkSpellID(link),
					link = link,
				}
			end
		end
		if #ranks > 0 then return ranks end
		return nil
	end

	local function ReadTab(tab, allRanks)
		local _, _, offset, count, topOffset, topCount = GetSpellTabInfo(tab)
		if not offset or not count then return {} end
		local firstSlot = offset + 1
		local useTop = (not allRanks) and topOffset and topCount and type(GetKnownSlotFromHighestRankSlot) == "function"
		local startOff = useTop and topOffset or offset
		local numItems = useTop and topCount or count

		local list = {}
		for slot = startOff + 1, startOff + numItems do
			local index = useTop and GetKnownSlotFromHighestRankSlot(slot) or slot
			if index and index > 0 then
				local entry = ReadSlot(index, "spell")
				if entry then
					if useTop and not entry.passive then
						entry.lower = CollectLowerRanks(entry, firstSlot)
					end
					list[#list + 1] = entry
				end
			end
		end
		return list
	end

	local function FilterEntries(entries, query, hidePassives)
		local kept, hasHiddenPassive = {}, false
		for i = 1, #entries do
			local e = entries[i]
			local matchQuery = (not query) or (FoldCase(e.name):find(query, 1, true) ~= nil)
			if matchQuery then
				if hidePassives and e.passive then
					hasHiddenPassive = true
				else
					kept[#kept + 1] = e
				end
			end
		end
		return kept, hasHiddenPassive
	end

	local function GetClassSpecTabs()
		local talentOrder = {}
		if type(GetNumTalentTabs) == "function" and type(GetTalentTabInfo) == "function" then
			local numTalentTabs = GetNumTalentTabs() or 0
			for idx = 1, numTalentTabs do
				local tName = GetTalentTabInfo(idx)
				if tName and tName ~= "" then
					talentOrder[FoldCase(tName)] = idx
				end
			end
		end

		local specs = {}
		local numTabs = GetNumSpellTabs and GetNumSpellTabs() or 0
		for tab = 2, numTabs do
			if CategoryForTab(tab) == CAT_CLASS then
				local name, texture = GetSpellTabInfo(tab)
				if name and name ~= "" then
					specs[#specs + 1] = {
						tab = tab,
						name = name,
						icon = texture or "Interface\\Icons\\INV_Misc_Book_09",
						order = talentOrder[FoldCase(name)] or (100 + tab),
					}
				end
			end
		end

		table.sort(specs, function(a, b)
			if a.order ~= b.order then
				return a.order < b.order
			end
			return a.tab < b.tab
		end)

		return specs
	end

	local function BuildSections(cat, query, hidePassives, allRanks, specTab)
		local sections = {}
		local onlyHiddenPassives = false

		if cat == CAT_GENERAL then
			if GetNumSpellTabs() >= 1 then
				local kept, hid = FilterEntries(ReadTab(1, allRanks), query, hidePassives)
				if #kept > 0 then
					sections[1] = { title = nil, entries = kept }
				elseif hid then
					onlyHiddenPassives = true
				end
			end
		elseif cat == CAT_CLASS then
			if specTab and CategoryForTab(specTab) == CAT_CLASS then
				local kept, hid = FilterEntries(ReadTab(specTab, allRanks), query, hidePassives)
				if #kept > 0 then
					sections[1] = { title = nil, entries = kept }
				elseif hid then
					onlyHiddenPassives = true
				end
			else
				local anyHid = false
				local specs = GetClassSpecTabs()
				for i = 1, #specs do
					local sp = specs[i]
					local kept, hid = FilterEntries(ReadTab(sp.tab, allRanks), query, hidePassives)
					if hid then anyHid = true end
					if #kept > 0 then
						sections[#sections + 1] = { title = sp.name, entries = kept }
					end
				end
				if #sections == 0 and anyHid then onlyHiddenPassives = true end
			end
		elseif cat == CAT_PET then
			local count = PetBookCount() or 0
			local raw = {}
			for idx = 1, count do
				local e = ReadSlot(idx, "pet")
				if e then raw[#raw + 1] = e end
			end
			local kept, hid = FilterEntries(raw, query, hidePassives)
			if #kept > 0 then
				sections[1] = { title = UnitName("pet") or tr("Питомец", "Pet"), entries = kept }
			elseif hid then
				onlyHiddenPassives = true
			end
		else
			local tab = FindSkillLine(cat)
			if tab then
				local title = GetSpellTabInfo(tab)
				local kept, hid = FilterEntries(ReadTab(tab, allRanks), query, hidePassives)
				if #kept > 0 then
					sections[1] = { title = title, entries = kept }
				elseif hid then
					onlyHiddenPassives = true
				end
			end
		end

		return sections, onlyHiddenPassives
	end

	local function FlowSpreads(sections, pagesPerSpread, rowsPerPage)
		local maxRows = rowsPerPage or ROWS
		local spreads = {}
		local page, row, col = 1, 0, 0

		local function getSpreadAndSide()
			local spreadNum = floor((page - 1) / pagesPerSpread) + 1
			local spread = spreads[spreadNum]
			if not spread then
				spread = { cards = {}, headers = {} }
				spreads[spreadNum] = spread
			end
			local side = (page - 1) % pagesPerSpread + 1
			return spread, side
		end

		local function turnIfFull()
			if row >= maxRows then
				page = page + 1
				row = 0
				col = 0
			end
		end

		for s = 1, #sections do
			local sec = sections[s]
			if #sec.entries > 0 then
				if sec.title then
					if col > 0 then
						row = row + 1
						col = 0
					end
					turnIfFull()
					if row == maxRows - 1 then
						page = page + 1
						row = 0
						col = 0
					end
					local spread, side = getSpreadAndSide()
					spread.headers[#spread.headers + 1] = {
						title = sec.title,
						side = side,
						row = row,
					}
					row = row + 1
				end

				for e = 1, #sec.entries do
					turnIfFull()
					local spread, side = getSpreadAndSide()
					spread.cards[#spread.cards + 1] = {
						entry = sec.entries[e],
						side = side,
						row = row,
						col = col,
					}
					if col == COLS - 1 then
						row = row + 1
						col = 0
					else
						col = col + 1
					end
				end
			end
		end

		if not spreads[1] then
			spreads[1] = { cards = {}, headers = {} }
		end
		return spreads
	end

	local function IsWideEffective()
		local cfg = GetDB()
		if not cfg.wide then return false end
		local screenW = UIParent and UIParent:GetWidth() or 1280
		return screenW >= (WIDE_W + 40)
	end

	local NATIVE_WIDGETS = {
		"SpellBookSpellIconsFrame",
		"SpellBookSideTabsFrame",
		"ShowAllSpellRanksCheckBox",
		"ShowUnassignedSpellBorderCheckBox",
		"SpellBookSearchBoxFrame",
		"SpellBookPrevPageButton",
		"SpellBookNextPageButton",
		"SpellBookPageText",
		"SpellBookCloseButton",
	}

	local dimmedNativeChildren = {}

	local function ShouldKeepSpellBookOverlayChild(child)
		if not child then return true end
		if child == SpellBookFrame.backdrop
			or (ui and child == ui.root)
			or child == _G["ElvUI_PrimeProfessions"]
			or child == _G["ElvUI_PrimeCompanions"]
			or child == _G["PrimeRetinueFrame"]
			or child == _G["PrimeRetinueTab"]
			or child == _G["PrimeRetinueTabCover"] then
			return true
		end
		local name = child.GetName and child:GetName()
		if type(name) == "string" and name:find("^SpellBookFrameTabButton%d+$") then
			return true
		end
		return false
	end

	local function SetNativeSpellWidgetsHidden(hidden)
		local inCombat = InCombatLockdown()
		for i = 1, #NATIVE_WIDGETS do
			local obj = _G[NATIVE_WIDGETS[i]]
			if obj then
				if hidden then
					obj:SetAlpha(0)
					if not inCombat then
						if obj.EnableMouse then obj:EnableMouse(false) end
						if obj.Hide and NATIVE_WIDGETS[i] ~= "SpellBookCloseButton" then
							obj:Hide()
						end
					end
				else
					obj:SetAlpha(1)
					if not inCombat and obj.EnableMouse then obj:EnableMouse(true) end
				end
			end
		end
		if SpellBookFrame.TitleText then
			SpellBookFrame.TitleText:SetAlpha(hidden and 0 or 1)
		end
		if hidden then
			for i = 1, SpellBookFrame:GetNumChildren() do
				local child = select(i, SpellBookFrame:GetChildren())
				if child and not ShouldKeepSpellBookOverlayChild(child) then
					if dimmedNativeChildren[child] == nil then
						dimmedNativeChildren[child] = {
							alpha = child.GetAlpha and child:GetAlpha() or 1,
							mouse = child.IsMouseEnabled and child:IsMouseEnabled() or false,
						}
					end
					if child.SetAlpha then child:SetAlpha(0) end
					if not inCombat and child.EnableMouse then child:EnableMouse(false) end
				end
			end
			if not inCombat then
				for i = 1, 12 do
					local btn = _G["SpellButton"..i]
					if btn then btn:Hide() end
				end
				for i = 1, 8 do
					local tab = _G["SpellBookSkillLineTab"..i]
					if tab then tab:Hide() end
				end
			end
		else
			for child, saved in pairs(dimmedNativeChildren) do
				if child then
					if child.SetAlpha then child:SetAlpha(saved.alpha or 1) end
					if not inCombat and child.EnableMouse then child:EnableMouse(saved.mouse) end
				end
				if not inCombat then dimmedNativeChildren[child] = nil end
			end
		end
	end

	local function HandleSpellShiftClick(entry, forceRank)
		if not entry or not entry.name then return end
		local spellText = entry.name
		if (forceRank or GetCVarBool("ShowAllSpellRanks")) and entry.sub and entry.sub ~= "" and IsRankText(entry.sub) then
			spellText = entry.name.."("..entry.sub..")"
		end

		if MacroFrameText and MacroFrameText.HasFocus and MacroFrameText:HasFocus() then
			MacroFrameText:Insert(spellText)
			return
		end

		if ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() then
			if entry.link then
				ChatEdit_InsertLink(entry.link)
			end
			return
		end

		if MacroFrame and MacroFrame:IsShown() and not entry.passive and type(MacroFrame_AddMacroLine) == "function" then
			MacroFrame_AddMacroLine((SLASH_CAST1 or "/cast").." "..spellText)
			return
		end

		if entry.link then
			ChatEdit_InsertLink(entry.link)
		end
	end

	local function CloseRankFlyout()
		if ui and ui.rankMenu then
			ui.rankMenu:Hide()
		end
	end

	local function OpenRankFlyout(anchorBtn, entry)
		if not ui or not ui.rankMenu or not entry or not entry.lower or #entry.lower == 0 then return end
		local menu = ui.rankMenu
		if menu:IsShown() and menu.owner == anchorBtn then
			menu:Hide()
			return
		end
		menu.owner = anchorBtn

		local ranks = entry.lower
		local rowH = 26
		local pad = 6
		local menuW = 165
		local menuH = pad * 2 + 18 + #ranks * (rowH + 2)
		menu:SetSize(menuW, menuH)
		menu:ClearAllPoints()
		menu:SetPoint("TOPLEFT", anchorBtn, "BOTTOMLEFT", 0, -2)

		for i = 1, #ranks do
			local r = ranks[i]
			local row = menu.rows[i]
			if not row then
				row = CreateFrame("Button", nil, menu)
				row:SetSize(menuW - pad * 2, rowH)
				row:RegisterForClicks("LeftButtonUp")
				row:RegisterForDrag("LeftButton")
				row:SetTemplate("Default")
				row:SetBackdropColor(0.10, 0.10, 0.10, 0.90)

				row.icon = row:CreateTexture(nil, "ARTWORK")
				row.icon:SetSize(20, 20)
				row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
				row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

				row.text = row:CreateFontString(nil, "OVERLAY")
				row.text:FontTemplate(nil, 11)
				row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
				row.text:SetPoint("RIGHT", row, "RIGHT", -4, 0)
				row.text:SetJustifyH("LEFT")

				row:SetScript("OnEnter", function(self)
					self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
					if self.rankEntry then
						GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
						GameTooltip:SetSpell(self.rankEntry.index, self.rankEntry.book)
						GameTooltip:Show()
					end
				end)
				row:SetScript("OnLeave", function(self)
					self:SetBackdropBorderColor(unpack(E.media.bordercolor))
					if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
				end)
				row:SetScript("OnDragStart", function(self)
					if not InCombatLockdown() and self.rankEntry then
						PickupSpell(self.rankEntry.index, self.rankEntry.book)
					end
				end)
				row:SetScript("OnClick", function(self)
					if IsModifiedClick("CHATLINK") and self.rankEntry then
						HandleSpellShiftClick(self.rankEntry, true)
					end
				end)
				menu.rows[i] = row
			end

			row.rankEntry = r
			row.icon:SetTexture(r.icon)
			row.text:SetText(r.sub or r.name)
			row.text:SetTextColor(0.92, 0.92, 0.92)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", menu, "TOPLEFT", pad, -(pad + 18 + (i - 1) * (rowH + 2)))
			row:Show()
		end
		for i = #ranks + 1, #menu.rows do
			menu.rows[i]:Hide()
		end
		menu:Show()
	end

	local function BuildUI()
		if not InCombatLockdown() and (SpellBookFrame:GetFrameLevel() or 0) > 60 then
			SpellBookFrame:SetFrameLevel(10)
			if SpellBookFrame.backdrop then
				SpellBookFrame.backdrop:SetFrameLevel(9)
			end
		end
		local root = CreateFrame("Frame", "ElvUI_PrimeSpellbook", SpellBookFrame)
		root:SetPoint("TOPLEFT", SpellBookFrame, "TOPLEFT", 0, 0)
		root:SetSize(NARROW_W, BOOK_H)
		root:SetFrameLevel(SpellBookFrame:GetFrameLevel() + 3)
		root:EnableMouse(true)
		root:EnableMouseWheel(true)
		root:Hide()

		local headerBg = root:CreateTexture(nil, "BORDER")
		headerBg:SetPoint("TOPLEFT", root, "TOPLEFT", 1, -1)
		headerBg:SetPoint("TOPRIGHT", root, "TOPRIGHT", -1, -1)
		headerBg:SetHeight(27)
		headerBg:SetTexture(blankTex)
		headerBg:SetVertexColor(0.09, 0.09, 0.09, 0.95)

		local headerLine = root:CreateTexture(nil, "ARTWORK")
		headerLine:SetPoint("TOPLEFT", root, "TOPLEFT", 1, -28)
		headerLine:SetPoint("TOPRIGHT", root, "TOPRIGHT", -1, -28)
		headerLine:SetHeight(1)
		headerLine:SetTexture(blankTex)
		headerLine:SetVertexColor(0.28, 0.28, 0.28, 0.9)

		local classHolder = CreateFrame("Frame", nil, root)
		classHolder:SetSize(20, 20)
		classHolder:SetPoint("LEFT", root, "TOPLEFT", 8, -14)
		classHolder:SetTemplate("Default")
		local classIcon = classHolder:CreateTexture(nil, "ARTWORK")
		classIcon:SetPoint("TOPLEFT", 1, -1)
		classIcon:SetPoint("BOTTOMRIGHT", -1, 1)
		local _, classToken = UnitClass("player")
		if hasPrimeClassIcons and classToken and classToken ~= "DEMONHUNTER" and classToken ~= "MONK" then
			classIcon:SetTexture("Interface\\AddOns\\PrimeMicroMenu\\Art\\ClassIcons\\"..classToken)
			classIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		elseif classToken and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classToken] then
			classIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
			local c = CLASS_ICON_TCOORDS[classToken]
			classIcon:SetTexCoord(c[1] + 0.02, c[2] - 0.02, c[3] + 0.02, c[4] - 0.02)
		else
			SetPortraitTexture(classIcon, "player")
		end

		local title = root:CreateFontString(nil, "OVERLAY")
		title:FontTemplate(nil, 13, "OUTLINE")
		title:SetTextColor(1, 0.82, 0)
		title:SetPoint("TOP", root, "TOP", 0, -7)
		title:SetText(SPELLBOOK or tr("Заклинания", "Spells"))

		local closeBtn = CreateFrame("Button", nil, root, "UIPanelCloseButton")
		S:HandleCloseButton(closeBtn, root)
		closeBtn:SetScript("OnClick", function()
			if InCombatLockdown() then
				SpellBookFrame:Hide()
			else
				HideUIPanel(SpellBookFrame)
			end
		end)

		local modeBtn = CreateFrame("Button", nil, root, "UIPanelButtonTemplate")
		modeBtn:SetSize(56, 18)
		modeBtn:SetPoint("TOPRIGHT", root, "TOPRIGHT", -28, -5)
		S:HandleButton(modeBtn)
		local modeFS = modeBtn:GetFontString()
		if modeFS and modeFS.FontTemplate then modeFS:FontTemplate(nil, 10) end
		modeBtn:SetScript("OnClick", function()
			local cfg = GetDB()
			cfg.wide = not cfg.wide
			state.pages[state.cat] = 1
			UpdateView()
		end)
		modeBtn:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
			GameTooltip:SetText(IsWideEffective() and tr("Показать одну страницу", "Show single page") or tr("Показать вторую страницу", "Show second page"))
			GameTooltip:Show()
		end)
		modeBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

		local toolbarLine = root:CreateTexture(nil, "ARTWORK")
		toolbarLine:SetPoint("TOPLEFT", root, "TOPLEFT", 1, -62)
		toolbarLine:SetPoint("TOPRIGHT", root, "TOPRIGHT", -1, -62)
		toolbarLine:SetHeight(1)
		toolbarLine:SetTexture(blankTex)
		toolbarLine:SetVertexColor(0.24, 0.24, 0.24, 0.8)

		local catTabs = {}
		for i = 1, #TAB_ORDER do
			local catId = TAB_ORDER[i]
			local tab = CreateFrame("Button", nil, root, "UIPanelButtonTemplate")
			tab:SetHeight(22)
			S:HandleButton(tab)
			local fs = tab:GetFontString()
			if fs and fs.FontTemplate then fs:FontTemplate(nil, 11) end
			local activeBar = tab:CreateTexture(nil, "OVERLAY")
			activeBar:SetHeight(2)
			activeBar:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 1, 1)
			activeBar:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -1, 1)
			activeBar:SetTexture(blankTex)
			activeBar:SetVertexColor(1, 0.82, 0, 1)
			activeBar:Hide()
			tab.activeBar = activeBar
			tab.catId = catId
			tab:SetScript("OnClick", function()
				PlaySound("igCharacterInfoTab")
				CloseRankFlyout()
				state.cat = catId
				UpdateView()
			end)
			catTabs[catId] = tab
		end

		local MAX_SPEC_TABS = 8
		local specBar = CreateFrame("Frame", nil, root)
		specBar:SetHeight(28)
		specBar:SetPoint("TOPLEFT", root, "TOPLEFT", 14, -68)
		specBar:SetPoint("TOPRIGHT", root, "TOPRIGHT", -14, -68)
		specBar:Hide()

		local specBarLine = specBar:CreateTexture(nil, "ARTWORK")
		specBarLine:SetPoint("BOTTOMLEFT", specBar, "BOTTOMLEFT", -13, -4)
		specBarLine:SetPoint("BOTTOMRIGHT", specBar, "BOTTOMRIGHT", 13, -4)
		specBarLine:SetHeight(1)
		specBarLine:SetTexture(blankTex)
		specBarLine:SetVertexColor(0.24, 0.24, 0.24, 0.75)

		local specTabs = {}
		for i = 1, MAX_SPEC_TABS do
			local btn = CreateFrame("Button", nil, specBar)
			btn:SetHeight(26)
			btn:SetTemplate("Default")
			btn:SetBackdropColor(0.10, 0.10, 0.10, 0.85)
			btn:Hide()

			local iconHolder = CreateFrame("Frame", nil, btn)
			iconHolder:SetSize(18, 18)
			iconHolder:SetPoint("LEFT", btn, "LEFT", 6, 0)
			iconHolder:SetTemplate("Default")
			btn.iconHolder = iconHolder

			btn.icon = iconHolder:CreateTexture(nil, "ARTWORK")
			btn.icon:SetPoint("TOPLEFT", 1, -1)
			btn.icon:SetPoint("BOTTOMRIGHT", -1, 1)
			btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			btn.label = btn:CreateFontString(nil, "OVERLAY")
			btn.label:FontTemplate(nil, 11)
			btn.label:SetPoint("LEFT", iconHolder, "RIGHT", 6, 0)
			btn.label:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
			btn.label:SetJustifyH("LEFT")
			btn.label:SetWordWrap(false)

			btn.activeBar = btn:CreateTexture(nil, "OVERLAY")
			btn.activeBar:SetHeight(2)
			btn.activeBar:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 1, 1)
			btn.activeBar:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
			btn.activeBar:SetTexture(blankTex)
			btn.activeBar:SetVertexColor(1, 0.82, 0, 1)
			btn.activeBar:Hide()

			btn:SetScript("OnEnter", function(self)
				if not self.isSelected then
					self:SetBackdropColor(0.16, 0.16, 0.16, 0.92)
					self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				end
			end)
			btn:SetScript("OnLeave", function(self)
				if self.isSelected then
					self:SetBackdropColor(0.15, 0.14, 0.10, 0.95)
					self:SetBackdropBorderColor(1, 0.82, 0)
				else
					self:SetBackdropColor(0.10, 0.10, 0.10, 0.85)
					self:SetBackdropBorderColor(unpack(E.media.bordercolor))
				end
			end)
			btn:SetScript("OnClick", function(self)
				PlaySound("igCharacterInfoTab")
				CloseRankFlyout()
				if self.isAll then
					state.specTab = nil
				else
					state.specTab = self.specTabIndex
				end
				state.pages[CAT_CLASS] = 1
				UpdateView()
			end)

			specTabs[i] = btn
		end

		local filterBtn = CreateFrame("Button", nil, root, "UIPanelButtonTemplate")
		filterBtn:SetSize(70, 22)
		filterBtn:SetPoint("TOPRIGHT", root, "TOPRIGHT", -10, -34)
		filterBtn:SetText(tr("Фильтры", "Filters"))
		S:HandleButton(filterBtn)
		local ffs = filterBtn:GetFontString()
		if ffs and ffs.FontTemplate then ffs:FontTemplate(nil, 11) end

		local filterMenu = CreateFrame("Frame", nil, root)
		filterMenu:SetSize(252, 92)
		filterMenu:SetPoint("TOPRIGHT", filterBtn, "BOTTOMRIGHT", 0, -4)
		filterMenu:SetFrameStrata("DIALOG")
		filterMenu:SetFrameLevel(10)
		filterMenu:SetTemplate("Transparent")
		filterMenu:SetBackdropColor(0.06, 0.06, 0.06, 0.97)
		filterMenu:EnableMouse(true)
		filterMenu:Hide()

		local function makeFilterCheck(y, label, getter, setter)
			local cb = CreateFrame("CheckButton", nil, filterMenu, "UICheckButtonTemplate")
			cb:SetSize(20, 20)
			cb:SetPoint("TOPLEFT", filterMenu, "TOPLEFT", 8, -y)
			S:HandleCheckBox(cb)
			local txt = cb:CreateFontString(nil, "OVERLAY")
			txt:FontTemplate(nil, 11)
			txt:SetTextColor(0.92, 0.92, 0.92)
			txt:SetPoint("LEFT", cb, "RIGHT", 6, 0)
			txt:SetText(label)
			cb:SetScript("OnClick", function(self)
				setter(self:GetChecked() and true or false)
				state.pages[state.cat] = 1
				UpdateView()
			end)
			cb.sync = function(self) self:SetChecked(getter()) end
			return cb
		end

		filterMenu.cbAllRanks = makeFilterCheck(8, tr("Показать все ранги", "Show All Ranks"),
			function() return GetCVarBool("ShowAllSpellRanks") and true or false end,
			function(v) SetCVar("ShowAllSpellRanks", v and "1" or "0") end)
		filterMenu.cbHidePassives = makeFilterCheck(34, tr("Скрыть пассивные", "Hide Passives"),
			function() return GetDB().hidePassives and true or false end,
			function(v) GetDB().hidePassives = v end)
		filterMenu.cbUnbound = makeFilterCheck(60, tr("Подсвечивать не на панелях", "Highlight unbound spells"),
			function() return GetDB().highlightUnbound and true or false end,
			function(v) GetDB().highlightUnbound = v end)

		filterBtn:SetScript("OnClick", function()
			CloseRankFlyout()
			if filterMenu:IsShown() then
				filterMenu:Hide()
			else
				filterMenu.cbAllRanks:sync()
				filterMenu.cbHidePassives:sync()
				filterMenu.cbUnbound:sync()
				filterMenu:Show()
			end
		end)

		local searchBox = CreateFrame("EditBox", "ElvUI_PrimeSpellbookSearchBox", root, "InputBoxTemplate")
		searchBox:SetSize(140, 20)
		searchBox:SetPoint("RIGHT", filterBtn, "LEFT", -8, 0)
		searchBox:SetAutoFocus(false)
		S:HandleEditBox(searchBox)
		searchBox:FontTemplate(nil, 11)

		local placeholder = searchBox:CreateFontString(nil, "ARTWORK")
		placeholder:FontTemplate(nil, 11)
		placeholder:SetTextColor(0.55, 0.55, 0.55)
		placeholder:SetPoint("LEFT", searchBox, "LEFT", 6, 0)
		placeholder:SetText(tr("Поиск...", "Search..."))

		local clearBtn = CreateFrame("Button", nil, searchBox)
		clearBtn:SetSize(16, 16)
		clearBtn:SetPoint("RIGHT", searchBox, "RIGHT", -2, 0)
		local clearTxt = clearBtn:CreateFontString(nil, "OVERLAY")
		clearTxt:FontTemplate(nil, 12, "OUTLINE")
		clearTxt:SetPoint("CENTER", 0, 0)
		clearTxt:SetText("×")
		clearTxt:SetTextColor(0.75, 0.75, 0.75)
		clearBtn:Hide()
		clearBtn:SetScript("OnClick", function()
			searchBox:SetText("")
			searchBox:ClearFocus()
		end)

		searchBox:SetScript("OnTextChanged", function(self)
			local raw = self:GetText() or ""
			if raw == "" then
				placeholder:Show()
				clearBtn:Hide()
				state.query = nil
			else
				placeholder:Hide()
				clearBtn:Show()
				state.query = FoldCase(raw)
			end
			state.pages[state.cat] = 1
			UpdateView()
		end)
		searchBox:SetScript("OnEscapePressed", function(self)
			if (self:GetText() or "") ~= "" then
				self:SetText("")
			else
				self:ClearFocus()
			end
		end)
		searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

		local spine = root:CreateTexture(nil, "ARTWORK")
		spine:SetWidth(1)
		spine:SetPoint("TOP", root, "TOP", 0, -68)
		spine:SetPoint("BOTTOM", root, "BOTTOM", 0, 38)
		spine:SetTexture(blankTex)
		spine:SetVertexColor(0.28, 0.28, 0.28, 0.75)

		local headers = {}
		for i = 1, MAX_HEADERS do
			local h = CreateFrame("Frame", nil, root)
			h:SetHeight(24)
			h:Hide()
			h.text = h:CreateFontString(nil, "OVERLAY")
			h.text:FontTemplate(nil, 13, "OUTLINE")
			h.text:SetTextColor(1, 0.82, 0)
			h.text:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 2, 5)
			h.text:SetJustifyH("LEFT")
			h.line = h:CreateTexture(nil, "ARTWORK")
			h.line:SetHeight(1)
			h.line:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 2)
			h.line:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 2)
			h.line:SetTexture(blankTex)
			h.line:SetVertexColor(0.85, 0.68, 0.22, 0.45)
			headers[i] = h
		end

		local cards = {}
		for i = 1, MAX_CARDS do
			local card = CreateFrame("Button", "ElvUI_PrimeSpellCard"..i, root)
			card:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			card:RegisterForDrag("LeftButton")
			card:SetTemplate("Default")
			card:SetBackdropColor(0.09, 0.09, 0.09, 0.68)
			card:Hide()

			local iconHolder = CreateFrame("Frame", nil, card)
			iconHolder:SetSize(40, 40)
			iconHolder:SetPoint("LEFT", card, "LEFT", 7, 0)
			iconHolder:SetTemplate("Default")
			card.iconHolder = iconHolder

			card.icon = iconHolder:CreateTexture(nil, "ARTWORK")
			card.icon:SetPoint("TOPLEFT", 1, -1)
			card.icon:SetPoint("BOTTOMRIGHT", -1, 1)
			card.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			card.cooldown = CreateFrame("Cooldown", nil, iconHolder, "CooldownFrameTemplate")
			card.cooldown:SetAllPoints(card.icon)

			card.autocast = iconHolder:CreateTexture(nil, "OVERLAY")
			card.autocast:SetSize(10, 10)
			card.autocast:SetPoint("TOPRIGHT", iconHolder, "TOPRIGHT", -2, -2)
			card.autocast:SetTexture(blankTex)
			card.autocast:SetVertexColor(1, 0.85, 0.15, 0.95)
			card.autocast:Hide()

			card.name = card:CreateFontString(nil, "OVERLAY")
			card.name:FontTemplate(nil, 12)
			card.name:SetHeight(28)
			card.name:SetPoint("TOPLEFT", iconHolder, "TOPRIGHT", 8, -1)
			card.name:SetPoint("RIGHT", card, "RIGHT", -8, 0)
			card.name:SetJustifyH("LEFT")
			card.name:SetJustifyV("TOP")

			card.sub = card:CreateFontString(nil, "OVERLAY")
			card.sub:FontTemplate(nil, 10)
			card.sub:SetHeight(12)
			card.sub:SetTextColor(0.62, 0.62, 0.62)
			card.sub:SetPoint("BOTTOMLEFT", iconHolder, "BOTTOMRIGHT", 8, 1)
			card.sub:SetPoint("RIGHT", card, "RIGHT", -34, 0)
			card.sub:SetJustifyH("LEFT")

			local rankBtn = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
			rankBtn:SetSize(24, 16)
			rankBtn:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -5, 5)
			rankBtn:SetFrameLevel(card:GetFrameLevel() + 4)
			S:HandleButton(rankBtn)
			local rfs = rankBtn:GetFontString()
			if rfs and rfs.FontTemplate then rfs:FontTemplate(nil, 9) end
			rankBtn:SetScript("OnClick", function(self)
				if card.entry then
					filterMenu:Hide()
					OpenRankFlyout(self, card.entry)
				end
			end)
			rankBtn:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetText(tr("Низшие уровни", "Lower Ranks"))
				GameTooltip:Show()
			end)
			rankBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
			rankBtn:Hide()
			card.rankBtn = rankBtn

			card:SetScript("OnEnter", function(self)
				if self._elvSecCard and not InCombatLockdown() and self._elvSecCard:IsShown() and self._elvSecCard:GetFrameLevel() <= self:GetFrameLevel() then
					if ui and ui.syncSecureLevels then ui.syncSecureLevels() end
				end
				self:SetBackdropColor(0.16, 0.16, 0.16, 0.88)
				self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				if self.entry then
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:SetSpell(self.entry.index, self.entry.book)
					if self.entry.unbound then
						GameTooltip:AddLine(tr("Не вынесено на панели команд", "Not placed on action bars"), 0.35, 0.78, 1.0)
					end
					GameTooltip:Show()
				end
			end)
			card:SetScript("OnLeave", function(self)
				self:SetBackdropColor(0.09, 0.09, 0.09, 0.68)
				if self.entry and self.entry.unbound then
					self:SetBackdropBorderColor(0.28, 0.68, 0.98)
				else
					self:SetBackdropBorderColor(unpack(E.media.bordercolor))
				end
				if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
			end)
			card:SetScript("OnDragStart", function(self)
				if not InCombatLockdown() and self.entry and not self.entry.passive then
					PickupSpell(self.entry.index, self.entry.book)
				end
			end)
			card:SetScript("OnClick", function(self)
				if IsModifiedClick("CHATLINK") and self.entry then
					HandleSpellShiftClick(self.entry, false)
				end
			end)

			cards[i] = card
		end

		local emptyText = root:CreateFontString(nil, "OVERLAY")
		emptyText:FontTemplate(nil, 13)
		emptyText:SetTextColor(0.65, 0.65, 0.65)
		emptyText:SetPoint("CENTER", root, "CENTER", 0, -10)
		emptyText:SetText("")

		local showPassivesBtn = CreateFrame("Button", nil, root, "UIPanelButtonTemplate")
		showPassivesBtn:SetSize(160, 24)
		showPassivesBtn:SetPoint("TOP", emptyText, "BOTTOM", 0, -10)
		showPassivesBtn:SetText(tr("Показать пассивные", "Show passives"))
		S:HandleButton(showPassivesBtn)
		showPassivesBtn:Hide()
		showPassivesBtn:SetScript("OnClick", function()
			GetDB().hidePassives = false
			UpdateView()
		end)

		local bottomLine = root:CreateTexture(nil, "ARTWORK")
		bottomLine:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", 1, 34)
		bottomLine:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -1, 34)
		bottomLine:SetHeight(1)
		bottomLine:SetTexture(blankTex)
		bottomLine:SetVertexColor(0.24, 0.24, 0.24, 0.8)

		local nextBtn = CreateFrame("Button", nil, root)
		nextBtn:SetSize(22, 22)
		nextBtn:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -12, 6)
		S:HandleNextPrevButton(nextBtn, "right")

		local pageText = root:CreateFontString(nil, "OVERLAY")
		pageText:FontTemplate(nil, 12)
		pageText:SetTextColor(0.9, 0.9, 0.9)
		pageText:SetPoint("RIGHT", nextBtn, "LEFT", -10, 0)

		local prevBtn = CreateFrame("Button", nil, root)
		prevBtn:SetSize(22, 22)
		prevBtn:SetPoint("RIGHT", pageText, "LEFT", -10, 0)
		S:HandleNextPrevButton(prevBtn, "left")

		local hintText = root:CreateFontString(nil, "OVERLAY")
		hintText:FontTemplate(nil, 10)
		hintText:SetTextColor(0.55, 0.55, 0.55)
		hintText:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", 12, 11)
		hintText:SetText(tr("Колёсико — листать  ·  Shift + ЛКМ — ссылка", "Wheel to flip  ·  Shift-click to link"))

		local function TurnPage(delta)
			local model = state.models[state.cat]
			local total = (model and #model.spreads) or 1
			local cur = state.pages[state.cat] or 1
			local nxt = max(1, min(total, cur + delta))
			if nxt ~= cur then
				PlaySound("igAbiliityPageTurn")
				CloseRankFlyout()
				state.pages[state.cat] = nxt
				UpdateView()
			end
		end

		prevBtn:SetScript("OnClick", function() TurnPage(-1) end)
		nextBtn:SetScript("OnClick", function() TurnPage(1) end)
		root:SetScript("OnMouseWheel", function(_, delta)
			TurnPage(delta > 0 and -1 or 1)
		end)
		root:SetScript("OnMouseDown", function()
			CloseRankFlyout()
			filterMenu:Hide()
			if searchBox:HasFocus() then searchBox:ClearFocus() end
			if ui and ui.scheduleLevelSync then ui.scheduleLevelSync() end
		end)

		local rankMenu = CreateFrame("Frame", nil, root)
		rankMenu:SetFrameStrata("DIALOG")
		rankMenu:SetFrameLevel(10)
		rankMenu:SetTemplate("Transparent")
		rankMenu:SetBackdropColor(0.06, 0.06, 0.06, 0.97)
		rankMenu:EnableMouse(true)
		rankMenu:Hide()
		rankMenu.rows = {}
		local rankTitle = rankMenu:CreateFontString(nil, "OVERLAY")
		rankTitle:FontTemplate(nil, 10, "OUTLINE")
		rankTitle:SetTextColor(1, 0.82, 0)
		rankTitle:SetPoint("TOPLEFT", rankMenu, "TOPLEFT", 8, -6)
		rankTitle:SetText(tr("Низшие уровни", "Lower Ranks"))

		ui = {
			root = root,
			modeBtn = modeBtn,
			catTabs = catTabs,
			specBar = specBar,
			specTabs = specTabs,
			filterBtn = filterBtn,
			filterMenu = filterMenu,
			searchBox = searchBox,
			spine = spine,
			headers = headers,
			cards = cards,
			emptyText = emptyText,
			showPassivesBtn = showPassivesBtn,
			prevBtn = prevBtn,
			nextBtn = nextBtn,
			pageText = pageText,
			rankMenu = rankMenu,
			turnPage = TurnPage,
		}
	end

	-- Separate out-of-combat secure click overlay hosted on UIParent so SpellBookFrame & ui.root
	-- NEVER become protected. RegisterStateDriver auto-hides it on [combat] in Blizzard secure code!
	local secureHost, secureCards
	local function EnsureSecureOverlay()
		if secureHost or InCombatLockdown() or not ui then return end
		secureHost = CreateFrame("Frame", "ElvUI_PrimeSpellbookSecure", UIParent)
		secureHost:SetAllPoints(UIParent)
		if RegisterStateDriver then
			RegisterStateDriver(secureHost, "visibility", "[combat] hide; show")
		end
		secureCards = {}
		for i = 1, MAX_CARDS do
			local card = ui.cards[i]
			local sc = CreateFrame("Button", "ElvUI_PrimeSpellSecure"..i, secureHost, "SecureActionButtonTemplate")
			sc:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			sc:RegisterForDrag("LeftButton")
			sc:EnableMouseWheel(true)
			sc:Hide()
			sc.visualCard = card
			sc:SetScript("OnEnter", function(self)
				local c = self.visualCard
				if c and c:GetScript("OnEnter") then c:GetScript("OnEnter")(c) end
			end)
			sc:SetScript("OnLeave", function(self)
				local c = self.visualCard
				if c and c:GetScript("OnLeave") then c:GetScript("OnLeave")(c) end
			end)
			sc:SetScript("OnDragStart", function(self)
				local c = self.visualCard
				if c and c:GetScript("OnDragStart") then c:GetScript("OnDragStart")(c) end
			end)
			sc:SetScript("PostClick", function(self)
				local c = self.visualCard
				if c and IsModifiedClick("CHATLINK") and c.entry then
					HandleSpellShiftClick(c.entry, false)
				end
			end)
			sc:SetScript("OnMouseWheel", function(_, delta)
				if ui and ui.turnPage then ui.turnPage(delta > 0 and -1 or 1) end
			end)
			card._elvSecCard = sc
			secureCards[i] = sc
		end
	end

	local function SyncSecureLevels()
		if not secureCards or InCombatLockdown() then return end
		local showHost = ui and ui.root and ui.root:IsVisible()
		for i = 1, MAX_CARDS do
			local sc = secureCards[i]
			local card = ui and ui.cards[i]
			if sc then
				if showHost and card and card:IsVisible() and card.entry then
					sc:SetFrameStrata(ui.root:GetFrameStrata())
					sc:SetFrameLevel(card:GetFrameLevel() + 2)
					if not sc:IsShown() then sc:Show() end
				elseif sc:IsShown() then
					sc:Hide()
				end
			end
		end
	end

	local spellLevelSyncer = CreateFrame("Frame")
	spellLevelSyncer:Hide()
	spellLevelSyncer:SetScript("OnUpdate", function(self)
		self:Hide()
		SyncSecureLevels()
	end)

	local function ScheduleSpellLevelSync()
		if not InCombatLockdown() then
			spellLevelSyncer:Show()
		end
	end

	local function HideSecureOverlay()
		if not secureCards or InCombatLockdown() then return end
		for i = 1, MAX_CARDS do
			if secureCards[i] then secureCards[i]:Hide() end
		end
	end

	local function RefreshCooldowns()
		if not ui or not ui.root:IsShown() then return end
		for i = 1, MAX_CARDS do
			local card = ui.cards[i]
			if card:IsShown() and card.entry then
				local start, duration, enabled = GetSpellCooldown(card.entry.index, card.entry.book)
				if start and duration and duration > 0 and enabled ~= 0 then
					CooldownFrame_SetTimer(card.cooldown, start, duration, enabled)
				else
					card.cooldown:Hide()
				end
			end
		end
	end

	local function ShouldShowPrimeSpellbook()
		if not SpellBookFrame or not SpellBookFrame:IsShown() then return false end
		local bt = SpellBookFrame.bookType
		if bt ~= BOOKTYPE_SPELL and bt ~= BOOKTYPE_PET then return false end
		if _G.PrimeRetinueFrame and _G.PrimeRetinueFrame:IsShown() then return false end
		return true
	end

	local function DeactivatePrimeSpellbook()
		if not ui then return end
		HideSecureOverlay()
		CloseRankFlyout()
		ui.filterMenu:Hide()
		ui.root:Hide()
		if state.active then
			state.active = false
			SetNativeSpellWidgetsHidden(false)
			if SpellBookFrame.backdrop then
				SpellBookFrame.backdrop:ClearAllPoints()
				SpellBookFrame.backdrop:SetAllPoints(SpellBookFrame)
			end
			local firstTab = _G["SpellBookFrameTabButton1"]
			if firstTab then
				firstTab:ClearAllPoints()
				firstTab:SetPoint("BOTTOMLEFT", SpellBookFrame, "BOTTOMLEFT", 0, -30)
			end
		end
	end

	UpdateView = function()
		if not SpellBookFrame or not SpellBookFrame:IsShown() then
			HideSecureOverlay()
			return
		end
		if not ShouldShowPrimeSpellbook() then
			DeactivatePrimeSpellbook()
			return
		end

		if not ui then BuildUI() end
		if not InCombatLockdown() and (SpellBookFrame:GetFrameLevel() or 0) > 70 then
			SpellBookFrame:SetFrameLevel(10)
			if SpellBookFrame.backdrop then
				SpellBookFrame.backdrop:SetFrameLevel(9)
			end
		end
		ui.syncSecureLevels = SyncSecureLevels
		ui.scheduleLevelSync = ScheduleSpellLevelSync
		EnsureSecureOverlay()

		local cfg = GetDB()
		local wide = IsWideEffective()
		local winW = wide and WIDE_W or NARROW_W

		if SpellBookFrame.bookType == BOOKTYPE_PET and CategoryExists(CAT_PET) then
			state.cat = CAT_PET
		elseif not CategoryExists(state.cat) then
			state.cat = CAT_CLASS
		end

		state.active = true
		SetNativeSpellWidgetsHidden(true)

		ui.root:SetAlpha(1)
		ui.root:EnableMouse(true)
		ui.root:SetSize(winW, BOOK_H)
		ui.root:Show()
		if S.SetUIPanelWindowInfo and not InCombatLockdown() then
			S:SetUIPanelWindowInfo(SpellBookFrame, "width", winW, 0, true)
		end
		if SpellBookFrame.backdrop then
			SpellBookFrame.backdrop:ClearAllPoints()
			SpellBookFrame.backdrop:SetAllPoints(ui.root)
		end
		local firstTab = _G["SpellBookFrameTabButton1"]
		if firstTab then
			firstTab:ClearAllPoints()
			firstTab:SetPoint("BOTTOMLEFT", ui.root, "BOTTOMLEFT", 0, -30)
		end

		ui.modeBtn:SetText(wide and tr("1 стр.", "1 pg") or tr("2 стр.", "2 pgs"))

		local tabX = 10
		for i = 1, #TAB_ORDER do
			local catId = TAB_ORDER[i]
			local tab = ui.catTabs[catId]
			if CategoryExists(catId) then
				local label = CategoryLabel(catId)
				tab:SetText(label)
				local fs = tab:GetFontString()
				local w = max(52, floor((fs and fs:GetStringWidth() or 44) + 16))
				tab:SetWidth(w)
				tab:ClearAllPoints()
				tab:SetPoint("TOPLEFT", ui.root, "TOPLEFT", tabX, -34)
				tabX = tabX + w + 4

				if catId == state.cat then
					tab:SetBackdropBorderColor(1, 0.82, 0)
					if fs then fs:SetTextColor(1, 0.82, 0) end
					if tab.activeBar then tab.activeBar:Show() end
				else
					tab:SetBackdropBorderColor(unpack(E.media.bordercolor))
					if fs then fs:SetTextColor(0.9, 0.9, 0.9) end
					if tab.activeBar then tab.activeBar:Hide() end
				end
				tab:Show()
			else
				tab:Hide()
			end
		end

		local availSearch = winW - 10 - ui.filterBtn:GetWidth() - 8 - tabX - 8
		ui.searchBox:SetWidth(max(76, min(210, availSearch)))

		local classSpecs = (state.cat == CAT_CLASS) and GetClassSpecTabs() or nil
		local showSpecBar = (classSpecs ~= nil and #classSpecs > 1)
		if showSpecBar then
			if state.specTab ~= nil then
				local foundSpec = false
				for i = 1, #classSpecs do
					if classSpecs[i].tab == state.specTab then
						foundSpec = true
						break
					end
				end
				if not foundSpec then
					state.specTab = nil
				end
			end

			local choices = {
				{ isAll = true, name = tr("Все ветки", "All Specs"), icon = "Interface\\Icons\\INV_Misc_Book_09" },
			}
			for i = 1, #classSpecs do
				choices[#choices + 1] = {
					isAll = false,
					tab = classSpecs[i].tab,
					name = classSpecs[i].name,
					icon = classSpecs[i].icon,
				}
			end

			local count = min(#choices, #ui.specTabs)
			local barW = winW - 28
			local gap = 6
			local btnW = floor((barW - gap * (count - 1)) / count)

			for i = 1, #ui.specTabs do
				local btn = ui.specTabs[i]
				if i <= count then
					local c = choices[i]
					btn.isAll = c.isAll
					btn.specTabIndex = c.tab
					btn.icon:SetTexture(c.icon)
					btn.label:SetText(c.name)
					btn:SetWidth(btnW)
					btn:ClearAllPoints()
					btn:SetPoint("LEFT", ui.specBar, "LEFT", (i - 1) * (btnW + gap), 0)

					local selected
					if c.isAll then
						selected = (state.specTab == nil)
					else
						selected = (state.specTab == c.tab)
					end
					btn.isSelected = selected

					if selected then
						btn:SetBackdropColor(0.15, 0.14, 0.10, 0.95)
						btn:SetBackdropBorderColor(1, 0.82, 0)
						btn.iconHolder:SetBackdropBorderColor(1, 0.82, 0)
						btn.label:SetTextColor(1, 0.82, 0)
						btn.activeBar:Show()
					else
						btn:SetBackdropColor(0.10, 0.10, 0.10, 0.85)
						btn:SetBackdropBorderColor(unpack(E.media.bordercolor))
						btn.iconHolder:SetBackdropBorderColor(unpack(E.media.bordercolor))
						btn.label:SetTextColor(0.85, 0.85, 0.85)
						btn.activeBar:Hide()
					end
					btn:Show()
				else
					btn:Hide()
				end
			end
			ui.specBar:Show()
		else
			ui.specBar:Hide()
		end

		local topStart = showSpecBar and 104 or 70
		local rowsPerPage = showSpecBar and 5 or ROWS

		ui.spine:ClearAllPoints()
		ui.spine:SetPoint("TOP", ui.root, "TOP", 0, -(topStart - 2))
		ui.spine:SetPoint("BOTTOM", ui.root, "BOTTOM", 0, 38)
		if wide then ui.spine:Show() else ui.spine:Hide() end

		local allRanks = GetCVarBool("ShowAllSpellRanks") and true or false
		if cfg.highlightUnbound then ScanActionBars() end

		local activeSpecTab = showSpecBar and state.specTab or nil
		local sections, onlyHiddenPassives = BuildSections(state.cat, state.query, cfg.hidePassives, allRanks, activeSpecTab)
		local pagesPerSpread = wide and 2 or 1
		local spreads = FlowSpreads(sections, pagesPerSpread, rowsPerPage)
		local totalCards = 0
		for s = 1, #spreads do totalCards = totalCards + #spreads[s].cards end
		state.models[state.cat] = { spreads = spreads, total = totalCards, onlyHiddenPassives = onlyHiddenPassives }

		local totalPages = #spreads
		local curPage = max(1, min(totalPages, state.pages[state.cat] or 1))
		state.pages[state.cat] = curPage

		local spread = spreads[curPage]

		local padX = 14
		local centerGap = wide and 24 or 0
		local pageW = wide and floor((winW - padX * 2 - centerGap) / 2) or (winW - padX * 2)
		local colGap = 10
		local rowGap = showSpecBar and 8 or 7
		local cardW = floor((pageW - colGap) / COLS)
		local availH = BOOK_H - topStart - 40
		local rowStep = floor((availH + rowGap) / rowsPerPage)
		local cardH = max(50, min(64, rowStep - rowGap))

		local function pageLeftX(side)
			if side == 1 then return padX end
			return padX + pageW + centerGap
		end

		for i = 1, MAX_HEADERS do
			local h = ui.headers[i]
			local info = spread.headers[i]
			if info then
				local x = pageLeftX(info.side)
				local y = topStart + info.row * rowStep + (cardH - 28)
				h:ClearAllPoints()
				h:SetPoint("TOPLEFT", ui.root, "TOPLEFT", x, -y)
				h:SetWidth(pageW)
				h.text:SetText(info.title or "")
				h:Show()
			else
				h:Hide()
			end
		end

		for i = 1, MAX_CARDS do
			local card = ui.cards[i]
			local cell = spread.cards[i]
			if cell then
				local e = cell.entry
				local unbound = cfg.highlightUnbound and (not IsSpellBound(e))
				e.unbound = unbound
				card.entry = e

				local x = pageLeftX(cell.side) + cell.col * (cardW + colGap)
				local y = topStart + cell.row * rowStep
				card:ClearAllPoints()
				card:SetPoint("TOPLEFT", ui.root, "TOPLEFT", x, -y)
				card:SetSize(cardW, cardH)

				card.icon:SetTexture(e.icon)
				card.name:SetText(e.name or "")
				if e.passive then
					card.name:SetTextColor(0.76, 0.78, 0.84)
					card.sub:SetText((e.sub ~= "" and e.sub) or tr("Пассивная", "Passive"))
					card.iconHolder:SetBackdropBorderColor(0.45, 0.45, 0.50)
				else
					card.name:SetTextColor(1, 0.96, 0.88)
					card.sub:SetText(e.sub or "")
					if unbound then
						card.iconHolder:SetBackdropBorderColor(0.28, 0.68, 0.98)
					else
						card.iconHolder:SetBackdropBorderColor(unpack(E.media.bordercolor))
					end
				end

				if unbound then
					card:SetBackdropBorderColor(0.28, 0.68, 0.98)
				else
					card:SetBackdropBorderColor(unpack(E.media.bordercolor))
				end

				if e.autocastable and e.autostate then
					card.autocast:Show()
				else
					card.autocast:Hide()
				end

				if e.lower and #e.lower > 0 then
					card.rankBtn:SetText("+"..#e.lower)
					card.rankBtn:Show()
				else
					card.rankBtn:Hide()
				end

				card:Show()

				if secureCards and not InCombatLockdown() then
					local sc = secureCards[i]
					if sc then
						sc:SetFrameStrata(ui.root:GetFrameStrata())
						sc:SetFrameLevel(card:GetFrameLevel() + 2)
						sc:ClearAllPoints()
						sc:SetAllPoints(card)
						if e.passive then
							sc:SetAttribute("type1", "")
							sc:SetAttribute("spell1", nil)
							sc:SetAttribute("type2", "")
							sc:SetAttribute("macrotext2", nil)
						else
							sc:SetAttribute("type1", "spell")
							local castSpec
							if e.book == "pet" then
								castSpec = e.name
							elseif allRanks and e.sub and e.sub ~= "" and IsRankText(e.sub) then
								castSpec = e.name.."("..e.sub..")"
							else
								castSpec = e.name
							end
							sc:SetAttribute("spell1", castSpec)
							if e.book == "pet" and e.autocastable then
								sc:SetAttribute("type2", "macro")
								sc:SetAttribute("macrotext2", (SLASH_PET_AUTOCASTTOGGLE1 or "/petautocasttoggle").." "..e.name)
							else
								sc:SetAttribute("type2", "")
								sc:SetAttribute("macrotext2", nil)
							end
						end
						sc:SetAttribute("shift-type1", "")
						sc:Show()
					end
				end
			else
				card.entry = nil
				card:Hide()
				if secureCards and secureCards[i] and not InCombatLockdown() then
					secureCards[i]:Hide()
				end
			end
		end

		if totalCards == 0 then
			if onlyHiddenPassives then
				ui.emptyText:SetText(tr("Пассивные способности скрыты.", "Passives are hidden."))
				ui.showPassivesBtn:Show()
			elseif state.query then
				ui.emptyText:SetText(tr("Нет заклинаний, подходящих под поиск", "No spells match your search"))
				ui.showPassivesBtn:Hide()
			else
				ui.emptyText:SetText(tr("Пока нет способностей", "No abilities yet"))
				ui.showPassivesBtn:Hide()
			end
		else
			ui.emptyText:SetText("")
			ui.showPassivesBtn:Hide()
		end

		ui.pageText:SetFormattedText(tr("Страница %d / %d", "Page %d / %d"), curPage, totalPages)
		if curPage <= 1 then ui.prevBtn:Disable() else ui.prevBtn:Enable() end
		if curPage >= totalPages then ui.nextBtn:Disable() else ui.nextBtn:Enable() end

		RefreshCooldowns()
	end

	local updater = CreateFrame("Frame")
	updater:Hide()
	updater:SetScript("OnUpdate", function(self)
		self:Hide()
		UpdateView()
	end)

	local function ScheduleUpdate()
		UpdateView()
		updater:Show()
	end

	SpellBookFrame:HookScript("OnShow", ScheduleUpdate)
	SpellBookFrame:HookScript("OnMouseDown", ScheduleSpellLevelSync)
	SpellBookFrame:HookScript("OnHide", function()
		HideSecureOverlay()
		CloseRankFlyout()
		if ui and ui.filterMenu then ui.filterMenu:Hide() end
	end)

	if type(_G.SpellBookFrame_Update) == "function" then
		hooksecurefunc("SpellBookFrame_Update", ScheduleUpdate)
	end

	local function HookRetinue()
		local rf = _G.PrimeRetinueFrame
		if rf and not rf.elvPrimeBookHooked then
			rf.elvPrimeBookHooked = true
			rf:HookScript("OnShow", DeactivatePrimeSpellbook)
			rf:HookScript("OnHide", ScheduleUpdate)
		end
	end
	HookRetinue()
	SpellBookFrame:HookScript("OnShow", HookRetinue)
	if _G.PrimeRetinueUI and type(_G.PrimeRetinueUI.Open) == "function" then
		hooksecurefunc(_G.PrimeRetinueUI, "Open", function()
			HookRetinue()
			DeactivatePrimeSpellbook()
		end)
	end

	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("SPELLS_CHANGED")
	ev:RegisterEvent("LEARNED_SPELL_IN_TAB")
	ev:RegisterEvent("PET_BAR_UPDATE")
	ev:RegisterEvent("UNIT_PET")
	ev:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
	ev:RegisterEvent("SPELL_UPDATE_COOLDOWN")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_ENTERING_WORLD" then
			if not ui and not InCombatLockdown() then
				BuildUI()
				EnsureSecureOverlay()
				HideSecureOverlay()
			end
			return
		end
		if event == "PLAYER_REGEN_ENABLED" then
			if not SpellBookFrame or not SpellBookFrame:IsShown() or not ShouldShowPrimeSpellbook() then
				HideSecureOverlay()
				return
			end
			ScheduleUpdate()
			return
		end
		if not SpellBookFrame or not SpellBookFrame:IsShown() then return end
		if event == "SPELL_UPDATE_COOLDOWN" then
			RefreshCooldowns()
		else
			ScheduleUpdate()
		end
	end)
end

S:AddCallback("PrimeSpellbook", LoadPrimeSpellbook)