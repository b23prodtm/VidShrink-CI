#!/usr/bin/env bash
# scripts/setup.sh
# Script d'initialisation du projet VidShrink pour un nouveau développeur
# Usage : ./scripts/setup.sh
# ─────────────────────────────────────────────────────────────────────

set -euo pipefail

# ──────────────────────────────────────────
# Détection de l'OS (macOS ou Linux CI)
# ──────────────────────────────────────────
OS="unknown"
case "$(uname -s)" in
  Darwin) OS="macos" ;;
  Linux)  OS="linux" ;;
esac

# Couleurs (désactivées si pas de terminal interactif)
if [ -t 1 ] && command -v tput &>/dev/null && tput colors &>/dev/null; then
  RED='\033[0;31m'
  GREEN='\033[0;32m'
  YELLOW='\033[1;33m'
  BLUE='\033[0;34m'
  CYAN='\033[0;36m'
  NC='\033[0m'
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
# 1. Vérification de l'environnement
# ──────────────────────────────────────────
log "Vérification de l'environnement (OS : $OS)..."

REQUIRED_MACOS="14.0"
REQUIRED_XCODE="15.3"

if [ "$OS" = "macos" ]; then
  # Vérification version macOS
  MACOS_VERSION=$(sw_vers -productVersion 2>/dev/null || /usr/bin/sw_vers -productVersion)
  if [[ "$(printf '%s\n' "$REQUIRED_MACOS" "$MACOS_VERSION" | sort -V | head -n1)" != "$REQUIRED_MACOS" ]]; then
    err "macOS $REQUIRED_MACOS requis (installé : $MACOS_VERSION). Mettez à jour votre Mac."
  fi
  ok "macOS $MACOS_VERSION"

  # Vérification Xcode
  XCODE_PATH=$(xcode-select -p 2>/dev/null || true)
  if [ -z "$XCODE_PATH" ]; then
    err "Xcode non trouvé. Installez Xcode $REQUIRED_XCODE depuis le Mac App Store."
  fi
  XCODE_VERSION=$(xcodebuild -version 2>/dev/null | head -1 | awk '{print $2}' || echo "inconnu")
  ok "Xcode $XCODE_VERSION ($XCODE_PATH)"

elif [ "$OS" = "linux" ]; then
  warn "Linux détecté – mode validation uniquement (pas de build Xcode)."
  warn "Ce script est conçu pour macOS. Seules les étapes compatibles seront exécutées."
  SKIP_XCODE=true
  SKIP_BREW=true

else
  err "OS non supporté : $(uname -s). Ce projet nécessite macOS pour les builds iOS."
fi

# ──────────────────────────────────────────
# 2. Homebrew (macOS uniquement)
# ──────────────────────────────────────────
if [ "${SKIP_BREW:-false}" = "false" ]; then
  log "Vérification Homebrew..."
  if ! command -v brew &> /dev/null; then
    warn "Homebrew non trouvé. Installation..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    # Ajout au PATH selon l'architecture (Apple Silicon vs Intel)
    if [ -f "/opt/homebrew/bin/brew" ]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
    fi
  fi
  ok "Homebrew $(brew --version | head -1)"
fi

# ──────────────────────────────────────────
# 3. Ruby + Bundler
# ──────────────────────────────────────────
log "Configuration Ruby..."

REQUIRED_RUBY="3.2"   # version minimale (4.x accepté)

if [ "$OS" = "macos" ]; then
  # Sur macOS : rbenv via Homebrew
  if ! command -v rbenv &> /dev/null; then
    log "Installation rbenv via Homebrew..."
    brew install rbenv ruby-build
    SHELL_RC="$HOME/.zshrc"
    [ -n "${BASH_VERSION:-}" ] && SHELL_RC="$HOME/.bashrc"
    echo 'eval "$(rbenv init -)"' >> "$SHELL_RC"
    eval "$(rbenv init -)"
  fi
  # Utiliser le Ruby système s'il est >= 3.2, sinon installer via rbenv
  CURRENT_RUBY=$(ruby --version 2>/dev/null | awk '{print $2}' | cut -d. -f1,2 || echo "0")
  NEEDED_MAJOR=3; NEEDED_MINOR=2
  CURRENT_MAJOR=$(echo "$CURRENT_RUBY" | cut -d. -f1)
  CURRENT_MINOR=$(echo "$CURRENT_RUBY" | cut -d. -f2)
  RUBY_OK=false
  if [ "$CURRENT_MAJOR" -gt "$NEEDED_MAJOR" ] 2>/dev/null; then
    RUBY_OK=true
  elif [ "$CURRENT_MAJOR" -eq "$NEEDED_MAJOR" ] && [ "$CURRENT_MINOR" -ge "$NEEDED_MINOR" ] 2>/dev/null; then
    RUBY_OK=true
  fi
  if [ "$RUBY_OK" = "false" ]; then
    log "Ruby trop ancien ($CURRENT_RUBY) – installation de la dernière stable via rbenv..."
    rbenv install --skip-existing "$(rbenv install -l | grep -E '^\s+[0-9]+\.[0-9]+\.[0-9]+$' | tail -1 | tr -d ' ')"
    rbenv local "$(rbenv install -l | grep -E '^\s+[0-9]+\.[0-9]+\.[0-9]+$' | tail -1 | tr -d ' ')"
  fi

elif [ "$OS" = "linux" ]; then
  # Sur Linux : utiliser le Ruby système ou rbenv si disponible
  if command -v rbenv &> /dev/null; then
    eval "$(rbenv init -)" 2>/dev/null || true
  elif command -v ruby &> /dev/null; then
    ok "Ruby système détecté : $(ruby --version)"
  else
    warn "Ruby non trouvé. Installez-le via votre gestionnaire de paquets."
    warn "  Ubuntu/Debian : sudo apt install ruby-full"
    warn "  Fedora        : sudo dnf install ruby"
  fi
fi

ok "Ruby $(ruby --version 2>/dev/null || echo 'non détecté')"

if command -v ruby &> /dev/null; then
  log "Installation des gems (Fastlane + plugins)..."
  gem install bundler --no-document --silent 2>/dev/null || \
    gem install bundler --no-document --silent --user-install

  # Déclarer les plateformes darwin pour que Bundler télécharge
  # les gems précompilées (arm64-darwin / x86_64-darwin) au lieu
  # de compiler depuis les sources (sysrandom, json, ffi, racc…).
  log "Déclaration des plateformes Bundler..."
  bundle lock --add-platform arm64-darwin   2>/dev/null || true
  bundle lock --add-platform x86_64-darwin  2>/dev/null || true
  bundle lock --add-platform ruby           2>/dev/null || true

  bundle install --quiet
  ok "Gems installées"
else
  warn "Ruby absent – gems non installées. Nécessaire uniquement sur macOS pour les builds."
fi

# ──────────────────────────────────────────
# 4. SwiftLint
# ──────────────────────────────────────────
log "SwiftLint..."
if [ "$OS" = "macos" ]; then
  if ! command -v swiftlint &> /dev/null; then
    brew install swiftlint
  fi
  ok "SwiftLint $(swiftlint version)"
elif [ "$OS" = "linux" ]; then
  # SwiftLint disponible via snap ou téléchargement sur Linux
  if command -v swiftlint &> /dev/null; then
    ok "SwiftLint $(swiftlint version)"
  else
    warn "SwiftLint non disponible sur Linux – sera exécuté via Docker en CI."
    warn "  Installation optionnelle : snap install swiftlint"
  fi
fi

# ──────────────────────────────────────────
# 5. CircleCI CLI (pour validation locale)
# ──────────────────────────────────────────
log "CircleCI CLI..."
if ! command -v circleci &> /dev/null; then
  if [ "$OS" = "macos" ]; then
    brew install circleci
  elif [ "$OS" = "linux" ]; then
    warn "Installation CircleCI CLI sur Linux..."
    curl -fLSs https://raw.githubusercontent.com/CircleCI-Public/circleci-cli/master/install.sh \
      | sudo bash 2>/dev/null || warn "Installation CircleCI CLI échouée – sudo requis"
  fi
fi
if command -v circleci &> /dev/null; then
  ok "CircleCI CLI $(circleci version 2>/dev/null | head -1)"
else
  warn "CircleCI CLI non installé – validation manuelle impossible"
fi

# ──────────────────────────────────────────
# 6. Git hooks
# ──────────────────────────────────────────
log "Configuration Git hooks..."

HOOKS_DIR=".git/hooks"
mkdir -p "$HOOKS_DIR"

# pre-commit : SwiftLint sur les fichiers staged
cat > "$HOOKS_DIR/pre-commit" << 'HOOK'
#!/usr/bin/env bash
# SwiftLint sur les fichiers Swift modifiés
STAGED=$(git diff --cached --name-only --diff-filter=ACM | grep "\.swift$")
if [ -n "$STAGED" ]; then
  echo "🔍 SwiftLint sur les fichiers modifiés..."
  echo "$STAGED" | xargs swiftlint lint --quiet
  EXIT_CODE=$?
  if [ $EXIT_CODE -ne 0 ]; then
    echo "❌ SwiftLint a trouvé des erreurs. Corrigez avant de committer."
    exit $EXIT_CODE
  fi
  echo "✅ SwiftLint OK"
fi
HOOK
chmod +x "$HOOKS_DIR/pre-commit"

# commit-msg : format conventionnel
cat > "$HOOKS_DIR/commit-msg" << 'HOOK'
#!/usr/bin/env bash
# Vérifie le format des messages de commit
COMMIT_MSG=$(cat "$1")
PATTERN="^(feat|fix|docs|style|refactor|test|ci|chore|perf|build|revert)(\(.+\))?: .{3,}"
if ! [[ "$COMMIT_MSG" =~ $PATTERN ]]; then
  echo "❌ Format de commit invalide."
  echo ""
  echo "Format requis : <type>(<scope>): <description>"
  echo "Types valides : feat, fix, docs, style, refactor, test, ci, chore, perf, build, revert"
  echo ""
  echo "Exemples :"
  echo "  feat(compression): add AV1 codec support"
  echo "  fix(library): crash on empty photo library"
  echo "  ci: update CircleCI macOS resource class"
  exit 1
fi
HOOK
chmod +x "$HOOKS_DIR/commit-msg"

ok "Git hooks installés (pre-commit SwiftLint + commit-msg)"

# ──────────────────────────────────────────
# 7. Fichier .env local (credentials dev)
# ──────────────────────────────────────────
log "Configuration environnement local..."

if [ ! -f ".env.local" ]; then
  cp ".env.example" ".env.local" 2>/dev/null || cat > ".env.local" << 'ENV'
# .env.local – Ne PAS committer ce fichier !
# Remplissez avec vos credentials Apple Developer

APPLE_ID=votre@email.com
APPLE_TEAM_ID=VOTRE_TEAM_ID
APP_STORE_CONNECT_TEAM_ID=123456789

# App Store Connect API Key
ASC_KEY_ID=ABCD1234EF
ASC_ISSUER_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
ASC_KEY_CONTENT=     # Contenu du fichier .p8 en base64

# Match (certificats)
MATCH_GIT_URL=git@github.com:votre-org/vidshrink-certs.git
MATCH_PASSWORD=votre_mot_de_passe_match

# Keychain local
KEYCHAIN_PASSWORD=local_dev_keychain

# Slack (optionnel en local)
SLACK_CHANNEL_ID=C0XXXXXXXXX
SLACK_ACCESS_TOKEN=xoxb-...
ENV
  warn ".env.local créé – remplissez vos credentials Apple Developer"
else
  ok ".env.local déjà présent"
fi

# ──────────────────────────────────────────
# 8. Résolution des dépendances Swift
# ──────────────────────────────────────────
log "Résolution des packages Swift..."
if [ "$OS" = "macos" ] && [ -f "VidShrink.xcodeproj/project.pbxproj" ]; then
  xcodebuild -resolvePackageDependencies \
    -project VidShrink.xcodeproj \
    -scheme VidShrink \
    -quiet
  ok "Packages Swift résolus"
elif [ ! -f "VidShrink.xcodeproj/project.pbxproj" ]; then
  warn "VidShrink.xcodeproj non trouvé – résolution SPM ignorée"
else
  warn "Résolution SPM ignorée (nécessite macOS + Xcode)"
fi

# ──────────────────────────────────────────
# 9. Validation de la config CircleCI
# ──────────────────────────────────────────
log "Validation de la config CircleCI..."
if command -v circleci &> /dev/null && [ -f ".circleci/config.yml" ]; then
  if circleci config validate .circleci/config.yml 2>/dev/null; then
    ok ".circleci/config.yml valide"
  else
    warn "Validation CircleCI échouée (token requis pour validation complète)"
  fi
elif [ -f ".circleci/config.yml" ]; then
  ok ".circleci/config.yml présent (CLI non installé – validation ignorée)"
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
  echo -e "${YELLOW}Note Linux :${NC} ce script est optimisé pour macOS."
  echo "  Les étapes Xcode/SwiftLint/SPM ont été ignorées."
  echo "  Pour builder l'app iOS, utilisez un Mac ou l'executor CircleCI macOS."
  echo ""
fi

echo "Prochaines étapes :"
echo ""
echo -e "  1. ${YELLOW}Éditez .env.local${NC} avec vos credentials Apple Developer"
echo -e "  2. ${YELLOW}Configurez les secrets CircleCI${NC} :"
echo "       https://app.circleci.com/settings/project/github/votre-org/VidShrink/environment-variables"
echo -e "  3. ${YELLOW}Initialisez Match${NC} pour les certificats (macOS) :"
echo "       bundle exec fastlane certs type:development"
if [ "$OS" = "macos" ]; then
echo -e "  4. ${YELLOW}Ouvrez Xcode${NC} :"
echo "       open VidShrink.xcodeproj"
fi
echo ""
echo "Commandes utiles :"
echo -e "  ${CYAN}bundle exec fastlane test${NC}              ← Tests unitaires"
echo -e "  ${CYAN}bundle exec fastlane build_debug${NC}       ← Build simulateur"
echo -e "  ${CYAN}bundle exec fastlane beta${NC}              ← Upload TestFlight"
echo -e "  ${CYAN}bundle exec fastlane release${NC}           ← Soumettre App Store"
echo -e "  ${CYAN}git tag v1.0.0 && git push --tags${NC}      ← Déclencher la release"
echo ""
