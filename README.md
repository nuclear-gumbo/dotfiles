# dotfiles

Each folder is linked to the same name in `~/.config`. Custom color palettes are in `color-palettes`.

## Install

Requires `git` and `just`.

```sh
git clone ssh://git@codeberg.org/sensei/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
just link
```

Existing configs are skipped, so move them out of the way first.

## Usage

```sh
dots diff              # show changes
dots save "message"    # commit and push
dots add NAME          # start tracking ~/.config/NAME
```

`dots` is a fish alias for `just` in this repo.
