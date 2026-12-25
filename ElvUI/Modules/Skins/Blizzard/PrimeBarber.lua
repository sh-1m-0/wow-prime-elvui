local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local ipairs, select, unpack = ipairs, select, unpack
local floor = math.floor
local find = string.find

--WoW API / Variables
local IsAddOnLoaded = IsAddOnLoaded
local hooksecurefunc = hooksecurefunc

local function HidePrimeTextures(frame)
	if not frame or not frame.GetNumRegions then return end

	for i = 1, frame:GetNumRegions() do
		local region = select(i, frame:GetRegions())
		if region and region:IsObjectType("Texture") then
			local tex = region:GetTexture()
			if tex and (
				find(tex, "popup", 1, true)
				or find(tex, "plaque", 1, true)
				or find(tex, "btn_dark", 1, true)
				or find(tex, "btn_red", 1, true)
				or find(tex, "btn_hl", 1, true)
				or find(tex, "round", 1, true)
				or find(tex, "ring_thick", 1, true)
			) then
				region:SetTexture(nil)
				region:SetAlpha(0)
				region:Hide()
			end
		end
	end
end

local function ReplaceDividers(frame)
	if not frame or not frame.GetNumRegions then return end

	for i = 1, frame:GetNumRegions() do
		local region = select(i, frame:GetRegions())
		if region and region:IsObjectType("Texture") then
			local tex = region:GetTexture()
			if tex and find(tex, "divider", 1, true) then
				region:SetTexture(unpack(E.media.bordercolor))
				region:SetVertexColor(1, 1, 1, 0.8)
				region:Height(E.mult or 1)
			end
		end
	end
end

local function ButtonOnEnter(self)
	if self.IsEnabled and not self:IsEnabled() then return end
	S.SetModifiedBackdrop(self)
end

local function ButtonOnLeave(self)
	S.SetOriginalBackdrop(self)
end

local function SkinPrimeButton(btn)
	if not btn or btn.isSkinned then return end

	local isRed = false
	if btn.bg and btn.bg.parts then
		for _, part in ipairs(btn.bg.parts) do
			local tex = part and part.GetTexture and part:GetTexture()
			if tex and find(tex, "btn_red", 1, true) then
				isRed = true
				break
			end
		end
	end

	HidePrimeTextures(btn)
	btn:SetTemplate("Default", true)

	if isRed and btn.SetBackdropColor then
		if not btn.IsEnabled or btn:IsEnabled() then
			btn:SetBackdropColor(0.28, 0.1, 0.1, 0.9)
		end
		btn:HookScript("OnDisable", function(self)
			self:SetBackdropColor(unpack(E.media.backdropcolor))
		end)
		btn:HookScript("OnEnable", function(self)
			self:SetBackdropColor(0.28, 0.1, 0.1, 0.9)
		end)
	end

	if btn.ic then
		btn.ic:SetDrawLayer("OVERLAY")
	end

	btn:HookScript("OnEnter", ButtonOnEnter)
	btn:HookScript("OnLeave", ButtonOnLeave)

	btn.isSkinned = true
end

local function SkinChevronButton(btn, direction)
	if not btn or btn.isSkinned then return end

	btn:SetTemplate("Default", true)
	btn:Size(26, 30)

	if btn.t then
		btn.t:SetTexture(E.Media.Textures.ArrowUp)
		btn.t:Size(14, 14)
		btn.t:SetRotation(S.ArrowRotation[direction])
	end

	btn:HookScript("OnEnter", ButtonOnEnter)
	btn:HookScript("OnLeave", ButtonOnLeave)

	btn.isSkinned = true
end

local function SkinPlaqueBox(box)
	if not box or box.isSkinned then return end

	HidePrimeTextures(box)
	box:SetTemplate("Default", true)
	box:Height(30)

	box:HookScript("OnEnter", ButtonOnEnter)
	box:HookScript("OnLeave", ButtonOnLeave)

	box.isSkinned = true
end

local function SkinRotateButton(btn)
	if not btn or btn.isSkinned then return end

	HidePrimeTextures(btn)
	btn:SetTemplate("Default", true)
	btn:Size(34, 34)

	if btn.ic then
		btn.ic:Size(18, 18)
	end

	btn:HookScript("OnEnter", ButtonOnEnter)
	btn:HookScript("OnLeave", ButtonOnLeave)

	btn.isSkinned = true
end

local function SkinGenderButton(btn)
	if not btn or btn.isSkinned then return end

	HidePrimeTextures(btn)
	if btn.glow then
		btn.glow:SetTexture(nil)
		btn.glow:SetAlpha(0)
	end

	btn:SetTemplate("Default", true)

	if btn.ic then
		btn.ic:SetInside(btn, 4, 4)
	end

	btn:HookScript("OnEnter", ButtonOnEnter)

	btn.isSkinned = true
end

local function SkinPopCell(cell)
	if not cell or cell.isSkinned then return end

	HidePrimeTextures(cell)

	if cell.glow then
		cell.glow:SetTexture(nil)
		cell.glow:SetAlpha(0)
	end
	if cell.shine then
		cell.shine:SetTexture(nil)
		cell.shine:SetAlpha(0)
	end
	if cell.ring then
		cell.ring:SetTexture(nil)
		cell.ring:SetAlpha(0)
	end

	cell:SetTemplate("Default", true)

	if cell.sw then
		cell.sw:SetTexture(E.media.blankTex)
		cell.sw:SetInside(cell, 2, 2)
	end
	if cell.lock then
		cell.lock:SetDrawLayer("OVERLAY", 7)
	end

	cell:HookScript("OnEnter", ButtonOnEnter)
	cell:HookScript("OnLeave", function(self)
		if self.sel then
			self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
		else
			S.SetOriginalBackdrop(self)
		end
	end)

	cell.isSkinned = true
end

local function UpdatePopWidgets(pop)
	if not pop then return end

	for i = 1, pop:GetNumChildren() do
		local child = select(i, pop:GetChildren())
		if child and child:IsObjectType("Button") then
			if child.plate and child.sw and child.glow then
				SkinPopCell(child)
				if child:IsShown() then
					if child.kind == "swatch" and child.sw then
						child.sw:SetTexture(E.media.blankTex)
						child.sw:SetInside(child, 2, 2)
					end
					if child.sel then
						child:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
					else
						child:SetBackdropBorderColor(unpack(E.media.bordercolor))
					end
				end
			elseif child.bg and child.hl and child.t then
				SkinPrimeButton(child)
			end
		end
	end
end

local function UpdateGenderBorders(gen, B)
	if not gen or not B then return end
	local curSex = B.st and B.st.sex

	for i = 1, gen:GetNumChildren() do
		local btn = select(i, gen:GetChildren())
		if btn and btn.sex ~= nil then
			if curSex == btn.sex then
				btn:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
			else
				btn:SetBackdropBorderColor(unpack(E.media.bordercolor))
			end
		end
	end
end

S:AddCallbackForAddon("PrimeBarber", "Skin_PrimeBarber", function()
	if not E.private.skins.blizzard.enable or not E.private.skins.blizzard.barber then return end
	if E.private.skins.prime and (E.private.skins.prime.enable == false or E.private.skins.prime.primeBarber == false) then return end

	local R = _G.PrimeBarberRoot
	local B = _G.PrimeBarber
	if not R or not B then return end

	if B.On then
		B.On("FALLBACK", function()
			B.elvuiFallback = true
			if IsAddOnLoaded("Blizzard_BarbershopUI") and _G.BarberShopFrame and not _G.BarberShopFrame.backdrop then
				E.callbacks:Fire("Skin_Blizzard_BarbershopUI")
			end
		end)
		B.On("STATE", function()
			B.elvuiFallback = false
		end)
	end

	local popFrame, genFrame

	for i = 1, R:GetNumChildren() do
		local child = select(i, R:GetChildren())
		if child then
			local strata = child:GetFrameStrata()
			local level = child:GetFrameLevel()
			local width = floor((child:GetWidth() or 0) + 0.5)

			if strata == "TOOLTIP" then
				HidePrimeTextures(child)
				child:SetTemplate("Transparent")
			elseif strata == "DIALOG" then
				HidePrimeTextures(child)
				ReplaceDividers(child)
				child:SetTemplate("Transparent")

				for j = 1, child:GetNumChildren() do
					local sub = select(j, child:GetChildren())
					if sub then
						if sub:IsObjectType("EditBox") then
							HidePrimeTextures(sub)
							sub:SetTemplate("Default")
						elseif sub:IsObjectType("Button") and sub.bg and sub.hl and sub.t then
							SkinPrimeButton(sub)
						end
					end
				end
			elseif child:IsObjectType("Frame") and level == 50 then
				popFrame = child
				HidePrimeTextures(child)
				child:SetTemplate("Transparent")
			elseif child:IsObjectType("Frame") and level == 10 and width == 426 then
				ReplaceDividers(child)

				for j = 1, child:GetNumChildren() do
					local sub = select(j, child:GetChildren())
					if sub then
						if sub.prev and sub.box and sub.next then
							SkinChevronButton(sub.prev, "left")
							SkinPlaqueBox(sub.box)
							SkinChevronButton(sub.next, "right")

							if sub.sw then
								sub.sw:SetTexture(E.media.blankTex)
								sub.sw:Size(16, 16)
							end
							if sub.swr and sub.sw then
								sub.swr:SetTexture(E.media.blankTex)
								sub.swr:SetDrawLayer("BORDER")
								sub.swr:SetVertexColor(unpack(E.media.bordercolor))
								sub.swr:ClearAllPoints()
								sub.swr:Point("TOPLEFT", sub.sw, "TOPLEFT", -1, 1)
								sub.swr:Point("BOTTOMRIGHT", sub.sw, "BOTTOMRIGHT", 1, -1)
							end
						elseif sub:GetNumChildren() == 0 then
							HidePrimeTextures(sub)
							sub:SetTemplate("Transparent")
						else
							ReplaceDividers(sub)
							for k = 1, sub:GetNumChildren() do
								local box = select(k, sub:GetChildren())
								if box and box:IsObjectType("Button") then
									SkinPlaqueBox(box)
								end
							end
						end
					end
				end
			elseif child:IsObjectType("Frame") and level == 10 and width == 170 then
				genFrame = child
				for j = 1, child:GetNumChildren() do
					local btn = select(j, child:GetChildren())
					if btn and btn.sex ~= nil then
						SkinGenderButton(btn)
					end
				end
			elseif child:IsObjectType("Frame") and level == 10 and width == 560 then
				for j = 1, child:GetNumChildren() do
					local btn = select(j, child:GetChildren())
					if btn and btn:IsObjectType("Button") then
						if btn.bg and btn.hl and btn.t then
							SkinPrimeButton(btn)
						elseif btn.bg and btn.ic then
							SkinRotateButton(btn)
						end
					end
				end
			end
		end
	end

	if popFrame and B.RefreshPop then
		hooksecurefunc(B, "RefreshPop", function()
			UpdatePopWidgets(popFrame)
		end)
	end

	if genFrame and B.Refresh then
		hooksecurefunc(B, "Refresh", function()
			UpdateGenderBorders(genFrame, B)
		end)
		UpdateGenderBorders(genFrame, B)
	end
end)