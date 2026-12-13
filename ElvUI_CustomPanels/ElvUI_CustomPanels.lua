local E, L, V, P, G = unpack(ElvUI)
local EP = LibStub("LibElvUIPlugin-1.0", true)
local mod = E:NewModule('CustomPanels', 'AceEvent-3.0')

local pluginName = "ElvUI_CustomPanels"
mod.createdPanels = {}

-- Значения по умолчанию для профиля ElvUI
P['customPanels'] = {
	['panels'] = {},
}

local defaultPanelSettings = {
	enable = true,
	name = "Новая панель",
	width = 200,
	height = 100,
	strata = "BACKGROUND",
	level = 1,
	clickthrough = false,
	color = { r = 0.1, g = 0.1, b = 0.1, a = 0.8 },
	texture = "",
	template = "Transparent",
}

-- =========================================================
-- Прямой хук меню: гарантированный вывод текста на кнопку
-- =========================================================
local isDropDownHooked = false
local function HookDropDownMenu()
	if isDropDownHooked then return end
	isDropDownHooked = true

	if type(hooksecurefunc) == "function" then
		hooksecurefunc("UIDropDownMenu_AddButton", function(info, level)
			if info and (info.value == "CUSTOMPANELS" or info.text == "CUSTOMPANELS") then
				level = level or 1
				local listFrame = _G["DropDownList"..level]
				if listFrame and listFrame.numButtons then
					local btnName = "DropDownList"..level.."Button"..listFrame.numButtons
					local btn = _G[btnName]
					if btn then
						btn:SetText("Кастомные панели")
						local text = _G[btnName.."NormalText"]
						if text then
							text:SetText("Кастомные панели")
						end
					end
				end
			end
		end)

		-- При категории задает текст на заголовке самого меню
		hooksecurefunc("UIDropDownMenu_SetSelectedValue", function(frame, value)
			if value == "CUSTOMPANELS" and frame then
				UIDropDownMenu_SetText(frame, "Кастомные панели")
			end
		end)
	end
end

-- Включает хуки сразу при загрузке
HookDropDownMenu()

-- =========================================================
-- Регистрация категории в меню /moveui
-- =========================================================
local function RegisterMoverCategory()
	local categoryText = "Кастомные панели"
	HookDropDownMenu()

	-- 1. Регистрация в AceLocale-3.0
	local AceLocale = LibStub and LibStub("AceLocale-3.0", true)
	if AceLocale then
		local gameLocale = GetLocale()
		pcall(function()
			local L_reg = AceLocale:NewLocale("ElvUI", gameLocale, true, true)
			if L_reg then L_reg["CUSTOMPANELS"] = categoryText end
		end)
		pcall(function()
			local L_ru = AceLocale:NewLocale("ElvUI", "ruRU", true, true)
			if L_ru then L_ru["CUSTOMPANELS"] = categoryText end
		end)
		pcall(function()
			local L_en = AceLocale:NewLocale("ElvUI", "enUS", true, true)
			if L_en then L_en["CUSTOMPANELS"] = categoryText end
		end)

		if AceLocale.apps and AceLocale.apps["ElvUI"] then
			for _, tab in pairs(AceLocale.apps["ElvUI"]) do
				if type(tab) == "table" then
					tab["CUSTOMPANELS"] = categoryText
				end
			end
		end
	end

	-- 2. Регистрация в глобальных таблицах ElvUI
	if L then
		pcall(function() rawset(L, "CUSTOMPANELS", categoryText) end)
		pcall(function() L["CUSTOMPANELS"] = categoryText end)
	end
	if E.L then
		pcall(function() rawset(E.L, "CUSTOMPANELS", categoryText) end)
		pcall(function() E.L["CUSTOMPANELS"] = categoryText end)
	end

	-- 3. Дополнительные таблицы ElvUI для режимов фиксаторов
	E.ConfigModeLocalized = E.ConfigModeLocalized or {}
	E.ConfigModeLocalized["CUSTOMPANELS"] = categoryText

	E.StringMode = E.StringMode or {}
	E.StringMode["CUSTOMPANELS"] = categoryText

	E.ConfigModeData = E.ConfigModeData or {}
	E.ConfigModeData["CUSTOMPANELS"] = E.ConfigModeData["CUSTOMPANELS"] or {}

	-- 4. Добавляет ключ в список категорий /moveui
	if E.ConfigModeLayouts then
		local exists = false
		for _, mode in pairs(E.ConfigModeLayouts) do
			if mode == "CUSTOMPANELS" then
				exists = true
				break
			end
		end
		if not exists then
			tinsert(E.ConfigModeLayouts, "CUSTOMPANELS")
		end
	end
end

-- =========================================================
-- Открытие настроек выбранной панели по ПКМ
-- =========================================================
local function OpenPanelOptions(panelID)
	mod.selectedPanel = panelID

	if E.ToggleOptionsUI then
		E:ToggleOptionsUI("CustomPanels")
	elseif E.ToggleConfig then
		E:ToggleConfig()
	end

	local timerFrame = CreateFrame("Frame")
	local elapsed = 0
	timerFrame:SetScript("OnUpdate", function(self, inc)
		elapsed = elapsed + inc
		if elapsed >= 0.15 then
			self:SetScript("OnUpdate", nil)
			local ACD = LibStub and LibStub("AceConfigDialog-3.0", true)
			if ACD then
				ACD:SelectGroup("ElvUI", "CustomPanels")
			end
		end
	end)
end

-- =========================================================
-- Создание / обновление виджета панели
-- =========================================================
function mod:CreateOrUpdatePanel(panelID)
	if not E.db or not E.db.customPanels or not E.db.customPanels.panels then return end
	local db = E.db.customPanels.panels[panelID]
	if not db then return end

	local f = mod.createdPanels[panelID]
	if not f then
		f = CreateFrame("Frame", "ElvUI_CustomPanel_"..panelID, E.UIParent)
		f:SetPoint("CENTER", E.UIParent, "CENTER", 0, 0)
		f:SetSize(db.width or 200, db.height or 100)
		mod.createdPanels[panelID] = f

		-- Текстура фона
		f.bg = f:CreateTexture(nil, "BACKGROUND")
		f.bg:SetAllPoints(f)

		-- Регистрирует категорию и создает фиксатор для /moveui
		RegisterMoverCategory()
		local moverName = "CustomPanelMover_"..panelID
		E:CreateMover(f, moverName, db.name or ("Панель "..panelID), nil, nil, nil, "ALL,CUSTOMPANELS", nil, "CustomPanels")
	end

	local moverName = "CustomPanelMover_"..panelID
	local mover = E.CreatedMovers and E.CreatedMovers[moverName]

	E.DisabledMovers = E.DisabledMovers or {}

	if not db.enable then
		f:Hide()
		E.DisabledMovers[moverName] = true
		if mover and type(mover.Hide) == "function" then
			mover:Hide()
		elseif _G[moverName] and type(_G[moverName].Hide) == "function" then
			_G[moverName]:Hide()
		end
		return
	else
		f:Show()
		E.DisabledMovers[moverName] = nil
	end

	-- Безопасная обработка правого клика по фиксатору
	if mover then
		mover.configTable = "CustomPanels"
		if not mover.hasCustomHook then
			mover.hasCustomHook = true
			local function SelectThisPanel(self, button)
				if button == "RightButton" then
					mod.selectedPanel = panelID
					if LibStub then
						local ACR = LibStub("AceConfigRegistry-3.0", true)
						if ACR then
							pcall(function() ACR:NotifyChange("ElvUI") end)
						end
					end
					OpenPanelOptions(panelID)
				end
			end

			if type(mover.HookScript) == "function" then
				pcall(function() mover:HookScript("OnMouseDown", SelectThisPanel) end)
			elseif type(mover.SetScript) == "function" then
				local oldScript = nil
				if type(mover.GetScript) == "function" then
					pcall(function() oldScript = mover:GetScript("OnMouseDown") end)
				end
				pcall(function()
					mover:SetScript("OnMouseDown", function(self, button, ...)
						if oldScript then pcall(oldScript, self, button, ...) end
						SelectThisPanel(self, button)
					end)
				end)
			end
		end
	end

	-- Размеры и слои
	f:SetSize(db.width or 200, db.height or 100)
	f:SetFrameStrata(db.strata or "BACKGROUND")
	f:SetFrameLevel(db.level or 1)

	-- Шаблон фона / границ ElvUI
	if f.SetTemplate and db.template and db.template ~= "NoBackdrop" then
		f:SetTemplate(db.template)
	else
		f:SetBackdrop(nil)
	end

	-- Цвет или текстура
	if db.texture and db.texture ~= "" then
		f.bg:SetTexture(db.texture)
		f.bg:SetAllPoints(f)
		f.bg:SetVertexColor(1, 1, 1, 1)
	else
		f.bg:SetTexture(E.media and E.media.blankTex or "Interface\\BUTTONS\\WHITE8X8")
		f.bg:SetAllPoints(f)
		local c = db.color or defaultPanelSettings.color
		f.bg:SetVertexColor(c.r or 0.1, c.g or 0.1, c.b or 0.1, c.a or 0.8)
	end

	-- Клики
	f:EnableMouse(not db.clickthrough)

	-- Текст на фиксаторе
	if mover and mover.text and mover.text.SetText then
		mover.text:SetText(db.name or ("Панель "..panelID))
	end
end

-- Обновляет все панели
function mod:UpdateAllPanels()
	if not E.db or not E.db.customPanels or not E.db.customPanels.panels then return end
	for id, _ in pairs(E.db.customPanels.panels) do
		self:CreateOrUpdatePanel(id)
	end
end

-- =========================================================
-- Настройки в меню ElvUI
-- =========================================================
function mod.InsertOptions()
	RegisterMoverCategory()

	if not E.Options or not E.Options.args then return end

	E.Options.args.CustomPanels = {
		order = 100,
		type = 'group',
		name = '|cff00a8ffКастомные панели|r',
		args = {
			header = {
				order = 1,
				type = 'header',
				name = 'Управление кастомными подложками и рамками',
			},
			createGroup = {
				order = 2,
				type = 'group',
				name = 'Создание новой панели',
				guiInline = true,
				args = {
					newPanelName = {
						order = 1,
						type = 'input',
						name = 'Название панели',
						get = function() return mod.newPanelName or "" end,
						set = function(_, val) mod.newPanelName = val end,
					},
					createBtn = {
						order = 2,
						type = 'execute',
						name = 'Создать панель',
						func = function()
							local name = mod.newPanelName
							if not name or name == "" then name = "Новая панель" end
							local id = tostring(time())

							if not E.db.customPanels then E.db.customPanels = { panels = {} } end
							if not E.db.customPanels.panels then E.db.customPanels.panels = {} end

							E.db.customPanels.panels[id] = CopyTable(defaultPanelSettings)
							E.db.customPanels.panels[id].name = name

							mod.newPanelName = ""
							mod.selectedPanel = id
							mod:CreateOrUpdatePanel(id)

							local ACR = LibStub and LibStub("AceConfigRegistry-3.0", true)
							if ACR then ACR:NotifyChange("ElvUI") end
						end,
					},
				},
			},
			panelsList = {
				order = 3,
				type = 'group',
				name = 'Список созданных панелей',
				guiInline = true,
				args = {
					selectPanel = {
						order = 1,
						type = 'select',
						name = 'Выберите панель для настройки',
						values = function()
							local list = {}
							if E.db.customPanels and E.db.customPanels.panels then
								for id, p in pairs(E.db.customPanels.panels) do
									list[id] = p.name or ("Панель "..id)
								end
							end
							return list
						end,
						get = function() return mod.selectedPanel end,
						set = function(_, val) mod.selectedPanel = val end,
					},
					deleteBtn = {
						order = 2,
						type = 'execute',
						name = 'Удалить выбранную панель',
						disabled = function() return not mod.selectedPanel end,
						func = function()
							local id = mod.selectedPanel
							if id and E.db.customPanels.panels[id] then
								E.db.customPanels.panels[id] = nil
								if mod.createdPanels[id] then
									if type(mod.createdPanels[id].Hide) == "function" then
										pcall(function() mod.createdPanels[id]:Hide() end)
									end
									mod.createdPanels[id] = nil
								end

								local moverName = "CustomPanelMover_"..id
								if E.DisableMover then
									pcall(function() E:DisableMover(moverName) end)
								end
								if E.DisabledMovers then
									E.DisabledMovers[moverName] = true
								end

								local moverFrame = _G[moverName]
								if moverFrame and type(moverFrame.Hide) == "function" then
									pcall(function() moverFrame:Hide() end)
								end

								if E.CreatedMovers then
									local m = E.CreatedMovers[moverName]
									if m then
										if type(m) == "table" or type(m) == "userdata" then
											if type(m.Hide) == "function" then
												pcall(function() m:Hide() end)
											end
											if type(m) == "table" and m.mover and type(m.mover.Hide) == "function" then
												pcall(function() m.mover:Hide() end)
											end
										end
									end
									E.CreatedMovers[moverName] = nil
								end

								mod.selectedPanel = nil

								local ACR = LibStub and LibStub("AceConfigRegistry-3.0", true)
								if ACR then ACR:NotifyChange("ElvUI") end
							end
						end,
					},
				},
			},
			panelSettings = {
				order = 4,
				type = 'group',
				name = 'Настройки выбранной панели',
				guiInline = true,
				hidden = function() return not mod.selectedPanel or not E.db.customPanels.panels[mod.selectedPanel] end,
				args = {
					enable = {
						order = 1,
						type = 'toggle',
						name = 'Включить панель',
						get = function() return E.db.customPanels.panels[mod.selectedPanel].enable end,
						set = function(_, val)
							E.db.customPanels.panels[mod.selectedPanel].enable = val
							mod:CreateOrUpdatePanel(mod.selectedPanel)
						end,
					},
					name = {
						order = 2,
						type = 'input',
						name = 'Переименовать',
						get = function() return E.db.customPanels.panels[mod.selectedPanel].name end,
						set = function(_, val)
							E.db.customPanels.panels[mod.selectedPanel].name = val
							mod:CreateOrUpdatePanel(mod.selectedPanel)
						end,
					},
					width = {
						order = 3,
						type = 'range',
						name = 'Ширина',
						min = 10, max = 2000, step = 1,
						get = function() return E.db.customPanels.panels[mod.selectedPanel].width end,
						set = function(_, val)
							E.db.customPanels.panels[mod.selectedPanel].width = val
							mod:CreateOrUpdatePanel(mod.selectedPanel)
						end,
					},
					height = {
						order = 4,
						type = 'range',
						name = 'Высота',
						min = 10, max = 2000, step = 1,
						get = function() return E.db.customPanels.panels[mod.selectedPanel].height end,
						set = function(_, val)
							E.db.customPanels.panels[mod.selectedPanel].height = val
							mod:CreateOrUpdatePanel(mod.selectedPanel)
						end,
					},
					template = {
						order = 5,
						type = 'select',
						name = 'Шаблон ElvUI',
						values = {
							['Transparent'] = 'Прозрачный (Transparent)',
							['Default'] = 'Стандартный (Default)',
							['NoBackdrop'] = 'Без фона (NoBackdrop)',
						},
						get = function() return E.db.customPanels.panels[mod.selectedPanel].template end,
						set = function(_, val)
							E.db.customPanels.panels[mod.selectedPanel].template = val
							mod:CreateOrUpdatePanel(mod.selectedPanel)
						end,
					},
					color = {
						order = 6,
						type = 'color',
						name = 'Цвет и прозрачность фона',
						hasAlpha = true,
						get = function()
							local c = E.db.customPanels.panels[mod.selectedPanel].color
							return c.r, c.g, c.b, c.a
						end,
						set = function(_, r, g, b, a)
							E.db.customPanels.panels[mod.selectedPanel].color = { r = r, g = g, b = b, a = a }
							mod:CreateOrUpdatePanel(mod.selectedPanel)
						end,
					},
					strata = {
						order = 7,
						type = 'select',
						name = 'Слой отрисовки (Strata)',
						values = {
							['BACKGROUND'] = 'BACKGROUND (Самый задний)',
							['LOW'] = 'LOW (Низкий)',
							['MEDIUM'] = 'MEDIUM (Средний)',
							['HIGH'] = 'HIGH (Высокий)',
							['DIALOG'] = 'DIALOG (Поверх окон)',
						},
						get = function() return E.db.customPanels.panels[mod.selectedPanel].strata end,
						set = function(_, val)
							E.db.customPanels.panels[mod.selectedPanel].strata = val
							mod:CreateOrUpdatePanel(mod.selectedPanel)
						end,
					},
					clickthrough = {
						order = 8,
						type = 'toggle',
						name = 'Сквозной клик (Clickthrough)',
						desc = 'Клики мыши будут проходить сквозь панель',
						get = function() return E.db.customPanels.panels[mod.selectedPanel].clickthrough end,
						set = function(_, val)
							E.db.customPanels.panels[mod.selectedPanel].clickthrough = val
							mod:CreateOrUpdatePanel(mod.selectedPanel)
						end,
					},
					texture = {
						order = 9,
						type = 'input',
						name = 'Своя текстура (Путь)',
						desc = 'Например: Interface\\DialogFrame\\UI-DialogBox-Background или оставьте пустым',
						width = 'full',
						get = function() return E.db.customPanels.panels[mod.selectedPanel].texture end,
						set = function(_, val)
							E.db.customPanels.panels[mod.selectedPanel].texture = val
							mod:CreateOrUpdatePanel(mod.selectedPanel)
						end,
					},
				},
			},
		},
	}
end

-- =========================================================
-- Инициализация плагина
-- =========================================================
function mod:Initialize()
	RegisterMoverCategory()
	self:UpdateAllPanels()

	if EP then
		EP:RegisterPlugin(pluginName, self.InsertOptions)
	end
end

E:RegisterModule(mod:GetName())