HomeCheck.spells = {

----- Death Knight -----

    -- Anti-Magic Shell
    [48707] = {
        cd = 45,
        class = "DEATHKNIGHT",
        levelLearned = 68,
        tanksonly = true,
        notarget = true
    },

    -- Anti-Magic Zone
    [51052] = {
        cd = 120,
        class = "DEATHKNIGHT",
        talent = true,
        tanksonly = true,
        notarget = true
    },

    -- Army of the Dead
    [42650] = {
        cd = 600,
        class = "DEATHKNIGHT",
        levelLearned = 80,
        tanksonly = true,        
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 13,
                cdr = {-120, -240}
            }
        }
    },

    -- Blood Armor (4T10)
    [70654] = {
        cd = 60,
        class = "DEATHKNIGHT",
        levelLearned = 80,
        tanksonly = true,
        notarget = true
    },

    -- Bone Shield
    [49222] = {
        cd = 60,
        class = "DEATHKNIGHT",
        talent = true,
        tanksonly = true,
        notarget = true
    },

    -- Dancing Rune Weapon
    [49028] = {
        cd = 90,
        class = "DEATHKNIGHT",
        talent = true,
    },

    -- Dark Command
    [56222] = {
        cd = 8,
        class = "DEATHKNIGHT",
        levelLearned = 65,
        tanksonly = true
    },

    -- Death and Decay
    [49938] = {
        cd = 30,
        class = "DEATHKNIGHT",
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 5,
                cdr = {-5, -10, -15}
            }
        }
    },

    -- Deathchill
    [49796] = {
        cd = 120,
        class = "DEATHKNIGHT",
        talent = true,
        notarget = true
    },

    -- Death Grip
    [49576] = {
        cd = 35,
        class = "DEATHKNIGHT",
        levelLearned = 55,
        tanksonly = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 6,
                cdr = {-5, -10}
            }
        }
    },

    -- Death Pact
    [48743] = {
        cd = 120,
        class = "DEATHKNIGHT",
        levelLearned = 66,
        notarget = true
    },

    -- Gnaw (Ghoul)
    [47481] = {
        cd = 60,
        class = "DEATHKNIGHT",
        pet = true,
        -- Master of Ghouls: without it the ghoul is not under the Death Knight's control
        talent = 52143
    },

    -- Hungering Cold
    [49203] = {
        cd = 60,
        class = "DEATHKNIGHT",
        talent = true,
        notarget = true
    },

    -- Icebound Fortitude
    [48792] = {
        cd = 120,
        class = "DEATHKNIGHT",
        levelLearned = 62,
        tanksonly = true,
        notarget = true
    },

    -- Hysteria
    [49016] = {
        cd = 180,
        class = "DEATHKNIGHT",
        talent = true,
    },

    -- Lichborne
    [49039] = {
        cd = 120,
        class = "DEATHKNIGHT",
        talent = true,
        notarget = true
    },

    -- Mark of Blood
    [49005] = {
        cd = 180,
        class = "DEATHKNIGHT",
        talent = true,
        tanksonly = true
    },

    -- Mind Freeze
    [47528] = {
        cd = 10,
        class = "DEATHKNIGHT",
        levelLearned = 57
    },

    -- Raise Ally
    [61999] = {
        cd = 600,
        class = "DEATHKNIGHT",
        levelLearned = 72,
    },

    -- Rune Tap
    [48982] = {
        cd = 60,
        class = "DEATHKNIGHT",
        talent = true,
        tanksonly = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 10,
                cdr = {-10, -20, -30}
            }
        }
    },

    -- Strangulate
    [47476] = {
        cd = 120,
        class = "DEATHKNIGHT",
        levelLearned = 59,
        glyph = {
            id = 58618,
            cdr = -20
        }
    },

    -- Summon Gargoyle
    [49206] = {
        cd = 180,
        class = "DEATHKNIGHT",
        talent = true,
    },

    -- Unbreakable Armor
    [51271] = {
        cd = 60,
        class = "DEATHKNIGHT",
        talent = true,
        tanksonly = true,
        notarget = true
    },

    -- Vampiric Blood
    [55233] = {
        cd = 60,
        class = "DEATHKNIGHT",
        talent = true,
        tanksonly = true,
        notarget = true
    },

----- Druid -----

    -- Barkskin
    [22812] = {
        cd = 60,
        class = "DRUID",
        levelLearned = 44,
        tanksonly = true,
        notarget = true
    },

    -- Bash
    [5211] = {
        cd = 60,
        class = "DRUID",
        levelLearned = 14,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 13,
                cdr = {-15, -30}
            }
        }
    },

    -- Berserk
    [50334] = {
        cd = 180,
        class = "DRUID",
        talent = true,
        notarget = true
    },

    -- Challenging Roar
    [5209] = {
        cd = 180,
        class = "DRUID",
        levelLearned = 28,
        tanksonly = true,
        notarget = true,
        glyph = {
            id = 57858,
            cdr = -30
        }
    },

    -- Enraged Defense (4T10)
    [70725] = {
        cd = 60,
        class = "DRUID",
        levelLearned = 80,
        tanksonly = true,
        notarget = true
    },

    -- Force of Nature
    [33831] = {
        cd = 180,
        class = "DRUID",
        talent = true,
        notarget = true
    },

    -- Frenzied Regeneration
    [22842] = {
        cd = 180,
        class = "DRUID",
        levelLearned = 36,
        tanksonly = true,
        notarget = true
    },

    -- Growl
    [6795] = {
        cd = 8,
        class = "DRUID",
        levelLearned = 10,
        tanksonly = true,
    },

    -- Innervate
    [29166] = {
        cd = 180,
        class = "DRUID",
        levelLearned = 40
    },

    -- Nature's Grasp
    [53312] = {
        cd = 60,
        class = "DRUID",
        levelLearned = 10,
        notarget = true
    },

    -- Nature's Swiftness
    [17116] = {
        cd = 180,
        startsCDafterEffectEnds = true,        
        class = "DRUID",
        talent = true,
        notarget = true
    },

    -- Rebirth
    [48477] = {
        cd = 600,
        class = "DRUID",
        levelLearned = 20
    },
    
    -- Starfall
    [53201] = {
        cd = 90,
        class = "DRUID",
        talent = true,
        notarget = true,
        glyph = {
            id = 54828,
            cdr = -30
        }
    },

    -- Survival Instincts
    [61336] = {
        cd = 180,
        class = "DRUID",
        talent = true,
        tanksonly = true,
        notarget = true
    },

    -- Tranquility
    [48447] = {
        cd = 480,
        class = "DRUID",
        levelLearned = 30,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 14,
                cdr = {0.3, 0.6}
            }
        }
    },

    -- Typhoon
    [61384] = {
        cd = 20,
        class = "DRUID",
        talent = true,
        notarget = true
    },

----- Hunter -----

    -- Bestial Wrath
    [19574] = {
        cd = 120,
        class = "HUNTER",
        talent = true,
        notarget = true,
        glyph = {
            id = 56830,
            cdr = -20
        },
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 22,
                cdr = {0.1, 0.2, 0.3}
            }
        }
    },

    -- Black Arrow
    [63671] = {
        cd = 30,
        class = "HUNTER",
        talent = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 18,
                cdr = {-2, -4, -6}
            }
        },
        sharedCooldowns = {
            {
                id = 49056
            },
            {
                id = 49067
            }
        }
    },

    -- Deterrence
    [19263] = {
        cd = 90,
        class = "HUNTER",
        levelLearned = 60,
        notarget = true,
        glyph = {
            id = 56850,
            cdr = -10
        }
    },

    -- Disengage
    [781] = {
        cd = 25,
        class = "HUNTER",
        levelLearned = 20,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 11,
                cdr = {-2, -4}
            }
        },
        glyph = {
            id = 56844,
            cdr = -5
        }
    },

    -- Distracting Shot
    [20736] = {
        cd = 8,
        class = "HUNTER",
        levelLearned = 12
    },

    -- Explosive Trap
    [49067] = {
        cd = 30,
        class = "HUNTER",
        levelLearned = 34,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 18,
                cdr = {-2, -4, -6}
            }
        },
        sharedCooldowns = {
            {
                id = 49056
            },
            {
                id = 63671
            }
        }
    },

    -- Feign Death
    [5384] = {
        cd = 30,
        startsCDafterEffectEnds = true,
        class = "HUNTER",
        levelLearned = 30,
        notarget = true,
        glyph = {
            id = 57903,
            cdr = -5
        }
    },

    -- Freezing Arrow
    [60192] = {
        cd = 30,
        class = "HUNTER",
        levelLearned = 80,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 18,
                cdr = {-2, -4, -6}
            }
        },
        sharedCooldowns = {
            {
                id = 14311
            },
            {
                id = 13809
            }
        }
    },

    -- Freezing Trap
    [14311] = {
        cd = 30,
        class = "HUNTER",
        levelLearned = 20,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 18,
                cdr = {-2, -4, -6}
            }
        },
        sharedCooldowns = {
            {
                id = 13809
            },
            {
                id = 60192
            }
        }
    },

    -- Frost Trap
    [13809] = {
        cd = 30,
        class = "HUNTER",
        levelLearned = 28,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 18,
                cdr = {-2, -4, -6}
            }
        },
        sharedCooldowns = {
            {
                id = 14311
            },
            {
                id = 60192
            }
        }
    },

    -- Immolation Trap
    [49056] = {
        cd = 30,
        class = "HUNTER",
        levelLearned = 16,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 18,
                cdr = {-2, -4, -6}
            }
        },
        sharedCooldowns = {
            {
                id = 63671
            },
            {
                id = 49067
            }
        }
    },

    -- Intimidation
    [19577] = {
        cd = 60,
        class = "HUNTER",
        talent = true,
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 22,
                cdr = {0.1, 0.2, 0.3}
            }
        }
    },

    -- Master's Call
    [53271] = {
        cd = 60,
        class = "HUNTER",
        levelLearned = 75,
        notarget = true
    },

    -- Misdirection initial cast
    [34477] = {
        cd = 60,
        class = "HUNTER",
        levelLearned = 70,
        parent = 35079,
        noself = true
    },
    -- Misdirection
    [35079] = {
        cd = 30,
        class = "HUNTER",
        levelLearned = 70,
        noself = true
    },

    -- Rapid Fire
    [3045] = {
        cd = 300,
        class = "HUNTER",
        levelLearned = 26,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 10,
                cdr = {-60, -120}
            }
        }
    },

    -- Readiness
    [23989] = {
        cd = 180,
        class = "HUNTER",
        talent = true,
        notarget = true
    },

    -- Roar of Sacrifice (pet talent)
    [53480] = {
        cd = 60,
        class = "HUNTER",
        -- Only Cunning pets that took the talent have it, so it is shown for a
        -- pet once it has been seen using it
        pet = true,
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 22,
                cdr = {0.1, 0.2, 0.3}
            }
        }
    },

    -- Scare Beast
    [14327] = {
        cd = 30,
        class = "HUNTER",
        levelLearned = 14
    },
    
    -- Scatter Shot
    [23601] = {
        cd = 30,
        class = "HUNTER",
        talent = true,
    },

    -- Silencing Shot
    [34490] = {
        cd = 20,
        class = "HUNTER",
        talent = true,
    },

    -- Snake Trap
    [34600] = {
        cd = 30,
        class = "HUNTER",
        levelLearned = 68,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 18,
                cdr = {-2, -4, -6}
            }
        }
    },

    -- Tranquilizing Shot
    [19801] = {
        cd = 8,
        class = "HUNTER",
        levelLearned = 60
    },

    -- Wyvern Sting
    [49012] = {
        cd = 60,
        class = "HUNTER",
        talent = true,
        glyph = {
            id = 56848,
            cdr = -6
        }
    },

----- Mage -----

    -- Arcane Power
    [12042] = {
        cd = 120,
        class = "MAGE",
        talent = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 24,
                cdr = {0.15, 0.3}
            }
        }
    },

    -- Blink
    [1953] = {
        cd = 15,
        class = "MAGE",
        levelLearned = 20,
        notarget = true
    },

    -- Cold Snap
    [11958] = {
        cd = 480,
        class = "MAGE",
        talent = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 17,
                cdr = {0.1, 0.2}
            }
        }
    },
    
    -- Combustion
    [11129] = {
        cd = 120,
        startsCDafterEffectEnds = true,
        class = "MAGE",
        talent = true,
        notarget = true
    },

    -- Counterspell
    [2139] = {
        cd = 24,
        class = "MAGE",
        levelLearned = 24
    },

    -- Deep Freeze
    [44572] = {
        cd = 30,
        class = "MAGE",
        talent = true,
    },

    -- Dragon's Breath
    [31661] = {
        cd = 20,
        class = "MAGE",
        talent = true,
        notarget = true
    },

    -- Evocation
    [12051] = {
        cd = 240,
        class = "MAGE",
        levelLearned = 20,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 24,
                cdr = {-60, -120}
            }
        }
    },

    -- Fire Ward
    [43010] = {
        cd = 30,
        class = "MAGE",
        levelLearned = 20,
        notarget = true,
        sharedCooldowns = {
            {
                id = 43012
            }
        }
    },

    -- Frost Nova
    [42917] = {
        cd = 25,
        class = "MAGE",
        levelLearned = 10,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 3,
                cdr = {0.07, 0.14, 0.2}
            }
        }
    },
    
    -- Frost Ward
    [43012] = {
        cd = 30,
        class = "MAGE",
        levelLearned = 22,
        notarget = true,
        sharedCooldowns = {
            {
                id = 43010
            }
        }
    },

    -- Ice Barrier
    [43039] = {
        cd = 30,
        class = "MAGE",
        talent = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 17,
                cdr = {0.1, 0.2}
            }
        }
    },

    -- Ice Block
    [45438] = {
        cd = 300,
        class = "MAGE",
        levelLearned = 30,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 3,
                cdr = {0.07, 0.14, 0.2}
            }
        }
    },

    -- Icy Veins
    [12472] = {
        cd = 180,
        class = "MAGE",
        talent = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 3,
                cdr = {0.07, 0.14, 0.2}
            }
        }
    },

    -- Invisibility
    [66] = {
        cd = 180,
        class = "MAGE",
        levelLearned = 68,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 24,
                cdr = {0.15, 0.3}
            }
        }
    },

    -- Mirror Image
    [55342] = {
        cd = 180,
        class = "MAGE",
        levelLearned = 80,
        notarget = true
    },

    -- Presence of Mind
    [12043] = {
        cd = 120,
        startsCDafterEffectEnds = true,
        class = "MAGE",
        talent = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 24,
                cdr = {0.15, 0.3}
            }
        }
    },

    -- Summon Water Elemental
    [31687] = {
        cd = 180,
        class = "MAGE",
        talent = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 17,
                cdr = {0.1, 0.2}
            }
        }
    },

----- Paladin -----

    -- Ardent Defender
    [66233] = {
        cd = 120,
        class = "PALADIN",
        talent = true,
        notarget = true
    },

    -- Aura Mastery
    [31821] = {
        cd = 120,
        class = "PALADIN",
        talent = true,
        notarget = true
    },

    -- Avenger's Shield
    [48827] = {
        cd = 30,
        class = "PALADIN",
        talent = true,
    },

    -- Avenging Wrath
    [31884] = {
        cd = 180,
        class = "PALADIN",
        levelLearned = 70,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 21,
                cdr = {-30, -60}
            }
        }
    },

    -- Deliverance (4T10)
    [70760] = {
        cd = 60,
        class = "PALADIN",
        levelLearned = 80,
        tanksonly = true,
        notarget = true
    },

    -- Divine Favor
    [20216] = {
        cd = 120,
        startsCDafterEffectEnds = true,
        class = "PALADIN",
        talent = true,
        notarget = true,
    },

    -- Divine Illumination
    [31842] = {
        cd = 180,
        class = "PALADIN",
        talent = true,
    },

    -- Divine Intervention
    [19752] = {
        cd = 600,
        class = "PALADIN",
        levelLearned = 30,
        noself = true -- cannot be cast on oneself
    },

    -- Divine Plea
    [54428] = {
        cd = 60,
        class = "PALADIN",
        levelLearned = 71,
        tanksonly = true,
        notarget = true
    },

    -- Divine Protection
    [498] = {
        cd = 180,
        class = "PALADIN",
        levelLearned = 6,
        tanksonly = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 14,
                cdr = {-30, -60}
            }
        }
    },

    -- Divine Sacrifice 
    [64205] = {
        cd = 120,
        class = "PALADIN",
        talent = true,
        notarget = true
    },

    -- Divine Shield
    [642] = {
        cd = 300,
        class = "PALADIN",
        levelLearned = 34,
        tanksonly = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 14,
                cdr = {-30, -60}
            }
        }
    },

    -- Hammer of Justice
    [10308] = {
        cd = 60,
        class = "PALADIN",
        levelLearned = 8,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 10,
                cdr = {-10, -20}
            },
            {
                talentTab = 2,
                talentIndex = 25,
                cdr = {-5, -10}
            }
        }
    },

    -- Hand of Freedom
    [1044] = {
        cd = 25,
        class = "PALADIN",
        levelLearned = 18
    },

    -- Hand of Protection
    [10278] = {
        cd = 300,
        class = "PALADIN",
        levelLearned = 10,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 4,
                cdr = {-60, -120}
            }
        }
    },

    -- Hand of Reckoning
    [62124] = {
        cd = 8,
        class = "PALADIN",
        levelLearned = 16,
        tanksonly = true
    },

    -- Hand of Sacrifice
    [6940] = {
        cd = 120,
        class = "PALADIN",
        levelLearned = 46,
        noself = true -- cannot be cast on oneself
    },

    -- Hand of Salvation
    [1038] = {
        cd = 120,
        class = "PALADIN",
        levelLearned = 26
    },

    -- Holy Wrath
    [48817] = {
        cd = 30,
        class = "PALADIN",
        levelLearned = 50,
        notarget = true
    },

    -- Lay on Hands
    [48788] = {
        cd = 1200,
        class = "PALADIN",
        levelLearned = 10,
        glyph = {
            id = 57955,
            cdr = -300
        },
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 8,
                cdr = {-120, -240}
            }
        }
    },

    -- Repentance
    [20066] = {
        cd = 60,
        class = "PALADIN",
        talent = true,
    },

    -- Righteous Defense
    [31789] = {
        cd = 8,
        class = "PALADIN",
        levelLearned = 14,
        tanksonly = true
    },

----- Priest -----
    
    -- Dispersion
    [47585] = {
        cd = 120,
        class = "PRIEST",
        talent = true,
        notarget = true,
        glyph = {
            id = 63229,
            cdr = -45
        }
    },

    -- Divine Hymn
    [64843] = {
        cd = 480,
        class = "PRIEST",
        levelLearned = 80,
        notarget = true
    },

    -- Fade
    [586] = {
        cd = 30,
        class = "PRIEST",
        levelLearned = 8,
        glyph = {
            id = 55684,
            cdr = -9
        },
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 10,
                cdr = {-3, -6}
            }
        }
    },

    -- Fear Ward
    [6346] = {
        cd = 180,
        class = "PRIEST",
        levelLearned = 20,
        glyph = {
            id = 55678,
            cdr = -60
        }
    },

    -- Guardian Spirit
    [47788] = {
        cd = 70,
        class = "PRIEST",
        talent = true,
    },


    -- Hymn of Hope
    [64901] = {
        cd = 360,
        class = "PRIEST",
        levelLearned = 80,
        notarget = true
    },

    -- Inner Focus
    [14751] = {
        cd = 180,
        startsCDafterEffectEnds = true,
        class = "PRIEST",
        talent = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 23,
                cdr = {0.1, 0.2}
            }
        }
    },

    -- Lightwell
    [48087] = {
        cd = 180,
        class = "PRIEST",
        talent = true,
        notarget = true
    },

    -- Pain Suppression
    [33206] = {
        cd = 180,
        class = "PRIEST",
        talent = true,
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 23,
                cdr = {0.1, 0.2}
            }
        }
    },

    -- Power Infusion
    [10060] = {
        cd = 120,
        class = "PRIEST",
        talent = true,
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 23,
                cdr = {0.1, 0.2}
            }
        }
    },

    -- Psychic Horror
    [64044] = {
        cd = 120,
        class = "PRIEST",
        talent = true,
    },

    -- Psychic Scream
    [10890] = {
        cd = 30,
        class = "PRIEST",
        levelLearned = 14,
        notarget = true,
        glyph = {
            id = 55676,
            cdr = 8
        },
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 7,
                cdr = {-2, -4}
            }
        }
    },

    -- Shadowfiend
    [34433] = {
        cd = 300,
        class = "PRIEST",
        levelLearned = 66,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 10,
                cdr = {-60, -120}
            }
        }
    },

    -- Silence
    [15487] = {
        cd = 45,
        class = "PRIEST",
        talent = true,
    },

----- Rogue -----

    -- Adrenaline Rush
    [13750] = {
        cd = 180,
        class = "ROGUE",
        talent = true,
        notarget = true
    },

    -- Blade Flurry
    [13877] = {
        cd = 120,
        class = "ROGUE",
        talent = true,
        notarget = true
    },

    -- Blind
    [2094] = {
        cd = 180,
        class = "ROGUE",
        levelLearned = 34,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 7,
                cdr = {-30, -60}
            }
        }
    },

    -- Cheat Death
    [31228] = {
        cd = 60,
        class = "ROGUE",
        talent = true,
        notarget = true
    },

    -- Cheating Death
    [45182] = {
        cd = 60,
        class = "ROGUE",
        talent = true,
        notarget = true,
        parent = 31228
    },

    -- Cloak of Shadows
    [31224] = {
        cd = 90,
        class = "ROGUE",
        levelLearned = 66,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 7,
                cdr = {-15, -30}
            }
        }
    },

    -- Cold Blood
    [14177] = {
        cd = 180,
        startsCDafterEffectEnds = true,
        class = "ROGUE",
        talent = true,
        notarget = true
    },

    -- Dismantle
    [51722] = {
        cd = 60,
        class = "ROGUE",
        levelLearned = 20
    },

    -- Evasion
    [5277] = {
        cd = 180,
        class = "ROGUE",
        levelLearned = 8,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 7,
                cdr = {-30, -60}
            }
        }
    },

    -- Kick
    [1766] = {
        cd = 10,
        class = "ROGUE",
        levelLearned = 12
    },

    -- Kidney Shot
    [8643] = {
        cd = 20,
        class = "ROGUE",
        levelLearned = 30
    },

    -- Killing Spree
    [51690] = {
        cd = 120,
        class = "ROGUE",
        levelLearned = 0,
        talent = true,
        glyph = {
            id = 63252,
            cdr = -45
        }
    },

    -- Preparation
    [14185] = {
        cd = 480,
        class = "ROGUE",
        talent = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 26,
                cdr = {-90, -180}
            }
        }
    },

    -- Shadow Dance
    [51713] = {
        cd = 60,
        class = "ROGUE",
        talent = true,
        notarget = true
    },

    -- Sprint
    [11305] = {
        cd = 180,
        class = "ROGUE",
        levelLearned = 10,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 7,
                cdr = {-30, -60}
            }
        }
    },

    -- Tricks of the Trade initial cast
    [57934] = {
        cd = 60,
        class = "ROGUE",
        levelLearned = 75,
        parent = 59628,
        noself = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 26,
                cdr = {-5, -10}
            }
        }
    },
    -- Tricks of the Trade
    [59628] = {
        cd = 30,
        class = "ROGUE",
        levelLearned = 75,
        noself = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 26,
                cdr = {-5, -10}
            }
        }
    },

    -- Vanish
    [26889] = {
        cd = 180,
        class = "ROGUE",
        levelLearned = 22,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 7,
                cdr = {-30, -60}
            }
        }
    },

----- Shaman -----

    -- Bloodlust
    [2825] = {
        cd = 300,
        class = "SHAMAN",
        faction = "Horde",
        levelLearned = 70,
        notarget = true
    },

    -- Earth Elemental Totem
    [2062] = {
        cd = 600,
        class = "SHAMAN",
        levelLearned = 66,
        notarget = true,
        sharedCooldowns = {
            {
                id = 2894,
                cd = 120
            }
        }
    },

    -- Elemental Mastery
    [16166] = {
        cd = 180,
        startsCDafterEffectEnds = true,
        class = "SHAMAN",
        talent = true,
        notarget = true,
        glyph = {
            id = 55452,
            cdr = -30
        },
        sharedCooldowns = {
            {
                id = 16188
            }
        }
    },

    -- Feral Spirit
    [51533] = {
        cd = 180,
        class = "SHAMAN",
        talent = true,
        notarget = true
    },

    -- Fire Elemental Totem
    [2894] = {
        cd = 600,
        class = "SHAMAN",
        levelLearned = 68,
        notarget = true,
        glyph = {
            id = 55455,
            cdr = -300
        },
        sharedCooldowns = {
            {
                id = 2062,
                cd = 120
            }
        }
    },

    -- Grounding Totem
    [8177] = {
        cd = 15,
        class = "SHAMAN",
        levelLearned = 30,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 4,
                cdr = {-1, -2}
            }
        }
    },

    -- Heroism
    [32182] = {
        cd = 300,
        class = "SHAMAN",
        faction = "Alliance",
        levelLearned = 70,
        notarget = true
    },

    -- Hex
    [51514] = {
        cd = 45,
        class = "SHAMAN",
        levelLearned = 80
    },

    -- Mana Tide Totem
    [16190] = {
        cd = 300,
        class = "SHAMAN",
        talent = true,
        notarget = true
    },

    -- Nature's Swiftness
    [16188] = {
        cd = 120,
        startsCDafterEffectEnds = true,
        class = "SHAMAN",
        talent = true,
        notarget = true,
        sharedCooldowns = {
            {
                id = 16166
            }
        }
    },

    -- Reincarnation
    [20608] = {
        cd = 1800,
        class = "SHAMAN",
        levelLearned = 30,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 3,
                cdr = {-420, -900}
            }
        }
    },

    -- Shamanistic Rage
    [30823] = {
        cd = 60,
        class = "SHAMAN",
        talent = true,
        notarget = true
    },

    -- Stoneclaw Totem
    [58582] = {
        cd = 30,
        class = "SHAMAN",
        levelLearned = 8,
        notarget = true
    },

    -- Thunderstorm
    [59159] = {
        cd = 45,
        class = "SHAMAN",
        talent = true,
        notarget = true,
        glyph = {
            id = 63270,
            cdr = -10
        }
    },

    -- Tidal Force
    [55198] = {
        cd = 180,
        class = "SHAMAN",
        talent = true,
        notarget = true
    },

    -- Wind Shear
    [57994] = {
        cd = 6,
        class = "SHAMAN",
        levelLearned = 16,
        upgradeTalents = {
            {
                talentTab = 1,
                talentIndex = 6,
                cdr = {-0.2, -0.4, -0.6, -0.8, -1.0}
            }
        }
    },

----- Warlock -----

    -- Curse of Doom
    [603] = {
        cd = 60,
        class = "WARLOCK",
        levelLearned = 60
    },

    -- Death Coil
    [47860] = {
        cd = 120,
        class = "WARLOCK",
        levelLearned = 43
    },

    -- Demonic Empowerment
    [47193] = {
        cd = 60,
        class = "WARLOCK",
        talent = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 25,
                cdr = {0.1, 0.2, 0.3}
            }
        }
    },

    -- Fel Domination
    [18708] = {
        cd = 180,
        class = "WARLOCK",
        talent = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 25,
                cdr = {0.1, 0.2, 0.3}
            }
        }
    },

    -- Howl of Terror
    [17928] = {
        cd = 40,
        class = "WARLOCK",
        levelLearned = 40,
        notarget = true,
        glyph = {
            id = 56217,
            cdr = -8
        }
    },

    -- Inferno
    [1122] = {
        cd = 600,
        class = "WARLOCK",
        levelLearned = 50,
        notarget = true
    },

    -- Metamorphosis
    [59672] = {
        cd = 180,
        class = "WARLOCK",
        talent = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 25,
                cdr = {0.1, 0.2, 0.3}
            }
        }
    },

    -- Ritual of Summoning
    [698] = {
        cd = 120,
        class = "WARLOCK",
        levelLearned = 20,
        notarget = true
    },

    -- Shadowfury
    [47847] = {
        cd = 20,
        class = "WARLOCK",
        talent = true,
        notarget = true,
    },

    -- Shadow Ward
    [47891] = {
        cd = 30,
        class = "WARLOCK",
        levelLearned = 32,
        notarget = true
    },

    -- Soulshatter
    [29858] = {
        cd = 180,
        class = "WARLOCK",
        levelLearned = 66,
        notarget = true
    },

    -- Soulstone Resurrection buff
    [47883] = {
        cd = 900,
        class = "WARLOCK",
        levelLearned = 18
    },

    -- Spell Lock (Felhunter)
    [19647] = {
        cd = 24,
        class = "WARLOCK",
        pet = true,
        -- Every Felhunter has it: once one has been seen using it, it is shown
        -- for all pets of that family
        petFamily = true
    },

----- Warrior -----

    -- Berserker Rage
    [18499] = {
        cd = 30,
        class = "WARRIOR",
        levelLearned = 32,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 18,
                cdr = {0.11, 0.22, 0.33}
            }
        }
    },

    -- Bladestorm
    [46924] = {
        cd = 90,
        class = "WARRIOR",
        talent = true,
        notarget = true,
        glyph = {
            id = 63324,
            cdr = -15
        }
    },

    -- Challenging Shout
    [1161] = {
        cd = 180,
        class = "WARRIOR",
        levelLearned = 26,
        tanksonly = true,
        notarget = true
    },

    -- Concussion Blow
    [12809] = {
        cd = 30,
        class = "WARRIOR",
        talent = true,
    },
    
    -- Death Wish
    [12292] = {
        cd = 180,
        class = "WARRIOR",
        talent = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 18,
                cdr = {0.11, 0.22, 0.33}
            }
        }
    },

    -- Disarm
    [676] = {
        cd = 60,
        class = "WARRIOR",
        levelLearned = 18,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 11,
                cdr = {-10, -20}
            }
        }
    },

    -- Enraged Regeneration
    [55694] = {
        cd = 180,
        class = "WARRIOR",
        levelLearned = 75,
        tanksonly = true,
        notarget = true
    },

    -- Heroic Throw
    [57755] = {
        cd = 60,
        class = "WARRIOR",
        levelLearned = 80
    },

    -- Intervene
    [3411] = {
        cd = 30,
        class = "WARRIOR",
        levelLearned = 70,
        tanksonly = true,
        noself = true
    },

    -- Intimidating Shout
    [5246] = {
        cd = 120,
        class = "WARRIOR",
        levelLearned = 22
    },

    -- Last Stand
    [12975] = {
        cd = 180,
        class = "WARRIOR",
        talent = true,
        tanksonly = true,
        notarget = true,
        glyph = {
            id = 58376,
            cdr = -60
        }
    },

    -- Mocking Blow
    [694] = {
        cd = 60,
        class = "WARRIOR",
        levelLearned = 16,
        tanksonly = true
    },

    -- Pummel
    [6552] = {
        cd = 10,
        class = "WARRIOR",
        levelLearned = 38,
        sharedCooldowns = {
            {
                id = 72
            }
        }        
    },

    -- Recklessness
    [1719] = {
        cd = 300,
        class = "WARRIOR",
        levelLearned = 50,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 18,
                cdr = {0.11, 0.22, 0.33}
            },
            {
                talentTab = 3,
                talentIndex = 13,
                cdr = {-30, -60}
            }
        }
    },

    -- Retaliation
    [20230] = {
        cd = 300,
        class = "WARRIOR",
        levelLearned = 20,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 13,
                cdr = {-30, -60}
            }
        }
    },

    -- Shattering Throw
    [64382] = {
        cd = 300,
        class = "WARRIOR",
        levelLearned = 71
    },

    -- Shield Bash
    [72] = {
        cd = 12,
        class = "WARRIOR",
        levelLearned = 12,
        sharedCooldowns = {
            {
                id = 6552
            }
        }
    },

    -- Shield Block
    [2565] = {
        cd = 60,
        class = "WARRIOR",
        levelLearned = 16,
        tanksonly = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 8,
                cdr = {-10, -20}
            }
        }
    },

    -- Shield Wall
    [871] = {
        cd = 300,
        class = "WARRIOR",
        levelLearned = 28,
        tanksonly = true,
        notarget = true,
        glyph = {
            id = 63329,
            cdr = -120
        },
        upgradeTalents = {
            {
                talentTab = 3,
                talentIndex = 13,
                cdr = {-30, -60}
            }
        }
    },

    -- Shockwave
    [46968] = {
        cd = 20,
        class = "WARRIOR",
        talent = true,
        notarget = true,
        glyph = {
            id = 63325,
            cdr = -3
        }
    },

    -- Spell Reflection
    [23920] = {
        cd = 10,
        class = "WARRIOR",
        levelLearned = 64,
        notarget = true,
        glyph = {
            id = 63328,
            cdr = -1
        }
    },

    -- Stoicism (4T10)
    [70845] = {
        cd = 60,
        class = "WARRIOR",
        levelLearned = 80,
        tanksonly = true,
        notarget = true,
        upgradeTalents = {
            {
                talentTab = 2,
                talentIndex = 18,
                cdr = {0.11, 0.22, 0.33}
            }
        }        
    },  

    -- Sweeping Strikes
    [12328] = {
        cd = 30,
        class = "WARRIOR",
        talent = true,
        notarget = true
    },

    -- Taunt
    [355] = {
        cd = 8,
        class = "WARRIOR",
        levelLearned = 10,
        tanksonly = true
    },

----- Racials -----

    -- Arcane Torrent
    [28730] = {
        cd = 120,
        race = "BloodElf",
        notarget = true
    },

    -- Berserking
    [26297] = {
        cd = 180,
        race = "Troll",
        notarget = true
    },

    -- Blood Fury (Attack Power)
    [20572] = {
        cd = 120,
        race = "Orc",
        notarget = true
    },

    -- Blood Fury (Hybrid)
    [33697] = {
        cd = 120,
        parent = 20572,
        notarget = true
    },

    -- Blood Fury (Spell Power)
    [33702] = {
        cd = 120,
        parent = 20572,
        notarget = true
    },

    -- Escape Artist
    [20589] = {
        cd = 105,
        race = "Gnome",
        notarget = true
    },

    -- Every Man for Himself
    [59752] = {
        cd = 120,
        race = "Human",
        notarget = true,
        sharedCooldowns = {
            {
                id = 42292
            }
        }
    },

    -- Shadowmeld
    [58984] = {
        cd = 120,
        race = "NightElf",
        notarget = true
    },

    -- Stoneform
    [20594] = {
        cd = 120,
        race = "Dwarf",
        tanksonly = true,
        notarget = true
    },

    -- War Stomp
    [20549] = {
        cd = 120,
        race = "Tauren",
        notarget = true
    },

    -- Will of the Forsaken
    [7744] = {
        cd = 120,
        race = "Scourge",
        notarget = true,
        sharedCooldowns = {
            {
                id = 42292,
                cd = 45
            }
        }
    },

----- Trinkets -----

    -- Aegis of Dalaran (normal) - Sindragosa's Flawless Fang (normal)
    [71635] = {
        cd = 60,
        parent = 71638,
        notarget = true
    },
    -- Aegis of Dalaran (heroic) - Sindragosa's Flawless Fang (heroic)
    [71638] = {
        cd = 60,
        trinket = {50361, 50364},
        notarget = true
    },

    -- Eyes of Twilight (normal)
    [75490] = {
        cd = 120,
        parent = 75495,
        notarget = true
    },
    -- Eyes of Twilight (heroic)
    [75495] = {
        cd = 120,
        trinket = {54573, 54589},
        notarget = true
    },

    -- Fortitude (normal) - Satrina's Impeding Scarab (normal)
    [67699] = {
        cd = 180,
        parent = 67753,
        notarget = true
    },
    -- Fortitude (heroic) - Satrina's Impeding Scarab (heroic)
    [67753] = {
        cd = 180,
        trinket = {47080, 47290, 47088, 47451},
        trinketDisplayByFaction = {
            Alliance = 47080,
            Horde = 47290
        },
        notarget = true
    },    

    -- Hardened Skin - Corroded Skeleton Key
    [71586] = {
        cd = 120,
        trinket = 50356,
        notarget = true
    },

    -- PvP Trinket
    [42292] = {
        cd = 120,
        -- Medallion of the Alliance / Horde: item level 264, 226, 200 and 128
        trinket = {51377, 51378, 42124, 42126, 42123, 42122, 37864, 37865},
        trinketDisplayByFaction = {
            Alliance = 51377,
            Horde = 51378
        },
        notarget = true,
        sharedCooldowns = {
            {
                id = 7744,
                cd = 45
            },
            {
                id = 59752
            }
        }
    },

    -- Release of Light
    [71607] = {
        cd = 120,
        trinket = {50354, 50726}
    }

}
