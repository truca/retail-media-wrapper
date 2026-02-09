# retail-media-ui — Architecture & Reference

## Overview

**Next.js 14** (App Router) + **TypeScript** frontend for retail media campaign management. Uses **Apollo Client** for GraphQL, **Chakra UI** + **Tailwind CSS** for styling, **React Hook Form** + **Zod/Yup** for forms, and **Keycloak** (OIDC) + local JWT for authentication.

**Version:** Managed via `package.json`
**Package Manager:** Yarn 4.1.1
**Port:** 3000 (default)

---

## Folder Structure

```
retail-media-ui/
├── app/
│   ├── page.tsx                              # Home → redirects to /campaign-groups/planner
│   ├── layout.tsx                            # Root layout (providers hierarchy)
│   ├── globals.css                           # Tailwind imports + global styles
│   ├── login/page.tsx                        # Login (local auth or SSO)
│   ├── auth/callback/page.tsx                # OAuth callback handler
│   ├── dashboard/page.tsx                    # Analytics dashboard
│   ├── analytics/page.tsx                    # Analytics by category
│   ├── analytics-campaigns/page.tsx          # Analytics by campaign
│   ├── campaign-groups/
│   │   ├── layout.tsx                        # Campaign groups layout
│   │   ├── planner/page.tsx                  # Calendar/board planner (main view)
│   │   ├── manager/page.tsx                  # Table/list manager view
│   │   ├── subscriptions/page.tsx            # Email subscriptions
│   │   ├── create/page.tsx                   # Wizard (create/edit/clone)
│   │   ├── [campaignId]/page.tsx             # Campaign detail
│   │   ├── [campaignId]/edit/page.tsx        # Edit campaign
│   │   └── [campaignId]/clone/page.tsx       # Clone campaign
│   │
│   ├── api/                                  # Next.js API routes (server-side proxy)
│   │   ├── graphql/route.ts                  # GraphQL proxy → backend
│   │   ├── config/route.ts                   # Server config endpoint
│   │   ├── categories/tree/route.ts          # Category tree
│   │   ├── bulk-upload/[...path]/route.ts    # Bulk upload proxy
│   │   └── download/[...path]/route.ts       # File download proxy
│   │
│   ├── components/
│   │   ├── Planner/                          # Kanban board + calendar view
│   │   ├── Wizard/                           # Multi-step campaign creation wizard
│   │   ├── Library/                          # Config-driven form builder (Yup)
│   │   ├── CampaignEditor/                   # Campaign editing
│   │   ├── ServiceSubscriptions/             # Email subscription management
│   │   ├── CategoryTreeSelect/               # Hierarchy selector
│   │   ├── CountrySelector/                  # Country dropdown
│   │   ├── AuthGuard/                        # Route protection
│   │   ├── AppHeader/                        # Top navigation bar
│   │   └── NavTabs/                          # Tab navigation
│   │
│   ├── lib/
│   │   ├── graphql/                          # GraphQL queries/mutations (modular)
│   │   ├── hooks/                            # Custom React hooks
│   │   ├── utils/                            # Utility functions
│   │   ├── types/                            # TypeScript types
│   │   ├── apollo/                           # Apollo Client setup
│   │   ├── keycloak/                         # OIDC/Keycloak auth service
│   │   ├── config/                           # App configuration
│   │   ├── constants/                        # Global constants
│   │   ├── themes/                           # Chakra UI theme
│   │   └── redux/                            # Redux Toolkit (minimal usage)
│   │
│   ├── contexts/
│   │   ├── AuthProvider.tsx                  # Authentication context
│   │   ├── ThemeProvider.tsx                 # Chakra UI theme wrapper
│   │   ├── EditDataContext.tsx               # Campaign edit state
│   │   ├── CloneDataContext.tsx              # Campaign clone state
│   │   └── PageContext.tsx                   # Page-level context
│   │
│   ├── interfaces/                           # Legacy TypeScript interfaces
│   ├── hooks/                                # Legacy hooks (migrated to lib/hooks)
│   ├── stories/                              # Storybook stories
│   └── constants.tsx                         # Legacy constants
│
├── e2e/                                      # Playwright E2E tests
├── public/                                   # Static assets
├── scripts/                                  # Build/deploy scripts
├── .storybook/                               # Storybook config
├── middleware.ts                              # Legacy route redirects (/warbands → /campaign-groups)
├── next.config.mjs                           # Next.js config
├── tailwind.config.ts                        # Tailwind config
├── jest.config.js                            # Jest unit test config
├── playwright.config.ts                      # Playwright E2E config
└── .env.example                              # Environment template
```

---

## Tech Stack

| Layer | Technology | Version |
|---|---|---|
| Framework | Next.js (App Router) | 14.2.31 |
| Language | TypeScript (strict) | 5.6.3 |
| UI Components | Chakra UI | 2.10.9 |
| Utility CSS | Tailwind CSS | 3.3.0 |
| CSS-in-JS | Emotion | 11.14 |
| GraphQL Client | Apollo Client | 3.14.0 |
| Forms | React Hook Form | 7.66.1 |
| Validation | Zod (Wizard) / Yup (Library) | 4.1.13 / 1.7.1 |
| State | React Context (primary), Redux Toolkit (minimal) | — / 2.2.2 |
| Auth | oidc-client-ts (Keycloak) | 3.4.0 |
| Dates | date-fns | 4.1.0 |
| Tables | @tanstack/react-table | 8.21.3 |
| Charts | Recharts | 3.5.1 |
| Calendar | FullCalendar | 6.1.19 |
| File Upload | react-dropzone + apollo-upload-client | 14.3.8 / 18.0.1 |
| Animations | Framer Motion | 11.18.2 |
| Icons | @heroicons/react | 2.2.0 |
| Toasts | react-hot-toast | 2.6.0 |
| Unit Tests | Jest + Testing Library | 30.2.0 / 16.3.0 |
| E2E Tests | Playwright | 1.57.0 |
| Storybook | Storybook | 8.0.4 |

---

## Routing

### App Routes

| Route | Page | Description |
|---|---|---|
| `/` | — | Redirect → `/campaign-groups/planner` |
| `/login` | Login | Email/password or SSO |
| `/auth/callback` | OAuth Callback | Keycloak SSO return |
| `/dashboard` | Dashboard | Metrics cards, charts (by service/category) |
| `/analytics` | Analytics | Analytics by category |
| `/analytics-campaigns` | Analytics | Analytics by campaign |
| `/campaign-groups/planner` | Planner | Kanban board or calendar (default view) |
| `/campaign-groups/manager` | Manager | Table/list view |
| `/campaign-groups/subscriptions` | Subscriptions | Email subscription management |
| `/campaign-groups/create` | Wizard | Create campaign (multi-step) |
| `/campaign-groups/[id]` | Detail | Campaign detail view |
| `/campaign-groups/[id]/edit` | Wizard (edit) | Edit campaign via wizard |
| `/campaign-groups/[id]/clone` | Wizard (clone) | Clone campaign via wizard |

### API Routes (Server-Side Proxy)

| Route | Purpose |
|---|---|
| `/api/graphql` | Proxy GraphQL requests to backend (`GRAPHQL_ENDPOINT`) |
| `/api/config` | Expose server-side config to client |
| `/api/categories/tree` | Category tree endpoint |
| `/api/bulk-upload/[...path]` | Proxy bulk upload to backend |
| `/api/download/[...path]` | Proxy file downloads from backend |

### Legacy Redirects (`middleware.ts`)

`/warbands/*` → `/campaign-groups/*` (301 permanent)

---

## Component Architecture

### Planner (`app/components/Planner/`)

Main campaign visualization. Two view modes:

- **Board** — Kanban-style with drag-and-drop campaign cards
- **Calendar** — FullCalendar with date range visualization

```
Planner/
├── components/
│   ├── PlannerWrapper/       # Main container
│   ├── PlannerBoard/         # Board layout
│   ├── PlannerCalendar/      # Calendar view
│   ├── PlannerFilters/       # Filter controls
│   ├── ViewModeToggle/       # Calendar ↔ Board
│   ├── GroupingToggle/       # Group by service toggle
│   └── DragAndDrop/          # Drag-drop primitives
├── shared/modals/
│   ├── BudgetMetricsModal/
│   └── CampaignMetricsModal/
├── hooks/                    # Planner-specific hooks
├── graphql/                  # Planner-specific queries
├── types.ts, constants.ts, helpers.ts
└── __tests__/
```

### Wizard (`app/components/Wizard/`)

Multi-step campaign creation/editing/cloning.

```
Wizard/
├── WizardContainer.tsx       # Orchestrator
├── contexts/WizardContext.tsx # Step navigation + form data accumulation
├── components/
│   ├── WizardStepper.tsx     # Step indicator
│   └── WizardStepWrapper.tsx # Integrates FormBuilder
├── steps/
│   ├── GeneralInfoStep/      # Campaign name, dates, seller, brand, category
│   ├── ServiceAndModeStep/   # Service type selection
│   ├── ServiceDetailsStep/   # Service-specific forms
│   ├── SummaryStep/          # Review before submission
│   ├── BulkUploadStep/       # Bulk CSV/Excel import
│   ├── BulkValidationStep/   # Validation results
│   └── BulkSummaryStep/      # Bulk import summary
├── config/                   # Step configuration
├── services/                 # Service-specific logic
├── types/ and utils/
```

**Mode detection**: Wizard reads from `EditDataContext` or `CloneDataContext` to determine if it's a create, edit, or clone operation.

### Library / FormBuilder (`app/components/Library/`)

Config-driven form system. Takes a JSON configuration and renders a full form with validation.

```
Library/
├── FormBuilder.tsx           # Main component
├── components/
│   ├── FormProvider.tsx      # Yup validation context
│   ├── FormGrid.tsx          # 12-column grid layout
│   └── FormElement/          # Input/Select/Text/Custom renderers
├── types.ts                  # FormConfig, FormElement types
└── utils/
```

**Usage:**
```typescript
const config: FormConfig = {
  rows: [
    [
      { type: 'input', name: 'name', label: 'Name', required: true },
      { type: 'select', name: 'country', label: 'Country', options: [...] }
    ]
  ]
};

<FormBuilder config={config} schema={yupSchema} values={values} onChange={handleChange} />
```

---

## State Management

### Primary: React Context

| Context | Scope | Purpose |
|---|---|---|
| **AuthProvider** | Global | User auth state, login/logout, profile, country |
| **EditDataContext** | Campaign routes | Store campaign for editing (persisted in sessionStorage) |
| **CloneDataContext** | Campaign routes | Store campaign for cloning (persisted in sessionStorage) |
| **WizardContext** | WizardContainer | Multi-step form navigation + accumulated form data |
| **ThemeProvider** | Global | Chakra UI theme |

### Secondary: Apollo Client Cache

GraphQL query results are cached in Apollo's `InMemoryCache`. This acts as a read-through data layer — components query data via hooks and Apollo handles caching/refetching.

### Minimal: Redux Toolkit

`app/lib/redux/` exists but is barely used (legacy/experimental). Most state lives in Context or Apollo cache.

### Local State

`useState` for component-scoped UI state (modals, toggles, local form inputs).

---

## GraphQL API Layer

### Apollo Client Setup (`app/lib/apollo/apollo-wrapper.tsx`)

```
ApolloNextAppProvider
  ├── authLink      → Adds Bearer token (localStorage or Keycloak)
  ├── countryLink   → Injects country variable into all queries
  ├── errorLink     → Handles 401 (token renewal → retry or redirect to /login)
  ├── httpLink      → POST to /api/graphql (Next.js proxy)
  └── SSRMultipartLink → Server-side rendering support
```

All client GraphQL requests go to `/api/graphql` (Next.js API route), which proxies to the backend's `GRAPHQL_ENDPOINT`.

### Query/Mutation Organization (`app/lib/graphql/`)

```
graphql/
├── index.ts                      # Central export
├── campaign-groups/
│   ├── queries.ts                # GET_CAMPAIGN_GROUP, GET_CAMPAIGNS_BETWEEN_DATES
│   ├── mutations.ts              # CREATE/UPDATE/DELETE campaigns
│   └── types.ts
├── service-transitions/          # Service-level status transitions
│   ├── queries.ts                # GET_SERVICE_AVAILABLE_TRANSITIONS
│   ├── mutations.ts              # transitionServiceToImplemented, etc.
│   └── types.ts
├── campaign-metrics/
│   ├── queries.ts                # GET_CAMPAIGN_METRICS
│   └── types.ts
├── dashboard/
│   ├── queries.ts                # GET_DASHBOARD_METRICS
│   └── types.ts
├── brands/, sellers/, categories/  # Master data queries
├── labels/                         # Label/tag management
├── service-dates/                  # Service date updates
└── service-email-subscribers/      # Email subscription management
```

### Key Queries

| Query | Used By | Description |
|---|---|---|
| `GET_CAMPAIGNS_BETWEEN_DATES` | Planner | Date-range + status + type filters, paginated |
| `GET_CAMPAIGN_GROUP` | Detail/Edit | Single campaign with all relations |
| `GET_SERVICE` | Service detail | Single service with transitions |
| `GET_DASHBOARD_METRICS` | Dashboard | Aggregated analytics |
| `GET_CAMPAIGN_METRICS` | Metrics modal | Per-campaign performance data |

### Key Mutations

| Mutation | Description |
|---|---|
| `createCampaignGroup` | Create campaign with nested services (dynamic fields based on enabled services) |
| `updateCampaignGroup` | Update campaign + upsert services |
| `softDeleteCampaignGroup` | Soft delete |
| `transitionServiceToImplemented` | Service status transition |
| `transitionServiceToReported` | Service status transition |
| `uploadCampaignDocumentsWithComments` | File upload via `apollo-upload-client` (multipart) |
| `login`, `register`, `syncProfile` | Auth mutations |

**Dynamic mutation generation**: `createCampaignGroup` mutation fields are generated at runtime based on which services are enabled — only requests data for active services to reduce payload.

---

## Authentication

### Dual Strategy

**1. Keycloak SSO (OIDC)**
- Library: `oidc-client-ts`
- Service: `app/lib/keycloak/keycloak-service.ts`
- Flow: Click SSO → Keycloak redirect → `/auth/callback` → `syncProfile` mutation → profile in context

**2. Local Auth (email/password)**
- Enabled via `ENABLE_LOCAL_AUTH=true`
- Flow: Enter credentials → `login` mutation → JWT stored in `localStorage` (`auth_token`) → profile in context

### Token Handling

| Auth Mode | Storage | Refresh |
|---|---|---|
| Keycloak | In-memory (oidc-client-ts) | Auto-renew via `renewToken()` |
| Local | `localStorage` (`auth_token`) | No auto-refresh (re-login required) |

Apollo's `errorLink` intercepts 401 responses:
1. Attempts token renewal (SSO only)
2. Retries failed operation with new token
3. If renewal fails → redirect to `/login`

### Route Protection

`AuthGuard` (`app/components/AuthGuard/`) wraps all routes in `layout.tsx`. Public routes (`/login`, `/auth/callback`) are excluded. Unauthenticated users are redirected to `/login`.

### Country Management

Country is injected into every GraphQL query via `countryLink`:
1. Priority: `localStorage` (`country_code`) > `profile.country` > browser locale fallback
2. On login, profile country is synced to localStorage **only if not already set** (user's manual selection takes precedence)
3. `useAuth().userCountry` provides the current country

---

## Provider Hierarchy

```tsx
<ThemeProvider>                   {/* Chakra UI theme */}
  <ApolloWrapper>                 {/* Apollo Client + links */}
    <AuthProvider>                {/* Auth state, login/logout */}
      <CloneDataProvider>         {/* Clone campaign state */}
        <EditDataProvider>        {/* Edit campaign state */}
          <AuthGuard>             {/* Route protection */}
            <AppHeader />
            <NavTabs />
            {children}            {/* Page content */}
          </AuthGuard>
        </EditDataProvider>
      </CloneDataProvider>
    </AuthProvider>
  </ApolloWrapper>
</ThemeProvider>
```

---

## Custom Hooks (`app/lib/hooks/`)

| Hook | Purpose |
|---|---|
| `useCampaignsByDateRange(start, end, filters)` | Query campaigns for planner |
| `useCampaignGroup(id)` | Fetch single campaign |
| `useCampaignByCustomId(customId)` | Fetch by customId (edit/clone routes) |
| `useCampaignMetrics(campaignId, dateRange)` | Campaign performance metrics |
| `useBudgetMetrics(campaignId)` | Budget utilization calculations |
| `useDashboardMetrics(dateRange, country)` | Dashboard aggregated metrics |
| `useTransitionServiceToImplemented(serviceId)` | Service status transition |
| `useTransitionServiceToReported(serviceId)` | Service status transition |
| `useServiceStateTransition(serviceId)` | Generic service transition |

**Deprecated hooks** (in `lib/hooks/legacy/`): `useTransitionToApproved`, `useTransitionToImplemented` — these operate at campaign level. Use service-level transition hooks instead.

---

## Utility Functions (`app/lib/utils/`)

### Date Utilities (`dates.ts`) — **Critical Module**

| Function | Returns | Description |
|---|---|---|
| `formatDateForAPI(date)` | `"2025-08-19"` | For GraphQL variables |
| `formatDateForDisplay(date)` | `"19 ago 2025"` | Spanish UI display |
| `formatDateForInput(date)` | `"2025-08-19"` | HTML `input[type="date"]` |
| `parseDate(input)` | `Date \| null` | Parses Date/string/FirestoreTimestamp |
| `addDays(date, n)` | `Date \| null` | Safe date arithmetic |
| `subtractDays(date, n)` | `Date \| null` | Safe date arithmetic |
| `addMonths(date, n)` | `Date \| null` | Safe date arithmetic |
| `getDaysDifference(d1, d2)` | `number` | Days between two dates |
| `isValidDate(input)` | `boolean` | Validation |
| `isDateInRange(date, start, end)` | `boolean` | Range check |

**Bug fix**: This module replaces manual `.getDate() + 1` patterns that caused off-by-one errors. Always use these utilities.

### Campaign Utilities (`campaign.ts`)

| Function | Description |
|---|---|
| `sanitizeCampaignGroupId(id)` | Removes `-service-{uuid}` suffix from composite IDs |
| `hasServiceSuffix(id)` | Checks for service suffix |

### Campaign Date Utilities (`campaignDates.ts`)

| Function | Description |
|---|---|
| `getCampaignStartDate(campaign)` | Service date first, fallback to campaign (deprecated field) |
| `getCampaignEndDate(campaign)` | Same pattern |
| `getCampaignImplementationDate(campaign)` | From service |
| `getCampaignPaymentDate(campaign)` | From service |

### Error Handling (`errorHandling.ts`)

| Function | Description |
|---|---|
| `extractErrorMessage(err, fallback)` | User-friendly message from Apollo/GraphQL errors |
| `logDetailedError(err, context)` | Structured error logging |
| `isValidationError(err)` | Checks for backend `VALIDATION_ERROR` |

### Service Status (`serviceStatus.ts`)

| Function | Description |
|---|---|
| `getDerivedStatus(services)` | Calculate campaign status from service statuses |
| `getServicesByStatus(services, status)` | Filter services by status |
| `canTransitionCampaign(campaign, toStatus)` | Check transition availability |

---

## Forms Strategy

### Two Form Systems

| System | Location | Validation | Use Case |
|---|---|---|---|
| **Library (FormBuilder)** | `components/Library/` | Yup + `schema-to-yup` | Config-driven dynamic forms |
| **React Hook Form** | `components/Wizard/`, `CampaignEditor/` | Zod | Complex multi-step forms (Wizard) |

### Validation Philosophy

- **Frontend validates**: required fields, type safety (valid dates), permissions (`availableTransitions`)
- **Backend validates**: ALL business logic (date ranges, domain rules, data integrity)
- **No date comparison logic in frontend** — let backend validate and return errors

---

## Styling

| Layer | Usage |
|---|---|
| **Tailwind CSS** | Layout utilities, spacing, flex, grid |
| **Chakra UI** | Component library (Button, Box, Modal, Input, etc.) |
| **Emotion** | Chakra's styling engine, occasional `styled()` components |
| **Global CSS** (`globals.css`) | Tailwind imports, base font (Open Sans, 12px), custom utilities |

**Theme** (`app/lib/themes/theme.ts`): Open Sans font, custom z-indices (modal: 1400, popover: 1500, toast: 1700, tooltip: 1800).

**Custom Tailwind color**: `brand.dark: "#343E49"`.

---

## Types (`app/lib/types/`)

### Key Types

```typescript
// Campaign status enum
type CampaignStatus = 'DRAFT' | 'IN_NEGOTIATION' | 'IMPLEMENTED' | 'REPORTED' | 'CHARGED' | 'CANCELLED';

// Service — individual campaign service
interface Service {
  id?: string;
  serviceType?: ServiceType;
  status?: CampaignStatus;
  availableTransitions?: string[];
  budget?: number;
  startDate?: string;
  endDate?: string;
  finalEndDate?: string;
  paymentDate?: string;
  // ...service-specific fields
}

// CampaignGroup — campaign container
interface CampaignGroup {
  id?: string;
  customId?: string;
  campaignName?: string;
  services?: Service[];
  derivedStatus?: CampaignStatus;        // Calculated from services
  availableTransitions?: CampaignStatus[];
  startDate?: string;   // DEPRECATED — use service dates
  endDate?: string;     // DEPRECATED — use service dates
  // ...
}

// Date input (handles multiple formats)
type DateInput = Date | string | FirestoreTimestamp;

// Form builder config
interface FormConfig { rows: FormRow[]; columns?: number; }
interface FormElement { type: 'input' | 'select' | 'text' | 'custom'; name: string; label?: string; required?: boolean; }

// Campaign form mode
type CampaignFormMode = 'create' | 'edit' | 'clone';
```

---

## Error Handling

### Layers

1. **Apollo `errorLink`** — intercepts 401 → token renewal → retry or redirect to `/login`
2. **Component-level try/catch** — mutations wrapped in try/catch, errors displayed via toast
3. **Toast notifications** — `react-hot-toast` for user-facing messages (`toast.success()`, `toast.error()`)
4. **Chakra `useToast`** — alternative toast in some components

### Pattern

```typescript
try {
  await mutation({ variables: { input: data } });
  toast.success('Campaña creada exitosamente');
} catch (err) {
  toast.error(extractErrorMessage(err, 'Error al crear campaña'));
  logDetailedError(err, 'WizardContainer.onSubmit');
}
```

Error boundaries are **not yet implemented** (recommended for future).

---

## Configuration

### Environment Variables (`.env.example`)

| Variable | Description |
|---|---|
| `GRAPHQL_ENDPOINT` | Backend GraphQL URL (e.g., `http://localhost:4000/graphql`) |
| `SERVICE_ENDPOINT` | Backend REST URL (e.g., `http://localhost:4000/api`) |
| `KEYCLOAK_URL` | Keycloak base URL |
| `KEYCLOAK_CLIENT_ID` | OIDC client ID |
| `KEYCLOAK_REALM` | Keycloak realm |
| `APP_URL` | Frontend base URL |
| `ENABLE_LOCAL_AUTH` | `true` to enable email/password login |
| `ENABLED_BULK_CREATION` | `true` to enable bulk campaign import |
| `CF_ACCESS_CLIENT_ID` | Cloudflare Access (optional) |
| `CF_ACCESS_CLIENT_SECRET` | Cloudflare Access (optional) |

Env vars are **not** directly available in client components. Use the `/api/config` endpoint and `getAppConfig()` for client-side access.

### Constants

| File | Content |
|---|---|
| `lib/constants/dates.ts` | Date formats, locale (Spanish `es`), week start (Monday) |
| `lib/constants/countries.ts` | Country list (`cl`, `pe`, `ar`, ...) |
| `constants.tsx` | Banner types, service form field mappings, forbidden fields, page sizes |

---

## Testing

### Unit Tests (Jest + Testing Library)

```bash
npm run test              # Run all
npm run test:watch        # Watch mode
npm run test:cov          # Coverage report
```

- Co-located: `__tests__/*.test.tsx` alongside components
- Accessibility: `jest-axe` for a11y assertions
- Coverage threshold: ~18% statements (room for improvement)

### E2E Tests (Playwright)

```bash
npm run test:e2e          # Headless
npm run test:e2e:ui       # UI mode
npm run test:e2e:headed   # Headed
```

- Located in `e2e/`
- Browsers: Chromium, Firefox, WebKit
- Base URL: `http://localhost:3000`

### Storybook

```bash
npm run storybook         # Dev server on :6006
npm run build-storybook   # Static build
```

---

## i18n

**No i18n library configured.** UI is hardcoded in **Spanish**. Date formatting uses `date-fns` Spanish locale (`es`). Future i18n would require `next-intl` or `react-i18next`.

---

## Key Patterns & Decisions

### 1. Service-Level Status Management

Campaign status is **derived from its services**, not stored directly on the campaign group.

```typescript
// WRONG — campaign.status doesn't exist
if (campaign.status === 'APPROVED') { }

// CORRECT — use derivedStatus or service-level status
if (campaign.derivedStatus === 'IMPLEMENTED') { }
if (service.status === 'IMPLEMENTED') { }
```

Transitions happen per-service via `useTransitionServiceToImplemented()`, etc.

### 2. Centralized Date Utilities

All date operations go through `app/lib/utils/dates.ts`. Never use manual date arithmetic (`.getDate() + 1` causes off-by-one bugs).

```typescript
// WRONG
const tomorrow = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1);

// CORRECT
const tomorrow = addDays(d, 1);
```

### 3. Context-Based Edit/Clone Flow

```
User clicks "Edit" on card
  → setEditData(campaign)
  → router.push('/campaign-groups/[id]/edit')

Wizard detects editData in EditDataContext
  → Renders in edit mode with pre-filled values

Same pattern for Clone via CloneDataContext
```

State persisted in `sessionStorage` to survive navigation.

### 4. Dynamic GraphQL Mutations

`createCampaignGroup` mutation is built at runtime — only includes fields for services that are actually enabled. Keeps payloads lean.

### 5. Backend Validation Only (Business Logic)

Frontend validates types and required fields. All business logic validation (date ranges, budget rules, status constraints) is deferred to the backend. Backend errors are displayed via toast.

### 6. Server-Side Proxy

All API calls go through Next.js API routes (`/api/graphql`, `/api/download/...`). The backend URL is never exposed to the client.

---

## Quick Reference for New Development

- **Add a new page**: Create `app/{route}/page.tsx`. If it needs auth, `AuthGuard` already wraps all routes.
- **Add a new GraphQL query/mutation**: Add to `app/lib/graphql/{feature}/queries.ts` or `mutations.ts`. Create a custom hook in `app/lib/hooks/` that wraps `useQuery`/`useMutation`.
- **Add a new form**: For simple/dynamic forms use `Library/FormBuilder` with a JSON config + Yup schema. For complex multi-step forms, use `React Hook Form` + `Zod` inside a Wizard step.
- **Add a new component**: Place in `app/components/{FeatureName}/`. Co-locate hooks, types, constants, tests, and GraphQL queries inside the feature directory.
- **Add a new context**: Create in `app/contexts/`, add to the provider hierarchy in `app/layout.tsx`.
- **Modify a service transition**: Update the corresponding hook in `app/lib/hooks/useServiceTransitions.ts` and the mutation in `app/lib/graphql/service-transitions/mutations.ts`.
- **Add env vars**: Add to `.env.example`, expose via `app/api/config/route.ts`, consume via `getAppConfig()`.
- **Style a component**: Use Chakra UI components for interactive elements (Button, Modal, Input). Use Tailwind for layout. Use Emotion `styled()` only when needed.
