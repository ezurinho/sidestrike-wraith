-- Sidestrike Wraith loader
-- Always downloads the newest version from GitHub and runs it.
-- Paste this in Potassium while Sidestrike Soccer is open.

local BASE = "https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/main/sidestrike.luau"
local MIRROR = "https://cdn.jsdelivr.net/gh/ezurinho/sidestrike-wraith@main/sidestrike.luau"

local function download(url)
	local ok, body = pcall(function()
		return game:HttpGet(url)
	end)
	if ok and type(body) == "string" and #body > 500 then
		return body
	end
	return nil
end

local stamp = tostring(math.floor(os.time()))
local src = download(BASE .. "?v=" .. stamp) or download(MIRROR .. "?v=" .. stamp)

if not src then
	warn("[sidestrike-wraith] could not download the script")
	return
end

local fn, err = loadstring(src, "sidestrike-wraith")
if not fn then
	warn("[sidestrike-wraith] load error: " .. tostring(err))
	return
end

fn()
