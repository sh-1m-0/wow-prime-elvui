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
	"PrimeCollectionsMicroButton",
	"PrimeProfessionsMicroButton",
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
	PrimeCollectionsMicroButton = true,
	PrimeProfessionsMicroButton = true,
}

local PRIME_ART_PATH = "Interface\\AddOns\\PrimeMicroMenu\\Art\\UI\\"
local HAS_PRIME_MICRO_ART = (type(_G.GetAddOnInfo) == "function" and _G.GetAddOnInfo("PrimeMicroMenu") ~= nil)

-- Координаты иконок в атласе PrimeMicroMenu\Art\UI\MicroMenu.blp (512x512)
local PRIME_MICRO_GLYPHS = {
	SpellbookMicroButton        = {359, 348, 42, 50},
	TalentMicroButton           = {143, 347, 46, 54},
	AchievementMicroButton      = {353,  40, 42, 54},
	QuestLogMicroButton         = {136,  40, 27, 54},
	GuildMicroButton            = {140, 271, 40, 54},
	LFDMicroButton              = {357, 193, 49, 49},
	EncounterJournalMicroButton = {138, 117, 43, 54},
	HelpMicroButton             = {140, 193, 38, 53},
}

local function EnsureCollectionsMicroButton()
	if _G.PrimeCollectionsMicroButton then return _G.PrimeCollectionsMicroButton end
	if not ElvUI_MicroBar then return nil end

	local b = CreateFrame("Button", "PrimeCollectionsMicroButton", ElvUI_MicroBar)
	b:RegisterForClicks("LeftButtonUp")
	b:SetNormalTexture("Interface\\Buttons\\UI-MicroButtonCharacter-Up")
	b:SetPushedTexture("Interface\\Buttons\\UI-MicroButtonCharacter-Down")
	b:SetHighlightTexture("Interface\\Buttons\\UI-MicroButton-Hilight")

	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetDrawLayer("OVERLAY")
	if HAS_PRIME_MICRO_ART then
		b.icon:SetTexture(PRIME_ART_PATH.."PrimeCollections")
	else
		b.icon:SetTexture("Interface\\Icons\\Ability_Mount_RidingHorse")
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end

	local hooked, hiddenTabs
	local function restoreTabs()
		if not hiddenTabs then return end
		local tabs = hiddenTabs
		hiddenTabs = nil
		for tab in pairs(tabs) do
			if tab and tab.Show then tab:Show() end
		end
	end
	local function refreshTabs(journal)
		if not hiddenTabs or journal ~= hooked then return end
		local selected = _G.CollectionsJournal_GetTab and _G.CollectionsJournal_GetTab(journal)
		if selected and selected > 3 then
			restoreTabs()
			return
		end
		for i = 4, 6 do
			local tab = _G["CollectionsJournalTab"..i]
			if tab and tab:IsShown() then
				hiddenTabs[tab] = true
				tab:Hide()
			end
		end
	end

	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(GetLocale() == "ruRU" and "Спутники и транспорт" or "Pets & Mounts")
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	b:SetScript("OnClick", function()
		if InCombatLockdown() then return end
		if type(_G.ToggleCollectionsJournal) ~= "function" then
			if _G.BOOKTYPE_MOUNT and _G.ToggleSpellBook then
				_G.ToggleSpellBook(_G.BOOKTYPE_MOUNT)
			end
			return
		end
		if not (_G.CollectionsJournal and _G.CollectionsJournal:IsShown()) and _G.PrimeHub and _G.PrimeHub.CloseSpellbook then
			_G.PrimeHub.CloseSpellbook()
		end
		_G.ToggleCollectionsJournal()
		local journal = _G.CollectionsJournal
		if not journal or not journal:IsShown() then return end
		if not (_G.CollectionsJournalTab4 and _G.CollectionsJournalTab5 and _G.CollectionsJournalTab6
			and _G.COLLECTIONS_NEWS_LABEL and _G.COLLECTIONS_AURAS_LABEL and _G.COLLECTIONS_TOYS_LABEL
			and type(_G.CollectionsJournal_GetTab) == "function"
			and type(_G.CollectionsJournal_SetTab) == "function"
			and type(_G.CollectionsJournal_UpdateSelectedTab) == "function") then
			return
		end
		if not hooked then
			hooked = journal
			journal:HookScript("OnHide", restoreTabs)
			hooksecurefunc("CollectionsJournal_UpdateSelectedTab", refreshTabs)
		end
		if (_G.CollectionsJournal_GetTab(journal) or 0) > 3 then
			_G.CollectionsJournal_SetTab(journal, 1)
		end
		hiddenTabs = hiddenTabs or {}
		refreshTabs(journal)
	end)
	b:HookScript("OnMouseDown", function(self)
		if self.icon then self.icon:SetVertexColor(0.65, 0.65, 0.65) end
	end)
	b:HookScript("OnMouseUp", function(self)
		if self.icon then self.icon:SetVertexColor(1, 1, 1) end
	end)
	b:Show()
	return b
end

local function EnsureProfessionsMicroButton()
	if not HAS_PRIME_MICRO_ART then return nil end
	if _G.PrimeProfessionsMicroButton then return _G.PrimeProfessionsMicroButton end
	if not ElvUI_MicroBar then return nil end

	local b = CreateFrame("Button", "PrimeProfessionsMicroButton", ElvUI_MicroBar)
	b:SetNormalTexture("Interface\\Buttons\\UI-MicroButtonCharacter-Up")
	b:SetPushedTexture("Interface\\Buttons\\UI-MicroButtonCharacter-Down")
	b:SetHighlightTexture("Interface\\Buttons\\UI-MicroButton-Hilight")

	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetDrawLayer("OVERLAY")
	b.icon:SetTexture("Interface\\Icons\\Trade_BlackSmithing")
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(_G.PROFESSIONS or (GetLocale() == "ruRU" and "Профессии" or "Professions"))
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	b:SetScript("OnClick", function()
		if InCombatLockdown() then return end
		if _G.PrimeHub and _G.PrimeHub.ToggleProfessions and _G.PrimeHub.ToggleProfessions() then return end
		if _G.SpellBookFrame and not _G.SpellBookFrame:IsShown() then
			ToggleSpellBook(_G.BOOKTYPE_SPELL)
		end
		if _G.SpellBookFrameTabButton2 and _G.SpellBookFrameTabButton2:IsShown() then
			_G.SpellBookFrameTabButton2:Click()
		end
	end)
	b:HookScript("OnMouseDown", function(self)
		if self.icon then self.icon:SetVertexColor(0.65, 0.65, 0.65) end
	end)
	b:HookScript("OnMouseUp", function(self)
		if self.icon then self.icon:SetVertexColor(1, 1, 1) end
	end)
	b:Show()
	return b
end

local function SyncPrimeMarkState(btn)
	if not btn or not btn.elvPrimeMark then return end
	local enabled = btn:IsEnabled()
	local locked = not enabled or enabled == 0
	btn.elvPrimeMark:SetDesaturated(locked)
	btn.elvPrimeMark:SetAlpha(locked and 0.55 or 1)
end

local function ApplyPrimeMicroIcon(button)
	if not HAS_PRIME_MICRO_ART or not button then return false end
	local name = button.GetName and button:GetName()
	if not name then return false end

	local bw = button:GetWidth() or 20
	local bh = button:GetHeight() or 28
	local innerW = math.max(4, bw - 4)
	local innerH = math.max(4, bh - 4)
	local side = math.max(4, math.min(innerW, innerH))

	local glyph = PRIME_MICRO_GLYPHS[name]
	if glyph then
		local scale = math.min(innerW / glyph[3], innerH / glyph[4])
		local drawW = math.max(4, math.floor(glyph[3] * scale + 0.5))
		local drawH = math.max(4, math.floor(glyph[4] * scale + 0.5))
		local u1 = (glyph[1] - glyph[3] / 2) / 512
		local u2 = (glyph[1] + glyph[3] / 2) / 512
		local v1 = (glyph[2] - glyph[4] / 2) / 512
		local v2 = (glyph[2] + glyph[4] / 2) / 512

		local states = {
			{ button:GetNormalTexture(),   0,  false },
			{ button:GetPushedTexture(),  -1,  false },
			{ button:GetDisabledTexture(), 0,  true  },
		}
		for idx = 1, #states do
			local tex = states[idx][1]
			local offY = states[idx][2]
			local isDis = states[idx][3]
			if tex then
				tex:SetTexture(PRIME_ART_PATH.."MicroMenu")
				tex:SetTexCoord(u1, u2, v1, v2)
				tex:ClearAllPoints()
				tex:SetSize(drawW, drawH)
				tex:SetPoint("CENTER", button, "CENTER", 0, offY)
				tex:SetDrawLayer("ARTWORK", 2)
				if name == "GuildMicroButton" then
					tex:SetVertexColor(1, 0.79, 0.43)
				else
					tex:SetVertexColor(1, 1, 1)
				end
				if isDis then
					tex:SetDesaturated(true)
					tex:SetAlpha(0.45)
				else
					tex:SetDesaturated(false)
					tex:SetAlpha(1)
				end
			end
		end

		if name == "GuildMicroButton" and _G.GuildMicroButtonTabard then
			_G.GuildMicroButtonTabard:Hide()
		end
		return true
	end

	if name == "ArtifactMicroButton" or name == "PearkMicroButton" then
		local norm = button:GetNormalTexture()
		local pushed = button:GetPushedTexture()
		local disabled = button:GetDisabledTexture()
		if norm then norm:SetAlpha(0) end
		if pushed then pushed:SetAlpha(0) end
		if disabled then disabled:SetAlpha(0) end

		if not button.elvPrimeMark then
			local t = button:CreateTexture(nil, "ARTWORK")
			t:SetTexture(PRIME_ART_PATH.."PrimeLens")
			local u = (name == "ArtifactMicroButton") and 0 or 0.5
			t:SetTexCoord(u, u + 0.5, 0.75, 1)
			button.elvPrimeMark = t
			hooksecurefunc(button, "Enable", SyncPrimeMarkState)
			hooksecurefunc(button, "Disable", SyncPrimeMarkState)
			button:HookScript("OnMouseDown", function(self)
				if self.elvPrimeMark then self.elvPrimeMark:SetVertexColor(0.65, 0.65, 0.65) end
			end)
			button:HookScript("OnMouseUp", function(self)
				if self.elvPrimeMark then self.elvPrimeMark:SetVertexColor(1, 1, 1) end
			end)
		end

		button.elvPrimeMark:ClearAllPoints()
		button.elvPrimeMark:SetSize(side, side)
		button.elvPrimeMark:SetPoint("CENTER", button, "CENTER", 0, 0)
		button.elvPrimeMark:SetDrawLayer("ARTWORK", 2)
		button.elvPrimeMark:Show()
		SyncPrimeMarkState(button)
		return true
	end

	if name == "PrimeCollectionsMicroButton" then
		local norm = button:GetNormalTexture()
		local pushed = button:GetPushedTexture()
		local disabled = button:GetDisabledTexture()
		if norm then norm:SetAlpha(0) end
		if pushed then pushed:SetAlpha(0) end
		if disabled then disabled:SetAlpha(0) end

		if button.icon then
			if HAS_PRIME_MICRO_ART then
				button.icon:SetTexture(PRIME_ART_PATH.."PrimeCollections")
				button.icon:SetTexCoord(0, 1, 0, 1)
			else
				button.icon:SetTexture("Interface\\Icons\\Ability_Mount_RidingHorse")
				button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			end
			button.icon:ClearAllPoints()
			button.icon:SetSize(side, side)
			button.icon:SetPoint("CENTER", button, "CENTER", 0, 0)
			button.icon:SetDrawLayer("ARTWORK", 2)
			button.icon:Show()
		end
		return true
	end

	if name == "PrimeProfessionsMicroButton" then
		local norm = button:GetNormalTexture()
		local pushed = button:GetPushedTexture()
		local disabled = button:GetDisabledTexture()
		if norm then norm:SetAlpha(0) end
		if pushed then pushed:SetAlpha(0) end
		if disabled then disabled:SetAlpha(0) end

		if button.icon then
			button.icon:SetTexture("Interface\\Icons\\Trade_BlackSmithing")
			button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			button.icon:ClearAllPoints()
			if button.backdrop then
				button.icon:SetInside(button.backdrop)
			else
				button.icon:SetSize(side, side)
				button.icon:SetPoint("CENTER", button, "CENTER", 0, 0)
			end
			button.icon:SetDrawLayer("ARTWORK", 2)
			button.icon:Show()
		end
		return true
	end

	if name == "MainMenuMicroButton" then
		local norm = button:GetNormalTexture()
		local pushed = button:GetPushedTexture()
		local disabled = button:GetDisabledTexture()
		if norm then norm:SetAlpha(0) end
		if pushed then pushed:SetAlpha(0) end
		if disabled then disabled:SetAlpha(0) end

		if not button.elvPrimeCog then
			local t = button:CreateTexture(nil, "ARTWORK")
			t:SetTexture(PRIME_ART_PATH.."PrimeCog")
			button.elvPrimeCog = t
			button:HookScript("OnMouseDown", function(self)
				if self.elvPrimeCog then self.elvPrimeCog:SetVertexColor(0.65, 0.65, 0.65) end
			end)
			button:HookScript("OnMouseUp", function(self)
				if self.elvPrimeCog then self.elvPrimeCog:SetVertexColor(1, 1, 1) end
			end)
		end

		local cogSide = math.max(4, math.floor(side * 1.05 + 0.5))
		button.elvPrimeCog:ClearAllPoints()
		button.elvPrimeCog:SetSize(cogSide, cogSide)
		button.elvPrimeCog:SetPoint("CENTER", button, "CENTER", 0, 0)
		button.elvPrimeCog:SetDrawLayer("ARTWORK", 2)
		button.elvPrimeCog:SetAlpha(1)
		button.elvPrimeCog:Show()

		if _G.MainMenuBarPerformanceBar then
			_G.MainMenuBarPerformanceBar:SetAlpha(0)
			_G.MainMenuBarPerformanceBar:Hide()
		end
		return true
	end

	if name == "StoreMicroButton" or name == "TransmogrifyMicroButton" then
		local states = {
			{ button:GetNormalTexture(),   0 },
			{ button:GetPushedTexture(),  -1 },
			{ button:GetDisabledTexture(), 0 },
		}
		for idx = 1, #states do
			local tex = states[idx][1]
			local offY = states[idx][2]
			if tex then
				tex:SetTexCoord(0.183, 0.817, 0.505, 0.879)
				tex:ClearAllPoints()
				tex:SetSize(side, side)
				tex:SetPoint("CENTER", button, "CENTER", 0, offY)
				tex:SetDrawLayer("ARTWORK", 2)
				tex:SetAlpha(1)
			end
		end
		if name == "StoreMicroButton" and button.Spinner then
			button.Spinner:ClearAllPoints()
			button.Spinner:SetSize(side, side)
			button.Spinner:SetPoint("CENTER", button, "CENTER", 0, 0)
		end
		return true
	end

	return false
end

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

	local bw = PVPMicroButton:GetWidth() or 20
	local bh = PVPMicroButton:GetHeight() or 28
	local side = math.max(4, math.min(bw - 2, bh - 4))

	if HAS_PRIME_MICRO_ART then
		local crest = PVPMicroButton.texture or _G.PVPMicroButtonTexture
		if PVPMicroButton.mmtexSetup then
			-- Серверная иконка PvP на Normal/Pushed текстурах (как в PrimeMicroMenu)
			local states = {
				{ PVPMicroButton:GetNormalTexture(),   0 },
				{ PVPMicroButton:GetPushedTexture(),  -1 },
				{ PVPMicroButton:GetDisabledTexture(), 0 },
			}
			for idx = 1, #states do
				local tex = states[idx][1]
				local offY = states[idx][2]
				if tex then
					tex:SetTexCoord(0.183, 0.817, 0.505, 0.879)
					tex:ClearAllPoints()
					tex:SetSize(side, side)
					tex:SetPoint("CENTER", PVPMicroButton, "CENTER", 0, offY)
					tex:SetDrawLayer("ARTWORK", 2)
					tex:SetAlpha(1)
				end
			end
			if crest then
				crest:Hide()
			end
		else
			-- Классический герб фракции на PVPMicroButtonTexture (с гарантированной загрузкой текстуры)
			local norm = PVPMicroButton:GetNormalTexture()
			local pushed = PVPMicroButton:GetPushedTexture()
			local disabled = PVPMicroButton:GetDisabledTexture()
			if norm then norm:SetAlpha(0) end
			if pushed then pushed:SetAlpha(0) end
			if disabled then disabled:SetAlpha(0) end

			if not crest then
				if not PVPMicroButton.elvPvpCrest then
					PVPMicroButton.elvPvpCrest = PVPMicroButton:CreateTexture(nil, "OVERLAY")
				end
				crest = PVPMicroButton.elvPvpCrest
			end

			local faction = _G.UnitFactionGroup and _G.UnitFactionGroup("player")
			local wantedTex = "Interface\\TargetingFrame\\UI-PVP-" .. ((faction == "Alliance" or faction == "Horde") and faction or "FFA")
			if not crest:GetTexture() then
				crest:SetTexture(wantedTex)
			end
			if crest.SetParent then
				crest:SetParent(PVPMicroButton)
			end
			crest:ClearAllPoints()
			crest:SetSize(side, side)
			crest:SetPoint("CENTER", PVPMicroButton, "CENTER", 0, 0)
			crest:SetTexCoord(0.03, 0.64, 0.03, 0.64)
			crest:SetDrawLayer("OVERLAY", 2)
			crest:SetAlpha(1)
			crest:Show()
		end
	else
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

	if ApplyPrimeMicroIcon(GuildMicroButton) then
		return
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

	if ApplyPrimeMicroIcon(btn) then
		return
	end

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

local function RefreshAllPrimeIcons()
	if not HAS_PRIME_MICRO_ART then return end
	for i = 1, #MICRO_BUTTONS do
		local b = _G[MICRO_BUTTONS[i]]
		if b then
			ApplyPrimeMicroIcon(b)
		end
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

	if not ApplyPrimeMicroIcon(button) then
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
	end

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

	EnsureProfessionsMicroButton()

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
	RefreshAllPrimeIcons()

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
	RefreshAllPrimeIcons()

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
	RefreshAllPrimeIcons()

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

	EnsureCollectionsMicroButton()
	EnsureProfessionsMicroButton()

	for i = 1, #MICRO_BUTTONS do
		local name = MICRO_BUTTONS[i]
		local btn = _G[name]
		if btn and (not OPTIONAL_MICRO[name] or name == "PrimeProfessionsMicroButton" or name == "PrimeCollectionsMicroButton") then
			pcall(self.HandleMicroButton, self, btn)
			btn._elv_taken = true
			btn:SetParent(ElvUI_MicroBar)
		end
	end

	FixCharacterPortrait()
	FixPVPButton()
	FixGuildButton()
	FixMainMenu()
	RefreshAllPrimeIcons()

	if _G.MainMenuMicroButton_SetNormal then
		pcall(hooksecurefunc, "MainMenuMicroButton_SetNormal", FixMainMenu)
	end
	if _G.MainMenuMicroButton_SetPushed then
		pcall(hooksecurefunc, "MainMenuMicroButton_SetPushed", FixMainMenu)
	end
	if _G.PVPMicroButton_SetNormal then
		pcall(hooksecurefunc, "PVPMicroButton_SetNormal", FixPVPButton)
	end
	if _G.PVPMicroButton_SetPushed then
		pcall(hooksecurefunc, "PVPMicroButton_SetPushed", FixPVPButton)
	end
	if _G.CharacterMicroButton_SetNormal then
		pcall(hooksecurefunc, "CharacterMicroButton_SetNormal", FixCharacterPortrait)
	end
	if _G.CharacterMicroButton_SetPushed then
		pcall(hooksecurefunc, "CharacterMicroButton_SetPushed", FixCharacterPortrait)
	end
	if _G.WowPrime_MicroButtonRow_Relayout then
		pcall(self.SecureHook, self, "WowPrime_MicroButtonRow_Relayout", "UpdateMicroButtonsParent")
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