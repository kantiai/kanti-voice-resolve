-- Runs with LuaJIT, the Lua that is inside Resolve, and a stand-in for Resolve's own objects. usage: luajit test/test.lua (from the top folder)
local kanti = dofile("Kanti Voice.lua")
local ffi, bit = require("ffi"), require("bit")
local voice = kanti.load_voice()
local function read(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function mul(a, b) -- 32 bits
    local lo, hi = a % 65536, math.floor(a / 65536); return (lo * b + (hi * b % 65536) * 65536) % 4294967296
end
local want, tmp, n = {}, "test/line.wav", 0
for line in read("test/expected.txt"):gmatch("[^\r\n]+") do table.insert(want, line) end
for text in read("test/sentences.txt"):gmatch("[^\r\n]+") do
    n = n + 1
    local samples, sum = voice.kanti_say_wav_file(text, 0x5EED1234, tmp), 2166136261
    for c in read(tmp):sub(45):gmatch(".") do sum = mul(bit.tobit(bit.bxor(bit.tobit(sum), c:byte())) % 4294967296, 16777619) end
    local got = ("%d %d %.0f"):format(n, samples, sum)
    assert(got == want[n], got .. " is not " .. tostring(want[n]))
end
assert(n == 50)

local log
local function stage(markers, subtitles)
    log = { tracks = { "Audio 1", "Kanti Voice" }, clips = {} }
    local timeline = {
        GetStartFrame = function() return 86400 end, GetMarkers = function() return markers end,
        GetTrackCount = function(_, kind) return kind == "audio" and #log.tracks or #subtitles > 0 and 1 or 0 end,
        GetItemListInTrack = function() return subtitles end, GetTrackName = function(_, _, i) return log.tracks[i] end,
        DeleteTrack = function(_, _, i) table.remove(log.tracks, i) end, AddTrack = function() table.insert(log.tracks, "Audio 2") end,
        SetTrackName = function(_, _, i, name) log.tracks[i] = name end }
    local pool = { ImportMedia = function(_, p) assert(#read(p[1]) > 20000); return { p[1] } end,
        AppendToTimeline = function(_, clips) log.clips = clips; return clips end }
    local project = { GetName = function() return "Ana's film" end, GetCurrentTimeline = function() return timeline end, GetMediaPool = function() return pool end }
    return { GetProjectManager = function() return { GetCurrentProject = function() return project end } end }
end
local sub = function(at, text) return { GetStart = function() return at end, GetName = function() return text end } end
print(kanti.run(stage({ [240] = { color = "Blue", note = "The lake is still frozen.", name = "Marker 2" }, [0] = { color = "Blue", note = "", name = "Good morning." },
    [99] = { color = "Red", note = "cut here", name = "" }, [300] = { color = "Blue", note = " ", name = "Marker 3" } }, { sub(1, "no") })))
assert(#log.clips == 2 and log.clips[1].recordFrame == 86400 and log.clips[2].recordFrame == 86640 and log.clips[2].trackIndex == 2)
assert(table.concat(log.tracks, ",") == "Audio 1,Kanti Voice")
print(kanti.run(stage({}, { sub(86500, "First\nsubtitle."), sub(86600, "Second one.") })))
assert(#log.clips == 2 and log.clips[1].recordFrame == 86500)
assert(kanti.run(stage({}, {})):match("^Nothing to say"))
print("PASS davinci-resolve: 50 of 50 sentences match, sample for sample; markers and subtitles land in the right place")
