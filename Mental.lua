local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Robojini/Tuturial_UI_Library/main/UI_Template_1"))()

-- Создать окно UI
local Window = Library.CreateLib("Mental", "RJTheme3")

-- Секция
local Tab = Window:NewTab("Esp")

local Section = Tab:NewSection("boxes")
Section:NewButton("Click to Enabled", "ButtonInfo", function()
    -- working 31.08.25
local ESP = {
    Enabled = false,
    Boxes = true,
    BoxShift = CFrame.new(0, -0.5, 0),
    BoxSize = Vector3.new(4, 5, 1),
    Color = Color3.fromRGB(255, 170, 0),
    Thickness = 2,
    AttachShift = 1,
    
    Objects = setmetatable({}, {__mode="kv"}),
    Overrides = {}
}

local cam = workspace.CurrentCamera
local plrs = game:GetService("Players")
local plr = plrs.LocalPlayer
local mouse = plr:GetMouse()

local V3new = Vector3.new
local WorldToViewportPoint = cam.WorldToViewportPoint

local function Draw(obj, props)
    local new = Drawing.new(obj)
    
    props = props or {}
    for i, v in pairs(props) do
        new[i] = v
    end
    return new
end

function ESP:GetColor(obj)
    local ov = self.Overrides.GetColor
    if ov then
        return ov(obj)
    end
    local p = self:GetPlrFromChar(obj)
    return p and self.Color
end

function ESP:GetPlrFromChar(char)
    local ov = self.Overrides.GetPlrFromChar
    if ov then
        return ov(char)
    end
    
    return plrs:GetPlayerFromCharacter(char)
end

function ESP:Toggle(bool)
    self.Enabled = bool
    if not bool then
        for i, v in pairs(self.Objects) do
            if v.Type == "Box" then
                if v.Temporary then
                    v:Remove()
                else
                    for i, v in pairs(v.Components) do
                        v.Visible = false
                    end
                end
            end
        end
    end
end

function ESP:GetBox(obj)
    return self.Objects[obj]
end

function ESP:AddObjectListener(parent, options)
    if not parent then
        return
    end

    local function NewListener(c)
        if type(options.Type) == "string" and c:IsA(options.Type) or options.Type == nil then
            if type(options.Name) == "string" and c.Name == options.Name or options.Name == nil then
                if not options.Validator or options.Validator(c) then
                    if c.Parent and workspace:IsAncestorOf(c) then
                        local box = ESP:Add(c, {
                            PrimaryPart = type(options.PrimaryPart) == "string" and c:WaitForChild(options.PrimaryPart) or type(options.PrimaryPart) == "function" and options.PrimaryPart(c),
                            Color = type(options.Color) == "function" and options.Color(c) or options.Color,
                            ColorDynamic = options.ColorDynamic,
                            IsEnabled = options.IsEnabled,
                            RenderInNil = options.RenderInNil
                        })
                        if options.OnAdded then
                            coroutine.wrap(options.OnAdded)(box)
                        end
                    else
                    end
                end
            end
        end
    end
    
    if options.Recursive then
        parent.DescendantAdded:Connect(NewListener)
        for i, v in pairs(parent:GetDescendants()) do
            NewListener(v)
        end
    else
        parent.ChildAdded:Connect(NewListener)
        for i, v in pairs(parent:GetChildren()) do
            NewListener(v)
        end
    end
end

local boxBase = {}
boxBase.__index = boxBase

function boxBase:Remove()
    ESP.Objects[self.Object] = nil
    for i, v in pairs(self.Components) do
        if v then
            v.Visible = false
            v:Remove()
            self.Components[i] = nil
        end
    end
end

function boxBase:Update()
    if not self.PrimaryPart then
        return self:Remove()
    end

    local allow = true

    if ESP.Overrides.UpdateAllow and not ESP.Overrides.UpdateAllow(self) then
        allow = false
    end
    if self.IsEnabled and (type(self.IsEnabled) == "string" and not ESP[self.IsEnabled] or type(self.IsEnabled) == "function" and not self:IsEnabled()) then
        allow = false
    end
    if not workspace:IsAncestorOf(self.PrimaryPart) and not self.RenderInNil then
        allow = false
    end

    if not allow then
        for i, v in pairs(self.Components) do
            if v then
                v.Visible = false
            end
        end
        return
    end

    local size = self.Size
    local cf = self.PrimaryPart.CFrame

    local locs = {
        TopLeft = WorldToViewportPoint(cam, (cf * ESP.BoxShift * CFrame.new(size.X / 2, size.Y / 2, 0)).Position),
        TopRight = WorldToViewportPoint(cam, (cf * ESP.BoxShift * CFrame.new(-size.X / 2, size.Y / 2, 0)).Position),
        BottomLeft = WorldToViewportPoint(cam, (cf * ESP.BoxShift * CFrame.new(size.X / 2, -size.Y / 2, 0)).Position),
        BottomRight = WorldToViewportPoint(cam, (cf * ESP.BoxShift * CFrame.new(-size.X / 2, -size.Y / 2, 0)).Position)
    }

    if self.Components.Quad then
        if locs.TopRight.Z > 0 and locs.TopLeft.Z > 0 and locs.BottomLeft.Z > 0 and locs.BottomRight.Z > 0 then
            self.Components.Quad.Visible = true
            self.Components.Quad.PointA = Vector2.new(locs.TopRight.X, locs.TopRight.Y)
            self.Components.Quad.PointB = Vector2.new(locs.TopLeft.X, locs.TopLeft.Y)
            self.Components.Quad.PointC = Vector2.new(locs.BottomLeft.X, locs.BottomLeft.Y)
            self.Components.Quad.PointD = Vector2.new(locs.BottomRight.X, locs.BottomRight.Y)
            self.Components.Quad.Color = self.Color or ESP.Color
        else
            self.Components.Quad.Visible = false
        end
        self.Components.Quad.Color = self.Color or ESP.Color
    end
end

function ESP:Add(obj, options)
    if not obj.Parent and not options.RenderInNil then
        return
    end

    local box = setmetatable({
        Type = "Box",
        Color = options.Color,
        Size = options.Size or self.BoxSize,
        Object = obj,
        Player = options.Player or plrs:GetPlayerFromCharacter(obj),
        PrimaryPart = options.PrimaryPart or obj.ClassName == "Model" and (obj.PrimaryPart or obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart")) or obj:IsA("BasePart") and obj,
        Components = {},
        IsEnabled = options.IsEnabled,
        Temporary = options.Temporary,
        ColorDynamic = options.ColorDynamic,
        RenderInNil = options.RenderInNil
    }, boxBase)

    if not box.PrimaryPart then
        return
    end

    if self:GetBox(obj) then
        self:GetBox(obj):Remove()
    end

    box.Components["Quad"] = Draw("Quad", {
        Thickness = self.Thickness,
        Color = box.Color,
        Transparency = 1,
        Filled = false,
        Visible = self.Enabled and self.Boxes
    })

    self.Objects[obj] = box

    obj.AncestryChanged:Connect(function(_, parent)
        if parent == nil and ESP.AutoRemove ~= false then
            box:Remove()
        end
    end)
    obj:GetPropertyChangedSignal("Parent"):Connect(function()
        if obj.Parent == nil and ESP.AutoRemove ~= false then
            box:Remove()
        end
    end)

    local hum = obj:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.Died:Connect(function()
            if ESP.AutoRemove ~= false then
                box:Remove()
            end
        end)
    end

    return box
end

local function CharAdded(char)
    local p = plrs:GetPlayerFromCharacter(char)
    if not char:FindFirstChild("HumanoidRootPart") then
        local ev
        ev = char.ChildAdded:Connect(function(c)
            if c.Name == "HumanoidRootPart" then
                ev:Disconnect()
                ESP:Add(char, {
                    Player = p,
                    PrimaryPart = c
                })
            end
        end)
    else
        ESP:Add(char, {
            Player = p,
            PrimaryPart = char.HumanoidRootPart
        })
    end
end

local function PlayerAdded(p)
    p.CharacterAdded:Connect(CharAdded)
    if p.Character then
        coroutine.wrap(CharAdded)(p.Character)
    end
end
plrs.PlayerAdded:Connect(PlayerAdded)
for i, v in pairs(plrs:GetPlayers()) do
    if v ~= plr then
        PlayerAdded(v)
    end
end

game:GetService("RunService").RenderStepped:Connect(function()
    cam = workspace.CurrentCamera
    for i, v in pairs(ESP.Objects) do
        if v.Update then
            local s, e = pcall(v.Update, v)
            if not s then
            end
        end
    end
end)

ESP:Toggle(true)
ESP.Boxes = true

local charBodies

for _, folder in pairs(workspace:GetChildren()) do
    if folder:IsA("Folder") then
        local humanoidFound = false
        for _, model in pairs(folder:GetChildren()) do
            if model:FindFirstChildOfClass("Humanoid") then
                humanoidFound = true
                break
            end
        end
        if humanoidFound then
            charBodies = folder
            break
        end
    end
end

ESP:AddObjectListener(charBodies, {
    Type = "Model",
    Color = Color3.fromRGB(255, 0, 4),
    PrimaryPart = function(obj)
        return obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildOfClass("BasePart")
    end, 
    Validator = function(obj)
        task.wait(1)
        return true 
    end, 
    IsEnabled = "player"
}); ESP.player = true
end)


local Tab = Window:NewTab("player improvement")
-- Подсекция
local Section = Tab:NewSection("SpeedHack")
-- Слайдер
Section:NewSlider("Slider", "SliderInfo", 500, 0, function(s) -- 500 (Макс. значение) | 0 (Мин. значение)
    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = s
end)
local Section = Tab:NewSection("JumpHack")
Section:NewSlider("Slider", "SliderInfo", 1000, 0, function(s) -- 500 (Макс. значение) | 0 (Мин. значение)
    game.Players.LocalPlayer.Character.Humanoid.JumpPower = s
end)


local Section = Tab:NewSection("FlyHack")

Section:NewButton("Click ", "ButtonInfo", function()
    local Plr = game.Players.LocalPlayer
local Camera = game.Workspace.CurrentCamera
local Speed = 50

if not Plr.Character then
	Plr.CharacterAdded:Wait()
end

local HRP: BasePart = Plr.Character:WaitForChild("HumanoidRootPart")
local FlyForce = Instance.new("BodyVelocity")
FlyForce.Parent = HRP

local GetMoveVector = require(Plr:WaitForChild("PlayerScripts").PlayerModule:WaitForChild("ControlModule"))

game["Run Service"].RenderStepped:Connect(function()
	FlyForce.Velocity = Vector3.new()
	local MoveDir: Vector3 = GetMoveVector:GetMoveVector()
	if MoveDir.X > 0 then
		FlyForce.Velocity = FlyForce.Velocity + Camera.CFrame.RightVector * MoveDir.X * Speed
	end
	if MoveDir.X < 0 then
		FlyForce.Velocity = FlyForce.Velocity + Camera.CFrame.RightVector * MoveDir.X * Speed
	end
	if MoveDir.Z > 0 then
		FlyForce.Velocity = FlyForce.Velocity - Camera.CFrame.LookVector * MoveDir.Z * Speed
	end
	if MoveDir.Z < 0 then
		FlyForce.Velocity = FlyForce.Velocity - Camera.CFrame.LookVector * MoveDir.Z * Speed
	end
end) 
end)

   local Section = Tab:NewSection("AutoCliker")
   Section:NewButton("ButtonText", "ButtonInfo", function()
    --[[
 @Author: Spynaz 
 @Description: Enables dragging on GuiObjects. Supports both mouse and touch. 
 
 For instructions on how to use this module, go to this link: 
 https://devforum.roblox.com/t/simple-module-for-creating-draggable-gui-elements/230678 
--]]
 
local UDim2_new = UDim2.new 
 
local UserInputService = game:GetService("UserInputService") 
 
local DraggableObject = {} 
DraggableObject.__index = DraggableObject 
 
-- Sets up a new draggable object 
function DraggableObject.new(Object) 
 local self = {} 
 self.Object = Object 
 self.DragStarted = nil 
 self.DragEnded = nil 
 self.Dragged = nil 
 self.Dragging = false 
 
 setmetatable(self, DraggableObject) 
 
 return self 
end 
 
-- Enables dragging 
function DraggableObject:Enable() 
 local object = self.Object 
 local dragInput = nil 
 local dragStart = nil 
 local startPos = nil 
 local preparingToDrag = false 
 
 -- Updates the element 
 local function update(input) 
 local delta = input.Position - dragStart 
 local newPosition = UDim2_new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y) 
 object.Position = newPosition 
 
 return newPosition 
 end 
 
 self.InputBegan = object.InputBegan:Connect(function(input) 
 if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then 
 preparingToDrag = true 
 --[[if self.DragStarted then 
 self.DragStarted() 
 end 
 
 dragging = true 
 dragStart = input.Position 
 startPos = Element. 
			--]]
 
 local connection  
 connection = input.Changed:Connect(function() 
 if input.UserInputState == Enum.UserInputState.End and (self.Dragging or preparingToDrag) then 
 self.Dragging = false 
 connection:Disconnect() 
 
 if self.DragEnded and not preparingToDrag then 
 self.DragEnded() 
 end 
 
 preparingToDrag = false 
 end 
 end) 
 end 
	end)
 
	self.InputChanged = object.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)
 
	self.InputChanged2 = UserInputService.InputChanged:Connect(function(input)
		if object.Parent == nil then
			self:Disable()
			return
		end
 
		if preparingToDrag then
			preparingToDrag = false
 
			if self.DragStarted then
				self.DragStarted()
			end
 
			self.Dragging	= true
			dragStart 		= input.Position
			startPos 		= object.Position
		end
 
		if input == dragInput and self.Dragging then
			local newPosition = update(input)
 
			if self.Dragged then
				self.Dragged(newPosition)
			end
		end
	end)
end
 
-- Disables dragging
function DraggableObject:Disable()
	self.InputBegan:Disconnect()
	self.InputChanged:Disconnect()
	self.InputChanged2:Disconnect()
 
	if self.Dragging then
		self.Dragging = false
 
		if self.DragEnded then
			self.DragEnded()
		end
	end
end
 
 
 
-- ____________________________________________________________________
 

 

 
local _delay = 0.1
 
-- Variables
 
local clicking = false
 
-- Create UI elements
 
local screenGUI = Instance.new("ScreenGui", game.Players.LocalPlayer.PlayerGui)
local frame1 = Instance.new("Frame", screenGUI)
local frame2 = Instance.new("Frame", frame1)
local textlabel = Instance.new("TextLabel", frame2)
local button = Instance.new("TextButton", frame1)
 
-- Properties of UI elements
 
-- frame1
 
-- set the positon of frame1 to {0.494, 0},{0.15, 0} and its size to {0, 488},{0, 304}
frame1.Position = UDim2.new(0.494, 0, 0.15, 0)
frame1.Size = UDim2.new(0, 488, 0, 304)
frame1.Draggable = true
 
local FrameDrag 		= DraggableObject.new(frame1)
FrameDrag:Enable()
-- set the backgroundcolor3 of frame 1 to 56,56,56
frame1.BackgroundColor3 = Color3.fromRGB(56, 56, 56)
 
-- frame2
 
-- repeat what was done previously to frame1
frame2.Position = UDim2.new(0.0, 0.0, 0.0, 0)
frame2.Size = UDim2.new(0, 488, 0, 22)
frame2.BackgroundColor3 = Color3.fromRGB(113, 113, 113)
 
-- TextLabel
-- repeat what was done previously to frame1
textlabel.Position = UDim2.new(0.0, 0.0, 0.0, 0)
textlabel.Size = UDim2.new(0, 488, 0, 22)
textlabel.BackgroundColor3 = Color3.fromRGB(113, 113, 113)
textlabel.TextColor3 = Color3.fromRGB(255, 255, 255)
textlabel.Text = "AutoClicker by Mental"
textlabel.FontSize = "Size14"
 
-- textbutton
-- set its size to {0, 100},{0, 30}
button.Size = UDim2.new(0, 100, 0, 30)
button.Position = UDim2.new(0.30, 0, 0.5, 0)
button.FontSize = "Size24"
button.TextColor3 = Color3.fromRGB(255, 255, 255)
-- increase the size of the button and make it have rounded corners
button.AutomaticSize = "XY"
button.BackgroundColor3 = Color3.fromRGB(113, 113, 113)
button.BorderSizePixel = 0
button.Text = "Start Clicking"
 
-- create a textbox called textbox and whenever the user a number into it, it updates the _delay variable accordingly
local textbox = Instance.new("TextBox", frame1)
textbox.Size = UDim2.new(0, 100, 0, 30)
textbox.BackgroundColor3 = Color3.fromRGB(113, 113, 113)
textbox.TextColor3 = Color3.fromRGB(255, 255, 255)
textbox.Position = UDim2.new(0.45, 0, 0.7, 0)
textbox.Text = _delay
textbox.TextEditable = true
textbox.FocusLost:Connect(function()
	_delay = tonumber(textbox.Text)
end)
 
-- add a textlabel on the left of the textbox and its text should be "Delay:"
local textlabel2 = Instance.new("TextLabel", frame1)
textlabel2.Position = UDim2.new(0.25, 0, 0.7, 0)
textlabel2.Size = UDim2.new(0, 100, 0, 30)
textlabel2.BackgroundColor3 = Color3.fromRGB(113, 113, 113)
textlabel2.TextColor3 = Color3.fromRGB(255, 255, 255)
textlabel2.Text = "Delay:"
textlabel2.FontSize = "Size14"
 
-- create a textButton, positioned on the top right of the frame and when pressed it sets clicking to false and destroys every gui element
local button2 = Instance.new("TextButton", frame1)
button2.Size = UDim2.new(0, 100, 0, 30)
button2.Position = UDim2.new(0.8, 0, 0.1, 0)
button2.BackgroundColor3 = Color3.fromRGB(113, 113, 113)
button2.TextColor3 = Color3.fromRGB(255, 255, 255)
button2.Text = "Close"
button2.FontSize = "Size24"
button2.AutomaticSize = "XY"
-- when button2 is clicked, set clicking to false and destroy all gui elements
button2.MouseButton1Click:Connect(function()
	clicking = false
	frame1:Destroy()
	frame2:Destroy()
	script:Destroy()
end)
 
 
-- function of the autoclicker
 
 
local VU = game:GetService("VirtualUser")
button.MouseButton1Click:Connect(function()
	if clicking then
		clicking = false
		button.Text = "Start Clicking"
	else
		clicking = true
		button.Text = "Stop Clicking"
	end
end)
 
while wait(_delay) do 
	if clicking == true then
		VU:CaptureController()
		VU:ClickButton1(Vector2.new())
		print("click")
	end
end
end)

 -- Подсекция
local Section = Tab:NewSection("AntiAFK")
-- Кнопка
Section:NewButton("inject", "ButtonInfo", function()
    wait(0.5)local ba=Instance.new("ScreenGui")
local ca=Instance.new("TextLabel")local da=Instance.new("Frame")
local _b=Instance.new("TextLabel")local ab=Instance.new("TextLabel")ba.Parent=game.CoreGui
ba.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;ca.Parent=ba;ca.Active=true
ca.BackgroundColor3=Color3.new(0.176471,0.176471,0.176471)ca.Draggable=true
ca.Position=UDim2.new(0.698610067,0,0.098096624,0)ca.Size=UDim2.new(0,370,0,52)
ca.Font=Enum.Font.SourceSansSemibold;ca.Text="Anti Afk"ca.TextColor3=Color3.new(0,1,1)
ca.TextSize=22;da.Parent=ca
da.BackgroundColor3=Color3.new(0.196078,0.196078,0.196078)da.Position=UDim2.new(0,0,1.0192306,0)
da.Size=UDim2.new(0,370,0,107)_b.Parent=da
_b.BackgroundColor3=Color3.new(0.176471,0.176471,0.176471)_b.Position=UDim2.new(0,0,0.800455689,0)
_b.Size=UDim2.new(0,370,0,21)_b.Font=Enum.Font.Arial;_b.Text="Made by Mental"
_b.TextColor3=Color3.new(0,1,1)_b.TextSize=20;ab.Parent=da
ab.BackgroundColor3=Color3.new(0.176471,0.176471,0.176471)ab.Position=UDim2.new(0,0,0.158377,0)
ab.Size=UDim2.new(0,370,0,44)ab.Font=Enum.Font.ArialBold;ab.Text="Status: Active"
ab.TextColor3=Color3.new(0,1,1)ab.TextSize=20;local bb=game:service'VirtualUser'
game:service'Players'.LocalPlayer.Idled:connect(function()
bb:CaptureController()bb:ClickButton2(Vector2.new())
ab.Text="Roblox tried kicking you buy I didnt let them!"wait(2)ab.Text="Status : Active"end)
end)

local Section = Tab:NewSection("Invisible")
Section:NewButton("Inject", "ButtonInfo", function()
    loadstring(game:HttpGet('https://pastebin.com/raw/3Rnd9rHf'))()
end)


-- Секция
local Tab = Window:NewTab("Combat")
local Section = Tab:NewSection("AimBot for pc")
Section:NewButton("Inject", "ButtonInfo", function()
    local loadstring, game, getgenv, setclipboard = loadstring, game, getgenv, setclipboard
 
--// Loaded check
 
if getgenv().Aimbot then return end
 
--// Load Aimbot V2 (Raw)
 
loadstring(game:HttpGet("https://raw.githubusercontent.com/Exunys/Aimbot-V2/main/Resources/Scripts/Raw%20Main.lua"))()
 
--// Variables
 
local Aimbot = getgenv().Aimbot
local Settings, FOVSettings, Functions = Aimbot.Settings, Aimbot.FOVSettings, Aimbot.Functions
 
local Library = loadstring(game:GetObjects("rbxassetid://7657867786")[1].Source)() -- Pepsi's UI Library
 
local Parts = {"Head", "HumanoidRootPart", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "LeftHand", "RightHand", "LeftLowerArm", "RightLowerArm", "LeftUpperArm", "RightUpperArm", "LeftFoot", "LeftLowerLeg", "UpperTorso", "LeftUpperLeg", "RightFoot", "RightLowerLeg", "LowerTorso", "RightUpperLeg"}
 
--// Frame
 
Library.UnloadCallback = Functions.Exit
 
local MainFrame = Library:CreateWindow({
    Name = "Aimbot",
    Themeable = {
        Image = "7059346386",
        Info = "Made by Mental",
        Credit = false
    },
    Background = "",
    Theme = [[{"__Designer.Colors.section":"ADC7FF","__Designer.Colors.topGradient":"1B242F","__Designer.Settings.ShowHideKey":"Enum.KeyCode.RShift","__Designer.Colors.otherElementText":"54637D","__Designer.Colors.hoveredOptionBottom":"38667D","__Designer.Background.ImageAssetID":"","__Designer.Colors.unhoveredOptionTop":"407495","__Designer.Colors.innerBorder":"2C4168","__Designer.Colors.unselectedOption":"4E6EA0","__Designer.Background.UseBackgroundImage":true,"__Designer.Files.WorkspaceFile":"Aimbot V2","__Designer.Colors.main":"23A0FF","__Designer.Colors.outerBorder":"162943","__Designer.Background.ImageColor":"FFFFFF","__Designer.Colors.tabText":"C9DFF1","__Designer.Colors.elementBorder":"111D26","__Designer.Colors.sectionBackground":"0E141C","__Designer.Colors.selectedOption":"558AC2","__Designer.Colors.background":"11182A","__Designer.Colors.bottomGradient":"202B42","__Designer.Background.ImageTransparency":95,"__Designer.Colors.hoveredOptionTop":"4885A0","__Designer.Colors.elementText":"7692B8","__Designer.Colors.unhoveredOptionBottom":"5471C4"}]]
})
 
--// Tabs
 
local SettingsTab = MainFrame:CreateTab({
    Name = "Settings"
})
 
local FOVSettingsTab = MainFrame:CreateTab({
    Name = "FOV Settings"
})
 
local FunctionsTab = MainFrame:CreateTab({
    Name = "Functions"
})
 
--// Settings - Sections
 
local Values = SettingsTab:CreateSection({
    Name = "Values"
})
 
local Checks = SettingsTab:CreateSection({
    Name = "Checks"
})
 
local ThirdPerson = SettingsTab:CreateSection({
    Name = "Third Person Mode?"
})
 
--// FOV Settings - Sections
 
local FOV_Values = FOVSettingsTab:CreateSection({
    Name = "Values"
})
 
local FOV_Appearance = FOVSettingsTab:CreateSection({
    Name = "Appearance"
})
 
--// Functions - Sections
 
local FunctionsSection = FunctionsTab:CreateSection({
    Name = "Functions"
})
 
--// Settings / Values
 
Values:AddToggle({
    Name = "Enabled",
    Value = Settings.Enabled,
    Callback = function(New, Old)
        Settings.Enabled = New
    end
}).Default = Settings.Enabled
 
Values:AddToggle({
    Name = "Toggle",
    Value = Settings.Toggle,
    Callback = function(New, Old)
        Settings.Toggle = New
    end
}).Default = Settings.Toggle
 
Settings.LockPart = Parts[1]; Values:AddDropdown({
    Name = "Lock Part",
    Value = Parts[1],
    Callback = function(New, Old)
        Settings.LockPart = New
    end,
    List = Parts,
    Nothing = "Head"
}).Default = Parts[1]
 
Values:AddTextbox({ -- Using a Textbox instead of a Keybind because the UI Library doesn't support Mouse inputs like Left Click / Right Click...
    Name = "Hotkey",
    Value = Settings.TriggerKey,
    Callback = function(New, Old)
        Settings.TriggerKey = New
    end
}).Default = Settings.TriggerKey
 
--[[
Values:AddKeybind({
    Name = "Hotkey",
    Value = Settings.TriggerKey,
    Callback = function(New, Old)
        Settings.TriggerKey = stringmatch(tostring(New), "Enum%.[UserInputType]*[KeyCode]*%.(.+)")
    end,
}).Default = Settings.TriggerKey
]]
 
Values:AddSlider({
    Name = "Sensitivity",
    Value = Settings.Sensitivity,
    Callback = function(New, Old)
        Settings.Sensitivity = New
    end,
    Min = 0,
    Max = 1,
    Decimals = 2
}).Default = Settings.Sensitivity
 
--// Settings / Checks
 
Checks:AddToggle({
    Name = "Team Check",
    Value = Settings.TeamCheck,
    Callback = function(New, Old)
        Settings.TeamCheck = New
    end
}).Default = Settings.TeamCheck
 
Checks:AddToggle({
    Name = "Wall Check",
    Value = Settings.WallCheck,
    Callback = function(New, Old)
        Settings.WallCheck = New
    end
}).Default = Settings.WallCheck
 
Checks:AddToggle({
    Name = "Alive Check",
    Value = Settings.AliveCheck,
    Callback = function(New, Old)
        Settings.AliveCheck = New
    end
}).Default = Settings.AliveCheck
 
--// Settings / ThirdPerson
 
ThirdPerson:AddToggle({
    Name = "Enable Third Person",
    Value = Settings.ThirdPerson,
    Callback = function(New, Old)
        Settings.ThirdPerson = New
    end
}).Default = Settings.ThirdPerson
 
ThirdPerson:AddSlider({
    Name = "Sensitivity",
    Value = Settings.ThirdPersonSensitivity,
    Callback = function(New, Old)
        Settings.ThirdPersonSensitivity = New
    end,
    Min = 0.1,
    Max = 5,
    Decimals = 1
}).Default = Settings.ThirdPersonSensitivity
 
--// FOV Settings / Values
 
FOV_Values:AddToggle({
    Name = "Enabled",
    Value = FOVSettings.Enabled,
    Callback = function(New, Old)
        FOVSettings.Enabled = New
    end
}).Default = FOVSettings.Enabled
 
FOV_Values:AddToggle({
    Name = "Visible",
    Value = FOVSettings.Visible,
    Callback = function(New, Old)
        FOVSettings.Visible = New
    end
}).Default = FOVSettings.Visible
 
FOV_Values:AddSlider({
    Name = "Amount",
    Value = FOVSettings.Amount,
    Callback = function(New, Old)
        FOVSettings.Amount = New
    end,
    Min = 10,
    Max = 300
}).Default = FOVSettings.Amount
 
--// FOV Settings / Appearance
 
FOV_Appearance:AddToggle({
    Name = "Filled",
    Value = FOVSettings.Filled,
    Callback = function(New, Old)
        FOVSettings.Filled = New
    end
}).Default = FOVSettings.Filled
 
FOV_Appearance:AddSlider({
    Name = "Transparency",
    Value = FOVSettings.Transparency,
    Callback = function(New, Old)
        FOVSettings.Transparency = New
    end,
    Min = 0,
    Max = 1,
    Decimal = 1
}).Default = FOVSettings.Transparency
 
FOV_Appearance:AddSlider({
    Name = "Sides",
    Value = FOVSettings.Sides,
    Callback = function(New, Old)
        FOVSettings.Sides = New
    end,
    Min = 3,
    Max = 60
}).Default = FOVSettings.Sides
 
FOV_Appearance:AddSlider({
    Name = "Thickness",
    Value = FOVSettings.Thickness,
    Callback = function(New, Old)
        FOVSettings.Thickness = New
    end,
    Min = 1,
    Max = 50
}).Default = FOVSettings.Thickness
 
FOV_Appearance:AddColorpicker({
    Name = "Color",
    Value = FOVSettings.Color,
    Callback = function(New, Old)
        FOVSettings.Color = New
    end
}).Default = FOVSettings.Color
 
FOV_Appearance:AddColorpicker({
    Name = "Locked Color",
    Value = FOVSettings.LockedColor,
    Callback = function(New, Old)
        FOVSettings.LockedColor = New
    end
}).Default = FOVSettings.LockedColor
 
--// Functions / Functions
 
FunctionsSection:AddButton({
    Name = "Reset Settings",
    Callback = function()
        Functions.ResetSettings()
        Library.ResetAll()
    end
})
 
FunctionsSection:AddButton({
    Name = "Restart",
    Callback = Functions.Restart
})
 
FunctionsSection:AddButton({
    Name = "Exit",
    Callback = function()
        Functions:Exit()
        Library.Unload()
    end
})
 
FunctionsSection:AddButton({
    Name = "Copy Script Page",
    Callback = function()
        setclipboard("https://github.com/Exunys/Aimbot-V2")
    end
})
end)




local Tab = Window:NewTab("Lone Survival")
local Section = Tab:NewSection("KingScripter1")
Section:NewButton("Inject", "ButtonInfo", function()
    
end)


-- Секция
local Tab = Window:NewTab("GunFight")

-- Подсекция
local Section = Tab:NewSection("ex5s")
-- Кнопка
Section:NewButton("Inject", "ButtonInfo", function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/ex5s/weedclient/refs/heads/main/main.lua", true))()
end)
-- Секция
local Tab = Window:NewTab("99 Nighr in the Forest")

-- Подсекция
local Section = Tab:NewSection("raygull3d")
-- Кнопка
Section:NewButton("Inject", "ButtonInfo", function()
      loadstring(game:HttpGet("https://raw.githubusercontent.com/raygull3d/99-Nights-in-the-Forest-Script/refs/heads/main/99%20Days%20Scirpt%20By%20Raygull.lua"))()
end)




-- Секция
local Tab = Window:NewTab("NoScope Arcade 2021")

-- Подсекция
local Section = Tab:NewSection("AirHub")

-- Кнопка
Section:NewButton("Inject", "ButtonInfo", function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/Exunys/AirHub/main/AirHub.lua"))()
end)




-- Секция
local Tab = Window:NewTab("Ink Game")

-- Подсекция
local Section = Tab:NewSection("lebumbum")
-- Кнопка
Section:NewButton("Inject", "ButtonInfo", function()
    loadstring(game:HttpGet('https://raw.githubusercontent.com/lebumbum/leyield/refs/heads/main/inkgame'))()
end)


-- Секция
local Tab = Window:NewTab("Grow a Garden")

-- Подсекция
local Section = Tab:NewSection("H4xScripts")
-- Кнопка
Section:NewButton("Inject, "ButtonInfo", function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/H4xScripts/Loader/refs/heads/main/loader2.lua"))()
end)
