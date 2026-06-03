# Documentation Auth Frontend

Cette documentation decrit l'integration cote front de l'authentification de l'API POS.

L'application supporte deux modes:

- Email + mot de passe
- Numero de telephone + OTP SMS + PIN 6 chiffres

Base URL locale typique:

```text
http://localhost:3000
```

Toutes les routes ci-dessous sont prefixees par `/auth`.

## Concepts

### Tokens

Les endpoints de connexion retournent:

```json
{
  "access_token": "jwt-access-token",
  "refresh_token": "jwt-refresh-token",
  "user": {
    "id": "user-id",
    "email": "user@example.com",
    "phoneNumber": "+221771234567",
    "name": "Nom utilisateur",
    "role": "admin",
    "companyId": "company-id",
    "branchId": "branch-id"
  }
}
```

Utilisation:

- `access_token`: a envoyer dans `Authorization: Bearer <token>` pour les routes protegees.
- `refresh_token`: a stocker de maniere securisee pour renouveler la session.

Cote mobile, stocker les tokens dans un stockage securise:

- iOS: Keychain
- Android: Keystore / Encrypted Shared Preferences
- Web: idealement cookie httpOnly si disponible cote architecture, sinon stockage avec mitigation XSS stricte

### Biometrie

La biometrie ne remplace pas une verification backend.

Le backend stocke seulement l'option `biometricEnabled`. Cote front, Face ID / empreinte sert a proteger localement l'acces au `refresh_token` ou a une session locale. Apres validation biometrique, le front peut utiliser le refresh token ou la session deja stockee.

## Demarrage flexible

Le front peut proposer un seul champ:

```text
Email ou numero de telephone
```

Puis appeler:

```http
POST /auth/start
```

Payload email:

```json
{
  "identifier": "demo@example.com"
}
```

Reponse:

```json
{
  "method": "email_password",
  "nextStep": "password",
  "nextEndpoint": "/auth/login",
  "email": "demo@example.com"
}
```

Action front: afficher le champ mot de passe puis appeler `/auth/login`.

Payload telephone:

```json
{
  "identifier": "+221 77 123 45 67"
}
```

Reponse:

```json
{
  "method": "phone_pin",
  "nextStep": "otp",
  "nextEndpoint": "/auth/phone/otp/verify",
  "phoneNumber": "+221771234567",
  "message": "Code OTP envoye",
  "expiresInSeconds": 600
}
```

Action front: afficher l'ecran OTP.

Les numeros peuvent etre saisis avec espaces, tirets, points ou parentheses. Le backend les normalise.

## Connexion Email + Mot De Passe

```http
POST /auth/login
```

Payload:

```json
{
  "email": "demo@example.com",
  "password": "password-secret"
}
```

Reponse: `access_token`, `refresh_token`, `user`.

Erreurs courantes:

- `401`: identifiants invalides
- `401`: compte temporairement bloque apres trop de tentatives

## Inscription Par Telephone

Flow:

1. Demander un OTP avec `purpose: "register"`
2. Verifier l'OTP
3. Creer le compte avec telephone + PIN

### 1. Demander OTP

```http
POST /auth/phone/otp/request
```

Payload:

```json
{
  "phoneNumber": "+221771234567",
  "purpose": "register"
}
```

Reponse:

```json
{
  "message": "Code OTP envoye",
  "expiresInSeconds": 600
}
```

En environnement dev, si `SMS_EXPOSE_OTP=true`, la reponse peut contenir:

```json
{
  "devOtp": "123456"
}
```

### 2. Verifier OTP

```http
POST /auth/phone/otp/verify
```

Payload:

```json
{
  "phoneNumber": "+221771234567",
  "purpose": "register",
  "code": "123456"
}
```

Reponse:

```json
{
  "otpToken": "short-lived-jwt",
  "expiresInSeconds": 600
}
```

Le `otpToken` est court et doit etre utilise pour finaliser l'inscription.

### 3. Finaliser Inscription

```http
POST /auth/phone/register
```

Payload minimal recommande:

```json
{
  "phoneNumber": "+221771234567",
  "otpToken": "short-lived-jwt",
  "pin": "123456",
  "name": "Awa Demo",
  "companyName": "Boutique Awa",
  "acceptedTerms": true,
  "biometricEnabled": false
}
```

Payload complet possible:

```json
{
  "phoneNumber": "+221771234567",
  "otpToken": "short-lived-jwt",
  "pin": "123456",
  "name": "Awa Demo",
  "email": "awa@example.com",
  "companyName": "Boutique Awa",
  "companyEmail": "contact@boutique-awa.com",
  "companyAddress": "Dakar",
  "companyPhone": "+221771234567",
  "acceptedTerms": true,
  "biometricEnabled": true
}
```

Reponse: `access_token`, `refresh_token`, `user`.

Contraintes PIN:

- exactement 6 chiffres
- exemple valide: `123456`
- exemple invalide: `12345`, `abcdef`, `1234567`

## Connexion Telephone Quotidienne

Pour un appareil deja connu ou une session locale normale, utiliser:

```http
POST /auth/phone/login/pin
```

Payload:

```json
{
  "phoneNumber": "+221771234567",
  "pin": "123456"
}
```

Reponse: `access_token`, `refresh_token`, `user`.

UX recommandee:

- si `biometricEnabled = true`, demander Face ID / empreinte avant d'utiliser la session locale
- si la biometrie echoue ou est annulee, afficher le PIN
- si le PIN echoue plusieurs fois, afficher un message de blocage temporaire si l'API retourne `401`

## Nouveau Telephone

Flow:

1. Numero de telephone
2. OTP SMS avec `purpose: "login"`
3. PIN
4. Connexion

### 1. Demander OTP Login

```http
POST /auth/phone/otp/request
```

Payload:

```json
{
  "phoneNumber": "+221771234567",
  "purpose": "login"
}
```

### 2. Verifier OTP Login

```http
POST /auth/phone/otp/verify
```

Payload:

```json
{
  "phoneNumber": "+221771234567",
  "purpose": "login",
  "code": "123456"
}
```

Reponse:

```json
{
  "otpToken": "short-lived-jwt",
  "expiresInSeconds": 600
}
```

### 3. Connexion Nouveau Telephone

```http
POST /auth/phone/login/new-device
```

Payload:

```json
{
  "phoneNumber": "+221771234567",
  "otpToken": "short-lived-jwt",
  "pin": "123456"
}
```

Reponse: `access_token`, `refresh_token`, `user`.

## PIN Oublie

Flow:

1. Numero de telephone
2. OTP SMS avec `purpose: "reset_pin"`
3. Nouveau PIN
4. Reconnexion

### 1. Demander OTP Reset PIN

```http
POST /auth/phone/otp/request
```

Payload:

```json
{
  "phoneNumber": "+221771234567",
  "purpose": "reset_pin"
}
```

### 2. Verifier OTP Reset PIN

```http
POST /auth/phone/otp/verify
```

Payload:

```json
{
  "phoneNumber": "+221771234567",
  "purpose": "reset_pin",
  "code": "123456"
}
```

### 3. Definir Nouveau PIN

```http
POST /auth/phone/pin/reset
```

Payload:

```json
{
  "phoneNumber": "+221771234567",
  "otpToken": "short-lived-jwt",
  "pin": "654321"
}
```

Reponse:

```json
{
  "message": "PIN mis a jour. Veuillez vous reconnecter."
}
```

Important: apres reset PIN, les refresh tokens existants sont revoques. Le front doit renvoyer l'utilisateur vers la connexion.

## Activation Biometrie

Route protegee.

```http
PATCH /auth/phone/biometric
Authorization: Bearer <access_token>
```

Payload:

```json
{
  "enabled": true
}
```

Reponse:

```json
{
  "id": "user-id",
  "phoneNumber": "+221771234567",
  "biometricEnabled": true
}
```

UX recommandee:

1. Le front demande l'autorisation Face ID / empreinte.
2. Si la configuration locale reussit, appeler `/auth/phone/biometric`.
3. Stocker localement que la biometrie est active pour cet utilisateur.

## Refresh Token

```http
POST /auth/refresh
```

Payload:

```json
{
  "refreshToken": "jwt-refresh-token"
}
```

Reponse:

```json
{
  "access_token": "new-access-token",
  "refresh_token": "new-refresh-token"
}
```

Le refresh token est rotate. Le front doit remplacer l'ancien refresh token par le nouveau.

## Deconnexion

Route protegee.

```http
POST /auth/logout
Authorization: Bearer <access_token>
```

Payload pour deconnecter la session courante:

```json
{
  "refreshToken": "jwt-refresh-token"
}
```

Sans `refreshToken`, l'API revoque toutes les sessions de l'utilisateur.

## Profil Connecte

Route protegee.

```http
GET /auth/me
Authorization: Bearer <access_token>
```

Reponse typique:

```json
{
  "id": "user-id",
  "email": "demo@example.com",
  "phoneNumber": "+221771234567",
  "phoneVerifiedAt": "2026-05-31T19:00:00.000Z",
  "biometricEnabled": true,
  "name": "Awa Demo",
  "role": "admin",
  "companyId": "company-id",
  "company": {
    "id": "company-id",
    "name": "Boutique Awa",
    "address": "Dakar"
  }
}
```

## Gestion Des Erreurs

Codes frequents:

- `400`: payload invalide, PIN invalide, conditions non acceptees, delai OTP trop court
- `401`: identifiants invalides, OTP invalide/expire, compte temporairement bloque
- `404`: aucun compte associe au numero
- `429`: trop de requetes si rate limit actif
- `500`: erreur serveur inattendue

Messages importants a gerer cote front:

```text
Identifiants invalides
Compte temporairement bloque. Reessayez dans quelques minutes.
Code OTP invalide ou expire.
Trop de tentatives pour ce code OTP.
Aucun compte associe a ce numero.
Veuillez patienter avant de demander un nouveau code.
PIN mis a jour. Veuillez vous reconnecter.
```

## Flows UX Recommandes

### Ecran 1: Choix flexible

Champ:

```text
Email ou numero de telephone
```

Action:

```http
POST /auth/start
```

Si `method = email_password`:

- afficher champ mot de passe
- appeler `/auth/login`

Si `method = phone_pin`:

- afficher ecran OTP
- appeler `/auth/phone/otp/verify`
- ensuite afficher PIN
- appeler `/auth/phone/login/new-device`

### Connexion quotidienne mobile

Au lancement de l'app:

1. Si refresh token disponible et biometrie active: demander Face ID / empreinte.
2. Si succes: utiliser `/auth/refresh` ou continuer selon l'etat de session.
3. Si echec ou annulation: afficher PIN.
4. Appeler `/auth/phone/login/pin`.

### Inscription telephone

1. Saisie numero
2. `/auth/phone/otp/request` avec `register`
3. Saisie OTP
4. `/auth/phone/otp/verify`
5. Creation PIN
6. Formulaire nom + entreprise + conditions
7. `/auth/phone/register`
8. Option biometrie

## Notes De Securite Front

- Ne jamais afficher le PIN apres saisie.
- Ne jamais logger `pin`, `otpToken`, `access_token`, `refresh_token`.
- Effacer le code OTP de l'etat UI apres verification.
- Ne pas stocker le PIN localement.
- Utiliser un clavier numerique pour OTP et PIN.
- Bloquer le bouton "Renvoyer le code" jusqu'a expiration du delai cote UI.
- Toujours remplacer le refresh token apres `/auth/refresh`.
