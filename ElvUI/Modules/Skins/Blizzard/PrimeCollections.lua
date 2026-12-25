local E, L, V, P, G = unpack(select(2, ...))
local S = E and E.GetModule and E:GetModule("Skins")
if not S then return end

local _G = _G
local ipairs, pairs, select, unpack = ipairs, pairs, select, unpack

local function SkinsEnabled()
	local priv = E.private or {}
	local skins = priv.skins or {}
	local blizz = skins.blizzard or {}
	if skins.enable == false or blizz.enable == false then return false end
	return true
end

local function AllStrip(self)
	if not self then return end
	for _, key in ipairs({ "TopLeft", "TopRight", "BottomLeft", "BottomRight", "TopMiddle", "MiddleLeft", "MiddleRight", "BottomMiddle", "MiddleMiddle" }) do
		if self[key] and self[key].Hide then self[key]:Hide() end
	end
end

-- На WoW Prime у аккаунтных маунтов может отсутствовать colorData, из-за чего падает поиск в MountJournal
local function FixMountSearchPalettes()
	if type(_G.COLLECTION_MOUNTDATA) ~= "table" then return end
	for _, entry in ipairs(_G.COLLECTION_MOUNTDATA) do
		if type(entry) == "table" and entry.colorData == nil then
			entry.colorData = {}
		end
	end
end

-- На WoW Prime у кнопок вращения ModelScene нет встроенных обработчиков OnMouseDown/OnClick — подключаем плавное вращение кнопками и мышью
local function WireModelSceneRotation(scene)
	if not (scene and scene.GetFacing and scene.SetFacing) or scene.elvColRotWired then return end
	scene.elvColRotWired = true

	local name = scene.GetName and scene:GetName()
	local function bindBtn(key, sign)
		local btn = scene[key] or (name and _G[name..key])
		if not btn or btn:GetScript("OnMouseDown") or btn:GetScript("OnClick") then return end
		local driver = CreateFrame("Frame", nil, btn)
		local function turn(a)
			scene:SetFacing(((scene:GetFacing() or 0) + sign * a) % (2 * math.pi))
		end
		local function stop() driver:SetScript("OnUpdate", nil) end
		local function hold(_, elapsed)
			if not IsMouseButtonDown("LeftButton") then stop(); return end
			turn(math.min(0.1, elapsed) * 2.2)
		end
		btn:SetScript("OnMouseDown", function(_, mouse)
			if mouse == "LeftButton" then
				turn(math.pi / 12)
				driver:SetScript("OnUpdate", hold)
			end
		end)
		btn:HookScript("OnMouseUp", stop)
		btn:HookScript("OnHide", stop)
	end

	bindBtn("RotateLeftButton", 1)
	bindBtn("RotateRightButton", -1)

	-- Плавное вращение перетаскиванием ЛКМ прямо по 3D-сцене (через HookScript, т.к. у ModelScene уже может быть пустой OnMouseDown из XML)
	scene:EnableMouse(true)
	local dragDriver = CreateFrame("Frame", nil, scene)
	local lastX
	local function stopDrag()
		lastX = nil
		dragDriver:SetScript("OnUpdate", nil)
	end
	local function dragUpdate()
		if not IsMouseButtonDown("LeftButton") or not lastX then stopDrag(); return end
		local x = GetCursorPosition()
		local dx = (x - lastX) * 0.012 / (scene:GetEffectiveScale() or 1)
		if dx ~= 0 then
			scene:SetFacing(((scene:GetFacing() or 0) + dx) % (2 * math.pi))
			lastX = x
		end
	end
	scene:HookScript("OnMouseDown", function(_, mouse)
		if mouse == "LeftButton" then
			lastX = GetCursorPosition()
			dragDriver:SetScript("OnUpdate", dragUpdate)
		end
	end)
	scene:HookScript("OnMouseUp", stopDrag)
	scene:HookScript("OnHide", stopDrag)
end

-- Интеграция донат-маунтов и питомцев с внутриигровым магазином (аналог PrimeMicroMenu, т.к. при ElvUI он отключён)
local function WireStoreCollectionLinks()
	local store, types = _G.C_StoreSecure, _G.Enum and _G.Enum.Store
	if not (store and types and types.CollectionType and types.Category and types.CurrencyType
		and store.GetNumCollectionProducts and store.GetCollectionProductID and store.GetProductInfo
		and store.GetStoreFrame and store.SetSelectedCategory and store.GetSelectedCategory
		and _G.C_StorePublic and _G.C_StorePublic.IsEnabled and _G.PRIME_ShopCardSpell) then
		return
	end
	local category = types.Category.Collections
	local mounts, pets = types.CollectionType.Mount, types.CollectionType.Pet
	local coins = types.CurrencyType.Bonus
	if not (category and mounts and pets and coins) then return end

	local cache = {}
	local storeRequested = false
	local function keyOf(sub, p)
		if not (p and p.categoryID == category and p.subCategoryID == sub and p.itemID) then return nil end
		if sub == mounts then return _G.PRIME_ShopCardSpell(p.itemID) end
		return p.itemID
	end
	local function listed(p)
		return p and p.currencyType == coins and p.price and p.price > 0
			and not p.isUnavailable and not p.noPurchaseCanGift
	end
	local function purchased(id)
		return store.PrimeIsProductOwned and store.PrimeIsProductOwned(id)
	end
	local function catalogue(sub)
		if not _G.C_StorePublic.IsEnabled() then cache[sub] = nil; return nil end
		local count = store.GetNumCollectionProducts(sub)
		if not count or count == 0 then
			cache[sub] = nil
			if not storeRequested and type(store.GetProductList) == "function" then
				storeRequested = true
				pcall(store.GetProductList)
			end
			return nil
		end
		local list = cache[sub]
		if not list or list.count ~= count or list.currency ~= _G.PRIME_STORE_PRICE_CURRENCY then
			list = { count = count, currency = _G.PRIME_STORE_PRICE_CURRENCY, keys = {} }
			for i = 1, count do
				local id = store.GetCollectionProductID(sub, i)
				local p = id and store.GetProductInfo(id)
				local k = keyOf(sub, p)
				if k and k ~= 0 then
					if not list[k] then list.keys[#list.keys + 1] = k end
					if not list[k] or (listed(p) and ((not purchased(id)) or not listed(store.GetProductInfo(list[k])))) then
						list[k] = id
					end
				end
			end
			cache[sub] = list
		end
		return list
	end
	local function lookup(sub, key)
		if not key or key == 0 then return nil end
		local list = catalogue(sub)
		local id = list and list[key]
		local p = id and store.GetProductInfo(id)
		if keyOf(sub, p) ~= key or not listed(p) or purchased(id) then return nil end
		return id, p.price, p.originalPrice
	end
	local function openStore(sub, id)
		local frame = store.GetStoreFrame()
		if not frame then return end
		if _G.CollectionsJournal and _G.CollectionsJournal:IsShown() then
			HideUIPanel(_G.CollectionsJournal)
			if _G.CollectionsJournal:IsShown() then return end
		end
		if not frame:IsShown() then ShowUIPanel(frame) end
		if not frame:IsShown() or not store.SetSelectedCategory(category, sub) then return end
		local cat, tab = store.GetSelectedCategory()
		if cat ~= category or tab ~= sub then return end
		local page = frame.GetPage and frame:GetPage(category)
		if not (page and page:IsVisible() and page.Paginator and page.Paginator.SetPage
			and page.productsPerRow and page.numRows and page.GetSubCategoryIndex
			and page:GetSubCategoryIndex() == sub) then return end
		local perPage = page.productsPerRow * page.numRows
		if page.CanRefreshList and page:CanRefreshList() then perPage = perPage - 1 end
		if perPage < 1 then return end
		local cards = page.primeCards
		for i = 1, (cards and #cards or store.GetNumCollectionProducts(sub)) do
			local card = cards and cards[i]
			local found = (card and card.productID) or store.GetCollectionProductID(sub, i)
			if card and card.variants and page.PrimeSelectStyle and page.UpdateProducts and found ~= id then
				for _, variant in ipairs(card.variants) do
					if variant.productID == id then
						page:PrimeSelectStyle(card, id)
						page:UpdateProducts()
						found = id
						break
					end
				end
			end
			if found == id then
				page.Paginator:SetPage(math.ceil(i / perPage))
				return
			end
		end
	end

	local function saleLabel(box, price)
		local coin = box.MoneyIcon
		local coinPoint, pricePoint = { coin:GetPoint() }, { price:GetPoint() }
		local normal = { price:GetTextColor() }
		local old = box:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
		old:SetTextColor(0.76, 0.74, 0.72)
		old:SetPoint("LEFT", coin, "RIGHT", 4, -1)
		old:Hide()
		local line = box:CreateTexture(nil, "OVERLAY")
		line:SetTexture(0.91, 0.88, 0.84, 1)
		line:SetHeight(1)
		line:SetPoint("LEFT", old, "LEFT", -2, 0)
		line:SetPoint("RIGHT", old, "RIGHT", 2, 0)
		line:Hide()
		return function(value, original)
			if value and original and original > value then
				old:SetText(original)
				old:Show()
				local width = coin:GetWidth() + 4 + old:GetStringWidth() + 7 + price:GetStringWidth()
				coin:ClearAllPoints()
				coin:SetPoint("TOPLEFT", box, "TOP", -width / 2, 4)
				price:ClearAllPoints()
				price:SetPoint("LEFT", old, "RIGHT", 7, 1)
				price:SetTextColor(0.15, 1, 0.12)
				line:Show()
			elseif old:IsShown() then
				old:Hide()
				line:Hide()
				coin:ClearAllPoints()
				coin:SetPoint(unpack(coinPoint))
				price:ClearAllPoints()
				price:SetPoint(unpack(pricePoint))
				price:SetTextColor(unpack(normal))
			end
		end
	end

	local updates = {}
	local injectedMountSpells = {}
	local function InjectStoreMounts()
		local md = _G.COLLECTION_MOUNTDATA
		if type(md) ~= "table" or #md == 0 then return end
		local list = catalogue(mounts)
		if not list then return end

		local existing = {}
		local sampleShop
		for _, entry in ipairs(md) do
			if type(entry) == "table" and entry.spellID then
				existing[entry.spellID] = true
				if not sampleShop and entry.priceText and tostring(entry.priceText):find("Магазин", 1, true) then
					sampleShop = entry
				end
			end
		end

		local added = 0
		for _, spellID in ipairs(list.keys) do
			if not existing[spellID] and not injectedMountSpells[spellID] then
				local prodID = list[spellID]
				local p = prodID and store.GetProductInfo(prodID)
				if p and listed(p) then
					local name, _, icon = GetSpellInfo(spellID)
					name = name or (GetItemInfo and GetItemInfo(p.itemID)) or ("№ "..tostring(p.itemID))
					icon = icon or (GetItemIcon and GetItemIcon(p.itemID)) or "Interface\\Icons\\Ability_Mount_RidingHorse"
					local creatureID = (p.modelType == 2 and p.modelID) or 0
					local entry = {
						spellID = spellID,
						itemID = p.itemID,
						creatureID = creatureID,
						spellName = name,
						spellTexture = icon,
						priceText = (GetLocale() == "ruRU")
							and ("|cffffd200Магазин:|r "..tostring(p.price).." донат-монет")
							or ("|cffffd200Shop:|r "..tostring(p.price)),
						descriptionText = "",
						colorData = {},
						lootType = 0,
						currency = coins,
						hash = spellID,
						isFavorite = false,
						factionSide = 0,
						inhabitType = 0,
						sourceType = sampleShop and sampleShop.sourceType or 10,
						categoryID = sampleShop and sampleShop.categoryID or nil,
						subCategoryID = sampleShop and sampleShop.subCategoryID or nil,
						elvStoreInjected = true,
					}
					md[#md + 1] = entry
					existing[spellID] = true
					injectedMountSpells[spellID] = true
					added = added + 1
				end
			end
		end

		if added > 0 then
			FixMountSearchPalettes()
			if type(_G.MountJournal_GenerateSearchData) == "function" then
				pcall(_G.MountJournal_GenerateSearchData)
			end
			if type(_G.MountJournal_UpdateFilter) == "function" then
				pcall(_G.MountJournal_UpdateFilter, true)
			end
			if type(_G.MountJournal_UpdateMountList) == "function" then
				pcall(_G.MountJournal_UpdateMountList)
			end
		end
	end

	local function bind(journal, sub, read, hookName, box, source)
		if not (journal and box and type(_G[hookName]) == "function") then return end
		local button = box.buyButton or box.BuyButton
		local price = box.priceText or box.PriceText
		if not (button and price and box.MoneyIcon and _G.STORE_PRODUCT_MONEY_ICON and _G.STORE_PRODUCT_MONEY_ICON[coins]) then return end
		local native = button:GetScript("OnClick")
		local discount = saleLabel(box, price)
		local selection, shownLoot, shownCurrency, shownID

		local function update()
			local key, blocked, loot, currency, text, selected = read()
			selection, shownLoot, shownCurrency, shownID = selected, loot, currency, nil
			if loot == 16 or (currency and currency ~= 0 and currency ~= coins) then discount(); return end
			local id, value, original
			local catList = catalogue(sub)
			if not catList then discount(); return end
			if not blocked then id, value, original = lookup(sub, key) end
			if not id then discount(); box:Hide(); return end
			button:SetText(_G.GO_TO_STORE or "В магазин")
			price:SetText(value)
			discount(value, original)
			box.MoneyIcon:SetTexture("Interface\\Store\\".._G.STORE_PRODUCT_MONEY_ICON[coins])
			if source and text and GetLocale() == "ruRU" then
				local label, n = text:gsub("(Магазин:%s*|r%s*)%d+(%s+донат%-монет)", function(a, b) return a..value..b end)
				if n > 0 then source:SetText(label) end
			end
			shownID = id
			box:Show()
		end

		updates[sub] = function()
			if sub == mounts then InjectStoreMounts() end
			if journal:IsVisible() then update() end
		end
		hooksecurefunc(hookName, update)
		journal:HookScript("OnShow", function()
			cache[sub] = nil
			if sub == mounts then InjectStoreMounts() end
			update()
		end)
		button:SetScript("OnClick", function(self, ...)
			if InCombatLockdown() or not box:IsVisible() then return end
			local _, blocked, loot, currency, _, selected = read()
			if not selected or selected ~= selection or loot ~= shownLoot or currency ~= shownCurrency then return end
			if loot == 16 or (currency and currency ~= 0 and currency ~= coins) then
				if native then return native(self, ...) end
				return
			end
			if blocked then return end
			local id = shownID
			cache[sub] = nil
			update()
			if id and id == shownID then openStore(sub, id) end
		end)
	end

	local mj = _G.MountJournal
	if mj and mj.MountDisplay and mj.MountDisplay.ModelScene then
		local scene = mj.MountDisplay.ModelScene
		bind(mj, mounts, function()
			local d = mj.data
			if not d then return end
			return d.spellID, d.mountIndex, d.lootType, d.currency, d.priceText, d.hash or d.spellID
		end, "MountJournal_UpdateMountDisplay", scene.buyFrame, scene.InfoButton and scene.InfoButton.Source)
	end

	local pj = _G.PetJournal
	if pj and pj.PetDisplay and pj.PetDisplay.ModelScene and _G.C_PetJournal and _G.C_PetJournal.GetPetInfoByPetID then
		local pd = pj.PetDisplay
		bind(pj, pets, function()
			if not pj.selectedPetID then return end
			local _, owned, _, _, _, _, loot, currency, _, _, _, item, source = _G.C_PetJournal.GetPetInfoByPetID(pj.selectedPetID)
			return item, owned, loot, currency, source, pj.selectedPetID
		end, "PetJournal_UpdatePetDisplay", pd.ModelScene.BuyFrame, pd.InfoButton and pd.InfoButton.Source)
	end

	local ev = CreateFrame("Frame")
	if ev.RegisterCustomEvent then
		ev:RegisterCustomEvent("STORE_PRODUCT_LIST_UPDATE")
		ev:RegisterCustomEvent("STORE_RELOADED")
		ev:SetScript("OnEvent", function(_, event, cat, tab)
			if event ~= "STORE_RELOADED" and cat ~= category then return end
			if event == "STORE_RELOADED" or not tab then cache = {} else cache[tab] = nil end
			if event == "STORE_RELOADED" or not tab or tab == mounts then
				InjectStoreMounts()
			end
			for sub, refresh in pairs(updates) do
				if event == "STORE_RELOADED" or not tab or tab == sub then refresh() end
			end
		end)
	end
	InjectStoreMounts()
end

local function LoadSkin()
	if E.private and E.private.skins and E.private.skins.prime and (E.private.skins.prime.enable == false or E.private.skins.prime.primeCollections == false) then return end
	if not SkinsEnabled() or not _G.CollectionsJournal then return end

	local highlightTex = (E.Media and E.Media.Textures and E.Media.Textures.Highlight) or (E.media and E.media.blankTex) or "Interface\\Buttons\\WHITE8x8"

	local function CenterTabText(tab)
		if not tab then return end
		local name = tab.GetName and tab:GetName()
		local fs = tab.Text or (name and _G[name.."Text"]) or (tab.GetFontString and tab:GetFontString())
		if fs and not fs.elvFixingPoint then
			fs.elvFixingPoint = true
			fs:ClearAllPoints()
			fs:SetPoint("CENTER", tab.backdrop or tab, "CENTER", 0, 0)
			fs:SetJustifyH("CENTER")
			fs:SetJustifyV("MIDDLE")
			fs.elvFixingPoint = nil
		end
	end

	-- Вкладки CollectionsJournal (1..6)
	local function CenterCollectionTabs()
		for i = 1, 6 do
			CenterTabText(_G["CollectionsJournalTab"..i])
		end
	end
	for i = 1, 6 do
		local tab = _G["CollectionsJournalTab"..i]
		if tab then
			S:HandleTab(tab)
			if tab.HighlightLeft and tab.HighlightLeft.StripTextures then tab.HighlightLeft:StripTextures() end
			if tab.HighlightMiddle and tab.HighlightMiddle.StripTextures then tab.HighlightMiddle:StripTextures() end
			if tab.HighlightRight and tab.HighlightRight.StripTextures then tab.HighlightRight:StripTextures() end
		end
	end
	CenterCollectionTabs()
	if type(_G.CollectionsJournal_UpdateSelectedTab) == "function" then
		hooksecurefunc("CollectionsJournal_UpdateSelectedTab", CenterCollectionTabs)
	end
	if type(_G.PanelTemplates_SelectTab) == "function" then
		hooksecurefunc("PanelTemplates_SelectTab", function(tab)
			if tab and tab.elvCenterHook then CenterTabText(tab) end
		end)
	end
	if type(_G.PanelTemplates_DeselectTab) == "function" then
		hooksecurefunc("PanelTemplates_DeselectTab", function(tab)
			if tab and tab.elvCenterHook then CenterTabText(tab) end
		end)
	end
	for i = 1, 6 do
		local tab = _G["CollectionsJournalTab"..i]
		if tab then tab.elvCenterHook = true end
	end
	_G.CollectionsJournal:HookScript("OnShow", CenterCollectionTabs)

	S:HandlePortraitFrame(_G.CollectionsJournal)
	WireStoreCollectionLinks()

	-- ===== Вкладка 1: Транспорт (MountJournal) =====
	local mj = _G.MountJournal
	if mj then
		FixMountSearchPalettes()
		if type(_G.MountJournal_GenerateSearchData) == "function" then
			hooksecurefunc("MountJournal_GenerateSearchData", FixMountSearchPalettes)
		end
		mj:HookScript("OnShow", FixMountSearchPalettes)
		if mj.navBar then
			mj.navBar:StripTextures()
			if mj.navBar.overlay then mj.navBar.overlay:StripTextures() end

			if mj.navBar.home then
				S:HandleButton(mj.navBar.home, true)
				mj.navBar.home.xoffset = 1
			end

			mj.navBar:ClearAllPoints()
			mj.navBar:SetPoint("TOPLEFT", 6, -22)

			if type(_G.NavBar_AddButton) == "function" then
				hooksecurefunc("NavBar_AddButton", function(self)
					if self ~= mj.navBar then return end
					local navButton = self.navList and self.navList[#self.navList]
					if navButton and not navButton.isSkinned then
						S:HandleButton(navButton, true)
						navButton.xoffset = 1
						navButton.isSkinned = true
					end
				end)
			end

			if mj.navBar.navList then
				for i = 1, #mj.navBar.navList do
					local navButton = mj.navBar.navList[i]
					if navButton and not navButton.isSkinned then
						S:HandleButton(navButton, true)
						navButton.xoffset = 1
						navButton.isSkinned = true
					end
				end
			end
		end

		if mj.searchBox then
			S:HandleEditBox(mj.searchBox)
			mj.searchBox:SetHeight(18)
			mj.searchBox:SetFrameLevel(mj:GetFrameLevel() + 10)
			mj.searchBox:HookScript("OnEditFocusGained", FixMountSearchPalettes)
			mj.searchBox:HookScript("OnTextChanged", FixMountSearchPalettes)
		end
		if mj.FilterButton then
			mj.FilterButton:StripTextures(true)
			S:HandleButton(mj.FilterButton)
			mj.FilterButton:SetHeight(22)
			if mj.searchBox then
				mj.FilterButton:ClearAllPoints()
				mj.FilterButton:SetPoint("LEFT", mj.searchBox, "RIGHT", 6, 0)
			end
		end

		if mj.ListScrollFrame then
			mj.ListScrollFrame:StripTextures()
			if mj.ListScrollFrame.scrollBar then S:HandleScrollBar(mj.ListScrollFrame.scrollBar) end

			if mj.ListScrollFrame.buttons then
				for _, button in ipairs(mj.ListScrollFrame.buttons) do
					if button.icon then
						button.icon:Size(40)
						button.icon:SetDrawLayer("BORDER")
						S:HandleIcon(button.icon)
					end

					button:SetHighlightTexture(highlightTex)
					local highlight = button:GetHighlightTexture()
					if highlight then
						highlight:SetTexCoord(0, 1, 0, 1)
						highlight:SetVertexColor(1, 1, 1, 0.35)
						highlight:SetAllPoints()
					end

					if button.iconBorder then button.iconBorder:SetTexture() end
					if button.background then button.background:SetTexture() end

					if button.selectedTexture then
						button.selectedTexture:SetTexture(highlightTex)
						button.selectedTexture:SetTexCoord(0, 1, 0, 1)
						button.selectedTexture:SetVertexColor(1, 0.8, 0.1, 0.35)
						button.selectedTexture:SetAllPoints()
					end

					if button.favorite and button.backdrop then
						button.favorite:SetParent(button.backdrop)
					end
				end
			end
		end

		if mj.CategoryScrollFrame then
			mj.CategoryScrollFrame:StripTextures()
			if mj.CategoryScrollFrame.scrollBar then S:HandleScrollBar(mj.CategoryScrollFrame.scrollBar) end

			if mj.CategoryScrollFrame.buttons then
				for _, button in ipairs(mj.CategoryScrollFrame.buttons) do
					button:SetHighlightTexture(highlightTex)
					local hl = button:GetHighlightTexture()
					if hl then
						hl:SetVertexColor(1, 1, 1)
						hl.SetAlpha = E.noop
					end
					if button.Background then button.Background:SetTexture() end
					if button.Icon then
						button.Icon:SetDrawLayer("BORDER")
						S:HandleIcon(button.Icon)
					end
				end
			end

			if type(_G.MountJournal_CategoryDisplayButton) == "function" then
				hooksecurefunc("MountJournal_CategoryDisplayButton", function(button, element)
					if element and button then
						if button.backdrop then
							if element.isCategory then button.backdrop:Show() else button.backdrop:Hide() end
						end
						local highlight = button:GetHighlightTexture()
						if highlight then
							highlight:SetTexCoord(0, 1, 0, 1)
							highlight:SetAllPoints()
						end
					end
				end)
			end
		end

		if mj.LeftInset then mj.LeftInset:StripTextures() end
		if mj.RightTopInset then mj.RightTopInset:StripTextures() end
		if mj.RightBottomInset then mj.RightBottomInset:StripTextures() end
		if mj.MountCount then mj.MountCount:StripTextures() end

		if mj.MountDisplay then
			mj.MountDisplay:StripTextures()
			if mj.MountDisplay.ShadowOverlay then mj.MountDisplay.ShadowOverlay:Hide() end
			local scene = mj.MountDisplay.ModelScene
			if scene then
				WireModelSceneRotation(scene)
				if scene.InfoButton and scene.InfoButton.Icon then
					S:HandleIcon(scene.InfoButton.Icon)
				end
				if scene.buyFrame then
					local bb = scene.buyFrame.buyButton or scene.buyFrame.BuyButton
					if bb then S:HandleButton(bb) end
				end
			end
		end

		if _G.MountDisplayModelSceneRotateLeftButton then S:HandleRotateButton(_G.MountDisplayModelSceneRotateLeftButton) end
		if _G.MountDisplayModelSceneRotateRightButton then S:HandleRotateButton(_G.MountDisplayModelSceneRotateRightButton) end
		if _G.MountDisplayModelSceneTogglePlayer then S:HandleCheckBox(_G.MountDisplayModelSceneTogglePlayer) end
		if mj.SummonRandomFavoriteButton then S:HandleItemButton(mj.SummonRandomFavoriteButton) end
		if mj.MountButton then S:HandleButton(mj.MountButton, true) end
		if _G.MountDisplayModelSceneEJFrameOpenEJButton then S:HandleButton(_G.MountDisplayModelSceneEJFrameOpenEJButton) end
	end

	-- ===== Вкладка 2: Питомцы (PetJournal) =====
	local pj = _G.PetJournal
	if pj then
		if _G.PetJournalPetDisplayModelSceneEJFrameOpenEJButton then S:HandleButton(_G.PetJournalPetDisplayModelSceneEJFrameOpenEJButton) end
		if _G.PetJournalPetDisplayModelSceneRotateLeftButton then S:HandleRotateButton(_G.PetJournalPetDisplayModelSceneRotateLeftButton) end
		if _G.PetJournalPetDisplayModelSceneRotateRightButton then S:HandleRotateButton(_G.PetJournalPetDisplayModelSceneRotateRightButton) end
		if _G.PetJournalSummonButton then S:HandleButton(_G.PetJournalSummonButton, true) end
		if _G.PetJournalListScrollFrameScrollBar then S:HandleScrollBar(_G.PetJournalListScrollFrameScrollBar) end

		if _G.PetJournalSearchBox then
			S:HandleEditBox(_G.PetJournalSearchBox)
			_G.PetJournalSearchBox:SetHeight(18)
			_G.PetJournalSearchBox:SetFrameLevel(pj:GetFrameLevel() + 10)
		end
		if _G.PetJournalFilterButton then
			_G.PetJournalFilterButton:StripTextures(true)
			S:HandleButton(_G.PetJournalFilterButton)
			_G.PetJournalFilterButton:SetHeight(22)
			if _G.PetJournalSearchBox then
				_G.PetJournalFilterButton:ClearAllPoints()
				_G.PetJournalFilterButton:SetPoint("LEFT", _G.PetJournalSearchBox, "RIGHT", 6, 0)
			end
		end

		if pj.ListScrollFrame and pj.ListScrollFrame.buttons then
			for _, button in ipairs(pj.ListScrollFrame.buttons) do
				button:SetHighlightTexture(highlightTex)
				local highlight = button:GetHighlightTexture()
				if highlight then
					highlight:SetTexCoord(0, 1, 0, 1)
					highlight:SetVertexColor(1, 1, 1, 0.35)
					highlight:SetAllPoints()
				end
				if button.Background then button.Background:SetTexture() end
				if button.selectedTexture then
					button.selectedTexture:SetTexture(highlightTex)
					button.selectedTexture:SetTexCoord(0, 1, 0, 1)
					button.selectedTexture:SetVertexColor(1, 0.8, 0.1, 0.35)
					button.selectedTexture:SetAllPoints()
				end
				if button.Icon then
					button.Icon:SetDrawLayer("BORDER")
					S:HandleIcon(button.Icon)
				end
				if button.DragButton and button.DragButton.Favorite and button.backdrop then
					button.DragButton.Favorite:SetParent(button.backdrop)
				end
			end
		end

		if pj.LeftInset then pj.LeftInset:StripTextures() end
		if pj.RightInset then pj.RightInset:StripTextures() end
		if pj.PetDisplay then
			pj.PetDisplay:StripTextures()
			if pj.PetDisplay.ShadowOverlay then pj.PetDisplay.ShadowOverlay:Hide() end
			if pj.PetDisplay.InfoButton and pj.PetDisplay.InfoButton.Icon then
				S:HandleIcon(pj.PetDisplay.InfoButton.Icon)
			end
			if pj.PetDisplay.ModelScene then
				WireModelSceneRotation(pj.PetDisplay.ModelScene)
				if pj.PetDisplay.ModelScene.BuyFrame then
					local bb = pj.PetDisplay.ModelScene.BuyFrame.BuyButton or pj.PetDisplay.ModelScene.BuyFrame.buyButton
					if bb then S:HandleButton(bb) end
				end
			end
		end
		if pj.PetCount then pj.PetCount:StripTextures() end
		if pj.SummonRandomFavoritePetButton then
			local rBtn = pj.SummonRandomFavoritePetButton
			local origTex = (rBtn.texture and rBtn.texture.GetTexture and rBtn.texture:GetTexture())
				or (rBtn.icon and rBtn.icon.GetTexture and rBtn.icon:GetTexture())
				or "Interface\\Icons\\INV_Box_PetCarrier_01"
			S:HandleItemButton(rBtn, true)
			local icon = rBtn.texture or rBtn.icon or rBtn.Icon
			if not icon then
				icon = rBtn:CreateTexture(nil, "ARTWORK")
				rBtn.elvPetRandIcon = icon
			end
			icon:SetTexture(origTex)
			icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			icon:ClearAllPoints()
			icon:SetPoint("TOPLEFT", rBtn, "TOPLEFT", 1, -1)
			icon:SetPoint("BOTTOMRIGHT", rBtn, "BOTTOMRIGHT", -1, 1)
			icon:SetDrawLayer("ARTWORK")
			icon:SetAlpha(1)
			icon:Show()
			if rBtn.spellname then
				rBtn.spellname:SetWidth(220)
			end
			for i = 1, rBtn:GetNumRegions() do
				local reg = select(i, rBtn:GetRegions())
				if reg and reg.IsObjectType and reg:IsObjectType("FontString") then
					reg:SetWidth(220)
				end
			end
		end
	end

	-- ===== Вкладка 3: Гардероб (WardrobeCollectionFrame) =====
	local wf = _G.WardrobeCollectionFrame
	if wf then
		local function FixWardrobeTabs()
			for _, tab in ipairs({ _G.WardrobeCollectionFrameTab1, _G.WardrobeCollectionFrameTab2 }) do
				if tab then CenterTabText(tab) end
			end
		end
		for _, tab in ipairs({ _G.WardrobeCollectionFrameTab1, _G.WardrobeCollectionFrameTab2 }) do
			if tab then
				tab:StripTextures()
				S:HandleTab(tab)
				tab:SetHeight(24)
				if tab.backdrop and tab.backdrop.SetInside then
					tab.backdrop:SetInside(tab, 0, 0)
				end
				tab.elvCenterHook = true
				local name = tab.GetName and tab:GetName()
				local fs = tab.Text or (name and _G[name.."Text"]) or (tab.GetFontString and tab:GetFontString())
				if fs and fs.SetPoint then
					hooksecurefunc(fs, "SetPoint", function() CenterTabText(tab) end)
				end
			end
		end
		if _G.WardrobeCollectionFrameTab1 then
			_G.WardrobeCollectionFrameTab1:ClearAllPoints()
			_G.WardrobeCollectionFrameTab1:SetPoint("TOPLEFT", wf, "TOPLEFT", 12, -32)
		end
		FixWardrobeTabs()
		wf:HookScript("OnShow", FixWardrobeTabs)
		if _G.WardrobeCollectionFrameSearchBox then
			S:HandleEditBox(_G.WardrobeCollectionFrameSearchBox)
			_G.WardrobeCollectionFrameSearchBox:SetHeight(18)
			_G.WardrobeCollectionFrameSearchBox:SetFrameLevel(wf:GetFrameLevel() + 10)
			if _G.WardrobeCollectionFrameSearchBox.clearButton then
				_G.WardrobeCollectionFrameSearchBox.clearButton:SetFrameLevel(_G.WardrobeCollectionFrameSearchBox:GetFrameLevel() + 2)
			end
		end

		if _G.WardrobeCollectionFrameItemsCollectionFrameOverlayFrame then
			_G.WardrobeCollectionFrameItemsCollectionFrameOverlayFrame:StripTextures()
			_G.WardrobeCollectionFrameItemsCollectionFrameOverlayFrame:CreateBackdrop("Transparent")
		end
		if _G.WardrobeCollectionFrameItemsCollectionFrame then
			_G.WardrobeCollectionFrameItemsCollectionFrame:StripTextures()
		end
		if _G.WardrobeCollectionFrameItemsCollectionFramePagingFramePrevPageButton then
			S:HandleNextPrevButton(_G.WardrobeCollectionFrameItemsCollectionFramePagingFramePrevPageButton, nil, nil, true)
		end
		if _G.WardrobeCollectionFrameItemsCollectionFramePagingFrameNextPageButton then
			S:HandleNextPrevButton(_G.WardrobeCollectionFrameItemsCollectionFramePagingFrameNextPageButton, nil, nil, true)
		end
		if _G.WardrobeCollectionFrameItemsCollectionFrameWeaponDropDown then
			S:HandleDropDownBox(_G.WardrobeCollectionFrameItemsCollectionFrameWeaponDropDown)
		end

		local pb = _G.WardrobeCollectionFrameProgressBar or wf.progressBar
		if pb then
			pb:StripTextures()
			if pb.SetStatusBarTexture then pb:SetStatusBarTexture(E.media.normTex) end
			if pb.SetStatusBarColor then pb:SetStatusBarColor(4 / 255, 179 / 255, 30 / 255) end
			pb:CreateBackdrop("Default")
			if E.RegisterStatusBar then E:RegisterStatusBar(pb) end
		end

		local fBtn = wf.FilterButton or _G.WardrobeCollectionFrameFilterButton
		if fBtn then
			if fBtn.Icon and not (_G.UIMenuButtonStretchMixin and _G.UIMenuButtonStretchMixin.OnEnable) then
				local oldShow = fBtn:GetScript("OnShow")
				fBtn:SetScript("OnEnable", function(self)
					if oldShow then oldShow(self) end
					if self.Icon then self.Icon:SetDesaturated(false) end
				end)
			end
			AllStrip(fBtn)
			S:HandleButton(fBtn)
			fBtn:SetHeight(22)
			local ffs = fBtn.GetFontString and fBtn:GetFontString()
			if ffs then
				ffs:ClearAllPoints()
				ffs:SetPoint("CENTER", fBtn, "CENTER", -4, 0)
				ffs:SetJustifyV("MIDDLE")
			end
			if _G.WardrobeCollectionFrameSearchBox then
				fBtn:ClearAllPoints()
				fBtn:SetPoint("LEFT", _G.WardrobeCollectionFrameSearchBox, "RIGHT", 6, 0)
			end
		end

		if wf.ContentFrames then
			local function clearBackdrop(self)
				self:SetBackdropColor(0, 0, 0, 0)
			end
			for _, Frame in ipairs(wf.ContentFrames) do
				if Frame.EnableMouseWheel then Frame:EnableMouseWheel(true) end
				if Frame.Models then
					for _, Model in pairs(Frame.Models) do
						if Model.EnableMouseWheel then
							Model:EnableMouseWheel(true)
							Model:HookScript("OnMouseWheel", function(_, delta)
								local handler = Frame.GetScript and Frame:GetScript("OnMouseWheel")
								if handler then
									handler(Frame, delta)
								elseif Frame.PagingFrame then
									local pf = Frame.PagingFrame
									if delta > 0 and pf.PrevPageButton and pf.PrevPageButton:IsEnabled() then
										pf.PrevPageButton:Click()
									elseif delta < 0 and pf.NextPageButton and pf.NextPageButton:IsEnabled() then
										pf.NextPageButton:Click()
									end
								end
							end)
						end
						if Model.Overlay and Model.Overlay.Border then
							Model.Overlay.Border:SetAlpha(0)
							if Model.Overlay.TransmogStateTexture then Model.Overlay.TransmogStateTexture:SetAlpha(0) end

							local border = CreateFrame("Frame", nil, Model)
							border:EnableMouse(false)
							border:EnableMouseWheel(false)
							border:SetTemplate()
							border:ClearAllPoints()
							border:SetPoint("TOPLEFT", Model, "TOPLEFT", 0, 1)
							border:SetPoint("BOTTOMRIGHT", Model, "BOTTOMRIGHT", 1, -1)
							border:SetBackdropColor(0, 0, 0, 0)
							border.callbackBackdropColor = clearBackdrop

							if Model.NewGlow then Model.NewGlow:SetParent(border) end
							if Model.NewString then Model.NewString:SetParent(border) end

							if Model.Overlay.Border.SetAtlas then
								hooksecurefunc(Model.Overlay.Border, "SetAtlas", function(_, texture)
									if texture == "transmog-wardrobe-border-uncollected" then
										border:SetBackdropBorderColor(0.9, 0.9, 0.3)
									elseif texture == "transmog-wardrobe-border-unusable" then
										border:SetBackdropBorderColor(0.9, 0.3, 0.3)
									elseif Model.Overlay.TransmogStateTexture and Model.Overlay.TransmogStateTexture:IsShown() then
										border:SetBackdropBorderColor(1, 0.7, 1)
									else
										border:SetBackdropBorderColor(unpack(E.media.bordercolor))
									end
								end)
							end
						end
					end
				end
			end
		end
	end
end

S:AddCallback("PrimeCollections", LoadSkin)
