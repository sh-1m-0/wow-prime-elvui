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
end

S:AddCallback("Spellbook", LoadSkin)