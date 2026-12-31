# dotfiles

Each folder is linked to the same name in `~/.config`. Custom color palettes are in `color-palettes`.

![Desktop](assets/desktop1.png)

![Overview](assets/desktop2.png)

![Control center](assets/desktop3.png)

![Launcher](assets/desktop4.png)

| kitty | eza |
| --- | --- |
| ![kitty](assets/kitty1.png) | ![eza](assets/eza1.png) |
| **nvim** | **zed** |
| ![nvim](assets/nvim1.png) | ![zed](assets/zed1.png) |
| **luciole** | **btop** |
| ![luciole](assets/luciole1.png) | ![btop](assets/btop1.png) |
| **tmux** | **obsidian** |
| ![tmux](assets/tmux1.png) | ![obsidian](assets/obsidian1.png) |

## Palettes

Tidepool (above) is cool blues and greens. Hearth is warm reds and browns:

![Hearth](assets/hearth1.png)

Ash is plain dark mode in soft greys, with very little color:

![Ash](assets/ash1.png)

Switch with `dots palette NAME`. A favorite wallpaper can also have its own palette, set in the wallpaper picker.

## Install

Requires `git` and `just`.

```sh
git clone ssh://git@codeberg.org/sensei/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
just link
```

Existing configs are skipped, so move them out of the way first.

Zen, Obsidian and Tuta Mail need one more step. Quit them, then run `just theme all`.

`systemd/user` has custom user units. `rclone-files` mounts an rclone remote named `taildrive` at `/mnt/files`, so it
needs that remote and that folder first:

```sh
systemctl --user daemon-reload
systemctl --user enable --now rclone-files
```

A new unit also needs a line in `.gitignore`.

`patches` has Portage user patches. The Noctalia one makes the simple launcher narrower:

```sh
sudo mkdir -p /etc/portage/patches
sudo cp -r patches/* /etc/portage/patches/
sudo emerge --oneshot gui-apps/noctalia
```

## Usage

```sh
dots diff              # show changes
dots save "message"    # commit and push
dots add NAME          # start tracking ~/.config/NAME
dots palette NAME      # switch colors
dots theme NAME        # theme one app, or "all"
```

`dots` is a fish alias for `just` in this repo.

For tmux, `t` starts or rejoins a session. Press `Ctrl+a` then `?` for the keys.
