set positional-arguments

config := env("XDG_CONFIG_HOME", env("HOME") / ".config")

# List commands
default:
    @just --list

# Show what changed
diff:
    @git status --short
    @git diff

# Commit everything and push
save message="Update configs":
    #!/usr/bin/env bash
    set -euo pipefail
    git add -A
    if git diff --cached | grep -qE '^\+.*(AGE-SECRET-KEY-[0-9A-Z]|PRIVATE KEY-{5})'; then
        git reset -q
        echo "Private key found in the changes, nothing committed." >&2
        exit 1
    fi
    git diff --cached --quiet || git commit -m "$1"
    git push -u origin main

# Move ~/.config/NAME into the repo and link it back
add name:
    #!/usr/bin/env bash
    set -euo pipefail
    src="{{config}}/$1"
    [[ -e "$src" && ! -L "$src" ]] || { echo "$src is missing or already a link" >&2; exit 1; }
    [[ ! -e "$1" ]] || { echo "$1 is already in the repo" >&2; exit 1; }
    mv "$src" "$1"
    ln -s "$PWD/$1" "$src"

# Link everything into ~/.config, skipping files that already exist
link:
    #!/usr/bin/env bash
    set -euo pipefail
    mkdir -p "{{config}}"
    for path in */ *.toml; do
        name="${path%/}"
        [[ "$name" == color-palettes || "$name" == assets || "$name" == patches ]] && continue
        dest="{{config}}/$name"
        if [[ "$(readlink -f "$dest")" == "$PWD/$name" ]]; then
            continue
        elif [[ -e "$dest" || -L "$dest" ]]; then
            echo "skipped $dest, already exists"
        else
            ln -s "$PWD/$name" "$dest"
            echo "linked $dest"
        fi
    done

# Switch the color palette: Tidepool, Hearth or Ash
palette name:
    #!/usr/bin/env python3
    import pathlib, subprocess, sys, time, tomllib
    name = sys.argv[1]
    names = sorted(p.stem for p in pathlib.Path("color-palettes").glob("*.json"))
    if name not in names:
        sys.exit("No such palette. Available: " + ", ".join(names))

    def noctalia(*command):
        return subprocess.run(["noctalia", "msg", *command], check=True, stdout=subprocess.PIPE, text=True).stdout.strip()

    # Favorite wallpapers can have their own palette, which wins over this one, so move to one that matches
    state = pathlib.Path.home() / ".local/state/noctalia/settings.toml"
    favorites = tomllib.loads(state.read_text()).get("wallpaper", {}).get("favorite", []) if state.is_file() else []
    pins = {f["path"]: f.get("custom_palette", f["palette_source"]) for f in favorites if "palette_source" in f}
    wallpaper = noctalia("wallpaper-get")
    if pins.get(wallpaper, name) != name:
        match = next((path for path, palette in pins.items() if palette == name and pathlib.Path(path).is_file()), None)
        if not match:
            sys.exit(f"{pathlib.Path(wallpaper).name} is set to {pins[wallpaper]}. Pick another wallpaper first.")
        noctalia("wallpaper-set", match)
        print("Wallpaper:", pathlib.Path(match).name)
    noctalia("color-scheme-set", "custom", name)
    for _ in range(20):
        if noctalia("color-scheme-get") == f"custom {name}":
            break
        time.sleep(0.1)
    else:
        sys.exit("Noctalia is still using " + noctalia("color-scheme-get"))
    subprocess.run(["just", "_palette-sync"], check=True)
    print("Switched to", name)

# Noctalia runs this when colors change. Fills in the colors its templates cannot derive from the palette
_palette-sync:
    #!/usr/bin/env python3
    import fcntl, json, os, pathlib, re, subprocess, sys, time
    lock = open(pathlib.Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "dots-palette.lock"), "w")
    fcntl.flock(lock, fcntl.LOCK_EX)
    time.sleep(0.5)  # let Noctalia finish saving its own settings

    def noctalia(*command):
        return subprocess.run(["noctalia", "msg", *command], check=True, stdout=subprocess.PIPE, text=True).stdout.strip()

    kind, _, name = noctalia("color-scheme-get").partition(" ")
    source = pathlib.Path("color-palettes", name + ".json")
    if kind != "custom" or not source.is_file():
        sys.exit(0)
    extra = json.loads(source.read_text())["extra"]

    def edit(path, values, note=""):
        """Set the values and return whether anything changed"""
        path = pathlib.Path(path)
        old = text = path.read_text()
        for pattern, value in values:
            text, count = re.subn(rf"^({pattern}).*$", lambda m: m[1] + json.dumps(value), text, flags=re.M)
            if not count:
                sys.exit(f"{pattern} not found in {path}")
        if text == old:
            return False
        new = path.with_suffix(".new")
        new.write_text(note + text)
        new.chmod(path.stat().st_mode & 0o777)
        new.replace(path)
        return True

    start, mid, end = extra["graph"]
    visualizer = [(r" *primary_color = ", extra["visualizer"][0]), (r" *secondary_color = ", extra["visualizer"][1])]
    edit("noctalia/config.toml", [("custom_palette = ", name), *visualizer])
    btop = edit("noctalia/templates/btop.theme", [
        (r"theme\[\w+_start\]=", start), (r"theme\[\w+_mid\]=", mid), (r"theme\[\w+_end\]=", end),
        (r"theme\[(?:\w+_box|div_line)\]=", extra["graph_box"]),
    ])
    fstui = edit("noctalia/templates/fstui.yaml", [("  meter: ", extra["graph"])])
    if btop or fstui:
        noctalia("templates-apply")
    # Noctalia keeps its own copy of the visualizer once widgets are edited on screen. It ignores text it wrote
    # before, so the note makes this new.
    state = pathlib.Path.home() / ".local/state/noctalia/settings.toml"
    if state.is_file() and "primary_color" in state.read_text():
        edit(state, visualizer, f"# {time.time()}\n")

# Theme one app, or "all". Without a name, list the apps
theme app="":
    #!/usr/bin/env bash
    set -euo pipefail
    linked=(btop eza fastfetch fstui kitty luciole nvim starship tmux umbriel zed)  # colors live in their config folder
    setup=(obsidian tuta zen)  # need a step of their own
    apps=("${linked[@]}" "${setup[@]}")
    [[ -n "$1" ]] || { echo "Usage: dots theme NAME"; echo "Apps: all ${apps[*]}"; exit 0; }
    if [[ "$1" != all ]]; then
        [[ " ${apps[*]} " == *" $1 "* ]] || { echo "Can't theme $1. Apps: all ${apps[*]}" >&2; exit 1; }
        apps=("$1")
    fi
    noctalia msg templates-apply >/dev/null
    failed=0
    for app in "${apps[@]}"; do
        if [[ " ${setup[*]} " == *" $app "* ]]; then
            just "_theme-$app" 2> >(grep -v '^error: [Rr]ecipe' >&2) || failed=1
            continue
        fi
        name="$app"
        [[ "$app" == starship ]] && name=starship.toml
        dest="{{config}}/$name"
        [[ -e "$dest" || -L "$dest" ]] || ln -s "$PWD/$name" "$dest"
        if [[ "$(readlink -f "$dest")" == "$PWD/$name" ]]; then
            echo "themed $app"
        else
            echo "skipped $app: $dest is not linked to this repo" >&2
            failed=1
        fi
    done
    [[ "$1" == all ]] || exit "$failed"

# Link the Zen Browser theme into the active profile (restart Zen after)
_theme-zen:
    #!/usr/bin/env bash
    set -euo pipefail
    zen="{{config}}/zen"
    profile="$zen/$(sed -n 's/^Default=//p' "$zen/installs.ini" | head -n1)"
    [[ -f "$profile/prefs.js" ]] || { echo "skipped zen: no profile found, open Zen once first" >&2; exit 1; }
    mkdir -p "$profile/chrome"
    for name in userChrome userContent; do
        dest="$profile/chrome/$name.css"
        if [[ -e "$dest" && ! -L "$dest" ]]; then
            echo "skipped $dest, already exists"
            continue
        fi
        ln -sfn "$PWD/noctalia/generated/zen-$name.css" "$dest"
    done
    pref='user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'
    grep -qsF "$pref" "$profile/user.js" || echo "$pref" >> "$profile/user.js"
    echo "themed zen"

# Turn on the Obsidian theme in every vault (quit Obsidian first)
_theme-obsidian:
    #!/usr/bin/env python3
    import json, os, pathlib, subprocess, sys
    config = pathlib.Path(os.environ.get("XDG_CONFIG_HOME", pathlib.Path.home() / ".config"), "obsidian/obsidian.json")
    if not config.is_file():
        sys.exit("skipped obsidian: no vaults found, open Obsidian once first")
    if subprocess.run(["pgrep", "-x", "obsidian"], stdout=subprocess.DEVNULL).returncode == 0:
        sys.exit("skipped obsidian: quit it first, or it may undo the change")
    css = pathlib.Path("noctalia/generated/obsidian.css").resolve()
    for vault in json.loads(config.read_text())["vaults"].values():
        settings = pathlib.Path(vault["path"], ".obsidian")
        if not settings.is_dir():
            continue
        link = settings / "snippets/noctalia.css"
        link.parent.mkdir(exist_ok=True)
        if link.exists() and not link.is_symlink():
            print("skipped", link, "already exists")
            continue
        link.unlink(missing_ok=True)
        link.symlink_to(css)
        appearance = settings / "appearance.json"
        data = json.loads(appearance.read_text()) if appearance.is_file() else {}
        data["theme"] = "obsidian"  # Obsidian's name for dark mode
        snippets = data.setdefault("enabledCssSnippets", [])
        if "noctalia" not in snippets:
            snippets.append("noctalia")
        appearance.write_text(json.dumps(data, indent=2))
        print("themed obsidian:", vault["path"])

# Add the theme to Tuta Mail and select it (quit Tuta first)
_theme-tuta mode="setup":
    #!/usr/bin/env python3
    import fcntl, json, os, pathlib, re, subprocess, sys, time
    conf = pathlib.Path(os.environ.get("XDG_CONFIG_HOME", pathlib.Path.home() / ".config"), "tutanota-desktop/conf.json")
    setup = sys.argv[1] == "setup"
    running = lambda: subprocess.run(["pgrep", "-f", "/tutanota-desktop$"], stdout=subprocess.DEVNULL).returncode == 0
    if not conf.is_file():
        sys.exit("skipped tuta: open it once first" if setup else 0)
    if setup and running():
        sys.exit("skipped tuta: quit it first (also from the tray), or it will undo the change")
    lock = open(pathlib.Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "dots-tuta.lock"), "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | (0 if setup else fcntl.LOCK_NB))
    except BlockingIOError:
        sys.exit(0)  # already waiting for Tuta to quit
    while running():
        time.sleep(0.5)
    data = json.loads(conf.read_text())
    themes = data.get("themes") or []
    base = next((t for t in themes if t["themeId"] == "dark"), None)
    if not base:
        sys.exit("skipped tuta: open it once first" if setup else 0)
    if not setup and not any(t["themeId"] == "noctalia" for t in themes):
        sys.exit(0)
    colors = json.loads(pathlib.Path("noctalia/generated/tuta.json").read_text())
    logo = re.sub(r"fill: ?#[0-9A-Fa-f]+", "fill: " + colors.pop("logo_color"), base["logo"])
    theme = {**base, **colors, "themeId": "noctalia", "logo": logo}
    data["themes"] = [t for t in themes if t["themeId"] != "noctalia"] + [theme]
    if setup:
        data["selectedTheme"] = "noctalia"
    new = conf.with_suffix(".new")
    new.touch(mode=0o600)
    new.write_text(json.dumps(data, indent=2, ensure_ascii=False))
    new.chmod(conf.stat().st_mode & 0o777)
    new.replace(conf)
    print("themed tuta")

# Tuta reads its theme at startup and saves over it while open, so wait in the background for it to quit
_tuta-refresh:
    @setsid -f just _theme-tuta refresh >/dev/null 2>&1 </dev/null

# Obsidian only notices a linked theme when the link itself is replaced
_obsidian-refresh:
    #!/usr/bin/env python3
    import json, os, pathlib
    config = pathlib.Path(os.environ.get("XDG_CONFIG_HOME", pathlib.Path.home() / ".config"), "obsidian/obsidian.json")
    vaults = json.loads(config.read_text())["vaults"].values() if config.is_file() else []
    for vault in vaults:
        link = pathlib.Path(vault["path"], ".obsidian/snippets/noctalia.css")
        if link.is_symlink():
            new = link.with_suffix(".new")
            new.unlink(missing_ok=True)
            new.symlink_to(link.readlink())
            new.replace(link)
