local scene = {}

---@type love.Source|nil
local preview = nil
local previewTimes = {0,math.huge}
local hiddenAmbience = love.audio.newSource("sounds/ominous_ambience.ogg", "stream")
hiddenAmbience:setLooping(true)
local lockImage = love.graphics.newImage("images/lock.png")
local hiddenCover = love.graphics.newImage("images/cover/hidden.png")
local songselectText = love.graphics.newImage("images/title/songselect.png")

local askToDelete = nil
local askToDeleteDiff = nil

local askToDeleteInvalid = false
local askToDeleteInvalidTime = 0

local sortDisplayTime = 0

local versionWarning = nil

local overvoltWarning = false
local shouldOvervoltWarning = love.filesystem.getInfo("hideovwarning") == nil

local sortMethods = {
    {"default", function(a,b)
        return (table.index(scene.disk.normalSongs, a) or table.index(scene.disk.overvoltSongs, a)) < (table.index(scene.disk.normalSongs, b) or table.index(scene.disk.overvoltSongs, b))
    end, false},
    {"title", function(a,b)
        return ((a.songData or {}).name or "") < ((b.songData or {}).name or "")
    end, false},
    {"artist", function(a,b)
        local author1 = ((a.songData or {}).author or "")
        local author2 = ((b.songData or {}).author or "")
        if author1 == author2 then
            return (table.index(scene.disk.normalSongs, a) or table.index(scene.disk.overvoltSongs, a)) < (table.index(scene.disk.normalSongs, b) or table.index(scene.disk.overvoltSongs, b))
        end
        return author1 < author2
    end, false},
    {"difficulty", function(a,b)
        local diff1 = SongDifficultyOrder[SongSelectDifficulty]
        local diff2 = SongDifficultyOrder[SongSelectDifficulty]
        do
            if not table.index(a.difficulties, diff1) then
                for i = 1, 6 do
                    local i1 = table.index(a.difficulties, SongDifficultyOrder[SongSelectDifficulty+i])
                    if i1 then
                        diff1 = a.difficulties[i1]
                        break
                    end
                    local i2 = table.index(a.difficulties, SongDifficultyOrder[SongSelectDifficulty-i])
                    if i2 then
                        diff1 = a.difficulties[i2]
                        break
                    end
                end
            end
        end
        do
            if not table.index(b.difficulties, diff2) then
                for i = 1, 6 do
                    local i1 = table.index(b.difficulties, SongDifficultyOrder[SongSelectDifficulty+i])
                    if i1 then
                        diff2 = b.difficulties[i1]
                        break
                    end
                    local i2 = table.index(b.difficulties, SongDifficultyOrder[SongSelectDifficulty-i])
                    if i2 then
                        diff2 = b.difficulties[i2]
                        break
                    end
                end
            end
        end
        return a.songData:getLevel(diff1) < b.songData:getLevel(diff2)
    end, true},
    {"duration", function(a,b)
        local source1 = Assets.Source((a.songData or {}).songPath)
        local source2 = Assets.Source((b.songData or {}).songPath)
        local dur1 = 0
        local dur2 = 0
        if source1 then dur1 = source1:getDuration("seconds") end
        if source2 then dur2 = source2:getDuration("seconds") end
        return dur1 < dur2
    end, false}
}

function SongSelectSetSelectedSong(song, difficulty)
    local last = (scene.selected or {}).identifier
    
    difficulty = difficulty or SongDifficultyOrder[SongSelectDifficulty]
    local set = (difficulty == "overvolt" or difficulty == "hidden") and scene.sortedOvervolt or scene.sortedNormal
    local item = set[song]
    if not item then
        return
    end
    for i = 1, #set do
        if set[i] == item then
            SongSelectSelectedSong = i
            break
        end
    end
    SongSelectOffsetView:start(item.position * 128, "outExpo", 0.5)

    ---@type SongData
    local data = item.songData

    local j = table.index(SongDifficultyOrder, difficulty)
    if not table.index(item.difficulties, difficulty) then
        if SongSelectOvervoltMode and (difficulty == "overvolt" or difficulty == "hidden") then
            j = 11-j
        else
            if table.index(item.difficulties, SongDifficultyOrder[math.min(j+1, 4)]) then
                j = math.min(j+1, 4)
            elseif table.index(item.difficulties, SongDifficultyOrder[math.max(j-1, 1)]) then
                j = math.max(j-1, 1)
            else
                for i = 1, 4 do
                    if table.index(item.difficulties, SongDifficultyOrder[(j+i-1)%4+1]) then
                        j = (j+i-1)%4+1
                        break
                    end
                    if table.index(item.difficulties, SongDifficultyOrder[(j-i-1)%4+1]) then
                        j = (j-i-1)%4+1
                        break
                    end
                end
            end
        end
    end

    ---@type number
    ---@diagnostic disable-next-line: assign-type-mismatch
    SongSelectDifficulty = j
    SongSelectDifficultyView:start(SongSelectDifficulty, "outExpo", 0.3)
    difficulty = SongDifficultyOrder[SongSelectDifficulty]

    local wasOvervolt = SongSelectOvervoltMode
    SongSelectOvervoltMode = difficulty == "overvolt" or difficulty == "hidden"
    if wasOvervolt ~= SongSelectOvervoltMode then
        MissTime = 2
        SongSelectDifficultyView:set(SongSelectDifficultyView.target)
        SongSelectOffsetView:set(SongSelectOffsetView.target)
        if SongSelectOvervoltMode and shouldOvervoltWarning then
            shouldOvervoltWarning = false
            overvoltWarning = true
            love.filesystem.write("hideovwarning", "")
        end
    end
    
    set = SongSelectOvervoltMode and scene.sortedOvervolt or scene.sortedNormal
    scene.selected = set[SongSelectSelectedSong]

    local hide = ((scene.selected or {}).lock or {}).hideUntilUnlocked and not ((scene.selected or {}).unlocks or {})[difficulty].passed
    local nextPreview = hide and hiddenAmbience or Assets.Preview(data.songPath, data.songPreview)
    if nextPreview and nextPreview ~= preview then
        local times = {previewTimes[1], previewTimes[2]}
        local stopTime = 0
        if preview then
            stopTime = preview:tell("seconds")
            preview:stop()
        end
        previewTimes = data.songPreview or {0,math.huge}
        preview = nextPreview
        preview:setLooping(true)
        preview:setVolume(SystemSettings.song_volume)
        preview:play()
        if data.keepPreview and last == (scene.selected or {}).linkedTo then
            local t = math.max(0, math.min(1, stopTime/(times[2]-times[1])))
            local T = t*(previewTimes[2]-previewTimes[1])
            preview:seek(T, "seconds")
        end
    end
end

function SongSelectSortSongs(method)
    table.sort(scene.sortedNormal, method[2])
    table.sort(scene.sortedOvervolt, method[2])
    for i,itm in ipairs(scene.sortedNormal) do
        itm.position = i-1
    end
    for i,itm in ipairs(scene.sortedOvervolt) do
        itm.position = i-1
    end
    local set = SongSelectOvervoltMode and scene.sortedOvervolt or scene.sortedNormal
    for i = 1, #set do
        if set[i] == scene.selected then
            SongSelectSelectedSong = i
            SongSelectOffsetView:start(scene.selected.position * 128, "outExpo", 0.5)
            break
        end
    end
end

function scene.load(args)
    preview = nil
    ---@type Easer
    SongSelectOffsetView = SongSelectOffsetView or Easer:new(0)
    SongSelectSelectedSong = SongSelectSelectedSong or 1
    SongSelectSelectedSection = SongSelectSelectedSection or 1
    SongSelectDifficulty = SongSelectDifficulty or 3
    SongSelectDifficultyView = SongSelectDifficultyView or Easer:new(SongSelectDifficulty)
    SongSelectOvervoltMode = SongSelectOvervoltMode or false

    if (args.campaign or SongSelectCampaign) ~= SongSelectCampaign then
        SongSelectSelectedSong = 1
        SongSelectSelectedSection = 1
        SongSelectDifficulty = 3
        SongSelectDifficultyView:set(SongSelectDifficulty)
        SongSelectOffsetView:set(0)
        SongSelectOvervoltMode = false
    end

    SongSelectAutoplayOption = SongSelectAutoplayOption or 0
    SongSelectSongSpeed = SongSelectSongSpeed or 1

    SongSelectCampaign = args.campaign or SongSelectCampaign or "mainline"

    scene.disk = SongDisk.Disks[SongSelectCampaign]
    scene.chargeMetrics = scene.disk.metrics

    scene.source = args.source or "songdiskselect"
    scene.destination = args.destination or "game"

    scene.sortedNormal = {}
    scene.sortedOvervolt = {}

    scene.invalidScoresFound = {}
    scene.invalidScores = {}
    scene.invalidChartsText = ""

    scene.select = false
    scene.selectAnim = Easer:new(0)

    for _,song in ipairs(scene.disk.allSongs) do
        song.unlocks = {}
        for _,diff in ipairs(SongDifficultyOrder) do
            if not song.lock then
                song.unlocks[diff] = {passed = true}
            else
                song.unlocks[diff] = song.lock:check(scene.disk, diff)
            end
            local score = Save.Read("songs."..(song.scorePrefix or "")..song.identifier.."."..diff)
            if score and song.songData then
                local chart = song.songData:loadChart(diff)
                if chart then
                    if score.key ~= chart.scoreKey and not scene.invalidScoresFound[song.identifier.."."..diff] then
                        local name = song.songData.name .. " - " .. Localize("difficulty_" .. diff)
                        table.insert(scene.invalidScores, {song, diff, name, chart.scoreKey})
                        scene.invalidScoresFound[song.identifier.."."..diff] = true
                        scene.invalidChartsText = scene.invalidChartsText .. name .. "\n"
                    end
                end
            end
        end
    end
    
    if #scene.invalidScores > 0 then
        scene.invalidChartsText = scene.invalidChartsText:sub(1,-2)
        askToDeleteInvalid = true
        askToDeleteInvalidTime = 0
    end

    for i,song in pairs(scene.disk.normalSongs) do scene.sortedNormal[i] = song end
    for i,song in pairs(scene.disk.overvoltSongs) do scene.sortedOvervolt[i] = song end

    SongSelectSortMethod = SongSelectSortMethod or 1

    local set = SongSelectOvervoltMode and scene.sortedOvervolt or scene.sortedNormal
    if #scene.disk.normalSongs < 1 then
        set = scene.sortedOvervolt
        SongSelectOvervoltMode = true
        SongSelectDifficulty = 5
    end

    SongSelectSortSongs(sortMethods[SongSelectSortMethod])
    scene.selected = set[SongSelectSelectedSong]

    SongSelectHasNormal = #scene.disk.normalSongs > 0
    SongSelectHasOvervolt = #scene.disk.overvoltSongs > 0

    SongSelectOvervoltUnlocked = false
    for _,song in ipairs(scene.disk.overvoltSongs) do
        for _,diff in ipairs(song.difficulties) do
            if song.lock and song.lock:check(scene.disk, diff).passed then
                SongSelectOvervoltUnlocked = true
                break
            end
        end
        if SongSelectOvervoltUnlocked then break end
    end

    if scene.selected then
        SongSelectSetSelectedSong(scene.selected.identifier, SongDifficultyOrder[SongSelectDifficulty])
    else
        preview = hiddenAmbience
        preview:setLooping(true)
        preview:setVolume(SystemSettings.song_volume)
        preview:play()
    end

    if SystemSettings.discord_rpc_level > RPCLevels.PLAYING then
        if SystemSettings.discord_rpc_level == RPCLevels.FULL then
            Discord.setActivity("Selecting a song", "Viewing disk " .. scene.disk.name)
        elseif SystemSettings.discord_rpc_level == RPCLevels.PARTIAL then
            Discord.setActivity("Selecting a song")
        end
        Discord.updatePresence()
    end
end

function scene.action(a)
    if SceneManager.TransitionState.Transitioning then return end
    
    if askToDeleteInvalid then
        if askToDeleteInvalidTime >= 3 then
            if a == "confirm" then
                for _,entry in ipairs(scene.invalidScores) do
                    Save.Write("songs."..(entry[1].scorePrefix or "")..entry[1].identifier.."."..entry[2], nil)
                end
                askToDeleteInvalid = false
            end
            if a == "back" then
                for _,entry in ipairs(scene.invalidScores) do
                    Save.Write("songs."..(entry[1].scorePrefix or "")..entry[1].identifier.."."..entry[2]..".key", entry[4])
                end
                askToDeleteInvalid = false
            end
        end
        return
    end

    if a == "sort" then
        SongSelectSortMethod = (SongSelectSortMethod % #sortMethods) + 1
        SongSelectSortSongs(sortMethods[SongSelectSortMethod])
        sortDisplayTime = 1
    end
    if a == "back" then
        if overvoltWarning then
            overvoltWarning = false
            return
        end
        if versionWarning then
            versionWarning = nil
            return
        end
        if scene.select then
            scene.select = false
            scene.selectAnim:start(0, "outQuint", 0.5)
            return
        end
        if preview then preview:stop() end
        SceneManager.Transition("scenes/" .. scene.source)
    end

    if scene.select then
        if a == "left" then
            if scene.select == 0 and scene.selected then
                if scene.selected.songData then
                    local diff = table.index(scene.selected.difficulties, SongDifficultyOrder[SongSelectDifficulty])
                    diff = (diff - 2) % #scene.selected.difficulties +1
                    SongSelectDifficulty = table.index(SongDifficultyOrder, scene.selected.difficulties[diff])
                end
                SongSelectDifficultyView:start(SongSelectDifficulty, "outExpo", 0.3)
                if sortMethods[SongSelectSortMethod][3] then SongSelectSortSongs(sortMethods[SongSelectSortMethod]) end
            end
            if scene.select == 1 then
                SongSelectAutoplayOption = (SongSelectAutoplayOption - 1) % 3
            end
            if scene.select == 2 then
                Save.Write("scroll_speed", math.max(10, Save.Read("scroll_speed") - 5))
            end
            if scene.select == 3 then
                SongSelectSongSpeed = math.max(0.25, SongSelectSongSpeed - 0.25)
            end
        end
        if a == "right" then
            if scene.select == 0 and scene.selected then
                if scene.selected.songData then
                    local diff = table.index(scene.selected.difficulties, SongDifficultyOrder[SongSelectDifficulty])
                    diff = diff % #scene.selected.difficulties + 1
                    SongSelectDifficulty = table.index(SongDifficultyOrder, scene.selected.difficulties[diff])
                end
                SongSelectDifficultyView:start(SongSelectDifficulty, "outExpo", 0.3)
                if sortMethods[SongSelectSortMethod][3] then SongSelectSortSongs(sortMethods[SongSelectSortMethod]) end
            end
            if scene.select == 1 then
                SongSelectAutoplayOption = (SongSelectAutoplayOption + 1) % 3
            end
            if scene.select == 2 then
                Save.Write("scroll_speed", math.min(50, Save.Read("scroll_speed") + 5))
            end
            if scene.select == 3 then
                SongSelectSongSpeed = math.min(3, SongSelectSongSpeed + 0.25)
            end
        end
        if a == "up" then
            scene.select = (scene.select - 1) % 4
        end
        if a == "down" then
            scene.select = (scene.select + 1) % 4
        end
        if a == "confirm" then
            ---@type SongData
            local data = scene.selected.songData
            local diff = SongDifficultyOrder[SongSelectDifficulty]
            if not data:hasLevel(diff) then return end
            if not scene.selected.unlocks[diff].passed then return end
            local chart = data:loadChart(diff)
            if chart ~= nil and (chart.isOld or chart.isNew or chart.version.name ~= Version.name) and not versionWarning then
                versionWarning = {old = chart.isOld, new = chart.isNew, client = chart.version.name ~= Version.name, version = chart.version}
            else
                versionWarning = nil
                if preview then preview:stop() end
                Autoplay = SongSelectAutoplayOption >= 1
                Showcase = SongSelectAutoplayOption >= 2
                SceneManager.Transition("scenes/" .. scene.destination, {songData = data, difficulty = diff, scorePrefix = scene.selected.scorePrefix, modifiers = {speed = SongSelectSongSpeed}})
            end
        end
        return
    end

    local set = SongSelectOvervoltMode and scene.sortedOvervolt or scene.sortedNormal
    if a == "right" then
        local lastDiff = SongSelectDifficulty
        local sel = set[(SongSelectSelectedSong % #set) + 1]
        if sel then
            SongSelectSetSelectedSong(sel.identifier, SongDifficultyOrder[SongSelectDifficulty])
            if SongSelectDifficulty ~= lastDiff and sortMethods[SongSelectSortMethod][3] then SongSelectSortSongs(sortMethods[SongSelectSortMethod]) end
        end
    end
    if a == "left" then
        local lastDiff = SongSelectDifficulty
        local sel = set[((SongSelectSelectedSong - 2) % #set) + 1]
        if sel then
            SongSelectSetSelectedSong(sel.identifier, SongDifficultyOrder[SongSelectDifficulty])
            if SongSelectDifficulty ~= lastDiff and sortMethods[SongSelectSortMethod][3] then SongSelectSortSongs(sortMethods[SongSelectSortMethod]) end
        end
    end
    -- local selected = set[SongSelectSelectedSong]
    if a == "up" and scene.selected then
        if scene.selected.songData then
            local diff = table.index(scene.selected.difficulties, SongDifficultyOrder[SongSelectDifficulty])
            diff = diff % #scene.selected.difficulties + 1
            SongSelectDifficulty = table.index(SongDifficultyOrder, scene.selected.difficulties[diff])
        end
        SongSelectDifficultyView:start(SongSelectDifficulty, "outExpo", 0.3)
        if sortMethods[SongSelectSortMethod][3] then SongSelectSortSongs(sortMethods[SongSelectSortMethod]) end
    end
    if a == "down" and scene.selected then
        if scene.selected.songData then
            local diff = table.index(scene.selected.difficulties, SongDifficultyOrder[SongSelectDifficulty])
            diff = (diff - 2) % #scene.selected.difficulties +1
            SongSelectDifficulty = table.index(SongDifficultyOrder, scene.selected.difficulties[diff])
        end
        SongSelectDifficultyView:start(SongSelectDifficulty, "outExpo", 0.3)
        if sortMethods[SongSelectSortMethod][3] then SongSelectSortSongs(sortMethods[SongSelectSortMethod]) end
    end
    if a == "overvolt" and #scene.sortedOvervolt > 0 then
        local nextSet = set == scene.sortedNormal and scene.sortedOvervolt or scene.sortedNormal
        local choice = nextSet[(scene.selected or {}).linkedTo or scene.selected.identifier] or nextSet[1]
        if nextSet == scene.sortedOvervolt then
            SongSelectSetSelectedSong(choice.identifier, table.index(choice.difficulties, "overvolt") and "overvolt" or "hidden")
        elseif #nextSet > 0 then
            SongSelectSetSelectedSong(choice.identifier, "extreme")
        end
    end
    if a == "confirm" and scene.selected then
        scene.select = 0
        scene.selectAnim:start(1, "outQuint", 0.5)
    end
    if a == "show_more" then
        scene.showMore = not scene.showMore
    end
end

function scene.update(dt)
    SongSelectOffsetView:update(dt)
    SongSelectDifficultyView:update(dt)
    scene.selectAnim:update(dt)
    sortDisplayTime = sortDisplayTime - dt
    askToDeleteInvalidTime = askToDeleteInvalidTime + dt
end

function scene.draw()
    local binds = {
        back = BindDisplayMode == 1 and Save.Keybind("back")[2] or Save.Keybind("back")[1],
        confirm = BindDisplayMode == 1 and Save.Keybind("confirm")[2] or Save.Keybind("confirm")[1],
        show_more = BindDisplayMode == 1 and Save.Keybind("show_more")[2] or Save.Keybind("show_more")[1],
        overvolt = BindDisplayMode == 1 and Save.Keybind("overvolt")[2] or Save.Keybind("overvolt")[1]
    }

    local set = SongSelectOvervoltMode and scene.sortedOvervolt or scene.sortedNormal
    -- local selected = set[SongSelectSelectedSong]

    local function drawSong(song)
        local pos = song.position * 128
        local x = 320 + pos - SongSelectOffsetView:get()
        local y = 280

        if song == scene.selected then
            x = x + scene.selectAnim:get()*176
            y = y - scene.selectAnim:get()*64
        else
            y = y + scene.selectAnim:get()*128
        end

        if x < -64 or x >= 704 then return end
        if y >= 376 then return end

        local offset = math.max(-1, math.min(1, (pos - SongSelectOffsetView:get())/128))
        local s = 1-(math.abs(offset)*0.25)

        local targetDiff = SongDifficultyOrder[SongSelectDifficulty]
        if not table.index(song.difficulties, targetDiff) then
            for i = 1, 6 do
                local i1 = table.index(song.difficulties, SongDifficultyOrder[SongSelectDifficulty+i])
                if i1 then
                    targetDiff = song.difficulties[i1]
                    break
                end
                local i2 = table.index(song.difficulties, SongDifficultyOrder[SongSelectDifficulty-i])
                if i2 then
                    targetDiff = song.difficulties[i2]
                    break
                end
            end
        end
        local savedRating = Save.Read("songs."..(song.scorePrefix or "")..song.identifier.."."..targetDiff)
        if savedRating and savedRating.fullOvercharge then
            -- draw the overcharge outline
            for Y = -0.5, 5.5 do
                for X = -0.5, 5.5 do
                    local color = TerminalColors[OverchargeColors[(math.floor(love.timer.getTime()*6 + (Y-X))%#OverchargeColors)+1]]
                    love.graphics.setColor(color)
                    DrawText("██", x-48*s+X*16*s, y-48*s+Y*16*s, nil, nil, nil, 0, s, s)
                end
            end
        end

        local b = song.unlocks[targetDiff].passed and 1 or 0.25
        love.graphics.setColor(0.5*b,0.5*b,0.5*b)
        if song == scene.selected then
            love.graphics.setColor(1*b,1*b,1*b)
        end
        song.cover = Assets.GetCover((song.songData or {}).path, (song.songData or {}).coverAnimSpeed)
        love.graphics.draw(((song.lock or {}).hideUntilUnlocked and not song.unlocks[targetDiff].passed) and hiddenCover or song.cover, x, y, 0, s*96/song.cover:getWidth(), s*96/song.cover:getHeight(), song.cover:getWidth()/2, song.cover:getHeight()/2)
        love.graphics.setColor(1,1,1)

        if not song.unlocks[targetDiff].passed then
            love.graphics.draw(lockImage, x, y, 0, s, s, 48, 48)
        end
    end

    love.graphics.setColor(1,1,1)

    for i,song in ipairs(set) do
        drawSong(song)
    end

    local nosongs = #set <= 0

    if nosongs then
        DrawText(Localize("songselect_nosongs"), 0, 272, 640, "center")
    end

    local infoY = -scene.selectAnim:get()*128
    DrawBoxHalfWidth(2, 6 + infoY/16, 74, 6)
    local selected = scene.selected or {difficulties = {}, scorePrefix = "", identifier = "", unlocks = {}}
    local songdata = selected.songData or {}
    local difficulty = SongSelectOvervoltMode and (table.index(SongDifficultyOrder, selected.difficulties[#selected.difficulties]) or 5) or SongSelectDifficulty
    local diffname = SongDifficultyOrder[difficulty]
    local savedRating = Save.Read("songs."..(selected.scorePrefix or "")..selected.identifier.."."..SongDifficultyOrder[difficulty])
    local lock = selected.unlocks[diffname] or {passed = true}
    local unlocked = lock.passed
    if not unlocked then
        local numReqs = #(lock.conditions or {})
        local y = 152-((numReqs-1)*16)/2+infoY
        for i,condition in ipairs(lock.conditions or {}) do
            love.graphics.setColor(TerminalColors[ColorID.WHITE])
            if condition.passed then
                love.graphics.setColor(TerminalColors[ColorID.LIGHT_GREEN])
            end
            DrawText(condition.display, 0, y+(i-1)*16, 640, "center")
        end
        love.graphics.setColor(TerminalColors[ColorID.WHITE])
    elseif not savedRating then
        DrawText(Localize("songselect_nodata"), 0, 152+infoY, 640, "center")
    else
        DrawText(Localize("score_bestrank"), 0, 112+infoY, 640, "center")

        local ratingImage = Ranks[savedRating.rank].image
        love.graphics.draw(ratingImage, 320, 160+infoY, 0, 2, 2, ratingImage:getWidth()/2, ratingImage:getHeight()/2)
        if savedRating.plus then love.graphics.draw(Plus, 320, 160+infoY, 0, 2, 2, Plus:getWidth()/2, Plus:getHeight()/2) end

        if savedRating.fullOvercharge then
            local foText = Localize("score_max")
            for i = 1, utf8.len(foText) do
                local chunkColor = (math.floor(-love.timer.getTime()*#OverchargeColors)+i-1)%#OverchargeColors
                love.graphics.setColor(TerminalColors[OverchargeColors[chunkColor+1]])
                DrawText(utf8.sub(foText,i,i), 320-Font:getWidth(foText)/2+Font:getWidth(utf8.sub(foText,1,i-1)), 192+infoY)
            end
            love.graphics.setColor(TerminalColors[ColorID.WHITE])
        elseif savedRating.fullCombo then
            -- local fcText = "FULL COMBO"
            local fcText = Localize("score_fc")
            love.graphics.setColor(TerminalColors[ColorID.MAGENTA])
            DrawText(fcText, 0, 192+infoY, 640, "center")
            love.graphics.setColor(TerminalColors[ColorID.WHITE])
        end

        if not scene.showMore then
            for i,rating in ipairs(NoteRatings) do
                local x,y = 320+96, 96+(i)*16+infoY
                local countString = tostring(savedRating.ratings[i])
                NoteRatings[i].draw(x,y,false)
                love.graphics.setColor(TerminalColors[ColorID.WHITE])
                DrawText(countString, x+8*(20-#(countString)), y)
            end
            -- DrawText("CHARGE: " .. (savedRating.charge or 0) .. " + " .. (savedRating.overcharge or 0) .. "¤", 48, 128)
            DrawText(Localize("score_charge"), 64, 128-16+infoY)
            DrawText(Localize("score_overcharge"), 64, 144-16+infoY)
            DrawText(Localize("score_xcharge"), 64, 160-16+infoY)
            DrawText(Localize("score_acc"), 64, 176-16+infoY)
            
            local c = math.floor((savedRating.charge or 0)*ChargeValues[SongDifficultyOrder[difficulty]].charge)
            local o = math.floor((savedRating.overcharge or 0)*ChargeValues[SongDifficultyOrder[difficulty]].charge)
            local x = math.floor(((savedRating.charge or 0) + (savedRating.overcharge or 0))/ChargeYield*XChargeYield*ChargeValues[SongDifficultyOrder[difficulty]].xcharge)
            DrawText(c .. "¤", 64+8*(19-#tostring(c)), 128-16+infoY)
            DrawText("+" .. o .. "¤", 64+8*(19-#("+" .. tostring(o))), 144-16+infoY)
            DrawText(x .. "¤", 64+8*(19-#tostring(x)), 160-16+infoY)
            DrawText(math.floor((savedRating.accuracy or 0)*100*100)/100 .. "%", 64+8*(19-#tostring(math.floor((savedRating.accuracy or 0)*100*100)/100)), 176-16+infoY)
        else
            local ratings = {}
            for _,diff in ipairs(selected.difficulties) do
                ratings[diff] = Save.Read("songs."..(selected.scorePrefix or "")..selected.identifier.."."..diff) or {}
            end
            local c,o,x = 0,0,0
            for diff,rating in pairs(ratings) do
                c = c + (rating.charge or 0)*ChargeValues[diff].charge
                o = o + (rating.overcharge or 0)*ChargeValues[diff].charge
                x = x + ((rating.charge or 0) + (rating.overcharge or 0))/ChargeYield*XChargeYield*ChargeValues[diff].xcharge
            end
            c,o,x = math.floor(c),math.floor(o),math.floor(x)

            DrawText(Localize("score_charge_total"), 320+88, 128-16+infoY)
            DrawText(Localize("score_overcharge_total"), 320+88, 144-16+infoY)
            DrawText(Localize("score_xcharge_total"), 320+88, 160-16+infoY)
            
            DrawText(c .. "¤", 320+80+8*(22-#tostring(c)), 128-16+infoY)
            DrawText("+" .. o .. "¤", 320+80+8*(22-#("+" .. tostring(o))), 144-16+infoY)
            DrawText(x .. "¤", 320+80+8*(22-#tostring(x)), 160-16+infoY)

            local pc = math.floor((savedRating.charge or 0))
            local po = math.floor((savedRating.overcharge or 0))
            local px = math.floor(((savedRating.charge or 0) + (savedRating.overcharge or 0))/ChargeYield*XChargeYield)

            DrawText(Localize("score_charge_raw"), 64-8, 128-16+infoY)
            DrawText(Localize("score_overcharge_raw"), 64-8, 144-16+infoY)
            DrawText(Localize("score_xcharge_raw"), 64-8, 160-16+infoY)
            DrawText(Localize("score_acc_raw"), 64-8, 176-16+infoY)
            
            DrawText(pc .. "¤", 64+8*(20-#tostring(pc)), 128-16+infoY)
            DrawText("+" .. po .. "¤", 64+8*(20-#("+" .. tostring(po))), 144-16+infoY)
            DrawText(px .. "¤", 64+8*(20-#tostring(px)), 160-16+infoY)
            DrawText(math.floor((savedRating.accuracy or 0)*100*100)/100 .. "%", 64+8*(20-#tostring(math.floor((savedRating.accuracy or 0)*100*100)/100)), 176-16+infoY)
        end

        DrawText(Localize(scene.showMore and "nav_chart" or "nav_overall", KeyLabel(binds.show_more)), 64, 192+infoY, 160, "center")
    end

    if scene.select then
        local x,y = scene.selectAnim:get()*48 - 40,7
        DrawBoxHalfWidth(x, y, 40, 11)
        DrawText(Localize("songselect_configure"), x*8+8, y*16+16, 320, "center")
        DrawText(Localize("nav_play", KeyLabel(binds.confirm)), x*8+8, y*16+176, 320, "center")
        
        local diff = SongDifficultyOrder[SongSelectDifficulty]
        local level = 0
        if selected.songData then
            level = selected.songData:getLevelDisplay(diff)
        end

        local ss = Save.Read("scroll_speed")

        local texts = {
            Localize("config_difficulty"),
            Localize("config_autoplay"),
            Localize("config_scroll_speed"),
            Localize("config_song_speed")
        }

        local autoplays = {
            Localize("config_autoplay_off"),
            Localize("config_autoplay_on"),
            Localize("config_autoplay_showcase")
        }

        local hasEffects = false
        if scene.selected and scene.selected.songData then
            hasEffects = #((scene.selected.songData:loadChart(diff or "easy") or {}).effects or {}) ~= 0
        end

        local vals = {
            (hasEffects and "✨ " or "") .. Localize("difficulty_"..diff) .. (level and (" " .. tostring(level)) or ""),
            autoplays[SongSelectAutoplayOption+1],
            tostring(ss),
            tostring(SongSelectSongSpeed) .. "x"
        }

        love.graphics.setColor(TerminalColors[scene.select == 0 and ColorID.LIGHT_BLUE or ColorID.WHITE])
        DrawText(texts[1], x*8+32, y*16+48, 304, "left")
        love.graphics.setColor(TerminalColors[ColorID.WHITE])
        PrintDifficulty(x*8+304, y*16+48, diff, level, "right")
        if hasEffects then
            DrawText("✨", x*8+304-Font:getWidth(vals[1]), y*16+48)
        end

        love.graphics.setColor(TerminalColors[scene.select == 1 and ColorID.LIGHT_BLUE or ColorID.WHITE])
        DrawText(texts[2], x*8+32, y*16+80, 304, "left")
        love.graphics.setColor(TerminalColors[ColorID.WHITE])
        DrawText(vals[2], x*8, y*16+80, 304, "right")

        love.graphics.setColor(TerminalColors[scene.select == 2 and ColorID.LIGHT_BLUE or ColorID.WHITE])
        DrawText(texts[3], x*8+32, y*16+112, 304, "left")
        love.graphics.setColor(TerminalColors[ColorID.WHITE])
        DrawText(vals[3], x*8, y*16+112, 304, "right")

        love.graphics.setColor(TerminalColors[scene.select == 3 and ColorID.LIGHT_BLUE or ColorID.WHITE])
        DrawText(texts[4], x*8+32, y*16+144, 304, "left")
        love.graphics.setColor(TerminalColors[ColorID.WHITE])
        DrawText(vals[4], x*8, y*16+144, 304, "right")

        if scene.select ~= 0 or (scene.selected and #scene.selected.difficulties > 1) then
            if (scene.select ~= 2 and scene.select ~= 3) or (scene.select == 2 and ss > 10) or (scene.select == 3 and SongSelectSongSpeed > 0.25) then
                DrawText("◁", x*8+312-Font:getWidth(vals[scene.select+1])-24, y*16+48+scene.select*32)
            end
            if (scene.select ~= 2 and scene.select ~= 3) or (scene.select == 2 and ss < 50) or (scene.select == 3 and SongSelectSongSpeed < 3) then
                DrawText("▷", x*8+312, y*16+48+scene.select*32)
            end
        end
    end

    DrawBoxHalfWidth(2, 1, 74, 3)
    love.graphics.draw(songselectText, 320, 32, 0, 2, 2, songselectText:getWidth()/2, 0)

    DrawBoxHalfWidth(2, 21, 74, 3)
    love.graphics.setColor(TerminalColors[ColorID.WHITE])
    local hide = ((selected.lock or {}).hideUntilUnlocked and not unlocked) or nosongs
    local emblem = Assets.Emblem(songdata.emblem)
    local emblemSize = hide and 0 or (emblem and (emblem:getWidth() + 8) or 0)
    local songName = hide and Localize("songselect_nodata") or (songdata.name or "Unrecognized Song")
    DrawText(songName, (640-(utf8.len(songName)*8 + emblemSize))/2 + emblemSize, 352 + (hide and 16 or 0))
    if emblem and not hide then love.graphics.draw(emblem, (640-(utf8.len(songName)*8 + emblemSize))/2, 360, 0, 1, 1, 0, emblem:getHeight()/2) end
    love.graphics.setColor(TerminalColors[ColorID.LIGHT_GRAY])
    if not hide then
        DrawText(songdata.author or "???", 0, 368, 640, "center")
        local source = Assets.Source(songdata.songPath)
        if source then
            local time = ReadableTime(source:getDuration("seconds"))
            DrawText((songdata.bpm or "?") .. " BPM - " .. time, 0, 384, 640, "center")
        end
    end
    love.graphics.setColor(TerminalColors[ColorID.WHITE])
    local charter = "???"
    if selected.songData then
        local chart = selected.songData:loadChart(SongDifficultyOrder[difficulty])
        if chart then
            charter = chart.charter or "???"
        end
    end
    if unlocked and not nosongs then
        DrawText(Localize("songselect_charter", charter), 32, 360, 640, "left")
        DrawText(Localize("songselect_cover", (songdata.coverArtist or "???")), 32, 376, 640, "left")

        ---@type SongData?
        local data = selected.songData
        for _,diff in ipairs(selected.difficulties) do
            local index = table.index(SongDifficultyOrder, diff)
            local p = (index - SongSelectDifficultyView:get())
            if p >= -1.5 and p <= 1.5 and ((SongSelectOvervoltMode and (diff == "overvolt" or diff == "hidden")) or (not SongSelectOvervoltMode and not (diff == "overvolt" or diff == "hidden"))) then
                local difficultyLevel = 0
                if selected.songData then
                    difficultyLevel = selected.songData:getLevelDisplay(diff)
                end
                love.graphics.setColor(index == SongSelectDifficulty and {1,1,1} or {0.5,0.5,0.5})
                PrintDifficulty(592,368 - p*16,diff,difficultyLevel,"right")
                if data then
                    local hasEffects = #((data:loadChart(diff or "easy") or {}).effects or {}) ~= 0
                    if hasEffects then
                        local x = 592 - (Font:getWidth(Localize("difficulty_"..diff) .. (difficultyLevel ~= nil and (" " .. (difficultyLevel or "?")) or "")) + 24)
                        DrawText("✨", x, 368 - p*16)
                    end
                end
            end
        end
        love.graphics.setColor(TerminalColors[ColorID.WHITE])
        if #selected.difficulties > 1 and not scene.select then DrawText("🡙", 600, 368) end
    end

    love.graphics.setColor(TerminalColors[ColorID.WHITE])
    DrawText(Localize(scene.select and "nav_back" or "nav_exit", KeyLabel(binds.back)), 32, 416, 576, "left")
    local canPlay = unlocked and (selected.songData and selected.songData:loadChart(SongDifficultyOrder[difficulty]) ~= nil)
    if not canPlay then
        love.graphics.setColor(TerminalColors[ColorID.DARK_GRAY])
    end
    DrawText(Localize(scene.select and "nav_play" or "nav_select", KeyLabel(binds.confirm)), 32, 416, 576, "right")
    love.graphics.setColor(TerminalColors[ColorID.WHITE])
    if SongSelectHasOvervolt and SongSelectHasNormal then
        if SongSelectOvervoltMode then
            love.graphics.setColor(TerminalColors[ColorID.LIGHT_GRAY])
            DrawText(Localize("songselect_goback"), 32, 416, 576, "center")
            love.graphics.setColor(TerminalColors[ColorID.WHITE])
        elseif SongSelectOvervoltUnlocked then
            PrintDifficulty(320, 416, "overvolt", nil, "center")
            love.graphics.setColor(TerminalColors[ColorID.WHITE])
        end
        if SongSelectOvervoltMode or SongSelectOvervoltUnlocked then
            DrawText(Localize("songselect_overvolt", KeyLabel(binds.overvolt)), 32, 432, 576, "center")
        end
    end

    if sortDisplayTime > 0 then
        local text = Localize("sorted", Localize("sort_" .. sortMethods[SongSelectSortMethod][1]))
        local w = Font:getWidth(text)
        DrawBoxHalfWidth(40-w/16-2, 15.5, w/8+2, 1)
        DrawText(text, 0, 264, 640, "center")
    end

    if askToDelete then
        local w = math.max(32, utf8.len(songName)+2)
        local x = 40-w/2-1
        love.graphics.setColor(0,0,0,0.75)
        love.graphics.rectangle("fill", 0, 0, 640, 480)
        love.graphics.setColor(1,1,1)
        DrawBoxHalfWidth(x, 10, w, 8)
        DrawText(Localize("warning_delete_score_title", songName), 0, 176, 640, "center")
        DrawText(Localize("warning_delete_score"), 0, 240, 640, "center")
        DrawText(Localize("nav_no", KeyLabel(binds.back)), x*8+16, 288, w*8-16, "left")
        DrawText(Localize("nav_yes", KeyLabel(binds.confirm)), x*8+16, 288, w*8-16, "right")
    end

    if overvoltWarning then
        local w = math.max(32, utf8.len(songName)+2)
        local x = 40-w/2-1
        love.graphics.setColor(0,0,0,0.75)
        love.graphics.rectangle("fill", 0, 0, 640, 480)
        love.graphics.setColor(1,1,1)
        DrawBoxHalfWidth(x, 8.5, w, 11)
        DrawText(Localize("warning_overvolt_title"), 0, 152, 640, "center")
        DrawText(Localize("warning_overvolt"), x*8+16, 184, w*8-16, "center")
        DrawText(Localize("nav_dismiss", KeyLabel(binds.back)), x*8+16, 312, w*8-16, "center")
    end

    if versionWarning then
        local w = 48
        local x = 40-w/2-1
        love.graphics.setColor(0,0,0,0.75)
        love.graphics.rectangle("fill", 0, 0, 640, 480)
        love.graphics.setColor(1,1,1)
        DrawBoxHalfWidth(x, 8.5, w, 11)
        DrawText(Localize("warning_version_title"), 0, 152, 640, "center")
        DrawText(Localize("warning_version", Localize(versionWarning.old and "warning_version_old" or (versionWarning.new and "warning_version_new" or "warning_version_client")), ((versionWarning.version.name ~= nil and versionWarning.version.version ~= nil) and (versionWarning.version.name .. " v" .. versionWarning.version.version) or "Unknown"), Version.name .. " v" .. Version.version), x*8+16, 184, w*8-16, "center")
        DrawText(Localize("nav_back", KeyLabel(binds.back)), x*8+16, 312, w*8-16, "left")
        DrawText(Localize("nav_play_anyway", KeyLabel(binds.confirm)), x*8+16, 312, w*8-16, "right")
    end

    if askToDeleteInvalid then
        local w = 40
        local body = Localize("warning_invalid_scores", scene.invalidChartsText)
        local max,wrap = Font:getWrap(body, w*8-16)
        local h = #wrap+4
        local x = 40-w/2-1
        local y = (30-h-2)/2
        love.graphics.setColor(0,0,0,0.75)
        love.graphics.rectangle("fill", 0, 0, 640, 480)
        love.graphics.setColor(1,1,1)
        DrawBoxHalfWidth(x, y, w, h)
        DrawText(Localize("warning_invalid_scores_title"), 0, y*16+16, 640, "center")
        DrawText(body, x*8+16, y*16+48, w*8-16, "center")
        love.graphics.setColor(TerminalColors[askToDeleteInvalidTime >= 3 and ColorID.WHITE or ColorID.DARK_GRAY])
        DrawText(Localize("nav_no", KeyLabel(binds.back)), x*8+16, y*16+h*16, w*8-16, "left")
        love.graphics.setColor(TerminalColors[askToDeleteInvalidTime >= 3 and ColorID.LIGHT_RED or ColorID.DARK_GRAY])
        DrawText(Localize("nav_yes", KeyLabel(binds.confirm)), x*8+16, y*16+h*16, w*8-16, "right")
    end
end

return scene