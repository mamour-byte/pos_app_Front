# pos_app

# Stucture 


lib/
├── main.dart                          // Point d'entrée de l'application
│
├── core/
│   ├── constants/
│   │   └── api_constants.dart        // URL de base, endpoints, headers par défaut
│   ├──theme/
│   │   └── theme.dart                // Theme personnalisé
│   │
│   ├── config/
│   │   └── router.dart                // Gestion des routes avec GoRouter ou Navigator
│   │
│   └── utils/
│       └── helpers.dart              // Fonctions utilitaires, ex: formatage, validation
│
├── models/
│   ├── company_model.dart            // Modèle Company (id, name, etc.)
│   ├── user_model.dart               // Modèle User (id, email, etc.)
│   ├── product_model.dart            // Modèle Product (id, name, price, stock, etc.)
│   └── sale_model.dart               // Modèle Sale et SaleItem (vente + lignes)
│
├── services/
│   ├── api_services.dart             // Gestion des requêtes HTTP génériques
│   ├── auth_services.dart            // Authentification (login/register/logout)
│   ├── sale_services.dart            // Appels liés aux ventes
│   ├── product_service.dart          // Appels liés aux produits
│   └── sale_item_service.dart        // Appels liés aux lignes de vente
│
├── controller/                       // (optionnel) Pour Provider/Riverpod/BLoC
│   └── [tes controllers ici]
│
├── views/                            // Toutes les pages (screens)
│   ├── auth/
│   │   ├── login_screen.dart
│   │   └── register_screen.dart
│   │
│   ├── home/
│   │   ├── home_screen.dart
│   │   └── dashboard_screen.dart
│   │
│   ├── products/
│   │   ├── product_list_screen.dart
│   │   └── product_form_screen.dart
│   │
│   └── sales/
│       ├── sale_history_screen.dart
│       ├── sale_form_screen.dart
│       └── sale_ticket_screen.dart  // Pour l'affichage du ticket de caisse
│
├── widgets/                          // Composants réutilisables
│   ├── bottom_nav_bar.dart           // Barre de navigation en bas
│   ├── custom_button.dart            // Bouton stylisé
│   ├── product_card.dart             // Carte produit
│   ├──custom_input.dart              // Champ d’entrée
│   └── historique_card.dart          // Carte d’historique de vente

