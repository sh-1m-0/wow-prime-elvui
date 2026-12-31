local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local ipairs, select, type, unpack = ipairs, select, type, unpack
local abs, floor, max = math.abs, math.floor, math.max
local find, lower = string.find, string.lower

--WoW API / Variables
local CreateFrame = CreateFrame
local hooksecurefunc = hooksecurefunc

-- Base WoW Prime GuildFrame is 338x424; widen by +82px (to 420px) so bottom texts,
-- column headers and Russian zone names never overlap.
local BASE_W = 338
local TARGET_W = 420
local EXTRA_W = TARGET_W - BASE_W -- +82
local POPUP_OFFSET_X = 36 -- clears the 32px right-side tabs

local function HideRegion(r)
	if not r then return end
	if r.SetTexture then r:SetTexture(nil) end
	if r.Hide then r:Hide() end
end

local function StripKeep(frame, keep)
	if not frame or not frame.GetNumRegions then return end
	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") and (not keep or not keep[r]) then
			if r:GetDrawLayer() ~= "HIGHLIGHT" then
				HideRegion(r)
			end
		end
	end
end

local function SkinScrollBar(sb)
	if not sb or sb._primeGuildSB then return end
	sb._primeGuildSB = true
	local name = sb:GetName()
	if name then
		for _, suffix in ipairs({ "BG", "Top", "Bottom", "Middle", "Track" }) do
			HideRegion(_G[name .. suffix])
		end
	end
	S:HandleScrollBar(sb)
end

local function SkinDialogCloseButtons(frame)
	-- GuildTextEditFrame and GuildLogFrame share the same name for the top-right 32x32 X and bottom 90x22 Close button.
	if not frame or not frame.GetNumChildren then return end
	for i = 1, frame:GetNumChildren() do
		local child = select(i, frame:GetChildren())
		if child and child:IsObjectType("Button") and not child._primeBtnSkinned then
			local w, h = child:GetWidth() or 0, child:GetHeight() or 0
			local nt = child.GetNormalTexture and child:GetNormalTexture()
			local tex = nt and nt:GetTexture()
			if (type(tex) == "string" and find(lower(tex), "minimizebutton", 1, true)) or (w <= 36 and h <= 36 and not (child:GetText() and child:GetText() ~= "")) then
				S:HandleCloseButton(child)
			else
				S:HandleButton(child)
			end
			child._primeBtnSkinned = true
		end
	end
end

local function AnchorPopupClear(popup, yOffset)
	if not popup then return end
	local p1, rel, p2, x, y = popup:GetPoint(1)
	if rel == GuildFrame and p1 == "TOPLEFT" and p2 == "TOPRIGHT" and (not x or x < POPUP_OFFSET_X) then
		popup:ClearAllPoints()
		popup:Point("TOPLEFT", GuildFrame, "TOPRIGHT", POPUP_OFFSET_X, yOffset or y or 0)
	end
end

-- Keep roster columns & row text aligned across all dropdown views at TARGET_W (420px)
local ROSTER_W = 302 + EXTRA_W -- 384px

local function LayoutRoster()
	if not GuildRosterFrame then return end

	local visCols = {}
	local sumW = 0
	for i = 1, 5 do
		local col = _G["GuildRosterColumnButton" .. i]
		if col and col:IsShown() then
			if col._primeScaledW and abs((col:GetWidth() or 0) - col._primeScaledW) > 1 then
				col._primeOrigW = col:GetWidth()
			elseif not col._primeOrigW then
				col._primeOrigW = col:GetWidth()
			end
			local ow = col._primeOrigW or col:GetWidth() or 0
			visCols[#visCols + 1] = { btn = col, origW = ow }
			sumW = sumW + ow
		end
	end

	if #visCols == 0 or sumW <= 0 then return end

	local availW = ROSTER_W
	local newW = {}
	local isStandard4 = (#visCols == 4 and visCols[1].origW <= 66 and visCols[2].origW <= 50)

	if isStandard4 then
		-- Уровень | Класс | Ник | Игровая зона (или Заметка/Звание)
		newW[1] = 62
		newW[2] = 50
		newW[3] = 114
		newW[4] = availW - (62 + 50 + 114)
	else
		local extra = availW - sumW
		local weightSum = 0
		for _, info in ipairs(visCols) do
			if info.origW >= 60 then
				weightSum = weightSum + info.origW
			end
		end
		local used = 0
		for k, info in ipairs(visCols) do
			local w
			if k == #visCols then
				w = availW - used
			elseif weightSum > 0 and info.origW >= 60 then
				w = floor(info.origW + extra * (info.origW / weightSum) + 0.5)
			else
				w = info.origW
			end
			newW[k] = w
			used = used + w
		end
	end

	local colPos = {}
	local curX = 0
	for k, info in ipairs(visCols) do
		local col = info.btn
		local w = newW[k]
		col._primeScaledW = w
		col:Width(w)
		col:ClearAllPoints()
		if k == 1 then
			col:Point("TOPLEFT", GuildRosterFrame, "TOPLEFT", 7, -68)
		else
			col:Point("LEFT", visCols[k - 1].btn, "RIGHT", -2, 0)
		end
		colPos[k] = { x = curX, w = w }
		curX = curX + w - 2
	end

	for i = 1, 16 do
		local btn = _G["GuildRosterContainerButton" .. i]
		if btn then
			btn:Width(ROSTER_W - 3)
			local hb = _G["GuildRosterContainerButton" .. i .. "HeaderButton"]
			if hb then hb:Width(ROSTER_W - 3) end

			if isStandard4 then
				local s1 = _G["GuildRosterContainerButton" .. i .. "String1"]
				local icon = _G["GuildRosterContainerButton" .. i .. "Icon"]
				local s2 = _G["GuildRosterContainerButton" .. i .. "String2"]
				local s3 = _G["GuildRosterContainerButton" .. i .. "String3"]
				if s1 and s1:IsShown() then
					s1:ClearAllPoints()
					s1:Point("LEFT", btn, "LEFT", colPos[1].x + 6, 0)
					s1:Width(colPos[1].w - 10)
				end
				if icon and icon:IsShown() then
					icon:ClearAllPoints()
					icon:Point("LEFT", btn, "LEFT", colPos[2].x + floor((colPos[2].w - 16) / 2), 0)
				end
				if s2 and s2:IsShown() then
					s2:ClearAllPoints()
					s2:Point("LEFT", btn, "LEFT", colPos[3].x + 6, 0)
					s2:Width(colPos[3].w - 10)
				end
				if s3 and s3:IsShown() then
					s3:ClearAllPoints()
					s3:Point("LEFT", btn, "LEFT", colPos[4].x + 6, 0)
					s3:Width(colPos[4].w - 10)
				end
			else
				local lastCol = colPos[#colPos]
				local s3 = _G["GuildRosterContainerButton" .. i .. "String3"]
				local s4 = _G["GuildRosterContainerButton" .. i .. "String4"]
				if s4 and s4:IsShown() then
					s4:Width(max(lastCol.w - 8, 80))
				elseif s3 and s3:IsShown() then
					s3:Width(max(lastCol.w - 8, 90))
				end
			end
		end
	end
end

local function LoadSkin()
	if E.private.skins.blizzard.enable ~= true or E.private.skins.blizzard.friends ~= true then return end
	if E.private.skins.prime and (E.private.skins.prime.enable == false or E.private.skins.prime.primeGuild == false) then return end
	if _G.GuildFrameButton1 or not _G.GuildFrame or not _G.GuildRosterFrame then return end

	-- 1. Main GuildFrame (Sirus HandlePortraitFrame look, preserving guild emblem & widened to 420px)
	local emblem = _G.GuildFrameTabardEmblem
	local emblemTex, emblemR, emblemG, emblemB, emblemA
	local tc1, tc2, tc3, tc4, tc5, tc6, tc7, tc8
	if emblem then
		emblemTex = emblem:GetTexture()
		emblemR, emblemG, emblemB, emblemA = emblem:GetVertexColor()
		tc1, tc2, tc3, tc4, tc5, tc6, tc7, tc8 = emblem:GetTexCoord()
	end

	S:HandlePortraitFrame(GuildFrame)
	if GuildFrameCloseButton and not GuildFrameCloseButton.isSkinned then
		S:HandleCloseButton(GuildFrameCloseButton)
	end

	GuildFrame:Width(TARGET_W)
	if GuildFrame.SetToplevel then
		GuildFrame:SetToplevel(true)
	end
	if S.SetUIPanelWindowInfo then
		S:SetUIPanelWindowInfo(GuildFrame, "width", TARGET_W + 40, nil, true)
	elseif GuildFrame.SetAttribute then
		GuildFrame:SetAttribute("UIPanelLayout-width", TARGET_W + 40)
	end

	-- Restore Guild Emblem cleanly in top-left (Sirus keeps emblem + faction + outline level text)
	if emblem then
		if emblemTex then
			emblem:SetTexture(emblemTex)
			if tc1 then emblem:SetTexCoord(tc1, tc2, tc3, tc4, tc5, tc6, tc7, tc8) end
			if emblemR then emblem:SetVertexColor(emblemR, emblemG, emblemB, emblemA or 1) end
		end
		emblem:Size(48, 48)
		emblem:ClearAllPoints()
		emblem:Point("TOPLEFT", GuildFrame, "TOPLEFT", 6, -4)
		emblem:Show()
	end

	if GuildFactionFrame then
		GuildFactionFrame:ClearAllPoints()
		if emblem then
			GuildFactionFrame:Point("LEFT", emblem, "RIGHT", -2, 2)
		else
			GuildFactionFrame:Point("TOPLEFT", GuildFrame, "TOPLEFT", 44, -6)
		end
		GuildFactionFrame:Size(40, 40)
		if GuildFactionFrameIcon then
			GuildFactionFrameIcon:ClearAllPoints()
			GuildFactionFrameIcon:SetAllPoints(GuildFactionFrame)
		end
	end

	local function StyleGuildLevel()
		if not GuildLevelFrame then return end
		GuildLevelFrame:StripTextures()
		GuildLevelFrame:ClearAllPoints()
		GuildLevelFrame:Point("TOP", GuildFrame, "TOPLEFT", 30, -46)
		GuildLevelFrame:Size(35, 20)
		if GuildLevelFrameText then
			GuildLevelFrameText:SetFont(E.media.normFont, 12, "OUTLINE")
		end
	end
	StyleGuildLevel()
	GuildFrame:HookScript("OnShow", StyleGuildLevel)

	-- GuildXPBar (exact Sirus style)
	if GuildXPBar then
		GuildXPBar:StripTextures()
		if GuildXPBarProgress then
			GuildXPBarProgress:SetTexture(E.media.normTex)
			E:RegisterStatusBar(GuildXPBarProgress)
		end
		if GuildXPBarCap then
			GuildXPBarCap:SetTexture(E.media.normTex)
			E:RegisterStatusBar(GuildXPBarCap)
		end
		if GuildXPBarArt then
			GuildXPBarArt:StripTextures()
		end
		GuildXPBar:CreateBackdrop()
		if GuildXPBarBG then
			GuildXPBar.backdrop:SetOutside(GuildXPBarBG)
		end
	end

	-- 2. Right-side Tabs (exact Sirus style)
	for i = 1, 5 do
		local tab = _G["GuildFrameRightTab" .. i]
		if tab then
			if i == 1 then
				tab:ClearAllPoints()
				tab:Point("TOPLEFT", GuildFrame, "TOPRIGHT", -E.Border, -36)
			end
			local bg = tab:GetRegions()
			if bg then bg:Hide() end
			tab:StyleButton()
			tab:SetTemplate("Default", true)

			local icon = tab.Icon or select(2, tab:GetRegions())
			if icon and icon.SetTexCoord then
				icon:SetInside()
				icon:SetTexCoord(unpack(E.TexCoords))
			end
		end
	end

	-- 3. GuildRosterFrame (Sirus style + widened)
	if GuildRosterViewDropdown then
		S:HandleDropDownBox(GuildRosterViewDropdown)
	end

	for i = 1, 5 do
		local col = _G["GuildRosterColumnButton" .. i]
		if col then
			col:StripTextures()
			col:StyleButton()
		end
	end

	if GuildRosterContainer then
		GuildRosterContainer:Width(ROSTER_W)
	end
	if GuildRosterContainerScrollChild then
		GuildRosterContainerScrollChild:Width(ROSTER_W)
	end
	if GuildRosterContainerScrollBar then
		SkinScrollBar(GuildRosterContainerScrollBar)
	end

	for i = 1, 16 do
		local btn = _G["GuildRosterContainerButton" .. i]
		if btn then
			btn:Width(ROSTER_W - 3)
			local catIcon = btn.CategoryIcon or _G["GuildRosterContainerButton" .. i .. "CategoryIcon"]
			if catIcon and catIcon.SetTexCoord then
				catIcon:SetTexCoord(unpack(E.TexCoords))
			end
			local hb = _G["GuildRosterContainerButton" .. i .. "HeaderButton"]
			if hb then hb:Width(ROSTER_W - 3) end
		end
	end

	if GuildRosterShowOfflineButton then
		S:HandleCheckBox(GuildRosterShowOfflineButton)
	end

	LayoutRoster()
	if type(_G.GuildRoster_SetView) == "function" then
		hooksecurefunc("GuildRoster_SetView", function()
			for i = 1, 5 do
				local col = _G["GuildRosterColumnButton" .. i]
				if col then
					col._primeOrigW = nil
					col._primeScaledW = nil
				end
			end
			LayoutRoster()
		end)
	end
	if type(_G.GuildRoster_Update) == "function" then
		hooksecurefunc("GuildRoster_Update", LayoutRoster)
	end

	-- 4. GuildPerksFrame (Sirus style + widened)
	if GuildAllPerksFrame then
		GuildAllPerksFrame:StripTextures()
	end
	if GuildPerksFrameVisitText then
		GuildPerksFrameVisitText:Width(232 + EXTRA_W)
	end
	if GuildPerksContainer then
		GuildPerksContainer:Width(297 + EXTRA_W)
	end
	if GuildPerksContainerScrollChild then
		GuildPerksContainerScrollChild:Width(297 + EXTRA_W)
	end
	if GuildPerksContainerScrollBar then
		SkinScrollBar(GuildPerksContainerScrollBar)
	end

	local perkButtons = (GuildPerksContainer and GuildPerksContainer.buttons) or {}
	local perkCount = max(#perkButtons, 9)
	for i = 1, perkCount do
		local button = perkButtons[i] or _G["GuildPerksContainerButton" .. i]
		if button then
			button:Width(284 + EXTRA_W)
			local icon = button.icon or _G["GuildPerksContainerButton" .. i .. "IconTexture"]
			StripKeep(button, icon and { [icon] = true } or nil)
			if icon then
				local iconBG = CreateFrame("Frame", nil, button)
				iconBG:SetTemplate("Default")
				iconBG:SetOutside(icon)
				iconBG:SetFrameLevel(button:GetFrameLevel())
				icon:SetTexCoord(unpack(E.TexCoords))
				icon:SetParent(iconBG)
			end
		end
	end

	-- 5. GuildInfoFrame (Sirus style + widened + WoW Prime BuildingProgressBar)
	if GuildInfoFrame then
		GuildInfoFrame:StripTextures()
	end
	for _, hdr in ipairs({ GuildInfoFrameHeader1, GuildInfoFrameHeader2, GuildInfoFrameHeader3 }) do
		if hdr then
			hdr:Width(319 + EXTRA_W)
		end
	end
	if GuildBuildingProgressBar then
		HideRegion(GuildBuildingProgressBarBorder)
		HideRegion(GuildBuildingProgressBarBorderHiglight)
		HideRegion(GuildBuildingProgressBarBackground)
		if GuildBuildingProgressBarBar then
			GuildBuildingProgressBarBar:SetTexture(E.media.normTex)
		end
		GuildBuildingProgressBar:SetStatusBarTexture(E.media.normTex)
		GuildBuildingProgressBar:CreateBackdrop("Default")
	end

	local infoW = 284 + EXTRA_W
	if GuildInfoFrameMOTDScrollFrame then
		GuildInfoFrameMOTDScrollFrame:Width(infoW)
	end
	if GuildInfoMOTD then
		GuildInfoMOTD:Width(infoW)
	end
	if GuildInfoFrameMOTDScrollFrameScrollBar then
		SkinScrollBar(GuildInfoFrameMOTDScrollFrameScrollBar)
	end

	if GuildInfoDetailsFrame then
		GuildInfoDetailsFrame:Width(infoW)
		local sc = GuildInfoDetailsFrame.GetScrollChild and GuildInfoDetailsFrame:GetScrollChild()
		if sc then sc:Width(infoW) end
	end
	if GuildInfoDetails then
		GuildInfoDetails:Width(infoW)
	end
	if GuildInfoDetailsFrameScrollBar then
		SkinScrollBar(GuildInfoDetailsFrameScrollBar)
	end

	local function SkinInfoEditButton(btn, header)
		if not btn then return end
		S:HandleButton(btn)
		btn:Height(18)
		local fs = btn.GetFontString and btn:GetFontString()
		if not fs then
			for i = 1, btn:GetNumRegions() do
				local r = select(i, btn:GetRegions())
				if r and r:IsObjectType("FontString") then
					fs = r
					break
				end
			end
		end
		if fs then
			local tw = (fs.GetStringWidth and fs:GetStringWidth()) or 191
			btn:Width(max(floor(tw + 16), 204))
			fs:ClearAllPoints()
			fs:Point("CENTER", btn, "CENTER", 0, 0)
		else
			btn:Width(204)
		end
		if header then
			btn:ClearAllPoints()
			btn:Point("RIGHT", header, "RIGHT", -6, 0)
		end
	end

	SkinInfoEditButton(GuildInfoEditMOTDButton, GuildInfoFrameHeader2)
	SkinInfoEditButton(GuildInfoEditDetailsButton, GuildInfoFrameHeader3)

	HideRegion(GuildAddMemberButton_RightSeparator)
	HideRegion(GuildControlButton_LeftSeparator)
	if GuildAddMemberButton then S:HandleButton(GuildAddMemberButton, true) end
	if GuildControlButton then S:HandleButton(GuildControlButton, true) end
	if GuildViewLogButton then S:HandleButton(GuildViewLogButton, true) end
	if GuildRenameButton then
		S:HandleButton(GuildRenameButton, true)
		GuildRenameButton:Width(328 + EXTRA_W)
	end

	-- 5.5. GuildPurchaseFrame (Tab 4 — WoW Prime: Покупка опыта гильдии)
	local function SkinPurchaseTree(frame, depth)
		if not frame or depth > 4 then return end
		for i = 1, frame:GetNumChildren() do
			local c = select(i, frame:GetChildren())
			if c and c ~= frame.backdrop and not c._primePurchaseSkinned then
				local ot = c:GetObjectType()
				if ot == "Button" then
					c._primePurchaseSkinned = true
					S:HandleButton(c, true)
				elseif ot == "EditBox" then
					c._primePurchaseSkinned = true
					if c.SetBackdrop then c:SetBackdrop(nil) end
					S:HandleEditBox(c)
					if c.backdrop then
						c.backdrop:ClearAllPoints()
						c.backdrop:SetAllPoints(c)
					end
				elseif ot == "CheckButton" then
					c._primePurchaseSkinned = true
					S:HandleCheckBox(c)
				elseif ot == "Slider" then
					c._primePurchaseSkinned = true
					SkinScrollBar(c)
				end
				SkinPurchaseTree(c, depth + 1)
			end
		end
	end

	if GuildPurchaseFrame then
		SkinPurchaseTree(GuildPurchaseFrame, 0)
		GuildPurchaseFrame:HookScript("OnShow", function(self)
			SkinPurchaseTree(self, 0)
			E:Delay(0.05, function()
				SkinPurchaseTree(self, 0)
			end)
		end)
	end

	-- 6. GuildMemberDetailFrame + WoW Prime GuildXpMemberPanel
	local function SkinXpMemberPanel()
		local xpPanel = _G.GuildXpMemberPanel
		if not xpPanel then return end
		if not xpPanel._primeXpSkinned then
			xpPanel._primeXpSkinned = true
			if xpPanel.SetBackdrop then xpPanel:SetBackdrop(nil) end
			xpPanel:StripTextures()
			xpPanel:SetTemplate("Transparent")
		end
		xpPanel:Width(GuildMemberDetailFrame:GetWidth())
		xpPanel:ClearAllPoints()
		xpPanel:Point("TOPLEFT", GuildMemberDetailFrame, "BOTTOMLEFT", 0, -2)
	end

	if GuildMemberDetailFrame then
		GuildMemberDetailFrame:StripTextures()
		GuildMemberDetailFrame:SetTemplate("Transparent")
		GuildMemberDetailFrame:Width(224)
		AnchorPopupClear(GuildMemberDetailFrame, -28)
		GuildMemberDetailFrame:HookScript("OnShow", function(self)
			AnchorPopupClear(self, -28)
			SkinXpMemberPanel()
			E:Delay(0.02, SkinXpMemberPanel)
		end)

		if GuildMemberDetailCloseButton then S:HandleCloseButton(GuildMemberDetailCloseButton) end
		if GuildMemberRemoveButton then
			S:HandleButton(GuildMemberRemoveButton)
			GuildMemberRemoveButton:Width(99)
		end
		if GuildMemberGroupInviteButton then
			S:HandleButton(GuildMemberGroupInviteButton)
			GuildMemberGroupInviteButton:Width(99)
		end
		if GuildMemberRankDropdown then
			GuildMemberRankDropdown:Point("LEFT", GuildMemberDetailRankLabel, "RIGHT", -18, -3)
			S:HandleDropDownBox(GuildMemberRankDropdown)
		end
		if GuildMemberNoteBackground then
			GuildMemberNoteBackground:StripTextures()
			GuildMemberNoteBackground:SetTemplate("Transparent")
			GuildMemberNoteBackground:Width(193)
		end
		if GuildMemberOfficerNoteBackground then
			GuildMemberOfficerNoteBackground:StripTextures()
			GuildMemberOfficerNoteBackground:SetTemplate("Transparent")
			GuildMemberOfficerNoteBackground:Width(193)
		end

		SkinXpMemberPanel()
		if type(_G.GuildMemberDetailSetInfo) == "function" then
			hooksecurefunc("GuildMemberDetailSetInfo", SkinXpMemberPanel)
		end
	end

	-- 7. GuildTextEditFrame
	if GuildTextEditFrame then
		GuildTextEditFrame:StripTextures()
		GuildTextEditFrame:SetTemplate("Transparent")
		AnchorPopupClear(GuildTextEditFrame, 0)
		GuildTextEditFrame:HookScript("OnShow", function(self)
			AnchorPopupClear(self, 0)
		end)
		if GuildTextEditContainer then
			GuildTextEditContainer:StripTextures()
			if GuildTextEditContainer.SetBackdrop then GuildTextEditContainer:SetBackdrop(nil) end
			GuildTextEditContainer:SetTemplate("Transparent")
		end
		if GuildTextEditScrollFrameScrollBar then
			SkinScrollBar(GuildTextEditScrollFrameScrollBar)
		end
		SkinDialogCloseButtons(GuildTextEditFrame)
	end

	-- 8. GuildLogFrame
	if GuildLogFrame then
		GuildLogFrame:StripTextures()
		GuildLogFrame:SetTemplate("Transparent")
		if GuildLogContainer then
			GuildLogContainer:StripTextures()
			if GuildLogContainer.SetBackdrop then GuildLogContainer:SetBackdrop(nil) end
			GuildLogContainer:SetTemplate("Transparent")
		end
		if GuildLogScrollFrameScrollBar then
			SkinScrollBar(GuildLogScrollFrameScrollBar)
		end

		local function SkinLogBtnClean(btn)
			if not btn or btn._primeBtnSkinned then return end
			btn._primeBtnSkinned = true
			if btn.SetNormalTexture then btn:SetNormalTexture(""); btn.SetNormalTexture = E.noop end
			if btn.SetPushedTexture then btn:SetPushedTexture(""); btn.SetPushedTexture = E.noop end
			if btn.SetHighlightTexture then btn:SetHighlightTexture(""); btn.SetHighlightTexture = E.noop end
			if btn.SetDisabledTexture then btn:SetDisabledTexture(""); btn.SetDisabledTexture = E.noop end
			if btn.SetCheckedTexture then btn:SetCheckedTexture(""); btn.SetCheckedTexture = E.noop end
			if btn.GetNumRegions then
				for rIdx = 1, btn:GetNumRegions() do
					local r = select(rIdx, btn:GetRegions())
					if r and r:IsObjectType("Texture") then
						r:SetTexture(nil)
						r:SetAlpha(0)
						r.SetTexture = E.noop
						r.SetAlpha = E.noop
					end
				end
			end
			btn:SetTemplate("Default")
			btn:SetBackdropColor(0.10, 0.10, 0.10, 0.90)
			btn:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.95)
			btn:HookScript("OnEnter", function(self)
				self:SetBackdropColor(0.16, 0.16, 0.16, 0.95)
				self:SetBackdropBorderColor(1, 0.82, 0, 0.90)
			end)
			btn:HookScript("OnLeave", function(self)
				self:SetBackdropColor(0.10, 0.10, 0.10, 0.90)
				self:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.95)
			end)
		end

		local function SkinGuildLogButtons(parent, depth)
			if not parent or (depth or 0) > 4 or not parent.GetNumChildren then return end
			for i = 1, parent:GetNumChildren() do
				local child = select(i, parent:GetChildren())
				if child and child.GetObjectType then
					local ot = child:GetObjectType()
					if ot == "Slider" then
						-- Never touch scrollbar up/down buttons
					elseif ot == "Button" or ot == "CheckButton" then
						local w, h = child:GetWidth() or 0, child:GetHeight() or 0
						local isCloseX = (w >= 26 and w <= 36 and h >= 26 and h <= 36)
						if not child._primeBtnSkinned then
							if isCloseX then
								S:HandleCloseButton(child)
								child._primeBtnSkinned = true
							else
								SkinLogBtnClean(child)
							end
						end
					elseif child.GetNumChildren and child:GetNumChildren() > 0 then
						SkinGuildLogButtons(child, (depth or 0) + 1)
					end
				end
			end
		end

		local function ScanExternalLogTabs()
			-- Also catch "События" / "Журнал опыта" if parented to GuildFrame or UIParent
			for _, host in ipairs({ _G.GuildFrame, UIParent }) do
				if host and host.GetNumChildren then
					for i = 1, host:GetNumChildren() do
						local c = select(i, host:GetChildren())
						if c and c.GetObjectType and not c._primeBtnSkinned then
							local ot = c:GetObjectType()
							if ot == "Button" or ot == "CheckButton" then
								local txt = c.GetText and c:GetText() or ""
								if txt == "События" or txt == "Журнал опыта" then
									SkinLogBtnClean(c)
								end
							end
						end
					end
				end
			end
		end

		SkinGuildLogButtons(GuildLogFrame, 0)
		ScanExternalLogTabs()
		local lastLogChildren = -1
		GuildLogFrame:HookScript("OnShow", function(self)
			lastLogChildren = -1
			SkinGuildLogButtons(self, 0)
			ScanExternalLogTabs()
		end)
		-- Client creates "События" / "Журнал опыта" lazily after server reply;
		-- watching GetNumChildren() catches them on the exact frame they appear (zero-flash, O(1)).
		GuildLogFrame:HookScript("OnUpdate", function(self)
			local cnt = self:GetNumChildren()
			if cnt ~= lastLogChildren then
				lastLogChildren = cnt
				SkinGuildLogButtons(self, 0)
				ScanExternalLogTabs()
			end
		end)
	end

	-- 9. GuildControlPopupFrame (Sirus style + slightly wider for Russian labels)
	if GuildControlPopupFrame then
		GuildControlPopupFrame:StripTextures()
		GuildControlPopupFrame:SetTemplate("Transparent")
		GuildControlPopupFrame:Width(340)
		if GuildControlPopupFrameCheckboxes then
			GuildControlPopupFrameCheckboxes:StripTextures()
		end
		if GuildControlPopupFrameDropDown then
			S:HandleDropDownBox(GuildControlPopupFrameDropDown, 200)
			GuildControlPopupFrameDropDown:Height(30)
		end
		if GuildControlPopupFrameEditBox then
			S:HandleEditBox(GuildControlPopupFrameEditBox)
			GuildControlPopupFrameEditBox:Width(120)
			GuildControlPopupFrameEditBox:Height(22)
		end
		if GuildControlPopupAcceptButton then S:HandleButton(GuildControlPopupAcceptButton) end
		if GuildControlPopupFrameCancelButton then S:HandleButton(GuildControlPopupFrameCancelButton) end
		if GuildControlPopupFrameAddRankButton then S:HandleButton(GuildControlPopupFrameAddRankButton) end
		if GuildControlPopupFrameRemoveRankButton then S:HandleButton(GuildControlPopupFrameRemoveRankButton) end

		for i = 1, 17 do
			local cb = _G["GuildControlPopupFrameCheckbox" .. i]
			if cb then S:HandleCheckBox(cb) end
		end
		if GuildControlWithdrawGoldEditBox then
			S:HandleEditBox(GuildControlWithdrawGoldEditBox)
			GuildControlWithdrawGoldEditBox:Width(70)
			GuildControlWithdrawGoldEditBox:Height(20)
		end

		if GuildControlPopupFrameTabPermissions then
			GuildControlPopupFrameTabPermissions:StripTextures()
			GuildControlPopupFrameTabPermissions:SetTemplate("Transparent")
			GuildControlPopupFrameTabPermissions:Width(306)
		end
		for i = 1, 6 do
			local tab = _G["GuildBankTabPermissionsTab" .. i]
			if tab then
				tab:StripTextures()
				S:HandleTab(tab)
				tab:Size(30, 24)
			end
		end
		if GuildControlTabPermissionsViewTab then S:HandleCheckBox(GuildControlTabPermissionsViewTab) end
		if GuildControlTabPermissionsDepositItems then S:HandleCheckBox(GuildControlTabPermissionsDepositItems) end
		if GuildControlTabPermissionsUpdateText then S:HandleCheckBox(GuildControlTabPermissionsUpdateText) end
		if GuildControlWithdrawItemsEditBox then
			GuildControlWithdrawItemsEditBox:StripTextures()
			S:HandleEditBox(GuildControlWithdrawItemsEditBox)
			GuildControlWithdrawItemsEditBox:Width(70)
			GuildControlWithdrawItemsEditBox:Height(20)
		end
	end

	-- 10. GuildInviteFrame
	if GuildInviteFrame then
		StripKeep(GuildInviteFrame, {
			[GuildInviteFrameTabardEmblem or false] = true,
			[GuildInviteFrameTabardBackground or false] = true,
		})
		GuildInviteFrame:SetTemplate("Transparent")
		if GuildInviteFrameJoinButton then S:HandleButton(GuildInviteFrameJoinButton) end
		if GuildInviteFrameDeclineButton then S:HandleButton(GuildInviteFrameDeclineButton) end
	end

	if type(_G.GuildFramePopup_Show) == "function" then
		hooksecurefunc("GuildFramePopup_Show", function(frame)
			if frame == GuildMemberDetailFrame then
				AnchorPopupClear(frame, -28)
			elseif frame == GuildTextEditFrame then
				AnchorPopupClear(frame, 0)
			end
		end)
	end
end

S:AddCallback("PrimeGuild", LoadSkin)
