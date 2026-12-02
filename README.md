# KikiZik

Lecteur de musique cross-platform (macOS, Windows, Linux, iOS, Android) construit de zero en **Flutter / Dart**, propulse par un moteur **YouTube Music InnerTube** maison.

## Architecture (100% originale)

- **`lib/core/ytmusic/`** — Moteur InnerTube v1 ecrit de zero en Dart :
  - `innertube_client.dart` : transport HTTP, gestion dynamique du `visitorData` et profils clients (`WEB_REMIX`, `ANDROID_VR`, `IOS`, `TVHTML5_SIMPLY_EMBEDDED_PLAYER`).
  - `ytmusic_parsers.dart` : parseurs defensifs pour l'accueil, la recherche (tous filtres + suggestions), les albums, playlists, artistes et files radio `/next`.
  - `ytmusic_service.dart` : resolution multi-clients des flux audio directs (Opus `itag 251`, AAC `itag 140`, HLS) avec mise en cache et renouvellement avant expiration.
- **`lib/core/audio/`** — Controleur de lecture (`KikiZikPlayerController`) base sur `media_kit` (`libmpv`) : file d'attente, radio automatique en fin de file, aleatoire, repetition, volume et mute.
- **`lib/core/storage/`** — Stockage local (`LocalLibraryStore`) : favoris, historique d'ecoute, playlists locales, historique de recherche, preference de qualite et theme.
- **`lib/ui/`** — Interface sobre, responsive (barre laterale sur desktop, navigation basse sur mobile), lecteur persistant et raccourcis clavier (`Cmd/Ctrl+K` recherche, `Espace` lecture/pause, fleches gauche/droite ±5s).

## Lancer l'application

```bash
flutter pub get
flutter run -d macos
```

## Tests & Verification

```bash
flutter analyze
flutter test
```
