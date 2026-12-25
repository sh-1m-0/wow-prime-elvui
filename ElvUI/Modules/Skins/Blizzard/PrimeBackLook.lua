local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")
local PS = S and S.PrimeSkin
if not PS then return end

--Lua functions
local _G = _G
local ipairs, select, unpack = ipairs, select, unpack
local find = string.find

--WoW API
local CreateFrame = CreateFrame

local function SkinBackAtlasButton(btn, isPrimary)
	if not btn or btn._elvPrimeToggleBtn then return end
	if btn.GetNumRegions then
		for i = 1, btn:GetNumRegions() do
			local r = select(i, btn:GetRegions())
			if r and r:IsObjectType("Texture") then
				local tl = PS.TexLower(r)
				if tl == "" or find(tl, PS.ATLAS_TEX_MATCH, 1, true) then
					PS.KillTexture(r)
				end
			end
		end
	end
	PS.SkinPrimeButton(btn, isPrimary)
end

local function SkinBackSearchBox(eb)
	if not eb or eb._elvBackSearch then return end
	eb._elvBackSearch = true
	local borders = {}
	for i = 1, eb:GetNumRegions() do
		local r = select(i, eb:GetRegions())
		if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "white8x8", 1, true) then
			local layer = r:GetDrawLayer()
			if layer == "BACKGROUND" then
				r:SetVertexColor(unpack(PS.COL_BAR_BG))
			elseif layer == "BORDER" then
				r:SetVertexColor(0.28, 0.28, 0.28, 0.90)
				borders[#borders + 1] = r
			end
		end
	end
	eb:HookScript("OnEditFocusGained", function()
		for _, b in ipairs(borders) do b:SetVertexColor(1, 0.82, 0, 0.95) end
	end)
	eb:HookScript("OnEditFocusLost", function()
		for _, b in ipairs(borders) do b:SetVertexColor(0.28, 0.28, 0.28, 0.90) end
	end)
end

local function SkinBackSlider(slider)
	if not slider or slider._elvBackSlider then return end
	slider._elvBackSlider = true
	for i = 1, slider:GetNumRegions() do
		local r = select(i, slider:GetRegions())
		if r and r:IsObjectType("Texture") then
			local tl = PS.TexLower(r)
			if find(tl, "white8x8", 1, true) then
				if r:GetDrawLayer() == "BACKGROUND" then
					r:SetVertexColor(unpack(PS.COL_BAR_BG))
				else
					r:SetVertexColor(0.26, 0.26, 0.26, 0.90)
				end
			elseif find(tl, "scrollbar-knob", 1, true) then
				r:SetTexture(E.media.blankTex)
				r:SetVertexColor(0.85, 0.68, 0.22, 0.85)
				r:SetSize(8, 22)
			end
		end
	end
end

local function SkinBackRow(row)
	if not row or row._elvBackRow then return end
	row._elvBackRow = true

	-- Mute native WHITE8X8 border/bg on the row and apply clean ElvUI card
	for i = 1, row:GetNumRegions() do
		local r = select(i, row:GetRegions())
		if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "white8x8", 1, true) then
			PS.KillTexture(r)
		end
	end
	row:SetTemplate("Default")
	row:SetBackdropColor(unpack(PS.COL_CARD_BG))
	row:SetBackdropBorderColor(0.26, 0.26, 0.26, 0.90)
	row:HookScript("OnEnter", function(self)
		self:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
		self:SetBackdropBorderColor(0.85, 0.68, 0.22, 0.85)
	end)
	row:HookScript("OnLeave", function(self)
		self:SetBackdropColor(unpack(PS.COL_CARD_BG))
		self:SetBackdropBorderColor(0.26, 0.26, 0.26, 0.90)
	end)

	for i = 1, row:GetNumChildren() do
		local c = select(i, row:GetChildren())
		if c and c.GetObjectType then
			local ot = c:GetObjectType()
			local w, h = c:GetSize()
			if ot == "Frame" and w >= 28 and w <= 40 and h >= 28 and h <= 40 then
				-- Icon slot (34x34)
				for rIdx = 1, c:GetNumRegions() do
					local r = select(rIdx, c:GetRegions())
					if r and r:IsObjectType("Texture") then
						local tl = PS.TexLower(r)
						if r:GetDrawLayer() == "ARTWORK" then
							r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
						elseif find(tl, "white8x8", 1, true) then
							if r:GetDrawLayer() == "BACKGROUND" then
								r:SetVertexColor(0.05, 0.05, 0.05, 0.95)
							elseif r:GetDrawLayer() == "OVERLAY" then
								r:SetVertexColor(0.28, 0.28, 0.28, 0.90)
							end
						end
					end
				end
			elseif ot == "Button" and w >= 60 and PS.HasAtlasTexture(c) then
				-- Equip / Unequip button (76x22)
				SkinBackAtlasButton(c, false)
			end
		end
	end
end

local function SkinPrimeBackLookFrame(frame)
	if not frame or not PS.SkinsEnabled() then return end
	if frame._elvBackLookSkinned then return end
	frame._elvBackLookSkinned = true

	PS.StripBackdropTextures(frame)
	frame:SetTemplate("Transparent")
	PS.CreateHeaderStrip(frame, 54)

	local tabBtns = {}

	for i = 1, frame:GetNumChildren() do
		local c = select(i, frame:GetChildren())
		if c and c.GetObjectType then
			local ot = c:GetObjectType()
			local w, h = c:GetSize()

			if ot == "Button" then
				local _, txt = PS.GetButtonLabelFS(c)
				txt = txt or ""
				if txt == "" and w >= 20 and w <= 34 and h >= 20 and h <= 34 then
					PS.SkinCloseBtn(c, frame, -8, -8)
				elseif txt == "Крылья" or txt == "Рюкзаки" or txt == "Все" then
					SkinBackAtlasButton(c, false)
					PS.AddActiveBar(c)
					tabBtns[#tabBtns + 1] = c
				elseif PS.HasAtlasTexture(c) then
					-- Bottom "Снять облик" button
					SkinBackAtlasButton(c, false)
				end
			elseif ot == "EditBox" then
				SkinBackSearchBox(c)
			elseif ot == "Frame" and w >= 300 and h >= 180 then
				-- List container (376x250)
				for j = 1, c:GetNumChildren() do
					local sub = select(j, c:GetChildren())
					if sub and sub.GetObjectType then
						local sot = sub:GetObjectType()
						if sot == "Slider" then
							SkinBackSlider(sub)
						elseif sot == "Button" and (sub:GetWidth() or 0) >= 300 then
							SkinBackRow(sub)
						end
					end
				end
			end
		end
	end

	if #tabBtns > 0 then
		local function SyncTabs(active)
			for _, tb in ipairs(tabBtns) do
				PS.SetPrimeToggleState(tb, tb == active)
			end
		end
		for _, tb in ipairs(tabBtns) do
			tb:HookScript("OnClick", function(self)
				SyncTabs(self)
			end)
		end
		-- Default tab is "Все" (3rd tab)
		SyncTabs(tabBtns[#tabBtns])
	end
end

local function LoadSkin()
	if not PS.IsEnabled("primeBackLook") then return end
	local done = false

	local function TrySkin()
		if not done and _G.PrimeBackLookFrame then
			SkinPrimeBackLookFrame(_G.PrimeBackLookFrame)
			done = true
		end
		return done
	end

	if TrySkin() then return end

	local watcher = CreateFrame("Frame")
	local function Check()
		if TrySkin() then
			watcher:UnregisterAllEvents()
			watcher:SetScript("OnUpdate", nil)
			watcher:SetScript("OnEvent", nil)
			watcher:Hide()
		end
	end
	watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
	watcher:RegisterEvent("ADDON_LOADED")
	watcher:SetScript("OnEvent", Check)
	watcher:SetScript("OnUpdate", Check)
end

S:AddCallback("Prime_BackLook", LoadSkin)
