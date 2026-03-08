# Gemfile
# Dépendances Ruby pour Fastlane

source "https://rubygems.org"

ruby ">= 3.2"

# Core Fastlane
gem "fastlane", "~> 2.220"

# Plugins utiles
gem "fastlane-plugin-changelog"       # Génération automatique de changelog
gem "fastlane-plugin-versioning"      # Gestion avancée des versions
gem "fastlane-plugin-badge"           # Badge sur l'icône pour les betas

# Qualité de code
gem "rubocop", require: false
gem "rubocop-performance", require: false

plugins_path = File.join(File.dirname(__FILE__), 'fastlane', 'Pluginfile')
eval_gemfile(plugins_path) if File.exist?(plugins_path)
