local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local unpack, select, type = unpack, select, type
--WoW API / Variables
local CloseDropDownMenus = CloseDropDownMenus
local CreateFrame = CreateFrame
local GetItemInfo = GetItemInfo
local GetItemQualityColor = GetItemQualityColor
local GetLocale = GetLocale
local GetTradeSkillInvSlotFilter = GetTradeSkillInvSlotFilter
local GetTradeSkillInvSlots = GetTradeSkillInvSlots
local GetTradeSkillItemLink = GetTradeSkillItemLink
local GetTradeSkillNumReagents = GetTradeSkillNumReagents
local GetTradeSkillReagentInfo = GetTradeSkillReagentInfo
local GetTradeSkillReagentItemLink = GetTradeSkillReagentItemLink
local GetTradeSkillSubClassFilter = GetTradeSkillSubClassFilter
local GetTradeSkillSubClasses = GetTradeSkillSubClasses
local hooksecurefunc = hooksecurefunc
local IsAddOnLoaded = IsAddOnLoaded
local SetTradeSkillInvSlotFilter = SetTradeSkillInvSlotFilter
local SetTradeSkillSubClassFilter = SetTradeSkillSubClassFilter
local ToggleDropDownMenu = ToggleDropDownMenu
local TradeSkillOnlyShowMakeable = TradeSkillOnlyShowMakeable
local UIDropDownMenu_AddButton = UIDropDownMenu_AddButton
local UIDropDownMenu_CreateInfo = UIDropDownMenu_CreateInfo
local UIDropDownMenu_Initialize = UIDropDownMenu_Initialize
local UpdateUIPanelPositions = UpdateUIPanelPositions

local WIDE_SKILLS_DISPLAYED = 24
local COMPACT_SKILLS_DISPLAYED = 12
local WIDE_FRAME_WIDTH = 713
local COMPACT_FRAME_WIDTH = 384
local WIDE_BACKDROP_WIDTH = 670
local COMPACT_BACKDROP_WIDTH = 341

local isTradeSkillLoaded = false
local isCompactMode = false
local forcedCompactByAuction = false
local auctionWatcherInitialized = false
local auctionHookedFrames = {}
local auctionShowHooked = false

local ApplyTradeSkillLayout

local function IsAuctionOpen()
	local primeAH = _G.PrimeAuctionHouseFrame
	if primeAH and primeAH.IsShown and primeAH:IsShown() then
		return true
	end
	local blizzAH = _G.AuctionFrame
	if blizzAH and blizzAH.IsShown and blizzAH:IsShown() then
		return true
	end
	return false
end

local function GetSavedCompactMode()
	if E.private and E.private.skins and E.private.skins.blizzard then
		return E.private.skins.blizzard.tradeskillCompact == true
	end
	return false
end

local function SetSavedCompactMode(val)
	if E.private and E.private.skins and E.private.skins.blizzard then
		E.private.skins.blizzard.tradeskillCompact = val and true or false
	end
end

local function OnAuctionOpened()
	if not isTradeSkillLoaded or not ApplyTradeSkillLayout then return end
	if not isCompactMode then
		forcedCompactByAuction = true
		ApplyTradeSkillLayout(true, true)
	end
end

local function OnAuctionClosed()
	if not isTradeSkillLoaded or not ApplyTradeSkillLayout then return end
	if forcedCompactByAuction then
		forcedCompactByAuction = false
		local saved = GetSavedCompactMode()
		if isCompactMode ~= saved then
			ApplyTradeSkillLayout(saved, true)
		end
	end
end

local function HookAuctionFrameScripts(frame)
	if not frame or auctionHookedFrames[frame] then return end
	auctionHookedFrames[frame] = true
	frame:HookScript("OnShow", OnAuctionOpened)
	frame:HookScript("OnHide", function()
		if not IsAuctionOpen() then
			OnAuctionClosed()
		end
	end)
end

local function HookAuctionFrameShowFunc()
	if auctionShowHooked or type(_G.AuctionFrame_Show) ~= "function" then return end
	auctionShowHooked = true
	local origShow = _G.AuctionFrame_Show
	_G.AuctionFrame_Show = function(...)
		OnAuctionOpened()
		return origShow(...)
	end
end

local function InitAuctionWatcher()
	if auctionWatcherInitialized then return end
	auctionWatcherInitialized = true

	HookAuctionFrameScripts(_G.PrimeAuctionHouseFrame)
	HookAuctionFrameScripts(_G.AuctionFrame)
	HookAuctionFrameShowFunc()

	local watcher = CreateFrame("Frame")
	watcher:RegisterEvent("AUCTION_HOUSE_SHOW")
	watcher:RegisterEvent("AUCTION_HOUSE_CLOSED")
	watcher:RegisterEvent("ADDON_LOADED")
	watcher:RegisterEvent("PLAYER_LOGIN")
	watcher:SetScript("OnEvent", function(_, event, addon)
		if event == "AUCTION_HOUSE_SHOW" then
			HookAuctionFrameScripts(_G.PrimeAuctionHouseFrame)
			HookAuctionFrameScripts(_G.AuctionFrame)
			HookAuctionFrameShowFunc()
			OnAuctionOpened()
		elseif event == "AUCTION_HOUSE_CLOSED" then
			OnAuctionClosed()
		elseif event == "ADDON_LOADED" and (addon == "Blizzard_AuctionUI" or addon == "PrimeAuctionHouse") then
			HookAuctionFrameScripts(_G.PrimeAuctionHouseFrame)
			HookAuctionFrameScripts(_G.AuctionFrame)
			HookAuctionFrameShowFunc()
		elseif event == "PLAYER_LOGIN" then
			HookAuctionFrameScripts(_G.PrimeAuctionHouseFrame)
			HookAuctionFrameScripts(_G.AuctionFrame)
			HookAuctionFrameShowFunc()
		end
	end)
end

local function LoadTradeSkill()
	if isTradeSkillLoaded then return end
	isTradeSkillLoaded = true

	local ru = GetLocale() == "ruRU"
	local SKILLS_DISPLAYED = WIDE_SKILLS_DISPLAYED
	TRADE_SKILLS_DISPLAYED = SKILLS_DISPLAYED

	for i = 9, SKILLS_DISPLAYED do
		if not _G["TradeSkillSkill"..i] then
			CreateFrame("Button", "TradeSkillSkill"..i, TradeSkillFrame, "TradeSkillSkillButtonTemplate"):SetPoint("TOPLEFT", _G["TradeSkillSkill"..i - 1], "BOTTOMLEFT")
		end
	end

	TradeSkillFrame:StripTextures(true)
	TradeSkillFrame:Width(WIDE_FRAME_WIDTH)

	TradeSkillFrame:CreateBackdrop("Transparent")
	TradeSkillFrame.backdrop:Point("TOPLEFT", 11, -12)
	TradeSkillFrame.backdrop:Point("BOTTOMRIGHT", -32, 32)

	S:SetUIPanelWindowInfo(TradeSkillFrame, "width", WIDE_BACKDROP_WIDTH)
	S:SetBackdropHitRect(TradeSkillFrame)

	S:HandleCloseButton(TradeSkillFrameCloseButton, TradeSkillFrame.backdrop)

	-- Compact / Expanded toggle button next to Close button (matching Sirus ElvUI)
	local toggleBtn = CreateFrame("Button", "TradeSkillFrameCompactToggleButton", TradeSkillFrame)
	toggleBtn:Size(32, 32)
	toggleBtn:SetHitRectInsets(7, 6, 7, 6)
	toggleBtn:Point("RIGHT", TradeSkillFrameCloseButton, "LEFT", 8, 0)
	toggleBtn:SetFrameLevel(TradeSkillFrameCloseButton:GetFrameLevel())

	local toggleArrow = toggleBtn:CreateTexture(nil, "OVERLAY")
	toggleArrow:Size(24, 24)
	toggleArrow:Point("CENTER", toggleBtn, "CENTER", 0, 1)
	toggleArrow:SetTexture(E.Media.Textures.ArrowUp)
	toggleArrow:SetVertexColor(1, 1, 1)
	toggleBtn.arrow = toggleArrow
	TradeSkillFrame.compactToggleButton = toggleBtn

	toggleBtn:SetScript("OnEnter", function(self)
		self.arrow:SetVertexColor(unpack(E.media.rgbvaluecolor))
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if isCompactMode then
			GameTooltip:SetText(ru and "Расширенный режим" or "Expanded Mode", 1, 1, 1)
		else
			GameTooltip:SetText(ru and "Компактный режим" or "Compact Mode", 1, 1, 1)
		end
		GameTooltip:Show()
	end)
	toggleBtn:SetScript("OnLeave", function(self)
		self.arrow:SetVertexColor(1, 1, 1)
		GameTooltip:Hide()
	end)
	toggleBtn:SetScript("OnClick", function(self)
		local nextCompact = not isCompactMode
		forcedCompactByAuction = false
		if not IsAuctionOpen() then
			SetSavedCompactMode(nextCompact)
		end
		ApplyTradeSkillLayout(nextCompact, false)
		if GameTooltip:IsOwned(self) then
			self:GetScript("OnEnter")(self)
		end
	end)

	-- Top divider below rank bar (matching Sirus layout)
	local headerDivider = TradeSkillFrame:CreateTexture(nil, "ARTWORK")
	headerDivider:SetTexture(E.media.blankTex)
	headerDivider:SetVertexColor(0.28, 0.28, 0.28, 0.90)
	headerDivider:Height(1)
	headerDivider:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 1, -46)
	headerDivider:Point("TOPRIGHT", TradeSkillFrame.backdrop, "TOPRIGHT", -1, -46)

	-- Compact mode divider between recipe list and detail panel
	local compactDivider = TradeSkillFrame:CreateTexture(nil, "ARTWORK")
	compactDivider:SetTexture(E.media.blankTex)
	compactDivider:SetVertexColor(0.28, 0.28, 0.28, 0.90)
	compactDivider:Height(1)
	compactDivider:Hide()

	-- Rank bar
	TradeSkillRankFrame:StripTextures()
	TradeSkillRankFrame:CreateBackdrop()
	TradeSkillRankFrame:SetStatusBarTexture(E.media.normTex)
	TradeSkillRankFrame:SetStatusBarColor(0.22, 0.39, 0.84)
	TradeSkillRankFrame.SetStatusBarColor = E.noop
	E:RegisterStatusBar(TradeSkillRankFrame)
	E:SetSmoothing(TradeSkillRankFrame, 1)

	TradeSkillRankFrameSkillRank:ClearAllPoints()
	TradeSkillRankFrameSkillRank:Point("CENTER", TradeSkillRankFrame, "CENTER", 0, 0)

	-- TradeSkillLinkButton styled with standard link icon to the right of rank bar
	if TradeSkillLinkButton then
		TradeSkillLinkButton:StripTextures()
		TradeSkillLinkButton:SetTemplate("Default")
		TradeSkillLinkButton:StyleButton(nil, true)
		TradeSkillLinkButton:Size(18, 18)
		TradeSkillLinkButton:ClearAllPoints()
		TradeSkillLinkButton:Point("TOPRIGHT", TradeSkillFrame.backdrop, "TOPRIGHT", -8, -23)

		local linkIcon = TradeSkillLinkButton:CreateTexture(nil, "ARTWORK")
		linkIcon:SetTexture("Interface\\TradeSkillFrame\\UI-TradeSkill-LinkButton")
		linkIcon:SetTexCoord(0.08, 0.92, 0.04, 0.46)
		linkIcon:SetInside(TradeSkillLinkButton, 1, 1)
		TradeSkillLinkButton.chatIcon = linkIcon
	end

	-- Hide legacy filter controls; replaced by unified "Фильтр" dropdown button
	TradeSkillFrameAvailableFilterCheckButton:Hide()
	TradeSkillFrameAvailableFilterCheckButton.Show = E.noop
	TradeSkillInvSlotDropDown:Hide()
	TradeSkillInvSlotDropDown.Show = E.noop
	TradeSkillSubClassDropDown:Hide()
	TradeSkillSubClassDropDown.Show = E.noop

	-- Unified Filter button & dropdown menu (matching Sirus)
	local filterMenu = CreateFrame("Frame", "ElvUI_TradeSkillFilterDropDown", TradeSkillFrame, "UIDropDownMenuTemplate")
	local filterBtn = CreateFrame("Button", "ElvUI_TradeSkillFilterButton", TradeSkillFrame, "UIPanelButtonTemplate")
	filterBtn:SetText(ru and "Фильтр" or "Filter")
	S:HandleButton(filterBtn)
	TradeSkillFrame.filterButton = filterBtn

	local function InitFilterMenu(_, level, menuList)
		local info = UIDropDownMenu_CreateInfo()

		if level == 1 then
			-- Have Materials
			info.text = _G.CRAFT_IS_MAKEABLE or (ru and "Есть материалы" or "Have Materials")
			info.checked = TradeSkillFrameAvailableFilterCheckButton:GetChecked() and true or false
			info.keepShownOnClick = true
			info.func = function()
				local newState = not TradeSkillFrameAvailableFilterCheckButton:GetChecked()
				TradeSkillFrameAvailableFilterCheckButton:SetChecked(newState)
				TradeSkillOnlyShowMakeable(newState)
			end
			UIDropDownMenu_AddButton(info, level)

			-- SubClasses submenu
			local subClasses = { GetTradeSkillSubClasses() }
			if #subClasses > 0 then
				info = UIDropDownMenu_CreateInfo()
				info.text = _G.ALL_SUBCLASSES or (ru and "Подклассы" or "Subclasses")
				info.hasArrow = true
				info.notCheckable = true
				info.menuList = "SUBCLASSES"
				UIDropDownMenu_AddButton(info, level)
			end

			-- Inventory Slots submenu
			local invSlots = { GetTradeSkillInvSlots() }
			if #invSlots > 0 then
				info = UIDropDownMenu_CreateInfo()
				info.text = _G.ALL_INVENTORY_SLOTS or (ru and "Ячейки" or "Slots")
				info.hasArrow = true
				info.notCheckable = true
				info.menuList = "INVSLOTS"
				UIDropDownMenu_AddButton(info, level)
			end

			-- Reset filters
			info = UIDropDownMenu_CreateInfo()
			info.text = ru and "Сбросить фильтры" or "Reset Filters"
			info.notCheckable = true
			info.func = function()
				TradeSkillFrameAvailableFilterCheckButton:SetChecked(false)
				TradeSkillOnlyShowMakeable(false)
				SetTradeSkillSubClassFilter(0, 1, 1)
				SetTradeSkillInvSlotFilter(0, 1, 1)
				CloseDropDownMenus()
			end
			UIDropDownMenu_AddButton(info, level)

		elseif level == 2 and menuList == "SUBCLASSES" then
			local allSelected = GetTradeSkillSubClassFilter(0) and true or false
			info.text = _G.ALL_SUBCLASSES or (ru and "Все подклассы" or "All Subclasses")
			info.checked = allSelected
			info.func = function()
				SetTradeSkillSubClassFilter(0, 1, 1)
				CloseDropDownMenus()
			end
			UIDropDownMenu_AddButton(info, level)

			local subClasses = { GetTradeSkillSubClasses() }
			for i = 1, #subClasses do
				info = UIDropDownMenu_CreateInfo()
				info.text = subClasses[i]
				info.checked = (not allSelected) and (GetTradeSkillSubClassFilter(i) and true or false)
				info.func = function()
					SetTradeSkillSubClassFilter(i, 1, 1)
					CloseDropDownMenus()
				end
				UIDropDownMenu_AddButton(info, level)
			end

		elseif level == 2 and menuList == "INVSLOTS" then
			local allSelected = GetTradeSkillInvSlotFilter(0) and true or false
			info.text = _G.ALL_INVENTORY_SLOTS or (ru and "Все ячейки" or "All Slots")
			info.checked = allSelected
			info.func = function()
				SetTradeSkillInvSlotFilter(0, 1, 1)
				CloseDropDownMenus()
			end
			UIDropDownMenu_AddButton(info, level)

			local invSlots = { GetTradeSkillInvSlots() }
			for i = 1, #invSlots do
				info = UIDropDownMenu_CreateInfo()
				info.text = invSlots[i]
				info.checked = (not allSelected) and (GetTradeSkillInvSlotFilter(i) and true or false)
				info.func = function()
					SetTradeSkillInvSlotFilter(i, 1, 1)
					CloseDropDownMenus()
				end
				UIDropDownMenu_AddButton(info, level)
			end
		end
	end

	UIDropDownMenu_Initialize(filterMenu, InitFilterMenu, "MENU")
	filterBtn:SetScript("OnClick", function(self)
		ToggleDropDownMenu(1, nil, filterMenu, self, 0, 0)
	end)

	S:HandleEditBox(TradeSkillFrameEditBox)

	TradeSkillExpandButtonFrame:StripTextures()

	S:HandleCollapseExpandButton(TradeSkillCollapseAllButton, "+")
	for i = 1, SKILLS_DISPLAYED do
		local skillButton = _G["TradeSkillSkill"..i]
		local skillButtonHighlight = _G["TradeSkillSkill"..i.."Highlight"]

		S:HandleCollapseExpandButton(skillButton, "+", nil, nil, 1)

		skillButtonHighlight:SetTexture("")
		skillButtonHighlight.SetTexture = E.noop
	end

	TradeSkillListScrollFrame:StripTextures()
	S:HandleScrollBar(TradeSkillListScrollFrameScrollBar)

	TradeSkillDetailScrollFrame:StripTextures()
	TradeSkillDetailScrollFrame.scrollBarHideable = nil
	TradeSkillDetailScrollChildFrame:StripTextures()
	S:HandleScrollBar(TradeSkillDetailScrollFrameScrollBar)

	TradeSkillSkillIcon:StyleButton(nil, true)
	TradeSkillSkillIcon:SetTemplate("Default")

	TradeSkillRequirementLabel:SetTextColor(1, 0.80, 0.10)

	for i = 1, MAX_TRADE_SKILL_REAGENTS do
		local reagent = _G["TradeSkillReagent"..i]
		local icon = _G["TradeSkillReagent"..i.."IconTexture"]
		local count = _G["TradeSkillReagent"..i.."Count"]
		local name = _G["TradeSkillReagent"..i.."Name"]
		local nameFrame = _G["TradeSkillReagent"..i.."NameFrame"]

		reagent:SetTemplate("Default")
		reagent:StyleButton(nil, true)
		reagent:Size(143, 40)

		icon.backdrop = CreateFrame("Frame", nil, reagent)
		icon.backdrop:SetTemplate()
		icon.backdrop:Point("TOPLEFT", icon, -1, 1)
		icon.backdrop:Point("BOTTOMRIGHT", icon, 1, -1)

		icon:SetTexCoord(unpack(E.TexCoords))
		icon:SetDrawLayer("OVERLAY")
		icon:Size(E.PixelMode and 38 or 32)
		icon:Point("TOPLEFT", E.PixelMode and 1 or 4, -(E.PixelMode and 1 or 4))
		icon:SetParent(icon.backdrop)

		count:SetParent(icon.backdrop)
		count:SetDrawLayer("OVERLAY")

		name:Point("LEFT", nameFrame, "LEFT", 20, 0)

		nameFrame:Kill()
	end

	TradeSkillHighlight:SetTexture(E.Media.Textures.Highlight)
	TradeSkillHighlight:SetAlpha(0.35)

	S:HandleNextPrevButton(TradeSkillDecrementButton)
	S:HandleEditBox(TradeSkillInputBox)
	S:HandleNextPrevButton(TradeSkillIncrementButton)

	S:HandleButton(TradeSkillCancelButton)
	S:HandleButton(TradeSkillCreateButton)
	S:HandleButton(TradeSkillCreateAllButton)

	TradeSkillListScrollFrame.Hide = E.noop
	TradeSkillListScrollFrame:Show()

	TradeSkillListScrollFrameScrollBar:Point("TOPLEFT", TradeSkillListScrollFrame, "TOPRIGHT", 3, -19)
	TradeSkillListScrollFrameScrollBar:Point("BOTTOMLEFT", TradeSkillListScrollFrame, "BOTTOMRIGHT", 3, 19)

	TradeSkillDetailScrollFrameScrollBar:Point("TOPLEFT", TradeSkillDetailScrollFrame, "TOPRIGHT", 3, -19)
	TradeSkillDetailScrollFrameScrollBar:Point("BOTTOMLEFT", TradeSkillDetailScrollFrame, "BOTTOMRIGHT", 3, 19)

	TradeSkillSkillIcon:Size(47)
	TradeSkillSkillIcon:Point("TOPLEFT", 10, -9)

	TradeSkillSkillName:Point("TOPLEFT", 65, -9)
	TradeSkillDescription:Point("TOPLEFT", 8, -64)

	TradeSkillReagent1:Point("TOPLEFT", TradeSkillReagentLabel, "BOTTOMLEFT", 1, -3)
	TradeSkillReagent2:Point("LEFT", TradeSkillReagent1, "RIGHT", 3, 0)
	TradeSkillReagent3:Point("TOPLEFT", TradeSkillReagent1, "BOTTOMLEFT", 0, -3)
	TradeSkillReagent4:Point("LEFT", TradeSkillReagent3, "RIGHT", 3, 0)
	TradeSkillReagent5:Point("TOPLEFT", TradeSkillReagent3, "BOTTOMLEFT", 0, -3)
	TradeSkillReagent6:Point("LEFT", TradeSkillReagent5, "RIGHT", 3, 0)
	TradeSkillReagent7:Point("TOPLEFT", TradeSkillReagent5, "BOTTOMLEFT", 0, -3)
	TradeSkillReagent8:Point("LEFT", TradeSkillReagent7, "RIGHT", 3, 0)

	local function AnchorStandardBottomButtons()
		TradeSkillCancelButton:ClearAllPoints()
		TradeSkillCancelButton:Size(80, 22)
		TradeSkillCancelButton:Point("BOTTOMRIGHT", TradeSkillFrame.backdrop, "BOTTOMRIGHT", -8, 8)

		TradeSkillCreateButton:ClearAllPoints()
		TradeSkillCreateButton:Size(80, 22)
		TradeSkillCreateButton:Point("RIGHT", TradeSkillCancelButton, "LEFT", -4, 0)

		TradeSkillIncrementButton:ClearAllPoints()
		TradeSkillIncrementButton:Point("RIGHT", TradeSkillCreateButton, "LEFT", -4, 0)

		TradeSkillInputBox:ClearAllPoints()
		TradeSkillInputBox:Size(30, 16)
		TradeSkillInputBox:Point("RIGHT", TradeSkillIncrementButton, "LEFT", -4, 0)

		TradeSkillDecrementButton:ClearAllPoints()
		TradeSkillDecrementButton:Point("RIGHT", TradeSkillInputBox, "LEFT", -4, 0)

		TradeSkillCreateAllButton:ClearAllPoints()
		TradeSkillCreateAllButton:Size(78, 22)
		TradeSkillCreateAllButton:Point("RIGHT", TradeSkillDecrementButton, "LEFT", -4, 0)
	end

	AnchorStandardBottomButtons()

	-- Helper to reposition custom WoW Prime profession controls (e.g. Disperse Essences:
	-- sound checkbox + "Выбрать несколько" / "Распылить" / "Выход" buttons/bar) cleanly in both modes
	local knownChildren = {
		[TradeSkillFrame.backdrop] = true,
		[TradeSkillFrameCloseButton] = true,
		[toggleBtn] = true,
		[TradeSkillRankFrame] = true,
		[TradeSkillLinkButton or false] = true,
		[TradeSkillFrameAvailableFilterCheckButton] = true,
		[TradeSkillInvSlotDropDown] = true,
		[TradeSkillSubClassDropDown] = true,
		[TradeSkillFrameEditBox] = true,
		[TradeSkillExpandButtonFrame] = true,
		[TradeSkillCollapseAllButton] = true,
		[TradeSkillListScrollFrame] = true,
		[TradeSkillDetailScrollFrame] = true,
		[TradeSkillCancelButton] = true,
		[TradeSkillCreateButton] = true,
		[TradeSkillCreateAllButton] = true,
		[TradeSkillDecrementButton] = true,
		[TradeSkillIncrementButton] = true,
		[TradeSkillInputBox] = true,
		[filterBtn] = true,
		[filterMenu] = true,
	}
	for i = 1, WIDE_SKILLS_DISPLAYED do
		local sb = _G["TradeSkillSkill"..i]
		if sb then knownChildren[sb] = true end
	end

	local knownRegions = {
		[headerDivider] = true,
		[compactDivider] = true,
		[TradeSkillHighlight or false] = true,
		[TradeSkillFrameTitleText or false] = true,
	}

	local function HasVisibleFontOrButton(frame)
		for j = 1, frame:GetNumChildren() do
			local sub = select(j, frame:GetChildren())
			if sub and sub:IsShown() then
				local st = sub.GetObjectType and sub:GetObjectType()
				if st == "Button" or st == "CheckButton" or st == "EditBox" then
					return true
				end
			end
		end
		for r = 1, frame:GetNumRegions() do
			local reg = select(r, frame:GetRegions())
			if reg and reg:IsShown() and reg.GetObjectType and reg:GetObjectType() == "FontString" then
				local t = reg.GetText and reg:GetText()
				if type(t) == "string" and t ~= "" then
					return true
				end
			end
		end
		return false
	end

	local function HideDecorativeOverlay(frame)
		if frame.SetBackdrop then
			frame:SetBackdrop(nil)
		end
		for r = 1, frame:GetNumRegions() do
			local reg = select(r, frame:GetRegions())
			if reg and reg.GetObjectType and reg:GetObjectType() == "Texture" then
				reg:SetAlpha(0)
				reg:Hide()
				reg.Show = E.noop
			end
		end
		frame:SetAlpha(0)
		frame:Hide()
		frame.Show = E.noop
	end

	local function StripStrayBars(frame, depth)
		if not frame or depth > 4 then return end

		local objType = frame.GetObjectType and frame:GetObjectType()
		if depth > 0 and not knownChildren[frame] and objType ~= "Button" and objType ~= "CheckButton" and objType ~= "EditBox" then
			local fw = frame.GetWidth and frame:GetWidth() or 0
			local fh = frame.GetHeight and frame:GetHeight() or 0
			local isBarSize = (fw > 120 and fh > 8 and fh < 80)
			local isFullOverlay = (fw > 300 and fh > 300 and not frame:GetName())
			if isBarSize and not frame:GetName() and not HasVisibleFontOrButton(frame) then
				HideDecorativeOverlay(frame)
				return
			elseif isBarSize or isFullOverlay then
				if frame.SetBackdrop then
					frame:SetBackdrop(nil)
				end
				for r = 1, frame:GetNumRegions() do
					local reg = select(r, frame:GetRegions())
					if reg and reg.GetObjectType and reg:GetObjectType() == "Texture" then
						reg:SetAlpha(0)
						reg:Hide()
						reg.Show = E.noop
					end
				end
			end
		end

		for r = 1, frame:GetNumRegions() do
			local reg = select(r, frame:GetRegions())
			if reg and not knownRegions[reg] and reg.GetObjectType and reg:GetObjectType() == "Texture" then
				local rw = reg.GetWidth and reg:GetWidth() or 0
				local rh = reg.GetHeight and reg:GetHeight() or 0
				if rw > 120 and rh > 8 and rh < 80 then
					reg:SetAlpha(0)
					reg:Hide()
					reg.Show = E.noop
				end
			end
		end

		for i = 1, frame:GetNumChildren() do
			local child = select(i, frame:GetChildren())
			if child and not knownChildren[child] then
				local ct = child.GetObjectType and child:GetObjectType()
				if ct ~= "Button" and ct ~= "CheckButton" and ct ~= "EditBox" then
					StripStrayBars(child, depth + 1)
				end
			end
		end
	end

	local function StripUIParentAnchoredStrayBars()
		local num = UIParent:GetNumChildren()
		for i = 1, num do
			local child = select(i, UIParent:GetChildren())
			if child and child ~= TradeSkillFrame and not child:GetName() and child.IsShown and child:IsShown() then
				local _, relTo = child:GetPoint(1)
				if relTo == TradeSkillFrame or relTo == TradeSkillListScrollFrame or relTo == TradeSkillFrame.backdrop then
					local fw = child.GetWidth and child:GetWidth() or 0
					local fh = child.GetHeight and child:GetHeight() or 0
					if fw > 120 and fh > 8 and fh < 80 and not HasVisibleFontOrButton(child) then
						HideDecorativeOverlay(child)
					end
				end
			end
		end
	end

	local function LayoutCustomProfessionControls()
		-- Always re-anchor standard Create/Cancel buttons in case a custom profession moved them
		AnchorStandardBottomButtons()

		-- Strip any stray stone/background bar textures or backdrops (under TradeSkillFrame, ListScrollFrame, or UIParent)
		StripStrayBars(TradeSkillFrame, 0)
		StripStrayBars(TradeSkillListScrollFrame, 0)
		StripUIParentAnchoredStrayBars()

		local customCheck = nil
		local customButtons = {}
		local customActionBar = nil

		local numChildren = TradeSkillFrame:GetNumChildren()
		for i = 1, numChildren do
			local child = select(i, TradeSkillFrame:GetChildren())
			if child and not knownChildren[child] and child.IsShown and child:IsShown() then
				local objType = child.GetObjectType and child:GetObjectType()
				if objType == "CheckButton" then
					customCheck = child
				elseif objType == "Button" then
					local text = child.GetText and child:GetText()
					if type(text) == "string" and text ~= "" then
						customButtons[#customButtons + 1] = child
					end
				elseif objType == "Frame" then
					local h = child.GetHeight and child:GetHeight() or 0
					if h > 10 and h < 60 then
						local hasInnerBtn = false
						for j = 1, child:GetNumChildren() do
							local sub = select(j, child:GetChildren())
							if sub and sub.GetObjectType and sub:GetObjectType() == "Button" and sub:IsShown() then
								hasInnerBtn = true
								break
							end
						end
						if hasInnerBtn then
							customActionBar = child
						end
					end
				end
			end
		end

		-- Reposition custom checkbox (e.g. "Звуковой сигнал")
		if customCheck then
			customCheck:ClearAllPoints()
			if isCompactMode then
				customCheck:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 8, -73)
				TradeSkillListScrollFrame:ClearAllPoints()
				TradeSkillListScrollFrame:Size(304, 174)
				TradeSkillListScrollFrame:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 8, -96)
			else
				customCheck:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 76, -50)
			end
		elseif isCompactMode then
			TradeSkillListScrollFrame:ClearAllPoints()
			TradeSkillListScrollFrame:Size(304, 194)
			TradeSkillListScrollFrame:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 8, -76)
		end

		-- If custom profession uses a bottom bar container (with Распылить / Выход inside), move it cleanly
		if customActionBar then
			-- Hide raw grey background textures on the bar
			for r = 1, customActionBar:GetNumRegions() do
				local reg = select(r, customActionBar:GetRegions())
				if reg and reg.GetObjectType and reg:GetObjectType() == "Texture" then
					reg:SetAlpha(0)
				end
			end
			customActionBar:ClearAllPoints()
			customActionBar:Point("BOTTOMRIGHT", TradeSkillFrame.backdrop, "BOTTOMRIGHT", -8, 8)
		end

		-- Reposition standalone custom action buttons (e.g. "Выбрать несколько")
		if #customButtons > 0 then
			table.sort(customButtons, function(a, b)
				local ax = a:GetLeft() or 0
				local bx = b:GetLeft() or 0
				return ax < bx
			end)

			-- Anchor to the left of Create/Cancel (if shown) or inside/left of customActionBar
			local anchorRight = nil
			if TradeSkillCreateButton:IsShown() then
				anchorRight = TradeSkillCreateButton
			elseif TradeSkillCancelButton:IsShown() then
				anchorRight = TradeSkillCancelButton
			elseif customActionBar then
				-- Find leftmost visible button inside customActionBar
				local leftmost, leftmostX = nil, nil
				for j = 1, customActionBar:GetNumChildren() do
					local sub = select(j, customActionBar:GetChildren())
					if sub and sub.GetObjectType and sub:GetObjectType() == "Button" and sub:IsShown() then
						local sx = sub:GetLeft() or 0
						if not leftmostX or sx < leftmostX then
							leftmost = sub
							leftmostX = sx
						end
					end
				end
				anchorRight = leftmost
			end

			local prevBtn = anchorRight
			for i = #customButtons, 1, -1 do
				local btn = customButtons[i]
				if not btn.isSkinned then
					S:HandleButton(btn)
				end
				btn:ClearAllPoints()
				btn:Height(22)
				if not prevBtn then
					btn:Point("BOTTOMRIGHT", TradeSkillFrame.backdrop, "BOTTOMRIGHT", -8, 8)
				else
					btn:Point("RIGHT", prevBtn, "LEFT", -4, 0)
				end
				prevBtn = btn
			end
		end
	end

	ApplyTradeSkillLayout = function(compact, skipPanelUpdate)
		isCompactMode = compact and true or false

		if isCompactMode then
			TRADE_SKILLS_DISPLAYED = COMPACT_SKILLS_DISPLAYED
			for i = COMPACT_SKILLS_DISPLAYED + 1, WIDE_SKILLS_DISPLAYED do
				local btn = _G["TradeSkillSkill"..i]
				if btn then btn:Hide() end
			end

			TradeSkillFrame:Width(COMPACT_FRAME_WIDTH)
			S:SetUIPanelWindowInfo(TradeSkillFrame, "width", COMPACT_BACKDROP_WIDTH, nil, skipPanelUpdate)

			toggleArrow:SetRotation(S.ArrowRotation.up)
			toggleArrow:ClearAllPoints()
			toggleArrow:Point("CENTER", toggleBtn, "CENTER", 0, -1)

			TradeSkillFrameTitleText:ClearAllPoints()
			TradeSkillFrameTitleText:Point("TOP", TradeSkillFrame.backdrop, "TOP", -14, -5)

			-- Rank bar across top, leaving space on right for chat link icon
			TradeSkillRankFrame:ClearAllPoints()
			TradeSkillRankFrame:Height(16)
			TradeSkillRankFrame:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 8, -24)
			TradeSkillRankFrame:Point("TOPRIGHT", TradeSkillFrame.backdrop, "TOPRIGHT", -32, -24)

			-- Single filter row: "- Все" | Search | Filter
			TradeSkillExpandButtonFrame:ClearAllPoints()
			TradeSkillExpandButtonFrame:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 2, -52)

			filterBtn:ClearAllPoints()
			filterBtn:Size(70, 20)
			filterBtn:Point("TOPRIGHT", TradeSkillFrame.backdrop, "TOPRIGHT", -8, -51)

			TradeSkillFrameEditBox:ClearAllPoints()
			TradeSkillFrameEditBox:Height(18)
			TradeSkillFrameEditBox:Point("LEFT", TradeSkillFrame.backdrop, "TOPLEFT", 74, -61)
			TradeSkillFrameEditBox:Point("RIGHT", filterBtn, "LEFT", -6, 0)

			-- Upper half: 12 recipes
			TradeSkillListScrollFrame:ClearAllPoints()
			TradeSkillListScrollFrame:Size(304, 194)
			TradeSkillListScrollFrame:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 8, -76)

			TradeSkillSkill1:ClearAllPoints()
			TradeSkillSkill1:Point("TOPLEFT", TradeSkillListScrollFrame, "TOPLEFT", 3, -1)

			compactDivider:ClearAllPoints()
			compactDivider:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 8, -274)
			compactDivider:Point("TOPRIGHT", TradeSkillFrame.backdrop, "TOPRIGHT", -8, -274)
			compactDivider:Show()

			-- Lower half: recipe details + reagents
			TradeSkillDetailScrollFrame:ClearAllPoints()
			TradeSkillDetailScrollFrame:Size(304, 154)
			TradeSkillDetailScrollFrame:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 8, -278)
			TradeSkillDetailScrollChildFrame:Size(302, 154)
		else
			TRADE_SKILLS_DISPLAYED = WIDE_SKILLS_DISPLAYED

			TradeSkillFrame:Width(WIDE_FRAME_WIDTH)
			S:SetUIPanelWindowInfo(TradeSkillFrame, "width", WIDE_BACKDROP_WIDTH, nil, skipPanelUpdate)

			toggleArrow:SetRotation(S.ArrowRotation.down)
			toggleArrow:ClearAllPoints()
			toggleArrow:Point("CENTER", toggleBtn, "CENTER", 0, 1)

			TradeSkillFrameTitleText:ClearAllPoints()
			TradeSkillFrameTitleText:Point("TOP", TradeSkillFrame.backdrop, "TOP", 0, -5)

			-- Rank bar across top, leaving space on right for chat link icon
			TradeSkillRankFrame:ClearAllPoints()
			TradeSkillRankFrame:Height(16)
			TradeSkillRankFrame:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 8, -24)
			TradeSkillRankFrame:Point("TOPRIGHT", TradeSkillFrame.backdrop, "TOPRIGHT", -32, -24)

			-- Left column: "- Все" + 24 recipes full height
			TradeSkillExpandButtonFrame:ClearAllPoints()
			TradeSkillExpandButtonFrame:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 2, -52)

			TradeSkillListScrollFrame:ClearAllPoints()
			TradeSkillListScrollFrame:Size(308, 386)
			TradeSkillListScrollFrame:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 8, -76)

			TradeSkillSkill1:ClearAllPoints()
			TradeSkillSkill1:Point("TOPLEFT", TradeSkillListScrollFrame, "TOPLEFT", 3, -1)

			compactDivider:Hide()

			-- Right column top: Search + Filter button
			filterBtn:ClearAllPoints()
			filterBtn:Size(74, 20)
			filterBtn:Point("TOPRIGHT", TradeSkillFrame.backdrop, "TOPRIGHT", -8, -51)

			TradeSkillFrameEditBox:ClearAllPoints()
			TradeSkillFrameEditBox:Height(18)
			TradeSkillFrameEditBox:Point("LEFT", TradeSkillFrame.backdrop, "TOPLEFT", 342, -61)
			TradeSkillFrameEditBox:Point("RIGHT", filterBtn, "LEFT", -6, 0)

			-- Right column body: recipe details + reagents
			TradeSkillDetailScrollFrame:ClearAllPoints()
			TradeSkillDetailScrollFrame:Size(302, 354)
			TradeSkillDetailScrollFrame:Point("TOPLEFT", TradeSkillFrame.backdrop, "TOPLEFT", 342, -76)
			TradeSkillDetailScrollChildFrame:Size(300, 354)
		end

		LayoutCustomProfessionControls()

		if TradeSkillFrame:IsShown() then
			if _G.TradeSkillFrame_Update then
				_G.TradeSkillFrame_Update()
			end
			if TradeSkillDetailScrollFrame.UpdateScrollChildRect then
				TradeSkillDetailScrollFrame:UpdateScrollChildRect()
			end
			if not skipPanelUpdate and UpdateUIPanelPositions then
				UpdateUIPanelPositions(TradeSkillFrame)
			end
		end
	end

	if _G.TradeSkillFrame_Update then
		hooksecurefunc("TradeSkillFrame_Update", LayoutCustomProfessionControls)
	end

	if IsAuctionOpen() then
		forcedCompactByAuction = true
		ApplyTradeSkillLayout(true, true)
	else
		ApplyTradeSkillLayout(GetSavedCompactMode(), true)
	end

	TradeSkillFrame:HookScript("OnShow", function()
		if IsAuctionOpen() then
			if not isCompactMode then
				forcedCompactByAuction = true
				ApplyTradeSkillLayout(true, false)
			end
		elseif forcedCompactByAuction then
			forcedCompactByAuction = false
			local saved = GetSavedCompactMode()
			if isCompactMode ~= saved then
				ApplyTradeSkillLayout(saved, false)
			end
		end
		LayoutCustomProfessionControls()
		E:Delay(0, LayoutCustomProfessionControls)
	end)

	local tsEventWatcher = CreateFrame("Frame")
	tsEventWatcher:RegisterEvent("TRADE_SKILL_SHOW")
	tsEventWatcher:RegisterEvent("TRADE_SKILL_UPDATE")
	tsEventWatcher:SetScript("OnEvent", function()
		if TradeSkillFrame and TradeSkillFrame:IsShown() then
			LayoutCustomProfessionControls()
			E:Delay(0, LayoutCustomProfessionControls)
		end
	end)

	hooksecurefunc("TradeSkillFrame_SetSelection", function(id)
		LayoutCustomProfessionControls()
		if TradeSkillSkillIcon:GetNormalTexture() then
			TradeSkillSkillIcon:SetAlpha(1)
			TradeSkillSkillIcon:GetNormalTexture():SetTexCoord(unpack(E.TexCoords))
			TradeSkillSkillIcon:GetNormalTexture():SetInside()
		else
			TradeSkillSkillIcon:SetAlpha(0)
		end

		local skillLink = GetTradeSkillItemLink(id)
		local r, g, b

		if skillLink then
			local quality = select(3, GetItemInfo(skillLink))

			if quality then
				r, g, b = GetItemQualityColor(quality)

				TradeSkillSkillIcon:SetBackdropBorderColor(r, g, b)
				TradeSkillSkillName:SetTextColor(r, g, b)
			else
				TradeSkillSkillIcon:SetBackdropBorderColor(unpack(E.media.bordercolor))
				TradeSkillSkillName:SetTextColor(1, 1, 1)
			end
		end

		for i = 1, GetTradeSkillNumReagents(id) do
			local _, _, reagentCount, playerReagentCount = GetTradeSkillReagentInfo(id, i)
			local reagentLink = GetTradeSkillReagentItemLink(id, i)

			if reagentLink then
				local reagent = _G["TradeSkillReagent"..i]
				local icon = _G["TradeSkillReagent"..i.."IconTexture"]
				local quality = select(3, GetItemInfo(reagentLink))

				if quality then
					local name = _G["TradeSkillReagent"..i.."Name"]
					r, g, b = GetItemQualityColor(quality)

					icon.backdrop:SetBackdropBorderColor(r, g, b)
					reagent:SetBackdropBorderColor(r, g, b)

					if playerReagentCount < reagentCount then
						name:SetTextColor(0.5, 0.5, 0.5)
					else
						name:SetTextColor(r, g, b)
					end
				else
					reagent:SetBackdropBorderColor(unpack(E.media.bordercolor))
					icon.backdrop:SetBackdropBorderColor(unpack(E.media.bordercolor))
				end
			end
		end
	end)
end

InitAuctionWatcher()

S:AddCallbackForAddon("Blizzard_TradeSkillUI", "Skin_Blizzard_TradeSkillUI", LoadTradeSkill)

if IsAddOnLoaded("Blizzard_TradeSkillUI") then
	LoadTradeSkill()
end
