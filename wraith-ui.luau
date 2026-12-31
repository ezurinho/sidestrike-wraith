-- Wraith UI: hand-made panel for Sidestrike Wraith.
--
-- Look: a printed match sheet. Cream paper, black ink, thin rules and one
-- accent block. Sharp corners, no glass, no gradients, no icon font.
-- The type does the work: Oswald for headings, Roboto Mono for data,
-- Special Elite for the brand mark.
--
-- API is the same shape the panel code already calls:
--   WraithUI:AddTheme / SetTheme / Notify / CreateWindow
--   Window: Tab, Tag, Dialog, SetUIScale, Open, Close, OnOpen, OnClose, Closed
--   Tab: Section, Paragraph, Button, Toggle, Slider, Dropdown, Keybind, ProgressBar

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

-- TweenService is optional: the mount tests run without it and fall back to
-- setting the end state right away.
local TweenService = nil
pcall(function()
	TweenService = game:GetService("TweenService")
end)

local WraithUI = {}

local F_HEAD = Enum.Font.Oswald
local F_DATA = Enum.Font.RobotoMono
local F_MARK = Enum.Font.SpecialElite

local PALETTE = {
	Paper = "#F3EEE3",
	Card = "#FBF8F0",
	Ink = "#191712",
	Soft = "#6C6557",
	Rule = "#CFC5B0",
	Accent = "#FF5A1F",
	Good = "#1F8A4C",
	Bad = "#C63A1F",
}

local THEMES = { Sheet = {} }
local CURRENT = "Sheet"
for k, v in pairs(PALETTE) do
	THEMES.Sheet[k] = Color3.fromHex(v)
end

local REPAINT = {}
local function repaint()
	for i = 1, #REPAINT do
		pcall(REPAINT[i])
	end
end

local function col(name)
	local t = THEMES[CURRENT] or THEMES.Sheet
	return t[name] or THEMES.Sheet[name] or Color3.new(0, 0, 0)
end

-- a color moved toward ink: accent stays readable as text on paper
local function toward(c, a)
	local ink = col("Ink")
	return Color3.new(c.R + (ink.R - c.R) * a, c.G + (ink.G - c.G) * a, c.B + (ink.B - c.B) * a)
end

local function accentInk()
	return toward(col("Accent"), 0.45)
end

-- bind a property to a palette token; SetTheme repaints every binding
local function paint(inst, prop, token)
	local function apply()
		inst[prop] = col(token)
	end
	apply()
	REPAINT[#REPAINT + 1] = apply
	return inst
end

local function paintAccent(inst, prop)
	local function apply()
		inst[prop] = accentInk()
	end
	apply()
	REPAINT[#REPAINT + 1] = apply
	return inst
end

local function tween(inst, secs, props)
	if TweenService and TweenInfo and type(TweenService.Create) == "function" then
		local ok = pcall(function()
			local info = TweenInfo.new(secs, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(inst, info, props):Play()
		end)
		if ok then
			return
		end
	end
	for k, v in pairs(props) do
		inst[k] = v
	end
end

local function mk(class, parent, props)
	local o = Instance.new(class)
	if props then
		for k, v in pairs(props) do
			o[k] = v
		end
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function txt(parent, props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.BorderSizePixel = 0
	props.Text = props.Text or ""
	return mk("TextLabel", parent, props)
end

-- H O M E: wide tracking by hand (Roblox has no letter spacing)
local function track(s)
	s = string.upper(tostring(s or ""))
	if #s <= 1 then
		return s
	end
	local out = {}
	for i = 1, #s do
		out[i] = string.sub(s, i, i)
	end
	return table.concat(out, " ")
end

local function stack(parent, pad, gap)
	local lay = mk("UIListLayout", parent, {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, gap or 6),
	})
	if pad and pad > 0 then
		mk("UIPadding", parent, {
			PaddingLeft = UDim.new(0, pad),
			PaddingRight = UDim.new(0, pad),
			PaddingTop = UDim.new(0, pad),
			PaddingBottom = UDim.new(0, pad),
		})
	end
	return lay
end

local function rule(parent, order)
	return mk("Frame", parent, {
		Name = "Rule",
		LayoutOrder = order or 0,
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = col("Rule"),
		BorderSizePixel = 0,
	})
end

local WindowMT = {}
WindowMT.__index = WindowMT
local TabMT = {}
TabMT.__index = TabMT
local ElMT = {}
ElMT.__index = ElMT

-- ======================= window =======================

local function playerGui()
	local ok, pg = pcall(function()
		return Players.LocalPlayer:WaitForChild("PlayerGui", 10)
	end)
	if ok then
		return pg
	end
	return nil
end

function WraithUI:AddTheme(t)
	if type(t) ~= "table" or type(t.Name) ~= "string" then
		return
	end
	local theme = {}
	for k, v in pairs(THEMES.Sheet) do
		theme[k] = v
	end
	for k, v in pairs(t) do
		if typeof(v) == "Color3" or (type(v) == "table" and v.R ~= nil and v.G ~= nil and v.B ~= nil) then
			theme[k] = v
		end
	end
	THEMES[t.Name] = theme
end

function WraithUI:SetTheme(name)
	if THEMES[name] then
		CURRENT = name
		repaint()
	end
end

function WraithUI:CreateWindow(opts)
	opts = opts or {}
	local win = setmetatable({}, WindowMT)
	win.Opts = opts
	win.Tabs = {}
	win.Closed = false
	win.Notifies = {}

	local size = opts.Size
	local w, h = 660, 560
	if type(size) == "table" then
		w = tonumber(size[2]) or w
		h = tonumber(size[4]) or h
	end
	win.W, win.H = w, h

	local sg = mk("ScreenGui", nil, {
		Name = "SidestrikeWraithPanel",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 999,
	})
	win.Gui = sg
	sg.Parent = playerGui()

	-- hard offset shadow, like a sheet dropped on the desk
	local shadow = mk("Frame", sg, {
		Name = "SheetShadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 5, 0.5, 5),
		Size = UDim2.new(0, w, 0, h),
		BackgroundColor3 = col("Ink"),
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		ZIndex = 1,
	})
	win.Shadow = shadow

	local root = mk("Frame", sg, {
		Name = "Sheet",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, w, 0, h),
		BackgroundColor3 = col("Paper"),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 2,
	})
	win.Root = root
	paint(root, "BackgroundColor3", "Paper")
	local edge = mk("UIStroke", root, {
		Color = col("Ink"),
		Thickness = 1,
		Transparency = 0.25,
	})
	paint(edge, "Color", "Ink")

	local uiScale = mk("UIScale", root, { Scale = 1 })
	win.Scale = uiScale

	-- crop marks at the four corners: small ink ticks like a printed sheet
	local function cropMark(x, y, dirX, dirY)
		local hbar = mk("Frame", root, {
			Name = "Crop",
			Position = UDim2.new(0, dirX > 0 and x or (x - 7), 0, y),
			Size = UDim2.new(0, 8, 0, 1),
			BackgroundColor3 = col("Ink"),
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			ZIndex = 6,
		})
		paint(hbar, "BackgroundColor3", "Ink")
		local vbar = mk("Frame", root, {
			Name = "Crop",
			Position = UDim2.new(0, x, 0, dirY > 0 and y or (y - 7)),
			Size = UDim2.new(0, 1, 0, 8),
			BackgroundColor3 = col("Ink"),
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			ZIndex = 6,
		})
		paint(vbar, "BackgroundColor3", "Ink")
	end
	cropMark(4, 4, 1, 1)
	cropMark(w - 5, 4, -1, 1)
	cropMark(4, h - 5, 1, -1)
	cropMark(w - 5, h - 5, -1, -1)

	-- ledger margin: one hairline down the left side of the page
	local ledger = mk("Frame", root, {
		Name = "Ledger",
		Position = UDim2.new(0, 8, 0, 86),
		Size = UDim2.new(0, 1, 1, -114),
		BackgroundColor3 = col("Rule"),
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	paint(ledger, "BackgroundColor3", "Rule")

	-- top bar: brand, title, tag, window buttons
	local top = mk("Frame", root, {
		Name = "Top",
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	win.Top = top
	local mark = mk("Frame", top, {
		Name = "Mark",
		Position = UDim2.new(0, 14, 0, 10),
		Size = UDim2.new(0, 26, 0, 26),
		BackgroundColor3 = col("Ink"),
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	paint(mark, "BackgroundColor3", "Ink")
	local markBar = mk("Frame", mark, {
		Name = "MarkBar",
		Position = UDim2.new(0, 0, 1, -2),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = col("Accent"),
		BorderSizePixel = 0,
		ZIndex = 6,
	})
	paint(markBar, "BackgroundColor3", "Accent")
	local markTxt = txt(mark, {
		Size = UDim2.new(1, 0, 1, -2),
		Text = "W",
		Font = F_MARK,
		TextSize = 17,
		TextColor3 = col("Paper"),
		ZIndex = 5,
	})
	paint(markTxt, "TextColor3", "Paper")

	local title = txt(top, {
		Name = "Title",
		Position = UDim2.new(0, 48, 0, 10),
		Size = UDim2.new(0, 260, 0, 18),
		Text = track(opts.Title or "Wraith UI"),
		Font = F_HEAD,
		TextSize = 17,
		TextColor3 = col("Ink"),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
	})
	paint(title, "TextColor3", "Ink")
	local author = txt(top, {
		Name = "Author",
		Position = UDim2.new(0, 48, 0, 28),
		Size = UDim2.new(0, 260, 0, 12),
		Text = tostring(opts.Author or ""),
		Font = F_DATA,
		TextSize = 10,
		TextColor3 = col("Soft"),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
	})
	paint(author, "TextColor3", "Soft")

	local tagChip = txt(top, {
		Name = "Tag",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -78, 0, 15),
		Size = UDim2.new(0, 0, 0, 18),
		Text = "",
		Font = F_DATA,
		TextSize = 10,
		TextColor3 = col("Paper"),
		BackgroundTransparency = 0,
		BackgroundColor3 = col("Ink"),
		Visible = false,
		ZIndex = 4,
	})
	win.TagChip = tagChip
	local tagBar = mk("Frame", tagChip, {
		Name = "TagBar",
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(0, 2, 1, 0),
		BackgroundColor3 = col("Accent"),
		BorderSizePixel = 0,
		ZIndex = 5,
	})
	paint(tagBar, "BackgroundColor3", "Accent")

	local function winBtn(sym, x)
		local b = mk("TextButton", top, {
			Name = "Win" .. sym,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, x, 0, 11),
			Size = UDim2.new(0, 24, 0, 24),
			BackgroundTransparency = 1,
			BackgroundColor3 = col("Ink"),
			Text = sym,
			Font = F_HEAD,
			TextSize = 18,
			TextColor3 = col("Soft"),
			AutoButtonColor = false,
			ZIndex = 4,
		})
		b.MouseEnter:Connect(function()
			b.BackgroundTransparency = 0
			b.BackgroundColor3 = col("Ink")
			b.TextColor3 = col("Paper")
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundTransparency = 1
			b.TextColor3 = col("Soft")
		end)
		return b
	end
	local minBtn = winBtn("–", -40)
	local closeBtn = winBtn("×", -12)
	win.MinBtn = minBtn
	win.CloseBtn = closeBtn

	local topRule = mk("Frame", root, {
		Name = "TopRule",
		Position = UDim2.new(0, 0, 0, 45),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = col("Rule"),
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	paint(topRule, "BackgroundColor3", "Rule")

	-- tab strip: the index of the sheet
	local strip = mk("Frame", root, {
		Name = "Tabs",
		Position = UDim2.new(0, 0, 0, 46),
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	win.Strip = strip
	local stripRule = mk("Frame", root, {
		Name = "StripRule",
		Position = UDim2.new(0, 0, 0, 79),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = col("Rule"),
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	paint(stripRule, "BackgroundColor3", "Rule")

	-- body: one scrolling page per tab
	local body = mk("ScrollingFrame", root, {
		Name = "Body",
		Position = UDim2.new(0, 0, 0, 80),
		Size = UDim2.new(1, 0, 1, -104),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = col("Rule"),
		ClipsDescendants = true,
		ZIndex = 3,
	})
	win.Body = body

	local foot = mk("Frame", root, {
		Name = "Foot",
		Position = UDim2.new(0, 14, 1, -22),
		Size = UDim2.new(1, -28, 0, 14),
		BackgroundTransparency = 1,
		ZIndex = 3,
	})
	local footTxt = txt(foot, {
		Size = UDim2.new(0.5, 0, 1, 0),
		Text = "WRAITH  ·  MATCH SHEET  ·  " .. string.upper(tostring(opts.Folder or "SidestrikeWraith")),
		Font = F_DATA,
		TextSize = 9,
		TextColor3 = col("Soft"),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
	})
	paint(footTxt, "TextColor3", "Soft")
	local footPage = txt(foot, {
		Name = "FootPage",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0.5, 0, 1, 0),
		Text = "",
		Font = F_DATA,
		TextSize = 9,
		TextColor3 = col("Soft"),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 4,
	})
	paint(footPage, "TextColor3", "Soft")
	win.FootPage = footPage

	local function paintTabs()
		for n = 1, #win.Tabs do
			local tb = win.Tabs[n]
			local on = n == win.Selected
			tb.Btn.BackgroundColor3 = col("Ink")
			tb.Btn.BackgroundTransparency = on and 0 or 1
			tb.Label.TextColor3 = on and col("Paper") or (tb.Hover and col("Ink") or col("Soft"))
			tb.Num.TextColor3 = on and col("Accent") or (tb.Hover and col("Ink") or col("Soft"))
		end
	end
	win.PaintTabs = paintTabs
	REPAINT[#REPAINT + 1] = paintTabs

	-- drag by the top bar
	local dragStart, dragPos, dragging = nil, nil, false
	top.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			dragPos = root.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			root.Position = UDim2.new(dragPos.X.Scale, dragPos.X.Offset + d.X, dragPos.Y.Scale, dragPos.Y.Offset + d.Y)
			shadow.Position = UDim2.new(0.5, root.Position.X.Offset + 5, 0.5, root.Position.Y.Offset + 5)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	local function hide()
		win.Closed = true
		root.Visible = false
		shadow.Visible = false
		if win.onClose then
			pcall(win.onClose)
		end
	end
	win.Hide = hide
	minBtn.MouseButton1Click:Connect(hide)
	closeBtn.MouseButton1Click:Connect(hide)

	return win
end

function WindowMT:Open()
	if not self.Closed then
		return
	end
	self.Closed = false
	self.Root.Visible = true
	self.Shadow.Visible = true
	if self.onOpen then
		pcall(self.onOpen)
	end
end

function WindowMT:Close()
	if self.Closed then
		return
	end
	self.Hide()
end

function WindowMT:OnClose(fn)
	self.onClose = fn
end

function WindowMT:OnOpen(fn)
	self.onOpen = fn
end

function WindowMT:SetUIScale(s)
	self.Scale.Scale = tonumber(s) or 1
end

function WindowMT:Tag(t)
	if type(t) ~= "table" then
		return
	end
	local chip = self.TagChip
	local text = track(t.Title or "")
	chip.Text = " " .. text .. " "
	chip.Size = UDim2.new(0, 18 + #text * 8, 0, 18)
	chip.Visible = text ~= ""
	chip.TextColor3 = col("Paper")
	chip.BackgroundColor3 = col("Ink")
end

function WindowMT:Tab(t)
	t = t or {}
	local tab = setmetatable({}, TabMT)
	tab.Win = self
	tab.Title = tostring(t.Title or "Tab")
	tab.Desc = t.Desc
	tab.Elements = {}
	tab.Index = #self.Tabs + 1
	self.Tabs[tab.Index] = tab

	-- tabs sit side by side, each with a small sheet index number
	local x = 0
	for n = 1, tab.Index - 1 do
		x = x + (self.Tabs[n].W or 0)
	end
	local w = 40 + #string.upper(tab.Title) * 9
	tab.W = w
	local btn = mk("TextButton", self.Strip, {
		Name = "Tab" .. tab.Title,
		Position = UDim2.new(0, x, 0, 0),
		Size = UDim2.new(0, w, 0, 34),
		BackgroundTransparency = 1,
		BackgroundColor3 = col("Ink"),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 4,
	})
	local num = txt(btn, {
		Name = "Num",
		Position = UDim2.new(0, 8, 0, 0),
		Size = UDim2.new(0, 14, 1, 0),
		Text = string.format("%02d", tab.Index),
		Font = F_DATA,
		TextSize = 8,
		TextColor3 = col("Soft"),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5,
	})
	local label = txt(btn, {
		Name = "Label",
		Position = UDim2.new(0, 23, 0, 0),
		Size = UDim2.new(1, -28, 1, 0),
		Text = track(tab.Title),
		Font = F_HEAD,
		TextSize = 13,
		TextColor3 = col("Soft"),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5,
	})
	local bar = mk("Frame", btn, {
		Name = "Bar",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = col("Accent"),
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 6,
	})
	paint(bar, "BackgroundColor3", "Accent")
	tab.Btn = btn
	tab.Num = num
	tab.Label = label
	tab.Bar = bar
	tab.Hover = false

	btn.MouseEnter:Connect(function()
		tab.Hover = true
		if self.PaintTabs then
			self.PaintTabs()
		end
	end)
	btn.MouseLeave:Connect(function()
		tab.Hover = false
		if self.PaintTabs then
			self.PaintTabs()
		end
	end)

	local page = mk("Frame", self.Body, {
		Name = "Page" .. tab.Title,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 3,
	})
	stack(page, 0, 8)
	mk("UIPadding", page, {
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 14),
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 18),
	})
	tab.Page = page

	btn.MouseButton1Click:Connect(function()
		self:SelectTab(tab.Index)
	end)
	self:SelectTab(1)
	return tab
end

function WindowMT:SelectTab(i)
	if i < 1 or i > #self.Tabs then
		return
	end
	for n = 1, #self.Tabs do
		local tab = self.Tabs[n]
		local on = n == i
		tab.Page.Visible = on
		tab.Bar.Visible = on
	end
	self.Selected = i
	if self.PaintTabs then
		self.PaintTabs()
	end
	if self.Body then
		self.Body.CanvasPosition = Vector2.new(0, 0)
	end
	if self.FootPage then
		local tab = self.Tabs[i]
		local pageTxt = string.format("%02d / %02d", i, #self.Tabs)
		local desc = string.upper(tostring(tab.Desc or ""))
		if desc ~= "" then
			pageTxt = pageTxt .. "  ·  " .. desc
		end
		self.FootPage.Text = pageTxt
	end
end

function WindowMT:Dialog(o)
	o = o or {}
	local win = self
	local scrim = mk("Frame", win.Root, {
		Name = "Dialog",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = col("Ink"),
		BackgroundTransparency = 0.72,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 20,
	})
	local card = mk("Frame", scrim, {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 360, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = col("Card"),
		BorderSizePixel = 0,
		ZIndex = 21,
	})
	paint(card, "BackgroundColor3", "Card")
	local cardEdge = mk("UIStroke", card, { Color = col("Ink"), Thickness = 1, Transparency = 0.2 })
	paint(cardEdge, "Color", "Ink")
	local topBar = mk("Frame", card, {
		Name = "TopBar",
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = col("Accent"),
		BorderSizePixel = 0,
		ZIndex = 22,
	})
	paint(topBar, "BackgroundColor3", "Accent")
	stack(card, 16, 8)

	txt(card, {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 22),
		Text = track(o.Title or "Confirm"),
		Font = F_HEAD,
		TextSize = 16,
		TextColor3 = col("Ink"),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
	})
	txt(card, {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = tostring(o.Content or ""),
		Font = F_DATA,
		TextSize = 12,
		TextColor3 = col("Soft"),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 22,
	})

	local row = mk("Frame", card, {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		ZIndex = 22,
	})
	local dlg = { opts = o, Opened = false, Closed = false }

	local function mkBtn(title, x, primary)
		local b = mk("TextButton", row, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, x, 0, 0),
			Size = UDim2.new(0, 110, 0, 30),
			BackgroundColor3 = primary and col("Accent") or col("Card"),
			BorderSizePixel = 0,
			Text = track(title),
			Font = F_HEAD,
			TextSize = 12,
			TextColor3 = primary and col("Paper") or col("Ink"),
			AutoButtonColor = false,
			ZIndex = 23,
		})
		local st = mk("UIStroke", b, { Color = primary and col("Accent") or col("Ink"), Thickness = 1, Transparency = primary and 1 or 0.45 })
		b.MouseEnter:Connect(function()
			if primary then
				b.BackgroundTransparency = 0.12
			else
				b.BackgroundColor3 = col("Ink")
				b.TextColor3 = col("Paper")
			end
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundTransparency = 0
			if not primary then
				b.BackgroundColor3 = col("Card")
				b.TextColor3 = col("Ink")
			end
		end)
		b.MouseButton1Down:Connect(function()
			b.BackgroundTransparency = 0.25
		end)
		b.MouseButton1Up:Connect(function()
			b.BackgroundTransparency = 0
		end)
		return b, st
	end

	local buttons = type(o.Buttons) == "table" and o.Buttons or {}
	local x = 0
	for i = #buttons, 1, -1 do
		local spec = buttons[i]
		local primary = tostring(spec.Variant or "") == "Primary"
		local b = mkBtn(tostring(spec.Title or "OK"), x, primary)
		x = x - 118
		b.MouseButton1Click:Connect(function()
			if type(spec.Callback) == "function" then
				pcall(spec.Callback)
			end
		end)
	end

	function dlg:Open()
		self.Opened = true
		self.Closed = false
		scrim.Visible = true
		card.Position = UDim2.new(0.5, 0, 0.5, 8)
		tween(card, 0.14, { Position = UDim2.new(0.5, 0, 0.5, 0) })
	end
	function dlg:Close()
		self.Closed = true
		scrim.Visible = false
	end
	dlg.Frame = scrim
	return dlg
end

-- ======================= elements =======================

local function elBase(kind, tab, o, frame)
	o = o or {}
	local el = setmetatable({}, ElMT)
	el.__type = kind
	el.opts = o
	el.Value = o.Value
	el.Kind = kind
	el.Frame = frame
	el.Tab = tab
	frame.LayoutOrder = #tab.Elements + 1
	tab.Elements[#tab.Elements + 1] = el
	return el
end

function ElMT:Set(v, cb)
	self.Value = v
end

function ElMT:Select(v)
	self.Value = v
end

function ElMT:Refresh(values)
	if type(values) == "table" then
		self.opts.Values = values
	end
end

function ElMT:SetTitle(v)
	self.opts.Title = v
end

function ElMT:SetDesc(v)
	self.opts.Desc = v
end

function ElMT:GetValue()
	return self.Value
end

local function headRow(parent, o, order)
	-- title line: Oswald title on the left, optional value readout on the right
	local row = mk("Frame", parent, {
		Name = "Head",
		LayoutOrder = order or 1,
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		ZIndex = 4,
	})
	local title = txt(row, {
		Name = "Title",
		Size = UDim2.new(1, -84, 1, 0),
		Text = tostring(o.Title or ""),
		Font = F_HEAD,
		TextSize = 15,
		TextColor3 = col("Ink"),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 5,
	})
	paint(title, "TextColor3", "Ink")
	return row, title
end

local function descLabel(parent, o, order)
	local desc = txt(parent, {
		Name = "Desc",
		LayoutOrder = order or 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = tostring(o.Desc or ""),
		Font = F_DATA,
		TextSize = 12,
		TextColor3 = col("Soft"),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Visible = tostring(o.Desc or "") ~= "",
		ZIndex = 4,
	})
	paint(desc, "TextColor3", "Soft")
	return desc
end

function TabMT:Section(o)
	o = o or {}
	local frame = mk("Frame", self.Page, {
		Name = "Section" .. tostring(o.Title or ""),
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		ZIndex = 3,
	})
	local el = elBase("Section", self, o, frame)
	local sq = mk("Frame", frame, {
		Name = "Mark",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(0, 4, 0, 4),
		BackgroundColor3 = col("Accent"),
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	paint(sq, "BackgroundColor3", "Accent")
	local lab = txt(frame, {
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = track(o.Title or ""),
		Font = F_HEAD,
		TextSize = 11,
		TextColor3 = col("Soft"),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
	})
	paint(lab, "TextColor3", "Soft")
	local lx = #string.upper(tostring(o.Title or "")) * 12 + 24
	local line = mk("Frame", frame, {
		Name = "Line",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, lx, 0.5, 0),
		Size = UDim2.new(1, -lx, 0, 1),
		BackgroundColor3 = col("Rule"),
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	paint(line, "BackgroundColor3", "Rule")
	return el
end

function TabMT:Paragraph(o)
	o = o or {}
	local frame = mk("Frame", self.Page, {
		Name = "Para" .. tostring(o.Title or ""),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = col("Card"),
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	paint(frame, "BackgroundColor3", "Card")
	local edge = mk("UIStroke", frame, { Color = col("Rule"), Thickness = 1, Transparency = 0 })
	paint(edge, "Color", "Rule")
	local bar = mk("Frame", frame, {
		Name = "Bar",
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(0, 3, 1, 0),
		BackgroundColor3 = col("Ink"),
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	paint(bar, "BackgroundColor3", "Ink")
	local inner = mk("Frame", frame, {
		Name = "Inner",
		Position = UDim2.new(0, 3, 0, 0),
		Size = UDim2.new(1, -3, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 3,
	})
	stack(inner, 10, 3)
	local el = elBase("Paragraph", self, o, frame)

	local row, title = headRow(inner, o, 1)
	title.Size = UDim2.new(1, 0, 1, 0)
	local desc = descLabel(inner, o, 2)

	el.ParagraphFrame = { UIElements = { Title = title, Desc = desc } }
	el.TitleLabel = title
	el.DescLabel = desc
	el.Row = row

	-- tags: black chips on the right of the title line
	local tags = type(o.Tags) == "table" and o.Tags or nil
	if tags and #tags > 0 then
		local x = 0
		for i = #tags, 1, -1 do
			local tg = tags[i]
			local chip = txt(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, x, 0.5, 0),
				Size = UDim2.new(0, 12 + #tostring(tg.Title or "") * 7, 0, 16),
				Text = " " .. string.upper(tostring(tg.Title or "")) .. " ",
				Font = F_DATA,
				TextSize = 9,
				TextColor3 = col("Paper"),
				BackgroundTransparency = 0,
				BackgroundColor3 = tg.Color or col("Ink"),
				ZIndex = 6,
			})
			x = x - (16 + #tostring(tg.Title or "") * 7)
		end
	end

	-- inline buttons under the text
	if type(o.Buttons) == "table" and #o.Buttons > 0 then
		local brow = mk("Frame", inner, {
			Name = "Buttons",
			LayoutOrder = 3,
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = 1,
			ZIndex = 4,
		})
		local bx = 0
		for i = 1, #o.Buttons do
			local spec = o.Buttons[i]
			local bw = 16 + #string.upper(tostring(spec.Title or "")) * 8
			local b = mk("TextButton", brow, {
				Position = UDim2.new(0, bx, 0, 0),
				Size = UDim2.new(0, bw, 0, 26),
				BackgroundColor3 = col("Ink"),
				BorderSizePixel = 0,
				Text = track(spec.Title or "Run"),
				Font = F_HEAD,
				TextSize = 11,
				TextColor3 = col("Paper"),
				AutoButtonColor = false,
				ZIndex = 5,
			})
			paint(b, "BackgroundColor3", "Ink")
			paint(b, "TextColor3", "Paper")
			b.MouseEnter:Connect(function()
				b.BackgroundColor3 = col("Accent")
			end)
			b.MouseLeave:Connect(function()
				b.BackgroundColor3 = col("Ink")
				b.BackgroundTransparency = 0
			end)
			b.MouseButton1Down:Connect(function()
				b.BackgroundTransparency = 0.25
			end)
			b.MouseButton1Up:Connect(function()
				b.BackgroundTransparency = 0
			end)
			b.MouseButton1Click:Connect(function()
				if type(spec.Callback) == "function" then
					pcall(spec.Callback)
				end
			end)
			bx = bx + bw + 6
		end
	end
	return el
end

function ElMT:SetTitle(v)
	self.opts.Title = v
	if self.TitleLabel then
		self.TitleLabel.Text = tostring(v or "")
	end
end

function ElMT:SetDesc(v)
	self.opts.Desc = v
	if self.DescLabel then
		self.DescLabel.Text = tostring(v or "")
		self.DescLabel.Visible = tostring(v or "") ~= ""
	end
end

function TabMT:Button(o)
	o = o or {}
	local primary = tostring(o.Variant or "") == "Primary"
	local frame = mk("TextButton", self.Page, {
		Name = "Btn" .. tostring(o.Title or ""),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = primary and col("Accent") or col("Card"),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 3,
	})
	if not primary then
		paint(frame, "BackgroundColor3", "Card")
	end
	local edge = mk("UIStroke", frame, { Color = col("Ink"), Thickness = 1, Transparency = primary and 1 or 0.55 })
	local inner = mk("Frame", frame, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 4,
	})
	stack(inner, 10, 2)
	local el = elBase("Button", self, o, frame)
	local title = txt(inner, {
		Name = "Title",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 20),
		Text = tostring(o.Title or ""),
		Font = F_HEAD,
		TextSize = 14,
		TextColor3 = primary and col("Paper") or col("Ink"),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5,
	})
	if not primary then
		paint(title, "TextColor3", "Ink")
	end
	local desc = descLabel(inner, o, 2)
	if primary then
		desc.TextColor3 = col("Paper")
	end
	local chev = txt(frame, {
		Name = "Chev",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(0, 16, 0, 20),
		Text = "›",
		Font = F_HEAD,
		TextSize = 20,
		TextColor3 = primary and col("Paper") or col("Soft"),
		ZIndex = 5,
	})
	local over = false
	local function hoverOn()
		over = true
		if primary then
			frame.BackgroundTransparency = 0.12
		else
			frame.BackgroundColor3 = col("Paper")
			edge.Transparency = 0.25
		end
		tween(chev, 0.12, { Position = UDim2.new(1, -10, 0.5, 0) })
	end
	local function hoverOff()
		over = false
		if primary then
			frame.BackgroundTransparency = 0
		else
			frame.BackgroundColor3 = col("Card")
			edge.Transparency = 0.55
		end
		tween(chev, 0.12, { Position = UDim2.new(1, -12, 0.5, 0) })
	end
	frame.MouseEnter:Connect(hoverOn)
	frame.MouseLeave:Connect(hoverOff)
	frame.MouseButton1Down:Connect(function()
		frame.BackgroundTransparency = 0.25
	end)
	frame.MouseButton1Up:Connect(function()
		frame.BackgroundTransparency = 0
		if over then
			hoverOn()
		else
			hoverOff()
		end
	end)
	frame.MouseButton1Click:Connect(function()
		if type(o.Callback) == "function" then
			pcall(o.Callback)
		end
	end)
	el.TitleLabel = title
	el.DescLabel = desc
	el.Chev = chev
	return el
end

function ElMT:SetTitle(v)
	self.opts.Title = v
	if self.TitleLabel then
		self.TitleLabel.Text = tostring(v or "")
	end
end

function ElMT:SetDesc(v)
	self.opts.Desc = v
	if self.DescLabel then
		self.DescLabel.Text = tostring(v or "")
		self.DescLabel.Visible = tostring(v or "") ~= ""
	end
end

function TabMT:Toggle(o)
	o = o or {}
	local frame = mk("Frame", self.Page, {
		Name = "Toggle" .. tostring(o.Title or ""),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = col("Card"),
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	paint(frame, "BackgroundColor3", "Card")
	local edge = mk("UIStroke", frame, { Color = col("Rule"), Thickness = 1 })
	paint(edge, "Color", "Rule")
	local inner = mk("Frame", frame, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 4,
	})
	stack(inner, 10, 2)
	local row, title = headRow(inner, o, 1)
	title.Size = UDim2.new(1, -100, 1, 0)
	local desc = descLabel(inner, o, 2)

	local stateTxt = txt(row, {
		Name = "State",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -50, 0.5, 0),
		Size = UDim2.new(0, 36, 0, 20),
		Text = "OFF",
		Font = F_DATA,
		TextSize = 9,
		TextColor3 = col("Soft"),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 5,
	})
	local sw = mk("Frame", row, {
		Name = "Switch",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.new(0, 40, 0, 20),
		BackgroundColor3 = col("Rule"),
		BorderSizePixel = 0,
		ZIndex = 5,
	})
	local knob = mk("Frame", sw, {
		Name = "Knob",
		Position = UDim2.new(0, 2, 0, 2),
		Size = UDim2.new(0, 16, 0, 16),
		BackgroundColor3 = col("Ink"),
		BorderSizePixel = 0,
		ZIndex = 6,
	})

	local el = elBase("Toggle", self, o, frame)
	el.Switch = sw
	el.Knob = knob
	el.State = stateTxt
	local on = o.Value == true

	local function paintState(instant)
		sw.BackgroundColor3 = on and col("Accent") or col("Rule")
		local pos = on and UDim2.new(1, -18, 0, 2) or UDim2.new(0, 2, 0, 2)
		if instant then
			knob.Position = pos
		else
			tween(knob, 0.12, { Position = pos })
		end
		knob.BackgroundColor3 = on and col("Paper") or col("Ink")
		stateTxt.Text = on and "ON" or "OFF"
		stateTxt.TextColor3 = on and accentInk() or col("Soft")
	end
	paintState(true)
	REPAINT[#REPAINT + 1] = function()
		paintState(true)
	end

	local function flip()
		on = not on
		el.Value = on
		paintState(false)
		if type(o.Callback) == "function" then
			pcall(o.Callback, on)
		end
	end
	local hit = mk("TextButton", frame, {
		Name = "Hit",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 7,
	})
	hit.MouseButton1Click:Connect(flip)

	function el:Set(v, cb)
		on = v == true
		self.Value = on
		paintState()
		if cb ~= false and type(o.Callback) == "function" then
			pcall(o.Callback, on)
		end
	end
	return el
end

function TabMT:Slider(o)
	o = o or {}
	local v = o.Value or {}
	local minV = tonumber(v.Min) or 0
	local maxV = tonumber(v.Max) or 1
	if maxV <= minV then
		maxV = minV + 1
	end
	local step = tonumber(o.Step) or 0.05
	if step <= 0 then
		step = 0.05
	end

	local frame = mk("Frame", self.Page, {
		Name = "Slider" .. tostring(o.Title or ""),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = col("Card"),
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	paint(frame, "BackgroundColor3", "Card")
	local edge = mk("UIStroke", frame, { Color = col("Rule"), Thickness = 1 })
	paint(edge, "Color", "Rule")
	local inner = mk("Frame", frame, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 4,
	})
	stack(inner, 10, 4)
	local row, title = headRow(inner, o, 1)
	title.Size = UDim2.new(1, -70, 1, 0)
	local readout = txt(row, {
		Name = "Value",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.new(0, 60, 0, 20),
		Text = "0",
		Font = F_DATA,
		TextSize = 12,
		TextColor3 = col("Ink"),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 5,
	})
	paintAccent(readout, "TextColor3")
	local desc = descLabel(inner, o, 2)

	local track = mk("Frame", inner, {
		Name = "Track",
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		ZIndex = 4,
	})
	local rail = mk("Frame", track, {
		Name = "Rail",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, -2),
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundColor3 = col("Rule"),
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	paint(rail, "BackgroundColor3", "Rule")
	local fill = mk("Frame", track, {
		Name = "Fill",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, -2),
		Size = UDim2.new(0, 0, 0, 4),
		BackgroundColor3 = col("Accent"),
		BorderSizePixel = 0,
		ZIndex = 5,
	})
	paint(fill, "BackgroundColor3", "Accent")
	local knob = mk("Frame", track, {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, -2),
		Size = UDim2.new(0, 10, 0, 16),
		BackgroundColor3 = col("Ink"),
		BorderSizePixel = 0,
		ZIndex = 6,
	})
	paint(knob, "BackgroundColor3", "Ink")
	for i = 0, 4 do
		local a = i / 4
		local tick = mk("Frame", track, {
			Name = "Tick",
			AnchorPoint = Vector2.new(a == 0 and 0 or (a == 1 and 1 or 0.5), 1),
			Position = UDim2.new(a, 0, 1, 0),
			Size = UDim2.new(0, 1, 0, 4),
			BackgroundColor3 = col("Rule"),
			BorderSizePixel = 0,
			ZIndex = 4,
		})
		paint(tick, "BackgroundColor3", "Rule")
	end

	local el = elBase("Slider", self, o, frame)
	local cur = tonumber(v.Default) or minV

	local function paintVal()
		local a = math.clamp((cur - minV) / (maxV - minV), 0, 1)
		fill.Size = UDim2.new(a, 0, 0, 4)
		knob.Position = UDim2.new(a, 0, 0.5, -2)
		if step >= 1 then
			readout.Text = string.format("%d", math.floor(cur + 0.5))
		else
			readout.Text = string.format("%.2f", cur)
		end
	end
	paintVal()

	local function quantize(x)
		local q = math.floor((x - minV) / step + 0.5) * step + minV
		q = math.clamp(q, minV, maxV)
		-- keep the float noise out of the saved value
		return math.floor(q * 1000 + 0.5) / 1000
	end
	local function commit(x, fire)
		local q = quantize(x)
		if q ~= cur then
			cur = q
			el.Value = q
			paintVal()
			if fire and type(o.Callback) == "function" then
				pcall(o.Callback, q)
			end
		end
	end

	local dragging = false
	local function fromX(px)
		local w = track.AbsoluteSize.X
		if w <= 0 then
			return cur
		end
		local a = math.clamp(px / w, 0, 1)
		return minV + a * (maxV - minV)
	end
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			knob.BackgroundColor3 = col("Accent")
			commit(fromX(input.Position.X - track.AbsolutePosition.X), true)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			commit(fromX(input.Position.X - track.AbsolutePosition.X), true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			knob.BackgroundColor3 = col("Ink")
		end
	end)

	function el:Set(val)
		cur = math.clamp(tonumber(val) or minV, minV, maxV)
		self.Value = cur
		paintVal()
	end
	el.Track = track
	el.Readout = readout
	return el
end

function TabMT:Dropdown(o)
	o = o or {}
	local frame = mk("Frame", self.Page, {
		Name = "Drop" .. tostring(o.Title or ""),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = col("Card"),
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	paint(frame, "BackgroundColor3", "Card")
	local edge = mk("UIStroke", frame, { Color = col("Rule"), Thickness = 1 })
	paint(edge, "Color", "Rule")
	local inner = mk("Frame", frame, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 4,
	})
	stack(inner, 10, 2)
	local row, title = headRow(inner, o, 1)
	title.Size = UDim2.new(1, -120, 1, 0)
	local desc = descLabel(inner, o, 2)

	local pick = mk("TextButton", row, {
		Name = "Pick",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.new(0, 110, 0, 20),
		BackgroundTransparency = 1,
		Text = "▾",
		Font = F_DATA,
		TextSize = 12,
		TextColor3 = col("Ink"),
		TextXAlignment = Enum.TextXAlignment.Right,
		AutoButtonColor = false,
		ZIndex = 5,
	})
	paintAccent(pick, "TextColor3")

	local list = mk("Frame", inner, {
		Name = "List",
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = col("Paper"),
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5,
	})
	paint(list, "BackgroundColor3", "Paper")
	local listEdge = mk("UIStroke", list, { Color = col("Ink"), Thickness = 1, Transparency = 0.5 })
	stack(list, 4, 2)

	local el = elBase("Dropdown", self, o, frame)
	local values = type(o.Values) == "table" and o.Values or {}
	local cur = o.Value
	local open = false
	el.List = list
	el.Pick = pick

	local function showValue()
		pick.Text = tostring(cur or "-") .. (open and "  ▴" or "  ▾")
	end
	showValue()

	local rows = {}
	local hoverIdx = nil
	local function paintRows()
		for i = 1, #rows do
			local r = rows[i]
			local on = r.val == cur
			local hov = hoverIdx == i
			r.btn.BackgroundColor3 = col("Ink")
			r.btn.BackgroundTransparency = hov and 0 or 1
			r.btn.Text = (on and "▸ " or "  ") .. tostring(r.val)
			if hov then
				r.btn.TextColor3 = col("Paper")
			elseif on then
				r.btn.TextColor3 = accentInk()
			else
				r.btn.TextColor3 = col("Ink")
			end
		end
	end
	REPAINT[#REPAINT + 1] = paintRows

	local function rebuild()
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		rows = {}
		hoverIdx = nil
		for i = 1, #values do
			local val = values[i]
			local b = mk("TextButton", list, {
				LayoutOrder = i,
				Size = UDim2.new(1, 0, 0, 24),
				BackgroundTransparency = 1,
				Text = tostring(val),
				Font = F_DATA,
				TextSize = 12,
				TextColor3 = col("Ink"),
				TextXAlignment = Enum.TextXAlignment.Left,
				AutoButtonColor = false,
				ZIndex = 6,
			})
			rows[i] = { btn = b, val = val }
			b.MouseEnter:Connect(function()
				hoverIdx = i
				paintRows()
			end)
			b.MouseLeave:Connect(function()
				if hoverIdx == i then
					hoverIdx = nil
					paintRows()
				end
			end)
			b.MouseButton1Click:Connect(function()
				cur = val
				el.Value = val
				open = false
				list.Visible = false
				showValue()
				paintRows()
				if type(o.Callback) == "function" then
					pcall(o.Callback, val)
				end
			end)
		end
		paintRows()
	end
	rebuild()

	pick.MouseButton1Click:Connect(function()
		open = not open
		list.Visible = open
		showValue()
	end)

	function el:Select(val)
		cur = val
		self.Value = val
		showValue()
		if list.Visible then
			rebuild()
		end
	end
	function el:Refresh(vals)
		if type(vals) == "table" then
			values = vals
			o.Values = vals
			rebuild()
		end
	end
	return el
end

function TabMT:Keybind(o)
	o = o or {}
	local frame = mk("Frame", self.Page, {
		Name = "Key" .. tostring(o.Title or ""),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = col("Card"),
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	paint(frame, "BackgroundColor3", "Card")
	local edge = mk("UIStroke", frame, { Color = col("Rule"), Thickness = 1 })
	paint(edge, "Color", "Rule")
	local inner = mk("Frame", frame, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 4,
	})
	stack(inner, 10, 2)
	local row, title = headRow(inner, o, 1)
	title.Size = UDim2.new(1, -92, 1, 0)
	local desc = descLabel(inner, o, 2)

	local chip = mk("TextButton", row, {
		Name = "Chip",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.new(0, 80, 0, 20),
		BackgroundColor3 = col("Ink"),
		BorderSizePixel = 0,
		Text = string.upper(tostring(o.Value or "-")),
		Font = F_DATA,
		TextSize = 11,
		TextColor3 = col("Paper"),
		AutoButtonColor = false,
		ZIndex = 5,
	})
	paint(chip, "BackgroundColor3", "Ink")
	paint(chip, "TextColor3", "Paper")

	local el = elBase("Keybind", self, o, frame)
	el.Chip = chip
	local listening = false

	local function show(k)
		chip.Text = string.upper(tostring(k or "-"))
	end

	local conn
	local function stopListen()
		listening = false
		chip.BackgroundColor3 = col("Ink")
		chip.Text = string.upper(tostring(el.Value or "-"))
		if conn then
			pcall(function()
				conn:Disconnect()
			end)
			conn = nil
		end
	end

	chip.MouseEnter:Connect(function()
		if not listening then
			chip.BackgroundColor3 = accentInk()
		end
	end)
	chip.MouseLeave:Connect(function()
		if not listening then
			chip.BackgroundColor3 = col("Ink")
		end
	end)
	chip.MouseButton1Click:Connect(function()
		if listening then
			stopListen()
			return
		end
		listening = true
		chip.Text = "PRESS KEY"
		chip.BackgroundColor3 = col("Accent")
		conn = UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode then
				local name = tostring(input.KeyCode):gsub("Enum.KeyCode.", "")
				stopListen()
				el.Value = name
				el.opts.Value = name
				show(name)
				if type(o.Callback) == "function" then
					pcall(o.Callback, name)
				end
			end
		end)
	end)

	function el:Set(val)
		self.Value = tostring(val or "-")
		self.opts.Value = self.Value
		show(self.Value)
	end
	return el
end

function TabMT:ProgressBar(o)
	o = o or {}
	local frame = mk("Frame", self.Page, {
		Name = "Bar" .. tostring(o.Title or ""),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = col("Card"),
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	paint(frame, "BackgroundColor3", "Card")
	local edge = mk("UIStroke", frame, { Color = col("Rule"), Thickness = 1 })
	paint(edge, "Color", "Rule")
	local inner = mk("Frame", frame, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 4,
	})
	stack(inner, 10, 4)
	local row, title = headRow(inner, o, 1)
	title.Size = UDim2.new(1, -52, 1, 0)
	local pctTxt = txt(row, {
		Name = "Pct",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.new(0, 48, 0, 20),
		Text = "0%",
		Font = F_DATA,
		TextSize = 12,
		TextColor3 = col("Ink"),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 5,
	})
	paintAccent(pctTxt, "TextColor3")
	local desc = descLabel(inner, o, 2)
	local track = mk("Frame", inner, {
		Name = "Track",
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundColor3 = col("Rule"),
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	paint(track, "BackgroundColor3", "Rule")
	local fill = mk("Frame", track, {
		Name = "Fill",
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = col("Accent"),
		BorderSizePixel = 0,
		ZIndex = 5,
	})
	paint(fill, "BackgroundColor3", "Accent")
	local ruler = mk("Frame", inner, {
		Name = "Ruler",
		LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundTransparency = 1,
		ZIndex = 4,
	})
	for i = 0, 4 do
		local a = i / 4
		local tick = mk("Frame", ruler, {
			Name = "Tick",
			AnchorPoint = Vector2.new(a == 0 and 0 or (a == 1 and 1 or 0.5), 0),
			Position = UDim2.new(a, 0, 0, 0),
			Size = UDim2.new(0, 1, 0, 4),
			BackgroundColor3 = col("Rule"),
			BorderSizePixel = 0,
			ZIndex = 4,
		})
		paint(tick, "BackgroundColor3", "Rule")
	end

	local el = elBase("ProgressBar", self, o, frame)
	el.Fill = fill
	el.Pct = pctTxt
	local v = o.Value or {}
	local minV = tonumber(v.Min) or 0
	local maxV = tonumber(v.Max) or 100
	local cur = tonumber(v.Default) or minV

	local function paintBar()
		local a = math.clamp((cur - minV) / math.max(0.0001, maxV - minV), 0, 1)
		fill.Size = UDim2.new(a, 0, 1, 0)
		pctTxt.Text = string.format("%d%%", math.floor(a * 100 + 0.5))
	end
	paintBar()

	function el:Set(val)
		cur = math.clamp(tonumber(val) or minV, minV, maxV)
		self.Value = cur
		paintBar()
	end
	function el:SetTitle(t)
		self.opts.Title = t
		title.Text = tostring(t or "")
	end
	function el:SetDesc(d)
		self.opts.Desc = d
		desc.Text = tostring(d or "")
		desc.Visible = tostring(d or "") ~= ""
	end
	return el
end

-- ======================= notifications =======================

local toastGui, toastList

local function ensureToasts()
	if toastGui and toastGui.Parent then
		return
	end
	toastGui = mk("ScreenGui", nil, {
		Name = "SidestrikeWraithToasts",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 1001,
	})
	toastGui.Parent = playerGui()
	toastList = mk("Frame", toastGui, {
		Name = "Stack",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 14),
		Size = UDim2.new(0, 320, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	})
	local lay = mk("UIListLayout", toastList, {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 6),
	})
	toastList.Layout = lay
end

function WraithUI:Notify(o)
	o = o or {}
	local ok, err = pcall(function()
		ensureToasts()
		local good = true
		local icon = tostring(o.Icon or "")
		if icon == "circle-alert" or icon == "alert-triangle" then
			good = false
		end
		local slip = mk("Frame", toastList, {
			Name = "Toast",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = col("Card"),
			BorderSizePixel = 0,
		})
		local edge = mk("UIStroke", slip, { Color = col("Ink"), Thickness = 1, Transparency = 0.35 })
		mk("Frame", slip, {
			Name = "Side",
			Size = UDim2.new(0, 3, 1, 0),
			BackgroundColor3 = good and col("Accent") or col("Bad"),
			BorderSizePixel = 0,
		})
		local inner = mk("Frame", slip, {
			Position = UDim2.new(0, 3, 0, 0),
			Size = UDim2.new(1, -3, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
		})
		stack(inner, 10, 2)
		txt(inner, {
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 14),
			Text = track(o.Title or "Wraith"),
			Font = F_HEAD,
			TextSize = 10,
			TextColor3 = good and col("Soft") or col("Bad"),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		mk("Frame", inner, {
			Name = "Rule",
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = col("Rule"),
			BorderSizePixel = 0,
		})
		txt(inner, {
			LayoutOrder = 3,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = tostring(o.Content or ""),
			Font = F_DATA,
			TextSize = 11,
			TextColor3 = col("Ink"),
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local dur = tonumber(o.Duration) or 4
		task.delay(math.max(0.8, dur), function()
			pcall(function()
				if slip and slip.Parent then
					slip:Destroy()
				end
			end)
		end)
	end)
	if not ok then
		warn("[wraith-ui] notify failed: " .. tostring(err))
	end
end

return WraithUI
