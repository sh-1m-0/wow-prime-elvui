local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local ipairs, unpack = ipairs, unpack
--WoW API / Variables
local CreateFrame = CreateFrame
local hooksecurefunc = hooksecurefunc

local function hideTex(t)
	if not t then return end
	if t.SetTexture then t:SetTexture(nil) end
	if t.Hide then t:Hide() end
	if t.pieces then
		for i = 1, #t.pieces do
			local p = t.pieces[i]
			if p then
				p:SetTexture(nil)
				p:Hide()
			end
		end
	end
end

local function killNineSlice(ns)
	if not ns then return end
	for _, key in ipairs({"tl", "tr", "bl", "br"}) do
		hideTex(ns[key])
	end
	for _, key in ipairs({"t", "b", "l", "r"}) do
		local strip = ns[key]
		if strip then
			strip:SetScript("OnSizeChanged", nil)
			strip:Hide()
		end
	end
end

local function skinSquareButton(b)
	if not b or b.isSkinned then return end
	S:HandleButton(b)
	if b.Icon then
		b.Icon:SetDrawLayer("OVERLAY")
	end
end

local function skinEditBox(e, topPad, bottomPad)
	if not e or e.backdrop then return end
	if e.DisableDrawLayer then e:DisableDrawLayer("BACKGROUND") end
	S:HandleEditBox(e)
	if e.backdrop then
		e.backdrop:ClearAllPoints()
		e.backdrop:Point("TOPLEFT", e, "TOPLEFT", 1, -(topPad or 0))
		e.backdrop:Point("BOTTOMRIGHT", e, "BOTTOMRIGHT", -1, bottomPad or 0)
	end
end

local function skinMoneyInput(m, isLarge)
	if not m then return end
	local pad = isLarge and 4 or 0
	skinEditBox(m.Gold, pad, pad)
	skinEditBox(m.Silver, pad, pad)
	if m.Copper then
		skinEditBox(m.Copper, pad, pad)
		if not isLarge then
			m:Width(186)
		end
	end
end

local function updatePrimeTabState(b, sel)
	if not b or not b.backdrop then return end
	if sel then
		b.backdrop:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
		if b.Text then b.Text:SetTextColor(1, 1, 1) end
	else
		b.backdrop:SetBackdropBorderColor(unpack(E.media.bordercolor))
		if b.Text then b.Text:SetTextColor(0.8, 0.8, 0.8) end
	end
	if b.Text then
		b.Text:ClearAllPoints()
		b.Text:Point("CENTER", b.backdrop, "CENTER", 0, 0)
	end
end

local function skinPrimeTab(b)
	if not b or b.isSkinned then return end
	for _, key in ipairs({"Left", "Middle", "Right", "LeftActive", "MiddleActive", "RightActive"}) do
		local t = b[key]
		if t then
			hideTex(t)
			t.Show = E.noop
		end
	end
	if b.hl then
		for i = 1, #b.hl do
			local t = b.hl[i]
			if t then
				hideTex(t)
				t.Show = E.noop
			end
		end
	end

	b:CreateBackdrop("Default")
	if b.isTopTab then
		b.backdrop:Point("TOPLEFT", b, "TOPLEFT", 0, -6)
		b.backdrop:Point("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 2)
		b:SetHitRectInsets(0, 0, 6, 0)
	else
		b.backdrop:Point("TOPLEFT", b, "TOPLEFT", 0, -4)
		b.backdrop:Point("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 2)
		b:SetHitRectInsets(0, 0, 4, 2)
	end

	b:HookScript("OnEnter", function(self)
		local en = self:IsEnabled()
		if self.backdrop and (en == 1 or en == true) then
			self.backdrop:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
		end
	end)
	b:HookScript("OnLeave", function(self)
		local en = self:IsEnabled()
		if self.backdrop and (en == 1 or en == true) then
			self.backdrop:SetBackdropBorderColor(unpack(E.media.bordercolor))
		end
	end)

	b.isSkinned = true
	local en = b:IsEnabled()
	updatePrimeTabState(b, en == 0 or en == false)
end

local function skinArrowButton(btn, dir)
	if not btn or btn.isSkinned then return end
	if btn.t then
		hideTex(btn.t)
		btn.t.Show = E.noop
		btn.t.SetTexture = E.noop
	end
	btn:SetScript("OnEnter", nil)
	btn:SetScript("OnLeave", nil)
	btn:SetScript("OnMouseDown", nil)
	btn:SetScript("OnMouseUp", nil)
	S:HandleNextPrevButton(btn, dir)
	btn:Size(14, 16)
end

local function skinPrimeScrollBar(s)
	if not s or s.isSkinned then return end
	s:Width(14)
	skinArrowButton(s.Back, "up")
	skinArrowButton(s.Forward, "down")

	if s.Track and not s.Track.backdrop then
		s.Track:StripTextures()
		s.Track:Width(12)
		s.Track:CreateBackdrop("Default")
	end

	local th = s.Thumb
	if th and not th.isSkinned then
		for _, k in ipairs({"b", "m", "e"}) do
			if th[k] then
				hideTex(th[k])
				th[k].Show = E.noop
				th[k].SetTexture = E.noop
			end
		end
		th:Width(12)
		th:SetTemplate("Default", true)
		th:SetBackdropColor(0.45, 0.45, 0.45, 1)
		th:HookScript("OnEnter", S.SetModifiedBackdrop)
		th:HookScript("OnLeave", S.SetOriginalBackdrop)
		th.isSkinned = true
	end

	s.isSkinned = true
end

local function skinListRows(list)
	if not list or not list.rows then return end
	for _, r in ipairs(list.rows) do
		if not r.isSkinned then
			if r.stripe then
				r.stripe:SetTexture(E.media.blankTex)
				r.stripe:SetTexCoord(0, 1, 0, 1)
				r.stripe:SetVertexColor(1, 1, 1, 0.03)
			end
			if r.sel then
				r.sel:SetTexture(E.Media.Textures.Highlight)
				r.sel:SetTexCoord(0, 1, 0, 1)
				r.sel:SetVertexColor(1, 0.82, 0, 0.25)
			end
			if r.hl then
				r.hl:SetTexture(E.Media.Textures.Highlight)
				r.hl:SetTexCoord(0, 1, 0, 1)
				r.hl:SetVertexColor(1, 1, 1, 0.12)
			end
			if r.cells then
				for _, cell in ipairs(r.cells) do
					if cell.Icon and cell.IconBorder and not cell.isIconSkinned then
						cell.Icon:SetTexCoord(unpack(E.TexCoords))
						cell.Icon:SetDrawLayer("ARTWORK")
						cell.IconBorder:SetDrawLayer("BACKGROUND")
						cell.IconBorder:SetTexture(E.media.blankTex)
						cell.IconBorder:SetTexCoord(0, 1, 0, 1)
						cell.isIconSkinned = true
					end
				end
			end
			r.isSkinned = true
		end
	end
end

local function skinPrimeList(list)
	if not list or list.isSkinned then return end
	hideTex(list.Background)
	killNineSlice(list.NineSlice)
	list:SetTemplate("Transparent")

	if list.headers then
		for _, h in ipairs(list.headers) do
			if not h.isSkinned then
				h:DisableDrawLayer("BACKGROUND")
				h:CreateBackdrop("Default")
				h.backdrop:Point("TOPLEFT", h, "TOPLEFT", 1, 0)
				h.backdrop:Point("BOTTOMRIGHT", h, "BOTTOMRIGHT", -1, 0)
				S:HandleButtonHighlight(h)
				h.isSkinned = true
			end
		end
	end

	skinPrimeScrollBar(list.ScrollBar)
	hooksecurefunc(list, "Refresh", skinListRows)
	skinListRows(list)
	list.isSkinned = true
end

local function skinItemDisplay(d)
	if not d or d.isSkinned then return end
	hideTex(d.Background)
	killNineSlice(d.NineSlice)
	if d.Bg then hideTex(d.Bg) end
	d:CreateBackdrop("Default")

	local b = d.ItemButton
	if b then
		if b.Empty then
			hideTex(b.Empty)
			b.Empty.Show = E.noop
			b.Empty.SetTexture = E.noop
		end
		if not b.backdrop then
			b:CreateBackdrop("Default")
			b.backdrop:SetAllPoints(b)
		end
		if b.Icon then
			b.Icon:ClearAllPoints()
			b.Icon:SetInside(b.backdrop)
			b.Icon:SetTexCoord(unpack(E.TexCoords))
		end
		if b.IconBorder then
			hideTex(b.IconBorder)
			b.IconBorder.Show = E.noop
			b.IconBorder.SetTexture = E.noop
		end
		local hl = b:GetHighlightTexture()
		if hl then
			hl:SetTexture(E.Media.Textures.Highlight)
			hl:SetVertexColor(1, 1, 1, 0.25)
			if b.Icon then hl:SetAllPoints(b.Icon) end
		end
		if b.GetPushedTexture and b:GetPushedTexture() and b.Icon then
			b:GetPushedTexture():SetAllPoints(b.Icon)
		end
	end

	d.isSkinned = true
end

local function skinDropdown(b)
	if not b or b.isSkinned then return end
	b:DisableDrawLayer("BACKGROUND")
	b:CreateBackdrop("Default")
	b.backdrop:Point("TOPLEFT", b, "TOPLEFT", 0, -2)
	b.backdrop:Point("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 2)

	if b.Arrow then
		b.Arrow:SetTexture(E.Media.Textures.ArrowUp)
		b.Arrow:SetRotation(S.ArrowRotation.down)
		b.Arrow:Size(12, 12)
		b.Arrow:ClearAllPoints()
		b.Arrow:Point("RIGHT", b.backdrop, "RIGHT", -6, 0)
		b.Arrow:SetVertexColor(1, 0.8, 0)
	end

	if b.Text then
		b.Text:ClearAllPoints()
		b.Text:Point("LEFT", b.backdrop, "LEFT", 8, 0)
		if b.Arrow then
			b.Text:Point("RIGHT", b.Arrow, "LEFT", -4, 0)
		else
			b.Text:Point("RIGHT", b.backdrop, "RIGHT", -8, 0)
		end
	end

	b:SetScript("OnEnter", function(self)
		if self.backdrop then self.backdrop:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor)) end
	end)
	b:SetScript("OnLeave", function(self)
		if self.backdrop then self.backdrop:SetBackdropBorderColor(unpack(E.media.bordercolor)) end
	end)
	b:SetScript("OnMouseDown", nil)
	b.OnMenuClosed = E.noop
	b.isSkinned = true
end

local function skinFilterButton(b)
	if not b or b.isSkinned then return end
	if b.bg then
		hideTex(b.bg)
		b.bg.Show = E.noop
		b.bg.SetTexture = E.noop
	end
	b:Height(22)
	b:SetTemplate(nil, true)
	b:SetScript("OnEnter", S.SetModifiedBackdrop)
	b:SetScript("OnLeave", S.SetOriginalBackdrop)
	b:SetScript("OnMouseDown", nil)
	b:SetScript("OnMouseUp", nil)
	b.isSkinned = true
end

S:AddCallbackForAddon("PrimeAuctionHouse", "Skin_PrimeAuctionHouse", function()
	if not E.private.skins.blizzard.enable or not E.private.skins.blizzard.auctionhouse then return end
	if E.private.skins.prime and (E.private.skins.prime.enable == false or E.private.skins.prime.primeAuctionHouse == false) then return end

	local A = _G.PrimeAH
	if not A or not A.frame then return end

	local f = A.frame
	local K = A.K

	-- Расширяем и выравниваем главное окно
	f:Width(940)
	f:Height(570)
	if _G.UIPanelWindows and _G.UIPanelWindows["PrimeAuctionHouseFrame"] then
		_G.UIPanelWindows["PrimeAuctionHouseFrame"].width = 960
	end

	-- Главное окно
	hideTex(f.Bg)
	if f.TopTileStreaks then
		f.TopTileStreaks:SetScript("OnSizeChanged", nil)
		f.TopTileStreaks:Hide()
	end
	if f.NineHost then
		killNineSlice(f.NineSlice)
		f.NineHost:Hide()
	end
	if f.PortraitContainer then
		f.PortraitContainer:Hide()
	end

	f:SetTemplate("Transparent")

	if f.TitleContainer then
		f.TitleContainer:ClearAllPoints()
		f.TitleContainer:Point("TOPLEFT", f, "TOPLEFT", 12, -2)
		f.TitleContainer:Point("TOPRIGHT", f, "TOPRIGHT", -30, -2)
	end

	if f.CloseButton then
		S:HandleCloseButton(f.CloseButton)
		f.CloseButton:ClearAllPoints()
		f.CloseButton:Point("TOPRIGHT", f, "TOPRIGHT", -4, -4)
	end

	if f.MoneyFrameInset then
		if f.MoneyFrameInset.Bg then f.MoneyFrameInset.Bg:Hide() end
		killNineSlice(f.MoneyFrameInset.NineSlice)
		f.MoneyFrameInset:SetTemplate("Default")
		f.MoneyFrameInset:ClearAllPoints()
		f.MoneyFrameInset:Point("TOPLEFT", f, "BOTTOMLEFT", 8, 32)
		f.MoneyFrameInset:Point("BOTTOMRIGHT", f, "BOTTOMLEFT", 198, 8)
	end
	if f.MoneyFrameBorder then
		f.MoneyFrameBorder:StripTextures()
		if f.MoneyFrameInset then
			f.MoneyFrameBorder:ClearAllPoints()
			f.MoneyFrameBorder:Point("LEFT", f.MoneyFrameInset, "LEFT", 3, 0)
			f.MoneyFrameBorder:Point("RIGHT", f.MoneyFrameInset, "RIGHT", -3, 0)
		end
	end

	-- Нижние вкладки
	skinPrimeTab(f.BuyTab)
	skinPrimeTab(f.SellTab)
	skinPrimeTab(f.AuctionsTab)

	if K and K.SelectTab and not K._elvSelectTabHooked then
		K._elvSelectTabHooked = true
		hooksecurefunc(K, "SelectTab", function(b, sel)
			if b and b.isSkinned then
				updatePrimeTabState(b, sel)
			end
		end)
	end

	if A.GiantIcon and not A._elvGiantIconHooked then
		A._elvGiantIconHooked = true
		hooksecurefunc(A, "GiantIcon", function(btn, icon, r, g, b)
			if not btn then return end
			if btn.Icon then
				btn.Icon:SetTexCoord(unpack(E.TexCoords))
			end
			if btn.backdrop then
				if icon and r then
					btn.backdrop:SetBackdropBorderColor(r, g, b)
				else
					btn.backdrop:SetBackdropBorderColor(unpack(E.media.bordercolor))
				end
			end
		end)
	end

	-- Вкладка «Купить»: верхняя панель поиска
	local bar = A.panels and A.panels.search
	if bar then
		bar:ClearAllPoints()
		bar:Point("TOPLEFT", f, "TOPLEFT", 204, -29)
		bar:Point("TOPRIGHT", f, "TOPRIGHT", -8, -29)
		skinSquareButton(bar.FavoritesSearchButton)
		skinEditBox(bar.SearchBox, 0, 0)
		S:HandleButton(bar.SearchButton)
		skinFilterButton(bar.FilterButton)
		if bar.SearchBox and bar.FavoritesSearchButton and bar.FilterButton then
			bar.SearchBox:ClearAllPoints()
			bar.SearchBox:Point("LEFT", bar.FavoritesSearchButton, "RIGHT", 9, 0)
			bar.SearchBox:Point("RIGHT", bar.FilterButton, "LEFT", -10, 0)
		end
	end

	-- Вкладка «Купить»: дерево категорий
	local cl = A.panels and A.panels.cats
	if cl then
		hideTex(cl.Background)
		killNineSlice(cl.NineSlice)
		cl:SetTemplate("Transparent")
		cl:ClearAllPoints()
		cl:Width(190)
		cl:Point("TOPLEFT", f, "TOPLEFT", 8, -73)
		if f.MoneyFrameInset then
			cl:Point("BOTTOM", f.MoneyFrameInset, "TOP", 0, 6)
		else
			cl:Point("BOTTOM", f, "BOTTOM", 0, 38)
		end
		skinPrimeScrollBar(cl.ScrollBar)

		local function skinCatButtons()
			if not cl.buttons then return end
			for _, b in ipairs(cl.buttons) do
				if not b.isSkinned then
					b:CreateBackdrop("Default", true)
					b.isSkinned = true
				end
				if cl.Box then
					b:Point("RIGHT", cl.Box, "RIGHT", 0, 0)
				end
				if b.NormalTex then b.NormalTex:SetAlpha(0) end
				if b.Lines then hideTex(b.Lines) end
				if b.backdrop then
					b.backdrop:ClearAllPoints()
					if b.level == 1 then
						b.backdrop:Point("TOPLEFT", b, "TOPLEFT", 0, -1)
						b.backdrop:Point("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 1)
						b.backdrop:Show()
					elseif b.level == 2 then
						b.backdrop:Point("TOPLEFT", b, "TOPLEFT", 10, -1)
						b.backdrop:Point("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 1)
						b.backdrop:Show()
					else
						b.backdrop:Hide()
					end
				end
				if b.SelectedTex then
					b.SelectedTex:SetTexture(E.Media.Textures.Highlight)
					b.SelectedTex:SetTexCoord(0, 1, 0, 1)
					b.SelectedTex:SetVertexColor(1, 0.82, 0, 0.28)
					b.SelectedTex:SetBlendMode("ADD")
					b.SelectedTex:ClearAllPoints()
					local leftOff = b.level == 1 and 1 or (b.level == 2 and 11 or 18)
					b.SelectedTex:Point("TOPLEFT", b, "TOPLEFT", leftOff, -2)
					b.SelectedTex:Point("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 2)
				end
				if b.HighlightTex then
					b.HighlightTex:SetTexture(E.Media.Textures.Highlight)
					b.HighlightTex:SetTexCoord(0, 1, 0, 1)
					b.HighlightTex:SetVertexColor(1, 1, 1, 0.14)
					b.HighlightTex:SetBlendMode("ADD")
					b.HighlightTex:ClearAllPoints()
					local leftOff = b.level == 1 and 1 or (b.level == 2 and 11 or 18)
					b.HighlightTex:Point("TOPLEFT", b, "TOPLEFT", leftOff, -2)
					b.HighlightTex:Point("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 2)
				end
			end
		end

		hooksecurefunc(cl, "Refresh", skinCatButtons)
		cl:Refresh()
	end

	-- Вкладка «Купить»: общий список
	local br = A.panels and A.panels.browse
	if br and cl then
		br:ClearAllPoints()
		br:Point("TOPLEFT", cl, "TOPRIGHT", 6, 0)
		br:Point("BOTTOM", cl, "BOTTOM", 0, 0)
		br:Point("RIGHT", f, "RIGHT", -8, 0)
	end
	if A.browse and A.browse.list then
		local list = A.browse.list
		if br then
			list:ClearAllPoints()
			list:Point("TOPLEFT", br, "TOPLEFT", 0, -1)
			list:Point("BOTTOMRIGHT", br, "BOTTOMRIGHT", 0, 0)
		end
		if list.cols and list.cols[1] then
			list.cols[1].width = 186
		end
		skinPrimeList(list)
		list:Layout()
		list:Refresh()
	end

	-- Покупка расходников (CommoditiesBuyFrame)
	local cb = A.panels and A.panels.commBuy
	if cb then
		if cl then
			cb:ClearAllPoints()
			cb:Point("TOPLEFT", cl, "TOPRIGHT", 6, 4)
			cb:Point("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 10)
		end
		if cb.BackButton then
			cb.BackButton:ClearAllPoints()
			cb.BackButton:Point("TOPLEFT", cb, "TOPLEFT", 0, -6)
			S:HandleButton(cb.BackButton)
		end
		if cb.BuyDisplay then
			local disp = cb.BuyDisplay
			hideTex(disp.Background)
			killNineSlice(disp.NineSlice)
			disp:SetTemplate("Transparent")
			disp:ClearAllPoints()
			disp:Width(395)
			if cb.BackButton then
				disp:Point("TOPLEFT", cb.BackButton, "BOTTOMLEFT", 0, -10)
			else
				disp:Point("TOPLEFT", cb, "TOPLEFT", 0, -38)
			end
			disp:Point("BOTTOM", cb, "BOTTOM", 0, 0)
			skinItemDisplay(disp.ItemDisplay)
			if disp.QuantityInput then
				skinEditBox(disp.QuantityInput.InputBox, 4, 4)
				S:HandleButton(disp.QuantityInput.MaxButton)
			end
			S:HandleButton(disp.BuyButton)
		end
		if cb.ItemList then
			if cb.BuyDisplay then
				cb.ItemList:ClearAllPoints()
				cb.ItemList:Point("TOPLEFT", cb.BuyDisplay, "TOPRIGHT", 6, 0)
				cb.ItemList:Point("BOTTOMRIGHT", cb, "BOTTOMRIGHT", 0, 0)
			end
			if cb.ItemList.cols and cb.ItemList.cols[1] then
				cb.ItemList.cols[1].width = 164
			end
			skinPrimeList(cb.ItemList)
			cb.ItemList:Layout()
			cb.ItemList:Refresh()
		end
		if cb.Refresh then
			cb.Refresh:ClearAllPoints()
			cb.Refresh:Point("TOPRIGHT", cb, "TOPRIGHT", -4, -6)
			skinSquareButton(cb.Refresh.RefreshButton)
		end
	end

	-- Покупка экипировки (ItemBuyFrame)
	local ib = A.panels and A.panels.itemBuy
	if ib then
		if cl then
			ib:ClearAllPoints()
			ib:Point("TOPLEFT", cl, "TOPRIGHT", 6, 4)
			ib:Point("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 10)
		end
		if ib.BackButton then
			ib.BackButton:ClearAllPoints()
			ib.BackButton:Point("TOPLEFT", ib, "TOPLEFT", 0, -6)
			S:HandleButton(ib.BackButton)
		end
		if ib.ItemDisplay then
			ib.ItemDisplay:ClearAllPoints()
			if ib.BackButton then
				ib.ItemDisplay:Point("TOPLEFT", ib.BackButton, "BOTTOMLEFT", 0, -10)
			else
				ib.ItemDisplay:Point("TOPLEFT", ib, "TOPLEFT", 0, -38)
			end
			ib.ItemDisplay:Point("RIGHT", ib, "RIGHT", 0, 0)
			skinItemDisplay(ib.ItemDisplay)
		end
		S:HandleButton(ib.BuyoutButton)
		skinMoneyInput(ib.BidAmount, false)
		S:HandleButton(ib.BidButton)
		if ib.BidFrame and ib.BuyoutFrame then
			ib.BidFrame:Width(306)
			ib.BidFrame:ClearAllPoints()
			ib.BidFrame:Point("RIGHT", ib.BuyoutFrame, "LEFT", -10, 0)
		end
		if ib.BidButton and ib.BidAmount then
			local anchorTarget = ib.BidAmount.Copper or ib.BidAmount
			ib.BidButton:ClearAllPoints()
			ib.BidButton:Point("LEFT", anchorTarget, "RIGHT", 10, 0)
		end
		if ib.ItemList then
			if ib.ItemList.cols then
				if ib.ItemList.cols[1] then ib.ItemList.cols[1].width = 156 end
				if ib.ItemList.cols[2] then ib.ItemList.cols[2].width = 164 end
			end
			ib.ItemList:ClearAllPoints()
			if ib.ItemDisplay then
				ib.ItemList:Point("TOPLEFT", ib.ItemDisplay, "BOTTOMLEFT", 0, -8)
			end
			if ib.BuyoutFrame then
				ib.ItemList:Point("BOTTOM", ib.BuyoutFrame, "TOP", 0, 8)
			end
			ib.ItemList:Point("RIGHT", ib, "RIGHT", 0, 0)
			skinPrimeList(ib.ItemList)
			ib.ItemList:Layout()
			ib.ItemList:Refresh()
		end
		if ib.Refresh then
			ib.Refresh:ClearAllPoints()
			ib.Refresh:Point("TOPRIGHT", ib, "TOPRIGHT", -4, -6)
			skinSquareButton(ib.Refresh.RefreshButton)
		end
	end

	-- Диалог подтверждения покупки
	local dlg = A.dlg
	if dlg then
		if dlg.Bg then dlg.Bg:Hide() end
		killNineSlice(dlg.NineSlice)
		dlg:SetTemplate("Transparent")
		S:HandleButton(dlg.BuyNowButton)
		S:HandleButton(dlg.CancelButton)
		S:HandleButton(dlg.OkayButton)
	end

	-- Вкладка «Продать»
	local sf = A.panels and A.panels.sell
	if sf then
		hideTex(sf.Background)
		killNineSlice(sf.NineSlice)
		sf:SetTemplate("Transparent")
		sf:ClearAllPoints()
		sf:Width(380)
		sf:Point("TOPLEFT", f, "TOPLEFT", 8, -69)
		if f.MoneyFrameInset then
			sf:Point("BOTTOM", f.MoneyFrameInset, "TOP", 0, 6)
		else
			sf:Point("BOTTOM", f, "BOTTOM", 0, 38)
		end

		hideTex(sf.TabLeft)
		hideTex(sf.TabMiddle)
		hideTex(sf.TabRight)
		if sf.TabLabel then
			local tabBg = CreateFrame("Frame", nil, sf)
			tabBg:SetTemplate("Default")
			tabBg:SetFrameLevel(sf:GetFrameLevel())
			sf.TabLabel:ClearAllPoints()
			sf.TabLabel:Point("BOTTOMLEFT", sf, "TOPLEFT", 22, 5)
			tabBg:Point("TOPLEFT", sf.TabLabel, "TOPLEFT", -10, 5)
			tabBg:Point("BOTTOMRIGHT", sf.TabLabel, "BOTTOMRIGHT", 10, -5)
			sf.TabLabel:SetParent(tabBg)
		end

		skinItemDisplay(sf.ItemDisplay)
		if sf.QuantityInput then
			skinEditBox(sf.QuantityInput.InputBox, 4, 4)
			S:HandleButton(sf.QuantityInput.MaxButton)
		end
		if sf.SecondaryPriceInput then
			skinMoneyInput(sf.SecondaryPriceInput.Money, true)
		end
		if sf.PriceInput then
			skinMoneyInput(sf.PriceInput.Money, true)
		end
		if sf.Duration then
			skinDropdown(sf.Duration.Dropdown)
		end
		S:HandleButton(sf.PostButton)
		if sf.BuyoutModeCheckButton then
			S:HandleCheckBox(sf.BuyoutModeCheckButton)
		end

		if sf.lists then
			for _, l in pairs(sf.lists) do
				l:ClearAllPoints()
				l:Point("TOPLEFT", sf, "TOPRIGHT", 6, 0)
				l:Point("BOTTOM", sf, "BOTTOM", 0, 0)
				l:Point("RIGHT", f, "RIGHT", -8, 0)
				if l.cols and l.cols[1] then
					l.cols[1].width = 160
				end
				skinPrimeList(l)
				l:Layout()
				l:Refresh()
				if l.Refresh2 then
					skinSquareButton(l.Refresh2.RefreshButton)
				end
			end
		end
	end

	-- Вкладка «Аукционы» (Мои лоты / Ставки)
	local af = A.panels and A.panels.auctions
	if af then
		af:ClearAllPoints()
		af:Point("TOPLEFT", f, "TOPLEFT", 8, -42)
		af:Point("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 8)

		skinPrimeTab(af.AuctionsTab)
		skinPrimeTab(af.BidsTab)
		if af.CancelAuctionButton then
			af.CancelAuctionButton:ClearAllPoints()
			af.CancelAuctionButton:Point("BOTTOMRIGHT", af, "BOTTOMRIGHT", 0, 0)
			S:HandleButton(af.CancelAuctionButton)
		end
		if af.BuyoutFrame and af.CancelAuctionButton then
			af.BuyoutFrame:ClearAllPoints()
			af.BuyoutFrame:Point("RIGHT", af.CancelAuctionButton, "RIGHT", 0, 0)
		end
		S:HandleButton(af.BuyoutButton)
		skinMoneyInput(af.BidAmount, false)
		S:HandleButton(af.BidButton)
		if af.BidFrame and af.BuyoutFrame then
			af.BidFrame:Width(306)
			af.BidFrame:ClearAllPoints()
			af.BidFrame:Point("RIGHT", af.BuyoutFrame, "LEFT", -10, 0)
		end
		if af.BidButton and af.BidAmount then
			local anchorTarget = af.BidAmount.Copper or af.BidAmount
			af.BidButton:ClearAllPoints()
			af.BidButton:Point("LEFT", anchorTarget, "RIGHT", 10, 0)
		end

		local sl = af.SummaryList
		if sl then
			hideTex(sl.Background)
			killNineSlice(sl.NineSlice)
			sl:SetTemplate("Transparent")
			sl:ClearAllPoints()
			sl:Width(190)
			if af.AuctionsTab then
				sl:Point("TOP", af.AuctionsTab, "BOTTOM", 0, 0)
			end
			if af.CancelAuctionButton then
				sl:Point("BOTTOM", af.CancelAuctionButton, "TOP", 0, 8)
			end
			sl:Point("LEFT", af, "LEFT", 0, 0)
			skinPrimeScrollBar(sl.ScrollBar)

			local function skinSummaryLines()
				if not sl.lines then return end
				for _, b in ipairs(sl.lines) do
					if not b.isSkinned then
						if b.Icon and b.IconBorder then
							b.Icon:SetTexCoord(unpack(E.TexCoords))
							b.Icon:SetDrawLayer("ARTWORK")
							b.IconBorder:SetDrawLayer("BORDER")
							b.IconBorder:SetTexture(E.media.blankTex)
							b.IconBorder:SetTexCoord(0, 1, 0, 1)
						end
						if b.Sel then
							b.Sel:SetTexture(E.Media.Textures.Highlight)
							b.Sel:SetTexCoord(0, 1, 0, 1)
							b.Sel:SetVertexColor(1, 0.82, 0, 0.25)
						end
						for i = 1, b:GetNumRegions() do
							local region = select(i, b:GetRegions())
							if region and region:IsObjectType("Texture") and region:GetDrawLayer() == "HIGHLIGHT" then
								region:SetTexture(E.Media.Textures.Highlight)
								region:SetTexCoord(0, 1, 0, 1)
								region:SetVertexColor(1, 1, 1, 0.12)
							end
						end
						b.isSkinned = true
					end
				end
			end

			hooksecurefunc(sl, "Refresh", skinSummaryLines)
			sl:Refresh()
		end

		if af.AllAuctionsList then
			if sl then
				af.AllAuctionsList:ClearAllPoints()
				af.AllAuctionsList:Point("TOP", sl, "TOP", 0, 0)
				af.AllAuctionsList:Point("LEFT", sl, "RIGHT", 6, 0)
				af.AllAuctionsList:Point("RIGHT", af, "RIGHT", 0, 0)
				af.AllAuctionsList:Point("BOTTOM", sl, "BOTTOM", 0, 0)
			end
			if af.AllAuctionsList.cols then
				if af.AllAuctionsList.cols[2] then af.AllAuctionsList.cols[2].width = 152 end
				if af.AllAuctionsList.cols[3] then af.AllAuctionsList.cols[3].width = 152 end
			end
			skinPrimeList(af.AllAuctionsList)
			af.AllAuctionsList:Layout()
			af.AllAuctionsList:Refresh()
		end
		if af.Refresh then skinSquareButton(af.Refresh.RefreshButton) end
	end

	-- Выпадающее меню K.ShowMenu (фильтры, длительность, ПКМ избранное)
	if K and K.ShowMenu and not K._elvShowMenuHooked then
		K._elvShowMenuHooked = true
		hooksecurefunc(K, "ShowMenu", function()
			local m = _G.PrimeAHMenu
			if not m then return end
			if not m.isSkinned then
				m:StripTextures()
				m:SetTemplate("Transparent")
				m.isSkinned = true
			end
			if m.rows then
				for _, r in ipairs(m.rows) do
					if not r.isSkinned then
						if r.check then
							r.check:SetTexture(E.media.blankTex)
							r.check:SetTexCoord(0, 1, 0, 1)
							r.check:SetVertexColor(0.2, 0.2, 0.2, 1)
							r.check:Size(12, 12)
						end
						if r.tick then
							r.tick:SetTexture(E.Media.Textures.Melli)
							r.tick:SetTexCoord(0, 1, 0, 1)
							r.tick:SetVertexColor(1, 0.82, 0, 0.9)
							r.tick:Size(8, 8)
							if r.check then
								r.tick:ClearAllPoints()
								r.tick:Point("CENTER", r.check, "CENTER", 0, 0)
							end
						end
						local hl = r:GetHighlightTexture()
						if hl then
							hl:SetTexture(E.Media.Textures.Highlight)
							hl:SetTexCoord(0, 1, 0, 1)
							hl:SetVertexColor(1, 1, 1, 0.12)
						end
						r.isSkinned = true
					end
					if r.widget and not r.widget.isSkinned then
						for _, child in ipairs({ r.widget:GetChildren() }) do
							if child.IsObjectType and child:IsObjectType("EditBox") then
								skinEditBox(child, 0, 0)
							end
						end
						r.widget.isSkinned = true
					end
				end
			end
		end)
	end
end)
