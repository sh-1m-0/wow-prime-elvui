local E, L, V, P, G = unpack(select(2, ...))
local AB = E:GetModule("ActionBars")

local _G = _G
local unpack = unpack
local gsub, match = string.gsub, string.match
local CreateFrame = CreateFrame
local InCombatLockdown = InCombatLockdown
local RegisterStateDriver = RegisterStateDriver
local UnregisterStateDriver = UnregisterStateDriver
local hooksecurefunc = hooksecurefunc

local MICRO_BUTTONS = {
	"CharacterMicroButton",
	"SpellbookMicroButton",
	"TalentMicroButton",
	"AchievementMicroButton",
	"QuestLogMicroButton",
	"GuildMicroButton",
	"PVPMicroButton",
	"LFDMicroButton",
	"EncounterJournalMicroButton",
	"ArtifactMicroButton",
	"PearkMicroButton",
	"StoreMicroButton",
	"TransmogrifyMicroButton",
	"MainMenuMicroButton",
	"HelpMicroButton"
}

local OPTIONAL_MICRO = {
	ArtifactMicroButton = true,
	PearkMicroButton = true,
}

local function MicroUsable(name, b)
	if not b then return false end
	if not OPTIONAL_MICRO[name] then return true end
	return b._elv_taken or b:IsShown()
end

local function onEnter(button)
	if AB.db and AB.db.microbar and AB.db.microbar.mouseover then
		E:UIFrameFadeIn(ElvUI_MicroBar, 0.2, ElvUI_MicroBar:GetAlpha(), AB.db.microbar.alpha)
	end
	if button and button ~= ElvUI_MicroBar and button.backdrop then
		button.backdrop:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
	end
end

local function onLeave(button)
	if AB.db and AB.db.microbar and AB.db.microbar.mouseover then
		E:UIFrameFadeOut(ElvUI_MicroBar, 0.2, ElvUI_MicroBar:GetAlpha(), 0)
	end
	if button and button ~= ElvUI_MicroBar and button.backdrop then
		button.backdrop:SetBackdropBorderColor(unpack(E.media.bordercolor))
	end
end

local function FixCharacterPortrait()
	if not CharacterMicroButton then return end

	local norm = CharacterMicroButton:GetNormalTexture()
	if norm then
		norm:SetTexture([[Interface\Buttons\UI-MicroButton-Character-Up]])
		norm:ClearAllPoints()
		if CharacterMicroButton.backdrop then
			norm:SetInside(CharacterMicroButton.backdrop)
		else
			norm:SetInside(CharacterMicroButton)
		end
		norm:SetTexCoord(0.17, 0.87, 0.5, 0.908)
		norm:SetDrawLayer("ARTWORK", 1)
		norm:SetAlpha(1)
		norm:Show()
	end

	local pushed = CharacterMicroButton:GetPushedTexture()
	if pushed then
		pushed:SetTexture([[Interface\Buttons\UI-MicroButton-Character-Down]])
		pushed:ClearAllPoints()
		if CharacterMicroButton.backdrop then
			pushed:SetInside(CharacterMicroButton.backdrop)
		else
			pushed:SetInside(CharacterMicroButton)
		end
		pushed:SetTexCoord(0.17, 0.87, 0.5, 0.908)
		pushed:SetDrawLayer("ARTWORK", 1)
		pushed:SetAlpha(1)
		pushed:Show()
	end

	if _G.MicroButtonPortrait then
		MicroButtonPortrait:SetParent(CharacterMicroButton)
		if _G.SetPortraitTexture then
			pcall(_G.SetPortraitTexture, _G.MicroButtonPortrait, "player")
		end
		MicroButtonPortrait:ClearAllPoints()
		if CharacterMicroButton.backdrop then
			MicroButtonPortrait:SetInside(CharacterMicroButton.backdrop)
		else
			MicroButtonPortrait:SetPoint("TOPLEFT", CharacterMicroButton, "TOPLEFT", 2, -2)
			MicroButtonPortrait:SetPoint("BOTTOMRIGHT", CharacterMicroButton, "BOTTOMRIGHT", -2, 2)
		end
		MicroButtonPortrait:SetDrawLayer("OVERLAY", 7)
		MicroButtonPortrait:SetTexCoord(0.2, 0.8, 0.0666, 0.9)
		MicroButtonPortrait:SetAlpha(1)
		MicroButtonPortrait:Show()
	end
end

local function FixPVPButton()
	if not PVPMicroButton then return end

	local norm = PVPMicroButton:GetNormalTexture()
	if norm then
		norm:SetTexture([[Interface\Buttons\UI-MicroButton-PVP-Up]])
		norm:ClearAllPoints()
		if PVPMicroButton.backdrop then
			norm:SetInside(PVPMicroButton.backdrop)
		else
			norm:SetInside(PVPMicroButton)
		end
		norm:SetTexCoord(0.17, 0.87, 0.5, 0.908)
		norm:SetDrawLayer("ARTWORK", 1)
		norm:SetAlpha(1)
		norm:Show()
	end

	local pushed = PVPMicroButton:GetPushedTexture()
	if pushed then
		pushed:SetTexture([[Interface\Buttons\UI-MicroButton-PVP-Down]])
		pushed:ClearAllPoints()
		if PVPMicroButton.backdrop then
			pushed:SetInside(PVPMicroButton.backdrop)
		else
			pushed:SetInside(PVPMicroButton)
		end
		pushed:SetTexCoord(0.17, 0.87, 0.5, 0.908)
		pushed:SetDrawLayer("ARTWORK", 1)
		pushed:SetAlpha(1)
		pushed:Show()
	end

	if PVPMicroButton:GetParent() ~= ElvUI_MicroBar then
		PVPMicroButton:SetParent(ElvUI_MicroBar)
	end
	if not PVPMicroButton:IsShown() then
		PVPMicroButton:Show()
	end
	if PVPMicroButton:GetAlpha() < 1 then
		PVPMicroButton:SetAlpha(1)
	end
end

local function FixGuildButton()
	if not GuildMicroButton then return end

	if GuildMicroButtonTabard then
		GuildMicroButtonTabard:Hide()
	end

	local norm = GuildMicroButton:GetNormalTexture()
	if norm then
		norm:ClearAllPoints()
		if GuildMicroButton.backdrop then
			norm:SetInside(GuildMicroButton.backdrop)
		else
			norm:SetInside(GuildMicroButton)
		end
		norm:SetTexCoord(0.17, 0.87, 0.5, 0.908)
		norm:SetDrawLayer("ARTWORK", 1)
		norm:SetAlpha(1)
		norm:Show()
	end

	local pushed = GuildMicroButton:GetPushedTexture()
	if pushed then
		pushed:ClearAllPoints()
		if GuildMicroButton.backdrop then
			pushed:SetInside(GuildMicroButton.backdrop)
		else
			pushed:SetInside(GuildMicroButton)
		end
		pushed:SetTexCoord(0.17, 0.87, 0.5, 0.908)
		pushed:SetDrawLayer("ARTWORK", 1)
		pushed:SetAlpha(1)
		pushed:Show()
	end
end

local function FixMainMenu()
	local btn = _G.MainMenuMicroButton
	if not btn then return end

	local norm = btn:GetNormalTexture()
	if norm then
		norm:SetTexture([[Interface\Buttons\UI-MicroButton-MainMenu-Up]])
		norm:ClearAllPoints()
		if btn.backdrop then
			norm:SetInside(btn.backdrop)
		else
			norm:SetInside(btn)
		end
		norm:SetTexCoord(0.17, 0.87, 0.5, 0.908)
		norm:SetDrawLayer("ARTWORK", 1)
		norm:SetAlpha(1)
		norm:Show()
	end

	local pushed = btn:GetPushedTexture()
	if pushed then
		pushed:SetTexture([[Interface\Buttons\UI-MicroButton-MainMenu-Down]])
		pushed:ClearAllPoints()
		if btn.backdrop then
			pushed:SetInside(btn.backdrop)
		else
			pushed:SetInside(btn)
		end
		pushed:SetTexCoord(0.17, 0.87, 0.5, 0.908)
		pushed:SetDrawLayer("ARTWORK", 1)
		pushed:SetAlpha(1)
		pushed:Show()
	end

	local disabled = btn:GetDisabledTexture()
	if disabled then
		disabled:SetTexture([[Interface\Buttons\UI-MicroButton-MainMenu-Disabled]])
		disabled:ClearAllPoints()
		if btn.backdrop then
			disabled:SetInside(btn.backdrop)
		else
			disabled:SetInside(btn)
		end
		disabled:SetTexCoord(0.17, 0.87, 0.5, 0.908)
		disabled:SetDrawLayer("ARTWORK", 1)
		disabled:SetAlpha(1)
		disabled:Show()
	end

	if MainMenuBarPerformanceBar then
		MainMenuBarPerformanceBar:SetAlpha(0)
		MainMenuBarPerformanceBar:Hide()
	end
end

function AB:HandleMicroButton(button)
	if not button then return end

	if not button._elv_baseW or not button._elv_baseH then
		local bw = button:GetWidth()
		local bh = button:GetHeight()
		button._elv_baseW = (bw and bw > 0) and bw or 28
		button._elv_baseH = (bh and bh > 0) and bh or 58
	end

	if not button.backdrop then
		local f = CreateFrame("Frame", nil, button)
		if f.EnableMouse then
			f:EnableMouse(false)
		end
		f:SetFrameLevel(button:GetFrameLevel() - 1)
		f:SetTemplate("Default", true)
		f:SetOutside(button)
		button.backdrop = f
	end

	button:SetParent(ElvUI_MicroBar)
	button:SetFrameLevel(ElvUI_MicroBar:GetFrameLevel() + 3)
	if button.EnableMouse then
		button:EnableMouse(true)
	end
	if button.SetHitRectInsets then
		button:SetHitRectInsets(0, 0, 0, 0)
	end

	local hl = button:GetHighlightTexture()
	if hl then
		if hl.Kill then
			hl:Kill()
		else
			hl:SetTexture(nil)
		end
	end

	if not button._elv_hooked then
		button._elv_hooked = true
		button:HookScript("OnEnter", onEnter)
		button:HookScript("OnLeave", onLeave)
	end

	button:Show()

	local normal = button:GetNormalTexture()
	local pushed = button:GetPushedTexture()
	local disabled = button:GetDisabledTexture()

	local function skin(tex)
		if not tex then return end
		tex:SetTexCoord(0.17, 0.87, 0.5, 0.908)
		if button.backdrop then
			tex:SetInside(button.backdrop)
		end
	end

	skin(normal)
	skin(pushed)
	skin(disabled)

	if button == CharacterMicroButton then
		FixCharacterPortrait()
	elseif button == PVPMicroButton then
		FixPVPButton()
	elseif button == GuildMicroButton then
		FixGuildButton()
	elseif button == MainMenuMicroButton then
		FixMainMenu()
	end
end

function AB:UpdateMicroButtonsParent()
	if not ElvUI_MicroBar then return end

	for i = 1, #MICRO_BUTTONS do
		local name = MICRO_BUTTONS[i]
		local b = _G[name]
		if MicroUsable(name, b) and b.SetParent then
			if not b.backdrop then
				pcall(self.HandleMicroButton, self, b)
			end
			b._elv_taken = true
			b:SetParent(ElvUI_MicroBar)
			b:SetFrameLevel(ElvUI_MicroBar:GetFrameLevel() + 3)
			if b.EnableMouse then
				b:EnableMouse(true)
			end
			if b.SetHitRectInsets then
				b:SetHitRectInsets(0, 0, 0, 0)
			end
			b:Show()
		end
	end

	FixCharacterPortrait()
	FixPVPButton()
	FixGuildButton()
	FixMainMenu()

	self:UpdateMicroPositionDimensions()
end

function AB:UpdateMicroBarVisibility()
	if InCombatLockdown() then
		AB.NeedsUpdateMicroBarVisibility = true
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end

	if not ElvUI_MicroBar or not ElvUI_MicroBar.visibility then return end

	local db = self.db.microbar
	local visibility = db.visibility

	if visibility and match(visibility, "[\n\r]") then
		visibility = gsub(visibility, "[\n\r]", "")
		db.visibility = visibility
	end

	if not db.enabled then
		UnregisterStateDriver(ElvUI_MicroBar.visibility, "visibility")
		ElvUI_MicroBar:Hide()
		return
	end

	if not visibility or visibility == "" or visibility == "show" then
		UnregisterStateDriver(ElvUI_MicroBar.visibility, "visibility")
		ElvUI_MicroBar.visibility:Show()
		ElvUI_MicroBar:Show()
	else
		RegisterStateDriver(ElvUI_MicroBar.visibility, "visibility", visibility)
	end
end

function AB:MicroBar_OnUpdate(elapsed)
	if not self.db or not self.db.microbar or not self.db.microbar.enabled or not ElvUI_MicroBar then
		if self.MicroBarFixFrame then
			self.MicroBarFixFrame:Hide()
		end
		return
	end

	self.MicroBarFixElapsed = (self.MicroBarFixElapsed or 0) + elapsed
	if self.MicroBarFixElapsed < 0.25 then
		return
	end
	self.MicroBarFixElapsed = 0

	FixCharacterPortrait()
	FixPVPButton()
	FixGuildButton()
	FixMainMenu()

	local needsReparent = false
	for i = 1, #MICRO_BUTTONS do
		local name = MICRO_BUTTONS[i]
		local b = _G[name]
		if MicroUsable(name, b) and b.SetParent and b:GetParent() ~= ElvUI_MicroBar then
			needsReparent = true
			break
		end
	end

	if needsReparent then
		self:UpdateMicroButtonsParent()
	end
end

function AB:UpdateMicroPositionDimensions()
	if not ElvUI_MicroBar then return end

	local db = self.db.microbar
	local numRows = 1
	local index = 0
	local usedButtons = {}
	local offset = E:Scale(E.PixelMode and 1 or 3)
	local spacing = E:Scale(offset + db.buttonSpacing)
	local buttonsPerRow = db.buttonsPerRow or 12
	local firstButtonWidth, firstButtonHeight = 0, 0

	for i = 1, #MICRO_BUTTONS do
		local button = _G[MICRO_BUTTONS[i]]
		if button and (not OPTIONAL_MICRO[MICRO_BUTTONS[i]] or button._elv_taken) then
			index = index + 1
			usedButtons[index] = button

			button:SetParent(ElvUI_MicroBar)
			button:SetFrameLevel(ElvUI_MicroBar:GetFrameLevel() + 3)
			if button.EnableMouse then
				button:EnableMouse(true)
			end
			if button.SetHitRectInsets then
				button:SetHitRectInsets(0, 0, 0, 0)
			end

			if button.backdrop then
				button.backdrop:SetParent(button)
				if button.backdrop.EnableMouse then
					button.backdrop:EnableMouse(false)
				end
				button.backdrop:SetFrameLevel(button:GetFrameLevel() - 1)
				button.backdrop:ClearAllPoints()
				button.backdrop:SetOutside(button)
			end

			local size = db.buttonSize or 20
			local width = size
			local height = math.floor(size * 1.4)

			button:Size(width, height)
			button:ClearAllPoints()

			if index == 1 then
				button:Point("TOPLEFT", ElvUI_MicroBar, "TOPLEFT", offset, -offset)
			elseif (index - 1) % buttonsPerRow == 0 then
				local lastColumnButton = usedButtons[index - buttonsPerRow]
				if lastColumnButton then
					button:Point("TOP", lastColumnButton, "BOTTOM", 0, -spacing)
				else
					button:Point("TOPLEFT", ElvUI_MicroBar, "TOPLEFT", offset, -offset)
				end
				numRows = numRows + 1
			else
				local prevButton = usedButtons[index - 1]
				if prevButton then
					button:Point("LEFT", prevButton, "RIGHT", spacing, 0)
				else
					button:Point("TOPLEFT", ElvUI_MicroBar, "TOPLEFT", offset, -offset)
				end
			end

			if index == 1 then
				firstButtonWidth = button:GetWidth()
				firstButtonHeight = button:GetHeight()
			end
		end
	end

	FixCharacterPortrait()
	FixPVPButton()
	FixGuildButton()
	FixMainMenu()

	if AB.db.microbar.mouseover and not ElvUI_MicroBar:IsMouseOver() then
		ElvUI_MicroBar:SetAlpha(0)
	else
		ElvUI_MicroBar:SetAlpha(db.alpha)
	end

	if index == 0 then
		ElvUI_MicroBar:Size(1, 1)
		return
	end

	local buttonsInRow = (index > buttonsPerRow) and buttonsPerRow or index

	AB.MicroWidth = (((firstButtonWidth + spacing) * buttonsInRow) - spacing) + (offset * 2)
	AB.MicroHeight = (((firstButtonHeight + spacing) * numRows) - spacing) + (offset * 2)
	ElvUI_MicroBar:Size(AB.MicroWidth, AB.MicroHeight)

	if ElvUI_MicroBar.mover then
		if db.enabled then
			E:EnableMover(ElvUI_MicroBar.mover:GetName())
		else
			E:DisableMover(ElvUI_MicroBar.mover:GetName())
		end
	end

	self:UpdateMicroBarVisibility()
end

local function microEvents(_, event, unit)
	if event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE" then
		if unit ~= "player" then return end
	elseif event == "UNIT_PORTRAIT_UPDATE" then
		if unit ~= "player" then return end
	end

	FixCharacterPortrait()
	AB:UpdateMicroButtonsParent()
end

function AB:SetupMicroBar()
	local microBar = CreateFrame("Frame", "ElvUI_MicroBar", E.UIParent)
	microBar:Point("TOPLEFT", E.UIParent, "TOPLEFT", 4, -48)
	microBar:SetFrameStrata("LOW")
	microBar:SetFrameLevel(1)
	if microBar.EnableMouse then
		microBar:EnableMouse(true)
	end
	microBar:SetScript("OnEnter", onEnter)
	microBar:SetScript("OnLeave", onLeave)

	microBar.visibility = CreateFrame("Frame", nil, E.UIParent, "SecureHandlerStateTemplate")
	microBar.visibility:SetScript("OnShow", function() microBar:Show() end)
	microBar.visibility:SetScript("OnHide", function() microBar:Hide() end)

	for i = 1, #MICRO_BUTTONS do
		local name = MICRO_BUTTONS[i]
		local btn = _G[name]
		if btn and not OPTIONAL_MICRO[name] then
			pcall(self.HandleMicroButton, self, btn)
			btn:SetParent(ElvUI_MicroBar)
		end
	end

	FixCharacterPortrait()
	FixPVPButton()
	FixGuildButton()
	FixMainMenu()

	if _G.MainMenuMicroButton_SetNormal then
		pcall(hooksecurefunc, "MainMenuMicroButton_SetNormal", FixMainMenu)
	end
	if _G.MainMenuMicroButton_SetPushed then
		pcall(hooksecurefunc, "MainMenuMicroButton_SetPushed", FixMainMenu)
	end

	if _G.VehicleMenuBar_MoveMicroButtons then
		pcall(self.SecureHook, self, "VehicleMenuBar_MoveMicroButtons", "UpdateMicroButtonsParent")
	end
	if _G.UpdateMicroButtons then
		pcall(self.SecureHook, self, "UpdateMicroButtons", "UpdateMicroButtonsParent")
	end
	if _G.MoveMicroButtons then
		pcall(self.SecureHook, self, "MoveMicroButtons", "UpdateMicroButtonsParent")
	end
	if _G.UIParent_ManageFramePositions then
		pcall(self.SecureHook, self, "UIParent_ManageFramePositions", "UpdateMicroButtonsParent")
	end

	local ev = CreateFrame("Frame", nil, microBar)
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("UNIT_ENTERED_VEHICLE")
	ev:RegisterEvent("UNIT_EXITED_VEHICLE")
	ev:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
	ev:RegisterEvent("PLAYER_CONTROL_GAINED")
	ev:RegisterEvent("PLAYER_CONTROL_LOST")
	ev:RegisterEvent("UNIT_PORTRAIT_UPDATE")
	ev:RegisterEvent("PORTRAITS_UPDATED")
	ev:SetScript("OnEvent", microEvents)

	self:UpdateMicroPositionDimensions()

	E:CreateMover(microBar, "MicrobarMover", L["Micro Bar"], nil, nil, nil, "ALL,ACTIONBARS", nil, "actionbar,microbar")

	self:UpdateMicroButtonsParent()

	if not AB.MicroBarFixFrame then
		local fix = CreateFrame("Frame", nil, microBar)
		AB.MicroBarFixFrame = fix
		fix:SetScript("OnUpdate", function(_, elapsed)
			AB:MicroBar_OnUpdate(elapsed)
		end)
	else
		AB.MicroBarFixFrame:SetParent(microBar)
		AB.MicroBarFixFrame:Show()
	end
end