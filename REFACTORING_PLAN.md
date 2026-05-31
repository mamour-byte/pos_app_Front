# 🚀 PLAN DE REFACTORING - POS APP FRONTEND

## 📋 Vue d'ensemble

**Objectif**: Refondre le frontend POS app Flutter pour s'adapter au backend existant (http://localhost:3000) et améliorer l'architecture, la sécurité et la scalabilité.

**Backend API**: JWT Bearer Token authentication avec endpoints pour Auth, Users, Company, Branches, Products, Sales, Cash Sessions, Subscription, Payments.

**Approche**: Migration progressive par phases avec minimalisation des risques.

**Architecture cible**: Clean Architecture + Riverpod + Offline-first support

---

## 🎯 PHASES DU PROJET

### PHASE 1: ANALYSE DES BESOINS BACKEND ET CONTRAT API
**Durée estimée**: 2-3 jours  
**Priorité**: 🔴 CRITIQUE  
**Statut**: ✅ TERMINÉE

#### Tâches:
- [x] Analyser l'API backend existante (endpoints, données, auth)
- [x] Documenter tous les endpoints avec leurs specs (`API_DOCUMENTATION.md`)
- [x] Créer la configuration API centralisée (`lib/core/config/api_config.dart`)
- [x] Définir les constantes d'endpoints par module (`ApiEndpoints` — tous les modules couverts)
- [x] Configurer les environnements (dev/staging/prod dans `ApiConfig.baseUrl`)
- [x] Migrer les constantes d'erreur dans `ApiConfig` (`errServer`, `errUnauthorized`, `errUnknown`)
- [x] Migrer `http_service.dart` vers `ApiConfig` (suppression de la dépendance à `constant.dart`)
- [x] Déprécier `constant.dart` (alias vers `ApiConfig`, suppression en fin de Phase 5)

> ⚠️ `rate_limiter.dart` supprimé du plan — le retry 429 avec backoff exponentiel est déjà géré dans `http_service.dart`.

#### Modules Backend couverts dans `ApiEndpoints`:
- **Auth**: login, register, logout, me, update, refresh
- **Users**: me, employees
- **Company**: me
- **Branches**: list, detail
- **Products**: list, count, top-products, detail, archive, adjust-stock, stock-movements
- **Sales**: list, sync, detail, today-total, monthly-total, weekly-summary, monthly-revenue-summary
- **Cash Sessions**: open, close, transactions, current, history
- **Subscription**: status, subscribe, payment-status, history
- **Payments**: list, user/all, by-subscription, detail, complete, fail

#### Livrables:
- [x] `lib/core/config/api_config.dart` — `ApiConfig` (env, timeouts, cache, erreurs) + `ApiEndpoints` (tous modules)
- [x] `lib/constant.dart` — déprécié, alias vers `ApiConfig`, à supprimer en Phase 5

---

### PHASE 2: RESTRUCTURATION DE L'ARCHITECTURE (CLEAN ARCHITECTURE)
**Durée estimée**: 3-4 jours  
**Priorité**: 🔴 CRITIQUE

#### Tâches:
- [x] Créer la nouvelle structure de dossiers Clean Architecture
- [x] Mettre en place les couches: Domain, Data, Presentation
- [x] Créer les interfaces Repository
- [x] Implémenter les DTOs (Data Transfer Objects)
- [x] Mettre en place le système d'erreur unifié
- [x] Créer les use cases pour la logique métier
- [ ] Créer les interfaces Repository pour tous les modules backend
- [ ] Implémenter le système de permissions basé sur les rôles

#### Nouvelle structure cible:
```
lib/
├── core/
│   ├── config/          # Configuration app
│   ├── constants/       # Constantes globales
│   ├── error/           # Exceptions et failures
│   ├── network/         # Network info, logging
│   ├── theme/           # Thème app
│   ├── utils/           # Utilitaires
│   └── router/          # Navigation
├── data/
│   ├── models/          # DTOs pour API
│   ├── repositories/    # Implémentation repositories
│   └── datasources/     # API sources, cache sources
├── domain/
│   ├── entities/        # Entités métier pures
│   ├── repositories/    # Interfaces repositories
│   └── usecases/        # Cas d'utilisation
├── presentation/
│   ├── providers/       # State management (Riverpod)
│   ├── pages/           # Écrans
│   └── widgets/         # Composants réutilisables
└── services/
    └── api/             # Services API génériques
```

#### Livrables:
- Nouvelle structure de dossiers créée
- `lib/core/error/exceptions.dart` - Système d'erreur unifié
- `lib/core/error/failures.dart` - Types d'échecs
- `lib/domain/usecases/` - Use cases de base

---

### PHASE 3: REFACTORISATION AUTHENTIFICATION ET SÉCURITÉ
**Durée estimée**: 3-4 jours  
**Priorité**: 🔴 CRITIQUE

#### Tâches:
- [x] Implémenter la validation d'entrée centralisée
- [ ] Implémenter le JWT token management avec refresh mechanism
- [ ] Sécuriser le stockage des tokens (flutter_secure_storage)
- [ ] Implémenter l'interceptor pour ajouter automatiquement le Bearer token
- [ ] Gérer le token refresh automatique (401 responses)
- [ ] Implémenter le logout avec suppression des tokens
- [ ] Ajouter l'encryption des données sensibles locales
- [ ] Mettre en place le timeout de session
- [ ] Sécuriser les URLs (HTTPS pour production)

#### JWT Token Flow:
- Access token (court durée) + Refresh token (long durée)
- Refresh automatique sur 401
- Stockage sécurisé avec flutter_secure_storage

#### Livrables:
- `lib/data/datasources/auth_remote_datasource.dart` - API auth endpoints
- `lib/domain/usecases/auth/login_usecase.dart` - Déjà corrigé
- `lib/domain/usecases/auth/register_usecase.dart` - Nouveau
- `lib/domain/usecases/auth/refresh_token_usecase.dart` - Token refresh
- `lib/domain/usecases/auth/logout_usecase.dart` - Logout
- `lib/core/security/token_manager.dart` - Gestion des tokens JWT
- `lib/core/security/secure_storage_service.dart` - Stockage sécurisé
- `lib/core/network/auth_interceptor.dart` - Interceptor JWT automatique
- `lib/core/utils/validators.dart` - Validation centralisée (déjà créé)

---

### PHASE 4: MIGRATION STATE MANAGEMENT (PROVIDER → RIVERPOD)
**Durée estimée**: 4-5 jours  
**Priorité**: 🟠 ÉLEVÉE

#### Tâches:
- [ ] Installer et configurer Riverpod (flutter_riverpod, riverpod_annotation)
- [ ] Créer les providers pour l'authentification (AuthNotifier)
- [ ] Créer les providers pour les utilisateurs (UserNotifier)
- [ ] Créer les providers pour l'entreprise (CompanyNotifier)
- [ ] Créer les providers pour les boutiques (BranchNotifier)
- [ ] Créer les providers pour les produits (ProductNotifier)
- [ ] Créer les providers pour les ventes (SaleNotifier)
- [ ] Créer les providers pour les sessions de caisse (CashSessionNotifier)
- [ ] Créer les providers pour l'abonnement (SubscriptionNotifier)
- [ ] Créer les providers pour les paiements (PaymentNotifier)
- [ ] Implémenter le système de permissions basé sur les rôles dans les providers

#### Livrables:
- `pubspec.yaml` mis à jour avec Riverpod
- `lib/presentation/providers/auth/auth_provider.dart` - Auth state management
- `lib/presentation/providers/user/user_provider.dart` - User state
- `lib/presentation/providers/company/company_provider.dart` - Company state
- `lib/presentation/providers/branch/branch_provider.dart` - Branch state
- `lib/presentation/providers/product/product_provider.dart` - Product state
- `lib/presentation/providers/sale/sale_provider.dart` - Sale state
- `lib/presentation/providers/cash_session/cash_session_provider.dart` - Cash session state
- `lib/presentation/providers/subscription/subscription_provider.dart` - Subscription state
- `lib/presentation/providers/payment/payment_provider.dart` - Payment state
- `lib/core/permissions/permission_service.dart` - Service de permissions

---

### PHASE 5: REFACTORISATION SERVICES API ET REPOSITORIES
**Durée estimée**: 4-5 jours  
**Priorité**: 🟠 ÉLEVÉE

#### Tâches:
- [ ] Créer/Refactoriser le HttpService avec support JWT
- [ ] Créer les repositories pour tous les modules backend
- [ ] Implémenter les datasources distantes (API) pour chaque module
- [ ] Implémenter les datasources locales (cache/offline) avec Hive/SQLite
- [ ] Mettre en place la stratégie de cache (Cache-First pour lecture, Network-First pour écriture)
- [ ] Créer les mappers DTO ↔ Entity pour chaque module
- [ ] Implémenter la synchronisation offline pour les ventes

#### Modules à implémenter:
- **AuthRepository**: login, register, refresh, logout, update profile
- **UserRepository**: get me, create employee, list employees
- **CompanyRepository**: get me, update
- **BranchRepository**: create, list, get detail, update
- **ProductRepository**: create, list, count, top-products, get detail, update, archive, adjust stock, stock movements
- **SaleRepository**: create, sync offline, list, today total, monthly total, weekly summary, monthly revenue summary, get detail
- **CashSessionRepository**: open, close, add transaction, get current, list history
- **SubscriptionRepository**: get status, subscribe, get payment status, get history
- **PaymentRepository**: create, list user payments, list subscription payments, get detail

#### Livrables:
- `lib/services/api/http_service.dart` - HTTP client avec JWT support
- `lib/data/repositories/auth/auth_repository_impl.dart`
- `lib/data/repositories/user/user_repository_impl.dart`
- `lib/data/repositories/company/company_repository_impl.dart`
- `lib/data/repositories/branch/branch_repository_impl.dart`
- `lib/data/repositories/product/product_repository_impl.dart`
- `lib/data/repositories/sale/sale_repository_impl.dart`
- `lib/data/repositories/cash_session/cash_session_repository_impl.dart`
- `lib/data/repositories/subscription/subscription_repository_impl.dart`
- `lib/data/repositories/payment/payment_repository_impl.dart`
- `lib/data/datasources/auth/auth_remote_datasource.dart`
- `lib/data/datasources/product/product_remote_datasource.dart`
- `lib/data/datasources/sale/sale_remote_datasource.dart`
- `lib/data/datasources/local/offline_sale_local_datasource.dart` - Pour sync offline

---

### PHASE 6: RESTRUCTURATION MODELS ET ENTITÉS
**Durée estimée**: 2-3 jours  
**Priorité**: 🟡 MOYENNE

#### Tâches:
- [x] Créer les entités de domaine pures (User déjà créé)
- [ ] Créer les entités pour tous les modules backend
- [ ] Créer les DTOs pour l'API (Models)
- [ ] Implémenter les mappers Entity ↔ DTO pour chaque module
- [ ] Ajouter la validation des models
- [ ] Créer les factories de création

#### Entités de domaine à créer:
- `lib/domain/entities/user.dart` - Déjà créé
- `lib/domain/entities/company.dart` - Company entity
- `lib/domain/entities/branch.dart` - Branch entity
- `lib/domain/entities/product.dart` - Product entity
- `lib/domain/entities/sale.dart` - Sale entity
- `lib/domain/entities/sale_item.dart` - Sale item entity
- `lib/domain/entities/cash_session.dart` - Cash session entity
- `lib/domain/entities/cash_transaction.dart` - Cash transaction entity
- `lib/domain/entities/subscription.dart` - Subscription entity
- `lib/domain/entities/payment.dart` - Payment entity
- `lib/domain/entities/stock_movement.dart` - Stock movement entity

#### DTOs (Models) à créer:
- `lib/data/models/auth_response_model.dart` - Login/Register response
- `lib/data/models/user_model.dart` - User DTO
- `lib/data/models/company_model.dart` - Company DTO
- `lib/data/models/branch_model.dart` - Branch DTO
- `lib/data/models/product_model.dart` - Product DTO
- `lib/data/models/sale_model.dart` - Sale DTO
- `lib/data/models/cash_session_model.dart` - Cash session DTO
- `lib/data/models/subscription_model.dart` - Subscription DTO
- `lib/data/models/payment_model.dart` - Payment DTO

#### Livrables:
- Toutes les entités de domaine créées
- Tous les DTOs créés
- Mappers pour chaque module

---

### PHASE 7: REFACTORISATION UI ET COMPOSANTS
**Durée estimée**: 5-7 jours  
**Priorité**: 🟡 MOYENNE

#### Tâches:
- [ ] Créer un design system cohérent (couleurs, typographie, espacements)
- [ ] Implémenter le thème app avec Material 3
- [ ] Créer des composants réutilisables avancés
- [ ] Refactoriser les pages principales selon les modules backend
- [ ] Améliorer le responsive design (mobile, tablette)
- [ ] Refactoriser les formulaires avec validation
- [ ] Créer des composants de loading, error et empty states
- [ ] Améliorer l'accessibilité (semantic labels, contrast)
- [ ] Implémenter les animations et transitions fluides

#### Pages à créer/refactoriser:
- `lib/presentation/pages/auth/login_page.dart` - Login
- `lib/presentation/pages/auth/register_page.dart` - Register
- `lib/presentation/pages/home/dashboard_page.dart` - Dashboard avec stats
- `lib/presentation/pages/product/product_list_page.dart` - Liste produits
- `lib/presentation/pages/product/product_detail_page.dart` - Détail produit
- `lib/presentation/pages/product/product_form_page.dart` - Créer/Modifier produit
- `lib/presentation/pages/sale/sale_page.dart` - Point de vente
- `lib/presentation/pages/sale/sale_history_page.dart` - Historique ventes
- `lib/presentation/pages/cash_session/cash_session_page.dart` - Session caisse
- `lib/presentation/pages/branch/branch_list_page.dart` - Liste boutiques
- `lib/presentation/pages/subscription/subscription_page.dart` - Abonnement
- `lib/presentation/pages/profile/profile_page.dart` - Profil utilisateur

#### Composants réutilisables:
- `lib/presentation/widgets/common/loading_widget.dart` - Loading spinner
- `lib/presentation/widgets/common/error_widget.dart` - Error display
- `lib/presentation/widgets/common/empty_state_widget.dart` - Empty state
- `lib/presentation/widgets/common/app_button.dart` - Button stylisé
- `lib/presentation/widgets/common/app_text_field.dart` - Text field avec validation
- `lib/presentation/widgets/common/product_card.dart` - Card produit
- `lib/presentation/widgets/common/sale_item_card.dart` - Card item vente
- `lib/presentation/widgets/common/stat_card.dart` - Card statistique

#### Design System:
- `lib/core/theme/app_theme.dart` - Thème app
- `lib/core/theme/app_colors.dart` - Couleurs
- `lib/core/theme/app_text_styles.dart` - Styles texte
- `lib/core/theme/app_spacing.dart` - Espacements

#### Livrables:
- Design system complet
- Toutes les pages créées/refactorisées
- Composants réutilisables créés

---

### PHASE 8: TESTS ET DOCUMENTATION
**Durée estimée**: 3-4 jours  
**Priorité**: 🟡 MOYENNE

#### Tâches:
- [ ] Configurer l'environnement de tests (flutter_test, mockito)
- [ ] Écrire des tests unitaires pour les use cases (auth, product, sale, etc.)
- [ ] Écrire des tests unitaires pour les repositories
- [ ] Écrire des tests widget pour les composants UI
- [ ] Écrire des tests integration pour les flux principaux (login, sale creation)
- [ ] Documenter l'architecture Clean Architecture
- [ ] Documenter les use cases et repositories
- [ ] Créer des guides de contribution

#### Livrables:
- `test/unit/usecases/auth/login_usecase_test.dart`
- `test/unit/usecases/product/product_usecase_test.dart`
- `test/unit/repositories/auth_repository_test.dart`
- `test/unit/repositories/product_repository_test.dart`
- `test/widget/login_page_test.dart`
- `test/widget/sale_page_test.dart`
- `test/integration/auth_flow_test.dart`
- `test/integration/sale_flow_test.dart`
- `ARCHITECTURE.md` - Documentation architecture
- `CONTRIBUTING.md` - Guide contribution

---

### PHASE 9: SUPPORT OFFLINE ET SYNCHRONISATION
**Durée estimée**: 3-4 jours  
**Priorité**: � ÉLEVÉE

#### Tâches:
- [ ] Implémenter le stockage local avec Hive/SQLite
- [ ] Créer le système de détection de connectivité (connectivity_plus)
- [ ] Implémenter la synchronisation des ventes offline
- [ ] Gérer les conflits de synchronisation
- [ ] Implémenter la file d'attente pour les opérations offline
- [ ] Ajouter des indicateurs de synchronisation UI
- [ ] Implémenter le cache des produits pour consultation offline

#### Offline Sync Flow:
- Vente créée offline → Stockée localement avec offlineId
- Reconnexion → Synchronisation automatique via POST /sales/sync
- Gestion des conflits → offlineId utilisé pour déduplication
- Indicateur UI → Badge de synchronisation en cours

#### Livrables:
- `lib/data/datasources/local/offline_sale_datasource.dart` - Stockage local ventes
- `lib/data/datasources/local/product_cache_datasource.dart` - Cache produits
- `lib/core/offline/sync_manager.dart` - Gestionnaire de synchronisation
- `lib/core/offline/offline_queue.dart` - File d'attente offline
- `lib/core/network/connectivity_service.dart` - Service connectivité

---

### PHASE 10: INTÉGRATION PAIEMENTS (WAVE & ORANGE MONEY)
**Durée estimée**: 2-3 jours  
**Priorité**: � ÉLEVÉE

#### Tâches:
- [ ] Implémenter l'intégration Wave (SDK ou API)
- [ ] Implémenter l'intégration Orange Money (API)
- [ ] Créer les UI de sélection de méthode de paiement
- [ ] Gérer les callbacks de paiement (webhook Wave)
- [ ] Implémenter la vérification du statut de paiement
- [ ] Gérer les erreurs de paiement
- [ ] Ajouter les receipts/tickets de paiement

#### Méthodes de paiement supportées:
- **CASH**: Paiement espèces (local)
- **WAVE**: Paiement mobile via Wave
- **ORANGE_MONEY**: Paiement mobile via Orange Money
- **CARD**: Paiement carte (future)

#### Flow paiement:
- Sélection méthode → Initiation paiement → Callback confirmation → Mise à jour statut

#### Livrables:
- `lib/core/payment/wave_payment_service.dart` - Service Wave
- `lib/core/payment/orange_money_service.dart` - Service Orange Money
- `lib/presentation/pages/payment/payment_method_selection_page.dart` - UI sélection
- `lib/presentation/pages/payment/payment_confirmation_page.dart` - UI confirmation
- `lib/presentation/widgets/payment/payment_method_card.dart` - Card méthode paiement

---

### PHASE 11: OPTIMISATION ET PERFORMANCE
**Durée estimée**: 2-3 jours  
**Priorité**: � FAIBLE

#### Tâches:
- [ ] Optimiser le chargement des images (cached_network_image)
- [ ] Implémenter le lazy loading avancé pour les listes
- [ ] Optimiser les rebuilds de widgets (const, useMemoized)
- [ ] Mettre en place la pagination optimisée (infinite_scroll_pagination)
- [ ] Optimiser la taille de l'application (tree-shaking, code splitting)
- [ ] Implémenter le background sync pour les données
- [ ] Optimiser la consommation mémoire
- [ ] Implémenter le caching intelligent des réponses API

#### Livrables:
- Optimisations implémentées
- `lib/core/utils/performance_monitor.dart` - Monitoring performance
- Benchmarks de performance
- Rapport d'optimisation

---

### PHASE 12: MIGRATION ET DÉPLOIEMENT
**Durée estimée**: 2-3 jours  
**Priorité**: 🔴 CRITIQUE

#### Tâches:
- [ ] Préparer le script de migration des données existantes
- [ ] Configurer les environnements (dev/staging/prod)
- [ ] Implémenter le feature flagging (flutter_feature_flags)
- [ ] Préparer le rollback plan
- [ ] Configurer CI/CD (GitHub Actions / GitLab CI)
- [ ] Déployer en staging
- [ ] Tests utilisateur en staging
- [ ] Déployer en production
- [ ] Monitoriser les erreurs et performances (Sentry, Firebase Crashlytics)

#### Livrables:
- `MIGRATION_GUIDE.md` - Guide de migration
- Scripts de migration des données
- Configuration CI/CD
- Monitoring en place (Sentry/Firebase)
- Documentation de déploiement

---

## � DÉPENDANCES ENTRE PHASES

```
Phase 1 (API Contract)
    ↓
Phase 2 (Architecture)
    ↓
Phase 3 (Auth/Sécurité) ← Phase 6 (Models) ← Phase 5 (Services)
    ↓                                      ↓
Phase 4 (Riverpod) ←──────────────────────┘
    ↓
Phase 7 (UI)
    ↓
Phase 9 (Offline) ←──────────────────────┘
    ↓
Phase 10 (Paiements)
    ↓
Phase 8 (Tests) ←─────────── Phase 11 (Optimisation)
    ↓
Phase 12 (Déploiement)
```

## ⚠️ RISQUES ET MITIGATIONS

| Risque | Impact | Mitigation |
|--------|--------|------------|
| Breaking changes API | Élevé | Analyse complète Phase 1, Feature flags, Versioning |
| Perte de données offline | Critique | Backup pré-migration, Tests staging offline |
| Bugs régression | Élevé | Tests complets Phase 8, Déploiement progressif |
| Échec sync offline | Élevé | File d'attente robuste, Retry automatique |
| Problèmes paiement Wave/OM | Critique | Fallback paiement cash, Logs détaillés |
| Performance dégradée | Moyen | Optimisation Phase 11, Monitoring continu |
| Équipe disponible | Moyen | Priorisation des phases critiques |
| Dépendances tierces | Moyen | Versions lockées, Alternatives identifiées |

## 🎁 BÉNÉFICES ATTENDUS

- **Architecture scalable** (Clean Architecture) pour futures évolutions
- **Sécurité renforcée** (JWT, secure storage, encryption) pour la production
- **Support offline** pour continuité des ventes sans connexion
- **Maintenance facilitée** grâce à la séparation des responsabilités
- **Tests couvrants** pour réduire les bugs en production
- **Performance optimisée** pour meilleure UX (caching, lazy loading)
- **Documentation complète** pour onboarding facile
- **Intégration paiements** (Wave, Orange Money) pour flexibilité
- **UI/UX moderne** avec Material 3 et design system cohérent
- **Monitoring production** pour détection rapide des problèmes

## 📈 MÉTRIQUES DE SUCCÈS

- 0 bug critique en production post-migration
- 90%+ de couverture de tests pour les use cases et repositories
- < 2s de temps de chargement initial
- < 500ms de temps de réponse pour les requêtes API
- 0 erreur de sécurité identifiée (JWT, storage)
- 99%+ de taux de succès de synchronisation offline
- Architecture documentée à 100%
- UI/UX responsive sur mobile et tablette
- Support de 100% des endpoints backend documentés

---

## 🚀 PROCHAINES ÉTAPES

1. ✅ Valider le plan avec la documentation API backend
2. Démarrer la Phase 1 immédiatement (Configuration API)
3. Mettre en place un suivi hebdomadaire
4. Ajuster le plan selon les imprévus
5. Prioriser les phases critiques (1, 2, 3, 12)

**Date de début estimée**: Immédiat  
**Durée totale estimée**: 35-45 jours  
**Équipe recommandée**: 1-2 développeurs Flutter senior

---

## 📦 DÉPENDANCES TECHNIQUES À AJOUTER

### Core & Architecture
- `flutter_riverpod` - State management
- `riverpod_annotation` - Code generation pour Riverpod
- `dartz` - Functional programming (Either type déjà implémenté)

### Réseau & API
- `dio` - HTTP client avec interceptors
- `flutter_secure_storage` - Stockage sécurisé des tokens
- `connectivity_plus` - Détection connectivité

### Offline & Cache
- `hive` ou `sqflite` - Stockage local offline
- `hive_flutter` - Support Flutter pour Hive

### Validation
- Validators centralisés (déjà implémenté)

### UI & Design
- `flutter_screenutil` - Responsive design
- `cached_network_image` - Cache images
- `infinite_scroll_pagination` - Pagination optimisée
- `shimmer` - Loading placeholders

### Paiements
- SDK Wave (si disponible) ou API REST
- API Orange Money

### Monitoring & Debug
- `sentry_flutter` - Monitoring erreurs
- `firebase_crashlytics` - Crash reporting

### Tests
- `flutter_test` - Tests unitaires et widget
- `mockito` - Mocking pour tests
- `integration_test` - Tests integration

---

*Ce document est vivant et sera mis à jour tout au long du projet.*

