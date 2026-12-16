local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local type = type
local unpack = unpack
local abs = math.abs

S:AddCallback("Skin_Misc", function()
	if not E.private.skins.blizzard.enable or not E.private.skins.blizzard.misc then return end

	-- ESC/Menu Buttons
	GameMenuFrame:StripTextures()
	GameMenuFrame:CreateBackdrop("Transparent")

	local bd = GameMenuFrame.backdrop
	if bd then
		bd:ClearAllPoints()
		bd:SetPoint("TOPLEFT", GameMenuFrame, "TOPLEFT", 0, 0)
		bd:SetPoint("BOTTOMRIGHT", GameMenuFrame, "BOTTOMRIGHT", 0, 0)
	end

	if GameMenuFrameHeader then
		GameMenuFrameHeader:Point("TOP", 0, 7)
	end

	local handledButtons = {}
	local desiredMenuHeight = nil

	local function SetGameMenuHeight(height)
		if not height or height <= 0 then return end
		desiredMenuHeight = height
		GameMenuFrame.ElvUI_SettingHeight = true
		GameMenuFrame:SetHeight(height)
		GameMenuFrame.ElvUI_SettingHeight = nil
	end

	-- Блокируем сторонние попытки изменить высоту GameMenuFrame (PrimeMicroMenu, PrimeUI_Core, Blizzard) в том же кадре без визуального скачка
	if not GameMenuFrame.ElvUI_HookedSetHeight then
		GameMenuFrame.ElvUI_HookedSetHeight = true
		hooksecurefunc(GameMenuFrame, "SetHeight", function(self, height)
			if self.ElvUI_SettingHeight or not desiredMenuHeight then return end
			if not height or abs(height - desiredMenuHeight) > 0.01 then
				self.ElvUI_SettingHeight = true
				self:SetHeight(desiredMenuHeight)
				self.ElvUI_SettingHeight = nil
			end
		end)
	end

	local function GetFeedbackButton()
		return _G.GameMenuButtonFeedback or _G.GameMenuButtonFeedbeck
	end

	local function GetBlizzardAddonsButton()
		return _G.GameMenuButtonAddons or _G.GameMenuButtonAddOns
	end

	local function GetPrimeWindowsButton()
		return _G.GameMenuButtonPrimeWindows
	end

	local function GetPrimeUIButton()
		return _G.GameMenuButtonPrimeUI
	end

	local function GetVoiceChatButton()
		local btn = _G.GameMenuButtonPrimeVoice or _G.GameMenuButtonVoiceChat or _G.GameMenuButtonVoiceChatUI or _G.GameMenuButtonVoice or _G.GameMenuButtonVoiceOptions or _G.GameMenuButtonVoiceChatOptions or _G.GameMenuButtonVoiceChatOption or _G.GameMenuFrameVoiceChat
		if btn then return btn end

		if GameMenuFrame then
			local numChildren = select("#", GameMenuFrame:GetChildren())
			for i = 1, numChildren do
				local child = select(i, GameMenuFrame:GetChildren())
				if child and child:IsObjectType("Button") then
					local name = child:GetName()
					local text = child:GetText()
					if (name and (name:find("Voice") or name:find("VoiceChat") or name:find("VoiceOptions"))) or
					   (text and (text:find("Голос") or text:find("Voice") or text:find("голос"))) then
						return child
					end
				end
			end
		end

		return nil
	end

	local function KillBlizzardAddonsButton()
		local button = GetBlizzardAddonsButton()
		if button then
			button:SetScript("OnShow", nil)
			button:SetScript("OnClick", nil)
			button:ClearAllPoints()
			button:SetAlpha(0)
			button:EnableMouse(false)
			button:Hide()
			button.Show = function(self) self:Hide() end
		end
	end

	local function SkinGameMenuButton(button)
		if button then
			if not handledButtons[button] then
				button.isSkinned = nil
				S:HandleButton(button, true)
				if not button.backdrop then
					button:SetTemplate(nil, true)
				end
				handledButtons[button] = true
			end

			if button == GetVoiceChatButton() and not button.ElvUI_HookedSetPoint then
				button.ElvUI_HookedSetPoint = true
				hooksecurefunc(button, "SetPoint", function(self, point, relTo, relPoint, x, y)
					if self.ElvUI_PreventLoop then return end
					if (relTo == _G.GameMenuButtonSoundOptions or relTo == "GameMenuButtonSoundOptions") then
						self.ElvUI_PreventLoop = true
						self:ClearAllPoints()
						self:Point("TOP", _G.GameMenuButtonSoundOptions, "BOTTOM", 0, -1)
						self.ElvUI_PreventLoop = nil
					end
				end)
			elseif button == GetPrimeUIButton() and not button.ElvUI_HookedSetPoint then
				button.ElvUI_HookedSetPoint = true
				hooksecurefunc(button, "SetPoint", function(self, point, relTo, relPoint, x, y)
					if self.ElvUI_PreventLoop then return end
					local primeWindowsButton = GetPrimeWindowsButton()
					local anchorButton = (primeWindowsButton and primeWindowsButton:IsShown() and primeWindowsButton) or _G.GameMenuButtonUIOptions
					local scaledY = E:Scale(-1)
					if anchorButton and (relTo ~= anchorButton or point ~= "TOP" or relPoint ~= "BOTTOM" or not y or abs(y - scaledY) > 0.01) then
						self.ElvUI_PreventLoop = true
						self:ClearAllPoints()
						self:Point("TOP", anchorButton, "BOTTOM", 0, -1)
						self.ElvUI_PreventLoop = nil
					end
				end)
			end
		end
	end

	local function UpdateGameMenuLayout()
		local feedbackButton = GetFeedbackButton()
		if feedbackButton then
			feedbackButton:SetScript("OnShow", nil)
		end

		KillBlizzardAddonsButton()

		local blizzardAddonsButton = GetBlizzardAddonsButton()
		local voiceButton = GetVoiceChatButton()
		local primeWindowsButton = GetPrimeWindowsButton()
		local primeUIButton = GetPrimeUIButton()

		local menuButtons = {}
		local knownButtons = {}

		if blizzardAddonsButton then
			knownButtons[blizzardAddonsButton] = true
		end

		local function AddMenuButton(btn)
			if btn and not knownButtons[btn] then
				knownButtons[btn] = true
				menuButtons[#menuButtons + 1] = btn
			end
		end

		-- Резервируем нижние кнопки, чтобы авто-поиск сторонних кнопок не вставлял их раньше времени
		local bottom1 = _G.ElvUI_MenuButton
		local bottom2 = _G.GameMenuButtonLogout
		local bottom3 = _G.GameMenuButtonQuit
		local bottom4 = _G.GameMenuButtonContinue
		local reservedBottom = {}
		if bottom1 then reservedBottom[bottom1] = true end
		if bottom2 then reservedBottom[bottom2] = true end
		if bottom3 then reservedBottom[bottom3] = true end
		if bottom4 then reservedBottom[bottom4] = true end

		-- Формируем полный список кнопок в точном порядке для WoW Prime (без nil-дыр для Lua 5.1)
		AddMenuButton(_G.GameMenuButtonHelp)
		AddMenuButton(feedbackButton)

		AddMenuButton(_G.GameMenuButtonOptions)
		AddMenuButton(_G.GameMenuButtonSoundOptions)
		AddMenuButton(voiceButton) -- ВСТАВЛЯЕМ ГОЛОСОВОЙ ЧАТ СТРОГО ПОСЛЕ КНОПКИ "ЗВУК"
		AddMenuButton(_G.GameMenuButtonUIOptions)
		AddMenuButton(primeWindowsButton) -- Кнопка "Окна Prime" (PrimeMicroMenu)
		AddMenuButton(primeUIButton) -- Кнопка "PrimeUI" (PrimeUI_Core)
		AddMenuButton(_G.GameMenuButtonKeybindings)
		AddMenuButton(_G.GameMenuButtonMacros)
		AddMenuButton(_G.GameMenuButtonRatings)
		AddMenuButton(_G.ElvUI_AddonListButton)

		-- Автоматически подхватываем любые новые/сторонние кнопки GameMenuFrame, чтобы они не накладывались и имели скин ElvUI
		if GameMenuFrame then
			local numChildren = select("#", GameMenuFrame:GetChildren())
			for i = 1, numChildren do
				local child = select(i, GameMenuFrame:GetChildren())
				if child and not knownButtons[child] and not reservedBottom[child] and child:IsObjectType("Button") and child:IsShown() then
					local width = child:GetWidth()
					if width and width >= 100 then
						AddMenuButton(child)
					end
				end
			end
		end

		AddMenuButton(bottom1)
		AddMenuButton(bottom2)
		AddMenuButton(bottom3)
		AddMenuButton(bottom4)

		local refButton = _G.GameMenuButtonOptions or _G.GameMenuButtonLogout or _G.GameMenuButtonContinue
		local refWidth = refButton and refButton:GetWidth()
		local refHeight = refButton and refButton:GetHeight()

		local lastButton = nil
		local visibleCount = 0
		local totalHeight = 36

		for i = 1, #menuButtons do
			local button = menuButtons[i]

			if button and button:IsShown() then
				SkinGameMenuButton(button)

				if refWidth and refHeight and refWidth > 0 and refHeight > 0 then
					button:SetSize(refWidth, refHeight)
				end

				button:SetParent(GameMenuFrame)
				button.ElvUI_PreventLoop = true
				button:ClearAllPoints() -- Принудительно сбрасываем старые координаты WoW Prime!

				if not lastButton then
					button:Point("TOP", GameMenuFrame, "TOP", 0, -28)
					totalHeight = totalHeight + button:GetHeight()
				else
					local offsetY = -1

					-- Дополнительный разделительный отступ перед группами кнопок
					if feedbackButton and lastButton == feedbackButton and button == _G.GameMenuButtonOptions then
						offsetY = -12
					elseif button == _G.GameMenuButtonLogout then
						offsetY = -12
					end

					button:Point("TOP", lastButton, "BOTTOM", 0, offsetY)
					totalHeight = totalHeight + button:GetHeight() - offsetY
				end
				button.ElvUI_PreventLoop = nil

				lastButton = button
				visibleCount = visibleCount + 1
			end
		end

		-- Автоматически расширяем высотную рамку GameMenuFrame под все кнопки
		if visibleCount > 0 then
			SetGameMenuHeight(totalHeight)
		end
	end

	-- Защита от стандартной функции Blizzard/WoW Prime (GameMenuFrame_Update), которая насильно привязывает "Интерфейс" к "Звук"
	if _G.GameMenuButtonUIOptions and not _G.GameMenuButtonUIOptions.ElvUI_HookedSetPoint then
		_G.GameMenuButtonUIOptions.ElvUI_HookedSetPoint = true
		hooksecurefunc(_G.GameMenuButtonUIOptions, "SetPoint", function(self, point, relTo, relPoint, x, y)
			if self.ElvUI_PreventLoop then return end
			local voiceButton = GetVoiceChatButton()
			if voiceButton and voiceButton:IsShown() and (relTo == _G.GameMenuButtonSoundOptions or relTo == "GameMenuButtonSoundOptions") then
				self.ElvUI_PreventLoop = true
				self:ClearAllPoints()
				self:Point("TOP", voiceButton, "BOTTOM", 0, -1)
				self.ElvUI_PreventLoop = nil
			end
		end)
	end

	-- Защита от стандартной функции Blizzard и PrimeMicroMenu для "Назначение клавиш"
	if _G.GameMenuButtonKeybindings and not _G.GameMenuButtonKeybindings.ElvUI_HookedSetPoint then
		_G.GameMenuButtonKeybindings.ElvUI_HookedSetPoint = true
		hooksecurefunc(_G.GameMenuButtonKeybindings, "SetPoint", function(self, point, relTo, relPoint, x, y)
			if self.ElvUI_PreventLoop then return end
			local primeUIButton = GetPrimeUIButton()
			local primeWindowsButton = GetPrimeWindowsButton()
			local anchorButton = (primeUIButton and primeUIButton:IsShown() and primeUIButton)
				or (primeWindowsButton and primeWindowsButton:IsShown() and primeWindowsButton)
			local scaledY = E:Scale(-1)
			if anchorButton and (relTo ~= anchorButton or point ~= "TOP" or relPoint ~= "BOTTOM" or not y or abs(y - scaledY) > 0.01) then
				self.ElvUI_PreventLoop = true
				self:ClearAllPoints()
				self:Point("TOP", anchorButton, "BOTTOM", 0, -1)
				self.ElvUI_PreventLoop = nil
			end
		end)
	end

	-- Защита от ElvUI_Enhanced / Init.lua, которые на OnShow сдвигают "Выход из мира" поверх кнопки ElvUI или с другим отступом
	if _G.GameMenuButtonLogout and not _G.GameMenuButtonLogout.ElvUI_HookedSetPoint then
		_G.GameMenuButtonLogout.ElvUI_HookedSetPoint = true
		hooksecurefunc(_G.GameMenuButtonLogout, "SetPoint", function(self, point, relTo, relPoint, x, y)
			if self.ElvUI_PreventLoop then return end
			local elvButton = _G.ElvUI_MenuButton
			local scaledY = E:Scale(-12)
			if elvButton and elvButton:IsShown() then
				if relTo ~= elvButton or point ~= "TOP" or relPoint ~= "BOTTOM" or not y or abs(y - scaledY) > 0.01 then
					self.ElvUI_PreventLoop = true
					self:ClearAllPoints()
					self:Point("TOP", elvButton, "BOTTOM", 0, -12)
					self.ElvUI_PreventLoop = nil
				end
			end
		end)
	end

	-- Безопасный OnUpdate-таймер для 3.3.5a
	local layoutTicker = CreateFrame("Frame")
	layoutTicker:Hide()
	layoutTicker.elapsed = 0
	layoutTicker.count = 0

	layoutTicker:SetScript("OnUpdate", function(self, elapsed)
		self.elapsed = self.elapsed + elapsed
		if self.elapsed < 0.03 then return end

		self.elapsed = 0
		self.count = self.count + 1

		UpdateGameMenuLayout()

		if self.count >= 6 then
			self:Hide()
		end
	end)

	local function ScheduleGameMenuLayout()
		UpdateGameMenuLayout()
		layoutTicker.elapsed = 0
		layoutTicker.count = 0
		layoutTicker:Show()
	end

	ScheduleGameMenuLayout()

	GameMenuFrame:HookScript("OnShow", ScheduleGameMenuLayout)

	if type(_G.GameMenuFrame_Update) == "function" then
		hooksecurefunc("GameMenuFrame_Update", ScheduleGameMenuLayout)
	end

	-- Static Popups
	for i = 1, 4 do
		local staticPopup = _G["StaticPopup"..i]
		local itemFrame = _G["StaticPopup"..i.."ItemFrame"]
		local itemFrameBox = _G["StaticPopup"..i.."EditBox"]
		local itemFrameTexture = _G["StaticPopup"..i.."ItemFrameIconTexture"]
		local itemFrameNormal = _G["StaticPopup"..i.."ItemFrameNormalTexture"]
		local itemFrameName = _G["StaticPopup"..i.."ItemFrameNameFrame"]
		local closeButton = _G["StaticPopup"..i.."CloseButton"]
		local wideBox = _G["StaticPopup"..i.."WideEditBox"]

		if staticPopup then
			staticPopup:SetTemplate("Transparent")

			if itemFrameBox then
				S:HandleEditBox(itemFrameBox)
				if itemFrameBox.backdrop then
					itemFrameBox.backdrop:Point("TOPLEFT", -2, -4)
					itemFrameBox.backdrop:Point("BOTTOMRIGHT", 2, 4)
				end

				for j = 1, itemFrameBox:GetNumRegions() do
					local region = select(j, itemFrameBox:GetRegions())
					if region and region:GetObjectType() == "Texture" then
						if region:GetTexture() == "Interface\\ChatFrame\\UI-ChatInputBorder-Left" or region:GetTexture() == "Interface\\ChatFrame\\UI-ChatInputBorder-Right" then
							region:Kill()
						end
					end
				end
			end

			S:HandleEditBox(_G["StaticPopup"..i.."MoneyInputFrameGold"])
			S:HandleEditBox(_G["StaticPopup"..i.."MoneyInputFrameSilver"])
			S:HandleEditBox(_G["StaticPopup"..i.."MoneyInputFrameCopper"])

			if closeButton then
				closeButton:StripTextures()
				S:HandleCloseButton(closeButton, staticPopup)
			end

			if itemFrame then
				if itemFrame:GetNormalTexture() then itemFrame:GetNormalTexture():Kill() end
				itemFrame:SetTemplate()
				itemFrame:StyleButton()
			end

			if itemFrameTexture then itemFrameTexture:SetTexCoord(unpack(E.TexCoords)) itemFrameTexture:SetInside() end
			if itemFrameNormal then itemFrameNormal:SetAlpha(0) end
			if itemFrameName then itemFrameName:Kill() end

			if wideBox then
				local region8 = select(8, wideBox:GetRegions())
				if region8 then region8:Hide() end
				S:HandleEditBox(wideBox)
				wideBox:Height(22)
			end

			for j = 1, 3 do
				local btn = _G["StaticPopup"..i.."Button"..j]
				if btn then S:HandleButton(btn) end
			end
		end
	end

	hooksecurefunc("StaticPopup_Show", function(which, _, _, data)
		local info = StaticPopupDialogs[which]
		if not info then return nil end

		if info.hasItemFrame then
			local itemFrame = _G["StaticPopup1ItemFrame"]
			if itemFrame then
				if data and type(data) == "table" and data.color then
					itemFrame:SetBackdropBorderColor(unpack(data.color))
				else
					itemFrame:SetBackdropBorderColor(1, 1, 1, 1)
				end
			end
		end
	end)

	-- Other Frames
	if TicketStatusFrameButton then TicketStatusFrameButton:SetTemplate("Transparent") end
	if AutoCompleteBox then AutoCompleteBox:SetTemplate("Transparent") end
	if ConsolidatedBuffsTooltip then ConsolidatedBuffsTooltip:SetTemplate("Transparent") end

	-- Basic Script Errors
	if BasicScriptErrors then
		BasicScriptErrors:SetScale(E.global.general.UIScale)
		BasicScriptErrors:SetTemplate("Transparent")
		if BasicScriptErrorsButton then S:HandleButton(BasicScriptErrorsButton) end
	end

	-- BNToast Frame
	if BNToastFrame then
		BNToastFrame:SetTemplate("Transparent")
		if BNToastFrameCloseButton then
			BNToastFrameCloseButton:Size(32)
			S:HandleCloseButton(BNToastFrameCloseButton, BNToastFrame)
		end
	end

	-- Ready Check Frame
	if ReadyCheckFrame then
		ReadyCheckFrame:EnableMouse(true)
		ReadyCheckFrame:SetTemplate("Transparent")

		if ReadyCheckFrameYesButton then
			S:HandleButton(ReadyCheckFrameYesButton)
			ReadyCheckFrameYesButton:SetParent(ReadyCheckFrame)
			ReadyCheckFrameYesButton:ClearAllPoints()
			ReadyCheckFrameYesButton:Point("TOPRIGHT", ReadyCheckFrame, "CENTER", -3, -5)
		end

		if ReadyCheckFrameNoButton then
			S:HandleButton(ReadyCheckFrameNoButton)
			ReadyCheckFrameNoButton:SetParent(ReadyCheckFrame)
			ReadyCheckFrameNoButton:ClearAllPoints()
			ReadyCheckFrameNoButton:Point("TOPLEFT", ReadyCheckFrame, "CENTER", 4, -5)
		end

		if ReadyCheckFrameText then
			ReadyCheckFrameText:SetParent(ReadyCheckFrame)
			ReadyCheckFrameText:Point("TOP", 0, -15)
			ReadyCheckFrameText:SetTextColor(1, 1, 1)
		end
	end

	if ReadyCheckListenerFrame then ReadyCheckListenerFrame:SetAlpha(0) end

	-- Coin PickUp Frame
	if CoinPickupFrame then
		CoinPickupFrame:StripTextures()
		CoinPickupFrame:SetTemplate("Transparent")
		if CoinPickupOkayButton then S:HandleButton(CoinPickupOkayButton) end
		if CoinPickupCancelButton then S:HandleButton(CoinPickupCancelButton) end
	end

	-- Zone Text Frame
	if ZoneTextFrame then
		ZoneTextFrame:ClearAllPoints()
		ZoneTextFrame:Point("TOP", 0, -128)
	end

	-- Stack Split Frame
	if StackSplitFrame then
		StackSplitFrame:SetTemplate("Transparent")
		if StackSplitFrame:GetRegions() then StackSplitFrame:GetRegions():Hide() end
		StackSplitFrame:SetFrameStrata("DIALOG")

		if not StackSplitFrame.bg1 then
			StackSplitFrame.bg1 = CreateFrame("Frame", nil, StackSplitFrame)
			StackSplitFrame.bg1:SetFrameLevel(math.max(0, StackSplitFrame:GetFrameLevel() - 1))
			StackSplitFrame.bg1:SetTemplate("Transparent")
			StackSplitFrame.bg1:Point("TOPLEFT", 10, -15)
			StackSplitFrame.bg1:Point("BOTTOMRIGHT", -10, 55)
		end

		if StackSplitOkayButton then S:HandleButton(StackSplitOkayButton) end
		if StackSplitCancelButton then S:HandleButton(StackSplitCancelButton) end
	end

	-- Opacity Frame
	if OpacityFrame then
		OpacityFrame:StripTextures()
		OpacityFrame:SetTemplate("Transparent")
		if OpacityFrameSlider then S:HandleSliderFrame(OpacityFrameSlider) end
	end

	-- Channel Pullout Frame
	if ChannelPullout then
		ChannelPullout:SetTemplate("Transparent")
		if ChannelPulloutBackground then ChannelPulloutBackground:Kill() end

		if ChannelPulloutTab then
			S:HandleTab(ChannelPulloutTab)
			ChannelPulloutTab:Size(107, 26)
			if ChannelPulloutTabText and ChannelPulloutTabLeft then
				ChannelPulloutTabText:Point("LEFT", ChannelPulloutTabLeft, "RIGHT", 0, 4)
			end
		end

		if ChannelPulloutCloseButton then
			S:HandleCloseButton(ChannelPulloutCloseButton, ChannelPullout)
			ChannelPulloutCloseButton:Size(32)
		end
	end

	-- Dropdown Menu
	local checkBoxSkin = E.private.skins.dropdownCheckBoxSkin
	local menuLevel = 0
	local maxButtons = 0

	local function dropDownButtonShow(self)
		if self.check and self.check.backdrop then
			if self.notCheckable then
				self.check.backdrop:Hide()
			else
				self.check.backdrop:Show()
			end
		end
	end

	local function skinDropdownMenu()
		local updateButtons = maxButtons < UIDROPDOWNMENU_MAXBUTTONS

		if updateButtons or menuLevel < UIDROPDOWNMENU_MAXLEVELS then
			for i = 1, UIDROPDOWNMENU_MAXLEVELS do
				local frame = _G["DropDownList"..i]

				if frame and not frame.isSkinned then
					if _G["DropDownList"..i.."Backdrop"] then _G["DropDownList"..i.."Backdrop"]:SetTemplate("Transparent") end
					if _G["DropDownList"..i.."MenuBackdrop"] then _G["DropDownList"..i.."MenuBackdrop"]:SetTemplate("Transparent") end
					frame.isSkinned = true
				end

				if updateButtons then
					for j = 1, UIDROPDOWNMENU_MAXBUTTONS do
						local button = _G["DropDownList"..i.."Button"..j]

						if button and not button.isSkinned then
							S:HandleButtonHighlight(_G["DropDownList"..i.."Button"..j.."Highlight"])

							if checkBoxSkin then
								local check = _G["DropDownList"..i.."Button"..j.."Check"]
								if check then
									check:Size(12)
									check:Point("LEFT", 1, 0)
									check:CreateBackdrop()
									check:SetTexture(E.media.normTex)
									check:SetVertexColor(1, 0.82, 0, 0.8)
									button.check = check
									hooksecurefunc(button, "Show", dropDownButtonShow)
								end
							end

							if _G["DropDownList"..i.."Button"..j.."ColorSwatch"] then
								S:HandleColorSwatch(_G["DropDownList"..i.."Button"..j.."ColorSwatch"], 14)
							end

							button.isSkinned = true
						end
					end
				end
			end

			menuLevel = UIDROPDOWNMENU_MAXLEVELS
			maxButtons = UIDROPDOWNMENU_MAXBUTTONS
		end
	end

	skinDropdownMenu()
	if type(_G.UIDropDownMenu_InitializeHelper) == "function" then
		hooksecurefunc("UIDropDownMenu_InitializeHelper", skinDropdownMenu)
	end

	-- Chat Menu
	local chatMenus = {
		"ChatMenu",
		"EmoteMenu",
		"LanguageMenu",
		"VoiceMacroMenu",
	}

	if ChatMenu then
		ChatMenu:ClearAllPoints()
		ChatMenu:Point("BOTTOMLEFT", ChatFrame1, "TOPLEFT", 0, 30)
		ChatMenu.ClearAllPoints = E.noop
		ChatMenu.SetPoint = E.noop
	end

	local chatMenuOnShow = function(self)
		self:SetBackdropBorderColor(unpack(E.media.bordercolor))
		self:SetBackdropColor(unpack(E.media.backdropfadecolor))
	end

	for i = 1, #chatMenus do
		local frame = _G[chatMenus[i]]
		if frame then
			frame:SetTemplate("Transparent")
			frame:HookScript("OnShow", chatMenuOnShow)

			for j = 1, 32 do
				local btn = _G[chatMenus[i].."Button"..j]
				if btn then btn:StyleButton() end
			end
		end
	end

	-- Localization specific frames
	local locale = GetLocale()
	if locale == "koKR" then
		if GameMenuButtonRatings then S:HandleButton(GameMenuButtonRatings) end
		if RatingMenuFrame then
			RatingMenuFrame:SetTemplate("Transparent")
			if RatingMenuFrameHeader then RatingMenuFrameHeader:SetTexture() end
			if RatingMenuButtonOkay then
				S:HandleButton(RatingMenuButtonOkay)
				RatingMenuButtonOkay:Point("BOTTOMRIGHT", -8, 8)
			end
		end
	elseif locale == "ruRU" then
		if DeclensionFrame then
			DeclensionFrame:SetTemplate("Transparent")
			if DeclensionFrameSetPrev then S:HandleNextPrevButton(DeclensionFrameSetPrev, "left") end
			if DeclensionFrameSetNext then S:HandleNextPrevButton(DeclensionFrameSetNext, "right") end
			if DeclensionFrameOkayButton then S:HandleButton(DeclensionFrameOkayButton) end
			if DeclensionFrameCancelButton then S:HandleButton(DeclensionFrameCancelButton) end

			if DeclensionFrameSet then DeclensionFrameSet:Point("BOTTOM", 0, 40) end
			if DeclensionFrameOkayButton then DeclensionFrameOkayButton:Point("RIGHT", DeclensionFrame, "BOTTOM", -3, 19) end
			if DeclensionFrameCancelButton then DeclensionFrameCancelButton:Point("LEFT", DeclensionFrame, "BOTTOM", 3, 19) end

			if type(_G.DeclensionFrame_Update) == "function" then
				hooksecurefunc("DeclensionFrame_Update", function()
					for i = 1, (RUSSIAN_DECLENSION_PATTERNS or 0) do
						local edit = _G["DeclensionFrameDeclension"..i.."Edit"]
						if edit then edit:SetTemplate("Default") end
					end
				end)
			end
		end
	end
end)