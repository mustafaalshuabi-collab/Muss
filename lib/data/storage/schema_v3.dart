/// Additive schema v3 objects for extended business modules.
/// Posted journals, documents and stock movements from v1/v2 are untouched.
abstract final class SchemaV3 {
  /// Column migrations (must run before indexes that reference these columns).
  static const List<String> columnMigrations = <String>[
    'ALTER TABLE products ADD COLUMN brand_id TEXT',
    'ALTER TABLE products ADD COLUMN unit_id TEXT',
    'ALTER TABLE products ADD COLUMN image_path TEXT',
    'ALTER TABLE documents ADD COLUMN pos_session_id TEXT',
  ];

  /// Tables and indexes. Every tenant table carries organization_id.
  static const List<String> objects = <String>[
    '''
    CREATE TABLE IF NOT EXISTS brands (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      code TEXT NOT NULL DEFAULT '',
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS units (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      symbol TEXT NOT NULL DEFAULT '',
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS product_variants (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      sku TEXT NOT NULL DEFAULT '',
      barcode TEXT NOT NULL DEFAULT '',
      sale_price TEXT,
      purchase_price TEXT,
      attributes_json TEXT NOT NULL DEFAULT '{}',
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS stock_transfers (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      number TEXT NOT NULL,
      date TEXT NOT NULL,
      from_warehouse_id TEXT NOT NULL REFERENCES warehouses(id),
      to_warehouse_id TEXT NOT NULL REFERENCES warehouses(id),
      product_id TEXT NOT NULL REFERENCES products(id),
      quantity TEXT NOT NULL,
      unit_cost TEXT NOT NULL DEFAULT '0.00',
      notes TEXT NOT NULL DEFAULT '',
      reference_id TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS stock_adjustments (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      number TEXT NOT NULL,
      date TEXT NOT NULL,
      warehouse_id TEXT NOT NULL REFERENCES warehouses(id),
      product_id TEXT NOT NULL REFERENCES products(id),
      quantity_change TEXT NOT NULL,
      unit_cost TEXT NOT NULL DEFAULT '0.00',
      value_change TEXT NOT NULL DEFAULT '0.00',
      reason TEXT NOT NULL DEFAULT '',
      notes TEXT NOT NULL DEFAULT '',
      journal_entry_id TEXT REFERENCES journal_entries(id),
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS stock_counts (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      number TEXT NOT NULL,
      date TEXT NOT NULL,
      warehouse_id TEXT NOT NULL REFERENCES warehouses(id),
      product_id TEXT NOT NULL REFERENCES products(id),
      system_quantity TEXT NOT NULL DEFAULT '0',
      counted_quantity TEXT NOT NULL DEFAULT '0',
      difference TEXT NOT NULL DEFAULT '0',
      notes TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS pos_sessions (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      branch_id TEXT REFERENCES branches(id),
      cashier_name TEXT NOT NULL DEFAULT '',
      terminal_name TEXT NOT NULL DEFAULT '',
      opening_balance TEXT NOT NULL DEFAULT '0.00',
      expected_cash TEXT NOT NULL DEFAULT '0.00',
      counted_cash TEXT NOT NULL DEFAULT '0.00',
      difference TEXT NOT NULL DEFAULT '0.00',
      status TEXT NOT NULL DEFAULT 'open',
      opened_at TEXT NOT NULL,
      closed_at TEXT,
      notes TEXT NOT NULL DEFAULT ''
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS pos_devices (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      branch_id TEXT REFERENCES branches(id),
      name TEXT NOT NULL,
      code TEXT NOT NULL DEFAULT '',
      printer_name TEXT NOT NULL DEFAULT '',
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS financial_transfers (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      number TEXT NOT NULL,
      date TEXT NOT NULL,
      from_cash_account_id TEXT NOT NULL REFERENCES cash_accounts(id),
      to_cash_account_id TEXT NOT NULL REFERENCES cash_accounts(id),
      amount TEXT NOT NULL,
      currency TEXT NOT NULL DEFAULT 'YER',
      description TEXT NOT NULL DEFAULT '',
      journal_entry_id TEXT REFERENCES journal_entries(id),
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS payment_methods (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      kind TEXT NOT NULL DEFAULT 'cash',
      cash_account_id TEXT REFERENCES cash_accounts(id),
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS custom_fields (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      module TEXT NOT NULL,
      name TEXT NOT NULL,
      field_type TEXT NOT NULL DEFAULT 'text',
      options TEXT NOT NULL DEFAULT '',
      is_required INTEGER NOT NULL DEFAULT 0,
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS departments (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      code TEXT NOT NULL DEFAULT '',
      manager_name TEXT NOT NULL DEFAULT '',
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS hr_contracts (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      employee_id TEXT NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
      contract_number TEXT NOT NULL,
      start_date TEXT NOT NULL,
      end_date TEXT,
      salary TEXT NOT NULL DEFAULT '0.00',
      currency TEXT NOT NULL DEFAULT 'YER',
      status TEXT NOT NULL DEFAULT 'active',
      notes TEXT NOT NULL DEFAULT ''
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS attendance_records (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      employee_id TEXT NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
      date TEXT NOT NULL,
      check_in TEXT NOT NULL DEFAULT '',
      check_out TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'present',
      notes TEXT NOT NULL DEFAULT ''
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS leave_requests (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      employee_id TEXT NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
      leave_type TEXT NOT NULL DEFAULT 'annual',
      start_date TEXT NOT NULL,
      end_date TEXT NOT NULL,
      days TEXT NOT NULL DEFAULT '1',
      status TEXT NOT NULL DEFAULT 'pending',
      reason TEXT NOT NULL DEFAULT ''
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS employee_loans (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      employee_id TEXT NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
      date TEXT NOT NULL,
      amount TEXT NOT NULL DEFAULT '0.00',
      monthly_deduction TEXT NOT NULL DEFAULT '0.00',
      remaining TEXT NOT NULL DEFAULT '0.00',
      status TEXT NOT NULL DEFAULT 'active',
      notes TEXT NOT NULL DEFAULT ''
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS employee_advances (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      employee_id TEXT NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
      date TEXT NOT NULL,
      amount TEXT NOT NULL DEFAULT '0.00',
      remaining TEXT NOT NULL DEFAULT '0.00',
      status TEXT NOT NULL DEFAULT 'active',
      notes TEXT NOT NULL DEFAULT ''
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS branch_transfers (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      number TEXT NOT NULL,
      date TEXT NOT NULL,
      from_branch_id TEXT NOT NULL REFERENCES branches(id),
      to_branch_id TEXT NOT NULL REFERENCES branches(id),
      amount TEXT NOT NULL DEFAULT '0.00',
      description TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'completed'
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS login_history (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      user_id TEXT NOT NULL DEFAULT '',
      email TEXT NOT NULL DEFAULT '',
      success INTEGER NOT NULL DEFAULT 1,
      device_info TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS shared_templates (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      category TEXT NOT NULL,
      name TEXT NOT NULL,
      content TEXT NOT NULL DEFAULT '',
      is_default INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS goods_receipts (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      number TEXT NOT NULL,
      date TEXT NOT NULL,
      supplier_id TEXT NOT NULL REFERENCES contacts(id),
      warehouse_id TEXT NOT NULL REFERENCES warehouses(id),
      product_id TEXT NOT NULL REFERENCES products(id),
      quantity TEXT NOT NULL,
      unit_cost TEXT NOT NULL DEFAULT '0.00',
      notes TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'received',
      journal_entry_id TEXT REFERENCES journal_entries(id),
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS opening_balances (
      id TEXT PRIMARY KEY,
      organization_id TEXT NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
      account_id TEXT NOT NULL REFERENCES accounts(id),
      period_id TEXT REFERENCES financial_periods(id),
      debit TEXT NOT NULL DEFAULT '0.00',
      credit TEXT NOT NULL DEFAULT '0.00',
      journal_entry_id TEXT REFERENCES journal_entries(id),
      updated_at TEXT NOT NULL,
      UNIQUE (organization_id, account_id, period_id)
    )
    ''',
    // Every added table above backs a concrete persisted workflow in the UI.
    'CREATE INDEX IF NOT EXISTS idx_products_brand ON products(organization_id, brand_id);',
    'CREATE INDEX IF NOT EXISTS idx_product_variants_product ON product_variants(organization_id, product_id);',
    'CREATE INDEX IF NOT EXISTS idx_stock_transfers_org_date ON stock_transfers(organization_id, date);',
    'CREATE INDEX IF NOT EXISTS idx_stock_adjustments_org_date ON stock_adjustments(organization_id, date);',
    'CREATE INDEX IF NOT EXISTS idx_pos_sessions_org_status ON pos_sessions(organization_id, status, opened_at);',
    'CREATE INDEX IF NOT EXISTS idx_financial_transfers_org_date ON financial_transfers(organization_id, date);',
    'CREATE INDEX IF NOT EXISTS idx_hr_contracts_employee ON hr_contracts(organization_id, employee_id);',
    'CREATE INDEX IF NOT EXISTS idx_attendance_employee_date ON attendance_records(organization_id, employee_id, date);',
    'CREATE INDEX IF NOT EXISTS idx_leave_requests_employee ON leave_requests(organization_id, employee_id);',
    'CREATE INDEX IF NOT EXISTS idx_login_history_org_date ON login_history(organization_id, created_at);',
    'CREATE INDEX IF NOT EXISTS idx_goods_receipts_org_date ON goods_receipts(organization_id, date);',
    'CREATE INDEX IF NOT EXISTS idx_shared_templates_category ON shared_templates(organization_id, category);',
  ];
}
