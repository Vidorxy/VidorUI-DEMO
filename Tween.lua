--!nonstrict
-- Cancel-safe tween helper. Starting a tween on a property cancels the previous one on that property.
local TweenService = game:GetService("TweenService")
local registry = setmetatable({}, { __mode = "k" })

return function(inst, goal, duration, style, direction)
	local perInstance = registry[inst]
	if not perInstance then
		perInstance = {}
		registry[inst] = perInstance
	end
	for prop in goal do
		local old = perInstance[prop]
		if old then
			old:Cancel()
		end
	end
	local info = TweenInfo.new(duration or 0.16, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	local tw = TweenService:Create(inst, info, goal)
	for prop in goal do
		perInstance[prop] = tw
	end
	tw.Completed:Once(function()
		for prop in goal do
			if perInstance[prop] == tw then
				perInstance[prop] = nil
			end
		end
	end)
	tw:Play()
	return tw
end
