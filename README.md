# VidShrink

> Application iOS native de compression vidéo — réduisez le poids de vos vidéos directement depuis votre Photothèque, sans perte de qualité visible.

[![CircleCI](https://dl.circleci.com/status-badge/img/gh/b23prodtm/VidShrink-CI/tree/main.svg?style=svg)](https://dl.circleci.com/status-badge/redirect/gh/b23prodtm/VidShrink-CI/tree/main)
[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-iOS%2016.4%2B-lightgrey)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-5.9-orange)](https://swift.org)
[![Xcode](https://img.shields.io/badge/Xcode-15.3-blue)](https://developer.apple.com/xcode/)

---

## Fonctionnalités

- **Sélection multiple** depuis la Photothèque (PHPhotoLibrary)
- **Codecs** : HEVC (H.265), H.264, AV1, ProRes
- **Curseur de compression** avec estimation du gain en temps réel
- **Compression en arrière-plan** via BackgroundTasks + Live Activity (Dynamic Island)
- **Notifications** à la fin de chaque lot
- **Gestion de l'original** après compression :
  - Conserver les deux fichiers
  - Remplacer l'original (suppression atomique)
  - Archiver l'original dans l'album « VidShrink Originaux »

---

## Prérequis

| Outil | Version minimale |
|---|---|
| Xcode | 15.3 |
| iOS deployment target | 16.4 |
| macOS (développement) | 14.0 Sonoma |
| Ruby | 3.2 |
| Bundler | 2.x |

---

## Installation

### 1. Cloner le repo

```bash
git clone git@github.com:votre-org/VidShrink.git
cd VidShrink
```

### 2. Initialiser l'environnement

```bash
chmod +x scripts/setup.sh
./scripts/setup.sh
```

Le script installe automatiquement Homebrew, rbenv, Ruby, Bundler, Fastlane, SwiftLint et les Git hooks. Il supporte macOS, Ubuntu/Debian, Fedora et openSUSE Tumbleweed.

### 3. Configurer les credentials Apple

```bash
# Éditez le fichier généré par setup.sh
nano .env.local
```

### 4. Ouvrir dans Xcode

```bash
open VidShrink.xcodeproj
```

> ⚠️ Les tests sur simulateur sont limités — PHPhotoLibrary nécessite un device physique.

---

## Structure du projet

```
VidShrink/
├── App/
│   ├── VidShrinkApp.swift          # Point d'entrée, AppDelegate, BGTaskScheduler
│   └── ContentView.swift           # NavigationStack racine
├── Models/
│   └── VideoAsset.swift            # VideoAsset, CompressionJob, CompressionSettings, ReplaceMode
├── ViewModels/
│   ├── VideoLibraryViewModel.swift # Chargement, tri et sélection des vidéos
│   └── CompressionViewModel.swift  # État de la compression, Combine publishers
├── Views/
│   ├── VideoLibraryView.swift      # Écran 1 : bibliothèque + sélection
│   ├── CompressionConfigView.swift # Écran 2 : codec + qualité + mode remplacement
│   └── CompressionProgressView.swift # Écrans 3 & 4 : progression + résultats
├── Services/
│   ├── VideoLibraryService.swift   # PHPhotoLibrary actor, métadonnées AVAsset
│   ├── CompressionService.swift    # AVAssetExportSession, queue séquentielle
│   └── NotificationService.swift  # UNUserNotifications + ActivityKit
└── Extensions/
    └── Extensions.swift
```

---

## CI/CD

Le pipeline CI/CD est géré par **CircleCI** + **Fastlane** + **GitHub Actions**.

### Workflows CircleCI

| Déclencheur | Workflow | Durée estimée |
|---|---|---|
| Push sur toute branche | `pull-request` (lint + tests + build debug) | ~8 min |
| Push sur `main` | `integration` (lint + tests + TestFlight) | ~25 min |
| Tag `v*.*.*` | `release` (approbation manuelle → App Store) | ~55 min |
| Chaque nuit à 2h UTC | `nightly` (screenshots automatiques) | ~20 min |

### Commandes Fastlane

```bash
bundle exec fastlane test           # Tests unitaires
bundle exec fastlane build_debug    # Build simulateur (sans signature)
bundle exec fastlane beta           # Upload vers TestFlight
bundle exec fastlane release        # Soumettre sur l'App Store
bundle exec fastlane certs          # Synchroniser les certificats (Match)
```

### Déclencher une release

```bash
git tag v1.0.0
git push origin v1.0.0
# → Lance le workflow release sur CircleCI
# → Crée un GitHub Release draft
# → Notifie Slack
```

### Secrets CircleCI requis

Configurez ces variables dans **CircleCI > Project Settings > Environment Variables** (contexte `apple-credentials`) :

| Variable | Description |
|---|---|
| `APPLE_ID` | Votre identifiant Apple Developer |
| `APPLE_TEAM_ID` | Team ID (10 caractères) |
| `ASC_KEY_ID` | ID de la clé App Store Connect API |
| `ASC_ISSUER_ID` | Issuer ID App Store Connect |
| `ASC_KEY_CONTENT` | Contenu du fichier `.p8` encodé en base64 |
| `MATCH_GIT_URL` | URL du repo privé des certificats Fastlane Match |
| `MATCH_PASSWORD` | Mot de passe de chiffrement Match |
| `KEYCHAIN_PASSWORD` | Mot de passe du keychain temporaire CI |
| `DISTRIBUTION_CERT_P12_BASE64` | Certificat de distribution encodé base64 |
| `DISTRIBUTION_CERT_PASSWORD` | Mot de passe du certificat P12 |

---

## Configuration Xcode requise

### Info.plist

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>VidShrink accède à vos vidéos pour les compresser.</string>
<key>NSPhotoLibraryAddUsageDescription</key>
<string>VidShrink sauvegarde les vidéos compressées dans votre Photothèque.</string>
<key>BGTaskSchedulerPermittedIdentifiers</key>
<array>
    <string>com.vidshrink.compression</string>
</array>
<key>UIBackgroundModes</key>
<array>
    <string>processing</string>
    <string>fetch</string>
</array>
```

### Capabilities

- **Background Modes** : Background processing + Background fetch
- **App Groups** : `group.com.vidshrink` (partagé entre l'app et le widget)
- **Push Notifications** (pour les notifications de fin de compression)

### Targets

| Target | Bundle ID |
|---|---|
| VidShrink | `com.vidshrink.app` |
| VidShrinkWidget | `com.vidshrink.app.widget` |

---

## Développement local

### Git hooks

Les hooks sont installés automatiquement par `setup.sh` :

- **pre-commit** : SwiftLint sur les fichiers `.swift` modifiés (ignoré si SwiftLint absent)
- **commit-msg** : Validation du format [Conventional Commits](https://www.conventionalcommits.org/)

Format requis :
```
<type>(<scope>): <description>

feat(compression): add AV1 codec support
fix(library): crash on empty photo library
ci: update CircleCI executor to Xcode 15.4
```

### Compatibilité Linux / openSUSE Tumbleweed

Le script `setup.sh` fonctionne sur Linux (Ubuntu, Fedora, openSUSE Tumbleweed) pour configurer Ruby, Bundler et les Git hooks. Les builds iOS nécessitent macOS + Xcode.

Sur openSUSE Tumbleweed :
```bash
sudo zypper install ruby ruby-devel gcc make
./scripts/setup.sh
```

---

## Licence

```
Copyright 2024 www.b23prodtm.info

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
```

Voir le fichier [LICENSE](LICENSE) pour le texte complet.

---

## Contribuer

Les contributions sont les bienvenues. Ouvrez une issue ou une pull request en suivant le format Conventional Commits. Toute contribution soumise sera licenciée sous Apache 2.0.
