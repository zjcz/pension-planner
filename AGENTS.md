# AGENTS.md — Pension Planner

Self-hosted pension tracking and retirement projection web app packaged as a single container (Spring Boot serving `/api/v1` REST endpoints + compiled React static assets, backed by SQLite).

## Tech Stack
- **Backend (`backend/`)**: Java 25, Spring Boot 3.5, Spring Security (stateless JWT in HttpOnly cookie `pp_jwt`), Spring Data JPA (Hibernate 6), SQLite (`sqlite-jdbc` + `SQLiteDialect`), Flyway, GraalVM native-image support.
- **Frontend (`frontend/`)**: React 19, TypeScript, Vite 7, PrimeReact 10 (Lara theme), Tailwind CSS v4, TanStack React Query v5, Axios, Chart.js.

## Build & Test Commands

### Backend (run from `backend/`)
- **Run all tests**: `mvn test`
- **Run a single test**: `mvn test -Dtest=ClassName` or `mvn test -Dtest=ClassName#methodName`
- **Run locally**: `DATABASE_PATH=./data/pension.db mvn spring-boot:run`
- **Build GraalVM native binary**: `mvn -Pnative -DskipTests native:compile` (requires GraalVM for JDK 25)

### Frontend (run from `frontend/`)
- **Run tests (single run)**: `npm test`
- **Typecheck & build**: `npm run build` (`tsc -b && vite build`)
- **Dev server**: `npm run dev` (proxies `/api` on `:5173` to `http://localhost:8080`)

## Architecture & Domain Rules

### 1. Multi-Tenancy & Security
- Resolve the authenticated user in controllers via `CurrentUserService.currentUserId()` and pass `userId` into service methods.
- Every repository lookup and mutation must be scoped by `userId` (or verified via the parent `Pension` for `PensionStatement`, which has no `userId` column).
- Throw `new ApiException(HttpStatus.NOT_FOUND, "...")` when an entity is missing or belongs to another user (do not return `403` for cross-user entity IDs).
- New public endpoints must be explicitly permitted in `SecurityConfig.java`; all other `/api/v1/**` routes require authentication.

### 2. Audit Trail (`AuditService`)
- Audited entities: `Pension`, `PensionStatement`, `StatePension`, `OtherIncome`.
- **CRITICAL**: Always call `auditService.recordUpdate(...)` **before** mutating the entity fields so the `UPDATE` audit row captures the pre-change state.
- Call `recordCreate` after saving a new entity, and `recordDelete` before deleting.
- When deleting a `Pension`, cascade-audit (`recordDelete`) and delete its `PensionStatement`s and `PensionTag`s before deleting the pension.
- If adding columns to an audited table, add matching columns to its `*_audit` table, audit entity, `AuditService.record(...)`, audit DTO, and frontend `AuditDialog.tsx`.

### 3. Database & Flyway
- **Migrations**: Schema migrations live in `backend/src/main/resources/db/migration/`. Earlier migrations were consolidated into `V1__init.sql`; any new migration should start at `V2__<description>.sql`.
- **Naming strategy**: Hibernate uses `PhysicalNamingStrategyStandardImpl`. Table names are `snake_case` (`@Table(name = "pension_statement")`), while **column names are `camelCase`** matching the Java fields (`userId`, `pensionId`, `maturityDate`). Do not use `snake_case` for columns.
- **Monetary values**: Stored as integer types (`INTEGER` in SQLite, `Long` in Java, `number` in TS). Keep projection and aggregation math server-side (`DashboardService`, `AnalyticsService`).
- **Flyway version**: Do **not** pin `<flyway.version>` in `backend/pom.xml`. It must match Spring Boot's managed Flyway 11.x version or GraalVM AOT compilation will fail at runtime.

### 4. GraalVM Native Image & Versioning
- Reflection, JNI, or resource-loading additions must be registered in `dev.jonclarke.pensionplanner.config.NativeRuntimeHints`.
- `backend/pom.xml` `<version>` is the single source of truth for app versioning (filtered into `application.yml` and exposed via `GET /api/v1/info`).

### 5. Frontend Conventions
- **API & State**: Put Axios calls in `frontend/src/api/<domain>.ts`, shared types in `frontend/src/types.ts`, and React Query hooks in `frontend/src/hooks/use<Domain>.ts`.
- **Cache invalidation**: Mutations affecting financial values must invalidate dependent query keys (e.g., `['pensions']`, `['dashboard']`, `['analytics']`).
- **CSS Layer Order**: `frontend/src/index.css` declares `@layer theme, base, primereact, components, utilities;` *before* `@import 'tailwindcss';`. Never remove or reorder this declaration, or Tailwind preflight will break PrimeReact styling.
- **Testing with MSW**:
  - Frontend tests (`frontend/src/pages/*.smoke.test.tsx`) run against MSW handlers in `frontend/src/test/handlers.ts` and mutable fixtures in `frontend/src/test/fixtures.ts`.
  - When adding or modifying API endpoints, update `handlers.ts` and `fixtures.ts` (including `resetFixtures()`).
  - PrimeReact `Calendar`, `InputNumber`, `Chart`, and `MultiSelect` are mocked in `frontend/src/test/setup.ts` (`frontend/src/test/mocks/`) for `jsdom` reliability.
