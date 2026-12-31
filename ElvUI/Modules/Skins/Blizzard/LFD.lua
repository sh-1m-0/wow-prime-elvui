local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local unpack = unpack
--WoW API / Variables
local GetItemInfo = GetItemInfo
local GetItemQualityColor = GetItemQualityColor
local GetLFGDungeonRewardLink = GetLFGDungeonRewardLink
local GetLFGDungeonRewards = GetLFGDungeonRewards
local hooksecurefunc = hooksecurefunc

S:AddCallback("Skin_LFD", function()
	if not E.private.skins.blizzard.enable or not E.private.skins.blizzard.lfd then return end

	LFDQueueFrame:StripTextures(true)
	LFDQueueFrame:CreateBackdrop("Transparent")
	LFDQueueFrame.backdrop:Point("TOPLEFT", 11, -12)
	LFDQueueFrame.backdrop:Point("BOTTOMRIGHT", -3, 4)

	local layingOutTabs = false
	local knownLFDTabNames = {
		"LFDParentFrameTab1",
		"LFDParentFrameTab3",
		"PrimeLFDTabMythicPlus",
		"LFDParentFrameTab2",
		"LFDParentFrameTab4",
		"LFDParentFrameTab5",
		"LFDParentFrameTab6",
		"PrimeNativeChallengesTab",
	}

	local LayoutLFDTabs

	local function IsTabSelected(tab)
		if not tab then return false end
		if tab.GetID and LFDParentFrame and LFDParentFrame.selectedTab then
			local id = tab:GetID()
			if id and id > 0 and id == LFDParentFrame.selectedTab then
				return true
			end
		end
		if tab.IsEnabled and tab:IsEnabled() == 0 then
			return true
		end
		local name = tab.GetName and tab:GetName()
		local leftDis = name and _G[name.."LeftDisabled"]
		if leftDis and leftDis:IsShown() then
			return true
		end
		return false
	end

	local function StripLFDTabArt(tab)
		local name = tab.GetName and tab:GetName()
		if name then
			local parts = {
				"LeftDisabled", "MiddleDisabled", "RightDisabled",
				"Left", "Middle", "Right",
				"HighlightTexture", "LeftHighlight", "MiddleHighlight", "RightHighlight",
			}
			for i = 1, #parts do
				local region = _G[name..parts[i]]
				if region then
					if region.SetTexture then region:SetTexture(nil) end
					if region.SetAlpha then region:SetAlpha(0) end
				end
			end
		end
		tab:StripTextures()
		if tab.GetNormalTexture and tab:GetNormalTexture() then tab:GetNormalTexture():SetTexture(nil) end
		if tab.GetPushedTexture and tab:GetPushedTexture() then tab:GetPushedTexture():SetTexture(nil) end
		if tab.GetDisabledTexture and tab:GetDisabledTexture() then tab:GetDisabledTexture():SetTexture(nil) end
		if tab.GetHighlightTexture and tab:GetHighlightTexture() then tab:GetHighlightTexture():SetTexture(nil) end
	end

	local function UpdateLFDTabVisual(tab, hovered)
		if not tab or not tab.backdrop then return end
		StripLFDTabArt(tab)
		local selected = IsTabSelected(tab)
		if selected or hovered then
			tab.backdrop:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
		else
			tab.backdrop:SetBackdropBorderColor(unpack(E.media.bordercolor))
		end

		local name = tab.GetName and tab:GetName()
		local fs = (name and _G[name.."Text"]) or (tab.GetFontString and tab:GetFontString())
		if fs then
			fs:ClearAllPoints()
			fs:Point("CENTER", tab, "CENTER", 0, 0)
			if selected then
				fs:SetTextColor(1, 1, 1)
			else
				fs:SetTextColor(1, 0.82, 0)
			end
		end
	end

	local function SkinLFDTab(tab)
		if not tab then return end
		StripLFDTabArt(tab)

		if not tab._elvLFDTabSkinned then
			tab._elvLFDTabSkinned = true
			if not tab.backdrop then
				tab:CreateBackdrop("Default", true)
			end
			tab.backdrop:ClearAllPoints()
			tab.backdrop:SetInside(tab, 0, 0)
			tab:SetHitRectInsets(0, 0, 0, 0)

			tab:HookScript("OnEnter", function(self) UpdateLFDTabVisual(self, true) end)
			tab:HookScript("OnLeave", function(self) UpdateLFDTabVisual(self, false) end)
			tab:HookScript("OnClick", function()
				LayoutLFDTabs()
				E:Delay(0.02, LayoutLFDTabs)
			end)
			tab:HookScript("OnShow", function()
				if not layingOutTabs then
					E:Delay(0.02, LayoutLFDTabs)
				end
			end)
		end

		local baseLevel = (LFDParentFrame and LFDParentFrame:GetFrameLevel()) or 1
		tab:SetFrameLevel(baseLevel + 10)
		if tab.backdrop then
			tab.backdrop:SetFrameLevel(math.max(1, tab:GetFrameLevel() - 1))
		end
		UpdateLFDTabVisual(tab, false)
	end

	local function CollectLFDTabs()
		local tabs, seen = {}, {}
		for i = 1, #knownLFDTabNames do
			local tab = _G[knownLFDTabNames[i]]
			if tab and not seen[tab] then
				seen[tab] = true
				tabs[#tabs + 1] = tab
			end
		end
		if LFDParentFrame then
			local children = { LFDParentFrame:GetChildren() }
			for i = 1, #children do
				local child = children[i]
				if child and not seen[child] and child.IsObjectType and child:IsObjectType("Button") then
					local name = child.GetName and child:GetName() or ""
					if string.find(name, "Tab", 1, true) then
						seen[child] = true
						tabs[#tabs + 1] = child
					end
				end
			end
		end
		return tabs
	end

	LayoutLFDTabs = function()
		if layingOutTabs or not LFDParentFrame then return end
		layingOutTabs = true

		local allTabs = CollectLFDTabs()
		local visibleTabs = {}
		for i = 1, #allTabs do
			local tab = allTabs[i]
			SkinLFDTab(tab)
			if tab:IsShown() then
				visibleTabs[#visibleTabs + 1] = tab
			end
		end

		local count = #visibleTabs
		if count > 0 then
			local gap = 3
			local parentW = LFDParentFrame:GetWidth()
			local maxWidth = (parentW and parentW > 120) and (parentW - 14) or 327

			local widths, totalW = {}, 0
			for i = 1, count do
				local tab = visibleTabs[i]
				local name = tab.GetName and tab:GetName()
				local fs = (name and _G[name.."Text"]) or (tab.GetFontString and tab:GetFontString())
				local tw = (fs and fs:GetStringWidth()) or 70
				local w = math.max(math.floor(tw + 20 + 0.5), 76)
				widths[i] = w
				totalW = totalW + w
			end
			totalW = totalW + gap * (count - 1)

			if totalW > maxWidth then
				local overflow = totalW - maxWidth
				local perTab = math.ceil(overflow / count)
				for i = 1, count do
					widths[i] = math.max(54, widths[i] - perTab)
				end
			elseif count <= 4 and totalW < maxWidth then
				local extra = math.floor((maxWidth - totalW) / count)
				local rem = (maxWidth - totalW) - extra * count
				for i = 1, count do
					widths[i] = widths[i] + extra + (i <= rem and 1 or 0)
				end
			end

			-- Anchor every tab directly to LFDParentFrame (not LFDQueueFrame.backdrop and
			-- never to each other) so switching tabs or hiding LFDQueueFrame never shifts them
			-- and Custom_WaveTrial_UI's Tab2->Tab3 anchoring can never hit a dependency cycle.
			local xOffset = 11
			for i = 1, count do
				local tab = visibleTabs[i]
				tab:Size(widths[i], 26)
				tab:ClearAllPoints()
				tab:Point("TOPLEFT", LFDParentFrame, "BOTTOMLEFT", xOffset, 2)
				UpdateLFDTabVisual(tab, false)
				xOffset = xOffset + widths[i] + gap
			end
		end

		layingOutTabs = false
	end

	S:HookScript(LFDParentFrame, "OnShow", function(self)
		if not self._elvLFDSizeSet then
			self._elvLFDSizeSet = true
			S:SetUIPanelWindowInfo(self, "width", 341)
			S:SetBackdropHitRect(self, LFDQueueFrame.backdrop)
		end
		LayoutLFDTabs()
		E:Delay(0.02, LayoutLFDTabs)
		E:Delay(0.1, LayoutLFDTabs)
	end)

	hooksecurefunc("PanelTemplates_UpdateTabs", function(frame)
		if frame == LFDParentFrame then
			LayoutLFDTabs()
		end
	end)
	hooksecurefunc("PanelTemplates_TabResize", function(tab)
		if tab and tab:GetParent() == LFDParentFrame then
			LayoutLFDTabs()
		end
	end)
	hooksecurefunc("PanelTemplates_SelectTab", function(tab)
		if tab and tab:GetParent() == LFDParentFrame then
			LayoutLFDTabs()
		end
	end)
	hooksecurefunc("PanelTemplates_DeselectTab", function(tab)
		if tab and tab:GetParent() == LFDParentFrame then
			LayoutLFDTabs()
		end
	end)

	LayoutLFDTabs()

	S:HandleCloseButton((LFDParentFrame:GetChildren()), LFDQueueFrame.backdrop)

	LFDParentFramePortrait:Kill()

	S:HandleCheckBox(LFDQueueFrameRoleButtonTank.checkButton)
	LFDQueueFrameRoleButtonTank.checkButton:SetFrameLevel(LFDQueueFrameRoleButtonTank.checkButton:GetFrameLevel() + 2)
	S:HandleCheckBox(LFDQueueFrameRoleButtonHealer.checkButton)
	LFDQueueFrameRoleButtonHealer.checkButton:SetFrameLevel(LFDQueueFrameRoleButtonHealer.checkButton:GetFrameLevel() + 2)
	S:HandleCheckBox(LFDQueueFrameRoleButtonDPS.checkButton)
	LFDQueueFrameRoleButtonDPS.checkButton:SetFrameLevel(LFDQueueFrameRoleButtonDPS.checkButton:GetFrameLevel() + 2)
	S:HandleCheckBox(LFDQueueFrameRoleButtonLeader.checkButton)
	LFDQueueFrameRoleButtonLeader.checkButton:SetFrameLevel(LFDQueueFrameRoleButtonLeader.checkButton:GetFrameLevel() + 2)

	S:HandleDropDownBox(LFDQueueFrameTypeDropDown)
	LFDQueueFrameTypeDropDown:HookScript("OnShow", function(self) self:Width(200) end)

	for i = 1, NUM_LFD_CHOICE_BUTTONS do
		local button = _G["LFDQueueFrameSpecificListButton"..i]
		button.enableButton:StripTextures()
		button.enableButton:CreateBackdrop("Default")
		button.enableButton.backdrop:SetInside(nil, 4, 4)

		S:HandleCollapseExpandButton(button.expandOrCollapseButton, "+")
	end

	LFDQueueFrameSpecificListScrollFrame:StripTextures()
	S:HandleScrollBar(LFDQueueFrameRandomScrollFrameScrollBar)
	S:HandleScrollBar(LFDQueueFrameSpecificListScrollFrameScrollBar)

	S:HandleButton(LFDQueueFrameFindGroupButton)
	S:HandleButton(LFDQueueFrameCancelButton)

	S:HandleButton(LFDQueueFramePartyBackfillBackfillButton)
	S:HandleButton(LFDQueueFramePartyBackfillNoBackfillButton)

	S:HandleButton(LFDQueueFrameNoLFDWhileLFRLeaveQueueButton)

	LFDQueueFrameRandomScrollFrameScrollBar:Point("TOPLEFT", LFDQueueFrameRandomScrollFrame, "TOPRIGHT", 5, -22)
	LFDQueueFrameRandomScrollFrameScrollBar:Point("BOTTOMLEFT", LFDQueueFrameRandomScrollFrame, "BOTTOMRIGHT", 5, 19)

	LFDQueueFrameSpecificListScrollFrameScrollBar:Point("TOPLEFT", LFDQueueFrameSpecificListScrollFrame, "TOPRIGHT", 5, -17)
	LFDQueueFrameSpecificListScrollFrameScrollBar:Point("BOTTOMLEFT", LFDQueueFrameSpecificListScrollFrame, "BOTTOMRIGHT", 5, 17)

	LFDQueueFrameFindGroupButton:Point("BOTTOMLEFT", 19, 12)
	LFDQueueFrameCancelButton:Point("BOTTOMRIGHT", -11, 12)

	LFDQueueFrameTypeDropDown:Point("TOPLEFT", 152, -119)

	LFDQueueFrameSpecificListButton1:Point("TOPLEFT", 25, -154)
	LFDQueueFrameRandomScrollFrame:Point("BOTTOMRIGHT", -34, 41)

	LFDQueueFrameCooldownFrame:Size(325, 259)
	LFDQueueFrameCooldownFrame:Point("BOTTOMRIGHT", LFDQueueFrame, "BOTTOMRIGHT", -11, 37)

	LFDQueueFrameCooldownFrame:HookScript("OnShow", function(self)
		self:SetFrameLevel(self:GetParent():GetFrameLevel() + 5)
	end)

	local function skinLFDRandomDungeonLoot(frame)
		if frame.isSkinned then return end

		local icon = _G[frame:GetName().."IconTexture"]
		local nameFrame = _G[frame:GetName().."NameFrame"]
		local count = _G[frame:GetName().."Count"]

		frame:StripTextures()
		frame:CreateBackdrop("Transparent")
		frame.backdrop:SetOutside(icon)

		icon:SetTexCoord(unpack(E.TexCoords))
		icon:SetDrawLayer("BORDER")
		icon:SetParent(frame.backdrop)

		nameFrame:SetSize(118, 39)

		count:SetParent(frame.backdrop)

		frame.isSkinned = true
	end

	local function getLFGDungeonRewardLinkFix(dungeonID, rewardIndex)
		local _, link = GetLFGDungeonRewardLink(dungeonID, rewardIndex)

		if not link then
			E.ScanTooltip:SetOwner(UIParent, "ANCHOR_NONE")
			E.ScanTooltip:SetLFGDungeonReward(dungeonID, rewardIndex)
			_, link = E.ScanTooltip:GetItem()
			E.ScanTooltip:Hide()
		end

		return link
	end

	hooksecurefunc("LFDQueueFrameRandom_UpdateFrame", function()
		local dungeonID = LFDQueueFrame.type
		if not dungeonID then return end

		local _, _, _, _, _, numRewards = GetLFGDungeonRewards(dungeonID)
		for i = 1, numRewards do
			local frame = _G["LFDQueueFrameRandomScrollFrameChildFrameItem"..i]
			local name = _G["LFDQueueFrameRandomScrollFrameChildFrameItem"..i.."Name"]

			skinLFDRandomDungeonLoot(frame)

			local link = getLFGDungeonRewardLinkFix(dungeonID, i)
			if link then
				local _, _, quality = GetItemInfo(link)
				if quality then
					local r, g, b = GetItemQualityColor(quality)
					frame.backdrop:SetBackdropBorderColor(r, g, b)
					name:SetTextColor(r, g, b)
				end
			else
				frame.backdrop:SetBackdropBorderColor(unpack(E.media.bordercolor))
				name:SetTextColor(1, 1, 1)
			end
		end
	end)

	-- LFDDungeonReadyStatus
	LFDDungeonReadyStatus:SetTemplate("Transparent")
	S:HandleCloseButton(LFDDungeonReadyStatusCloseButton, nil, "-")

	LFDSearchStatus:SetTemplate("Transparent")

	-- LFDRoleCheckPopup
	LFDRoleCheckPopup:SetTemplate("Transparent")

	S:HandleCheckBox(LFDRoleCheckPopupRoleButtonTank.checkButton)
	S:HandleCheckBox(LFDRoleCheckPopupRoleButtonHealer.checkButton)
	S:HandleCheckBox(LFDRoleCheckPopupRoleButtonDPS.checkButton)

	S:HandleButton(LFDRoleCheckPopupAcceptButton)
	S:HandleButton(LFDRoleCheckPopupDeclineButton)

	-- LFDDungeonReadyDialog
	LFDDungeonReadyDialog:SetTemplate("Transparent")

	LFDDungeonReadyDialog.label:Size(280, 0)
	LFDDungeonReadyDialog.label:Point("TOP", 0, -10)

	LFDDungeonReadyDialog:CreateBackdrop("Default")
	LFDDungeonReadyDialog.backdrop:Point("TOPLEFT", 10, -35)
	LFDDungeonReadyDialog.backdrop:Point("BOTTOMRIGHT", -10, 40)

	LFDDungeonReadyDialog.backdrop:SetFrameLevel(LFDDungeonReadyDialog:GetFrameLevel())
	LFDDungeonReadyDialog.background:SetInside(LFDDungeonReadyDialog.backdrop)

	LFDDungeonReadyDialogFiligree:SetTexture("")
	LFDDungeonReadyDialogBottomArt:SetTexture("")

	S:HandleCloseButton(LFDDungeonReadyDialogCloseButton, nil, "-")

	LFDDungeonReadyDialogEnterDungeonButton:Point("BOTTOMRIGHT", LFDDungeonReadyDialog, "BOTTOM", -7, 10)
	S:HandleButton(LFDDungeonReadyDialogEnterDungeonButton)
	LFDDungeonReadyDialogLeaveQueueButton:Point("BOTTOMLEFT", LFDDungeonReadyDialog, "BOTTOM", 7, 10)
	S:HandleButton(LFDDungeonReadyDialogLeaveQueueButton)

--[[
	LFDDungeonReadyDialogRoleIcon:Size(57)
	LFDDungeonReadyDialogRoleIcon:Point("BOTTOM", 1, 54)
	LFDDungeonReadyDialogRoleIcon:SetTemplate("Default")
	LFDDungeonReadyDialogRoleIconTexture:SetInside()

	function GetTexCoordsForRole(role)
		if role == "GUIDE" then
			return 0.0625, 0.1953125, 0.05859375, 0.19140625
		elseif role == "TANK" then
			return 0.0625, 0.1953125, 0.3203125, 0.453125
		elseif role == "HEALER" ) then
			return 0.32421875, 0.45703125, 0.0546875, 0.1875
		elseif role == "DAMAGER" then
			return 0.32421875, 0.453125, 0.31640625, 0.4453125
		end
	end
	GameTooltip:SetLFGDungeonReward(287, 1)
--]]

	local function getRewardTexture(button)
		if not button then return end
		if button.texture then return button.texture end

		local name = button.GetName and button:GetName()
		if name then
			local tex = _G[name.."Texture"] or _G[name.."IconTexture"] or _G[name.."Icon"]
			if tex then return tex end
		end

		local tex = button.Texture or button.icon or button.Icon
		if tex then return tex end

		if button.GetRegions then
			local regions = { button:GetRegions() }
			for i = 1, #regions do
				local region = regions[i]
				if region and region.IsObjectType and region:IsObjectType("Texture") and region:GetDrawLayer() == "ARTWORK" then
					return region
				end
			end
		end
	end

	local function skinLFDDungeonReadyDialogReward(button)
		if not button or button.isSkinned then return end

		button:Size(28)
		button:SetTemplate("Default")

		local texture = getRewardTexture(button)
		if texture then
			texture:SetInside()
			texture:SetTexCoord(unpack(E.TexCoords))
		end

		button:DisableDrawLayer("OVERLAY")

		button.isSkinned = true
	end

	hooksecurefunc("LFDDungeonReadyDialogReward_SetMisc", function(button)
		if not button then return end
		skinLFDDungeonReadyDialogReward(button)

		local texture = getRewardTexture(button)
		if texture then
			SetPortraitToTexture(texture, "")
			texture:SetTexture("Interface\\Icons\\inv_misc_coin_02")
		end
	end)

	hooksecurefunc("LFDDungeonReadyDialogReward_SetReward", function(button, dungeonID, rewardIndex)
		if not button then return end
		skinLFDDungeonReadyDialogReward(button)

		local link = getLFGDungeonRewardLinkFix(dungeonID, rewardIndex)
		if link then
			local _, _, quality = GetItemInfo(link)
			button:SetBackdropBorderColor(GetItemQualityColor(quality))
		else
			button:SetBackdropBorderColor(unpack(E.media.bordercolor))
		end

		local texture = getRewardTexture(button)
		if texture then
			local texturePath = texture:GetTexture()
			if texturePath then
				SetPortraitToTexture(texture, "")
				texture:SetTexture(texturePath)
			end
		end
	end)
end)