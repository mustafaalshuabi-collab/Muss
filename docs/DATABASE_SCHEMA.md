# Database Schema (SQLite, version 2)

All financial amounts are stored as **TEXT** decimal strings (never REAL/FLOAT). Dates and timestamps are ISO-8601 UTC strings. Every row has `id TEXT PRIMARY KEY` (UUID v4) unless noted. `organization_id TEXT NOT NULL` is present on every tenant-scoped table; every query filters by `organization_id`.

`PRAGMA foreign_keys = ON; PRAGMA journal_mode = WAL;`

## Core / tenancy

| Table | Key columns | Notes |
| --- | --- | --- |
| `organizations` | `name`, `base_currency`, `functional_currency`, `tax_id`, `default_inventory_valuation`, `allow_negative_stock`, `created_at` | Tenant root |
| `branches` | `organization_id`, `name`, `code`, `is_active` | Unique `(organization_id, code)` |
| `users` | `organization_id`, `email`, `display_name`, `password_hash` (nullable for OAuth), `role_id`, `is_active`, `created_at` | Unique `(organization_id, email)` |
| `roles` | `organization_id`, `name`, `permissions_json`, `is_system` | Permission strings such as `sales.invoice.create`, `journal.post`, `reports.export` |
| `sessions` | `user_id`, `token_hash`, `expires_at`, `revoked_at`, `device_info`, `created_at` | Local + server session auditing |
| `audit_logs` | `organization_id`, `actor_user_id`, `action`, `entity_type`, `entity_id`, `before_json`, `after_json`, `ip_address`, `created_at` | Append-only |

## Accounting

| Table | Key columns | Notes |
| --- | --- | --- |
| `financial_periods` | `organization_id`, `name`, `start_date`, `end_date`, `status` (`open`/`closed`), `closed_at`, `closed_by` | Posting rejected on closed periods |
| `currencies` | `code`, `name`, `symbol`, `exponent`, `is_active` | ISO 4217 codes; exponent drives Money scale |
| `exchange_rates` | `organization_id`, `from_currency`, `to_currency`, `rate` TEXT, `effective_date` | Historical rates preserved |
| `accounts` | `organization_id`, `code`, `name`, `type` (`asset`/`liability`/`equity`/`revenue`/`expense`/`cogs`), `sub_type`, `parent_id`, `currency_code`, `opening_balance` TEXT, `is_postable`, `is_active`, `is_reconciled`, `cost_center_id` | Unique `(organization_id, code)`; parent is a group account (`is_postable = 0`) |
| `journal_entries` | `organization_id`, `number`, `date`, `period_id`, `reference_type`, `reference_id`, `description`, `status` (`draft`/`approved`/`posted`/`reversed`), `currency_code`, `exchange_rate` TEXT, `idempotency_key`, `reverses_entry_id`, `approved_by`, `posted_by`, `posted_at`, `created_by`, `created_at` | Unique `(organization_id, idempotency_key)`; posted entries immutable |
| `journal_lines` | `journal_entry_id`, `account_id`, `debit` TEXT, `credit` TEXT, `debit_base` TEXT, `credit_base` TEXT, `currency_code`, `memo`, `line_no` | One of debit/credit must be > 0; `sum(debit_base) == sum(credit_base)` enforced in service + migration check trigger on server |

Indexes: `journal_entries(organization_id, date, status)`, `journal_entries(organization_id, reference_type, reference_id)`, `journal_lines(journal_entry_id)`, `journal_lines(account_id, journal_entry_id)`.

## Partners, inventory and operations

| Table | Key columns | Notes |
| --- | --- | --- |
| `contacts` | `organization_id`, `kind` (`customer`/`supplier`), `name`, `code`, `email`, `phone`, `address`, `tax_number`, `currency_code`, `opening_balance` TEXT, `credit_limit` TEXT, `payment_terms_days`, `notes`, `is_active` | Unified customer/supplier master |
| `product_categories` | `organization_id`, `name`, `parent_id` | |
| `products` | `organization_id`, `sku`, `barcode`, `name`, `category_id`, `unit`, `type` (`goods`/`service`), `sale_price` TEXT, `purchase_price` TEXT, `tax_rate_id`, `is_active`, `track_inventory`, `reorder_level` TEXT (default `5`) | Unique `(organization_id, sku)` |
| `warehouses` | `organization_id`, `branch_id`, `name`, `code`, `is_active` | |
| `stock_balances` | `organization_id`, `warehouse_id`, `product_id`, `quantity` TEXT, `average_cost` TEXT | Unique `(organization_id, warehouse_id, product_id)` |
| `stock_lots` | `organization_id`, `warehouse_id`, `product_id`, `received_date`, `quantity_remaining` TEXT, `unit_cost` TEXT, `reference_id`, `expiry_date` | FIFO cost layers |
| `stock_movements` | `organization_id`, `warehouse_id`, `product_id`, `movement_type` (`opening`/`purchase`/`sale`/`transfer_in`/`transfer_out`/`adjustment`/`return`), `quantity` TEXT, `unit_cost` TEXT, `total_cost` TEXT, `reference_type`, `reference_id`, `date`, `created_at` | Append-only; source of inventory valuation |
| `tax_rates` | `organization_id`, `name`, `rate` TEXT, `is_inclusive`, `is_active`, `jurisdiction` | Configurable, no unverified legal compliance claims |
| `documents` | `organization_id`, `kind` (`sales_invoice`/`quotation`/`sales_order`/`credit_note`/`purchase_bill`/`purchase_order`/`debit_note`), `number`, `contact_id`, `date`, `due_date`, `status` (`draft`/`confirmed`/`paid`/`cancelled`), `currency_code`, `exchange_rate` TEXT, `subtotal` TEXT, `discount_amount` TEXT, `tax_amount` TEXT, `total` TEXT, `amount_paid` TEXT, `warehouse_id`, `branch_id`, `journal_entry_id`, `notes`, `idempotency_key`, `created_by`, `created_at` | Unique `(organization_id, kind, number)` and `(organization_id, idempotency_key)` |
| `document_lines` | `document_id`, `line_no`, `product_id`, `description`, `quantity` TEXT, `unit_price` TEXT, `discount_percent` TEXT, `tax_rate_id`, `tax_amount` TEXT, `line_total` TEXT, `account_id` | |
| `payments` | `organization_id`, `kind` (`receipt`/`payment`), `contact_id`, `date`, `amount` TEXT, `currency_code`, `cash_account_id`, `document_id` (nullable), `journal_entry_id`, `reference`, `notes`, `idempotency_key`, `created_at` | Supports partial allocation |
| `payment_allocations` | `payment_id`, `document_id`, `amount` TEXT | Sum allocations <= payment amount |
| `cash_accounts` | `organization_id`, `name`, `kind` (`cash`/`bank`/`petty_cash`), `account_id`, `currency_code`, `account_number`, `is_active` | Links bank/cash to GL account |
| `bank_reconciliations` | `organization_id`, `cash_account_id`, `statement_date`, `statement_balance` TEXT, `ledger_balance` TEXT, `difference` TEXT, `status`, `notes`, `created_at` | |
| `expense_categories` | `organization_id`, `name`, `account_id`, `is_active` | Also used for income categories via `account.type` |
| `employees` | `organization_id`, `code`, `name`, `email`, `phone`, `hire_date`, `basic_salary` TEXT, `currency_code`, `department`, `is_active` | |
| `payroll_runs` | `organization_id`, `period_name`, `start_date`, `end_date`, `status`, `total_gross` TEXT, `total_deductions` TEXT, `total_net` TEXT, `journal_entry_id`, `created_at` | |
| `payslips` | `organization_id`, `payroll_run_id`, `employee_id`, `gross` TEXT, `allowances` TEXT, `deductions` TEXT, `net` TEXT, `components_json` | |
| `fixed_assets` | `organization_id`, `code`, `name`, `category`, `acquisition_date`, `acquisition_cost` TEXT, `asset_account_id`, `accumulated_depreciation_account_id`, `depreciation_expense_account_id`, `method` (`straight_line`/`declining_balance`), `useful_life_months`, `residual_value` TEXT, `accumulated_depreciation` TEXT, `status` (`active`/`disposed`), `disposal_date`, `disposal_proceeds` TEXT | |
| `depreciation_schedules` | `asset_id`, `period_date`, `amount` TEXT, `journal_entry_id`, `posted` INTEGER | |
| `budgets` | `organization_id`, `name`, `period_start`, `period_end`, `account_id`, `branch_id`, `amount` TEXT | |
| `cost_centers` | `organization_id`, `code`, `name`, `is_active` | |
| `projects` | `organization_id`, `code`, `name`, `status`, `budget` TEXT | |

## Offline synchronization

| Table | Key columns | Notes |
| --- | --- | --- |
| `outbox_events` | `event_id`, `idempotency_key`, `entity_type`, `entity_id`, `operation`, `payload_json`, `status`, `attempts`, `last_error`, `server_version`, `created_at`, `updated_at` | Unique `idempotency_key`; `status` in `pending/syncing/synced/conflict/failed` |
| `sync_conflicts` | `event_id`, `local_payload_json`, `remote_payload_json`, `reason`, `resolved_at`, `resolution` | Never auto-resolved |
| `app_settings` | `key` PRIMARY KEY, `value` | Active org, locale, theme, backend URL, last sync cursor |


## Migrations

Schema migrations are additive and run inside SQLite's upgrade transaction; posted history is never removed or rewritten.

| Version | Changes |
| --- | --- |
| 1 | Initial schema, indexes, currencies seed and outbox/conflict tables |
| 2 | `products.reorder_level TEXT NOT NULL DEFAULT '5'`; `stock_lots.expiry_date TEXT` |

## Server-side PostgreSQL / RLS

`docs/BACKEND_SETUP.md` contains the PostgreSQL DDL, RLS policies, and Supabase auth integration contract. SQLite local schema and PostgreSQL backend schema share table and column names so outbox payloads map directly to PostgREST endpoints.
