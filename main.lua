love.graphics.setDefaultFilter("nearest", "nearest")

require "age"
local ageSuccess, ageRange = Age.GetAgeSignal()
if not ageSuccess then
    print("Age range retrieval error: " .. ageRange)
end

function table.index(t,v)
    for k,n in pairs(t) do
        if n == v then
            return k
        end
    end
    return nil
end

require "assets"
defaultCovers = {
    love.graphics.newImage("images/cover/default0.png"),
    love.graphics.newImage("images/cover/default1.png"),
    love.graphics.newImage("images/cover/default2.png"),
    love.graphics.newImage("images/cover/default3.png"),
    love.graphics.newImage("images/cover/default4.png"),
    love.graphics.newImage("images/cover/default5.png")
}
require "util"
require "colors"
require "chart"
require "lock"
require "songdisk"
require "border"
require "input"
require "save"
require "easer"
require "discord"
json = require "json"
texture = require "texture"

Version = json.decode(love.filesystem.read("version.json"))

ChargeYield = 200
XChargeYield = 50
TimingWindow = 0.2

EffectTimescale = 1
WindowFocused = true

NoteRatings = {
    {
        name = "overcharge",
        draw = function(ox,oy,center)
            local txt = Localize("judgement_overcharge")
            for x = 1, utf8.len(txt) do
                local c = utf8.sub(txt,x,x)
                love.graphics.setColor(TerminalColors[OverchargeColors[(x-1)%#OverchargeColors+1]])
                DrawText(c, ox+(center and (-Font:getWidth(txt)/2) or 0)+(Font:getWidth(utf8.sub(txt,1,x-1))), oy)
            end
        end,
        sampleColor = function() return OverchargeColors[love.math.random(1,#OverchargeColors)] end,
        min = 1 - (40 / 200),
        max = math.huge
    },
    {
        name = "surge",
        draw = function(ox,oy,center)
            love.graphics.setColor(TerminalColors[ColorID.YELLOW])
            local txt = Localize("judgement_surge")
            DrawText(txt, ox+(center and (-Font:getWidth(txt)/2) or 0), oy)
        end,
        sampleColor = function() return ColorID.YELLOW end,
        min = 1 - (75 / 200),
        max = 1 - (40 / 200)
    },
    {
        name = "amp",
        draw = function(ox,oy,center)
            love.graphics.setColor(TerminalColors[ColorID.GOLD])
            local txt = Localize("judgement_amp")
            DrawText(txt, ox+(center and (-Font:getWidth(txt)/2) or 0), oy)
        end,
        sampleColor = function() return ColorID.GOLD end,
        min = 1 - (110 / 200),
        max = 1 - (75 / 200)
    },
    {
        name = "flux",
        draw = function(ox,oy,center)
            love.graphics.setColor(TerminalColors[ColorID.GREEN])
            local txt = Localize("judgement_flux")
            DrawText(txt, ox+(center and (-Font:getWidth(txt)/2) or 0), oy)
        end,
        sampleColor = function() return ColorID.GREEN end,
        min = 1 - (145 / 200),
        max = 1 - (110 / 200)
    },
    {
        name = "null",
        draw = function(ox,oy,center)
            love.graphics.setColor(TerminalColors[ColorID.LIGHT_GRAY])
            local txt = Localize("judgement_null")
            DrawText(txt, ox+(center and (-Font:getWidth(txt)/2) or 0), oy)
        end,
        sampleColor = function() return ColorID.LIGHT_GRAY end,
        min = 1 - (180 / 200),
        max = 1 - (145 / 200)
    },
    {
        name = "break",
        draw = function(ox,oy,center)
            love.graphics.setColor(TerminalColors[ColorID.RED])
            local txt = Localize("judgement_break")
            DrawText(txt, ox+(center and (-Font:getWidth(txt)/2) or 0), oy)
        end,
        sampleColor = function() return ColorID.RED end,
        min = -math.huge,
        max = 1 - (180 / 200)
    }
}

Plus = love.graphics.newImage("images/rank/plus.png")

Ranks = {
    {
        image = love.graphics.newImage("images/rank/F.png"),
        charge = 0.3,
        plus = math.huge
    },
    {
        image = love.graphics.newImage("images/rank/D.png"),
        charge = 0.6,
        plus = 0.55
    },
    {
        image = love.graphics.newImage("images/rank/C.png"),
        charge = 0.7,
        plus = 0.65
    },
    {
        image = love.graphics.newImage("images/rank/B.png"),
        charge = 0.8,
        plus = 0.75
    },
    {
        image = love.graphics.newImage("images/rank/A.png"),
        charge = 0.9,
        plus = 0.85
    },
    {
        image = love.graphics.newImage("images/rank/S.png"),
        charge = 0.95,
        plus = 0.92
    },
    {
        image = love.graphics.newImage("images/rank/O.png"),
        charge = math.huge,
        plus = 0.99
    }
}

function GetRank(charge)
    for i,rank in ipairs(Ranks) do
        if charge < rank.charge then
            return i, charge >= rank.plus
        end
    end
    return #Ranks, charge >= Ranks[#Ranks].plus
end

ChargeValues = {
    easy = {
        charge = 0.15,
        xcharge = 0
    },
    medium = {
        charge = 0.3,
        xcharge = 0.1
    },
    hard = {
        charge = 0.5,
        xcharge = 0.1
    },
    extreme = {
        charge = 0.05,
        xcharge = 0.8
    },
    overvolt = {
        charge = 0,
        xcharge = 0
    },
    hidden = {
        charge = 0,
        xcharge = 0
    }
}

Cursor = nil
CursorX = 0
CursorY = 0

Cursors = {
    none = {nil, love.mouse.newCursor("images/cursor/arrow.png", 0, 0)},
    arrow = {{love.graphics.newImage("images/cursor/arrow.png"), 0, 0}, love.mouse.newCursor("images/cursor/arrow.png", 0, 0)},
    crosshair = {{love.graphics.newImage("images/cursor/crosshair.png"), 4, 4}, love.mouse.newCursor("images/cursor/crosshair.png", 8, 8)},
    pointer = {{love.graphics.newImage("images/cursor/pointer.png"), 2, 0}, love.mouse.newCursor("images/cursor/pointer.png", 4, 0)},
    text = {{love.graphics.newImage("images/cursor/text.png"), 3, 5}, love.mouse.newCursor("images/cursor/text.png", 6, 10)},
    note_normal = {{love.graphics.newImage("images/cursor/note_normal.png"), 4, 4}, love.mouse.newCursor("images/cursor/note_normal.png", 8, 8)},
    note_swap = {{love.graphics.newImage("images/cursor/note_swap.png"), 4, 4}, love.mouse.newCursor("images/cursor/note_swap.png", 8, 8)},
    note_merge = {{love.graphics.newImage("images/cursor/note_merge.png"), 4, 4}, love.mouse.newCursor("images/cursor/note_merge.png", 8, 8)},
    note_mine = {{love.graphics.newImage("images/cursor/note_mine.png"), 4, 4}, love.mouse.newCursor("images/cursor/note_mine.png", 8, 8)},
    note_warning = {{love.graphics.newImage("images/cursor/note_warning.png"), 4, 4}, love.mouse.newCursor("images/cursor/note_warning.png", 8, 8)},
    effect = {{love.graphics.newImage("images/cursor/effect.png"), 4, 4}, love.mouse.newCursor("images/cursor/effect.png", 8, 8)},
    bpm_change = {{love.graphics.newImage("images/cursor/bpm_change.png"), 4, 4}, love.mouse.newCursor("images/cursor/bpm_change.png", 8, 8)},
    comment = {{love.graphics.newImage("images/cursor/comment.png"), 4, 4}, love.mouse.newCursor("images/cursor/comment.png", 8, 8)}
}

function SetCursor(cursor)
    if not Cursor and cursor then
        MouseX = 320
        MouseY = 240
    end
    Cursor = cursor
    CursorX = ((cursor or {})[1] or {})[2] or 0
    CursorY = ((cursor or {})[1] or {})[3] or 0

    if SystemSettings.use_system_pointer then
        local s,r = pcall(love.mouse.setCursor, (cursor or Cursors.none)[2])
        if not s then
            print("Cursor failed; using arrow instead")
            love.mouse.setCursor(Cursors.none[2])
        end
    end
end

NoteFontOptions = {"dots", "bars"}

NoteFonts = {
    dots = love.graphics.newImageFont("images/notes/default.png", "○◇▷◁║▧▥▨◐◑◻◼☓⚠┊"),
    bars = love.graphics.newImageFont("images/notes/bar.png", "○◇▷◁║▧▥▨◐◑◻◼☓⚠┊")
}

NoteFont = NoteFonts.dots

require "lang"
require "rendering"
require "transition"
require "scenemanager"

function EnterMainGame(transition)
    SceneManager[transition and "Transition" or "LoadScene"]("scenes/startup")
end

SystemSettings = {
    master_volume = 0.5,
    song_volume = 0.75,
    bgm_volume = 0.75,
    sound_volume = 1,
    audio_offset = 0,
    video_offset = 0,
    enable_chart_effects = true,
    enable_screen_effects = true,
    enable_background = true,
    pause_on_lost_focus = true,
    show_fps = false,
    vsync = true,
    discord_rpc_level = RPCLevels.FULL,
    language = nil,
    use_system_pointer = false,
    screen_effects = {
        screen_curvature = 0.5,
        scanlines = 0.5,
        chromatic_aberration = 1,
        bloom = 1,
        screen_tearing = 1,
        saturation = 1,
        zoom_blur = 1
    }
}

if love.filesystem.getInfo("settings.json") then
    local s,r = pcall(json.decode, love.filesystem.read("settings.json"))
    if s then
        table.merge(SystemSettings, r)
    end
end

SetCursor(Cursors.none)
love.window.setVSync(SystemSettings.vsync and 1 or 0)

if SystemSettings.language then
    if love.filesystem.getInfo("hidepswarning") then
        EnterMainGame()
    else
        SceneManager.LoadScene("scenes/photosensitivity")
    end
else
    SceneManager.LoadScene("scenes/language", {destination = "photosensitivity", transition = false, quitOnFail = true})
end

Keybinds = {
    [4] = {"d","f","j","k"},
    [8] = {"s","d","f","b","n","j","k","l"},
    [12] = {"a","s","d","f","g","h","j","k","l",";","'","return"}
}

Display = love.graphics.newCanvas(640,480)
Display:setFilter("linear", "linear")
Display2 = love.graphics.newCanvas(640,480)
Display2:setFilter("linear", "linear")
love.graphics.setLineWidth(1)
love.graphics.setLineStyle("rough")
love.graphics.setFont(Font)

GameDisplay = love.graphics.newCanvas(640,480)

AnaglyphMerge = love.graphics.newCanvas(640,480)
Bloom = love.graphics.newCanvas()
Final = love.graphics.newCanvas()
Partial = love.graphics.newCanvas()

CurveModifier = Easer:new(1)
ChromaticModifier = Easer:new(0)
TearingModifier = Easer:new(0)
BloomStrengthModifier = Easer:new(1)
ZoomBlurStrengthModifier = Easer:new(0)
SaturationModifier = Easer:new(1)
ScrollSpeedModifier = Easer:new(1)
Waviness = Easer:new(0)
NoteBrightness = Easer:new(1)
BoardBrightness = Easer:new(1)
NoteSpeedMods = {}

ViewOffset = Easer:new(0)

ScreenShader = love.graphics.newShader("shaders/screen.frag")
ScreenShader:send("curveStrength", SystemSettings.screen_effects.screen_curvature*CurveModifier:get())
ScreenShader:send("scanlineStrength", 1-SystemSettings.screen_effects.scanlines)
ScreenShader:send("texSize", {Display:getDimensions()})
ScreenShader:send("tearStrength", 0)
ScreenShader:send("chromaticStrength", SystemSettings.screen_effects.chromatic_aberration*ChromaticModifier:get())
ScreenShader:send("horizBlurStrength", 0.5)
ScreenShader:send("tearTime", love.timer.getTime())
ScreenShader:send("saturation", SystemSettings.screen_effects.saturation)

BloomShader = love.graphics.newShader("shaders/bloom.frag")
BloomShader:send("strength", 2)

ProfileIconShader = love.graphics.newShader("shaders/profile_icon.frag")

function love.resize(w,h)
    Bloom = love.graphics.newCanvas(w,h)
    Final = love.graphics.newCanvas(w,h)
    Partial = love.graphics.newCanvas(w,h)
end

love.mouse.setRelativeMode(not SystemSettings.use_system_pointer)

Particles = {}

function RemoveParticlesByID(id)
    local i,n = 1,#Particles
    while i <= n do
        if Particles[i].id == id then
            table.remove(Particles, i)
            i = i - 1
        end
        i = i + 1
        n = #Particles
    end
end

Charge = 0
Accuracy = 0
Hits = 0
PressAmounts = {0,0,0,0,0,0,0,0}
HitAmounts = {0,0,0,0,0,0,0,0}

MissTime = 0

Autoplay = false
Showcase = false
TempAutoplay = false

GamepadLastAxes = {}
GamepadAxes = {}

HasGamepad = false
BindDisplayMode = 0

KeyMap = {
    key = {
        escape = "ESC",
        ["return"] = "ENTER",
        ralt = "R.ALT",
        lalt = "L.ALT",
        rshift = "R.SHIFT",
        lshift = "L.SHIFT",
        rctrl = "R.CONTROL",
        lctrl = "L.CONTROL"
    },
    gbutton = {
        a = {[0x054CFFFF] = "ⓧ", [0x25F0C121] = "ⓧ", [0xFFFFFFFF] = "Ⓐ"},
        b = {[0x054CFFFF] = "Ⓞ", [0x25F0C121] = "Ⓞ", [0xFFFFFFFF] = "Ⓑ"},
        x = {[0x057E0306] = "➀", [0x054CFFFF] = "Ⓢ", [0x25F0C121] = "Ⓢ", [0xFFFFFFFF] = "Ⓧ"},
        y = {[0x057E0306] = "➁", [0x054CFFFF] = "Ⓣ", [0x25F0C121] = "Ⓣ", [0xFFFFFFFF] = "Ⓨ"},
        leftshoulder = "ⓛ",
        rightshoulder = "ⓡ",
        leftstick = "Ⓛ",
        rightstick = "Ⓡ",
        back  = {[0x057EFFFF] = "ⓜ", [0x054CFFFF] = "ⓗ", [0x25F0C121] = "ⓗ", [0x045E028E] = "ⓑ", [0x045E0291] = "ⓑ", [0x045E02A0] = "ⓑ", [0x045E02A1] = "ⓑ", [0x045E0719] = "ⓑ", [0x045EFFFF] = "ⓥ", [0xFFFFFFFF] = "ⓑ"},
        start = {[0x057EFFFF] = "ⓟ", [0x054CFFFF] = "ⓞ", [0x25F0C121] = "ⓞ", [0x045E028E] = "ⓕ", [0x045E0291] = "ⓕ", [0x045E02A0] = "ⓕ", [0x045E02A1] = "ⓕ", [0x045E0719] = "ⓕ", [0xFFFFFFFF] = "ⓢ"},
        dpleft = "⮜",
        dpright = "⮞",
        dpup = "⮝",
        dpdown = "⮟"
    },
    gtrigger = {
        triggerleft = "⒧",
        triggerright = "⒭",
        leftx = "LEFT STICK HORIZ.",
        lefty = "LEFT STICK VERT"
    }
}

function KeyLabel(v)
    ---@type love.Joystick
    local stick = love.joystick.getJoysticks()[1]
    local vid,pid = 0xFFFF,0xFFFF
    if stick then
        vid,pid = stick:getDeviceInfo()
    end
    local mapped = KeyMap[v[1]][v[2]] or v[2]
    if type(mapped) == "table" then
        mapped = mapped[vid*65536+pid] or mapped[vid*65536+0xFFFF] or mapped[0xFFFFFFFF] or v[2]
    end
    return mapped:upper()
end

function love.joystickadded(stick)
    BindDisplayMode = 1
end

Borders.Retrieve()
BorderPreview = nil

function love.gamepadaxis(stick,axis,value)
    GamepadAxes[axis] = value
    Input.GamepadAxis(stick,axis,value)
    if not SceneManager.GamepadAxis(stick,axis,value) then
        if math.abs(GamepadLastAxes[axis] or 0) < 0.5 and math.abs(value) >= 0.5 then
            BindDisplayMode = 1
            if BindContains(Save.Keybind("pause"), "gtrigger", axis) then
                SceneManager.Action("pause")
            end
            if BindContains(Save.Keybind("back"), "gtrigger", axis) then
                SceneManager.Action("back")
            end
            if BindContains(Save.Keybind("confirm"), "gtrigger", axis) then
                SceneManager.Action("confirm")
            end
            if BindContains(Save.Keybind("restart"), "gtrigger", axis) then
                SceneManager.Action("restart")
            end
            if BindContains(Save.Keybind("overvolt"), "gtrigger", axis) then
                SceneManager.Action("overvolt")
            end
            if BindContains(Save.Keybind("sort"), "gtrigger", axis) then
                SceneManager.Action("sort")
            end
            if BindContains(Save.Keybind("show_more"), "gtrigger", axis) then
                SceneManager.Action("show_more")
            end
            if BindContains(Save.Keybind("edit_profile"), "gtrigger", axis) then
                SceneManager.Action("edit_profile")
            end
            if BindContains(Save.Keybind("menu_left"), "gtrigger", axis) then
                SceneManager.Action("left")
            end
            if BindContains(Save.Keybind("menu_right"), "gtrigger", axis) then
                SceneManager.Action("right")
            end
            if BindContains(Save.Keybind("menu_up"), "gtrigger", axis) then
                SceneManager.Action("up")
            end
            if BindContains(Save.Keybind("menu_down"), "gtrigger", axis) then
                SceneManager.Action("down")
            end
            SceneManager.Action("*")
            
            if axis == "leftx" then
                if value > 0 then
                    SceneManager.Action("right")
                else
                    SceneManager.Action("left")
                end
            end
            if axis == "lefty" then
                if value > 0 then
                    SceneManager.Action("down")
                else
                    SceneManager.Action("up")
                end
            end
        end
    end

    GamepadLastAxes[axis] = value
end

function love.gamepadpressed(stick,button)
    BindDisplayMode = 1
    Input.GamepadPressed(stick,button)
    if SceneManager.GamepadPressed(stick,button) then return end

    if BindContains(Save.Keybind("pause"), "gbutton", button) then
        SceneManager.Action("pause")
    end
    if BindContains(Save.Keybind("back"), "gbutton", button) then
        SceneManager.Action("back")
    end
    if BindContains(Save.Keybind("confirm"), "gbutton", button) then
        SceneManager.Action("confirm")
    end
    if BindContains(Save.Keybind("restart"), "gbutton", button) then
        SceneManager.Action("restart")
    end
    if BindContains(Save.Keybind("overvolt"), "gbutton", button) then
        SceneManager.Action("overvolt")
    end
    if BindContains(Save.Keybind("sort"), "gbutton", button) then
        SceneManager.Action("sort")
    end
    if BindContains(Save.Keybind("show_more"), "gbutton", button) then
        SceneManager.Action("show_more")
    end
    if BindContains(Save.Keybind("edit_profile"), "gbutton", button) then
        SceneManager.Action("edit_profile")
    end
    if BindContains(Save.Keybind("menu_left"), "gbutton", button) then
        SceneManager.Action("left")
    end
    if BindContains(Save.Keybind("menu_right"), "gbutton", button) then
        SceneManager.Action("right")
    end
    if BindContains(Save.Keybind("menu_up"), "gbutton", button) then
        SceneManager.Action("up")
    end
    if BindContains(Save.Keybind("menu_down"), "gbutton", button) then
        SceneManager.Action("down")
    end
    SceneManager.Action("*")
end

function love.gamepadreleased(stick,button)
    Input.GamepadReleased(stick,button)
    SceneManager.GamepadReleased(stick,button)
end

function love.filedropped(file)
    SceneManager.FileDropped(file)
end

function love.directorydropped(file)
    SceneManager.DirectoryDropped(file)
end

function love.keypressed(k)
    BindDisplayMode = 0
    if k == "f1" then
        SystemSettings.enable_screen_effects = not SystemSettings.enable_screen_effects
    end
    if k == "f2" then
        local date = os.date("*t")
        local yr = date.year
        local mo = ("0"):rep(2-#tostring(date.month))..date.month
        local dy = ("0"):rep(2-#tostring(date.day))..date.day
        local hr = ("0"):rep(2-#tostring(date.hour))..date.hour
        local mn = ("0"):rep(2-#tostring(date.min))..date.min
        local sc = ("0"):rep(2-#tostring(date.sec))..date.sec
        local name = "screenshot-" .. yr..mo..dy.."-"..hr..mn..sc
        local num
        while love.filesystem.getInfo(name..(num or "")..".png") do
            num = (num or 0) + 1
        end
        love.graphics.captureScreenshot(name..(num or "")..".png")
    end
    if k == "f4" and Debug then
        LoadLanguages()
        Borders.Retrieve()
    end
    if k == "f5" then
        SystemSettings.use_system_pointer = not SystemSettings.use_system_pointer
        love.mouse.setRelativeMode(not SystemSettings.use_system_pointer)
        if Cursor and Cursor[2] then
            love.mouse.setCursor(Cursor[2])
        end
    end
    if k == "f6" and Debug then
        local save = SongDisk.Disks
        SongDisk.Disks = {}
        local s,r = pcall(SongDisk.LoadAll)
        if not s then
            SongDisk.Disks = save
            print("Song disk reload failed! " .. r)
        end
    end
    if k == "f11" then
        love.window.setFullscreen(not love.window.getFullscreen())
    end

    Input.KeyPressed(k)
    if SceneManager.KeyPressed(k) then return end

    if BindContains(Save.Keybind("pause"), "key", k) then
        SceneManager.Action("pause")
    end
    if BindContains(Save.Keybind("back"), "key", k) then
        SceneManager.Action("back")
    end
    if BindContains(Save.Keybind("confirm"), "key", k) then
        SceneManager.Action("confirm")
    end
    if BindContains(Save.Keybind("restart"), "key", k) then
        SceneManager.Action("restart")
    end
    if BindContains(Save.Keybind("overvolt"), "key", k) then
        SceneManager.Action("overvolt")
    end
    if BindContains(Save.Keybind("sort"), "key", k) then
        SceneManager.Action("sort")
    end
    if BindContains(Save.Keybind("show_more"), "key", k) then
        SceneManager.Action("show_more")
    end
    if BindContains(Save.Keybind("edit_profile"), "key", k) then
        SceneManager.Action("edit_profile")
    end
    if BindContains(Save.Keybind("menu_left"), "key", k) then
        SceneManager.Action("left")
    end
    if BindContains(Save.Keybind("menu_right"), "key", k) then
        SceneManager.Action("right")
    end
    if BindContains(Save.Keybind("menu_up"), "key", k) then
        SceneManager.Action("up")
    end
    if BindContains(Save.Keybind("menu_down"), "key", k) then
        SceneManager.Action("down")
    end
    SceneManager.Action("*")
end

function love.keyreleased(k)
    Input.KeyReleased(k)
    SceneManager.KeyReleased(k)
end

function love.textinput(t)
    SceneManager.TextInput(t)
end

MouseX = Display:getWidth()/2
MouseY = Display:getHeight()/2

function love.mousemoved(x,y,dx,dy)
    local s = math.min(love.graphics.getWidth()/Display:getWidth(), love.graphics.getHeight()/Display:getHeight())
    local omx,omy = MouseX,MouseY
    if SystemSettings.use_system_pointer then
        MouseX,MouseY = ScreenToDisplay(love.mouse.getPosition())
    else
        MouseX = math.max(0,math.min(Display:getWidth(), MouseX + dx))
        MouseY = math.max(0,math.min(Display:getHeight(), MouseY + dy))
    end
    SceneManager.MouseMoved(MouseX,MouseY,MouseX-omx,MouseY-omy)
end

function love.mousepressed(x,y,b,t,p)
    SceneManager.MousePressed(MouseX,MouseY,b,t,p)
end

function love.mousereleased(x,y,b)
    SceneManager.MouseReleased(MouseX,MouseY,b)
end

function love.wheelmoved(x,y)
    SceneManager.WheelMoved(x,y)
end

AnaglyphL = -4
AnaglyphR = 4
Anaglyph = love.graphics.newShader("shaders/anaglyph.frag")
Anaglyph:send("left", Display2)
AnaglyphSide = 0
AnaglyphOn = false
local navSound = love.audio.newSource("sounds/menunav.ogg", "stream")
local menuBGM = love.audio.newSource("sounds/menu_bgm_test2.ogg", "stream")
menuBGM:setLooping(true)
menuBGM:setVolume(0)
menuBGM:play()

local menuBGMVolume = 0
local menuBGMFadeDir = 0

function StartMenuBGM()
    menuBGMFadeDir = 0.5
end

function StopMenuBGM()
    menuBGMFadeDir = -2
end

function PlayNavSound()
    navSound:stop()
    navSound:play()
end

local previewLoadCo = nil
local previewCallback = nil

function LoadPreviews(songs, callback)
    previewCallback = callback
    previewLoadCo = coroutine.create(function()
        local num = 0
        local done = 0
        local missed = {}
        local channels = {}
        local threads = {}
        local did = {}
        local numThreads = 8
        for i = 1, numThreads do
            threads[i] = love.thread.newThread("thread/previewloader.lua")
            channels[i] = {love.thread.getChannel("previewloader"..i.."i"),love.thread.getChannel("previewloader"..i.."o")}
        end
        local queue = {}
        local t = love.timer.getTime()
        for _,song in ipairs(songs) do
            local s,songInfo = pcall(json.decode, love.filesystem.read(song.."/info.json"))
            if s then
                if queue[song.."/"..songInfo.song] == nil  then
                    queue[song.."/"..songInfo.song] = songInfo.songPreview or {}
                    num = num + 1
                end
            end
        end
        do
            local i = 1
            for path,section in pairs(queue) do
                channels[i][1]:push({t="gen",p=path,s=section})
                i = (i%numThreads)+1
            end
        end
        for i = 1, numThreads do
            threads[i]:start(i)
        end
        while done < num and love.timer.getTime()-t < 5 do
            for i = 1, numThreads do
                for j = 1, channels[i][2]:getCount() do
                    local m = channels[i][2]:pop()
                    did[m[1]] = true
                    Assets.ManualAddPreview(m[1],m[2])
                    done = done + 1
                    if channels[i][1]:getCount() == 0 then
                        channels[i][1]:push({t="done"})
                    end
                end
            end
            coroutine.yield()
        end
        for name,_ in pairs(queue) do
            if not did[name] then
                table.insert(missed, name)
            end
        end
        if callback then callback(num,done,missed) end
    end)
end

function love.update(dt)
    if previewLoadCo then
        local s,r = coroutine.resume(previewLoadCo)
        if not s then
            print("Preview loading problem: " .. r)
            previewLoadCo = nil
            if previewCallback then previewCallback(0,{}) end
        end
        if previewLoadCo and coroutine.status(previewLoadCo) == "dead" then
            previewLoadCo = nil
        end
    end
    menuBGMVolume = math.max(0, math.min(1, menuBGMVolume + dt*menuBGMFadeDir))
    menuBGM:setVolume((menuBGMVolume^2)*SystemSettings.bgm_volume)
    navSound:setVolume(SystemSettings.sound_volume*0.75)
    HasGamepad = false
    for _,joystick in ipairs(love.joystick.getJoysticks()) do
        if joystick:isGamepad() then
            HasGamepad = true
        end
    end
    love.audio.setVolume(SystemSettings.master_volume)
    
    local border = Borders.Borders[BorderPreview or Save.Read("border")]
    if (border or {}).script and border.script.update then border.script.update(dt) end

    CurveModifier:update(dt*EffectTimescale)
    ChromaticModifier:update(dt*EffectTimescale)
    TearingModifier:update(dt*EffectTimescale)
    BloomStrengthModifier:update(dt*EffectTimescale)
    ZoomBlurStrengthModifier:update(dt*EffectTimescale)
    
    MissTime = math.max(0,MissTime - dt * 8 * EffectTimescale)
    
    ScreenShader:send("curveStrength", SystemSettings.screen_effects.screen_curvature*CurveModifier:get())
    ScreenShader:send("scanlineStrength", 1-SystemSettings.screen_effects.scanlines)
    ScreenShader:send("tearStrength", SystemSettings.screen_effects.screen_tearing*(MissTime*2/Display:getWidth() + TearingModifier:get()))
    ScreenShader:send("chromaticStrength", SystemSettings.screen_effects.chromatic_aberration * ChromaticModifier:get())
    ScreenShader:send("horizBlurStrength", 0.5)
    ScreenShader:send("tearTime", love.timer.getTime())
    ScreenShader:send("saturation", SystemSettings.screen_effects.saturation*SaturationModifier:get())
    
    BloomShader:send("strength", SystemSettings.screen_effects.bloom*BloomStrengthModifier:get())
    local zoomBlur = SystemSettings.screen_effects.zoom_blur*ZoomBlurStrengthModifier:get()
    BloomShader:send("enableZoomBlur", zoomBlur > 0)
    BloomShader:send("zoomBlurStrength", zoomBlur/8)

    SceneManager.Update(dt)
    SceneManager.UpdateTransition(dt)

    for axis,value in pairs(GamepadAxes) do
        GamepadLastAxes[axis] = value
    end

    Discord.update()
end

function love.draw()
    AnaglyphSide = 0
    if AnaglyphOn then
        AnaglyphSide = AnaglyphR
    end
    love.graphics.setCanvas(Display)
    love.graphics.clear(0,0,0)

    love.graphics.setColor(1,1,1)
    SceneManager.Draw()
    love.graphics.setColor(1,1,1)
    SceneManager.DrawTransition()
    love.graphics.setColor(1,1,1)
    local border = Borders.Borders[BorderPreview or Save.Read("border")]
    if (border or {}).script and not SuppressBorder and border.script.draw then border.script.draw() end
    love.graphics.setColor(1,1,1)
    DrawText(Version.name .. " v" .. Version.version .. (SystemSettings.show_fps and (" - " .. love.timer.getFPS() .. " FPS") or ""), 16, 480-16-16)
    if not SystemSettings.use_system_pointer and Cursor and Cursor[1] and Cursor[1][1] then
        love.graphics.setFont(LegacyFont)
        love.graphics.draw(Cursor[1][1], MouseX-CursorX, MouseY-CursorY, 0, 0.5, 0.5)
        love.graphics.setFont(Font)
    end

    love.graphics.setCanvas(Final)
    love.graphics.clear(0,0,0)
    love.graphics.setColor(1,1,1)

    local s = math.min(love.graphics.getWidth()/Display:getWidth(), love.graphics.getHeight()/Display:getHeight())
    if SystemSettings.enable_screen_effects then love.graphics.setShader(ScreenShader) end
    love.graphics.draw(Display, (love.graphics.getWidth()-Display:getWidth()*s)/2, (love.graphics.getHeight()-Display:getHeight()*s)/2, 0, s, s)
    love.graphics.setShader()
    love.graphics.setCanvas()

    if SystemSettings.enable_screen_effects then
        texture.blur(Final, Partial, Bloom, 8, true)
        love.graphics.setShader(BloomShader)
        BloomShader:send("blurred", Bloom)
    end
    love.graphics.draw(Final)
    love.graphics.setShader()
end

function love.focus(f)
    WindowFocused = f
    SceneManager.Focus(f)
end

DoNotSave = false

function love.quit()
    if DoNotSave then return end
    Save.Flush()
    love.filesystem.write("settings.json", json.encode(SystemSettings))
end

love.errorhandler = require "errorhandler"

Discord.onReady(function(id, name, disc, avatar)
    print("Discord ready for " .. name)
end)

if SystemSettings.discord_rpc_level > RPCLevels.OFF then
    Discord.start()
end

if SystemSettings.discord_rpc_level > RPCLevels.PLAYING then
    Discord.setActivity("Not playing")
    Discord.updatePresence()
end