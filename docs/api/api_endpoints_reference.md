# Tally API — Endpoint Reference (v1)

## 1. Table Sessions
### POST /table-sessions/initiate
Starts a dine-in session using a QR token.
```json
{ "token": "ad9a74b0-3e7a-4f24-bd1f-52f4d3a7a7b1" }
```
**200 Response:**
```json
{
  "success": true,
  "code": "SESSION_STARTED",
  "code_num": 30010,
  "message": "Table session active.",
  "data": {
    "session": {
      "id": "sess_01",
      "table_id": "tbl_12",
      "status": "active",
      "started_at": "2025-10-12T20:21:44Z"
    },
    "session_jwt": "<jwt>"
  },
  "timestamp": "2025-10-13T21:15:00Z",
  "request_id": "..."
}
```
Errors: `30003 INVALID_QR_TOKEN (400)`, `40001 CONFLICT (409)`.

## 2. Menu
### GET /menu
Returns categories, items, and modifiers. Query: `include_unavailable` (admin).
```json
{
  "success": true,
  "code": "SUCCESS",
  "code_num": 00000,
  "message": "OK",
  "data": {
    "categories": [ { "id": "cat_1", "name": "Appetizers", ... } ]
  }
}
```

## 3. Orders
### POST /orders
Creates a new order under the active session. Headers: `Authorization`, `Idempotency-Key`
```json
{
  "items": [ { "item_id": "item_1", "qty": 2, "modifiers": [ { "option_id": "mo_1" } ] } ]
}
```
**201 Response:**
```json
{
  "success": true,
  "code": "ORDER_CREATED",
  "code_num": 32001,
  "message": "Order placed successfully.",
  "data": {
    "id": "ord_1",
    "status": "placed",
    "subtotal_cents": 1798,
    "tax_cents": 234,
    "total_cents": 2032,
    "currency": "CAD"
  },
  "timestamp": "2025-10-13T21:15:00Z",
  "request_id": "..."
}
```
Errors: `31002 MENU_ITEM_UNAVAILABLE (400)`, `32004 ILLEGAL_STATUS_TRANSITION (409)`, `40002 IDEMPOTENCY_REPLAY (200)`.

### GET /orders/{id}
Fetches an order with its items. Response → `data.order`. Errors: `30001 NOT_FOUND (404)`.

### PATCH /orders/{id}/status
Update order lifecycle. Request: `{ "status": "ready" }` Success → code `ORDER_STATUS_UPDATED (32002)`.

## 4. Users & Auth
### POST /auth/login
Authenticates staff/admin. Request: `{ "email": "admin@demo.com", "password": "secret" }` Response → `data.access_token`. Errors: `20001 UNAUTHORIZED (401)`.

### GET /me
Returns authenticated user info. Response → `data.user` with role and restaurant.

---
## 5. Common Error Codes
| code_num | code                        | HTTP | Message                   |
| --------- | --------------------------- | ---- | ------------------------- |
| 30003     | INVALID_QR_TOKEN          | 400  | QR token expired          |
| 32001     | ORDER_CREATED              | 201  | Order placed successfully |
| 32004     | ILLEGAL_STATUS_TRANSITION | 409  | Invalid state change      |
| 40002     | IDEMPOTENCY_REPLAY         | 200  | Duplicate request         |
| 90001     | INTERNAL_ERROR             | 500  | Unexpected server error   |
