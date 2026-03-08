#!/usr/bin/env bash
# scripts/setup.sh
# Script d'initialisation du projet VidShrink pour un nouveau développeur
# Plateformes supportées : macOS 14+, Ubuntu/Debian, Fedora/RHEL, openSUSE
# Usage : ./scripts/setup.sh
# ─────────────────────────────────────────────────────────────────────

set -euo pipefail

# ──────────────────────────────────────────
# Détection OS + distro Linux
# ──────────────────────────────────────────
OS="unknown"
DISTRO=""
PKG_MANAGER=""

case "$(uname -s)" in
  Darwin)
    OS="macos"
    ;;
  Linux)
    OS="linux"
    if [ -f /etc/os-release ]; then
      # shellcheck disable=SC1091
      . /etc/os-release
      DISTRO="${ID:-unknown}"
    fi
    if   command -v zypper  &>/dev/null; then PKG_MANAGER="zypper"
    elif command -v apt-get &>/dev/null; then PKG_MANAGER="apt"
    elif command -v dnf     &>/dev/null; then PKG_MANAGER="dnf"
    elif command -v yum     &>/dev/null; then PKG_MANAGER="yum"
    elif command -v pacman  &>/dev/null; then PKG_MANAGER="pacman"
    fi
    ;;
esac

# ──────────────────────────────────────────
# Couleurs
# ──────────────────────────────────────────
if [ -t 1 ] && command -v tput &>/dev/null && tput colors &>/dev/null 2>&1; then
  RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
  BLUE='\033[0;34m'; CYAN='\033[0;36m'; NC='\033[0m'
else
  RED=''; GREEN=''; YELLOW=''; BLUE=''; CYAN=''; NC=''
fi

log()  { echo -e "${BLUE}[setup]${NC} $1"; }
ok()   { echo -e "${GREEN}  ✓${NC} $1"; }
warn() { echo -e "${YELLOW}  ⚠${NC}  $1"; }
err()  { echo -e "${RED}  ✗${NC} $1"; exit 1; }

echo ""
echo -e "${CYAN}╔══════════════════════════════════════╗${NC}"
echo -e "${CYAN}║     VidShrink – Setup Dev            ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════╝${NC}"
echo ""

# ──────────────────────────────────────────
# Résumé environnement détecté
# ──────────────────────────────────────────
if [ "$OS" = "macos" ]; then
  log "Environnement : macOS $(sw_vers -productVersion 2>/dev/null || echo '?')"
elif [ "$OS" = "linux" ]; then
  log "Environnement : Linux / distro=${DISTRO:-inconnu} / pkg=${PKG_MANAGER:-inconnu}"
  warn "Linux détecté – les builds iOS nécessitent macOS + Xcode."
  warn "Ce script configure les outils Ruby/CI disponibles sur Linux."
else
  err "OS non supporté : $(uname -s)"
fi

# ──────────────────────────────────────────
# 1. macOS : vérification Xcode
# ──────────────────────────────────────────
if [ "$OS" = "macos" ]; then
  log "Vérification macOS + Xcode..."
  REQUIRED_MACOS="14.0"
  MACOS_VERSION=$(sw_vers -productVersion)
  if [[ "$(printf '%s\n' "$REQUIRED_MACOS" "$MACOS_VERSION" | sort -V | head -n1)" != "$REQUIRED_MACOS" ]]; then
    err "macOS $REQUIRED_MACOS requis (installé : $MACOS_VERSION)."
  fi
  ok "macOS $MACOS_VERSION"
  XCODE_PATH=$(xcode-select -p 2>/dev/null || true)
  if [ -z "$XCODE_PATH" ]; then
    err "Xcode non trouvé. Installez Xcode 15.3+ depuis le Mac App Store."
  fi
  XCODE_VERSION=$(xcodebuild -version 2>/dev/null | head -1 | awk '{print $2}' || echo "inconnu")
  ok "Xcode $XCODE_VERSION ($XCODE_PATH)"
fi

# ──────────────────────────────────────────
# 2. macOS : Homebrew
# ──────────────────────────────────────────
if [ "$OS" = "macos" ]; then
  log "Vérification Homebrew..."
  if ! command -v brew &>/dev/null; then
    warn "Homebrew non trouvé. Installation..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    [ -f "/opt/homebrew/bin/brew" ] && eval "$(/opt/homebrew/bin/brew shellenv)"
  fi
  ok "Homebrew $(brew --version | head -1)"
fi

# ──────────────────────────────────────────
# 3. Ruby >= 3.2
# ──────────────────────────────────────────
log "Vérification Ruby (>= 3.2 requis)..."

REQUIRED_MAJOR=3; REQUIRED_MINOR=2

ruby_version_ok() {
  local ver maj min
  ver=$(ruby --version 2>/dev/null | awk '{print $2}' | cut -d. -f1,2) || return 1
  maj=$(echo "$ver" | cut -d. -f1)
  min=$(echo "$ver" | cut -d. -f2)
  [ "$maj" -gt "$REQUIRED_MAJOR" ] 2>/dev/null && return 0
  [ "$maj" -eq "$REQUIRED_MAJOR" ] && [ "$min" -ge "$REQUIRED_MINOR" ] 2>/dev/null && return 0
  return 1
}

if ruby_version_ok; then
  ok "Ruby $(ruby --version)"
else
  if [ "$OS" = "macos" ]; then
    if ! command -v rbenv &>/dev/null; then
      log "Installation rbenv..."
      brew install rbenv ruby-build
      SHELL_RC="$HOME/.zshrc"
      [ -n "${BASH_VERSION:-}" ] && SHELL_RC="$HOME/.bashrc"
      echo 'eval "$(rbenv init -)"' >> "$SHELL_RC"
      eval "$(rbenv init -)"
    fi
    LATEST=$(rbenv install -l 2>/dev/null | grep -E '^\s+[0-9]+\.[0-9]+\.[0-9]+$' | tail -1 | tr -d ' ')
    log "Installation Ruby $LATEST via rbenv..."
    rbenv install --skip-existing "$LATEST"
    rbenv local "$LATEST"
    ok "Ruby $(ruby --version)"

  elif [ "$OS" = "linux" ]; then
    warn "Ruby >= $REQUIRED_MAJOR.$REQUIRED_MINOR non trouvé. Installez-le :"
    case "$PKG_MANAGER" in
      zypper)
        warn "  sudo zypper install ruby ruby-devel gcc make"
        warn "  (openSUSE Tumbleweed : ruby est généralement en 3.x)"
        ;;
      apt)
        warn "  sudo apt install ruby-full ruby-dev build-essential"
        ;;
      dnf|yum)
        warn "  sudo dnf install ruby ruby-devel gcc make"
        ;;
      pacman)
        warn "  sudo pacman -S ruby base-devel"
        ;;
      *)
        warn "  Installez ruby >= $REQUIRED_MAJOR.$REQUIRED_MINOR manuellement."
        warn "  Voir : https://github.com/rbenv/rbenv"
        ;;
    esac
    warn "Relancez ce script après installation."
  fi
fi

# ──────────────────────────────────────────
# 4. Bundler + gems Fastlane
# ──────────────────────────────────────────
if command -v ruby &>/dev/null && ruby_version_ok; then
  log "Installation Bundler + gems Fastlane..."

  # Sur Linux : vérifier que les outils de compilation C sont présents
  # (requis pour json, sysrandom, ffi, racc…)
  if [ "$OS" = "linux" ]; then
    MISSING_BUILD=false
    command -v gcc  &>/dev/null || MISSING_BUILD=true
    command -v make &>/dev/null || MISSING_BUILD=true
    case "$PKG_MANAGER" in
      zypper) rpm -q ruby-devel &>/dev/null 2>&1 || MISSING_BUILD=true ;;
      apt)    dpkg -s ruby-dev  &>/dev/null 2>&1 || MISSING_BUILD=true ;;
      dnf|yum) rpm -q ruby-devel &>/dev/null 2>&1 || MISSING_BUILD=true ;;
    esac

    if [ "$MISSING_BUILD" = "true" ]; then
      warn "Outils de compilation C manquants – requis pour certaines gems (json, ffi…)"
      case "$PKG_MANAGER" in
        zypper) warn "  sudo zypper install gcc make ruby-devel" ;;
        apt)    warn "  sudo apt install build-essential ruby-dev" ;;
        dnf)    warn "  sudo dnf install gcc make ruby-devel" ;;
        *)      warn "  Installez gcc, make et les headers Ruby." ;;
      esac
    fi
  fi

  gem install bundler --no-document --silent 2>/dev/null || \
    gem install bundler --no-document --silent --user-install

  if [ -f "Gemfile" ]; then
    log "Résolution des plateformes Bundler..."
    # Déclarer toutes les plateformes cibles dans Gemfile.lock :
    # - darwin  : gems précompilées pour macOS (pas de compilation C)
    # - linux   : gems compilées localement
    bundle lock --add-platform arm64-darwin  2>/dev/null || true
    bundle lock --add-platform x86_64-darwin 2>/dev/null || true
    bundle lock --add-platform x86_64-linux  2>/dev/null || true
    bundle lock --add-platform ruby          2>/dev/null || true
    bundle install --quiet
    ok "Gems installées"
  else
    warn "Gemfile introuvable – lancez ce script depuis la racine du projet."
  fi
else
  warn "Ruby absent ou trop ancien – gems non installées."
fi

# ──────────────────────────────────────────
# 5. SwiftLint
# ──────────────────────────────────────────
log "SwiftLint..."
if [ "$OS" = "macos" ]; then
  command -v swiftlint &>/dev/null || brew install swiftlint
  ok "SwiftLint $(swiftlint version)"
elif [ "$OS" = "linux" ]; then
  if command -v swiftlint &>/dev/null; then
    ok "SwiftLint $(swiftlint version)"
  else
    warn "SwiftLint absent – s'exécutera en CI (executor macOS CircleCI)."
    case "$PKG_MANAGER" in
      zypper) warn "  sudo zypper install swiftlint  # si disponible dans les dépôts" ;;
      apt)    warn "  snap install swiftlint" ;;
      *)      warn "  https://github.com/realm/SwiftLint#installation" ;;
    esac
  fi
fi

# ──────────────────────────────────────────
# 6. CircleCI CLI
# ──────────────────────────────────────────
log "CircleCI CLI..."
if ! command -v circleci &>/dev/null; then
  if [ "$OS" = "macos" ]; then
    brew install circleci
  elif [ "$OS" = "linux" ]; then
    warn "Installation CircleCI CLI..."
    curl -fLSs https://raw.githubusercontent.com/CircleCI-Public/circleci-cli/master/install.sh \
      | sudo bash 2>/dev/null \
      || warn "Installation automatique échouée. Voir : https://circleci.com/docs/local-cli/"
  fi
fi
if command -v circleci &>/dev/null; then
  ok "CircleCI CLI $(circleci version 2>/dev/null | head -1)"
else
  warn "CircleCI CLI absent – validation locale du config.yml impossible"
fi

# ──────────────────────────────────────────
# 7. Git hooks
# ──────────────────────────────────────────
log "Git hooks..."
if [ ! -d ".git" ]; then
  warn "Pas de répertoire .git – lancez depuis la racine du repo Git."
else
  mkdir -p ".git/hooks"

  cat > ".git/hooks/pre-commit" << 'HOOK'
#!/usr/bin/env bash
STAGED=$(git diff --cached --name-only --diff-filter=ACM | grep "\.swift$")
if [ -n "$STAGED" ]; then
  echo "🔍 SwiftLint..."
  echo "$STAGED" | xargs swiftlint lint --quiet
  if [ $? -ne 0 ]; then
    echo "❌ Erreurs SwiftLint. Corrigez avant de committer."
    exit 1
  fi
  echo "✅ SwiftLint OK"
fi
HOOK
  chmod +x ".git/hooks/pre-commit"

  cat > ".git/hooks/commit-msg" << 'HOOK'
#!/usr/bin/env bash
MSG=$(cat "$1")
PATTERN="^(feat|fix|docs|style|refactor|test|ci|chore|perf|build|revert)(\(.+\))?: .{3,}"
if ! [[ "$MSG" =~ $PATTERN ]]; then
  echo "❌ Format de commit invalide."
  echo "   Requis : <type>(<scope>): <description>"
  echo "   Types  : feat fix docs style refactor test ci chore perf build revert"
  exit 1
fi
HOOK
  chmod +x ".git/hooks/commit-msg"
  ok "Git hooks installés"
fi

# ──────────────────────────────────────────
# 8. .env.local
# ──────────────────────────────────────────
log "Fichier .env.local..."
if [ ! -f ".env.local" ]; then
  cat > ".env.local" << 'ENV'
# .env.local – Ne PAS committer !
APPLE_ID=votre@email.com
APPLE_TEAM_ID=VOTRE_TEAM_ID
APP_STORE_CONNECT_TEAM_ID=123456789
ASC_KEY_ID=ABCD1234EF
ASC_ISSUER_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
ASC_KEY_CONTENT=
MATCH_GIT_URL=git@github.com:votre-org/vidshrink-certs.git
MATCH_PASSWORD=votre_mot_de_passe_match
KEYCHAIN_PASSWORD=local_dev_keychain
SLACK_CHANNEL_ID=C0XXXXXXXXX
SLACK_ACCESS_TOKEN=xoxb-...
ENV
  warn ".env.local créé – remplissez vos credentials Apple"
else
  ok ".env.local déjà présent"
fi

# ──────────────────────────────────────────
# 9. SPM (macOS uniquement)
# ──────────────────────────────────────────
if [ "$OS" = "macos" ] && [ -f "VidShrink.xcodeproj/project.pbxproj" ]; then
  log "Résolution SPM..."
  xcodebuild -resolvePackageDependencies -project VidShrink.xcodeproj -scheme VidShrink -quiet
  ok "Packages Swift résolus"
fi

# ──────────────────────────────────────────
# 10. Validation config CircleCI
# ──────────────────────────────────────────
log "Validation config CircleCI..."
if command -v circleci &>/dev/null && [ -f ".circleci/config.yml" ]; then
  circleci config validate .circleci/config.yml 2>/dev/null \
    && ok ".circleci/config.yml valide" \
    || warn "Validation CircleCI échouée (token requis pour validation complète)"
elif [ -f ".circleci/config.yml" ]; then
  ok ".circleci/config.yml présent (CLI absent – validation ignorée)"
else
  warn ".circleci/config.yml introuvable"
fi

# ──────────────────────────────────────────
# RÉSUMÉ
# ──────────────────────────────────────────
echo ""
echo -e "${GREEN}╔══════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  ✅  Environnement configuré avec succès  ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════╝${NC}"
echo ""

if [ "$OS" = "linux" ]; then
  echo -e "${YELLOW}Note (${DISTRO:-Linux}) :${NC} builds iOS non disponibles sur Linux."
  echo "  Configuré : Ruby, Bundler, Git hooks, .env.local, CircleCI CLI"
  echo ""
fi

echo "Prochaines étapes :"
echo -e "  1. ${YELLOW}Éditez .env.local${NC} avec vos credentials Apple Developer"
echo -e "  2. ${YELLOW}Configurez les secrets CircleCI${NC}"
echo -e "  3. ${YELLOW}Fastlane Match${NC} (macOS) : bundle exec fastlane certs type:development"
[ "$OS" = "macos" ] && echo -e "  4. ${YELLOW}Xcode${NC} : open VidShrink.xcodeproj"
echo ""
echo "Commandes Fastlane :"
echo -e "  ${CYAN}bundle exec fastlane test${NC}         ← Tests"
echo -e "  ${CYAN}bundle exec fastlane build_debug${NC}  ← Build simulateur"
echo -e "  ${CYAN}bundle exec fastlane beta${NC}         ← Upload TestFlight"
echo -e "  ${CYAN}bundle exec fastlane release${NC}      ← App Store"
echo -e "  ${CYAN}git tag v1.0.0 && git push --tags${NC} ← Déclencher la release"
echo ""
