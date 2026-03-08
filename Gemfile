# Gemfile
# Dépendances Ruby pour Fastlane

source "https://rubygems.org"

ruby ">= 3.2"

# ── racc : forcer la version pré-compilée (pas de compilation C requise) ──────
# racc est une dépendance transitive de parser → rubocop-ast → rubocop.
# Sans cette ligne, Bundler tente de compiler l'extension C native, ce qui
# échoue si les headers Ruby ou gcc ne sont pas disponibles.
gem "racc", "~> 1.8", platforms: :ruby

# ── Core Fastlane ─────────────────────────────────────────────────────────────
gem "fastlane", "~> 2.220"

# ── Plugins Fastlane ──────────────────────────────────────────────────────────
gem "fastlane-plugin-changelog"    # Changelog auto depuis les commits Git
gem "fastlane-plugin-versioning"   # Gestion avancée des versions semver
gem "fastlane-plugin-badge"        # Badge beta sur l'icône de l'app

# ── Rubocop (optionnel, désactivé en CI par défaut) ───────────────────────────
# RuboCop et ses plugins transitifs (parser, rubocop-ast) compilent racc.
# On les inclut uniquement en local avec la variable ENABLE_RUBOCOP=1.
# En CI (CircleCI), SwiftLint remplace RuboCop pour l'analyse statique Swift.
if ENV["ENABLE_RUBOCOP"] == "1"
  gem "rubocop",             require: false
  gem "rubocop-performance", require: false
end

# ── Plugins déclarés dans fastlane/Pluginfile ─────────────────────────────────
plugins_path = File.join(File.dirname(__FILE__), "fastlane", "Pluginfile")
eval_gemfile(plugins_path) if File.exist?(plugins_path)
