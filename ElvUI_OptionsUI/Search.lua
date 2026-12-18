local E, _, V, P, G = unpack(ElvUI)
local C, L = unpack(E.Config)
local ACH = E.Libs.ACH

local gsub = gsub
local wipe = wipe
local next = next
local type = type
local pcall = pcall
local pairs = pairs
local ipairs = ipairs
local gmatch = gmatch
local tinsert = tinsert
local strfind = strfind
local strjoin = strjoin
local strlower = strlower
local strmatch = strmatch
local strsplit = strsplit

local start = 100
local depth = start + 2
local inline = depth - 1
local results, entries = {}, {}
local sep = ' |cFF888888>|r '

local blockOption = {
	filters = true,
	info = true,
	plugins = true,
	search = true,
	tagGroup = true,
	modulecontrol = true,
	profiles = true
}

local typeInvalid = {
	description = true,
	header = true
}

local typeValue = {
	multiselect = true,
	select = true,
}

local nameIndex = {
	[L["General"]] = 1,
	[L["Global"]] = 0
}

E.Options.args.search = ACH:Group(L["Search"], nil, 4)
local Search = E.Options.args.search.args

function C:Search_DisplayResults(groups, section)
	if groups.entries then
		groups.entries.section = section
	end

	local index = groups.index or start
	groups.index = nil

	for name, group in pairs(groups) do
		if name ~= 'entries' then
			local sub = ACH:Group(name, nil, nameIndex[name] or index, 'tab')
			sub.inline = index == inline
			section[name] = sub

			C:Search_DisplayResults(group, sub.args)
		end
	end

	if groups.entries then
		C:Search_DisplayButtons(groups.entries)
	end
end

function C:Search_ButtonFunc()
	if self.option then
		E.Libs.AceConfigDialog:SelectGroup('ElvUI', strsplit(',', self.option.location))
	end
end

function C:Search_DisplayButtons(buttons)
	local section = buttons.section
	buttons.section = nil

	for _, data in next, buttons do
		local button = ACH:Execute(data.clean, nil, nil, C.Search_ButtonFunc, nil, nil, 1.5)
		button.location = data.location
		section[data.name] = button
	end
end

function C:Search_AddButton(location, name)
	local group, index, clean = results, start, name
	for groupName in gmatch(name, '(.-)'..sep) do
		if index > depth then break end

		-- button name
		clean = gsub(clean, '^' .. E:EscapeString(groupName) .. sep, '')

		-- sub groups
		if not group[groupName] then group[groupName] = { index = index } end
		group = group[groupName]

		index = index + 1
	end

	-- sub buttons
	local count, entry = (entries.count or 0) + 1, { name = name, clean = clean, location = location }
	entries.count, entries[count] = count, entry

	-- linking
	if not group.entries then group.entries = {} end
	group.entries[count] = entry
end

local WHATS_NEW_TEXT = table.concat({
	"|cff1784d1• Современное окно настроек (/ec) из актуального ElvUI|r",
	"  Перенесён обновлённый интерфейс настроек: левая панель разделов с прокруткой, отдельная секция плагинов, верхняя панель быстрых действий, живой поиск по всем опциям, фирменный двухцветный логотип с динамическим акцентным цветом и обновлённые скины всех виджетов.",
	"",
	"|cff1784d1• Импорт профилей с Wago.io (!E1! и !E2!)|r",
	"  Встроен универсальный декодер профилей актуального ElvUI (форматы !E1! LibDeflate и новейший !E2! CBOR) с автоматической адаптацией под WoW Prime 3.3.5a: перевод тегов с валидацией, конвертация панелей команд, аур, чата, инфо-текстов, перенос рейдовых рамок (raid1/raid3), пересчёт якорей с сохранением элементов WoW Prime и безопасный фоллбэк шрифтов/текстур.",
	"",
	"|cff1784d1• Свои тексты из тегов на неймплейтах и новые теги|r",
	"  В каждом типе индикаторов здоровья (Вражеский/Союзный НИП и Игрок) появилась вкладка «Свои тексты» — произвольные текстовые слои из тегов ElvUI ([namecolor], [health:percent], [threat:percent], [cast:name], [paragon], [name:ilvl] и др.). Добавлены новые теги ([absorbs], [incomingheals], [faction:icon], [leader], [targetnamecolor] и др.), описания тегов и исправлена работа ElvUI_CustomTags.",
	"",
	"|cff1784d1• Свободное перемещение всех окон (Alt + ЛКМ / Alt + ПКМ)|r",
	"  В разделе «Общие → Улучшения Blizzard UI» добавлена опция перемещения любых окон интерфейса (Персонаж, Гильдия, Поиск подземелий, Аукцион, Книга заклинаний, Почта, Магазин и др.) зажав Alt + ЛКМ, с сохранением позиций и возвратом на место по Alt + ПКМ.",
	"",
	"|cff1784d1• Новый стартовый макет и мастер установки|r",
	"  Переработана стартовая раскладка для новых игроков и новых профилей (ровная сетка без наложений, 3 ряда панелей команд, Парагон, панель черепа, микроменю под миникартой, компактные чаты и симметричные рамки). Уже существующие профили игроков сохраняются без изменений.",
	"",
	"|cff1784d1• Новые скины кастомных окон WoW Prime|r",
	"  Добавлен полноценный скин обновлённого окна гильдии (включая вкладки, детали участника с вкладом опыта и покупку опыта), а также стилизованы и выровнены нижние вкладки окна «Поиск подземелий» («Подземелье», «Эпохальный», «Испытание волн»).",
	"",
	"|cff1784d1• 34 новых инфо-текста (DataTexts), рамки юнитов и медиа|r",
	"  Добавлены Item Level (под WoW Prime), Валюта, Наборы экипировки, Сложность, Индикатор боя, Дата, Опыт, Репутация, Задания, Локация, Почта, Микро-меню, Скорость передвижения, Звук/Громкость и полный набор характеристик. На рамке игрока доступны Energy/Mana Regen Tick и PowerCostDisplay. Подключены LibDispel, LibCustomGlow-1.0, шрифт Magistral и текстура HealBot 14.",
	"",
	"|cff1784d1• Таймеры для TellMeWhen и исправления|r",
	"  Таймеры восстановления ElvUI автоматически работают на иконках TellMeWhen (если отключён OmniCC). Исправлены ошибки ElvUI_AddOnSkins для TellMeWhen 3.0.3 и ChatBar, ошибки примерочной и тегов, обновлены ссылки поддержки и список благодарностей.",
}, "\n")

function C:Search_AddResults(whatsNew)
	wipe(results)
	wipe(entries)

	if whatsNew then
		local title = format("%s — ElvUI %s (%s)", L["Whats New"], E.version or "16.04", E.primeDate or "18.12.2026")
		Search.whatsNewHeader = {
			order = 1,
			type = 'header',
			name = title,
		}
		Search.whatsNewDesc = {
			order = 2,
			type = 'description',
			fontSize = 'medium',
			name = WHATS_NEW_TEXT,
		}
		if next(C.SearchCache) then
			Search.whatsNewLinksHeader = {
				order = 50,
				type = 'header',
				name = L["Shortcuts"],
			}
		end
	end

	for location, names in pairs(C.SearchCache) do
		if type(names) == 'table' then
			for _, name in ipairs(names) do
				C:Search_AddButton(location, name)
			end
		else
			C:Search_AddButton(location, names)
		end
	end

	C:Search_DisplayResults(results, Search)
end

function C:Search_ClearResults()
	wipe(C.SearchCache)
	wipe(Search)

	C.SearchText = ''
end

function C:Search_FindText(text, whatsNew)
	if whatsNew then
		return strfind(text, E.NewSign, nil, true)
	else
		return strfind(strlower(E:StripString(text)), C.SearchText, nil, true)
	end
end

function C:Search_GetReturn(value, ...)
	if type(value) == 'function' then
		local success, arg1 = pcall(value, ...)
		if success then
			return arg1
		end
	else
		return value
	end
end

-- если hidden задан функцией, поиск показывает опцию:
-- доступа к её info-таблице нет
function C:Search_IsHidden(info)
	if type(info.hidden) == 'boolean' then
		return info.hidden
	end
end

function C:Search_Config(tbl, loc, locName, whatsNew)
	if not whatsNew and C.SearchText == '' then return end

	for option, infoTable in pairs(tbl or E.Options.args) do
		if not blockOption[option] and (whatsNew or not (typeInvalid[infoTable.type] or C:Search_IsHidden(infoTable))) then
			local location, locationName = loc and (infoTable.type == 'group' and not infoTable.inline and strjoin(',', loc, option) or loc) or option
			local name = C:Search_GetReturn(infoTable.name, option)
			if type(name) == 'string' then -- bad apples
				locationName = locName and (strmatch(name, '%S+') and strjoin(sep, locName, name) or locName) or name
				if C:Search_FindText(name, whatsNew) then
					if not C.SearchCache[location] then
						C.SearchCache[location] = locationName
					elseif type(C.SearchCache[location]) == 'table' then
						tinsert(C.SearchCache[location], locationName)
					else
						C.SearchCache[location] = { C.SearchCache[location], locationName }
					end
				else
					local values = (typeValue[infoTable.type] and not infoTable.dialogControl) and C:Search_GetReturn(infoTable.values, option)
					if values then
						for _, subName in next, values do
							if type(subName) == 'string' and C:Search_FindText(subName, whatsNew) then
								C.SearchCache[location] = locationName
								break -- only need one
							end
						end
					end
				end
			end

			-- process objects (sometimes without a locationName)
			if type(infoTable) == 'table' and infoTable.args then
				C:Search_Config(infoTable.args, location, locationName, whatsNew)
			end
		end
	end
end
