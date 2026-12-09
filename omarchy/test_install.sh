#!/bin/bash
set -e
set -u

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/bin" "$work/home" "$work/sysautostart"
export OMARCHY_LOG="$work/omarchy.log"
export HOME="$work/home"
export PC_SETUP_SYSTEM_AUTOSTART_DIR="$work/sysautostart"

stub() {
  cat > "$work/bin/$1"
}

stub omarchy-pkg-add <<'STUB'
#!/bin/bash
echo "pkg:$1" >> "$OMARCHY_LOG"
case " ${MOCK_FAIL_PKG:-} " in
  *" $1 "*) exit 1 ;;
esac
STUB
stub omarchy-pkg-add-curated <<'STUB'
#!/bin/bash
echo "pkg:$1" >> "$OMARCHY_LOG"
if [[ ${MOCK_AUTOSTART:-0} == 1 && $1 == 1password ]]; then
  mkdir -p "$HOME/.config/autostart"
  printf '[Desktop Entry]\nName=New User App\n' > "$HOME/.config/autostart/new-user.desktop"
  printf '[Desktop Entry]\nName=New System App\nHidden=false\n' > "$PC_SETUP_SYSTEM_AUTOSTART_DIR/new-system.desktop"
fi
case " ${MOCK_FAIL_PKG:-} " in
  *" $1 "*) exit 1 ;;
esac
STUB
stub omarchy-install-gaming-steam <<'STUB'
#!/bin/bash
echo "steam" >> "$OMARCHY_LOG"
STUB
for gaming in heroic epic lutris; do
  stub "omarchy-install-gaming-$gaming" <<STUB
#!/bin/bash
echo "gaming:$gaming" >> "\$OMARCHY_LOG"
STUB
done
stub omarchy-install-dictation-voxtype <<'STUB'
#!/bin/bash
echo "voxtype" >> "$OMARCHY_LOG"
[[ "${MOCK_VOXTYPE_FAIL:-0}" != 1 ]]
STUB
stub omarchy-webapp-install <<'STUB'
#!/bin/bash
echo "webapp:$1|$2|$3" >> "$OMARCHY_LOG"
case " ${MOCK_FAIL_WEBAPP:-} " in
  *" $1 "*) exit 1 ;;
esac
STUB
stub omarchy-install-hermes-cli <<'STUB'
#!/bin/bash
echo "hermes:$1" >> "$OMARCHY_LOG"
if [[ $1 == --check ]]; then
  [[ "${MOCK_HERMES_INSTALLED:-0}" == 1 ]]
else
  [[ "${MOCK_HERMES_FAIL:-0}" != 1 ]]
fi
STUB
stub omarchy-font-set <<'STUB'
#!/bin/bash
echo "font:$1" >> "$OMARCHY_LOG"
STUB
stub omarchy-font-current <<'STUB'
#!/bin/bash
echo "${MOCK_FONT_CURRENT:-JetBrainsMono Nerd Font}"
STUB
stub omarchy-hw-nvidia <<'STUB'
#!/bin/bash
[[ "${MOCK_NVIDIA:-0}" == 1 ]]
STUB
stub uname <<'STUB'
#!/bin/bash
echo "${MOCK_ARCH:-x86_64}"
STUB
stub sudo <<'STUB'
#!/bin/bash
echo "sudo:$*" >> "$OMARCHY_LOG"
STUB
stub resolvectl <<'STUB'
#!/bin/bash
echo "resolvectl:$*" >> "$OMARCHY_LOG"
[[ "${MOCK_RESOLVECTL_FAIL:-0}" != 1 ]]
STUB
stub gio <<'STUB'
#!/bin/bash
echo "gio:$*" >> "$OMARCHY_LOG"
STUB
stub systemctl <<'STUB'
#!/bin/bash
echo "systemctl:$*" >> "$OMARCHY_LOG"
case "$1" in
  is-active) [[ "${MOCK_UFW_ACTIVE:-1}" == 1 ]] ;;
  is-enabled) [[ "${MOCK_UFW_ENABLED:-1}" == 1 ]] ;;
  *) exit 0 ;;
esac
STUB
stub ufw <<'STUB'
#!/bin/bash
exit 0
STUB
chmod +x "$work/bin/"*

export PATH="$work/bin:/usr/bin:/bin"

assert_line() {
  if ! grep -Fxq -- "$1" "$OMARCHY_LOG"; then
    echo "Expected '$1' in the install log" >&2
    cat "$OMARCHY_LOG" >&2
    exit 1
  fi
}

assert_no_line() {
  if grep -Fxq -- "$1" "$OMARCHY_LOG"; then
    echo "Unexpected '$1' in the install log" >&2
    exit 1
  fi
}

assert_no_match() {
  if grep -qiE -- "$1" "$OMARCHY_LOG"; then
    echo "Unexpected match for '$1' in the install log" >&2
    grep -iE -- "$1" "$OMARCHY_LOG" >&2
    exit 1
  fi
}

reset_home() {
  rm -rf "$work/home" "$work/sysautostart"
  mkdir -p "$work/home" "$work/sysautostart"
}

run_menu() {
  : > "$OMARCHY_LOG"
  printf '%s\n' "$1" | bash "$script_dir/install.sh" > "$work/output" 2>&1
}

ICONS="https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png"

# Light mirrors the Mac light apps, CLI tools and fonts.
reset_home
run_menu 1
assert_line 'pkg:helium-browser-bin'
assert_line 'pkg:claude-desktop'
assert_line 'pkg:openai-codex-desktop'
assert_line 'pkg:perplexity'
assert_no_line 'pkg:docker'
assert_line 'pkg:python-black'
assert_line 'pkg:ttf-firacode-nerd'
assert_line 'pkg:discord'
assert_line 'pkg:shellcheck'
assert_line 'pkg:tmog-bin'
assert_line "webapp:Postman|https://web.postman.co|$ICONS/postman.png"
if [[ -f /usr/share/applications/Zoom.desktop || -f /usr/share/omarchy/applications/Zoom.desktop ]]; then
  assert_no_match '^webapp:Zoom'
else
  assert_line "webapp:Zoom|https://app.zoom.us/wc/home|$ICONS/zoom.png"
fi
assert_line 'hermes:--check'
assert_line 'hermes:--now'
assert_line 'font:FiraCode Nerd Font Mono'
assert_no_line 'pkg:proton-vpn-gtk-app'
assert_no_line 'pkg:ollama-vulkan'
assert_no_line 'steam'
assert_no_line 'voxtype'
assert_no_match '^webapp:(Microsoft|Proton|Google Drive|Figma|Amazon)'

# Architecture-limited packages are skipped on aarch64, everything else still installs.
reset_home
MOCK_ARCH=aarch64 run_menu 1
assert_line 'pkg:claude-desktop'
assert_line 'pkg:ollama'
assert_no_line 'pkg:discord'
assert_no_line 'pkg:shellcheck'
assert_no_line 'pkg:tmog-bin'
assert_no_line 'pkg:microsoft-edge-stable-bin'
grep -q 'not published for this architecture' "$work/output"

# Existing Hermes, font and web apps are left alone.
reset_home
mkdir -p "$HOME/.local/share/applications"
: > "$HOME/.local/share/applications/Postman.desktop"
MOCK_HERMES_INSTALLED=1 MOCK_FONT_CURRENT="FiraCode Nerd Font Mono" run_menu 1
assert_line 'hermes:--check'
assert_no_line 'hermes:--now'
assert_no_match '^font:'
assert_no_match '^webapp:Postman'
if [[ -f /usr/share/applications/Zoom.desktop || -f /usr/share/omarchy/applications/Zoom.desktop ]]; then
  assert_no_match '^webapp:Zoom'
else
  assert_line "webapp:Zoom|https://app.zoom.us/wc/home|$ICONS/zoom.png"
fi

# Heavy adds the Mac/Windows heavy payload.
reset_home
run_menu 2
assert_line 'pkg:proton-vpn-gtk-app'
assert_line 'pkg:docker'
assert_line 'pkg:docker-compose'
assert_line 'pkg:docker-buildx'
assert_line 'pkg:remmina'
assert_line 'pkg:freerdp'
assert_line 'pkg:hwinfo'
assert_line 'pkg:ollama-vulkan'
assert_no_line 'pkg:ollama-cuda'
assert_line 'steam'
assert_line 'gaming:heroic'
assert_line 'gaming:epic'
assert_line 'gaming:lutris'
assert_line "webapp:Proton Mail|https://mail.proton.me|$ICONS/proton-mail.png"
assert_line "webapp:Proton Drive|https://drive.proton.me|$ICONS/proton-drive.png"
assert_line "webapp:Google Drive|https://drive.google.com|$ICONS/google-drive.png"
assert_line "webapp:Microsoft Teams|https://teams.cloud.microsoft/|$ICONS/microsoft-teams.png"
assert_line "webapp:Microsoft OneDrive|https://www.office.com/launch/onedrive|$ICONS/microsoft-onedrive.png"
assert_line "webapp:Figma|https://www.figma.com|$ICONS/figma.png"
assert_line "webapp:Amazon WorkSpaces|https://clients.amazonworkspaces.com/|$ICONS/amazon-web-services.png"
assert_no_line 'voxtype'
# Mac and Windows only carry Teams and OneDrive, not the rest of Microsoft 365.
assert_no_match '^webapp:Microsoft (Outlook|Word|Excel|PowerPoint)'

reset_home
MOCK_NVIDIA=1 run_menu 2
assert_line 'pkg:ollama-cuda'
assert_no_line 'pkg:ollama-vulkan'

reset_home
MOCK_ARCH=aarch64 run_menu 2
assert_line 'pkg:proton-vpn-gtk-app'
assert_line 'pkg:lm_sensors'
assert_line 'steam'
assert_no_line 'pkg:hwinfo'
assert_no_line 'gaming:heroic'
assert_no_line 'gaming:lutris'

# Optimizations need a confirmation.
reset_home
mkdir -p "$HOME/.config/uwsm/env.d"
printf 'export PC_SETUP_TEST_KEEP=preserved\nexport DOTNET_CLI_TELEMETRY_OPTOUT=0\n' \
  > "$HOME/.config/uwsm/env.d/50-pc-setup"
run_menu $'3\ny'
assert_line 'voxtype'
assert_line 'resolvectl:flush-caches'
assert_line 'gio:trash --empty'
assert_line 'sudo:pacman -Sc --noconfirm'
assert_line 'sudo:journalctl --vacuum-time=14d'
assert_line 'systemctl:is-active --quiet ufw.service'
assert_no_match '^sudo:systemctl'
assert_no_match '^pkg:'
assert_no_line 'steam'
env_file="$HOME/.config/uwsm/env.d/50-pc-setup"
grep -Fxq 'export DOTNET_CLI_TELEMETRY_OPTOUT=1' "$env_file"
grep -Fxq 'export POWERSHELL_TELEMETRY_OPTOUT=1' "$env_file"
[[ -d "$HOME/Documents/Screenshots" ]]
bash -n "$env_file"
source "$env_file"
[[ $PC_SETUP_TEST_KEEP == preserved ]]
[[ $OMASNAP_SCREENSHOT_DIR == "$HOME/Documents/Screenshots" ]]
[[ $OMARCHY_SCREENSHOT_DIR == "$HOME/Documents/Screenshots" ]]
[[ $(grep -c '^export DOTNET_CLI_TELEMETRY_OPTOUT=' "$env_file") == 1 ]]

reset_home
run_menu $'3\nn'
assert_no_line 'voxtype'
assert_no_match '^(resolvectl|gio|sudo)'
[[ ! -e "$HOME/.config/uwsm/env.d/50-pc-setup" ]]
grep -q 'Skipped optimizations' "$work/output"

# DNS flush falls back to sudo, and an inactive firewall is switched on.
reset_home
MOCK_RESOLVECTL_FAIL=1 MOCK_UFW_ACTIVE=0 MOCK_UFW_ENABLED=0 run_menu $'3\ny'
assert_line 'sudo:resolvectl flush-caches'
assert_line 'sudo:systemctl enable --now ufw.service'

reset_home
run_menu $'4\ny'
assert_line 'pkg:helium-browser-bin'
assert_line 'pkg:proton-vpn-gtk-app'
assert_line 'steam'
assert_line 'voxtype'
assert_line 'resolvectl:flush-caches'

reset_home
run_menu $'4\nn'
[[ ! -s "$OMARCHY_LOG" ]]
grep -q 'Installation cancelled' "$work/output"

# Autostart entries created during an install are disabled; existing ones are untouched.
reset_home
mkdir -p "$HOME/.config/autostart"
: > "$HOME/.config/autostart/old-user.desktop"
: > "$PC_SETUP_SYSTEM_AUTOSTART_DIR/old-system.desktop"
MOCK_AUTOSTART=1 run_menu 1
[[ -e "$HOME/.config/autostart/old-user.desktop" ]]
[[ ! -e "$HOME/.config/autostart/old-system.desktop" ]]
[[ -e "$HOME/.config/autostart/new-user.desktop" ]]
grep -Fxq 'Hidden=true' "$HOME/.config/autostart/new-user.desktop"
grep -Fxq 'Hidden=true' "$HOME/.config/autostart/new-system.desktop"
! grep -Fxq 'Hidden=false' "$HOME/.config/autostart/new-system.desktop"
[[ -e "$PC_SETUP_SYSTEM_AUTOSTART_DIR/new-system.desktop" ]]

# Menu handling.
reset_home
run_menu 0
[[ ! -s "$OMARCHY_LOG" ]]

printf '9\n0\n' | bash "$script_dir/install.sh" > "$work/output" 2>&1
[[ ! -s "$OMARCHY_LOG" ]]

: > "$OMARCHY_LOG"
printf 'party\n0\n' | bash "$script_dir/install.sh" > "$work/output" 2>&1
grep -q 'Party mode needs an interactive terminal' "$work/output"
[[ ! -s "$OMARCHY_LOG" ]]

: > "$OMARCHY_LOG"
if printf '9\n' | bash "$script_dir/install.sh" > "$work/output" 2>&1; then
  echo "Setup succeeded without a menu selection" >&2
  exit 1
fi
[[ ! -s "$OMARCHY_LOG" ]]

# Failures are reported and the run continues.
reset_home
: > "$OMARCHY_LOG"
if printf '1\n' | MOCK_FAIL_PKG=obsidian bash "$script_dir/install.sh" > "$work/output" 2>&1; then
  echo "Light succeeded after obsidian failed to install" >&2
  exit 1
fi
assert_line 'pkg:vlc'
grep -q 'obsidian' "$work/output"

reset_home
: > "$OMARCHY_LOG"
if printf '2\n' | MOCK_FAIL_WEBAPP="Figma" bash "$script_dir/install.sh" > "$work/output" 2>&1; then
  echo "Heavy succeeded after the Figma web app failed to install" >&2
  exit 1
fi
assert_line "webapp:Amazon WorkSpaces|https://clients.amazonworkspaces.com/|$ICONS/amazon-web-services.png"
grep -q 'Figma web app' "$work/output"

reset_home
: > "$OMARCHY_LOG"
if printf '1\n' | MOCK_HERMES_FAIL=1 bash "$script_dir/install.sh" > "$work/output" 2>&1; then
  echo "Light succeeded after Hermes failed to install" >&2
  exit 1
fi
grep -q 'hermes agent' "$work/output"

reset_home
: > "$OMARCHY_LOG"
if printf '3\ny\n' | MOCK_VOXTYPE_FAIL=1 bash "$script_dir/install.sh" > "$work/output" 2>&1; then
  echo "Dictation setup succeeded after Voxtype failed" >&2
  exit 1
fi
grep -q 'voxtype dictation' "$work/output"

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
for missing in "${required_commands[@]}"; do
  guard_bin="$work/guard-bin"
  rm -rf "$guard_bin"
  mkdir -p "$guard_bin"
  for present in "${required_commands[@]}"; do
    [[ $present == "$missing" ]] || ln -s "$work/bin/$present" "$guard_bin/$present"
  done
  if PATH="$guard_bin" /usr/bin/bash "$script_dir/install.sh" > "$work/output" 2>&1; then
    echo "The script ran without $missing" >&2
    exit 1
  fi
  grep -q "($missing is missing)" "$work/output"
done

echo "Omarchy installer tests passed."
