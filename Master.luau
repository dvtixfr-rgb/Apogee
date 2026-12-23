-- Eclipse master loader. Each module keeps its own update channel.
local function start(name, url)
    local ok, err = pcall(function()
        local source = game:HttpGet(url)
        assert(type(source) == "string" and source:find("%S"), "Empty response")
        local entry, problem = loadstring(source, "@" .. name)
        assert(entry, problem)
        entry()
    end)
    if ok then
        print("[Eclipse] " .. name .. " loaded")
    else
        warn("[Eclipse] " .. name .. " failed: " .. tostring(err))
    end
end

task.spawn(start, "Taxi", "https://raw.githubusercontent.com/dvtixfr-rgb/Apogee/main/Taxi")
task.spawn(start, "MissileMode", "https://raw.githubusercontent.com/dvtixfr-rgb/MissileMode/main/MissileMode.luau")
