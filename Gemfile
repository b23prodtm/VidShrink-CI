# Gemfile
# Dépendances Ruby pour Fastlane – VidShrink CI/CD
#
# json est une gem C obligatoire dans la chaîne fastlane.
# Sur les executors CircleCI macOS (Xcode CLT présent), elle compile normalement.
# On l'épingle ici pour éviter que Bundler tente d'installer une version
# incompatible avec le Ruby embarqué dans l'executor.

source "https://rubygems.org"

ruby ">= 3.2"

# ── json : épinglé pour éviter les conflits de version avec Ruby stdlib ────────
# json >= 2.7 est bundlée avec Ruby 3.3+. On accepte la version du runtime.
gem "json", ">= 2.7"

# ── Core Fastlane ─────────────────────────────────────────────────────────────
gem "fastlane", "~> 2.220"

# ── Plugins Fastlane ──────────────────────────────────────────────────────────
gem "fastlane-plugin-changelog"    # Changelog auto depuis les commits Git
gem "fastlane-plugin-versioning"   # Gestion avancée des versions semver

# ── Rubocop (local uniquement avec ENABLE_RUBOCOP=1, jamais en CI) ────────────
if ENV["ENABLE_RUBOCOP"] == "1"
  gem "rubocop",             require: false
  gem "rubocop-performance", require: false
end

# ── Plugins déclarés dans fastlane/Pluginfile ─────────────────────────────────
plugins_path = File.join(File.dirname(__FILE__), "fastlane", "Pluginfile")
eval_gemfile(plugins_path) if File.exist?(plugins_path)
