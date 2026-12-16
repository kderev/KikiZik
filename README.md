# KikiZik

Lecteur de musique cross-platform (macOS, Windows, Linux, iOS, Android) construit de zero en **Flutter / Dart**, propulse par un moteur **YouTube Music InnerTube** maison.

## Télécharger et installer

Les installateurs et les archives du code source sont disponibles dans [la dernière release](https://github.com/kderev/KikiZik/releases/latest). Sur téléphone, ouvrez la section **Assets** de la release pour afficher les fichiers.

| Système | Téléchargement | Installation |
| --- | --- | --- |
| macOS 12 ou ultérieur · Apple Silicon et Intel | [Télécharger le DMG](https://github.com/kderev/KikiZik/releases/latest/download/KikiZik-macOS-universal.dmg) | Ouvrez le DMG, glissez **KikiZik** dans **Applications**, puis ouvrez l’app depuis ce dossier. |
| Windows · x64 | [Télécharger l’installateur .exe](https://github.com/kderev/KikiZik/releases/latest/download/KikiZik-Windows-x64-Setup.exe) | Ouvrez le fichier et suivez l’assistant. |
| Ubuntu 24.04 et Debian 13 · amd64 | [Télécharger le paquet .deb](https://github.com/kderev/KikiZik/releases/latest#assets) | Choisissez `kikizik_<version>_amd64.deb` dans **Assets**, puis ouvrez-le avec votre installateur de paquets. |

Sur macOS, le DMG est distribué sans notarisation. Si macOS bloque la première ouverture pour ce motif, ouvrez [les réglages de confidentialité et de sécurité](https://support.apple.com/fr-fr/102445), puis cliquez sur **Ouvrir quand même** après avoir tenté d’ouvrir l’app. Sous Windows, l’installateur est distribué sans signature Authenticode.

Sous Linux, vous pouvez également installer le paquet depuis le dossier de téléchargement avec `sudo apt install ./kikizik_*_amd64.deb`.

Le code source de chaque version est disponible en ZIP et TAR.GZ dans [les fichiers de la release](https://github.com/kderev/KikiZik/releases/latest#assets). Les empreintes SHA-256 sont dans [SHA256SUMS.txt](https://github.com/kderev/KikiZik/releases/latest/download/SHA256SUMS.txt). Android et iOS se compilent depuis les sources avec Flutter.

## Aperçu

![Page Statistiques de KikiZik avec des données de démonstration](docs/screenshots/statistiques.jpg)

![Sélecteur de sortie audio de KikiZik sur macOS avec des appareils de démonstration](docs/screenshots/sortie-audio.jpg)

## Sortie audio et statistiques

- **Sortie audio** dans le lecteur. Sur macOS, choisissez **AirPlay** puis votre enceinte ou votre Apple TV dans **Son → Sortie**. Sur iOS, le lecteur présente le sélecteur AirPlay d’Apple. Les versions desktop proposent également les sorties audio reconnues par le moteur de lecture.
- **Statistiques** dans la navigation. Consultez le temps écouté, l’activité, les classements et le journal détaillé. Les données restent sur l’appareil. Après cinq secondes de lecture, un titre rejoint les écoutes récentes et les statistiques. Vous pouvez les effacer dans **Réglages → Historique d’écoute**. Les écoutes datées et leur durée sont comptabilisées à partir de la version 1.1.

## Architecture (100% originale)

- **`lib/core/ytmusic/`** — Moteur InnerTube v1 ecrit de zero en Dart :
  - `innertube_client.dart` : transport HTTP, gestion dynamique du `visitorData` et profils clients (`WEB_REMIX`, `ANDROID_VR`, `IOS`, `VISIONOS`).
  - `ytmusic_parsers.dart` : parseurs defensifs pour l'accueil, la recherche (tous filtres + suggestions), les albums, playlists, artistes et files radio `/next`.
  - `ytmusic_service.dart` : resolution multi-clients des flux audio directs (Opus `itag 251`, AAC `itag 140`, HLS) avec mise en cache et renouvellement avant expiration.
- **`lib/core/audio/`** — Controleur de lecture (`KikiZikPlayerController`) base sur `media_kit` (`libmpv`) : file d'attente, radio automatique en fin de file, aleatoire, repetition, volume et mute.
- **`lib/core/storage/`** — Stockage local (`LocalLibraryStore`) : favoris, historique d'ecoute, playlists locales, historique de recherche, preference de qualite et theme.
- **`lib/ui/`** — Interface sobre, responsive (barre laterale sur desktop, navigation basse sur mobile), lecteur persistant et raccourcis clavier (`Cmd/Ctrl+K` recherche, `Espace` lecture/pause, fleches gauche/droite ±5s).

## Lancer l'application

La révision du projet correspond à Flutter stable 3.50.1 (Dart 3.14). Depuis la racine du dépôt, exécuter `flutter pub get`, puis la commande correspondant au système hôte.

| Système | Prérequis desktop | Démarrage |
| --- | --- | --- |
| Linux | Clang, CMake, Ninja, pkg-config, en-têtes GTK 3 et C++, bibliothèque système libmpv et sortie audio | `flutter run -d linux` |
| Windows | Visual Studio avec la charge « Développement Desktop en C++ » et le SDK Windows | `flutter run -d windows` |
| macOS | Xcode et les outils de compilation des plugins du projet | `flutter run -d macos` |

Sous Linux, installer le paquet qui fournit la bibliothèque partagée libmpv (par exemple `libmpv2` sur Debian 13). Pour déplacer une compilation desktop, conserver le dossier `bundle` complet sous Linux ou le dossier de sortie complet sous Windows, y compris les bibliothèques et le dossier `data`.

## Signature Android

Pour distribuer une version Android, configurez le fichier local `android/key.properties` ou les variables d’environnement correspondantes. Les variables ont priorité.

| Propriété | Variable |
| --- | --- |
| `storeFile` (chemin absolu ou relatif à `android/app`) | `ANDROID_KEYSTORE_PATH` |
| `storePassword` | `ANDROID_KEYSTORE_PASSWORD` |
| `keyAlias` | `ANDROID_KEY_ALIAS` |
| `keyPassword` | `ANDROID_KEY_PASSWORD` |

Conservez le magasin de clés et les mots de passe hors du dépôt. En développement local, si aucune configuration n’est fournie, une compilation release utilise la clé de débogage et émet un avertissement. Avec la variable `CI` définie ou une configuration incomplète, la compilation release exige les quatre valeurs.

## Tests & Verification

```bash
flutter analyze
flutter test
```
