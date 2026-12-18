# NixOS Configuration

A modular, flake-based configuration for my personal and work machines. One repository manages
three machines across two operating systems:

| Machine      | OS / arch                | System output                      | Home output        | User              |
| ------------ | ------------------------ | ---------------------------------- | ------------------ | ----------------- |
| `desktop`    | NixOS, `x86_64-linux`    | `nixosConfigurations.desktop`      | `cyberdan@desktop` | `cyberdan`        |
| `laptop`     | NixOS, `x86_64-linux`    | `nixosConfigurations.laptop`       | `cyberdan@laptop`  | `cyberdan`        |
| `workLaptop` | macOS, `aarch64-darwin`  | `darwinConfigurations.workLaptop`  | `workUser`         | `daniel.longeuay` |

Key design decisions:

- **System and user levels are separate.** NixOS / nix-darwin manage the machine, and
  home-manager manages the user environment. home-manager runs **standalone**, not as a NixOS
  module, so each level has its own command and its own generations. You can iterate on dotfiles
  without touching the system, and the home profiles also work on macOS.
- **One theme everywhere.** The [`catppuccin/nix`](https://github.com/catppuccin/nix) modules
  apply **Catppuccin Mocha with the mauve accent** to the TTY, GTK, cursors, Hyprland, waybar,
  kitty, helix, fish/tide, bat, fzf, yazi, k9s, and the other supported programs.
- **Wayland-first desktop.** The Linux desktop runs **Hyprland**, configured through
  home-manager's **Lua** config type. There is no display manager.
- **Terminal-first tooling.** fish, helix, and a set of modern CLI replacements for the classic
  Unix tools.

---

## Table of contents

- [Repository structure](#repository-structure)
- [How the flake fits together](#how-the-flake-fits-together)
- [Bootstrap a fresh machine](#bootstrap-a-fresh-machine)
- [Applying changes](#applying-changes)
- [Testing, rolling back, and garbage collection](#testing-rolling-back-and-garbage-collection)
- [Updating the flake](#updating-the-flake)
- [Adding a new workstation](#adding-a-new-workstation)
- [Custom home-manager options](#custom-home-manager-options)
- [What each host gets](#what-each-host-gets)
- [Packages & programs](#packages--programs)
- [Keybindings](#keybindings)
- [Shell reference](#shell-reference)
- [Theming](#theming)
- [Gotchas & troubleshooting](#gotchas--troubleshooting)
- [License](#license)

---

## Repository structure

```
flake.nix                         # inputs + every machine output
flake.lock                        # pinned input revisions
modules/
├── nixos/                        # NixOS (system level)
│   ├── common/                   # shared by every NixOS host
│   │   ├── boot.nix              #   systemd-boot, zen kernel
│   │   ├── console.nix           #   catppuccin TTY
│   │   ├── environment.nix       #   system packages (helix, vim)   ← also used by nix-darwin
│   │   ├── fonts.nix             #   Nerd Fonts                      ← also used by nix-darwin
│   │   ├── i18n.nix              #   en_US.UTF-8 locale
│   │   ├── networking.nix        #   NetworkManager
│   │   ├── nh.nix                #   nh (Nix Helper)
│   │   ├── nix.nix               #   flakes, trusted users, GC, store optimise ← also used by nix-darwin
│   │   ├── programs.nix          #   zsh + fish system-wide          ← also used by nix-darwin
│   │   ├── services.nix          #   printing, libinput, upower
│   │   ├── system.nix            #   stateVersion
│   │   ├── time.nix              #   America/New_York
│   │   ├── user.nix              #   cyberdan user, default shell = zsh
│   │   ├── virtualization.nix    #   Docker (rootless; currently disabled)
│   │   └── xserver.nix           #   X server on, LightDM off
│   ├── gui/                      # hyprland (system side), steam
│   ├── nvidia/                   # graphics + proprietary driver
│   ├── sound/                    # pipewire + rtkit
│   └── hosts/
│       ├── desktop/              # default.nix + hardware-configuration.nix
│       └── laptop/               # default.nix + hardware-configuration.nix
├── home-manager/                 # home-manager (user level)
│   ├── common/                   # cross-platform CLI packages, abbreviations, catppuccin
│   ├── shell/                    # fish (+tide, fzf.fish), zsh→fish, bat, fzf, zoxide, direnv
│   ├── tui/                      # helix (+LSPs), yazi, bottom, k9s
│   ├── gui/                      # Linux desktop: hyprland stack, kitty, zathura, GTK, apps
│   │   ├── hyprland/             #   hyprland, hypridle, hyprlock, hyprpaper, waybar, tofi, mako
│   │   └── terminal/kitty.nix    #   kitty (also used on macOS)
│   ├── vc/                       # git, delta, gh, commit helpers
│   └── user/
│       ├── cyberdan/             # common.nix + desktop.nix + laptop.nix
│       └── daniel.longeuay/      # workLaptop.nix + aerospace.toml
└── nix-darwin/
    └── hosts/workLaptop.nix      # macOS system: homebrew casks, defaults, key remap
```

Every directory has a `default.nix` that only imports its siblings. Importing a directory pulls in
the whole subtree.

---

## How the flake fits together

### Inputs

| Input          | Source                                 | Purpose                                                       |
| -------------- | -------------------------------------- | ------------------------------------------------------------- |
| `nixpkgs`      | `github:nixos/nixpkgs/nixos-unstable`  | Package set (rolling **unstable** channel)                    |
| `home-manager` | `github:nix-community/home-manager`    | User environment; `follows = "nixpkgs"`                       |
| `nix-darwin`   | `github:LnL7/nix-darwin`               | macOS system management; `follows = "nixpkgs"`                |
| `catppuccin`   | `github:catppuccin/nix`                | Theme modules for NixOS and home-manager                      |
| `claude-code`  | `github:sadjow/claude-code-nix`        | Overlay with an up-to-date `claude-code` package              |

Because of the `follows` lines, home-manager and nix-darwin use the same `nixpkgs` revision as the
system, so the closure isn't duplicated.

### Package set

`flake.nix` builds one `pkgs` per platform with `mkPkgs`: `linuxPkgs` (`x86_64-linux`) and
`darwinPkgs` (`aarch64-darwin`), both with `allowUnfree = true` and the `claude-code` overlay.
Both NixOS systems and both Linux home profiles use `linuxPkgs`; the macOS home profile uses
`darwinPkgs`. `claude-code` is installed by `user/cyberdan/common.nix`, so only the Linux profiles
get it; on macOS it comes from its own installer in `~/.local/bin`.

Two helpers build the outputs: `mkNixos <host>` (the host directory plus the catppuccin NixOS
module) and `mkHome <pkgs> <profile>` (the profile plus the catppuccin home-manager module).

### The import pattern

```
flake.nix
 ├─ nixosConfigurations.<host>      → modules/nixos/hosts/<host>/default.nix
 │                                     ├─ ./hardware-configuration.nix
 │                                     └─ ../../{common,gui,nvidia,sound}
 │   + catppuccin.nixosModules.catppuccin
 │
 ├─ homeConfigurations."cyberdan@<host>" → modules/home-manager/user/cyberdan/<host>.nix
 │                                          └─ ./common.nix
 │                                              └─ ../../{common,gui,shell,tui,vc}
 │   + catppuccin.homeModules.catppuccin
 │
 ├─ darwinConfigurations.workLaptop → modules/nix-darwin/hosts/workLaptop.nix
 │                                     └─ ../../nixos/common/{environment,fonts,nix,programs}.nix
 │
 └─ homeConfigurations.workUser     → modules/home-manager/user/daniel.longeuay/workLaptop.nix
                                       └─ ../../{common,shell,tui,vc} + gui/terminal/kitty.nix
     + catppuccin.homeModules.catppuccin
```

A **host file** sets the hostname, the user account, and host-specific options, then imports
shared subtrees. A **home profile** sets host-specific variables and rebuild abbreviations, then
imports shared module trees. Adding a machine mostly means writing these two small files and
adding them to `flake.nix`.

### Flakes, not channels

The repo is fully flake-based. `nix-command` and `flakes` are enabled in
`modules/nixos/common/nix.nix`, and every input is pinned in `flake.lock`. The legacy approach
(`nix-channel`, `/etc/nixos/configuration.nix`, `<nixpkgs>`) is **not** used. `--flake .#<name>`
selects an output, so the bootstrap never runs `nix-channel`.

---

## Bootstrap a fresh machine

> **Before you rebuild:** flake evaluation only sees files that git tracks. After you create or
> copy any file (a new host, a `hardware-configuration.nix`, …), run `git add -A` or Nix won't
> find it.

### NixOS

1. Install NixOS from the ISO. A minimal install is fine; the installer creates
   `/etc/nixos/hardware-configuration.nix`.
2. From the installed system:

   ```sh
   nix-shell -p git
   git clone https://github.com/dannylongeuay/nixos-config
   cd nixos-config

   # Reuse an existing host (desktop/laptop) or create one (see "Adding a new workstation").
   sudo cp /etc/nixos/hardware-configuration.nix modules/nixos/hosts/<host>/

   git add -A
   sudo nixos-rebuild switch --flake .#<host>                        # system level
   nix run home-manager/master -- switch --flake .#cyberdan@<host>   # user level (standalone)

   reboot
   ```

   If the first `nixos-rebuild` complains that flakes aren't enabled, prefix it with
   `nix --extra-experimental-features 'nix-command flakes'`. After the first switch they stay
   enabled.

3. Log in on the TTY and run `start-hyprland`. LightDM is turned off and no other
   display manager is configured (see `modules/nixos/common/xserver.nix`).

After the first home-manager switch, the [`nos`/`nhs`/…](#applying-changes) abbreviations handle
later rebuilds.

### macOS (nix-darwin)

1. Install Nix (the Determinate Systems installer or the official one).
2. Clone the repo, then:

   ```sh
   sudo nix run nix-darwin/master#darwin-rebuild -- switch --flake .#workLaptop  # system level
   nix run home-manager/master -- switch --flake .#workUser                      # user level
   ```

   nix-darwin activates as root (`system.primaryUser` is set), so the system switch needs `sudo`.

Homebrew must already be installed. nix-darwin manages the casks in `workLaptop.nix` but doesn't
install Homebrew itself. On activation it auto-updates, upgrades, and **uninstalls any cask not
listed** (`cleanup = "uninstall"`).

---

## Applying changes

The system and user levels are applied separately. After an edit, run the command for the level
you changed, or both if you're unsure. [`nh`](https://github.com/nix-community/nh) is the
preferred wrapper: `--ask` shows a package diff and asks for confirmation before it activates.

| Level          | Preferred (`nh`)                                         | Raw command                                         | Abbrev        |
| -------------- | -------------------------------------------------------- | --------------------------------------------------- | ------------- |
| System (NixOS) | `nh os switch --ask --hostname <host> .`                 | `sudo nixos-rebuild switch --flake .#<host>`        | `nos` / `nrs` |
| System (macOS) | —                                                        | `sudo darwin-rebuild switch --flake .#workLaptop`   | `drs`         |
| Home (Linux)   | `nh home switch --ask --configuration cyberdan@<host> .` | `home-manager switch --flake .#cyberdan@<host>`     | `nhs` / `hms` |
| Home (macOS)   | `nh home switch --ask --configuration workUser .`        | `home-manager switch --flake .#workUser`            | `nhs` / `hms` |

Each home profile defines these abbreviations with the hostname filled in, so `nos` on the laptop
expands to `nh os switch --ask --hostname laptop .`. Run them from the repo root.

---

## Testing, rolling back, and garbage collection

### Build without activating

```sh
nix flake check                                   # build every configuration for this system
nix fmt                                           # format all .nix files with nixfmt
nixos-rebuild build --flake .#<host>              # build the system into ./result
nh os build --hostname <host> .                   # same, with nh's diff output
home-manager build --flake .#cyberdan@<host>      # build the home profile into ./result
nix build .#nixosConfigurations.<host>.config.system.build.toplevel   # explicit form
```

### Roll back

| Level        | How                                                                                       |
| ------------ | ----------------------------------------------------------------------------------------- |
| NixOS        | Choose an older generation in the systemd-boot menu, or `sudo nixos-rebuild switch --rollback` |
| nix-darwin   | `sudo darwin-rebuild switch --rollback`                                                   |
| home-manager | `home-manager generations`, then run the `activate` script of the generation you want     |

### Garbage collection

`nix.gc` runs automatically and deletes generations **older than 30 days**
(`modules/nixos/common/nix.nix`). The schedule is set per host:

| Host         | Schedule                             |
| ------------ | ------------------------------------ |
| `desktop`    | `nix.gc.dates = "03:00"`             |
| `laptop`     | `nix.gc.dates = "20:00"`             |
| `workLaptop` | `nix.gc.interval = { Hour = 3; }`    |

To collect by hand, run `nh clean all --keep 5` or `sudo nix-collect-garbage -d`.

`nix.optimise.automatic` also runs on a schedule (systemd timer on NixOS, launchd on macOS) and
hard-links identical files in the store to save space. To run it by hand: `nix store optimise`.

---

## Updating the flake

```sh
nix flake update              # update every input
nix flake update nixpkgs      # update one input
```

Commit the new `flake.lock` (usually with `gchore "*" "flake update"`), then re-apply the system
and home configs. `nixpkgs` tracks `nixos-unstable`, so build first (`nh os build` / `nh home
build`) when an update looks large.

---

## Adding a new workstation

### 1. NixOS host

1. Create `modules/nixos/hosts/<host>/default.nix`, using `desktop/default.nix` as the model:
   - `networking.hostName = "<host>";`
   - `nix.gc.dates`, plus anything hardware-specific
   - `imports = [ ./hardware-configuration.nix ../../common ../../gui ../../sound ];`, adding
     `../../nvidia` **only** if the machine has an NVIDIA GPU
2. Copy the machine's `hardware-configuration.nix` into that directory.
3. Add `"<host>"` to the list in `flake.nix`:

   ```nix
   nixosConfigurations = lib.genAttrs [ "desktop" "laptop" "<host>" ] mkNixos;
   ```

### 2. Home profile

1. Create `modules/home-manager/user/cyberdan/<host>.nix`, using `laptop.nix` as the model:
   - the `hms` / `nhs` / `nrs` / `nos` fish abbreviations with `<host>` filled in
   - `hyprland_nvidia = true;` only if an NVIDIA GPU drives the display (not on PRIME laptops)
   - any [custom options](#custom-home-manager-options) that should differ from the defaults
   - `imports = [ ./common.nix ];`
2. Add an entry to `homeConfigurations` in `flake.nix`:

   ```nix
   "cyberdan@<host>" = mkHome linuxPkgs ./modules/home-manager/user/cyberdan/<host>.nix;
   ```

3. Add both to `checks.x86_64-linux` so `nix flake check` builds them.

Then run `git add -A` and rebuild both levels.

### Non-NVIDIA machines

The NVIDIA assumption appears in two places. Change both for a machine without an NVIDIA GPU:

- Leave `../../nvidia` out of the host's `imports`.
- Leave `hyprland_nvidia` unset in the host's home profile. Only `desktop.nix` turns it on; it
  sets the NVIDIA environment variables (`LIBVA_DRIVER_NAME`, `GBM_BACKEND`,
  `__GLX_VENDOR_LIBRARY_NAME`) for every app Hyprland starts.

### Hybrid-graphics laptops (PRIME)

The laptop's Intel GPU drives the display and the NVIDIA GPU is used on demand (PRIME offload,
set in its `hardware-configuration.nix`). For this to save power:

- Keep `hyprland_nvidia` off, or every app is pushed onto the NVIDIA GPU and it never sleeps.
- `hosts/laptop/default.nix` turns on NVIDIA fine-grained power management and wraps Steam so it
  and its games run on the NVIDIA GPU. The GPU stays awake while Steam is open.
- Run anything else on the NVIDIA GPU with `nvidia-offload <command>`.
- `cat /sys/bus/pci/devices/0000:01:00.0/power/runtime_status` shows `suspended` when it is off.

---

## Custom home-manager options

A few modules declare their own options so host profiles can tune them:

| Option                       | Declared in                    | Type                  | Default                                                   | Overridden by           |
| ---------------------------- | ------------------------------ | --------------------- | --------------------------------------------------------- | ----------------------- |
| `hyprland_monitor`           | `gui/hyprland/hyprland.nix`    | list of attrsets      | `[{ output = ""; mode = "highrr"; position = "auto"; scale = "1"; }]` | —         |
| `hyprland_input_sensitivity` | `gui/hyprland/hyprland.nix`    | float                 | `-0.1`                                                    | `laptop` (`-0.6`)       |
| `hyprland_startup_apps`      | `gui/hyprland/hyprland.nix`    | list of `{ command; rules; }` | `[ ]`                                                    | `cyberdan/common.nix`   |
| `hyprland_nvidia`            | `gui/hyprland/hyprland.nix`    | bool                  | `false`                                                   | `desktop` (`true`)      |
| `hyprland_devices`           | `gui/hyprland/hyprland.nix`    | list of attrsets      | `[ ]`                                                     | `laptop` (touchpad)     |
| `waybar_font_size`           | `gui/hyprland/waybar.nix`      | str (pt)              | `"12"`                                                    | `desktop` (`"16"`)      |
| `hypridle_suspend_timeout`   | `gui/hyprland/hypridle.nix`    | null or int (seconds) | `null` (never suspend)                                    | `laptop` (`900`)        |
| `catppuccin_palette`         | `common/theme.nix`             | attrs (read-only)     | colors of the active flavor                               | —                       |

`hyprland_startup_apps` runs in Hyprland's `hyprland.start` handler. waybar is not in it: it runs
as a systemd user service tied to the Hyprland session. Each entry becomes `hl.exec_cmd(command, rules)`. `rules` is optional and takes window
rules for the spawned program:

```nix
hyprland_startup_apps = [
  { command = "firefox"; rules.workspace = "1 silent"; }  # open on workspace 1 without focusing it
  { command = "kitty"; rules.workspace = "2 silent"; }
];
```

---

## What each host gets

| Feature                                | desktop | laptop | workLaptop |
| -------------------------------------- | :-----: | :----: | :--------: |
| Zen kernel, systemd-boot               | ✓       | ✓      | —          |
| NVIDIA proprietary driver              | ✓       | ✓      | —          |
| PipeWire audio                         | ✓       | ✓      | —          |
| Hyprland desktop + waybar, etc.        | ✓       | ✓      | —          |
| Steam                                  | ✓       | ✓      | —          |
| Logitech wireless (Solaar)             | ✓       | ✓      | —          |
| SPICE USB redirection                  | —       | ✓      | —          |
| Touchpad tuning (`dll0945` device)     | (n/a)   | ✓      | —          |
| AeroSpace, Raycast, Stats, Doll (brew) | —       | —      | ✓          |
| macOS defaults + Caps→Escape           | —       | —      | ✓          |
| kitty                                  | ✓       | ✓      | ✓          |
| Shell / TUI / git stack                | ✓       | ✓      | ✓          |
| `claude-code` (Nix)                    | ✓       | ✓      | —          |
| aws-nuke, glab, sops, gcx              | —       | —      | ✓          |

### macOS system settings (`modules/nix-darwin/hosts/workLaptop.nix`)

- **Keyboard:** Caps Lock remapped to Escape; fast key repeat (`KeyRepeat = 2`,
  `InitialKeyRepeat = 15`); press-and-hold accent popup turned off.
- **Dock:** auto-hide, on the left, only running apps, no recents.
- **Finder:** shows all extensions and the path bar, with no warning when you change an extension.
- **Packages:** `nh` system-wide, plus the shared Nerd Fonts, helix, and vim.

---

## Packages & programs

Most of the tooling consists of modern, terminal-first replacements for traditional Unix
utilities. The **Replaces** column names the conventional tool each one stands in for.

### Shell & prompt

| Tool                | Replaces               | Notes                                                              |
| ------------------- | ---------------------- | ------------------------------------------------------------------ |
| fish + tide         | bash / interactive zsh | Interactive shell. zsh is the login shell and `exec`s fish         |
| fzf + fzf.fish      | —                      | Fuzzy finder with fish key bindings                                |
| zoxide              | `cd`                   | Frecency-based jumping (`z`, `zi`, `zz`)                           |
| direnv + nix-direnv | —                      | Per-directory environments, with cached `use flake` / `use nix`    |
| nix-your-shell      | —                      | Keeps fish as the shell inside `nix shell` / `nix develop`         |

### Files & navigation

| Tool        | Replaces    | Notes                                           |
| ----------- | ----------- | ----------------------------------------------- |
| eza         | `ls`        | Icons and colors (`ls`, `ll`)                   |
| fd          | `find`      | Fast file finder (`find` abbreviation)          |
| yazi        | ranger / lf | TUI file manager. `yy` changes directory on exit |
| ncdu        | `du`        | Interactive disk-usage browser                  |
| unzip       | —           | Archive extraction                              |

### Search & text

| Tool    | Replaces | Notes                                 |
| ------- | -------- | ------------------------------------- |
| ripgrep | `grep`   | Fast recursive search (`grep` → `rg`) |
| bat     | `cat`    | Syntax-highlighted pager (`cat` → `bat`) |
| jq      | —        | JSON query and transform              |

### Nix tooling

| Tool                 | Notes                                                        |
| -------------------- | ------------------------------------------------------------ |
| nh                   | Rebuild wrapper with diffs and confirmation (`nos`, `nhs`)   |
| nix-search-tv + `ns` | Fuzzy nixpkgs search. `ns` is the upstream fzf script        |
| nixfmt, nil          | Formatter and LSP for `.nix` (through helix)                 |

### Editor & development

| Tool      | Replaces     | Notes                                                             |
| --------- | ------------ | ----------------------------------------------------------------- |
| helix     | vim / neovim | `$EDITOR`. Relative line numbers, bar cursor in insert mode, mouse off |
| just      | make         | Command runner                                                    |
| watchexec | entr         | Runs a command when files change (`we`)                           |

**Helix language support.** These tools are installed as helix `extraPackages`. They are on
helix's `PATH` only, **not** your shell's:

| Language(s)                  | Tools                                         |
| ---------------------------- | --------------------------------------------- |
| Nix                          | `nil`, `nixfmt` (format on save)              |
| Markdown                     | `marksman`, `ltex-ls-plus` (grammar), `deno fmt` (manual format) |
| Bash                         | `bash-language-server`                        |
| Lua                          | `lua-language-server`                         |
| YAML / TOML / JSON / HTML / CSS | `yaml-language-server`, `taplo`, `vscode-langservers-extracted`, `jq-lsp` |
| Dockerfile                   | `dockerfile-language-server`                  |
| Terraform                    | `terraform-ls`, `terraform`                   |
| CUE                          | `cuelsp`                                      |

Go (`goimports`), Python (`pyright`, `ruff`), OCaml (`ocamlformat`), and Haskell have
language settings, but their tools are **not** installed globally. Provide them from each
project's dev shell (direnv + `use flake`).

### Version control

| Tool  | Replaces           | Notes                                                           |
| ----- | ------------------ | --------------------------------------------------------------- |
| git   | —                  | `main` default branch, `diff3` conflicts, OpenPGP signing format, commit helpers |
| delta | default diff pager | Side-by-side, line numbers, `n`/`N` navigation                  |
| gh    | —                  | GitHub CLI over SSH                                             |
| glab  | —                  | GitLab CLI (work only)                                          |

### Networking & HTTP

| Tool            | Replaces | Notes                                 |
| --------------- | -------- | ------------------------------------- |
| httpie (`http`) | curl     | Friendlier HTTP client                |
| `cht`           | —        | cheat.sh lookups, picked through fzf  |

### Cloud, Kubernetes & infra

| Tool          | Notes                                                       |
| ------------- | ----------------------------------------------------------- |
| awscli2       | AWS CLI (`aprof`; `awsso` and `kconf` on the work profile)  |
| doctl         | DigitalOcean CLI                                            |
| kubectl (`k`) | Kubernetes CLI (`kprof` switches contexts)                  |
| k9s           | Kubernetes TUI                                              |
| aws-nuke      | Account cleanup (work only)                                 |
| sops          | Encrypted secrets files (work only)                         |
| gcx           | Work tool (work only)                                       |

### Monitoring & system info

| Tool           | Replaces   | Notes                         |
| -------------- | ---------- | ----------------------------- |
| bottom (`btm`) | top / htop | Resource monitor              |
| fastfetch      | neofetch   | System info, used as the fish greeting |

### AI

| Tool        | Notes                                                      |
| ----------- | ---------------------------------------------------------- |
| aichat      | LLM chat in the terminal                                   |
| claude-code | Anthropic's coding CLI (from the `claude-code` overlay, Linux only) |

### Fun & misc

| Tool                   | Replaces | Notes                    |
| ---------------------- | -------- | ------------------------ |
| libqalculate (`qalc`)  | bc       | Powerful calculator      |
| asciinema              | —        | Records terminal sessions |
| asciiquarium, cbonsai  | —        | Terminal eye candy       |

### Desktop / GUI (Linux)

| Tool          | Replaces     | Notes                                                       |
| ------------- | ------------ | ----------------------------------------------------------- |
| Hyprland      | —            | Wayland tiling compositor (dwindle layout, Lua config)      |
| waybar        | —            | Top bar: window, workspaces, audio, temp, disk, CPU, memory, battery, network, multi-timezone clock |
| tofi          | dmenu / rofi | Full-screen launcher (`tofi-drun` / `tofi-run`)             |
| hyprlock      | —            | Screen locker                                               |
| hypridle      | —            | Locks after 5 min idle, screen off at 5.5 min; laptop suspends at 15 min |
| hyprpaper     | —            | Wallpaper (NixOS Catppuccin Mocha artwork)                  |
| hyprshot      | —            | Region screenshots                                          |
| hyprcursor    | —            | Cursor theme backend                                        |
| mako          | dunst        | Notifications (5 s timeout); `libnotify` for `notify-send`  |
| wl-clipboard  | xclip        | Wayland clipboard (`wl-copy`, `wl-paste`)                   |
| kitty         | —            | GPU terminal, JetBrainsMono Nerd Font 14, no bell; the window manager sets window size |
| firefox       | —            | Browser, launched at login on workspace 1                   |
| zathura       | evince       | Keyboard-driven PDF viewer; selections copy to the clipboard |
| brightnessctl | —            | Backlight control                                           |
| digital       | —            | Digital logic simulator                                     |

### System level (NixOS)

| Component         | Replaces     | Notes                                                   |
| ----------------- | ------------ | ------------------------------------------------------- |
| Zen kernel        | stock kernel | `linuxPackages_zen`, tuned for desktop use              |
| systemd-boot      | GRUB         | EFI bootloader                                          |
| NVIDIA driver     | nouveau      | Proprietary (`open = false`), modesetting, 32-bit GL    |
| PipeWire          | PulseAudio   | ALSA (+32-bit) and Pulse compatibility, rtkit           |
| NetworkManager    | —            | Networking                                              |
| CUPS, libinput, upower | —       | Printing, input devices, battery info                   |
| Steam             | —            | Gaming                                                  |
| Docker (rootless) | —            | Configured but `enable = false`                         |
| Nerd Fonts        | —            | JetBrains Mono, Hack, Caskaydia Cove, Sauce Code Pro, Droid Sans Mono |
| Locale / time     | —            | `en_US.UTF-8`, `America/New_York`                       |
| `NIXOS_OZONE_WL=1`| —            | Electron/Chromium apps run natively on Wayland          |

---

## Keybindings

### Hyprland (Linux)

`SUPER` is the Windows/Command key. Caps Lock acts as Escape (`kb_options = caps:escape`).
Key repeat is a 200 ms delay at 32 per second, and focus does **not** follow the mouse
(`follow_mouse = 2`).

| Keys                          | Action                                         |
| ----------------------------- | ---------------------------------------------- |
| `SUPER + T`                   | Open kitty                                     |
| `SUPER + CTRL + B`            | Open Firefox                                   |
| `SUPER + SPACE`               | App launcher (`tofi-drun`)                     |
| `SUPER + CTRL + SPACE`        | Command launcher (`tofi-run`)                  |
| `SUPER + Q`                   | Close window                                   |
| `SUPER + CTRL + Q`            | Exit Hyprland                                  |
| `SUPER + ESCAPE`              | Turn displays off and lock (hyprlock)          |
| `SUPER + BACKSPACE`           | Turn displays back on (works while locked)     |
| `PRINT`                       | Region screenshot (hyprshot)                   |
| `SUPER + SHIFT + W`           | Restart waybar (`systemctl --user restart waybar`) |
| `SUPER + CTRL + F`            | Toggle floating                                |
| `SUPER + SHIFT + F`           | Toggle fullscreen                              |
| `SUPER + H/J/K/L`             | Focus left/down/up/right                       |
| `SUPER + CTRL + H/J/K/L`      | Swap window left/down/up/right                 |
| `SUPER + ALT + H/J/K/L`       | Resize by 100 px                               |
| `SUPER + 1…0`                 | Go to workspace 1–10                           |
| `SUPER + SHIFT + 1…0`         | Move window to workspace 1–10                  |
| `SUPER + RETURN`              | Toggle the `magic` scratchpad workspace        |
| `SUPER + LMB drag`            | Move window                                    |
| `SUPER + RMB drag`            | Resize window                                  |
| Volume keys / mute            | `wpctl` ±5% (max 100%) / mute (works while locked) |
| Brightness keys               | `brightnessctl` ±10% (works while locked)      |

Window rules: Firefox always tiles, and kitty is 95% opaque when focused and 85% when unfocused.

### AeroSpace (macOS)

`modules/home-manager/user/daniel.longeuay/aerospace.toml` is linked to
`~/.config/aerospace/aerospace.toml`. The bindings follow the Hyprland layout, with `cmd` in
place of `SUPER`:

| Keys                       | Action                                  |
| -------------------------- | --------------------------------------- |
| `cmd + T`                  | kitty                                   |
| `cmd + S`                  | Slack                                   |
| `cmd + ctrl + B`           | Firefox                                 |
| `cmd + ctrl + M`           | Google Meet                             |
| `cmd + H/J/K/L`            | Focus                                   |
| `cmd + ctrl + H/J/K/L`     | Move window                             |
| `cmd + alt + - / =`        | Resize                                  |
| `cmd + / `                 | Tiles layout (toggle orientation)       |
| `cmd + ,`                  | Accordion layout                        |
| `cmd + ctrl + F`           | Toggle floating                         |
| `cmd + shift + F`          | Fullscreen                              |
| `cmd + 1…7`                | Go to workspace                         |
| `cmd + shift + 1…7`        | Move window to workspace                |
| `cmd + enter`              | Toggle workspace 7 (scratchpad-style)   |
| `alt + shift + ;`          | Service mode: `esc` reload, `r` reset, `h/j/k/l` join |

---

## Shell reference

Abbreviations expand inline when you press space, so you always see the full command. Functions
run directly.

### Rebuild abbreviations (per host)

| Abbrev | Expands to                                                  |
| ------ | ----------------------------------------------------------- |
| `nos`  | `nh os switch --ask --hostname <host> .`                    |
| `nrs`  | `sudo nixos-rebuild switch --flake .#<host>`                |
| `drs`  | `sudo darwin-rebuild switch --flake .#workLaptop` (macOS)   |
| `nhs`  | `nh home switch --ask --configuration <home-output> .`      |
| `hms`  | `home-manager switch --flake .#<home-output>`               |

### General abbreviations

| Abbrev            | Expands to             |
| ----------------- | ---------------------- |
| `c`               | `clear`                |
| `clear`           | a reminder to type `c` |
| `ls` / `ll`       | `eza` / `eza -la`      |
| `cat`             | `bat`                  |
| `find`            | `fd`                   |
| `grep`            | `rg`                   |
| `k`               | `kubectl`              |
| `we`              | `watchexec`            |
| `ya`              | `yazi`                 |
| `zz`              | `z -` (previous directory) |
| `...` / `....`    | `../..` / `../../..`   |

### Git abbreviations

| Abbrev | Command               | Abbrev | Command                 |
| ------ | --------------------- | ------ | ----------------------- |
| `g`    | `git`                 | `gd`   | `git diff`              |
| `gs`   | `git status`          | `gdh`  | `git diff HEAD`         |
| `ga`   | `git add -A`          | `gds`  | `git diff --staged`     |
| `gap`  | `git add -p`          | `glo`  | `git log --oneline`     |
| `gb`   | `git branch`          | `gm`   | `git merge`             |
| `gbd`  | `git branch -d`       | `gma`  | `git merge --abort`     |
| `gbD`  | `git branch -D`       | `gmc`  | `git merge --continue`  |
| `gc`   | `git checkout`        | `gpl`  | `git pull`              |
| `gcb`  | `git checkout -b`     | `gpu`  | `git push`              |

### Conventional-commit helpers

The `g<type>` functions write [gitmoji](https://gitmoji.dev) conventional commits. They take an
optional scope and a quoted message:

```fish
gfeat work "add gcx tool"     # → feat(work): :sparkles: add gcx tool
gchore "flake update"         # → chore(*): :wrench: flake update
gfix -b api "drop v1 routes"  # → fix(api)!: :bug: drop v1 routes   (-b / --breaking)
```

Quote the message. Each word of an unquoted message counts as a separate argument, and the helper
rejects the call.

| Function    | Type       | Emoji        |
| ----------- | ---------- | ------------ |
| `gfeat`     | `feat`     | `:sparkles:` |
| `gfix`      | `fix`      | `:bug:`      |
| `gperf`     | `perf`     | `:zap:`      |
| `gchore`    | `chore`    | `:wrench:`   |
| `grefactor` | `refactor` | `:recycle:`  |
| `gstyle`    | `style`    | `:art:`      |
| `gdocs`     | `docs`     | `:pencil:`   |

### Other functions

| Function        | Profile | What it does                                                    |
| --------------- | ------- | --------------------------------------------------------------- |
| `aprof`         | all     | Pick an AWS profile with fzf and export `AWS_PROFILE`           |
| `kprof`         | all     | Pick a kubectl context with fzf                                 |
| `cht`           | all     | Browse cheat.sh topics with fzf and print the sheet             |
| `show_path`     | all     | Print `$PATH` one entry per line                                |
| `ns`            | all     | Fuzzy-search nixpkgs (nix-search-tv)                            |
| `yy`            | all     | yazi, changing to the last directory on exit                    |
| `awsso`         | work    | Pick an SSO profile, `aws sso login`, then `aprof`              |
| `kconf`         | work    | Pick a region and EKS cluster, then update kubeconfig           |
| `decode-jwt`    | work    | Decode a JWT's payload with jq                                  |

---

## Theming

- **Palette:** `catppuccin = { enable = true; autoEnable = true; flavor = "mocha"; accent = "mauve"; }`
  in `modules/home-manager/common/theme.nix`. `autoEnable` themes every supported program that
  is enabled.
- **System:** `catppuccin.tty.enable` colors the Linux console.
- **Cursors:** Catppuccin `dark` cursors through `home.pointerCursor` (Linux profiles).
- **GTK:** GTK 3 and GTK 4 share the Catppuccin theme.
- **Custom palette use:** `common/theme.nix` exposes the active flavor's colors as the read-only
  `config.catppuccin_palette` option. `waybar.nix` and `fish.nix` use it to color waybar icons and
  every tide prompt segment. A flavor change carries through to them automatically.
- **Exception:** `catppuccin.delta.enable = false`. delta keeps its own syntax theme.
- **Fonts:** JetBrainsMono Nerd Font Mono in kitty, waybar, tofi, and mako.

---

## Gotchas & troubleshooting

- **"path … does not exist" / a new file is ignored.** Flakes only see git-tracked files. Run
  `git add -A` (you don't need to commit).
- **home-manager file collisions** (`Existing file … is in the way`). Move or delete the
  conflicting dotfile, or switch with `home-manager switch -b backup --flake …`.
- **Your shell is zsh, not fish.** That's expected. zsh is the login shell and `exec`s fish when
  it starts. To get a plain zsh, run `zsh -f`.
- **No graphical login.** No display manager is configured. Run `start-hyprland` from the TTY.
- **Black screen or flicker on a non-NVIDIA machine.** See
  [Non-NVIDIA machines](#non-nvidia-machines).
- **Changing `stateVersion`.** Don't. `system.stateVersion` and `home.stateVersion` (both
  `"23.11"`) record when the machine was first installed, not which release it runs.
- **macOS Homebrew apps disappear.** `cleanup = "uninstall"` removes any cask not listed in
  `workLaptop.nix`. Add apps there, not with `brew install`.
- **Dirty-tree warnings** are silenced (`warn-dirty = false`), so remember to commit.

---

## License

[MIT](LICENSE)
