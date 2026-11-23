# MOBI – Move In Living
## Suivi d'avancement du développement

> Dernière mise à jour : Phase 7 terminée (Messagerie & Notifications) — 2026-11-19

---

## ✅ PHASE 1 — TERMINÉE
- Architecture modulaire Flutter
- Identité visuelle & Thème Material 3 (Light & Dark)
- Navigation 5 onglets avec GoRouter (`StatefulShellRoute`)
- Mode visiteur et protection de l'accès aux fonctionnalités membres

---

## ✅ PHASE 2 — TERMINÉE
- Connexion réelle Flutter & Supabase
- Schéma PostgreSQL & Migrations (`profiles`, `categories`, `user_settings`, `followers`, `blocked_users`)
- Authentification complète (E-mail/mot de passe, Google OAuth préparé, reset mot de passe)
- Gestion des profils utilisateurs & vérification en direct de l'unicité du pseudo (RPC)
- Politiques de sécurité Row Level Security (RLS) et bucket `avatars`
- Polices Poppins intégrées

---

## ✅ PHASE 3 — TERMINÉE
- Schéma relationnel `places`, `posts`, `post_media`
- Bucket Supabase Storage `posts` (50 Mo max)
- Optimisation & compression photos (1600 px, suppression EXIF GPS) et vidéos (720p H.264, 60s max)
- Service GPS `LocationService`
- Service d'upload avec progression en direct `PublishService`
- Interface utilisateur `PublishScreen`

---

## ✅ PHASE 4 — TERMINÉE

### Objectif
Fil d'actualité moderne (`HomeScreen`), Défilement infini et pagination, Pull-to-refresh, Carrousel photos & Lecteur vidéo intégré, Mise en cache intelligente des images, Système complet d'interactions sociales (Likes atomiques, Favoris synchronisés, Commentaires avec Bottom Sheet, Partage natif), Protection granulaire du Mode Visiteur.

### Résultats des validations
| Outil | Résultat |
|---|---|
| `flutter pub get` | ✅ Dépendances `cached_network_image`, `share_plus`, `timeago` installées |
| `flutter analyze` | ✅ **0 issue** (`No issues found!`) |
| `flutter test` | ✅ **28/28 tests passés** (Widgets, Auth, Lieux, Médias, Publications, Interactions, Commentaires) |

---

### Réalisations détaillées Phase 4

1. **Base de données & Triggers atomiques (Supabase) :**
   - Migration SQL : `supabase/migrations/004_interactions_and_feed.sql`.
   - Tables créées :
     - `likes` : Enregistrement des mentions j'aime avec contrainte unique `(user_id, post_id)` interdisant les doubles likes ou votes frauduleux.
     - `favorites` : Enregistrement des favoris personnels synchronisés par utilisateur.
     - `comments` : Commentaires liés aux publications avec contrôle de longueur (1 à 500 caractères).
   - Triggers PostgreSQL automatiques :
     - `trg_likes_count` : Incrémente ou décrémente automatiquement `posts.likes_count` lors des ajouts / suppressions de likes.
     - `trg_comments_count` : Incrémente ou décrémente automatiquement `posts.comments_count` lors des ajouts / suppressions de commentaires.
   - Politiques RLS :
     - Lecture publique des likes et commentaires.
     - Insertion et suppression strictement contrôlées par l'identité de l'utilisateur (`auth.uid() = user_id`).

2. **Services de données (Flux & Interactions) :**
   - `FeedService` (`lib/features/home/data/services/feed_service.dart`) :
     - Récupération paginée par lots de 10 publications avec jointures relationnelles (`profiles`, `post_media`, `categories`).
     - Vérification en bloc des publications déjà aimées ou enregistrées en favoris par l'utilisateur connecté (`is_liked`, `is_favorited`).
     - Filtrage par ville camerounaise.
   - `InteractionService` (`lib/features/home/data/services/interaction_service.dart`) :
     - Bascule j'aime (`toggleLike`) et favori (`toggleFavorite`).
     - Consultation des commentaires d'une publication (`getComments`) avec auteurs et dates.
     - Ajout de commentaire (`addComment`) et suppression par son auteur (`deleteComment`).
     - Partage natif vers applications externes (`share_plus`).

3. **Gestion d'état réactive (Riverpod) :**
   - `FeedNotifier` (`lib/features/home/presentation/providers/feed_notifier.dart`) :
     - Pagination infinie automatique lors du défilement (`loadMore`).
     - Actualisation manuelle (*Pull-to-refresh* via `refresh`).
     - Mises à jour optimistes instantanées (le cœur et le marque-page basculent immédiatement dans l'UI sans latence réseau, avec rollback en cas d'erreur).
   - `CommentsNotifier` (`lib/features/home/presentation/providers/comments_notifier.dart`) :
     - Gestion du chargement et de la publication asynchrone des commentaires.

4. **Expérience Utilisateur & Composants UI :**
   - `PostCard` (`lib/features/home/presentation/widgets/post_card.dart`) :
     - En-tête avec avatar de l'auteur, nom, badge vérifié, temps écoulé relatif en français (*"il y a 15 min"*, *"il y a 2h"* via `timeago`) et puce du lieu.
     - Carrousel de photos avec mise en cache disque/mémoire (`cached_network_image`) et indicateur de pagination.
     - Lecteur vidéo intégré avec lecture/pause au clic.
     - Titre et description extensible (*"Plus"* / *"Moins"*).
     - Barre d'action sociale complète (cœur animé, bulle de commentaires, partage, signet de favori).
   - `CommentsSheet` (`lib/features/home/presentation/widgets/comments_sheet.dart`) :
     - Feuille modale élégante affichant la liste ordonnée des commentaires et un champ de saisie direct.
   - `HomeScreen` (`lib/features/home/presentation/screens/home_screen.dart`) :
     - Sélecteur horizontal de villes (Toutes, Douala, Yaoundé, Kribi, Bafoussam, etc.).
     - Liste scrollable avec indicateur de chargement en bas de page pour la pagination infinie.
     - Respect strict du Mode Visiteur (pas de barre de recherche, invitation modale `MemberActionSheet` lors des tentatives d'interaction).

---

### Fichiers créés ou mis à jour en Phase 4

| Fichier | Statut | Rôle |
|---|---|---|
| `supabase/migrations/004_interactions_and_feed.sql` | ✅ Créé | Schéma SQL `likes`, `favorites`, `comments`, triggers compteurs et RLS |
| `lib/shared/models/comment.dart` | ✅ Créé | Modèle Dart d'un commentaire avec profil auteur |
| `lib/shared/models/post.dart` | ✅ Mis à jour | Prise en charge des états `isLiked`, `isFavorited`, jointure catégorie |
| `lib/features/home/data/services/feed_service.dart` | ✅ Créé | Récupération paginée du fil avec détection des likes/favoris |
| `lib/features/home/data/services/interaction_service.dart` | ✅ Créé | Actions likes, favoris, commentaires et partage natif |
| `lib/features/home/presentation/providers/feed_notifier.dart` | ✅ Créé | Notifier Riverpod du fil d'actualité paginé |
| `lib/features/home/presentation/providers/comments_notifier.dart` | ✅ Créé | Notifier Riverpod de gestion des commentaires |
| `lib/features/home/presentation/widgets/post_card.dart` | ✅ Créé | Carte de publication avec carrousel, vidéo et boutons sociaux |
| `lib/features/home/presentation/widgets/comments_sheet.dart` | ✅ Créé | Bottom Sheet des commentaires |
| `lib/features/home/presentation/screens/home_screen.dart` | ✅ Mis à jour | Écran d'accueil transformé en fil dynamique complet |
| `test/feed_and_interactions_test.dart` | ✅ Créé | Tests unitaires des commentaires et interactions (5 tests) |
| `pubspec.yaml` | ✅ Mis à jour | Dépendances `cached_network_image`, `share_plus`, `timeago` |

---

## ✅ PHASE 5 — TERMINÉE

### Objectif
Exploration & Cartographie interactive des lieux au Cameroun (`ExploreScreen`), Bascule fluide Mode Liste / Mode Carte avec `flutter_map` (OpenStreetMap) et `latlong2`, Recherche plein-texte instantanée, Filtrage par catégories et villes phares camerounaises (Douala, Yaoundé, Kribi, Bafoussam, Limbé, Garoua), Marqueurs interactifs avec aperçu rétractable en bas d'écran, Recentrage sur géolocalisation GPS, Fiche détaillée du lieu (`PlaceDetailScreen`) avec galerie de médias, bouton Itinéraire GPS (`url_launcher`) et flux des publications associées.

### Résultats des validations
| Outil | Résultat |
|---|---|
| `flutter analyze` | ✅ **0 issue** (`No issues found!`) |
| `flutter test` | ✅ **39/39 tests passés** (Auth, Formulaires, Profils, Médias, Lieux, Interactions, Exploration & Cartes) |

---

### Réalisations détaillées Phase 5

1. **Service d'exploration robuste (`ExploreService`) :**
   - Requêtes Supabase avec jointures relationnelles (`categories`, `posts`, `post_media`).
   - Recherche textuelle par nom de lieu, ville et adresse.
   - Filtrage par ville phare et catégorie.
   - Mode de données de secours camerounaises riches (Kribi, Yaoundé, Douala, Bafoussam, Limbé) en cas de base vierge ou de mode hors-ligne.
2. **Gestion d'état Riverpod (`ExploreNotifier`) :**
   - Gestion unifiée du mode de vue (Liste / Carte).
   - Mémorisation et application réactive des filtres de ville, catégorie et mot-clé.
   - Sélection et centrage interactif des marqueurs sur la carte.
3. **Cartographie interactive (`ExploreMapView`) :**
   - Intégration de `flutter_map` avec OpenStreetMap et tuiles haute performance.
   - Marqueurs stylisés MOBI avec sélection animée.
   - Fiche d'aperçu dynamique au clic sur un marqueur avec navigation vers la fiche complète.
   - Bouton de recentrage GPS sur la position en direct via `LocationService`.
4. **Fiche détaillée du lieu (`PlaceDetailScreen`) :**
   - Galerie photos et bannière d'en-tête du lieu.
   - Adresse et localisation avec bouton Itinéraire ouvrant Google Maps ou l'application GPS native (`url_launcher`).
   - Bouton d'action pour publier un avis ou une photo directement sur ce lieu.
   - Flux de toutes les publications de la communauté associées au lieu.
5. **Route dynamique GoRouter :**
   - Ajout de la sous-route `/explore/place/:id` avec récupération des paramètres d'URL.

---

### Fichiers créés ou mis à jour en Phase 5

| Fichier | Statut | Rôle |
|---|---|---|
| `lib/features/explore/data/services/explore_service.dart` | ✅ Créé | Service de recherche, filtrage et fiches de lieux |
| `lib/features/explore/presentation/providers/explore_notifier.dart` | ✅ Créé | Gestionnaire d'état Riverpod pour l'exploration et la carte |
| `lib/features/explore/presentation/widgets/place_card.dart` | ✅ Créé | Carte visuelle d'un lieu avec image, ville, catégorie et compteur |
| `lib/features/explore/presentation/widgets/explore_map_view.dart` | ✅ Créé | Vue cartographique OpenStreetMap avec marqueurs interactifs |
| `lib/features/explore/presentation/screens/explore_screen.dart` | ✅ Mis à jour | Écran d'exploration interactif complet avec bascule Liste/Carte |
| `lib/features/explore/presentation/screens/place_detail_screen.dart` | ✅ Créé | Fiche détaillée d'un lieu avec itinéraire GPS et publications |
| `lib/shared/models/place.dart` | ✅ Mis à jour | Prise en charge des catégories, compteurs de posts et photos de couverture |
| `lib/core/router/route_names.dart` | ✅ Mis à jour | Ajout de la constante `RouteNames.placeDetail` |
| `lib/core/router/app_router.dart` | ✅ Mis à jour | Enregistrement de la sous-route `/explore/place/:id` |
| `test/explore_test.dart` | ✅ Créé | 11 tests unitaires et widget pour la Phase 5 (39 tests au total) |

---

## ✅ PHASE 6 — TERMINÉE

### Objectif
Système complet de notation et classements des meilleurs établissements du Cameroun (`TopMobiScreen`), Podium visuel TOP 3 (Or 🥇, Argent 🥈, Bronze 🥉) avec marches dynamiques, Tuiles de classement des rangs suivants (`TopPlaceTile`), Système de notation interactive 1 à 5 étoiles avec avis textuel (`RatingSheet`), Recalcul automatique des moyennes et compteurs côté PostgreSQL via triggers, Intégration de la note globale et des avis sur la fiche détaillée du lieu (`PlaceDetailScreen`), Filtrage par ville phare camerounaise et catégorie.

### Résultats des validations
| Outil | Résultat |
|---|---|
| `flutter analyze` | ✅ **0 issue** (`No issues found!`) |
| `flutter test` | ✅ **49/49 tests passés** (10 nouveaux tests ajoutés, zéro régression) |

---

### Réalisations détaillées Phase 6

1. **Base de données relationnelle & Triggers automatiques :**
   - Migration SQL : `supabase/migrations/005_ratings_and_top_mobi.sql`.
   - Colonnes ajoutées sur `places` : `average_rating NUMERIC(3,2)`, `reviews_count INT`.
   - Table `place_ratings` : notes de 1 à 5 avec contrainte d'unicité `(user_id, place_id)`.
   - Trigger PL/pgSQL `trg_place_rating_stats` : recalcule automatiquement en temps réel `average_rating` et `reviews_count` sur `places`.
   - Politiques de sécurité RLS granulaires (lecture publique, écriture réservée à l'auteur).
2. **Modèles de données & Service :**
   - `lib/shared/models/place_rating.dart` : Modèle de notation avec profil auteur lié.
   - `lib/shared/models/place.dart` : Prise en charge de `averageRating` et `reviewsCount`.
   - `lib/features/top_mobi/data/services/top_mobi_service.dart` : Service de classement, récupération des notes et soumission d'avis.
3. **Interface utilisateur TOP MOBI :**
   - `lib/features/top_mobi/presentation/widgets/podium_widget.dart` : Podium élégant mettant en valeur les 3 meilleurs lieux avec médailles et couronnes.
   - `lib/features/top_mobi/presentation/widgets/top_place_tile.dart` : Lignes de classement du rang 4 au dernier avec photo, score et ville.
   - `lib/features/top_mobi/presentation/widgets/rating_dialog.dart` : Feuille modale interactive avec 5 étoiles animées, libellés expressifs et saisie d'avis.
   - `lib/features/top_mobi/presentation/screens/top_mobi_screen.dart` : Écran complet avec filtres de ville, catégories, podium et défilement infini.
   - `lib/features/explore/presentation/screens/place_detail_screen.dart` : Bloc de note communautaire et bouton "Noter" intégré.

---

### Fichiers créés ou mis à jour en Phase 6

| Fichier | Statut | Rôle |
|---|---|---|
| `supabase/migrations/005_ratings_and_top_mobi.sql` | ✅ Créé | Schéma SQL `place_ratings`, triggers de calcul de moyenne et RLS |
| `lib/shared/models/place_rating.dart` | ✅ Créé | Modèle Dart de notation et avis avec profil auteur |
| `lib/shared/models/place.dart` | ✅ Mis à jour | Support de `averageRating` et `reviewsCount` |
| `lib/features/top_mobi/data/services/top_mobi_service.dart` | ✅ Créé | Service de classement, soumission de notes et avis |
| `lib/features/top_mobi/presentation/providers/top_mobi_notifier.dart` | ✅ Créé | Notifier Riverpod pour le classement TOP MOBI |
| `lib/features/top_mobi/presentation/widgets/podium_widget.dart` | ✅ Créé | Widget de podium visuel pour le TOP 3 |
| `lib/features/top_mobi/presentation/widgets/top_place_tile.dart` | ✅ Créé | Tuile de classement pour les rangs 4 et suivants |
| `lib/features/top_mobi/presentation/widgets/rating_dialog.dart` | ✅ Créé | Modal interactive de notation 1 à 5 étoiles |
| `lib/features/top_mobi/presentation/screens/top_mobi_screen.dart` | ✅ Mis à jour | Écran TOP MOBI transformé en classement complet |
| `lib/features/explore/presentation/screens/place_detail_screen.dart` | ✅ Mis à jour | Intégration du bloc de note et bouton de notation |
| `test/top_mobi_test.dart` | ✅ Créé | 10 tests unitaires et widgets (49 tests au total) |

---

## ✅ PHASE 7 — TERMINÉE

### Objectif
Messagerie privée en temps réel entre membres MOBI (discussions 1-à-1, envoi/réception de messages, horodatage, statut de lecture, bulles de chat modernes), Système complet de notifications in-app (alertes de mentions, nouveaux likes, commentaires, avis et messages, badge dynamique non lu), Schéma PostgreSQL temps réel avec Row Level Security et Triggers automatiques, Raccourcis d'accès direct sur le fil d'actualité et sur chaque publication.

### Résultats des validations
| Outil | Résultat |
|---|---|
| `flutter analyze` | ✅ **0 issue** (`No issues found!`) |
| `flutter test` | ✅ **61/61 tests passés** (12 nouveaux tests Phase 7 ajoutés, zéro régression) |

---

### Réalisations détaillées Phase 7

1. **Base de données relationnelle, Triggers & Realtime Supabase :**
   - Migration SQL : `supabase/migrations/006_messaging_and_notifications.sql`.
   - Table `conversations` & `conversation_participants` : gestion des participants, dates de lecture (`last_read_at`), clés étrangères en cascade.
   - Table `messages` : contenu texte, statut `is_read`, horodatage, clé étrangère vers `conversations` et `profiles`.
   - Table `notifications` : types `like`, `comment`, `message`, `follow`, `rating`, `system`, payload JSONB `data`, suivi de lecture `is_read`.
   - Triggers PL/pgSQL :
     - `trg_on_new_message` : met à jour automatiquement `last_message`, `last_message_at` et génère une notification in-app pour le destinataire.
     - `trg_on_new_like` : génère automatiquement une notification lorsque quelqu'un aime une publication.
     - `trg_on_new_comment` : génère automatiquement une notification pour l'auteur de la publication.
   - Sécurité RLS complète (un utilisateur ne peut lire/écrire que dans ses propres conversations et notifications).
   - Publication Supabase Realtime activée sur `messages` et `notifications`.

2. **Modèles de données & Services Dart :**
   - `lib/shared/models/chat_message.dart` : Modèle de message avec `senderProfile`, `isMine`, `isRead`.
   - `lib/shared/models/conversation.dart` : Modèle de conversation avec `otherParticipant`, `title`, `unreadCount`.
   - `lib/shared/models/app_notification.dart` : Modèle de notification avec `NotificationType`, libellés, helpers et `senderProfile`.
   - `lib/features/messaging/data/services/chat_service.dart` : Service de gestion des discussions (chargement, création automatique de conversation 1-à-1, envoi de message, écoute en temps réel Supabase Realtime).
   - `lib/features/messaging/data/services/notification_service.dart` : Service des notifications (récupération, décompte des alertes non lues, marquage comme lu, écoute realtime).

3. **Interface utilisateur & Navigation :**
   - `lib/features/messaging/presentation/screens/conversations_screen.dart` : Boîte de réception listant toutes les discussions avec photo du correspondant, dernier message, temps écoulé et badge non lu.
   - `lib/features/messaging/presentation/screens/chat_screen.dart` : Écran de discussion avec bulles différenciées (expéditeur/destinataire), barre de saisie ergonomique, envoi immédiat et défilement automatique.
   - `lib/features/messaging/presentation/screens/notifications_screen.dart` : Centre de notifications avec icônes colorées selon le type d'événement, horodatage `timeago` et bouton "Tout marquer comme lu".
   - `lib/features/home/presentation/screens/home_screen.dart` : Raccourcis directs dans l'AppBar (icône Cloche avec badge dynamique de notifications non lues + icône Messagerie avec redirection vers l'authentification pour les visiteurs).
   - `lib/features/home/presentation/widgets/post_card.dart` : Bouton d'écriture rapide sur chaque publication pour contacter directement l'auteur du post.
   - `lib/core/router/route_names.dart` & `app_router.dart` : Enregistrement des routes `/messages`, `/messages/:id` et `/notifications`.
   - `lib/features/profile/presentation/screens/settings_screen.dart` : Écran complet des Paramètres & À propos (changement de thème sombre/clair, sélection bilingue Français 🇫🇷 / Anglais 🇬🇧, mode MOBI Lite, contacts directs officiels de l'équipe MOBI par WhatsApp +237 688559900 et email biyogmamj@gmail.com, présentation, CGU et politique de confidentialité).
   - Accès depuis l'icône engrenage ⚙️ sur le profil (accessible aux membres et visiteurs).

---

### Fichiers créés ou mis à jour en Phase 7

| Fichier | Statut | Rôle |
|---|---|---|
| `supabase/migrations/006_messaging_and_notifications.sql` | ✅ Créé | Schéma SQL `conversations`, `messages`, `notifications`, triggers & RLS |
| `lib/shared/models/chat_message.dart` | ✅ Créé | Modèle Dart pour les messages de chat |
| `lib/shared/models/conversation.dart` | ✅ Créé | Modèle Dart pour les fils de discussion |
| `lib/shared/models/app_notification.dart` | ✅ Créé | Modèle Dart pour les notifications in-app |
| `lib/features/messaging/data/services/chat_service.dart` | ✅ Créé | Service Supabase pour les messages et Realtime |
| `lib/features/messaging/data/services/notification_service.dart` | ✅ Créé | Service Supabase pour les notifications et Realtime |
| `lib/features/messaging/presentation/providers/chat_notifier.dart` | ✅ Créé | Gestion d'état Riverpod pour conversations et chat actif |
| `lib/features/messaging/presentation/providers/notification_notifier.dart` | ✅ Créé | Gestion d'état Riverpod pour les notifications |
| `lib/features/messaging/presentation/screens/conversations_screen.dart` | ✅ Créé | Écran de liste des conversations |
| `lib/features/messaging/presentation/screens/chat_screen.dart` | ✅ Créé | Écran de discussion 1-à-1 |
| `lib/features/messaging/presentation/screens/notifications_screen.dart` | ✅ Créé | Écran du centre de notifications |
| `lib/features/home/presentation/screens/home_screen.dart` | ✅ Mis à jour | Intégration des badges et boutons Messagerie & Notifications |
| `lib/features/home/presentation/widgets/post_card.dart` | ✅ Mis à jour | Bouton pour contacter directement l'auteur d'un post |
| `lib/core/router/route_names.dart` | ✅ Mis à jour | Définition des nouvelles routes |
| `lib/core/router/app_router.dart` | ✅ Mis à jour | Configuration GoRouter pour les écrans Phase 7 |
| `test/messaging_test.dart` | ✅ Créé | 12 tests unitaires et widgets Phase 7 (61 tests au total) |

---

## ✅ PHASE 8 — TERMINÉE (Modération & Panneau Administrateur)

### Objectif
Système complet de signalement citoyen (posts, commentaires, lieux, membres), gestion des rôles RBAC (`member`, `moderator`, `super_admin`), tableau de bord d'administration avec statistiques clés en direct, modération des signalements, suspension d'utilisateurs et masquage de publications abusives.

### Résultats des validations
| Outil | Résultat |
|---|---|
| `flutter analyze` | ✅ **0 issue** (`No issues found!`) |
| `flutter test` | ✅ **71/71 tests passés** (+10 tests Phase 8) |

---

### Réalisations détaillées Phase 8

1. **Base de données & Fonctions RPC sécurisées (Supabase) :**
   - Migration SQL : `supabase/migrations/007_moderation_and_admin.sql`.
   - Table `reports` avec contraintes d'intégrité, motifs prédéfinis et statuts (`pending`, `reviewed`, `resolved`, `dismissed`).
   - Fonctions RPC avec vérification stricte du rôle (`SECURITY DEFINER`) :
     - `admin_get_stats` : statistiques agrégées (membres, publications, lieux, signalements en attente).
     - `admin_toggle_post_status` : masquer ou rétablir une publication.
     - `admin_toggle_user_status` : suspendre ou réactiver un compte utilisateur.
     - `admin_update_user_role` : promotion de rôle (réservé aux `super_admin`).
     - `admin_resolve_report` : clôture d'un signalement avec note de modération.

2. **Modèles de données & Services :**
   - `lib/shared/models/content_report.dart` : modèle de signalement avec énumérations `ReportTargetType`, `ReportReason`, `ReportStatus`.
   - `lib/shared/models/admin_stats.dart` : modèle des métriques du dashboard.
   - `lib/features/moderation/data/services/admin_service.dart` : service d'administration complet.
   - `lib/features/moderation/presentation/providers/admin_notifier.dart` : StateNotifiers Riverpod.

3. **Interfaces utilisateurs :**
   - `lib/features/moderation/presentation/screens/admin_dashboard_screen.dart` : panneau d'administration 4 onglets (Vue d'ensemble, Signalements, Publications, Membres).
   - `lib/features/moderation/presentation/widgets/report_dialog.dart` : modal de signalement accessible depuis les publications via le menu "⋮".
   - `lib/features/profile/presentation/screens/profile_screen.dart` : accès direct au tableau d'administration pour les modérateurs et super-admins.

---

## ✅ PHASE 9 — TERMINÉE (Mode hors connexion & Optimisations)

### Objectif
Mise en place d'un cache local persistant pour la consultation hors-ligne, détection de connectivité réseau en temps réel, synchronisation automatique en arrière-plan à la reconnexion, bannière flottante de statut réseau, et optimisations de performances.

### Résultats des validations
| Outil | Résultat |
|---|---|
| `flutter analyze` | ✅ **0 issue** (`No issues found!`) |
| `flutter test` | ✅ **89/89 tests passés** (+18 tests Phase 9) |

---

### Réalisations détaillées Phase 9

1. **Cache local & Persistance des données :**
   - `lib/core/services/local_cache_service.dart` : gestionnaire de cache pour les publications, lieux, profils et horodatage de validité (TTL 24h).
   - Sérialisation JSON bidirectionnelle implémentée sur les modèles fondamentaux :
     - `Post.toJson()` & `Post.fromJson()`
     - `Place.toJson()` & `Place.fromJson()`
     - `UserProfile.toJson()` & `UserProfile.fromJson()`
     - `AppCategory.toJson()` & `AppCategory.fromJson()`
     - `PostMedia.toJson()` & `PostMedia.fromJson()`

2. **Connectivité & Synchronisation temps réel :**
   - `lib/core/services/connectivity_service.dart` : détection d'état et stream `connectivityStreamProvider` via `connectivity_plus`.
   - `lib/core/services/cache_sync_service.dart` : service de synchronisation automatique au démarrage et dès le retour d'une connexion internet.
   - `FeedNotifier` (`lib/features/home/presentation/providers/feed_notifier.dart`) : stratégie offline-first avec fallback automatique sur le cache local.

3. **Interface utilisateur & Feedback visuel :**
   - `lib/core/widgets/offline_banner_widget.dart` : bannière dynamique signalant le « Mode hors connexion — données locales ».
   - `lib/core/screens/main_shell_screen.dart` : intégration de la bannière dans le Shell principal au-dessus de tous les onglets.
   - `main.dart` : amorçage de la synchronisation en arrière-plan sans bloquer le rendu initial.

---

## 📋 FEUILLE DE ROUTE DU PROJET

| Phase | Intitulé | Statut |
|---|---|---|
| Phase 1 | Architecture + Navigation + Thème | ✅ Terminée |
| Phase 2 | Supabase + Auth + Base de données | ✅ Terminée |
| Phase 3 | Publications (photos/vidéos) + Compression & Upload médias | ✅ Terminée |
| Phase 4 | Fil d'actualité + Interactions sociales (likes, favoris, partages, commentaires) | ✅ Terminée |
| Phase 5 | Exploration + Cartes interactives + Géolocalisation GPS | ✅ Terminée |
| Phase 6 | TOP MOBI + Système de notation des lieux | ✅ Terminée |
| Phase 7 | Notifications push + Messagerie | ✅ Terminée |
| Phase 8 | Modération + Panneau d'administration | ✅ Terminée |
| Phase 9 | Mode hors connexion + Optimisations performances | ✅ Terminée |
| Phase 10 | Déploiement Play Store / App Store | ✅ APK Release généré (60.6 Mo) |
