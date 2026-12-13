local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
--WoW API / Variables
local IsAddOnLoaded = IsAddOnLoaded

S:AddCallbackForAddon("Blizzard_BarbershopUI", "Skin_Blizzard_BarbershopUI", function()
	if not E.private.skins.blizzard.enable or not E.private.skins.blizzard.barber then return end
	if IsAddOnLoaded("PrimeBarber") and not (_G.PrimeBarber and _G.PrimeBarber.elvuiFallback) then return end
	if not BarberShopFrame or BarberShopFrame.backdrop then return end

	BarberShopFrame:CreateBackdrop("Transparent")
	BarberShopFrame.backdrop:Point("TOPLEFT", 44, -70)
	BarberShopFrame.backdrop:Point("BOTTOMRIGHT", -38, 42)

	S:SetBackdropHitRect(BarberShopFrame)

	if BarberShopFrameBackground then
		BarberShopFrameBackground:Kill()
	end

	for i = 1, 4 do
		S:HandleNextPrevButton(_G["BarberShopFrameSelector"..i.."Prev"])
		S:HandleNextPrevButton(_G["BarberShopFrameSelector"..i.."Next"])
	end

	if BarberShopFrameMoneyFrame then
		BarberShopFrameMoneyFrame:StripTextures()
		BarberShopFrameMoneyFrame:CreateBackdrop()
	end

	S:HandleButton(BarberShopFrameOkayButton)
	S:HandleButton(BarberShopFrameCancelButton)
	S:HandleButton(BarberShopFrameResetButton)
end)