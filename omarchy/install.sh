#!/bin/bash
#
# Omarchy one-time setup
# Repository: https://github.com/peeweeh/pc-setup
#
# Run as your desktop user on an installed Omarchy system:
#   bash <(curl -fsSL https://raw.githubusercontent.com/peeweeh/pc-setup/master/omarchy/install.sh)
#
# Mirrors the macOS and Windows payloads: the same Light/Heavy/Optimizations tiers,
# the same party easter egg and confirm prompts, and Omarchy equivalents of each app.
# Anything with no signed Omarchy/Arch package is installed as a web app or omitted
# (see the Omarchy section of README.md).

set -u

ESC=$'\033'
if [[ -t 1 && -z ${NO_COLOR:-} ]]; then
  GREEN="${ESC}[38;5;46m"
  DIM_GREEN="${ESC}[38;5;22m"
  BRIGHT="${ESC}[1;97m"
  AMBER="${ESC}[38;5;214m"
  RED="${ESC}[38;5;196m"
  RESET="${ESC}[0m"
else
  GREEN=''; DIM_GREEN=''; BRIGHT=''; AMBER=''; RED=''; RESET=''
fi

ANIMATE=0
if [[ -t 1 && -z ${NO_COLOR:-} && -z ${PC_SETUP_NO_ANIM:-} && ${TERM:-dumb} != dumb ]]; then
  ANIMATE=1
fi

trap 'printf "%s%s" "$RESET" "${ESC}[?25h"' EXIT

print_info() { echo -e "${GREEN}[ >> ]${RESET} $1"; }
print_ok() { echo -e "${GREEN}[ OK ]${RESET} $1"; }
print_warning() { echo -e "${AMBER}[ !! ]${RESET} $1"; }
print_error() { echo -e "${RED}[FAIL]${RESET} $1" >&2; }

pause() {
  if (( ANIMATE )); then sleep "$1"; fi
  return 0
}

typewrite() {
  local text=$1 delay=${2:-0.01} i
  if (( ! ANIMATE )); then
    printf '%s' "$text"
    return 0
  fi
  for (( i = 0; i < ${#text}; i++ )); do
    printf '%s' "${text:i:1}"
    sleep "$delay"
  done
}

matrix_rain() {
  (( ANIMATE )) || return 0
  local rows cols glyphs='0123456789ABCDEF<>/\|*+-=' frame c r i
  local -a heads=()
  rows=$(tput lines 2>/dev/null) || rows=24
  cols=$(tput cols 2>/dev/null) || cols=80
  for (( c = 1; c <= cols; c += 2 )); do
    heads[c]=$(( RANDOM % rows + 1 ))
  done
  printf '%s[2J%s[?25l' "$ESC" "$ESC"
  for (( i = 0; i < 30; i++ )); do
    frame=''
    for c in "${!heads[@]}"; do
      r=${heads[c]}
      if (( r > 1 )); then
        frame+="${ESC}[$((r - 1));${c}H${GREEN}${glyphs:$(( RANDOM % ${#glyphs} )):1}"
      fi
      frame+="${ESC}[${r};${c}H${BRIGHT}${glyphs:$(( RANDOM % ${#glyphs} )):1}"
      heads[c]=$(( r >= rows ? 1 : r + 1 ))
    done
    printf '%s' "$frame"
    sleep 0.04
  done
  printf '%s[2J%s[H%s' "$ESC" "$ESC" "$RESET"
}

show_banner() {
  local line i
  if (( ! ANIMATE )); then
    for line in "$@"; do printf '%s%s%s\n' "$GREEN" "$line" "$RESET"; done
    return 0
  fi
  printf '%s[?25l' "$ESC"
  for line in "$@"; do
    printf '%s%s%s\n' "$GREEN" "$line" "$RESET"
    sleep 0.05
  done
  for (( i = 0; i < 2; i++ )); do
    printf '%s[%dA' "$ESC" "$#"
    for line in "$@"; do printf '%s%s%s\n' "$BRIGHT" "$line" "$RESET"; done
    sleep 0.07
    printf '%s[%dA' "$ESC" "$#"
    for line in "$@"; do printf '%s%s%s\n' "$GREEN" "$line" "$RESET"; done
    sleep 0.07
  done
  printf '%s[?25h' "$ESC"
}

boot_line() {
  printf '%s' "$DIM_GREEN"
  typewrite "$1" 0.008
  printf ' %s[%s]%s\n' "$2" "$3" "$RESET"
  pause 0.1
}

party_mode() {
  if (( ! ANIMATE )); then
    print_info "Party mode needs an interactive terminal."
    return 0
  fi
  local -a colours=(196 208 226 46 51 21 201)
  local line i n=${#OMARCHY_BANNER[@]}
  matrix_rain
  for line in "${OMARCHY_BANNER[@]}"; do printf '%s\n' "$line"; done
  for (( i = 0; i < 28; i++ )); do
    printf '%s[%dA' "$ESC" "$n"
    for line in "${OMARCHY_BANNER[@]}"; do
      printf '%s[1;38;5;%sm%s%s\n' "$ESC" "${colours[i % ${#colours[@]}]}" "$line" "$RESET"
    done
    sleep 0.08
  done
  printf '%s[2J%s[H' "$ESC" "$ESC"
}

OMARCHY_BANNER=(
  " ██████╗ ███╗   ███╗ █████╗ ██████╗  ██████╗██╗  ██╗██╗   ██╗"
  "██╔═══██╗████╗ ████║██╔══██╗██╔══██╗██╔════╝██║  ██║╚██╗ ██╔╝"
  "██║   ██║██╔████╔██║███████║██████╔╝██║     ███████║ ╚████╔╝ "
  "██║   ██║██║╚██╔╝██║██╔══██║██╔══██╗██║     ██╔══██║  ╚██╔╝  "
  "╚██████╔╝██║ ╚═╝ ██║██║  ██║██║  ██║╚██████╗██║  ██║   ██║   "
  " ╚═════╝ ╚═╝     ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝╚═╝  ╚═╝   ╚═╝   "
)

if (( EUID == 0 )); then
  print_error "Run this as your desktop user, not root or with sudo."
  exit 1
fi

required_commands=(
  omarchy-pkg-add
  omarchy-pkg-add-curated
  omarchy-install-dictation-voxtype
  omarchy-webapp-install
  omarchy-install-hermes-cli
  omarchy-font-set
  omarchy-font-current
  omarchy-hw-nvidia
  omarchy-install-gaming-steam
)
for required_command in "${required_commands[@]}"; do
  if ! command -v "$required_command" >/dev/null 2>&1; then
    print_error "This script must run on an installed Omarchy 4.6 system ($required_command is missing)."
    exit 1
  fi
done

# ── Payload ─────────────────────────────────────────────────────────────────────
# Omarchy's signed repositories (omarchy, core, extra) provide these on x86_64 and aarch64.
# Same coverage as the Mac light_apps + cli_tools and the Windows essential/optional lists.
light_packages=(
  # Core utilities
  1password
  1password-cli
  7zip
  unrar
  calibre
  vlc
  wireshark-qt

  # Dev tools
  coreutils
  git
  visual-studio-code-bin
  github-copilot-cli
  github-cli
  actionlint
  aws-cli-v2

  # Browsers
  helium-browser-bin
  brave-bin
  google-chrome

  # Communication
  signal-desktop
  telegram-desktop
  slack-desktop

  # AI & productivity
  claude-desktop
  openai-codex-desktop
  perplexity
  obsidian
  ollama

  # Command-line tools
  bat
  btop
  diff-so-fancy
  eza
  fd
  ffmpeg
  fontconfig
  fzf
  git-delta
  go
  inetutils
  jq
  lame
  neovim
  nodejs
  npm
  python
  python-pipx
  python-black
  python-flake8
  python-isort
  python-ruff
  ripgrep
  starship
  tailscale
  tree
  uv
  vulture
  zoxide

  # Fonts
  ttf-fira-code
  ttf-firacode-nerd
  ttf-hack-nerd
)

# Not published for aarch64 in the signed repositories.
light_x86_packages=(
  discord
  microsoft-edge-stable-bin
  pandoc-cli
  shellcheck
  tmog-bin
)

heavy_packages=(
  proton-vpn-gtk-app
  docker
  docker-compose
  docker-buildx
  freerdp
  remmina
  lm_sensors
)

# Not published for aarch64 in the signed repositories.
heavy_x86_packages=(
  hwinfo
  mangohud
  nvtop
)

# Omarchy's own installers add the 32-bit graphics libraries, Wine and device rules these need.
heavy_x86_gaming_installers=(
  omarchy-install-gaming-heroic
  omarchy-install-gaming-epic
  omarchy-install-gaming-lutris
)

# Services with no signed Linux package become Omarchy web apps. WhatsApp and Zoom
# are already shipped by Omarchy, so they are added only if their desktop entries are absent.
ICON_BASE="https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png"
light_webapps=(
  "WhatsApp|https://web.whatsapp.com/|whatsapp"
  "Zoom|https://app.zoom.us/wc/home|zoom"
  "Postman|https://web.postman.co|postman"
)
heavy_webapps=(
  "Proton Mail|https://mail.proton.me|proton-mail"
  "Proton Drive|https://drive.proton.me|proton-drive"
  "Google Drive|https://drive.google.com|google-drive"
  "Microsoft Teams|https://teams.cloud.microsoft/|microsoft-teams"
  "Microsoft OneDrive|https://www.office.com/launch/onedrive|microsoft-onedrive"
  "Figma|https://www.figma.com|figma"
  "Amazon WorkSpaces|https://clients.amazonworkspaces.com/|amazon-web-services"
)

# Mac sets its Terminal to FiraCode Nerd Font Mono after installing the fonts.
TERMINAL_FONT="FiraCode Nerd Font Mono"

APPLICATIONS_DIR="$HOME/.local/share/applications"
USER_AUTOSTART_DIR="$HOME/.config/autostart"
SYSTEM_AUTOSTART_DIR=${PC_SETUP_SYSTEM_AUTOSTART_DIR:-/etc/xdg/autostart}
ENV_DIR="$HOME/.config/uwsm/env.d"
SCREENSHOT_DIR="$HOME/Documents/Screenshots"

failed_installs=()
autostart_before=''

is_x86_64() {
  [[ "$(uname -m)" == x86_64 ]]
}

install_packages() {
  local package
  for package in "$@"; do
    print_info "installing $package"
    if omarchy-pkg-add-curated "$package"; then
      print_ok "$package"
    else
      print_error "Failed to install $package."
      failed_installs+=("$package")
    fi
  done
}

install_x86_packages() {
  if is_x86_64; then
    install_packages "$@"
  else
    print_warning "Skipping $*: not published for this architecture."
  fi
}

install_webapp() {
  local name=$1 url=$2 icon=$3
  if [[ -f "$APPLICATIONS_DIR/$name.desktop" ||
    -f "/usr/share/applications/$name.desktop" ||
    -f "/usr/share/omarchy/applications/$name.desktop" ]]; then
    print_ok "$name web app (already installed)"
    return 0
  fi
  print_info "installing $name web app"
  if omarchy-webapp-install "$name" "$url" "$ICON_BASE/$icon.png"; then
    print_ok "$name web app"
  else
    print_error "Failed to install the $name web app."
    failed_installs+=("$name web app")
  fi
}

install_webapps() {
  local entry name url icon
  for entry in "$@"; do
    IFS='|' read -r name url icon <<<"$entry"
    install_webapp "$name" "$url" "$icon"
  done
}

# Hermes Agent comes from Omarchy's Hermes Desktop package, which also installs the runtime.
install_hermes() {
  if omarchy-install-hermes-cli --check; then
    print_ok "Hermes Agent (already installed)"
    return 0
  fi
  print_info "installing Hermes Agent"
  if omarchy-install-hermes-cli --now; then
    print_ok "Hermes Agent"
  else
    print_error "Failed to install Hermes Agent."
    failed_installs+=("hermes agent")
  fi
}

apply_terminal_font() {
  if [[ "$(omarchy-font-current 2>/dev/null)" == "$TERMINAL_FONT" ]]; then
    print_ok "$TERMINAL_FONT is already the system monospace font"
    return 0
  fi
  print_info "Setting the system monospace font to $TERMINAL_FONT..."
  if ! omarchy-font-set "$TERMINAL_FONT"; then
    print_error "Failed to set the font to $TERMINAL_FONT."
    failed_installs+=("terminal font")
  fi
}

# The Mac installer removes login items and new LaunchAgents after installing apps.
# On Omarchy that is XDG autostart: entries that appeared during this run are disabled.
autostart_entries() {
  local dir file
  for dir in "$USER_AUTOSTART_DIR" "$SYSTEM_AUTOSTART_DIR"; do
    for file in "$dir"/*.desktop; do
      [[ -e $file ]] && printf '%s\n' "$file"
    done
  done
}

autostart_snapshot() {
  autostart_before=$(autostart_entries)
}

autostart_disable_new() {
  local file name target
  while IFS= read -r file; do
    [[ -n $file ]] || continue
    if grep -Fxq -- "$file" <<<"$autostart_before"; then
      continue
    fi
    name=${file##*/}
    if [[ $file == "$USER_AUTOSTART_DIR/"* ]]; then
      target=$file
    else
      [[ -e "$USER_AUTOSTART_DIR/$name" ]] && continue
      mkdir -p "$USER_AUTOSTART_DIR"
      target="$USER_AUTOSTART_DIR/$name"
      if ! cp -- "$file" "$target"; then
        print_error "Could not create an override for autostart entry $name."
        failed_installs+=("autostart $name")
        continue
      fi
    fi
    if grep -q '^Hidden=' "$target"; then
      if ! sed -i 's/^Hidden=.*/Hidden=true/' "$target"; then
        print_error "Could not disable autostart entry $name."
        failed_installs+=("autostart $name")
        continue
      fi
    elif grep -q '^\[Desktop Entry\]$' "$target"; then
      if ! sed -i '/^\[Desktop Entry\]$/a Hidden=true' "$target"; then
        print_error "Could not disable autostart entry $name."
        failed_installs+=("autostart $name")
        continue
      fi
    else
      print_error "Could not disable invalid autostart entry $name."
      failed_installs+=("autostart $name")
      continue
    fi
    print_info "disabled new autostart entry: ${name%.desktop}"
  done < <(autostart_entries)
}

install_light() {
  install_packages "${light_packages[@]}"
  install_x86_packages "${light_x86_packages[@]}"
  install_webapps "${light_webapps[@]}"
  install_hermes
  apply_terminal_font
}

# Windows heavy adds GPU-specific tooling; Omarchy picks the Ollama backend for the GPU.
install_ollama_gpu() {
  if omarchy-hw-nvidia; then
    install_packages ollama-cuda
  else
    install_packages ollama-vulkan
  fi
}

install_heavy() {
  local installer
  install_packages "${heavy_packages[@]}"
  install_x86_packages "${heavy_x86_packages[@]}"
  install_ollama_gpu
  install_webapps "${heavy_webapps[@]}"
  print_info "Installing Steam with Omarchy's graphics drivers..."
  omarchy-install-gaming-steam || failed_installs+=("steam")
  if is_x86_64; then
    for installer in "${heavy_x86_gaming_installers[@]}"; do
      print_info "running $installer"
      "$installer" || failed_installs+=("$installer")
    done
  else
    print_warning "Skipping ${heavy_x86_gaming_installers[*]}: not published for this architecture."
  fi
}

install_apps() {
  local tier=$1
  autostart_snapshot
  install_light
  [[ $tier == heavy ]] && install_heavy
  autostart_disable_new
}

# Local dictation keeps speech on this machine. Omarchy's fresh installs use cloud Superwhisper.
install_local_dictation() {
  print_info "Switching dictation to local Voxtype..."
  omarchy-install-dictation-voxtype || failed_installs+=("voxtype dictation")
}

# The Windows script sets the .NET and PowerShell opt-outs; the Mac script puts screenshots in
# ~/Documents/Screenshots. Both are session variables, so they live in uwsm's env.d.
write_session_env() {
  local env_file="$ENV_DIR/50-pc-setup"
  local temp_file screenshot_env omarchy_screenshot_env
  print_info "Writing telemetry opt-outs and the screenshot folder to $env_file..."
  if ! mkdir -p "$ENV_DIR" "$SCREENSHOT_DIR"; then
    print_error "Could not create $ENV_DIR or $SCREENSHOT_DIR."
    failed_installs+=("session environment")
    return 0
  fi
  if [[ -L $env_file ]]; then
    print_error "Refusing to replace the symlink at $env_file."
    failed_installs+=("session environment")
    return 0
  fi
  if ! temp_file=$(mktemp "$env_file.XXXXXX"); then
    print_error "Could not create a temporary session environment file."
    failed_installs+=("session environment")
    return 0
  fi
  if [[ -f $env_file ]] && ! awk '
    !/^export DOTNET_CLI_TELEMETRY_OPTOUT=/ &&
    !/^export POWERSHELL_TELEMETRY_OPTOUT=/ &&
    !/^export OMASNAP_SCREENSHOT_DIR=/ &&
    !/^export OMARCHY_SCREENSHOT_DIR=/
  ' "$env_file" >"$temp_file"; then
    rm -f -- "$temp_file"
    print_error "Could not read the existing session environment file."
    failed_installs+=("session environment")
    return 0
  fi
  printf -v screenshot_env 'export OMASNAP_SCREENSHOT_DIR=%q' "$SCREENSHOT_DIR"
  printf -v omarchy_screenshot_env 'export OMARCHY_SCREENSHOT_DIR=%q' "$SCREENSHOT_DIR"
  if cat >>"$temp_file" <<EOF; then
# Written by pc-setup (omarchy/install.sh). Delete this file to undo; applies at next login.
export DOTNET_CLI_TELEMETRY_OPTOUT=1
export POWERSHELL_TELEMETRY_OPTOUT=1
${screenshot_env}
${omarchy_screenshot_env}
EOF
    if mv -f -- "$temp_file" "$env_file"; then
      print_ok "session environment"
      return 0
    fi
  fi
  rm -f -- "$temp_file"
  print_error "Could not write $env_file."
  failed_installs+=("session environment")
}

# Mac clears DNS, trash, caches and logs.
clean_system() {
  print_info "Flushing the DNS cache..."
  if resolvectl flush-caches || sudo resolvectl flush-caches; then
    print_ok "dns cache"
  else
    failed_installs+=("dns cache flush")
  fi

  print_info "Emptying the trash..."
  if gio trash --empty; then
    print_ok "trash"
  else
    failed_installs+=("empty trash")
  fi

  print_info "Removing cached packages that are no longer installed..."
  if sudo pacman -Sc --noconfirm; then
    print_ok "package cache"
  else
    failed_installs+=("package cache cleanup")
  fi

  print_info "Trimming the system journal to 14 days..."
  if sudo journalctl --vacuum-time=14d; then
    print_ok "journal"
  else
    failed_installs+=("journal cleanup")
  fi
}

# Mac enables its application firewall; Omarchy ships ufw, so make sure it is running.
ensure_firewall() {
  if ! command -v ufw >/dev/null 2>&1; then
    print_warning "ufw is not installed; skipping the firewall check."
    return 0
  fi
  if systemctl is-active --quiet ufw.service && systemctl is-enabled --quiet ufw.service; then
    print_ok "firewall (ufw) is active"
    return 0
  fi
  print_info "Enabling the ufw firewall..."
  if sudo systemctl enable --now ufw.service; then
    print_ok "firewall (ufw)"
  else
    failed_installs+=("ufw firewall")
  fi
}

install_optimizations() {
  install_local_dictation
  write_session_env
  clean_system
  ensure_firewall
}

confirm() {
  local answer
  printf '%s%s [y/N]: %s' "$AMBER" "$1" "$RESET"
  read -r answer || return 1
  [[ $answer =~ ^[Yy]$ ]]
}

menu_item() {
  printf '  %s%s%s ' "$BRIGHT" "$1" "$RESET"
  printf '%s' "$GREEN"
  typewrite "$2" 0.004
  printf '%s\n' "$RESET"
}

print_menu() {
  menu_item "[1]" "Install Light - core apps, developer tools, CLI tools, fonts and Hermes"
  menu_item "[2]" "Install Heavy - Light plus VPN, cloud web apps, remote desktop, gaming and monitoring"
  menu_item "[3]" "Install Optimizations - local dictation, privacy, cache cleanup and firewall (advanced)"
  menu_item "[4]" "Install All - Heavy followed by optimizations"
  print_warning "App installation also disables autostart entries added during the run."
  menu_item "[0]" "Exit"
  echo ""
}

matrix_rain
show_banner "${OMARCHY_BANNER[@]}"
printf '\n'
boot_line "booting setup menu" "$GREEN" " OK "
boot_line "light tier: $(( ${#light_packages[@]} + ${#light_x86_packages[@]} )) packages, ${#light_webapps[@]} web apps" "$GREEN" "READY"
boot_line "heavy tier: $(( ${#heavy_packages[@]} + ${#heavy_x86_packages[@]} + ${#heavy_x86_gaming_installers[@]} )) packages, ${#heavy_webapps[@]} web apps, Steam" "$GREEN" "READY"
boot_line "awaiting selection" "$AMBER" ">>"
printf '\n'
print_menu

while true; do
  if ! read -r -p "${BRIGHT}> ${RESET}Select an option [0-4]: " choice; then
    print_error "No option selected."
    exit 1
  fi
  case "$choice" in
    0) exit 0 ;;
    1) install_apps light ;;
    2) install_apps heavy ;;
    3)
      print_warning "Optimizations switch dictation to local Voxtype, write session environment"
      print_warning "defaults, empty the trash, prune the package cache and journal, and check the firewall."
      if confirm "Are you sure you want to continue?"; then
        install_optimizations
      else
        print_info "Skipped optimizations."
      fi
      ;;
    4)
      print_warning "This installs the heavy apps and runs the advanced optimizations."
      print_warning "Optimizations include system changes and cache/log clearing."
      if ! confirm "Continue?"; then
        print_info "Installation cancelled."
        exit 0
      fi
      install_apps heavy
      install_optimizations
      ;;
    party) party_mode; print_menu; continue ;;
    *) print_warning "Please enter 0-4."; continue ;;
  esac
  break
done

if (( ${#failed_installs[@]} > 0 )); then
  print_error "SYSTEM DEGRADED: setup finished with failures: ${failed_installs[*]}"
  print_warning "Run this script again after fixing the errors above."
  exit 1
fi

printf '\n%s' "$BRIGHT"
typewrite "SYSTEM READY. Restart Omarchy to finish applying changes." 0.01
printf '%s\n' "$RESET"
