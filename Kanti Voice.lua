-- SPDX-License-Identifier: Apache-2.0
-- Kanti Voice for DaVinci Resolve: Workspace > Scripts > Kanti Voice.
-- Speaks the notes of your blue markers. If there are none, it speaks the first subtitle track.
-- Each sentence lands on an audio track named "Kanti Voice", exactly where its marker or subtitle starts.
local ffi = require("ffi")
local COLOR, TRACK, SEED = "Blue", "Kanti Voice", 0x5EED1234

ffi.cdef [[
void kanti_init(void);
int kanti_say_wav_file(const char *text, uint32_t seed, const char *path);
]]

local windows = ffi.os == "Windows"
local slash = windows and "\\" or "/"
local home = os.getenv(windows and "USERPROFILE" or "HOME") or "."

local function exists(path)
    local f = io.open(path, "rb")
    if f then f:close() end
    return f ~= nil
end

local function load_voice()
    local arch = ffi.arch == "arm64" and (ffi.os == "OSX" and "arm64" or "aarch64") or "x86_64"
    local os_name = ({ OSX = "darwin", Windows = "windows", Linux = "linux" })[ffi.os]
    local file = "native/" .. os_name .. "-" .. arch .. "/" .. ({ OSX = "libkanti.dylib", Windows = "kanti.dll", Linux = "libkanti.so" })[ffi.os]
    local utility = "/Fusion/Scripts/Utility/Kanti Voice/"
    local here = (debug.getinfo(1, "S").source:match("^@(.*[/\\])")) or ""
    local places = { here,
        home .. "/Library/Application Support/Blackmagic Design/DaVinci Resolve" .. utility,
        "/Library/Application Support/Blackmagic Design/DaVinci Resolve" .. utility,
        (os.getenv("APPDATA") or "") .. "/Blackmagic Design/DaVinci Resolve/Support" .. utility,
        (os.getenv("PROGRAMDATA") or "") .. "/Blackmagic Design/DaVinci Resolve" .. utility,
        home .. "/.local/share/DaVinciResolve" .. utility,
        "/opt/resolve" .. utility }
    if app and app.MapPath then table.insert(places, app:MapPath("Reactor:/Deploy/Scripts/Utility/Kanti Voice/")) end
    for _, place in ipairs(places) do
        if exists(place .. file) then
            local voice = ffi.load(place .. file)
            voice.kanti_init()
            return voice
        end
    end
    error("Kanti Voice: " .. file .. " is missing. Copy the whole Kanti Voice folder into Fusion/Scripts/Utility.")
end

local function trim(s) return ((s or ""):gsub("%s+", " "):match("^%s*(.-)%s*$")) end

-- What to say and at which frame of the timeline.
local function lines_of(timeline)
    local lines, first = {}, timeline:GetStartFrame()
    for frame, marker in pairs(timeline:GetMarkers() or {}) do
        local text = trim(marker.note)
        if text == "" and not trim(marker.name):match("^Marker %d+$") then text = trim(marker.name) end
        if marker.color == COLOR and text ~= "" then table.insert(lines, { frame = first + frame, text = text }) end
    end
    if #lines == 0 and timeline:GetTrackCount("subtitle") > 0 then
        for _, item in ipairs(timeline:GetItemListInTrack("subtitle", 1) or {}) do
            local text = trim(item:GetName())
            if text ~= "" then table.insert(lines, { frame = item:GetStart(), text = text }) end
        end
    end
    table.sort(lines, function(a, b) return a.frame < b.frame end)
    return lines
end

local function new_folder(project)
    local base = home .. slash .. (ffi.os == "Linux" and "Videos" or windows and "Videos" or "Movies") .. slash .. "Kanti Voice"
    local name = project:GetName():gsub("[^%w%-_ ]", "_") .. " " .. os.date("%Y-%m-%d %H.%M.%S")
    local folder = base .. slash .. name
    os.execute(windows and ('mkdir "' .. folder .. '"') or ("mkdir -p '" .. folder:gsub("'", "'\\''") .. "'"))
    return folder
end

local function run(resolve)
    local project = resolve:GetProjectManager():GetCurrentProject()
    local timeline = project and project:GetCurrentTimeline()
    if not timeline then return "Open a timeline first." end
    local lines = lines_of(timeline)
    if #lines == 0 then return "Nothing to say. Add a blue marker (press M twice), write your sentence in its note, and run this again." end

    local voice, folder, pool = load_voice(), new_folder(project), project:GetMediaPool()
    for i = timeline:GetTrackCount("audio"), 1, -1 do -- A second run replaces the first.
        if timeline:GetTrackName("audio", i) == TRACK then timeline:DeleteTrack("audio", i) end
    end
    timeline:AddTrack("audio", "mono")
    local track = timeline:GetTrackCount("audio")
    timeline:SetTrackName("audio", track, TRACK)

    local clips = {}
    for i, line in ipairs(lines) do
        local path = folder .. slash .. ("%03d.wav"):format(i)
        if voice.kanti_say_wav_file(line.text, SEED, path) <= 0 then return "Kanti Voice could not say: " .. line.text end
        local items = pool:ImportMedia({ path })
        if not items or not items[1] then return "Resolve did not take the sound " .. path end
        table.insert(clips, { mediaPoolItem = items[1], recordFrame = line.frame, trackIndex = track, mediaType = 2 })
    end
    if not pool:AppendToTimeline(clips) then return "Resolve did not place the sounds. They are in " .. folder end
    return ("%d sentences are on the track %s. The files are in %s"):format(#clips, TRACK, folder)
end

local found = resolve or (Resolve and Resolve())
if found then print(run(found)) else return { run = run, load_voice = load_voice, lines_of = lines_of } end
