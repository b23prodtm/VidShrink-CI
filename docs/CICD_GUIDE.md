# VidShrink – Guide CI/CD complet
## GitHub + CircleCI + Fastlane + App Store

---

## Vue d'ensemble du pipeline

```
Développeur
    │
    ├─ git push (branche feature)
    │       ↓
    │   GitHub Actions : PR Checks
    │   • SwiftLint
    │   • Validation CircleCI config
    │   • Commentaire récap sur la PR
    │
    ├─ Merge → main
    │       ↓
    │   CircleCI : Workflow "integration"
    │   • lint → test → build + archive
    │   • Upload automatique sur TestFlight
    │   • Notification Slack
    │
    └─ git tag v1.2.0 && git push --tags
            ↓
        CircleCI : Workflow "release"
        • lint → test → screenshots
        • Approbation manuelle (hold)
        • Build + archive + soumission App Store
        • GitHub Release créée automatiquement
        • Notification Slack
```

---

## 1. Mise en place du repo GitHub

```bash
# Cloner le projet
git clone https://github.com/votre-org/VidShrink.git
cd VidShrink

# Copier les fichiers CI dans le projet
cp -r /chemin/vers/VidShrink-CI/. .

# Premier commit CI
git add .
git commit -m "ci: add CircleCI + Fastlane pipeline"
git push origin main
```

### Protection de la branche `main`
Dans GitHub > Settings > Branches > Add rule :
- ✅ Require a pull request before merging
- ✅ Require status checks to pass (SwiftLint, validate-circleci)
- ✅ Require branches to be up to date
- ✅ Include administrators

---

## 2. Configuration CircleCI

### Connexion du projet
1. Aller sur https://app.circleci.com
2. **Projects** → **Set Up Project** → sélectionner `VidShrink`
3. Choisir **Fastest: Use the .circleci/config.yml in my repo**

### Créer les Contexts (secrets partagés)

Aller dans **Organization Settings > Contexts** et créer deux contexts :

#### Context : `apple-credentials`

| Variable | Description | Comment l'obtenir |
|----------|-------------|-------------------|
| `APPLE_TEAM_ID` | ID de votre équipe Apple Developer | developer.apple.com > Account > Membership |
| `APPLE_ID` | Votre Apple ID | Votre email dev Apple |
| `APP_STORE_CONNECT_TEAM_ID` | ID numérique App Store Connect | URL d'App Store Connect |
| `ASC_KEY_ID` | ID de la clé API App Store Connect | ASC > Users > Keys |
| `ASC_ISSUER_ID` | Issuer ID App Store Connect | ASC > Users > Keys |
| `ASC_KEY_CONTENT` | Contenu .p8 en **base64** | `base64 -i AuthKey_XXXX.p8` |
| `DISTRIBUTION_CERT_P12_BASE64` | Certificat distribution en base64 | Voir §3 |
| `DISTRIBUTION_CERT_PASSWORD` | Mot de passe du .p12 | Celui choisi à l'export |
| `APP_PROVISIONING_PROFILE_BASE64` | Profil app en base64 | Voir §4 |
| `WIDGET_PROVISIONING_PROFILE_BASE64` | Profil widget en base64 | Voir §4 |
| `KEYCHAIN_PASSWORD` | Mot de passe keychain CI (aléatoire) | `openssl rand -base64 32` |
| `MATCH_GIT_URL` | URL du repo privé des certificats | Créer un repo privé |
| `MATCH_PASSWORD` | Mot de passe chiffrement Match | `openssl rand -base64 32` |
| `REVIEW_CONTACT_EMAIL` | Email contact App Store Review | Votre email |
| `REVIEW_CONTACT_PHONE` | Téléphone contact Review | Votre numéro |

#### Context : `slack-credentials`

| Variable | Description |
|----------|-------------|
| `SLACK_ACCESS_TOKEN` | Token bot Slack (`xoxb-...`) |
| `SLACK_CHANNEL_ID` | ID du canal (ex: `C0XXXXXXXXX`) |

---

## 3. Certificat de distribution Apple

```bash
# Sur votre Mac, ouvrir Trousseau d'accès
# Aller dans Préférences Système > Apple Developer > Certificats
# Exporter le certificat "Apple Distribution: Votre Nom" en .p12

# Encoder en base64 pour CircleCI
base64 -i certificate.p12 -o certificate_b64.txt
cat certificate_b64.txt
# Copier le contenu dans DISTRIBUTION_CERT_P12_BASE64
```

---

## 4. Provisioning Profiles

```bash
# Télécharger depuis developer.apple.com > Profiles
# Ou générer via Fastlane Match :
bundle exec fastlane certs type:appstore

# Encoder les profils
base64 -i VidShrink_AppStore.mobileprovision > app_profile_b64.txt
base64 -i VidShrink_Widget_AppStore.mobileprovision > widget_profile_b64.txt
```

---

## 5. App Store Connect API Key

```bash
# Aller sur https://appstoreconnect.apple.com/access/api
# Créer une clé avec rôle "App Manager"
# Télécharger le fichier AuthKey_XXXXXXXXXX.p8

# Encoder en base64
base64 -i AuthKey_XXXXXXXXXX.p8
# → Copier dans ASC_KEY_CONTENT
```

---

## 6. Fastlane Match (gestion des certificats en équipe)

```bash
# Créer un repo privé GitHub pour stocker les certificats chiffrés
# ex: github.com/votre-org/vidshrink-certs (PRIVÉ)

# Initialiser Match
bundle exec fastlane match init
# → Entrer l'URL du repo privé

# Générer et stocker les certificats
bundle exec fastlane match development
bundle exec fastlane match appstore

# En CI, Match est en mode readonly (défini dans Matchfile)
```

---

## 7. Flux de travail quotidien

### Développement
```bash
# Nouvelle feature
git checkout -b feat/compression-av1
# ... développement ...
git commit -m "feat(compression): add AV1 codec support"
git push origin feat/compression-av1
# → Ouvrir une PR → GitHub Actions lance les vérifications
```

### Release vers TestFlight
```bash
# Merger la PR sur main
# → CircleCI lance automatiquement le workflow "integration"
# → Build + TestFlight en ~20-30 minutes
```

### Release App Store
```bash
# Créer et pousser un tag de version
git tag v1.2.0
git push origin v1.2.0

# → CircleCI déclenche le workflow "release"
# → Build + Screenshots + Hold (approbation manuelle)
# → Approuver dans CircleCI → Soumission App Store
```

---

## 8. Secrets GitHub (pour GitHub Actions)

Dans GitHub > Settings > Secrets and variables > Actions :

| Secret | Valeur |
|--------|--------|
| `CIRCLECI_TOKEN` | Token CircleCI (pour validation config) |
| `CIRCLECI_PROJECT_URL` | URL CircleCI du projet |
| `SLACK_BOT_TOKEN` | Token bot Slack |
| `SLACK_CHANNEL_ID` | ID canal Slack |

---

## 9. Durées estimées des pipelines

| Workflow | Durée approximative | Coût CircleCI (crédits) |
|----------|--------------------|-----------------------|
| PR (lint + build debug) | ~8 min | ~400 crédits |
| Integration (test + TestFlight) | ~25 min | ~1 200 crédits |
| Release (test + screenshots + App Store) | ~55 min | ~2 800 crédits |
| Nightly screenshots | ~45 min | ~2 200 crédits |

> Resource class utilisée : `macos.m1.large.gen1`
> Plan CircleCI recommandé : Performance (inclut les executors macOS M1)

---

## 10. Dépannage fréquent

### ❌ `No signing certificate found`
```bash
# Régénérer les certificats
bundle exec fastlane match nuke distribution
bundle exec fastlane match appstore
```

### ❌ `Build number already used`
Le numéro de build CircleCI (`$CIRCLE_BUILD_NUM`) garantit l'unicité.
Si conflit, incrémenter manuellement dans Xcode ou via :
```bash
xcrun agvtool new-version -all $(($(xcrun agvtool what-version -terse) + 1))
```

### ❌ `TestFlight processing timeout`
Augmenter `wait_processing_timeout_duration` dans le Fastfile (défaut : 600s).

### ❌ `SwiftLint: command not found`
```bash
brew install swiftlint
# ou via Mint :
mint install realm/SwiftLint
```

### ❌ Screenshots failing on simulator
Vérifier que les simulateurs sont bien installés :
```bash
xcrun simctl list devices available
```
