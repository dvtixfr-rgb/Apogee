-- Taxi and standalone Missile Mode
local ticket = {}
shared.ApogeeRequest = ticket
local function start(name, url)
    local ok, err = pcall(function()
        local source = game:HttpGet(url)
        assert(type(source) == "string" and source:find("%S"), "Empty response")
        local entry, problem = loadstring(source, "@" .. name)
        assert(entry, problem)
        if shared.ApogeeRequest ~= ticket then return end
        entry()
    end)
    if shared.ApogeeRequest ~= ticket then return end
    if ok then
        print("[Master 2.0.0] " .. name .. " loaded")
    else
        warn("[Master 2.0.0] " .. name .. " failed: " .. tostring(err))
    end
end

task.spawn(start, "Taxi", "https://raw.githubusercontent.com/dvtixfr-rgb/Apogee/main/Taxi")
task.spawn(start, "MissileMode", "https://raw.githubusercontent.com/dvtixfr-rgb/MissileMode/main/MissileMode.luau")
