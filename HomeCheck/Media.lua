-- Fonts and bar textures bundled with HomeCheck (the set Skada ships), so they
-- are available without other addons. Other addons register some of them under
-- the same names; whichever loads first provides them.
local LSM = LibStub("LibSharedMedia-3.0")
local mediaPath = [[Interface\AddOns\HomeCheck\Media\]]

-- These fonts only have Latin letters, so like Skada, register them without a
-- language mask: LibSharedMedia then skips them on non-Western clients.
LSM:Register("font", "ABF", mediaPath .. [[Fonts\ABF.ttf]])
LSM:Register("font", "Accidental Presidency", mediaPath .. [[Fonts\Accidental Presidency.ttf]])
LSM:Register("font", "Adventure", mediaPath .. [[Fonts\Adventure.ttf]])
LSM:Register("font", "Diablo", mediaPath .. [[Fonts\Diablo.ttf]])
LSM:Register("font", "FORCED SQUARE", mediaPath .. [[Fonts\FORCED SQUARE.ttf]])
LSM:Register("font", "Hooge", mediaPath .. [[Fonts\Hooge.TTF]])

LSM:Register("statusbar", "Aluminium", mediaPath .. [[Statusbar\Aluminium]])
LSM:Register("statusbar", "Armory", mediaPath .. [[Statusbar\Armory]]) -- the default bar texture
LSM:Register("statusbar", "BantoBar", mediaPath .. [[Statusbar\BantoBar]])
LSM:Register("statusbar", "Flat", mediaPath .. [[Statusbar\Flat]])
LSM:Register("statusbar", "Gloss", mediaPath .. [[Statusbar\Gloss]])
LSM:Register("statusbar", "Graphite", mediaPath .. [[Statusbar\Graphite]])
LSM:Register("statusbar", "Grid", mediaPath .. [[Statusbar\Grid]])
LSM:Register("statusbar", "Healbot", mediaPath .. [[Statusbar\Healbot]])
LSM:Register("statusbar", "LiteStep", mediaPath .. [[Statusbar\LiteStep]])
LSM:Register("statusbar", "Minimalist", mediaPath .. [[Statusbar\Minimalist]])
LSM:Register("statusbar", "Otravi", mediaPath .. [[Statusbar\Otravi]])
LSM:Register("statusbar", "Outline", mediaPath .. [[Statusbar\Outline]])
LSM:Register("statusbar", "Round", mediaPath .. [[Statusbar\Round]])
LSM:Register("statusbar", "Serenity", mediaPath .. [[Statusbar\Serenity]])
LSM:Register("statusbar", "Smooth", mediaPath .. [[Statusbar\Smooth]])
LSM:Register("statusbar", "Solid", [[Interface\Buttons\WHITE8X8]])
LSM:Register("statusbar", "TukTex", mediaPath .. [[Statusbar\TukTex]])
