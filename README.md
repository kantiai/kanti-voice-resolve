# A voiceover from your markers

Write a sentence in a blue marker. Run one script. DaVinci Resolve gets a voice on its own audio track, at exactly that frame. It works without the internet, an account or a key.

![Kanti Voice for DaVinci Resolve](preview.png)

## Install

**Mac**, in Terminal:

```sh
cd ~/"Library/Application Support/Blackmagic Design/DaVinci Resolve/Fusion/Scripts/Utility" && curl -sL https://github.com/kantiai/kanti-voice-resolve/releases/latest/download/kanti-voice-resolve.zip | tar -x
```

**Windows**, in PowerShell:

```powershell
cd "$env:APPDATA\Blackmagic Design\DaVinci Resolve\Support\Fusion\Scripts\Utility"; curl.exe -sLo k.zip https://github.com/kantiai/kanti-voice-resolve/releases/latest/download/kanti-voice-resolve.zip; tar -xf k.zip; del k.zip
```

**Linux**: unpack [kanti-voice-resolve.zip](https://github.com/kantiai/kanti-voice-resolve/releases/latest/download/kanti-voice-resolve.zip) into `~/.local/share/DaVinciResolve/Fusion/Scripts/Utility`.

It is a Lua script, and Resolve brings its own Lua, so you do not need Python.

## Use

1. Press `M` twice on the timeline. Keep the marker blue and write your sentence in its note.
2. Choose Workspace > Scripts > Kanti Voice.
3. Play. Each sentence starts at its marker, on the track "Kanti Voice".

Changed a sentence? Run it again: the track is made new.

**Have subtitles?** If there is no blue marker, the script speaks the first subtitle track, each line at its own time.

The WAV files stay in `Movies/Kanti Voice` (Windows and Linux: `Videos/Kanti Voice`).

## Good to know

- The voice is Kanti Tiny: English, 24 kHz. Hear it at [kantiai.com](https://kantiai.com/?utm_source=davinci-resolve).
- Each change is tested on Mac, Windows and Linux with LuaJIT, the Lua inside Resolve: [the tests](https://github.com/kantiai/kanti-voice-resolve/actions). The tests use a stand-in for Resolve itself.

Apache-2.0. The licence files are in this folder.
