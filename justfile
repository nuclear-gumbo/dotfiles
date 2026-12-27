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

# Link the Zen Browser theme into the active profile (restart Zen after)
zen:
    #!/usr/bin/env bash
    set -euo pipefail
    zen="{{config}}/zen"
    profile="$zen/$(sed -n 's/^Default=//p' "$zen/installs.ini" | head -n1)"
    [[ -f "$profile/prefs.js" ]] || { echo "No Zen profile found, start Zen once first" >&2; exit 1; }
    mkdir -p "$profile/chrome"
    for name in userChrome userContent; do
        dest="$profile/chrome/$name.css"
        if [[ -e "$dest" && ! -L "$dest" ]]; then
            echo "skipped $dest, already exists"
            continue
        fi
        ln -sfn "$PWD/noctalia/generated/zen-$name.css" "$dest"
        echo "linked $dest"
    done
    pref='user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'
    grep -qsF "$pref" "$profile/user.js" || echo "$pref" >> "$profile/user.js"
