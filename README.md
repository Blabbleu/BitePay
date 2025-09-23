# 🍽️ DineFlow – Dine-In Ordering & Payments Platform

**DineFlow** is a multi-tenant SaaS solution for restaurants to enable QR-code ordering, kitchen display (KDS), and online/offline payments.  
Built with **Next.js (React/TS)** and **Spring Boot (Java)** following **SOLID** and **Clean Architecture** principles.

---

## ✨ Features

- **Customer Flow**: Scan QR → Join table session → Browse menu → Add to cart → Submit orders → Pay online (Stripe, TiloPay, PayPal, BAC, etc.) or offline (cash/debit).
- **Console (Store/Admin)**: Unified dashboard for staff, kitchen orders, payments, and session management.
- **Multi-Tenant**: White-label branding, per-tenant config, data isolation with Postgres RLS.
- **Pluggable Payments**: Stripe, PayPal, TiloPay, BAC Credomatic adapters.
- **Observability**: Health checks, metrics, logs, structured events.
- **Compliance**: PCI-light via hosted checkout (SAQ-A), GDPR/CPPA-aligned practices.

---

## 🏗️ Architecture

```
dineflow/
├─ apps/
│  ├─ web/     # Next.js frontend (Customer + Console UIs)
│  └─ api/     # Spring Boot backend (hexagonal architecture)
├─ packages/   # Shared TS SDK, types, lint rules
├─ docs/       # ADRs, API specs, runbooks
├─ infra/      # Terraform/K8s manifests, GitHub Actions
└─ Makefile    # Dev commands (make dev, make test, make migrate)
```

### Backend (Spring Boot)
- `domain/` → entities, value objects
- `application/` → use cases (services)
- `ports/` → inbound/outbound contracts
- `adapters/` → REST controllers, JPA repos, payment providers
- `config/` → Spring configuration, tenancy, security

### Frontend (Next.js App Router)
- `(customer)` route group → dine-in experience
- `(console)` route group → store/admin console
- `features/*` → cart, sessions, payments
- `shared/ui` → Tailwind + shadcn/ui components
- `packages/ts-sdk` → generated API client (OpenAPI)

---

## 💳 Payments

Payments are **pluggable** via the `PaymentProvider` interface:

```java
public interface PaymentProvider {
  CheckoutSession createCheckout(CreateCheckoutCommand cmd);
  PaymentResult   handleWebhook(WebhookPayload payload, String signature);
  RefundResult    refund(RefundCommand cmd);
}
```

Adapters implement this port:

```
adapters/outbound/payments/
├─ stripe/StripePaymentProvider.java
├─ paypal/PayPalPaymentProvider.java
├─ tilopay/TiloPayPaymentProvider.java
└─ bac/BacPaymentProvider.java
```

Per-tenant configs (keys, webhook secrets) are stored securely and resolved at runtime.

---

## 🛠️ Local Development

### Prerequisites
- Node.js 20+
- Java 21 + Maven/Gradle
- Docker (for Postgres + Mailhog)

### Clone & Install
```bash
git clone https://github.com/your-org/dineflow.git
cd dineflow
```

### Start services
```bash
# Run Postgres, Mailhog, API, Web
docker-compose up -d

# Start backend
cd apps/api
./mvnw spring-boot:run

# Start frontend
cd ../web
pnpm install
pnpm dev
```

Visit:
- Frontend → http://localhost:3000
- Backend API → http://localhost:8080
- Mailhog → http://localhost:8025

---

## 📦 Database & Migrations

- Postgres with **Row Level Security (RLS)** per tenant
- Flyway migrations in `apps/api/src/main/resources/db/migration`

Apply migrations:
```bash
make migrate
```

---

## ✅ Testing

- **Unit tests**: JUnit (backend), Vitest/RTL (frontend)
- **Integration**: Testcontainers for Postgres, WireMock for payment APIs
- **E2E**: Playwright for customer flow (QR → cart → checkout)

Run all:
```bash
make test
```

---

## 🚀 Deployment

- **CI/CD**: GitHub Actions workflows under `.github/workflows/`
- **Infra**: Terraform for cloud infra, K8s manifests in `infra/k8s`
- **Hosting**: 
  - Frontend → Vercel (Next.js)
  - Backend → Fly.io / AWS / Render
  - Database → Managed Postgres (RDS, Supabase, Neon)

---

## 📖 Docs

- [docs/ADRs](docs/ADRs) → Architecture decisions
- [docs/api/openapi.yaml](docs/api/openapi.yaml) → API spec
- [docs/runbooks](docs/runbooks) → Incident handling, webhook retries, RLS policies

---

## 🤝 Contributing

1. Fork & branch from `main`
2. Run `make dev` and verify tests pass
3. Follow [CONTRIBUTING.md](CONTRIBUTING.md)
4. Submit a PR with a clear description

---

## 📜 License

MIT © Your Company
