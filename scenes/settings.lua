local scene = {}

local rebinding = nil
local rebindTime = 0

local hitsound = love.audio.newSource("sounds/hit.ogg", "stream")
local soundprev = love.audio.newSource("sounds/menunav.ogg", "stream")

SettingsColorSelector = nil

SettingsAskToDelete = false
SettingsAskToDeleteScores = false
SettingsConfirmTimer = 0

SettingsChart = SettingsChart or {
    Note:new(SixteenthsToSeconds(0, 60), 0, 0, "normal", {}),
    Note:new(SixteenthsToSeconds(2, 60), 1, 0, "normal", {}),
    Note:new(SixteenthsToSeconds(4, 60), 2, 0, "normal", {}),
    Note:new(SixteenthsToSeconds(6, 60), 3, 0, "normal", {}),
    Note:new(SixteenthsToSeconds(8, 60), 0, SixteenthsToSeconds(1,60), "normal", {}),
    Note:new(SixteenthsToSeconds(10, 60), 2, SixteenthsToSeconds(1,60), "normal", {}),
    Note:new(SixteenthsToSeconds(12, 60), 1, SixteenthsToSeconds(1,60), "normal", {}),
    Note:new(SixteenthsToSeconds(14, 60), 3, SixteenthsToSeconds(1,60), "normal", {}),
    Note:new(SixteenthsToSeconds(16, 60), 0, 0, "swap", {dir = -1}),
    Note:new(SixteenthsToSeconds(18, 60), 3, 0, "swap", {dir = 1}),
    Note:new(SixteenthsToSeconds(20, 60), 1, SixteenthsToSeconds(1,60), "swap", {dir = -1}),
    Note:new(SixteenthsToSeconds(22, 60), 2, SixteenthsToSeconds(1,60), "swap", {dir = 1}),
    Note:new(SixteenthsToSeconds(24, 60), 0, 0, "merge", {dir = 1}),
    Note:new(SixteenthsToSeconds(24, 60), 3, 0, "mine", {}),
    Note:new(SixteenthsToSeconds(26, 60), 1, 0, "merge", {dir = 1}),
    Note:new(SixteenthsToSeconds(28, 60), 2, 0, "merge", {dir = 1}),
    Note:new(SixteenthsToSeconds(28, 60), 0, 0, "mine", {}),
    Note:new(SixteenthsToSeconds(30, 60), 1, 0, "merge", {dir = 1}),
    -- LOOP #1
    Note:new(SixteenthsToSeconds(32+0, 60), 0, 0, "normal", {}),
    Note:new(SixteenthsToSeconds(32+2, 60), 1, 0, "normal", {}),
    Note:new(SixteenthsToSeconds(32+4, 60), 2, 0, "normal", {}),
    Note:new(SixteenthsToSeconds(32+6, 60), 3, 0, "normal", {}),
    Note:new(SixteenthsToSeconds(32+8, 60), 0, SixteenthsToSeconds(1,60), "normal", {}),
    Note:new(SixteenthsToSeconds(32+10, 60), 2, SixteenthsToSeconds(1,60), "normal", {}),
    Note:new(SixteenthsToSeconds(32+12, 60), 1, SixteenthsToSeconds(1,60), "normal", {}),
    Note:new(SixteenthsToSeconds(32+14, 60), 3, SixteenthsToSeconds(1,60), "normal", {}),
    Note:new(SixteenthsToSeconds(32+16, 60), 0, 0, "swap", {dir = -1}),
    Note:new(SixteenthsToSeconds(32+18, 60), 3, 0, "swap", {dir = 1}),
    Note:new(SixteenthsToSeconds(32+20, 60), 1, SixteenthsToSeconds(1,60), "swap", {dir = -1}),
    Note:new(SixteenthsToSeconds(32+22, 60), 2, SixteenthsToSeconds(1,60), "swap", {dir = 1}),
    Note:new(SixteenthsToSeconds(32+24, 60), 0, 0, "merge", {dir = 1}),
    Note:new(SixteenthsToSeconds(32+24, 60), 3, 0, "mine", {}),
    Note:new(SixteenthsToSeconds(32+26, 60), 1, 0, "merge", {dir = 1}),
    Note:new(SixteenthsToSeconds(32+28, 60), 2, 0, "merge", {dir = 1}),
    Note:new(SixteenthsToSeconds(32+28, 60), 0, 0, "mine", {}),
    Note:new(SixteenthsToSeconds(32+30, 60), 1, 0, "merge", {dir = 1})
}

SettingsRoot = SettingsRoot or {
    type = "menu",
    options = {
        {
            label = "settings_video",
            type = "menu",
            options = {
                {
                    label = "settings_pause_on_lost_focus",
                    type = "toggle",
                    read = function()
                        return SystemSettings.pause_on_lost_focus
                    end,
                    write = function(value)
                        SystemSettings.pause_on_lost_focus = value
                    end
                },
                {
                    label = "settings_vsync",
                    type = "toggle",
                    read = function()
                        return SystemSettings.vsync
                    end,
                    write = function(value)
                        SystemSettings.vsync = value
                        love.window.setVSync(SystemSettings.vsync and 1 or 0)
                    end
                },
                {
                    label = "settings_show_framerate",
                    type = "toggle",
                    read = function()
                        return SystemSettings.show_fps
                    end,
                    write = function(value)
                        SystemSettings.show_fps = value
                    end
                },
                {
                    label = "settings_enable_chart_effects",
                    type = "toggle",
                    read = function()
                        return SystemSettings.enable_chart_effects
                    end,
                    write = function(value)
                        SystemSettings.enable_chart_effects = value
                    end
                },
                {
                    label = "settings_enable_screen_effects",
                    type = "toggle",
                    read = function()
                        return SystemSettings.enable_screen_effects
                    end,
                    write = function(value)
                        SystemSettings.enable_screen_effects = value
                    end
                },
                {
                    label = "settings_enable_background",
                    type = "toggle",
                    read = function()
                        return SystemSettings.enable_background
                    end,
                    write = function(value)
                        SystemSettings.enable_background = value
                    end
                },
                {
                    label = "settings_video_offset",
                    type = "number",
                    min = -math.huge,
                    max = math.huge,
                    step = 5,
                    text = function(value)
                        return value .. "ms"
                    end,
                    read = function()
                        return SystemSettings.video_offset*1000
                    end,
                    write = function(value)
                        SystemSettings.video_offset = value/1000
                    end
                },
                {
                    label = "settings_calibrate_audio_offset",
                    type = "action",
                    run = function()
                        StopMenuBGM()
                        SceneManager.Transition("scenes/vcalibration")
                    end
                },
                {
                    label = "settings_adjust_screen_fx",
                    type = "menu",
                    options = {
                        {
                            label = "settings_screen_curvature",
                            type = "number",
                            min = 0,
                            max = 20,
                            step = 1,
                            enable = function()
                                return SystemSettings.enable_screen_effects
                            end,
                            text = function(value)
                                return value*5 .. "%"
                            end,
                            read = function()
                                return SystemSettings.screen_effects.screen_curvature*20
                            end,
                            write = function(value)
                                SystemSettings.screen_effects.screen_curvature = value/20
                            end
                        },
                        {
                            label = "settings_scanlines",
                            type = "number",
                            min = 0,
                            max = 20,
                            step = 1,
                            enable = function()
                                return SystemSettings.enable_screen_effects
                            end,
                            text = function(value)
                                return value*5 .. "%"
                            end,
                            read = function()
                                return SystemSettings.screen_effects.scanlines*20
                            end,
                            write = function(value)
                                SystemSettings.screen_effects.scanlines = value/20
                            end
                        },
                        {
                            label = "settings_bloom",
                            type = "number",
                            min = 0,
                            max = 20,
                            step = 1,
                            enable = function()
                                return SystemSettings.enable_screen_effects
                            end,
                            text = function(value)
                                return value*5 .. "%"
                            end,
                            read = function()
                                return SystemSettings.screen_effects.bloom*20
                            end,
                            write = function(value)
                                SystemSettings.screen_effects.bloom = value/20
                            end
                        },
                        {
                            label = "settings_aberration",
                            type = "number",
                            min = 0,
                            max = 20,
                            step = 1,
                            enable = function()
                                return SystemSettings.enable_screen_effects
                            end,
                            text = function(value)
                                return value*5 .. "%"
                            end,
                            read = function()
                                return SystemSettings.screen_effects.chromatic_aberration*20
                            end,
                            write = function(value)
                                ChromaticModifier:set(2)
                                ChromaticModifier:start(0, "linear", 0.5)
                                SystemSettings.screen_effects.chromatic_aberration = value/20
                            end
                        },
                        {
                            label = "settings_tearing",
                            type = "number",
                            min = 0,
                            max = 20,
                            step = 1,
                            enable = function()
                                return SystemSettings.enable_screen_effects
                            end,
                            text = function(value)
                                return value*5 .. "%"
                            end,
                            read = function()
                                return SystemSettings.screen_effects.screen_tearing*20
                            end,
                            write = function(value)
                                MissTime = 2
                                SystemSettings.screen_effects.screen_tearing = value/20
                            end
                        },
                        {
                            label = "settings_zoom_blur",
                            type = "number",
                            min = 0,
                            max = 20,
                            step = 1,
                            enable = function()
                                return SystemSettings.enable_screen_effects
                            end,
                            text = function(value)
                                return value*5 .. "%"
                            end,
                            read = function()
                                return SystemSettings.screen_effects.zoom_blur*20
                            end,
                            write = function(value)
                                ZoomBlurStrengthModifier:set(1)
                                ZoomBlurStrengthModifier:start(0, "linear", 0.5)
                                SystemSettings.screen_effects.zoom_blur = value/20
                            end
                        },
                        {
                            label = "settings_saturation",
                            type = "number",
                            min = 0,
                            max = 40,
                            step = 1,
                            enable = function()
                                return SystemSettings.enable_screen_effects
                            end,
                            text = function(value)
                                return value*5 .. "%"
                            end,
                            read = function()
                                return SystemSettings.screen_effects.saturation*20
                            end,
                            write = function(value)
                                SystemSettings.screen_effects.saturation = value/20
                            end
                        }
                    }
                }
            }
        },
        {
            label = "settings_audio",
            type = "menu",
            options = {
                {
                    label = "settings_master_volume",
                    type = "number",
                    min = 0,
                    max = 20,
                    step = 1,
                    text = function(value)
                        return value*5 .. "%"
                    end,
                    read = function()
                        return SystemSettings.master_volume*20
                    end,
                    write = function(value)
                        SystemSettings.master_volume = value/20
                        soundprev:stop()
                        soundprev:setVolume(1)
                        soundprev:play()
                    end
                },
                {
                    label = "settings_song_volume",
                    type = "number",
                    min = 0,
                    max = 20,
                    step = 1,
                    text = function(value)
                        return value*5 .. "%"
                    end,
                    read = function()
                        return SystemSettings.song_volume*20
                    end,
                    write = function(value)
                        SystemSettings.song_volume = value/20
                        soundprev:stop()
                        soundprev:setVolume(SystemSettings.song_volume)
                        soundprev:play()
                    end
                },
                {
                    label = "settings_bgm_volume",
                    type = "number",
                    min = 0,
                    max = 20,
                    step = 1,
                    text = function(value)
                        return value*5 .. "%"
                    end,
                    read = function()
                        return SystemSettings.bgm_volume*20
                    end,
                    write = function(value)
                        SystemSettings.bgm_volume = value/20
                        soundprev:stop()
                        soundprev:setVolume(SystemSettings.bgm_volume)
                        soundprev:play()
                    end
                },
                {
                    label = "settings_sound_volume",
                    type = "number",
                    min = 0,
                    max = 20,
                    step = 1,
                    text = function(value)
                        return value*5 .. "%"
                    end,
                    read = function()
                        return SystemSettings.sound_volume*20
                    end,
                    write = function(value)
                        SystemSettings.sound_volume = value/20
                        soundprev:stop()
                        soundprev:setVolume(SystemSettings.sound_volume)
                        soundprev:play()
                    end
                },
                {
                    label = "settings_hit_sounds",
                    type = "toggle",
                    read = function()
                        return Save.Read("enable_hit_sounds")
                    end,
                    write = function(value)
                        Save.Write("enable_hit_sounds", value)
                        if value then
                            hitsound:stop()
                            hitsound:setVolume(SystemSettings.sound_volume)
                            hitsound:play()
                        end
                    end
                },
                {
                    label = "settings_audio_offset",
                    type = "number",
                    min = -math.huge,
                    max = math.huge,
                    step = 5,
                    text = function(value)
                        return value .. "ms"
                    end,
                    read = function()
                        return SystemSettings.audio_offset*1000
                    end,
                    write = function(value)
                        SystemSettings.audio_offset = value/1000
                    end
                },
                {
                    label = "settings_calibrate_audio_offset",
                    type = "action",
                    run = function()
                        StopMenuBGM()
                        SceneManager.Transition("scenes/calibration")
                    end
                }
            }
        },
        {
            label = "settings_keybinds",
            type = "menu",
            options = {
                {
                    label = "settings_key_lane1",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("lanes.1")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.lanes.1."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_lane2",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("lanes.2")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.lanes.2."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_lane3",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("lanes.3")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.lanes.3."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_lane4",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("lanes.4")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.lanes.4."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_pause",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("pause")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.pause."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_confirm",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("confirm")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.confirm."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_back",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("back")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.back."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_restart",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("restart")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.restart."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_overvolt",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("overvolt")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.overvolt."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_sort",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("sort")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.sort."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_show_more",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("show_more")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.show_more."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_edit_profile",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("edit_profile")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.edit_profile."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_menu_left",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("menu_left")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.menu_left."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_menu_right",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("menu_right")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.menu_right."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_menu_up",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("menu_up")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.menu_up."..i, {t, value})
                    end
                },
                {
                    label = "settings_key_menu_down",
                    type = "key",
                    read = function(i)
                        return Save.Keybind("menu_down")[i]
                    end,
                    write = function(value,t,i)
                        Save.Write("keybinds.menu_down."..i, {t, value})
                    end
                }
            }
        },
        {
            label = "settings_game_ui",
            type = "menu",
            x = -80,
            showChart = true,
            options = {
                {
                    label = "settings_scroll_speed",
                    type = "number",
                    min = 10,
                    max = 50,
                    step = 5,
                    text = function(value)
                        return value
                    end,
                    read = function()
                        return Save.Read("scroll_speed")
                    end,
                    write = function(value)
                        Save.Write("scroll_speed", value)
                    end
                },
                {
                    label = "settings_color_lane1",
                    type = "color",
                    read = function()
                        return Save.Read("note_colors.1")
                    end,
                    write = function(value)
                        Save.Write("note_colors.1", value)
                    end
                },
                {
                    label = "settings_color_lane2",
                    type = "color",
                    read = function()
                        return Save.Read("note_colors.2")
                    end,
                    write = function(value)
                        Save.Write("note_colors.2", value)
                    end
                },
                {
                    label = "settings_color_lane3",
                    type = "color",
                    read = function()
                        return Save.Read("note_colors.3")
                    end,
                    write = function(value)
                        Save.Write("note_colors.3", value)
                    end
                },
                {
                    label = "settings_color_lane4",
                    type = "color",
                    read = function()
                        return Save.Read("note_colors.4")
                    end,
                    write = function(value)
                        Save.Write("note_colors.4", value)
                    end
                },
                {
                    label = "settings_color_mine",
                    type = "color",
                    read = function()
                        return Save.Read("mine_color")
                    end,
                    write = function(value)
                        Save.Write("mine_color", value)
                    end
                },
                {
                    label = "settings_border",
                    type = "action",
                    run = function()
                        SceneManager.Transition("scenes/border")
                    end
                },
                {
                    label = "settings_note_skin",
                    type = "number",
                    min = 1,
                    max = #NoteFontOptions,
                    step = 1,
                    noFineStep = true,
                    text = function(value)
                        return NoteFontOptions[value]:upper():gsub("_", " ")
                    end,
                    read = function()
                        return table.index(NoteFontOptions, Save.Read("note_skin")) or 1
                    end,
                    write = function(value)
                        Save.Write("note_skin", NoteFontOptions[value])
                        NoteFont = NoteFonts[NoteFontOptions[value]]
                    end
                },
                {
                    label = "settings_show_judgements",
                    type = "toggle",
                    read = function()
                        return Save.Read("show_judgements")
                    end,
                    write = function(value)
                        Save.Write("show_judgements", value)
                    end
                },
                {
                    label = "settings_particles",
                    type = "toggle",
                    read = function()
                        return Save.Read("particles")
                    end,
                    write = function(value)
                        Save.Write("particles", value)
                    end
                },
                {
                    label = "settings_hit_particles",
                    type = "number",
                    min = 0,
                    max = #NoteRatings,
                    step = 1,
                    noFineStep = true,
                    enable = function()
                        return Save.Read("particles")
                    end,
                    text = function(value)
                        return Localize(value == 0 and "settings_off" or "judgement_"..NoteRatings[value].name)
                    end,
                    read = function()
                        return Save.Read("particle_judgement")
                    end,
                    write = function(value)
                        Save.Write("particle_judgement", value)
                    end
                },
                {
                    label = "settings_hold_particles",
                    type = "toggle",
                    enable = function()
                        return Save.Read("particles")
                    end,
                    read = function()
                        return Save.Read("hold_particles")
                    end,
                    write = function(value)
                        Save.Write("hold_particles", value)
                    end
                }
            }
        },
        {
            label = "settings_misc",
            type = "menu",
            options = {
                {
                    label = "settings_discord_rpc_level",
                    type = "number",
                    min = RPCLevels.OFF,
                    max = RPCLevels.FULL,
                    step = 1,
                    noFineStep = true,
                    enable = function()
                        return Discord.hasRPC()
                    end,
                    text = function(value)
                        if value == RPCLevels.OFF then return Localize("settings_discord_rpc_level_off") end
                        if value == RPCLevels.PLAYING then return Localize("settings_discord_rpc_level_playing") end
                        if value == RPCLevels.PARTIAL then return Localize("settings_discord_rpc_level_partial") end
                        if value == RPCLevels.FULL then return Localize("settings_discord_rpc_level_full") end
                        return "UNKNOWN"
                    end,
                    read = function()
                        return SystemSettings.discord_rpc_level
                    end,
                    write = function(value)
                        SystemSettings.discord_rpc_level = value
                        if value == RPCLevels.OFF then
                            Discord.stop()
                        else
                            if not Discord.running then
                                Discord.start()
                            end
                            if SystemSettings.discord_rpc_level > RPCLevels.PLAYING then
                                Discord.setActivity("Not playing")
                            else
                                Discord.setActivity()
                            end
                            Discord.updatePresence()
                        end
                    end
                },
                {
                    label = "settings_set_language",
                    type = "action",
                    run = function()
                        SceneManager.Transition("scenes/language", {destination = "settings", transition = true, quitOnFail = false})
                    end
                },
                {
                    label = "settings_open_save_folder",
                    type = "action",
                    run = function()
                        love.system.openURL("file://"..love.filesystem.getSaveDirectory())
                    end
                },
                {
                    label = "settings_delete_scores",
                    danger = true,
                    type = "action",
                    run = function()
                        SettingsAskToDeleteScores = true
                        SettingsConfirmTimer = 0
                    end
                },
                {
                    label = "settings_delete_data",
                    danger = true,
                    type = "action",
                    run = function()
                        SettingsAskToDelete = true
                        SettingsConfirmTimer = 0
                    end
                }
            }
        }
    }
}

function scene.action(a)
    if a == "*" then return end

    if SettingsColorSelector then
        if a == "back" then
            SettingsColorSelector[1].write(SettingsColorSelector[5]+1)
            SettingsColorSelector = nil
        elseif a == "confirm" then
            SettingsColorSelector[1].write(SettingsColorSelector[3] + SettingsColorSelector[4]*4 + 1)
            SettingsColorSelector = nil
        else
            if a == "left" then
                SettingsColorSelector[3] = (SettingsColorSelector[3] - 1) % 4
            end
            if a == "right" then
                SettingsColorSelector[3] = (SettingsColorSelector[3] + 1) % 4
            end
            if a == "up" then
                SettingsColorSelector[4] = (SettingsColorSelector[4] - 1) % 4
            end
            if a == "down" then
                SettingsColorSelector[4] = (SettingsColorSelector[4] + 1) % 4
            end
            SettingsColorSelector[1].write(SettingsColorSelector[3] + SettingsColorSelector[4]*4 + 1)
        end
        local colorIndexes = Save.Read("note_colors") or {ColorID.LIGHT_RED, ColorID.YELLOW, ColorID.LIGHT_GREEN, ColorID.LIGHT_BLUE}
        NoteColors = {
            ColorTransitionTable[colorIndexes[1]],
            ColorTransitionTable[colorIndexes[2]],
            ColorTransitionTable[colorIndexes[3]],
            ColorTransitionTable[colorIndexes[4]]
        }
        return
    end

    if a == "back" then
        if SettingsAskToDelete or SettingsAskToDeleteScores then
            SettingsAskToDelete = false
            SettingsAskToDeleteScores = false
            return
        end

        if #SettingsStack > 0 then
            local pop = table.remove(SettingsStack, #SettingsStack)
            SettingsCurrent = pop[1]
            SettingsSelection = pop[2]
            SettingsView = SettingsSelection
        else
            SceneManager.Transition("scenes/menu")
        end
    end
    if a == "up" then
        SettingsSelection = (SettingsSelection - 1) % #SettingsCurrent.options
        PlayNavSound()
    end
    if a == "down" then
        SettingsSelection = (SettingsSelection + 1) % #SettingsCurrent.options
        PlayNavSound()
    end
    if SettingsCurrent.options[SettingsSelection+1] then
        local cur = SettingsCurrent.options[SettingsSelection+1]
        local t = cur.type
        local write = cur.write
        local read = cur.read

        local enabled = true
        if type(cur.enable) == "function" then
            enabled = cur.enable()
        end
        if not enabled then
            return
        end

        if t == "key" then
            if a == "right" then
                SettingsSelection2 = (SettingsSelection2 + 1) % 2
                PlayNavSound()
            end
            if a == "left" then
                SettingsSelection2 = (SettingsSelection2 - 1) % 2
                PlayNavSound()
            end
        end

        if a == "confirm" then
            if SettingsAskToDelete then
                if SettingsConfirmTimer >= 3 then
                    local function deleteAll(dir)
                        for _,itm in ipairs(love.filesystem.getDirectoryItems(dir)) do
                            if love.filesystem.getInfo(dir.."/"..itm).type == "directory" then
                                deleteAll(dir.."/"..itm)
                            end
                            love.filesystem.remove(dir.."/"..itm)
                        end
                    end
                    deleteAll("")
                    DoNotSave = true
                    love.event.quit("restart")
                end
                return
            end

            if SettingsAskToDeleteScores then
                if SettingsConfirmTimer >= 3 then
                    Save.Write("songs", {})
                    SettingsAskToDeleteScores = false
                end
                return
            end
            
            -- menus, toggles, and keys use this
            if t == "menu" then
                table.insert(SettingsStack, {SettingsCurrent,SettingsSelection})
                SettingsCurrent = cur
                SettingsSelection = 0
                SettingsView = SettingsSelection
            end
            if t == "key" then
                rebinding = {cur,SettingsSelection2}
                rebindTime = 5
            end
            if t == "action" then
                cur.run()
            end
            if t == "color" then
                local col = read()-1
                SettingsColorSelector = {cur,SettingsSelection+1,col%4,math.floor(col/4),col}
            end
        end
        if a == "confirm" or a == "right" or a == "left" then
            if t == "toggle" then
                write(not read())
            end
        end
        if t == "number" then
            local m,M,s = cur.min or 0, cur.max or 1, cur.step or 0.1
            if not cur.noFineStep then
                if love.keyboard.isDown("lshift") then
                    s = s * 2
                end
                if love.keyboard.isDown("lctrl") then
                    s = s / 5
                end
            end
            if a == "right" then
                write(math.max(m,math.min(M, read() + s)))
            end
            if a == "left" then
                write(math.max(m,math.min(M, read() - s)))
            end
        end
        if t == "color" then
            if a == "right" then
                write((read()%16)+1)
            end
            if a == "left" then
                write(((read()-2)%16)+1)
            end
            local colorIndexes = Save.Read("note_colors") or {ColorID.LIGHT_RED, ColorID.YELLOW, ColorID.LIGHT_GREEN, ColorID.LIGHT_BLUE}
            NoteColors = {
                ColorTransitionTable[colorIndexes[1]],
                ColorTransitionTable[colorIndexes[2]],
                ColorTransitionTable[colorIndexes[3]],
                ColorTransitionTable[colorIndexes[4]]
            }
        end
    end
end

function scene.gamepadpressed(stick,button)
    if rebinding then
        rebinding[1].write(button,"gbutton",SettingsSelection2+1)
        rebinding = nil
        return true
    end
end

---@param stick love.Joystick
---@param axis love.GamepadAxis
---@param value number
function scene.gamepadaxis(stick,axis,value)
    if math.abs(value) >= 0.5 and rebinding then
        rebinding[1].write(axis,"gtrigger",SettingsSelection2+1)
        rebinding = nil
        return true
    end
end

function scene.keypressed(k)
    if rebinding then
        rebinding[1].write(k,"key",SettingsSelection2+1)
        rebinding = nil
        return true
    end
end

function scene.load(args)
    StartMenuBGM()
    SettingsColorSelector = nil
    if not args.stay then
        SettingsSelection = 0
        SettingsSelection2 = 0
        SettingsView = 0
        SettingsStack = {}
        SettingsCurrent = SettingsRoot
    else
        SettingsSelection = SettingsSelection or 0
        SettingsSelection2 = SettingsSelection2 or 0
        SettingsView = SettingsView or 0
        SettingsStack = SettingsStack or {}
        SettingsCurrent = SettingsCurrent or SettingsRoot
    end
    for _,note in ipairs(SettingsChart) do
        note.destroyed = false
        note.heldFor = nil
        note.holding = nil
        if NoteTypes[note.type].reset then
            NoteTypes[note.type].reset(note)
        end
    end
end

local chartTime = -1
local chartX = 50

local pressAmounts = {}
local hitAmounts = {}
for i = 1, 4 do
    pressAmounts[i] = 0
    hitAmounts[i] = 0
end

local beatCount = 0

function scene.update(dt)
    if SettingsAskToDelete or SettingsAskToDeleteScores then SettingsConfirmTimer = SettingsConfirmTimer + dt end

    if rebinding and rebindTime > 0 then
        rebindTime = rebindTime - dt
        if rebindTime <= 0 then
            rebinding = nil
        end
    end

    chartTime = chartTime + dt
    if chartTime >= SixteenthsToSeconds(32,60) then
        chartTime = chartTime - SixteenthsToSeconds(32,60)
        for _,note in ipairs(SettingsChart) do
            note.destroyed = false
            note.heldFor = nil
            note.holding = nil
            if NoteTypes[note.type].reset then
                NoteTypes[note.type].reset(note)
            end
        end
    end

    local blend = math.pow(1/((5/4)^60), dt)
    SettingsView = blend*(SettingsView-SettingsSelection)+SettingsSelection
    if math.abs(SettingsSelection-SettingsView) <= 8/128 then
        SettingsView = SettingsSelection
    end

    local lastBeatCount = beatCount
    beatCount = chartTime*4

    do
        local i = 1
        local num = #SettingsChart
        while i <= num do
            local note = SettingsChart[i]
            if note.destroyed then
                goto continue
            end
            do
                local pos = note.time-chartTime
                if pos > 0.5 then -- too far for us to care
                    i = num
                    break
                end
                if pos <= 0 then
                    local t = NoteTypes[note.type]
                    if not t.autoplayIgnores then
                        local hit = true
                        if t.hit then
                            hit = false
                            local a,b = math.min(note.lane, note.lane+(note.type == "merge" and note.extra.dir or 0)),math.max(note.lane, note.lane+(note.type == "merge" and note.extra.dir or 0))
                            for l = 0, 4-1 do
                                local marked = l >= a and l <= b
                                if marked then
                                    pressAmounts[l+1] = 32
                                    hitAmounts[l+1] = 1
                                    if (note.heldFor or 0) <= 0 then
                                        if Save.Read("particle_judgement") > 0 then
                                            local x = chartX + (l)*4 + 1
                                            for _=1, 4 do
                                                local drawPos = (8)+(15)
                                                table.insert(Particles, {id = "powerhit", x = x*8+12, y = drawPos*16-16, vx = (love.math.random()*2-1)*64, vy = -(love.math.random()*2)*32, life = (love.math.random()*0.5+0.5)*0.25, color = OverchargeColors[love.math.random(1,#OverchargeColors)], char = "¤"})
                                            end
                                        end
                                    end
                                end
                                hit = true
                            end
                        end
                        if hit then
                            if note.holding and (lastBeatCount%0.5) > (beatCount%0.5) and Save.Read("hold_particles") then
                                local x = chartX + (note.lane)*4 + 1
                                for _=1, 4 do
                                    local drawPos = (8)+(15)
                                    table.insert(Particles, {id = "holdgrind", x = x*8+12, y = drawPos*16-16, vx = (love.math.random()*2-1)*32, vy = -(love.math.random()*2)*64, life = (love.math.random()*0.5+0.5)*0.25, color = NoteColors[note.lane+1][3], char = "¤"})
                                end
                            end

                            if note.length <= 0 then
                                note.destroyed = true
                                i = i - 1
                            else
                                note.holding = true
                            end
                        end
                    end
                end
                if note.holding and pos <= 0 then
                    if note.length > 0 then
                        local lastHeldFor = note.heldFor or 0
                        note.heldFor = math.min(note.length, lastHeldFor + dt)
                        HitAmounts[note.lane+1] = 1
                        if note.heldFor >= note.length then
                            note.destroyed = true
                            i = i - 1
                        end
                        PressAmounts[note.lane+1] = 32
                    end
                end
                local t = NoteTypes[note.type]
                if pos <= (t.missImmediately and 0 or -0.25) then
                    local permitted = true
                    note.destroyed = true
                    -- if t.miss then
                    --     permitted = t.miss(note) or permitted
                    -- end
                end
            end
            ::continue::
            i = i + 1
            num = #SettingsChart
        end
    end

    for i = 1, 4 do
        pressAmounts[i] = math.max(0, math.min(math.huge, (pressAmounts[i] or 0) + dt*8*(-1/dt)))
        hitAmounts[i] = math.max(0, math.min(1, (hitAmounts[i] or 0) - dt*8))
    end
    do
        local i = 1
        local num = #Particles
        while i <= num do
            local particle = Particles[i]
            particle.x = particle.x + particle.vx * dt
            particle.y = particle.y + particle.vy * dt
            particle.life = particle.life - dt
            if particle.life <= 0 then
                table.remove(Particles, i)
                i = i - 1
            end
            i = i + 1
            num = #Particles
        end
    end
end

local settingsText = love.graphics.newImage("images/title/settings.png")

function scene.draw()
    local binds = {
        back = BindDisplayMode == 1 and Save.Keybind("back")[2] or Save.Keybind("back")[1],
        confirm = BindDisplayMode == 1 and Save.Keybind("confirm")[2] or Save.Keybind("confirm")[1]
    }

    local labelStack = {}
    for _,itm in ipairs(SettingsStack) do
        if itm[1].label then
            table.insert(labelStack, Localize(itm[1].label))
        end
    end
    if SettingsCurrent.label then
        table.insert(labelStack, Localize(SettingsCurrent.label))
    end

    local menuX = SettingsCurrent.x or 0
    local menuY = 0
    local y = SettingsView-2
    for i,option in ipairs(SettingsCurrent.options) do
        if option.type == "key" then
            -- special behavior...
            local values = {option.read(1),option.read(2)}
            local itmY = (i-y)*80+menuY
            local itmX = (640-128)/2+menuX
            love.graphics.setColor(TerminalColors[SettingsSelection == i-1 and ColorID.WHITE or ColorID.DARK_GRAY])
            love.graphics.printf(Localize(option.label) or "", itmX-144, itmY+16, 128, "center")
            for j = 1, 2 do
                local text = KeyLabel(values[j])
                if rebinding and (rebinding[1] == option and rebinding[2] == j-1) then
                    text = "[...]"
                end
                love.graphics.setColor(TerminalColors[(SettingsSelection == i-1 and SettingsSelection2 == j-1) and ColorID.WHITE or ColorID.DARK_GRAY])
                DrawBoxHalfWidth(itmX/8-1 + (j-1)*18, itmY/16-1, 128/8, 3)
                love.graphics.printf(text:upper(), itmX + (j-1)*144, itmY+16, 128, "center")
            end
            love.graphics.setFont(Font)
        else
            local enabled = true
            if type(option.enable) == "function" then
                enabled = option.enable()
            end
            love.graphics.setColor(TerminalColors[option.danger and (SettingsSelection == i-1 and ColorID.LIGHT_RED or ColorID.RED) or (SettingsSelection == i-1 and ColorID.WHITE or ColorID.DARK_GRAY)])
            local text = ""
            local value
            if option.type ~= "menu" and option.type ~= "label" and option.type ~= "action" then
                text = option.read()
                value = option.read()
                if option.type == "toggle" then
                    text = Localize(text and "settings_on" or "settings_off")
                end
                if type(option.text) == "function" then
                    text = option.text(text)
                end
            end
            if not enabled then
                text = Localize("settings_disabled")
            end
            local itmY = (i-y)*80+menuY
            local itmX = (640-256)/2+menuX
            DrawBoxHalfWidth(itmX/8-1, itmY/16-1, 256/8, 3)
            love.graphics.printf(Localize(option.label) or "", itmX, itmY+((option.type == "menu" or option.type == "action") and 16 or 0), 256, "center")
            if option.type == "color" then
                love.graphics.setColor(TerminalColors[tonumber(text) or 1])
                love.graphics.rectangle("fill", itmX+(256-16)/2, itmY+32, 16, 16)
            else
                love.graphics.setColor(TerminalColors[option.danger and (SettingsSelection == i-1 and ColorID.LIGHT_RED or ColorID.RED) or (SettingsSelection == i-1 and ColorID.LIGHT_GRAY or ColorID.DARK_GRAY)])
                love.graphics.printf(tostring(text), itmX, itmY+32, 256, "center")
            end
            if option.type == "number" then
                love.graphics.setColor(TerminalColors[option.danger and (SettingsSelection == i-1 and ColorID.LIGHT_RED or ColorID.RED) or (SettingsSelection == i-1 and ColorID.WHITE or ColorID.DARK_GRAY)])
                if value > (option.min or -math.huge) and enabled then love.graphics.print("◁", itmX+28, itmY+16) end
                if value < (option.max or math.huge) and enabled then love.graphics.print("▷", itmX+220, itmY+16) end
            end
        end
    end

    if SettingsCurrent.showChart then
        -- Chart
        menuY = menuY + 32

        love.graphics.setColor(TerminalColors[ColorID.WHITE])
        DrawBoxHalfWidth(chartX, 7 + menuY/16, 15, 16)

        love.graphics.setColor(TerminalColors[ColorID.DARK_GRAY])
        for i = 1, 3 do
            local x = chartX+(i-1)*4 + 1
            love.graphics.print(("   ┊\n"):rep(16), x*8, 8*16 + menuY)
        end
        do
            local drawPos = (8)+(15)
            if drawPos >= 8 and drawPos <= 25 then
                love.graphics.print("┈┈┈"..("╬┈┈┈"):rep(4-1), (chartX+1)*8, drawPos*16-16 + menuY)
            end
        end
        -- End Chart

        for i = 1, 4 do
            local x = chartX + (i-1)*4 + 1
            local v = math.ceil(math.min(1,pressAmounts[i])+hitAmounts[i]*2)
            if v > 0 then
                local drawPos = (8)+(15)
                love.graphics.setColor(TerminalColors[NoteColors[((i-1)%(#NoteColors))+1][v+1]])
                love.graphics.print("███", x*8 + AnaglyphSide*0.75, drawPos*16-16 + menuY)
            end
        end
        
        love.graphics.setColor(TerminalColors[ColorID.WHITE])
        love.graphics.setFont(NoteFont)
        for _,note in ipairs(SettingsChart) do
            if not note.destroyed then
                local t = NoteTypes[note.type]
                if t then
                    t.draw(note, chartTime, Save.Read("scroll_speed"), 8 + menuY/16, nil, chartX+2, false)
                end
            end
        end
        love.graphics.setFont(Font)
        love.graphics.setColor(TerminalColors[ColorID.WHITE])
        if Save.Read("particles") then
            love.graphics.setFont(LegacyFont)
            for _,particle in ipairs(Particles) do
                love.graphics.setColor(TerminalColors[particle.color])
                love.graphics.print(particle.char, particle.x-4, particle.y-8 + menuY)
            end
            love.graphics.setFont(Font)
        end
    end

    love.graphics.setColor(TerminalColors[ColorID.WHITE])
    
    if SettingsColorSelector then
        local itmY = (SettingsColorSelector[2]-y)*80-16*5
        local itmX = (128)/2+menuX+4

        love.graphics.setColor(TerminalColors[ColorID.WHITE])
        DrawBoxHalfWidth(20+itmX/8-1, itmY/16, 23, 12)
        for Y = 0, 3 do
            for X = 0, 3 do
                local bx,by = (20+itmX/8-1+(X*6)+2.5)*8, (itmY/16+(Y*3)+2)*16
                love.graphics.setColor(TerminalColors[(SettingsColorSelector[3] == X and SettingsColorSelector[4] == Y) and ColorID.WHITE or ColorID.DARK_GRAY])
                DrawBoxHalfWidth(20+itmX/8-1+(X*6)+1, itmY/16+(Y*3)+1, 3, 1)
                love.graphics.setColor(TerminalColors[X+Y*4+1])
                love.graphics.rectangle("fill", bx, by, 16, 16)
            end
        end
    end

    love.graphics.setColor(TerminalColors[ColorID.WHITE])
    DrawBoxHalfWidth(2, 1, 74, 3)
    love.graphics.draw(settingsText, 320, 32, 0, 2, 2, settingsText:getWidth()/2, 0)

    if #labelStack > 0 then
        DrawBoxHalfWidth(2, 6, 74, 1)
        DrawText(table.concat(labelStack, " / "), 0, 112, 640, "center")
    end

    if SettingsAskToDelete then
        love.graphics.setColor(0,0,0,0.75)
        love.graphics.rectangle("fill", 0, 0, 640, 480)
        love.graphics.setColor(TerminalColors[ColorID.WHITE])
        local w = 36
        local h = 10
        local x = 40-w/2-1
        local Y = 15-h/2-1
        love.graphics.setColor(0,0,0,0.75)
        love.graphics.rectangle("fill", 0, 0, 640, 480)
        love.graphics.setColor(1,1,1)
        DrawBoxHalfWidth(x, Y, w, h)
        DrawText(Localize("warning_delete_data"), x*8+16, Y*16+16, w*8-16, "center")
        DrawText(Localize("nav_no", KeyLabel(binds.back)), x*8+16, (Y+h)*16, w*8-16, "left")
        love.graphics.setColor(TerminalColors[SettingsConfirmTimer >= 3 and ColorID.LIGHT_RED or ColorID.DARK_GRAY])
        DrawText(Localize("nav_yes", KeyLabel(binds.confirm)), x*8+16, (Y+h)*16, w*8-16, "right")
    end

    if SettingsAskToDeleteScores then
        love.graphics.setColor(0,0,0,0.75)
        love.graphics.rectangle("fill", 0, 0, 640, 480)
        love.graphics.setColor(TerminalColors[ColorID.WHITE])
        local w = 36
        local h = 8
        local x = 40-w/2-1
        local Y = 15-h/2-1
        love.graphics.setColor(0,0,0,0.75)
        love.graphics.rectangle("fill", 0, 0, 640, 480)
        love.graphics.setColor(1,1,1)
        DrawBoxHalfWidth(x, Y, w, h)
        DrawText(Localize("warning_delete_scores"), x*8+16, Y*16+16, w*8-16, "center")
        DrawText(Localize("nav_no", KeyLabel(binds.back)), x*8+16, (Y+h)*16, w*8-16, "left")
        love.graphics.setColor(TerminalColors[SettingsConfirmTimer >= 3 and ColorID.LIGHT_RED or ColorID.DARK_GRAY])
        DrawText(Localize("nav_yes", KeyLabel(binds.confirm)), x*8+16, (Y+h)*16, w*8-16, "right")
    end
end

return scene