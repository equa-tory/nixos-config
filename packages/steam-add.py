import sys
import re
import shutil
from pathlib import Path
from datetime import datetime

library = Path(sys.argv[1]).expanduser().resolve()
config = Path.home() / ".local/share/Steam/steamapps/libraryfolders.vdf"

if library.name == "steamapps":
    library = library.parent

if not (library / "steamapps").is_dir():
    sys.exit("Error: steamapps directory not found.")

if not config.is_file():
    sys.exit("Error: Steam configuration not found.")

data = config.read_text()

paths = re.findall(r'"path"\s+"([^"]+)"', data)

if str(library) in paths:
    sys.exit("Library already registered.")

ids = re.findall(r'^\s*"(\d+)"\s*\n\s*\{', data, re.M)
index = max(map(int, ids), default=-1) + 1

position = data.rfind("}")

if position == -1:
    sys.exit("Invalid VDF configuration.")

stamp = datetime.now().strftime("%Y%m%d-%H%M%S")
backup = config.with_name(f"libraryfolders.vdf.{stamp}.bak")

entry = f'''
    "{index}"
    {{
        "path" "{library}"
        "label" ""
        "apps"
        {{
        }}
    }}
'''

shutil.copy2(config, backup)

config.write_text(data[:position] + entry + data[position:])

print(f"Library added: {library}")
print(f"Backup: {backup}")
print("You can now start Steam.")
