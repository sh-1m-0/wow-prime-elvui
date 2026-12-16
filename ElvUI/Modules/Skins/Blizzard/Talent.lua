local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local unpack = unpack
--WoW API / Variables

S:AddCallbackForAddon("Blizzard_TalentUI", "Skin_Blizzard_TalentUI", function()
	if not E.private.skins.blizzard.enable or not E.private.skins.blizzard.talent then return end

	PlayerTalentFrame:StripTextures(true)
	PlayerTalentFrame:CreateBackdrop("Transparent")
	PlayerTalentFrame.backdrop:Point("TOPLEFT", 11, -12)
	PlayerTalentFrame.backdrop:Point("BOTTOMRIGHT", -32, 76)

	S:SetBackdropHitRect(PlayerTalentFrame)


do
		local TALENT_CHARFRAME_OFFSET = 211

		-- numTalentGroups, numPetTalentGroups
		-- force = true
		local function UpdateTalentFrameOffset(numTalentGroups, numPetTalentGroups, force)
			if not numTalentGroups or not numPetTalentGroups then
				numTalentGroups = GetNumTalentGroups(false, false)
				numPetTalentGroups = GetNumTalentGroups(false, true)
			end

			local needOffset = (numTalentGroups + numPetTalentGroups) > 1

			if needOffset then
				if force or not PlayerTalentFrame.ElvUI_OffsetActive then
					S:SetUIPanelWindowInfo(PlayerTalentFrame, "width", nil, TALENT_CHARFRAME_OFFSET)
					PlayerTalentFrame.ElvUI_OffsetActive = true
				end
			else
				if force or PlayerTalentFrame.ElvUI_OffsetActive then
					S:SetUIPanelWindowInfo(PlayerTalentFrame, "width")
					PlayerTalentFrame.ElvUI_OffsetActive = false
				end
			end
		end

		PlayerTalentFrame.ElvUI_UpdateTalentOffset = UpdateTalentFrameOffset

		if not PlayerTalentFrame.ElvUI_TalentOffsetHooked then
			PlayerTalentFrame.ElvUI_TalentOffsetHooked = true

			hooksecurefunc("PlayerTalentFrame_UpdateSpecs", function(_, numTalentGroups, _, numPetTalentGroups)
				UpdateTalentFrameOffset(numTalentGroups, numPetTalentGroups)
			end)
		end

		UpdateTalentFrameOffset(nil, nil, true)
	end

	S:HandleCloseButton(PlayerTalentFrameCloseButton, PlayerTalentFrame.backdrop)

	local function glyphFrameOnShow(self)
		if GlyphFrame and GlyphFrame:IsShown() then
			self:Hide()
		end
	end

	PlayerTalentFrameStatusFrame:HookScript("OnShow", glyphFrameOnShow)
	PlayerTalentFrameActivateButton:HookScript("OnShow", glyphFrameOnShow)

	PlayerTalentFrameStatusFrame:StripTextures()
	PlayerTalentFramePointsBar:StripTextures()
	PlayerTalentFramePreviewBar:StripTextures()

	S:HandleButton(PlayerTalentFrameActivateButton)
	S:HandleButton(PlayerTalentFrameResetButton)
	S:HandleButton(PlayerTalentFrameLearnButton)

	if PlayerTalentFramePointsBarResetButton then
		S:HandleButton(PlayerTalentFramePointsBarResetButton)
	end

	--PlayerTalentFramePreviewBarFiller:StripTextures()

	PlayerTalentFrameScrollFrame:StripTextures()
	PlayerTalentFrameScrollFrame:CreateBackdrop("Default")
	S:HandleScrollBar(PlayerTalentFrameScrollFrameScrollBar)

	for i = 1, MAX_NUM_TALENTS do
		local talent = _G["PlayerTalentFrameTalent"..i]
		local icon = _G["PlayerTalentFrameTalent"..i.."IconTexture"]
		local rank = _G["PlayerTalentFrameTalent"..i.."Rank"]

		if talent then
			talent:StripTextures()
			talent:SetTemplate("Default")
			talent:StyleButton()

			icon:SetInside()
			icon:SetTexCoord(unpack(E.TexCoords))
			icon:SetDrawLayer("ARTWORK")

			rank:SetFont(E.LSM:Fetch("font", E.db.general.font), 12, "OUTLINE")
		end
	end

	for i = 1, 5 do
		S:HandleTab(_G["PlayerTalentFrameTab"..i])
	end

	for i = 1, MAX_TALENT_TABS do
		local tab = _G["PlayerSpecTab"..i]
		tab:GetRegions():Hide()

		tab:SetTemplate("Default")
		tab:StyleButton(nil, true)

		tab:GetNormalTexture():SetInside()
		tab:GetNormalTexture():SetTexCoord(unpack(E.TexCoords))
	end

	PlayerTalentFrameStatusFrame:Point("TOPLEFT", 57, -40)
	PlayerTalentFrameActivateButton:Point("TOP", 0, -40)

	PlayerTalentFrameScrollFrame:Width(302)
	PlayerTalentFrameScrollFrame:Point("TOPRIGHT", PlayerTalentFrame, "TOPRIGHT", -62, -77)
	PlayerTalentFrameScrollFrame:SetPoint("BOTTOM", PlayerTalentFramePointsBar, "TOP", 0, 0)

	PlayerTalentFrameScrollFrameScrollBar:Point("TOPLEFT", PlayerTalentFrameScrollFrame, "TOPRIGHT", 4, -18)
	PlayerTalentFrameScrollFrameScrollBar:Point("BOTTOMLEFT", PlayerTalentFrameScrollFrame, "BOTTOMRIGHT", 4, 18)

	PlayerTalentFrameResetButton:Point("RIGHT", -4, 1)
	PlayerTalentFrameLearnButton:Point("RIGHT", PlayerTalentFrameResetButton, "LEFT", -3, 0)

	PlayerSpecTab1:Point("TOPLEFT", PlayerTalentFrame, "TOPRIGHT", -33, -65)
	PlayerSpecTab1.ClearAllPoints = E.noop
	PlayerSpecTab1.SetPoint = E.noop

	PlayerTalentFrameTab1:Point("BOTTOMLEFT", 11, 46)

	-- Широкое окно талантов (3 ветки рядом, порт нового стиля WoW Prime в дизайне ElvUI)
	do
		local W, HGT, COL, CH = 946, 608, 302, 496
		local ru = GetLocale() == "ruRU"
		local function tr(a, b) return ru and a or b end
		local blankTex = (E and E.media and E.media.blankTex) or "Interface\\Buttons\\WHITE8x8"

		local book = nil
		local useSingleTree = false
		local paint

		local function native(suffix)
			return _G["PlayerTalentFrame"..suffix]
		end

		local function isBtnEnabled(btn)
			if not btn or not btn:IsShown() then return false end
			local on = btn:IsEnabled()
			return on and on ~= 0
		end

		local function selectedTab()
			return PanelTemplates_GetSelectedTab and PanelTemplates_GetSelectedTab(PlayerTalentFrame) or 1
		end

		local function getSource(btn)
			return btn and btn.sourceName and _G[btn.sourceName]
		end

		local function relayClick(btn, mouseButton)
			local src = getSource(btn)
			if PlayerTalentFrame and PlayerTalentFrame:IsShown() and isBtnEnabled(src) then
				src:Click(mouseButton)
				if paint then paint() end
			end
		end

		local function hideTooltip(self)
			if GameTooltip:IsOwned(self) then
				GameTooltip:Hide()
			end
		end

		local function setNativeBackdropHidden(hidden)
			if PlayerTalentFrame and PlayerTalentFrame.backdrop then
				PlayerTalentFrame.backdrop:SetAlpha(hidden and 0 or 1)
			end
		end

		local function restoreGlyphs()
			local h = book and book.glyphHome
			if not h then return end
			book.glyphHome = nil

			local target = h.target
			if target then
				target:ClearAllPoints()
				target:SetScale(h.scale)
				target:SetFrameStrata(h.strata)
				target:SetFrameLevel(h.level)
				for i = 1, #h do
					target:SetPoint(unpack(h[i]))
				end
			end

			if book.columns then
				for i = 1, #book.columns do
					book.columns[i]:Show()
				end
			end
			if book.shade then book.shade:Hide() end
			if book.back then book.back:Hide() end
			if book.single then book.single:Show() end
			if book.note then book.note:Show() end
		end

		local function showSingleTree()
			restoreGlyphs()
			if book then book:Hide() end
			setNativeBackdropHidden(false)
			if book and book.expand then
				if PlayerTalentFrame:IsShown() and not PlayerTalentFrame.pet and not PlayerTalentFrame.inspect and selectedTab() ~= 4 then
					book.expand:Show()
				else
					book.expand:Hide()
				end
			end
		end

		local function syncControl(btn)
			local src = getSource(btn)
			if not src or not src:IsShown() then
				btn:Hide()
				return
			end
			btn:SetText(src:GetText() or "")
			if isBtnEnabled(src) then
				btn:Enable()
				btn:SetAlpha(1)
			else
				btn:Disable()
				btn:SetAlpha(0.5)
			end
			btn:Show()
		end

		local function makeElvButton(parent, width, height, text, sourceSuffix)
			local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
			b:SetSize(width, height)
			if text then b:SetText(text) end
			S:HandleButton(b)
			local fs = b:GetFontString()
			if fs and fs.FontTemplate then
				fs:FontTemplate(nil, 12)
			end
			if sourceSuffix then
				b.sourceName = "PlayerTalentFrame"..sourceSuffix
				b:SetScript("OnClick", relayClick)
			end
			return b
		end

		local function tipNode(btn)
			if not btn.entry then return end
			GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
			GameTooltip:SetTalent(btn.tree, btn.entry.id, false, false, PlayerTalentFrame.talentGroup, GetCVarBool("previewTalents"))
		end

		local function onNodeClick(btn, mouseButton)
			local e = btn.entry
			if not e or not book or not book:IsVisible() or PlayerTalentFrame.pet or PlayerTalentFrame.inspect or btn.group ~= PlayerTalentFrame.talentGroup then
				return
			end
			if selectedTab() ~= btn.tree then
				local tab = native("Tab"..btn.tree)
				if not isBtnEnabled(tab) then return end
				tab:Click("LeftButton")
			end
			if selectedTab() ~= btn.tree or btn.group ~= PlayerTalentFrame.talentGroup or PlayerTalentFrame.pet or PlayerTalentFrame.inspect or not book:IsVisible() then
				return
			end
			local src = native("Talent"..e.id)
			if not isBtnEnabled(src) or src:GetID() ~= e.id then return end
			local name, icon, tier, col = GetTalentInfo(btn.tree, e.id, false, false, PlayerTalentFrame.talentGroup)
			if name ~= e.name or icon ~= e.icon or tier ~= e.tier or col ~= e.col then return end
			src:Click(mouseButton)
			if paint then paint() end
		end

		local function getOrCreateNode(colFrame, index)
			local b = colFrame.nodes[index]
			if b then return b end

			b = CreateFrame("Button", nil, colFrame)
			colFrame.nodes[index] = b
			b.tree = colFrame.tree
			b:RegisterForClicks("LeftButtonUp", "RightButtonUp")

			b.rim = b:CreateTexture(nil, "BACKGROUND")
			b.rim:SetAllPoints(b)
			b.rim:SetTexture(blankTex)
			b.rim:SetVertexColor(0.35, 0.35, 0.35, 1)

			local innerBg = b:CreateTexture(nil, "BORDER")
			innerBg:SetPoint("TOPLEFT", 1, -1)
			innerBg:SetPoint("BOTTOMRIGHT", -1, 1)
			innerBg:SetTexture(blankTex)
			innerBg:SetVertexColor(0.03, 0.03, 0.03, 1)

			b.pic = b:CreateTexture(nil, "ARTWORK")
			b.pic:SetPoint("TOPLEFT", 2, -2)
			b.pic:SetPoint("BOTTOMRIGHT", -2, 2)
			b.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			local hl = b:CreateTexture(nil, "HIGHLIGHT")
			hl:SetPoint("TOPLEFT", 2, -2)
			hl:SetPoint("BOTTOMRIGHT", -2, 2)
			hl:SetTexture(1, 1, 1, 0.25)

			b.badge = CreateFrame("Frame", nil, b)
			b.badge:SetSize(26, 14)
			b.badge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 5, -4)
			b.badge:SetTemplate("Default")
			b.badge:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
			b.badge:SetFrameLevel(b:GetFrameLevel() + 3)

			b.rank = b.badge:CreateFontString(nil, "OVERLAY")
			b.rank:FontTemplate(nil, 10, "OUTLINE")
			b.rank:SetPoint("CENTER", b.badge, "CENTER", 0, 0)

			b:SetScript("OnClick", onNodeClick)
			b:SetScript("OnEnter", tipNode)
			b:SetScript("OnLeave", hideTooltip)
			b:SetScript("OnHide", hideTooltip)
			return b
		end

		local function addLineSegment(colFrame, x1, y1, x2, y2, active)
			if x1 == x2 and y1 == y2 then return end
			colFrame.usedLines = colFrame.usedLines + 1
			local t = colFrame.lines[colFrame.usedLines]
			if not t then
				t = colFrame:CreateTexture(nil, "ARTWORK")
				t:SetTexture(blankTex)
				colFrame.lines[colFrame.usedLines] = t
			end
			if active then
				t:SetVertexColor(0.95, 0.78, 0.25, 0.95)
			else
				t:SetVertexColor(0.45, 0.45, 0.45, 0.75)
			end
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", colFrame, "TOPLEFT", math.min(x1, x2) - 1, -math.min(y1, y2) + 1)
			t:SetSize(math.abs(x2 - x1) + 2, math.abs(y2 - y1) + 2)
			t:Show()
		end

		local function connectPrereqs(colFrame, entry, grid, ...)
			local count = select("#", ...)
			for i = 1, count, 4 do
				local pRow, pCol = select(i, ...)
				local parentEntry = pRow and pCol and grid[pRow * 10 + pCol]
				if parentEntry then
					local lit = (parentEntry.rank > 0) and entry.met
					local midY = (parentEntry.y + entry.y) / 2
					if parentEntry.x == entry.x or parentEntry.y == entry.y then
						addLineSegment(colFrame, parentEntry.x, parentEntry.y, entry.x, entry.y, lit)
					else
						addLineSegment(colFrame, parentEntry.x, parentEntry.y, parentEntry.x, midY, lit)
						addLineSegment(colFrame, parentEntry.x, midY, entry.x, midY, lit)
						addLineSegment(colFrame, entry.x, midY, entry.x, entry.y, lit)
					end
				end
			end
		end

		local function createColumn(treeIndex)
			local p = CreateFrame("Frame", nil, book)
			p:SetPoint("TOPLEFT", book, "TOPLEFT", 12 + 310 * (treeIndex - 1), -68)
			p:SetSize(COL, CH)
			p:SetTemplate("Default")
			p:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
			p.nodes, p.lines, p.art, p.tree = {}, {}, {}, treeIndex

			local function addArtPiece(key, x, y, w, h, u, v)
				local art = p:CreateTexture(nil, "BORDER")
				art:SetPoint("TOPLEFT", p, "TOPLEFT", x, -y)
				art:SetSize(w, h)
				art:SetTexCoord(0, u, 0, v)
				art:SetVertexColor(0.75, 0.75, 0.75)
				p.art[key] = art
			end
			addArtPiece("TopLeft",     1,  40, 256, 351, 1,      1)
			addArtPiece("TopRight",  257,  40,  44, 351, 0.6875, 1)
			addArtPiece("BottomLeft",  1, 391, 256, 104, 1,      0.5859375)
			addArtPiece("BottomRight",257,391,  44, 104, 0.6875, 0.5859375)

			p.shade = p:CreateTexture(nil, "ARTWORK")
			p.shade:SetPoint("TOPLEFT", 1, -40)
			p.shade:SetPoint("BOTTOMRIGHT", -1, 1)
			p.shade:SetTexture(blankTex)
			p.shade:SetVertexColor(0.02, 0.02, 0.02, 0.25)

			local cap = CreateFrame("Frame", nil, p)
			cap:SetPoint("TOPLEFT", 1, -1)
			cap:SetSize(COL - 2, 39)

			local capBg = cap:CreateTexture(nil, "BACKGROUND")
			capBg:SetAllPoints(cap)
			capBg:SetTexture(blankTex)
			capBg:SetVertexColor(0.09, 0.09, 0.09, 0.95)

			p.focus = cap:CreateTexture(nil, "BORDER")
			p.focus:SetAllPoints(cap)
			p.focus:SetTexture(blankTex)
			p.focus:SetVertexColor(1, 0.82, 0.2, 0.14)

			local capLine = cap:CreateTexture(nil, "ARTWORK")
			capLine:SetPoint("BOTTOMLEFT", cap, "BOTTOMLEFT", 0, 0)
			capLine:SetPoint("BOTTOMRIGHT", cap, "BOTTOMRIGHT", 0, 0)
			capLine:SetHeight(1)
			capLine:SetTexture(blankTex)
			capLine:SetVertexColor(0.28, 0.28, 0.28, 0.9)

			local iconHolder = CreateFrame("Frame", nil, cap)
			iconHolder:SetSize(26, 26)
			iconHolder:SetPoint("LEFT", cap, "LEFT", 8, 0)
			iconHolder:SetTemplate("Default")
			p.icon = iconHolder:CreateTexture(nil, "ARTWORK")
			p.icon:SetPoint("TOPLEFT", 1, -1)
			p.icon:SetPoint("BOTTOMRIGHT", -1, 1)
			p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			p.name = cap:CreateFontString(nil, "OVERLAY")
			p.name:FontTemplate(nil, 14, "OUTLINE")
			p.name:SetTextColor(1, 0.82, 0)
			p.name:SetPoint("LEFT", iconHolder, "RIGHT", 8, 0)
			p.name:SetWidth(205)
			p.name:SetJustifyH("LEFT")

			p.points = cap:CreateFontString(nil, "OVERLAY")
			p.points:FontTemplate(nil, 15, "OUTLINE")
			p.points:SetTextColor(1, 1, 1)
			p.points:SetPoint("RIGHT", cap, "RIGHT", -12, 0)
			p.points:SetJustifyH("RIGHT")

			return p
		end

		local function readTrees(group, preview)
			local trees, maxDepth = {}, 0
			for t = 1, 3 do
				local name, icon, spent, bg, previewSpent = GetTalentTabInfo(t, false, false, group)
				local count = GetNumTalents(t, false, false)
				if not name or not bg or not count or count < 1 or not native("Tab"..t) or not native("Tab"..t):IsShown() then
					return nil
				end
				local data = {
					name = name,
					icon = icon,
					spent = (spent or 0) + (preview and (previewSpent or 0) or 0),
					bg = bg,
					grid = {},
				}
				for i = 1, count do
					local n, tex, row, col, rank, cap, _, met, staged, canStage = GetTalentInfo(t, i, false, false, group)
					if not n or not tex or not cap or not row or row < 1 or row > 11 or not col or col < 1 or col > 4
						or data.grid[row * 10 + col] or not native("Talent"..i) then
						return nil
					end
					if preview then
						rank = staged or rank
						met = canStage
					end
					local entry = { id = i, name = n, icon = tex, rank = rank or 0, cap = cap, tier = row, col = col, met = met }
					data.grid[row * 10 + col] = entry
					data[i] = entry
					if row > maxDepth then maxDepth = row end
				end
				trees[t] = data
			end
			return trees, maxDepth
		end

		local function drawColumn(colFrame, data, group, depth, available, active)
			if colFrame.bg ~= data.bg then
				local base = "Interface\\TalentFrame\\"..data.bg.."-"
				for key, art in pairs(colFrame.art) do
					art:SetTexture(base..key)
				end
				colFrame.bg = data.bg
			end

			colFrame.icon:SetTexture(data.icon)
			colFrame.name:SetText(data.name or "")
			colFrame.points:SetText(data.spent or 0)
			colFrame.shade:SetVertexColor(0.02, 0.02, 0.02, active and 0.24 or 0.54)

			if selectedTab() == colFrame.tree then
				colFrame.focus:Show()
			else
				colFrame.focus:Hide()
			end

			local step = math.min(66, 398 / math.max(1, depth - 1))
			local dim = math.min(40, math.floor(step - 6))
			local startY = 265 - (depth - 1) * step / 2

			for i = 1, #data do
				local e = data[i]
				e.x = 49 + (e.col - 1) * 68
				e.y = startY + (e.tier - 1) * step
			end

			colFrame.usedLines = 0
			for i = 1, #data do
				local e = data[i]
				local b = getOrCreateNode(colFrame, i)
				b.entry = e
				b.group = group
				b:ClearAllPoints()
				b:SetPoint("CENTER", colFrame, "TOPLEFT", e.x, -e.y)
				b:SetSize(dim, dim)
				b.pic:SetTexture(e.icon)

				local open = e.met and ((e.tier - 1) * (PLAYER_TALENTS_PER_TIER or 5) <= data.spent)
				local spent = e.rank > 0
				local live = spent or (open and active and available > 0)

				local r, g, bl
				if not live then
					r, g, bl = 0.42, 0.42, 0.42
				elseif e.rank >= e.cap then
					r, g, bl = 1.0, 0.82, 0.0
				else
					r, g, bl = 0.25, 0.90, 0.35
				end

				b.pic:SetDesaturated(not live)
				b.pic:SetVertexColor(live and 1 or 0.62, live and 1 or 0.62, live and 1 or 0.62)
				b.rim:SetVertexColor(r, g, bl, 1)
				b.rank:SetText(e.rank.."/"..e.cap)
				b.rank:SetTextColor(r, g, bl)
				if live then b.badge:Show() else b.badge:Hide() end

				connectPrereqs(colFrame, e, data.grid, GetTalentPrereqs(colFrame.tree, i, false, false, group))
				b:Show()
				if GameTooltip:IsOwned(b) then tipNode(b) end
			end

			for i = #data + 1, #colFrame.nodes do
				colFrame.nodes[i]:Hide()
			end
			for i = colFrame.usedLines + 1, #colFrame.lines do
				colFrame.lines[i]:Hide()
			end
		end

		local function buildWideBook()
			book = CreateFrame("Frame", "ElvUI_WideTalentFrame", PlayerTalentFrame)
			book:SetSize(W, HGT)
			book:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
			book:SetFrameStrata("DIALOG")
			book:SetFrameLevel(PlayerTalentFrame:GetFrameLevel() + 32)
			book:EnableMouse(true)
			book:SetClampedToScreen(true)
			book:SetTemplate("Transparent")
			book:SetBackdropColor(0.06, 0.06, 0.06, 0.97)
			book:Hide()

			local headerBg = book:CreateTexture(nil, "BORDER")
			headerBg:SetPoint("TOPLEFT", 1, -1)
			headerBg:SetPoint("TOPRIGHT", -1, -1)
			headerBg:SetHeight(25)
			headerBg:SetTexture(blankTex)
			headerBg:SetVertexColor(0.10, 0.10, 0.10, 0.95)

			local headerLine = book:CreateTexture(nil, "ARTWORK")
			headerLine:SetPoint("TOPLEFT", 1, -26)
			headerLine:SetPoint("TOPRIGHT", -1, -26)
			headerLine:SetHeight(1)
			headerLine:SetTexture(blankTex)
			headerLine:SetVertexColor(0.28, 0.28, 0.28, 0.9)

			local title = book:CreateFontString(nil, "OVERLAY")
			title:FontTemplate(nil, 14, "OUTLINE")
			title:SetTextColor(1, 0.82, 0)
			title:SetPoint("TOP", book, "TOP", 0, -6)
			title:SetText(TALENTS or tr("Таланты", "Talents"))

			local close = CreateFrame("Button", nil, book, "UIPanelCloseButton")
			S:HandleCloseButton(close, book)
			close:SetScript("OnClick", function() HideUIPanel(PlayerTalentFrame) end)

			book.points = book:CreateFontString(nil, "OVERLAY")
			book.points:FontTemplate(nil, 14, "OUTLINE")
			book.points:SetTextColor(1, 0.82, 0)
			book.points:SetPoint("LEFT", book, "TOPLEFT", 16, -47)

			book.status = book:CreateFontString(nil, "OVERLAY")
			book.status:FontTemplate(nil, 13, "OUTLINE")
			book.status:SetTextColor(0.80, 0.80, 0.80)
			book.status:SetPoint("RIGHT", book, "TOPRIGHT", -16, -47)

			book.activate = makeElvButton(book, 170, 24, "", "ActivateButton")
			book.activate:SetPoint("TOPRIGHT", book, "TOPRIGHT", -14, -35)

			book.specs = {}
			for i = 1, 9 do
				local b = CreateFrame("Button", nil, book)
				b:SetSize(30, 30)
				b.sourceName = "PlayerSpecTab"..i
				b:SetTemplate("Default")
				b.pic = b:CreateTexture(nil, "ARTWORK")
				b.pic:SetPoint("TOPLEFT", 1, -1)
				b.pic:SetPoint("BOTTOMRIGHT", -1, 1)
				b.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				local hl = b:CreateTexture(nil, "HIGHLIGHT")
				hl:SetPoint("TOPLEFT", 1, -1)
				hl:SetPoint("BOTTOMRIGHT", -1, 1)
				hl:SetTexture(1, 1, 1, 0.25)
				b:SetScript("OnClick", relayClick)
				b:SetScript("OnEnter", function(self)
					local src = getSource(self)
					if not src then return end
					local caption = (src.specIndex == "petspec1") and (PET or tr("Питомец", "Pet"))
						or (tr("Набор талантов ", "Talent set ")..((src.specIndex or ""):match("%d+") or ""))
					GameTooltip:SetOwner(self, "ANCHOR_TOP")
					GameTooltip:AddLine(caption, 1, 0.82, 0)
					GameTooltip:Show()
				end)
				b:SetScript("OnLeave", hideTooltip)
				book.specs[i] = b
			end

			book.columns = { createColumn(1), createColumn(2), createColumn(3) }

			book.glyph = makeElvButton(book, 118, 24, GLYPHS or tr("Символы", "Glyphs"), "Tab4")
			book.glyph:SetPoint("BOTTOMLEFT", book, "BOTTOMLEFT", 12, 10)

			book.single = makeElvButton(book, 128, 24, tr("Одна ветка", "Single tree"))
			book.single:SetPoint("LEFT", book.glyph, "RIGHT", 8, 0)
			book.single:SetScript("OnClick", function()
				useSingleTree = true
				showSingleTree()
			end)

			book.expand = makeElvButton(PlayerTalentFrame, 96, 22, tr("Все ветки", "All trees"))
			book.expand:SetPoint("TOPRIGHT", PlayerTalentFrame.backdrop, "TOPRIGHT", -30, -6)
			book.expand:SetFrameLevel(PlayerTalentFrame:GetFrameLevel() + 10)
			book.expand:SetScript("OnClick", function()
				useSingleTree = false
				if paint then paint() end
			end)
			book.expand:Hide()

			book.shade = CreateFrame("Frame", nil, book)
			book.shade:SetPoint("TOPLEFT", book, "TOPLEFT", 12, -68)
			book.shade:SetSize(W - 24, CH)
			book.shade:SetFrameLevel(book:GetFrameLevel() + 20)
			book.shade:SetTemplate("Default")
			book.shade:SetBackdropColor(0.04, 0.04, 0.04, 0.96)
			book.shade:EnableMouse(true)
			book.shade:Hide()

			book.back = makeElvButton(book, 160, 24, tr("К талантам", "Back to talents"))
			book.back:SetPoint("BOTTOM", book, "BOTTOM", 0, 10)
			book.back:SetScript("OnClick", function()
				local tab = native("Tab"..(book.lastTree or 1))
				if isBtnEnabled(tab) then
					tab:Click()
					if paint then paint() end
				end
			end)
			book.back:Hide()

			book.reset = makeElvButton(book, 118, 24, "", "ResetButton")
			book.reset:SetPoint("BOTTOMRIGHT", book, "BOTTOMRIGHT", -12, 10)

			book.learn = makeElvButton(book, 126, 24, "", "LearnButton")
			book.learn:SetPoint("RIGHT", book.reset, "LEFT", -8, 0)

			book.note = book:CreateFontString(nil, "OVERLAY")
			book.note:FontTemplate(nil, 11)
			book.note:SetTextColor(0.70, 0.70, 0.70)
			book.note:SetJustifyH("RIGHT")
		end

		local function syncSpecTabs()
			local count = 0
			for i = 1, #book.specs do
				local src = getSource(book.specs[i])
				if src and src:IsShown() then count = count + 1 end
			end
			local x = (W - (count * 36 - 6)) / 2
			for i = 1, #book.specs do
				local b = book.specs[i]
				local src = getSource(b)
				if src and src:IsShown() then
					local pic = src:GetNormalTexture()
					if src.usingPortraitTexture then
						SetPortraitTexture(b.pic, src.specIndex == "petspec1" and "pet" or "player")
					else
						b.pic:SetTexture(pic and pic:GetTexture())
					end
					if src:GetChecked() then
						b:SetBackdropBorderColor(1, 0.82, 0)
					else
						b:SetBackdropBorderColor(unpack(E.media.bordercolor))
					end
					b:ClearAllPoints()
					b:SetPoint("TOPLEFT", book, "TOPLEFT", x, -32)
					x = x + 36
					b:Show()
				else
					b:Hide()
				end
			end
		end

		local function showGlyphsInBook()
			if not (GlyphFrame and GlyphFrame:IsShown()) then return false end
			local target = _G.GlyphFrameElvUIHolder or GlyphFrame
			if not book.glyphHome then
				local home = {
					target = target,
					strata = target:GetFrameStrata(),
					level  = target:GetFrameLevel(),
					scale  = target:GetScale(),
				}
				for i = 1, target:GetNumPoints() do
					home[i] = { target:GetPoint(i) }
				end
				book.glyphHome = home
			end

			local targetH = math.max(1, target:GetHeight() or 332)
			local parentScale = (target:GetParent() and target:GetParent():GetEffectiveScale()) or 1
			local factor = math.min(1.25, 460 / targetH) * book:GetEffectiveScale() / parentScale
			target:SetScale(factor)
			target:SetFrameStrata("DIALOG")
			target:SetFrameLevel(book.shade:GetFrameLevel() + 4)
			target:ClearAllPoints()
			target:SetPoint("CENTER", book.shade, "CENTER", 0, 0)

			for i = 1, 6 do
				local gBtn = _G["GlyphFrameGlyph"..i]
				if gBtn then
					gBtn:SetFrameLevel(target:GetFrameLevel() + 5)
				end
			end

			for i = 1, #book.columns do book.columns[i]:Hide() end
			book.shade:Show()
			book.glyph:Hide()
			book.single:Hide()
			book.expand:Hide()
			book.learn:Hide()
			book.reset:Hide()
			book.note:Hide()
			book.back:Show()
			book.points:SetText(GLYPHS or tr("Символы", "Glyphs"))
			book.status:SetText("")
			syncControl(book.activate)
			syncSpecTabs()
			setNativeBackdropHidden(true)
			book:Show()
			return true
		end

		local function updateWideBook()
			if not PlayerTalentFrame or not PlayerTalentFrame:IsVisible() then
				restoreGlyphs()
				if book then book:Hide(); book.expand:Hide() end
				setNativeBackdropHidden(false)
				return
			end

			local tab = selectedTab()
			if tab ~= 4 or PlayerTalentFrame.pet or PlayerTalentFrame.inspect then
				restoreGlyphs()
			end

			if PlayerTalentFrame.pet or PlayerTalentFrame.inspect or not tab or tab < 1 or tab > 4 or GetNumTalentTabs(false, false) ~= 3 then
				if book then book:Hide(); book.expand:Hide() end
				setNativeBackdropHidden(false)
				return
			end

			if not book then buildWideBook() end

			if tab == 4 then
				if not useSingleTree then
					if not InCombatLockdown() then
						PlayerTalentFrame:ClearAllPoints()
						PlayerTalentFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
					end
					local rel = UIParent:GetEffectiveScale() / PlayerTalentFrame:GetEffectiveScale()
					local scale = math.min(1, (UIParent:GetWidth() - 24) * rel / W, (UIParent:GetHeight() - 24) * rel / HGT)
					book:SetScale(scale)
					if not showGlyphsInBook() then showSingleTree() end
				else
					showSingleTree()
				end
				return
			end

			book.lastTree = tab
			if useSingleTree then
				showSingleTree()
				return
			end

			if not InCombatLockdown() then
				PlayerTalentFrame:ClearAllPoints()
				PlayerTalentFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
			end

			local rel = UIParent:GetEffectiveScale() / PlayerTalentFrame:GetEffectiveScale()
			local scale = math.min(1, (UIParent:GetWidth() - 24) * rel / W, (UIParent:GetHeight() - 24) * rel / HGT)
			book:SetScale(scale)

			local group = PlayerTalentFrame.talentGroup
			local preview = GetCVarBool("previewTalents")
			local trees, depth = readTrees(group, preview)
			if not trees then
				showSingleTree()
				return
			end

			local staged = (GetGroupPreviewTalentPointsSpent and GetGroupPreviewTalentPointsSpent(false, group)) or 0
			local available = (GetUnspentTalentPoints(false, false, group) or 0) - staged
			local active = GetActiveTalentGroup(false, false) == group

			local ptsFS = native("TalentPointsText")
			local ptsText = ptsFS and ptsFS:GetText()
			if ptsText and ptsText ~= "" then
				book.points:SetText(ptsText)
			else
				book.points:SetText((TALENT_POINTS or tr("Очки талантов", "Talent Points"))..": "..tostring(available))
			end

			local stFrame = native("StatusFrame")
			local stFS = native("StatusText")
			if stFrame and stFrame:IsShown() and stFS and stFS:GetText() then
				book.status:SetText(stFS:GetText())
			else
				book.status:SetText("")
			end

			syncControl(book.activate)
			syncControl(book.glyph)

			local pBar = native("PreviewBar")
			if pBar and pBar:IsShown() then
				syncControl(book.learn)
				syncControl(book.reset)
				book.note:ClearAllPoints()
				book.note:SetPoint("RIGHT", book.learn, "LEFT", -12, 0)
				book.note:SetText(tr("Предпросмотр  ·  ПКМ убирает очко", "Preview  ·  Right-click removes a point"))
			else
				book.learn:Hide()
				book.reset:Hide()
				book.note:ClearAllPoints()
				book.note:SetPoint("BOTTOMRIGHT", book, "BOTTOMRIGHT", -16, 16)
				book.note:SetText(tr("Shift + ЛКМ по таланту  ·  Ссылка в чат", "Shift-click a talent  ·  Link in chat"))
			end

			syncSpecTabs()
			for i = 1, 3 do
				drawColumn(book.columns[i], trees[i], group, depth, available, active)
			end

			setNativeBackdropHidden(true)
			book.expand:Hide()
			book:Show()
		end

		paint = function()
			local ok = pcall(updateWideBook)
			if not ok then
				showSingleTree()
			end
		end

		local deferFrame = CreateFrame("Frame")
		local function schedulePaint()
			if PlayerTalentFrame and PlayerTalentFrame:IsShown() then
				deferFrame:SetScript("OnUpdate", function(self)
					self:SetScript("OnUpdate", nil)
					paint()
				end)
			end
		end

		PlayerTalentFrame:HookScript("OnShow", schedulePaint)
		PlayerTalentFrame:HookScript("OnHide", function()
			restoreGlyphs()
			setNativeBackdropHidden(false)
			if book then
				book:Hide()
				book.expand:Hide()
			end
		end)

		if type(_G.PlayerTalentFrame_Refresh) == "function" then
			hooksecurefunc("PlayerTalentFrame_Refresh", schedulePaint)
		end
		if type(_G.PlayerTalentFrame_Update) == "function" then
			hooksecurefunc("PlayerTalentFrame_Update", schedulePaint)
		end
		hooksecurefunc(PlayerTalentFrame, "SetPoint", function(_, anchor)
			if anchor == "TOPLEFT" and not useSingleTree then
				schedulePaint()
			end
		end)

		local ev = CreateFrame("Frame")
		ev:RegisterEvent("PLAYER_TALENT_UPDATE")
		ev:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
		ev:RegisterEvent("GLYPH_ADDED")
		ev:RegisterEvent("GLYPH_REMOVED")
		ev:RegisterEvent("GLYPH_UPDATED")
		ev:RegisterEvent("UI_SCALE_CHANGED")
		ev:RegisterEvent("DISPLAY_SIZE_CHANGED")
		ev:SetScript("OnEvent", schedulePaint)

		if PlayerTalentFrame:IsShown() then
			schedulePaint()
		end
	end
end)