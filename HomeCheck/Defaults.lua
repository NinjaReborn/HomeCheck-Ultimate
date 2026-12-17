HomeCheck.defaults = {
    -- Saved cooldowns are per realm: players are only unique by name on a realm
    realm = {
        CDs = {
            ['*'] = {
                ['*'] = {}
            }
        },
        -- Pet spells seen used: owner -> pet name -> spell ID -> true
        petSpells = {}
    },
    global = {
        -- Pet families whose every pet has a pet spell: spell ID -> localized family -> true
        petFamilySpells = {},
        comms = {
            oRA3 = true,
            BLT = true,
            oRA = true,
            CTRA = true,
            RCD2 = true,
            FRCD3S = true,
            HomeCheck = true,
            FRCD3 = true
        },
        showWhenSolo = true,
        showWhenParty = true,
        showWhenRaid = true,
        showWhenBG = false,
        showWhenArena = false,
        selfIgnore = false,
        safeDragging = false,
        testMode = false,
        forceAnnounce = false
    },
    profile = {
        ['*'] = {
            frameWidth = 160,
            iconSize = 20,
            fontSize = 14,
            padding = 0,
            fontSizeTarget = 12,
            fontSizeTimer = 14,
            iconPosition = "l",
            timerPosition = "r",
            targetJustify = "r",
            pos = {
                point = "CENTER",
                relativeTo = "UIParent",
                relativePoint = "CENTER",
                xOfs = 0,
                yOfs = 0
            },
            fontPlayer = "Friz Quadrata TT",
            fontTarget = "Friz Quadrata TT",
            fontTimer = "Friz Quadrata TT",
            statusbar = "Armory",
            opacity = 0.65,
            background = { 0.14, 0.14, 0.14, 0.6 },
            inherit = 1,
            rangeDimout = false,
            rangeUngroup = false,
            invertColors = false,
            -- Title bar settings (per-group, not inherited)
            showTitleBar = false,
            titleBarHeight = 18,
            titleFontSize = 12,
            titlePosition = "c",
            titleBackgroundColor = { 0.1, 0.1, 0.1, 0.8 }
        },
        spells = {
            ["**"] = {
                group = 2,
                priority = 100,
                announce = false
            },
            -- Rebirth
            [48477] = {
                enable = true,
                alwaysShow = true,
                group = 1,
                priority = 200
            },
            -- Aura Mastery
            [31821] = {
                enable = true,
                alwaysShow = true,
                group = 1,
                priority = 195
            },
            -- DSac
            [64205] = {
                enable = true,
                alwaysShow = true,
                group = 1,
                priority = 190
            },
            -- Hand of Sacrifice
            [6940] = {
                enable = true,
                alwaysShow = true,
                group = 1,
                priority = 185
            },
            -- Pain Suppression
            [33206] = {
                enable = true,
                alwaysShow = true,
                group = 1,
                priority = 180
            },
            -- Hymn of Hope
            [64901] = {
                enable = true,
                alwaysShow = true,
                group = 2,
                priority = 200
            },
            -- Mana Tide
            [16190] = {
                enable = true,
                alwaysShow = true,
                group = 2,
                priority = 195
            },
            -- Innervate
            [29166] = {
                enable = true,
                alwaysShow = true,
                group = 2,
                priority = 190
            },
            -- Hand of Protection
            [10278] = {
                enable = true,
                alwaysShow = true,
                group = 2,
                priority = 185
            },
            -- MD
            [35079] = {
                enable = true,
                alwaysShow = true,
                group = 2,
                priority = 125
            },
            -- ToT
            [59628] = {
                enable = true,
                alwaysShow = true,
                group = 2,
                priority = 120
            },

            -- Anti-Magic Shell
            [48707] = {
                tanksonly = true
            },
            -- Anti-Magic Zone
            [51052] = {
                tanksonly = false
            },
            -- Army of the Dead
            [42650] = {
                tanksonly = false
            },
            -- Blood Armor (4T10)
            [70654] = {
                tanksonly = true
            },
            -- Bone Shield
            [49222] = {
                tanksonly = false
            },
            -- Dark Command
            [56222] = {
                tanksonly = true
            },
            -- Death Grip
            [49576] = {
                tanksonly = false
            },
            -- Mark of Blood
            [49005] = {
                tanksonly = false
            },
            -- Rune Tap
            [48982] = {
                tanksonly = false
            },
            -- Unbreakable Armor
            [51271] = {
                tanksonly = false
            },
            -- Challenging Roar
            [5209] = {
                tanksonly = true
            },
            -- Enraged Defense (4T10)
            [70725] = {
                tanksonly = true
            },
            -- Growl
            [6795] = {
                tanksonly = true
            },
            -- Deliverance (4T10)
            [70760] = {
                tanksonly = true
            },
            -- Divine Plea
            [54428] = {
                tanksonly = false
            },
            -- Divine Shield
            [642] = {
                tanksonly = false
            },
            -- Hand of Reckoning
            [62124] = {
                tanksonly = true
            },
            -- Righteous Defense
            [31789] = {
                tanksonly = true
            },
            -- Stoicism (4T10)
            [70845] = {
                tanksonly = true
            },
            -- Challenging Shout
            [1161] = {
                tanksonly = true
            },
            -- Mocking Blow
            [694] = {
                tanksonly = true
            },
            -- Shield Block
            [2565] = {
                tanksonly = true
            },
            -- Taunt
            [355] = {
                tanksonly = true
            },
            -- Stoneform
            [20594] = {
                tanksonly = false
            },
            -- Divine Protection
            [498] = {
                tanksonly = true
            },
            -- Vampiric Blood
            [55233] = {
                tanksonly = true
            },
            -- Icebound Fortitude
            [48792] = {
                tanksonly = true
            },
            -- Intervene
            [3411] = {
                tanksonly = true
            },
            -- Shield Wall
            [871] = {
                tanksonly = true
            },
            -- Last Stand
            [12975] = {
                tanksonly = true
            },
            -- Enraged Regeneration
            [55694] = {
                tanksonly = true
            },
            -- Barkskin
            [22812] = {
                tanksonly = true
            },
            -- Survival Instincts
            [61336] = {
                tanksonly = true
            },
            -- Frenzied Regeneration
            [22842] = {
                tanksonly = true
            }
        }
    }
}