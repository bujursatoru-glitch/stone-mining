-- Menghitung letak akhir UI (perkiraan aturan Roblox: UDim2, AnchorPoint, UIScale, UIPadding,
-- UIListLayout, AutomaticSize) dari pohon Instance tiruan. Dipakai untuk uji tumpang tindih
-- dan untuk membuat gambar pratinjau.

local Layout = {}

local function child(object, className)
	return object:FindFirstChildOfClass(className)
end

local function textWidth(object)
	return #object.Text * object.TextSize * 0.52
end

local function color(value)
	return { math.floor(value.R * 255 + 0.5), math.floor(value.G * 255 + 0.5), math.floor(value.B * 255 + 0.5) }
end

local function measure(object, parentSize, scale)
	local uiScale = child(object, "UIScale")
	local own = scale * (if uiScale then uiScale.Scale else 1)
	local size = object.Size
	-- Offset ikut skala leluhur dan skalanya sendiri; bagian Scale ikut skala sendiri
	local factor = if uiScale then uiScale.Scale else 1
	local width = size.X.Scale * parentSize.X * factor + size.X.Offset * own
	local height = size.Y.Scale * parentSize.Y * factor + size.Y.Offset * own
	return width, height, own
end

local function resolve(object, area, scale, result, clip, depth, order)
	if not object:IsA("GuiObject") or not object.Visible then
		return nil
	end
	local width, height, own = measure(object, area, scale)
	local padding = child(object, "UIPadding")
	local padLeft = if padding then padding.PaddingLeft.Offset * own else 0
	local padRight = if padding then padding.PaddingRight.Offset * own else 0
	local padTop = if padding then padding.PaddingTop.Offset * own else 0
	local automatic = tostring(object.AutomaticSize)
	if string.find(automatic, "X") then
		local need = 0
		if object:IsA("TextLabel") then
			need = textWidth(object) * own
		end
		for _, item in object:GetChildren() do
			if item:IsA("GuiObject") and item.Visible then
				local w = measure(item, { X = 0, Y = height }, own)
				if item:IsA("TextLabel") and string.find(tostring(item.AutomaticSize), "X") then
					w = textWidth(item) * own
				end
				need = math.max(need, w + item.Position.X.Offset * own)
			end
		end
		width = math.max(width, need + padLeft + padRight)
	end
	local x, y = area.OriginX, area.OriginY
	if area.Placed then
		x, y = area.Placed.X, area.Placed.Y
	else
		x += object.Position.X.Scale * area.X + object.Position.X.Offset * scale - object.AnchorPoint.X * width
		y += object.Position.Y.Scale * area.Y + object.Position.Y.Offset * scale - object.AnchorPoint.Y * height
	end
	local corner = child(object, "UICorner")
	local stroke = child(object, "UIStroke")
	local entry = {
		name = object.Name, class = object.ClassName, x = x, y = y, w = width, h = height, depth = depth, order = order,
		clip = clip, z = object.ZIndex, rotation = object.Rotation,
		color = color(object.BackgroundColor3), alpha = 1 - object.BackgroundTransparency,
		radius = if corner then math.min(corner.CornerRadius.Offset * own + corner.CornerRadius.Scale * math.min(width, height), math.min(width, height) / 2) else 0,
		stroke = if stroke then { color = color(stroke.Color), size = stroke.Thickness } else nil,
	}
	local gradient = child(object, "UIGradient")
	if gradient then
		local keys = gradient.Color.Keypoints
		entry.gradient = { color(keys[1].Value), color(keys[#keys].Value) }
	end
	if object:IsA("TextLabel") then
		if stroke then
			entry.stroke = nil
			if stroke.Enabled then
				entry.outline = { color = color(stroke.Color), size = stroke.Thickness }
			end
		end
		local limit = child(object, "UITextSizeConstraint")
		entry.text = object.Text
		entry.textSize = (if limit then limit.MaxTextSize else object.TextSize) * own
		entry.minText = (if limit then limit.MinTextSize else object.TextSize) * own
		entry.fit = object.TextScaled
		entry.wrap = object.TextWrapped
		entry.font = object.Font.Name
		entry.textColor = color(object.TextColor3)
		entry.align = object.TextXAlignment.Name
	end
	table.insert(result, entry)

	local inner = { X = width - padLeft - padRight, Y = height - (if padding then (padding.PaddingTop.Offset + padding.PaddingBottom.Offset) * own else 0), OriginX = x + padLeft, OriginY = y + padTop }
	local innerClip = clip
	if object.ClipsDescendants or object:IsA("ScrollingFrame") then
		innerClip = { x, y, width, height }
	end
	local children = {}
	for index, item in object:GetChildren() do
		if item:IsA("GuiObject") and item.Visible then
			table.insert(children, { item = item, index = index })
		end
	end
	local list = child(object, "UIListLayout")
	if list then
		table.sort(children, function(a, b)
			if a.item.LayoutOrder ~= b.item.LayoutOrder then
				return a.item.LayoutOrder < b.item.LayoutOrder
			end
			return a.index < b.index
		end)
		local horizontal = list.FillDirection.Name == "Horizontal"
		local gap = list.Padding.Offset * own
		local total = -gap
		local sizes = {}
		for index, entryChild in children do
			local w, h = measure(entryChild.item, inner, own)
			if string.find(tostring(entryChild.item.AutomaticSize), "X") then
				local label = entryChild.item:FindFirstChildOfClass("TextLabel")
				w = if label then textWidth(label) * own + 39 * own else w
			end
			sizes[index] = { w, h }
			total += gap + (if horizontal then w else h)
		end
		local along = if horizontal then list.HorizontalAlignment.Name else list.VerticalAlignment.Name
		local space = (if horizontal then inner.X else inner.Y) - total
		local cursor = if along == "Right" or along == "Bottom" then space elseif along == "Center" then space / 2 else 0
		local cross = if horizontal then list.VerticalAlignment.Name else list.HorizontalAlignment.Name
		for index, entryChild in children do
			local w, h = sizes[index][1], sizes[index][2]
			local crossSpace = if horizontal then inner.Y - h else inner.X - w
			local offset = if cross == "Right" or cross == "Bottom" then crossSpace elseif cross == "Center" then crossSpace / 2 else 0
			local placed = if horizontal
				then { X = inner.OriginX + cursor, Y = inner.OriginY + offset }
				else { X = inner.OriginX + offset, Y = inner.OriginY + cursor }
			resolve(entryChild.item, { X = inner.X, Y = inner.Y, OriginX = 0, OriginY = 0, Placed = placed }, own, result, innerClip, depth + 1, index)
			cursor += (if horizontal then w else h) + gap
		end
	else
		table.sort(children, function(a, b)
			if a.item.ZIndex ~= b.item.ZIndex then
				return a.item.ZIndex < b.item.ZIndex
			end
			return a.index < b.index
		end)
		for index, entryChild in children do
			resolve(entryChild.item, inner, own, result, innerClip, depth + 1, index)
		end
	end
	return entry
end

function Layout.compute(gui, size)
	local result = {}
	local children = {}
	for index, item in gui:GetChildren() do
		if item:IsA("GuiObject") then
			table.insert(children, { item = item, index = index })
		end
	end
	table.sort(children, function(a, b)
		if a.item.ZIndex ~= b.item.ZIndex then
			return a.item.ZIndex < b.item.ZIndex
		end
		return a.index < b.index
	end)
	local roots = {}
	for index, entry in children do
		local resolved = resolve(entry.item, { X = size.X, Y = size.Y, OriginX = 0, OriginY = 0 }, 1, result, nil, 0, index)
		if resolved then
			roots[resolved.name] = resolved
		end
	end
	return result, roots
end

return Layout
