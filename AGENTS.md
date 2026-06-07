# AGENTS.md — Grenada EA Portal v3

> This file is intended for AI coding agents. It describes the project architecture, conventions, and workflows that are not obvious from code alone.

---

## Project Overview

The **Grenada Enterprise Architecture Portal (GEA Portal) v3** is a production full-stack web platform for the Government of Grenada. It provides:

- A public service directory and feedback system for citizens
- A citizen portal with SMS OTP authentication, grievance submission, and personal dashboards
- An admin/staff portal with ticket management, analytics, document management, and master data administration
- AI chatbot integration (iframe-based, Azure-hosted)
- External API endpoints for bot/integration access

The application is built as a **monolithic full-stack Next.js 16 app** — there is no separate backend service. All UI rendering, API routes, and database access live in the `frontend/` directory.

**Repository:** https://github.com/abhirupbanerjee/GEAv3.git  
**Status:** Production Ready (deployed at `gea.gov.gd`)

---

## Technology Stack

| Layer | Technology | Version |
|-------|-----------|---------|
| Framework | Next.js (App Router) | 16.1.6 |
| UI Library | React | 18.3.0 |
| Language | TypeScript | 5.9.3 (`strict: false`) |
| Styling | Tailwind CSS | 4.1.0 |
| Database | PostgreSQL | 16.11-alpine |
| Connection Pooling | PgBouncer | v1.25.1-p0 |
| Cache | Redis | 7.4.4-alpine |
| Reverse Proxy | Traefik | v3.6.7 |
| Auth (Admin/Staff) | NextAuth.js v4 | Google + Microsoft OAuth |
| Auth (Citizens) | Custom cookie-based sessions | Twilio SMS OTP + password |
| DB Driver | node-postgres (`pg`) | 8.x |
| Validation | Zod | 4.x |
| Testing | Vitest + jsdom + @testing-library/react | 4.0.17 |
| Linting | ESLint (flat config) | 9.39.2 |

No ORM is used — all database access is via raw parameterized SQL queries through the `pg` pool.

---

## Project Structure

```
GEAv3/
├── .env.example                 # Root environment template (~63 variables)
├── docker-compose.yml           # Production stack (5 services)
├── docker-compose.local.yml     # Local dev services only (PostgreSQL + Redis)
├── traefik.yml                  # Traefik reverse proxy & SSL config
├── database/                    # PostgreSQL scripts, migrations, master data
│   ├── 99-consolidated-setup.sh # Main orchestrator (--fresh, --reload, --backup, etc.)
│   ├── scripts/                 # Numbered shell migration scripts (01-99)
│   ├── master-data/             # Production CSVs (entities, services, attachments)
│   ├── sql/                     # SQL templates
│   └── docs/                    # DBA guides
├── docs/                        # Extensive documentation (25+ markdown files)
│   ├── setup/                   # Installation guides
│   ├── solution/                # Architecture, API, DB references
│   ├── developer-guides/        # API patterns, DB patterns, testing, UI guide
│   ├── user-manuals/            # End-user documentation
│   └── migration/               # Upgrade guides
└── frontend/                    # Next.js application
    ├── package.json
    ├── next.config.js
    ├── tsconfig.json
    ├── vitest.config.ts
    ├── eslint.config.mjs
    ├── Dockerfile               # Multi-stage build
    ├── __tests__/               # Test files
    ├── scripts/                 # Build-time scripts (generate-page-contexts.js)
    ├── public/                  # Static assets, OpenAPI specs, uploads
    └── src/
        ├── app/                 # Next.js App Router
        │   ├── page.tsx         # Home page
        │   ├── layout.tsx       # Root layout
        │   ├── api/             # API route handlers (route.ts)
        │   ├── admin/           # Admin portal pages
        │   ├── citizen/         # Citizen portal pages
        │   ├── feedback/        # Public feedback pages
        │   ├── helpdesk/        # Public helpdesk
        │   └── services/        # Service directory
        ├── components/          # React components (by domain)
        ├── hooks/               # Custom React hooks (SWR-based data fetching)
        ├── lib/                 # Shared server-side logic
        ├── config/              # Runtime config (env.ts generated at build)
        ├── types/               # TypeScript type definitions
        └── providers/           # React context providers
```

### Key Path Aliases
- `@/*` → `./src/*` (configured in `tsconfig.json` and `vitest.config.ts`)

---

## Build and Development Commands

All commands run from the `frontend/` directory:

```bash
# Install dependencies
npm install

# Development server (also generates page contexts)
npm run dev

# Production build (prebuild hook auto-runs generate-contexts)
npm run build

# Start production server
npm start

# Linting
npm run lint

# Tests (watch mode)
npm test

# Tests (single run, for CI)
npm run test:run

# Tests with coverage
npm run test:coverage

# Generate page contexts for AI chatbot (run automatically before build)
npm run generate-contexts
```

### Local Development Setup

```bash
# 1. Start local services (PostgreSQL on 5433, Redis on 6380)
docker compose -f docker-compose.local.yml up -d

# 2. Set up environment
cp frontend/.env.example frontend/.env.local
# Edit frontend/.env.local with local credentials

# 3. Initialize database
cd database && ./99-consolidated-setup.sh --reload

# 4. Run dev server
cd frontend && npm run dev
```

### Production Deployment

```bash
# 1. Configure environment
cp .env.example .env
# Edit .env with production values

# 2. Build and deploy
docker compose up -d --build
```

There is **no CI/CD pipeline** (no GitHub Actions, no GitLab CI). Deployment is manual Docker Compose on an Ubuntu VM.

---

## Code Style Guidelines

### TypeScript Configuration
- `strict: false` in `tsconfig.json`
- Target: ES2017, Module: `esnext`, ModuleResolution: `bundler`
- Path alias `@/*` is used for all internal imports
- `tsconfig.scripts.json` exists for build scripts under `scripts/`

### ESLint Rules (Flat Config)
Key rules from `eslint.config.mjs`:
- `react/react-in-jsx-scope: off` (React 18 JSX transform)
- `react/prop-types: off`
- `@typescript-eslint/no-unused-vars: warn` (args starting with `_` ignored)
- `@typescript-eslint/no-explicit-any: warn`
- `no-console: warn` (allowed: `console.warn`, `console.error`)
- `no-var: warn`, `prefer-const: warn`, `no-case-declarations: warn`

Ignored paths: `node_modules/`, `.next/`, `coverage/`, `__tests__/`

### No Prettier Config
There is no `.prettierrc` or Prettier script in the project. Formatting is not enforced automatically.

### Naming Conventions (Observed)
- React components: PascalCase (`TicketDetailsClient.tsx`)
- API route files: `route.ts`
- Utility files: camelCase (`response.ts`, `entity-filter.ts`)
- Database tables: snake_case (`service_feedback`, `ticket_comments`)
- Environment variables: `UPPER_SNAKE_CASE`

---

## Testing Instructions

### Framework and Config
- **Test runner:** Vitest 4.0.17
- **Environment:** jsdom
- **React testing:** @testing-library/react + @testing-library/jest-dom
- **Setup file:** `frontend/__tests__/setup.ts`
- **Test pattern:** `__tests__/**/*.test.{ts,tsx}`
- **Coverage:** v8 provider, includes `src/**/*.{ts,tsx}`

### Global Mocks (`__tests__/setup.ts`)
The setup file mocks:
- `next-auth` (`getServerSession`)
- `next-auth/react` (`useSession`, `signIn`, `signOut`)
- `@/lib/db` (`pool.query`)
- `ioredis` (note: project uses `redis` npm package, but mock targets `ioredis`)

### Test Structure
```
frontend/__tests__/
├── setup.ts
├── api/
│   └── admin/
│       ├── users.test.ts
│       ├── service-requests.test.ts
│       └── backups-download.test.ts
├── lib/
│   ├── backup.test.ts
│   ├── entity-filter.test.ts
│   └── redis.test.ts
└── components/
    ├── Sidebar.test.tsx
    └── QRCodeManager.test.tsx
```

### Security-Critical Tests (Never Remove)
Per `docs/developer-guides/TESTING_GUIDE.md`, these test categories are critical:
- Authentication: 403 for unauthenticated/unauthorized users
- Role-based access: Admin vs staff permissions
- Entity filtering: Staff users only see their entity's data
- Path traversal prevention: Malicious filename rejection
- Input validation: Required fields, duplicate prevention

### Running Tests
```bash
cd frontend
npm test              # watch mode
npm run test:run      # single run
npm run test:coverage # with coverage report
```

---

## API Development Patterns

### Route Handler Structure
All API endpoints are Next.js App Router Route Handlers (`route.ts` files):

```
src/app/api/
├── admin/         # Admin-only operations
├── citizen/       # Citizen portal backend
├── feedback/      # Public feedback submission
├── tickets/       # Public ticket submission
├── helpdesk/      # Public ticket lookup
├── managedata/    # Master data CRUD
├── external/      # External API (API key auth)
├── public/        # Public metadata
├── settings/      # System settings
├── content/       # Page context metadata
└── uploads/       # File serving
```

### Standard Response Format
All API responses use `src/lib/response.ts`:

```typescript
// Success
{ success: true, data: T, message?: string, timestamp: string }

// List (paginated)
{ success: true, data: T[], pagination: {...}, timestamp: string }

// Error
{ success: false, error: string, message: string, details?: {...}, request_id: string, timestamp: string }
```

Use `respondSuccess()`, `respondList()`, `respondError()`, `respondValidationError()`, `respondNotFound()`, `respondServerError()` from `@/lib/response`.

### Authentication Checks
There is **no `middleware.ts`** file. Authentication and authorization are done explicitly in:
- Layout components (e.g., `src/app/admin/layout.tsx`)
- Route handlers (checking `getServerSession` or citizen session cookies)
- Client components using `useSession()` from NextAuth

### Dual Authentication Systems
1. **Admin/Staff:** NextAuth.js v4 with OAuth (Google, Microsoft). JWT sessions with 2-hour expiration.
2. **Citizens:** Custom cookie-based session system (`citizen_session`, `citizen_device` HTTP-only cookies) stored in PostgreSQL. Independent of NextAuth. Supports Twilio SMS OTP and password login.

### Database Access Pattern
```typescript
import { pool } from '@/lib/db'

// Parameterized queries ONLY — never string-interpolate SQL
const result = await pool.query(
  'SELECT * FROM tickets WHERE status = $1 AND entity_id = $2',
  ['open', entityId]
)
```

Use `withTransaction(callback)` from `@/lib/db` for multi-statement transactions.

### Entity Filtering
Staff users are restricted to their assigned entity's data. Use `lib/entity-filter.ts` helpers when querying lists.

---

## Database and Migrations

### Technology
- PostgreSQL 16.11-alpine with extensions: `uuid-ossp`, `pgcrypto`, `pg_trgm`
- ~45 tables, 60+ indexes, 25+ foreign keys
- Connection pooling via PgBouncer (transaction mode, max 200 clients)

### Migration Strategy
The project uses **numbered shell scripts** (not Flyway/Liquibase/Prisma Migrate):
- Scripts in `database/scripts/` are numbered `01` through `99`
- All scripts are idempotent (`CREATE TABLE IF NOT EXISTS`, `ON CONFLICT DO NOTHING`)
- `99-consolidated-setup.sh` is the main orchestrator supporting:
  - `--fresh` (destructive, requires backup)
  - `--update` (incremental/safe)
  - `--reload` (reload master data + synthetic data)
  - `--backup`, `--restore`
  - `--verify` (data integrity checks)

### Key Database Files
- `database/scripts/01-init-db.sh` — Core schema (migration-safe, periodically synced with production)
- `database/scripts/11-load-master-data.sh` — Loads production entities and services from CSV
- `database/scripts/04-nextauth-users.sh` — NextAuth tables
- `database/scripts/21-citizen-portal.sh` — Citizen portal tables
- `database/master-data/` — Production CSV files (`entity-master.txt`, `service-master.txt`, etc.)

---

## Environment and Configuration

### Build-Time vs Runtime Environment
**Critical:** Most environment variables are **injected at build time**, not runtime.

The Dockerfile generates `frontend/src/config/env.ts` from Docker `ARG` values during the build stage. This means:
- Changing an env var requires a **rebuild** of the Docker image
- `NEXT_PUBLIC_*` vars are baked into the client bundle
- Non-public vars (DB credentials, API keys) are also baked into `env.ts`

### Key Environment Files
- `.env.example` (root) — Production deployment variables
- `frontend/.env.example` — Local development variables
- `frontend/.env.local` — Local dev overrides (not committed)

### Important Variables
| Category | Key Variables |
|----------|--------------|
| Domains | `FRONTEND_DOMAIN`, `NEXT_PUBLIC_FRONTEND_URL` |
| Database | `FEEDBACK_DB_HOST/PORT/NAME/USER/PASSWORD` |
| Redis | `REDIS_HOST`, `REDIS_PORT` |
| Auth | `NEXTAUTH_URL`, `NEXTAUTH_SECRET`, `GOOGLE_CLIENT_ID/SECRET`, `MICROSOFT_CLIENT_ID/SECRET/TENANT_ID` |
| Email | `SENDGRID_API_KEY`, `SENDGRID_FROM_EMAIL` |
| SMS | `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_VERIFY_SERVICE_SID` |
| Security | `EXTERNAL_API_KEY`, `IP_SALT`, `ADMIN_PASSWORD`, `ADMIN_SESSION_SECRET` |
| Uploads | `MAX_FILE_SIZE`, `MAX_TOTAL_UPLOAD_SIZE`, `ALLOWED_FILE_TYPES` |

---

## Security Considerations

### Authentication & Authorization
- OAuth-only for admin/staff (no password storage)
- Role-based access control: Admin, Staff, Public
- Entity-based filtering for staff users
- Email whitelist authorization for OAuth
- Session expiration: 2 hours (JWT)

### Input Protection
- **SQL injection:** All queries use parameterized statements (`$1`, `$2`)
- **XSS:** Input sanitization applied
- **File uploads:** Type checking, size limits (default 10MB per file, 50MB total)
- **Rate limiting:** IP-based limits on feedback, grievances, and external APIs

### Privacy
- IP addresses are hashed with SHA256 + salt before storage
- PII masking for external API responses (`lib/piiMask.ts`)

### Infrastructure
- Traefik handles HTTPS with Let's Encrypt (auto-SSL)
- HSTS headers enabled (1 year, includeSubdomains, preload)
- Rate limiting on `/api/external/*` (100 req/hour, burst 20)
- Non-root user (`nextjs`, uid 1001) in production container

---

## Deployment Architecture

```
┌─────────────┐     ┌──────────┐     ┌─────────────┐
│   Traefik   │────▶│ Frontend │────▶│  PgBouncer  │
│  (SSL/Proxy)│     │ (Next.js)│     │  (Pooling)  │
└─────────────┘     └──────────┘     └──────┬──────┘
                                            │
                                     ┌──────▼──────┐
                                     │ PostgreSQL  │
                                     └─────────────┘
                                            
                                     ┌─────────────┐
                                     │    Redis    │
                                     │   (Cache)   │
                                     └─────────────┘
```

### Docker Services (production)
1. **traefik** — Reverse proxy, SSL termination, dashboard
2. **frontend** — Next.js application (port 3000)
3. **pgbouncer** — DB connection pooling
4. **feedback_db** — PostgreSQL 16
5. **redis** — Analytics caching (256MB, allkeys-lru eviction)

### Volumes
- `traefik_acme` — SSL certificates
- `feedback_db_data` — PostgreSQL data
- `redis_data` — Redis persistence
- `gea_backups` — Database backups
- `documents_data` — Uploaded documents
- `branding_data` — Branding assets

---

## Notable Architectural Decisions

1. **No ORM:** All database operations use raw SQL via `pg`. This is intentional — queries are explicit and optimized.
2. **No Middleware:** Auth checks happen in layouts, page components, and route handlers. There is no `middleware.ts`.
3. **No Separate Backend:** The Next.js app serves both UI and API. API routes directly query PostgreSQL.
4. **Build-Time Env Injection:** `src/config/env.ts` is generated during Docker build from build arguments, not read from `process.env` at runtime.
5. **Page Context Generation:** `scripts/generate-page-contexts.js` scans all `page.tsx` files for `@pageContext` JSDoc annotations to generate `public/page-contexts.json` for the AI chatbot.
6. **File Uploads to Filesystem:** Documents and branding assets are stored in `public/uploads/` (mounted Docker volume), not cloud storage.
7. **No CI/CD:** Deployment is manual via `docker compose up -d --build` on the production VM.

---

## Documentation References

The `docs/` directory contains comprehensive guides:

- **`docs/index.md`** — Documentation index and onboarding path
- **`docs/setup/FRESH_INSTALLATION_MANUAL.md`** — Complete VM setup guide
- **`docs/solution/SOLUTION_ARCHITECTURE.md`** — System architecture
- **`docs/solution/API_REFERENCE.md`** — All 122+ API endpoints
- **`docs/solution/DATABASE_REFERENCE.md`** — 45+ tables, relationships, indexes
- **`docs/developer-guides/API_DEVELOPMENT_PATTERNS.md`** — How to add new endpoints
- **`docs/developer-guides/DATABASE_QUERY_PATTERNS.md`** — DB operations guide
- **`docs/developer-guides/TESTING_GUIDE.md`** — Testing procedures
- **`docs/developer-guides/ERROR_HANDLING_PATTERNS.md`** — Error codes and responses
- **`database/DB_README.md`** — DBA operations guide

---

*Last updated: June 2026*
