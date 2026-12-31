-- StarterPlayerScripts.QuaternityClient.UI.Theme (ModuleScript)
-- Colours, fonts and small builders shared by every screen.

local Players = game:GetService("Players")

local Theme = {
	Ink = Color3.fromRGB(12, 12, 18),
	Panel = Color3.fromRGB(24, 24, 34),
	Raised = Color3.fromRGB(40, 40, 54),
	Text = Color3.fromRGB(245, 245, 250),
	Muted = Color3.fromRGB(165, 165, 185),
	Danger = Color3.fromRGB(240, 85, 85),
	Display = Enum.Font.GothamBlack,
	Bold = Enum.Font.GothamBold,
	Body = Enum.Font.GothamMedium,
}

-- Theme.make("Frame", { Size = ... }, { children })
function Theme.make(className, props, children)
	local instance = Instance.new(className)
	if instance:IsA("GuiObject") then
		instance.BorderSizePixel = 0
	end
	if instance:IsA("GuiButton") then
		instance.AutoButtonColor = true
	end
	for key, value in pairs(props or {}) do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = instance
	end
	if props and props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

function Theme.screen(name, order)
	return Theme.make("ScreenGui", {
		Name = name,
		DisplayOrder = order,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
end

function Theme.text(props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Theme.Body
	props.TextColor3 = props.TextColor3 or Theme.Text
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return Theme.make("TextLabel", props)
end

function Theme.button(props, onActivated)
	props.Font = props.Font or Theme.Bold
	props.TextColor3 = props.TextColor3 or Theme.Text
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.Raised
	local button = Theme.make("TextButton", props, { Theme.corner(6) })
	button.Activated:Connect(onActivated)
	return button
end

function Theme.corner(radius)
	return Theme.make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

-- Layouts are drawn for a 1280x720 window. This shrinks or grows one to fit.
-- Use it on fixed-size containers, not on full-screen backgrounds. minScale keeps
-- small widgets readable on phones.
function Theme.fit(container, minScale)
	local scale = Theme.make("UIScale", { Parent = container })
	local function update()
		local view = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.clamp(math.min(view.X / 1280, view.Y / 640), minScale or 0.45, 1.6)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	update()
	return container
end

return Theme
