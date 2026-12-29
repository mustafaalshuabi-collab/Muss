// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

/// Hand-authored Arabic RTL and English LTR catalog. Arabic copy is written
/// natively (not literal translation of English UI labels) and paired with
/// `Directionality` and locale-aware number/currency formatting.
abstract final class AppLocalizations {
  static const Locale arabic = Locale('ar');
  static const Locale english = Locale('en');
  static const List<Locale> supported = <Locale>[arabic, english];

  static bool isArabic(Locale locale) => locale.languageCode == 'ar';

  static AppStrings of(BuildContext context) {
    final Locale locale = Localizations.localeOf(context);
    return AppStrings(isArabic(locale) ? 'ar' : 'en');
  }
}

class AppStrings {
  const AppStrings(this.languageCode);

  final String languageCode;

  bool get isArabic => languageCode == 'ar';

  String get appName => isArabic ? 'مُسّ' : 'MUSS';
  String get tagline => isArabic
      ? 'نظام محاسبة وإدارة الأعمال'
      : 'Accounting & Business Management';
  String get dashboard => isArabic ? 'لوحة التحكم' : 'Dashboard';
  String get accounts => isArabic ? 'دليل الحسابات' : 'Chart of Accounts';
  String get journal => isArabic ? 'القيود اليومية' : 'Journal Entries';
  String get sales => isArabic ? 'المبيعات' : 'Sales';
  String get purchases => isArabic ? 'المشتريات' : 'Purchases';
  String get inventory => isArabic ? 'المخزون' : 'Inventory';
  String get contacts => isArabic ? 'العملاء والموردون' : 'Contacts';
  String get cash => isArabic ? 'النقدية والبنوك' : 'Cash & Banking';
  String get reports => isArabic ? 'التقارير' : 'Reports';
  String get payroll => isArabic ? 'الرواتب' : 'Payroll';
  String get assets => isArabic ? 'الأصول الثابتة' : 'Fixed Assets';
  String get settings => isArabic ? 'الإعدادات' : 'Settings';
  String get more => isArabic ? 'المزيد' : 'More';
  String get overview => isArabic ? 'نظرة عامة' : 'Overview';
  String get operations => isArabic ? 'العمليات' : 'Operations';
  String get finance => isArabic ? 'المالية' : 'Finance';
  String get system => isArabic ? 'النظام' : 'System';

  String get totalRevenue => isArabic ? 'إجمالي الإيرادات' : 'Total Revenue';
  String get totalExpenses => isArabic ? 'إجمالي المصروفات' : 'Total Expenses';
  String get netIncome => isArabic ? 'صافي الربح' : 'Net Income';
  String get totalAssets => isArabic ? 'إجمالي الأصول' : 'Total Assets';
  String get cashBalance =>
      isArabic ? 'رصيد النقدية والبنوك' : 'Cash & Bank Balance';
  String get receivables => isArabic ? 'الذمم المدينة' : 'Accounts Receivable';
  String get payables => isArabic ? 'الذمم الدائنة' : 'Accounts Payable';
  String get inventoryValue => isArabic ? 'قيمة المخزون' : 'Inventory Value';
  String get postedJournals => isArabic ? 'القيود المرحّلة' : 'Posted Journals';
  String get openDocuments =>
      isArabic ? 'المستندات المفتوحة' : 'Open Documents';
  String get noDataYet => isArabic ? 'لا توجد بيانات بعد' : 'No data yet';
  String get noDataHint => isArabic
      ? 'ابدأ بإنشاء قيد يومية أو فاتورة لعرض الأرقام هنا.'
      : 'Post a journal entry or create an invoice to see figures here.';
  String get loading => isArabic ? 'جارٍ التحميل…' : 'Loading…';
  String get error => isArabic ? 'حدث خطأ' : 'Error';
  String get retry => isArabic ? 'إعادة المحاولة' : 'Retry';
  String get save => isArabic ? 'حفظ' : 'Save';
  String get cancel => isArabic ? 'إلغاء' : 'Cancel';
  String get add => isArabic ? 'إضافة' : 'Add';
  String get delete => isArabic ? 'حذف' : 'Delete';
  String get edit => isArabic ? 'تعديل' : 'Edit';
  String get close => isArabic ? 'إغلاق' : 'Close';
  String get create => isArabic ? 'إنشاء' : 'Create';
  String get confirm => isArabic ? 'تأكيد' : 'Confirm';
  String get search => isArabic ? 'بحث' : 'Search';
  String get name => isArabic ? 'الاسم' : 'Name';
  String get code => isArabic ? 'الرمز' : 'Code';
  String get type => isArabic ? 'النوع' : 'Type';
  String get status => isArabic ? 'الحالة' : 'Status';
  String get date => isArabic ? 'التاريخ' : 'Date';
  String get amount => isArabic ? 'المبلغ' : 'Amount';
  String get total => isArabic ? 'الإجمالي' : 'Total';
  String get debit => isArabic ? 'مدين' : 'Debit';
  String get credit => isArabic ? 'دائن' : 'Credit';
  String get balance => isArabic ? 'الرصيد' : 'Balance';
  String get description => isArabic ? 'الوصف' : 'Description';
  String get currency => isArabic ? 'العملة' : 'Currency';
  String get account => isArabic ? 'الحساب' : 'Account';
  String get accountsPlural => isArabic ? 'الحسابات' : 'Accounts';
  String get period => isArabic ? 'الفترة' : 'Period';
  String get from => isArabic ? 'من' : 'From';
  String get to => isArabic ? 'إلى' : 'To';
  String get reversal => isArabic ? 'عكس القيد' : 'Reverse Entry';
  String get reversalConfirm => isArabic
      ? 'سيتم إنشاء قيد عكسي وربطه بالقيد الأصلي. لا يمكن تعديل القيد المرحّل.'
      : 'A linked reversing entry will be posted. Posted entries cannot be edited.';
  String get trialBalance => isArabic ? 'ميزان المراجعة' : 'Trial Balance';
  String get incomeStatement => isArabic ? 'قائمة الدخل' : 'Income Statement';
  String get balanceSheet => isArabic ? 'الميزانية العمومية' : 'Balance Sheet';
  String get cashFlow =>
      isArabic ? 'قائمة التدفقات النقدية' : 'Cash Flow Statement';
  String get generalLedger =>
      isArabic ? 'دفتر الأستاذ العام' : 'General Ledger';
  String get financialRatios => isArabic ? 'النسب المالية' : 'Financial Ratios';
  String get exportCsv => isArabic ? 'تصدير CSV' : 'Export CSV';
  String get exportPdf => isArabic ? 'تصدير PDF' : 'Export PDF';
  String get exportExcel => isArabic ? 'تصدير Excel' : 'Export Excel';
  String get print => isArabic ? 'طباعة' : 'Print';
  String get balanced => isArabic ? 'متوازن' : 'Balanced';
  String get unbalanced => isArabic ? 'غير متوازن' : 'Unbalanced';
  String get active => isArabic ? 'نشط' : 'Active';
  String get closed => isArabic ? 'مغلق' : 'Closed';
  String get posted => isArabic ? 'مرحّل' : 'Posted';
  String get reversed => isArabic ? 'معكوس' : 'Reversed';
  String get draft => isArabic ? 'مسودة' : 'Draft';
  String get confirmed => isArabic ? 'مؤكد' : 'Confirmed';
  String get paid => isArabic ? 'مدفوع' : 'Paid';
  String get darkMode => isArabic ? 'الوضع الداكن' : 'Dark mode';
  String get language => isArabic ? 'اللغة' : 'Language';
  String get arabic => isArabic ? 'العربية' : 'Arabic';
  String get english => isArabic ? 'الإنجليزية' : 'English';
  String get backup => isArabic ? 'نسخة احتياطية' : 'Backup';
  String get restore => isArabic ? 'استعادة' : 'Restore';
  String get syncQueue => isArabic ? 'قائمة المزامنة' : 'Sync Queue';
  String get syncNow => isArabic ? 'مزامنة الآن' : 'Sync Now';
  String get auditLog => isArabic ? 'سجل التدقيق' : 'Audit Log';
  String get usersPermissions =>
      isArabic ? 'المستخدمون والصلاحيات' : 'Users & Permissions';
  String get periods => isArabic ? 'الفترات المالية' : 'Financial Periods';
  String get organization => isArabic ? 'المنشأة' : 'Organization';
  String get createOrganization =>
      isArabic ? 'إنشاء منشأة' : 'Create Organization';
  String get initialSetup => isArabic ? 'الإعداد الأولي' : 'Initial Setup';
  String get initialSetupHint => isArabic
      ? 'أنشئ منشأتك الأولى للبدء بالعمل دون اتصال بالإنترنت. يُنشأ دليل الحسابات القياسي والفترة المالية تلقائيًا.'
      : 'Create your first organization to work offline. A standard chart of accounts and open fiscal period are created automatically.';
  String get taxRate => isArabic ? 'نسبة الضريبة' : 'Tax Rate';
  String get quantity => isArabic ? 'الكمية' : 'Quantity';
  String get unitPrice => isArabic ? 'سعر الوحدة' : 'Unit Price';
  String get customer => isArabic ? 'العميل' : 'Customer';
  String get supplier => isArabic ? 'المورد' : 'Supplier';
  String get invoice => isArabic ? 'فاتورة مبيعات' : 'Sales Invoice';
  String get bill => isArabic ? 'فاتورة شراء' : 'Purchase Bill';
  String get creditNote => isArabic ? 'إشعار دائن' : 'Credit Note';
  String get debitNote => isArabic ? 'إشعار مدين' : 'Debit Note';
  String get receipt => isArabic ? 'سند قبض' : 'Receipt';
  String get payment => isArabic ? 'سند صرف' : 'Payment';
  String get product => isArabic ? 'المنتج' : 'Product';
  String get warehouse => isArabic ? 'المستودع' : 'Warehouse';
  String get employee => isArabic ? 'الموظف' : 'Employee';
  String get grossPay => isArabic ? 'الأجر الإجمالي' : 'Gross Pay';
  String get netPay => isArabic ? 'صافي الأجر' : 'Net Pay';
  String get depreciation => isArabic ? 'الإهلاك' : 'Depreciation';
  String get bookValue => isArabic ? 'القيمة الدفترية' : 'Book Value';
  String get addLine => isArabic ? 'إضافة سطر' : 'Add Line';
  String get journalLines => isArabic ? 'بنود القيد' : 'Journal Lines';
  String get newJournal => isArabic ? 'قيد جديد' : 'New Journal';
  String get viewDetails => isArabic ? 'عرض التفاصيل' : 'View Details';
  String get noPermission => isArabic
      ? 'لا تملك صلاحية هذا القسم'
      : 'You do not have access to this section';
  String get signOut => isArabic ? 'تسجيل الخروج' : 'Sign Out';
  String get currentUser => isArabic ? 'المستخدم الحالي' : 'Current User';
  String get role => isArabic ? 'الدور' : 'Role';
  String get offlineReady =>
      isArabic ? 'جاهز للعمل دون اتصال' : 'Offline-ready';
  String get cloudSync => isArabic ? 'مزامنة سحابية' : 'Cloud Sync';
  String get notConfigured => isArabic ? 'غير مُعدّ' : 'Not configured';
  String get connected => isArabic ? 'متصل' : 'Connected';
  String get conflict => isArabic ? 'تعارض' : 'Conflict';
  String get failed => isArabic ? 'فشل' : 'Failed';
  String get pending => isArabic ? 'قيد الانتظار' : 'Pending';
  String get synced => isArabic ? 'تمت المزامنة' : 'Synced';
  String get accountCodeExists =>
      isArabic ? 'رمز الحساب مستخدم مسبقًا' : 'Account code already exists';
  String get selectAccount => isArabic ? 'اختر الحساب' : 'Select account';
  String get exchangeRate => isArabic ? 'سعر الصرف' : 'Exchange Rate';
  String get notes => isArabic ? 'ملاحظات' : 'Notes';
  String get reference => isArabic ? 'المرجع' : 'Reference';
  String get allocation => isArabic ? 'التخصيص' : 'Allocation';
  String get outstanding => isArabic ? 'المتبقي' : 'Outstanding';
  String get importBackupWarning => isArabic
      ? 'ستُستبدل البيانات المحلية الحالية بالكامل بعد التحقق من سلامة الملف.'
      : 'Current local data will be completely replaced after the file integrity check.';
  String get phone => isArabic ? 'الهاتف' : 'Phone';
  String get stockIn => isArabic ? 'إضافة رصيد افتتاحي' : 'Opening Stock';
  String get stockMovements => isArabic ? 'حركات المخزون' : 'Stock Movements';
  String get runPayroll => isArabic ? 'تشغيل الرواتب' : 'Run Payroll';
  String get payrollConfirm => isArabic
      ? 'سيتم احتساب الرواتب وترحيل القيود المحاسبية لجميع الموظفين النشطين. هل تريد المتابعة؟'
      : 'Payslips and balanced accounting journals will be posted for all active employees. Continue?';
  String get department => isArabic ? 'القسم' : 'Department';
  String get acquisitionCost =>
      isArabic ? 'تكلفة الاقتناء' : 'Acquisition Cost';
  String get usefulLifeMonths =>
      isArabic ? 'العمر الإنتاجي (أشهر)' : 'Useful Life (Months)';
  String get dispose => isArabic ? 'استبعاد الأصل' : 'Dispose Asset';
  String get reportList => isArabic ? 'قائمة التقارير' : 'Report Catalog';
  String get reportType => isArabic ? 'نوع التقرير' : 'Report Type';
  String get reportFilters => isArabic ? 'عوامل التصفية' : 'Report Filters';
  String get grossProfit => isArabic ? 'مجمل الربح' : 'Gross Profit';
  String get costOfSales => isArabic ? 'تكلفة المبيعات' : 'Cost of Sales';
  String get operatingActivities =>
      isArabic ? 'الأنشطة التشغيلية' : 'Operating Activities';
  String get investingActivities =>
      isArabic ? 'الأنشطة الاستثمارية' : 'Investing Activities';
  String get financingActivities =>
      isArabic ? 'الأنشطة التمويلية' : 'Financing Activities';
  String get closingCash => isArabic ? 'رصيد النقدية الختامي' : 'Closing Cash';
  String get totalLiabilities =>
      isArabic ? 'إجمالي الخصوم' : 'Total Liabilities';
  String get totalEquity => isArabic ? 'إجمالي حقوق الملكية' : 'Total Equity';
  String get liabilitiesAndEquity =>
      isArabic ? 'إجمالي الخصوم وحقوق الملكية' : 'Liabilities & Equity';
  String get currentRatio => isArabic ? 'نسبة التداول' : 'Current Ratio';
  String get debtToEquity =>
      isArabic ? 'نسبة الدين إلى حقوق الملكية' : 'Debt to Equity';
  String get grossMargin => isArabic ? 'هامش مجمل الربح' : 'Gross Margin';
  String get netMargin => isArabic ? 'هامش صافي الربح' : 'Net Margin';
  String get returnOnAssets =>
      isArabic ? 'العائد على الأصول' : 'Return on Assets';
  String get noReportData => isArabic
      ? 'لا توجد قيود مرحّلة ضمن نطاق هذا التقرير'
      : 'No posted entries match this report filter';
  String get confirmRestore => isArabic
      ? 'ستُستبدل جميع البيانات المحلية بنسخة احتياطية تم التحقق من سلامتها. هل تريد المتابعة؟'
      : 'All local data will be replaced with the verified backup. Continue?';
  String get taxRates => isArabic ? 'نسب الضريبة' : 'Tax Rates';
  String get users => isArabic ? 'المستخدمون' : 'Users';
  String get openPeriod => isArabic ? 'فتح الفترة' : 'Open Period';
  String get closePeriod => isArabic ? 'إغلاق الفترة' : 'Close Period';
  String get organizations => isArabic ? 'المنشآت' : 'Organizations';
  String get switchOrganization =>
      isArabic ? 'تبديل المنشأة' : 'Switch Organization';
  String get resolveConflict => isArabic ? 'مراجعة التعارض' : 'Review Conflict';
  String get noConflicts => isArabic ? 'لا توجد تعارضات' : 'No conflicts';
  String get lastError => isArabic ? 'آخر خطأ' : 'Last Error';
  String get exportBackup => isArabic ? 'تصدير نسخة احتياطية' : 'Export Backup';
  String get importBackup =>
      isArabic ? 'استيراد نسخة احتياطية' : 'Import Backup';
  String get accountType => isArabic ? 'نوع الحساب' : 'Account Type';
  String get allAccounts => isArabic ? 'جميع الحسابات' : 'All Accounts';
  String get fromDate => isArabic ? 'من تاريخ' : 'From Date';
  String get toDate => isArabic ? 'إلى تاريخ' : 'To Date';
  String get lightMode => isArabic ? 'الوضع الفاتح' : 'Light mode';
  String get inclusive => isArabic ? 'شامل' : 'Inclusive';
  String get exclusive => isArabic ? 'غير شامل' : 'Exclusive';
  String get saveDraft => isArabic ? 'حفظ كمسودة' : 'Save Draft';
  String get approve => isArabic ? 'اعتماد' : 'Approve';
  String get post => isArabic ? 'ترحيل' : 'Post';
  String get approved => isArabic ? 'معتمد' : 'Approved';
  String get budgets => isArabic ? 'الموازنات' : 'Budgets';
  String get budget => isArabic ? 'الموازنة' : 'Budget';
  String get newBudget => isArabic ? 'موازنة جديدة' : 'New Budget';
  String get budgetHint => isArabic
      ? 'أنشئ موازنة لحساب وفترة لمقارنة المخطط مع الحركة المرحّلة.'
      : 'Create an account budget for a period to compare plan with posted movement.';
  String get actual => isArabic ? 'الفعلي' : 'Actual';
  String get variance => isArabic ? 'الفرق' : 'Variance';
  String get branches => isArabic ? 'الفروع' : 'Branches';
  String get branch => isArabic ? 'الفرع' : 'Branch';
  String get allBranches => isArabic ? 'جميع الفروع' : 'All Branches';
  String get exchangeRates => isArabic ? 'أسعار الصرف' : 'Exchange Rates';
  String get effectiveDate => isArabic ? 'تاريخ السريان' : 'Effective Date';
  String get addBranch => isArabic ? 'إضافة فرع' : 'Add Branch';
  String get addExchangeRate => isArabic ? 'إضافة سعر صرف' : 'Add Rate';
  String get addUser => isArabic ? 'إضافة مستخدم' : 'Add User';
  String get email => isArabic ? 'البريد الإلكتروني' : 'Email';
  String get password => isArabic ? 'كلمة المرور' : 'Password';
  String get rate => isArabic ? 'المعدل' : 'Rate';
  String get signIn => isArabic ? 'تسجيل الدخول' : 'Sign In';
  String get loginHint => isArabic
      ? 'أدخل بيانات حسابك للمتابعة'
      : 'Enter your account credentials to continue';
  String get invalidCredentials => isArabic
      ? 'البريد الإلكتروني أو كلمة المرور غير صحيحة'
      : 'Invalid email or password';
  String get adminName => isArabic ? 'اسم المسؤول' : 'Administrator Name';
  String get baseCurrency => isArabic ? 'العملة الأساسية' : 'Base Currency';

  // Navigation & modules
  String get pointOfSale => isArabic ? 'نقطة البيع' : 'Point of Sale';
  String get customers => isArabic ? 'العملاء' : 'Customers';
  String get suppliers => isArabic ? 'الموردون' : 'Suppliers';
  String get warehouses => isArabic ? 'المستودعات' : 'Warehouses';
  String get expensesAndRevenue =>
      isArabic ? 'المصروفات والإيرادات' : 'Expenses & Revenue';
  String get accounting => isArabic ? 'المحاسبة' : 'Accounting';
  String get accountingOverview =>
      isArabic ? 'نظرة المحاسبة' : 'Accounting Overview';
  String get financialReports =>
      isArabic ? 'التقارير المالية' : 'Financial Reports';
  String get employees => isArabic ? 'الموظفون' : 'Employees';
  String get costCenters => isArabic ? 'مراكز التكلفة' : 'Cost Centers';
  String get helpSupport => isArabic ? 'المساعدة والدعم' : 'Help & Support';
  String get cashAndBanks =>
      isArabic ? 'النقدية والبنوك' : 'Cash & Banks';
  String get chartOfAccounts => isArabic ? 'دليل الحسابات' : 'Chart of Accounts';
  String get journalEntries => isArabic ? 'القيود اليومية' : 'Journal Entries';
  String get groupOverview => isArabic ? 'نظرة عامة' : 'Overview';
  String get groupSalesCustomers =>
      isArabic ? 'المبيعات والعملاء' : 'Sales & Customers';
  String get groupPurchasesSuppliers =>
      isArabic ? 'المشتريات والموردون' : 'Purchases & Suppliers';
  String get groupInventory => isArabic ? 'المخزون والمستودعات' : 'Inventory';
  String get groupFinance =>
      isArabic ? 'المالية والخزينة' : 'Finance & Treasury';
  String get groupAccounting => isArabic ? 'المحاسبة والتقارير' : 'Accounting';
  String get groupPeopleAssets =>
      isArabic ? 'الموارد والأصول' : 'People & Assets';
  String get groupAdministration =>
      isArabic ? 'الإدارة والنظام' : 'Administration';

  // Dashboard shell & header
  String get dashboardSubtitle => isArabic
      ? 'نظرة شاملة على أداء منشأتك المالي'
      : 'A complete view of your financial performance';
  String get financialPeriod => isArabic ? 'الفترة المالية' : 'Financial Period';
  String get thisMonth => isArabic ? 'هذا الشهر' : 'This Month';
  String get last30Days => isArabic ? 'آخر 30 يومًا' : 'Last 30 Days';
  String get thisQuarter => isArabic ? 'هذا الربع' : 'This Quarter';
  String get thisYear => isArabic ? 'هذه السنة' : 'This Year';
  String get weekly => isArabic ? 'أسبوعي' : 'Weekly';
  String get monthly => isArabic ? 'شهري' : 'Monthly';
  String get quarterly => isArabic ? 'ربع سنوي' : 'Quarterly';
  String get yearly => isArabic ? 'سنوي' : 'Yearly';
  String get analytics => isArabic ? 'التحليلات المالية' : 'Financial Analytics';
  String get analyticsSubtitle => isArabic
      ? 'مؤشرات الأداء والاتجاهات من القيود المرحّلة'
      : 'Performance indicators and trends from posted entries';
  String get quickAccess => isArabic ? 'الوصول السريع' : 'Quick Access';
  String get quickActions => isArabic ? 'إجراءات سريعة' : 'Quick Actions';
  String get notifications => isArabic ? 'الإشعارات' : 'Notifications';
  String get markAllRead => isArabic ? 'تحديد الكل كمقروء' : 'Mark all read';
  String get noNotifications =>
      isArabic ? 'لا توجد إشعارات جديدة' : 'No new notifications';
  String get globalSearch => isArabic ? 'بحث شامل' : 'Global Search';
  String get searchHint => isArabic
      ? 'ابحث عن فواتير، عملاء، منتجات، حسابات…'
      : 'Search invoices, customers, products, accounts…';
  String get searchResults => isArabic ? 'نتائج البحث' : 'Search Results';
  String get noSearchResults =>
      isArabic ? 'لا توجد نتائج مطابقة' : 'No matching results';
  String get searchTypeToStart =>
      isArabic ? 'اكتب حرفين على الأقل للبحث' : 'Type at least 2 characters';
  String get company => isArabic ? 'المنشأة' : 'Company';
  String get refresh => isArabic ? 'تحديث' : 'Refresh';
  String get collapseSidebar =>
      isArabic ? 'طي القائمة الجانبية' : 'Collapse sidebar';
  String get expandSidebar =>
      isArabic ? 'توسيع القائمة الجانبية' : 'Expand sidebar';
  String get profile => isArabic ? 'الملف الشخصي' : 'Profile';
  String get preferences => isArabic ? 'التفضيلات' : 'Preferences';
  String get selectedBranch => isArabic ? 'الفرع' : 'Branch';

  // KPI labels & trends
  String get totalSales => isArabic ? 'إجمالي المبيعات' : 'Total Sales';
  String get totalPurchases => isArabic ? 'إجمالي المشتريات' : 'Total Purchases';
  String get totalRevenueLabel =>
      isArabic ? 'إجمالي الإيرادات' : 'Total Revenue';
  String get totalExpensesLabel =>
      isArabic ? 'إجمالي المصروفات' : 'Total Expenses';
  String get netProfitLoss =>
      isArabic ? 'صافي الربح / الخسارة' : 'Net Profit / Loss';
  String get vsPrevious => isArabic ? 'مقارنة بالفترة السابقة' : 'vs previous period';
  String get noPreviousData => isArabic ? 'لا توجد فترة مقارنة' : 'No prior data';
  String get newLabel => isArabic ? 'جديد' : 'New';
  String get trendUp => isArabic ? 'ارتفاع' : 'Up';
  String get trendDown => isArabic ? 'انخفاض' : 'Down';
  String get trendFlat => isArabic ? 'ثابت' : 'Flat';
  String get netWorkingCapital =>
      isArabic ? 'رأس المال العامل' : 'Net Working Capital';
  String get outstandingCustomerBalances => isArabic
      ? 'أرصدة العملاء المستحقة'
      : 'Outstanding Customer Balances';
  String get outstandingSupplierBalances => isArabic
      ? 'أرصدة الموردين المستحقة'
      : 'Outstanding Supplier Balances';
  String get cashPosition => isArabic ? 'المركز النقدي' : 'Cash Position';
  String get currentPeriodProfit =>
      isArabic ? 'ربح الفترة الحالية' : 'Current Period Profit';
  String get trialBalanceStatus =>
      isArabic ? 'حالة ميزان المراجعة' : 'Trial Balance Status';
  String get differenceLabel => isArabic ? 'الفرق' : 'Difference';
  String get accountingInsights =>
      isArabic ? 'الرؤى المحاسبية' : 'Accounting Insights';
  String get smartAlerts => isArabic ? 'التنبيهات الذكية' : 'Smart Alerts';
  String get allClear => isArabic
      ? 'كل الأمور تحت السيطرة، لا توجد تنبيهات تتطلب إجراءً.'
      : 'All clear. No alerts require attention.';
  String get alertOverdueInvoices => isArabic
      ? 'فواتير مبيعات متأخرة'
      : 'Overdue sales invoices';
  String get alertUpcomingDeadlines => isArabic
      ? 'مواعيد استحقاق قريبة'
      : 'Upcoming payment deadlines';
  String get alertLowStock => isArabic ? 'مخزون منخفض' : 'Low stock items';
  String get alertNegativeStock =>
      isArabic ? 'مخزون سالب' : 'Negative stock items';
  String get alertUnpaidSupplierBills => isArabic
      ? 'فواتير موردين غير مسددة'
      : 'Unpaid supplier bills';
  String get alertPendingJournals => isArabic
      ? 'قيود في انتظار الاعتماد أو الترحيل'
      : 'Pending journal entries';
  String get alertUnbalancedJournals => isArabic
      ? 'قيود مرحّلة غير متوازنة'
      : 'Unbalanced posted journals';
  String get alertExpiringProducts =>
      isArabic ? 'منتجات قاربت على الانتهاء' : 'Expiring products';
  String get alertUnreconciledBank => isArabic
      ? 'تسويات بنكية غير مكتملة'
      : 'Unreconciled bank transactions';
  String get alertPeriodClosing => isArabic
      ? 'تذكير بإغلاق الفترة المالية'
      : 'Financial period closing reminder';
  String get alertCountSuffix => isArabic ? 'عنصر' : 'items';
  String get alertPeriodEndingSoon => isArabic
      ? 'فترات مالية مفتوحة تقترب من نهايتها أو تجاوزتها'
      : 'Open periods nearing or past their end date';
  String get alertTapHint =>
      isArabic ? 'اضغط للانتقال إلى القسم المختص' : 'Tap to open the relevant module';

  // Quick actions & workflows
  String get newSalesInvoice =>
      isArabic ? 'فاتورة مبيعات جديدة' : 'New Sales Invoice';
  String get newPurchaseInvoice =>
      isArabic ? 'فاتورة مشتريات جديدة' : 'New Purchase Invoice';
  String get newCustomer => isArabic ? 'عميل جديد' : 'New Customer';
  String get newSupplier => isArabic ? 'مورد جديد' : 'New Supplier';
  String get receivePayment => isArabic ? 'تحصيل دفعة' : 'Receive Payment';
  String get makePayment => isArabic ? 'سداد دفعة' : 'Make Payment';
  String get newJournalEntry =>
      isArabic ? 'قيد يومية جديد' : 'New Journal Entry';
  String get addExpense => isArabic ? 'تسجيل مصروف' : 'Add Expense';
  String get addProduct => isArabic ? 'إضافة منتج' : 'Add Product';
  String get stockTransfer => isArabic ? 'تحويل مخزون' : 'Stock Transfer';
  String get expenseCategory =>
      isArabic ? 'فئة المصروف / الحساب' : 'Expense Category / Account';
  String get expenseAmount => isArabic ? 'مبلغ المصروف' : 'Expense Amount';
  String get expenseDescription =>
      isArabic ? 'وصف المصروف' : 'Expense Description';
  String get selectContact =>
      isArabic ? 'اختر جهة الاتصال' : 'Select Contact';
  String get optionalInvoice =>
      isArabic ? 'فاتورة (اختياري)' : 'Invoice (optional)';
  String get withoutInvoice =>
      isArabic ? 'بدون ربط بفاتورة' : 'No linked invoice';
  String get selectCashAccount =>
      isArabic ? 'حساب النقدية / البنك' : 'Cash / Bank Account';
  String get addWarehouse => isArabic ? 'إضافة مستودع' : 'Add Warehouse';
  String get warehouseName => isArabic ? 'اسم المستودع' : 'Warehouse Name';
  String get warehouseCode => isArabic ? 'رمز المستودع' : 'Warehouse Code';
  String get fromWarehouse => isArabic ? 'من مستودع' : 'From Warehouse';
  String get toWarehouse => isArabic ? 'إلى مستودع' : 'To Warehouse';
  String get transferQuantity =>
      isArabic ? 'كمية التحويل' : 'Transfer Quantity';
  String get availableQuantity =>
      isArabic ? 'الكمية المتاحة' : 'Available Quantity';
  String get addEmployee => isArabic ? 'إضافة موظف' : 'Add Employee';
  String get employeeName => isArabic ? 'اسم الموظف' : 'Employee Name';
  String get employeeCode => isArabic ? 'الرقم الوظيفي' : 'Employee Code';
  String get basicSalary => isArabic ? 'الراتب الأساسي' : 'Basic Salary';
  String get hireDate => isArabic ? 'تاريخ التعيين' : 'Hire Date';
  String get addCostCenter =>
      isArabic ? 'إضافة مركز تكلفة' : 'Add Cost Center';
  String get costCenterName =>
      isArabic ? 'اسم مركز التكلفة' : 'Cost Center Name';
  String get branchName => isArabic ? 'اسم الفرع' : 'Branch Name';
  String get branchCode => isArabic ? 'رمز الفرع' : 'Branch Code';
  String get inactive => isArabic ? 'غير نشط' : 'Inactive';
  String get permissions => isArabic ? 'الصلاحيات' : 'Permissions';
  String get saveSuccess => isArabic ? 'تم الحفظ بنجاح' : 'Saved successfully';
  String get cart => isArabic ? 'سلة المشتريات' : 'Cart';
  String get emptyCart => isArabic ? 'السلة فارغة' : 'Cart is empty';
  String get checkout => isArabic ? 'إتمام البيع' : 'Checkout';
  String get addToCart => isArabic ? 'إضافة للسلة' : 'Add to Cart';
  String get remove => isArabic ? 'إزالة' : 'Remove';
  String get noCustomersHint => isArabic
      ? 'أضف عميلًا أولًا لتتمكن من إنشاء فاتورة مبيعات.'
      : 'Add a customer first to create a sales invoice.';
  String get noSuppliersHint => isArabic
      ? 'أضف موردًا أولًا لتتمكن من إنشاء فاتورة مشتريات.'
      : 'Add a supplier first to create a purchase bill.';
  String get noWarehousesHint => isArabic
      ? 'أضف مستودعًا أولًا للعمل على المخزون.'
      : 'Add a warehouse first to manage inventory.';
  String get posSubtitle => isArabic
      ? 'أنشئ فاتورة مبيعات سريعة من المنتجات المتاحة'
      : 'Create a fast sales invoice from available products';
  String get warehouseSummary =>
      isArabic ? 'ملخص المستودعات' : 'Warehouse Summary';
  String get stockByWarehouse =>
      isArabic ? 'المخزون حسب المستودع' : 'Stock by Warehouse';
  String get expenseAccounts => isArabic ? 'حسابات المصروفات' : 'Expense Accounts';
  String get revenueAccounts => isArabic ? 'حسابات الإيرادات' : 'Revenue Accounts';
  String get recentExpenses => isArabic ? 'أحدث المصروفات' : 'Recent Expenses';
  String get accountingHubHint => isArabic
      ? 'انتقل سريعًا إلى الأدوات المحاسبية ومتابعة القيود والتقارير.'
      : 'Jump to accounting tools, entries and financial reports.';
  String get openLedger => isArabic ? 'فتح دفتر الأستاذ' : 'Open General Ledger';
  String get openJournal => isArabic ? 'فتح القيود' : 'Open Journal Entries';
  String get openAccounts =>
      isArabic ? 'فتح دليل الحسابات' : 'Open Chart of Accounts';
  String get openReports =>
      isArabic ? 'فتح التقارير' : 'Open Reports';
  String get openBudgets => isArabic ? 'فتح الموازنات' : 'Open Budgets';
  String get openCostCenters =>
      isArabic ? 'فتح مراكز التكلفة' : 'Open Cost Centers';
  String get openPeriods => isArabic ? 'الفترات المالية' : 'Financial Periods';
  String get helpIntro => isArabic
      ? 'مركز المساعدة في مُسّ يوضح البدء السريع والمحاسبة والمزامنة.'
      : 'The MUSS help center covers quick start, accounting and sync.';
  String get helpGettingStarted =>
      isArabic ? 'البدء السريع' : 'Getting Started';
  String get helpGettingStartedBody => isArabic
      ? 'ابدأ بإعداد المنشأة والعملة، ثم أضف العملاء والمنتجات، وسجّل الفواتير والقيود. جميع الأرقام تُحتسب من القيود المرحّلة.'
      : 'Set up your organization and currency, add customers and products, then record invoices and journals. All figures are derived from posted entries.';
  String get helpAccounting =>
      isArabic ? 'الثوابت المحاسبية' : 'Accounting Principles';
  String get helpAccountingBody => isArabic
      ? 'يعتمد النظام القيد المزدوج؛ كل عملية تُرحّل قيدًا متوازنًا. لا يمكن تعديل القيد المرحّل، بل يُعكس بقيد عكسي مرتبط.'
      : 'MUSS uses double-entry bookkeeping; every transaction posts a balanced journal. Posted entries are immutable and corrected only through linked reversals.';
  String get helpOffline =>
      isArabic ? 'العمل دون اتصال والنسخ الاحتياطي' : 'Offline Work & Backups';
  String get helpOfflineBody => isArabic
      ? 'تعمل جميع العمليات محليًا على قاعدة بيانات SQLite مشفّرة البنية. صدّر نسخة احتياطية دوريًا من الإعدادات، ويمكنك مزامنة السحابة عند توفر اتصال.'
      : 'Everything works locally on a structured SQLite database. Export a verified backup regularly from Settings, and enable cloud sync when connected.';
  String get helpContact => isArabic ? 'التواصل مع الدعم' : 'Contact Support';
  String get helpContactBody => isArabic
      ? 'للحصول على المساعدة التقنية أو الاستفسارات المحاسبية راسلنا على support@muss.app'
      : 'For technical help or accounting questions, email support@muss.app';
  String get aboutApp => isArabic ? 'عن التطبيق' : 'About MUSS';
  String get versionLabel => isArabic ? 'الإصدار' : 'Version';
  String get offlineDataLocal =>
      isArabic ? 'بياناتك محفوظة محليًا' : 'Your data stays on this device';
  String get reportsByAccount =>
      isArabic ? 'الأرصدة حسب الحساب' : 'Balances by Account';
  String get noEmployees =>
      isArabic ? 'لا يوجد موظفون بعد' : 'No employees yet';
  String get noCostCenters =>
      isArabic ? 'لا توجد مراكز تكلفة بعد' : 'No cost centers yet';
  String get noBranches => isArabic ? 'لا توجد فروع بعد' : 'No branches yet';
  String get noUsers => isArabic ? 'لا يوجد مستخدمون' : 'No users yet';
  String get noWarehouses =>
      isArabic ? 'لا توجد مستودعات بعد' : 'No warehouses yet';
  String get noExpenses =>
      isArabic ? 'لا توجد مصروفات مسجلة' : 'No expenses recorded yet';
  String get noStockMovements =>
      isArabic ? 'لا توجد حركات مخزون' : 'No stock movements yet';
  String get currentMonthLabel => isArabic ? 'الشهر الحالي' : 'Current Month';
  String get otherLabel => isArabic ? 'أخرى' : 'Other';
  String get expenseSaved =>
      isArabic ? 'تم تسجيل المصروف وترحيل القيد' : 'Expense recorded and posted';
  String get paymentSaved =>
      isArabic ? 'تم تسجيل الدفعة وترحيل القيد' : 'Payment recorded and posted';
  String get viewAll => isArabic ? 'عرض الكل' : 'View All';
  String get recentSalesInvoices =>
      isArabic ? 'أحدث فواتير المبيعات' : 'Recent Sales Invoices';
  String get recentPurchaseInvoices =>
      isArabic ? 'أحدث فواتير المشتريات' : 'Recent Purchase Invoices';
  String get recentPaymentsTitle =>
      isArabic ? 'أحدث الدفعات' : 'Recent Payments';
  String get recentJournalEntries =>
      isArabic ? 'أحدث القيود اليومية' : 'Recent Journal Entries';
  String get noRecentActivity =>
      isArabic ? 'لا توجد حركات حديثة' : 'No recent activity';
  String get revenueVsExpenses =>
      isArabic ? 'الإيرادات مقابل المصروفات' : 'Revenue vs Expenses';
  String get salesPerformance =>
      isArabic ? 'أداء المبيعات' : 'Sales Performance';
  String get profitLossTrend =>
      isArabic ? 'اتجاه الربح والخسارة' : 'Profit & Loss Trend';
  String get cashFlowAnalysis =>
      isArabic ? 'تحليل التدفق النقدي' : 'Cash Flow Analysis';
  String get salesVsPurchases =>
      isArabic ? 'مقارنة المبيعات والمشتريات' : 'Sales vs Purchases';
  String get expenseBreakdown =>
      isArabic ? 'توزيع فئات المصروفات' : 'Expense Categories Breakdown';
  String get noExpenseData =>
      isArabic ? 'لا توجد مصروفات في الفترة' : 'No expenses in this period';
  String get cashIn => isArabic ? 'التدفق الداخل' : 'Cash In';
  String get cashOut => isArabic ? 'التدفق الخارج' : 'Cash Out';
  String get netCashFlow => isArabic ? 'صافي التدفق النقدي' : 'Net Cash Flow';
  String get netProfitShort => isArabic ? 'صافي الربح' : 'Net Profit';
  String get purchasesShort => isArabic ? 'المشتريات' : 'Purchases';
  String get expensesShort => isArabic ? 'المصروفات' : 'Expenses';
  String get revenueShort => isArabic ? 'الإيرادات' : 'Revenue';
  String get unread => isArabic ? 'غير مقروء' : 'unread';
  String get allNotifications =>
      isArabic ? 'جميع التنبيهات' : 'All notifications';
  String get notificationsHint =>
      isArabic ? 'تنبيهات تحتاج إلى متابعة' : 'Items that need follow-up';
  String get markRead => isArabic ? 'تحديد كمقروء' : 'Mark as read';
  String get addRevenue => isArabic ? 'إضافة إيراد' : 'Add Revenue';
  String get revenueDescription =>
      isArabic ? 'وصف الإيراد' : 'Revenue Description';
  String get quickActionsHint =>
      isArabic ? 'اختر إجراءً للبدء' : 'Choose an action to get started';
  String get selectContactHint =>
      isArabic ? 'اختر جهة اتصال' : 'Select a contact';
  String get paymentMethod => isArabic ? 'طريقة الدفع' : 'Payment Method';
  String get invoiceNumber => isArabic ? 'رقم الفاتورة' : 'Invoice No.';
  String get welcomeBack => isArabic ? 'مرحباً بعودتك' : 'Welcome back';
  String get overviewNow => isArabic ? 'نظرة الآن' : 'At a glance';
  String get periodActivity => isArabic ? 'حركة الفترة' : 'Period activity';
  String get branchFilter => isArabic ? 'الفرع' : 'Branch';
  String get costCenterCode =>
      isArabic ? 'رمز مركز التكلفة' : 'Cost Center Code';
  String get userName => isArabic ? 'اسم المستخدم' : 'Display Name';
  String get selectProduct => isArabic ? 'اختر المنتج' : 'Select Product';
  String get selectExpenseAccount =>
      isArabic ? 'حساب المصروف' : 'Expense Account';
  String get selectRevenueAccount =>
      isArabic ? 'حساب الإيراد' : 'Revenue Account';
  String get transferSaved =>
      isArabic ? 'تم تحويل المخزون بنجاح' : 'Stock transferred successfully';
  String get totalAmount => isArabic ? 'المبلغ الإجمالي' : 'Total Amount';
  String get currentBalance => isArabic ? 'الرصيد الحالي' : 'Current Balance';
  String get noDataForPeriod =>
      isArabic ? 'لا توجد بيانات للفترة المحددة' : 'No data for this period';
  String get branchSaved => isArabic ? 'تم حفظ الفرع' : 'Branch saved';
  String get userSaved => isArabic ? 'تم حفظ المستخدم' : 'User saved';
  String get helpFaq => isArabic ? 'الأسئلة الشائعة' : 'Frequently Asked';
  String get securityNote => isArabic
      ? 'تُحفظ البيانات محليًا على الجهاز ولا تُرسل إلا عند تفعيل المزامنة.'
      : 'Data stays on this device and is only sent when sync is enabled.';
  String get allAccountsOption => isArabic ? 'جميع الحسابات' : 'All Accounts';
  String get netProfitLabel => isArabic ? 'صافي الربح' : 'Net Profit';
  String get totalAssetsLabel => isArabic ? 'إجمالي الأصول' : 'Total Assets';
  String get totalLiabilitiesLabel =>
      isArabic ? 'إجمالي الخصوم' : 'Total Liabilities';
  String get totalEquityLabel =>
      isArabic ? 'إجمالي حقوق الملكية' : 'Total Equity';
  String get periodNotClosed =>
      isArabic ? 'الفترة المالية مفتوحة' : 'Period is open';
  String get noExpenseAccount =>
      isArabic ? 'لا يوجد حساب مصروفات قابل للترحيل' : 'No postable expense account';
  String get noRevenueAccount =>
      isArabic ? 'لا يوجد حساب إيرادات قابل للترحيل' : 'No postable revenue account';
  String get noCashAccount =>
      isArabic ? 'أضف حساب نقدية أو بنك أولًا' : 'Add a cash or bank account first';
  String get salePrice => isArabic ? 'سعر البيع' : 'Sale Price';
  String get purchasePrice => isArabic ? 'سعر الشراء' : 'Purchase Price';
  String get reorderLevel =>
      isArabic ? 'حد إعادة الطلب' : 'Reorder Level';
  String get expiryDate => isArabic ? 'تاريخ الانتهاء' : 'Expiry Date';
  String get loadDemoDataNo =>
      isArabic ? 'لا توجد بيانات' : 'No data available';
  String get requiredField => isArabic ? 'حقل مطلوب' : 'Required';
  String get invalidValue => isArabic ? 'قيمة غير صحيحة' : 'Invalid value';
  String get selectOption => isArabic ? 'اختر' : 'Select';
  String get editContact => isArabic ? 'تعديل جهة الاتصال' : 'Edit Contact';
  String get contactType => isArabic ? 'نوع جهة الاتصال' : 'Contact Type';
  String get paymentTermsDays =>
      isArabic ? 'أيام السماح للسداد' : 'Payment Terms (days)';
  String get guest => isArabic ? 'زائر' : 'Guest';
  String get navigationMenu => isArabic ? 'قائمة التنقل' : 'Navigation menu';

  // Automatic updates
  String get appUpdates => isArabic ? 'تحديثات التطبيق' : 'App Updates';
  String get currentVersion => isArabic ? 'الإصدار الحالي' : 'Current version';
  String get latestVersion => isArabic ? 'أحدث إصدار' : 'Latest version';
  String get installedVersion =>
      isArabic ? 'الإصدار المثبت' : 'Installed version';
  String get checkForUpdates =>
      isArabic ? 'التحقق من التحديثات' : 'Check for Updates';
  String get checkingForUpdates =>
      isArabic ? 'جارٍ التحقق من التحديثات…' : 'Checking for updates…';
  String get upToDate =>
      isArabic ? 'التطبيق محدّث بالكامل' : 'MUSS is up to date';
  String get updateAvailableTitle => isArabic
      ? 'يتوفر تحديث جديد لتطبيق مُسّ!'
      : 'A New MUSS Update Is Available!';
  String get updateReadyTitle =>
      isArabic ? 'التحديث جاهز للتثبيت' : 'Update Ready to Install';
  String get whatsNew => isArabic ? 'ما الجديد' : "What's New";
  String get newFeatures => isArabic ? 'مزايا جديدة' : 'New Features';
  String get improvements => isArabic ? 'تحسينات' : 'Improvements';
  String get bugFixes => isArabic ? 'إصلاحات' : 'Bug Fixes';
  String get updateNow => isArabic ? 'تحديث الآن' : 'Update';
  String get remindMeLater => isArabic ? 'ذكّرني لاحقًا' : 'Remind Me Later';
  String get restartAndInstall =>
      isArabic ? 'إعادة التشغيل والتثبيت' : 'Restart & Install';
  String get installUpdate => isArabic ? 'تثبيت التحديث' : 'Install Update';
  String get openInstallSettings =>
      isArabic ? 'فتح إعدادات السماح بالتثبيت' : 'Open Install Settings';
  String get mandatoryUpdate => isArabic
      ? 'تحديث مهم — يجب استكماله للمتابعة'
      : 'Important update — required to continue';
  String get downloadingUpdate =>
      isArabic ? 'جارٍ تنزيل التحديث…' : 'Downloading update…';
  String get installingUpdate =>
      isArabic ? 'جارٍ تثبيت التحديث…' : 'Installing update…';
  String get updateDownloaded => isArabic
      ? 'تم تنزيل التحديث والتحقق من سلامته.'
      : 'The update has been downloaded and verified.';
  String get restartToInstallHint => isArabic
      ? 'أعد تشغيل التطبيق لإكمال التثبيت. ستبقى بياناتك وإعداداتك كما هي.'
      : 'Restart the app to finish installing. Your data and settings will be preserved.';
  String get updateInstallHint => isArabic
      ? 'أكّد التثبيت من مثبّت أندرويد. ستبقى بياناتك وإعداداتك كما هي.'
      : 'Confirm the installation in the Android installer. Your data and settings will be preserved.';
  String get cancelDownload => isArabic ? 'إلغاء التنزيل' : 'Cancel Download';
  String get updateCanceled =>
      isArabic ? 'تم إلغاء التحديث.' : 'Update canceled.';
  String get updateErrorOffline => isArabic
      ? 'لا يوجد اتصال بالإنترنت. تحقّق من اتصالك ثم أعد المحاولة.'
      : 'No internet connection. Check your connection and try again.';
  String get updateErrorNetwork => isArabic
      ? 'تعذّر الوصول إلى خادم التحديثات. حاول مرة أخرى.'
      : 'Could not reach the update server. Please try again.';
  String get updateErrorServer => isArabic
      ? 'استجاب خادم التحديثات بخطأ. حاول لاحقًا.'
      : 'The update server returned an error. Please try again later.';
  String get updateErrorIntegrity => isArabic
      ? 'فشل التحقق من سلامة ملف التحديث وتم حذفه. أعد المحاولة.'
      : 'The downloaded update failed integrity verification and was removed. Please try again.';
  String get updateErrorStorage => isArabic
      ? 'تعذّر حفظ ملف التحديث. تحقّق من المساحة المتاحة.'
      : 'Could not save the update file. Check available storage and try again.';
  String get updateErrorPermission => isArabic
      ? 'اسمح لـ MUSS بتثبيت التحديثات من إعدادات أندرويد ثم أعد المحاولة.'
      : 'Allow MUSS to install updates in Android settings, then try again.';
  String get updateErrorInstaller => isArabic
      ? 'تعذّر فتح مثبّت أندرويد. حاول مرة أخرى.'
      : 'Could not open the Android installer. Please try again.';
  String get updateErrorMetadata => isArabic
      ? 'تعذّر التحقق من معلومات التحديث بأمان. حاول لاحقًا.'
      : 'The update information could not be securely verified. Please try again later.';
  String get updateErrorPlay => isArabic
      ? 'تعذّر بدء تحديث Google Play. حاول مرة أخرى.'
      : 'Could not start the Google Play update. Please try again.';
  String get updateErrorUnknown => isArabic
      ? 'تعذّر تحديث التطبيق. حاول مرة أخرى.'
      : 'Could not update MUSS. Please try again.';

  // Dashboard KPI cards, quick actions and performance summary
  String get customerPayments =>
      isArabic ? 'مدفوعات العملاء' : 'Customer Payments';
  String get cashAndBankBalances =>
      isArabic ? 'النقدية وأرصدة البنوك' : 'Cash and Bank Balances';
  String get newQuotation => isArabic ? 'عرض سعر جديد' : 'New Quotation';
  String get quotations => isArabic ? 'عروض الأسعار' : 'Quotations';
  String get posScreen => isArabic ? 'شاشة نقطة البيع' : 'POS Screen';
  String get customerPayment =>
      isArabic ? 'دفعة عميل' : 'Customer Payment';
  String get supplierPayment =>
      isArabic ? 'دفعة مورد' : 'Supplier Payment';
  String get newExpense => isArabic ? 'مصروف جديد' : 'New Expense';
  String get recentCustomerPayments =>
      isArabic ? 'أحدث مدفوعات العملاء' : 'Recent Customer Payments';
  String get financialPerformanceSummary => isArabic
      ? 'ملخص الأداء المالي'
      : 'Financial Performance Summary';
  String get financialPerformanceHint => isArabic
      ? 'قراءة سريعة لأداء الفترة من القيود المرحّلة'
      : 'A quick read of period performance from posted entries';
  String get profitablePeriod =>
      isArabic ? 'الفترة مربحة' : 'Profitable period';
  String get lossPeriod =>
      isArabic ? 'الفترة تسجل خسارة' : 'Period in loss';
  String get breakEvenPeriod =>
      isArabic ? 'الفترة متعادلة' : 'Break-even period';
  String get netProfitMargin =>
      isArabic ? 'هامش صافي الربح' : 'Net Profit Margin';
  String get collectionRatio =>
      isArabic ? 'نسبة التحصيل' : 'Collection Ratio';
  String get topExpenseCategory =>
      isArabic ? 'أكبر بند مصروف' : 'Top Expense Category';
  String get performanceSalesTrend =>
      isArabic ? 'اتجاه المبيعات' : 'Sales Trend';
  String get performanceCollectionsNote => isArabic
      ? 'المدفوعات المحصلة من العملاء خلال الفترة'
      : 'Payments collected from customers during the period';
  String get performanceReceivablesNote => isArabic
      ? 'أرصدة العملاء المستحقة حتى نهاية الفترة'
      : 'Customer balances outstanding at period end';
  String get performancePayablesNote => isArabic
      ? 'أرصدة الموردين المستحقة حتى نهاية الفترة'
      : 'Supplier balances outstanding at period end';
  String get performanceTopExpenseEmpty =>
      isArabic ? 'لا توجد مصروفات' : 'No expenses';
  String get frequentlyUsedReports => isArabic
      ? 'التقارير الأكثر استخدامًا'
      : 'Frequently Used Reports';
  String get reportShortcutsHint => isArabic
      ? 'انتقل مباشرة إلى أهم التقارير المالية'
      : 'Jump straight to key financial reports';
  String get viewAllReports =>
      isArabic ? 'كل التقارير' : 'All Reports';

  // Templates module
  String get templates => isArabic ? 'القوالب' : 'Templates';
  String get templatesSubtitle => isArabic
      ? 'إدارة قوالب طباعة المستندات والملاحظات الافتراضية'
      : 'Manage document print templates and default notes';
  String get documentTemplates =>
      isArabic ? 'قوالب المستندات' : 'Document Templates';
  String get templateStyle => isArabic ? 'نمط القالب' : 'Template Style';
  String get templateClassic => isArabic ? 'كلاسيكي' : 'Classic';
  String get templateModern => isArabic ? 'عصري' : 'Modern';
  String get templateCompact => isArabic ? 'مختصر' : 'Compact';
  String get showLogo => isArabic ? 'إظهار الشعار' : 'Show Logo';
  String get showTaxNumber =>
      isArabic ? 'إظهار الرقم الضريبي' : 'Show Tax Number';
  String get footerNote =>
      isArabic ? 'ملاحظة التذييل' : 'Footer Note';
  String get defaultTerms =>
      isArabic ? 'الشروط الافتراضية' : 'Default Terms';
  String get editTemplate => isArabic ? 'تعديل القالب' : 'Edit Template';
  String get resetTemplate =>
      isArabic ? 'استعادة الافتراضي' : 'Reset to Default';
  String get templateSaved =>
      isArabic ? 'تم حفظ القالب بنجاح' : 'Template saved successfully';
  String get templateReset =>
      isArabic ? 'تمت استعادة القالب الافتراضي' : 'Template reset to default';
  String get templatePreview => isArabic ? 'معاينة' : 'Preview';
  String get templateDefaultFooter => isArabic
      ? 'شكرًا لتعاملكم معنا — مُسّ'
      : 'Thank you for your business — MUSS';
  String get templateDefaultTerms => isArabic
      ? 'تُستحق الدفعة وفق شروط السداد المتفق عليها.'
      : 'Payment is due according to the agreed payment terms.';
  String get taxNumber => isArabic ? 'الرقم الضريبي' : 'Tax Number';
  String get groupHr => isArabic ? 'الموارد البشرية' : 'HR';
  String get groupReports => isArabic ? 'التقارير' : 'Reports';
}
