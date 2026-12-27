# SUIVI — Brigi+ Scan

> Fichier de suivi tenu à jour avant chaque commit. **Ne jamais y écrire de clé API, mot de passe ou secret.**

## Informations projet

- **Étudiant** : Nathan (L3 Génie Informatique — ECES, Pointe-Noire)
- **Référence** : `Cahier_des_charges_Brigi+Scan_v2.0.pdf`
- **Date limite** : 30 décembre 2026 à 23h59
- **Environnement** : Windows 10, Flutter 3.50.2 (stable), Dart 3.14.2, Chrome
- **Cibles** : Android (APK obligatoire) + Web (Chrome pour dev rapide)
- **Budget** : 0 $ (Supabase gratuit)
- **Langue** : **100 % français** (interface, menus, boutons, messages, notifications, paramètres et annonce d'anniversaire — conforme au §1.5, décision confirmée par Nathan).

## Fait

- Lecture intégrale et résumé du cahier des charges v2.0 (31 pages).
- Vérification de Flutter (`3.50.2`) et Dart (`3.14.2`).
- Création du projet Flutter `brigi_plus_scan` (`--org cg.eces.brigiscan --platforms android,web .`).
  - Note Flutter 3.50.2 : le projet inclut `material_ui: ^1.1.0` et `flutter_lints: ^6.0.0`.
- Ajout des règles d'exclusion de secrets et exports DB dans `.gitignore`.
- Initialisation du dépôt Git (`git init -b main`) et premier commit (`af8ed43`, 36 fichiers, `Cahier_des_charges_Brigi+Scan_v2.0.pdf` versionné).
- Analyse statique initiale réussie (`flutter analyze` : *No issues found!*).
- **Étape 2** :
  - Arborescence *feature-first* (§7.2) : `lib/core/{constants,theme,widgets,router}`, `lib/data/{models,remote,local}`, `lib/features/{splash,birthday,auth,home,drone_selection,preflight,flight,scanning,history}`, `supabase/migrations/`, `assets/{data,images,models}/`.
  - Packages installés (`flutter_riverpod`, `go_router`, `flutter_screenutil`, `shared_preferences`) et validés (`flutter analyze` OK, `flutter test` : *All tests passed!*).
  - Textes centralisés et passés intégralement en français dans `lib/core/constants/app_strings.dart`.
  - Thème clair et sombre complet (§5.1) avec contrôleur Riverpod persisté via `shared_preferences` (EF-85).
  - Composants `PrimaryButton` et `PlaceholderScreen`, routeur `go_router` (`app_router.dart`), point d'entrée `lib/main.dart` (`ProviderScope`, `ScreenUtilInit` 390×844, portrait forcé) et test smoke mis à jour.
  - Validé dans Chrome avec `flutter run -d chrome --release` (en français).
- **Étape 3** :
  - Écran **Splash** animé (EF-84) : logo low-poly `BrigiDroneLogo` (`CustomPainter`), fond dégradé menthe → bleu ciel (adapté au mode sombre), barre de progression fluide (~2 s), pause/reprise en arrière-plan, respect de « Réduire les animations ».
  - Règle annuelle d'anniversaire (`lib/features/birthday/domain/birthday_rule.dart`) et `currentDateProvider` pour des tests déterministes.
  - Tests unitaires (`test/birthday_rule_test.dart`) et tests widget de redirection du Splash (23 déc. → Accueil, 30 déc. → Anniversaire).
  - Commit effectué (`bfcdc6c`, 7 fichiers).
- **Étape 4** :
  - Projet Supabase gratuit `brigi-plus-scan` créé par Nathan.
  - Migration SQL versionnée : `supabase/migrations/20261223000001_initial_schema.sql` (6 tables, triggers profil/rôle, fonctions `SECURITY DEFINER`, RLS complète sur toutes les tables, RPC `get_my_flight_stats`).
  - Données initiales idempotentes : `supabase/seed.sql` (3 drones, ferme `North Wheat`, annonce 30/12, procédure sécurisée pour le compte enseignant sans mot de passe dans Git).
  - Fichiers JSON de repli hors ligne dans `assets/data/` (`birthday_default.json`, `drones_default.json`, `farm_default.json`) déclarés dans `pubspec.yaml`.
- **Étape 5** :
  - `env.example.json` versionné sans aucune clé réelle (`env.json` ignoré par `.gitignore`).
  - `lib/core/config/supabase_config.dart` (`String.fromEnvironment`, validation HTTPS).
  - `lib/data/remote/supabase_service.dart` (initialisation non bloquante hors ligne avec `publishableKey`, `checkHealth` léger limit 1 timeout 5 s, providers Riverpod).
  - Indicateur discret d'état Supabase sur `HomeScreen` + tests unitaires `test/supabase_config_test.dart`.
  - Validé et fonctionnel avec le vrai projet Supabase.
- **Étape 6** :
  - Modèle `UserProfile`, validateurs, `AuthRepository`, `AuthController` Riverpod 3 (cache local + mode invité hors ligne).
  - Écrans `AuthScreen`, `HomeScreen` (EF-114) et `ProfileScreen` (EF-113).
  - Navigation §4.3 (`Splash → Anniversaire (30/12) → Auth / Home`) + tests validés par Nathan.
- **Étape 7** :
  - Modèle `Announcement` + `AnnouncementRepository` (Supabase public `announcements` → cache local → `assets/data/birthday_default.json`).
  - Séquence animée §5.6 sur 1 `Ticker`, mode sobre, pause/reprise, `FORCE_BIRTHDAY=true` + raccourci Profil, tests validés.
- **Étape 8** :
  - `DroneModel`, `DroneRepository` (Supabase + cache + JSON), `DroneSelectionScreen`, `DroneCard`, `StepProgressDots`, `DronePreviewCanvas` (2,5D, 4/6/8 rotors, mode héliport `H`), tests validés.
- **Étape 9** :
  - `PreflightController` séquentiel (Batterie → Hélices → GPS, seuils EF-17) + `PreflightScreen` sur héliport `H`, tests validés.
- **Étape 10 (commitée dans `da5c3c4`)** :
  - Modèles `FarmModel` (`farm_model.dart`) et `FlightRecord` / `DetectionRecord` + UUID v4 client (`flight_record.dart`).
  - `FarmRepository` (Supabase `farms` → cache local → `assets/data/farm_default.json`).
  - Machine à états complète (`flight_state.dart`, `flight_controller.dart`) : Takeoff → Exploration → Scanning (faisceau cyan + anomalies + compteurs) → Manual (joysticks) → Landing (auto à ≤ 10 %) → Finished.
  - Scène 2,5D interactive (`flight_scene_painter.dart`) avec 3 vues (`Suivi`, `Caméra` + viseur `REC`, `Carte`), gestes drag/pinch + zoom `+`/`−`, vitesse `0.5x–4x`, abandon confirmé, pause/reprise, et écran `FlightReportView` (EF-83).
  - Tests unitaires (`test/flight_controller_test.dart`) et widget (`test/flight_screen_test.dart`).
- Vérification de compatibilité des packages prévus pour Flutter `3.50.2` / Dart `3.14.2` (notamment migration `material_ui`).
- **Préparation APK Android via GitHub Actions** :
  - Workflow `.github/workflows/android-apk.yml` : Flutter `3.50.2`, `flutter analyze`, `flutter test`, build APK release et publication comme artefact.
  - La configuration est fournie uniquement par le secret GitHub Actions `ENV_JSON`; le workflow rejette toute configuration autre que `SUPABASE_URL` et une clé `anon`/`publishable`, notamment `service_role`.
  - Permission Internet ajoutée au manifeste Android principal.
  - Dépendances `pdf` et `printing` déclarées pour le générateur de rapport PDF déjà présent.
  - L'APK est signé avec la clé de débogage du projet : prévu pour les tests, pas pour une publication Play Store.
  - Validation locale : `flutter analyze` sans problème et `flutter test` réussi (32 tests).

## Reste à faire

### Aujourd'hui (objectif initial)
- [x] Étape 1 : Projet Flutter, `.gitignore`, `SUIVI.md`, `git init -b main` et premier commit (`af8ed43`).
- [x] Étape 2 : Structure *feature-first*, packages, thème clair/sombre, navigation, textes 100 % français et vérification visuelle sur Chrome.
- [x] Étape 3 : Écran de démarrage Splash et règle annuelle d'anniversaire (`bfcdc6c`).
- [x] Étape 4 : Projet Supabase gratuit, schéma SQL, RLS, `seed.sql` et JSON locaux de repli.
- [x] Étape 5 : Connexion Flutter ↔ Supabase sans clé secrète dans Git.
- [x] Étape 6 : Auth Supabase, Profil et Accueil (EF-110 à EF-114).
- [x] Étape 7 : Annonce d'anniversaire animée du 30 décembre (EF-90 à EF-101).
- [x] Étape 8 : Choix du drone (EF-01 à EF-08) + catalogue Supabase/JSON hors ligne.
- [x] Étape 9 : Contrôle avant vol séquentiel (EF-10 à EF-17).
- [x] Étape 10 : Code du vol commité (`da5c3c4`).
- [x] Vérification de l'étape 10 : `flutter analyze` et `flutter test` réussis (32 tests).
- [ ] Vérification manuelle restante : tester le vol complet dans Chrome release.
- [ ] Étape 11 : Historique des vols, rapport détaillé, file hors ligne sans doublon, vue enseignant (EF-115, EF-120 à EF-125).
- [ ] Étape 12 : Configurer le secret GitHub `ENV_JSON`, lancer le workflow Android APK, puis effectuer les tests T-01 à T-28 et finaliser le README.

## Erreurs connues / Points de vigilance

- **Flutter 3.50.2 / `material_ui`** : `package:flutter/material.dart` est déprécié au profit de `package:material_ui/material_ui.dart` ; vérifier la compatibilité de chaque package tiers avant ajout (risque de conflit de types).
- **Out of memory Chrome debug** : `flutter run -d chrome` en mode debug peut crasher (`runtime/vm/zone.cc: Out of memory`) sur ce PC. Solution validée : utiliser `flutter run -d chrome --release` pour les aperçus visuels, et `flutter analyze` / `flutter test` pour la validation rapide.
- **SDK Android absent** : build APK à prévoir via Android Studio ou GitHub Actions.
- **Contradiction cahier des charges (§1.5 vs §8)** : tranchée côté produit en faveur du **français intégral** (§1.5) — à mentionner simplement au professeur lors de la soutenance si besoin.
- **Données catalogue à compléter** : caractéristiques du *Sparrow S4* non fournies ; valeurs du *Condor X8* à confirmer sur la vidéo.

## Prochaine étape

1. Configurer dans les paramètres GitHub le secret Actions `ENV_JSON` au format de `env.example.json`, avec uniquement l'URL Supabase et la clé publique `anon`/`publishable` (jamais `service_role`).
2. Après accord de Nathan, commiter et pousser la préparation Android, puis vérifier l'exécution du workflow et télécharger l'APK depuis les artefacts de l'exécution.
3. L'étape 11 (historique des vols, persistance Supabase, synchronisation hors ligne et vue enseignant) n'est pas commencée.
