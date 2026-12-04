# MonCoin

> Application communautaire **Made in Cameroun 🇨🇲** de référence pour découvrir les meilleurs endroits au Cameroun (restaurants, hôtels, plages, détente, loisirs, etc.).
>
> **Créateur :** BIYOGMAM JAMES PHILIPPE — [biyogmamj@gmail.com](mailto:biyogmamj@gmail.com)
> **Dépôt GitHub :** [https://github.com/BJP-SERVICES/MonCoin](https://github.com/BJP-SERVICES/MonCoin)

---

## 🛠️ Prérequis

- Flutter SDK (version 3.47.x ou supérieure)
- Dart SDK (version 3.13.x ou supérieure)
- Un compte et un projet [Supabase](https://supabase.com) (gratuit)
- Un projet Google Cloud (pour l'authentification Google Sign-In)

---

## 🚀 Guide d'installation et de démarrage

### 1. Cloner ou ouvrir le projet
```bash
cd C:\Users\CINDY\Desktop\mobi
```

### 2. Installer les dépendances
```bash
flutter pub get
```

### 3. Appliquer les migrations de base de données sur Supabase

Dans votre [tableau de bord Supabase](https://supabase.com/dashboard) > **SQL Editor** :

1. **Migration Phase 2 (Schéma de base) :**  
   - [`supabase/migrations/001_tables_and_rls.sql`](supabase/migrations/001_tables_and_rls.sql) (Tables, RLS & Catégories)
   - [`supabase/migrations/002_functions_and_triggers.sql`](supabase/migrations/002_functions_and_triggers.sql) (Fonctions & Triggers)

2. **Migration Phase 3 (Lieux, Publications & Médias) :**  
   - [`supabase/migrations/003_places_and_posts.sql`](supabase/migrations/003_places_and_posts.sql) (Tables `places`, `posts`, `post_media`, bucket Storage `posts`)

3. **Migration Phase 4 (Interactions sociales & Commentaires) :**  
   - [`supabase/migrations/004_interactions_and_feed.sql`](supabase/migrations/004_interactions_and_feed.sql) (Tables `likes`, `favorites`, `comments`, triggers compteurs automatiques)

4. **Migration Phase 6 (Notations & Classements TOP MOBI) :**  
   - [`supabase/migrations/005_ratings_and_top_mobi.sql`](supabase/migrations/005_ratings_and_top_mobi.sql) (Table `place_ratings`, triggers recalcul de moyenne en direct)

5. **Migration Phase 7 (Messagerie & Notifications temps réel) :**  
   - [`supabase/migrations/006_messaging_and_notifications.sql`](supabase/migrations/006_messaging_and_notifications.sql) (Tables `conversations`, `messages`, `notifications`, triggers alertes & Realtime)

6. **Migration Phase 8 (Modération & Administration) :**  
   - [`supabase/migrations/007_moderation_and_admin.sql`](supabase/migrations/007_moderation_and_admin.sql) (Table `reports`, fonctions RPC modération et rôles RBAC)

### 4. Configuration de Google Sign-In sur Supabase *(Optionnel)*

1. Rendez-vous dans **Authentication** > **Providers** > **Google**.
2. Activez le fournisseur Google.
3. Saisissez votre **Client ID** et **Client Secret** issus de la [Console Google Cloud](https://console.cloud.google.com).

### 5. Lancer l'application avec vos clés Supabase

Pour garantir une sécurité maximale, **aucune clé n'est stockée en dur dans le code source**. Les clés sont injectées au moment du lancement via `--dart-define` :

```bash
flutter run `
  --dart-define=SUPABASE_URL=https://VOTRE_PROJET.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=VOTRE_CLE_PUBLIQUE_ANON `
  --dart-define=GOOGLE_WEB_CLIENT_ID=VOTRE_CLIENT_ID_GOOGLE.apps.googleusercontent.com
```

> **Note :** Si vous lancez simplement `flutter run` sans `--dart-define`, l'application démarrera automatiquement en mode démonstration sécurisé (mode visiteur).

---

## 🧪 Validation & Tests

```bash
# Vérification de l'analyse statique du code (0 issue attendue)
flutter analyze

# Lancement des tests automatisés (89 tests)
flutter test
```

---

## 🏛️ Architecture du Projet

```
mobi/
├── assets/
│   ├── fonts/                       # Polices Poppins (Regular, Medium, SemiBold, Bold, Light)
│   ├── icons/                       # Icônes vectorielles et assets
│   └── images/                      # Images d'illustration
├── lib/
│   ├── main.dart                    # Initialisation Flutter & Supabase sécurisée
│   ├── app.dart                     # Configuration racine de l'application
│   ├── core/
│   │   ├── config/                  # AppConfig (variables d'environnement --dart-define)
│   │   ├── constants/               # Couleurs, typographie, dimensions, chaînes en français
│   │   ├── providers/               # Providers d'état globaux (thème, session)
│   │   ├── router/                  # GoRouter avec redirections automatiques et StatefulShell
│   │   ├── screens/                 # SplashScreen réactif & MainShellScreen
│   │   ├── services/                # MediaService (compression), LocationService (GPS), LocalCacheService, ConnectivityService
│   │   ├── theme/                   # Thème Material 3 Light & Dark
│   │   ├── utils/                   # Validateurs de formulaires, SnackBars
│   │   └── widgets/                 # Boutons MOBI, états vides, barres de navigation, OfflineBannerWidget
│   ├── features/
│   │   ├── auth/                    # Inscription, Connexion, Mot de passe oublié, Setup profil
│   │   ├── home/                    # Fil d'actualité & Interactions sociales (Phase 4)
│   │   ├── explore/                 # Exploration, Cartes interactives & Fiches lieux (Phase 5)
│   │   ├── publish/                 # Création de publications avec photos/vidéos (Phase 3)
│   │   ├── top_mobi/                # Classements TOP MOBI, Podium & Notations (Phase 6)
│   │   ├── messaging/               # Messagerie privée 1-à-1 & Notifications (Phase 7)
│   │   ├── moderation/              # Modération, Signalements & Panneau Admin (Phase 8)
│   │   └── profile/                 # Profil utilisateur, changement d'avatar, stats, paramètres
│   └── shared/
│       └── models/                  # UserProfile, AppCategory, Place, Post, PostMedia, Comment, PlaceRating, ChatMessage, Conversation, AppNotification, ContentReport, AdminStats
├── supabase/
│   └── migrations/
│       ├── 001_tables_and_rls.sql       # Tables de base, RLS & seed catégories
│       ├── 002_functions_and_triggers.sql # Fonctions automatiques PL/pgSQL
│       ├── 003_places_and_posts.sql     # Schéma des publications, lieux et bucket posts
│       ├── 004_interactions_and_feed.sql # Likes, favoris, commentaires, triggers compteurs
│       ├── 005_ratings_and_top_mobi.sql # Notations 1 à 5 étoiles, moyennes et RLS
│       ├── 006_messaging_and_notifications.sql # Messagerie privée, notifications et triggers Realtime
│       └── 007_moderation_and_admin.sql # Modération, signalements et panneau admin
├── test/                            # Suites de tests automatisés (89 tests)
├── PROGRESS.md                      # Suivi rigoureux de l'état des phases
└── pubspec.yaml                     # Dépendances du projet
```

---

## 📊 État d'avancement

- **PHASE 1 (Architecture & Navigation) :** ✅ Terminée
- **PHASE 2 (Supabase, Auth, BDD PostgreSQL, RLS, Profils) :** ✅ Terminée
- **PHASE 3 (Publications, Médias, Compression & Upload) :** ✅ Terminée
- **PHASE 4 (Fil d'actualité, Interactions sociales & Commentaires) :** ✅ Terminée
- **PHASE 5 (Exploration, Cartes & Géolocalisation) :** ✅ Terminée
- **PHASE 6 (TOP MOBI & Notations des lieux) :** ✅ Terminée
- **PHASE 7 (Messagerie privée & Notifications temps réel) :** ✅ Terminée
- **PHASE 8 (Modération & Panneau Administrateur) :** ✅ Terminée
- **PHASE 9 (Mode hors connexion & Optimisations) :** ✅ Terminée
- **PHASE 10 (Déploiement Play Store / App Store) :** ⏳ Prête à démarrer
