local L = LibStub("AceLocale-3.0"):GetLocale("HomeCheck")
local AceConfig = LibStub("AceConfig-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")
local ipairs, pairs, tonumber = ipairs, pairs, tonumber
local optionsAppName

function HomeCheck:OptionsPanel()
    local myOptionsTable = {
        type = "group",
        childGroups = "tab",
        args = {
            showWhenSolo = {
                name = L["Show when Solo"],
                desc = L["Show cooldowns while not in a group."],
                type = "toggle",
                order = 1,
                set = function(_, val)
                    self.db.global.showWhenSolo = val
                    self:updateFramesVisibility()
                end,
                get = function()
                    return self.db.global.showWhenSolo
                end
            },
            showWhenParty = {
                name = L["Show while in Party"],
                desc = L["Show cooldowns while in a party."],
                type = "toggle",
                order = 2,
                set = function(_, val)
                    self.db.global.showWhenParty = val
                    self:updateFramesVisibility()
                end,
                get = function()
                    return self.db.global.showWhenParty
                end
            },
            showWhenRaid = {
                name = L["Show while in Raid"],
                desc = L["Show cooldowns while in a raid."],
                type = "toggle",
                order = 3,
                set = function(_, val)
                    self.db.global.showWhenRaid = val
                    self:updateFramesVisibility()
                end,
                get = function()
                    return self.db.global.showWhenRaid
                end
            },
            showWhenBattleground = {
                name = L["Show while in BG"],
                desc = L["Show cooldowns while in Battlegrounds."],
                type = "toggle",
                order = 4,
                set = function(_, val)
                    self.db.global.showWhenBG = val
                    self:updateFramesVisibility()
                end,
                get = function()
                    return self.db.global.showWhenBG
                end
            },
            showWhenArena = {
                name = L["Show while in Arena"],
                desc = L["Show cooldowns while in Arenas."],
                type = "toggle",
                order = 5,
                set = function(_, val)
                    self.db.global.showWhenArena = val
                    self:updateFramesVisibility()
                end,
                get = function()
                    return self.db.global.showWhenArena
                end
            },
            selfIgnore = {
                name = L["Ignore Self"],
                desc = L["Do not track your own cooldowns."],
                type = "toggle",
                order = 6,
                set = function(_, val)
                    self.db.global.selfIgnore = val
                    self:updateRaidCooldowns()
                end,
                get = function()
                    return self.db.global.selfIgnore
                end
            },
            safeDragging = {
                name = L["Safe Dragging"],
                desc = L["Makes frames draggable only via Shift+Click to prevent accidental movement."],
                type = "toggle",
                order = 7,
                set = function(_, val)
                    self.db.global.safeDragging = val
                    for i = 1, #self.groups do
                        self:updateSafeDragging(self.groups[i], i)
                    end
                end,
                get = function()
                    return self.db.global.safeDragging
                end
            },
            testMode = {
                name = L["Test Mode"],
                desc = L["Enable test mode to display sample cooldown bars in each group for layout testing."],
                type = "toggle",
                order = 8,
                set = function(_, val)
                    self:setTestMode(val)
                end,
                get = function()
                    return self.db.global.testMode
                end
            },
            spells = {
                name = L["Spells"],
                type = "group",
                args = {
                    categoryOverview = {
                        name = L["Spell Categories"],
                        type = "group",
                        order = 0,
                        args = {
                            description = {
                                type = "description",
                                name = L["Expand a spell category to view its spells."],
                                order = 1
                            }
                        }
                    }
                },
                order = 1
            },            
            frames = {
                name = L["Frames"],
                type = "group",
                args = {},
                order = 2
            },
            comms = {
                name = L["Comms"],
                type = "group",
                order = 4,
                args = {
                    desc = {
                        type = "header",
                        name = L["Only change this if you have specific issues. Otherwise should be enabled."],
                        order = 4
                    }
                }
            },
            profiles = LibStub("AceDBOptions-3.0"):GetOptionsTable(self.db),
            about = {
                name = L["About"],
                type = "group",
                order = 5,
                args = {
                    summaryHeader = {
                        type = "header",
                        name = L["Summary"],
                        order = 1
                    },
                    summary = {
                        type = "description",
                        name = L["HomeCheck Ultimate is a comprehensive raid cooldown tracker based on a heavily modified version of Homerocker's original addon.\n"],
                        fontSize = "medium",
                        order = 2
                    },
                    configurationHeader = {
                        type = "header",
                        name = L["Configuration"],
                        order = 3
                    },
                    spellsDescription = {
                        type = "description",
                        name = L["|cffffd200Spells:|r Tracked spells can be configured from the Spells tab. Each tracked spell can be assigned to a spell group and given a priority in the list.\nLeaders and assistants can configure spells to be announced to the group when they are used."],
                        fontSize = "medium",
                        order = 4
                    },
                    appearanceDescription = {
                        type = "description",
                        name = L["|cffffd200Appearance:|r The look of the cooldown bars can be customized in the Groups tab. There's also the option to grey out or ungroup the spells from out of range players."],
                        fontSize = "medium",
                        order = 5
                    },
                    profilesDescription = {
                        type = "description",
                        name = L["|cffffd200Profiles:|r Configuration profiles can be created and managed from the Profiles tab."],
                        fontSize = "medium",
                        order = 6
                    },
                    testingDescription = {
                        type = "description",
                        name = L["|cffffd200Testing:|r Enable Test Mode to display sample cooldown bars in each group for layout testing.\n"],
                        fontSize = "medium",
                        order = 7
                    },
                    usageHeader = {
                        type = "header",
                        name = L["Usage"],
                        order = 8
                    },
                    positioningDescription = {
                        type = "description",
                        name = L["|cffffd200Positioning:|r Frames can be moved around by dragging them from the top side or the title bar. The spell list grows downward as more tracked spells are added."],
                        fontSize = "medium",
                        order = 9
                    },
                    pingingDescription = {
                        type = "description",
                        name = L["|cffffd200Pinging:|r Shift-Click a tracked spell to ping its cooldown in party/raid chat. Ctrl-Click to whisper it to the player.\n"],
                        fontSize = "medium",
                        order = 10
                    },
                    creditsHeader = {
                        type = "header",
                        name = L["Credits"],
                        order = 11
                    },
                    credits = {
                        type = "description",
                        name = "- " .. L["NinjaReborn (main developer)"]
                                .. "\n- " .. L["Homerocker (original HomeCheck)"]
                                .. "\n- " .. L["AdelSehic (contributor)"]
                                .. "\n- " .. L["arkrosclou (contributor)"],
                        fontSize = "medium",
                        order = 12
                    }
                }
            }
        }
    }

    -- Whether a group inherits from another, directly or through a chain
    local function inheritsFrom(groupIndex, ancestorIndex)
        -- A chain cannot be longer than the number of groups unless it loops
        for _ = 1, #self.groups do
            local inherit = self.db.profile[groupIndex].inherit
            if not inherit or inherit == groupIndex then
                return false
            elseif inherit == ancestorIndex then
                return true
            end
            groupIndex = inherit
        end
        return false
    end

    -- Index of a media key in a media select's list. A key that no addon has
    -- registered (e.g. a texture from an addon that was since removed) is
    -- displayed as LibSharedMedia's default, so select that one instead.
    local function getMediaIndex(mediaType, key)
        if not self.LibSharedMedia:IsValid(mediaType, key) then
            key = self.LibSharedMedia:GetDefault(mediaType)
        end
        for index, name in ipairs(self.LibSharedMedia:List(mediaType)) do
            if name == key then
                return index
            end
        end
    end

    myOptionsTable.args.profiles.order = 3

    for i = 1, #self.groups do
        myOptionsTable.args.frames.args["group" .. i] = {
            name = L["Group"] .. " " .. i,
            order = i,
            type = "group",
            childGroups = "tab",
            args = {
                size = {
                    name = L["Size and Position"],
                    type = "group",
                    order = 10,
                    disabled = function() 
                        return self.db.profile[i].inherit and i ~= 1 
                    end,
                    args = {
                        frameWidth = {
                            name = L["Frame width"],
                            type = "range",
                            min = 100,
                            max = 300,
                            step = 1,
                            order = 1,
                            get = function()
                                return self.db.profile[i].frameWidth
                            end,
                            set = function(_, val)
                                self.db.profile[i].frameWidth = val
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        self:resizeAnchor(self.groups[j], val)
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            self.groups[j].CooldownFrames[k]:SetWidth(val)
                                            self:clampPlayerNameIfTooLong(self.groups[j].CooldownFrames[k])
                                            self:updateCooldownBarProgress(self.groups[j].CooldownFrames[k])
                                        end
                                        -- Update title bar width
                                        if self.groups[j].titleBar then
                                            self.groups[j].titleBar:SetWidth(val)
                                        end
                                    end
                                end
                            end
                        },
                        fontSize = {
                            name = L["Font size"],
                            type = "range",
                            min = 8,
                            max = 30,
                            step = 1,
                            order = 3,
                            get = function()
                                return self.db.profile[i].fontSize
                            end,
                            set = function(_, val)
                                self.db.profile[i].fontSize = val
                                local font
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            if not font then
                                                font = self.groups[j].CooldownFrames[k].playerNameFontString:GetFont()
                                            end
                                            self.groups[j].CooldownFrames[k].playerNameFontString:SetFont(font, val)
                                            self:clampPlayerNameIfTooLong(self.groups[j].CooldownFrames[k])
                                        end
                                    end
                                end
                            end
                        },
                        fontSizeTarget = {
                            name = L["Target font size"],
                            type = "range",
                            min = 8,
                            max = 30,
                            step = 1,
                            order = 4,
                            get = function()
                                return self.db.profile[i].fontSizeTarget
                            end,
                            set = function(_, val)
                                self.db.profile[i].fontSizeTarget = val
                                local font
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            if not font then
                                                font = self.groups[j].CooldownFrames[k].targetFontString:GetFont()
                                            end
                                            self.groups[j].CooldownFrames[k].targetFontString:SetFont(font, val)
                                            self:clampPlayerNameIfTooLong(self.groups[j].CooldownFrames[k])                                            
                                        end
                                    end
                                end
                            end
                        },
                        fontSizeTimer = {
                            name = L["Timer font size"],
                            type = "range",
                            min = 8,
                            max = 30,
                            step = 1,
                            order = 5,
                            get = function()
                                return self.db.profile[i].fontSizeTimer
                            end,
                            set = function(_, val)
                                self.db.profile[i].fontSizeTimer = val
                                local font
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            if not font then
                                                font = self.groups[j].CooldownFrames[k].timerFontString:GetFont()
                                            end
                                            self.groups[j].CooldownFrames[k].timerFontString:SetFont(font, val)
                                            self:clampPlayerNameIfTooLong(self.groups[j].CooldownFrames[k])
                                        end
                                    end
                                end
                            end
                        },
                        iconSize = {
                            name = L["Icon size"],
                            type = "range",
                            min = 10,
                            max = 60,
                            step = 1,
                            order = 2,
                            get = function()
                                return self.db.profile[i].iconSize
                            end,
                            set = function(_, val)
                                self.db.profile[i].iconSize = val
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            self:setFrameHeight(self.groups[j].CooldownFrames[k], val)
                                            self:clampPlayerNameIfTooLong(self.groups[j].CooldownFrames[k])
                                        end
                                    end
                                    self:repositionFrames(j)
                                end
                            end
                        },
                        padding = {
                            name = L["Padding"],
                            type = "range",
                            min = 0,
                            max = 50,
                            step = 1,
                            order = 6,
                            get = function()
                                return self.db.profile[i].padding
                            end,
                            set = function(_, val)
                                self.db.profile[i].padding = val
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        self:repositionFrames(j)
                                    end
                                end
                            end
                        },
                        iconPosition = {
                            name = L["Icon position"],
                            type = "select",
                            values = {
                                l = L["Left"],
                                r = L["Right"]
                            },
                            order = 11,
                            get = function()
                                return self.db.profile[i].iconPosition
                            end,
                            set = function(_, val)
                                self.db.profile[i].iconPosition = val
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            self:setIconPosition(self.groups[j].CooldownFrames[k])
                                        end
                                    end
                                end
                            end
                        },
                        timerPosition = {
                            name = L["Timer position"],
                            type = "select",
                            values = {
                                l = L["Left"],
                                r = L["Right"]
                            },
                            order = 12,
                            get = function()
                                return self.db.profile[i].timerPosition
                            end,
                            set = function(_, val)
                                self.db.profile[i].timerPosition = val
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            self:setTimerPosition(self.groups[j].CooldownFrames[k])
                                        end
                                    end
                                end
                            end
                        },
                        targetJustify = {
                            name = L["Target alignment"],
                            type = "select",
                            values = {
                                l = L["Left"],
                                r = L["Right"]
                            },
                            order = 13,
                            get = function()
                                return self.db.profile[i].targetJustify
                            end,
                            set = function(_, val)
                                self.db.profile[i].targetJustify = val
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            self.groups[j].CooldownFrames[k].targetFontString:SetJustifyH(val == "l" and "LEFT" or "RIGHT")
                                        end
                                    end
                                end
                            end
                        }
                    }
                },
                colors = {
                    name = L["Colors"],
                    type = "group",
                    order = 11,
                    disabled = function() 
                        return self.db.profile[i].inherit and i ~= 1 
                    end,
                    args = {
                        invertColors = {
                            name = L["Invert colors"],
                            type = "toggle",
                            desc = L["Makes cooldown bar transparent when spell is ready"],
                            order = 5,
                            get = function()
                                return self.db.profile[i].invertColors
                            end,
                            set = function(_, val)
                                self.db.profile[i].invertColors = val
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            self:updateCooldownBarProgress(self.groups[j].CooldownFrames[k])
                                        end
                                    end
                                end
                            end
                        },
                        separator1 = {
                            name = "",
                            type = "description",
                            order = 10
                        },
                        opacity = {
                            name = L["Cooldown bar transparency"],
                            type = "range",
                            min = 0,
                            max = 1,
                            step = 0.01,
                            isPercent = true,
                            order = 15,
                            get = function()
                                return tonumber((("%%.%df"):format(2)):format(1 - self.db.profile[i].opacity))
                            end,
                            set = function(_, val)
                                self.db.profile[i].opacity = tonumber((("%%.%df"):format(2)):format(1 - val))
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            local r, g, b = self.groups[j].CooldownFrames[k].bar.active:GetVertexColor()
                                            self.groups[j].CooldownFrames[k].bar.active:SetVertexColor(r, g, b, self.db.profile[i].opacity)
                                        end
                                    end
                                end
                            end
                        },
                        separator2 = {
                            name = "",
                            type = "description",
                            order = 20
                        },
                        background = {
                            name = L["Cooldown bar background"],
                            type = "color",
                            hasAlpha = true,
                            order = 25,
                            get = function()
                                return unpack(self.db.profile[i].background)
                            end,
                            set = function(_, r, g, b, a)
                                self.db.profile[i].background = { r, g, b, a }
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            self.groups[j].CooldownFrames[k].bar.inactive:SetVertexColor(r, g, b, a)
                                        end
                                    end
                                end
                            end
                        }
                    }
                },
                textures = {
                    name = L["Textures and Fonts"],
                    type = "group",
                    order = 12,
                    disabled = function() 
                        return self.db.profile[i].inherit and i ~= 1 
                    end,
                    args = {
                        barTexture = {
                            name = L["Bar texture"],
                            type = "select",
                            values = self.LibSharedMedia:List("statusbar"),
                            order = 7,
                            get = function()
                                return getMediaIndex("statusbar", self.db.profile[i].statusbar)
                            end,
                            set = function(_, val)
                                self.db.profile[i].statusbar = self.LibSharedMedia:List("statusbar")[val]
                                local texture = self.LibSharedMedia:Fetch("statusbar", self.db.profile[i].statusbar)
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            self:setBarTexture(self.groups[j].CooldownFrames[k], texture)
                                        end
                                    end
                                end
                            end
                        },
                        fontPlayer = {
                            name = L["Font"],
                            type = "select",
                            values = self.LibSharedMedia:List("font"),
                            order = 8,
                            get = function()
                                return getMediaIndex("font", self.db.profile[i].fontPlayer)
                            end,
                            set = function(_, val)
                                self.db.profile[i].fontPlayer = self.LibSharedMedia:List("font")[val]
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            self.groups[j].CooldownFrames[k].playerNameFontString:SetFont(self.LibSharedMedia:Fetch("font", self.db.profile[i].fontPlayer), self.db.profile[i].fontSize)
                                            self:clampPlayerNameIfTooLong(self.groups[j].CooldownFrames[k])
                                        end
                                    end
                                end
                            end
                        },
                        fontTarget = {
                            name = L["Target font"],
                            type = "select",
                            values = self.LibSharedMedia:List("font"),
                            order = 9,
                            get = function()
                                return getMediaIndex("font", self.db.profile[i].fontTarget)
                            end,
                            set = function(_, val)
                                self.db.profile[i].fontTarget = self.LibSharedMedia:List("font")[val]
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            self.groups[j].CooldownFrames[k].targetFontString:SetFont(self.LibSharedMedia:Fetch("font", self.db.profile[i].fontTarget), self.db.profile[i].fontSizeTarget)
                                            self:clampPlayerNameIfTooLong(self.groups[j].CooldownFrames[k])
                                        end
                                    end
                                end
                            end
                        },
                        fontTimer = {
                            name = L["Timer font"],
                            type = "select",
                            values = self.LibSharedMedia:List("font"),
                            order = 10,
                            get = function()
                                return getMediaIndex("font", self.db.profile[i].fontTimer)
                            end,
                            set = function(_, val)
                                self.db.profile[i].fontTimer = self.LibSharedMedia:List("font")[val]
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            self.groups[j].CooldownFrames[k].timerFontString:SetFont(self.LibSharedMedia:Fetch("font", self.db.profile[i].fontTimer), self.db.profile[i].fontSizeTimer)
                                            self:clampPlayerNameIfTooLong(self.groups[j].CooldownFrames[k])
                                        end
                                    end
                                end
                            end
                        }
                    }
                },
                range = {
                    name = L["Range"],
                    type = "group",
                    order = 13,
                    disabled = function() 
                        return self.db.profile[i].inherit and i ~= 1 
                    end,
                    args = {
                        desc = {
                            type = "description",
                            name = L["Does not check actual spell range. Used mostly to filter players in different realm on Halion."],
                            order = 1
                        },
                        dimout = {
                            name = L["Dim out"],
                            desc = L["Dim out cooldown bars of spells that are out of range"],
                            type = "toggle",
                            get = function()
                                return self.db.profile[i].rangeDimout
                            end,
                            set = function(_, val)
                                self.db.profile[i].rangeDimout = val
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        for k = 1, #self.groups[j].CooldownFrames do
                                            self:setBarColor(self.groups[j].CooldownFrames[k])
                                        end
                                    end
                                end
                            end
                        },
                        ungroup = {
                            name = L["Ungroup"],
                            desc = L["Ignore priority and move out of range spells to the bottom of the list"],
                            type = "toggle",
                            get = function()
                                return self.db.profile[i].rangeUngroup
                            end,
                            set = function(_, val)
                                self.db.profile[i].rangeUngroup = val
                                for j = 1, #self.groups do
                                    if self:getSettingsGroupIndex(j) == i then
                                        self:sortFrames(j)
                                    end
                                end
                            end
                        }
                    }
                },
                titlebar = {
                    name = L["Title Bar"],
                    type = "group",
                    order = 14,
                    args = {
                        showTitleBar = {
                            name = L["Show title bar"],
                            type = "toggle",
                            order = 1,
                            get = function()
                                return self.db.profile[i].showTitleBar
                            end,
                            set = function(_, val)
                                self.db.profile[i].showTitleBar = val
                                -- Only update the specific group, not inherited ones
                                if self.groups[i] and self.groups[i].titleBar then
                                    if val then
                                        self:showTitleBar(self.groups[i], i)
                                        -- Re-enable dragging when showing title bar
                                    else
                                        self:hideTitleBar(self.groups[i], i)
                                        -- Disable dragging when hiding title bar
                                    end
                                end
                                self:repositionFrames(i)
                            end
                        },
                        titleText = {
                            name = L["Title text"],
                            type = "input",
                            order = 2,
                            disabled = function()
                                return not self.db.profile[i].showTitleBar
                            end,
                            get = function()
                                local titleText = self.db.profile[i].titleText
                                return titleText == nil and L["Group"] .. " " .. i or titleText
                            end,
                            set = function(_, val)
                                self.db.profile[i].titleText = val
                                -- Only update the specific group, not inherited ones
                                if self.groups[i] and self.groups[i].titleBar and self.groups[i].titleBar.text then
                                    local text = val == nil and L["Group"] .. " " .. i or val
                                    self.groups[i].titleBar.text:SetText(text)
                                end
                            end
                        },
                        titleBarHeight = {
                            name = L["Title bar height"],
                            type = "range",
                            min = 12,
                            max = 30,
                            step = 1,
                            order = 3,
                            disabled = function()
                                return not self.db.profile[i].showTitleBar
                            end,
                            get = function()
                                return self.db.profile[i].titleBarHeight
                            end,
                            set = function(_, val)
                                self.db.profile[i].titleBarHeight = val
                                -- Only update the specific group, not inherited ones
                                if self.groups[i] and self.groups[i].titleBar then
                                    self.groups[i].titleBar:SetHeight(val)
                                end
                                self:repositionFrames(i)
                            end
                        },
                        titleFontSize = {
                            name = L["Title font size"],
                            type = "range",
                            min = 6,
                            max = 20,
                            step = 1,
                            order = 4,
                            disabled = function()
                                return not self.db.profile[i].showTitleBar
                            end,
                            get = function()
                                return self.db.profile[i].titleFontSize
                            end,
                            set = function(_, val)
                                self.db.profile[i].titleFontSize = val
                                -- Only update the specific group, not inherited ones
                                if self.groups[i] and self.groups[i].titleBar and self.groups[i].titleBar.text then
                                    local font = self.groups[i].titleBar.text:GetFont()
                                    self.groups[i].titleBar.text:SetFont(font, val)
                                end
                            end
                        },
                        titlePosition = {
                            name = L["Title position"],
                            type = "select",
                            values = {
                                l = L["Left"],
                                c = L["Center"],
                                r = L["Right"]
                            },
                            order = 5,
                            disabled = function()
                                return not self.db.profile[i].showTitleBar
                            end,
                            get = function()
                                return self.db.profile[i].titlePosition
                            end,
                            set = function(_, val)
                                self.db.profile[i].titlePosition = val
                                self:setTitlePosition(self.groups[i], i)
                            end
                        },
                        titleBackgroundColor = {
                            name = L["Title background color"],
                            type = "color",
                            hasAlpha = true,
                            order = 6,
                            disabled = function()
                                return not self.db.profile[i].showTitleBar
                            end,
                            get = function()
                                return unpack(self.db.profile[i].titleBackgroundColor)
                            end,
                            set = function(_, r, g, b, a)
                                self.db.profile[i].titleBackgroundColor = { r, g, b, a }
                                -- Only update the specific group, not inherited ones
                                if self.groups[i] and self.groups[i].titleBar and self.groups[i].titleBar.bg then
                                    self.groups[i].titleBar.bg:SetVertexColor(r, g, b, a)
                                    -- Store color on frame to avoid closure capture in handlers
                                    self.groups[i].titleBar.bgColorR = r
                                    self.groups[i].titleBar.bgColorG = g
                                    self.groups[i].titleBar.bgColorB = b
                                    self.groups[i].titleBar.bgColorA = a
                                    -- Update the hover handlers to use new color
                                    self.groups[i].titleBar:SetScript("OnEnter", function(titleBar)
                                        titleBar.bg:SetVertexColor(titleBar.bgColorR * 1.2, titleBar.bgColorG * 1.2, titleBar.bgColorB * 1.2, titleBar.bgColorA)
                                    end)
                                    self.groups[i].titleBar:SetScript("OnLeave", function(titleBar)
                                        titleBar.bg:SetVertexColor(titleBar.bgColorR, titleBar.bgColorG, titleBar.bgColorB, titleBar.bgColorA)
                                    end)
                                end
                            end
                        }
                    }
                }
            }
        }
        if i ~= 1 then
            myOptionsTable.args.frames.args["group" .. i].args.inheritSettings = {
                name = L["Inherit settings"],
                type = "select",
                desc = L["Copy settings from other group"],
                values = function()
                    local values = { [0] = L["Disabled"] }
                    for j = 1, #self.groups do
                        -- A group that already inherits from this one would form a loop
                        if j ~= i and not inheritsFrom(j, i) then
                            values[j] = L["Group"] .. " ".. j
                        end
                    end
                    return values
                end,
                set = function(_, val)
                    if val == 0 then
                        val = false
                    end
                    self.db.profile[i].inherit = val
                    -- Groups inheriting from this one through a chain change as well
                    for j = 1, #self.groups do
                        for k = 1, #self.groups[j].CooldownFrames do
                            self:applyGroupSettings(self.groups[j].CooldownFrames[k])
                            self:clampPlayerNameIfTooLong(self.groups[j].CooldownFrames[k])
                        end
                        local frameWidth = self:getIProp(j, "frameWidth")
                        self:resizeAnchor(self.groups[j], frameWidth)
                        if self.groups[j].titleBar then
                            self.groups[j].titleBar:SetWidth(frameWidth)
                        end
                        self:repositionFrames(j)
                    end
                    -- The sections' disabled functions read the new inherit value
                    LibStub("AceConfigRegistry-3.0"):NotifyChange(optionsAppName)
                end,
                get = function()
                    return self.db.profile[i].inherit or 0
                end,
                order = 1
            }
        end
        myOptionsTable.args.frames.args["group" .. i].args.resetpos = {
            name = L["Reset group position"],
            type = "execute",
            func = function()
                self.groups[i].anchor:ClearAllPoints()
                self.groups[i].anchor:SetPoint("CENTER", "UIParent", "CENTER", 0, 0)
                self.db.profile[i].pos = {
                    point = "CENTER",
                    relativeTo = "UIParent",
                    relativePoint = "CENTER",
                    xOfs = 0,
                    yOfs = 0
                }
            end,
            confirm = true,
            order = 2
        }
    end
    
    -- Helper function to get spell category
    local function getSpellCategory(spellConfig)
        if spellConfig.trinket then
            return "trinkets", L["Trinkets"], 12
        elseif spellConfig.race then
            return "racials", L["Racials"], 11
        elseif spellConfig.class then
            local classOrder = {
                DEATHKNIGHT = 1,
                DRUID = 2,
                HUNTER = 3,
                MAGE = 4,
                PALADIN = 5,
                PRIEST = 6,
                ROGUE = 7,
                SHAMAN = 8,
                WARLOCK = 9,
                WARRIOR = 10
            }
            local className = spellConfig.class
            local displayName = L[className]
            return className, displayName, classOrder[className] or 100
        end
        return "other", L["Other"], 100
    end

    -- Cache for enabled spell counts per category
    local categoryEnabledCounts = {}
    
    -- Initialize category counts
    local function initializeCategoryCounts()
        categoryEnabledCounts = {}
        for spellID, spellConfig in pairs(self.spells) do
            if not spellConfig.parent then
                local categoryKey, _, _ = getSpellCategory(spellConfig)
                if not categoryEnabledCounts[categoryKey] then
                    categoryEnabledCounts[categoryKey] = 0
                end
                if self.db.profile.spells[spellID].enable then
                    categoryEnabledCounts[categoryKey] = categoryEnabledCounts[categoryKey] + 1
                end
            end
        end
    end
    
    -- Update count for a specific category
    local function updateCategoryCount(categoryKey, spellID, isEnabled)
        if not categoryEnabledCounts[categoryKey] then
            categoryEnabledCounts[categoryKey] = 0
        end
        if isEnabled then
            categoryEnabledCounts[categoryKey] = categoryEnabledCounts[categoryKey] + 1
        else
            categoryEnabledCounts[categoryKey] = math.max(0, categoryEnabledCounts[categoryKey] - 1)
        end
    end

    -- Create category groups
    local categories = {}
    for spellID, spellConfig in pairs(self.spells) do
        if not spellConfig.parent then
            local categoryKey, categoryName, categoryOrder = getSpellCategory(spellConfig)
            if not categories[categoryKey] then
                categories[categoryKey] = {
                    name = categoryName,
                    order = categoryOrder,
                    args = {}
                }
                myOptionsTable.args.spells.args[categoryKey] = {
                    name = categoryName,
                    type = "group",
                    order = categoryOrder,
                    args = {}
                }
            end
        end
    end

    self.refreshSpellCategoryCounts = function(notify)
        initializeCategoryCounts()
        for categoryKey, categoryData in pairs(categories) do
            myOptionsTable.args.spells.args[categoryKey].name = categoryData.name .. " (" .. (categoryEnabledCounts[categoryKey] or 0) .. ")"
        end
        if notify then
            LibStub("AceConfigRegistry-3.0"):NotifyChange(optionsAppName)
        end
    end
    
    -- Initialize counts before creating UI
    self.refreshSpellCategoryCounts(false)

    -- Category key -> spell ID -> function returning the spell's plain name
    local categorySpellNames = {}

    -- Enabled spells first, then the rest, each alphabetically by plain name.
    -- Every spell gets an order of its own: AceConfig sorts entries with the
    -- same order by their displayed name, colour and icon codes included.
    local function getSpellEntryOrder(categoryKey, spellID)
        local spellSettings = self.db.profile.spells
        local enabled = not not spellSettings[spellID].enable
        local spellNames = categorySpellNames[categoryKey]
        local spellName = spellNames[spellID]():upper()
        local rank = 1
        for otherSpellID, getOtherName in pairs(spellNames) do
            if otherSpellID ~= spellID and not not spellSettings[otherSpellID].enable == enabled then
                local otherName = getOtherName():upper()
                if otherName < spellName or (otherName == spellName and otherSpellID < spellID) then
                    rank = rank + 1
                end
            end
        end
        return enabled and rank or 1000 + rank
    end

    -- Add spells to their category groups
    for spellID, spellConfig in pairs(self.spells) do
        if not spellConfig.parent then
            local name, _, icon = GetSpellInfo(spellID)
            local trinketID
            
            -- Use the current faction's trinket name and icon when configured.
            if spellConfig.trinket then
                trinketID = self:getFactionDisplayTrinketItemID(spellConfig)
                if not trinketID then
                    trinketID = spellConfig.trinket
                    if type(trinketID) == "table" then
                        trinketID = trinketID[1]
                    end
                end

                name = GetItemInfo(trinketID) or name
                local trinketIcon = GetItemIcon(trinketID)
                if trinketIcon then
                    icon = trinketIcon
                end
            end

            local fallbackName, fallbackIcon, displayTrinketID = name, icon, trinketID
            
            local categoryKey, _, _ = getSpellCategory(spellConfig)

            -- The item name replaces the spell name once the item is cached
            local function getPlainName()
                return (displayTrinketID and GetItemInfo(displayTrinketID)) or fallbackName or tostring(spellID)
            end
            categorySpellNames[categoryKey] = categorySpellNames[categoryKey] or {}
            categorySpellNames[categoryKey][spellID] = getPlainName

            myOptionsTable.args.spells.args[categoryKey].args[tostring(spellID)] = {
                name = function ()
                    local displayName = getPlainName()
                    local spellSettings = self.db.profile.spells[spellID]
                    if spellSettings.enable then
                        displayName = "|cFF00FF00" .. displayName .. "|r"
                    end
                    if spellSettings.announce then
                        -- Speaker icon before the name, so that a long name, which the
                        -- tree cuts off, cannot push it out of view. The texture has
                        -- transparent padding, so it needs a fixed size larger than the
                        -- text; the offsets move it away from the spell icon, into its
                        -- right-hand padding, and centre it on the text.
                        displayName = "|TInterface\\Common\\VoiceChat-Speaker:16:16:3:-1|t" .. displayName
                    end
                    return displayName
                end,
                icon = function()
                    return (displayTrinketID and GetItemIcon(displayTrinketID)) or fallbackIcon
                end,
                type = "group",
                order = function ()
                    return getSpellEntryOrder(categoryKey, spellID)
                end,
                args = {
                    enable = {
                        name = L["Enabled"],
                        type = "toggle",
                        order = 1,
                        set = function(_, val)
                            self.db.profile.spells[spellID].enable = val
                            if spellID == 5384 then
                                self:updateFeignAuraEventRegistration()
                            end
                            self:updateTrinketInventoryEventRegistration()
                            updateCategoryCount(categoryKey, spellID, val)
                            myOptionsTable.args.spells.args[categoryKey].name = categories[categoryKey].name .. " (" .. (categoryEnabledCounts[categoryKey] or 0) .. ")"
                            if val then
                                if self.db.global.testMode then
                                    self:createTestCooldownFrame(spellID)
                                end
                            else
                                if self.db.global.testMode then
                                    self:removeCooldownFrames(nil, spellID, nil, nil, nil, true)
                                end
                            end
                            LibStub("AceConfigRegistry-3.0"):NotifyChange(optionsAppName)
                            self:updateRaidCooldowns()
                        end,
                        get = function(_)
                            return self.db.profile.spells[spellID].enable
                        end
                    },
                    alwaysShow = {
                        name = L["Always visible"],
                        type = "toggle",
                        desc = L["Do not hide cooldown bar when spell is ready"],
                        order = 2,
                        disabled = function() 
                            return not self.db.profile.spells[spellID].enable 
                        end,
                        set = function(_, val)
                            self.db.profile.spells[spellID].alwaysShow = val
                            -- TODO is scan neccessary?
                            if val then
                                self:updateRaidCooldowns()
                            else
                                local readyFrames = {}
                                local frames = self.groups[self.db.profile.spells[spellID].group].CooldownFrames
                                for j = 1, #frames do
                                    -- Child spells (e.g. Misdirection's initial cast) use this spell's setting
                                    if self:getSettingsSpellID(frames[j].spellID) == spellID and frames[j].CDLeft <= 0 then
                                        table.insert(readyFrames, { playerName = frames[j].playerName, spellID = frames[j].spellID })
                                    end
                                end
                                for _, readyFrame in ipairs(readyFrames) do
                                    self:removeCooldownFrames(readyFrame.playerName, readyFrame.spellID)
                                end
                                self:repositionFrames()
                            end
                        end,
                        get = function(_)
                            return self.db.profile.spells[spellID].alwaysShow
                        end
                    },
                    announce = {
                        name = L["Announce"],
                        type = "toggle",
                        desc = L["Announce in party/raid chat when this spell is used. Requires raid leader or assistant. In arenas anyone can announce."],
                        order = 3,
                        set = function(_, val)
                            self.db.profile.spells[spellID].announce = val
                            self:queueAnnouncePresence()
                        end,
                        get = function(_)
                            return self.db.profile.spells[spellID].announce
                        end
                    },
                    frame = {
                        name = L["Group"],
                        type = "range",
                        desc = L["The spell group in which the cooldown is displayed"],
                        min = 1,
                        max = #self.groups,
                        step = 1,
                        order = 4,
                        disabled = function() 
                            return not self.db.profile.spells[spellID].enable 
                        end,
                        get = function()
                            return self.db.profile.spells[spellID].group
                        end,
                        set = function(_, val)
                            self:setSpellGroupIndex(spellID, val)
                        end
                    },
                    priority = {
                        name = L["Priority"],
                        type = "range",
                        desc = L["Higher priority spells are shown higher in the list"],
                        min = 1,
                        max = 200,
                        step = 1,
                        order = 5,
                        disabled = function() 
                            return not self.db.profile.spells[spellID].enable 
                        end,
                        get = function()
                            return self.db.profile.spells[spellID].priority
                        end,
                        set = function(_, val)
                            self.db.profile.spells[spellID].priority = val
                            self:sortFrames(self.db.profile.spells[spellID].group)
                        end
                    }
                }
            }
            if self.spells[spellID].tanksonly then
                myOptionsTable.args.spells.args[categoryKey].args[tostring(spellID)].args.tanksonly = {
                    name = L["Tanks only"],
                    type = "toggle",
                    desc = L["Show cooldown for tanks only"],
                    order = 6,
                    disabled = function()
                        return not self.db.profile.spells[spellID].enable
                    end,
                    set = function(_, val)
                        self.db.profile.spells[spellID].tanksonly = val
                        self:updateRaidCooldowns()
                    end,
                    get = function(_)
                        return self.db.profile.spells[spellID].tanksonly
                    end
                }
            end
            if spellID == 48788 then
                myOptionsTable.args.spells.args[categoryKey].args[tostring(spellID)].args.improvedLoHOnly = {
                    name = L["Improved LoH only"],
                    type = "toggle",
                    desc = L["Track only players with Improved Lay on Hands"],
                    order = 7,
                    disabled = function()
                        return not self.db.profile.spells[spellID].enable
                    end,
                    set = function(_, val)
                        self.db.profile.spells[spellID].improvedLoHOnly = val
                        self:updateRaidCooldowns()
                    end,
                    get = function(_)
                        return self.db.profile.spells[spellID].improvedLoHOnly
                    end
                }
            end
        end
    end
    for prefix, addonName in pairs(self.comms) do
        myOptionsTable.args.comms.args[prefix] = {
            name = addonName,
            type = "toggle",
            set = function(_, val)
                if val then
                    if not self.db.global.comms[prefix] then
                        self:setCommEnabled(prefix, true)
                    end
                else
                    self:setCommEnabled(prefix, false)
                end
                self.db.global.comms[prefix] = val
            end,
            get = function(_)
                return self.db.global.comms[prefix]
            end
        }
    end

    local addonTitle = GetAddOnMetadata("HomeCheck", "Title")
    optionsAppName = addonTitle .. " " .. GetAddOnMetadata("HomeCheck", "Version")
    AceConfig:RegisterOptionsTable(optionsAppName, myOptionsTable)
    -- The options open in a window of their own, sized for the spell lists,
    -- instead of in the shared Interface Options frame
    AceConfigDialog:SetDefaultSize(optionsAppName, 770, 520)

    local function openConfigWindow()
        AceConfigDialog:Open(optionsAppName)
    end

    -- The Interface Options entry only opens that window. It is registered
    -- under a name of its own, but titled like the window: without a name,
    -- AceConfigDialog would show the registered name above the button.
    local blizOptionsAppName = optionsAppName .. " Launcher"
    AceConfig:RegisterOptionsTable(blizOptionsAppName, {
        name = optionsAppName,
        type = "group",
        args = {
            open = {
                name = L["Open Configuration"],
                type = "execute",
                order = 1,
                func = function()
                    -- Close the menus behind it, which would otherwise cover the
                    -- game once the window is closed
                    HideUIPanel(InterfaceOptionsFrame)
                    HideUIPanel(GameMenuFrame)
                    openConfigWindow()
                end
            }
        }
    })
    AceConfigDialog:AddToBlizOptions(blizOptionsAppName, addonTitle)

    local function openOptions(input)
        if input and input:lower() == "forceannounce" then
            self:toggleForceAnnounce()
            return
        end

        if input and input:lower() == "announcestatus" then
            self:printAnnounceStatus()
            return
        end

        openConfigWindow()
    end
    self:RegisterChatCommand("homecheck", openOptions)
    self:RegisterChatCommand("hck", openOptions)
end
