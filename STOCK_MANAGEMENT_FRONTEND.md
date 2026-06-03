# Documentation Frontend — Gestion de Stock

## Table des matières

1. [Modèle de données](#1-modèle-de-données)
2. [Gestion des produits — trackStock](#2-gestion-des-produits--trackstock)
3. [Caisse — Gestion des erreurs de stock](#3-caisse--gestion-des-erreurs-de-stock)
4. [Dashboard — KPIs de stock](#4-dashboard--kpis-de-stock)
5. [Types TypeScript](#5-types-typescript)

---

## 1. Modèle de données

Un nouveau champ `trackStock` a été ajouté sur le modèle `Product`.

| Champ        | Type      | Défaut  | Description                                              |
|--------------|-----------|---------|----------------------------------------------------------|
| `trackStock` | `boolean` | `false` | Si `true`, le stock est suivi et bloque la vente à zéro |

> Tous les produits existants ont `trackStock = false` par défaut — aucun comportement cassé.

---

## 2. Gestion des produits — trackStock

### 2.1 Créer un produit avec suivi de stock

`POST /products`  
Rôles requis : `admin`, `manager`

```json
{
  "name": "Coca-Cola 33cl",
  "price": 500,
  "trackStock": true,
  "stock": 100,
  "branchId": "uuid-de-la-boutique"
}
```

- Si `trackStock: false` (ou omis), le champ `stock` est ignoré côté logique de vente.
- Si `trackStock: true`, le stock initial est défini par `stock` (défaut `0`).

### 2.2 Activer / désactiver le suivi sur un produit existant

`PATCH /products/:id`  
Rôles requis : `admin`, `manager`

```json
{ "trackStock": true }
```

ou pour désactiver :

```json
{ "trackStock": false }
```

### 2.3 Affichage dans la liste produits

La réponse de `GET /products` inclut maintenant `trackStock` et `stocks` :

```json
[
  {
    "id": "abc-123",
    "name": "Coca-Cola 33cl",
    "price": 500,
    "trackStock": true,
    "isActive": true,
    "stocks": [
      { "branchId": "uuid-branch", "stock": 12, "branch": { "name": "Dakar Centre" } }
    ]
  },
  {
    "id": "def-456",
    "name": "Service de livraison",
    "price": 2000,
    "trackStock": false,
    "stocks": []
  }
]
```

**Recommandations UI :**
- Afficher un badge `Suivi stock` ou `Sans stock` selon `trackStock`
- Si `trackStock: true` et `stock = 0` → badge rouge `Épuisé`
- Si `trackStock: true` et `stock <= seuil` → badge orange `Stock faible`
- Si `trackStock: false` → pas d'indicateur de stock

```tsx
// Exemple React
function StockBadge({ product, branchId }) {
  if (!product.trackStock) return null;

  const stockEntry = product.stocks.find(s => s.branchId === branchId);
  const qty = stockEntry?.stock ?? 0;

  if (qty === 0) return <Badge color="red">Épuisé</Badge>;
  if (qty <= 5)  return <Badge color="orange">Stock faible ({qty})</Badge>;
  return <Badge color="green">{qty} en stock</Badge>;
}
```

### 2.4 Toggle trackStock dans le formulaire produit

```tsx
<Switch
  label="Suivre le stock"
  checked={form.trackStock}
  onChange={(val) => setForm({ ...form, trackStock: val })}
/>

{form.trackStock && (
  <NumberInput
    label="Stock initial"
    min={0}
    value={form.stock}
    onChange={(val) => setForm({ ...form, stock: val })}
  />
)}
```

---

## 3. Caisse — Gestion des erreurs de stock

### 3.1 Comportement lors d'une vente

`POST /sales`

Quand un produit a `trackStock: true` et que le stock est insuffisant, l'API retourne une erreur `400` avec un message JSON structuré dans le champ `message`.

### 3.2 Codes d'erreur

| Code                 | Signification                          | Message à afficher                                      |
|----------------------|----------------------------------------|---------------------------------------------------------|
| `OUT_OF_STOCK`       | Stock = 0, vente impossible            | `"[Nom produit] est épuisé"`                            |
| `INSUFFICIENT_STOCK` | Stock < quantité demandée              | `"Stock insuffisant : [dispo] disponible(s)"`           |

### 3.3 Parser l'erreur côté front

Le champ `message` de l'erreur 400 contient un JSON stringifié. Voici comment le parser :

```ts
// utils/sale-errors.ts

export type StockErrorCode = 'OUT_OF_STOCK' | 'INSUFFICIENT_STOCK';

export interface StockError {
  code: StockErrorCode;
  productId: string;
  productName: string;
  available?: number;
  requested?: number;
}

export function parseSaleError(error: unknown): StockError | null {
  try {
    const message = (error as any)?.response?.data?.message ?? (error as any)?.message;
    const parsed = JSON.parse(message);
    if (parsed?.code) return parsed as StockError;
  } catch {
    // message non-JSON, erreur générique
  }
  return null;
}
```

### 3.4 Utilisation dans le handler de vente

```ts
async function submitSale(payload) {
  try {
    await api.post('/sales', payload);
    // succès
  } catch (error) {
    const stockError = parseSaleError(error);

    if (stockError?.code === 'OUT_OF_STOCK') {
      toast.error(`${stockError.productName} est épuisé. Vente impossible.`);
      // Marquer le produit comme épuisé dans l'UI du panier
      markProductOutOfStock(stockError.productId);
      return;
    }

    if (stockError?.code === 'INSUFFICIENT_STOCK') {
      toast.warning(
        `Stock insuffisant pour ${stockError.productName}. ` +
        `Disponible : ${stockError.available}, demandé : ${stockError.requested}.`
      );
      return;
    }

    // Erreur générique
    toast.error('Une erreur est survenue lors de la vente.');
  }
}
```

### 3.5 Bloquer le bouton de vente en amont (UX proactive)

Pour éviter d'attendre l'erreur serveur, tu peux vérifier le stock localement avant de soumettre :

```ts
function canSell(product, branchId: string, requestedQty: number): boolean {
  if (!product.trackStock) return true; // pas de restriction

  const stockEntry = product.stocks.find(s => s.branchId === branchId);
  const available = stockEntry?.stock ?? 0;
  return available >= requestedQty;
}

// Dans le composant panier
const isDisabled = cartItems.some(item => !canSell(item.product, currentBranchId, item.quantity));

<Button disabled={isDisabled} onClick={submitSale}>
  Valider la vente
</Button>
```

### 3.6 Affichage dans le catalogue caisse

```tsx
function ProductCard({ product, branchId, onAdd }) {
  const stockEntry = product.stocks.find(s => s.branchId === branchId);
  const isOutOfStock = product.trackStock && (stockEntry?.stock ?? 0) === 0;

  return (
    <div className={isOutOfStock ? 'opacity-50 cursor-not-allowed' : ''}>
      <p>{product.name}</p>
      <p>{product.price} FCFA</p>

      {isOutOfStock && (
        <span className="text-red-500 text-sm font-semibold">Épuisé</span>
      )}

      <button
        disabled={isOutOfStock}
        onClick={() => onAdd(product)}
      >
        Ajouter
      </button>
    </div>
  );
}
```

---

## 4. Dashboard — KPIs de stock

### 4.1 Endpoint

`GET /products/stock-kpis`  
Rôles requis : `admin`, `manager`

**Query params optionnels :**

| Paramètre          | Type     | Défaut | Description                          |
|--------------------|----------|--------|--------------------------------------|
| `branchId`         | `string` | —      | Filtrer par boutique                 |
| `lowStockThreshold`| `number` | `5`    | Seuil pour considérer un stock faible|

### 4.2 Réponse

```json
{
  "outOfStock": 3,
  "lowStock": 7,
  "totalStockValue": 1250000,
  "nearlyOutOfStock": [
    {
      "productId": "abc-123",
      "productName": "Sucre 1kg",
      "stock": 1,
      "branchId": "branch-uuid",
      "branchName": "Dakar Centre"
    },
    {
      "productId": "def-456",
      "productName": "Huile 1L",
      "stock": 2,
      "branchId": "branch-uuid",
      "branchName": "Dakar Centre"
    }
  ]
}
```

### 4.3 Description des champs

| Champ               | Description                                                        |
|---------------------|--------------------------------------------------------------------|
| `outOfStock`        | Nombre de produits avec `stock = 0` (trackStock uniquement)        |
| `lowStock`          | Nombre de produits avec `0 < stock <= seuil` (trackStock uniquement)|
| `totalStockValue`   | Valeur totale immobilisée en stock (`Σ stock × price`)             |
| `nearlyOutOfStock`  | Top 10 produits les plus proches de la rupture, triés par stock ASC|

### 4.4 Intégration dans le dashboard

```ts
// hooks/useStockKpis.ts
export function useStockKpis(branchId?: string, threshold = 5) {
  return useQuery({
    queryKey: ['stock-kpis', branchId, threshold],
    queryFn: () =>
      api.get('/products/stock-kpis', {
        params: { branchId, lowStockThreshold: threshold },
      }).then(r => r.data),
    staleTime: 60_000, // 1 minute
  });
}
```

### 4.5 Composants KPI suggérés

**Cartes de métriques :**

```tsx
function StockKpiCards({ branchId }) {
  const { data, isLoading } = useStockKpis(branchId);

  if (isLoading) return <Skeleton />;

  return (
    <div className="grid grid-cols-3 gap-4">
      <KpiCard
        title="Produits épuisés"
        value={data.outOfStock}
        color={data.outOfStock > 0 ? 'red' : 'green'}
        icon={<AlertCircle />}
      />
      <KpiCard
        title="Stock faible"
        value={data.lowStock}
        color={data.lowStock > 0 ? 'orange' : 'green'}
        icon={<TrendingDown />}
      />
      <KpiCard
        title="Valeur du stock"
        value={`${data.totalStockValue.toLocaleString('fr-FR')} FCFA`}
        color="blue"
        icon={<Package />}
      />
    </div>
  );
}
```

**Tableau des produits proches de la rupture :**

```tsx
function NearlyOutOfStockTable({ branchId }) {
  const { data } = useStockKpis(branchId);

  return (
    <table>
      <thead>
        <tr>
          <th>Produit</th>
          <th>Boutique</th>
          <th>Stock restant</th>
          <th>Action</th>
        </tr>
      </thead>
      <tbody>
        {data?.nearlyOutOfStock.map(item => (
          <tr key={item.productId} className={item.stock === 0 ? 'bg-red-50' : 'bg-orange-50'}>
            <td>{item.productName}</td>
            <td>{item.branchName}</td>
            <td>
              <span className={item.stock === 0 ? 'text-red-600 font-bold' : 'text-orange-600'}>
                {item.stock === 0 ? 'Épuisé' : item.stock}
              </span>
            </td>
            <td>
              <Button size="sm" onClick={() => openRestockModal(item.productId)}>
                Réapprovisionner
              </Button>
            </td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}
```

### 4.6 Alertes automatiques

Afficher une bannière d'alerte en haut du dashboard si des produits sont épuisés :

```tsx
function StockAlertBanner({ branchId }) {
  const { data } = useStockKpis(branchId);

  if (!data || data.outOfStock === 0) return null;

  return (
    <div className="bg-red-100 border border-red-400 text-red-700 px-4 py-3 rounded mb-4">
      ⚠️ {data.outOfStock} produit(s) épuisé(s) — les ventes sont bloquées pour ces articles.
      <a href="/products?filter=out-of-stock" className="underline ml-2">Voir les produits</a>
    </div>
  );
}
```

---

## 5. Types TypeScript

```ts
// types/product.ts

export interface ProductStock {
  branchId: string;
  stock: number;
  branch: { name: string };
}

export interface Product {
  id: string;
  name: string;
  price: number;
  sku?: string;
  barcode?: string;
  isActive: boolean;
  trackStock: boolean;
  stocks: ProductStock[];
  createdAt: string;
}

// types/stock-kpis.ts

export interface NearlyOutOfStockItem {
  productId: string;
  productName: string;
  stock: number;
  branchId: string;
  branchName: string;
}

export interface StockKpis {
  outOfStock: number;
  lowStock: number;
  totalStockValue: number;
  nearlyOutOfStock: NearlyOutOfStockItem[];
}

// types/sale-error.ts

export type StockErrorCode = 'OUT_OF_STOCK' | 'INSUFFICIENT_STOCK';

export interface StockError {
  code: StockErrorCode;
  productId: string;
  productName: string;
  available?: number;
  requested?: number;
}
```
