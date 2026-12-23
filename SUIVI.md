# SUIVI — Brigi+ Scan

> Fichier de suivi tenu à jour avant chaque commit. **Ne jamais y écrire de clé API, mot de passe ou secret.**

## Informations projet

- **Étudiant** : Nathan (L3 Génie Informatique — ECES, Pointe-Noire)
- **Référence** : `Cahier_des_charges_Brigi+Scan_v2.0.pdf`
- **Date limite** : 30 décembre 2026 à 23h59
- **Environnement** : Windows 10, Flutter 3.50.2 (stable), Dart 3.14.2, Chrome
- **Cibles** : Android (APK obligatoire) + Web (Chrome pour dev rapide)
- **Budget** : 0 $ (Supabase gratuit)
- **Langue** : Interface en anglais, annonce d'anniversaire en français (point à confirmer avec le professeur : §1.5 vs §8)

## Fait

- Lecture intégrale et résumé du cahier des charges v2.0 (31 pages).
- Vérification de Flutter (`3.50.2`) et Dart (`3.14.2`).
- Création du projet Flutter `brigi_plus_scan` (`--org cg.eces.brigiscan --platforms android,web .`).
  - Note Flutter 3.50.2 : le projet inclut `material_ui: ^1.1.0` et `flutter_lints: ^6.0.0`.
- Ajout des règles d'exclusion de secrets et exports DB dans `.gitignore`.
- Création de `SUIVI.md`.

## Reste à faire

### Aujourd'hui (objectif initial)
- [ ] Installer/configurer Git sur la machine, initialiser le dépôt (`git init -b main`) et faire le premier commit.
- [ ] Étape 2 : Structure des dossiers *feature-first* (§7.2), packages compatibles (Riverpod, go_router, flutter_screenutil, etc.), thème clair/sombre, navigation.
- [ ] Étape 3 : Écran de démarrage (Splash, EF-84).
- [ ] Étape 4 : Projet Supabase (schéma SQL, RLS, `seed.sql`, migrations versionnées).
- [ ] Étape 5 : Connexion Flutter ↔ Supabase sans clé secrète dans Git (`--dart-define-from-file`).

### Suite du projet (priorités hautes d'abord)
- [ ] Annonce d'anniversaire annuelle du 30 décembre (EF-90 à EF-101) — échéance symbolique 30 déc.
- [ ] Auth (inscription, connexion, session, mot de passe oublié) et accueil/profil (EF-110 à EF-114).
- [ ] Choix du drone (EF-01 à EF-08) et données locales de repli.
- [ ] Contrôle avant vol séquentiel (EF-10 à EF-17).
- [ ] Scène de vol 2,5D (Takeoff, Farm exploration, Crop scanning, Camera, Landing).
- [ ] Tableau de bord de télémétrie, compteurs d'anomalies, pause/reprise.
- [ ] Historique des vols, rapport détaillé, file hors ligne sans doublon (EF-120 à EF-125).
- [ ] Génération APK Android (décision : Android Studio ou GitHub Actions).
- [ ] Tests T-01 à T-28, README complet, rapport de test.

## Erreurs connues / Points de vigilance

- **Git absent du `PATH`** : impossible d'exécuter `git init` et le commit de l'étape 1 pour l'instant. À installer/configurer par Nathan.
- **SDK Android absent** : build APK à prévoir via Android Studio ou GitHub Actions.
- **Contradiction cahier des charges (§1.5 vs §8)** : langue de l'interface (français vs anglais) à confirmer avec l'enseignant.
- **Données catalogue à compléter** : caractéristiques du *Sparrow S4* non fournies ; valeurs du *Condor X8* à confirmer sur la vidéo.

## Prochaine étape

1. Installer/activer Git (puis `git init -b main` + premier commit) **et/ou** confirmer la configuration de Git.
2. Passer à l'**Étape 2** : structure des dossiers *feature-first* (§7.2), vérification et ajout des packages compatibles avec Flutter `3.50.2` (`flutter_riverpod`, `go_router`, `flutter_screenutil`, etc.), thème clair/sombre et navigation de base.
