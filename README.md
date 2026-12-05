# KikiZik

Lecteur de musique cross-platform (macOS, Windows, Linux, iOS, Android) construit de zero en **Flutter / Dart**, propulse par un moteur **YouTube Music InnerTube** maison.

## Télécharger KikiZik

Les installateurs et le code source sont disponibles dans la [dernière version GitHub](https://github.com/kderev/KikiZik/releases/latest). Choisissez le fichier adapté à votre système dans **Assets**.

| Système | Fichier à télécharger | Installation |
| --- | --- | --- |
| macOS (Apple Silicon et Intel) | `KikiZik-macOS-universal.dmg` | Ouvrez le DMG et glissez KikiZik dans Applications. |
| Windows (x64) | `KikiZik-Windows-x64-Setup.exe` | Lancez l’installateur. |
| Ubuntu 24.04 et Debian 13 (amd64) | `kikizik_*_amd64.deb` | Ouvrez le paquet ou utilisez `sudo apt install ./kikizik_*_amd64.deb`. |

GitHub propose également **Source code (zip)** et **Source code (tar.gz)** pour chaque version. Le fichier `SHA256SUMS.txt` permet de vérifier les installateurs. Les versions actuelles sont distribuées sans notarisation Apple ni signature Authenticode.

## Architecture (100% originale)

- **`lib/core/ytmusic/`** — Moteur InnerTube v1 ecrit de zero en Dart :
  - `innertube_client.dart` : transport HTTP, gestion dynamique du `visitorData` et profils clients (`WEB_REMIX`, `ANDROID_VR`, `IOS`, `TVHTML5_SIMPLY_EMBEDDED_PLAYER`).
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

## Tests & Verification

```bash
flutter analyze
flutter test
```
