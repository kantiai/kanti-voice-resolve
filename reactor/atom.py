"""atom.py REPOSITORY FOLDER: the script as an atom for Reactor, the package manager of the Resolve and Fusion community."""
import pathlib
import shutil
import sys

repo, out = map(pathlib.Path, sys.argv[1:])
name = "com.KantiAI.KantiVoice"
top = out / name
folder = "Scripts/Utility/Kanti Voice"
common = ["Kanti Voice.lua", "LICENSE", "NOTICE", "CMUDICT-LICENSE"]
systems = {"Mac": "darwin", "Windows": "windows", "Linux": "linux"}
lists = {}
for f in common:
    (top / folder).mkdir(parents=True, exist_ok=True)
    shutil.copy2(repo / f, top / folder)
for system, tag in systems.items():
    files = sorted(p.relative_to(repo).as_posix() for p in (repo / "native").glob(tag + "-*/*") if "kanti." in p.name)
    lists[system] = [f"{folder}/{f}" for f in files]
    for f in files:
        to = top / system / folder / f
        to.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(repo / f, to)
quoted = lambda files, tab: "".join(f'{tab}"{f}",\n' for f in files)
(top / f"{name}.atom").write_text(f"""Atom {{
	Name = "Kanti Voice",
	Category = "Scripts/Utility",
	Author = "Kanti AI",
	Version = 1.0,
	Date = {{2026, 12, 31}},
	Description = [[
<p>Write a sentence in a blue marker, run Workspace &gt; Scripts &gt; Kanti Voice, and hear it on the timeline at that place. Without blue markers it speaks the first subtitle track.</p>
<p>The voice is English, small and works without the internet, an account or a key.</p>
<p><a href="https://kantiai.com/?utm_source=reactor">kantiai.com</a></p>
]],
	Deploy = {{
{quoted([f"{folder}/{f}" for f in common], "		")}
{"".join(f"		{s} = {{{chr(10)}{quoted(lists[s], '			')}		}},{chr(10)}" for s in systems)}	}},
}}
""")
print(top)
