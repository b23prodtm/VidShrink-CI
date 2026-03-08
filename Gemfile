# Gemfile
# Dépendances Ruby pour Fastlane – VidShrink CI/CD
#
# NOTE : ce projet utilise `bundle config force_ruby_platform true`
# (voir .bundle/config) pour éviter toute compilation d'extension C native
# (json, racc, ffi, etc.) en CI et en local.
# Ne pas supprimer .bundle/config du repo.

source "https://rubygems.org"

ruby ">= 3.2"

# ── Core Fastlane ─────────────────────────────────────────────────────────────
gem "fastlane", "~> 2.220"

# ── Plugins Fastlane (sans dépendances C natives) ─────────────────────────────
gem "fastlane-plugin-changelog"    # Changelog auto depuis les commits Git
gem "fastlane-plugin-versioning"   # Gestion avancée des versions semver
# fastlane-plugin-badge retiré : dépend de `badge` → `mini_magick` → ImageMagick
# (binaire natif). Utiliser `appicon` ou ajouter le badge manuellement en CI.

# ── Rubocop (local uniquement, jamais en CI) ──────────────────────────────────
# Lance `ENABLE_RUBOCOP=1 bundle install` en local si vous voulez rubocop.
if ENV["ENABLE_RUBOCOP"] == "1"
  gem "rubocop",             require: false
  gem "rubocop-performance", require: false
end

# ── Plugins déclarés dans fastlane/Pluginfile ─────────────────────────────────
plugins_path = File.join(File.dirname(__FILE__), "fastlane", "Pluginfile")
eval_gemfile(plugins_path) if File.exist?(plugins_path)
