-- CHILE PROJECT • Уведомление на время обновления
-- Самостоятельный LocalScript. После закрытия окна ничего не запускается.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local guiName = "CHILE_PROJECT_UpdateNotice"
if playerGui:FindFirstChild(guiName) then return end

local rgb, px, pos = Color3.fromRGB, UDim2.fromOffset, UDim2.new
local center = Vector2.new(0.5, 0.5)
local mint, violet = rgb(94, 246, 225), rgb(183, 147, 255)
local white, navy = rgb(244, 248, 255), rgb(13, 20, 35)

local function make(class, parent, props, radius)
    local item = Instance.new(class)
    if item:IsA("GuiObject") then item.BorderSizePixel = 0 end
    for name, value in pairs(props) do item[name] = value end
    if radius then
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, radius)
        corner.Parent = item
    end
    item.Parent = parent
    return item
end

local function gradient(parent, a, b, angle)
    make("UIGradient", parent, {Color = ColorSequence.new(a, b), Rotation = angle})
end

local function rim(parent, color, width, transparency)
    return make("UIStroke", parent, {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = color,
        Thickness = width, Transparency = transparency,
    })
end

local function shape(parent, x, y, w, h, color, radius, transparency, rotation)
    return make("Frame", parent, {
        AnchorPoint = center, Position = pos(0.5, x, 0.5, y), Size = px(w, h),
        BackgroundColor3 = color, BackgroundTransparency = transparency or 0,
        Rotation = rotation or 0,
    }, radius)
end

local function caption(parent, value, font, maxSize, color)
    local line = make("TextLabel", parent, {
        BackgroundTransparency = 1, Text = value, Font = font, TextColor3 = color,
        TextSize = maxSize, TextScaled = true, TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
    })
    make("UITextSizeConstraint", line, {MinTextSize = 14, MaxTextSize = maxSize})
    return line
end

local gui = make("ScreenGui", nil, {
    Name = guiName, ResetOnSpawn = false, IgnoreGuiInset = true,
    AutoLocalize = false, DisplayOrder = 1000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local shade = make("Frame", gui, {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(4, 8, 18),
    BackgroundTransparency = 1,
})
local card = make("CanvasGroup", shade, {
    Name = "Notice", BackgroundTransparency = 1, AnchorPoint = center,
    Position = pos(0.5, 0, 0.5, 12), GroupTransparency = 1,
}, 24)
local scale = make("UIScale", card, {Scale = 1})
local background = make("Frame", card, {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(255, 255, 255),
}, 24)
gradient(background, rgb(25, 39, 61), navy, 82)
gradient(rim(card, white, 1.5, 0.22), mint, violet, 25)

-- Эмблема и часы собраны из обычных элементов интерфейса.
local art = make("Frame", card, {
    AnchorPoint = center, Position = pos(0.5, 0, 0, 79),
    Size = px(120, 120), BackgroundTransparency = 1,
})
for i = 1, 3 do
    local d = 78 + i * 14
    local ring = shape(art, 0, 0, d, d, mint, d / 2, 0.973)
    gradient(rim(ring, white, 1, 0.60 + i * 0.11), mint, violet, 15)
end
for _, star in ipairs({
    {-116, 11, 3}, {-84, -25, 4}, {-73, 29, 2}, {-46, -34, 4},
    {50, 27, 4}, {75, -30, 2}, {97, 14, 3}, {116, -12, 2},
}) do
    local x, y, d = star[1], star[2], star[3]
    shape(art, x, y, d, d, x < 0 and mint or violet, d, 0.24)
end
for _, star in ipairs({{-94, 0, mint}, {79, -3, violet}}) do
    shape(art, star[1], star[2], 2, 14, star[3], 2, 0.12)
    shape(art, star[1], star[2], 11, 2, star[3], 2, 0.12)
end

local emblem = shape(art, 0, 0, 76, 76, rgb(255, 255, 255), 38)
gradient(emblem, rgb(26, 68, 78), rgb(45, 40, 82), 22)
gradient(rim(emblem, white, 1.5, 0.12), mint, violet, 22)
shape(emblem, -9, 4, 11, 39, mint, 5, 0, 23)
shape(emblem, 9, -4, 11, 39, violet, 5, 0, 23)
local clock = shape(art, 28, 28, 28, 28, rgb(217, 246, 255), 14)
rim(clock, navy, 3, 0)
shape(clock, 0, -3, 2.5, 8, navy, 2)
shape(clock, 2.5, 1.5, 8, 2.5, navy, 2, 0, 31)

local title = caption(card, "Скрипт временно не работает.", Enum.Font.SourceSansBold, 31, white)
local subtitle = caption(card, "Ожидайте обновления!", Enum.Font.SourceSansSemibold, 22, white)
gradient(subtitle, rgb(126, 244, 226), rgb(202, 177, 255), 0)

local close = make("TextButton", card, {
    Name = "Close", Text = "", Modal = true, AutoButtonColor = true,
    Position = pos(1, -50, 0, 10), Size = px(40, 40),
    BackgroundColor3 = rgb(60, 76, 105), BackgroundTransparency = 0.68,
}, 20)
for _, angle in ipairs({45, -45}) do
    shape(close, 0, 0, 16, 2, rgb(205, 219, 241), 1, 0, angle)
end
close.Activated:Connect(function()
    gui:Destroy()
end)

local function fit()
    local viewport = shade.AbsoluteSize
    if viewport.X < 1 or viewport.Y < 1 then return end
    local width = math.clamp(viewport.X - 32, 280, 496)
    local narrow = width < 442
    local height = narrow and 282 or 252
    card.Size = px(width, height)
    scale.Scale = math.clamp(math.min((viewport.X - 16) / width, (viewport.Y - 20) / height), 0.1, 1)
    title.Text = narrow and "Скрипт временно\nне работает." or "Скрипт временно не работает."
    title.Position = px(16, 143)
    title.Size = pos(1, -32, 0, narrow and 68 or 40)
    subtitle.Position = px(16, narrow and 215 or 185)
    subtitle.Size = pos(1, -32, 0, 30)
end

shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
gui.Parent = playerGui
fit()
local intro = TweenInfo.new(0.23, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
TweenService:Create(shade, intro, {BackgroundTransparency = 0.42}):Play()
TweenService:Create(card, intro, {Position = UDim2.fromScale(0.5, 0.5), GroupTransparency = 0}):Play()
