# Tally API — Conventions & Development Guide (v1)
_Last updated: 2025-10-13_

## 1. Overview
Base URL: https://api.tally.app/api/v1
Version: v1.0
Format: JSON (UTF-8)
Auth: JWT Bearer Token

## 2. API Architecture Principles
- RESTful, versioned endpoints.
- Hexagonal architecture: `web` → `application` → `domain` → `infrastructure`.
- Resource naming: plural, kebab-case.
- HTTP semantics respected (200–599).
- All responses wrapped in a unified envelope.

## 3. Response Envelope
```json
{
  "success": true,
  "code": "SUCCESS",
  "code_num": 00000,
  "message": "Operation successful.",
  "data": { ... },
  "timestamp": "2025-10-13T21:15:00Z",
  "request_id": "c930e23d-7a61-4e3b-985b-09ddf1b29e3c"
}
```

## 4. HTTP Status Policy

| HTTP | Meaning                          |
| ---- | -------------------------------- |
| 200  | Success / Read OK                |
| 201  | Resource Created                 |
| 204  | No Content                       |
| 400  | Validation or syntax error       |
| 401  | Unauthorized (JWT invalid)       |
| 403  | Forbidden                        |
| 404  | Resource not found               |
| 409  | Conflict / Active session exists |
| 422  | Validation error                 |
| 429  | Rate limited                     |
| 500  | Internal server error            |

## 5. Numeric Error Code Convention
### Format: `CCSSS` (Category + Subcode)
| CC | Category   | Example                     |
| -- | ---------- | --------------------------- |
| 00 | Success    | 00000 — SUCCESS             |
| 10 | Validation | 10001 — VALIDATION_ERROR   |
| 20 | Auth       | 20001 — UNAUTHORIZED        |
| 30 | Domain     | 30003 — INVALID_QR_TOKEN  |
| 40 | Conflict   | 40002 — IDEMPOTENCY_REPLAY |
| 50 | Rate Limit | 50001 — RATE_LIMITED       |
| 90 | Internal   | 90001 — INTERNAL_ERROR     |

## 6. Authentication
Header: `Authorization: Bearer <jwt>`  
Claims: `sub`, `restaurant_id`, `role`, `session_id?`  
Roles: `admin`, `staff`, `customer`.

## 7. Idempotency & Rate Limits
- Header: `Idempotency-Key` for POST /orders.
- Rate limit: `/table-sessions/initiate` (5/min per IP).

## 8. Pagination
Cursor-based for ordered resources.
```json
{
  "data": [...],
  "meta": { "limit": 20, "next_cursor": "eyJpZCI6..." }
}
```

## 9. Developer Setup (Backend)
- Spring Boot 3.3+, Java 17+
- PostgreSQL + Flyway + JPA
- Run migrations on startup: `V1__create_tally_schema.sql`
- Default schema: `tally`
- Env vars:
```
SPRING_DATASOURCE_URL=jdbc:postgresql://localhost:5432/tally_db?currentSchema=tally
SPRING_DATASOURCE_USERNAME=postgres
SPRING_DATASOURCE_PASSWORD=secret
```

## 10. Developer Setup (Frontend)
- Next.js 15 + TypeScript
- Use generated SDK from OpenAPI spec (`packages/sdk`)
- SDK returns unified envelope:
```ts
type ApiEnvelope<T> = {
  success: boolean;
  code: string;
  code_num: number;
  message: string;
  data: T | null;
  timestamp: string;
  request_id: string;
}
```

## 11. Change Control
- All API changes must update `api_endpoints_reference.md`.
- Error codes are append-only.
- Breaking changes → new `/api/v2`.
