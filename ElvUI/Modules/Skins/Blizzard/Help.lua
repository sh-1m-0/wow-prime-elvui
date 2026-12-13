local E, L, V, P, G = unpack(select(2, ...))
local S = E:GetModule("Skins")

local _G = _G
local select = select
local math = math
local type = type
local format = string.format
local pairs, ipairs = pairs, ipairs
local tinsert = tinsert or table.insert
local GetTime = GetTime

local TELEGRAM_LINK = "https://t.me/+dCYlEBtl03g1NTUy"
local SUPPORT_GUILD = "Wet Lips"

-- Список и приоритет агентов поддержки (сверху вниз — приоритет для кнопки шепота)
local SUPPORT_AGENTS = {
	"Motherofgod",
	"Слёзки",
	"Nyasha",
}

local AGENT_LOOKUP = {}
for i = 1, #SUPPORT_AGENTS do
	AGENT_LOOKUP[SUPPORT_AGENTS[i]] = true
end

-- Пути к TGA текстурам в папке ElvUI\Media\Textures\
local ICON_WHISPER = "|TInterface\\AddOns\\ElvUI\\Media\\Textures\\whisper:16:16:0:0|t"
local ICON_TELEGRAM = "|TInterface\\AddOns\\ElvUI\\Media\\Textures\\telegram:16:16:0:0|t"

-- Дизайн заголовка и кнопки
local SUPPORT_TITLE = "|cffffffffПоддержка|r |cff1784d1E|r|cfffffffflvUI|r"

local SupportFrame, TgEditBox, WhoWatchFrame
local AgentButtons = {}
local onlineAgents = {}
local isCheckingWho = false
local usingLibWho = false
local suppressedFriendsEvent = false
local friendsHooked = false
local lastWhoQuery = 0
local whoTimeout = 0

local function GetClassRGB(classFile)
	if not classFile or classFile == "" then
		return 1, 1, 1
	end
	local color = (E.ClassColor and E:ClassColor(classFile))
		or (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[classFile])
		or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile])
	if color then
		return color.r, color.g, color.b
	end
	return 1, 1, 1
end

local function RestoreWhoUI()
	SetWhoToUI(0)
	if suppressedFriendsEvent then
		if FriendsFrame then
			FriendsFrame:RegisterEvent("WHO_LIST_UPDATE")
		end
		suppressedFriendsEvent = false
	end
end

local function OpenWhisperToAgent(agentName, classFile)
	if not agentName then return end

	if SupportFrame then SupportFrame:Hide() end
	if KnowledgeBaseFrame and KnowledgeBaseFrame:IsShown() then
		HideUIPanel(KnowledgeBaseFrame)
	end
	if HelpFrame and HelpFrame:IsShown() then
		HideUIPanel(HelpFrame)
	end

	local r, g, b = GetClassRGB(classFile)
	local hex = format("|cff%02x%02x%02x", r * 255, g * 255, b * 255)

	ChatFrame_OpenChat("/w " .. agentName .. " ", DEFAULT_CHAT_FRAME)
	DEFAULT_CHAT_FRAME:AddMessage("|cffffffff[" .. SUPPORT_TITLE .. "]:|r Открыт шепот персонажу " .. hex .. agentName .. "|r.", 1, 1, 1)
end

local function UpdateAgentsUI()
	if not SupportFrame then return end

	for i = 1, #AgentButtons do
		AgentButtons[i]:Hide()
	end

	if isCheckingWho then
		SupportFrame.AgentsStatus:SetText("Агенты поддержки ElvUI: проверка...")
		SupportFrame.AgentsStatus:SetTextColor(0.8, 0.8, 0.8)
		return
	end

	local activeCount = 0
	local totalWidth = 0
	local gap = 14

	for i = 1, #SUPPORT_AGENTS do
		local agentName = SUPPORT_AGENTS[i]
		local classFile = onlineAgents[agentName]
		if classFile ~= nil then
			activeCount = activeCount + 1
			local btn = AgentButtons[activeCount]
			if btn then
				local r, g, b = GetClassRGB(classFile)
				btn.agentName = agentName
				btn.classFile = classFile
				btn.r, btn.g, btn.b = r, g, b

				btn.Text:SetText(agentName)
				btn.Text:SetTextColor(r, g, b)
				if btn.Underline then
					btn.Underline:SetTexture(r, g, b, 0.9)
				end

				local textW = btn.Text:GetStringWidth() or 60
				btn:Size(textW + 4, 18)
				btn:Show()

				totalWidth = totalWidth + (textW + 4)
			end
		end
	end

	if activeCount == 0 then
		SupportFrame.AgentsStatus:SetText("Агенты поддержки ElvUI: нет в сети")
		SupportFrame.AgentsStatus:SetTextColor(0.65, 0.65, 0.65)
		return
	end

	SupportFrame.AgentsStatus:SetText("Агенты поддержки ElvUI в онлайне:")
	SupportFrame.AgentsStatus:SetTextColor(1, 1, 1)

	totalWidth = totalWidth + gap * (activeCount - 1)
	local prevBtn
	for i = 1, activeCount do
		local btn = AgentButtons[i]
		btn:ClearAllPoints()
		if i == 1 then
			btn:Point("TOPLEFT", SupportFrame, "TOP", -totalWidth / 2, -58)
		else
			btn:Point("LEFT", prevBtn, "RIGHT", gap, 0)
		end
		prevBtn = btn
	end
end

local function OnLibWhoResult(_, result)
	if WhoWatchFrame then
		WhoWatchFrame:Hide()
	end
	isCheckingWho = false

	for k in pairs(onlineAgents) do
		onlineAgents[k] = nil
	end

	if type(result) == "table" then
		for i = 1, #result do
			local entry = result[i]
			if entry and entry.Name and AGENT_LOOKUP[entry.Name] then
				onlineAgents[entry.Name] = entry.NoLocaleClass or ""
			end
		end
	end

	if SupportFrame and SupportFrame:IsShown() then
		UpdateAgentsUI()
	end
end

local function RefreshSupportAgents()
	if not SupportFrame or isCheckingWho then return end

	local now = GetTime()
	if lastWhoQuery > 0 and (now - lastWhoQuery) < 5 then
		UpdateAgentsUI()
		return
	end

	for k in pairs(onlineAgents) do
		onlineAgents[k] = nil
	end

	isCheckingWho = true
	whoTimeout = 0
	lastWhoQuery = now
	UpdateAgentsUI()

	local LibWho = _G.LibStub and _G.LibStub("LibWho-2.0", true)
	if LibWho and LibWho.Who and LibWho.WHOLIB_QUEUE_QUIET then
		usingLibWho = true
		if WhoWatchFrame then
			WhoWatchFrame:Show()
		end
		LibWho:Who('g-"' .. SUPPORT_GUILD .. '"', {
			queue = LibWho.WHOLIB_QUEUE_QUIET,
			callback = OnLibWhoResult,
		})
		return
	end

	usingLibWho = false
	if FriendsFrame and not FriendsFrame:IsShown() then
		FriendsFrame:UnregisterEvent("WHO_LIST_UPDATE")
		suppressedFriendsEvent = true
	end

	if WhoWatchFrame then
		WhoWatchFrame:Show()
	end

	SetWhoToUI(1)
	SendWho('g-"' .. SUPPORT_GUILD .. '"')
end

-- Инициализация окна выбора варианта связи
local function CreateSupportUI()
	if SupportFrame or not E.mult then return end

	local hexColor = (E.media and E.media.hexvaluecolor) or "|cff1784d1"

	-- Главное окно поддержки
	SupportFrame = CreateFrame("Frame", "ElvUI_SupportFrame", E.UIParent)
	SupportFrame:Size(400, 235)
	SupportFrame:Point("CENTER", E.UIParent, "CENTER", 0, 0)
	SupportFrame:SetTemplate("Transparent")
	SupportFrame:SetFrameStrata("DIALOG")
	SupportFrame:EnableMouse(true)
	SupportFrame:SetClampedToScreen(true)
	SupportFrame:Hide()

	-- Заголовок
	SupportFrame.Title = SupportFrame:CreateFontString(nil, "OVERLAY")
	SupportFrame.Title:FontTemplate(nil, 16, "OUTLINE")
	SupportFrame.Title:Point("TOP", 0, -14)
	SupportFrame.Title:SetText(SUPPORT_TITLE)

	-- Статус агентов поддержки
	SupportFrame.AgentsStatus = SupportFrame:CreateFontString(nil, "OVERLAY")
	SupportFrame.AgentsStatus:FontTemplate(nil, 12)
	SupportFrame.AgentsStatus:Point("TOP", 0, -40)
	SupportFrame.AgentsStatus:SetText("Агенты поддержки ElvUI: нет в сети")
	SupportFrame.AgentsStatus:SetTextColor(0.65, 0.65, 0.65)

	-- Пул кликабельных ников агентов
	for i = 1, #SUPPORT_AGENTS do
		local btn = CreateFrame("Button", nil, SupportFrame)
		btn:RegisterForClicks("LeftButtonUp")
		btn:Hide()

		btn.Text = btn:CreateFontString(nil, "OVERLAY")
		btn.Text:FontTemplate(nil, 12, "OUTLINE")
		btn.Text:Point("CENTER")

		btn.Underline = btn:CreateTexture(nil, "OVERLAY")
		btn.Underline:Height(1)
		btn.Underline:Point("BOTTOMLEFT", btn.Text, "BOTTOMLEFT", 0, -1)
		btn.Underline:Point("BOTTOMRIGHT", btn.Text, "BOTTOMRIGHT", 0, -1)
		btn.Underline:Hide()

		btn:SetScript("OnEnter", function(self)
			if self.Underline then self.Underline:Show() end
			if GameTooltip then
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(self.agentName or "", self.r or 1, self.g or 1, self.b or 1)
				GameTooltip:AddLine("Нажмите, чтобы написать в ЛС", 1, 1, 1)
				GameTooltip:Show()
			end
		end)

		btn:SetScript("OnLeave", function(self)
			if self.Underline then self.Underline:Hide() end
			if GameTooltip then GameTooltip:Hide() end
		end)

		btn:SetScript("OnClick", function(self)
			OpenWhisperToAgent(self.agentName, self.classFile)
		end)

		AgentButtons[i] = btn
	end

	-- Описание
	SupportFrame.Desc = SupportFrame:CreateFontString(nil, "OVERLAY")
	SupportFrame.Desc:FontTemplate(nil, 12)
	SupportFrame.Desc:Width(370)
	SupportFrame.Desc:SetJustifyH("CENTER")
	SupportFrame.Desc:Point("TOP", 0, -86)
	SupportFrame.Desc:SetText("Нашли ошибку или нужна помощь с настройкой ElvUI?\nВыберите удобный способ связи с поддержкой:")
	SupportFrame.Desc:SetTextColor(1, 1, 1)

	-- Крестик закрытия
	if S and S.HandleCloseButton then
		local closeBtn = CreateFrame("Button", nil, SupportFrame, "UIPanelCloseButton")
		S:HandleCloseButton(closeBtn, SupportFrame)
	end

	-- Поле ввода ссылки Telegram
	TgEditBox = CreateFrame("EditBox", "ElvUI_SupportTgEditBox", SupportFrame)
	TgEditBox:Size(360, 22)
	TgEditBox:Point("TOP", 0, -148)
	TgEditBox:SetFontObject("ChatFontNormal")
	if S and S.HandleEditBox then
		S:HandleEditBox(TgEditBox)
	end
	TgEditBox:Hide()

	TgEditBox.Hint = SupportFrame:CreateFontString(nil, "OVERLAY")
	TgEditBox.Hint:FontTemplate(nil, 11)
	TgEditBox.Hint:Point("BOTTOM", TgEditBox, "TOP", 0, 4)
	TgEditBox.Hint:SetText("Скопируйте ссылку нажатием " .. hexColor .. "Ctrl + C|r:")
	TgEditBox.Hint:Hide()

	-- Кнопка 1: Шепот в игре
	local WhisperBtn = CreateFrame("Button", "ElvUI_SupportWhisperBtn", SupportFrame, "UIPanelButtonTemplate")
	WhisperBtn:Size(172, 26)
	WhisperBtn:Point("BOTTOMLEFT", 20, 18)
	if S and S.HandleButton then
		S:HandleButton(WhisperBtn)
	end

	WhisperBtn:SetText(ICON_WHISPER .. "  В игре (Шепот)")
	local whisperFS = WhisperBtn:GetFontString() or WhisperBtn.Text
	if whisperFS then
		whisperFS:SetFont(E.media.normFont, 12, "OUTLINE")
		whisperFS:SetTextColor(1, 1, 1)
	end

	WhisperBtn:SetScript("OnClick", function()
		local targetName
		for i = 1, #SUPPORT_AGENTS do
			local agentName = SUPPORT_AGENTS[i]
			if onlineAgents[agentName] ~= nil then
				targetName = agentName
				break
			end
		end

		if targetName then
			OpenWhisperToAgent(targetName, onlineAgents[targetName])
		elseif isCheckingWho then
			DEFAULT_CHAT_FRAME:AddMessage("|cffffffff[" .. SUPPORT_TITLE .. "]:|r Идет проверка онлайна агентов поддержки, повторите попытку через секунду.", 1, 1, 1)
		else
			DEFAULT_CHAT_FRAME:AddMessage("|cffffffff[" .. SUPPORT_TITLE .. "]:|r Сейчас нет агентов поддержки в сети. Пожалуйста, воспользуйтесь связью через |cff00aaffTelegram|r.", 1, 1, 1)
		end
	end)

	-- Кнопка 2: Telegram
	local TgBtn = CreateFrame("Button", "ElvUI_SupportTgBtn", SupportFrame, "UIPanelButtonTemplate")
	TgBtn:Size(172, 26)
	TgBtn:Point("BOTTOMRIGHT", -20, 18)
	if S and S.HandleButton then
		S:HandleButton(TgBtn)
	end

	TgBtn:SetText(ICON_TELEGRAM .. "  Telegram")
	local tgFS = TgBtn:GetFontString() or TgBtn.Text
	if tgFS then
		tgFS:SetFont(E.media.normFont, 12, "OUTLINE")
		tgFS:SetTextColor(1, 1, 1)
	end

	TgBtn:SetScript("OnClick", function()
		TgEditBox:SetText(TELEGRAM_LINK)
		TgEditBox:Show()
		if TgEditBox.Hint then TgEditBox.Hint:Show() end
		TgEditBox:SetFocus()
		TgEditBox:HighlightText()
	end)

	TgEditBox:SetScript("OnEscapePressed", function(self)
		self:Hide()
		if self.Hint then self.Hint:Hide() end
	end)

	if FriendsFrame and not friendsHooked then
		friendsHooked = true
		FriendsFrame:HookScript("OnShow", function()
			if suppressedFriendsEvent then
				FriendsFrame:RegisterEvent("WHO_LIST_UPDATE")
				suppressedFriendsEvent = false
			end
		end)
	end

	-- Независимый от видимости SupportFrame наблюдатель ответа /who (используется без LibWho-2.0 и для таймаута)
	if not WhoWatchFrame then
		WhoWatchFrame = CreateFrame("Frame")
		WhoWatchFrame:Hide()
		WhoWatchFrame:RegisterEvent("WHO_LIST_UPDATE")

		WhoWatchFrame:SetScript("OnEvent", function(self, event)
			if event == "WHO_LIST_UPDATE" and isCheckingWho and not usingLibWho then
				self:Hide()
				isCheckingWho = false
				RestoreWhoUI()

				local numResults = GetNumWhoResults()
				for i = 1, numResults do
					local name, _, _, _, _, _, classFileName = GetWhoInfo(i)
					if name and AGENT_LOOKUP[name] then
						onlineAgents[name] = classFileName or ""
					end
				end

				if SupportFrame and SupportFrame:IsShown() then
					UpdateAgentsUI()
				end
			end
		end)

		WhoWatchFrame:SetScript("OnUpdate", function(self, elapsed)
			if not isCheckingWho then
				self:Hide()
				return
			end
			whoTimeout = whoTimeout + elapsed
			if whoTimeout >= 10 then
				self:Hide()
				isCheckingWho = false
				if not usingLibWho then
					RestoreWhoUI()
				end
				if SupportFrame and SupportFrame:IsShown() then
					UpdateAgentsUI()
				end
			end
		end)
	end

	SupportFrame:SetScript("OnShow", function()
		RefreshSupportAgents()
	end)

	SupportFrame:SetScript("OnHide", function()
		if GameTooltip then
			local owner = GameTooltip:GetOwner()
			if owner and owner:GetParent() == SupportFrame then
				GameTooltip:Hide()
			end
		end
	end)
end

S:AddCallback("Skin_Help", function()
	if not E.private.skins.blizzard.enable or not E.private.skins.blizzard.help then return end

	if HelpFrame then
		HelpFrame:StripTextures()
		HelpFrame:CreateBackdrop("Transparent")
		if HelpFrame.backdrop then
			HelpFrame.backdrop:Point("TOPLEFT", 6, 0)
			HelpFrame.backdrop:Point("BOTTOMRIGHT", -45, 14)
		end

		S:SetBackdropHitRect(HelpFrame)

		if HelpFrameCloseButton and HelpFrame.backdrop then
			S:HandleCloseButton(HelpFrameCloseButton, HelpFrame.backdrop)
		end
	end

	local helpFrameButtons = {
		"GMTalkOpenTicket",
		"GMTalkCancel",
		"ReportIssueOpenTicket",
		"ReportIssueCancel",
		"LagLoot",
		"LagAuctionHouse",
		"LagMail",
		"LagChat",
		"LagMovement",
		"LagSpell",
		"LagCancel",
		"StuckStuck",
		"StuckOpenTicket",
		"StuckCancel",
		"OpenTicketCancel",
		"OpenTicketSubmit",
		"ViewResponseCancel",
		"ViewResponseMoreHelp",
		"ViewResponseIssueResolved",
		"WelcomeGMTalk",
		"WelcomeReportIssue",
		"WelcomeStuck",
		"WelcomeCancel"
	}

	for i = 1, #helpFrameButtons do
		local btn = _G["HelpFrame"..helpFrameButtons[i]]
		if btn then
			S:HandleButton(btn)
		end
	end

	if KnowledgeBaseFrameDivider then KnowledgeBaseFrameDivider:StripTextures() end
	if KnowledgeBaseFrameDivider2 then KnowledgeBaseFrameDivider2:StripTextures() end
	if HelpFrameOpenTicketDivider then HelpFrameOpenTicketDivider:StripTextures() end
	if HelpFrameViewResponseDivider then HelpFrameViewResponseDivider:StripTextures() end

	local scrollBars = {
		"HelpFrameOpenTicketScrollFrameScrollBar",
		"HelpFrameViewResponseIssueScrollFrameScrollBar",
		"HelpFrameViewResponseMessageScrollFrameScrollBar",
	}

	for _, scrollBar in ipairs(scrollBars) do
		local sb = _G[scrollBar]
		if sb then
			S:HandleScrollBar(sb)
			if _G[scrollBar.."Top"] then _G[scrollBar.."Top"]:Hide() end
			if _G[scrollBar.."Middle"] then _G[scrollBar.."Middle"]:Hide() end
			if _G[scrollBar.."Bottom"] then _G[scrollBar.."Bottom"]:Hide() end
		end
	end

	if HelpFrameViewResponseIssueScrollFrame then
		HelpFrameViewResponseIssueScrollFrame:CreateBackdrop("Transparent")
		if HelpFrameViewResponseIssueScrollFrame.backdrop then
			HelpFrameViewResponseIssueScrollFrame.backdrop:Point("TOPLEFT", -2, 2)
			HelpFrameViewResponseIssueScrollFrame.backdrop:Point("BOTTOMRIGHT", 2, -2)
		end
	end

	if HelpFrameViewResponseMessageScrollFrame then
		HelpFrameViewResponseMessageScrollFrame:CreateBackdrop("Transparent")
		if HelpFrameViewResponseMessageScrollFrame.backdrop then
			HelpFrameViewResponseMessageScrollFrame.backdrop:Point("TOPLEFT", -2, 2)
			HelpFrameViewResponseMessageScrollFrame.backdrop:Point("BOTTOMRIGHT", 2, -2)
		end
	end

	-- Создаем и стилизуем кнопку "Поддержка ElvUI"
	local supportBtn = _G.KnowledgeBaseFrameElvUISupport
	if not supportBtn and KnowledgeBaseFrame then
		supportBtn = CreateFrame("Button", "KnowledgeBaseFrameElvUISupport", KnowledgeBaseFrame, "UIPanelButtonTemplate")
		supportBtn:SetText(SUPPORT_TITLE)
		supportBtn:SetScript("OnClick", function()
			CreateSupportUI()
			if TgEditBox then
				TgEditBox:Hide()
				if TgEditBox.Hint then TgEditBox.Hint:Hide() end
			end
			if SupportFrame then
				SupportFrame:Show()
			end
		end)
	end

	if supportBtn then
		S:HandleButton(supportBtn)
	end

	local function ApplyLayoutGrid()
		local btnWidth = 135
		local btnHeight = 21

		-- Находим кастомного "Информатора", если он есть
		local informatorBtn = _G["KnowledgeBaseFrameInformator"] or _G["KnowledgeBaseFrameInformant"] or _G["HelpFrameInformator"] or _G["InformatorButton"]
		if not informatorBtn and KnowledgeBaseFrame then
			local numChildren = KnowledgeBaseFrame:GetNumChildren()
			for i = 1, numChildren do
				local child = select(i, KnowledgeBaseFrame:GetChildren())
				if child and child.IsObjectType and child:IsObjectType("Button") then
					local txt = child.GetText and child:GetText()
					if txt and (txt:find("Информатор") or txt:find("Informator")) then
						informatorBtn = child
						break
					end
				end
			end
		end

		local sBtn = _G.KnowledgeBaseFrameElvUISupport
		local parentFrame = KnowledgeBaseFrame or HelpFrame

		-- Основные 6 кнопок действий
		local mainButtons = {}
		if KnowledgeBaseFrameGMTalk then tinsert(mainButtons, KnowledgeBaseFrameGMTalk) end
		if informatorBtn then tinsert(mainButtons, informatorBtn) end
		if KnowledgeBaseFrameLag then tinsert(mainButtons, KnowledgeBaseFrameLag) end
		if KnowledgeBaseFrameReportIssue then tinsert(mainButtons, KnowledgeBaseFrameReportIssue) end
		if KnowledgeBaseFrameStuck then tinsert(mainButtons, KnowledgeBaseFrameStuck) end
		if sBtn then tinsert(mainButtons, sBtn) end

		-- Координаты X для 3-х колонок одинакового размера (135px)
		local colX = {14, 155, 296}

		for i, btn in ipairs(mainButtons) do
			local col = ((i - 1) % 3) + 1
			local row = math.floor((i - 1) / 3) -- 0 для 1-го ряда (Y=47), 1 для 2-го ряда (Y=20)
			local y = (row == 0) and 47 or 20

			btn:Size(btnWidth, btnHeight)
			btn:ClearAllPoints()
			btn:Point("BOTTOMLEFT", parentFrame, "BOTTOMLEFT", colX[col], y)

			if S and S.HandleButton then
				S:HandleButton(btn)
			end
		end

		-- Кнопка "Отмена" четко в правом нижнем углу
		if KnowledgeBaseFrameCancel then
			KnowledgeBaseFrameCancel:Size(95, btnHeight)
			KnowledgeBaseFrameCancel:ClearAllPoints()
			KnowledgeBaseFrameCancel:Point("BOTTOMRIGHT", parentFrame, "BOTTOMRIGHT", -53, 20)

			if S and S.HandleButton then
				S:HandleButton(KnowledgeBaseFrameCancel)
			end
		end
	end

	if KnowledgeBaseFrame then
		KnowledgeBaseFrame:StripTextures()

		KnowledgeBaseFrame:HookScript("OnShow", function()
			if HelpFrame then
				local region = select(11, HelpFrame:GetRegions())
				if region and region.Hide then region:Hide() end
			end
			ApplyLayoutGrid()
		end)

		KnowledgeBaseFrame:SetScript("OnHide", function()
			if HelpFrame then
				local region = select(11, HelpFrame:GetRegions())
				if region and region.Show then region:Show() end
			end
		end)
	end

	if GMChatOpenLog then
		S:HandleButton(GMChatOpenLog)
		GMChatOpenLog:Point("TOPLEFT", 23, -22)
	end

	if KnowledgeBaseFrameTopIssuesButton then
		S:HandleButton(KnowledgeBaseFrameTopIssuesButton)
		KnowledgeBaseFrameTopIssuesButton:Point("TOPRIGHT", -62, -118)
		KnowledgeBaseFrameTopIssuesButton.Enable = E.noop
		KnowledgeBaseFrameTopIssuesButton:Disable()
	end

	if KnowledgeBaseFrameEditBox then S:HandleEditBox(KnowledgeBaseFrameEditBox) end
	if KnowledgeBaseFrameCategoryDropDown then S:HandleDropDownBox(KnowledgeBaseFrameCategoryDropDown) end
	if KnowledgeBaseFrameSubCategoryDropDown then S:HandleDropDownBox(KnowledgeBaseFrameSubCategoryDropDown) end
	if KnowledgeBaseFrameSearchButton then S:HandleButton(KnowledgeBaseFrameSearchButton) end

	if KnowledgeBaseArticleListFrameNextButton then S:HandleNextPrevButton(KnowledgeBaseArticleListFrameNextButton) end
	if KnowledgeBaseArticleListFramePreviousButton then S:HandleNextPrevButton(KnowledgeBaseArticleListFramePreviousButton) end

	if KnowledgeBaseArticleScrollFrameScrollBar then S:HandleScrollBar(KnowledgeBaseArticleScrollFrameScrollBar) end
	if KnowledgeBaseArticleScrollChildFrameBackButton then S:HandleButton(KnowledgeBaseArticleScrollChildFrameBackButton) end

	if KnowledgeBaseFrameReportIssue then S:HandleButton(KnowledgeBaseFrameReportIssue) end
	if KnowledgeBaseFrameGMTalk then S:HandleButton(KnowledgeBaseFrameGMTalk) end
	if KnowledgeBaseFrameStuck then S:HandleButton(KnowledgeBaseFrameStuck) end
	if KnowledgeBaseFrameLag then S:HandleButton(KnowledgeBaseFrameLag) end
	if KnowledgeBaseFrameCancel then S:HandleButton(KnowledgeBaseFrameCancel) end
	if KnowledgeBaseFrameAbandonTicket then S:HandleButton(KnowledgeBaseFrameAbandonTicket) end
	if KnowledgeBaseFrameEditTicket then S:HandleButton(KnowledgeBaseFrameEditTicket) end

	local informatorBtn = _G["KnowledgeBaseFrameInformator"] or _G["KnowledgeBaseFrameInformant"] or _G["HelpFrameInformator"] or _G["InformatorButton"]
	if informatorBtn then
		local fontString = informatorBtn.GetFontString and informatorBtn:GetFontString()
		local r, g, b, a
		if fontString and fontString.GetTextColor then
			r, g, b, a = fontString:GetTextColor()
		end

		S:HandleButton(informatorBtn)

		if fontString and r and g and b then
			fontString:SetTextColor(r, g, b, a)
			informatorBtn:HookScript("OnEnter", function()
				if fontString then fontString:SetTextColor(r, g, b, a) end
			end)
			informatorBtn:HookScript("OnLeave", function()
				if fontString then fontString:SetTextColor(r, g, b, a) end
			end)
		end
	end

	if KnowledgeBaseFrameEditBox then
		KnowledgeBaseFrameEditBox:Height(18)
		if KnowledgeBaseFrameDivider then
			KnowledgeBaseFrameEditBox:Point("TOPLEFT", KnowledgeBaseFrameDivider, "BOTTOMLEFT", 12, 10)
		end
	end

	if KnowledgeBaseCategoryDropDown and KnowledgeBaseFrameEditBox then
		KnowledgeBaseCategoryDropDown:Point("LEFT", KnowledgeBaseFrameEditBox, "RIGHT", -14, -3)
	end

	if KnowledgeBaseSubCategoryDropDown and KnowledgeBaseCategoryDropDown then
		KnowledgeBaseSubCategoryDropDown:Point("LEFT", KnowledgeBaseCategoryDropDown, "RIGHT", -23, 0)
	end

	if KnowledgeBaseFrameSearchButton and KnowledgeBaseSubCategoryDropDown then
		KnowledgeBaseFrameSearchButton:Height(20)
		KnowledgeBaseFrameSearchButton:Point("LEFT", KnowledgeBaseSubCategoryDropDown, "RIGHT", -2, 3)
	end

	if KnowledgeBaseFrameAbandonTicket then
		KnowledgeBaseFrameAbandonTicket:Point("BOTTOMLEFT", 14, 22)
		if KnowledgeBaseFrameEditTicket then
			KnowledgeBaseFrameEditTicket:Point("BOTTOM", KnowledgeBaseFrameAbandonTicket, "TOP", 0, 3)
		end
	end

	-- Применяем сетку при загрузке
	ApplyLayoutGrid()

	if HelpFrameGMTalkCancel then HelpFrameGMTalkCancel:Point("BOTTOMRIGHT", -53, 22) end
	if HelpFrameLagCancel then HelpFrameLagCancel:Point("BOTTOMRIGHT", -53, 22) end
	if HelpFrameReportIssueCancel then HelpFrameReportIssueCancel:Point("BOTTOMRIGHT", -53, 22) end
	if HelpFrameStuckCancel then HelpFrameStuckCancel:Point("BOTTOMRIGHT", -53, 22) end

	if HelpFrameOpenTicketCancel then
		HelpFrameOpenTicketCancel:Height(21)
		HelpFrameOpenTicketCancel:Point("BOTTOMRIGHT", -53, 22)
		if HelpFrameOpenTicketSubmit then
			HelpFrameOpenTicketSubmit:Point("RIGHT", HelpFrameOpenTicketCancel, "LEFT", -3, 0)
		end
	end

	if HelpFrameViewResponseMoreHelp then
		HelpFrameViewResponseMoreHelp:Point("BOTTOMLEFT", 14, 22)
		if HelpFrameViewResponseIssueResolved then
			HelpFrameViewResponseIssueResolved:Point("LEFT", HelpFrameViewResponseMoreHelp, "RIGHT", 3, 0)
		end
	end

	if HelpFrameViewResponseCancel then
		HelpFrameViewResponseCancel:Height(21)
		HelpFrameViewResponseCancel:Point("BOTTOMRIGHT", -53, 22)
	end
end)