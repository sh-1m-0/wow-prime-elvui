local E, L, V, P, G = unpack(select(2, ...))
local S = E:GetModule("Skins")

local _G = _G
local ipairs = ipairs
local unpack = unpack
local math_max = math.max
local math_abs = math.abs
local floor = math.floor

local function SafeHandleTab(tab)
	if not tab then return end
	if tab.HighlightLeft and tab.HighlightLeft.StripTextures then tab.HighlightLeft:StripTextures() end
	if tab.HighlightMiddle and tab.HighlightMiddle.StripTextures then tab.HighlightMiddle:StripTextures() end
	if tab.HighlightRight and tab.HighlightRight.StripTextures then tab.HighlightRight:StripTextures() end
	if S.HandleTab then S:HandleTab(tab) end
end

local function GetRotateButtons()
	local f = _G.CharacterModelFrame
	local left  = _G.CharacterModelFrameRotateLeftButton or (f and f.RotateLeftButton) or _G.PaperDollFrameRotateLeftButton
	local right = _G.CharacterModelFrameRotateRightButton or (f and f.RotateRightButton) or _G.PaperDollFrameRotateRightButton
	return left, right
end

local BACKDROP_TPL = (BackdropTemplateMixin and "BackdropTemplate") or nil

local function MakeBD(parent, w, h)
    local f = CreateFrame("Frame", nil, parent, BACKDROP_TPL)
    if w and h then f:SetSize(w, h) end
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = "Interface/Buttons/WHITE8x8",
                        edgeFile = "Interface/Buttons/WHITE8x8", edgeSize = 1 })
        f:SetBackdropColor(0,0,0, .7)
        f:SetBackdropBorderColor(0,0,0,1)
    end
    return f
end

local function LoadSkin()
	if E.private.skins.blizzard.enable ~= true or E.private.skins.blizzard.character ~= true then return end

	if _G.CharacterFrame and _G.CharacterFrame.StripTextures then
		_G.CharacterFrame:StripTextures(true)
	end
	if _G.CharacterFrame and _G.CharacterFrame.CreateBackdrop and not _G.CharacterFrame.backdrop then
		_G.CharacterFrame:CreateBackdrop("Transparent", nil, nil, nil, true)
	end
	if _G.CharacterFrame and _G.CharacterFrame.backdrop and _G.CharacterFrame.backdrop.SetAllPoints then
		_G.CharacterFrame.backdrop:SetAllPoints(_G.CharacterFrame)
	end
    if _G.CharacterFrame and _G.CharacterFrame.backdrop then
        local cf = _G.CharacterFrame
        local bd = cf.backdrop

        bd:SetFrameStrata(cf:GetFrameStrata() or "MEDIUM")
        bd:SetFrameLevel(math_max((cf:GetFrameLevel() or 1) - 2, 0))
    end

	if S.HandlePortraitFrame and _G.CharacterFrame then
		S:HandlePortraitFrame(_G.CharacterFrame)
	end
	if _G.CharacterFrame then
		if _G.CharacterFrame.SetToplevel then _G.CharacterFrame:SetToplevel(true) end
		if S.SetUIPanelWindowInfo then
			S:SetUIPanelWindowInfo(_G.CharacterFrame, "width", nil, nil, true)
		end
	end

	if _G.CHARACTERFRAME_SUBFRAMES then
		for i = 1, #_G.CHARACTERFRAME_SUBFRAMES do
			SafeHandleTab(_G["CharacterFrameTab"..i])
		end
	end

	if _G.GearManagerDialog then
		_G.GearManagerDialog:StripTextures()
		_G.GearManagerDialog:CreateBackdrop("Transparent")
		_G.GearManagerDialog.backdrop:Point("TOPLEFT", 5, -2)
		_G.GearManagerDialog.backdrop:Point("BOTTOMRIGHT", -1, 4)
		if S.HandleCloseButton and _G.CharacterFrameCloseButton then
			S:HandleCloseButton(_G.CharacterFrameCloseButton)
			_G.CharacterFrameCloseButton:ClearAllPoints()
			_G.CharacterFrameCloseButton:Point("TOPRIGHT", _G.CharacterFrame, "TOPRIGHT", -4, -4)
		end
		for i = 1, 10 do
			local b = _G["GearSetButton"..i]
			if b then
				b:StripTextures()
				if b.StyleButton then b:StyleButton() end
				b:CreateBackdrop("Default")
				b.backdrop:SetAllPoints()
				local icon = _G["GearSetButton"..i.."Icon"]
				if icon then
					icon:SetTexCoord(unpack(E.TexCoords))
					if icon.SetInside then icon:SetInside() end
				end
			end
		end
		if S.HandleButton then
			if _G.GearManagerDialogDeleteSet then S:HandleButton(_G.GearManagerDialogDeleteSet) end
			if _G.GearManagerDialogEquipSet then S:HandleButton(_G.GearManagerDialogEquipSet) end
			if _G.GearManagerDialogSaveSet then S:HandleButton(_G.GearManagerDialogSaveSet) end
		end
	end

	if _G.PlayerTitleFrame then
		_G.PlayerTitleFrame:StripTextures()
		_G.PlayerTitleFrame:CreateBackdrop("Default")
		_G.PlayerTitleFrame.backdrop:Point("TOPLEFT", 20, 3)
		_G.PlayerTitleFrame.backdrop:Point("BOTTOMRIGHT", -16, 15)
		_G.PlayerTitleFrame.backdrop:SetFrameLevel(_G.PlayerTitleFrame:GetFrameLevel())
	end
	if S.HandleNextPrevButton and _G.PlayerTitleFrameButton then
		S:HandleNextPrevButton(_G.PlayerTitleFrameButton)
		_G.PlayerTitleFrameButton:Size(16)
		_G.PlayerTitleFrameButton:Point("TOPRIGHT", _G.PlayerTitleFrameRight, "TOPRIGHT", -18, -16)
	end

	local function SkinTitlesPane()
		local picker = _G.PlayerTitlePickerFrame
		local scroll = _G.PlayerTitlePickerScrollFrame or _G.PaperDollTitlesPane
		local host = picker or scroll
		if not host then return end

		if picker and not picker.__elvTitlesStripped then
			picker:StripTextures(true)
			picker.__elvTitlesStripped = true
		end
		if scroll and scroll ~= picker and not scroll.__elvTitlesStripped then
			scroll:StripTextures(true)
			scroll.__elvTitlesStripped = true
		end

		if not host.backdrop and host.CreateBackdrop then
			host:CreateBackdrop("Default")
		end

		local bd = host.backdrop
		if bd then
			local target = scroll or host
			bd:ClearAllPoints()
			bd:SetPoint("TOPLEFT", target, "TOPLEFT", -4, 4)
			if _G.CharacterFrame and _G.CharacterFrame:IsShown() then
				bd:SetPoint("BOTTOMRIGHT", _G.CharacterFrame, "BOTTOMRIGHT", -10, 10)
			else
				bd:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 18, -4)
			end
			bd:SetBackdropColor(0.06, 0.06, 0.06, 0.72)
			local lvl = math_max(((scroll and scroll:GetFrameLevel()) or (host:GetFrameLevel()) or 2) - 1, 0)
			bd:SetFrameLevel(lvl)
		end

		local sb = (scroll and (scroll.scrollBar or scroll.ScrollBar))
			or _G.PlayerTitlePickerScrollFrameScrollBar
			or _G.PaperDollTitlesPaneScrollBar
		if sb and S.HandleScrollBar and not sb.__elvTitlesSkinned then
			S:HandleScrollBar(sb)
			sb.__elvTitlesSkinned = true
		end
		if sb and bd then
			sb:ClearAllPoints()
			sb:SetPoint("TOPRIGHT", bd, "TOPRIGHT", -3, -18)
			sb:SetPoint("BOTTOMRIGHT", bd, "BOTTOMRIGHT", -3, 18)
		end

		local buttons = scroll and scroll.buttons
		if buttons then
			local target = scroll or host
			local paneW
			if _G.CharacterFrame and _G.CharacterFrame:GetRight() and target and target:GetLeft() then
				paneW = (_G.CharacterFrame:GetRight() - 10) - (target:GetLeft() - 4)
			elseif bd and bd:GetWidth() and bd:GetWidth() > 60 then
				paneW = bd:GetWidth()
			end
			local btnW
			if paneW and paneW > 60 then
				local sbPad = (sb and sb:IsShown()) and 22 or 8
				btnW = floor(paneW - sbPad)
			end
			for _, button in ipairs(buttons) do
				if button then
					if btnW and btnW > 60 then
						button:SetWidth(btnW)
					end
					if not button.__elvTitleBtnSkinned then
						if button.text and button.text.FontTemplate then
							button.text:FontTemplate(nil, 11)
						end
						if S.HandleButtonHighlight then
							S:HandleButtonHighlight(button)
						end
						button.__elvTitleBtnSkinned = true
					end
					if button.text and btnW and btnW > 60 then
						button.text:SetWidth(btnW - 26)
					end
				end
			end
		end
	end

	local titlesDefer = CreateFrame("Frame")
	titlesDefer:Hide()
	titlesDefer:SetScript("OnUpdate", function(self)
		self:Hide()
		SkinTitlesPane()
	end)
	local function ScheduleTitlesPane()
		SkinTitlesPane()
		titlesDefer:Show()
	end

	SkinTitlesPane()
	if _G.PlayerTitlePickerFrame and _G.PlayerTitlePickerFrame.HookScript then
		_G.PlayerTitlePickerFrame:HookScript("OnShow", ScheduleTitlesPane)
	end
	if _G.PlayerTitlePickerScrollFrame and _G.PlayerTitlePickerScrollFrame.HookScript then
		_G.PlayerTitlePickerScrollFrame:HookScript("OnShow", ScheduleTitlesPane)
	end
	if _G.PaperDollTitlesPane and _G.PaperDollTitlesPane.HookScript then
		_G.PaperDollTitlesPane:HookScript("OnShow", ScheduleTitlesPane)
	end
	if type(_G.PlayerTitlePickerFrame_UpdateTitles) == "function" then
		hooksecurefunc("PlayerTitlePickerFrame_UpdateTitles", ScheduleTitlesPane)
	end
	if type(_G.PaperDollTitlesPane_Update) == "function" then
		hooksecurefunc("PaperDollTitlesPane_Update", ScheduleTitlesPane)
	end
	if type(_G.PaperDollTitlesPane_UpdateScrollFrame) == "function" then
		hooksecurefunc("PaperDollTitlesPane_UpdateScrollFrame", ScheduleTitlesPane)
	end

	-- Фикс наслаивания Equipment Flyout (выбор экипировки по Alt / стрелке слота) поверх слотов персонажа без изменения размеров/текстур
	local function FixEquipmentFlyout()
		local flyout = _G.PaperDollFrameItemFlyout or _G.EquipmentFlyoutFrame
		if not flyout then return end

		local baseLevel = 50
		if _G.PaperDollFrame and _G.PaperDollFrame.GetFrameLevel then
			local fl = (_G.PaperDollFrame:GetFrameLevel() or 1) + 40
			if fl > baseLevel then baseLevel = fl end
		end

		flyout:SetFrameStrata("DIALOG")
		flyout:SetFrameLevel(baseLevel)

		local btnFrame = flyout.buttonFrame
			or _G.PaperDollFrameItemFlyoutButtons
			or _G.EquipmentFlyoutFrameButtons
		if btnFrame then
			btnFrame:SetFrameStrata("DIALOG")
			btnFrame:SetFrameLevel(baseLevel + 1)
		end

		local function raiseFlyoutButton(btn)
			if not btn then return end
			btn:SetFrameStrata("DIALOG")
			btn:SetFrameLevel(baseLevel + 4)
		end

		if flyout.buttons then
			for i = 1, #flyout.buttons do
				raiseFlyoutButton(flyout.buttons[i])
			end
		end
		for i = 1, 40 do
			local b1 = _G["PaperDollFrameItemFlyoutButton"..i]
			if b1 then raiseFlyoutButton(b1) end
			local b2 = _G["EquipmentFlyoutFrameButton"..i]
			if b2 then raiseFlyoutButton(b2) end
			if not b1 and not b2 and i > 12 then break end
		end
	end

	FixEquipmentFlyout()
	if _G.PaperDollFrameItemFlyout and _G.PaperDollFrameItemFlyout.HookScript then
		_G.PaperDollFrameItemFlyout:HookScript("OnShow", FixEquipmentFlyout)
	end
	if _G.EquipmentFlyoutFrame and _G.EquipmentFlyoutFrame.HookScript then
		_G.EquipmentFlyoutFrame:HookScript("OnShow", FixEquipmentFlyout)
	end
	for _, fnName in ipairs({
		"PaperDollFrameItemFlyout_Show",
		"PaperDollFrameItemFlyout_DisplayButton",
		"EquipmentFlyout_Show",
		"EquipmentFlyout_UpdateItems",
		"EquipmentFlyout_DisplayButton",
		"EquipmentFlyout_CreateButton",
	}) do
		if type(_G[fnName]) == "function" then
			hooksecurefunc(fnName, FixEquipmentFlyout)
		end
	end

	local rotateLeft, rotateRight = GetRotateButtons()
	if rotateLeft and S.HandleRotateButton then S:HandleRotateButton(rotateLeft) end
	if rotateRight and S.HandleRotateButton then S:HandleRotateButton(rotateRight) end

	if _G.CharacterAttributesFrame then
		_G.CharacterAttributesFrame:StripTextures()
	end

	if _G.PaperDollFrame then
		local slots = {
			[1] = _G.CharacterHeadSlot,[2] = _G.CharacterNeckSlot,[3] = _G.CharacterShoulderSlot,[4] = _G.CharacterShirtSlot,
			[5] = _G.CharacterChestSlot,[6] = _G.CharacterWaistSlot,[7] = _G.CharacterLegsSlot,[8] = _G.CharacterFeetSlot,
			[9] = _G.CharacterWristSlot,[10] = _G.CharacterHandsSlot,[11] = _G.CharacterFinger0Slot,[12] = _G.CharacterFinger1Slot,
			[13] = _G.CharacterTrinket0Slot,[14] = _G.CharacterTrinket1Slot,[15] = _G.CharacterBackSlot,[16] = _G.CharacterMainHandSlot,
			[17] = _G.CharacterSecondaryHandSlot,[18] = _G.CharacterRangedSlot,[19] = _G.CharacterTabardSlot,[20] = _G.CharacterAmmoSlot,
		}
		for i, slotFrame in ipairs(slots) do
			if slotFrame then
				local slotFrameName = slotFrame:GetName()
				local icon = _G[slotFrameName.."IconTexture"]
				slotFrame:StripTextures()
				if slotFrame.StyleButton then slotFrame:StyleButton(false) end
				if slotFrame.SetTemplate then slotFrame:SetTemplate("Default", true, true) end
                if slotFrame.backdrop and slotFrame.GetFrameLevel then slotFrame.backdrop:SetFrameLevel(math_max((slotFrame:GetFrameLevel() or 1) - 1, 0)) end
				if icon then
					if icon.SetInside then icon:SetInside() end
					icon:SetTexCoord(unpack(E.TexCoords))
				end
				if slotFrame.SetFrameLevel then
					slotFrame:SetFrameLevel((_G.PaperDollFrame:GetFrameLevel() or 1) + 1)
                    if slotFrame.backdrop then
                        slotFrame.backdrop:SetFrameLevel(math_max((slotFrame:GetFrameLevel() or 1) - 1, 0))
                    end
				end
				if i ~= 20 then
					local cooldown = _G[slotFrameName.."Cooldown"]
					local popout = _G[slotFrameName.."PopoutButton"]
					if cooldown then E:RegisterCooldown(cooldown) end
					if popout then
						popout:StripTextures()
						if popout.HookScript then
							popout:HookScript("OnEnter", function(self) if self.icon then self.icon:SetVertexColor(unpack(E.media.rgbvaluecolor)) end end)
							popout:HookScript("OnLeave", function(self) if self.icon then self.icon:SetVertexColor(1,1,1) end end)
						end
						if not popout.icon then
							popout.icon = popout:CreateTexture(nil, "ARTWORK")
							popout.icon:Size(24)
							popout.icon:SetPoint("CENTER")
							popout.icon:SetTexture(E.Media.Textures.ArrowUp)
						end
					end
				end
			end
		end
	end

	do
		local i, prev = 1, nil
		while true do
			local tab = _G["PaperDollFrameTab"..i]
			if not tab then break end
			SafeHandleTab(tab)
            tab:SetFrameLevel((_G.CharacterFrame:GetFrameLevel() or 1) + 4)
            if tab.backdrop then
                tab.backdrop:SetFrameLevel(tab:GetFrameLevel() - 1)
            end
			tab:ClearAllPoints()
			if i == 1 then
				tab:SetPoint("BOTTOMLEFT", _G.CharacterFrame, "BOTTOMLEFT", 0, -1)
			else
				tab:SetPoint("LEFT", prev, "RIGHT", 0, 0)
			end
			if tab.backdrop and tab.backdrop.SetInside then
				tab.backdrop:SetInside(tab, 0, 0)
			end
			prev = tab
			i = i + 1
		end
	end

	if _G.PetPaperDollFrame then
		_G.PetPaperDollFrame:StripTextures(true)
		for i = 1, 3 do
			local tab = _G["PetPaperDollFrameTab"..i]
			if not tab then break end
			tab:StripTextures()
			tab:CreateBackdrop("Default", true)
			tab.backdrop:Point("TOPLEFT", 2, -7)
			tab.backdrop:Point("BOTTOMRIGHT", -1, -10)
			if S.SetBackdropHitRect then S:SetBackdropHitRect(tab) end
			if tab.HookScript then
				tab:HookScript("OnEnter", S.SetModifiedBackdrop)
				tab:HookScript("OnLeave", S.SetOriginalBackdrop)
			end
		end
		local pl, pr = _G.PetModelFrameRotateLeftButton, _G.PetModelFrameRotateRightButton
		if pl and S.HandleRotateButton then S:HandleRotateButton(pl) end
		if pr and S.HandleRotateButton then S:HandleRotateButton(pr) end
	end

	local updateAll
	do
		local function qualityColor(q)
			if not q or q < 1 then return 0.1,0.1,0.1 end
			local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
			if c then return c.r, c.g, c.b end
			return 1,1,1
		end
		local function updateSlot(slotFrame, slotId)
			if not slotFrame then return end
			local q = GetInventoryItemQuality("player", slotId)
			local r,g,b = qualityColor(q)
			local borderHost = slotFrame.backdrop or slotFrame
			if borderHost.SetBackdropBorderColor then
				borderHost:SetBackdropBorderColor(r, g, b)
			end
		end
		local slotIds = {
			HeadSlot=1, NeckSlot=2, ShoulderSlot=3, ShirtSlot=4, ChestSlot=5, WaistSlot=6, LegsSlot=7, FeetSlot=8,
			WristSlot=9, HandsSlot=10, Finger0Slot=11, Finger1Slot=12, Trinket0Slot=13, Trinket1Slot=14, BackSlot=15,
			MainHandSlot=16, SecondaryHandSlot=17, RangedSlot=18, TabardSlot=19
		}
		local frames = {}
		for name,id in pairs(slotIds) do
			local f = _G["Character"..name]
			if f then frames[id] = f end
		end

        local function updateAllOnce()
            for id,frame in pairs(frames) do
                updateSlot(frame, id)
            end
        end 

		updateAll = function()
            updateAllOnce()
			if C_Timer and C_Timer.After then
				C_Timer.After(0.10, updateAllOnce)
                C_Timer.After(0.25, updateAllOnce)
			end
		end
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
		f:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
		f:RegisterEvent("PLAYER_ENTERING_WORLD")
		f:SetScript("OnEvent", function(_, evt, arg1)
            if evt == "UNIT_INVENTORY_CHANGED" and arg1 ~= "player" then return end
		    if updateAll then updateAll() end
        end)
	end
    _G.EUI_UpdateAllSlots = updateAll

	do
		local stats = _G.CharacterAttributesFrame
		if stats then
			for i = 1, stats:GetNumRegions() do
				local r = select(i, stats:GetRegions())
				if r and r.GetText and r:GetText() then
					local txt = r:GetText()
					if txt:find("Основные") or txt:find("Ближний") or txt:find("General") or txt:find("Attributes") or txt:find("Spell") or txt:find("Defense") then
						r:SetTextColor(1, 0.82, 0)
					else
						r:SetTextColor(0.6, 0.9, 0.6)
					end
					if r.FontTemplate then r:FontTemplate(nil, 12) end
				end
			end
		end
	end
	
	do
    local parent = CharacterFrame and CharacterFrame.backdrop
    local bd = parent and parent.__StatsBD
    if bd then
        local raise = (PaperDollFrameTab1 and PaperDollFrameTab1.GetHeight) and (PaperDollFrameTab1:GetHeight() + 6) or 34
        bd:ClearAllPoints()
        bd:SetPoint("TOPLEFT",  CharacterAttributesFrame, "TOPLEFT",  -6,  6)
        bd:SetPoint("BOTTOMRIGHT", CharacterFrame, "BOTTOMRIGHT", -6, raise)
    end
end
	do
    local stats = CharacterAttributesFrame
    if stats then
        for i = 1, stats:GetNumRegions() do
            local r = select(i, stats:GetRegions())
            if r and r.GetText and r:GetText() then
                local t = r:GetText()
                if t:find("Основные") or t:find("Ближний") then
                    r:SetTextColor(1, 0.85, 0)
                    if r.SetFont then r:SetFont(r:GetFont(), 13, "OUTLINE") end
                else
                    r:SetTextColor(0.65, 1, 0.65)
                    if r.SetFont then r:SetFont(r:GetFont(), 12, "OUTLINE") end
                end
            end
        end
    end
end
do
    local toStrip = {
        "PaperDollFrame",
        "CharacterAttributesFrame",
        "PaperDollFrameStrengthenFrame",
        "PaperDollFrameStrengthenScrollBarScrollChildFrame",
        "PaperDollFrameNewPanel",
		"PaperDollFrameEquipInset",
		"PaperDollFrameInset",
    }
    for _, name in ipairs(toStrip) do
        local f = _G[name]
        if f then
            if f.StripTextures then f:StripTextures(true) end
            if f.DisableDrawLayer then
                f:DisableDrawLayer("BACKGROUND")
                f:DisableDrawLayer("BORDER")
                f:DisableDrawLayer("ARTWORK")
            end
            local i = 1
            while true do
                local r = select(i, f:GetRegions())
                if not r then break end
                if r.GetObjectType and r:GetObjectType() == "Texture" then
                    r:SetTexture(nil)
                    r:SetAlpha(0)
                end
                i = i + 1
            end
        end
    end
end

local function SkinStrengthenSB()
    local sb = _G.PaperDollFrameStrengthenScrollBarScrollBar
    if not sb or sb.__MY_SKINNED then return end

    if sb.StripTextures then sb:StripTextures() end
    for _, r in next, {sb.Background, sb.Top, sb.Bottom, sb.Middle, sb.Track} do
        if r and r.Hide then r:Hide() end
    end
    local regs = { sb:GetRegions() }
    for i=1,#regs do
        local tex = regs[i]
        if tex and tex.GetObjectType and tex:GetObjectType()=="Texture" then
            tex:SetTexture(nil); tex:SetAlpha(0)
        end
    end

    local getThumb = sb.GetThumbTexture
    local thumb = sb.ThumbTexture or (getThumb and getThumb(sb))
    if thumb then
        thumb:SetAlpha(0)
        if not sb.__thumb then
			local t = MakeBD(sb)
			t:SetSize(14, 28)
            t:SetBackdrop({ bgFile="Interface/Buttons/WHITE8x8",
                            edgeFile="Interface/Buttons/WHITE8x8", edgeSize=1 })
            t:SetBackdropColor(0,0,0,.75)
            t:SetBackdropBorderColor(0,0,0,1)
            t:SetFrameLevel((sb:GetFrameLevel() or 0) + 10)
            sb.__thumb = t
        end
        sb.__thumb:ClearAllPoints()
        sb.__thumb:SetPoint("CENTER", thumb, "CENTER")
        sb.__thumb:Show()
    end

    local anchor = sb:GetParent() or _G.PaperDollFrameStrengthenFrame or _G.PaperDollFrame
    sb:ClearAllPoints()
    sb:SetPoint("TOPRIGHT",    anchor, "TOPRIGHT",    2, -14)
    sb:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 2,  15)
    sb:SetWidth(20)

    sb.__MY_SKINNED = true
end

local function InstallStrengthenSBHooks()
    if C_Timer and C_Timer.After then
        C_Timer.After(0, SkinStrengthenSB)
    else
        SkinStrengthenSB()
    end
    if _G.CharacterFrame and _G.CharacterFrame.HookScript then
        _G.CharacterFrame:HookScript("OnShow", function() SkinStrengthenSB() end)
    end
    if _G.PaperDollFrame and _G.PaperDollFrame.HookScript then
        _G.PaperDollFrame:HookScript("OnShow", function() SkinStrengthenSB() end)
    end
    if _G.PaperDollFrameStrengthenFrame and _G.PaperDollFrameStrengthenFrame.HookScript then
        _G.PaperDollFrameStrengthenFrame:HookScript("OnShow", function() SkinStrengthenSB() end)
    end
    if _G.CharacterFrame_ShowSubFrame then
        hooksecurefunc("CharacterFrame_ShowSubFrame", function()
            SkinStrengthenSB()
        end)
    end
    if C_Timer and C_Timer.NewTicker then
        C_Timer.NewTicker(0.10, SkinStrengthenSB, 30)
    end
end

if IsAddOnLoaded and IsAddOnLoaded("Blizzard_CharacterUI") then
    InstallStrengthenSBHooks()
else
    local f = CreateFrame("Frame")
    f:RegisterEvent("ADDON_LOADED")
    f:SetScript("OnEvent", function(_, addon)
        if addon=="Blizzard_CharacterUI" then
            InstallStrengthenSBHooks()
            f:UnregisterEvent("ADDON_LOADED")
        end
    end)
end

local function SkinReputationRow(i)
    local row   = _G["ReputationBar"..i]
    if not row or row.__EUI_skinned then return end

    local name  = _G["ReputationBar"..i.."FactionName"]
    local sb    = _G["ReputationBar"..i.."ReputationBar"]
    local btn   = _G["ReputationBar"..i.."ExpandOrCollapseButton"]
    local warCB = _G["ReputationBar"..i.."AtWarCheck"]

    if row.StripTextures then row:StripTextures(true) end

    if sb then
        if sb.StripTextures then sb:StripTextures(true) end
        if sb.SetStatusBarTexture and E and E.media and E.media.normTex then
            sb:SetStatusBarTexture(E.media.normTex)
        end
        if not sb.backdrop then
            sb:CreateBackdrop("Default", true)
            sb.backdrop:SetFrameLevel(sb:GetFrameLevel() - 1)
        end
        sb:SetHeight(14)
    end

    if btn and S and S.HandleCollapseExpandButton then
        S:HandleCollapseExpandButton(btn, "+")
    elseif btn then
        if btn.SetNormalTexture then btn:SetNormalTexture(nil) end
        if btn.SetPushedTexture then btn:SetPushedTexture(nil) end
        if btn.SetHighlightTexture then btn:SetHighlightTexture(nil) end
    end

    if warCB and S and S.HandleCheckBox then
        S:HandleCheckBox(warCB)
    end

    if name and btn then
        name:ClearAllPoints()
        name:SetPoint("LEFT", btn, "RIGHT", 4, 0)
    end

    row.__EUI_skinned = true
end

local function SkinReputation()
    if _G.ReputationFrame then
        _G.ReputationFrame:StripTextures(true)
    end
    if _G.ReputationFrameInset then
        _G.ReputationFrameInset:StripTextures(true)
        _G.ReputationFrameInset:SetAlpha(0)
    end

    local sf = _G.ReputationListScrollFrame
    if sf then
        if sf.StripTextures then sf:StripTextures(true) end
        local sb = sf.ScrollBar or _G.ReputationListScrollFrameScrollBar
        if sb and S and S.HandleScrollBar then
            S:HandleScrollBar(sb)
            sb:ClearAllPoints()
            sb:SetPoint("TOPLEFT",  sf, "TOPRIGHT",  1, -14)
            sb:SetPoint("BOTTOMLEFT", sf, "BOTTOMRIGHT", 1,  15)
        end
    end

    local NUM = _G.NUM_FACTIONS_DISPLAYED or 15
    for i = 1, NUM do
        SkinReputationRow(i)
    end

    local det = _G.ReputationDetailFrame
    if det then
        det:StripTextures(true)
        if det.backdrop then det.backdrop:StripTextures() end
        det:CreateBackdrop("Transparent")

        if _G.ReputationDetailCloseButton and S and S.HandleCloseButton then
            S:HandleCloseButton(_G.ReputationDetailCloseButton)
        end
        if S and S.HandleCheckBox then
            if _G.ReputationDetailAtWarCheckBox       then S:HandleCheckBox(_G.ReputationDetailAtWarCheckBox) end
            if _G.ReputationDetailInactiveCheckBox    then S:HandleCheckBox(_G.ReputationDetailInactiveCheckBox) end
            if _G.ReputationDetailMainScreenCheckBox  then S:HandleCheckBox(_G.ReputationDetailMainScreenCheckBox) end
            if _G.ReputationDetailLFGBonusReputationCheckBox then S:HandleCheckBox(_G.ReputationDetailLFGBonusReputationCheckBox) end
        end
    end
end

if _G.CharacterFrame and _G.CharacterFrame.HookScript then
    _G.CharacterFrame:HookScript("OnShow", function() if _G.ReputationFrame and _G.ReputationFrame:IsShown() then SkinReputation() end end)
end
if _G.ReputationFrame and _G.ReputationFrame.HookScript then
    _G.ReputationFrame:HookScript("OnShow", SkinReputation)
end
if _G.CharacterFrame_ShowSubFrame then
    hooksecurefunc("CharacterFrame_ShowSubFrame", function(frameName)
        if frameName == "ReputationFrame" then SkinReputation() end
    end)
end

if C_Timer and C_Timer.After then C_Timer.After(0, SkinReputation) else SkinReputation() end

local function KillTextures(frame)
    if not frame then return end
    if frame.StripTextures then frame:StripTextures(true) end
    local regs = { frame:GetRegions() }
    for i = 1, #regs do
        local r = regs[i]
        if r and r.GetObjectType and r:GetObjectType() == "Texture" then
            r:SetTexture(nil); r:SetAlpha(0)
        end
    end
    if frame.NineSlice then frame.NineSlice:SetAlpha(0) end
    if frame.Bg then frame.Bg:SetAlpha(0) end
end

local function ClearReputationBackground()
    KillTextures(_G.CharacterFrameInset)
    if _G.CharacterFrameInset then _G.CharacterFrameInset:Hide() end

    local sf = _G.ReputationListScrollFrame
    KillTextures(sf)
    if sf and sf.backdrop then sf.backdrop:Hide() end

    local NUM = _G.NUM_FACTIONS_DISPLAYED or 15
    for i = 1, NUM do
        local bg = _G["ReputationBar"..i.."Background"]
        if bg then bg:Hide(); bg:SetAlpha(0) end
        local row = _G["ReputationBar"..i]
        if row and row.backdrop then row.backdrop:SetAlpha(0) end
    end
end

if _G.ReputationFrame and _G.ReputationFrame.HookScript then
    _G.ReputationFrame:HookScript("OnShow", ClearReputationBackground)
end
if _G.CharacterFrame and _G.CharacterFrame.HookScript then
    _G.CharacterFrame:HookScript("OnShow", function()
        if _G.ReputationFrame and _G.ReputationFrame:IsShown() then
            ClearReputationBackground()
        end
    end)
end
if _G.CharacterFrame_ShowSubFrame then
    hooksecurefunc("CharacterFrame_ShowSubFrame", function(name)
        if name == "ReputationFrame" then ClearReputationBackground() end
    end)
end
if C_Timer and C_Timer.After then C_Timer.After(0, ClearReputationBackground) else ClearReputationBackground() end

local function SkinSkillCollapseButton(btn)
    if not btn or btn.__EUI_collapseSkinned then return end
    if S and S.HandleCollapseExpandButton then
        S:HandleCollapseExpandButton(btn, "+")
    else
        local nt = btn.GetNormalTexture and btn:GetNormalTexture()
        local ht = btn.GetHighlightTexture and btn:GetHighlightTexture()
        if nt then nt:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        if ht then ht:SetTexture(nil) end
    end
    local fs = btn.GetFontString and btn:GetFontString()
    if fs and fs.FontTemplate then
        fs:FontTemplate(nil, 12, "OUTLINE")
        fs:SetTextColor(1, 0.82, 0)
    end
    btn.__EUI_collapseSkinned = true
end

local function SkinSkillRow(i)
    local rank   = _G["SkillRankFrame"..i]
    local border = _G["SkillRankFrame"..i.."Border"]
    local bg     = _G["SkillRankFrame"..i.."Background"]
    local fill   = _G["SkillRankFrame"..i.."FillBar"]
    local sName  = (rank and rank.__elvSkillName) or _G["SkillRankFrame"..i.."SkillName"]
    local sRank  = (rank and rank.__elvSkillRank) or _G["SkillRankFrame"..i.."SkillRank"]
    local hdr    = _G["SkillTypeLabel"..i]

    if hdr then
        SkinSkillCollapseButton(hdr)
    end

    if rank then
        if not sName or not sRank then
            local found = {}
            for _, host in ipairs({ rank, border }) do
                if host and host.GetNumRegions then
                    for r = 1, host:GetNumRegions() do
                        local reg = select(r, host:GetRegions())
                        if reg and reg.IsObjectType and reg:IsObjectType("FontString") then
                            found[#found + 1] = reg
                        end
                    end
                end
            end
            for _, fs in ipairs(found) do
                local txt = fs.GetText and fs:GetText() or ""
                if not sRank and txt:find("%d+/%d+") then
                    sRank = fs
                elseif not sName and fs ~= sRank then
                    sName = fs
                end
            end
            if not sName and found[1] then sName = found[1] end
            if not sRank and found[2] then sRank = found[2] end
        end
        if sName then rank.__elvSkillName = sName end
        if sRank then rank.__elvSkillRank = sRank end

        if not rank.__EUI_skinned then
            if bg then
                bg:SetTexture(nil)
                bg:SetAlpha(0)
                bg:Hide()
            end
            if fill and E and E.media and E.media.normTex then
                fill:SetTexture(E.media.normTex)
            end
            if rank.SetStatusBarTexture and E and E.media and E.media.normTex then
                rank:SetStatusBarTexture(E.media.normTex)
            end
            local sbTex = rank.GetStatusBarTexture and rank:GetStatusBarTexture()
            if sbTex and sbTex.SetDrawLayer then
                sbTex:SetDrawLayer("ARTWORK")
            end
            if not rank.backdrop and rank.CreateBackdrop then
                rank:CreateBackdrop("Default")
            end
            if rank.backdrop then
                rank.backdrop:ClearAllPoints()
                rank.backdrop:SetPoint("TOPLEFT", rank, "TOPLEFT", -1, 0)
                rank.backdrop:SetPoint("BOTTOMRIGHT", rank, "BOTTOMRIGHT", 1, 0)
                rank.backdrop:SetBackdropColor(0.06, 0.06, 0.06, 0.85)
                rank.backdrop:SetFrameLevel(math_max((rank:GetFrameLevel() or 2) - 1, 0))
            end

            if border then
                if border.StripTextures then border:StripTextures(true) end
                if border.GetNormalTexture then
                    local nt = border:GetNormalTexture()
                    if nt then nt:SetTexture(nil); nt:SetAlpha(0) end
                end
                local ht = border.GetHighlightTexture and border:GetHighlightTexture()
                if ht then
                    ht:SetTexture(1, 1, 1, 0.14)
                    ht:ClearAllPoints()
                    ht:SetAllPoints(rank)
                elseif border.SetHighlightTexture then
                    local hl = border:CreateTexture(nil, "HIGHLIGHT")
                    hl:SetTexture(1, 1, 1, 0.14)
                    hl:SetAllPoints(rank)
                    border:SetHighlightTexture(hl)
                end
                border:SetHitRectInsets(0, 0, 0, 0)
            end

            if sName then
                if sName.FontTemplate then sName:FontTemplate(nil, 11, "OUTLINE") end
                if sName.SetDrawLayer then sName:SetDrawLayer("OVERLAY") end
            end
            if sRank then
                if sRank.FontTemplate then sRank:FontTemplate(nil, 11, "OUTLINE") end
                if sRank.SetDrawLayer then sRank:SetDrawLayer("OVERLAY") end
            end

            rank.__EUI_skinned = true
        end

        if bg then
            bg:SetAlpha(0)
            bg:Hide()
        end

        if border then
            border:ClearAllPoints()
            border:SetAllPoints(rank)
            border:SetHitRectInsets(0, 0, 0, 0)
            border:SetFrameLevel((rank:GetFrameLevel() or 2) + 2)
        end
        if sName then
            sName:SetJustifyH("LEFT")
            sName:ClearAllPoints()
            sName:SetPoint("LEFT", rank, "LEFT", 6, 0)
            sName:SetPoint("RIGHT", rank, "RIGHT", -60, 0)
        end
        if sRank then
            sRank:SetWidth(0)
            sRank:SetJustifyH("RIGHT")
            sRank:ClearAllPoints()
            sRank:SetPoint("RIGHT", rank, "RIGHT", -6, 0)
        end
    end
end

local function SkinSkills()
    if _G.SkillFrame then _G.SkillFrame:StripTextures(true) end
    if _G.SkillFrameExpandButtonFrame and _G.SkillFrameExpandButtonFrame.StripTextures then
        _G.SkillFrameExpandButtonFrame:StripTextures(true)
    end
    if _G.CharacterFrameInset then
        _G.CharacterFrameInset:StripTextures(true)
        _G.CharacterFrameInset:SetAlpha(0)
    end

    local list = _G.SkillListScrollFrame
    if list then
        if list.StripTextures then list:StripTextures(true) end
        local sb = list.ScrollBar or _G.SkillListScrollFrameScrollBar
        if sb and S and S.HandleScrollBar then
            if not sb.__EUI_skillSB then
                S:HandleScrollBar(sb)
                sb.__EUI_skillSB = true
            end
            sb:ClearAllPoints()
            sb:SetPoint("TOPLEFT",  list, "TOPRIGHT",  1, -14)
            sb:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", 1,  15)
        end
    end

    local detailSF = _G.SkillDetailScrollFrame
    if detailSF then
        if detailSF.StripTextures then detailSF:StripTextures(true) end
        local dSB = detailSF.ScrollBar or _G.SkillDetailScrollFrameScrollBar
        if dSB then
            if S and S.HandleScrollBar and not dSB.__EUI_skillDSB then
                S:HandleScrollBar(dSB)
                dSB.__EUI_skillDSB = true
                if hooksecurefunc and type(dSB.SetMinMaxValues) == "function" then
                    hooksecurefunc(dSB, "SetMinMaxValues", function(self, _, maxV)
                        if not maxV or maxV <= 0 then
                            self:Hide()
                        else
                            self:Show()
                        end
                    end)
                end
            end
            detailSF.scrollBarHideable = 1
            dSB:ClearAllPoints()
            dSB:SetPoint("TOPLEFT", detailSF, "TOPRIGHT", 1, -14)
            dSB:SetPoint("BOTTOMLEFT", detailSF, "BOTTOMRIGHT", 1, 15)
            local _, dMax = dSB:GetMinMaxValues()
            if not dMax or dMax <= 0 then
                dSB:Hide()
            else
                dSB:Show()
            end
        end
    end

    local detailBar = _G.SkillDetailStatusBar
    local detailBorder = _G.SkillDetailStatusBarBorder
    local detailBg = _G.SkillDetailStatusBarBackground
    if detailBar then
        if not detailBar.__EUI_skinned then
            if detailBorder then
                if detailBorder.StripTextures then detailBorder:StripTextures(true) end
                detailBorder:Hide()
            end
            if detailBg then
                detailBg:SetTexture(nil)
                detailBg:SetAlpha(0)
                detailBg:Hide()
            end
            if detailBar.SetStatusBarTexture and E and E.media and E.media.normTex then
                detailBar:SetStatusBarTexture(E.media.normTex)
            end
            local dTex = detailBar.GetStatusBarTexture and detailBar:GetStatusBarTexture()
            if dTex and dTex.SetDrawLayer then
                dTex:SetDrawLayer("ARTWORK")
            end
            if not detailBar.backdrop and detailBar.CreateBackdrop then
                detailBar:CreateBackdrop("Default")
            end
            if detailBar.backdrop then
                detailBar.backdrop:ClearAllPoints()
                detailBar.backdrop:SetPoint("TOPLEFT", detailBar, "TOPLEFT", -1, 1)
                detailBar.backdrop:SetPoint("BOTTOMRIGHT", detailBar, "BOTTOMRIGHT", 1, -1)
                detailBar.backdrop:SetBackdropColor(0.06, 0.06, 0.06, 0.85)
                detailBar.backdrop:SetFrameLevel(math_max((detailBar:GetFrameLevel() or 2) - 1, 0))
            end
            if _G.SkillDetailStatusBarSkillName then
                if _G.SkillDetailStatusBarSkillName.FontTemplate then
                    _G.SkillDetailStatusBarSkillName:FontTemplate(nil, 11, "OUTLINE")
                end
                if _G.SkillDetailStatusBarSkillName.SetDrawLayer then
                    _G.SkillDetailStatusBarSkillName:SetDrawLayer("OVERLAY")
                end
            end
            if _G.SkillDetailStatusBarSkillRank then
                if _G.SkillDetailStatusBarSkillRank.FontTemplate then
                    _G.SkillDetailStatusBarSkillRank:FontTemplate(nil, 11, "OUTLINE")
                end
                if _G.SkillDetailStatusBarSkillRank.SetDrawLayer then
                    _G.SkillDetailStatusBarSkillRank:SetDrawLayer("OVERLAY")
                end
            end
            detailBar.__EUI_skinned = true
        end
        if detailBg then
            detailBg:SetAlpha(0)
            detailBg:Hide()
        end
        if _G.SkillDetailStatusBarSkillRank then
            _G.SkillDetailStatusBarSkillRank:SetWidth(0)
            _G.SkillDetailStatusBarSkillRank:SetJustifyH("RIGHT")
            _G.SkillDetailStatusBarSkillRank:ClearAllPoints()
            _G.SkillDetailStatusBarSkillRank:SetPoint("RIGHT", detailBar, "RIGHT", -6, 0)
        end
    end

    if _G.SkillDetailDescriptionText and _G.SkillDetailDescriptionText.FontTemplate then
        _G.SkillDetailDescriptionText:FontTemplate(nil, 11)
        _G.SkillDetailDescriptionText:SetTextColor(0.85, 0.85, 0.85)
    end
    if _G.SkillDetailCostText and _G.SkillDetailCostText.FontTemplate then
        _G.SkillDetailCostText:FontTemplate(nil, 11)
    end

    if _G.SkillFrameCollapseAllButton then
        SkinSkillCollapseButton(_G.SkillFrameCollapseAllButton)
    end
    if _G.SkillFrameFilterCheckButton and S and S.HandleCheckBox then
        S:HandleCheckBox(_G.SkillFrameFilterCheckButton)
    end
    if _G.SkillFrameCancelButton and S and S.HandleButton and not _G.SkillFrameCancelButton.__EUI_skinned then
        S:HandleButton(_G.SkillFrameCancelButton)
        _G.SkillFrameCancelButton.__EUI_skinned = true
    end

    local NUM = _G.SKILLS_TO_DISPLAY or 12
    for i = 1, NUM do
        SkinSkillRow(i)
    end
end

if _G.SkillFrame and _G.SkillFrame.HookScript then
    _G.SkillFrame:HookScript("OnShow", SkinSkills)
end
if _G.CharacterFrame and _G.CharacterFrame.HookScript then
    _G.CharacterFrame:HookScript("OnShow", function()
        if _G.SkillFrame and _G.SkillFrame:IsShown() then SkinSkills() end
    end)
end
if _G.CharacterFrame_ShowSubFrame then
    hooksecurefunc("CharacterFrame_ShowSubFrame", function(name)
        if name == "SkillFrame" then SkinSkills() end
    end)
end
if type(_G.SkillFrame_UpdateSkills) == "function" then
    hooksecurefunc("SkillFrame_UpdateSkills", SkinSkills)
end
if type(_G.SkillFrame_SetSelection) == "function" then
    hooksecurefunc("SkillFrame_SetSelection", SkinSkills)
end
if C_Timer and C_Timer.After then C_Timer.After(0, function() if _G.SkillFrame and _G.SkillFrame:IsShown() then SkinSkills() end end) end

local function KillTex(f) if not f or not f.GetRegions then return end local t={f:GetRegions()} for i=1,#t do local r=t[i] if r and r.GetObjectType and r:GetObjectType()=="Texture" then if r.Hide then r:Hide() end if r.SetAlpha then r:SetAlpha(0) end if r.SetTexture then r:SetTexture(nil) end end end end

local function FindHeaderFS(row)
  local regs={row:GetRegions()}
  for i=1,#regs do local r=regs[i]; if r and r.GetObjectType and r:GetObjectType()=="FontString" then local tx=r:GetText(); if tx and tx~="" then return r end end end
  return row.text or row.Text or row:GetFontString()
end

local function StyleHeader(row)
  KillTex(row)
  for _,r in next,{row.CategoryLeft,row.CategoryRight,row.CategoryMiddle,row.Left,row.Right,row.Middle,row.Bg,row.Background,row.Highlight} do if r and r.Hide then r:Hide() end end
  if row.Highlight then row.Highlight:Hide() end
  if row.__hdr then row.__hdr:Hide() end
  local fs=FindHeaderFS(row)
  if fs then
    fs:SetParent(row)
    fs:ClearAllPoints()
    fs:SetPoint("CENTER",row,"CENTER",-8,0)
    fs:SetDrawLayer("OVERLAY",7)
    fs:SetAlpha(1)
    fs:Show()
  end
  local collapse=row.expandIcon or row.Expand or row.expandCollapseButton or row.ExpandCollapseButton
  if collapse then collapse:Hide() end
end

local function StyleNormal(row)
  if row.Highlight then row.Highlight:Hide() end
  for _,r in next,{row.Left,row.Right,row.Middle,row.Bg,row.Background,row.Highlight} do if r and r.Hide then r:Hide() end end
  local icon = row.icon or row.Icon
	if icon then
    icon:SetDesaturated(false)
    icon:SetVertexColor(1,1,1)
    icon:SetAlpha(1)
    icon:SetTexCoord(.08,.92,.08,.92)
    icon:SetDrawLayer("ARTWORK", 1)

    if not icon.backdrop then
        local b = CreateFrame("Frame", nil, row, BACKDROP_TPL)
        b:SetPoint("TOPLEFT",  icon, -1,  1)
        b:SetPoint("BOTTOMRIGHT", icon,  1, -1)
        b:SetFrameLevel((row:GetFrameLevel() or 2) - 1)
        b:SetBackdrop({ edgeFile = "Interface/Buttons/WHITE8x8", edgeSize = 1 })
        b:SetBackdropBorderColor(0,0,0,1)
        icon.backdrop = b
    else
        icon.backdrop:SetFrameLevel((row:GetFrameLevel() or 2) - 1)
    end
end
  local watch=row.Watch or row.watch or row.Check or row.WatchCheck
  if watch and S and S.HandleCheckBox then S:HandleCheckBox(watch) end
end

local function FixTokenIcon(icon)
    if not icon or icon.__patched then return end
    icon._SetDesaturated = icon.SetDesaturated
    icon._SetVertexColor = icon.SetVertexColor
    icon.SetDesaturated = function(self, _)  return self:_SetDesaturated(false) end
    icon.SetVertexColor = function(self, _,_,_,a) return self:_SetVertexColor(1,1,1,a) end
    icon:_SetDesaturated(false)
    icon:_SetVertexColor(1,1,1, icon:GetAlpha() or 1)
    icon:SetTexCoord(.08,.92,.08,.92)
    icon.__patched = true
end

local function SkinTokenRow(i)
    local row = _G["TokenFrameContainerButton"..i]
    if not row then return end

    if row.isHeader then
        StyleHeader(row)
    else
        StyleNormal(row)
        local ic = row.icon or row.Icon
        if ic then
            FixTokenIcon(ic)
            if not ic.backdrop then
                local b = MakeBD(row)
                b:SetPoint("TOPLEFT", ic, -1, 1)
                b:SetPoint("BOTTOMRIGHT", ic, 1, -1)
                b:SetFrameLevel((row:GetFrameLevel() or 2) + 2)
                ic.backdrop = b
            end
        end
        for _, k in next, {"IconBorder","iconBorder","IconOverlay","iconOverlay","DisabledIcon","disabledIcon"} do
            local t = row[k]; if t then t:Hide(); t:SetAlpha(0) end
        end
    end
end

local function SkinTokenPopup()
  local f=_G.TokenFramePopup; if not f then return end
  f:StripTextures(true)
  if not f.__bd then local b=MakeBD(f); b:SetAllPoints(f); f.__bd=b end
  if _G.TokenFramePopupCloseButton and S and S.HandleCloseButton then S:HandleCloseButton(_G.TokenFramePopupCloseButton) end
  if S and S.HandleCheckBox then
    if _G.TokenFramePopupInactiveCheckBox then S:HandleCheckBox(_G.TokenFramePopupInactiveCheckBox) end
    if _G.TokenFramePopupBackpackCheckBox then S:HandleCheckBox(_G.TokenFramePopupBackpackCheckBox) end
  end
end

local function SkinTokenFrame()
  if CharacterFrameInset then CharacterFrameInset:StripTextures(true) CharacterFrameInset:Hide() CharacterFrameInset:SetAlpha(0) end
  if TokenFrame then TokenFrame:StripTextures(true) end
  if TokenFrameContainer and TokenFrameContainer.StripTextures then TokenFrameContainer:StripTextures(true) end
  local sb=(TokenFrameContainer and (TokenFrameContainer.ScrollBar or TokenFrameContainer.Scrollbar)) or TokenFrameContainerScrollBar
  if sb and S and S.HandleScrollBar then S:HandleScrollBar(sb) end
  for i=1,30 do SkinTokenRow(i) end
  SkinTokenPopup()
end

if TokenFrame and TokenFrame.HookScript then TokenFrame:HookScript("OnShow", SkinTokenFrame) end
if CharacterFrame and CharacterFrame.HookScript then CharacterFrame:HookScript("OnShow", function() if TokenFrame and TokenFrame:IsShown() then SkinTokenFrame() end end) end
if CharacterFrame_ShowSubFrame then hooksecurefunc("CharacterFrame_ShowSubFrame", function(n) if n=="TokenFrame" then SkinTokenFrame() end end) end
if TokenFramePopup and TokenFramePopup.HookScript then TokenFramePopup:HookScript("OnShow", SkinTokenPopup) end
if C_Timer and C_Timer.After then C_Timer.After(0, function() if TokenFrame and TokenFrame:IsShown() then SkinTokenFrame() end end) end

hooksecurefunc("TokenFrame_Update", function()
    for i=1,30 do SkinTokenRow(i) end
    SkinTokenPopup()
end)

	local function HideAutoAbsorbIfCharacterOnly()
		local cfg = _G.CustomAutoAbsorbCfg
		if cfg and cfg:IsShown() and not (_G.PearkAtlasFrame and _G.PearkAtlasFrame:IsShown()) then
			cfg:Hide()
		end
	end

	local function UpdateAutoAbsorbButtonState()
		local btn = _G.EUI_CharacterAutoAbsorbButton
		if not btn or not btn.Hider then return end
		local cfg = _G.CustomAutoAbsorbCfg
		if cfg and cfg:IsShown() then
			btn.Hider:Hide()
		else
			btn.Hider:Show()
		end
	end

	local function SetupAutoAbsorbConfigFrame(cfg)
		if not cfg then return end

		if not cfg.__EUI_DragLocked then
			cfg.StartMoving = function() end
			cfg.StopMovingOrSizing = function() end
			if cfg.RegisterForDrag then cfg:RegisterForDrag() end
			if cfg.SetScript then
				cfg:SetScript("OnDragStart", nil)
				cfg:SetScript("OnDragStop", nil)
			end
			if cfg.SetUserPlaced then
				cfg:SetUserPlaced(false)
			end
			if cfg.HookScript then
				cfg:HookScript("OnShow", function(self)
					if _G.CharacterFrame and _G.CharacterFrame:IsShown() and not (_G.PearkAtlasFrame and _G.PearkAtlasFrame:IsShown()) then
						if self.SetClampedToScreen then
							self:SetClampedToScreen(true)
						end
						self:ClearAllPoints()
						self:SetPoint("TOPLEFT", _G.CharacterFrame, "TOPRIGHT", 6, 0)
					end
					UpdateAutoAbsorbButtonState()
				end)
				cfg:HookScript("OnHide", UpdateAutoAbsorbButtonState)
			end
			cfg.__EUI_DragLocked = true
		end

		if _G.CharacterFrame and _G.CharacterFrame:IsShown() and not (_G.PearkAtlasFrame and _G.PearkAtlasFrame:IsShown()) then
			if cfg.SetClampedToScreen then
				cfg:SetClampedToScreen(true)
			end
			cfg:ClearAllPoints()
			cfg:SetPoint("TOPLEFT", _G.CharacterFrame, "TOPRIGHT", 6, 0)
		end

		UpdateAutoAbsorbButtonState()
	end

	local function CloneTabTexture(btn, src, regionMap, customTex, isIcon)
		if not src then return nil end

		local layer = (src.GetDrawLayer and src:GetDrawLayer()) or "ARTWORK"
		local tex = btn:CreateTexture(nil, layer)

		if src.GetSize then
			local w, h = src:GetSize()
			if w and h and w > 0 and h > 0 then
				tex:SetSize(w, h)
			end
		end

		tex:ClearAllPoints()
		local numPoints = (src.GetNumPoints and src:GetNumPoints()) or 0
		if numPoints > 0 then
			for i = 1, numPoints do
				local p, rel, rp, x, y = src:GetPoint(i)
				if p then
					local targetRel = (rel and regionMap and regionMap[rel]) or btn
					tex:SetPoint(p, targetRel, rp or p, x or 0, y or 0)
				end
			end
		else
			tex:SetPoint("CENTER", btn, "CENTER", 0, 0)
		end

		if customTex then
			tex:SetTexture(customTex)
			if isIcon then
				if E and E.TexCoords then
					tex:SetTexCoord(unpack(E.TexCoords))
				else
					tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				end
			end
		else
			if src.GetTexture then
				tex:SetTexture(src:GetTexture())
			end
			if src.GetTexCoord then
				local ulx, uly, llx, lly, urx, ury, lrx, lry = src:GetTexCoord()
				if ulx ~= nil then
					tex:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
				end
			end
		end

		if src.GetBlendMode then
			local bm = src:GetBlendMode()
			if bm then tex:SetBlendMode(bm) end
		end
		if src.GetVertexColor then
			local r, g, b, a = src:GetVertexColor()
			if r ~= nil then tex:SetVertexColor(r, g, b, a or 1) end
		end
		if src.GetAlpha then
			tex:SetAlpha(src:GetAlpha() or 1)
		end

		if regionMap then
			regionMap[src] = tex
		end

		return tex
	end

	local function HookSidebarSibling(child, btn)
		if not child or child == btn or child.__EUI_AutoAbsorbCloseHooked then return end
		if child.HasScript and child:HasScript("OnClick") and child.HookScript then
			child:HookScript("OnClick", function()
				local cfg = _G.CustomAutoAbsorbCfg
				if cfg and cfg:IsShown() then
					cfg:Hide()
				end
			end)
			child.__EUI_AutoAbsorbCloseHooked = true
		end
	end

	local function CreateAutoAbsorbButton()
		local anchor = _G.PaperDollSidebarTab3
		if not anchor then return end

		local parent = anchor:GetParent() or _G.PaperDollSidebarTabs or _G.PaperDollFrame
		if not parent then return end

		local btn = _G.EUI_CharacterAutoAbsorbButton
		if not btn then
			btn = CreateFrame("Button", "EUI_CharacterAutoAbsorbButton", parent)
			btn:RegisterForClicks("LeftButtonUp")

			local w, h = anchor:GetSize()
			if w and w > 0 and h and h > 0 then
				btn:SetSize(w, h)
			else
				btn:SetSize(33, 35)
			end

			if anchor.TabBg or anchor.Icon then
				local regionMap = {}
				btn.TabBg = CloneTabTexture(btn, anchor.TabBg, regionMap)
				btn.Icon = CloneTabTexture(btn, anchor.Icon, regionMap, "Interface\\Icons\\Trade_Engineering", true)
				btn.Hider = CloneTabTexture(btn, anchor.Hider, regionMap)
				btn.Hl = CloneTabTexture(btn, anchor.Hl, regionMap)
				btn.HlW = CloneTabTexture(btn, anchor.HlW, regionMap)
			else
				if btn.SetTemplate then btn:SetTemplate("Default") end
				if btn.StyleButton then btn:StyleButton() end
				local icon = btn:CreateTexture(nil, "ARTWORK")
				icon:SetTexture("Interface\\Icons\\Trade_Engineering")
				icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				icon:SetSize(25, 25)
				icon:SetPoint("CENTER", btn, "CENTER", 0, 0)
				btn.Icon = icon
			end

			btn:SetScript("OnClick", function()
				local cfg = _G.CustomAutoAbsorbCfg
				if cfg and cfg:IsShown() then
					if PlaySound then
						PlaySound("igMainMenuOptionCheckBoxOff")
					end
					cfg:Hide()
					UpdateAutoAbsorbButtonState()
					return
				end

				if PlaySound then
					PlaySound("igMainMenuOptionCheckBoxOn")
				end

				if _G.SlashCmdList and _G.SlashCmdList.AUTOABSORB then
					_G.SlashCmdList.AUTOABSORB("")
				elseif _G.PearkAutoAbsorbButton and _G.PearkAutoAbsorbButton.Click then
					_G.PearkAutoAbsorbButton:Click()
				elseif cfg and _G.ToggleFrame then
					_G.ToggleFrame(cfg)
				end

				SetupAutoAbsorbConfigFrame(_G.CustomAutoAbsorbCfg)
			end)

			btn:SetScript("OnEnter", function(self)
				if not _G.GameTooltip then return end
				_G.GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				_G.GameTooltip:SetText("Авто-поглощение", 1, 0.82, 0)
				_G.GameTooltip:AddLine("Открыть настройки авто-поглощения (/autoabsorb).", 1, 1, 1, true)
				_G.GameTooltip:Show()
			end)

			btn:SetScript("OnLeave", function()
				if _G.GameTooltip then
					_G.GameTooltip:Hide()
				end
			end)
		end

		local w, h = anchor:GetSize()
		if w and w > 0 and h and h > 0 then
			btn:SetSize(w, h)
		end

		btn:SetFrameStrata(anchor:GetFrameStrata() or "MEDIUM")
		btn:SetFrameLevel(anchor:GetFrameLevel() or ((parent:GetFrameLevel() or 1) + 1))

		btn:ClearAllPoints()
		btn:SetPoint("RIGHT", anchor, "LEFT", -3, 0)
		btn:Show()

		if not btn.__EUI_SiblingsHooked then
			for _, child in ipairs({ parent:GetChildren() }) do
				HookSidebarSibling(child, btn)
			end
			for i = 1, 6 do
				HookSidebarSibling(_G["PaperDollSidebarTab"..i], btn)
			end
			btn.__EUI_SiblingsHooked = true
		end

		UpdateAutoAbsorbButtonState()
	end

	CreateAutoAbsorbButton()
	if _G.PaperDollFrame and _G.PaperDollFrame.HookScript then
		_G.PaperDollFrame:HookScript("OnShow", CreateAutoAbsorbButton)
		_G.PaperDollFrame:HookScript("OnHide", HideAutoAbsorbIfCharacterOnly)
	end
	if _G.CharacterFrame_ShowSubFrame then
		hooksecurefunc("CharacterFrame_ShowSubFrame", function(frameName)
			if frameName == "PaperDollFrame" then
				CreateAutoAbsorbButton()
			else
				HideAutoAbsorbIfCharacterOnly()
			end
		end)
	end

	-- Растягиваем узкие вкладки CharacterFrame (Репутация, Навыки, Валюта, Бонусы) ровно до правого края кнопки «Бонусы»
	do
		local baseNarrowW = nil

		local function GetTabsSpanWidth()
			local cf = _G.CharacterFrame
			if not cf then return nil end
			local left = cf:GetLeft()
			if not left then return nil end
			local maxRight = nil
			local maxTabs = (_G.CHARACTERFRAME_SUBFRAMES and #_G.CHARACTERFRAME_SUBFRAMES) or 6
			if maxTabs < 6 then maxTabs = 6 end
			for i = 1, maxTabs do
				local tab = _G["CharacterFrameTab"..i]
				if tab and tab:IsShown() then
					local r = (tab.backdrop and tab.backdrop:GetRight()) or tab:GetRight()
					if r and (not maxRight or r > maxRight) then
						maxRight = r
					end
				end
			end
			if maxRight and maxRight > left then
				return floor(maxRight - left + 0.5)
			end
			return nil
		end

		local function WidenByDelta(obj, delta)
			if not obj or not obj.GetWidth or not obj.SetWidth then return end
			if not obj.__elvOrigW then
				local w = obj:GetWidth()
				if w and w > 0 then
					obj.__elvOrigW = w
				else
					return
				end
			end
			obj.__elvTargetDelta = delta
			obj.__elvSettingW = true
			obj:SetWidth(obj.__elvOrigW + delta)
			obj.__elvSettingW = nil
			if not obj.__elvSetWidthHooked and hooksecurefunc then
				obj.__elvSetWidthHooked = true
				if type(obj.SetWidth) == "function" then
					hooksecurefunc(obj, "SetWidth", function(self, w)
						if self.__elvSettingW then return end
						local d = self.__elvTargetDelta
						if d and d > 0 and w and self.__elvOrigW and math_abs(w - self.__elvOrigW) < 4 then
							self.__elvSettingW = true
							self:SetWidth(w + d)
							self.__elvSettingW = nil
						end
					end)
				end
				if type(obj.SetSize) == "function" then
					hooksecurefunc(obj, "SetSize", function(self, w)
						if self.__elvSettingW then return end
						local d = self.__elvTargetDelta
						if d and d > 0 and w and self.__elvOrigW and math_abs(w - self.__elvOrigW) < 4 then
							self.__elvSettingW = true
							self:SetWidth(w + d)
							self.__elvSettingW = nil
						end
					end)
				end
			end
		end

		local function ShiftPointX(obj, dx)
			if not obj or not obj.GetNumPoints or obj:GetNumPoints() ~= 1 then return end
			if not obj.__elvOrigPt then
				local p, rel, rp, x, y = obj:GetPoint(1)
				if p then
					obj.__elvOrigPt = { p, rel, rp, x or 0, y or 0 }
				else
					return
				end
			end
			local pt = obj.__elvOrigPt
			obj:ClearAllPoints()
			obj:SetPoint(pt[1], pt[2], pt[3], pt[4] + dx, pt[5])
		end

		local function FitReputation(delta)
			if not _G.ReputationFrame or not _G.ReputationFrame:IsShown() then return end
			local sf = _G.ReputationListScrollFrame
			if sf then WidenByDelta(sf, delta) end
			if _G.ReputationFrameStandingLabel then
				ShiftPointX(_G.ReputationFrameStandingLabel, delta)
			end
			local num = _G.NUM_FACTIONS_DISPLAYED or 15
			for i = 1, num do
				local row = _G["ReputationBar"..i]
				if row then
					WidenByDelta(row, delta)
					local name = _G["ReputationBar"..i.."FactionName"]
					if name then WidenByDelta(name, delta) end
				end
			end
		end

		local function FitSkills(delta)
			if not _G.SkillFrame or not _G.SkillFrame:IsShown() then return end
			if _G.SkillListScrollFrame then WidenByDelta(_G.SkillListScrollFrame, delta) end
			if _G.SkillDetailScrollFrame then WidenByDelta(_G.SkillDetailScrollFrame, delta) end
			if _G.SkillDetailScrollChildFrame then WidenByDelta(_G.SkillDetailScrollChildFrame, delta) end
			if _G.SkillDetailStatusBar then WidenByDelta(_G.SkillDetailStatusBar, delta) end
			if _G.SkillDetailDescriptionText then WidenByDelta(_G.SkillDetailDescriptionText, delta) end
			local num = _G.SKILLS_TO_DISPLAY or 12
			for i = 1, num do
				local rank = _G["SkillRankFrame"..i]
				if rank then WidenByDelta(rank, delta) end
				local hdr = _G["SkillTypeLabel"..i]
				if hdr then WidenByDelta(hdr, delta) end
			end
		end

		local function FitTokens(delta)
			if not _G.TokenFrame or not _G.TokenFrame:IsShown() then return end
			local container = _G.TokenFrameContainer
			if container then
				WidenByDelta(container, delta)
				if container.scrollChild then
					WidenByDelta(container.scrollChild, delta)
				end
				if container.buttons then
					for _, btn in ipairs(container.buttons) do
						WidenByDelta(btn, delta)
					end
				end
			end
			for i = 1, 30 do
				local btn = _G["TokenFrameContainerButton"..i]
				if btn then WidenByDelta(btn, delta) end
			end
		end

		local KNOWN_SUBFRAMES = {
			PaperDollFrame = true,
			PetPaperDollFrame = true,
			ReputationFrame = true,
			SkillFrame = true,
			TokenFrame = true,
		}

		local function HasRightRelativeAnchor(obj)
			local np = obj and obj.GetNumPoints and obj:GetNumPoints() or 0
			for idx = 1, np do
				local _, _, rp = obj:GetPoint(idx)
				if rp and rp:find("RIGHT", 1, true) then return true end
			end
			return false
		end

		local function FixFixedRightPoints(obj, delta)
			if not obj or not obj.GetNumPoints or not obj.GetPoint then return false end
			local np = obj:GetNumPoints()
			if np < 1 then return false end
			if not obj.__elvOrigPts then
				local hasFixedRight = false
				local pts = {}
				for idx = 1, np do
					local p, rel, rp, x, y = obj:GetPoint(idx)
					pts[idx] = { p, rel, rp, x or 0, y or 0 }
					if p and rp and p:find("RIGHT", 1, true) and rp:find("LEFT", 1, true) and (x or 0) >= 180 then
						hasFixedRight = true
					end
				end
				if not hasFixedRight then return false end
				obj.__elvOrigPts = pts
			end
			obj:ClearAllPoints()
			for idx = 1, #obj.__elvOrigPts do
				local pt = obj.__elvOrigPts[idx]
				local nx = pt[4]
				if pt[1] and pt[3] and pt[1]:find("RIGHT", 1, true) and pt[3]:find("LEFT", 1, true) and pt[4] >= 180 then
					nx = pt[4] + delta
				end
				obj:SetPoint(pt[1], pt[2], pt[3], nx, pt[5])
			end
			return true
		end

		local function StretchRowColumns(row, origW, delta)
			if not row or not row.GetNumRegions then return end
			local half = floor(delta * 0.5)
			for r = 1, row:GetNumRegions() do
				local reg = select(r, row:GetRegions())
				if reg and reg.IsObjectType then
					if reg:IsObjectType("FontString") and reg.GetNumPoints and reg:GetNumPoints() == 1 then
						local p, rel, rp, x, y = reg:GetPoint(1)
						if p and (p == "LEFT" or p == "TOPLEFT" or p == "BOTTOMLEFT") then
							local origX = (reg.__elvOrigPt and reg.__elvOrigPt[4]) or x or 0
							if origX >= origW * 0.58 then
								ShiftPointX(reg, delta)
							elseif origX >= origW * 0.34 then
								ShiftPointX(reg, half)
							end
						end
					elseif reg:IsObjectType("Texture") then
						if not FixFixedRightPoints(reg, delta) and not HasRightRelativeAnchor(reg) then
							local rw = reg.__elvOrigW or (reg:GetWidth() or 0)
							if rw >= origW - 40 and rw <= origW + 24 then
								WidenByDelta(reg, delta)
							end
						end
					end
				end
			end
		end

		local function StretchCustomTree(frame, delta, origBaseW, depth, onShowCb)
			if not frame or depth > 12 then return end
			local maxOrigW = math_max(origBaseW or 338, baseNarrowW or 338) + 32

			-- Расширяем все фиксированные полоски/подложки строк и разделители (в том числе с TOPLEFT+TOPRIGHT-от-LEFT)
			local sbTex = frame.IsObjectType and frame:IsObjectType("StatusBar") and frame.GetStatusBarTexture and frame:GetStatusBarTexture() or nil
			if frame.GetNumRegions then
				for r = 1, frame:GetNumRegions() do
					local reg = select(r, frame:GetRegions())
					if reg and reg ~= sbTex and reg.IsObjectType and reg:IsObjectType("Texture") then
						if not FixFixedRightPoints(reg, delta) and not HasRightRelativeAnchor(reg) then
							local rw = reg.__elvOrigW or (reg:GetWidth() or 0)
							if rw >= 180 and rw <= maxOrigW then
								WidenByDelta(reg, delta)
							end
						end
					end
				end
			end

			local seen = {}
			local function VisitChild(child)
				if not child or seen[child] then return end
				seen[child] = true

				if onShowCb and child.HookScript and not child.__elvCustomWidthHooked then
					child.__elvCustomWidthHooked = true
					child:HookScript("OnShow", onShowCb)
					if child.HasScript and child:HasScript("OnClick") then
						child:HookScript("OnClick", onShowCb)
					end
				end

				local origCW = child.__elvOrigW or (child:GetWidth() or 0)
				local fixedPt = FixFixedRightPoints(child, delta)
				local noRight = not fixedPt and not HasRightRelativeAnchor(child)
				local cw = origCW
				local ch = child:GetHeight() or 0

				if fixedPt then
					if not child.__elvOrigW and origCW > 0 then
						child.__elvOrigW = origCW
					end
					if ch > 0 and ch <= 36 and cw >= 180 then
						StretchRowColumns(child, cw, delta)
					end
				elseif noRight and cw >= 180 and cw <= maxOrigW then
					local origRowW = cw
					WidenByDelta(child, delta)
					if ch > 0 and ch <= 36 then
						StretchRowColumns(child, origRowW, delta)
					end
				elseif child.IsObjectType and child:IsObjectType("StatusBar") and noRight and cw >= 160 and cw <= maxOrigW then
					WidenByDelta(child, delta)
				end

				StretchCustomTree(child, delta, origBaseW, depth + 1, onShowCb)
			end

			local numC = frame.GetNumChildren and frame:GetNumChildren() or 0
			for i = 1, numC do
				VisitChild(select(i, frame:GetChildren()))
			end
			if frame.GetScrollChild then
				local sc = frame:GetScrollChild()
				if sc then VisitChild(sc) end
			end
		end

		local function FixShortRowVisuals(frame, subLeft, subRight, subTop, delta, maxOrigW, depth, passMode)
			if not frame or depth > 12 then return end
			-- Внутренний правый край панели Paragon (левее золотой рамки, симметрично левому отступу)
			local targetRight = subRight - 14

			local function ShiftRightEdgeBy(obj, dx)
				local np = obj.GetNumPoints and obj:GetNumPoints() or 0
				local hasLeft, hasRight = false, false
				local pts = {}
				for idx = 1, np do
					local p, rel, rp, x, y = obj:GetPoint(idx)
					pts[idx] = { p, rel, rp, x or 0, y or 0 }
					if p and p:find("LEFT", 1, true) then hasLeft = true end
					if p and p:find("RIGHT", 1, true) then hasRight = true end
				end
				if hasRight and np > 0 then
					obj:ClearAllPoints()
					for idx = 1, #pts do
						local pt = pts[idx]
						local nx = pt[4]
						if pt[1] and pt[1]:find("RIGHT", 1, true) then
							nx = pt[4] + dx
						end
						obj:SetPoint(pt[1], pt[2], pt[3], nx, pt[5])
					end
					if not hasLeft and obj.GetWidth and obj.SetWidth then
						local curW = obj:GetWidth() or 0
						if curW + dx > 20 then
							obj.__elvSettingW = true
							obj:SetWidth(curW + dx)
							obj.__elvSettingW = nil
						end
					end
				elseif obj.GetWidth and obj.SetWidth then
					local curW = obj:GetWidth() or 0
					if curW + dx > 20 then
						obj.__elvSettingW = true
						obj:SetWidth(curW + dx)
						obj.__elvSettingW = nil
					end
				end
			end

			local function MaybeExtendObj(obj)
				if not obj or not obj.GetLeft or not obj.GetRight or not obj.GetTop or not obj.GetBottom then return false end
				if obj.IsShown and not obj:IsShown() then return false end
				if obj.IsObjectType and obj:IsObjectType("FontString") then return false end

				local ol, or_, ot, ob = obj:GetLeft(), obj:GetRight(), obj:GetTop(), obj:GetBottom()
				if not (ol and or_ and ot and ob) then return false end
				-- Не трогаем верхнюю шапку окна (кнопки «Поглощение» / «Paragon» / подвкладки)
				if subTop and (subTop - ot) < 65 then return false end

				local ow = or_ - ol
				local oh = ot - ob
				local gapR = subRight - or_
				local gapL = ol - subLeft

				if passMode == "edge" then
					-- Не трогаем строку 5 сопротивлений (где 5 слотов или текст «0/50»)
					if frame.GetNumChildren and frame:GetNumChildren() >= 5 then return false end
					if frame.GetNumRegions then
						for rr = 1, frame:GetNumRegions() do
							local rg = select(rr, frame:GetRegions())
							if rg and rg.IsObjectType and rg:IsObjectType("FontString") then
								local t = rg.GetText and rg:GetText() or ""
								if t:find("%d+/%d+") then return false end
							end
						end
					end
					if ow >= 1 and ow <= 6 and oh >= 10 and oh <= 26 and oh >= (ow * 2.5)
						and gapL >= 240
						and gapR >= (delta - 12) and gapR <= (delta + 36)
						and obj.IsObjectType and obj:IsObjectType("Texture") then
						-- Проход 1: сдвигаем саму правую вертикальную границу заголовка на targetRight
						local need = math_max(0, floor(targetRight - or_ + 0.5))
						if need < 8 then return false end
						local np = obj.GetNumPoints and obj:GetNumPoints() or 0
						if not obj.__elvEdgeOrigPts and np > 0 then
							local pts = {}
							for idx = 1, np do
								local p, rel, rp, x, y = obj:GetPoint(idx)
								pts[idx] = { p, rel, rp, x or 0, y or 0 }
							end
							obj.__elvEdgeOrigPts = pts
						end
						if obj.__elvEdgeOrigPts then
							obj:ClearAllPoints()
							for idx = 1, #obj.__elvEdgeOrigPts do
								local pt = obj.__elvEdgeOrigPts[idx]
								obj:SetPoint(pt[1], pt[2], pt[3], pt[4] + need, pt[5])
							end
						end
						return true
					end
					return false
				end

				-- Проход 2: выравниваем широкие полосы ровно по targetRight (и дотягиваем короткие, и подрезаем вылезшие на золотую рамку)
				if ow >= 180 and oh >= 1 and oh <= 36 and gapL >= -4 and gapL <= 40 then
					if ow <= maxOrigW and gapR >= (delta - 12) and gapR <= (delta + 40) then
						local need = floor(targetRight - or_ + 0.5)
						if need >= 4 then
							ShiftRightEdgeBy(obj, need)
							return true
						end
					elseif or_ > (targetRight + 1) then
						local excess = floor(or_ - targetRight + 0.5)
						if excess >= 2 and excess <= 120 then
							ShiftRightEdgeBy(obj, -excess)
							return true
						end
					end
				end
				return false
			end

			local sbTex = frame.IsObjectType and frame:IsObjectType("StatusBar") and frame.GetStatusBarTexture and frame:GetStatusBarTexture() or nil
			if frame.GetNumRegions then
				for r = 1, frame:GetNumRegions() do
					local reg = select(r, frame:GetRegions())
					if reg ~= sbTex then
						MaybeExtendObj(reg)
					end
				end
			end

			local seen = {}
			local function Visit(child)
				if not child or seen[child] then return end
				seen[child] = true
				local extended = MaybeExtendObj(child)
				if not extended then
					FixShortRowVisuals(child, subLeft, subRight, subTop, delta, maxOrigW, depth + 1, passMode)
				end
			end
			local numC = frame.GetNumChildren and frame:GetNumChildren() or 0
			for i = 1, numC do
				Visit(select(i, frame:GetChildren()))
			end
			if frame.GetScrollChild then
				local sc = frame:GetScrollChild()
				if sc then Visit(sc) end
			end
		end

		local ScheduleWidthSync
		local function FitCustomSubframes(targetW, delta, geoPass)
			if not _G.CHARACTERFRAME_SUBFRAMES then return end
			for i = 1, #_G.CHARACTERFRAME_SUBFRAMES do
				local name = _G.CHARACTERFRAME_SUBFRAMES[i]
				if name and not KNOWN_SUBFRAMES[name] then
					local sub = _G[name]
					if sub and sub:IsShown() then
						if not sub.__elvOrigW then
							sub.__elvOrigW = sub:GetWidth() or baseNarrowW or 338
						end
						sub:SetWidth(targetW)
						StretchCustomTree(sub, delta, sub.__elvOrigW, 1, ScheduleWidthSync)
						local cf = _G.CharacterFrame
						local sl = (cf and cf:GetLeft()) or sub:GetLeft()
						local sr = (cf and cf:GetRight()) or sub:GetRight()
						local st = (cf and cf:GetTop()) or sub:GetTop()
						if sl and sr and (sr - sl) >= (targetW - 4) then
							local maxOrigW = math_max(sub.__elvOrigW or 338, baseNarrowW or 338) + 32
							if geoPass == 0 then
								-- Если окно уже на нужной ширине — дотягиваем синхронно на 0-м кадре, без видимого скачка
								FixShortRowVisuals(sub, sl, sr, st, delta, maxOrigW, 1, "edge")
							elseif geoPass == 1 then
								FixShortRowVisuals(sub, sl, sr, st, delta, maxOrigW, 1, "edge")
							elseif geoPass and geoPass >= 2 then
								FixShortRowVisuals(sub, sl, sr, st, delta, maxOrigW, 1, "wide")
							end
						end
					end
				end
			end
		end

		local function SyncCharacterFrameWidth(geoPass)
			local cf = _G.CharacterFrame
			if not cf or not cf:IsShown() then return end
			if _G.PaperDollFrame and _G.PaperDollFrame:IsShown() then return end

			local minW = GetTabsSpanWidth()
			if not minW or minW < 340 then return end

			local curW = cf:GetWidth() or 0
			if not baseNarrowW and curW > 200 and curW < minW then
				baseNarrowW = floor(curW + 0.5)
			end
			local refW = baseNarrowW or 338
			local delta = math_max(0, minW - refW)

			if curW < minW - 0.5 then
				cf.__elvSettingWidth = true
				cf:SetWidth(minW)
				cf.__elvSettingWidth = nil
			end

			if delta > 0 then
				FitReputation(delta)
				FitSkills(delta)
				FitTokens(delta)
				FitCustomSubframes(minW, delta, geoPass or 0)
			end
		end

		local widthDefer = CreateFrame("Frame")
		widthDefer.pass = 0
		widthDefer:Hide()
		widthDefer:SetScript("OnUpdate", function(self)
			local p = (self.pass or 0) + 1
			self.pass = p
			SyncCharacterFrameWidth(p)
			if p >= 2 then
				self.pass = 0
				self:Hide()
			end
		end)
		ScheduleWidthSync = function()
			SyncCharacterFrameWidth(0)
			widthDefer.pass = 0
			widthDefer:Show()
		end

		if _G.CharacterFrame then
			if not _G.CharacterFrame.__elvWidthHooked then
				_G.CharacterFrame.__elvWidthHooked = true
				local function EnforceMinNarrowWidth(self, w)
					if self.__elvSettingWidth or not self:IsShown() then return end
					if _G.PaperDollFrame and _G.PaperDollFrame:IsShown() then return end
					local minW = GetTabsSpanWidth()
					if minW and w and w < minW - 0.5 then
						if not baseNarrowW and w > 200 then
							baseNarrowW = floor(w + 0.5)
						end
						self.__elvSettingWidth = true
						self:SetWidth(minW)
						self.__elvSettingWidth = nil
					end
				end
				hooksecurefunc(_G.CharacterFrame, "SetWidth", EnforceMinNarrowWidth)
				if type(_G.CharacterFrame.SetSize) == "function" then
					hooksecurefunc(_G.CharacterFrame, "SetSize", EnforceMinNarrowWidth)
				end
			end
			_G.CharacterFrame:HookScript("OnShow", ScheduleWidthSync)
		end

		-- Мгновенно синхронизируем ширину при показе любой узкой подвкладки до отрисовки кадра
		for _, subName in ipairs({ "ReputationFrame", "SkillFrame", "TokenFrame" }) do
			local sf = _G[subName]
			if sf and sf.HookScript and not sf.__elvWidthShowHooked then
				sf.__elvWidthShowHooked = true
				sf:HookScript("OnShow", ScheduleWidthSync)
			end
		end
		if _G.CHARACTERFRAME_SUBFRAMES then
			for i = 1, #_G.CHARACTERFRAME_SUBFRAMES do
				local name = _G.CHARACTERFRAME_SUBFRAMES[i]
				if name and not KNOWN_SUBFRAMES[name] then
					local sub = _G[name]
					if sub and sub.HookScript and not sub.__elvWidthShowHooked then
						sub.__elvWidthShowHooked = true
						sub:HookScript("OnShow", ScheduleWidthSync)
					end
				end
			end
		end

		for _, fn in ipairs({
			"CharacterFrame_ShowSubFrame",
			"CharacterFrame_Collapse",
			"CharacterFrame_UpdatePortrait",
			"ReputationFrame_Update",
			"SkillFrame_UpdateSkills",
			"TokenFrame_Update",
		}) do
			if type(_G[fn]) == "function" then
				hooksecurefunc(fn, ScheduleWidthSync)
			end
		end
	end

end

local function EUI_ApplyCharacterDecor()
	if CharacterFrame and CharacterFrame:IsShown() and _G.EUI_UpdateAllSlots then
		_G.EUI_UpdateAllSlots()
	end
end

if CharacterFrame and CharacterFrame.HookScript then
	CharacterFrame:HookScript("OnShow", EUI_ApplyCharacterDecor)
end
if hooksecurefunc then
	hooksecurefunc("PaperDollFrame_UpdateStats", EUI_ApplyCharacterDecor)
	hooksecurefunc("PaperDollItemSlotButton_Update", EUI_ApplyCharacterDecor)
end

S:AddCallback("Skin_Character", LoadSkin)