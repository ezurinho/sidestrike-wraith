-- Sidestrike Wraith loader
-- Paste this in Potassium while Sidestrike Soccer is open.
--
-- The loader is always fresh from main, but the script it runs is pinned to
-- one fixed tag and checked with SHA-256 before it runs. If the hash does
-- not match, nothing runs. Each release updates TAG and SHA256 here.

local TAG = "v4.44.0"
local SHA256 = "04d2a4c2b8cf61481f82e271a7de54ce598df130b480e8e3d47dd0555cb3dffe"

local SOURCES = {
	"https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/" .. TAG .. "/sidestrike.luau",
	"https://cdn.jsdelivr.net/gh/ezurinho/sidestrike-wraith@" .. TAG .. "/sidestrike.luau",
}

local function download(url)
	local ok, body = pcall(function()
		return game:HttpGet(url)
	end)
	if ok and type(body) == "string" and #body > 500 then
		return body
	end
	return nil
end

-- Pure Lua SHA-256 (bit32). Works in every executor, no extra API needed.
local function sha256(msg)
	local K = {
		0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
		0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
		0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
		0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
		0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
		0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
		0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
		0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
	}
	local band, bxor, bnot, rshift, rrotate = bit32.band, bit32.bxor, bit32.bnot, bit32.rshift, bit32.rrotate
	local len = #msg
	local total = ((len + 9 + 63) // 64) * 64
	local bytes = table.create(total, 0)
	for i = 1, len do
		bytes[i] = string.byte(msg, i)
	end
	bytes[len + 1] = 0x80
	local bitlen = len * 8
	for i = 0, 7 do
		bytes[total - i] = band(bitlen // (2 ^ (8 * i)), 0xFF)
	end
	local h0, h1, h2, h3, h4, h5, h6, h7 = 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
	local w = table.create(64, 0)
	for off = 1, total, 64 do
		for i = 0, 15 do
			local p = off + i * 4
			w[i + 1] = bytes[p] * 16777216 + bytes[p + 1] * 65536 + bytes[p + 2] * 256 + bytes[p + 3]
		end
		for i = 17, 64 do
			local x = w[i - 15]
			local y = w[i - 2]
			local s0 = bxor(rrotate(x, 7), rrotate(x, 18), rshift(x, 3))
			local s1 = bxor(rrotate(y, 17), rrotate(y, 19), rshift(y, 10))
			w[i] = band(w[i - 16] + s0 + w[i - 7] + s1, 0xFFFFFFFF)
		end
		local a, b, c, d, e, f, g, hh = h0, h1, h2, h3, h4, h5, h6, h7
		for i = 1, 64 do
			local S1 = bxor(rrotate(e, 6), rrotate(e, 11), rrotate(e, 25))
			local ch = bxor(band(e, f), band(bnot(e), g))
			local t1 = band(hh + S1 + ch + K[i] + w[i], 0xFFFFFFFF)
			local S0 = bxor(rrotate(a, 2), rrotate(a, 13), rrotate(a, 22))
			local maj = bxor(band(a, b), band(a, c), band(b, c))
			local t2 = band(S0 + maj, 0xFFFFFFFF)
			hh = g
			g = f
			f = e
			e = band(d + t1, 0xFFFFFFFF)
			d = c
			c = b
			b = a
			a = band(t1 + t2, 0xFFFFFFFF)
		end
		h0 = band(h0 + a, 0xFFFFFFFF)
		h1 = band(h1 + b, 0xFFFFFFFF)
		h2 = band(h2 + c, 0xFFFFFFFF)
		h3 = band(h3 + d, 0xFFFFFFFF)
		h4 = band(h4 + e, 0xFFFFFFFF)
		h5 = band(h5 + f, 0xFFFFFFFF)
		h6 = band(h6 + g, 0xFFFFFFFF)
		h7 = band(h7 + hh, 0xFFFFFFFF)
	end
	return string.format("%08x%08x%08x%08x%08x%08x%08x%08x", h0, h1, h2, h3, h4, h5, h6, h7)
end

local src, got
for _, url in ipairs(SOURCES) do
	local body = download(url)
	if body then
		local hh = sha256(body)
		if hh == SHA256 then
			src = body
			break
		end
		got = hh
	end
end

if not src then
	warn("[sidestrike-wraith] loader " .. TAG .. " hash check failed (want " .. SHA256 .. ", got " .. tostring(got) .. ")")
	return
end

local fn, err = loadstring(src, "sidestrike-wraith")
if not fn then
	warn("[sidestrike-wraith] load error: " .. tostring(err))
	return
end

print("[sidestrike-wraith] loader " .. TAG .. " hash ok")
fn()
