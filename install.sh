#!/usr/bin/env bash
# ForgeAI Cross-Platform One-Line Installer & Auto-Updater for MT5
# Supports: Linux, macOS, Wine, CrossOver, Git Bash, WSL & Windows
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/ikhode/forgeai/main/install.sh | bash

set -e

BOLD="\033[1m"
CYAN="\033[36m"
GREEN="\033[32m"
YELLOW="\033[33m"
RED="\033[31m"
RESET="\033[0m"

echo -e "${CYAN}${BOLD}==========================================================${RESET}"
echo -e "${CYAN}${BOLD}     ForgeAI Cross-Platform Framework Installer for MT5   ${RESET}"
echo -e "${CYAN}${BOLD}==========================================================${RESET}"

OS="$(uname -s 2>/dev/null || echo "Unknown")"
SEARCH_PATHS=()

# 1. Detect MetaTrader 5 directories based on OS / Environment
case "$OS" in
    Darwin*) # macOS (Native, Wine, CrossOver, PlayOnMac)
        SEARCH_PATHS+=(
            "$HOME/Library/Application Support/net.metaquotes.metatrader5/drive_c/users/$USER/AppData/Roaming/MetaQuotes/Terminal"
            "$HOME/Library/Application Support/com.codeweavers.CrossOver/Bottles"
            "$HOME/.wine/drive_c/users/$USER/AppData/Roaming/MetaQuotes/Terminal"
        )
        ;;
    Linux*) # Linux (Wine, Proton, PlayOnLinux)
        SEARCH_PATHS+=(
            "$HOME/.wine/drive_c/users/$USER/AppData/Roaming/MetaQuotes/Terminal"
            "$HOME/.local/share/Steam/steamapps/compatdata"
            "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/compatdata"
        )
        ;;
    MINGW*|MSYS*|CYGWIN*) # Windows (Git Bash, MSYS2, Cygwin)
        USER_APPDATA="$(cygpath "$APPDATA" 2>/dev/null || echo "$HOME/AppData/Roaming")"
        SEARCH_PATHS+=("$USER_APPDATA/MetaQuotes/Terminal")
        ;;
    *)
        SEARCH_PATHS+=(
            "$HOME/.wine/drive_c/users/$USER/AppData/Roaming/MetaQuotes/Terminal"
        )
        ;;
esac

# Find all MQL5 directories
MQL5_DIRS=()
for base in "${SEARCH_PATHS[@]}"; do
    if [ -d "$base" ]; then
        while IFS= read -r dir; do
            if [ -d "$dir/MQL5" ]; then
                MQL5_DIRS+=("$dir/MQL5")
            fi
        done < <(find "$base" -maxdepth 3 -type d 2>/dev/null)
    fi
done

if [ ${#MQL5_DIRS[@]} -eq 0 ]; then
    echo -e "${RED}[!] Could not automatically locate MT5 MQL5 data folders.${RESET}"
    echo -e "${YELLOW}Please ensure MetaTrader 5 is installed and has run at least once.${RESET}"
    exit 1
fi

echo -e "${YELLOW}[+] Detected ${#MQL5_DIRS[@]} MetaTrader 5 MQL5 environment(s):${RESET}"
for dir in "${MQL5_DIRS[@]}"; do
    echo -e "    -> $dir"
done

# 2. Download latest main.zip from GitHub
TEMP_DIR="$(mktemp -d 2>/dev/null || mktemp -d -t 'forgeai')"
TEMP_ZIP="$TEMP_DIR/forgeai.zip"

cleanup() {
    rm -rf "$TEMP_DIR" 2>/dev/null || true
}
trap cleanup EXIT

echo -e "\n${YELLOW}[+] Downloading latest ForgeAI framework from GitHub...${RESET}"
if command -v curl >/dev/null 2>&1; then
    curl -fsSL "https://github.com/ikhode/forgeai/archive/refs/heads/main.zip" -o "$TEMP_ZIP"
elif command -v wget >/dev/null 2>&1; then
    wget -q "https://github.com/ikhode/forgeai/archive/refs/heads/main.zip" -O "$TEMP_ZIP"
else
    echo -e "${RED}[!] Neither curl nor wget was found on your system.${RESET}"
    exit 1
fi

echo -e "${YELLOW}[+] Extracting archive...${RESET}"
unzip -q "$TEMP_ZIP" -d "$TEMP_DIR"

SOURCE_DIR="$TEMP_DIR/forgeai-main"

# 3. Copy to each MQL5 Include folder
for mql5 in "${MQL5_DIRS[@]}"; do
    TARGET_INC="$mql5/Include/ForgeAI"
    echo -e "\n${CYAN}[+] Installing ForgeAI to: $TARGET_INC${RESET}"

    mkdir -p "$mql5/Include"
    rm -rf "$TARGET_INC"
    cp -r "$SOURCE_DIR" "$TARGET_INC"

    # The audit suites are MQL5 programs, not includes: MetaTrader only runs them
    # from MQL5/Scripts. The repository keeps the canonical sources under
    # Include/ForgeAI/Scripts/ForgeAI_Audit and this step deploys them.
    AUDIT_SRC="$SOURCE_DIR/Scripts/ForgeAI_Audit"
    if [ -d "$AUDIT_SRC" ]; then
        AUDIT_DST="$mql5/Scripts/ForgeAI_Audit"
        mkdir -p "$AUDIT_DST"
        cp -f "$AUDIT_SRC"/*.mq5 "$AUDIT_DST"/ 2>/dev/null
        cp -f "$AUDIT_SRC"/*.mqh "$AUDIT_DST"/ 2>/dev/null
        echo -e "${GREEN}    [+] Audit suites deployed to: $AUDIT_DST${RESET}"
    fi
done

echo -e "\n${GREEN}${BOLD}==========================================================${RESET}"
echo -e "${GREEN}${BOLD}   SUCCESS! ForgeAI installed/updated successfully!        ${RESET}"
echo -e "${GREEN}${BOLD}==========================================================${RESET}"
echo -e "\n${BOLD}To use ForgeAI in your Expert Advisor or Indicator:${RESET}"
echo -e "${YELLOW}   #include <ForgeAI/ForgeAI.mqh>${RESET}"
echo -e "\n${BOLD}To update at any time in the future, re-run:${RESET}"
echo -e "${CYAN}   curl -fsSL https://raw.githubusercontent.com/ikhode/forgeai/main/install.sh | bash${RESET}\n"
