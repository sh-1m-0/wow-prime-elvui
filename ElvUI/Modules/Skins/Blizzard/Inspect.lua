local E, L, V, P, G = unpack(select(2, ...)) -- Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local unpack = unpack
--WoW API / Variables
local GetInventoryItemID = GetInventoryItemID
local GetItemInfo = GetItemInfo
local GetItemQualityColor = GetItemQualityColor
local GetInventoryItemLink = GetInventoryItemLink
local CreateFrame = CreateFrame
local floor = math.floor
local min, max = math.min, math.max

S:AddCallbackForAddon("Blizzard_InspectUI", "Skin_Blizzard_InspectUI", function()
	if not E.private.skins.blizzard.enable or not E.private.skins.blizzard.inspect then return end

	InspectFrame:StripTextures(true)
	InspectFrame:CreateBackdrop("Transparent")
	InspectFrame.backdrop:Point("TOPLEFT", 11, -12)
	InspectFrame.backdrop:Point("BOTTOMRIGHT", -32, 76)

	S:SetUIPanelWindowInfo(InspectFrame, "width")

	S:SetBackdropHitRect(InspectFrame)
	S:SetBackdropHitRect(InspectPVPFrame, InspectFrame.backdrop)
	S:SetBackdropHitRect(InspectTalentFrame, InspectFrame.backdrop)

	InspectPVPFrameHonor:SetHitRectInsets(0, 120, 0, 0)
	InspectPVPFrameArena:SetHitRectInsets(0, 120, 0, 0)

	S:HandleCloseButton(InspectFrameCloseButton, InspectFrame.backdrop)

	S:HandleTab(InspectFrameTab1)
	S:HandleTab(InspectFrameTab2)
	S:HandleTab(InspectFrameTab3)

	InspectPaperDollFrame:StripTextures()

	local slots = {
		"HeadSlot",
		"NeckSlot",
		"ShoulderSlot",
		"BackSlot",
		"ChestSlot",
		"ShirtSlot",
		"TabardSlot",
		"WristSlot",
		"HandsSlot",
		"WaistSlot",
		"LegsSlot",
		"FeetSlot",
		"Finger0Slot",
		"Finger1Slot",
		"Trinket0Slot",
		"Trinket1Slot",
		"MainHandSlot",
		"SecondaryHandSlot",
		"RangedSlot"
	}

	for _, slot in ipairs(slots) do
		local icon = _G["Inspect"..slot.."IconTexture"]
		local frame = _G["Inspect"..slot]

		frame:StripTextures()
		frame:SetFrameLevel(frame:GetFrameLevel() + 2)
		frame:CreateBackdrop("Default")
		frame.backdrop:SetAllPoints()

		frame:StyleButton()

		icon:SetTexCoord(unpack(E.TexCoords))
		icon:SetInside()
	end

	local styleButton
	do
		local function awaitCache(button)
			if InspectFrame.unit then
				styleButton(button)
			end
		end

		styleButton = function(button)
			if button.hasItem then
				local itemID = GetInventoryItemID(InspectFrame.unit, button:GetID())
				if itemID then
					local _, _, quality = GetItemInfo(itemID)

					if not quality then
						E:Delay(0.1, awaitCache, button)
						return
					elseif quality then
						button.backdrop:SetBackdropBorderColor(GetItemQualityColor(quality))
						return
					end
				end
			end

			button.backdrop:SetBackdropBorderColor(unpack(E.media.bordercolor))
		end
	end

	hooksecurefunc("InspectPaperDollItemSlotButton_Update", styleButton)

	S:HandleRotateButton(InspectModelRotateLeftButton)
	S:HandleRotateButton(InspectModelRotateRightButton)

	InspectPVPFrame:StripTextures()

	for i = 1, MAX_ARENA_TEAMS do
		local frame = _G["InspectPVPTeam"..i]
		frame:StripTextures()
		frame:CreateBackdrop("Transparent")
		frame.backdrop:Point("TOPLEFT", 9, -6)
		frame.backdrop:Point("BOTTOMRIGHT", -24, -5)
	--	_G["InspectPVPTeam"..i.."StandardBar"]:Kill()
		S:SetBackdropHitRect(frame)
	end

	InspectTalentFrame:StripTextures()

	S:HandleCloseButton(InspectTalentFrameCloseButton, InspectFrame.backdrop)

	for i = 1, MAX_TALENT_TABS do
		local headerTab = _G["InspectTalentFrameTab"..i]

		headerTab:StripTextures()
		headerTab:CreateBackdrop("Default", true)
		headerTab.backdrop:Point("TOPLEFT", 2, -7)
		headerTab.backdrop:Point("BOTTOMRIGHT", 1, -1)
		S:SetBackdropHitRect(headerTab)

		headerTab:Width(i == 2 and 101 or 102)
		headerTab.SetWidth = E.noop

		headerTab:HookScript("OnEnter", S.SetModifiedBackdrop)
		headerTab:HookScript("OnLeave", S.SetOriginalBackdrop)
	end

	for i = 1, MAX_NUM_TALENTS do
		local talent = _G["InspectTalentFrameTalent"..i]

		if talent then
			local icon = _G["InspectTalentFrameTalent"..i.."IconTexture"]
			local rank = _G["InspectTalentFrameTalent"..i.."Rank"]

			talent:StripTextures()
			talent:SetTemplate("Default")
			talent:StyleButton()

			icon:SetInside()
			icon:SetTexCoord(unpack(E.TexCoords))
			icon:SetDrawLayer("ARTWORK")

			rank:SetFont(E.LSM:Fetch("font", E.db.general.font), 12, "OUTLINE")
		end
	end

	InspectHeadSlot:Point("TOPLEFT", 19, -76)
	InspectHandsSlot:Point("TOPLEFT", 307, -76)
	InspectMainHandSlot:Point("TOPLEFT", InspectPaperDollFrame, "BOTTOMLEFT", 121, 131)

	InspectModelFrame:Size(237, 324)
	InspectModelFrame:Point("TOPLEFT", 63, -76)

	InspectModelRotateLeftButton:Point("TOPLEFT", 4, -4)

	InspectTalentFrameScrollFrame:StripTextures()
	InspectTalentFrameScrollFrame:CreateBackdrop("Transparent")
	InspectTalentFrameScrollFrame.backdrop:Point("TOPLEFT", -1, 1)
	InspectTalentFrameScrollFrame.backdrop:Point("BOTTOMRIGHT", 5, -4)

	InspectTalentFramePointsBar:StripTextures()

	InspectModelRotateRightButton:Point("TOPLEFT", InspectModelRotateLeftButton, "TOPRIGHT", 3, 0)

	InspectFrameTab1:Point("CENTER", InspectFrame, "BOTTOMLEFT", 54, 62)
	InspectFrameTab2:Point("LEFT", InspectFrameTab1, "RIGHT", -15, 0)
	InspectFrameTab3:Point("LEFT", InspectFrameTab2, "RIGHT", -15, 0)

	InspectTalentFrameBackgroundTopLeft:Point("TOPLEFT", 21, -77)

	InspectTalentFrameTab1:Point("TOPLEFT", 17, -40)

	InspectTalentFrameScrollFrame:Width(298)
	InspectTalentFrameScrollFrame:Point("TOPRIGHT", -66, -77)

	S:HandleScrollBar(InspectTalentFrameScrollFrameScrollBar)
	InspectTalentFrameScrollFrameScrollBar:Point("TOPLEFT", InspectTalentFrameScrollFrame, "TOPRIGHT", 8, -18)
	InspectTalentFrameScrollFrameScrollBar:Point("BOTTOMLEFT", InspectTalentFrameScrollFrame, "BOTTOMRIGHT", 8, 15)

	-- =========================================================================
	-- Скининг и ровное выравнивание всех нижних вкладок InspectFrame
	-- (Персонаж, PvP, Таланты, Эпохальный, Paragon — строго в ширину рамки)
	-- + Тройное окно талантов при осмотре игрока (в стиле нашего Talent.lua)
	-- =========================================================================
	do
		local W, HGT, COL, CH, COL_GAP = 640, 566, 200, 468, 8
		local ru = GetLocale() == "ruRU"
		local function tr(a, b) return ru and a or b end
		local blankTex = (E and E.media and E.media.blankTex) or "Interface\\Buttons\\WHITE8x8"
		local roleTex = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES"
		local ROLE_COORDS = {
			TANK    = { 0, 19/64, 22/64, 41/64 },
			HEALER  = { 20/64, 39/64, 1/64, 20/64 },
			DAMAGER = { 20/64, 39/64, 22/64, 41/64 },
		}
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

		local ibook = nil
		local layingOutInspectTabs = false
		local LayoutInspectTabs
		local paintInspect

		local function IsInspectTabSelected(tab)
			if not tab then return false end
			if tab.GetID and InspectFrame and InspectFrame.selectedTab then
				local id = tab:GetID()
				if id and id > 0 and id == InspectFrame.selectedTab then
					return true
				end
			end
			if tab.IsEnabled and tab:IsEnabled() == 0 then
				return true
			end
			local name = tab.GetName and tab:GetName()
			local leftDis = name and _G[name.."LeftDisabled"]
			if leftDis and leftDis:IsShown() then
				return true
			end
			return false
		end

		local function StripInspectTabArt(tab)
			local name = tab.GetName and tab:GetName()
			if name then
				local parts = {
					"LeftDisabled", "MiddleDisabled", "RightDisabled",
					"Left", "Middle", "Right",
					"HighlightTexture", "LeftHighlight", "MiddleHighlight", "RightHighlight",
				}
				for i = 1, #parts do
					local region = _G[name..parts[i]]
					if region then
						if region.SetTexture then region:SetTexture(nil) end
						if region.SetAlpha then region:SetAlpha(0) end
					end
				end
			end
			tab:StripTextures()
			if tab.GetNormalTexture and tab:GetNormalTexture() then tab:GetNormalTexture():SetTexture(nil) end
			if tab.GetPushedTexture and tab:GetPushedTexture() then tab:GetPushedTexture():SetTexture(nil) end
			if tab.GetDisabledTexture and tab:GetDisabledTexture() then tab:GetDisabledTexture():SetTexture(nil) end
			if tab.GetHighlightTexture and tab:GetHighlightTexture() then tab:GetHighlightTexture():SetTexture(nil) end
		end

		local function UpdateInspectTabVisual(tab, hovered)
			if not tab or not tab.backdrop then return end
			StripInspectTabArt(tab)
			local selected = IsInspectTabSelected(tab)
			if selected or hovered then
				tab.backdrop:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
			else
				tab.backdrop:SetBackdropBorderColor(unpack(E.media.bordercolor))
			end
			local name = tab.GetName and tab:GetName()
			local fs = (name and _G[name.."Text"]) or (tab.GetFontString and tab:GetFontString())
			if fs then
				if fs.FontTemplate then
					fs:FontTemplate(nil, 11, "OUTLINE")
				end
				fs:ClearAllPoints()
				fs:Point("CENTER", tab, "CENTER", 0, 0)
				if selected then
					fs:SetTextColor(1, 1, 1)
				else
					fs:SetTextColor(1, 0.82, 0)
				end
			end
		end

		local function SkinInspectTab(tab)
			if not tab then return end
			StripInspectTabArt(tab)
			if not tab._elvInspectTabSkinned then
				tab._elvInspectTabSkinned = true
				if not tab.backdrop then
					tab:CreateBackdrop("Default", true)
				else
					tab.backdrop:SetTemplate("Default", true)
				end
				tab.backdrop:ClearAllPoints()
				tab.backdrop:SetInside(tab, 0, 0)
				tab:SetHitRectInsets(0, 0, 0, 0)
				tab:HookScript("OnEnter", function(self) UpdateInspectTabVisual(self, true) end)
				tab:HookScript("OnLeave", function(self) UpdateInspectTabVisual(self, false) end)
				tab:HookScript("OnClick", function()
					if paintInspect then paintInspect() end
					if LayoutInspectTabs then
						LayoutInspectTabs()
						E:Delay(0.02, LayoutInspectTabs)
					end
				end)
			end
			UpdateInspectTabVisual(tab, false)
		end

		-- Скининг кастомных панелей осмотра WoW Prime («Эпохальные подземелья» и «Paragon»)
		local STANDARD_INSPECT_CHILDREN = {
			InspectPaperDollFrame = true,
			InspectPVPFrame = true,
			InspectTalentFrame = true,
			ElvUI_WideInspectTalentFrame = true,
		}

		local function IsChromeTexturePath(tex)
			if type(tex) ~= "string" or tex == "" then return false end
			local lt = string.lower(tex)
			if string.find(lt, "\\icons\\", 1, true) then return false end
			return string.find(lt, "framegeneral", 1, true)
				or string.find(lt, "ui-frame-", 1, true)
				or string.find(lt, "uipanel", 1, true)
				or string.find(lt, "portrait", 1, true)
				or string.find(lt, "parchment", 1, true)
				or string.find(lt, "rock", 1, true)
				or string.find(lt, "metal", 1, true)
				or string.find(lt, "border", 1, true)
				or string.find(lt, "header", 1, true)
				or string.find(lt, "bg-", 1, true)
				or string.find(lt, "background", 1, true)
				or string.find(lt, "dialogbox", 1, true)
				or string.find(lt, "marble", 1, true)
		end

		local function SkinCustomInspectPanel(panel, depth)
			if not panel or depth > 3 then return end
			if panel._elvCustomPanelSkinned then return end
			panel._elvCustomPanelSkinned = true

			-- Убираем близовскую рамку/портрет/каменную шапку, не трогая иконки аффиксов и статов
			if panel.SetBackdrop then
				panel:SetBackdrop(nil)
			end
			if panel.GetNumRegions then
				for i = 1, panel:GetNumRegions() do
					local reg = select(i, panel:GetRegions())
					if reg and reg:IsObjectType("Texture") then
						local tex = reg.GetTexture and reg:GetTexture()
						local ltex = type(tex) == "string" and string.lower(tex) or ""
						local isIcon = string.find(ltex, "\\icons\\", 1, true) ~= nil
						local rname = reg.GetName and reg:GetName() or ""
						local w, h = reg:GetWidth() or 0, reg:GetHeight() or 0
						if not isIcon and (
							IsChromeTexturePath(tex)
							or string.find(rname, "Border", 1, true)
							or string.find(rname, "Portrait", 1, true)
							or string.find(rname, "Corner", 1, true)
							or string.find(rname, "Title", 1, true)
							or string.find(rname, "TopRight", 1, true)
							or string.find(rname, "BottomRight", 1, true)
							or string.find(rname, "TopLeft", 1, true)
							or string.find(rname, "BottomLeft", 1, true)
							or (w >= 90 and h >= 90)
							or (w >= 140 and h <= 40)
							or (h >= 140 and w <= 40)
						) then
							reg:SetTexture(nil)
							reg:SetAlpha(0)
						end
					end
				end
			end

			local children = { panel:GetChildren() }
			for i = 1, #children do
				local child = children[i]
				if child and child.GetObjectType then
					local objType = child:GetObjectType()
					local cname = child.GetName and child:GetName() or ""
					if objType == "Button" then
						if string.find(cname, "Close", 1, true) or (child:GetWidth() and child:GetWidth() <= 34 and child:GetHeight() and child:GetHeight() <= 34 and child.GetNormalTexture and child:GetNormalTexture() and string.find(string.lower(tostring(child:GetNormalTexture():GetTexture() or "")), "close", 1, true)) then
							S:HandleCloseButton(child, InspectFrame.backdrop)
						end
					elseif objType == "Slider" then
						if child.ScrollUpButton or child.ScrollDownButton or string.find(cname, "ScrollBar", 1, true) then
							S:HandleScrollBar(child)
						end
					elseif objType == "Frame" or objType == "ScrollFrame" then
						if string.find(cname, "Portrait", 1, true) or string.find(cname, "NineSlice", 1, true) then
							child:Hide()
						else
							SkinCustomInspectPanel(child, depth + 1)
						end
					end
				end
			end
		end

		local function SkinAllCustomInspectPanels()
			if not InspectFrame then return end
			local children = { InspectFrame:GetChildren() }
			for i = 1, #children do
				local child = children[i]
				if child and child ~= InspectFrame.backdrop and child.IsObjectType and child:IsObjectType("Frame") then
					local cname = child.GetName and child:GetName() or ""
					if not STANDARD_INSPECT_CHILDREN[cname] and not string.find(cname, "Tab", 1, true) and not string.find(cname, "ElvUI", 1, true) then
						local w, h = child:GetWidth() or 0, child:GetHeight() or 0
						if w >= 200 and h >= 200 then
							SkinCustomInspectPanel(child, 0)
						end
					end
				end
			end
		end

		local function CollectInspectTabs()
			local tabs, seen = {}, {}
			for i = 1, 8 do
				local tab = _G["InspectFrameTab"..i]
				if tab and not seen[tab] then
					seen[tab] = true
					tabs[#tabs + 1] = tab
				end
			end
			if InspectFrame then
				local children = { InspectFrame:GetChildren() }
				for i = 1, #children do
					local child = children[i]
					if child and not seen[child] and child.IsObjectType and child:IsObjectType("Button") then
						local name = child.GetName and child:GetName() or ""
						if string.find(name, "Tab", 1, true) and not string.find(name, "TalentFrameTab", 1, true) then
							seen[child] = true
							tabs[#tabs + 1] = child
						end
					end
				end
			end
			return tabs
		end

		LayoutInspectTabs = function()
			if layingOutInspectTabs or not InspectFrame or not InspectFrame.backdrop then return end
			layingOutInspectTabs = true

			local allTabs = CollectInspectTabs()
			local visibleTabs = {}
			for i = 1, #allTabs do
				local tab = allTabs[i]
				SkinInspectTab(tab)
				if tab:IsShown() then
					visibleTabs[#visibleTabs + 1] = tab
				end
			end

			local count = #visibleTabs
			if count > 0 then
				local wideActive = ibook and ibook:IsShown()
				local anchorFrame = wideActive and ibook or InspectFrame.backdrop
				local gap = 2
				local maxWidth = (anchorFrame:GetWidth() or 341)
				if wideActive then
					-- В широком окне талантов вкладки компактно выстраиваются слева
					local xOff = 10
					for i = 1, count do
						local tab = visibleTabs[i]
						local name = tab.GetName and tab:GetName()
						local fs = (name and _G[name.."Text"]) or (tab.GetFontString and tab:GetFontString())
						local tw = (fs and fs:GetStringWidth()) or 50
						local w = math.max(math.floor(tw + 16 + 0.5), 52)
						tab:SetFrameStrata(ibook:GetFrameStrata() or "MEDIUM")
						tab:SetFrameLevel(ibook:GetFrameLevel() + 2)
						if tab.backdrop then tab.backdrop:SetFrameLevel(math.max(1, tab:GetFrameLevel() - 1)) end
						tab:Size(w, 24)
						tab:ClearAllPoints()
						tab:Point("TOPLEFT", ibook, "BOTTOMLEFT", xOff, -2)
						UpdateInspectTabVisual(tab, false)
						xOff = xOff + w + 4
					end
				else
					-- В обычном окне осмотра все 5 вкладок ровно вписываются в ширину InspectFrame.backdrop
					local widths, totalW = {}, 0
					for i = 1, count do
						local tab = visibleTabs[i]
						local name = tab.GetName and tab:GetName()
						local fs = (name and _G[name.."Text"]) or (tab.GetFontString and tab:GetFontString())
						local tw = (fs and fs:GetStringWidth()) or 46
						local w = math.max(math.floor(tw + 14 + 0.5), 38)
						widths[i] = w
						totalW = totalW + w
					end
					totalW = totalW + gap * (count - 1)

					if totalW > maxWidth then
						local scale = (maxWidth - gap * (count - 1)) / math.max(1, totalW - gap * (count - 1))
						local sum = 0
						for i = 1, count do
							widths[i] = math.max(32, math.floor(widths[i] * scale))
							sum = sum + widths[i]
						end
						local diff = (maxWidth - gap * (count - 1)) - sum
						for i = 1, count do
							if diff == 0 then break end
							if diff > 0 then
								widths[i] = widths[i] + 1
								diff = diff - 1
							elseif widths[i] > 32 then
								widths[i] = widths[i] - 1
								diff = diff + 1
							end
						end
					elseif totalW < maxWidth then
						local extra = math.floor((maxWidth - totalW) / count)
						local rem = (maxWidth - totalW) - extra * count
						for i = 1, count do
							widths[i] = widths[i] + extra + (i <= rem and 1 or 0)
						end
					end

					local baseStrata = InspectFrame:GetFrameStrata() or "MEDIUM"
					local baseLevel = (InspectFrame:GetFrameLevel() or 1) + 12
					local xOff = 0
					for i = 1, count do
						local tab = visibleTabs[i]
						tab:SetFrameStrata(baseStrata)
						tab:SetFrameLevel(baseLevel)
						if tab.backdrop then tab.backdrop:SetFrameLevel(math.max(1, baseLevel - 1)) end
						tab:Size(widths[i], 24)
						tab:ClearAllPoints()
						tab:Point("TOPLEFT", InspectFrame.backdrop, "BOTTOMLEFT", xOff, -2)
						UpdateInspectTabVisual(tab, false)
						xOff = xOff + widths[i] + gap
					end
				end
			end

			layingOutInspectTabs = false
		end

		-- === Тройное окно талантов осмотра ===
		local function hideTooltip(self)
			if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
		end

		local function tipInspectNode(btn)
			if not btn.entry then return end
			GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
			GameTooltip:SetTalent(btn.tree, btn.entry.id, true, false, btn.group or 1)
		end

		local function getOrCreateInspectNode(colFrame, index)
			local b = colFrame.nodes[index]
			if b then return b end

			b = CreateFrame("Button", nil, colFrame)
			colFrame.nodes[index] = b
			b.tree = colFrame.tree
			b:RegisterForClicks("LeftButtonUp")
			b:SetFrameLevel(colFrame:GetFrameLevel() + 2)

			b.rim = b:CreateTexture(nil, "BACKGROUND")
			b.rim:SetAllPoints(b)
			b.rim:SetTexture(blankTex)
			b.rim:SetVertexColor(0.28, 0.28, 0.28, 1)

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
			hl:SetTexture(1, 1, 1, 0.22)

			b.badge = CreateFrame("Frame", nil, b)
			b.badge:SetSize(14, 13)
			b.badge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
			b.badge:SetFrameLevel(b:GetFrameLevel() + 1)

			local badgeBg = b.badge:CreateTexture(nil, "BACKGROUND")
			badgeBg:SetAllPoints(b.badge)
			badgeBg:SetTexture(blankTex)
			badgeBg:SetVertexColor(0.02, 0.02, 0.02, 0.88)

			b.rank = b.badge:CreateFontString(nil, "OVERLAY")
			b.rank:FontTemplate(nil, 11, "OUTLINE")
			b.rank:SetPoint("CENTER", b.badge, "CENTER", 0, 0)

			b:SetScript("OnClick", function(self)
				if not self.entry then return end
				if IsModifiedClick("CHATLINK") and GetTalentLink and ChatEdit_InsertLink then
					local link = GetTalentLink(self.tree, self.entry.id, true, false, self.group or 1)
					if link then
						ChatEdit_InsertLink(link)
					end
				end
			end)
			b:SetScript("OnEnter", tipInspectNode)
			b:SetScript("OnLeave", hideTooltip)
			b:SetScript("OnHide", hideTooltip)
			return b
		end

		local function addInspectLine(colFrame, x1, y1, x2, y2, active)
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
			local minX, minY = min(x1, x2), min(y1, y2)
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

		local function connectInspectPrereqs(colFrame, entry, grid, ...)
			local count = select("#", ...)
			for i = 1, count, 4 do
				local pRow, pCol = select(i, ...)
				local parentEntry = pRow and pCol and grid[pRow * 10 + pCol]
				if parentEntry then
					local lit = (parentEntry.rank > 0) and (entry.rank > 0 or entry.met)
					local midY = (parentEntry.y + entry.y) / 2
					if parentEntry.x == entry.x or parentEntry.y == entry.y then
						addInspectLine(colFrame, parentEntry.x, parentEntry.y, entry.x, entry.y, lit)
					else
						addInspectLine(colFrame, parentEntry.x, parentEntry.y, parentEntry.x, midY, lit)
						addInspectLine(colFrame, parentEntry.x, midY, entry.x, midY, lit)
						addInspectLine(colFrame, entry.x, midY, entry.x, entry.y, lit)
					end
				end
			end
		end

		local function createInspectColumn(treeIndex)
			local p = CreateFrame("Frame", nil, ibook)
			p:SetPoint("TOPLEFT", ibook, "TOPLEFT", 12 + (COL + COL_GAP) * (treeIndex - 1), -42)
			p:SetSize(COL, CH)
			p:SetTemplate("Default")
			p:SetBackdropColor(0.04, 0.04, 0.04, 0.96)
			p.nodes, p.lines, p.lineBgs, p.art, p.tree = {}, {}, {}, {}, treeIndex

			local artW = COL - 2
			local artH = CH - 35
			local leftW = floor(artW * 0.84)
			local rightW = artW - leftW
			local topH = floor(artH * 0.77)
			local botH = artH - topH

			local function addArtPiece(key, x, y, w, h, u, v)
				local art = p:CreateTexture(nil, "BORDER")
				art:SetPoint("TOPLEFT", p, "TOPLEFT", x, -y)
				art:SetSize(w, h)
				art:SetTexCoord(0, u, 0, v)
				art:SetVertexColor(0.92, 0.92, 0.92)
				p.art[key] = art
			end
			addArtPiece("TopLeft",     1,          34,        leftW,  topH, 1,      1)
			addArtPiece("TopRight",    1 + leftW,  34,        rightW, topH, 0.6875, 1)
			addArtPiece("BottomLeft",  1,          34 + topH, leftW,  botH, 1,      0.5859375)
			addArtPiece("BottomRight", 1 + leftW,  34 + topH, rightW, botH, 0.6875, 0.5859375)

			p.shade = p:CreateTexture(nil, "ARTWORK")
			p.shade:SetPoint("TOPLEFT", 1, -34)
			p.shade:SetPoint("BOTTOMRIGHT", -1, 1)
			p.shade:SetTexture(blankTex)
			p.shade:SetVertexColor(0.01, 0.01, 0.01, 0.14)

			local cap = CreateFrame("Frame", nil, p)
			cap:SetPoint("TOPLEFT", 1, -1)
			cap:SetSize(COL - 2, 33)
			cap:SetFrameLevel(p:GetFrameLevel() + 3)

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

		local function buildInspectExportCode(trees, classFile)
			local parts, sums = {}, {}
			for t = 1, 3 do
				local d = trees[t]
				local digits = {}
				for i = 1, #d do
					digits[i] = tostring(d[i].rank or 0)
				end
				parts[t] = string.gsub(table.concat(digits), "0+$", "")
				sums[t] = tostring(d.spent or 0)
			end
			return string.format("%s:%s-%s-%s", classFile or "UNKNOWN", parts[1] or "", parts[2] or "", parts[3] or ""),
				table.concat(sums, "/")
		end

		local function readInspectTrees(group)
			local trees, maxDepth = {}, 0
			if GetNumTalentTabs(true, false) ~= 3 then return nil end
			for t = 1, 3 do
				local name, icon, spent, bg = GetTalentTabInfo(t, true, false, group)
				local count = GetNumTalents(t, true, false)
				if not name or not bg or not count or count < 1 then return nil end
				local data = {
					name = name,
					icon = icon,
					spent = spent or 0,
					bg = bg,
					grid = {},
				}
				for i = 1, count do
					local n, tex, row, col, rank, cap, _, met = GetTalentInfo(t, i, true, false, group)
					if not n or not tex or not cap or not row or row < 1 or row > 11 or not col or col < 1 or col > 4 then
						return nil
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

		local function drawInspectColumn(colFrame, data, group, depth, classFile, isPrimary)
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

			if isPrimary then colFrame.focus:Show() else colFrame.focus:Hide() end

			local step = min(46, 390 / max(1, depth - 1))
			local dim = min(32, floor(step - 6))
			local startY = 252 - (depth - 1) * step / 2

			for i = 1, #data do
				local e = data[i]
				e.x = 29 + (e.col - 1) * 47
				e.y = startY + (e.tier - 1) * step
			end

			colFrame.usedLines = 0
			for i = 1, #data do
				local e = data[i]
				local b = getOrCreateInspectNode(colFrame, i)
				b.entry = e
				b.group = group
				b:ClearAllPoints()
				b:SetPoint("CENTER", colFrame, "TOPLEFT", e.x, -e.y)
				b:SetSize(dim, dim)
				b.pic:SetTexture(e.icon)

				local spent = e.rank > 0
				local r, g, bl
				if not spent then
					r, g, bl = 0.28, 0.28, 0.28
				elseif e.rank >= e.cap then
					r, g, bl = 1.0, 0.82, 0.0
				else
					r, g, bl = 0.20, 0.95, 0.25
				end

				b.pic:SetDesaturated(not spent)
				b.pic:SetVertexColor(spent and 1 or 0.65, spent and 1 or 0.65, spent and 1 or 0.65)
				b.rim:SetVertexColor(r, g, bl, 1)

				if spent then
					b.rank:SetText(tostring(e.rank))
					b.rank:SetTextColor(r, g, bl)
					b.badge:Show()
				else
					b.badge:Hide()
				end

				connectInspectPrereqs(colFrame, e, data.grid, GetTalentPrereqs(colFrame.tree, i, true, false, group))
				b:Show()
				if GameTooltip:IsOwned(b) then tipInspectNode(b) end
			end

			for i = #data + 1, #colFrame.nodes do colFrame.nodes[i]:Hide() end
			for i = colFrame.usedLines + 1, #colFrame.lines do
				colFrame.lines[i]:Hide()
				if colFrame.lineBgs[i] then colFrame.lineBgs[i]:Hide() end
			end
		end

		local function buildInspectBook()
			if not InCombatLockdown() and (InspectFrame:GetFrameLevel() or 0) > 60 then
				InspectFrame:SetFrameLevel(10)
				if InspectFrame.backdrop then
					InspectFrame.backdrop:SetFrameLevel(9)
				end
			end
			ibook = CreateFrame("Frame", "ElvUI_WideInspectTalentFrame", InspectFrame)
			ibook:SetSize(W, HGT - 40)
			ibook:SetPoint("TOPLEFT", InspectFrame, "TOPLEFT", 11, -12)
			ibook:SetFrameStrata(InspectFrame:GetFrameStrata() or "MEDIUM")
			ibook:SetFrameLevel(InspectFrame:GetFrameLevel() + 3)
			ibook:EnableMouse(true)
			ibook:SetClampedToScreen(true)
			ibook:SetTemplate("Transparent")
			ibook:SetBackdropColor(0.05, 0.05, 0.05, 0.96)
			ibook:Hide()

			-- Перетаскивание Alt + ЛКМ / сброс Alt + ПКМ обрабатывается централизованно в MoveFrames.lua

			ibook.title = ibook:CreateFontString(nil, "OVERLAY")
			ibook.title:FontTemplate(nil, 13, "OUTLINE")
			ibook.title:SetTextColor(1, 0.82, 0)
			ibook.title:SetPoint("TOP", ibook, "TOP", 0, -10)

			local close = CreateFrame("Button", nil, ibook, "UIPanelCloseButton")
			S:HandleCloseButton(close, ibook)
			close:SetScript("OnClick", function() HideUIPanel(InspectFrame) end)

			ibook.copyBtn = CreateFrame("Button", nil, ibook)
			ibook.copyBtn:SetSize(20, 20)
			ibook.copyBtn:SetPoint("RIGHT", close, "LEFT", -6, 0)
			ibook.copyBtn.tex = ibook.copyBtn:CreateTexture(nil, "ARTWORK")
			ibook.copyBtn.tex:SetAllPoints()
			ibook.copyBtn.tex:SetTexture([[Interface\AddOns\ElvUI\Media\Textures\copy]])
			ibook.copyBtn.tex:SetVertexColor(0.85, 0.85, 0.85)
			ibook.copyBtn:SetScript("OnEnter", function(self)
				self.tex:SetVertexColor(1, 0.82, 0)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(tr("Скопировать билд игрока", "Copy Player's Build"), 1, 0.82, 0)
				GameTooltip:Show()
			end)
			ibook.copyBtn:SetScript("OnLeave", function(self)
				self.tex:SetVertexColor(0.85, 0.85, 0.85)
				hideTooltip(self)
			end)
			ibook.copyBtn:SetScript("OnClick", function()
				if ibook._lastCode and E.OpenTalentBuildPopup then
					E:OpenTalentBuildPopup(ibook._lastCode, ibook.title:GetText())
				end
			end)

			ibook.linkBtn = CreateFrame("Button", nil, ibook)
			ibook.linkBtn:SetSize(20, 20)
			ibook.linkBtn:SetPoint("RIGHT", ibook.copyBtn, "LEFT", -8, 0)
			ibook.linkBtn.tex = ibook.linkBtn:CreateTexture(nil, "ARTWORK")
			ibook.linkBtn.tex:SetAllPoints()
			ibook.linkBtn.tex:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-Chat-Up")
			ibook.linkBtn.tex:SetVertexColor(0.95, 0.82, 0.25)
			ibook.linkBtn:SetScript("OnEnter", function(self)
				self.tex:SetVertexColor(1, 1, 1)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(tr("Отправить билд игрока в чат", "Link Player's Build in Chat"), 1, 0.82, 0)
				GameTooltip:Show()
			end)
			ibook.linkBtn:SetScript("OnLeave", function(self)
				self.tex:SetVertexColor(0.95, 0.82, 0.25)
				hideTooltip(self)
			end)
			ibook.linkBtn:SetScript("OnClick", function()
				if ibook._lastChatLink then
					local eb = ChatEdit_ChooseBoxForSend and ChatEdit_ChooseBoxForSend()
					if eb then
						if not eb:IsShown() and ChatEdit_ActivateChat then ChatEdit_ActivateChat(eb) end
						eb:Insert(ibook._lastChatLink)
					end
				end
			end)

			ibook.columns = { createInspectColumn(1), createInspectColumn(2), createInspectColumn(3) }
		end

		local function setInspectNativeHidden(hidden)
			if not InspectFrame then return end
			if InspectFrame.backdrop then
				InspectFrame.backdrop:SetAlpha(hidden and 0 or 1)
			end
			if InspectTalentFrame then
				InspectTalentFrame:SetAlpha(hidden and 0 or 1)
			end
			if _G.UIPanelWindows and _G.UIPanelWindows.InspectFrame then
				_G.UIPanelWindows.InspectFrame.width = hidden and (W + 16) or 384
			end
		end

		local function updateInspectWideBook()
			if not InspectFrame or not InspectFrame:IsShown() or not InspectTalentFrame or not InspectTalentFrame:IsShown() then
				if ibook then ibook:Hide() end
				setInspectNativeHidden(false)
				LayoutInspectTabs()
				return
			end

			if not ibook then buildInspectBook() end
			if not InCombatLockdown() and (InspectFrame:GetFrameLevel() or 0) > 70 then
				InspectFrame:SetFrameLevel(10)
				if InspectFrame.backdrop then
					InspectFrame.backdrop:SetFrameLevel(9)
				end
			end

			local group = GetActiveTalentGroup(true, false) or 1
			local trees, depth = readInspectTrees(group)
			if not trees then
				ibook:Hide()
				setInspectNativeHidden(false)
				LayoutInspectTabs()
				return
			end

			local unit = InspectFrame.unit or "target"
			local unitName = (UnitExists(unit) and UnitName(unit)) or tr("Осмотр", "Inspect")
			local classLoc, classFile = UnitClass(unit)
			local code, summary = buildInspectExportCode(trees, classFile)
			ibook._lastCode = code
			ibook._lastChatLink = string.format("[%s: %s %s {%s}]", tr("Таланты", "Talents"), classLoc or (classFile or ""), summary, code)
			ibook.title:SetText(string.format("%s — %s (%s)", unitName, tr("Таланты", "Talents"), summary))

			local rel = UIParent:GetEffectiveScale() / InspectFrame:GetEffectiveScale()
			local scale = min(1, (UIParent:GetWidth() - 60) * rel / W, (UIParent:GetHeight() - 80) * rel / (HGT - 40))
			ibook:SetScale(scale)

			local primaryTree, maxSpent = 0, 0
			for i = 1, 3 do
				if (trees[i].spent or 0) > maxSpent then
					maxSpent = trees[i].spent or 0
					primaryTree = i
				end
			end

			for i = 1, 3 do
				drawInspectColumn(ibook.columns[i], trees[i], group, depth, classFile, i == primaryTree)
			end

			setInspectNativeHidden(true)
			ibook:Show()
			LayoutInspectTabs()
		end

		paintInspect = function()
			pcall(updateInspectWideBook)
		end

		InspectFrame:HookScript("OnShow", function()
			SkinAllCustomInspectPanels()
			LayoutInspectTabs()
			E:Delay(0.05, function()
				SkinAllCustomInspectPanels()
				LayoutInspectTabs()
			end)
			paintInspect()
		end)
		InspectFrame:HookScript("OnHide", function()
			if ibook then ibook:Hide() end
			setInspectNativeHidden(false)
		end)
		InspectTalentFrame:HookScript("OnShow", function()
			paintInspect()
			E:Delay(0.05, paintInspect)
		end)
		InspectTalentFrame:HookScript("OnHide", function()
			if ibook then ibook:Hide() end
			setInspectNativeHidden(false)
			LayoutInspectTabs()
		end)

		if type(_G.InspectTalentFrame_Update) == "function" then
			hooksecurefunc("InspectTalentFrame_Update", paintInspect)
		end
		hooksecurefunc("PanelTemplates_UpdateTabs", function(frame)
			if frame == InspectFrame then
				LayoutInspectTabs()
				paintInspect()
			end
		end)
		hooksecurefunc("PanelTemplates_TabResize", function(tab)
			if tab and tab:GetParent() == InspectFrame then
				LayoutInspectTabs()
			end
		end)
		hooksecurefunc("PanelTemplates_SelectTab", function(tab)
			if tab and tab:GetParent() == InspectFrame then
				SkinAllCustomInspectPanels()
				LayoutInspectTabs()
				paintInspect()
			end
		end)
		hooksecurefunc("PanelTemplates_DeselectTab", function(tab)
			if tab and tab:GetParent() == InspectFrame then
				LayoutInspectTabs()
			end
		end)

		local inspectEv = CreateFrame("Frame")
		inspectEv:RegisterEvent("INSPECT_TALENT_READY")
		inspectEv:RegisterEvent("INSPECT_READY")
		inspectEv:SetScript("OnEvent", function()
			if InspectFrame and InspectFrame:IsShown() then
				paintInspect()
			end
		end)

		LayoutInspectTabs()
	end
end)