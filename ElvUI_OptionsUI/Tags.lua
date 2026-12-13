local E, _, V, P, G = unpack(ElvUI); --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local _, L = unpack(select(2, ...))

local format = format

E.Options.args.tagGroup = {
	order = 925,
	type = "group",
	name = L["Available Tags"],
	childGroups = "tab",
	args = {
		link = {
			order = 1,
			type = "input",
			width = "full",
			name = L["Guide:"],
			get = function() return "https://www.tukui.org/forum/viewtopic.php?f=9&t=6" end,
		},
		header = {
			order = 2,
			type = "header",
			name = L["Available Tags"],
		},
		Colors = {
			type = "group",
			name = "Colors",
			args = {
				header = {
					order = 0,
					type = "header",
					name = E.InfoColor.."Colors",
				},
				customTagColorInfo = {
					order = 1,
					type = "input",
					width = "full",
					name = "Custom color your Text: replace the XXXXXX with a Hex color code",
					get = function() return "||cffXXXXXX [tags] or text here ||r" end
				}
			}
		},
	},
}

function E:BuildTagGroup()
	if not E.Options.args.tagGroup or not E.oUF or not E.oUF.Tags or not E.oUF.Tags.Methods then return end

	for Tag in next, E.oUF.Tags.Methods do
		if not E.TagInfo[Tag] then
			E.TagInfo[Tag] = {category = "Miscellaneous", description = Tag}
		end

		local category = E.TagInfo[Tag].category or "Miscellaneous"
		local desc = (E.TagInfo[Tag].description and E.TagInfo[Tag].description ~= "") and E.TagInfo[Tag].description or Tag

		if not E.Options.args.tagGroup.args[category] then
			E.Options.args.tagGroup.args[category] = {
				type = "group",
				name = category,
				args = {
					header = {
						order = 0,
						type = "header",
						name = E.InfoColor..category,
					}
				}
			}
		end

		E.Options.args.tagGroup.args[category].args[Tag] = {
			type = "input",
			name = desc,
			order = E.TagInfo[Tag].order or nil,
			width = "full",
			get = function() return format("[%s]", Tag) end,
		}
	end
end

E:BuildTagGroup()