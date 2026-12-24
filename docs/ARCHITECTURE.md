# MUSS Architecture

## 1. System intent

MUSS is an offline-first, double-entry accounting and business management application. The accounting engine is authoritative: every business document that affects value creates balanced journal lines through one posting pipeline. Reports are derived exclusively from posted journal lines and stock movements — never from cached dashboard counters or hardcoded figures.

## 2. Layered, feature-first structure

```
lib/
├── core/          cross-cutting primitives: money, errors, security, theme, localization, config
├── domain/        pure business logic (no Flutter, no SQLite): entities, accounting engine, services
├── data/          storage implementations, SQL migrations, repositories, sync engine, remote client
└── presentation/  router, design-system widgets, feature screens and controllers
```

Dependency direction is strictly inward:

`presentation -> data -> domain -> core`

`domain` defines repository contracts; `data` implements them. `domain` never imports `package:flutter/*` or `package:sqflite/*`. This makes the accounting engine fully testable in pure Dart and independent of storage and UI.

## 3. Key engineering decisions

| Decision | Choice | Rationale |
| --- | --- | --- |
| Money representation | `Money` wrapping `package:decimal` `Decimal` | Base-10 exact arithmetic; binary floating point cannot represent 0.1 + 0.2 exactly and is unacceptable for ledgers. Each currency has an explicit exponent (scale), e.g. 2 for SAR/USD, 3 for KWD. |
| Rounding | Configurable `RoundingMode` (default `HALF_UP`), explicit allocation of remainders | Consistent, reproducible cent allocation across tax and payment splits. |
| Double-entry | Single `JournalPostingService` validates and posts all entries | Guarantees debit == credit, open period, active postable accounts, idempotency, and immutability in one place. |
| Immutability | Posted journals cannot be edited or deleted; corrections use reversal journals | Preserves audit history; satisfies accounting law and audit requirements. |
| Local database | SQLite via `sqflite`, explicit versioned migrations, foreign keys ON, WAL mode | Reliable ACID transactions offline, zero code generation, portable to CI tests. |
| Persistence abstraction | `Storage` interface + `SqliteStorage` + `InMemoryStorage` | Business logic and widget tests run without native SQLite; integration tests exercise real SQLite on GitHub-hosted CI. |
| State management | Riverpod 3 (`Provider`, `NotifierProvider`, `FutureProvider`) | Compile-safe DI, scoped overrides for tests, no `BuildContext` dependency in domain services. |
| Navigation | GoRouter with responsive shell (navigation bar / rail) | Deep links, guarded routes by permission, tablet support. |
| Code generation | Deliberately avoided | Deterministic CI, no stale generated files, simpler contributor workflow. Serialization uses hand-written, explicitly typed mappers. |
| Backend | Supabase / PostgREST-compatible REST interface with RLS, user JWT only | Row-level security and tenant isolation enforced server-side; no service-role key or database password in the client or Git. |
| Offline sync | Outbox table + client-generated UUIDs + idempotency keys + version checks | No duplicate postings, explicit conflict detection, safe retry after interruption. |

## 4. Posting pipeline (atomic)

Every value-changing operation follows the same sequence:

1. Validate document (dates, party, lines, quantities, tax rules, permissions).
2. Resolve accounts (from Chart of Accounts, per organization).
3. Compute amounts with `Decimal` (discounts, inclusive/exclusive tax, FX conversion at historical rate).
4. Build `JournalDraft` with two or more balanced lines in the organization's functional currency.
5. `JournalPostingService` asserts: postable accounts, open financial period, exact debit/credit equality, non-zero lines, unique `idempotency_key`.
6. Persist document + journal + lines + stock movements + audit event inside **one** storage transaction.
7. Any failure rolls back the entire transaction.

```
DocumentService -> JournalDraftBuilder -> JournalPostingService -> Storage.transaction(...)
                                       -> InventoryService (stock movements)
                                       -> AuditService
```

## 5. Financial statements

All reports are projections over `journal_lines` joined to `journal_entries` (status = posted) within a date/period/branch/account filter:

- **Trial balance** = sum debit and credit per account; must balance overall.
- **Income statement** = revenue and expense account classes over a period.
- **Balance sheet** = assets, liabilities, equity as of a date, including net income rolled forward from the period start.
- **Cash flow** = cash/bank account movements classified by the corresponding counter-account class (operating / investing / financing), derived from journal lines.
- **AR / AP aging** = outstanding payment allocation on sales/purchase invoices.
- **Inventory valuation** = stock movement ledger valued with configured FIFO or weighted-average cost.

## 6. Multi-tenancy & security

- `organization_id` is present on every tenant-scoped table and in every query predicate.
- Local app enforces role permissions for UX; **server-side PostgreSQL RLS is the security boundary** (see `docs/BACKEND_SETUP.md`).
- Authentication uses Supabase Auth JWT (or configured OAuth provider) sent as a bearer token; tokens are held in platform secure storage, never in source or logs.
- Secrets (keystore passwords, backend keys) are supplied only through GitHub Actions Secrets or runtime user configuration.

## 7. Offline-first sync model

`outbox_events` rows are created atomically in the same local transaction as the business document. Each event carries:

- `event_id` (UUID v4)
- `idempotency_key` (derived from document id + operation)
- `entity_type`, `entity_id`, `payload`, `version`
- `status`: `pending | syncing | synced | conflict | failed`
- `attempts`, `last_error`, `created_at`, `updated_at`

The sync engine processes events oldest-first, sends the idempotency key to the backend, and applies server responses. HTTP 409 / version mismatch marks a **conflict** for explicit resolution — financial records are never silently overwritten. Interrupted sync leaves events in `syncing`; startup recovery resets stale `syncing` events to `pending`.

## 8. UI/UX design system

- Own visual identity: deep navy + teal accents, high-contrast cards, tabular numerals for financial figures.
- Light and dark themes, Material 3, responsive phone/tablet shell.
- Arabic is genuinely RTL: `Directionality`, RTL-aware navigation, directional icons, localized numerals and currency formatting via `intl`, Arabic text rendered with appropriate typography and spacing.
- Every form has validation, loading/empty/error states, and confirmation for sensitive actions (posting, reversal, deletion of drafts, sync conflicts).
