#!/usr/bin/env bash
set -euo pipefail

# Usage: ./install-occt.sh /path/to/OCCT_folder [optional:/path/to/icon.(png|svg)]
# Example: ./install-occt.sh ~/Downloads/OCCT ~/Downloads/OCCT/icon.png

APP_NAME="OCCT"
APP_ID="occt"
OPT_DIR="/opt/${APP_ID}"
BIN_LINK="/usr/local/bin/${APP_ID}"
DESKTOP_FILE="/usr/share/applications/${APP_ID}.desktop"

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 /path/to/OCCT_folder [optional:/path/to/icon.(png|svg)]" >&2
  exit 1
fi

SRC_DIR="$(realpath "$1")"
ICON_SRC="${2:-}"
ICON_DST_PNG="${OPT_DIR}/${APP_ID}.png"
ICON_DST_SVG="${OPT_DIR}/${APP_ID}.svg"

if [[ ! -d "$SRC_DIR" ]]; then
  echo "Error: '$SRC_DIR' is not a directory." >&2
  exit 1
fi

# Find the main executable:
# 1) Prefer 'OCCT' in the top level of SRC_DIR
# 2) Otherwise, take the first executable file at top level
EXE_CANDIDATE="${SRC_DIR}/OCCT"
if [[ -x "$EXE_CANDIDATE" && -f "$EXE_CANDIDATE" ]]; then
  EXE_NAME="$(basename "$EXE_CANDIDATE")"
else
  # shellcheck disable=SC2010
  EXE_NAME="$(
    (cd "$SRC_DIR" && ls -1A) \
      | while read -r f; do
          [[ -f "$SRC_DIR/$f" && -x "$SRC_DIR/$f" ]] && echo "$f"
        done | head -n1
  )"
  if [[ -z "${EXE_NAME}" ]]; then
    echo "Error: Could not find an executable in '$SRC_DIR'. Make sure 'OCCT' is executable (chmod +x)." >&2
    exit 1
  fi
fi

echo "→ Installing ${APP_NAME} from: $SRC_DIR"
echo "→ Using executable: $EXE_NAME"

# Copy into /opt/occt (mirror directory content)
sudo mkdir -p "$OPT_DIR"
sudo cp -rT "$SRC_DIR" "$OPT_DIR"

# Ensure the main executable is executable
sudo chmod +x "${OPT_DIR}/${EXE_NAME}"

# Optionally install icon
if [[ -n "$ICON_SRC" ]]; then
  if [[ ! -f "$ICON_SRC" ]]; then
    echo "Warning: Icon '$ICON_SRC' not found; skipping custom icon."
  else
    case "${ICON_SRC##*.}" in
      png|PNG) sudo cp "$ICON_SRC" "$ICON_DST_PNG" ;;
      svg|SVG) sudo cp "$ICON_SRC" "$ICON_DST_SVG" ;;
      *)
        echo "Warning: Icon should be .png or .svg; skipping. (Given: $ICON_SRC)"
        ;;
    esac
  fi
else
  # Try to pick a bundled icon if present
  if compgen -G "${SRC_DIR}/*.png" > /dev/null; then
    FIRST_PNG="$(ls -1 "${SRC_DIR}"/*.png | head -n1)"
    sudo cp "$FIRST_PNG" "$ICON_DST_PNG"
  elif compgen -G "${SRC_DIR}/*.svg" > /dev/null; then
    FIRST_SVG="$(ls -1 "${SRC_DIR}"/*.svg | head -n1)"
    sudo cp "$FIRST_SVG" "$ICON_DST_SVG"
  fi
fi

# Create/refresh terminal command symlink
sudo ln -sf "${OPT_DIR}/${EXE_NAME}" "$BIN_LINK"

# Decide Icon= path for desktop entry
if [[ -f "$ICON_DST_PNG" ]]; then
  ICON_PATH="$ICON_DST_PNG"
elif [[ -f "$ICON_DST_SVG" ]]; then
  ICON_PATH="$ICON_DST_SVG"
else
  ICON_PATH="${OPT_DIR}/icon.png"  # fallback if bundle had one with that name
fi

# Create desktop file
TMP_DESKTOP="$(mktemp)"
cat > "$TMP_DESKTOP" <<EOF
[Desktop Entry]
Name=${APP_NAME}
Exec=${APP_ID}
Icon=${ICON_PATH}
Type=Application
Categories=Utility;System;
Terminal=false
StartupNotify=true
EOF

sudo install -m 644 "$TMP_DESKTOP" "$DESKTOP_FILE"
rm -f "$TMP_DESKTOP"

# Make sure .desktop is readable and update DB
sudo chmod 644 "$DESKTOP_FILE"
# update-desktop-database can return non-zero if no mimeinfo cache; ignore errors
sudo update-desktop-database || true

echo "✅ ${APP_NAME} installed."
echo "   • Executable: ${OPT_DIR}/${EXE_NAME}"
echo "   • Command: ${APP_ID}"
echo "   • Launcher: ${DESKTOP_FILE}"
echo "   • Icon: ${ICON_PATH:-'(none)'}"
echo
echo "Tip: You can now run '${APP_ID}' from the terminal or find '${APP_NAME}' in your app launcher."
