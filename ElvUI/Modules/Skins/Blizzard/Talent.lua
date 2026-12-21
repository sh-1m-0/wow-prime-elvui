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

	-- Широкое тройное окно талантов (3 ветки рядом, компактный современный стиль в дизайне ElvUI)
	do
		local W, HGT, COL, CH, COL_GAP = 640, 566, 200, 468, 8
		local ru = GetLocale() == "ruRU"
		local function tr(a, b) return ru and a or b end
		local blankTex = (E and E.media and E.media.blankTex) or "Interface\\Buttons\\WHITE8x8"
		local roleTex = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES"
		local ROLE_COORDS = {
			TANK   = { 0, 19/64, 22/64, 41/64 },
			HEALER = { 20/64, 39/64, 1/64, 20/64 },
			DAMAGER = { 20/64, 39/64, 22/64, 41/64 },
		}
		-- Роли веток талантов для всех 10 классов WotLK 3.3.5a
		local CLASS_TREE_ROLES = {
			DEATHKNIGHT = { {"DAMAGER","TANK"}, {"DAMAGER","TANK"}, {"DAMAGER"} },
			DRUID       = { {"DAMAGER"}, {"DAMAGER","TANK"}, {"HEALER"} },
			HUNTER      = { {"DAMAGER"}, {"DAMAGER"}, {"DAMAGER"} },
			MAGE        = { {"DAMAGER"}, {"DAMAGER"}, {"DAMAGER"} },
			PALADIN     = { {"HEALER"}, {"TANK"}, {"DAMAGER"} },
			PRIEST      = { {"HEALER"}, {"HEALER"}, {"DAMAGER"} },
			ROGUE       = { {"DAMAGER"}, {"DAMAGER"}, {"DAMAGER"} },
			SHAMAN      = { {"DAMAGER"}, {"DAMAGER"}, {"HEALER"} },
			WARLOCK     = { {"DAMAGER"}, {"DAMAGER"}, {"DAMAGER"} },
			WARRIOR     = { {"DAMAGER"}, {"DAMAGER"}, {"TANK"} },
		}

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

		local function setNativeHidden(hidden)
			if not PlayerTalentFrame then return end
			if PlayerTalentFrame.backdrop then
				PlayerTalentFrame.backdrop:SetAlpha(hidden and 0 or 1)
			end
			if _G.UIPanelWindows and _G.UIPanelWindows.PlayerTalentFrame then
				_G.UIPanelWindows.PlayerTalentFrame.width = hidden and (W + 44) or 384
				_G.UIPanelWindows.PlayerTalentFrame.pushable = hidden and 0 or 6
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
		end

		local function showSingleTree()
			restoreGlyphs()
			if book then book:Hide() end
			setNativeHidden(false)
		end

		local function syncControl(btn, alwaysShow)
			local src = getSource(btn)
			if not src or (not alwaysShow and not src:IsShown()) then
				btn:Hide()
				return
			end
			local txt = src:GetText()
			if txt and txt ~= "" then
				btn:SetText(txt)
				local fs = btn:GetFontString()
				if fs and btn == book.activate then
					btn:SetWidth(math.max(196, math.floor((fs:GetStringWidth() or 170) + 24 + 0.5)))
				end
			end
			if isBtnEnabled(src) then
				btn:Enable()
				btn:SetAlpha(1)
			else
				btn:Disable()
				btn:SetAlpha(0.45)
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
				fs:FontTemplate(nil, 12, "OUTLINE")
			end
			if sourceSuffix then
				b.sourceName = "PlayerTalentFrame"..sourceSuffix
				b:SetScript("OnClick", relayClick)
			end
			return b
		end

		local function makeBottomTab(parent, width, text)
			local b = CreateFrame("Button", nil, parent)
			b:SetSize(width, 26)
			b:SetTemplate("Default", true)
			b.text = b:CreateFontString(nil, "OVERLAY")
			b.text:FontTemplate(nil, 12, "OUTLINE")
			b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
			b.text:SetText(text)
			b:SetScript("OnEnter", function(self)
				self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
			end)
			b:SetScript("OnLeave", function(self)
				if self._active then
					self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				else
					self:SetBackdropBorderColor(unpack(E.media.bordercolor))
				end
			end)
			return b
		end

		local function setBottomTabActive(tabBtn, active)
			if not tabBtn then return end
			tabBtn._active = active
			if active then
				tabBtn:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				tabBtn.text:SetTextColor(1, 1, 1)
			else
				tabBtn:SetBackdropBorderColor(unpack(E.media.bordercolor))
				tabBtn.text:SetTextColor(1, 0.82, 0)
			end
		end

		local function buildTalentExportString(group)
			local parts = {}
			local summary = {}
			local preview = GetCVarBool("previewTalents")
			for t = 1, 3 do
				local name, _, spent, _, previewSpent = GetTalentTabInfo(t, false, false, group)
				local total = (spent or 0) + (preview and (previewSpent or 0) or 0)
				summary[t] = tostring(total)
				local digits = {}
				local count = GetNumTalents(t, false, false) or 0
				for i = 1, count do
					local _, _, _, _, rank, _, _, _, staged = GetTalentInfo(t, i, false, false, group)
					local r = (preview and staged) or rank or 0
					digits[i] = tostring(r)
				end
				parts[t] = table.concat(digits):gsub("0+$", "")
			end
			local _, classFile = UnitClass("player")
			return string.format("%s (%s) — %s-%s-%s",
				UnitClass("player") or (classFile or ""),
				table.concat(summary, "/"),
				parts[1] or "", parts[2] or "", parts[3] or "")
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
			b:SetFrameLevel(colFrame:GetFrameLevel() + 4)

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
			b.badge:SetSize(14, 13)
			b.badge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
			b.badge:SetFrameLevel(b:GetFrameLevel() + 3)

			local badgeBg = b.badge:CreateTexture(nil, "BACKGROUND")
			badgeBg:SetAllPoints(b.badge)
			badgeBg:SetTexture(blankTex)
			badgeBg:SetVertexColor(0.02, 0.02, 0.02, 0.88)

			b.rank = b.badge:CreateFontString(nil, "OVERLAY")
			b.rank:FontTemplate(nil, 11, "OUTLINE")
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
			local idx = colFrame.usedLines
			local bg = colFrame.lineBgs[idx]
			if not bg then
				bg = colFrame:CreateTexture(nil, "ARTWORK")
				bg:SetTexture(blankTex)
				bg:SetVertexColor(0, 0, 0, 0.9)
				colFrame.lineBgs[idx] = bg
			end
			local t = colFrame.lines[idx]
			if not t then
				t = colFrame:CreateTexture(nil, "OVERLAY")
				t:SetTexture(blankTex)
				colFrame.lines[idx] = t
			end
			if active then
				t:SetVertexColor(0.95, 0.78, 0.16, 0.95)
			else
				t:SetVertexColor(0.52, 0.52, 0.52, 0.85)
			end
			local minX, minY = math.min(x1, x2), math.min(y1, y2)
			local dx, dy = math.abs(x2 - x1), math.abs(y2 - y1)
			bg:ClearAllPoints()
			bg:SetPoint("TOPLEFT", colFrame, "TOPLEFT", minX - 3, -(minY - 3))
			bg:SetSize(dx + 6, dy + 6)
			bg:Show()
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", colFrame, "TOPLEFT", minX - 2, -(minY - 2))
			t:SetSize(dx + 4, dy + 4)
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
			p:SetPoint("TOPLEFT", book, "TOPLEFT", 12 + (COL + COL_GAP) * (treeIndex - 1), -58)
			p:SetSize(COL, CH)
			p:SetTemplate("Default")
			p:SetBackdropColor(0.04, 0.04, 0.04, 0.96)
			p.nodes, p.lines, p.lineBgs, p.art, p.tree = {}, {}, {}, {}, treeIndex

			local artW = COL - 2
			local artH = CH - 35
			local leftW = math.floor(artW * 0.84)
			local rightW = artW - leftW
			local topH = math.floor(artH * 0.77)
			local botH = artH - topH

			local function addArtPiece(key, x, y, w, h, u, v)
				local art = p:CreateTexture(nil, "BORDER")
				art:SetPoint("TOPLEFT", p, "TOPLEFT", x, -y)
				art:SetSize(w, h)
				art:SetTexCoord(0, u, 0, v)
				art:SetVertexColor(0.92, 0.92, 0.92)
				p.art[key] = art
			end
			addArtPiece("TopLeft",     1,          34,       leftW,  topH, 1,      1)
			addArtPiece("TopRight",    1 + leftW,  34,       rightW, topH, 0.6875, 1)
			addArtPiece("BottomLeft",  1,          34 + topH, leftW, botH, 1,      0.5859375)
			addArtPiece("BottomRight", 1 + leftW,  34 + topH, rightW, botH, 0.6875, 0.5859375)

			p.shade = p:CreateTexture(nil, "ARTWORK")
			p.shade:SetPoint("TOPLEFT", 1, -34)
			p.shade:SetPoint("BOTTOMRIGHT", -1, 1)
			p.shade:SetTexture(blankTex)
			p.shade:SetVertexColor(0.01, 0.01, 0.01, 0.12)

			local cap = CreateFrame("Frame", nil, p)
			cap:SetPoint("TOPLEFT", 1, -1)
			cap:SetSize(COL - 2, 33)
			cap:SetFrameLevel(p:GetFrameLevel() + 5)

			local capBg = cap:CreateTexture(nil, "BACKGROUND")
			capBg:SetAllPoints(cap)
			capBg:SetTexture(blankTex)
			capBg:SetVertexColor(0.06, 0.06, 0.06, 0.96)

			p.focus = cap:CreateTexture(nil, "BORDER")
			p.focus:SetAllPoints(cap)
			p.focus:SetTexture(blankTex)
			p.focus:SetVertexColor(1, 0.82, 0.2, 0.12)

			local capLine = cap:CreateTexture(nil, "ARTWORK")
			capLine:SetPoint("BOTTOMLEFT", cap, "BOTTOMLEFT", 0, 0)
			capLine:SetPoint("BOTTOMRIGHT", cap, "BOTTOMRIGHT", 0, 0)
			capLine:SetHeight(1)
			capLine:SetTexture(blankTex)
			capLine:SetVertexColor(0.24, 0.24, 0.24, 0.95)

			local iconHolder = CreateFrame("Frame", nil, cap)
			iconHolder:SetSize(26, 26)
			iconHolder:SetPoint("LEFT", cap, "LEFT", 4, 0)
			iconHolder:SetTemplate("Default")
			p.icon = iconHolder:CreateTexture(nil, "ARTWORK")
			p.icon:SetPoint("TOPLEFT", 1, -1)
			p.icon:SetPoint("BOTTOMRIGHT", -1, 1)
			p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			p.roleIcons = {}
			for rIdx = 1, 2 do
				local rt = cap:CreateTexture(nil, "OVERLAY")
				rt:SetSize(13, 13)
				rt:SetTexture(roleTex)
				rt:SetPoint("RIGHT", cap, "RIGHT", -4 - (rIdx - 1) * 14, 0)
				rt:Hide()
				p.roleIcons[rIdx] = rt
			end

			p.points = cap:CreateFontString(nil, "OVERLAY")
			p.points:FontTemplate(nil, 13, "OUTLINE")
			p.points:SetTextColor(1, 1, 1)
			p.points:SetPoint("RIGHT", cap, "RIGHT", -34, 0)
			p.points:SetJustifyH("RIGHT")

			p.name = cap:CreateFontString(nil, "OVERLAY")
			p.name:FontTemplate(nil, 12, "OUTLINE")
			p.name:SetTextColor(1, 0.82, 0)
			p.name:SetPoint("LEFT", iconHolder, "RIGHT", 5, 0)
			p.name:SetPoint("RIGHT", p.points, "LEFT", -3, 0)
			p.name:SetJustifyH("LEFT")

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

		local function drawColumn(colFrame, data, group, depth, available, active, isPrimary)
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
			colFrame.shade:SetVertexColor(0.01, 0.01, 0.01, active and 0.12 or 0.48)

			-- Роли ветки
			local _, classFile = UnitClass("player")
			local roles = classFile and CLASS_TREE_ROLES[classFile] and CLASS_TREE_ROLES[classFile][colFrame.tree]
			local roleCount = roles and #roles or 0
			for rIdx = 1, 2 do
				local rt = colFrame.roleIcons[rIdx]
				local roleKey = roles and roles[roleCount - rIdx + 1]
				if roleKey and ROLE_COORDS[roleKey] then
					rt:SetTexCoord(unpack(ROLE_COORDS[roleKey]))
					rt:Show()
				else
					rt:Hide()
				end
			end
			colFrame.points:ClearAllPoints()
			colFrame.points:SetPoint("RIGHT", colFrame.points:GetParent(), "RIGHT", -(6 + roleCount * 15), 0)

			if isPrimary then
				colFrame.focus:Show()
			else
				colFrame.focus:Hide()
			end

			local step = math.min(46, 390 / math.max(1, depth - 1))
			local dim = math.min(32, math.floor(step - 6))
			local startY = 252 - (depth - 1) * step / 2

			for i = 1, #data do
				local e = data[i]
				e.x = 29 + (e.col - 1) * 47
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
					r, g, bl = 0.28, 0.28, 0.28
				elseif e.rank >= e.cap then
					r, g, bl = 1.0, 0.82, 0.0
				else
					r, g, bl = 0.20, 0.95, 0.25
				end

				b.pic:SetDesaturated(not live)
				b.pic:SetVertexColor(live and 1 or 0.65, live and 1 or 0.65, live and 1 or 0.65)
				b.rim:SetVertexColor(r, g, bl, 1)

				if spent then
					b.rank:SetText(tostring(e.rank))
					b.rank:SetTextColor(r, g, bl)
					b.badge:Show()
				else
					b.badge:Hide()
				end

				connectPrereqs(colFrame, e, data.grid, GetTalentPrereqs(colFrame.tree, i, false, false, group))
				b:Show()
				if GameTooltip:IsOwned(b) then tipNode(b) end
			end

			for i = #data + 1, #colFrame.nodes do
				colFrame.nodes[i]:Hide()
			end
			for i = colFrame.usedLines + 1, #colFrame.lines do
				colFrame.lines[i]:Hide()
				if colFrame.lineBgs[i] then colFrame.lineBgs[i]:Hide() end
			end
		end

		local function buildWideBook()
			book = CreateFrame("Frame", "ElvUI_WideTalentFrame", PlayerTalentFrame)
			book:SetSize(W, HGT)
			book:SetPoint("TOPLEFT", PlayerTalentFrame, "TOPLEFT", 11, -12)
			book:SetFrameStrata(PlayerTalentFrame:GetFrameStrata() or "MEDIUM")
			book:SetFrameLevel(PlayerTalentFrame:GetFrameLevel() + 25)
			book:EnableMouse(true)
			book:SetClampedToScreen(true)
			book:SetTemplate("Transparent")
			book:SetBackdropColor(0.05, 0.05, 0.05, 0.96)
			book:Hide()

			-- Поддержка Alt + ЛКМ / ПКМ перемещения (двигаем родительский PlayerTalentFrame)
			book:HookScript("OnMouseDown", function(_, btn)
				if E.db and E.db.general and E.db.general.moveBlizzFrames and IsAltKeyDown() and not InCombatLockdown() then
					if btn == "LeftButton" then
						PlayerTalentFrame:SetMovable(true)
						PlayerTalentFrame:SetClampedToScreen(true)
						PlayerTalentFrame:StartMoving()
					elseif btn == "RightButton" then
						PlayerTalentFrame:StopMovingOrSizing()
						if _G.UpdateUIPanelPositions then
							_G.UpdateUIPanelPositions(PlayerTalentFrame)
						end
					end
				end
			end)
			book:HookScript("OnMouseUp", function()
				if not InCombatLockdown() and PlayerTalentFrame then
					PlayerTalentFrame:StopMovingOrSizing()
				end
			end)

			book.title = book:CreateFontString(nil, "OVERLAY")
			book.title:FontTemplate(nil, 13, "OUTLINE")
			book.title:SetTextColor(1, 0.82, 0)
			book.title:SetPoint("TOP", book, "TOP", 0, -8)
			book.title:SetText(TALENTS or tr("Таланты", "Talents"))

			local close = CreateFrame("Button", nil, book, "UIPanelCloseButton")
			S:HandleCloseButton(close, book)
			close:SetScript("OnClick", function() HideUIPanel(PlayerTalentFrame) end)

			-- Кнопка копирования/импорта билда рядом с крестиком
			book.copyBtn = CreateFrame("Button", nil, book)
			book.copyBtn:SetSize(20, 20)
			book.copyBtn:SetPoint("RIGHT", close, "LEFT", -6, 0)
			book.copyBtn.tex = book.copyBtn:CreateTexture(nil, "ARTWORK")
			book.copyBtn.tex:SetAllPoints()
			book.copyBtn.tex:SetTexture([[Interface\AddOns\ElvUI\Media\Textures\copy]])
			book.copyBtn.tex:SetVertexColor(0.85, 0.85, 0.85)
			book.copyBtn:SetScript("OnEnter", function(self)
				self.tex:SetVertexColor(1, 0.82, 0)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(tr("Экспорт / Импорт билда", "Export / Import Build"), 1, 0.82, 0)
				GameTooltip:AddLine(tr("Скопировать свой билд (Ctrl+C) или вставить чужой в предпросмотр.", "Copy your build (Ctrl+C) or paste one into preview."), 1, 1, 1)
				GameTooltip:Show()
			end)
			book.copyBtn:SetScript("OnLeave", function(self)
				self.tex:SetVertexColor(0.85, 0.85, 0.85)
				hideTooltip(self)
			end)
			book.copyBtn:SetScript("OnClick", function()
				local code = E:BuildTalentExportString(PlayerTalentFrame.talentGroup)
				E:OpenTalentBuildPopup(code)
			end)

			-- Кнопка отправки кликабельной ссылки на билд в чат
			book.linkBtn = CreateFrame("Button", nil, book)
			book.linkBtn:SetSize(20, 20)
			book.linkBtn:SetPoint("RIGHT", book.copyBtn, "LEFT", -8, 0)
			book.linkBtn.tex = book.linkBtn:CreateTexture(nil, "ARTWORK")
			book.linkBtn.tex:SetAllPoints()
			book.linkBtn.tex:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-Chat-Up")
			book.linkBtn.tex:SetVertexColor(0.95, 0.82, 0.25)
			book.linkBtn:SetScript("OnEnter", function(self)
				self.tex:SetVertexColor(1, 1, 1)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(tr("Отправить ссылку на билд в чат", "Link Talent Build in Chat"), 1, 0.82, 0)
				GameTooltip:AddLine(tr("Игроки с ElvUI увидят кликабельную ссылку и смогут загрузить билд в предпросмотр.", "ElvUI users see a clickable link to load your build into preview."), 1, 1, 1)
				GameTooltip:Show()
			end)
			book.linkBtn:SetScript("OnLeave", function(self)
				self.tex:SetVertexColor(0.95, 0.82, 0.25)
				hideTooltip(self)
			end)
			book.linkBtn:SetScript("OnClick", function()
				local chatLink = E:BuildTalentChatLink(PlayerTalentFrame.talentGroup)
				local eb = ChatEdit_ChooseBoxForSend and ChatEdit_ChooseBoxForSend()
				if eb then
					if not eb:IsShown() and ChatEdit_ActivateChat then
						ChatEdit_ActivateChat(eb)
					end
					eb:Insert(chatLink)
				end
			end)

			book.points = book:CreateFontString(nil, "OVERLAY")
			book.points:FontTemplate(nil, 12, "OUTLINE")
			book.points:SetTextColor(1, 0.82, 0)
			book.points:SetPoint("LEFT", book, "TOPLEFT", 14, -40)

			book.status = book:CreateFontString(nil, "OVERLAY")
			book.status:FontTemplate(nil, 11, "OUTLINE")
			book.status:SetTextColor(0.78, 0.78, 0.78)
			book.status:SetPoint("LEFT", book.points, "RIGHT", 10, 0)

			-- Кнопка активации неактивного спека (верх-право, авто-ширина под русский текст)
			book.activate = makeElvButton(book, 200, 22, "", "ActivateButton")
			book.activate:SetPoint("TOPRIGHT", book, "TOPRIGHT", -12, -29)

			-- Боковые вертикальные вкладки спеков СПРАВА снаружи окна (как на скрине)
			book.specs = {}
			for i = 1, 9 do
				local b = CreateFrame("Button", nil, book)
				b:SetSize(28, 28)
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
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:AddLine(caption, 1, 0.82, 0)
					GameTooltip:Show()
				end)
				b:SetScript("OnLeave", hideTooltip)
				book.specs[i] = b
			end

			book.columns = { createColumn(1), createColumn(2), createColumn(3) }

			-- Нижние кнопки внутри окна (ровно по центру: «Изучить» | «Сброс»)
			book.learn = makeElvButton(book, 100, 20, tr("Изучить", "Learn"))
			book.learn:SetPoint("BOTTOM", book, "BOTTOM", -54, 10)
			book.learn:SetScript("OnClick", function()
				local src = native("LearnButton")
				if isBtnEnabled(src) then
					src:Click("LeftButton")
				elseif LearnPreviewTalents then
					LearnPreviewTalents(false)
				end
				if paint then paint() end
			end)

			book.reset = makeElvButton(book, 100, 20, tr("Сброс", "Reset"))
			book.reset:SetPoint("BOTTOM", book, "BOTTOM", 54, 10)
			book.reset:SetScript("OnClick", function()
				local group = PlayerTalentFrame and PlayerTalentFrame.talentGroup or GetActiveTalentGroup(false, false)
				if ResetGroupPreviewTalentPoints then
					ResetGroupPreviewTalentPoints(false, group)
				else
					local src = native("ResetButton")
					if isBtnEnabled(src) then src:Click("LeftButton") end
				end
				if PlayerTalentFrame_Refresh then PlayerTalentFrame_Refresh() end
				if paint then paint() end
			end)

			-- Нижние внешние вкладки (Таланты / Символы — как на скрине)
			book.talentsTab = makeBottomTab(book, 88, TALENTS or tr("Таланты", "Talents"))
			book.talentsTab:SetPoint("TOPLEFT", book, "BOTTOMLEFT", 10, -2)
			book.talentsTab:SetScript("OnClick", function()
				local tab = native("Tab"..(book.lastTree or 1))
				if isBtnEnabled(tab) then
					tab:Click()
					if paint then paint() end
				end
			end)

			book.glyphTab = makeBottomTab(book, 88, GLYPHS or tr("Символы", "Glyphs"))
			book.glyphTab:SetPoint("LEFT", book.talentsTab, "RIGHT", 6, 0)
			book.glyphTab.sourceName = "PlayerTalentFrameTab4"
			book.glyphTab:SetScript("OnClick", relayClick)

			book.shade = CreateFrame("Frame", nil, book)
			book.shade:SetPoint("TOPLEFT", book, "TOPLEFT", 12, -58)
			book.shade:SetSize(W - 24, CH)
			book.shade:SetFrameLevel(book:GetFrameLevel() + 20)
			book.shade:SetTemplate("Default")
			book.shade:SetBackdropColor(0.04, 0.04, 0.04, 0.96)
			book.shade:EnableMouse(true)
			book.shade:Hide()
		end

		local function syncSpecTabs()
			local idx = 0
			for i = 1, #book.specs do
				local b = book.specs[i]
				local src = getSource(b)
				if src and src:IsShown() then
					idx = idx + 1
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
					b:SetPoint("TOPLEFT", book, "TOPRIGHT", 3, -32 - (idx - 1) * 36)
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
			local factor = math.min(1.3, 470 / targetH) * book:GetEffectiveScale() / parentScale
			target:SetScale(factor)
			target:SetFrameStrata(book:GetFrameStrata() or "MEDIUM")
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
			book.learn:Hide()
			book.reset:Hide()
			setBottomTabActive(book.talentsTab, false)
			setBottomTabActive(book.glyphTab, true)
			book.title:SetText(GLYPHS or tr("Символы", "Glyphs"))
			book.points:SetText("")
			book.status:SetText("")
			syncControl(book.activate)
			syncSpecTabs()
			setNativeHidden(true)
			book:Show()
			return true
		end

		local function updateWideBook()
			if not PlayerTalentFrame or not PlayerTalentFrame:IsVisible() then
				restoreGlyphs()
				if book then book:Hide() end
				setNativeHidden(false)
				return
			end

			local tab = selectedTab()
			if tab ~= 4 or PlayerTalentFrame.pet or PlayerTalentFrame.inspect then
				restoreGlyphs()
			end

			if PlayerTalentFrame.pet or PlayerTalentFrame.inspect or not tab or tab < 1 or tab > 4 or GetNumTalentTabs(false, false) ~= 3 then
				if book then book:Hide() end
				setNativeHidden(false)
				return
			end

			if not book then buildWideBook() end

			if tab == 4 then
				local rel = UIParent:GetEffectiveScale() / PlayerTalentFrame:GetEffectiveScale()
				local scale = math.min(1, (UIParent:GetWidth() - 60) * rel / W, (UIParent:GetHeight() - 60) * rel / HGT)
				book:SetScale(scale)
				if not showGlyphsInBook() then showSingleTree() end
				return
			end

			book.lastTree = tab

			local rel = UIParent:GetEffectiveScale() / PlayerTalentFrame:GetEffectiveScale()
			local scale = math.min(1, (UIParent:GetWidth() - 60) * rel / W, (UIParent:GetHeight() - 60) * rel / HGT)
			book:SetScale(scale)

			-- Всегда включаем предпросмотр талантов по умолчанию
			if not GetCVarBool("previewTalents") then
				SetCVar("previewTalents", "1")
			end

			local group = PlayerTalentFrame.talentGroup or 1
			local preview = true
			local trees, depth = readTrees(group, preview)
			if not trees then
				showSingleTree()
				return
			end

			local staged = (GetGroupPreviewTalentPointsSpent and GetGroupPreviewTalentPointsSpent(false, group)) or 0
			local available = (GetUnspentTalentPoints(false, false, group) or 0) - staged
			local active = GetActiveTalentGroup(false, false) == group

			book.title:SetText(tr("Набор талантов ", "Talent Set ")..tostring(group))

			if available > 0 then
				book.points:SetText((TALENT_POINTS or tr("Очки талантов", "Talent Points"))..": |cff33ff33"..tostring(available).."|r")
			else
				book.points:SetText("")
			end

			if not active then
				book.status:SetText(tr("Неактивный набор", "Inactive Spec"))
			else
				book.status:SetText("")
			end

			syncControl(book.activate)

			local hasPending = active and (staged > 0)
			local function setPendingBtn(btn, enabled)
				local fs = btn:GetFontString()
				if enabled then
					btn:Enable()
					btn:SetAlpha(1)
					if fs then fs:SetTextColor(1, 0.82, 0) end
				else
					btn:Disable()
					btn:SetAlpha(0.55)
					if fs then fs:SetTextColor(0.5, 0.5, 0.5) end
				end
				btn:Show()
			end
			setPendingBtn(book.learn, hasPending)
			setPendingBtn(book.reset, hasPending)

			setBottomTabActive(book.talentsTab, true)
			setBottomTabActive(book.glyphTab, false)
			local gSrc = getSource(book.glyphTab)
			if gSrc and gSrc:IsShown() then
				book.glyphTab:Show()
			else
				book.glyphTab:Hide()
			end

			-- Определяем основную ветку (с наибольшим числом очков)
			local primaryTree, maxSpent = 0, 0
			for i = 1, 3 do
				if (trees[i].spent or 0) > maxSpent then
					maxSpent = trees[i].spent or 0
					primaryTree = i
				end
			end

			syncSpecTabs()
			for i = 1, 3 do
				drawColumn(book.columns[i], trees[i], group, depth, available, active, i == primaryTree)
			end

			setNativeHidden(true)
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

		PlayerTalentFrame:HookScript("OnShow", function()
			if not InCombatLockdown() then
				local conflicts = { CharacterFrame, SpellBookFrame, LFDParentFrame, FriendsFrame, QuestLogFrame, InspectFrame, PVPParentFrame }
				for i = 1, #conflicts do
					local cf = conflicts[i]
					if cf and cf:IsShown() then
						HideUIPanel(cf)
					end
				end
			end
			schedulePaint()
		end)
		if not PlayerTalentFrame._elvCloseOnOtherPanel then
			PlayerTalentFrame._elvCloseOnOtherPanel = true
			hooksecurefunc("ShowUIPanel", function(frame)
				if not frame or frame == PlayerTalentFrame or frame == GameMenuFrame or InCombatLockdown() then return end
				if PlayerTalentFrame:IsShown() and book and book:IsShown() then
					local name = frame.GetName and frame:GetName()
					if name and _G.UIPanelWindows and _G.UIPanelWindows[name] and _G.UIPanelWindows[name].area ~= "center" then
						HideUIPanel(PlayerTalentFrame)
					end
				end
			end)
		end
		PlayerTalentFrame:HookScript("OnHide", function()
			restoreGlyphs()
			setNativeHidden(false)
			if book then
				book:Hide()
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