import 'package:muss/data/storage/schema_v3.dart';

/// Versioned SQLite schema. All monetary columns are TEXT decimal strings.
/// Every tenant-scoped table carries organization_id and a covering index.
abstract final class DatabaseSchema {
  static const int version = 3;

  /// Incremental migration from v1 to v2. Only additive changes are allowed so
  /// posted historical accounting rows are preserved byte-for-byte.
  static const List<String> migrationsV2 = <String>[
    "ALTER TABLE products ADD COLUMN reorder_level TEXT NOT NULL DEFAULT '5'",
    'ALTER TABLE stock_lots ADD COLUMN expiry_date TEXT',
  ];

  static const List<String> statements = <String>[
    'PRAGMA foreign_keys = ON;',
    '''
    CREATE TABLE IF NOT EXISTS organizations (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      base_currency TEXT NOT NULL DEFAULT 'YER',
      functional_currency TEXT NOT NULL DEFAULT 'YER',
      tax_id TEXT NOT NULL DEFAULT '',
      default_inventory_valuation TEXT NOT NULL DEFAULT 'weightedAverage',
      allow_negative_stock INTEGER NOT NULL DEFAULT 0,
      rounding_mode TEXT NOT NULL DEFAULT 'halfUp',
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS branches (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      code TEXT NOT NULL DEFAULT '',
      is_active INTEGER NOT NULL DEFAULT 1,
      UNIQUE (organization_id, code)
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS roles (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      permissions_json TEXT NOT NULL DEFAULT '[]',
      is_system INTEGER NOT NULL DEFAULT 0
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS users (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      email TEXT NOT NULL,
      display_name TEXT NOT NULL,
      role TEXT NOT NULL DEFAULT 'admin',
      permissions_json TEXT NOT NULL DEFAULT '[]',
      password_hash TEXT,
      is_active INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      UNIQUE (organization_id, email)
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS sessions (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      token_hash TEXT NOT NULL,
      expires_at TEXT NOT NULL,
      revoked_at TEXT,
      device_info TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS audit_logs (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      actor_user_id TEXT NOT NULL DEFAULT '',
      action TEXT NOT NULL,
      entity_type TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      before_json TEXT NOT NULL DEFAULT '',
      after_json TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS financial_periods (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      start_date TEXT NOT NULL,
      end_date TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'open',
      closed_at TEXT,
      closed_by TEXT
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS currencies (
      code TEXT PRIMARY KEY,
      name TEXT NOT NULL DEFAULT '',
      symbol TEXT NOT NULL,
      exponent INTEGER NOT NULL DEFAULT 2,
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS exchange_rates (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      from_currency TEXT NOT NULL REFERENCES currencies(code),
      to_currency TEXT NOT NULL REFERENCES currencies(code),
      rate TEXT NOT NULL,
      effective_date TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS cost_centers (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      code TEXT NOT NULL,
      name TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1,
      UNIQUE (organization_id, code)
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS accounts (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      code TEXT NOT NULL,
      name TEXT NOT NULL,
      type TEXT NOT NULL,
      sub_type TEXT NOT NULL DEFAULT '',
      parent_id TEXT REFERENCES accounts(id),
      currency TEXT NOT NULL DEFAULT 'YER',
      opening_balance TEXT,
      is_postable INTEGER NOT NULL DEFAULT 1,
      is_active INTEGER NOT NULL DEFAULT 1,
      is_reconciled INTEGER NOT NULL DEFAULT 0,
      cost_center_id TEXT REFERENCES cost_centers(id),
      UNIQUE (organization_id, code)
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS journal_entries (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      number TEXT NOT NULL,
      date TEXT NOT NULL,
      period_id TEXT REFERENCES financial_periods(id),
      branch_id TEXT REFERENCES branches(id),
      reference_type TEXT NOT NULL DEFAULT '',
      reference_id TEXT,
      description TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'draft',
      currency TEXT NOT NULL DEFAULT 'YER',
      exchange_rate TEXT,
      idempotency_key TEXT NOT NULL DEFAULT '',
      reverses_entry_id TEXT REFERENCES journal_entries(id),
      approved_by TEXT,
      posted_by TEXT,
      posted_at TEXT,
      created_by TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      UNIQUE (organization_id, number)
    )
    ''',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_journal_idempotency ON journal_entries(organization_id, idempotency_key) WHERE idempotency_key <> \'\';',
    '''
    CREATE TABLE IF NOT EXISTS journal_lines (
      id TEXT PRIMARY KEY,
      journal_entry_id TEXT NOT NULL REFERENCES journal_entries(id) ON DELETE CASCADE,
      account_id TEXT NOT NULL REFERENCES accounts(id),
      debit TEXT NOT NULL DEFAULT '0.00',
      credit TEXT NOT NULL DEFAULT '0.00',
      debit_base TEXT NOT NULL DEFAULT '0.00',
      credit_base TEXT NOT NULL DEFAULT '0.00',
      currency TEXT NOT NULL DEFAULT 'YER',
      memo TEXT NOT NULL DEFAULT '',
      line_no INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS contacts (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      kind TEXT NOT NULL,
      name TEXT NOT NULL,
      code TEXT NOT NULL DEFAULT '',
      email TEXT NOT NULL DEFAULT '',
      phone TEXT NOT NULL DEFAULT '',
      address TEXT NOT NULL DEFAULT '',
      tax_number TEXT NOT NULL DEFAULT '',
      currency TEXT NOT NULL DEFAULT 'YER',
      opening_balance TEXT,
      credit_limit TEXT,
      payment_terms_days INTEGER NOT NULL DEFAULT 0,
      notes TEXT NOT NULL DEFAULT '',
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_contacts_code ON contacts(organization_id, code) WHERE code <> \'\';',
    '''
    CREATE TABLE IF NOT EXISTS product_categories (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      parent_id TEXT REFERENCES product_categories(id)
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS tax_rates (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      rate TEXT NOT NULL,
      is_inclusive INTEGER NOT NULL DEFAULT 0,
      is_active INTEGER NOT NULL DEFAULT 1,
      jurisdiction TEXT NOT NULL DEFAULT ''
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS products (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      sku TEXT NOT NULL,
      barcode TEXT NOT NULL DEFAULT '',
      name TEXT NOT NULL,
      category_id TEXT REFERENCES product_categories(id),
      brand_id TEXT REFERENCES brands(id),
      unit_id TEXT REFERENCES units(id),
      image_path TEXT,
      unit TEXT NOT NULL DEFAULT 'pcs',
      type TEXT NOT NULL DEFAULT 'goods',
      sale_price TEXT,
      purchase_price TEXT,
      tax_rate_id TEXT REFERENCES tax_rates(id),
      currency TEXT NOT NULL DEFAULT 'YER',
      track_inventory INTEGER NOT NULL DEFAULT 1,
      reorder_level TEXT NOT NULL DEFAULT '5',
      is_active INTEGER NOT NULL DEFAULT 1,
      UNIQUE (organization_id, sku)
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS warehouses (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      branch_id TEXT REFERENCES branches(id),
      name TEXT NOT NULL,
      code TEXT NOT NULL DEFAULT '',
      is_active INTEGER NOT NULL DEFAULT 1,
      UNIQUE (organization_id, code)
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS stock_balances (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      warehouse_id TEXT NOT NULL REFERENCES warehouses(id),
      product_id TEXT NOT NULL REFERENCES products(id),
      quantity TEXT NOT NULL DEFAULT '0',
      average_cost TEXT NOT NULL DEFAULT '0.00',
      UNIQUE (organization_id, warehouse_id, product_id)
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS stock_lots (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      warehouse_id TEXT NOT NULL REFERENCES warehouses(id),
      product_id TEXT NOT NULL REFERENCES products(id),
      received_date TEXT NOT NULL,
      quantity_remaining TEXT NOT NULL,
      unit_cost TEXT NOT NULL,
      reference_id TEXT,
      expiry_date TEXT
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS stock_movements (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      warehouse_id TEXT NOT NULL REFERENCES warehouses(id),
      product_id TEXT NOT NULL REFERENCES products(id),
      movement_type TEXT NOT NULL,
      quantity TEXT NOT NULL,
      unit_cost TEXT NOT NULL,
      total_cost TEXT NOT NULL,
      reference_type TEXT NOT NULL DEFAULT '',
      reference_id TEXT,
      date TEXT NOT NULL,
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS cash_accounts (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      account_id TEXT NOT NULL REFERENCES accounts(id),
      kind TEXT NOT NULL DEFAULT 'cash',
      currency TEXT NOT NULL DEFAULT 'YER',
      account_number TEXT NOT NULL DEFAULT '',
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS documents (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      kind TEXT NOT NULL,
      number TEXT NOT NULL,
      contact_id TEXT NOT NULL REFERENCES contacts(id),
      date TEXT NOT NULL,
      due_date TEXT,
      status TEXT NOT NULL DEFAULT 'draft',
      branch_id TEXT REFERENCES branches(id),
      warehouse_id TEXT REFERENCES warehouses(id),
      currency TEXT NOT NULL DEFAULT 'YER',
      subtotal TEXT NOT NULL DEFAULT '0.00',
      discount_amount TEXT NOT NULL DEFAULT '0.00',
      tax_amount TEXT NOT NULL DEFAULT '0.00',
      total TEXT NOT NULL DEFAULT '0.00',
      amount_paid TEXT NOT NULL DEFAULT '0.00',
      exchange_rate TEXT,
      journal_entry_id TEXT REFERENCES journal_entries(id),
      pos_session_id TEXT,
      notes TEXT NOT NULL DEFAULT '',
      idempotency_key TEXT NOT NULL DEFAULT '',
      created_by TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      UNIQUE (organization_id, kind, number)
    )
    ''',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_document_idempotency ON documents(organization_id, idempotency_key) WHERE idempotency_key <> \'\';',
    '''
    CREATE TABLE IF NOT EXISTS document_lines (
      id TEXT PRIMARY KEY,
      document_id TEXT NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
      line_no INTEGER NOT NULL,
      product_id TEXT REFERENCES products(id),
      description TEXT NOT NULL DEFAULT '',
      quantity TEXT NOT NULL,
      unit_price TEXT NOT NULL,
      discount_percent TEXT NOT NULL DEFAULT '0',
      tax_rate_id TEXT REFERENCES tax_rates(id),
      tax_amount TEXT,
      line_total TEXT,
      account_id TEXT REFERENCES accounts(id)
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS payments (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      kind TEXT NOT NULL,
      contact_id TEXT NOT NULL REFERENCES contacts(id),
      date TEXT NOT NULL,
      amount TEXT NOT NULL,
      currency TEXT NOT NULL DEFAULT 'YER',
      cash_account_id TEXT NOT NULL REFERENCES cash_accounts(id),
      document_id TEXT REFERENCES documents(id),
      journal_entry_id TEXT REFERENCES journal_entries(id),
      reference TEXT NOT NULL DEFAULT '',
      notes TEXT NOT NULL DEFAULT '',
      idempotency_key TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL
    )
    ''',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_payment_idempotency ON payments(organization_id, idempotency_key) WHERE idempotency_key <> \'\';',
    '''
    CREATE TABLE IF NOT EXISTS payment_allocations (
      id TEXT PRIMARY KEY,
      payment_id TEXT NOT NULL REFERENCES payments(id) ON DELETE CASCADE,
      document_id TEXT NOT NULL REFERENCES documents(id),
      amount TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS bank_reconciliations (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      cash_account_id TEXT NOT NULL REFERENCES cash_accounts(id),
      statement_date TEXT NOT NULL,
      statement_balance TEXT NOT NULL,
      ledger_balance TEXT NOT NULL,
      difference TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'in_progress',
      notes TEXT NOT NULL DEFAULT ''
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS expense_categories (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      account_id TEXT NOT NULL REFERENCES accounts(id),
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS employees (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      code TEXT NOT NULL,
      name TEXT NOT NULL,
      email TEXT NOT NULL DEFAULT '',
      phone TEXT NOT NULL DEFAULT '',
      department TEXT NOT NULL DEFAULT '',
      basic_salary TEXT,
      currency TEXT NOT NULL DEFAULT 'YER',
      hire_date TEXT,
      is_active INTEGER NOT NULL DEFAULT 1,
      UNIQUE (organization_id, code)
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS payroll_runs (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      period_name TEXT NOT NULL,
      start_date TEXT NOT NULL,
      end_date TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'draft',
      total_gross TEXT NOT NULL DEFAULT '0.00',
      total_deductions TEXT NOT NULL DEFAULT '0.00',
      total_net TEXT NOT NULL DEFAULT '0.00',
      journal_entry_id TEXT REFERENCES journal_entries(id),
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS payslips (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      payroll_run_id TEXT NOT NULL REFERENCES payroll_runs(id) ON DELETE CASCADE,
      employee_id TEXT NOT NULL REFERENCES employees(id),
      gross TEXT NOT NULL,
      allowances TEXT NOT NULL,
      deductions TEXT NOT NULL,
      net TEXT NOT NULL,
      components_json TEXT NOT NULL DEFAULT '{}'
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS fixed_assets (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      code TEXT NOT NULL,
      name TEXT NOT NULL,
      category TEXT NOT NULL DEFAULT '',
      acquisition_date TEXT NOT NULL,
      acquisition_cost TEXT NOT NULL,
      asset_account_id TEXT NOT NULL REFERENCES accounts(id),
      accumulated_depreciation_account_id TEXT NOT NULL REFERENCES accounts(id),
      depreciation_expense_account_id TEXT NOT NULL REFERENCES accounts(id),
      method TEXT NOT NULL DEFAULT 'straightLine',
      useful_life_months INTEGER NOT NULL DEFAULT 60,
      residual_value TEXT,
      accumulated_depreciation TEXT NOT NULL DEFAULT '0.00',
      status TEXT NOT NULL DEFAULT 'active',
      disposal_date TEXT,
      disposal_proceeds TEXT,
      UNIQUE (organization_id, code)
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS depreciation_schedules (
      id TEXT PRIMARY KEY,
      asset_id TEXT NOT NULL REFERENCES fixed_assets(id) ON DELETE CASCADE,
      period_date TEXT NOT NULL,
      amount TEXT NOT NULL,
      journal_entry_id TEXT REFERENCES journal_entries(id),
      posted INTEGER NOT NULL DEFAULT 0
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS budgets (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      period_start TEXT NOT NULL,
      period_end TEXT NOT NULL,
      account_id TEXT NOT NULL REFERENCES accounts(id),
      branch_id TEXT REFERENCES branches(id),
      amount TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS projects (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      code TEXT NOT NULL,
      name TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'active',
      budget TEXT NOT NULL DEFAULT '0.00'
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS outbox_events (
      event_id TEXT PRIMARY KEY,
      idempotency_key TEXT NOT NULL UNIQUE,
      entity_type TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      operation TEXT NOT NULL,
      payload_json TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'pending',
      attempts INTEGER NOT NULL DEFAULT 0,
      last_error TEXT NOT NULL DEFAULT '',
      server_version TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS sync_conflicts (
      id TEXT PRIMARY KEY,
      event_id TEXT NOT NULL REFERENCES outbox_events(event_id) ON DELETE CASCADE,
      local_payload_json TEXT NOT NULL,
      remote_payload_json TEXT NOT NULL,
      reason TEXT NOT NULL,
      resolution TEXT,
      resolved_at TEXT
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS app_settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )
    ''',
    ...SchemaV3.objects,
    // Indexes
    'CREATE INDEX IF NOT EXISTS idx_journal_entries_org_date ON journal_entries(organization_id, date, status);',
    'CREATE INDEX IF NOT EXISTS idx_journal_entries_ref ON journal_entries(organization_id, reference_type, reference_id);',
    'CREATE INDEX IF NOT EXISTS idx_journal_lines_entry ON journal_lines(journal_entry_id);',
    'CREATE INDEX IF NOT EXISTS idx_journal_lines_account ON journal_lines(account_id, journal_entry_id);',
    'CREATE INDEX IF NOT EXISTS idx_documents_org_date ON documents(organization_id, kind, date, status);',
    'CREATE INDEX IF NOT EXISTS idx_documents_contact ON documents(organization_id, contact_id);',
    'CREATE INDEX IF NOT EXISTS idx_document_lines_doc ON document_lines(document_id);',
    'CREATE INDEX IF NOT EXISTS idx_stock_movements_product ON stock_movements(organization_id, product_id, date);',
    'CREATE INDEX IF NOT EXISTS idx_stock_lots_fifo ON stock_lots(organization_id, warehouse_id, product_id, received_date);',
    'CREATE INDEX IF NOT EXISTS idx_payments_org_date ON payments(organization_id, date);',
    'CREATE INDEX IF NOT EXISTS idx_outbox_status ON outbox_events(status, created_at);',
    'CREATE INDEX IF NOT EXISTS idx_audit_org_date ON audit_logs(organization_id, created_at);',
  ];
}
