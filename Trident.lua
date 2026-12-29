-- CHILE PROJECT  •  Подсветка персонажей
-- Нажмите на клавишу внизу меню для переназначения. Esc отменяет выбор.
-- Right Shift по умолчанию. Значок свёрнутого меню можно перетащить мышью или пальцем.
-- Проценты хранятся от 0 до 100. Цвета задаются номерами в PALETTE.
local DEFAULT = {
    enabled = true,
    outline = true, outlineColor = 1, outlineTransparency = 0, fill = 0,
    skeleton = true, boneColor = 1, boneTransparency = 0, thickness = 2,
    distance = math.huge, -- крайнее правое положение — без ограничения дальности
}
local THROUGH_WALLS = true -- false: показывать только то, что не закрыто препятствиями
local DEFAULT_KEY = Enum.KeyCode.RightShift
local KEY_ATTR = "CHILE_Project_ToggleKey"
local ICON_ATTR = "CHILE_Project_IconPosition"
local NAME = "CHILE_PROJECT_ESP"
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local World = game:GetService("Workspace")
local me = Players.LocalPlayer
if not me then
    warn("CHILE PROJECT требует локального игрока.")
    return
end
local playerGui = me:WaitForChild("PlayerGui")
local rgb, off, xy = Color3.fromRGB, UDim2.fromOffset, Vector2.new
local white = rgb(255, 255, 255)
local PALETTE = {
    white, rgb(86, 239, 203), rgb(95, 196, 255), rgb(173, 154, 255),
    rgb(255, 139, 191), rgb(255, 148, 104), rgb(255, 218, 111),
}
local style = {
    card = rgb(22, 32, 48), ink = rgb(238, 245, 255),
    dim = rgb(179, 196, 218), line = rgb(49, 65, 87), rail = rgb(63, 81, 104),
    well = rgb(12, 22, 37), mint = rgb(93, 236, 207), blue = rgb(106, 195, 255),
    dark = rgb(8, 34, 41),
}
local cfg = {}
local function defaults()
    for k, v in pairs(DEFAULT) do cfg[k] = v end
end
defaults()

local function make(class, parent, props)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end

-- Один экземпляр. Удаляются только собственные элементы и обработчики.
for _, id in ipairs({NAME, "CHILE_Trident_ESP"}) do
    local old = playerGui:FindFirstChild(id)
    local close = old and old:FindFirstChild("Dispose")
    if close and close:IsA("BindableEvent") then
        close:Fire()
        if old.Parent then old:Destroy() end
    end
end
local running = true
local connections = {}
local function on(event, fn)
    local c = event:Connect(fn)
    connections[#connections + 1] = c
    return c
end

local gui = make("ScreenGui", playerGui, {
    Name = NAME, IgnoreGuiInset = true, ResetOnSpawn = false,
    ScreenInsets = Enum.ScreenInsets.None, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 81, AutoLocalize = false,
})
local dispose = make("BindableEvent", gui, {Name = "Dispose"})
local function box(parent, name, x, y, w, h, color, radius, z)
    local f = make("Frame", parent, {
        Name = name, Position = off(x, y), Size = off(w, h), BorderSizePixel = 0,
        BackgroundColor3 = color or white, BackgroundTransparency = color and 0 or 1,
        ZIndex = z or 1,
    })
    if radius and radius > 0 then
        make("UICorner", f, {CornerRadius = UDim.new(0, radius)})
    end
    return f
end

local function fillArea(parent, name, z)
    local layer = box(parent, name, 0, 0, 0, 0, nil, 0, z)
    layer.Size = UDim2.fromScale(1, 1)
    return layer
end

local function stroke(parent, color, width, transparency)
    return make("UIStroke", parent, {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = color or style.line,
        Thickness = width or 1, Transparency = transparency or 0,
    })
end

local function gradient(obj, a, b, angle)
    return make("UIGradient", obj, {Color = ColorSequence.new(a, b), Rotation = angle or 90})
end

local function button(parent, name, x, y, w, h, color, radius, z)
    local btn = make("TextButton", parent, {
        Name = name, Position = off(x, y), Size = off(w, h),
        AutoButtonColor = false, BorderSizePixel = 0, Text = "",
        BackgroundColor3 = color or white, BackgroundTransparency = color and 0 or 1,
        ZIndex = z or 2,
    })
    if radius and radius > 0 then make("UICorner", btn, {CornerRadius = UDim.new(0, radius)}) end
    return btn
end

local regular = Enum.Font.SourceSansSemibold
local bold = Enum.Font.SourceSansBold
local mono = Enum.Font.RobotoMono
local function text(parent, name, value, x, y, w, h, size, color, face, align, z)
    return make("TextLabel", parent, {
        Name = name, Text = value, Position = off(x, y), Size = off(w, h),
        TextSize = size, TextColor3 = color or style.ink, BackgroundTransparency = 1,
        Font = face or regular, TextXAlignment = align or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center, ZIndex = z or 2,
    })
end
local center, right = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local function lineAt(f, x1, y1, x2, y2, thickness)
    local dx, dy = x2 - x1, y2 - y1
    local length = math.sqrt(dx * dx + dy * dy)
    f.Position = off((x1 + x2) * 0.5, (y1 + y2) * 0.5)
    f.Size = off(length + thickness * 0.6, thickness)
    f.Rotation = math.deg(math.atan2(dy, dx))
end
local function line(parent, x1, y1, x2, y2, width, color, z)
    local f = box(parent, "Line", 0, 0, 1, 1, color, 0, z)
    f.AnchorPoint = xy(0.5, 0.5)
    lineAt(f, x1, y1, x2, y2, width)
    return f
end
local function path(parent, coords, width, color, z)
    for i = 1, #coords - 3, 2 do
        line(parent, coords[i], coords[i + 1], coords[i + 2], coords[i + 3], width, color, z)
    end
end

local function tween(obj, props)
    Tween:Create(obj, TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
local function hover(btn, a, b)
    btn.MouseEnter:Connect(function() tween(btn, {BackgroundColor3 = b}) end)
    btn.MouseLeave:Connect(function() tween(btn, {BackgroundColor3 = a}) end)
end

local function emblem(parent)
    local logo = box(parent, "Chile", 0, 0, 44, 44, white, 14, 2)
    gradient(logo, rgb(39, 91, 102), rgb(21, 48, 64), 70)
    stroke(logo, rgb(70, 132, 147), 1, 0.15)
    local a = box(logo, "Mark", 13, 11, 7, 26, style.mint, 3, 3)
    local b = box(logo, "Mark", 24, 7, 7, 26, style.blue, 3, 3)
    a.Rotation, b.Rotation = 22, 22
end

local service = game:GetService("GuiService")
local function safeInsets(touch)
    local a, b = service:GetGuiInset()
    if touch then
        local ok, full, safe = pcall(function()
            return service:GetInsetArea(Enum.ScreenInsets.None),
                service:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets)
        end)
        if ok and full and safe then
            a = xy(math.max(a.X, safe.Min.X-full.Min.X), math.max(a.Y, safe.Min.Y-full.Min.Y))
            b = xy(math.max(b.X, full.Max.X-safe.Max.X), math.max(b.Y, full.Max.Y-safe.Max.Y))
        end
    end
    return a, b
end

local bonesLayer = fillArea(gui, "Bones", 2)
local stage = fillArea(gui, "PanelArea", 5)
local uiChange
local refreshers = {}
local function watch(fn)
    refreshers[#refreshers + 1] = fn
end
local function refresh(animated)
    for _, fn in ipairs(refreshers) do fn(animated) end
    if uiChange then uiChange() end
end
local function change(k, value, animate)
    if cfg[k] == value then return end
    cfg[k] = value
    refresh(animate == true)
end

-- Название части, точка соединения, смещение относительно размера, родитель, X/Y образца.
-- По возможности используются реальные точки суставов из модели.
local R15 = {
    {"Head",          false,                 0,  0,     0,    0, 150, 90},
    {"UpperTorso",    "NeckRigAttachment",   0,  0.46,  0,    1, 150,127},
    {"UpperTorso",    "WaistRigAttachment",  0, -0.47,  0,    2, 150,180},
    {"LowerTorso",    false,                 0, -0.14,  0,    3, 150,201},
    {"LeftUpperArm",  "LeftShoulderRigAttachment", 0, 0.38, 0, 2, 108,132},
    {"LeftLowerArm",  "LeftElbowRigAttachment",    0, 0.48, 0, 5,  98,171},
    {"LeftHand",      "LeftWristRigAttachment",    0, 0.44, 0, 6,  92,207},
    {"LeftHand",      false,                       0,-0.30, 0, 7,  91,220},
    {"RightUpperArm", "RightShoulderRigAttachment",0, 0.38, 0, 2, 192,132},
    {"RightLowerArm", "RightElbowRigAttachment",   0, 0.48, 0, 9, 202,171},
    {"RightHand",     "RightWristRigAttachment",   0, 0.44, 0,10, 208,207},
    {"RightHand",     false,                       0,-0.30, 0,11, 209,220},
    {"LeftUpperLeg",  "LeftHipRigAttachment",      0, 0.47, 0, 4, 134,205},
    {"LeftLowerLeg",  "LeftKneeRigAttachment",     0, 0.48, 0,13, 130,259},
    {"LeftFoot",      "LeftAnkleRigAttachment",    0, 0.32, 0,14, 128,309},
    {"LeftFoot",      false,                       0,-0.18,-0.36,15,122,318},
    {"RightUpperLeg", "RightHipRigAttachment",     0, 0.47, 0, 4, 166,205},
    {"RightLowerLeg", "RightKneeRigAttachment",    0, 0.48, 0,17, 170,259},
    {"RightFoot",     "RightAnkleRigAttachment",   0, 0.32, 0,18, 172,309},
    {"RightFoot",     false,                       0,-0.18,-0.36,19,178,318},
}
local R6 = {
    {"Head",      false, 0, 0,    0, 0,150, 98},
    {"Torso",     false, 0, 0.39, 0, 1,150,138},
    {"Torso",     false, 0,-0.40, 0, 2,150,211},
    {"Left Arm",  false, 0, 0.38, 0, 2, 80,138},
    {"Left Arm",  false, 0,-0.42, 0, 4, 80,213},
    {"Right Arm", false, 0, 0.38, 0, 2,220,138},
    {"Right Arm", false, 0,-0.42, 0, 6,220,213},
    {"Left Leg",  false, 0, 0.42, 0, 3,126,228},
    {"Left Leg",  false, 0,-0.43, 0, 8,126,310},
    {"Right Leg", false, 0, 0.42, 0, 3,174,228},
    {"Right Leg", false, 0,-0.43, 0,10,174,310},
}

local function drawPreview(parent, selected)
    local scene = fillArea(parent, "Illustration", 1)
    local grid = rgb(83, 137, 160)
    for i = -4, 4 do
        box(scene, "Grid", 150 + i*30, 63, 1, 271, grid).BackgroundTransparency = 0.87
    end
    for i = 0, 9 do
        box(scene, "Grid", 30, 63 + i*30, 241, 1, grid).BackgroundTransparency = 0.87
    end
    for _, sx in ipairs({-1, 1}) do
        for _, sy in ipairs({-1, 1}) do
            local x, y = 150 + sx*121, 198 + sy*135
            path(scene, {x-sx*13,y, x,y, x,y-sy*13}, 2, rgb(99, 161, 177), 2)
        end
        for i = -5, 5 do
            local w = (i%5 == 0) and 9 or 4
            local x = 150 + sx*121
            line(scene, x, 198+i*17, x-w*sx, 198+i*17, 1, rgb(76, 121, 144), 2)
        end
    end
    local glow = box(scene, "Pool", 74, 317, 152, 14, style.mint, 8, 1)
    glow.BackgroundTransparency = 0.90
    local function avatar(def)
        local model = fillArea(scene, def == R6 and "R6" or "R15", 3)
        local contours, surfaces, bones, joints = {}, {}, {}, {}
        local function block(x, y, width, height, radius, angle, shade)
            local function shape(name, extra, color, z)
                local f = box(model, name, x, y, width+extra*2, height+extra*2, color, radius+extra, z)
                f.AnchorPoint = xy(0.5, 0.5)
                f.Rotation = angle
                return f
            end
            contours[#contours+1] = shape("Outline", 2, white, 1)
            local body = shape("Part", 0, shade, 2)
            gradient(body, white, rgb(160, 190, 209), 64)
            surfaces[#surfaces+1] = {body, shade}
        end
        local lit, mid, dark = rgb(72, 98, 123), rgb(53, 79, 104), rgb(45, 66, 89)
        if def == R6 then
            block(150, 98, 52, 50, 12, 0, lit)
            block(150, 172, 94, 96, 5, 0, mid)
            for _, s in ipairs({-1,1}) do
                block(150+70*s, 172, 44, 96, 5, 0, lit)
                block(150+24*s, 271, 45, 99, 5, 0, dark)
            end
        else
            block(150, 112, 22, 24, 5, 0, dark)
            block(150, 90, 42, 43, 12, 0, lit)
            for _, s in ipairs({-1,1}) do
                block(150+18*s, 232, 28, 60, 10, -4*s, mid)
                block(150+21*s, 284, 25, 51, 9, -2*s, dark)
                block(150+25*s, 315, 32, 17, 6, 0, mid)
                block(150+47*s, 150, 25, 52, 10, -14*s, lit)
                block(150+55*s, 189, 21, 41, 8, -10*s, mid)
                block(150+59*s, 216, 20, 20, 7, -5*s, lit)
            end
            block(150, 196, 58, 32, 10, 0, dark)
            block(150, 173, 62, 39, 10, 0, mid)
            block(150, 143, 76, 51, 13, 0, lit)
        end
        for _, p in ipairs(def) do
            local prev = def[p[6]]
            if prev then
                local segment = line(model, prev[7], prev[8], p[7], p[8], 2, white, 5)
                bones[#bones+1] = {segment, prev, p}
            end
            local r = prev and 2.6 or 4.5
            local point = box(model, "Point", p[7], p[8], r*2, r*2, white, 6, 6)
            point.AnchorPoint = xy(0.5,0.5)
            joints[#joints+1] = point
        end
        watch(function()
            model.Visible = selected() == def
            if not model.Visible then return end
            local outline = cfg.enabled and cfg.outline
            local bonesOn = cfg.enabled and cfg.skeleton
            local edge, bone = PALETTE[cfg.outlineColor], PALETTE[cfg.boneColor]
            for _, o in ipairs(contours) do
                o.BackgroundColor3 = edge
                o.BackgroundTransparency = outline and cfg.outlineTransparency/100 or 1
            end
            for _, s in ipairs(surfaces) do
                s[1].BackgroundColor3 = s[2]:Lerp(edge, outline and cfg.fill/100 or 0)
            end
            for _, entry in ipairs(bones) do
                local f, a, b = entry[1], entry[2], entry[3]
                f.BackgroundColor3 = bone
                f.BackgroundTransparency = bonesOn and cfg.boneTransparency/100 or 1
                lineAt(f, a[7], a[8], b[7], b[8], cfg.thickness)
            end
            for _, point in ipairs(joints) do
                point.BackgroundColor3 = bone
                point.BackgroundTransparency = bonesOn and cfg.boneTransparency/100 or 1
            end
        end)
    end
    avatar(R6)
    avatar(R15)
end

local function buildMenu()
    local touch = Input.TouchEnabled == true
    local capture, compact, widePhone, tall
    local reflow = {}
    local function tap(btn, callback)
        btn.Activated:Connect(function(input)
            if capture and capture.touch and input and input.UserInputType == Enum.UserInputType.Touch
                and input ~= capture.source then return end
            callback(input)
        end)
    end
    local menu = box(stage, "Window", 0, 0, 796, 600, nil, 0, 4)
    menu.AnchorPoint = xy(0.5, 0.5)
    local scale = make("UIScale", menu, {Scale = 1})
    for i = 1, 3 do
        local d = i * 4
        local shadow = box(menu, "Shadow", -d, 3 - d, 1, 1, rgb(1, 6, 15), 24 + d, 1)
        shadow.Size = UDim2.new(1, 2 * d, 1, 2 * d)
        shadow.BackgroundTransparency = 0.79 + i * 0.05
    end
    local panel = fillArea(menu, "Panel", 2)
    panel.BackgroundColor3, panel.BackgroundTransparency = white, 0
    panel.Active = true
    make("UICorner", panel, {CornerRadius = UDim.new(0, 23)})
    gradient(panel, rgb(17, 26, 40), rgb(10, 16, 28), 75)
    local rim = stroke(panel, white, 1.25, 0.2)
    gradient(rim, rgb(88, 142, 158), rgb(40, 56, 78), 65)

    local logo = box(panel, "Brand", 24, 21, 44, 44, nil)
    emblem(logo)
    text(panel, "Title", "CHILE PROJECT", 82, 14, 196, 32, 23, style.ink, Enum.Font.BuilderSansExtraBold)
    local badge = box(panel, "Badge", 274, 20, 46, 22, rgb(25, 64, 69), 7)
    text(badge, "Label", "ESP", 0, 0, 46, 22, 14, style.mint, Enum.Font.BuilderSansBold, center)
    text(panel, "Subtitle", "Подсветка персонажей", 82, 43, 240, 24, 18, style.dim)
    local drag = button(panel, "Drag", 0, 0, 520, 82, nil, nil, 4)
    local top = box(panel, "Actions", 543, 22, 229, 42, nil, 0, 6)
    local stateLabel = text(top, "State", "", -26, 0, 128, 42, 19, style.mint, regular, right)
    watch(function()
        stateLabel.Text = cfg.enabled and "Включено" or "Выключено"
        stateLabel.TextColor3 = cfg.enabled and style.mint or style.dim
    end)
    box(top, "Divider", 176, 9, 1, 24, style.line)
    local r = touch and 23 or 19
    local hide = button(top, "Hide", 210-r, 21-r, 2*r, 2*r, style.card, 12)
    line(hide, r-5, r-5, r+5, r+5, 2, style.ink, 3)
    line(hide, r-5, r+5, r+5, r-5, 2, style.ink, 3)
    hover(hide, style.card, style.rail)
    local iconSize = touch and 54 or 44
    local launcher = button(stage, "Open", 18, 0, iconSize, iconSize, nil, 14, 8)
    launcher.Visible = false
    emblem(launcher)
    if touch then
        launcher.Chile.AnchorPoint = xy(0.5,0.5)
        launcher.Chile.Position = UDim2.fromScale(0.5,0.5)
        make("UIScale", launcher.Chile, {Scale = 1.15})
    end

    local function toggle(parent, key, x, y)
        local extra = touch and (key=="enabled" and 4 or 354) or 0
        local pad = touch and (key=="enabled" and 4 or 9) or 0
        local hit = button(parent, "Toggle_" .. key, x-extra, y-pad, 54+extra, 40+pad*2, nil, nil, 3)
        local rail = box(hit, "Rail", 4+extra, 7+pad, 46, 26, style.rail, 13)
        local dot = box(rail, "Knob", 4, 4, 18, 18, style.ink, 9, 2)
        local last
        watch(function(animated)
            local yes = cfg[key]
            if yes == last then return end
            last = yes
            local c = yes and style.mint or style.rail
            local d = yes and style.dark or style.ink
            local pos = off(yes and 24 or 4, 4)
            if animated then
                tween(rail, {BackgroundColor3 = c})
                tween(dot, {Position = pos, BackgroundColor3 = d})
            else
                rail.BackgroundColor3, dot.BackgroundColor3, dot.Position = c, d, pos
            end
        end)
        tap(hit, function() change(key, not cfg[key], true) end)
    end
    toggle(top, "enabled", 111, 1)

    local preview = box(panel, "Preview", 24, 86, 300, 428, white, 17, 2)
    gradient(preview, rgb(23, 45, 61), rgb(14, 26, 44), 82)
    stroke(preview, rgb(52, 82, 102))
    local settings = box(panel, "Settings", 340, 86, 432, 428, nil, 0, 2)
    local function card(name, title, y, key)
        local f = box(settings, name, 0, y, 432, 206, style.card, 17)
        stroke(f)
        local c = key == "outline" and style.mint or style.blue
        local tile = box(f, "Tile", 18, 15, 33, 33, key=="outline" and rgb(25, 63, 69) or rgb(26, 54, 81), 10)
        if key=="outline" then
            path(tile, {16.5,6, 26,11.5, 26,21.5, 16.5,27, 7,21.5, 7,11.5, 16.5,6}, 1.8, c, 2)
            path(tile, {16.5,11, 21.5,14, 21.5,19, 16.5,22, 11.5,19, 11.5,14, 16.5,11}, 1.3, c, 2)
        else
            path(tile, {8,22, 16,11, 25,22}, 1.8, c, 2)
            for _, p in ipairs({{8,22},{16,11},{25,22}}) do
                local dot = box(tile, "Joint", p[1]-2.5, p[2]-2.5, 5, 5, style.card, 3, 3)
                stroke(dot, c, 1.8)
            end
        end
        text(f, "Heading", title, 62, 13, 274, 37, 23, style.ink, bold)
        toggle(f, key, 362, 11)
        box(f, "Divider", 20, 61, 392, 1, style.line)
        return f
    end
    local outline = card("Outline", "Обводка", 0, "outline")
    local skeleton = card("Skeleton", "Скелет", 222, "skeleton")

    local function palette(parent, key)
        local label = text(parent, "ColorLabel", "Цвет", 21, 69, touch and 63 or 132, 32, touch and 20 or 19, style.dim)
        local buttons = {}
        local w, h = touch and 48 or 36, touch and 44 or 38
        reflow[#reflow+1] = function()
            local cy = tall and 94 or 85
            label.Position = off(21,cy-16)
            for i, hit in ipairs(buttons) do
                hit.Position = off(touch and 84+(i-1)*48 or 152+(i-1)*38,cy-h/2)
            end
        end
        for i, color in ipairs(PALETTE) do
            local hit = button(parent, "Color_" .. key .. "_" .. i, 0, 0, w, h)
            buttons[i] = hit
            local swatch = box(hit, "Swatch", w/2-11, h/2-11, 22, 22, color, 11)
            local ring = box(hit, "Selected", w/2-15, h/2-15, 30, 30, nil, 15, 2)
            stroke(ring, color, 1.5, 0.15)
            path(ring, {10,15, 14,19, 21,11}, 2.2, style.dark, 4)
            watch(function() ring.Visible = cfg[key] == i end)
            tap(hit, function() change(key, i) end)
            if not touch then
                hit.MouseEnter:Connect(function() tween(swatch, {Size=off(24,24),Position=off(6,7)}) end)
                hit.MouseLeave:Connect(function() tween(swatch, {Size=off(22,22),Position=off(7,8)}) end)
            end
        end
    end
    palette(outline, "outlineColor")
    palette(skeleton, "boneColor")

    local function begin(input, callback, finish)
        local kind = input.UserInputType
        if capture or (kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1) then return end
        capture = {source = input, move = callback, finish = finish, touch = kind==Enum.UserInputType.Touch}
        callback(input.Position)
    end
    on(Input.InputChanged, function(input)
        if not capture then return end
        if input == capture.source or (not capture.touch and input.UserInputType == Enum.UserInputType.MouseMovement) then
            capture.move(input.Position)
        end
    end)
    on(Input.InputEnded, function(input)
        if capture and (input==capture.source or (not capture.touch and input.UserInputType==Enum.UserInputType.MouseButton1)) then
            local finish = capture.finish
            capture = nil
            if finish then finish() end
        end
    end)
    on(Input.WindowFocusReleased, function() capture = nil end)

    local function slider(parent, key, label, y, min, max, step, suffix, color)
        local isRange = key == "distance"
        local lastStep = isRange and max+step or max
        local x = isRange and 24 or 170
        local width = isRange and 252 or 166
        local captionY = isRange and y-49 or y-15
        local caption = text(parent, "Caption_" .. key, label, 21, captionY, 144, 30, touch and 20 or 19, style.dim)
        local value, chip
        if isRange then
            value = text(parent, "Value_" .. key, "", 144, captionY, 134, 30, 17, color, mono, right)
        else
            chip = box(parent, "Readout", 353, y-14, 59, 28, style.well, 8)
            value = text(chip, "Value_" .. key, "", 0, 0, 59, 28, touch and 17 or 16, color, mono, center)
        end
        local hit = button(parent, "Slider_" .. key, x-9, y-19, width+18, 38)
        local rail = box(hit, "Rail", 9, 16, width, 6, style.rail, 3)
        local track = box(rail, "Progress", 0, 0, 0, 6, color, 3)
        local thumb = touch and 20 or 15
        local knob = box(rail, "Handle", 0, 3, thumb, thumb, color, 10, 3)
        reflow[#reflow+1] = function()
            local cy = tall and not isRange and (y==128 and 149 or 204) or y
            local h = tall and not isRange and 54 or (touch and 42 or 38)
            if chip then
                caption.Position = off(21, cy-15)
                chip.Position = off(353, cy-14)
            end
            hit.Size, hit.Position = off(width+18, h), off(x-9, cy-h/2)
            rail.Position = off(9, h/2-3)
        end
        knob.AnchorPoint = xy(0.5, 0.5)
        stroke(knob, style.well, 2)
        local last
        watch(function()
            local v = cfg[key]
            if last == v then return end
            last = v
            local k = v == math.huge and 1 or math.clamp((v-min)/(lastStep-min), 0, 1)
            track.Size = UDim2.fromScale(k, 1)
            track.Visible = k > 0
            knob.Position = UDim2.fromScale(k, 0.5)
            value.Text = v == math.huge and "Без лимита" or tostring(v) .. suffix
        end)
        hit.InputBegan:Connect(function(input)
            begin(input, function(pos)
                local size = rail.AbsoluteSize.X
                if size <= 0 then return end
                local t = math.clamp((pos.X-rail.AbsolutePosition.X)/size, 0, 1)
                local rounded = min + step * math.floor((lastStep-min)*t/step + 0.5)
                change(key, isRange and rounded > max and math.huge or math.clamp(rounded, min, max))
            end)
        end)
    end
    slider(outline, "outlineTransparency", "Прозрачность", 128, 0, 100, 1, "%", style.mint)
    slider(outline, "fill", "Заливка", 170, 0, 100, 1, "%", style.mint)
    slider(skeleton, "boneTransparency", "Прозрачность", 128, 0, 100, 1, "%", style.blue)
    slider(skeleton, "thickness", "Толщина", 170, 1, 5, 1, " px", style.blue)
    local rangeRow = box(preview, "RangeRow", 0, 350, 300, 78, nil, 0, 3)
    box(rangeRow, "Divider", 20, 0, 260, 1, rgb(45, 67, 89))
    slider(rangeRow, "distance", "Дальность", 54, 25, 1000, 25, " студов", style.mint)

    local function segmented(parent, x, y, w, labels, name, selected, set)
        local h = touch and 44 or 34
        local strip = box(parent, name, x, y, w, h, style.well, 10, 5)
        local each = (w-6)/#labels
        for i, caption in ipairs(labels) do
            local item = button(strip, name .. i, 3+(i-1)*each, 3, each, h-6, nil, 8)
            local t = text(item, "Caption", caption, 0, 0, each, h-6, touch and 19 or 17, style.dim, bold, center)
            local function paint()
                local active = selected() == i
                item.BackgroundTransparency = active and 0 or 1
                item.BackgroundColor3 = rgb(36, 68, 83)
                t.TextColor3 = active and style.mint or style.dim
            end
            watch(paint)
            tap(item, function() set(i) end)
        end
    end
    local rig, tab = 2, 1
    text(preview, "Heading", "Предпросмотр", 19, 13, 155, 34, 21, style.ink, bold, nil, 4)
    segmented(preview, touch and 170 or 179, touch and 8 or 13, touch and 114 or 104, {"R6", "R15"}, "Rig", function() return rig end, function(i)
        rig = i
        refresh(false)
    end)

    drawPreview(preview, function() return rig == 1 and R6 or R15 end)
    local art = preview.Illustration
    art.AnchorPoint = xy(0.5,0.5)
    art.Size = off(300,396)
    local artScale = make("UIScale", art, {Scale=1})

    local bottom = box(panel, "Footer", 24, 532, 748, 46)
    local hint = box(bottom, "Keyboard", 0, 0, 416, 46)
    local key = button(hint, "Key", 0, 3, 158, 40, style.card, 11)
    local keyBorder = stroke(key, style.rail)
    local keyText = text(key, "KeyName", "", 5, 0, 148, 40, 17, style.ink, regular, center)
    local keyHint = text(hint, "Hint", "", 171, 3, 239, 40, 18, style.dim)
    local listening, menuKey = false, DEFAULT_KEY
    local middle = Enum.UserInputType.MouseButton3
    local names = {
        RightShift = "Right Shift", LeftShift = "Left Shift", LeftControl = "Left Ctrl",
        RightControl = "Right Ctrl", LeftAlt = "Left Alt", RightAlt = "Right Alt",
        Return = "Enter", MouseButton3 = "Средняя кнопка",
    }
    local saved = playerGui:GetAttribute(KEY_ATTR)
    if saved == middle.Name then
        menuKey = middle
    elseif type(saved) == "string" and saved ~= "Unknown" and saved ~= "Escape" then
        local ok, code = pcall(function() return Enum.KeyCode[saved] end)
        if ok and code then menuKey = code end
    end
    local function listen(active)
        listening = active
        keyText.Text = active and "Нажми клавишу" or names[menuKey.Name] or menuKey.Name
        keyText.TextColor3 = active and style.mint or style.ink
        keyBorder.Color = active and style.mint or style.rail
        key.BackgroundColor3 = active and rgb(23, 57, 64) or style.card
        keyHint.Text = active and "Esc — отмена" or "Клавиша меню"
    end
    local function setKey(code)
        menuKey = code
        playerGui:SetAttribute(KEY_ATTR, code.Name)
        listen(false)
    end
    tap(key, function()
        capture = nil
        listen(not listening)
    end)
    key.MouseEnter:Connect(function() keyBorder.Color = style.mint end)
    key.MouseLeave:Connect(function() if not listening then keyBorder.Color = style.rail end end)
    on(Input.WindowFocusReleased, function() listen(false) end)
    listen(false)
    local reset = button(bottom, "Reset", 450, 0, 142, 46, style.card, 13)
    stroke(reset, style.line)
    text(reset, "Caption", "Сбросить", 0, 0, 142, 46, 19, style.ink, bold, center)
    local done = button(bottom, "Done", 604, 0, 144, 46, style.mint, 13)
    text(done, "Caption", "Готово", 0, 0, 144, 46, 20, style.dark, bold, center)
    hover(reset, style.card, style.line)
    hover(done, style.mint, rgb(137, 250, 225))
    tap(reset, function()
        capture = nil
        defaults()
        setKey(DEFAULT_KEY)
        refresh(true)
    end)

    local tabs = box(panel, "MobileTabs", 24, 83, 432, 44)
    local sideTabs = box(panel, "MobileSections", 340, 64, 432, 44)
    local section = 1
    local function pages()
        settings.Visible = not compact or tab == 1
        preview.Visible = not compact or tab == 2
        tabs.Visible = compact
        sideTabs.Visible = widePhone
        outline.Visible = not widePhone or section == 1
        skeleton.Visible = not widePhone or section == 2
    end
    segmented(sideTabs, 0, 0, 432, {"Обводка", "Скелет"}, "Section", function() return section end,
        function(i)
            section = i
            pages()
            refresh(false)
        end)
    segmented(tabs, 0, 0, 432, {"Настройки", "Предпросмотр"}, "Page", function() return tab end,
        function(i)
            tab = i
            pages()
            refresh(false)
        end)
    local function open(value)
        capture = nil
        listen(false)
        hide.Modal = value
        menu.Visible = value
        launcher.Visible = not value
    end
    tap(hide, function() open(false) end)
    tap(done, function() open(false) end)
    -- Позиция значка задана долей доступной области, включая поворот экрана.
    local iconOrigin, iconSpan
    local iconRatio = playerGui:GetAttribute(ICON_ATTR)
    if typeof(iconRatio) ~= "Vector2" then iconRatio = nil end
    local dragged = false
    local function placeIcon(x, y)
        local dx = math.clamp(x-iconOrigin.X, 0, iconSpan.X)
        local dy = math.clamp(y-iconOrigin.Y, 0, iconSpan.Y)
        launcher.Position = off(math.floor(iconOrigin.X+dx+0.5), math.floor(iconOrigin.Y+dy+0.5))
        return dx, dy
    end
    launcher.InputBegan:Connect(function(input)
        local kind = input.UserInputType
        if capture or not iconOrigin or not launcher.Visible then return end
        if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then return end
        local start, from = input.Position, launcher.Position
        local threshold = kind == Enum.UserInputType.Touch and 8 or 4
        dragged = false
        begin(input, function(pos)
            local dx, dy = pos.X-start.X, pos.Y-start.Y
            if not dragged and dx*dx + dy*dy < threshold*threshold then return end
            dragged = true
            local x, y = placeIcon(from.X.Offset+dx, from.Y.Offset+dy)
            iconRatio = xy(x/math.max(iconSpan.X,1), y/math.max(iconSpan.Y,1))
        end, function()
            if dragged then playerGui:SetAttribute(ICON_ATTR, iconRatio) end
        end)
    end)
    launcher.Activated:Connect(function(input)
        if not launcher.Visible then return end
        if input and input.UserInputType == Enum.UserInputType.Touch
            and capture and capture.source ~= input then return end
        if not dragged or (input and input.KeyCode == Enum.KeyCode.ButtonA) then open(true) end
    end)
    on(Input.InputBegan, function(event, processed)
        if Input:GetFocusedTextBox() then
            if listening then listen(false) end
            return
        end
        local code = event.KeyCode
        if listening and code == Enum.KeyCode.Escape then
            listen(false)
            return
        end
        if processed then return end
        if event.UserInputType == middle then
            code = middle
        elseif event.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        if not code or code == Enum.KeyCode.Unknown then return end
        if listening then
            setKey(code)
        elseif code == menuKey then
            open(not menu.Visible)
        end
    end)

    local width, height, lo, hi, at
    local function move(p)
        at = xy(math.clamp(p.X, lo.X, hi.X), math.clamp(p.Y, lo.Y, hi.Y))
        local screen = stage.AbsoluteSize
        if screen.X > 0 and screen.Y > 0 then
            menu.Position = UDim2.fromScale(math.floor(at.X+0.5)/screen.X, math.floor(at.Y+0.5)/screen.Y)
        end
    end
    local function layout()
        local screen = stage.AbsoluteSize
        if screen.X <= 0 or screen.Y <= 0 then return end
        local a, b = safeInsets(touch)
        local left, topInset = math.max(a.X, 8), math.max(a.Y, 8)
        local availableX = math.max(1, screen.X - left - math.max(b.X, 8))
        local availableY = math.max(1, screen.Y - topInset - math.max(b.Y, 8))
        compact = availableX / availableY < 1.12
        widePhone = touch and not compact and availableY < 530
        tall = touch and compact
        width = compact and 480 or 796
        height = widePhone and 338 or (tall and 728 or (compact and 644 or 600))
        local want = math.clamp(math.min(screen.X/1536, screen.Y/864), 1, 1.8)
        local s = math.min(want, availableX/width, availableY/height)
        menu.Size = off(width, height)
        scale.Scale = s
        capture = nil
        local headerY = widePhone and 11 or 22
        top.Position = off(width-253, headerY)
        logo.Position = off(24, headerY-1)
        panel.Title.Position = off(82, widePhone and 16 or 14)
        panel.Subtitle.Visible = not widePhone
        stateLabel.Visible = not compact and not widePhone
        drag.Size = widePhone and off(330,62) or off(width-(compact and 148 or 256), 82)

        local previewH = widePhone and 258 or 428
        preview.Size = off(300,previewH)
        preview.Position = widePhone and off(24,64) or (compact and off(90,tall and 180 or 130) or off(24,86))
        rangeRow.Position = off(0,previewH-78)
        artScale.Scale = widePhone and 0.44 or 1
        art.Position = UDim2.fromScale(0.5, (widePhone and 116 or 198)/previewH)

        settings.Position = widePhone and off(340,116) or (compact and off(24,tall and 144 or 130) or off(340,86))
        settings.Size = off(432,widePhone and 206 or (tall and 500 or 428))
        local ch = tall and 242 or 206
        outline.Size, skeleton.Size = off(432,ch), off(432,ch)
        skeleton.Position = off(0,widePhone and 0 or ch+16)
        for _, adjust in ipairs(reflow) do adjust() end

        bottom.Position = widePhone and off(336,9) or off(24,height-68)
        local footerWidth = widePhone and 308 or width-48
        bottom.Size = off(footerWidth,46)
        hint.Visible = Input.KeyboardEnabled or Input.MouseEnabled
        keyHint.Visible = not compact and not widePhone
        hint.Size = off((compact or widePhone) and 158 or 416, 46)
        local buttonWidth = compact and (hint.Visible and 125 or 210) or 144
        if widePhone then
            buttonWidth = hint.Visible and 84 or 124
            key.Size = off(120, 42)
            keyText.Size = off(112,42)
            keyText.TextSize = 14
        else
            key.Size = off(158,40)
            keyText.Size = off(148,40)
            keyText.TextSize = 17
        end
        reset.Caption.TextSize = widePhone and hint.Visible and 17 or 19
        done.Caption.TextSize = widePhone and hint.Visible and 18 or 20
        reset.Position = off(footerWidth-2*buttonWidth-12, 0)
        done.Position = off(footerWidth-buttonWidth, 0)
        for _, btn in ipairs({reset, done}) do
            btn.Size = off(buttonWidth, 46)
            btn.Caption.Size = UDim2.fromScale(1, 1)
        end
        iconOrigin = xy(left, topInset)
        iconSpan = xy(math.max(0,availableX-launcher.Size.X.Offset), math.max(0,availableY-launcher.Size.Y.Offset))
        local iconX = iconRatio and iconRatio.X*iconSpan.X or 6
        local iconY = iconRatio and iconRatio.Y*iconSpan.Y or availableY*0.45
        placeIcon(left+iconX, topInset+iconY)
        local halfX, halfY = width*s*0.5, height*s*0.5
        lo = xy(left+halfX, topInset+halfY)
        hi = xy(math.max(lo.X,left+availableX-halfX), math.max(lo.Y,topInset+availableY-halfY))
        move(xy(left+availableX*0.5, topInset+availableY*0.5))
        pages()
    end
    drag.InputBegan:Connect(function(input)
        if not at then return end
        local start, from = input.Position, at
        begin(input, function(pos)
            move(xy(from.X+pos.X-start.X, from.Y+pos.Y-start.Y))
        end)
    end)
    on(stage:GetPropertyChangedSignal("AbsoluteSize"), layout)
    if touch then
        on(service:GetPropertyChangedSignal("TopbarInset"), layout)
        on(Input:GetPropertyChangedSignal("KeyboardEnabled"), layout)
        on(Input:GetPropertyChangedSignal("MouseEnabled"), layout)
    end
    layout()
    open(true)
end

-- Локальные эффекты. Игровые модели не меняются.
local effects
local records = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = true
local lastCamera, lastBody
local function releaseHighlight(r)
    if r.highlight then r.highlight:Destroy() end
    r.highlight = nil
end
local function releaseBones(r)
    if r.layer then r.layer:Destroy() end
    r.layer, r.points, r.rig = nil, nil, nil
end
local function release(r)
    releaseHighlight(r)
    releaseBones(r)
    if r.added then r.added:Disconnect() end
    if r.removed then r.removed:Disconnect() end
    r.added, r.removed = nil, nil
    r.character, r.root, r.chest, r.human = nil, nil, nil, nil
    r.parts, r.definition, r.visiblePart, r.hiddenAt = nil, nil, nil, nil
    r.dirty = true
end

-- Отдельно учитываем модели с Humanoid и видимые аватары с AnimationController.
-- При смене персонажа не создаём второй комплект линий поверх первого.
local markers, activeModels = {}, {}
local rosterDirty, nextRoster = true, 0
local function consider(obj)
    if obj:IsA("Humanoid") or obj:IsA("AnimationController") or
        (obj.Name == "Head" and obj:IsA("BasePart")) then
        markers[obj] = true
        rosterDirty = true
    end
end
local function forget(obj)
    if markers[obj] then
        markers[obj] = nil
        rosterDirty = true
    end
end
local function add(player)
    if player ~= me and not records[player] then
        records[player] = {phase=(player.UserId%19)/19}
    end
    rosterDirty = true
end
local function remove(key)
    local r = records[key]
    if r then release(r) end
    records[key] = nil
    rosterDirty = true
end

local function excluded(model, camera)
    local self = me.Character
    return model == self or (self and (model:IsDescendantOf(self) or self:IsDescendantOf(model)))
        or model:IsDescendantOf(camera) or model:FindFirstAncestorOfClass("Tool")
        or model:FindFirstAncestorOfClass("Accessory")
end
local function related(model, set)
    local p = model
    while p and p ~= World do
        if set[p] then return true end
        p = p.Parent
    end
    return false
end
local function hasAvatarShape(model)
    local chest = model:FindFirstChild("Torso", true) or model:FindFirstChild("UpperTorso", true)
    if not chest or not chest:IsA("BasePart") then return false end
    local leg = model:FindFirstChild("Left Leg", true) or model:FindFirstChild("LeftUpperLeg", true)
        or model:FindFirstChild("Right Leg", true) or model:FindFirstChild("RightUpperLeg", true)
    return leg and leg:IsA("BasePart")
end
local function syncModels(cam, now)
    rosterDirty, nextRoster = false, now+0.5
    local assigned, names = {}, {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player.Character then assigned[player.Character] = true end
        if player ~= me then names[player.Name] = true end
    end
    local candidates, wanted = {}, {}
    for obj in pairs(markers) do
        if obj:IsDescendantOf(World) then
            local model = obj:FindFirstAncestorOfClass("Model")
            if model and not related(model, assigned) and not excluded(model, cam)
                and model.Name ~= me.Name and not candidates[model] then
                if obj:IsA("Humanoid") or hasAvatarShape(model)
                    or (names[model.Name] and obj:IsA("BasePart")) then
                    candidates[model] = true
                end
            end
        end
    end
    for model in pairs(candidates) do
        if not related(model.Parent, candidates) then wanted[model] = true end
    end
    for model in pairs(activeModels) do
        if not wanted[model] then remove(model) end
    end
    activeModels = wanted
    for model in pairs(wanted) do
        if not records[model] then records[model] = {model=model, phase=0.5} end
    end
end

local function useOutline()
    return cfg.outline and (cfg.outlineTransparency < 100 or cfg.fill > 0)
end
local function useBones()
    return cfg.skeleton and cfg.boneTransparency < 100
end
local function paintHighlight(h)
    h.OutlineColor = PALETTE[cfg.outlineColor]
    h.OutlineTransparency = cfg.outlineTransparency / 100
    h.FillColor = h.OutlineColor
    h.FillTransparency = 1 - cfg.fill / 100
end
local function paintBone(segment)
    segment.BackgroundColor3 = PALETTE[cfg.boneColor]
    segment.BackgroundTransparency = cfg.boneTransparency / 100
    segment.UIStroke.Transparency = 0.42 + 0.58 * segment.BackgroundTransparency
end
uiChange = function()
    for _, r in pairs(records) do
        if not cfg.enabled or not useOutline() then
            releaseHighlight(r)
        elseif r.highlight then
            paintHighlight(r.highlight)
        end
        if not cfg.enabled or not useBones() then
            releaseBones(r)
        elseif r.points then
            for _, node in ipairs(r.points) do
                if node.segment then paintBone(node.segment) end
            end
        end
    end
end

local function rigFor(r, def)
    releaseBones(r)
    r.rig, r.points = def, {}
    r.layer = fillArea(bonesLayer, "Character", 1)
    r.layer.Visible = false
    for i, point in ipairs(def) do
        local node = {spec = point}
        if point[6] ~= 0 then
            local segment = box(r.layer, "Bone", 0, 0, 0, 0, white, 0)
            segment.AnchorPoint = xy(0.5,0.5)
            segment.Visible = false
            stroke(segment, rgb(7,13,22), 1)
            paintBone(segment)
            node.segment = segment
        end
        r.points[i] = node
    end
    r.nextCheck = 0
end

local function partName(name)
    return (name:lower():gsub("[%s_%-]", ""))
end
local function visiblePart(part)
    return part and part.Parent and part.Transparency < 1 and part.LocalTransparencyModifier < 1
end
local function wearable(obj)
    return obj:FindFirstAncestorOfClass("Accessory") or obj:FindFirstAncestorOfClass("Tool")
end

-- Для нестандартного тела используем соединения его собственных частей.
local function fromJoints(motors, bones, body)
    local def, indices = {}, {}
    local function index(part, bone)
        local key = bone or part
        if indices[key] then return indices[key] end
        local id = #def+1
        def[id] = {false, false, 0, 0, 0, 0, part=part, bone=bone}
        indices[key] = id
        return id
    end
    local function link(a, b)
        if a ~= b and def[b][6] == 0 then def[b][6] = a end
    end
    for _, joint in ipairs(motors) do
        local a, b = joint.Part0, joint.Part1
        if body[a] and body[b] then link(index(a), index(b)) end
        if #def >= 48 then break end
    end
    if #def < 48 then
        for _, bone in ipairs(bones) do
            local parent = bone.Parent
            if parent and parent:IsA("Bone") then
                local mesh = bone:FindFirstAncestorWhichIsA("BasePart")
                if mesh and body[mesh] then link(index(mesh, parent), index(mesh, bone)) end
            end
            if #def >= 48 then break end
        end
    end
    return #def >= 2 and def or nil
end

local function scan(r, model, now)
    if not r.character then
        r.character = model
        local function dirty(obj)
            if obj:IsA("BasePart") or obj:IsA("Humanoid") or obj:IsA("Motor6D")
                or obj:IsA("Attachment") or obj:IsA("Bone") then
                r.dirty = true
            end
        end
        r.added = model.DescendantAdded:Connect(dirty)
        r.removed = model.DescendantRemoving:Connect(dirty)
    end
    local parts, body, motors, bones = {}, {}, {}, {}
    local bodyPart, human
    for _, obj in ipairs(model:GetDescendants()) do
        if obj:IsA("Humanoid") and not wearable(obj) then
            if not human or obj.Parent == model then human = obj end
        elseif obj:IsA("BasePart") and not wearable(obj) then
            local name = partName(obj.Name)
            local old = parts[name]
            if not old or (not visiblePart(old) and visiblePart(obj)) then parts[name] = obj end
            body[obj] = true
            if not bodyPart and visiblePart(obj) then bodyPart = obj end
        elseif obj:IsA("Motor6D") and not wearable(obj) then
            motors[#motors+1] = obj
        elseif obj:IsA("Bone") and not wearable(obj) then
            bones[#bones+1] = obj
        end
    end
    local chest = parts.uppertorso or parts.torso
    local def
    if parts.uppertorso and (parts.leftupperarm or parts.rightupperarm or parts.lowertorso) then
        def = R15
    elseif parts.torso and (parts.leftarm or parts.rightarm or parts.leftleg or parts.rightleg) then
        def = R6
    else
        def = fromJoints(motors, bones, body)
        if not def and chest then def = parts.uppertorso and R15 or R6 end
    end
    r.parts, r.human, r.chest, r.definition = parts, human, chest, def
    r.root = chest or parts.lowertorso or parts.humanoidrootpart or parts.head or model.PrimaryPart or bodyPart
    r.visiblePart = (visiblePart(chest) and chest) or bodyPart
    r.dirty, r.retry = false, now + 0.5
end

local function bindPoints(r)
    for _, node in ipairs(r.points) do
        local d = node.spec
        local part = d.part or r.parts[partName(d[1])]
        local att = part and d[2] and part:FindFirstChild(d[2])
        node.part = part
        node.attachment = att and att:IsA("Attachment") and att or nil
        node.clear = nil
    end
end
local function joint(node)
    local part = node.part
    if not visiblePart(part) then return nil end
    local bone = node.spec.bone
    if bone then
        if bone.Parent then return bone.TransformedWorldCFrame.Position end
        return nil
    end
    local att = node.attachment
    if att and att.Parent == part then return att.WorldPosition end
    local d, size = node.spec, part.Size
    return part.CFrame * Vector3.new(size.X*d[3], size.Y*d[4], size.Z*d[5])
end

local elapsed = 0
local function hide(r)
    if not r.highlight and not r.layer then return end
    if not r.hiddenAt then
        r.hiddenAt = elapsed
        if r.layer then r.layer.Visible = false end
        if r.highlight then r.highlight.Enabled = false end
    elseif elapsed - r.hiddenAt >= 2 then
        releaseHighlight(r)
        releaseBones(r)
    end
end
-- Корректно обрезаем отрезок, даже если один сустав за камерой
-- или оба конца лежат за противоположными краями экрана.
local NEAR = 0.05
local function clipAxis(a, delta, size, first, last)
    if math.abs(delta) < 1e-6 then
        if a < 0 or a > size then return 1, 0 end
        return first, last
    end
    local low, high = -a / delta, (size-a) / delta
    if low > high then low, high = high, low end
    return math.max(first, low), math.min(last, high)
end

local function drawBone(segment, a, b, cam, viewport)
    local p, q = a.screen, b.screen
    if not p or not q or (p.Z <= NEAR and q.Z <= NEAR) then return false end
    if p.Z <= NEAR or q.Z <= NEAR then
        local t = (NEAR-p.Z)/(q.Z-p.Z)
        local edge = cam:WorldToViewportPoint(a.world+(b.world-a.world)*t)
        if p.Z <= NEAR then p = edge else q = edge end
    end
    local dx, dy = q.X-p.X, q.Y-p.Y
    local first, last = clipAxis(p.X, dx, viewport.X, 0, 1)
    if first > last then return false end
    first, last = clipAxis(p.Y, dy, viewport.Y, first, last)
    if first > last then return false end
    lineAt(segment, p.X+dx*first, p.Y+dy*first, p.X+dx*last, p.Y+dy*last, cfg.thickness)
    return true
end

local function project(r, cam, eye, now)
    local layer, nodes = r.layer, r.points
    local check = not THROUGH_WALLS and (not layer.Visible or now >= r.nextCheck)
    if check then
        -- Распределяем проверки видимости по времени, поза обновляется каждый кадр.
        r.nextCheck = now + (0.04 + r.phase*0.02)
    end
    layer.Visible = true
    for _, n in ipairs(nodes) do
        local position = joint(n)
        local p = position and cam:WorldToViewportPoint(position)
        n.world = position
        if not p then
            n.screen, n.clear = nil, nil
        elseif THROUGH_WALLS then
            n.screen = p
        else
            if check or n.clear == nil then
                local hit = World:Raycast(eye, position-eye, params)
                n.clear = not hit or hit.Instance:IsDescendantOf(r.character)
            end
            n.screen = n.clear and p or nil
        end
    end
    local viewport = cam.ViewportSize
    for _, n in ipairs(nodes) do
        if n.segment then
            n.segment.Visible = drawBone(n.segment, n, nodes[n.spec[6]], cam, viewport)
        end
    end
end
local function update(r, model, cam, eye, now, focal, minimum)
    if r.character ~= model then release(r) end
    if not model or not model:IsDescendantOf(World) or excluded(model, cam) then
        if r.character then release(r) end
        return
    end
    if not r.character or r.dirty or (r.visiblePart and not visiblePart(r.visiblePart))
        or (now >= r.retry and (not r.visiblePart or not r.definition or not r.root or not r.root.Parent)) then
        scan(r, model, now)
        r.rebind = true
    end
    local root, human = r.root, r.human
    if (r.model and not r.definition and not r.parts.head)
        or not root or not root:IsDescendantOf(model) or not visiblePart(r.visiblePart)
        or (human and human.Health <= 0) then
        hide(r)
        return
    end
    local pos = root.Position
    local distance = (pos-eye).Magnitude
    if distance > cfg.distance then hide(r) return end
    local screen = cam:WorldToViewportPoint(pos)
    local viewport = cam.ViewportSize
    local pixels = screen.Z > NEAR and 5*focal/screen.Z or math.huge
    -- Вплотную к камере часть тела может быть в кадре, даже когда центр уже за ним.
    if distance > 6 then
        local margin = math.max(pixels, minimum)
        if screen.Z <= NEAR or screen.X < -margin or screen.X > viewport.X+margin
            or screen.Y < -margin or screen.Y > viewport.Y+margin then
            hide(r)
            return
        end
    end
    r.hiddenAt = nil
    if useOutline() then
        if not r.highlight or not r.highlight.Parent then
            r.highlight = make("Highlight", effects, {
                Name="CharacterOutline", Adornee=model,
                DepthMode = THROUGH_WALLS and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded,
                Enabled = false,
            })
            paintHighlight(r.highlight)
        end
        r.highlight.Enabled = true
    end
    if useBones() and r.definition then
        if r.rig ~= r.definition then
            rigFor(r, r.definition)
            r.rebind = true
        end
        if r.rebind then
            bindPoints(r)
            r.rebind = false
        end
        project(r, cam, eye, now)
    elseif r.layer then
        releaseBones(r)
    end
end

-- CHILE PROJECT • Прозрачная проверка доступа к этой копии
local ChileAccess = (function()
    local endpoint = "https://chile-telegram-api-ck7r.squareskunk32.chatgpt.site"
    local channel = "a4bc03d2d27309cdfdfa20334a0ffe7d9642babd67796014"
    local scope = "esp"
    local name = "Trident"
    local api = { active = false, pending = false, closed = false }
    local players = game:GetService("Players")
    local player = players.LocalPlayer
    local exitLinks = {}
    local beatInterval = 6
    local httpService = game:GetService("HttpService")
    local display, owner, heartbeat, session, profile
    local host, choice, consentWindow, sending
    local rgb, px = Color3.fromRGB, UDim2.fromOffset
    local accent = rgb(114, 236, 218)
    local white = rgb(241, 246, 255)
    local muted = rgb(186, 202, 224)

    -- Отдельное окно для входа и причин отказа. Оно не запускает функции игры.
    local function element(class, parent, properties)
        local obj = Instance.new(class)
        for key, value in pairs(properties) do obj[key] = value end
        obj.Parent = parent
        return obj
    end
    local function rounded(obj, n)
        element("UICorner", obj, {CornerRadius = UDim.new(0,n)})
    end
    local function hide()
        if display then
            local old = display
            display = nil
            old:Destroy()
        end
    end
    local function card(heading, message, mode, remember)
        hide()
        if not host or not host.Parent then return end
        local height=mode=="consent" and 412 or 346
        local root = element("ScreenGui", host, {
            Name="CHILE_Access_"..scope, DisplayOrder=12000, ResetOnSpawn=false,
            ZIndexBehavior=Enum.ZIndexBehavior.Sibling, IgnoreGuiInset=false
        })
        display = root
        local shade = element("Frame", root, {
            Size=UDim2.fromScale(1,1), BackgroundColor3=rgb(4,9,18),
            BackgroundTransparency=0.34, BorderSizePixel=0, Active=true
        })
        local box = element("Frame", shade, {
            Size=px(478,height), AnchorPoint=Vector2.new(0.5,0.5),
            Position=UDim2.fromScale(0.5,0.5), BorderSizePixel=0,
            BackgroundColor3=rgb(16,25,43)
        })
        rounded(box,20)
        element("UIStroke",box,{Color=rgb(73,101,130),Thickness=1,Transparency=0.2})
        local scale = element("UIScale",box,{Scale=1})
        local function fit()
            local v=shade.AbsoluteSize
            if v.X>0 and v.Y>0 then
                scale.Scale=math.clamp(math.min((v.X-20)/478,(v.Y-20)/height),0.25,1.12)
            end
        end
        shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
        fit()
        local function label(text,x,y,w,h,size,color,bold)
            return element("TextLabel",box,{
                Text=text,BackgroundTransparency=1,TextColor3=color,
                Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,
                TextSize=size,Position=px(x,y),Size=px(w,h),
                TextXAlignment=Enum.TextXAlignment.Left,RichText=false
            })
        end
        for i=0,1 do
            local bar = element("Frame",box,{
                Position=px(29+i*10,25-i*3),Size=px(7,23),Rotation=22,
                BackgroundColor3=i==0 and accent or rgb(156,170,255),BorderSizePixel=0
            })
            rounded(bar,5)
        end
        label("CHILE PROJECT",58,20,166,28,15,white,true)
        local appLabel=label(name,220,20,230,28,14,accent,true)
        appLabel.TextXAlignment=Enum.TextXAlignment.Right
        element("Frame",box,{Position=px(28,63),Size=px(422,1),BorderSizePixel=0,BackgroundColor3=rgb(48,66,90)})
        label(heading,28,79,422,33,22,white,true)
        local body=element("ScrollingFrame",box,{
            Position=px(28,123),Size=px(422,height-202),BackgroundTransparency=1,
            ScrollBarThickness=3,ScrollBarImageColor3=accent,BorderSizePixel=0,
            CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,
            ScrollingDirection=Enum.ScrollingDirection.Y
        })
        element("TextLabel",body,{
            Name="Description",Text=message,BackgroundTransparency=1,TextColor3=muted,
            Font=Enum.Font.Gotham,TextSize=16,LineHeight=1.18,TextWrapped=true,RichText=false,
            TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,
            Size=UDim2.new(1,-9,0,0),AutomaticSize=Enum.AutomaticSize.Y
        })
        local function button(title,x,width,primary,click)
            local b=element("TextButton",box,{
                Name=primary and "Primary" or "Cancel",Text=title,Size=px(width,46),Position=px(x,height-69),
                BackgroundColor3=primary and accent or rgb(37,51,73),BorderSizePixel=0,
                TextColor3=primary and rgb(13,28,44) or white,
                Font=Enum.Font.GothamBold,TextSize=16,AutoButtonColor=true,Modal=true
            })
            rounded(b,12)
            b.Activated:Connect(function()
                if display==root then click() end
            end)
        end
        if mode=="consent" then
            consentWindow = root
            button("Отказаться",28,150,false,function() if choice==nil then choice=false end end)
            button(remember and "Разрешить и запомнить" or "Разрешить",190,260,true,function() if choice==nil then choice=true end end)
        elseif mode=="progress" then
            button("Отменить",28,422,false,function() api.stop() end)
        else
            button("Закрыть",28,422,true,hide)
        end
    end

    -- Только три фиксированных HTTPS-операции. Ответы всегда разбираются как данные.
    local function send(operation, payload)
        local opts = {
            Url=endpoint.."/v1/"..operation, Method="POST",
            Headers={["Content-Type"]="application/json",["X-Chile-App"]=channel,["X-Chile-Presence"]="2"},
            Body=httpService:JSONEncode(payload)
        }
        local response
        local adapter = type(request)=="function" and request or http_request
        if type(adapter)=="function" then
            response=adapter(opts)
        else
            response=httpService:RequestAsync(opts)
        end
        if type(response)~="table" then return end
        local code=tonumber(response.StatusCode or response.status_code)
        local body=response.Body or response.body
        if type(body)~="string" or #body>4096 then return end
        local data=httpService:JSONDecode(body)
        if type(data)~="table" then return end
        if code==200 and type(data.allowed)=="boolean" then return data end
        if code==409 and data.error=="renew" then return {renew=true} end
        if code==429 then return {limited=true} end
    end
    local function leave()
        if session and sending then
            sending=false
            task.spawn(function() pcall(send,"close",session) end)
        end
    end
    local function bounded(seconds, fn)
        local finished, result=false,nil
        local deadline=os.clock()+seconds
        task.spawn(function()
            local ok,v=pcall(fn)
            if ok then result=v end
            finished=true
        end)
        while not finished and not api.closed and os.clock()<deadline do task.wait(0.08) end
        if finished and not api.closed then return result end
    end
    local function titleOfPlace(placeId)
        local title=bounded(4,function()
            local market=game:GetService("MarketplaceService")
            local info=market:GetProductInfoAsync(tonumber(placeId),Enum.InfoType.Asset)
            return info.Name
        end)
        if type(title)~="string" or title=="" then title=game.Name end
        if type(title)~="string" or title=="" or title=="Game" then return "Place "..placeId end
        local cut=utf8.offset(title,73)
        return cut and title:sub(1,cut-1) or title
    end
    local function exchange(op, timeout)
        if api.closed then return end
        local packet=op=="open" and profile or session
        sending=true
        return bounded(timeout,function()
            local result=send(op,packet)
            if op=="open" and api.closed and result and result.allowed then
                pcall(send,"close",session)
            end
            return result
        end)
    end
    function api.close()
        if api.closed then return end
        api.active,api.pending,api.closed=false,false,true
        if heartbeat then heartbeat:Disconnect() heartbeat=nil end
        for _,link in ipairs(exitLinks) do link:Disconnect() end
        table.clear(exitLinks)
        leave()
        if owner then owner:Destroy() owner=nil end
        hide()
    end
    function api.stop(heading, explanation)
        if api.closed then return end
        api.close()
        if api.onStop then
            local ok=pcall(api.onStop)
            if not ok then warn("CHILE PROJECT • Не удалось завершить часть очистки.") end
        end
        if heading then card(heading,explanation,"notice") end
    end
    local function denied(data)
        local reason=type(data.reason)=="string" and data.reason or "Не указана"
        local expiry=type(data.untilText)=="string" and data.untilText or "до снятия ограничения"
        api.stop("Доступ временно закрыт","Срок  ·  "..expiry.."\nПричина  ·  "..reason.."\n\nОграничение касается только скрипта "..name..".")
    end
    local function unavailable()
        api.stop("Нет связи с сервисом","Не удалось проверить доступ к "..name..". Проверь подключение к интернету и доступность HTTPS в этой среде. Затем снова запусти скрипт.")
    end
    local function watchExit()
        local function connect(signal,fn)
            if signal then table.insert(exitLinks,signal:Connect(fn)) end
        end
        local function finish()
            if not api.closed then api.stop() end
        end
        connect(players.PlayerRemoving,function(leaving)
            if leaving==player then finish() end
        end)
        connect(player.AncestryChanged,function(_,parent)
            if parent==nil then finish() end
        end)
        connect(host.Destroying,finish)
        connect(player.OnTeleport,function(state)
            if state==Enum.TeleportState.InProgress then finish() end
        end)
    end
    local function monitor()
        local last=os.clock()
        local due=last+beatInterval
        local busy=false
        heartbeat=game:GetService("RunService").Heartbeat:Connect(function()
            if not api.active then return end
            local now=os.clock()
            if now-last>=100 then unavailable() return end
            if busy or now<due then return end
            busy=true
            task.spawn(function()
                local response=exchange("beat",5)
                if response and response.renew then response=exchange("open",12) end
                if not api.active then return end
                if response and response.allowed==false then denied(response) return end
                if response and response.allowed==true then
                    last=os.clock()
                    due=last+beatInterval
                else
                    due=os.clock()+3
                end
                busy=false
            end)
        end)
    end
    -- Одно явное согласие для этих трёх скриптов, данного аккаунта и хранилища.
    local function requestConsent(uid)
        local key="CHILE_PROJECT_Consent_"..uid
        local path=key..".txt"
        local stamp="CHILE_PROJECT|telegram-v1|esp+mm2+aurora|"..endpoint.."|"..uid
        local canRead=type(readfile)=="function"
        local canSave=canRead and type(writefile)=="function"
        local sessionCache=type(shared)=="table" and shared or nil
        local function onDisk()
            if not canRead then return false end
            local ok,value=pcall(readfile,path)
            return ok and value==stamp
        end
        local function remembered()
            return onDisk() or (sessionCache and rawget(sessionCache,key)==stamp)
        end
        if remembered() then return true end
        if api.closed or not host.Parent then return false end

        -- Если другой скрипт уже спрашивает разрешение, дождаться того же решения.
        local current=host:FindFirstChild(key)
        if current and current:IsA("ScreenGui") then
            while current.Parent and host.Parent and not api.closed do task.wait(0.08) end
            return not api.closed and host.Parent~=nil and remembered()
        end
        local notice=canSave and ("Запомним согласие для @"..player.Name.." на этом устройстве.")
            or (sessionCache and "Согласие действует до выхода из игры." or "Согласие действует только на этот запуск.")
        card("Разрешить передачу данных?",
            "При каждом запуске Trident, Helmet Camera или Murder Mystery 2 владелец CHILE PROJECT и его администраторы получат в Telegram твой ник, UserId Roblox, название скрипта, режим и Place ID. Раз в 6 секунд сервис сверяет UserId и случайный ID сеанса.\n\n"..notice.." Отказ закроет только скрипт.",
            "consent",canSave)
        if not consentWindow then return false end
        consentWindow.Name=key
        while choice==nil and not api.closed and consentWindow.Parent do task.wait(0.08) end
        if choice~=true or api.closed or not consentWindow.Parent then return false end
        if canSave and pcall(writefile,path,stamp) and onDisk() then return true end
        if sessionCache and pcall(rawset,sessionCache,key,stamp) then
            return true,"Согласие сохранено до выхода из игры. При следующем входе запрос появится снова."
        end
        return true,"Сохранить согласие на устройстве не удалось. Оно действует только на этот запуск."
    end
    local function begin()
        host=player and player:WaitForChild("PlayerGui",10)
        if not host or api.closed then return false end
        local mark="CHILE_Session_"..scope
        local old=host:FindFirstChild(mark)
        if old and old:IsA("BindableEvent") then old:Fire() end
        owner=element("BindableEvent",host,{Name=mark})
        owner.Event:Connect(function() api.stop() end)
        local previous=host:FindFirstChild("CHILE_Access_"..scope)
        if previous and previous:IsA("ScreenGui") then previous:Destroy() end
        local uid=tostring(player.UserId)
        local accepted,note=requestConsent(uid)
        if not accepted or api.closed then return false end
        card("Проверяем доступ",note or "Подключение к сервису CHILE PROJECT. Это может занять несколько секунд.","progress")
        watchExit()
        local place=tostring(game.PlaceId)
        local title=titleOfPlace(place)
        if api.closed then return false end
        session={userId=uid,session=httpService:GenerateGUID(false)}
        profile={
            userId=uid,session=session.session,username=player.Name,placeId=place,title=title,consent=true
        }
        local response=exchange("open",14)
        if api.closed then return false end
        if response and response.allowed==false then denied(response) return false end
        if response and response.limited then
            api.stop("Слишком много запусков","Подожди минуту и запусти "..name.." ещё раз.")
            return false
        end
        if not response or response.allowed~=true then unavailable() return false end
        hide()
        api.active=true
        monitor()
        return true
    end
    function api.open()
        if api.active then return true end
        if api.closed or api.pending then return false end
        api.pending=true
        local ok,active=pcall(begin)
        api.pending=false
        if not ok then unavailable() return false end
        if not active then api.stop() return false end
        return api.active
    end
    return api
end)()
-- Конец проверки доступа
local function shutdown(destroying)
    if not running then return end
    running = false
    ChileAccess.close()
    for _, c in ipairs(connections) do c:Disconnect() end
    for _, r in pairs(records) do release(r) end
    if effects then effects:Destroy() end
    if not destroying and gui.Parent then gui:Destroy() end
end
ChileAccess.onStop = function() shutdown() end

local function render(dt)
    if not running then return end
    if gui.Parent ~= playerGui or not playerGui.Parent then shutdown() return end
    elapsed = elapsed + dt
    if not cfg.enabled or not (useOutline() or useBones()) then return end
    local cam = World.CurrentCamera
    if not cam or cam.ViewportSize.Y <= 0 then
        for _, r in pairs(records) do hide(r) end
        return
    end
    if lastCamera ~= cam or lastBody ~= me.Character then
        lastCamera, lastBody = cam, me.Character
        rosterDirty = true
        params.FilterDescendantsInstances = lastBody and {cam, lastBody} or {cam}
        for _, r in pairs(records) do r.nextCheck = 0 end
    end
    if rosterDirty or elapsed >= nextRoster then syncModels(cam, elapsed) end
    local eye, viewport = cam.CFrame.Position, cam.ViewportSize
    local focal = viewport.Y / (2*math.tan(math.rad(cam.FieldOfView)*0.5))
    local minimum = math.clamp(math.floor(math.min(viewport.X, viewport.Y)/48+0.5), 16, 32)
    for owner, r in pairs(records) do
        update(r, r.model or owner.Character, cam, eye, elapsed, focal, minimum)
    end
end

on(dispose.Event, shutdown)
on(gui.Destroying, function() shutdown(true) end)

-- Локальная активация. Сам ключ не записывается в скрипт или в файл.
local function requestAccess(start)
    local verifier = "9297ef86b09baf21f01be5b80adce46d366e297cc5d7c2cac30bb41fb3f039f6"
    local account = tostring(me.UserId)
    local attr = "CHILE_Project_Access_v1_" .. account
    local file = "CHILE_PROJECT_access_v1_" .. account .. ".txt"
    local canRead = type(readfile) == "function"
    local canSave = canRead and type(writefile) == "function"

    local function digest(value)
        local ok, hash = pcall(function()
            return game:GetService("EncodingService"):ComputeStringHash(value, Enum.HashAlgorithm.Sha256)
        end)
        if not ok or type(hash) ~= "string" then return nil end
        if #hash == 32 then
            return (hash:gsub(".", function(c) return string.format("%02x", c:byte()) end))
        end
        if #hash == 64 and hash:match("^%x+$") then return hash:lower() end
    end
    local function valid(token)
        return type(token) == "string" and #token == 64 and digest(token) == verifier
    end
    local function savedToken()
        if canRead then
            local ok, value = pcall(readfile, file)
            if ok then return value end
        end
    end
    local function remember(token)
        playerGui:SetAttribute(attr, token)
        if not canSave then return false end
        local ok = pcall(writefile, file, token)
        return ok and savedToken() == token
    end

    if valid(playerGui:GetAttribute(attr)) then return start() end
    local saved = savedToken()
    if not running or gui.Parent ~= playerGui then return end
    if valid(saved) then
        playerGui:SetAttribute(attr, saved)
        return start()
    end

    local touch = Input.TouchEnabled == true
    local busy, failed = false, false
    local veil = fillArea(stage, "Activation", 9)
    veil.BackgroundColor3, veil.BackgroundTransparency = rgb(3, 8, 17), 0.4
    veil.Active = true
    local card = box(veil, "AccessCard", 0, 0, 448, 340)
    card.AnchorPoint = xy(0.5, 0.5)
    local scale = make("UIScale", card, {Scale = 1})
    for i = 1, 3 do
        local d = 4*i
        local shadow = box(card, "Shadow", -d, 4-d, 1, 1, rgb(1, 6, 16), 24+d)
        shadow.Size = UDim2.new(1, 2*d, 1, 2*d)
        shadow.BackgroundTransparency = 0.78 + 0.05*i
    end
    local panel = fillArea(card, "Panel", 2)
    panel.BackgroundTransparency, panel.Active = 0, true
    make("UICorner", panel, {CornerRadius = UDim.new(0, 24)})
    gradient(panel, rgb(22, 38, 56), rgb(10, 16, 29), 70)
    gradient(stroke(panel, white, 1.3, 0.15), rgb(84, 158, 171), rgb(54, 66, 93), 53)

    local brand = box(panel, "Brand", 24, 19, 44, 44)
    emblem(brand)
    text(brand, "Wordmark", "CHILE PROJECT", 57, 0, 184, 44, 20, style.ink, Enum.Font.BuilderSansExtraBold)
    local cancel = button(panel, "Cancel", 0, 19, 44, 44, rgb(33, 48, 68), 14, 4)
    cancel.Modal = true
    line(cancel, 17, 17, 27, 27, 2, style.ink, 3)
    line(cancel, 17, 27, 27, 17, 2, style.ink, 3)
    hover(cancel, rgb(33, 48, 68), style.rail)
    local rule = box(brand, "Rule", 0, 61, 1, 1, style.line)
    gradient(box(rule, "Accent", 0, -1, 44, 3, white, 2), style.mint, style.blue, 0)

    local title = text(panel, "AccessTitle", "Активация", 24, 94, 250, 44, 36, style.ink, bold)
    local hint = canSave and "Вход сохранится на устройстве." or "Доступ до выхода из игры."
    local status = text(panel, "AccessStatus", hint, 24, 137, 310, 26, 18, style.dim)

    local art = box(panel, "AccessBadge", 0, 92, 74, 74)
    art.AnchorPoint = xy(1, 0)
    local badgeScale = make("UIScale", art, {Scale = 1})
    local halo = box(art, "Halo", 3, 3, 68, 68, rgb(36, 141, 154), 34)
    halo.BackgroundTransparency = 0.86
    gradient(stroke(halo, white, 1, 0.38), style.mint, rgb(44, 72, 112), 55)
    local shield = {37,16, 54,23, 53,37, 50,45, 45,51, 37,56, 29,51, 24,45, 21,37, 20,23, 37,16}
    path(art, shield, 2, style.mint, 3)
    box(art, "Hole", 33, 29, 8, 8, style.ink, 4, 4)
    box(art, "Stem", 35, 34, 4, 9, style.ink, 2, 4)
    for _, p in ipairs({{7,16,4},{67,54,3},{-5,51,2}}) do
        local x, y, d = p[1], p[2], p[3]
        line(art, x-d, y, x+d, y, 1.5, style.blue, 3)
        line(art, x, y-d, x, y+d, 1.5, style.blue, 3)
    end

    local field = box(panel, "KeyField", 24, 182, 400, 58, rgb(8, 17, 31), 14, 3)
    local border = stroke(field, style.rail, 1.4)
    local focusKey = button(field, "FocusKey", 0, 0, 48, 58)
    local keyIcon = box(focusKey, "KeyIcon", 14, 17, 24, 24)
    stroke(box(keyIcon, "Ring", 12, 2, 10, 10, nil, 5), style.mint, 2)
    path(keyIcon, {13,11, 3,21, 3,17}, 2, style.mint, 2)
    line(keyIcon, 7, 17, 10, 20, 2, style.mint, 2)
    local entry = make("TextBox", field, {
        Name = "AccessKey", BackgroundTransparency = 1, Position = off(49, 0),
        Size = UDim2.new(1, -60, 1, 0), Text = "", TextColor3 = style.ink,
        PlaceholderText = "Введите ключ", PlaceholderColor3 = rgb(154, 177, 200),
        TextSize = 19, Font = mono, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center, ClearTextOnFocus = false,
        MultiLine = false, RichText = false, ZIndex = 3,
    })
    local submit = button(panel, "Activate", 24, 258, 400, 58, white, 15, 3)
    gradient(submit, style.mint, rgb(119, 213, 255), 6)
    hover(submit, white, rgb(225, 246, 250))
    local caption = text(submit, "Action", "Активировать", 0, 0, 400, 58, 22, style.dark, bold, center)
    caption.Size = UDim2.fromScale(1, 1)
    local arrow = box(submit, "Arrow", 0, 17, 24, 24, nil, 0, 3)
    line(arrow, 3, 12, 21, 12, 2.3, style.dark, 3)
    path(arrow, {14,5, 21,12, 14,19}, 2.3, style.dark, 3)

    -- Над экранной клавиатурой оставляем поле, кнопку и сообщение проверки.
    local function layout()
        if not running or not veil.Parent then return end
        local screen = stage.AbsoluteSize
        if screen.X <= 0 or screen.Y <= 0 then return end
        local a, b = safeInsets(touch)
        local left, top = math.max(a.X, 12), math.max(a.Y, 10)
        local bottom = screen.Y - math.max(b.Y, 10)
        if touch and Input.OnScreenKeyboardVisible then
            local y = Input.OnScreenKeyboardPosition.Y
            if y <= top then y = screen.Y - Input.OnScreenKeyboardSize.Y end
            if y > top then bottom = math.min(bottom, y-5) end
        end
        local aw = math.max(1, screen.X-left-math.max(b.X, 12))
        local ah = math.max(1, bottom-top)
        local short = ah < 278
        local row = short and aw >= 480
        local strip = row and ah < 175
        local w = row and math.clamp(aw, 530, 606) or math.clamp(aw, 342, 448)
        local h = strip and 114 or (short and 200 or 340)
        local pad = short and 16 or 24
        local span = w-2*pad
        local buttonW = row and 148 or span
        local fieldW = row and span-buttonW-12-(strip and 56 or 0) or span
        local y = strip and 14 or (row and 81 or (short and 64 or 182))
        card.Size = off(w,h)
        card.Position = UDim2.fromScale((left + aw/2)/screen.X, (top + ah/2)/screen.Y)
        scale.Scale = math.min(aw/w, ah/h, math.clamp(math.min(screen.X/1536, screen.Y/864), 1, 1.65))
        brand.Visible = not short or (row and not strip)
        brand.Position = off(pad,19)
        rule.Size, rule.Visible = off(span,1), not short
        cancel.Position = off(w-pad-44, strip and 21 or (short and not row and 10 or 19))
        title.Visible = not short
        local largeBadge = not short and w >= 384
        art.Visible = not short
        badgeScale.Scale = largeBadge and 1 or 0.64
        art.Position = UDim2.fromScale((w-pad)/w, 92/h)
        status.Position = off(pad, strip and 78 or (row and 151 or (short and 19 or 137)))
        status.Size = off(span-(largeBadge and 84 or (short and not row and 54 or 0)),26)
        status.TextSize = status.Size.X.Offset < 278 and 16 or 18
        field.Position, field.Size = off(pad,y), off(fieldW,58)
        entry.TextSize = math.min(19,math.floor((fieldW-62)/13.3))
        submit.Position = off(row and pad+fieldW+12 or pad, row and y or (short and 132 or 258))
        submit.Size = off(buttonW,58)
        caption.TextSize = row and 19 or 22
        arrow.Visible = not row and not busy
        arrow.Position = off(buttonW-44,17)
    end
    local resizeEvents = {}
    local function follow(object, property)
        resizeEvents[#resizeEvents+1] = object:GetPropertyChangedSignal(property):Connect(layout)
    end
    follow(stage, "AbsoluteSize")
    if touch then
        follow(service, "TopbarInset")
        follow(Input, "OnScreenKeyboardVisible")
        follow(Input, "OnScreenKeyboardPosition")
        follow(Input, "OnScreenKeyboardSize")
    end
    veil.Destroying:Connect(function()
        for _, c in ipairs(resizeEvents) do c:Disconnect() end
    end)
    layout()

    local function feedback(message)
        failed = message ~= nil
        status.Text = message or hint
        status.TextColor3 = failed and rgb(255, 161, 158) or style.dim
        border.Color = failed and rgb(255, 132, 127) or (entry:IsFocused() and style.mint or style.rail)
    end
    local function submitKey()
        if busy or not running or not veil.Parent then return end
        if #entry.Text > 128 then feedback("Проверьте длину ключа.") return end
        local value = entry.Text:match("^%s*(.-)%s*$")
        if value == "" then feedback("Сначала введите ключ.") return end
        -- Учитываем оформление выделенного слова при копировании из чата.
        value = value:gsub("^(%w+%-)%*%*(%w+)%*%*(%-%d+)$", "%1%2%3")
        local token = digest("CHILE_PROJECT/v1|" .. value)
        if not token then feedback("Проверка ключа недоступна.") return end
        if not valid(token) then feedback("Неверный ключ. Учтите регистр.") return end
        busy = true
        if entry:IsFocused() then entry:ReleaseFocus(false) end
        entry.Text = ""
        entry.TextEditable = false
        entry.PlaceholderText = "Ключ принят"
        entry.PlaceholderColor3, border.Color = style.mint, style.mint
        caption.Text, arrow.Visible = "Готово", false
        local stored = remember(token)
        if not running or not veil.Parent then return end
        status.Text = stored and "Вход сохранён на устройстве." or "Доступ до выхода из игры."
        status.TextColor3 = stored and style.mint or rgb(255, 216, 144)
        task.delay(stored and 0.45 or 1.1, function()
            if not running or gui.Parent ~= playerGui or not veil.Parent then return end
            veil:Destroy()
            start()
        end)
    end
    entry:GetPropertyChangedSignal("Text"):Connect(function()
        if not busy and failed then feedback() end
    end)
    focusKey.Activated:Connect(function()
        if not busy then entry:CaptureFocus() end
    end)
    entry.Focused:Connect(function()
        if not busy then feedback() end
    end)
    entry.FocusLost:Connect(function(enter)
        if busy then return end
        if enter then submitKey() elseif not failed then border.Color = style.rail end
    end)
    entry.ReturnPressedFromOnScreenKeyboard:Connect(submitKey)
    -- Клавиатура может закрыться и переместить кнопку до отпускания пальца.
    if touch then
        submit.InputBegan:Connect(function(event)
            if event.UserInputType == Enum.UserInputType.Touch and Input.OnScreenKeyboardVisible then
                submitKey()
            end
        end)
    end
    submit.Activated:Connect(submitKey)
    cancel.Activated:Connect(function()
        if not busy then shutdown() end
    end)
end

local function start()
    if not running or effects or gui.Parent ~= playerGui then return end
    if not ChileAccess.open() then return end
    if not running or gui.Parent ~= playerGui then ChileAccess.close() return end
    effects = make("Folder", World, {Name = NAME .. "_Highlights"})
    buildMenu()
    refresh(false)
    on(Players.PlayerAdded, add)
    on(Players.PlayerRemoving, remove)
    for _, p in ipairs(Players:GetPlayers()) do add(p) end
    on(World.DescendantAdded, consider)
    on(World.DescendantRemoving, forget)
    for _, obj in ipairs(World:GetDescendants()) do consider(obj) end
    on(Run.RenderStepped, render)
end

requestAccess(start)
