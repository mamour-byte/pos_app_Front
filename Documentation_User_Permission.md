1. Authentification
Toutes les routes ci-dessous sont publiques (pas de token requis).

1.1 Inscription (nouveau compte + entreprise)
Étape 1 — Demander l'OTP

POST /auth/phone/otp/request
Content-Type: application/json

{
  "phoneNumber": "+221771234567",
  "purpose": "register"
}

Copy
http
Réponse :

{ "message": "Code OTP envoye", "expiresInSeconds": 600 }

Copy
json
Étape 2 — Vérifier l'OTP

POST /auth/phone/otp/verify

{
  "phoneNumber": "+221771234567",
  "purpose": "register",
  "code": "123456"
}

Copy
http
Réponse :

{ "otpToken": "<jwt>", "expiresInSeconds": 600 }

Copy
json
Stocker otpToken temporairement (valide 10 min).

Étape 3 — Créer le compte

POST /auth/phone/register

{
  "phoneNumber": "+221771234567",
  "otpToken": "<otpToken de l'étape 2>",
  "pin": "123456",
  "name": "Prénom Nom",
  "email": "user@example.com",          // optionnel
  "companyName": "Ma Boutique",
  "companyAddress": "Dakar",             // optionnel
  "companyPhone": "+221771234567",       // optionnel
  "acceptedTerms": true,
  "biometricEnabled": false,             // optionnel
  "deviceId": "device-uuid"             // optionnel mais recommandé
}


Copy
http
Réponse :

{
  "access_token": "<jwt>",
  "refresh_token": "<jwt>",
  "user": {
    "id": "uuid",
    "name": "Prénom Nom",
    "email": "user@example.com",
    "phoneNumber": "+221771234567",
    "role": "admin",
    "companyId": "uuid",
    "branchId": "uuid"
  }
}

Copy
json
À la création, l'utilisateur est toujours admin. Un abonnement trial (7 jours) est automatiquement créé.

1.2 Connexion quotidienne (même appareil)
POST /auth/phone/login/pin

{
  "phoneNumber": "+221771234567",
  "pin": "123456",
  "deviceId": "device-uuid"   // optionnel
}

Copy
Réponse : même structure que l'inscription.

1.3 Connexion sur un nouvel appareil (requiert OTP)
Même flow OTP (purpose: "login") puis :

POST /auth/phone/login/new-device

{
  "phoneNumber": "+221771234567",
  "pin": "123456",
  "otpToken": "<otpToken>",
  "deviceId": "nouveau-device-uuid"
}

Copy
http
1.4 Réinitialisation du PIN
OTP avec purpose: "reset_pin", puis :

POST /auth/phone/pin/reset

{
  "phoneNumber": "+221771234567",
  "otpToken": "<otpToken>",
  "pin": "654321"
}

Copy
http
Tous les refresh tokens sont révoqués → l'utilisateur doit se reconnecter.

1.5 Profil & mise à jour
GET  /auth/me                          // profil complet
PATCH /auth/update                     // modifier nom, email, companyName, etc.
PATCH /auth/phone/biometric            // { "enabled": true }

Copy
http
1.6 Déconnexion
POST /auth/logout
{ "refreshToken": "<token>" }          // déconnecte cette session uniquement
// ou body vide → révoque TOUS les tokens

POST /auth/logout-device
{ "refreshToken": "<token>", "deviceId": "uuid" }

Copy
http
2. Tokens & Sessions
Structure du JWT (access_token)
{
  "sub": "userId",
  "email": "user@example.com",
  "phoneNumber": "+221771234567",
  "companyId": "uuid",
  "role": "admin|manager|cashier",
  "branchId": "uuid",
  "exp": 1234567890
}

Copy
json
Token	Durée	Usage
access_token	1 heure	Bearer sur chaque requête
refresh_token	90 jours	Rotation du access_token
Rafraîchir le token
POST /auth/refresh

{
  "refreshToken": "<refresh_token>",
  "deviceId": "device-uuid"   // optionnel
}

Copy
http
Réponse :

{
  "access_token": "<nouveau jwt>",
  "refresh_token": "<nouveau refresh token>"
}

Copy
json
Le refresh token est à usage unique (rotation). Toujours sauvegarder le nouveau.

Stratégie recommandée côté front
Toutes les requêtes → Header: Authorization: Bearer <access_token>

Si réponse 401 :
  → POST /auth/refresh avec le refresh_token
  → Rejouer la requête originale avec le nouveau access_token
  → Si /refresh échoue → rediriger vers login

Copy
3. Rôles & Permissions
3.1 Les 3 rôles
Rôle	Description
admin	Propriétaire, accès total, ne peut pas être supprimé
manager	Gestion boutique, pas de gestion d'utilisateurs ni d'abonnement
cashier	Caisse uniquement
3.2 Permissions disponibles
sales.create             // créer une vente
sales.view.own           // voir ses propres ventes
sales.view.branch        // voir toutes les ventes de sa boutique
sales.view.all           // voir toutes les ventes de toutes boutiques
sales.delete             // supprimer une vente

products.manage          // créer/modifier/archiver des produits
products.view            // consulter les produits

reports.view.own         // ses propres rapports
reports.view.branch      // rapports de sa boutique
reports.view.all         // rapports toutes boutiques
reports.advanced         // rapports avancés

users.manage             // créer/modifier/supprimer des employés
branches.manage          // gérer les boutiques
cash.session.manage      // ouvrir/fermer la caisse
invoices.generate        // générer des factures
tickets.print            // imprimer des tickets

subscription.manage      // gérer l'abonnement
settings.manage          // paramètres entreprise


Copy
3.3 Permissions par défaut par rôle
Permission	admin	manager	cashier
sales.create	✅	✅	✅
sales.view.own	✅	✅	✅
sales.view.branch	✅	✅	❌
sales.view.all	✅	❌	❌
sales.delete	✅	❌	❌
products.manage	✅	✅	❌
products.view	✅	✅	✅
reports.view.own	✅	✅	✅
reports.view.branch	✅	✅	❌
reports.view.all	✅	❌	❌
reports.advanced	✅	❌	❌
users.manage	✅	❌	❌
branches.manage	✅	❌	❌
cash.session.manage	✅	✅	✅
invoices.generate	✅	✅	✅
tickets.print	✅	✅	✅
subscription.manage	✅	❌	❌
settings.manage	✅	❌	❌
Les admins ont toujours toutes les permissions, même sans override.

3.4 Récupérer les permissions effectives
GET /users/me/permissions
Authorization: Bearer <token>

Copy
http
Réponse :

[
  "sales.create",
  "sales.view.own",
  "sales.view.branch",
  "products.view",
  "cash.session.manage",
  "tickets.print"
]

Copy
json
C'est la liste finale = défauts du rôle + overrides individuels. À charger au login et à mettre en cache localement.

3.5 Logique de vérification côté front
// Stocker les permissions dans un store (Zustand, Redux, Pinia…)
const userPermissions: string[] = await fetchMyPermissions();

// Vérifier avant d'afficher un bouton ou d'accéder à une route
function can(permission: string): boolean {
  return userPermissions.includes(permission);
}

// Exemples d'usage
if (can('products.manage'))  // afficher bouton "Ajouter produit"
if (can('reports.view.all')) // afficher onglet "Tous les rapports"
if (can('users.manage'))     // afficher menu "Employés"


Copy
ts
4. Abonnements
4.1 Plans disponibles
Plan	Durée	Prix	Max utilisateurs	Max boutiques	Rapports avancés
trial	7 jours	Gratuit	1	1	❌
monthly	1 mois	1 000 XOF	4	3	✅
quarterly	3 mois	 3000 XOF	4	3	✅
yearly	12 mois	   10000 XOF	4	3	✅
Période de grâce : 3 jours pour trial, 5 jours pour les plans payants.

4.2 Vérifier le statut de l'abonnement
GET /subscription/status
Authorization: Bearer <token>

Copy
http
Réponses possibles :

Abonnement actif normal :

{
  "isActive": true,
  "inGracePeriod": false,
  "status": "active",
  "plan": "monthly",
  "daysLeft": 18,
  "startDate": "2025-01-01T00:00:00.000Z",
  "endDate": "2025-02-01T00:00:00.000Z",
  "amount": 500
}

Copy
json
En période de grâce :

{
  "isActive": true,
  "inGracePeriod": true,
  "status": "active",
  "daysLeft": 3,
  "endDate": "...",
  "gracePeriodEndDate": "...",
  "plan": "monthly"
}

Copy
json
Expiré :

{
  "isActive": false,
  "reason": "expired",
  "status": "expired",
  "endDate": "...",
  "daysLeft": 0
}

Copy
json
Suspendu (paiement en attente) :

{
  "isActive": false,
  "reason": "payment_pending",
  "status": "suspended"
}

Copy
json
Aucun abonnement :

{
  "isActive": false,
  "reason": "no_subscription",
  "status": "no_subscription"
}

Copy
json
4.3 Souscrire / renouveler
POST /subscription/subscribe
Authorization: Bearer <token>

{
  "planType": "monthly",          // monthly | quarterly | yearly
  "paymentMethod": "wave",        // wave | orange_money
  "phoneNumber": "+221771234567"  // numéro Wave/OM
}

Copy
http
Réponse (paiement initié) :

{
  "subscription": { "id": "uuid", "plan": "monthly", "status": "suspended", ... },
  "payment": { "id": "uuid", "status": "pending", ... },
  "paymentResult": { ... },       // données Wave (ex: URL de paiement)
  "message": "Abonnement cree. Veuillez completer le paiement.",
  "status": "pending"
}

Copy
json
Erreur si abonnement déjà actif :

{
  "statusCode": 400,
  "message": "Vous avez deja un abonnement actif en cours.",
  "currentStatus": "active",
  "endDate": "...",
  "plan": "monthly"
}

Copy
json
Erreur si paiement en cours :

{
  "statusCode": 400,
  "message": "Un paiement d'abonnement est déjà en cours...",
  "paymentStatus": "pending",
  "retryAfter": 8
}

Copy
json
4.4 Vérifier le statut du dernier paiement
GET /subscription/payment-status
Authorization: Bearer <token>

Copy
http
{
  "hasPayment": true,
  "status": "pending",          // pending | completed | failed | cancelled
  "paymentId": "uuid",
  "minutesElapsed": 4,
  "canRetry": false
}

Copy
json
Utiliser ce endpoint pour poller après un paiement Wave (toutes les 5-10 secondes) jusqu'à status: "completed" ou canRetry: true.

4.5 Historique des abonnements
GET /subscription/history
Authorization: Bearer <token>

Copy
http
5. Gestion des utilisateurs / Employés
Toutes ces routes nécessitent le rôle admin.

5.1 Créer un employé
POST /users/employees
Authorization: Bearer <token>

{
  "name": "Jean Dupont",
  "phoneNumber": "+221770000001",
  "pin": "123456",
  "role": "cashier",            // cashier | manager
  "branchId": "uuid-de-la-boutique"
}

Copy
http
Erreur 403 si la limite d'utilisateurs du plan est atteinte.

5.2 Lister les employés
GET /users/employees?page=1&limit=20
Authorization: Bearer <token>

Copy
http
{
  "data": [
    {
      "id": "uuid",
      "name": "Jean Dupont",
      "phoneNumber": "+221770000001",
      "role": "cashier",
      "branchId": "uuid",
      "branch": { "id": "uuid", "name": "Boutique Principale" },
      "created_at": "2025-01-01T00:00:00.000Z"
    }
  ],
  "meta": { "total": 3, "page": 1, "limit": 20, "totalPages": 1 }
}

Copy
json
5.3 Supprimer un employé
DELETE /users/employees/:id
Authorization: Bearer <token>

Copy
http
5.4 Consulter les permissions d'un employé
GET /users/employees/:id/permissions
Authorization: Bearer <token>

Copy
http
Réponse : tableau de strings (même format que /users/me/permissions)

5.5 Modifier les permissions d'un employé
POST /users/employees/:id/permissions
Authorization: Bearer <token>

{
  "permissions": [
    { "permission": "sales.view.branch", "granted": true },
    { "permission": "products.manage", "granted": false }
  ]
}

Copy
http
Seules les divergences par rapport aux défauts du rôle sont stockées. La réponse retourne les permissions effectives finales.

6. Flux complets côté front
6.1 Au démarrage de l'app
1. Lire access_token + refresh_token du storage local
2. Si access_token présent → décoder le JWT (sans vérif serveur) pour lire role, companyId, branchId
3. GET /users/me/permissions → stocker la liste
4. GET /subscription/status → stocker le statut
5. Si isActive = false → rediriger vers écran "Abonnement expiré"

Copy
6.2 Gestion du 401 (interceptor HTTP)
Requête échoue avec 401
  → POST /auth/refresh
  → Succès → sauvegarder les nouveaux tokens, rejouer la requête
  → Échec   → vider le storage, rediriger vers login

Copy
6.3 Protection des routes
Route protégée par rôle → vérifier user.role depuis le token décodé
Route protégée par permission → vérifier via la liste permissions en cache
Route protégée par abonnement → vérifier subscription.isActive

Copy
6.4 Affichage conditionnel (exemple React/Vue)
// Masquer si permission manquante
{can('products.manage') && <Button>Ajouter un produit</Button>}

// Masquer si abonnement plan limité
{subscription.plan !== 'trial' && <Tab>Rapports avancés</Tab>}

// Avertissement période de grâce
{subscription.inGracePeriod && (
  <Banner type="warning">
    Abonnement expiré. Il vous reste {subscription.daysLeft} jour(s).
  </Banner>
)}

Copy
tsx
6.5 Codes d'erreur fréquents
Code HTTP	Signification	Action recommandée
401	Token expiré/invalide	Tenter refresh → sinon logout
403 - Non authentifié	Pas de token	Rediriger vers login
403 - permissions	Permission manquante	Afficher "Accès refusé"
403 - abonnement	Abonnement inactif	Rediriger vers page abonnement
403 - limite utilisateurs	Plan saturé	Proposer upgrade
400 - abonnement actif	Renouvellement prématuré	Afficher date d'expiration
400 - paiement en cours	Double souscription	Poller /subscription/payment-status
