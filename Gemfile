# Gemfile
# Dépendances Ruby pour Fastlane – VidShrink CI/CD
#
# Les gems à extension C (json, sysrandom, ffi, unf_ext, msgpack…)
# sont pré-installées par le step "Pre-install C-extension gems" dans
# .circleci/config.yml, AVANT bundle install.
# Xcode CLT (gcc/make) est disponible sur les executors CircleCI macOS.

source "https://rubygems.org"

ruby ">= 3.2"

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
