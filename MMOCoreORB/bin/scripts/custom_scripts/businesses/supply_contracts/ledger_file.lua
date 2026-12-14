-- Solo: supply contracts v1, the ledger file (docs/businesses/SUPPLY-CONTRACTS-V1.md, "Persistence").
--
-- The ledger is one Lua data file (`return { ... }`), replaced atomically: write <path>.tmp, then rename over
-- <path>. A crash leaves either the old or the new ledger, never half of one. A leftover .tmp is ignored.
-- Plain data only (numbers, strings, booleans, tables). Keys are written sorted so diffs stay readable.

SupplyContractsFileStore = {} -- global: core3 includeFile drops return values
SupplyContractsFileStore.__index = SupplyContractsFileStore

local function serialize(v, indent)
	local t = type(v)
	if t == "number" then
		if v == math.floor(v) and v >= -2^53 and v <= 2^53 then
			return string.format("%d", v)
		end
		return string.format("%.17g", v)
	elseif t == "boolean" then
		return tostring(v)
	elseif t == "string" then
		return string.format("%q", v)
	elseif t == "table" then
		local keys = {}
		for k in pairs(v) do
			table.insert(keys, k)
		end
		table.sort(keys, function(a, b)
			local ta, tb = type(a), type(b)
			if ta ~= tb then
				return ta == "number"
			end
			return a < b
		end)
		local pad = indent .. "\t"
		local parts = {}
		for _, k in ipairs(keys) do
			local key
			if type(k) == "number" then
				key = "[" .. string.format("%d", k) .. "]"
			else
				key = "[" .. string.format("%q", k) .. "]"
			end
			table.insert(parts, pad .. key .. " = " .. serialize(v[k], pad))
		end
		if #parts == 0 then
			return "{}"
		end
		return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
	end
	error("ledger: cannot store a " .. t)
end
SupplyContractsFileStore.serialize = function(v) return serialize(v, "") end

-- Only the serializer's data grammar is accepted. In particular the backup
-- helper runs as root, so never execute a ledger as a Lua program.
local function decode(text)
	local pos = 1
	local function token(pattern)
		local start, stop = text:find("^" .. pattern, pos)
		if not start then return nil end
		pos = stop + 1
		return text:sub(start, stop)
	end
	local function space() token("%s*") end
	local function literal()
		space()
		if token('"') then
			local start = pos - 1
			while true do
				local i = assert(text:find('[\\"]', pos), "unterminated string")
				pos = i + 1
				if text:sub(i, i) == '"' then break end
				pos = pos + 1
			end
			-- Only a single delimited %q string can reach the Lua unescaper.
			return assert(load("return " .. text:sub(start, pos - 1), "literal", "t", {}))()
		end
		if token("true") then return true end
		if token("false") then return false end
		return assert(tonumber(token("[%-+%d.eE]+") or ""), "expected literal")
	end
	local function value(depth)
		assert(depth <= 32, "excess nesting")
		space()
		if not token("{") then return literal() end
		local out = {}
		space()
		while not token("}") do
			assert(token("%["), "expected data key")
			local k = literal()
			assert((type(k) == "string" or math.type(k) == "integer") and out[k] == nil, "invalid key")
			assert(token("%s*%]%s*="), "expected assignment")
			out[k] = value(depth + 1)
			space()
			if not token(",%s*") then assert(token("}"), "expected end of table") break end
		end
		return out
	end
	space()
	token("%-%-[^\n]*\n")
	assert(token("%s*return%s+"), "expected data file")
	local data = value(0)
	space()
	assert(pos > #text and type(data) == "table", "invalid data file")
	return data
end

local function parse(text, name)
	local ok, data = pcall(decode, text)
	if not ok then return nil, tostring(name) .. ": " .. tostring(data) end
	return data
end
SupplyContractsFileStore.parse = parse

function SupplyContractsFileStore.new(path)
	local self = setmetatable({}, SupplyContractsFileStore)
	self.path = path
	return self
end

-- Returns the ledger, or nil when there is none yet. A file that exists but cannot be read is an error: the
-- worker must stop rather than start a fresh ledger over real orders.
function SupplyContractsFileStore:load()
	local f, openError, errno = io.open(self.path, "r")
	if not f then
		if errno == 2 then return nil end -- ENOENT, optional journal only
		error("cannot open " .. self.path .. ": " .. tostring(openError), 0)
	end
	local text, readError = f:read("*a")
	local closed, closeError = f:close()
	assert(text and closed, readError or closeError)
	local data, err = parse(text, "@" .. self.path)
	if data == nil then
		error("supply contracts ledger unreadable (" .. self.path .. "): " .. tostring(err), 0)
	end
	return data
end

function SupplyContractsFileStore:save(ledger)
	local ok, text = pcall(serialize, ledger, "")
	if not ok then
		return false, text
	end
	local tmp = self.path .. ".tmp"
	local f, err = io.open(tmp, "w")
	if f == nil then
		return false, err
	end
	local wrote, werr = f:write("-- Supply contracts ledger. Written by the server; do not edit while it runs.\nreturn ", text, "\n")
	if not wrote then
		f:close()
		return false, werr
	end
	local flushed, flushError = f:flush()
	local closed, closeError = f:close()
	if not flushed or not closed then return false, flushError or closeError end
	if syncSupplyFile and not syncSupplyFile(tmp) then return false, "file sync failed" end
	local renamed, rerr = os.rename(tmp, self.path)
	if not renamed then
		return false, rerr
	end
	if syncSupplyFile and not syncSupplyFile(self.path:match("^(.*)/") or ".") then
		return false, "directory sync failed"
	end
	return true
end

-- The adapter shape core.lua expects ({ load = fn, save = fn }).
function SupplyContractsFileStore:adapter()
	return {
		load = function() return self:load() end,
		save = function(l) return self:save(l) end,
	}
end

return SupplyContractsFileStore
