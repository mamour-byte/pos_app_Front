Ce qui a été implémenter comme backend catégorie :      
ProductCategory dans le schema Prisma — lié à Company, avec contrainte unique (name, companyId)

Relation categoryId optionnelle sur Product (peut être null)

Module complet product-category avec 4 routes :

POST /product-categories — créer une catégorie

GET /product-categories — lister (avec le nb de produits par catégorie)

PATCH /product-categories/:id — renommer

DELETE /product-categories/:id — supprimer (détache les produits, ne les supprime pas)

categoryId ajouté dans CreateProductDto et UpdateProductDto — passer null pour retirer la catégorie d'un produit

Les réponses des produits incluent maintenant category: { id, name }


GET /products accepte maintenant un query param optionnel categoryId :

Appel	Résultat
GET /products	tous les produits actifs
GET /products?categoryId=<uuid>	produits de cette catégorie
GET /products?categoryId=none	produits sans catégorie
Le cache s'adapte aussi — chaque combinaison companyId + categoryId a sa propre clé, et lors d'une modification/création de produit, toutes les clés de la company sont invalidées via delPattern.