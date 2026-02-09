# retail-media-service — Architecture & Reference

## Overview

NestJS (v11) + TypeScript backend for **retail media campaign management**. Dual API surface: **GraphQL** (primary) and **REST** (secondary). Uses **Prisma** ORM over **PostgreSQL**, with integrations into GCP (BigQuery, Cloud Storage), Osmos (email notifications), Redis (caching), and Keycloak (SSO).

**Version:** 2.15.0
**Runtime:** Node.js (ES2023)
**Port:** 3000 (default)

---

## Folder Structure

```
retail-media-service/
├── prisma/
│   ├── schema.prisma              # Database schema (~1000+ lines, 40+ models)
│   ├── migrations/                # 27+ sequential migrations
│   └── seeders/                   # master-data, campaigns, services, categories, media-on
├── scripts/                       # Data ingestion & cleanup utilities
├── src/
│   ├── main.ts                    # Bootstrap (Helmet, CORS, ValidationPipe, prefix: "api")
│   ├── app.module.ts              # Root module – registers all feature modules
│   ├── schema.gql                 # Auto-generated GraphQL schema (~77k lines)
│   ├── auth/                      # JWT + Keycloak SSO authentication
│   ├── bigquery/                  # BigQuery queries, metrics ingestion, sync
│   ├── bulk-upload/               # Excel/CSV bulk import
│   ├── campaign-management/       # Core domain — campaigns, documents, budgets
│   ├── cli/                       # CLI utilities
│   ├── common/                    # Shared: filters, guards, interceptors, pipes, utils
│   ├── config/                    # configuration.ts — all env vars, defaults
│   ├── constants/                 # Global constants
│   ├── data-management/           # Master data CRUD (sellers, brands, categories)
│   ├── forms/                     # Dynamic form management per service type
│   ├── graphql/                   # Resolvers, input types, output types, mappers
│   ├── health/                    # GET /healthcheck
│   ├── logger/                    # Pino structured logging
│   ├── maintenance/               # Seed & migrate endpoints (protected by env flags)
│   ├── media-services/            # Service types, channels, formats, objectives, strategies
│   ├── notifications/             # Osmos email integration
│   ├── planning/                  # Planner assignments & comments
│   ├── prisma/                    # PrismaService (singleton client)
│   ├── sync/                      # BigQuery → Prisma weekly sync
│   ├── test/                      # Test helpers & mocks
│   └── users/                     # User + Profile management
├── test/                          # E2E tests (supertest)
├── docker-compose.yml / Dockerfile
├── nest-cli.json
├── tsconfig.json
├── .env.example
└── ERD.md                         # Auto-generated entity-relationship diagram
```

---

## Principal Entities (Prisma Models)

### Campaign Domain

| Model | Purpose | Key Fields |
|---|---|---|
| **CampaignGroup** | Campaign container | id, externalId (`CG-{COUNTRY}-{UUID}`), customId, name, country, budget, startDate, endDate, metadata (JSONB), sellerId, brandId, productManagerId, deletedAt (soft delete) |
| **Service** | Individual campaign service | id, serviceTypeId, campaignGroupId, status (enum), budget, dates, customAttributesData (JSONB), campaignSellerId |
| **ServiceType** | Service definition | id, typeCode, typeName, customAttributesSchema (JSONB), hasBudgetField. Examples: `SPONSORED_PRODUCT`, `SPONSORED_BRAND`, `MEDIA_ON`, `BANNER_FADS`, `RATING_REVIEW` |
| **ServiceStrategy** | MediaOn strategies | serviceId, strategyName, budget, commission, dates, strategyData (JSONB) |
| **ServiceSubProduct** | Service sub-products | parentServiceId, subProductName, budget, quantity |
| **ServiceForm** | Dynamic form data | serviceId, formType, formData (JSONB) |

### Service Status Lifecycle (State Machine — XState)

```
DRAFT → IN_NEGOTIATION → IMPLEMENTED → REPORTED → CHARGED
                ↘ CANCELLED (from any state)
```

Tracked in **StateTransitionHistory**: fromStatus, toStatus, transitionedBy, reason, fieldChanges.

### Master Data

| Model | Key Fields | Notes |
|---|---|---|
| **Seller** | id, externalId, name, country, businessUnitId, uniqueId | Composite unique: `[externalId, country, uniqueId]` |
| **Brand** | id, externalId, name, country | |
| **Category** | id, externalId, name, parentId, level, country | Self-referencing tree |
| **ProductManager** | id, name, email, country | |
| **Tag** | name, slug, country, category, color, usageCount | Auto-slug |

### Relationships (Junction Tables)

- **BrandSeller**, **CategoryBrand**, **CategorySeller** — master data relationships
- **CampaignBrand**, **CampaignCategory**, **CampaignTag** — campaign associations
- **ServiceBrand**, **ServiceCategory**, **ServiceTag** — service associations

### Channel Cascade System

```
Channel → Objective → Format → Segmentation → PurchaseType
```

Combined via **ChannelConfigurationHierarchy**, bound to services via **ServiceChannelConfigurationValue**.

### Users & Auth

| Model | Purpose |
|---|---|
| **User** | Credentials: email, passwordHash, country, externalId |
| **Profile** | Display info: name, roles[], favoriteCampaignGroupIds[], profilePicture |

### Other

- **CampaignDocument** — uploaded files (GCS path, fileName, mimeType, uploadedBy)
- **CampaignMetric** — BigQuery metrics cache (revenue, clicks, cpm, cpc, roas, ctr). Hash-based dedup via `dataHash`.
- **PlannerComment**, **PlannerAssignment** — planning workflow
- **ServiceEmailRecipient/Subscriber** — notification config per service type + country
- **SyncLock** — prevents concurrent BigQuery sync runs

---

## API Surface

### GraphQL (`/graphql`)

#### Queries

| Query | Description |
|---|---|
| `campaignGroups(where, page, pageSize)` | Paginated campaign list with filters |
| `campaignGroup(where: {id/customId})` | Single campaign by ID |
| `getCampaignsBetweenDates(...)` | Date-range + status + type filters |
| `campaignsByStatus(status)` | Filter by service status |
| `services(where, pageSize)` | Service list |
| `service(where: {id})` | Single service |
| `getServicesBetweenDates(...)` | Date-range service query |
| `sellers`, `brands`, `categories` | Master data |
| `productManagers`, `tags` | Reference data |
| `campaignMetrics`, `dashboardMetrics` | Analytics |

#### Mutations

| Mutation | Description |
|---|---|
| `createCampaignGroup(data)` | Create campaign with nested services (transaction) |
| `updateCampaignGroup(data, where)` | Update campaign + upsert services |
| `cloneCampaign(input)` | Deep clone campaign with all relations |
| `softDeleteCampaignGroup(id)` | Soft delete (sets `deletedAt`) |
| `updateService(data, where)` | Update service fields |
| `transitionServiceStatus(...)` | State machine transition + audit |
| `login(email, password)` | Local JWT auth |
| `register(data)` | User registration |

### REST (`/api/...`)

| Endpoint | Method | Description |
|---|---|---|
| `/api/campaign-documents/upload` | POST | Upload file to GCS |
| `/api/campaign-documents/download/*` | GET | Secure file proxy download (JWT via cookie) |
| `/api/campaign-documents/:campaignGroupId` | GET | List documents |
| `/api/campaign-documents/:id` | DELETE | Delete document |
| `/api/sellers/`, `/api/brands/`, `/api/categories/` | CRUD | Master data management |
| `/api/product-managers/`, `/api/tags/` | CRUD | Reference data |
| `/api/bulk-upload/upload` | POST | Excel/CSV bulk import |
| `/api/bulk-upload/template` | GET | Download import template |
| `/api/planners/assignments` | POST | Assign planners |
| `/api/planners/comments` | POST | Add comments |
| `/api/bigquery/query` | POST | Direct BQ query (staging only) |
| `/healthcheck` | GET | Health status |
| `/maintenance/seed` | POST | DB seed (env-gated) |
| `/maintenance/migrate` | POST | DB migrate (env-gated) |

---

## Request → Response Flow (Campaign Query Example)

```
1. Client sends GraphQL query
       ↓
2. Apollo Server parses & validates against schema.gql
       ↓
3. JwtOrKeycloakGuard authenticates (JWT signature or JWKS)
       ↓
4. Resolver (campaign-groups.resolver.ts)
   - Parses @Args(), normalises country to lowercase
   - Resolves externalIds → UUIDs (sellers, brands, categories)
   - Builds Prisma `where` clause:
     • Date range with fallback (service dates → campaign dates)
     • Status via service relation filter
     • Junction table joins (brands, categories, tags)
     • JSONB metadata queries
     • Soft delete: deletedAt == null
       ↓
5. Repository / PrismaService
   - campaignGroup.findMany({ where, include: { deep relations }, skip, take })
   - Single query with nested includes (services→serviceType, strategies, forms, brands…)
       ↓
6. Mapper (campaign-group.mapper.ts)
   - Prisma models → GraphQL types
   - Aggregates service dates, calculates derived status
   - Formats dates, currencies
       ↓
7. Response: { data: { campaignGroups: { list: [...], maxPages } } }
```

### Campaign Creation Flow

```
1. createCampaignGroup mutation received
       ↓
2. Validates input (class-validator + custom rules)
       ↓
3. Prisma transaction:
   a. Create CampaignGroup with externalId = CG-{COUNTRY}-{UUID}
   b. Auto-generate nomenclature (naming convention)
   c. Create each Service with status = DRAFT
   d. Create junction records (brands, categories, tags)
   e. Create ServiceForm records (dynamic form data as JSONB)
   f. Create ServiceStrategy records (for MediaOn)
       ↓
4. Fire-and-forget: Osmos email notification (async)
       ↓
5. Return created campaign with all relations
```

---

## Layered Architecture

```
┌──────────────────────────────────────────────┐
│  GraphQL Resolvers / REST Controllers        │  ← Input validation, auth guards
├──────────────────────────────────────────────┤
│  Mappers (GraphQL ↔ Prisma)                  │  ← Type transformation
├──────────────────────────────────────────────┤
│  Services (business logic)                   │  ← Orchestration, rules, transactions
├──────────────────────────────────────────────┤
│  Repositories                                │  ← Query building, Prisma abstraction
├──────────────────────────────────────────────┤
│  PrismaService (singleton)                   │  ← Connection pooling, raw client
├──────────────────────────────────────────────┤
│  PostgreSQL                                  │  ← 40+ tables, JSONB, soft deletes
└──────────────────────────────────────────────┘
```

All repositories extend `BaseRepository<T, CreateInput, UpdateInput>` for common CRUD.

---

## Authentication

**Dual-mode** via `JwtOrKeycloakGuard`:

1. **Local JWT** — `AuthService.login()` issues a signed JWT (`JWT_SECRET`). Enabled when `ENABLE_LOCAL_AUTH=true`.
2. **Keycloak SSO** — validates token via JWKS endpoint (`KEYCLOAK_JWKS_URI`). On first login, `syncSSOProfile()` creates/updates local User + Profile.

Passwords hashed with **bcrypt**. Tokens stored client-side; file download endpoint reads token from cookie (`accessToken`).

---

## Cross-Cutting Concerns

### Filters (Exception Handling)

| Filter | Catches | Behaviour |
|---|---|---|
| **HttpExceptionFilter** | `HttpException` | Structured error JSON, 4xx → warn, 5xx → error |
| **PrismaExceptionFilter** | `PrismaClientKnownRequestError` | P2002 → 409 Conflict, P2025 → 404, P2003 → 400 |

### Interceptors

| Interceptor | Purpose |
|---|---|
| **TransformInterceptor** | Wraps REST responses in `{ data, meta: { timestamp, path, method, requestId, duration } }`. Skips GraphQL. |

### Pipes

- **Global ValidationPipe** — `class-validator` decorators, implicit conversion, whitelist (strips unknown fields)

### Guards

- **JwtOrKeycloakGuard** — on all protected resolvers/controllers
- **RolesGuard** — role-based access (if wired)

### Logging

- **Pino** structured JSON logging
- Request ID propagation
- Duration tracking via interceptor

---

## External Integrations

### Google BigQuery

- **Metrics ingestion**: cron every 30 min (`BigQueryMetricsIngestionService`). Stores in `CampaignMetric` with hash dedup.
- **Master data sync**: weekly Sunday 4 AM (`SyncService`). Syncs sellers + brands per country. `SyncLock` prevents overlaps.
- **Toggle**: `USE_BIGQUERY_FOR_DATA` — switch between BigQuery and Prisma as data source for sellers/brands/categories.

### Google Cloud Storage

- Campaign document upload/download.
- Backend proxy pattern (no direct GCS URLs exposed to client).
- 6-layer path validation: no traversal, no injection, whitelisted extensions.

### Osmos (Email Notifications)

- OAuth2 client credentials flow (token cached in Redis, 30-day TTL).
- Template-based emails (`MKT_RETAIL_MEDIA`).
- Triggers: service created, updated, deleted.
- Fire-and-forget (async, doesn't block mutations).
- Recipient lists managed per serviceType + country.

### Redis (Optional)

- `REDIS_ENABLED=false` by default.
- Used for Osmos token caching. Graceful fallback if unavailable.

### Keycloak

- JWKS-based token validation. No direct Keycloak API calls beyond cert fetching.

---

## Key Configuration (env vars)

| Variable | Default | Description |
|---|---|---|
| `DATABASE_URL` | — | PostgreSQL connection string |
| `DB_POOL_SIZE` | 10 | Prisma connection pool |
| `PORT` | 3000 | HTTP port |
| `NODE_ENV` | development | Environment |
| `JWT_SECRET` | — | Local JWT signing key |
| `ENABLE_LOCAL_AUTH` | true | Allow non-Keycloak tokens |
| `KEYCLOAK_ISSUER` | — | Keycloak realm URL |
| `KEYCLOAK_JWKS_URI` | — | JWKS endpoint |
| `GOOGLE_APPLICATION_CREDENTIALS` | — | GCP service account JSON |
| `GOOGLE_CLOUD_STORAGE_BUCKET` | — | GCS bucket |
| `USE_BIGQUERY_FOR_DATA` | false | BQ vs Prisma toggle |
| `SYNC_CRON_ENABLED` | false | Weekly BQ sync |
| `REDIS_ENABLED` | false | Redis toggle |
| `OSMOS_AUTH_URL` | — | Osmos OAuth2 URL |
| `OSMOS_NOTIFICATIONS_URL` | — | Osmos email API |
| `GRAPHQL_MAX_COMPLEXITY` | 1000 | Query complexity limit |
| `GRAPHQL_MAX_DEPTH` | 10 | Query depth limit |
| `MAX_FILE_SIZE` | 10MB | Upload size limit |
| `EXPOSE_SEED_ENDPOINT` | false | Gate seed route |
| `EXPOSE_MIGRATIONS_ENDPOINT` | false | Gate migrate route |

---

## Database Operations

```bash
npm run db:migrate          # Apply migrations (production)
npm run db:migrate:dev      # Apply migrations (dev, prompts for name)
npm run db:seed             # Run seeders
npx prisma studio           # Visual DB browser
npx prisma generate         # Regenerate Prisma Client
```

Migrations are in `prisma/migrations/` (timestamped directories). Seeders in `prisma/seeders/`.

---

## Testing

| Command | Description |
|---|---|
| `npm test` | Unit tests (Jest) |
| `npm run test:watch` | Watch mode |
| `npm run test:cov` | Coverage report |
| `npm run test:e2e` | E2E tests (supertest) |

- Unit tests co-located: `src/{module}/__tests__/*.spec.ts`
- E2E tests: `test/*.e2e-spec.ts`
- Test helpers/mocks: `src/test/`
- Coverage thresholds are currently low (~16% statements) — room for improvement.

---

## State Machine (Service Lifecycle)

Managed by **XState** in `ServiceStateMachineService`:

```
  ┌───────┐    ┌────────────────┐    ┌─────────────┐    ┌──────────┐    ┌─────────┐
  │ DRAFT │───→│ IN_NEGOTIATION │───→│ IMPLEMENTED │───→│ REPORTED │───→│ CHARGED │
  └───────┘    └────────────────┘    └─────────────┘    └──────────┘    └─────────┘
       │              │                    │                  │
       └──────────────┴────────────────────┴──────────────────┘
                                    ↓
                              ┌───────────┐
                              │ CANCELLED │
                              └───────────┘
```

Every transition is recorded in `StateTransitionHistory` with: who, when, reason, and field-level changes (JSON diff).

---

## Patterns Worth Noting

1. **JSONB for flexibility** — `metadata`, `customAttributesData`, `formData`, `strategyData` are all JSONB. New service types can add custom fields without schema changes.
2. **Dynamic forms** — `ServiceForm` stores form data as JSONB, schema defined in `ServiceType.customAttributesSchema`. Forms are validated at the application layer.
3. **Nomenclature auto-generation** — campaigns get auto-generated names based on seller, brand, dates, and service types.
4. **Soft deletes** — `CampaignGroup.deletedAt` — all queries filter `deletedAt: null`.
5. **ExternalId pattern** — most entities carry an `externalId` for integration with external systems (e.g., ad platforms, ERPs).
6. **Country scoping** — almost every entity is scoped by `country`. Queries always include a country filter.
7. **Transaction wrapping** — campaign creation uses `prisma.$transaction()` to ensure atomicity across multiple table inserts.
8. **Fire-and-forget notifications** — email notifications are async and non-blocking; failures don't roll back the operation.
9. **Proxy download** — files are never served directly from GCS; the backend streams them through with full auth + path validation.
10. **BigQuery toggle** — `USE_BIGQUERY_FOR_DATA` lets the team switch between live BQ queries and local Prisma data, useful for dev/staging.

---

## Quick Reference for New Development

- **Add a new service type**: Insert into `ServiceType` table (seeder or migration). Define `customAttributesSchema` (JSON Schema). Optionally add a new form input type in `src/graphql/inputs/`.
- **Add a new entity field**: Update `prisma/schema.prisma` → `npx prisma migrate dev` → update DTOs/inputs/types → update mappers.
- **Add a new GraphQL query/mutation**: Create resolver method in appropriate resolver → add service method → add repository method if needed → update mapper.
- **Add a REST endpoint**: Create controller in feature module → register in module → add DTOs with class-validator decorators.
- **Add a new integration**: Create a module under `src/` → register in `app.module.ts` → add env vars to `config/configuration.ts` + `.env.example`.
- **Modify state machine**: Update `ServiceStateMachineService` (XState config) → update `ServiceStatus` enum in Prisma if adding new states → create migration.
