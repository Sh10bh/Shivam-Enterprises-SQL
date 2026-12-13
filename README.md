# Shivam Enterprises: database (SQL)

PostgreSQL (Supabase) database for an online stationery store for a Bhopal shop. The store is in development; online payment is not built yet.

## Schema

```mermaid
erDiagram
  categories ||--o{ categories : "parent of"
  categories ||--o{ products : groups
  products ||--o{ product_images : has
  products ||--o{ order_items : "sold as"
  orders ||--|{ order_items : contains
  profiles ||--o{ orders : places
  profiles ||--o{ addresses : saves
```

`profiles`, `orders` and `addresses` key on Supabase's `auth.users`. `store_settings` is a single-row table for delivery rules.

## Design decisions

- **Server-side pricing:** `place_order()` takes only an address id and product slugs with quantities. Prices, fees and totals come from the database, so the browser cannot set them.
- **Snapshots:** orders copy the address, and order items copy the name and price, so later edits don't change past orders.
- **Constraints:** a product cannot be active without a price; stock cannot go negative; phone and PIN formats are checked.
- **Row Level Security** on every table: customers see their own data, admins manage the catalogue and orders.
- **Column privileges:** users can edit their name and phone, not their role.

## Run it

In a new Supabase project's SQL editor, run files `01` to `04` in order. `05_queries.sql` has example queries (order queries return rows once orders exist).

## Known limitations

- Stock is checked when ordering but not yet deducted.
- Online payment is not integrated; orders stay at `pending_payment`.
