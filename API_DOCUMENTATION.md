# POS APP — Documentation API Backend

> **Base URL:** `http://localhost:3000`
> **Swagger UI:** `http://localhost:3000/api/docs`
> **Auth:** JWT Bearer Token — `Authorization: Bearer <token>`

---

## Table des matières

1. [Authentification & Sécurité](#1-authentification--sécurité)
2. [Auth `/auth`](#2-auth-auth)
3. [Users `/users`](#3-users-users)
4. [Company `/company`](#4-company-company)
5. [Branches `/branches`](#5-branches-branches)
6. [Products `/products`](#6-products-products)
7. [Sales `/sales`](#7-sales-sales)
8. [Cash Sessions `/cash-sessions`](#8-cash-sessions-cash-sessions)
9. [Subscription `/subscription`](#9-subscription-subscription)
10. [Payments `/payments`](#10-payments-payments)
11. [Rôles & Permissions](#11-rôles--permissions)
12. [JWT Payload](#12-jwt-payload)

---

## 1. Authentification & Sécurité

Toutes les routes sont protégées par **JWT** sauf celles marquées `[PUBLIC]`.

### Rate Limiting (par IP)

| Route | Limite | Fenêtre |
|-------|--------|---------|
| `POST /auth/login` | 10 requêtes | 15 min |
| `POST /auth/register` | 5 requêtes | 1 heure |
| Toutes les autres routes | 300 requêtes | 15 min |

### Headers requis

```
Authorization: Bearer <accessToken>
Content-Type: application/json
```

### Format de réponse d'erreur

```json
{
  "statusCode": 400,
  "message": "Description de l'erreur"
}
```

---

## 2. Auth `/auth`

| Méthode | Endpoint | Auth | Description |
|---------|----------|------|-------------|
| `POST` | `/auth/register` | PUBLIC | Inscription + création entreprise |
| `POST` | `/auth/login` | PUBLIC | Connexion |
| `POST` | `/auth/refresh` | PUBLIC | Rafraîchir le access token |
| `GET` | `/auth/me` | JWT | Profil de l'utilisateur connecté |
| `PATCH` | `/auth/update` | JWT | Modifier son profil |
| `POST` | `/auth/logout` | JWT | Déconnexion |

---

### POST `/auth/register` — Inscription

**Body**
```json
{
  "name": "string (max 120)",
  "email": "string (email valide)",
  "password": "string (min 10, max 128)",
  "companyName": "string (max 160)",
  "companyEmail": "string (email valide)",
  "companyAddress": "string (max 240)",
  "companyPhone": "string (max 40)",
  "acceptedTerms": true
}
```

**Réponse `201`**
```json
{
  "accessToken": "string",
  "refreshToken": "string",
  "user": {
    "userId": "uuid",
    "name": "string",
    "email": "string",
    "role": "admin",
    "companyId": "uuid"
  }
}
```

---

### POST `/auth/login` — Connexion

**Body**
```json
{
  "email": "string",
  "password": "string (min 6)"
}
```

**Réponse `200`**
```json
{
  "accessToken": "string",
  "refreshToken": "string",
  "user": {
    "userId": "uuid",
    "name": "string",
    "email": "string",
    "role": "admin | manager | cashier",
    "companyId": "uuid",
    "branchId": "uuid | null"
  }
}
```

---

### POST `/auth/refresh` — Rafraîchir le token

**Body**
```json
{ "refreshToken": "string" }
```

**Réponse `200`**
```json
{ "accessToken": "string" }
```

---

### GET `/auth/me` — Profil connecté

**Réponse `200`**
```json
{
  "userId": "uuid",
  "name": "string",
  "email": "string",
  "role": "string",
  "companyId": "uuid",
  "branchId": "uuid | null"
}
```

---

### PATCH `/auth/update` — Modifier son profil

**Body** *(tous les champs sont optionnels)*
```json
{
  "email": "string",
  "name": "string (min 3, max 120)",
  "password": "string (min 10, max 128)"
}
```

---

### POST `/auth/logout` — Déconnexion

**Body** *(optionnel)*
```json
{ "refreshToken": "string" }
```

---

## 3. Users `/users`

> Tous les endpoints nécessitent un JWT valide.

| Méthode | Endpoint | Rôles | Description |
|---------|----------|-------|-------------|
| `GET` | `/users/me` | tous | Profil de l'utilisateur connecté |
| `POST` | `/users/employees` | admin, manager | Créer un employé |
| `GET` | `/users/employees` | admin, manager | Lister les employés (paginé) |

---

### GET `/users/me` — Profil connecté

**Réponse `200`**
```json
{
  "userId": "uuid",
  "name": "string",
  "email": "string",
  "role": "string",
  "branchId": "uuid | null",
  "companyId": "uuid"
}
```

---

### POST `/users/employees` — Créer un employé

**Body**
```json
{
  "email": "string (email valide)",
  "password": "string (min 10, max 128)",
  "name": "string (max 120)",
  "role": "manager | cashier",
  "branchId": "uuid"
}
```

---

### GET `/users/employees` — Lister les employés

**Query params**

| Param | Type | Défaut | Description |
|-------|------|--------|-------------|
| `page` | number | `1` | Numéro de page |
| `limit` | number | `20` | Résultats par page |

**Réponse `200`**
```json
{
  "data": [ { "userId": "uuid", "name": "string", "email": "string", "role": "string", "branchId": "uuid" } ],
  "total": 42,
  "page": 1,
  "limit": 20
}
```

---

## 4. Company `/company`

| Méthode | Endpoint | Rôles | Description |
|---------|----------|-------|-------------|
| `POST` | `/company` | admin | Créer une entreprise |
| `GET` | `/company/me` | JWT | Infos de mon entreprise |
| `PATCH` | `/company/me` | JWT | Modifier mon entreprise |

---

### POST `/company` — Créer une entreprise *(admin)*

**Body**
```json
{
  "name": "string",
  "email": "string",
  "address": "string",
  "phone": "string"
}
```

---

### GET `/company/me` — Infos de mon entreprise

**Réponse `200`**
```json
{
  "id": "uuid",
  "name": "string",
  "email": "string",
  "address": "string",
  "phone": "string",
  "createdAt": "ISO date"
}
```

---

### PATCH `/company/me` — Modifier mon entreprise

**Body** *(tous les champs sont optionnels)*
```json
{
  "name": "string",
  "email": "string",
  "address": "string",
  "phone": "string"
}
```

---

## 5. Branches `/branches`

| Méthode | Endpoint | Rôles | Description |
|---------|----------|-------|-------------|
| `POST` | `/branches` | admin | Créer une boutique |
| `GET` | `/branches` | JWT | Lister les boutiques (paginé) |
| `GET` | `/branches/:id` | JWT | Détail d'une boutique |
| `PATCH` | `/branches/:id` | admin, manager | Modifier une boutique |

---

### POST `/branches` — Créer une boutique

**Body**
```json
{
  "name": "string (requis)",
  "address": "string (optionnel)",
  "phone": "string (optionnel)"
}
```

---

### GET `/branches` — Lister les boutiques

**Query params**

| Param | Type | Défaut |
|-------|------|--------|
| `page` | number | `1` |
| `limit` | number | `50` |

---

### GET `/branches/:id` — Détail d'une boutique

**Réponse `200`**
```json
{
  "id": "uuid",
  "name": "string",
  "address": "string",
  "phone": "string",
  "companyId": "uuid",
  "createdAt": "ISO date"
}
```

---

### PATCH `/branches/:id` — Modifier une boutique

**Body** *(tous les champs sont optionnels)*
```json
{
  "name": "string",
  "address": "string",
  "phone": "string"
}
```

---

## 6. Products `/products`

| Méthode | Endpoint | Rôles | Description |
|---------|----------|-------|-------------|
| `POST` | `/products` | admin, manager | Créer un produit |
| `GET` | `/products` | JWT | Lister les produits actifs |
| `GET` | `/products/count` | JWT | Nombre total de produits |
| `GET` | `/products/top-products` | JWT | Top 7 produits les plus vendus |
| `GET` | `/products/:id` | JWT | Détail d'un produit |
| `PATCH` | `/products/:id` | admin, manager | Modifier un produit |
| `PATCH` | `/products/:id/archive` | admin, manager | Archiver un produit |
| `POST` | `/products/:id/adjust-stock` | admin, manager | Ajuster le stock manuellement |
| `GET` | `/products/:id/stock-movements` | admin, manager | Historique des mouvements de stock |

---

### POST `/products` — Créer un produit

**Body**
```json
{
  "name": "string (requis)",
  "price": "number (≥ 0, requis)",
  "stock": "number (≥ 0, optionnel)",
  "sku": "string (optionnel)",
  "barcode": "string (optionnel)",
  "branchId": "uuid (optionnel)"
}
```

---

### GET `/products` — Lister les produits actifs

**Réponse `200`**
```json
[
  {
    "id": "uuid",
    "name": "string",
    "price": 1500,
    "stock": 42,
    "sku": "string",
    "barcode": "string",
    "isArchived": false,
    "branchId": "uuid | null",
    "companyId": "uuid"
  }
]
```

---

### GET `/products/count` — Nombre total de produits

**Réponse `200`**
```json
{ "total": 42 }
```

---

### GET `/products/top-products` — Top 7 produits

**Réponse `200`**
```json
[
  { "productId": "uuid", "name": "string", "totalSold": 120 }
]
```

---

### PATCH `/products/:id` — Modifier un produit

**Body** *(tous les champs sont optionnels)*
```json
{
  "name": "string",
  "price": "number",
  "stock": "number",
  "sku": "string",
  "barcode": "string"
}
```

---

### POST `/products/:id/adjust-stock` — Ajuster le stock

**Body**
```json
{
  "branchId": "uuid (requis)",
  "quantity": "number (requis, peut être négatif)",
  "type": "RESTOCK | ADJUSTMENT | LOSS | TRANSFER",
  "description": "string (optionnel)"
}
```

---

### GET `/products/:id/stock-movements` — Historique des mouvements

**Query params**

| Param | Type | Description |
|-------|------|-------------|
| `branchId` | uuid | Filtrer par boutique (optionnel) |

---

## 7. Sales `/sales`

> ⚠️ La création et la synchronisation de ventes nécessitent un **abonnement actif**.

| Méthode | Endpoint | Description |
|---------|----------|-------------|
| `POST` | `/sales` | Créer une vente |
| `POST` | `/sales/sync` | Synchroniser des ventes hors-ligne |
| `GET` | `/sales` | Lister les ventes (paginé) |
| `GET` | `/sales/today-total` | Total des ventes du jour |
| `GET` | `/sales/monthly-total` | Total des ventes du mois |
| `GET` | `/sales/weekly-summary` | Récap hebdomadaire (par jour) |
| `GET` | `/sales/monthly-revenue-summary` | Revenus mensuels de l'année |
| `GET` | `/sales/:id` | Détail d'une vente |

---

### POST `/sales` — Créer une vente

**Body**
```json
{
  "products": [
    {
      "productId": "uuid",
      "quantity": 2,
      "price": 1500
    }
  ],
  "branchId": "uuid (optionnel)",
  "paymentMethod": "CASH | WAVE | ORANGE_MONEY | CARD (optionnel)",
  "paymentReference": "string (optionnel)",
  "offlineId": "uuid (optionnel, pour déduplication offline)",
  "createdAt": "ISO date (optionnel)"
}
```

---

### POST `/sales/sync` — Synchroniser des ventes hors-ligne

**Body**
```json
{
  "sales": [
    {
      "products": [ { "productId": "uuid", "quantity": 1, "price": 500 } ],
      "branchId": "uuid",
      "paymentMethod": "CASH",
      "offlineId": "uuid",
      "createdAt": "ISO date"
    }
  ]
}
```

---

### GET `/sales` — Lister les ventes

**Query params**

| Param | Type | Défaut | Description |
|-------|------|--------|-------------|
| `branchId` | uuid | — | Filtrer par boutique |
| `page` | number | `1` | Numéro de page |
| `limit` | number | `20` | Résultats par page |

---

### GET `/sales/today-total` — Total du jour

**Query params** : `branchId` (optionnel)

**Réponse `200`**
```json
{ "total": 75000, "count": 12 }
```

---

### GET `/sales/weekly-summary` — Récap hebdomadaire

**Réponse `200`**
```json
[
  { "day": "Lundi", "total": 15000 },
  { "day": "Mardi", "total": 22000 }
]
```

---

### GET `/sales/monthly-revenue-summary` — Revenus annuels

**Réponse `200`**
```json
[
  { "month": "Janvier", "total": 320000 },
  { "month": "Février", "total": 410000 }
]
```

---

## 8. Cash Sessions `/cash-sessions`

| Méthode | Endpoint | Rôles | Description |
|---------|----------|-------|-------------|
| `POST` | `/cash-sessions/open` | JWT | Ouvrir une session de caisse |
| `POST` | `/cash-sessions/close` | JWT | Fermer la session en cours |
| `POST` | `/cash-sessions/transactions` | JWT | Ajouter un mouvement de caisse |
| `GET` | `/cash-sessions/current` | JWT | Session en cours |
| `GET` | `/cash-sessions` | admin, manager | Historique des sessions (paginé) |

---

### POST `/cash-sessions/open` — Ouvrir une session

**Body**
```json
{
  "openingBalance": 5000,
  "branchId": "uuid (optionnel)"
}
```

---

### POST `/cash-sessions/close` — Fermer la session

**Body**
```json
{ "closingBalance": 47500 }
```

**Réponse `200`**
```json
{
  "id": "uuid",
  "openingBalance": 5000,
  "closingBalance": 47500,
  "expectedBalance": 46200,
  "difference": 1300,
  "openedAt": "ISO date",
  "closedAt": "ISO date"
}
```

---

### POST `/cash-sessions/transactions` — Ajouter un mouvement

**Body**
```json
{
  "amount": 2000,
  "type": "IN | OUT",
  "reason": "string (requis)"
}
```

---

### GET `/cash-sessions/current` — Session en cours

**Réponse `200`**
```json
{
  "id": "uuid",
  "openingBalance": 5000,
  "openedAt": "ISO date",
  "transactions": []
}
```

---

### GET `/cash-sessions` — Historique des sessions

**Query params**

| Param | Type | Défaut |
|-------|------|--------|
| `page` | number | `1` |
| `limit` | number | `20` |

---

## 9. Subscription `/subscription`

| Méthode | Endpoint | Rôles | Description |
|---------|----------|-------|-------------|
| `GET` | `/subscription/status` | JWT | Statut de l'abonnement |
| `POST` | `/subscription/subscribe` | JWT | Souscrire / renouveler |
| `GET` | `/subscription/payment-status` | JWT | Statut du dernier paiement |
| `GET` | `/subscription/history` | JWT | Historique des abonnements |
| `POST` | `/subscription/wave-callback` | PUBLIC | Webhook Wave (callback paiement) |
| `POST` | `/subscription/suspend` | admin | Suspendre l'abonnement |
| `POST` | `/subscription/reactivate` | admin | Réactiver l'abonnement |
| `GET` | `/subscription/stats` | admin | Statistiques abonnements |
| `POST` | `/subscription/update-status` | admin | Changer le statut d'un abonnement |
| `POST` | `/subscription/expire-outdated` | admin | Expirer les abonnements dépassés |

---

### GET `/subscription/status` — Statut de l'abonnement

**Réponse `200`**
```json
{
  "status": "active | expired | suspended | cancelled",
  "planType": "monthly | quarterly | yearly",
  "expiresAt": "ISO date"
}
```

---

### POST `/subscription/subscribe` — Souscrire / renouveler

**Body**
```json
{
  "planType": "monthly | quarterly | yearly",
  "paymentMethod": "wave | orange_money",
  "phoneNumber": "string"
}
```

---

### POST `/subscription/update-status` — Changer le statut *(admin)*

**Body**
```json
{
  "subscriptionId": "uuid",
  "newStatus": "active | expired | suspended | cancelled"
}
```

---

### POST `/subscription/wave-callback` — Webhook Wave `[PUBLIC]`

Endpoint appelé automatiquement par Wave après un paiement.

**Headers**
```
wave-signature: string
```

---

## 10. Payments `/payments`

| Méthode | Endpoint | Rôles | Description |
|---------|----------|-------|-------------|
| `POST` | `/payments` | JWT | Créer un paiement |
| `GET` | `/payments/user/all` | JWT | Paiements de l'utilisateur connecté |
| `GET` | `/payments/subscription/:subscriptionId` | JWT | Paiements d'un abonnement |
| `GET` | `/payments/:id` | JWT | Détail d'un paiement |
| `PATCH` | `/payments/:id` | admin | Modifier un paiement |
| `POST` | `/payments/:id/complete` | admin | Marquer comme complété |
| `POST` | `/payments/:id/fail` | admin | Marquer comme échoué |

---

### POST `/payments` — Créer un paiement

**Body**
```json
{
  "subscriptionId": "uuid",
  "amount": 5000,
  "method": "wave | orange_money",
  "phoneNumber": "string"
}
```

**Réponse `201`**
```json
{
  "success": true,
  "data": { "id": "uuid", "status": "pending", "amount": 5000 },
  "message": "Payment created successfully"
}
```

---

### GET `/payments/user/all` — Paiements de l'utilisateur

**Query params**

| Param | Type | Défaut |
|-------|------|--------|
| `page` | number | `1` |
| `limit` | number | `20` |

---

### POST `/payments/:id/complete` — Compléter un paiement *(admin)*

**Body** *(optionnel)*
```json
{ "transactionReference": "string" }
```

---

## 11. Rôles & Permissions

| Rôle | Périmètre |
|------|-----------|
| `admin` | Accès complet — gestion entreprise, boutiques, employés, produits, abonnements, paiements |
| `manager` | Gestion employés, produits, stock, sessions de caisse |
| `cashier` | Création de ventes, session de caisse courante uniquement |

---

## 12. JWT Payload

Le token JWT contient les informations suivantes, accessibles côté frontend après décodage :

```json
{
  "userId": "uuid",
  "companyId": "uuid",
  "branchId": "uuid | null",
  "role": "admin | manager | cashier",
  "iat": 1700000000,
  "exp": 1700003600
}
```

> Le `accessToken` expire rapidement. Utiliser `POST /auth/refresh` avec le `refreshToken` pour en obtenir un nouveau sans redemander les credentials.

---

*Documentation générée depuis le code source — `src/` — POS APP Backend (NestJS)*
