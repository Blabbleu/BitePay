# Mobile Menu Webapp — Data Model Master Document

## 1. Overview

This document defines the **data model** for the Mobile Menu Webapp project, including entities, relationships, constraints, and naming conventions. It serves as the single source of truth for database design, ensuring consistency between backend services, APIs, and frontend models.

---

## 2. Core Design Principles

* **Multi-tenancy:** Each restaurant operates as a tenant, isolated by `restaurant_id` in all core entities.
* **Data Integrity:** Strong foreign key constraints, UUID primary keys, and referential integrity.
* **Auditing:** Every table includes `created_at` and `updated_at` timestamps.
* **Soft Deletes:** Use `is_active` or `deleted_at` fields instead of hard deletes.
* **Scalability:** Indexes on foreign keys, status columns, and time-based fields for efficient queries.
* **Monetary Accuracy:** Store all currency values as integers (`*_cents`) with a separate `currency` column.

---

## 3. Entity Relationship Diagram (ERD)

```mermaid
erDiagram
  RESTAURANTS ||--o{ LOCATIONS : has
  LOCATIONS ||--o{ TABLES : contains
  TABLES ||--o{ QR_TOKENS : generates
  TABLES ||--o{ TABLE_SESSIONS : hosts
  TABLE_SESSIONS ||--o{ ORDERS : places
  ORDERS ||--o{ ORDER_ITEMS : includes
  ORDER_ITEMS ||--o{ ORDER_ITEM_MODIFIERS : has
  MENU_CATEGORIES ||--o{ MENU_ITEMS : contains
  MENU_ITEMS ||--o{ MODIFIER_GROUPS : uses
  MODIFIER_GROUPS ||--o{ MODIFIER_OPTIONS : has
  USERS ||--o{ ORDERS : manages
```

---

## 4. Table Definitions

### 4.1. `restaurants`

| Column     | Type        | Description           |
| ---------- | ----------- | --------------------- |
| id         | uuid        | Primary key           |
| name       | text        | Display name          |
| legal_name | text        | Legal entity name     |
| created_at | timestamptz | Creation timestamp    |
| updated_at | timestamptz | Last update timestamp |

### 4.2. `locations`

| Column        | Type    | Description                |
| ------------- | ------- | -------------------------- |
| id            | uuid    | Primary key                |
| restaurant_id | uuid    | FK → restaurants(id)       |
| name          | text    | Location name              |
| timezone      | text    | Local timezone             |
| address_json  | jsonb   | Address details            |
| is_active     | boolean | Whether location is active |

### 4.3. `tables`

| Column      | Type    | Description                |
| ----------- | ------- | -------------------------- |
| id          | uuid    | Primary key                |
| location_id | uuid    | FK → locations(id)         |
| label       | text    | Table label (A1, B3, etc.) |
| seats       | int     | Number of seats            |
| is_active   | boolean | Whether table is in use    |

### 4.4. `qr_tokens`

| Column     | Type        | Description              |
| ---------- | ----------- | ------------------------ |
| id         | uuid        | Primary key              |
| table_id   | uuid        | FK → tables(id)          |
| token      | uuid        | Unique QR session token  |
| expires_at | timestamptz | Expiration timestamp     |
| used_at    | timestamptz | Time when token was used |

### 4.5. `table_sessions`

| Column             | Type                          | Description                        |
| ------------------ | ----------------------------- | ---------------------------------- |
| id                 | uuid                          | Primary key                        |
| restaurant_id      | uuid                          | FK → restaurants(id)               |
| location_id        | uuid                          | FK → locations(id)                 |
| table_id           | uuid                          | FK → tables(id)                    |
| status             | enum(active, closed, expired) | Session lifecycle state            |
| started_at         | timestamptz                   | Start timestamp                    |
| closed_at          | timestamptz                   | End timestamp                      |
| client_fingerprint | text                          | Optional hash for session tracking |

### 4.6. `menu_categories`

| Column        | Type    | Description          |
| ------------- | ------- | -------------------- |
| id            | uuid    | Primary key          |
| restaurant_id | uuid    | FK → restaurants(id) |
| name          | text    | Category name        |
| description   | text    | Optional description |
| sort_order    | int     | Sorting priority     |
| is_active     | boolean | Active flag          |

### 4.7. `menu_items`

| Column            | Type    | Description                     |
| ----------------- | ------- | ------------------------------- |
| id                | uuid    | Primary key                     |
| restaurant_id     | uuid    | FK → restaurants(id)            |
| category_id       | uuid    | FK → menu_categories(id)        |
| name              | text    | Menu item name                  |
| description       | text    | Description                     |
| price_cents       | int     | Price in smallest currency unit |
| currency          | char(3) | ISO currency code               |
| is_available      | boolean | Availability flag               |
| out_of_stock      | boolean | Inventory flag                  |
| image_url         | text    | Optional image reference        |
| tax_class         | text    | Tax classification              |
| prep_time_seconds | int     | Estimated prep time             |

### 4.8. `modifier_groups`

| Column        | Type    | Description                    |
| ------------- | ------- | ------------------------------ |
| id            | uuid    | Primary key                    |
| restaurant_id | uuid    | FK → restaurants(id)           |
| name          | text    | Modifier group name            |
| required      | boolean | Whether selection is mandatory |
| min_select    | int     | Minimum options required       |
| max_select    | int     | Maximum options allowed        |

### 4.9. `modifier_options`

| Column            | Type    | Description                |
| ----------------- | ------- | -------------------------- |
| id                | uuid    | Primary key                |
| modifier_group_id | uuid    | FK → modifier_groups(id)   |
| name              | text    | Option name                |
| price_delta_cents | int     | Additional or reduced cost |
| is_available      | boolean | Availability flag          |

### 4.10. `orders`

| Column               | Type                                                     | Description             |
| -------------------- | -------------------------------------------------------- | ----------------------- |
| id                   | uuid                                                     | Primary key             |
| restaurant_id        | uuid                                                     | FK → restaurants(id)    |
| location_id          | uuid                                                     | FK → locations(id)      |
| table_session_id     | uuid                                                     | FK → table_sessions(id) |
| status               | enum(placed, accepted, preparing, ready, served, closed) | Order lifecycle         |
| subtotal_cents       | int                                                      | Subtotal amount         |
| discount_cents       | int                                                      | Discount amount         |
| tax_cents            | int                                                      | Tax amount              |
| service_charge_cents | int                                                      | Service charge amount   |
| total_cents          | int                                                      | Total bill amount       |
| currency             | char(3)                                                  | ISO currency code       |
| payment_status       | enum(unpaid, pending, paid, failed, refunded)            | Payment state           |
| placed_at            | timestamptz                                              | Order creation time     |
| updated_at           | timestamptz                                              | Last update             |

### 4.11. `order_items`

| Column               | Type | Description                  |
| -------------------- | ---- | ---------------------------- |
| id                   | uuid | Primary key                  |
| order_id             | uuid | FK → orders(id)              |
| menu_item_id         | uuid | FK → menu_items(id)          |
| name_snapshot        | text | Menu item name at order time |
| price_cents_snapshot | int  | Price at order time          |
| qty                  | int  | Quantity                     |
| line_total_cents     | int  | Calculated total for line    |
| note                 | text | Optional special instruction |

### 4.12. `order_item_modifiers`

| Column                     | Type | Description               |
| -------------------------- | ---- | ------------------------- |
| id                         | uuid | Primary key               |
| order_item_id              | uuid | FK → order_items(id)      |
| modifier_option_id         | uuid | FK → modifier_options(id) |
| name_snapshot              | text | Modifier name snapshot    |
| price_delta_cents_snapshot | int  | Price adjustment snapshot |

### 4.13. `users`

| Column        | Type                         | Description              |
| ------------- | ---------------------------- | ------------------------ |
| id            | uuid                         | Primary key              |
| restaurant_id | uuid                         | FK → restaurants(id)     |
| email         | citext                       | Unique within restaurant |
| name          | text                         | User display name        |
| role          | enum(admin, staff, customer) | Role within system       |
| password_hash | text                         | Hashed password          |
| is_active     | boolean                      | User status flag         |
| created_at    | timestamptz                  | Creation timestamp       |
| updated_at    | timestamptz                  | Update timestamp         |

---

## 5. Relationships Summary

| Relationship                      | Type | Description                                 |
| --------------------------------- | ---- | ------------------------------------------- |
| restaurant → locations            | 1:N  | A restaurant can have many locations        |
| location → tables                 | 1:N  | A location can have many tables             |
| table → table_sessions            | 1:N  | Each table can have multiple sessions       |
| table_session → orders            | 1:N  | A table session can create multiple orders  |
| order → order_items               | 1:N  | Orders contain multiple order items         |
| order_item → order_item_modifiers | 1:N  | Each order item can have multiple modifiers |
| menu_category → menu_items        | 1:N  | Categories group items                      |
| menu_item → modifier_groups       | M:N  | Items can have multiple modifier groups     |
| modifier_group → modifier_options | 1:N  | Each group has multiple options             |
| restaurant → users                | 1:N  | Each restaurant manages its own users       |

---

## 6. Constraints & Indexing Guidelines

* **Unique keys:** `(restaurant_id, email)` for users; `(table_id)` where session active.
* **Indexes:**

  * `orders(location_id, status, placed_at DESC)`
  * `menu_items(category_id, is_available)`
  * `modifier_options(modifier_group_id, is_available)`
* **Foreign keys:** All enforced with `ON DELETE CASCADE` where appropriate.
* **Timestamps:** `created_at`, `updated_at` are auto-managed by ORM.

---

## 7. Glossary

| Term                | Definition                                                      |
| ------------------- | --------------------------------------------------------------- |
| **Restaurant**      | A tenant within the platform. Owns locations, menus, and users. |
| **Location**        | A physical branch of a restaurant.                              |
| **Table**           | A physical table in a restaurant, represented digitally.        |
| **Table Session**   | Represents a customer group occupying a table.                  |
| **Menu Category**   | Logical grouping of menu items.                                 |
| **Menu Item**       | A food or beverage offered for sale.                            |
| **Modifier Group**  | A set of optional or required customizations.                   |
| **Order**           | A request for items tied to a table session.                    |
| **Order Item**      | A specific menu item in an order.                               |
| **Modifier Option** | A customization applied to an order item.                       |
| **User**            | A staff, admin, or customer identity tied to a restaurant.      |

---

## 8. Change Management

* All schema changes must include a **migration script** and update this document.
* Major structure revisions require an **ADR** explaining the reasoning.
* Diagrams are updated using Mermaid (`.mmd`) and versioned in Git.
* Changes must be reviewed during pull requests that modify ORM or schema files.

---

**Last updated:** 2025-10-12
