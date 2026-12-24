--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Sanitizer = {}
Sanitizer.__index = Sanitizer

local ZError = {}
ZError.__index = ZError

function ZError:new(issues)
    local obj = {
        issues = issues or {},
        message = "Validation failed"
    }
    setmetatable(obj, self)
    return obj
end

function ZError:addIssue(path, code, message, received)
    self.issues[#self.issues + 1] = {
        path = path,
        code = code,
        message = message,
        received = received
    }
end

function ZError:toString()
    local messages = {}
    for i = 1, #self.issues do
        local issue = self.issues[i]
        local pathStr = ""
        if issue.path and type(issue.path) == "table" then
            pathStr = table.concat(issue.path, ".")
        end

        if pathStr == "" then pathStr = "root" end
        messages[#messages + 1] = string.format("[%s]: %s", pathStr, issue.message)
    end

    return table.concat(messages, "; ")
end

local Schema = {}
Schema.__index = Schema

function Schema:new(type, options)
    local obj = {
        _type = type,
        _optional = false,
        _nullable = false,
        _default = nil,
        _hasDefault = false,
        _refinements = {},
        _transform = nil,
        _options = options or {}
    }

    setmetatable(obj, self)
    return obj
end

function Schema:_clone()
    local new = {}
    for k, v in pairs(self) do
        if type(v) == "table" and k == "_refinements" then
            new[k] = {}
            for i = 1, #v do
                new[k][i] = v[i]
            end
        else
            new[k] = v
        end
    end

    setmetatable(new, getmetatable(self))
    return new
end

function Schema:Optional()
    ---@diagnostic disable-next-line: undefined-field
    local new = self:_clone()
    new._optional = true
    return new
end

function Schema:Nullable()
    ---@diagnostic disable-next-line: undefined-field
    local new = self:_clone()
    new._nullable = true
    return new
end

function Schema:Default(value)
    ---@diagnostic disable-next-line: undefined-field
    local new = self:_clone()
    new._default = value
    new._hasDefault = true
    return new
end

function Schema:Refine(predicate, message)
    ---@diagnostic disable-next-line: undefined-field
    local new = self:_clone()
    new._refinements[#new._refinements + 1] = {
        predicate = predicate,
        message = message or "Custom validation failed"
    }

    return new
end

function Schema:Transform(transformer)
    ---@diagnostic disable-next-line: undefined-field
    local new = self:_clone()
    if new._transform then
        local oldTransform = new._transform
        new._transform = function(value)
            return transformer(oldTransform(value))
        end
    else
        new._transform = transformer
    end

    return new
end

function Schema:Parse(value, path)
    local result = self:SafeParse(value, path)
    if not result.success then
        error(result.error:toString())
    end

    return result.data
end

function Schema:SafeParse(value, path)
    path = path or {}
    local error = ZError:new()

    if value == nil then
        if self._optional then
            if self._hasDefault then
                return { success = true, data = self._default }
            else
                return { success = true, data = nil }
            end
        elseif self._nullable then
            return { success = true, data = nil }
        elseif self._hasDefault then
            return { success = true, data = self._default }
        else
            error:addIssue(path, "required", "Required", "nil")
            return { success = false, error = error }
        end
    end

    if value == nil and self._nullable then
        return { success = true, data = nil }
    end

    local actualType = type(value)
    if actualType ~= self._type then
        error:addIssue(path, "invalid_type", 
            string.format("Expected %s, received %s", self._type, actualType), 
            actualType)
        return { success = false, error = error }
    end

    local typeResult = self:_validateType(value, path, error)
    if not typeResult.success then
        return typeResult
    end

    value = typeResult.data

    for i = 1, #self._refinements do
        local refinement = self._refinements[i]
        if not refinement.predicate(value) then
            error:addIssue(path, "custom", refinement.message, value)
            return { success = false, error = error }
        end
    end

    if self._transform then
        value = self._transform(value)
    end

    return { success = true, data = value }
end

function Schema:_validateType(value, path, error)
    return { success = true, data = value }
end

local StringSchema = {}
StringSchema.__index = StringSchema
setmetatable(StringSchema, { __index = Schema })

function StringSchema:new(options)
    local obj = Schema.new(self, "string", options)
    setmetatable(obj, self)
    return obj
end

function StringSchema:Min(length, message)
    return self:Refine(
        function(value) return string.len(value) >= length end,
        message or string.format("String must be at least %d characters", length)
    )
end

function StringSchema:Max(length, message)
    return self:Refine(
        function(value) return string.len(value) <= length end,
        message or string.format("String must be at most %d characters", length)
    )
end

function StringSchema:Length(length, message)
    return self:Refine(
        function(value) return string.len(value) == length end,
        message or string.format("String must be exactly %d characters", length)
    )
end

function StringSchema:Email(message)
    return self:Refine(
        function(value) 
            return string.match(value, "^[%w%._%+%-]+@[%w%._%+%-]+%.%w+$") ~= nil
        end,
        message or "Invalid email format"
    )
end

function StringSchema:Url(message)
    return self:Refine(
        function(value)
            return string.match(value, "^https?://[%w%._%+%-]+") ~= nil
        end,
        message or "Invalid URL format"
    )
end

function StringSchema:Regex(pattern, message)
    return self:Refine(
        function(value) return string.match(value, pattern) ~= nil end,
        message or "String does not match pattern"
    )
end

function StringSchema:Trim()
    return self:Transform(function(value)
        return string.match(value, "^%s*(.-)%s*$")
    end)
end

function StringSchema:ToLowerCase()
    return self:Transform(function(value)
        return string.lower(value)
    end)
end

function StringSchema:ToUpperCase()
    return self:Transform(function(value)
        return string.upper(value)
    end)
end

local NumberSchema = {}
NumberSchema.__index = NumberSchema
setmetatable(NumberSchema, { __index = Schema })

function NumberSchema:new(options)
    local obj = Schema.new(self, "number", options)
    setmetatable(obj, self)
    return obj
end

function NumberSchema:Min(value, message)
    return self:Refine(
        function(num) return num >= value end,
        message or string.format("Number must be at least %s", tostring(value))
    )
end

function NumberSchema:Max(value, message)
    return self:Refine(
        function(num) return num <= value end,
        message or string.format("Number must be at most %s", tostring(value))
    )
end

function NumberSchema:Int(message)
    return self:Refine(
        function(num) return num == math.floor(num) end,
        message or "Number must be an integer"
    )
end

function NumberSchema:Positive(message)
    return self:Refine(
        function(num) return num > 0 end,
        message or "Number must be positive"
    )
end

function NumberSchema:Negative(message)
    return self:Refine(
        function(num) return num < 0 end,
        message or "Number must be negative"
    )
end

function NumberSchema:NonNegative(message)
    return self:Refine(
        function(num) return num >= 0 end,
        message or "Number must be non-negative"
    )
end

function NumberSchema:NonPositive(message)
    return self:Refine(
        function(num) return num <= 0 end,
        message or "Number must be non-positive"
    )
end

function NumberSchema:Finite(message)
    return self:Refine(
        function(num) return num ~= math.huge and num ~= -math.huge and num == num end,
        message or "Number must be finite"
    )
end

local BooleanSchema = {}
BooleanSchema.__index = BooleanSchema
setmetatable(BooleanSchema, { __index = Schema })

function BooleanSchema:new(options)
    local obj = Schema.new(self, "boolean", options)
    setmetatable(obj, self)
    return obj
end

local FunctionSchema = {}
FunctionSchema.__index = FunctionSchema
setmetatable(FunctionSchema, { __index = Schema })

function FunctionSchema:new(options)
    local obj = Schema.new(self, "function", options)
    setmetatable(obj, self)
    return obj
end

function FunctionSchema:Arity(count, message)
    return self:Refine(
        function(func)
            local info = debug.getinfo(func)
            return info and info.nparams == count
        end,
        message or string.format("Function must have exactly %d parameters", count)
    )
end

local TableSchema = {}
TableSchema.__index = TableSchema
setmetatable(TableSchema, { __index = Schema })

function TableSchema:new(options)
    local obj = Schema.new(self, "table", options)
    obj._shape = nil
    obj._strict = false
    setmetatable(obj, self)
    return obj
end

function TableSchema:Strict()
    local new = self:_clone()
    new._strict = true
    return new
end

function TableSchema:_validateType(value, path, error)
    if self._shape then
        return self:_validateObject(value, path, error)
    end
    return { success = true, data = value }
end

function TableSchema:_validateObject(value, path, error)
    local result = {}
    local hasErrors = false

    for key, schema in pairs(self._shape) do
        local newPath = {}
        for i = 1, #path do
            newPath[i] = path[i]
        end
        newPath[#newPath + 1] = key

        local fieldResult = schema:SafeParse(value[key], newPath)
        if fieldResult.success then
            result[key] = fieldResult.data
        else
            hasErrors = true
            for i = 1, #fieldResult.error.issues do
                local issue = fieldResult.error.issues[i]
                error.issues[#error.issues + 1] = issue
            end
        end
    end

    if self._strict then
        for key, _ in pairs(value) do
            if not self._shape[key] then
                local newPath = {}
                for i = 1, #path do
                    newPath[i] = path[i]
                end
                newPath[#newPath + 1] = key
                error:addIssue(newPath, "unrecognized_keys", "Unrecognized key", key)
                hasErrors = true
            end
        end
    else
        for key, val in pairs(value) do
            if not self._shape[key] then
                result[key] = val
            end
        end
    end

    if hasErrors then
        return { success = false, error = error }
    end

    return { success = true, data = result }
end

local ArraySchema = {}
ArraySchema.__index = ArraySchema
setmetatable(ArraySchema, { __index = Schema })

function ArraySchema:new(elementSchema, options)
    local obj = Schema.new(self, "table", options)
    obj._elementSchema = elementSchema
    setmetatable(obj, self)
    return obj
end

function ArraySchema:Min(length, message)
    return self:Refine(
        function(arr) return #arr >= length end,
        message or string.format("Array must have at least %d elements", length)
    )
end

function ArraySchema:Max(length, message)
    return self:Refine(
        function(arr) return #arr <= length end,
        message or string.format("Array must have at most %d elements", length)
    )
end

function ArraySchema:Length(length, message)
    return self:Refine(
        function(arr) return #arr == length end,
        message or string.format("Array must have exactly %d elements", length)
    )
end

function ArraySchema:NonEmpty(message)
    return self:Refine(
        function(arr) return #arr > 0 end,
        message or "Array must not be empty"
    )
end

function ArraySchema:_validateType(value, path, error)
    local length = #value
    for i = 1, length do
        if value[i] == nil then
            error:addIssue(path, "invalid_type", "Expected array, received table with gaps", "table")
            return { success = false, error = error }
        end
    end

    local result = {}
    local hasErrors = false

    for i = 1, length do
        local newPath = {}
        for j = 1, #path do
            newPath[j] = path[j]
        end
        newPath[#newPath + 1] = i

        local elementResult = self._elementSchema:SafeParse(value[i], newPath)
        if elementResult.success then
            result[i] = elementResult.data
        else
            hasErrors = true
            for j = 1, #elementResult.error.issues do
                local issue = elementResult.error.issues[j]
                error.issues[#error.issues + 1] = issue
            end
        end
    end

    if hasErrors then
        return { success = false, error = error }
    end

    return { success = true, data = result }
end

Z = {}

Z.String = function(options)
    return StringSchema:new(options)
end

Z.Number = function(options)
    return NumberSchema:new(options)
end

Z.Boolean = function(options)
    return BooleanSchema:new(options)
end

Z.Func = function(options)
    return FunctionSchema:new(options)
end

Z.Table = function(options)
    return TableSchema:new(options)
end

Z.Object = function(shape)
    local schema = TableSchema:new()
    schema._shape = shape
    return schema
end

Z.Array = function(elementSchema)
    return ArraySchema:new(elementSchema)
end

Z.Literal = function(value)
    return Schema:new(type(value)):Refine(
        function(v) return v == value end,
        string.format("Expected literal value %s", tostring(value))
    )
end

Z.Union = function(schemas)
    local unionSchema = Schema:new("union")

    function unionSchema:SafeParse(value, path)
        local errors = {}

        for i = 1, #schemas do
            local schema = schemas[i]
            local result = schema:SafeParse(value, path)
            if result.success then
                return result
            else
                errors[#errors + 1] = result.error
            end
        end

        local error = ZError:new()
        error:addIssue(path, "invalid_union", "Invalid input", type(value))
        return { success = false, error = error }
    end

    return unionSchema
end

Z.Any = function()
    local anySchema = Schema:new("any")

    function anySchema:_validateType(value, path, error)
        return { success = true, data = value }
    end

    function anySchema:SafeParse(value, path)
        path = path or {}
        local error = ZError:new()

        if value == nil then
            if self._optional then
                if self._hasDefault then
                    value = self._default
                else
                    value = nil
                end
            elseif self._nullable then
                value = nil
            elseif self._hasDefault then
                value = self._default
            end
        end

        for i = 1, #self._refinements do
            local refinement = self._refinements[i]
            if not refinement.predicate(value) then
                error:addIssue(path, "custom", refinement.message, value)
                return { success = false, error = error }
            end
        end

        if self._transform then
            value = self._transform(value)
        end

        return { success = true, data = value }
    end

    return anySchema
end

Z.Null = function()
    return Schema:new("nil")
end

Z.Userdata = function()
    return Schema:new("userdata")
end

Z.Thread = function()
    return Schema:new("thread")
end

Z.Coerce = {}

Z.Coerce.String = function()
    return Z.Any():Transform(tostring)
end

Z.Coerce.Number = function()
    return Z.Any():Refine(function(value)
        return tonumber(value) ~= nil
    end, "Cannot coerce to number"):Transform(function(value)
        return tonumber(value)
    end)
end

Z.Coerce.Boolean = function()
    return Z.Any():Transform(function(value)
        if type(value) == "boolean" then
            return value
        elseif type(value) == "string" then
            local lower = string.lower(value)
            if lower == "true" or lower == "1" or lower == "yes" then
                return true
            elseif lower == "false" or lower == "0" or lower == "no" then
                return false
            end
        elseif type(value) == "number" then
            return value ~= 0
        end

        return nil
    end)
end

return Z
