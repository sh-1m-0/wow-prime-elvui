local E, L, V, P, G = unpack(select(2, ...))
local S = E and E.GetModule and E:GetModule("Skins")
if not S then return end

local function SkinsEnabled()
	local priv = E.private or {}
	local skins = priv.skins or {}
	local blizz = skins.blizzard or {}
	if skins.enable == false then return false end
	if blizz.enable == false then return false end
	return true
end

local function LoadPrimeRetinue()
	if E.private and E.private.skins and E.private.skins.prime and (E.private.skins.prime.enable == false or E.private.skins.prime.primeRetinue == false) then return end
	if not SkinsEnabled() or not SpellBookFrame then return end

	local abs, cos, sin, exp, min = math.abs, math.cos, math.sin, math.exp, math.min
	local ru = GetLocale() == "ruRU"
	local function tr(a, b) return ru and a or b end

	local blankTex = (E and E.media and E.media.blankTex) or "Interface\\Buttons\\WHITE8x8"
	local hasPrimeArt = (type(GetAddOnInfo) == "function" and GetAddOnInfo("PrimeMicroMenu") ~= nil)
	local art = "Interface\\AddOns\\PrimeMicroMenu\\Art\\Spellbook\\Compass\\"

	local BOOK_W = 550
	local BOOK_H = 525

	local function GetDB()
		E.private.skins = E.private.skins or {}
		E.private.skins.blizzard = E.private.skins.blizzard or {}
		local cfg = E.private.skins.blizzard.primeRetinue
		if type(cfg) ~= "table" then
			cfg = {
				flatCompass = false,
				stillCompass = false,
			}
			E.private.skins.blizzard.primeRetinue = cfg
		end
		return cfg
	end

	-- Позиции слотов внутри поля компаса (522 x 240, центр по X = 0)
	local SPOTS = {
		[0] = { -168, 72,  -0.21,  0.000 }, -- Слева
		[1] = {  168, 72,   0.21,  0.000 }, -- Справа
		[2] = { -120, 154, -0.135, 0.105 }, -- Позади слева
		[3] = {  120, 154,  0.135, 0.105 }, -- Позади справа
		[4] = {    0, 186,  0.000, 0.160 }, -- За спиной
	}
	local FACES = { [0] = "Wolf", [1] = "Skull", [2] = "Talorian", [3] = "Klad", [4] = "Pepe" }
	local ORDER = { 0, 3, 1, 2, 4 }

	local PIVOTS = {
		Human    = { { 0.044,  0.000, 1.822, 1.10 }, { -0.034, -0.018, 1.692, 1.03 } },
		Orc      = { { 0.315, -0.010, 1.874, 1.53 }, { -0.087, -0.007, 1.789, 1.17 } },
		Dwarf    = { { 0.020,  0.000, 1.284, 1.30 }, { -0.060, -0.010, 1.286, 1.10 } },
		NightElf = { { 0.048, -0.016, 2.243, 1.28 }, { -0.002,  0.003, 2.128, 1.03 } },
		Scourge  = { { 0.083, -0.179, 1.623, 1.20 }, {  0.142,  0.001, 1.661, 1.16 } },
		Tauren   = { { 0.399,  0.000, 1.771, 1.96 }, {  0.207,  0.000, 1.972, 1.73 } },
		Gnome    = { { 0.005, -0.001, 0.720, 1.35 }, { -0.075, -0.002, 0.671, 1.18 } },
		Troll    = { { 0.337,  0.018, 2.092, 1.46 }, { -0.039, -0.077, 2.138, 1.22 } },
		BloodElf = { { -0.030,-0.129, 1.868, 1.17 }, { -0.040, -0.007, 1.725, 1.00 } },
		Draenei  = { { 0.119, -0.021, 2.257, 1.50 }, { -0.030,  0.031, 2.146, 1.02 } },
	}

	local function HasPepe()
		local world = PrimeHub and PrimeHub.World and PrimeHub.World()
		if world then return world ~= "crazy" end
		return not (GetRealmName and (GetRealmName() or ""):lower():find("crazy", 1, true))
	end

	local function HidePepe(btn)
		if btn and btn:IsShown() and not InCombatLockdown() then
			btn:Hide()
		end
	end

	local function MaskOriginalRegions(frame, keepRegion)
		if not frame then return end
		if frame.ri and frame.ri.glow and frame.ri.glow.Hide then frame.ri.glow:Hide() end
		if frame.ri then
			if frame.ri.tex then frame.ri.tex:SetAlpha(0) end
			if frame.ri.ring then frame.ri.ring:SetAlpha(0) end
		end
		if frame.elvOrigRegions then
			for _, r in ipairs(frame.elvOrigRegions) do
				if r and r ~= keepRegion and r.SetAlpha then
					r:SetAlpha(0)
				end
			end
		end
	end

	local function BuildHeroPortrait(anchor, slotButtons)
		local base = CreateFrame("Frame", nil, anchor)
		base:SetAllPoints(anchor)
		base:SetTemplate("Default")
		base:SetBackdropColor(0.05, 0.05, 0.06, 0.95)
		base:SetBackdropBorderColor(1, 0.82, 0)

		local flat = base:CreateTexture(nil, "ARTWORK")
		flat:SetPoint("TOPLEFT", 2, -2)
		flat:SetPoint("BOTTOMRIGHT", -2, 2)
		flat:SetTexCoord(0.08, 0.92, 0.08, 0.92)

		local m = CreateFrame("PlayerModel", nil, base)
		m:SetPoint("TOPLEFT", 2, -2)
		m:SetPoint("BOTTOMRIGHT", -2, 2)
		m:EnableMouse(false)
		m:Hide()

		local yaw, pitch, tx, tz, delay = 0, 0, 0, 0, 0
		local px, py, pz, dist

		local function aim()
			if not dist then return end
			local d = dist * cos(pitch)
			m:SetCameraPosition(px + d * cos(yaw), py - d * sin(yaw), pz + dist * sin(pitch))
		end

		local function onUpdate(self, dt)
			dt = min(dt, 0.045)
			delay = delay - dt
			if delay > 0 then return end
			local k = 1 - exp(-14 * dt)
			yaw = yaw + k * (tx - yaw)
			pitch = pitch + k * (tz - pitch)
			if abs(tx - yaw) + abs(tz - pitch) < 0.0008 then
				yaw, pitch = tx, tz
				self:SetScript("OnUpdate", nil)
			end
			aim()
		end

		local function setTarget(spot)
			if not m:IsShown() then return end
			if GetDB().stillCompass then spot = nil end
			tx = (spot and spot[3]) or 0
			tz = (spot and spot[4]) or 0
			delay = spot and 0.045 or 0.075
			base:SetScript("OnUpdate", onUpdate)
		end

		for _, btn in ipairs(slotButtons) do
			btn:HookScript("OnEnter", function(self) setTarget(SPOTS[self.slot]) end)
			btn:HookScript("OnLeave", function() setTarget(nil) end)
		end

		local function validPath(path, race)
			if type(path) ~= "string" or path == "" then return false end
			local dir, sex = path:lower():gsub("\\", "/"):match("^character/([^/]+)/([^/]+)/")
			if race == "Scourge" and dir == "undead" then dir = "scourge" end
			return dir == race:lower() and sex == (UnitSex("player") == 3 and "female" or "male")
		end

		local function bindModel(piv, race)
			px, py, pz, dist = piv[1], piv[2], piv[3], piv[4]
			if ShowingHelm and ShowingHelm() and GetInventoryItemTexture("player", 1) then
				dist = dist * 1.14
			end
			m:Show()
			m:SetUnit("player")
			local path = m:GetModel()
			if not validPath(path, race) then return false end
			m:SetCamera(0)
			m:SetFacing(0)
			m:MakeCurrentCameraCustom()
			m:UseModelCenterToTransform(false)
			m:SetPosition(0, 0, 0)
			m:SetCameraTarget(px, py, pz)
			aim()
			m:FreezeAnimation(0, 0, 0)
			return true
		end

		local function refresh()
			if not base:IsVisible() then return end
			local _, race = UnitRace("player")
			base:SetScript("OnUpdate", nil)
			yaw, pitch, tx, tz = 0, 0, 0, 0
			local piv = PIVOTS[race] and PIVOTS[race][(UnitSex("player") or 2) - 1]
			local ok, ready = false, false
			if piv and not GetDB().flatCompass and m.MakeCurrentCameraCustom and m.SetCameraTarget and m.SetCameraPosition and m.FreezeAnimation then
				ok, ready = pcall(bindModel, piv, race)
			end
			if ok and ready then
				flat:Hide()
				m:Show()
			else
				m:Hide()
				SetPortraitTexture(flat, "player")
				flat:Show()
			end
		end

		base:SetScript("OnShow", refresh)
		base:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)

		local ev = CreateFrame("Frame")
		ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
		ev:RegisterEvent("UNIT_MODEL_CHANGED")
		ev:SetScript("OnEvent", function(_, event, unit)
			if event == "UNIT_MODEL_CHANGED" and unit ~= "player" then return end
			if base:IsVisible() then refresh() end
		end)

		refresh()
		return base, refresh
	end

	local function SkinRetinueFrame()
		local f = _G.PrimeRetinueFrame
		if not f or not f:IsShown() then return end
		local inCombat = InCombatLockdown()

		if f.GetBackdrop and f:GetBackdrop() and f.SetBackdrop then
			f:SetBackdrop(nil)
		end

		for _, otherName in ipairs({ "ElvUI_PrimeSpellbook", "ElvUI_PrimeProfessions", "ElvUI_PrimeCompanions" }) do
			local other = _G[otherName]
			if other and other:IsShown() then
				other:Hide()
			end
		end

		if not inCombat and (SpellBookFrame:GetFrameLevel() or 0) > 70 then
			SpellBookFrame:SetFrameLevel(10)
			if SpellBookFrame.backdrop then
				SpellBookFrame.backdrop:SetFrameLevel(9)
			end
		end
		f:SetAlpha(1)
		f:EnableMouse(true)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", SpellBookFrame, "TOPLEFT", 0, 0)
		f:SetSize(BOOK_W, BOOK_H)
		f:SetFrameLevel(SpellBookFrame:GetFrameLevel() + 3)
		if S.SetUIPanelWindowInfo and not inCombat then
			S:SetUIPanelWindowInfo(SpellBookFrame, "width", BOOK_W, 0, true)
		end

		if SpellBookFrame.backdrop then
			SpellBookFrame.backdrop:ClearAllPoints()
			SpellBookFrame.backdrop:SetAllPoints(f)
		end
		local firstTab = _G["SpellBookFrameTabButton1"]
		if firstTab then
			firstTab:ClearAllPoints()
			firstTab:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, -30)
		end
		if SpellBookFrame.TitleText then SpellBookFrame.TitleText:SetAlpha(0) end
		if SpellBookCloseButton then
			SpellBookCloseButton:SetAlpha(0)
			if not inCombat then SpellBookCloseButton:EnableMouse(false) end
		end
		if not inCombat then
			if SpellBookPrevPageButton then SpellBookPrevPageButton:Hide() end
			if SpellBookNextPageButton then SpellBookNextPageButton:Hide() end
		end
		if SpellBookPageText then SpellBookPageText:SetAlpha(0) end

		local paper, content = f:GetChildren()
		if not content then return end
		if paper and paper.SetAlpha then paper:SetAlpha(0) end
		content:SetAlpha(1)
		local items = { content:GetChildren() }
		local board = items[1]
		if #items ~= 8 or not board then return end

		if not f.elvRetinueSetup then
			local parts = { board:GetChildren() }
			if #parts ~= 7 or not parts[2].ri then return end

			local slotButtons = {}
			for i = 3, 7 do
				local b = parts[i]
				if not (b.ri and b.lab and SPOTS[b.slot]) then return end
				slotButtons[#slotButtons + 1] = b
			end
			for i = 2, 6 do
				local row = items[i]
				if not (row.ri and row.name and row.place and row.status) then return end
			end

			if paper and paper.SetAlpha then paper:SetAlpha(0) end
			content:ClearAllPoints()
			content:SetAllPoints(f)

			-- Шапка окна в стиле ElvUI
			local chrome = CreateFrame("Frame", nil, f)
			chrome:SetAllPoints(f)
			chrome:SetFrameLevel(f:GetFrameLevel() + 1)

			local headerBg = chrome:CreateTexture(nil, "BORDER")
			headerBg:SetPoint("TOPLEFT", chrome, "TOPLEFT", 1, -1)
			headerBg:SetPoint("TOPRIGHT", chrome, "TOPRIGHT", -1, -1)
			headerBg:SetHeight(27)
			headerBg:SetTexture(blankTex)
			headerBg:SetVertexColor(0.09, 0.09, 0.09, 0.95)

			local headerLine = chrome:CreateTexture(nil, "ARTWORK")
			headerLine:SetPoint("TOPLEFT", chrome, "TOPLEFT", 1, -28)
			headerLine:SetPoint("TOPRIGHT", chrome, "TOPRIGHT", -1, -28)
			headerLine:SetHeight(1)
			headerLine:SetTexture(blankTex)
			headerLine:SetVertexColor(0.28, 0.28, 0.28, 0.9)

			local classHolder = CreateFrame("Frame", nil, chrome)
			classHolder:SetSize(20, 20)
			classHolder:SetPoint("LEFT", chrome, "TOPLEFT", 8, -14)
			classHolder:SetTemplate("Default")
			local classIcon = classHolder:CreateTexture(nil, "ARTWORK")
			classIcon:SetPoint("TOPLEFT", 1, -1)
			classIcon:SetPoint("BOTTOMRIGHT", -1, 1)
			local _, classToken = UnitClass("player")
			if hasPrimeArt and classToken and classToken ~= "DEMONHUNTER" and classToken ~= "MONK" then
				classIcon:SetTexture("Interface\\AddOns\\PrimeMicroMenu\\Art\\ClassIcons\\"..classToken)
				classIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			elseif classToken and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classToken] then
				classIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
				local tc = CLASS_ICON_TCOORDS[classToken]
				classIcon:SetTexCoord(tc[1] + 0.02, tc[2] - 0.02, tc[3] + 0.02, tc[4] - 0.02)
			else
				SetPortraitTexture(classIcon, "player")
			end

			local title = chrome:CreateFontString(nil, "OVERLAY")
			title:FontTemplate(nil, 13, "OUTLINE")
			title:SetTextColor(1, 0.82, 0)
			title:SetPoint("TOP", chrome, "TOP", 0, -7)
			title:SetText(tr("Расположение спутников", "Companion Formation"))

			local closeBtn = CreateFrame("Button", nil, chrome, "UIPanelCloseButton")
			S:HandleCloseButton(closeBtn, chrome)
			closeBtn:SetScript("OnClick", function() HideUIPanel(SpellBookFrame) end)

			local subLine = chrome:CreateTexture(nil, "ARTWORK")
			subLine:SetPoint("TOPLEFT", chrome, "TOPLEFT", 1, -64)
			subLine:SetPoint("TOPRIGHT", chrome, "TOPRIGHT", -1, -64)
			subLine:SetHeight(1)
			subLine:SetTexture(blankTex)
			subLine:SetVertexColor(0.24, 0.24, 0.24, 0.8)

			local countText = chrome:CreateFontString(nil, "OVERLAY")
			countText:FontTemplate(nil, 12)
			countText:SetTextColor(1, 0.82, 0)
			countText:SetPoint("LEFT", chrome, "TOPLEFT", 14, -46)

			-- Поле компаса (board = items[1])
			local hero, pepe = parts[1], parts[2]
			if board.SetBackdrop then board:SetBackdrop(nil) end
			for _, r in ipairs({ board:GetRegions() }) do r:SetAlpha(0) end
			if hero.SetBackdrop then hero:SetBackdrop(nil) end
			for _, r in ipairs({ hero:GetRegions() }) do r:SetAlpha(0) end

			board:ClearAllPoints()
			board:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -70)
			board:SetSize(BOOK_W - 28, 240)
			board:SetTemplate("Default")
			board:SetBackdropColor(0.06, 0.06, 0.07, 0.82)

			-- Тонкие направляющие линии компаса от центра («Вы») к позициям
			local lineH = board:CreateTexture(nil, "BORDER")
			lineH:SetTexture(blankTex)
			lineH:SetVertexColor(0.85, 0.68, 0.22, 0.28)
			lineH:SetHeight(1)
			lineH:SetPoint("CENTER", board, "TOP", 0, -72)
			lineH:SetWidth(336)

			local lineV = board:CreateTexture(nil, "BORDER")
			lineV:SetTexture(blankTex)
			lineV:SetVertexColor(0.85, 0.68, 0.22, 0.28)
			lineV:SetWidth(1)
			lineV:SetPoint("TOP", board, "TOP", 0, -72)
			lineV:SetHeight(114)

			local lineLower = board:CreateTexture(nil, "BORDER")
			lineLower:SetTexture(blankTex)
			lineLower:SetVertexColor(0.85, 0.68, 0.22, 0.18)
			lineLower:SetHeight(1)
			lineLower:SetPoint("CENTER", board, "TOP", 0, -154)
			lineLower:SetWidth(240)

			-- Центральный 3D-портрет игрока («Вы»)
			hero:ClearAllPoints()
			hero:SetPoint("CENTER", board, "TOP", 0, -72)
			hero:SetSize(64, 64)
			local heroFrame, refreshHero = BuildHeroPortrait(hero, slotButtons)

			local whoBadge = CreateFrame("Frame", nil, heroFrame)
			whoBadge:SetSize(34, 15)
			whoBadge:SetPoint("BOTTOM", heroFrame, "BOTTOM", 0, -6)
			whoBadge:SetFrameLevel(heroFrame:GetFrameLevel() + 4)
			whoBadge:SetTemplate("Default")
			whoBadge:SetBackdropColor(0.08, 0.08, 0.08, 0.95)
			whoBadge:SetBackdropBorderColor(1, 0.82, 0)
			local whoText = whoBadge:CreateFontString(nil, "OVERLAY")
			whoText:FontTemplate(nil, 9.5, "OUTLINE")
			whoText:SetTextColor(1, 0.82, 0)
			whoText:SetPoint("CENTER", 0, 0)
			whoText:SetText(tr("Вы", "You"))

			-- Пепе на голове
			local showPepe = HasPepe()
			if showPepe then
				pepe.elvOrigRegions = { pepe:GetRegions() }
				MaskOriginalRegions(pepe)
				pepe:ClearAllPoints()
				pepe:SetPoint("CENTER", hero, "TOP", 0, 2)
				pepe:SetSize(26, 26)
				pepe:SetFrameLevel(heroFrame:GetFrameLevel() + 6)
				pepe:SetTemplate("Default")
				pepe:SetBackdropBorderColor(1, 0.82, 0)
				pepe.elvIcon = pepe:CreateTexture(nil, "ARTWORK")
				pepe.elvIcon:SetPoint("TOPLEFT", 1, -1)
				pepe.elvIcon:SetPoint("BOTTOMRIGHT", -1, 1)
				if hasPrimeArt then
					pepe.elvIcon:SetTexture(art.."Pepe")
					pepe.elvIcon:SetTexCoord(0.12, 0.88, 0.12, 0.88)
				else
					pepe.elvIcon:SetTexture("Interface\\Icons\\INV_Pet_Pepe")
					pepe.elvIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				end
			else
				for _, btn in ipairs({ pepe, items[6] }) do
					btn:HookScript("OnShow", HidePepe)
					HidePepe(btn)
				end
			end

			-- 5 кнопок слотов на схеме
			for _, b in ipairs(slotButtons) do
				b.elvOrigRegions = { b:GetRegions() }
				MaskOriginalRegions(b, b.lab)
				local sp = SPOTS[b.slot]
				b:ClearAllPoints()
				b:SetPoint("CENTER", board, "TOP", sp[1], -sp[2])
				b:SetSize(48, 48)
				b:SetTemplate("Default")
				b:SetBackdropColor(0.09, 0.09, 0.09, 0.90)

				b.elvIcon = b:CreateTexture(nil, "ARTWORK")
				b.elvIcon:SetPoint("TOPLEFT", 2, -2)
				b.elvIcon:SetPoint("BOTTOMRIGHT", -2, 2)

				b.elvPlus = b:CreateFontString(nil, "OVERLAY")
				b.elvPlus:FontTemplate(nil, 20, "OUTLINE")
				b.elvPlus:SetTextColor(0.60, 0.56, 0.45)
				b.elvPlus:SetPoint("CENTER", b, "CENTER", 0, 1)
				b.elvPlus:SetText("+")
				b.elvPlus:Hide()

				if b.lab then
					b.lab:FontTemplate(nil, 11)
					b.lab:SetTextColor(0.92, 0.90, 0.84)
					b.lab:ClearAllPoints()
					b.lab:SetPoint("TOP", b, "BOTTOM", 0, -4)
					b.lab:SetWidth(120)
					b.lab:SetJustifyH("CENTER")
				end

				b:HookScript("OnEnter", function(self)
					self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
					self:SetBackdropColor(0.16, 0.16, 0.16, 0.95)
				end)
				b:HookScript("OnLeave", function(self)
					if self.elvOccupied then
						self:SetBackdropBorderColor(1, 0.82, 0)
					else
						self:SetBackdropBorderColor(unpack(E.media.bordercolor))
					end
					self:SetBackdropColor(0.09, 0.09, 0.09, 0.90)
				end)
			end

			-- Подсказка («Выберите спутника, затем — его место»)
			local hintFS
			for _, r in ipairs({ content:GetRegions() }) do
				if r:GetObjectType() == "FontString" then
					hintFS = r
					r:FontTemplate(nil, 11.5)
					r:SetTextColor(1, 0.85, 0.35)
					r:ClearAllPoints()
					r:SetPoint("TOP", f, "TOP", 0, -318)
					r:SetSize(BOOK_W - 40, 20)
					r:SetJustifyH("CENTER")
				else
					r:SetAlpha(0)
				end
			end

			-- Кнопка настроек (шестерёнка) + меню настроек расположения
			local gearBtn = CreateFrame("Button", nil, chrome, "UIPanelButtonTemplate")
			gearBtn:SetSize(22, 22)
			gearBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -35)
			gearBtn:SetFrameLevel(chrome:GetFrameLevel() + 3)
			S:HandleButton(gearBtn)
			local gearIcon = gearBtn:CreateTexture(nil, "OVERLAY")
			gearIcon:SetSize(14, 14)
			gearIcon:SetPoint("CENTER", gearBtn, "CENTER", 0, 0)
			if hasPrimeArt then
				gearIcon:SetTexture("Interface\\AddOns\\PrimeMicroMenu\\Art\\UI\\PrimeCog")
			else
				gearIcon:SetTexture("Interface\\Icons\\Trade_Engineering")
				gearIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			end
			gearBtn:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				GameTooltip:SetText(tr("Настройки расположения", "Formation Settings"), 1, 0.82, 0)
				GameTooltip:Show()
			end)
			gearBtn:SetScript("OnLeave", function(self)
				if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
			end)

			local settingsMenu = CreateFrame("Frame", nil, f)
			settingsMenu:SetSize(200, 66)
			settingsMenu:SetPoint("TOPRIGHT", gearBtn, "BOTTOMRIGHT", 0, -4)
			settingsMenu:SetFrameStrata("DIALOG")
			settingsMenu:SetFrameLevel(20)
			settingsMenu:SetTemplate("Default")
			settingsMenu:SetBackdropColor(0.06, 0.06, 0.06, 0.97)
			settingsMenu:SetBackdropBorderColor(1, 0.82, 0)
			settingsMenu:EnableMouse(true)
			settingsMenu:Hide()

			local function makeSettingCheck(y, labelText, key)
				local cb = CreateFrame("CheckButton", nil, settingsMenu, "UICheckButtonTemplate")
				cb:SetSize(20, 20)
				cb:SetPoint("TOPLEFT", settingsMenu, "TOPLEFT", 8, -y)
				cb:SetFrameStrata("DIALOG")
				cb:SetFrameLevel(25)
				S:HandleCheckBox(cb)
				local lbl = cb:CreateFontString(nil, "OVERLAY")
				lbl:FontTemplate(nil, 11)
				lbl:SetTextColor(0.92, 0.92, 0.92)
				lbl:SetPoint("LEFT", cb, "RIGHT", 6, 0)
				lbl:SetText(labelText)
				cb:SetScript("OnClick", function(self)
					local cfg = GetDB()
					cfg[key] = not (self:GetChecked() and true or false)
					if refreshHero then refreshHero() end
				end)
				cb.sync = function(self)
					self:SetChecked(not GetDB()[key])
				end
				return cb
			end

			settingsMenu.cb3D = makeSettingCheck(8, tr("Объёмный портрет", "3D Portrait"), "flatCompass")
			settingsMenu.cbTurn = makeSettingCheck(34, tr("Поворот к позиции", "Turn toward slot"), "stillCompass")

			gearBtn:SetScript("OnClick", function()
				if settingsMenu:IsShown() then
					settingsMenu:Hide()
				else
					settingsMenu.cb3D:sync()
					settingsMenu.cbTurn:sync()
					settingsMenu:Show()
				end
			end)
			f:HookScript("OnHide", function() settingsMenu:Hide() end)

			-- Кнопка «По умолчанию» (items[8])
			local resetBtn = items[8]
			resetBtn.elvOrigRegions = { resetBtn:GetRegions() }
			if resetBtn.SetBackdrop then resetBtn:SetBackdrop(nil) end
			MaskOriginalRegions(resetBtn)
			S:HandleButton(resetBtn)
			resetBtn:ClearAllPoints()
			resetBtn:SetPoint("RIGHT", gearBtn, "LEFT", -6, 0)
			resetBtn:SetSize(112, 22)
			local rTxt = resetBtn:CreateFontString(nil, "OVERLAY")
			rTxt:FontTemplate(nil, 11)
			rTxt:SetTextColor(0.95, 0.92, 0.84)
			rTxt:SetPoint("CENTER", resetBtn, "CENTER", 0, 0)
			rTxt:SetText(tr("По умолчанию", "Default"))
			resetBtn.elvText = rTxt
			resetBtn:HookScript("OnEnter", function() rTxt:SetTextColor(1, 0.82, 0) end)
			resetBtn:HookScript("OnLeave", function() rTxt:SetTextColor(0.95, 0.92, 0.84) end)

			-- Карточки спутников (items[2..5] + items[6] Пепе)
			local lastRow = showPepe and 6 or 5
			local cardW = 124
			local cardGap = 8
			local totalCardsW = cardW * 4 + cardGap * 3
			local startX = math.floor((BOOK_W - totalCardsW) / 2)

			for i = 2, lastRow do
				local b = items[i]
				if b.bg then b.bg:SetAlpha(0) end
				if b.SetBackdrop then b:SetBackdrop(nil) end
				b.elvOrigRegions = { b:GetRegions() }
				MaskOriginalRegions(b)

				b:SetTemplate("Default")
				b:SetBackdropColor(0.09, 0.09, 0.09, 0.78)
				b:ClearAllPoints()

				local isPepeRow = (i == 6)
				if isPepeRow then
					b:SetPoint("TOPLEFT", f, "TOPLEFT", BOOK_W - 14 - 166, -460)
					b:SetSize(166, 50)
				else
					local idx = i - 2
					b:SetPoint("TOPLEFT", f, "TOPLEFT", startX + idx * (cardW + cardGap), -344)
					b:SetSize(cardW, 98)
				end

				local ih = CreateFrame("Frame", nil, b)
				ih:SetTemplate("Default")
				b.elvIconHolder = ih

				b.elvIcon = ih:CreateTexture(nil, "ARTWORK")
				b.elvIcon:SetPoint("TOPLEFT", 1, -1)
				b.elvIcon:SetPoint("BOTTOMRIGHT", -1, 1)
				if isPepeRow then
					ih:SetSize(34, 34)
					ih:SetPoint("LEFT", b, "LEFT", 8, 0)
					if hasPrimeArt then
						b.elvIcon:SetTexture(art.."Pepe")
						b.elvIcon:SetTexCoord(0.12, 0.88, 0.12, 0.88)
					else
						b.elvIcon:SetTexture("Interface\\Icons\\INV_Pet_Pepe")
						b.elvIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
					end
				else
					ih:SetSize(36, 36)
					ih:SetPoint("TOP", b, "TOP", 0, -7)
					if hasPrimeArt then
						b.elvIcon:SetTexture(art.."Roster")
						b.elvIcon:SetTexCoord((i - 2 + 0.06) / 4, (i - 1 - 0.06) / 4, 0.06, 0.94)
					else
						b.elvIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
						b.elvIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
					end
				end

				b.elvName = b:CreateFontString(nil, "OVERLAY")
				b.elvName:FontTemplate(nil, 11)
				b.elvName:SetTextColor(1, 0.96, 0.88)

				b.elvPlace = b:CreateFontString(nil, "OVERLAY")
				b.elvPlace:FontTemplate(nil, 10)
				b.elvPlace:SetTextColor(0.85, 0.78, 0.56)

				b.elvState = b:CreateFontString(nil, "OVERLAY")
				b.elvState:FontTemplate(nil, 9.5)

				if isPepeRow then
					b.elvName:SetPoint("TOPLEFT", ih, "TOPRIGHT", 8, 1)
					b.elvName:SetPoint("RIGHT", b, "RIGHT", -6, 0)
					b.elvName:SetJustifyH("LEFT")
					b.elvPlace:SetPoint("LEFT", ih, "RIGHT", 8, 0)
					b.elvPlace:SetPoint("RIGHT", b, "RIGHT", -6, 0)
					b.elvPlace:SetJustifyH("LEFT")
					b.elvState:SetPoint("BOTTOMLEFT", ih, "BOTTOMRIGHT", 8, -1)
					b.elvState:SetPoint("RIGHT", b, "RIGHT", -6, 0)
					b.elvState:SetJustifyH("LEFT")
				else
					b.elvName:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -47)
					b.elvName:SetPoint("TOPRIGHT", b, "TOPRIGHT", -4, -47)
					b.elvName:SetJustifyH("CENTER")
					b.elvPlace:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -64)
					b.elvPlace:SetPoint("TOPRIGHT", b, "TOPRIGHT", -4, -64)
					b.elvPlace:SetJustifyH("CENTER")
					b.elvState:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -79)
					b.elvState:SetPoint("TOPRIGHT", b, "TOPRIGHT", -4, -79)
					b.elvState:SetJustifyH("CENTER")
				end
			end

			-- Разделитель перед футером
			local footLine = chrome:CreateTexture(nil, "ARTWORK")
			footLine:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -451)
			footLine:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -451)
			footLine:SetHeight(1)
			footLine:SetTexture(blankTex)
			footLine:SetVertexColor(0.26, 0.26, 0.26, 0.8)

			-- Чекбокс (items[7])
			local check = items[7]
			check:ClearAllPoints()
			check:SetPoint("LEFT", f, "TOPLEFT", 16, -485)
			if S.HandleCheckBox then S:HandleCheckBox(check) end
			for _, r in ipairs({ check:GetRegions() }) do
				if r:GetObjectType() == "FontString" then
					r:FontTemplate(nil, 11)
					r:SetTextColor(0.90, 0.90, 0.90)
					r:SetWidth(showPepe and 310 or (BOOK_W - 66))
					r:SetHeight(42)
					r:SetJustifyH("LEFT")
					r:SetJustifyV("MIDDLE")
					if r.SetWordWrap then r:SetWordWrap(true) end
				end
			end

			local function PaintState()
				if not f:IsVisible() then return end
				local st = PrimeRetinueUI and PrimeRetinueUI.State and PrimeRetinueUI.State() or {}
				local occupied = 0

				MaskOriginalRegions(resetBtn)
				if showPepe then MaskOriginalRegions(pepe) else HidePepe(pepe); HidePepe(items[6]) end

				for _, b in ipairs(slotButtons) do
					MaskOriginalRegions(b, b.lab)
					local kind = b.kind
					local faceName = kind and (kind ~= 4 or showPepe) and (not st.known or st.known[kind] ~= false) and FACES[kind] or nil
					if faceName then
						occupied = occupied + 1
						b.elvOccupied = true
						b.elvPlus:Hide()
						if hasPrimeArt then
							b.elvIcon:SetTexture(art..faceName)
							b.elvIcon:SetTexCoord(0.12, 0.88, 0.12, 0.88)
						else
							b.elvIcon:SetTexture("Interface\\Icons\\Ability_Hunter_Pet_Wolf")
							b.elvIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
						end
						b.elvIcon:Show()
						b:SetBackdropBorderColor(1, 0.82, 0)
					else
						b.elvOccupied = false
						b.elvIcon:Hide()
						b.elvPlus:Show()
						b:SetBackdropBorderColor(unpack(E.media.bordercolor))
					end
					if b.lab then b.lab:SetTextColor(0.92, 0.90, 0.84) end
				end

				countText:SetText(tr("Занято мест   ", "Occupied slots   ")..occupied.." / 5")

				local hintTxt = hintFS and hintFS:GetText() or ""
				for i = 2, lastRow do
					local b = items[i]
					MaskOriginalRegions(b)
					local nm = (b.name and b.name:GetText()) or ""
					b.elvName:SetText(nm)
					local locked = st.known and st.known[ORDER[i - 1]] == false
					local pl = locked and (st.got and tr("Вне схемы", "Not placed") or tr("Нет данных", "No data")) or (b.place and b.place:GetText()) or ""
					b.elvPlace:SetText(pl)
					local rawSt = ((b.status and b.status:GetText()) or ""):gsub("^%s*—%s*", "")
					b.elvState:SetText(rawSt)

					local isNear = rawSt:find("Рядом", 1, true) ~= nil and rawSt:find("Нет", 1, true) == nil
					if isNear then
						b.elvState:SetTextColor(0.38, 0.90, 0.45)
					else
						b.elvState:SetTextColor(0.58, 0.58, 0.58)
					end

					b.elvIcon:SetDesaturated(locked and true or false)
					b.elvIcon:SetAlpha(locked and 0.55 or 1)

					local picked = (nm ~= "" and hintTxt:find(nm, 1, true) ~= nil)
					b.elvPicked = picked
					if picked then
						b:SetBackdropColor(0.16, 0.14, 0.09, 0.95)
						b:SetBackdropBorderColor(1, 0.82, 0)
						b.elvIconHolder:SetBackdropBorderColor(1, 0.82, 0)
						b.elvName:SetTextColor(1, 0.82, 0)
					elseif b.elvHover then
						b:SetBackdropColor(0.15, 0.15, 0.15, 0.90)
						b:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
						b.elvIconHolder:SetBackdropBorderColor(unpack(E.media.bordercolor))
						b.elvName:SetTextColor(1, 0.96, 0.88)
					else
						b:SetBackdropColor(0.09, 0.09, 0.09, 0.78)
						b:SetBackdropBorderColor(unpack(E.media.bordercolor))
						b.elvIconHolder:SetBackdropBorderColor(unpack(E.media.bordercolor))
						b.elvName:SetTextColor(locked and 0.62 or 1, locked and 0.62 or 0.96, locked and 0.62 or 0.88)
					end
				end
			end

			local repaintFrame = CreateFrame("Frame")
			repaintFrame:Hide()
			repaintFrame:SetScript("OnUpdate", function(self)
				self:Hide()
				PaintState()
			end)
			local function QueuePaint()
				repaintFrame:Show()
			end

			for i = 2, lastRow do
				local b = items[i]
				for _, fs in ipairs({ b.place, b.name, b.status }) do
					if fs then hooksecurefunc(fs, "SetText", QueuePaint) end
				end
				b:HookScript("OnEnter", function(self) self.elvHover = true; QueuePaint() end)
				b:HookScript("OnLeave", function(self) self.elvHover = nil; QueuePaint() end)
				b:HookScript("OnHide", function(self) self.elvHover = nil end)
				b:HookScript("OnClick", QueuePaint)
			end
			for _, b in ipairs(slotButtons) do
				b:HookScript("OnClick", QueuePaint)
			end
			resetBtn:HookScript("OnClick", QueuePaint)
			f:HookScript("OnShow", QueuePaint)
			f:HookScript("OnHide", function()
				settingsMenu:Hide()
				if SpellBookFrame.TitleText then SpellBookFrame.TitleText:SetAlpha(1) end
				if SpellBookCloseButton then SpellBookCloseButton:SetAlpha(1); SpellBookCloseButton:EnableMouse(true) end
				if SpellBookPageText then SpellBookPageText:SetAlpha(1) end
				if SpellBookFrame and SpellBookFrame:IsShown() and type(_G.SpellBookFrame_Update) == "function" then
					_G.SpellBookFrame_Update()
				end
			end)

			f.elvPaintRetinue = PaintState
			f.elvRetinueSetup = true
		end

		if f.elvPaintRetinue then f.elvPaintRetinue() end
	end

	local updater = CreateFrame("Frame")
	updater:Hide()
	updater:SetScript("OnUpdate", function(self)
		self:Hide()
		SkinRetinueFrame()
	end)

	local function ScheduleSkin()
		SkinRetinueFrame()
		updater:Show()
	end

	local function HookRetinue()
		local f = _G.PrimeRetinueFrame
		if f and not f.elvRetinueHooked then
			f.elvRetinueHooked = true
			f:HookScript("OnShow", ScheduleSkin)
		end
		if _G.PrimeRetinueTab and not _G.PrimeRetinueTab.elvRetinueTabHooked then
			_G.PrimeRetinueTab.elvRetinueTabHooked = true
			_G.PrimeRetinueTab:HookScript("OnClick", ScheduleSkin)
		end
	end

	if _G.PrimeRetinueUI and type(_G.PrimeRetinueUI.Open) == "function" then
		hooksecurefunc(_G.PrimeRetinueUI, "Open", function()
			HookRetinue()
			ScheduleSkin()
		end)
	end
	SpellBookFrame:HookScript("OnShow", function()
		HookRetinue()
		ScheduleSkin()
	end)
	if type(_G.SpellBookFrame_Update) == "function" then
		hooksecurefunc("SpellBookFrame_Update", function()
			HookRetinue()
			ScheduleSkin()
		end)
	end
	HookRetinue()
end

S:AddCallback("PrimeRetinue", LoadPrimeRetinue)
