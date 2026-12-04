if workspace:FindFirstChild("HardcoreITEM") then
    return
end
local marker = Instance.new("BoolValue")
marker.Name = "HardcoreITEM"
marker.Value = true
marker.Parent = workspace

task.defer(function()
    local Players = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local ContentProvider = game:GetService("ContentProvider")
    local TextService = game:GetService("TextService")

    local LocalPlayer = Players.LocalPlayer
    local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
    local IsPE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

    local White = Color3.fromRGB(255, 255, 255)
    local Gray = Color3.fromRGB(220, 215, 205)
    local Green = Color3.fromRGB(172, 255, 137)
    local Orange = Color3.fromRGB(255, 160, 43)
    local Red = Color3.fromRGB(255, 82, 85)

    local BackgroundId = "rbxassetid://72256385"
    local MobileIconId = "rbxassetid://107006006528061"
    local FontId = "rbxassetid://12187376357"

    local Items = {
        GweenSoda = {
            Name = "Mischevious Bottle",
            Image = "rbxassetid://95001390542167",
            Rarity = "Ordinary",
            Difficulty = "Relatively Easy",
            DifficultyColor = Green,
            NameSize = 27,
            DescriptionSize = 17,
            Description = "The product of that great figure, it is said that it was a very dark night, and before everything was born, it, along with its other two creators, together created their own exclusive entity, and this is one of them. You now have obtained it and possess a part of its power, yet all of this still remains a mystery."
        },
        TipJar = {
            Name = "SubSpace",
            Image = "rbxassetid://9289962773",
            Rarity = "Uncommon",
            Difficulty = "Easy",
            DifficultyColor = Green,
            NameSize = 30,
            DescriptionSize = 21,
            Description = "I can easily destroy everything you hold dear, it's all so easy, including you"
        },
        Crucifix = {
            Name = "Crucifix",
            Image = "rbxassetid://12019738634",
            Rarity = "Medium",
            Difficulty = "Ordinary",
            DifficultyColor = Orange,
            NameSize = 30,
            DescriptionSize = 19,
            Description = "Also a product of the creators, it’s extraordinary. When used, its runes read, 'The three architects in the image of celestial bodies will protect you,' but its origins are still a mystery."
        },
        ObjectScanner = {
            Name = "Scanner",
            Image = "rbxassetid://88361128868056",
            Rarity = "Medium",
            Difficulty = "Ordinary",
            DifficultyColor = Orange,
            NameSize = 30,
            DescriptionSize = 19,
            Description = "This was left for you by the shoemaker at the hotel, but I don't think it'll be of much use here. You should come up with some new stuff to show him he's not worthless."
        },
        StarJug = {
            Name = "StarJug",
            Image = "rbxassetid://135053548413221",
            Rarity = "Rare",
            Difficulty = "Hard",
            DifficultyColor = Red,
            NameSize = 30,
            DescriptionSize = 19,
            Description = "One of the three architects' great masterpieces, it will give you strong self-protection abilities, but everything is unstable."
        }
    }

    local VersionId = "FiveItems_1"
    local ExistingGui = PlayerGui:FindFirstChild("UniversalItemDetails")
    if ExistingGui and ExistingGui:GetAttribute("ItemDetailsVersion") == VersionId then
        return
    end

    for _, GuiName in ipairs({
        "MischeviousBottleDetails",
        "SubSpaceDetails",
        "CrucifixDetails",
        "ScannerDetails",
        "StarJugDetails",
        "UniversalItemDetails"
    }) do
        local OldGui = PlayerGui:FindFirstChild(GuiName)
        if OldGui then
            OldGui:Destroy()
        end
    end

    local Alive = true
    local ActiveTool
    local CurrentCharacter
    local CurrentTween
    local CaptionConnection
    local PanelOpened = false
    local AnimationVersion = 0
    local CaptionShown = {}
    local CaptionPending = {}
    local CharacterConnections = {}
    local GlobalConnections = {}
    local FadeObjects = {}
    local TextObjects = {}

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "UniversalItemDetails"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.IgnoreGuiInset = true
    ScreenGui.DisplayOrder = 100
    ScreenGui.Enabled = true
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
    ScreenGui:SetAttribute("ItemDetailsVersion", VersionId)
    ScreenGui.Parent = PlayerGui

    local function IsAlive()
        return Alive and ScreenGui.Parent == PlayerGui
    end

    local Root = Instance.new("Frame")
    Root.Name = "Root"
    Root.Size = UDim2.fromScale(1, 1)
    Root.BackgroundTransparency = 1
    Root.BorderSizePixel = 0
    Root.ClipsDescendants = false
    Root.Parent = ScreenGui

    local OpenPosition = UDim2.fromScale(0.5, 0.5)
    local ClosePosition = UDim2.fromScale(0.5, 1.25)

    local Panel = Instance.new("Frame")
    Panel.Name = "ItemDetails"
    Panel.AnchorPoint = Vector2.new(0.5, 0.5)
    Panel.Position = ClosePosition
    Panel.Size = UDim2.fromOffset(680, 390)
    Panel.BackgroundTransparency = 1
    Panel.BorderSizePixel = 0
    Panel.ClipsDescendants = false
    Panel.Visible = false
    Panel.ZIndex = 1
    Panel.Parent = Root

    local PanelScale = Instance.new("UIScale")
    PanelScale.Scale = 1
    PanelScale.Parent = Panel

    local FadeValue = Instance.new("NumberValue")
    FadeValue.Name = "AnimationAlpha"
    FadeValue.Value = 0
    FadeValue.Parent = ScreenGui

    local function RegisterFade(Object, Property, Original)
        table.insert(FadeObjects, {
            Object = Object,
            Property = Property,
            Original = Original
        })
    end

    local function ApplyFade()
        if not IsAlive() then
            return
        end
        local Alpha = math.clamp(FadeValue.Value, 0, 1)
        Panel.Position = ClosePosition:Lerp(OpenPosition, Alpha)
        for _, Data in ipairs(FadeObjects) do
            if Data.Object.Parent then
                Data.Object[Data.Property] = 1 - (1 - Data.Original) * Alpha
            end
        end
    end

    local Background = Instance.new("ImageLabel")
    Background.Name = "Background"
    Background.Size = UDim2.fromScale(1, 1)
    Background.BackgroundTransparency = 1
    Background.BorderSizePixel = 0
    Background.Image = BackgroundId
    Background.ImageColor3 = White
    Background.ImageTransparency = 0
    Background.ScaleType = Enum.ScaleType.Stretch
    Background.ZIndex = 2
    Background.Parent = Panel
    RegisterFade(Background, "ImageTransparency", 0)

    local function CreateText(Name, Content, Position, Size, TextSize, Color, Alignment, Wrapped, StrokeTransparency)
        local Label = Instance.new("TextLabel")
        Label.Name = Name
        Label.Position = Position
        Label.Size = Size
        Label.BackgroundTransparency = 1
        Label.BorderSizePixel = 0
        Label.Text = Content
        Label.TextColor3 = Color
        Label.TextTransparency = 0
        Label.TextSize = TextSize
        Label.Font = Enum.Font.PatrickHand
        Label.TextXAlignment = Alignment or Enum.TextXAlignment.Center
        Label.TextYAlignment = Enum.TextYAlignment.Center
        Label.TextWrapped = Wrapped or false
        Label.TextScaled = true
        Label.TextStrokeColor3 = Color3.fromRGB(65, 48, 35)
        Label.TextStrokeTransparency = StrokeTransparency or 0.45
        Label.ZIndex = 5
        Label.Parent = Panel

        local Constraint = Instance.new("UITextSizeConstraint")
        Constraint.Name = "SizeConstraint"
        Constraint.MinTextSize = 8
        Constraint.MaxTextSize = TextSize
        Constraint.Parent = Label

        table.insert(TextObjects, Label)
        RegisterFade(Label, "TextTransparency", 0)
        RegisterFade(Label, "TextStrokeTransparency", StrokeTransparency or 0.45)
        return Label, Constraint
    end

    local function CreateLine(Name, Position, Size)
        local Line = Instance.new("Frame")
        Line.Name = Name
        Line.Position = Position
        Line.Size = Size
        Line.BackgroundColor3 = Color3.fromRGB(115, 90, 65)
        Line.BackgroundTransparency = 0.5
        Line.BorderSizePixel = 0
        Line.ZIndex = 4
        Line.Parent = Panel
        RegisterFade(Line, "BackgroundTransparency", 0.5)
        return Line
    end

    CreateText("Header", "ITEM DETAILS", UDim2.fromOffset(60, 10), UDim2.fromOffset(560, 28), 20, White)
    CreateText("ItemNameTitle", "Item Name", UDim2.fromOffset(73, 65), UDim2.fromOffset(216, 23), 17, Gray)

    local ItemName, NameConstraint = CreateText(
        "ItemName", "", UDim2.fromOffset(73, 91), UDim2.fromOffset(216, 40),
        30, White, Enum.TextXAlignment.Center, true
    )

    CreateLine("LeftLine1", UDim2.fromOffset(85, 142), UDim2.fromOffset(192, 1))
    CreateText("DifficultyTitle", "Acquisition Difficulty", UDim2.fromOffset(73, 154), UDim2.fromOffset(216, 24), 17, Gray)

    local Difficulty = CreateText("Difficulty", "", UDim2.fromOffset(73, 181), UDim2.fromOffset(216, 36), 25, White)

    local DifficultyGradient = Instance.new("UIGradient")
    DifficultyGradient.Color = ColorSequence.new(Green, White)
    DifficultyGradient.Rotation = 0
    DifficultyGradient.Enabled = true
    DifficultyGradient.Parent = Difficulty

    CreateLine("LeftLine2", UDim2.fromOffset(85, 228), UDim2.fromOffset(192, 1))
    CreateText("RarityTitle", "Rarity", UDim2.fromOffset(73, 242), UDim2.fromOffset(216, 23), 17, Gray)

    local Rarity = CreateText("Rarity", "", UDim2.fromOffset(73, 269), UDim2.fromOffset(216, 36), 26, White)

    local ItemFrame = Instance.new("Frame")
    ItemFrame.Name = "ItemFrame"
    ItemFrame.AnchorPoint = Vector2.new(0.5, 0)
    ItemFrame.Position = UDim2.fromOffset(506, 53)
    ItemFrame.Size = UDim2.fromOffset(82, 82)
    ItemFrame.BackgroundTransparency = 1
    ItemFrame.BorderSizePixel = 0
    ItemFrame.ClipsDescendants = false
    ItemFrame.ZIndex = 4
    ItemFrame.Parent = Panel

    local ItemCorner = Instance.new("UICorner")
    ItemCorner.CornerRadius = UDim.new(0, 5)
    ItemCorner.Parent = ItemFrame

    local ItemStroke = Instance.new("UIStroke")
    ItemStroke.Color = Color3.fromRGB(115, 90, 65)
    ItemStroke.Thickness = 1
    ItemStroke.Transparency = 0.45
    ItemStroke.Parent = ItemFrame
    RegisterFade(ItemStroke, "Transparency", 0.45)

    local ItemImage = Instance.new("ImageLabel")
    ItemImage.Name = "ItemImage"
    ItemImage.AnchorPoint = Vector2.new(0.5, 0.5)
    ItemImage.Position = UDim2.fromScale(0.5, 0.5)
    ItemImage.Size = UDim2.fromScale(0.92, 0.92)
    ItemImage.BackgroundTransparency = 1
    ItemImage.BorderSizePixel = 0
    ItemImage.ImageTransparency = 0
    ItemImage.ImageColor3 = White
    ItemImage.ScaleType = Enum.ScaleType.Fit
    ItemImage.ZIndex = 6
    ItemImage.Parent = ItemFrame
    RegisterFade(ItemImage, "ImageTransparency", 0)

    CreateText("DescriptionTitle", "Description", UDim2.fromOffset(398, 141), UDim2.fromOffset(216, 20), 17, Gray)

    local Description, DescriptionConstraint = CreateText(
        "Description", "", UDim2.fromOffset(398, 167), UDim2.fromOffset(216, 162),
        21, White, Enum.TextXAlignment.Left, true, 0.4
    )
    Description.TextYAlignment = Enum.TextYAlignment.Top
    Description.LineHeight = 1.03

    CreateText("CloseHint", IsPE and "Tap icon to close" or "[ T ]  Close", UDim2.fromOffset(59, 348), UDim2.fromOffset(244, 24), 14, Gray)

    local MobileButton = Instance.new("ImageButton")
    MobileButton.Name = "MobileDetailsButton"
    MobileButton.AnchorPoint = Vector2.new(0, 0.5)
    MobileButton.Position = UDim2.new(0, 15, 0.5, 0)
    MobileButton.Size = UDim2.fromOffset(65, 65)
    MobileButton.BackgroundTransparency = 1
    MobileButton.BorderSizePixel = 0
    MobileButton.ImageTransparency = 0
    MobileButton.ImageColor3 = White
    MobileButton.Image = MobileIconId
    MobileButton.ScaleType = Enum.ScaleType.Fit
    MobileButton.AutoButtonColor = true
    MobileButton.Active = true
    MobileButton.ZIndex = 20
    MobileButton.Visible = false
    MobileButton.Parent = Root

    local function UpdateScale()
        if not IsAlive() then
            return
        end
        local Size = Root.AbsoluteSize
        if Size.X <= 0 or Size.Y <= 0 then
            return
        end
        PanelScale.Scale = math.min(Size.X * 0.9 / 680, Size.Y * 0.85 / 390, 1)
        local ButtonSize = math.clamp(Size.Y * 0.095, 48, 70)
        MobileButton.Size = UDim2.fromOffset(ButtonSize, ButtonSize)
    end

    table.insert(GlobalConnections, Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateScale))
    table.insert(GlobalConnections, FadeValue:GetPropertyChangedSignal("Value"):Connect(ApplyFade))
    UpdateScale()
    ApplyFade()

    local function UpdateItemDetails(Item)
        if not Item or not IsAlive() then
            return
        end
        ItemName.Text = Item.Name
        NameConstraint.MaxTextSize = Item.NameSize
        ItemImage.Image = Item.Image
        ItemImage.ImageColor3 = White
        Rarity.Text = Item.Rarity
        Rarity.TextColor3 = White
        Difficulty.Text = Item.Difficulty
        Difficulty.TextColor3 = White
        DifficultyGradient.Color = ColorSequence.new(Item.DifficultyColor, White)
        Description.Text = Item.Description
        DescriptionConstraint.MaxTextSize = Item.DescriptionSize
        ApplyFade()
    end

    local function SetPanelOpened(State)
        if not IsAlive() or (State and not ActiveTool) or PanelOpened == State then
            return
        end
        PanelOpened = State
        AnimationVersion += 1
        local Version = AnimationVersion
        if CurrentTween then
            CurrentTween:Cancel()
            CurrentTween = nil
        end
        if State then
            Panel.Visible = true
            ApplyFade()
        end
        local Target = State and 1 or 0
        local Duration = math.max((State and 0.45 or 0.35) * math.abs(Target - FadeValue.Value), 0.08)
        local Tween = TweenService:Create(
            FadeValue,
            TweenInfo.new(
                Duration,
                State and Enum.EasingStyle.Quint or Enum.EasingStyle.Quad,
                State and Enum.EasingDirection.Out or Enum.EasingDirection.In
            ),
            {Value = Target}
        )
        CurrentTween = Tween
        Tween.Completed:Once(function(PlaybackState)
            if not IsAlive() or Version ~= AnimationVersion or PlaybackState ~= Enum.PlaybackState.Completed then
                return
            end
            FadeValue.Value = Target
            ApplyFade()
            if not PanelOpened then
                Panel.Visible = false
            end
            if CurrentTween == Tween then
                CurrentTween = nil
            end
        end)
        Tween:Play()
    end

    local function ShowCaption(ToolName)
        if not IsAlive() or CaptionShown[ToolName] or CaptionPending[ToolName] then
            return
        end
        CaptionPending[ToolName] = true
        task.spawn(function()
            pcall(function()
                local MainUI = PlayerGui:WaitForChild("MainUI", 10)
                if not MainUI then return end
                local CaptionHolder = MainUI:WaitForChild("CaptionHolder", 10)
                local Initiator = MainUI:WaitForChild("Initiator", 10)
                if not CaptionHolder or not Initiator then return end
                local MainModule = Initiator:WaitForChild("Main_Game", 10)
                if not MainModule then return end
                local MainGame = require(MainModule)
                if not IsAlive() or not ActiveTool or ActiveTool.Name ~= ToolName or CaptionShown[ToolName] then
                    return
                end
                local CaptionText = IsPE and "Tap the icon to view item details" or "Click 'T' to view item details"
                if CaptionConnection then
                    CaptionConnection:Disconnect()
                    CaptionConnection = nil
                end
                local Connection
                Connection = CaptionHolder.ChildAdded:Connect(function(Child)
                    if not Child:IsA("TextLabel") then return end
                    task.defer(function()
                        local Gradient
                        for _ = 1, 20 do
                            if not IsAlive() or not Connection.Connected or not Child:IsDescendantOf(CaptionHolder) then
                                return
                            end
                            local Matches = Child.Text == CaptionText or Child.ContentText == CaptionText
                                or string.find(Child.Text, CaptionText, 1, true) ~= nil
                            if Matches then
                                Gradient = Child:FindFirstChildOfClass("UIGradient")
                                if Gradient then break end
                            end
                            task.wait(0.05)
                        end
                        if not Gradient or not Connection.Connected then return end
                        Connection:Disconnect()
                        if CaptionConnection == Connection then
                            CaptionConnection = nil
                        end
                        local OriginalColor = Gradient.Color
                        local OriginalEnabled = Gradient.Enabled
                        Gradient.Enabled = true
                        Gradient.Color = ColorSequence.new({
                            ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                            ColorSequenceKeypoint.new(0.52807, Color3.new(0.994803, 0.985949, 0.91471)),
                            ColorSequenceKeypoint.new(1, Color3.new(1, 0.797412, 0.452261))
                        })
                        task.spawn(function()
                            repeat
                                task.wait(0.05)
                            until not IsAlive() or not Child:IsDescendantOf(CaptionHolder)
                            if Gradient.Parent then
                                Gradient.Color = OriginalColor
                                Gradient.Enabled = OriginalEnabled
                            end
                        end)
                    end)
                end)
                CaptionConnection = Connection
                task.delay(5, function()
                    if Connection.Connected then Connection:Disconnect() end
                    if CaptionConnection == Connection then CaptionConnection = nil end
                end)
                local Success = pcall(function()
                    MainGame.caption(CaptionText, true)
                end)
                if Success then
                    CaptionShown[ToolName] = true
                else
                    if Connection.Connected then Connection:Disconnect() end
                    if CaptionConnection == Connection then CaptionConnection = nil end
                end
            end)
            CaptionPending[ToolName] = nil
        end)
    end

    local function IsValidTool(Tool)
        if not Tool or not CurrentCharacter or not CurrentCharacter:IsDescendantOf(workspace) then
            return false
        end
        return Tool:IsA("Tool") and Tool.Parent == CurrentCharacter and Items[Tool.Name] ~= nil
    end

    local function FindTool(PreferredTool)
        if not CurrentCharacter or not CurrentCharacter:IsDescendantOf(workspace) then return nil end
        if IsValidTool(PreferredTool) then return PreferredTool end
        if IsValidTool(ActiveTool) then return ActiveTool end
        for _, Child in ipairs(CurrentCharacter:GetChildren()) do
            if IsValidTool(Child) then return Child end
        end
        return nil
    end

    local function UpdateTool(PreferredTool)
        if not IsAlive() then return end
        local FoundTool = FindTool(PreferredTool)
        if FoundTool ~= ActiveTool then
            ActiveTool = FoundTool
            if ActiveTool then
                UpdateItemDetails(Items[ActiveTool.Name])
            else
                SetPanelOpened(false)
            end
        end
        MobileButton.Visible = IsPE and ActiveTool ~= nil
        if ActiveTool then ShowCaption(ActiveTool.Name) end
    end

    local function BindCharacter(Character)
        for _, Connection in ipairs(CharacterConnections) do
            Connection:Disconnect()
        end
        table.clear(CharacterConnections)
        CurrentCharacter = Character
        if not Character then
            UpdateTool()
            return
        end
        table.insert(CharacterConnections, Character.ChildAdded:Connect(function(Child)
            if Child:IsA("Tool") and Items[Child.Name] then
                UpdateTool(Child)
            end
        end))
        table.insert(CharacterConnections, Character.ChildRemoved:Connect(function(Child)
            if Child:IsA("Tool") then UpdateTool() end
        end))
        table.insert(CharacterConnections, Character.AncestryChanged:Connect(function()
            UpdateTool()
        end))
        UpdateTool()
    end

    local function ToggleDetails()
        if not IsAlive() then return end
        UpdateTool()
        if not IsValidTool(ActiveTool) then return end
        UpdateItemDetails(Items[ActiveTool.Name])
        SetPanelOpened(not PanelOpened)
    end

    table.insert(GlobalConnections, UserInputService.InputBegan:Connect(function(Input, GameProcessed)
        if not IsAlive() or GameProcessed or UserInputService:GetFocusedTextBox() then return end
        if Input.KeyCode == Enum.KeyCode.T then ToggleDetails() end
    end))
    table.insert(GlobalConnections, MobileButton.Activated:Connect(ToggleDetails))
    table.insert(GlobalConnections, LocalPlayer.CharacterAdded:Connect(BindCharacter))
    table.insert(GlobalConnections, LocalPlayer.CharacterRemoving:Connect(function(Character)
        if Character == CurrentCharacter then BindCharacter(nil) end
    end))

    ScreenGui.Destroying:Connect(function()
        Alive = false
        AnimationVersion += 1
        if CurrentTween then
            CurrentTween:Cancel()
            CurrentTween = nil
        end
        if CaptionConnection then
            CaptionConnection:Disconnect()
            CaptionConnection = nil
        end
        for _, Connection in ipairs(CharacterConnections) do Connection:Disconnect() end
        for _, Connection in ipairs(GlobalConnections) do Connection:Disconnect() end
        table.clear(CharacterConnections)
        table.clear(GlobalConnections)
        ActiveTool = nil
        CurrentCharacter = nil
    end)

    BindCharacter(LocalPlayer.Character)

    task.spawn(function()
        local Success, CustomFont = pcall(function()
            local NewFont = Font.new(FontId, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
            local Params = Instance.new("GetTextBoundsParams")
            Params.Text = "ITEM DETAILS"
            Params.Font = NewFont
            Params.Size = 20
            Params.Width = 500
            local Loaded, Bounds = pcall(function()
                return TextService:GetTextBoundsAsync(Params)
            end)
            Params:Destroy()
            if Loaded and Bounds.X > 0 then return NewFont end
            return nil
        end)
        if Success and CustomFont and IsAlive() then
            for _, Label in ipairs(TextObjects) do
                if Label.Parent then
                    pcall(function()
                        Label.FontFace = CustomFont
                    end)
                end
            end
        end
    end)

    task.spawn(function()
        local PreloadObjects = {}
        local Assets = {BackgroundId, MobileIconId}
        for _, Item in pairs(Items) do
            table.insert(Assets, Item.Image)
        end
        for _, AssetId in ipairs(Assets) do
            local Image = Instance.new("ImageLabel")
            Image.Image = AssetId
            table.insert(PreloadObjects, Image)
        end
        pcall(function()
            ContentProvider:PreloadAsync(PreloadObjects)
        end)
        for _, Object in ipairs(PreloadObjects) do Object:Destroy() end
    end)
end)

task.spawn(function()
    local WorkspaceService = game:GetService("Workspace")
    local CurrentRooms = WorkspaceService:WaitForChild("CurrentRooms")

    local function loadTemplate(assetId)
        local ok, objects = pcall(function()
            return game:GetObjects("rbxassetid://" .. assetId)
        end)

        if not ok or not objects or #objects == 0 then
            return nil
        end

        local template = objects[1]
        template.Parent = nil
        return template
    end

    local LightTemplate = loadTemplate("115669442831464")
    local WindowTemplate = loadTemplate("88364164011150")
    local TallWindowTemplate = loadTemplate("126414024738813")
    local ChandelierTemplate = loadTemplate("137882841439230")

    local SpawnedLight = {}
    local SpawnedWindow = {}
    local SpawnedTallWindow = {}
    local SpawnedChandelier = {}

    local function getCFrame(object)
        if not object then
            return nil
        end

        if object:IsA("Attachment") then
            return object.WorldCFrame
        end

        if object:IsA("BasePart") then
            return object.CFrame
        end

        if object:IsA("Model") then
            return object:GetPivot()
        end

        local model = object:FindFirstChildWhichIsA("Model", true)

        if model then
            return model:GetPivot()
        end

        local part = object:FindFirstChildWhichIsA("BasePart", true)

        if part then
            return part.CFrame
        end

        return nil
    end

    local function moveObject(object, targetCFrame)
        if not object or not targetCFrame then
            return false
        end

        if object:IsA("Model") then
            object:PivotTo(targetCFrame)
            return true
        end

        if object:IsA("BasePart") then
            object.CFrame = targetCFrame
            return true
        end

        local parts = {}

        for _, descendant in ipairs(object:GetDescendants()) do
            if descendant:IsA("BasePart") then
                table.insert(parts, descendant)
            end
        end

        if #parts == 0 then
            return false
        end

        local root = parts[1]
        local rootCFrame = root.CFrame
        local offsets = {}

        for _, part in ipairs(parts) do
            offsets[part] = rootCFrame:ToObjectSpace(part.CFrame)
        end

        for part, offset in pairs(offsets) do
            part.CFrame = targetCFrame * offset
        end

        return true
    end

    local function getDirectRoom(instance)
        local current = instance

        while current and current ~= CurrentRooms do
            if current.Parent == CurrentRooms then
                return current
            end
            current = current.Parent
        end

        return nil
    end

    local function isValidLightFixture(lightFixture)
        if not lightFixture:IsA("BasePart") or lightFixture.Name ~= "LightFixture" then
            return false
        end

        local lightStand = lightFixture.Parent
        local lightFixtures = lightStand and lightStand.Parent
        local assets = lightFixtures and lightFixtures.Parent
        local room = assets and assets.Parent

        return lightStand ~= nil
            and lightStand.Name == "LightStand"
            and lightFixtures ~= nil
            and lightFixtures.Name == "Light_Fixtures"
            and assets ~= nil
            and assets.Name == "Assets"
            and room ~= nil
            and room.Parent == CurrentRooms
    end

    local function isValidWindow(window)
        if window.Name ~= "Window" then
            return false
        end

        local parent = window.Parent

        if not parent then
            return false
        end

        if parent.Name == "Assets" then
            local room = parent.Parent
            return room ~= nil and room.Parent == CurrentRooms
        end

        if parent.Name == "Windows" then
            local assets = parent.Parent
            local room = assets and assets.Parent
            return assets ~= nil
                and assets.Name == "Assets"
                and room ~= nil
                and room.Parent == CurrentRooms
        end

        return false
    end

    local function isValidTallWindow(windowTall)
        if windowTall.Name ~= "Window_Tall" then
            return false
        end

        local parent = windowTall.Parent

        if not parent then
            return false
        end

        if parent.Name == "Windowed" then
            local room = parent.Parent
            return room ~= nil and room.Parent == CurrentRooms
        end

        if parent.Name == "Assets" then
            local room = parent.Parent
            return room ~= nil and room.Parent == CurrentRooms
        end

        if parent.Name == "Windows" then
            local assets = parent.Parent
            local room = assets and assets.Parent
            return assets ~= nil
                and assets.Name == "Assets"
                and room ~= nil
                and room.Parent == CurrentRooms
        end

        return false
    end

    local function isValidChandelier(chandelier)
        if chandelier.Name ~= "Chandelier" then
            return false
        end

        local parent = chandelier.Parent

        if not parent then
            return false
        end

        if parent.Name == "Assets" then
            local room = parent.Parent
            return room ~= nil and room.Parent == CurrentRooms
        end

        if parent.Name == "Light_Fixtures" then
            local assets = parent.Parent
            local room = assets and assets.Parent
            return assets ~= nil
                and assets.Name == "Assets"
                and room ~= nil
                and room.Parent == CurrentRooms
        end

        return false
    end

    local function cleanupSpawn(map, target)
        local spawned = map[target]

        if typeof(spawned) == "Instance" and spawned.Parent then
            spawned:Destroy()
        end

        map[target] = nil
    end

    local function spawnForTarget(target, template, map, validFunction, name, cframeTarget, parentTarget)
        if not template then
            return
        end

        local existing = map[target]

        if existing then
            if existing == true then
                return
            end

            if typeof(existing) == "Instance" and existing.Parent then
                return
            end

            map[target] = nil
        end

        if not target or not target.Parent or not target:IsDescendantOf(CurrentRooms) then
            return
        end

        if not validFunction(target) then
            return
        end

        local positionTarget = cframeTarget and cframeTarget(target) or target

        if not positionTarget then
            return
        end

        local targetCFrame = getCFrame(positionTarget)

        if not targetCFrame then
            return
        end

        map[target] = true

        local clone = template:Clone()
        clone.Name = name
        clone.Parent = parentTarget and parentTarget(target) or target.Parent

        if not moveObject(clone, targetCFrame) then
            clone:Destroy()
            map[target] = nil
            return
        end

        map[target] = clone

        target.AncestryChanged:Connect(function()
            if not target:IsDescendantOf(CurrentRooms) then
                cleanupSpawn(map, target)
            end
        end)
    end

    local function spawnLight(lightFixture)
        spawnForTarget(
            lightFixture,
            LightTemplate,
            SpawnedLight,
            isValidLightFixture,
            "LoadedLight_New",
            function(target)
                return target:FindFirstChild("Neon")
            end,
            function(target)
                return target
            end
        )
    end

    local function spawnWindow(window)
        spawnForTarget(
            window,
            WindowTemplate,
            SpawnedWindow,
            isValidWindow,
            "LoadedWindow_88364164011150"
        )
    end

    local function spawnTallWindow(windowTall)
        spawnForTarget(
            windowTall,
            TallWindowTemplate,
            SpawnedTallWindow,
            isValidTallWindow,
            "LoadedWindowTall_126414024738813"
        )
    end

    local function spawnChandelier(chandelier)
        spawnForTarget(
            chandelier,
            ChandelierTemplate,
            SpawnedChandelier,
            isValidChandelier,
            "LoadedChandelier_New"
        )
    end

    local function checkInstance(instance)
        if not instance or not instance.Parent then
            return
        end

        if instance.Name == "LightFixture" and instance:IsA("BasePart") then
            task.defer(spawnLight, instance)
            return
        end

        if instance.Name == "Neon" then
            local lightFixture = instance.Parent

            if lightFixture and lightFixture.Name == "LightFixture" and lightFixture:IsA("BasePart") then
                task.defer(spawnLight, lightFixture)
            end

            return
        end

        if instance.Name == "Window" then
            task.defer(spawnWindow, instance)
            return
        end

        if instance.Name == "Window_Tall" then
            task.defer(spawnTallWindow, instance)
            return
        end

        if instance.Name == "Chandelier" then
            task.defer(spawnChandelier, instance)
        end
    end

    local function scanRoom(room)
        if not room or room.Parent ~= CurrentRooms then
            return
        end

        for _, instance in ipairs(room:GetDescendants()) do
            checkInstance(instance)
        end
    end

    for _, room in ipairs(CurrentRooms:GetChildren()) do
        task.spawn(scanRoom, room)
    end

    CurrentRooms.ChildAdded:Connect(function(room)
        task.defer(scanRoom, room)
    end)

    CurrentRooms.DescendantAdded:Connect(function(instance)
        checkInstance(instance)
    end)
end)

local player = game.Players.LocalPlayer
local runService = game:GetService("RunService")
local workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local soundId = 73668768200808
local function setupDeathSound(char)
    local hum = char:WaitForChild("Humanoid")
    hum.Died:Connect(function()
        local sound = Instance.new("Sound", workspace)
        sound.SoundId = "rbxassetid://" .. soundId
        sound.Volume = 0.1
        sound:Play()
        sound.Ended:Wait()
        sound:Destroy()
    end)
end
setupDeathSound(player.Character or player.CharacterAdded:Wait())
player.CharacterAdded:Connect(setupDeathSound)

local function removeScreechFromEntities()
    local Entities = ReplicatedStorage:FindFirstChild("Entities")
    if not Entities then
        return
    end
    
    local screechInstances = {}
    
    for _, child in ipairs(Entities:GetChildren()) do
        if child.Name == "Screech" then
            table.insert(screechInstances, child)
        end
    end
    
    for _, screech in ipairs(screechInstances) do
        screech:Destroy()
    end
end

removeScreechFromEntities()

local Entities = ReplicatedStorage:FindFirstChild("Entities") or Instance.new("Folder")
Entities.Name = "Entities"
Entities.Parent = ReplicatedStorage

local MODEL_ID = 118003122248349
local model = game:GetObjects("rbxassetid://" .. MODEL_ID)[1]
model.Parent = Entities

game.ReplicatedStorage.GameData.LatestRoom.Changed:Wait()
task.spawn(function()
    local playerGui = game.Players.LocalPlayer.PlayerGui
    local mainUI = playerGui:WaitForChild("MainUI")

    local image = Instance.new("ImageLabel")
    image.Name = "HardCoreImage"
    image.BackgroundTransparency = 1
    image.Image = "rbxassetid://96795082386229"
    image.ImageTransparency = 1
    image.AnchorPoint = Vector2.new(0.5, 0)
    image.Position = UDim2.new(0.5, 0, 0, 20)
    image.Size = UDim2.new(0, 650, 0, 220)
    image.ScaleType = Enum.ScaleType.Fit
    image.ZIndex = 100
    image.Parent = mainUI

    pcall(function()
        game:GetService("ContentProvider"):PreloadAsync({image})
    end)

    local TweenService = game:GetService("TweenService")

    local fadeIn = TweenService:Create(
        image,
        TweenInfo.new(0.5, Enum.EasingStyle.Linear),
        {ImageTransparency = 0}
    )
    fadeIn:Play()
    fadeIn.Completed:Wait()

    task.wait(5)

    local fadeOut = TweenService:Create(
        image,
        TweenInfo.new(1, Enum.EasingStyle.Linear),
        {ImageTransparency = 1}
    )
    fadeOut:Play()
    fadeOut.Completed:Wait()

    image:Destroy()
end)

task.spawn(function()
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")

    local REPLACEMENT_CONFIG = {
        ["tipjar"] = {assetId = 82962070519273},
        ["gweensoda"] = {assetId = 123708207888191},
        ["shakelight"] = {assetId = 71349337541000}
    }

    local CHECK_INTERVAL = 0.3
    local trackedTargets = {}

    local function loadAssetLocally(assetId)
        local success, result = pcall(function()
            return game:GetObjects("rbxassetid://" .. assetId)[1]
        end)
        if success and result then
            return result:Clone()
        end
        return nil
    end

    local function disableModelCollision(model)
        for _, part in ipairs(model:GetDescendants()) do
            if part:IsA("BasePart") or part:IsA("MeshPart") then
                part.CanCollide = false
                part.CanTouch = false
                part.CanQuery = false
            end
        end
    end

    local function hideTarget(target)
        if target:IsA("BasePart") or target:IsA("MeshPart") then
            if not trackedTargets[target] then
                trackedTargets[target] = {originalTransparency = target.Transparency}
            end
            target.Transparency = 1
            if target:IsA("Tool") and target:FindFirstChild("Handle") then
                local handle = target.Handle
                if not trackedTargets[target].handleTransparency then
                    trackedTargets[target].handleTransparency = handle.Transparency
                end
                handle.Transparency = 1
            end
        elseif target:IsA("Model") then
            if not trackedTargets[target] then
                trackedTargets[target] = {originalParts = {}}
            end
            for _, part in ipairs(target:GetDescendants()) do
                if part:IsA("BasePart") or part:IsA("MeshPart") then
                    trackedTargets[target].originalParts[part] = part.Transparency
                    part.Transparency = 1
                end
            end
        end
    end

    local function restoreTarget(target)
        local data = trackedTargets[target]
        if not data then return end
        if target:IsA("BasePart") or target:IsA("MeshPart") then
            if data.originalTransparency then
                target.Transparency = data.originalTransparency
            end
            if target:IsA("Tool") and target:FindFirstChild("Handle") and data.handleTransparency then
                target.Handle.Transparency = data.handleTransparency
            end
        elseif target:IsA("Model") and data.originalParts then
            for part, transparency in pairs(data.originalParts) do
                if part and part.Parent then
                    part.Transparency = transparency
                end
            end
        end
    end

    local function getItemConfig(itemName)
        local nameLower = itemName:lower()
        return REPLACEMENT_CONFIG[nameLower]
    end

    local function findTargetsInWorkspace()
        local targets = {}
        
        for _, item in ipairs(workspace:GetChildren()) do
            local nameLower = item.Name:lower()
            local config = getItemConfig(nameLower)
            
            if item:IsA("Model") and config and item.Name ~= "Drops" then
                table.insert(targets, {target = item, config = config})
            end
            
            if item:IsA("Tool") and config then
                table.insert(targets, {target = item, config = config})
            end
            
            if (item:IsA("BasePart") or item:IsA("MeshPart")) and config then
                table.insert(targets, {target = item, config = config})
            end
            
            if item:IsA("Model") and item.Name ~= "Drops" then
                for _, child in ipairs(item:GetDescendants()) do
                    local childNameLower = child.Name:lower()
                    local childConfig = getItemConfig(childNameLower)
                    
                    if child:IsA("Model") and childConfig then
                        table.insert(targets, {target = child, config = childConfig})
                    end
                    
                    if child:IsA("Tool") and childConfig then
                        table.insert(targets, {target = child, config = childConfig})
                    end
                    
                    if (child:IsA("BasePart") or child:IsA("MeshPart")) and childConfig then
                        table.insert(targets, {target = child, config = childConfig})
                    end
                end
            end
        end
        
        return targets
    end

    local function getTargetCFrame(target)
        if target:IsA("BasePart") or target:IsA("MeshPart") then
            return target.CFrame
        elseif target:IsA("Tool") and target:FindFirstChild("Handle") then
            return target.Handle.CFrame
        elseif target:IsA("Model") then
            if target.PrimaryPart then
                return target:GetPivot()
            elseif target:FindFirstChildWhichIsA("BasePart") then
                return target:FindFirstChildWhichIsA("BasePart").CFrame
            end
        end
        return nil
    end

    local function createFollowEffect(target, assetId)
        local effectModel = loadAssetLocally(assetId)
        if not effectModel then return nil end
        effectModel.Name = "FollowEffect"
        effectModel.Parent = workspace
        
        disableModelCollision(effectModel)
        
        if not effectModel.PrimaryPart then
            if effectModel:FindFirstChildWhichIsA("BasePart") then
                effectModel.PrimaryPart = effectModel:FindFirstChildWhichIsA("BasePart")
            else
                effectModel:Destroy()
                return nil
            end
        end
        
        local targetCFrame = getTargetCFrame(target)
        if targetCFrame then

            if assetId == 128089163384066 then
                targetCFrame = targetCFrame + Vector3.new(0, 3.0, 0)
            end
            effectModel:PivotTo(targetCFrame)
        end
        return effectModel
    end

    local function updateEffectPosition(data, target)
        if not data.effect or not data.effect.Parent or not target or not target.Parent then
            return false
        end
        local targetCFrame = getTargetCFrame(target)
        if not targetCFrame then
            return false
        end

        if data.config and data.config.assetId == 128089163384066 then
            targetCFrame = targetCFrame + Vector3.new(-1, 3.5, 1)
        end
        
        data.effect:PivotTo(targetCFrame)
        return true
    end

    local function startTrackingTarget(target, config)
        if trackedTargets[target] then return trackedTargets[target] end
        
        local effectModel = createFollowEffect(target, config.assetId)
        if not effectModel then return end
        
        hideTarget(target)
        
        trackedTargets[target] = {
            effect = effectModel, 
            target = target,
            config = config
        }
        
        local data = trackedTargets[target]
        data.connection = RunService.RenderStepped:Connect(function()
            if not updateEffectPosition(data, target) then
                if data.connection then
                    data.connection:Disconnect()
                end
                if data.effect and data.effect.Parent then
                    data.effect:Destroy()
                end
                trackedTargets[target] = nil
            end
        end)
        
        return trackedTargets[target]
    end

    local function stopTrackingTarget(target, restoreVisibility)
        local data = trackedTargets[target]
        if not data then return end
        
        if restoreVisibility then
            restoreTarget(target)
        end
        
        if data.effect and data.effect.Parent then
            data.effect:Destroy()
        end
        
        if data.connection then
            data.connection:Disconnect()
        end
        
        trackedTargets[target] = nil
    end

    local function cleanupDestroyedTargets()
        for target, data in pairs(trackedTargets) do
            if not target or not target.Parent then
                if data.effect and data.effect.Parent then
                    data.effect:Destroy()
                end
                if data.connection then
                    data.connection:Disconnect()
                end
                trackedTargets[target] = nil
            end
        end
    end

    local function findAllTargets()
        local targets = {}
        
        local workspaceTargets = findTargetsInWorkspace()
        for _, targetData in ipairs(workspaceTargets) do
            table.insert(targets, targetData)
        end
        
        local dropsFolder = workspace:FindFirstChild("Drops")
        if dropsFolder then
            for _, item in ipairs(dropsFolder:GetChildren()) do
                if item:IsA("Model") then
                    local config = getItemConfig(item.Name)
                    if config then
                        table.insert(targets, {target = item, config = config})
                    end
                end
            end
        end
        
        return targets
    end

    local function startDetection()
        local lastCheckTime = 0
        while true do
            local currentTime = tick()
            if currentTime - lastCheckTime >= CHECK_INTERVAL then
                lastCheckTime = currentTime
                cleanupDestroyedTargets()
                local allTargets = findAllTargets()
                for _, targetData in ipairs(allTargets) do
                    if not trackedTargets[targetData.target] then
                        startTrackingTarget(targetData.target, targetData.config)
                    end
                end
                for target, data in pairs(trackedTargets) do
                    if target and target.Parent then
                        local isValid = false
                        local parent = target.Parent
                        while parent do
                            if parent == workspace then
                                isValid = true
                                break
                            elseif parent.Name == "Drops" and parent.Parent == workspace then
                                isValid = true
                                break
                            elseif parent:IsA("Model") and parent.Parent == workspace then
                                isValid = true
                                break
                            end
                            parent = parent.Parent
                        end
                        if not isValid then
                            stopTrackingTarget(target, true)
                        end
                    end
                end
            end
            RunService.Heartbeat:Wait()
        end
    end

    local function initialize()
        task.spawn(startDetection)
    end

    local function cleanup()
        for target, _ in pairs(trackedTargets) do
            stopTrackingTarget(target, true)
        end
        trackedTargets = {}
    end

    local function setupPlayerEvents()
        local player = Players.LocalPlayer
        if player then
            player:GetPropertyChangedSignal("Character"):Connect(function()
                cleanupDestroyedTargets()
            end)
            player.AncestryChanged:Connect(function(_, parent)
                if not parent then
                    cleanup()
                end
            end)
        end
    end

    initialize()
    setupPlayerEvents()
end)