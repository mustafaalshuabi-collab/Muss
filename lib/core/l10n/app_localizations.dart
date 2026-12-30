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

  String get appName => 'MUSS';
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
  String get cashBanking => isArabic ? 'النقدية والبنوك' : 'Cash & Banking';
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
  String get cashAndBanks => isArabic ? 'النقدية والبنوك' : 'Cash & Banks';
  String get chartOfAccounts =>
      isArabic ? 'دليل الحسابات' : 'Chart of Accounts';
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
  String get financialPeriod =>
      isArabic ? 'الفترة المالية' : 'Financial Period';
  String get thisMonth => isArabic ? 'هذا الشهر' : 'This Month';
  String get last30Days => isArabic ? 'آخر 30 يومًا' : 'Last 30 Days';
  String get thisQuarter => isArabic ? 'هذا الربع' : 'This Quarter';
  String get thisYear => isArabic ? 'هذه السنة' : 'This Year';
  String get weekly => isArabic ? 'أسبوعي' : 'Weekly';
  String get monthly => isArabic ? 'شهري' : 'Monthly';
  String get quarterly => isArabic ? 'ربع سنوي' : 'Quarterly';
  String get yearly => isArabic ? 'سنوي' : 'Yearly';
  String get analytics =>
      isArabic ? 'التحليلات المالية' : 'Financial Analytics';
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
  String get totalPurchases =>
      isArabic ? 'إجمالي المشتريات' : 'Total Purchases';
  String get totalRevenueLabel =>
      isArabic ? 'إجمالي الإيرادات' : 'Total Revenue';
  String get totalExpensesLabel =>
      isArabic ? 'إجمالي المصروفات' : 'Total Expenses';
  String get netProfitLoss =>
      isArabic ? 'صافي الربح / الخسارة' : 'Net Profit / Loss';
  String get vsPrevious =>
      isArabic ? 'مقارنة بالفترة السابقة' : 'vs previous period';
  String get noPreviousData =>
      isArabic ? 'لا توجد فترة مقارنة' : 'No prior data';
  String get newLabel => isArabic ? 'جديد' : 'New';
  String get trendUp => isArabic ? 'ارتفاع' : 'Up';
  String get trendDown => isArabic ? 'انخفاض' : 'Down';
  String get trendFlat => isArabic ? 'ثابت' : 'Flat';
  String get netWorkingCapital =>
      isArabic ? 'رأس المال العامل' : 'Net Working Capital';
  String get outstandingCustomerBalances =>
      isArabic ? 'أرصدة العملاء المستحقة' : 'Outstanding Customer Balances';
  String get outstandingSupplierBalances =>
      isArabic ? 'أرصدة الموردين المستحقة' : 'Outstanding Supplier Balances';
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
  String get alertOverdueInvoices =>
      isArabic ? 'فواتير مبيعات متأخرة' : 'Overdue sales invoices';
  String get alertUpcomingDeadlines =>
      isArabic ? 'مواعيد استحقاق قريبة' : 'Upcoming payment deadlines';
  String get alertLowStock => isArabic ? 'مخزون منخفض' : 'Low stock items';
  String get alertNegativeStock =>
      isArabic ? 'مخزون سالب' : 'Negative stock items';
  String get alertUnpaidSupplierBills =>
      isArabic ? 'فواتير موردين غير مسددة' : 'Unpaid supplier bills';
  String get alertPendingJournals => isArabic
      ? 'قيود في انتظار الاعتماد أو الترحيل'
      : 'Pending journal entries';
  String get alertUnbalancedJournals =>
      isArabic ? 'قيود مرحّلة غير متوازنة' : 'Unbalanced posted journals';
  String get alertExpiringProducts =>
      isArabic ? 'منتجات قاربت على الانتهاء' : 'Expiring products';
  String get alertUnreconciledBank =>
      isArabic ? 'تسويات بنكية غير مكتملة' : 'Unreconciled bank transactions';
  String get alertPeriodClosing => isArabic
      ? 'تذكير بإغلاق الفترة المالية'
      : 'Financial period closing reminder';
  String get alertCountSuffix => isArabic ? 'عنصر' : 'items';
  String get alertPeriodEndingSoon => isArabic
      ? 'فترات مالية مفتوحة تقترب من نهايتها أو تجاوزتها'
      : 'Open periods nearing or past their end date';
  String get alertTapHint => isArabic
      ? 'اضغط للانتقال إلى القسم المختص'
      : 'Tap to open the relevant module';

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
  String get selectContact => isArabic ? 'اختر جهة الاتصال' : 'Select Contact';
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
  String get addCostCenter => isArabic ? 'إضافة مركز تكلفة' : 'Add Cost Center';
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
  String get expenseAccounts =>
      isArabic ? 'حسابات المصروفات' : 'Expense Accounts';
  String get revenueAccounts =>
      isArabic ? 'حسابات الإيرادات' : 'Revenue Accounts';
  String get recentExpenses => isArabic ? 'أحدث المصروفات' : 'Recent Expenses';
  String get accountingHubHint => isArabic
      ? 'انتقل سريعًا إلى الأدوات المحاسبية ومتابعة القيود والتقارير.'
      : 'Jump to accounting tools, entries and financial reports.';
  String get openLedger =>
      isArabic ? 'فتح دفتر الأستاذ' : 'Open General Ledger';
  String get openJournal => isArabic ? 'فتح القيود' : 'Open Journal Entries';
  String get openAccounts =>
      isArabic ? 'فتح دليل الحسابات' : 'Open Chart of Accounts';
  String get openReports => isArabic ? 'فتح التقارير' : 'Open Reports';
  String get openBudgets => isArabic ? 'فتح الموازنات' : 'Open Budgets';
  String get openCostCenters =>
      isArabic ? 'فتح مراكز التكلفة' : 'Open Cost Centers';
  String get openPeriods => isArabic ? 'الفترات المالية' : 'Financial Periods';
  String get helpIntro => isArabic
      ? 'مركز المساعدة في MUSS يوضح البدء السريع والمحاسبة والمزامنة.'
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
  String get expenseSaved => isArabic
      ? 'تم تسجيل المصروف وترحيل القيد'
      : 'Expense recorded and posted';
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
  String get noExpenseAccount => isArabic
      ? 'لا يوجد حساب مصروفات قابل للترحيل'
      : 'No postable expense account';
  String get noRevenueAccount => isArabic
      ? 'لا يوجد حساب إيرادات قابل للترحيل'
      : 'No postable revenue account';
  String get noCashAccount => isArabic
      ? 'أضف حساب نقدية أو بنك أولًا'
      : 'Add a cash or bank account first';
  String get salePrice => isArabic ? 'سعر البيع' : 'Sale Price';
  String get purchasePrice => isArabic ? 'سعر الشراء' : 'Purchase Price';
  String get reorderLevel => isArabic ? 'حد إعادة الطلب' : 'Reorder Level';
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
      ? 'يتوفر تحديث جديد لتطبيق MUSS!'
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
  String get customerPayment => isArabic ? 'دفعة عميل' : 'Customer Payment';
  String get supplierPayment => isArabic ? 'دفعة مورد' : 'Supplier Payment';
  String get newExpense => isArabic ? 'مصروف جديد' : 'New Expense';
  String get recentCustomerPayments =>
      isArabic ? 'أحدث مدفوعات العملاء' : 'Recent Customer Payments';
  String get financialPerformanceSummary =>
      isArabic ? 'ملخص الأداء المالي' : 'Financial Performance Summary';
  String get financialPerformanceHint => isArabic
      ? 'قراءة سريعة لأداء الفترة من القيود المرحّلة'
      : 'A quick read of period performance from posted entries';
  String get profitablePeriod =>
      isArabic ? 'الفترة مربحة' : 'Profitable period';
  String get lossPeriod => isArabic ? 'الفترة تسجل خسارة' : 'Period in loss';
  String get breakEvenPeriod =>
      isArabic ? 'الفترة متعادلة' : 'Break-even period';
  String get netProfitMargin =>
      isArabic ? 'هامش صافي الربح' : 'Net Profit Margin';
  String get collectionRatio => isArabic ? 'نسبة التحصيل' : 'Collection Ratio';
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
  String get frequentlyUsedReports =>
      isArabic ? 'التقارير الأكثر استخدامًا' : 'Frequently Used Reports';
  String get reportShortcutsHint => isArabic
      ? 'انتقل مباشرة إلى أهم التقارير المالية'
      : 'Jump straight to key financial reports';
  String get viewAllReports => isArabic ? 'كل التقارير' : 'All Reports';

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
  String get footerNote => isArabic ? 'ملاحظة التذييل' : 'Footer Note';
  String get defaultTerms => isArabic ? 'الشروط الافتراضية' : 'Default Terms';
  String get editTemplate => isArabic ? 'تعديل القالب' : 'Edit Template';
  String get resetTemplate =>
      isArabic ? 'استعادة الافتراضي' : 'Reset to Default';
  String get templateSaved =>
      isArabic ? 'تم حفظ القالب بنجاح' : 'Template saved successfully';
  String get templateReset =>
      isArabic ? 'تمت استعادة القالب الافتراضي' : 'Template reset to default';
  String get templatePreview => isArabic ? 'معاينة' : 'Preview';
  String get templateDefaultFooter => isArabic
      ? 'شكرًا لتعاملكم معنا — MUSS'
      : 'Thank you for your business — MUSS';
  String get templateDefaultTerms => isArabic
      ? 'تُستحق الدفعة وفق شروط السداد المتفق عليها.'
      : 'Payment is due according to the agreed payment terms.';
  String get taxNumber => isArabic ? 'الرقم الضريبي' : 'Tax Number';
  String get groupHr => isArabic ? 'الموارد البشرية' : 'HR';
  String get groupReports => isArabic ? 'التقارير' : 'Reports';

  String _pick(String en, String ar) => isArabic ? ar : en;

  // Full module navigation labels
  String get mainDashboard => _pick('Main Dashboard', 'لوحة التحكم الرئيسية');
  String get businessOverview =>
      _pick('Business Overview', 'نظرة عامة على الأعمال');
  String get salesInvoices => _pick('Sales Invoices', 'فواتير المبيعات');
  String get salesReturns => _pick('Sales Returns', 'مرتجعات المبيعات');
  String get customerStatements =>
      _pick('Customer Statements', 'كشوف حساب العملاء');
  String get salesSessions => _pick('Sales Sessions', 'جلسات البيع');
  String get posDevices => _pick('POS Devices', 'أجهزة نقاط البيع');
  String get cashierManagement => _pick('Cashier Management', 'إدارة الكاشير');
  String get products => _pick('Products', 'المنتجات');
  String get categories => _pick('Categories', 'التصنيفات');
  String get brands => _pick('Brands', 'العلامات التجارية');
  String get units => _pick('Units', 'الوحدات');
  String get stockTransfers => _pick('Stock Transfers', 'تحويلات المخزون');
  String get stockAdjustments => _pick('Stock Adjustments', 'تسويات المخزون');
  String get stocktaking => _pick('Stocktaking', 'الجرد الفعلي');
  String get barcodeManagement => _pick('Barcode Management', 'إدارة الباركود');
  String get lowStockAlerts =>
      _pick('Low Stock Alerts', 'تنبيهات المخزون المنخفض');
  String get expiryTracking =>
      _pick('Expiry Tracking', 'متابعة تواريخ الانتهاء');
  String get purchaseInvoices => _pick('Purchase Invoices', 'فواتير المشتريات');
  String get purchaseReturns => _pick('Purchase Returns', 'مرتجعات المشتريات');
  String get purchaseOrders => _pick('Purchase Orders', 'أوامر الشراء');
  String get goodsReceipts => _pick('Goods Receipts', 'إشعارات استلام البضائع');
  String get expenses => _pick('Expenses', 'المصروفات');
  String get income => _pick('Income', 'الإيرادات');
  String get paymentVouchers => _pick('Payment Vouchers', 'سندات الصرف');
  String get receiptVouchers => _pick('Receipt Vouchers', 'سندات القبض');
  String get cashboxes => _pick('Cashboxes', 'الصناديق النقدية');
  String get bankAccounts => _pick('Bank Accounts', 'الحسابات البنكية');
  String get transfers => _pick('Transfers', 'التحويلات');
  String get accountStatements => _pick('Account Statements', 'كشوف الحسابات');
  String get fiscalPeriods => _pick('Fiscal Periods', 'الفترات المالية');
  String get openingBalances => _pick('Opening Balances', 'الأرصدة الافتتاحية');
  String get closingEntries => _pick('Closing Entries', 'قيود الإقفال');
  String get contracts => _pick('Contracts', 'العقود');
  String get salaryTransactions =>
      _pick('Salary Transactions', 'معاملات الرواتب');
  String get attendance => _pick('Attendance', 'الحضور والانصراف');
  String get leaves => _pick('Leaves', 'الإجازات');
  String get employeeLoans => _pick('Employee Loans', 'سلف الموظفين');
  String get advances => _pick('Advances', 'العُهد والسلف المستعجلة');
  String get departments => _pick('Departments', 'الأقسام');
  String get salesReports => _pick('Sales Reports', 'تقارير المبيعات');
  String get purchaseReports => _pick('Purchase Reports', 'تقارير المشتريات');
  String get accountingReports =>
      _pick('Accounting Reports', 'التقارير المحاسبية');
  String get customerReports => _pick('Customer Reports', 'تقارير العملاء');
  String get supplierReports => _pick('Supplier Reports', 'تقارير الموردين');
  String get inventoryReports => _pick('Inventory Reports', 'تقارير المخزون');
  String get profitAndLoss => _pick('Profit & Loss', 'الأرباح والخسائر');
  String get taxReports => _pick('Tax Reports', 'التقارير الضريبية');
  String get hrReports => _pick('HR Reports', 'تقارير الموارد البشرية');
  String get customReports => _pick('Custom Reports', 'تقارير مخصصة');
  String get usersManagement => _pick('Users Management', 'إدارة المستخدمين');
  String get roles => _pick('Roles', 'الأدوار');
  String get activityLogs => _pick('Activity Logs', 'سجلات النشاط');
  String get loginHistory => _pick('Login History', 'سجل تسجيل الدخول');
  String get branchManagement => _pick('Branch Management', 'إدارة الفروع');
  String get branchTransfers =>
      _pick('Branch Transfers', 'التحويلات بين الفروع');
  String get branchPerformance => _pick('Branch Performance', 'أداء الفروع');
  String get generalTemplates => _pick('General', 'عامة');
  String get invoiceTemplates => _pick('Invoice', 'الفواتير');
  String get financialTemplates => _pick('Financial', 'مالية');
  String get inventoryTemplates => _pick('Inventory', 'المخزون');
  String get hrTemplates => _pick('HR', 'الموارد البشرية');
  String get generalSettings => _pick('General', 'عام');
  String get salesSettings => _pick('Sales', 'المبيعات');
  String get posSettings => _pick('POS', 'نقطة البيع');
  String get purchaseSettings => _pick('Purchase', 'المشتريات');
  String get inventorySettings => _pick('Inventory', 'المخزون');
  String get customerSettings => _pick('Customer', 'العملاء');
  String get supplierSettings => _pick('Supplier', 'الموردون');
  String get accountingSettings => _pick('Accounting', 'المحاسبة');
  String get financeSettings => _pick('Finance', 'المالية');
  String get hrSettings => _pick('HR', 'الموارد البشرية');
  String get taxSettings => _pick('Tax', 'الضرائب');
  String get paymentMethods => _pick('Payment Methods', 'طرق الدفع');
  String get customFields => _pick('Custom Fields', 'الحقول المخصصة');
  String get electronicInvoicing =>
      _pick('Electronic Invoicing', 'الفوترة الإلكترونية');
  String get importData => _pick('Import', 'استيراد');
  String get exportData => _pick('Export', 'تصدير');
  String get apiIntegration => _pick('API Integration', 'تكامل API');
  String get printerSettings => _pick('Printer', 'الطابعة');
  String get backupRestore =>
      _pick('Backup & Restore', 'النسخ الاحتياطي والاستعادة');
  String get notificationSettings => _pick('Notifications', 'الإشعارات');
  String get languageRegion => _pick('Language & Region', 'اللغة والمنطقة');
  String get appearanceThemes => _pick('Appearance & Themes', 'المظهر والسمات');
  String get technicalSupport => _pick('Technical Support', 'الدعم الفني');

  // Dashboard extensions
  String get recentTransactions =>
      _pick('Recent Transactions', 'أحدث المعاملات');
  String get topSellingProducts =>
      _pick('Top-Selling Products', 'المنتجات الأكثر مبيعًا');
  String get bestCustomers => _pick('Best Customers', 'أفضل العملاء');
  String get inventoryValuation =>
      _pick('Inventory Valuation', 'تقييم المخزون');
  String get monthlyComparison => _pick('Monthly Comparison', 'مقارنة شهرية');
  String get yearlyComparison => _pick('Yearly Comparison', 'مقارنة سنوية');
  String get financialIndicators =>
      _pick('Financial Indicators', 'المؤشرات المالية');
  String get noSalesYet =>
      _pick('No sales in this period', 'لا توجد مبيعات في هذه الفترة');
  String get noCustomersYet => _pick(
    'No customer activity in this period',
    'لا يوجد نشاط عملاء في هذه الفترة',
  );
  String get lowStockItems =>
      _pick('Low Stock Items', 'المنتجات منخفضة المخزون');
  String get quantitySold => _pick('Quantity Sold', 'الكمية المباعة');
  String get salesValue => _pick('Sales Value', 'قيمة المبيعات');
  String get totalSpent => _pick('Total Spent', 'إجمالي الإنفاق');
  String get invoicesCount => _pick('Invoices', 'الفواتير');
  String get allClearStock =>
      _pick('Stock levels are healthy', 'مستويات المخزون جيدة');

  // Generic CRUD and workflow copy
  String get addRecord => _pick('Add', 'إضافة');
  String get editRecord => _pick('Edit', 'تعديل');
  String get deleteRecord => _pick('Delete', 'حذف');
  String get deleteConfirm => _pick(
    'Are you sure you want to delete this record? This action is persisted and cannot be undone.',
    'هل أنت متأكد من حذف هذا السجل؟ سيُحذف نهائيًا ولا يمكن التراجع.',
  );
  String get searchRecords => _pick('Search records…', 'ابحث في السجلات…');
  String get noRecords => _pick('No records yet', 'لا توجد سجلات بعد');
  String get noRecordsHint => _pick(
    'Use the add button to create your first record.',
    'استخدم زر الإضافة لإنشاء أول سجل.',
  );
  String get savedSuccessfully => _pick('Saved successfully', 'تم الحفظ بنجاح');
  String get deletedSuccessfully =>
      _pick('Deleted successfully', 'تم الحذف بنجاح');
  String get activeOnly => _pick('Active', 'نشط');
  String get activeStatus => _pick('Active', 'نشط');
  String get inactiveStatus => _pick('Inactive', 'غير نشط');
  String get optional => _pick('Optional', 'اختياري');
  String get yes => _pick('Yes', 'نعم');
  String get no => _pick('No', 'لا');
  String get selectDate => _pick('Select date', 'اختر التاريخ');
  String get all => _pick('All', 'الكل');
  String get category => _pick('Category', 'التصنيف');
  String get brand => _pick('Brand', 'العلامة التجارية');
  String get unit => _pick('Unit', 'الوحدة');
  String get symbol => _pick('Symbol', 'الرمز');
  String get barcode => _pick('Barcode', 'الباركود');
  String get sku => _pick('SKU', 'رمز الصنف');
  String get size => _pick('Size', 'الحجم');
  String get color => _pick('Color', 'اللون');
  String get variant => _pick('Variant', 'المتغير');
  String get imagePath => _pick('Image Path', 'مسار الصورة');
  String get managerName => _pick('Manager Name', 'اسم المدير');
  String get employeeId => _pick('Employee', 'الموظف');
  String get supplierId => _pick('Supplier', 'المورد');
  String get customerId => _pick('Customer', 'العميل');
  String get warehouseId => _pick('Warehouse', 'المستودع');
  String get productId => _pick('Product', 'المنتج');
  String get branchId => _pick('Branch', 'الفرع');
  String get accountId => _pick('Account', 'الحساب');
  String get cashAccountId =>
      _pick('Cash / Bank Account', 'حساب النقدية / البنك');
  String get fromAccount => _pick('From Account', 'من حساب');
  String get toAccount => _pick('To Account', 'إلى حساب');
  String get fromBranch => _pick('From Branch', 'من فرع');
  String get toBranch => _pick('To Branch', 'إلى فرع');
  String get fromWarehouseLabel => _pick('From Warehouse', 'من مستودع');
  String get toWarehouseLabel => _pick('To Warehouse', 'إلى مستودع');
  String get quantityChange => _pick('Quantity Change', 'تغير الكمية');
  String get systemQuantity => _pick('System Quantity', 'الكمية الدفترية');
  String get countedQuantity => _pick('Counted Quantity', 'الكمية المجرودة');
  String get difference => _pick('Difference', 'الفرق');
  String get reason => _pick('Reason', 'السبب');
  String get contractNumber => _pick('Contract Number', 'رقم العقد');
  String get startDate => _pick('Start Date', 'تاريخ البداية');
  String get endDate => _pick('End Date', 'تاريخ النهاية');
  String get salary => _pick('Salary', 'الراتب');
  String get checkIn => _pick('Check In', 'وقت الحضور');
  String get checkOut => _pick('Check Out', 'وقت الانصراف');
  String get leaveType => _pick('Leave Type', 'نوع الإجازة');
  String get days => _pick('Days', 'الأيام');
  String get monthlyDeduction => _pick('Monthly Deduction', 'الخصم الشهري');
  String get remaining => _pick('Remaining', 'المتبقي');
  String get fieldLabel => _pick('Field Name', 'اسم الحقل');
  String get fieldType => _pick('Field Type', 'نوع الحقل');
  String get options =>
      _pick('Options (comma separated)', 'الخيارات (مفصولة بفاصلة)');
  String get required => _pick('Required', 'مطلوب');
  String get module => _pick('Module', 'الوحدة');
  String get content => _pick('Content', 'المحتوى');
  String get defaultTemplate => _pick('Default', 'افتراضي');
  String get terminalName => _pick('Terminal Name', 'اسم الجهاز');
  String get cashierName => _pick('Cashier Name', 'اسم الكاشير');
  String get openingBalance => _pick('Opening Balance', 'الرصيد الافتتاحي');
  String get expectedCash => _pick('Expected Cash', 'النقد المتوقع');
  String get countedCash => _pick('Counted Cash', 'النقد المعدود');
  String get openedAt => _pick('Opened At', 'وقت الفتح');
  String get closedAt => _pick('Closed At', 'وقت الإغلاق');
  String get printerName => _pick('Printer Name', 'اسم الطابعة');
  String get deviceCode => _pick('Device Code', 'رمز الجهاز');
  String get accountNumber => _pick('Account Number', 'رقم الحساب');
  String get cash => _pick('Cash', 'نقدي');
  String get bank => _pick('Bank', 'بنكي');
  String get kind => _pick('Type', 'النوع');
  String get debitAmount => _pick('Debit', 'مدين');
  String get creditAmount => _pick('Credit', 'دائن');
  String get update => _pick('Update', 'تحديث');
  String get createRecord => _pick('Create', 'إنشاء');
  String get apply => _pick('Apply', 'تطبيق');
  String get reset => _pick('Reset', 'إعادة تعيين');
  String get view => _pick('View', 'عرض');
  String get details => _pick('Details', 'التفاصيل');
  String get actions => _pick('Actions', 'الإجراءات');
  String get filter => _pick('Filter', 'تصفية');
  String get clear => _pick('Clear', 'مسح');
  String get totalRecords => _pick('Records', 'السجلات');
  String get operationCompleted => _pick('Operation completed', 'تمت العملية');
  String get permissionDenied => _pick(
    'You do not have permission for this action',
    'لا تملك صلاحية تنفيذ هذا الإجراء',
  );
  String get invalidAmount =>
      _pick('Enter a valid positive amount', 'أدخل مبلغًا صحيحًا موجبًا');
  String get requiredFields => _pick(
    'Please fill all required fields',
    'يرجى تعبئة جميع الحقول المطلوبة',
  );
  String get selectLookup => _pick('Select…', 'اختر…');
  String get retentionNote => _pick(
    'Financial records are never silently deleted.',
    'لا تُحذف السجلات المالية بصمت.',
  );

  // Finance & POS workflow copy
  String get internalTransfer => _pick('Internal Transfer', 'تحويل داخلي');
  String get transferBetweenAccounts => _pick(
    'Transfer between cash and bank accounts',
    'تحويل بين حسابات النقدية والبنوك',
  );
  String get transferCompleted =>
      _pick('Transfer posted successfully', 'تم ترحيل التحويل بنجاح');
  String get sameAccountError => _pick(
    'Source and destination accounts must differ',
    'يجب أن يختلف الحساب المصدر عن الحساب الوجهة',
  );
  String get addCashAccount => _pick('Add Account', 'إضافة حساب');
  String get openSession => _pick('Open Session', 'فتح جلسة');
  String get closeSession => _pick('Close Session', 'إغلاق الجلسة');
  String get sessionOpened =>
      _pick('POS session opened', 'تم فتح جلسة نقطة البيع');
  String get sessionClosed =>
      _pick('POS session closed', 'تم إغلاق جلسة نقطة البيع');
  String get noOpenSession =>
      _pick('No open POS session', 'لا توجد جلسة نقطة بيع مفتوحة');
  String get sessionRequired => _pick(
    'Open a POS session before checkout',
    'افتح جلسة نقطة بيع قبل إتمام البيع',
  );
  String get sessionReport => _pick('Session Report', 'تقرير الجلسة');
  String get openSessions => _pick('Open', 'مفتوحة');
  String get closedSessions => _pick('Closed', 'مغلقة');
  String get sessionSummary => _pick('Session Summary', 'ملخص الجلسة');
  String get salesCount => _pick('Sales Count', 'عدد المبيعات');
  String get cashSales => _pick('Cash Sales', 'مبيعات نقدية');
  String get creditSales => _pick('Credit Sales', 'مبيعات آجلة');
  String get paymentMethodName => _pick('Name', 'الاسم');
  String get paymentMethodKind => _pick('Type', 'النوع');
  String get linkedAccount => _pick('Linked Account', 'الحساب المرتبط');
  String get addTransfer => _pick('New Transfer', 'تحويل جديد');
  String get transferAmount => _pick('Amount', 'المبلغ');
  String get transferDescription => _pick('Description', 'الوصف');
  String get statementSaved => _pick(
    'Opening balance journal posted',
    'تم ترحيل قيد الأرصدة الافتتاحية',
  );
  String get unbalancedOpening => _pick(
    'Total debits must equal total credits',
    'يجب أن يتساوى إجمالي المدين مع إجمالي الدائن',
  );
  String get saveOpeningBalances =>
      _pick('Post Opening Balances', 'ترحيل الأرصدة الافتتاحية');
  String get periodClosedSuccess => _pick('Period closed', 'تم إغلاق الفترة');
  String get closingEntryNote => _pick(
    'Closing entries transfer income and expense balances to retained earnings for the selected period.',
    'تنقل قيود الإقفال أرصدة الإيرادات والمصروفات إلى الأرباح المحتجزة للفترة المحددة.',
  );
  String get postClosingEntry =>
      _pick('Post Closing Entry', 'ترحيل قيد الإقفال');
  String get closingEntryPosted =>
      _pick('Closing entry posted', 'تم ترحيل قيد الإقفال');
  String get noClosingBalance => _pick(
    'No income or expense balances to close for this period',
    'لا توجد أرصدة إيرادات أو مصروفات لإقفالها في هذه الفترة',
  );

  // Settings / security / misc
  String get organizationName => _pick('Organization Name', 'اسم المنشأة');
  String get saveSettings => _pick('Save Settings', 'حفظ الإعدادات');
  String get settingsSaved => _pick('Settings saved', 'تم حفظ الإعدادات');
  String get enabled => _pick('Enabled', 'مفعل');
  String get disabled => _pick('Disabled', 'معطل');
  String get yesNo => _pick('Yes / No', 'نعم / لا');
  String get invoicePrefix => _pick('Invoice Prefix', 'بادئة الفاتورة');
  String get defaultTaxRate =>
      _pick('Default Tax Rate', 'نسبة الضريبة الافتراضية');
  String get lowStockThreshold =>
      _pick('Low Stock Threshold', 'حد المخزون المنخفض');
  String get receiptFooter => _pick('Receipt Footer', 'تذييل الإيصال');
  String get invoiceTerms => _pick('Invoice Terms', 'شروط الفاتورة');
  String get autoPostJournals =>
      _pick('Auto-post journals', 'ترحيل القيود تلقائيًا');
  String get allowNegativeStock =>
      _pick('Allow negative stock', 'السماح بالمخزون السالب');
  String get defaultWarehouse =>
      _pick('Default Warehouse', 'المستودع الافتراضي');
  String get defaultBranch => _pick('Default Branch', 'الفرع الافتراضي');
  String get creditLimitDefault =>
      _pick('Default Credit Limit', 'حد الائتمان الافتراضي');
  String get paymentTermsDefault =>
      _pick('Default Payment Terms (days)', 'شروط السداد الافتراضية (أيام)');
  String get fiscalYearStart =>
      _pick('Fiscal Year Start Month', 'شهر بداية السنة المالية');
  String get decimalPlaces => _pick('Decimal Places', 'عدد الخانات العشرية');
  String get dateFormat => _pick('Date Format', 'صيغة التاريخ');
  String get numberLocale => _pick('Number Locale', 'لغة الأرقام');
  String get timezone => _pick('Timezone', 'المنطقة الزمنية');
  String get taxAuthority => _pick('Tax Authority', 'الهيئة الضريبية');
  String get taxRegistration =>
      _pick('Tax Registration Number', 'الرقم الضريبي');
  String get eInvoiceEnabled =>
      _pick('Enable E-Invoicing', 'تفعيل الفوترة الإلكترونية');
  String get eInvoiceEnvironment => _pick('Environment', 'البيئة');
  String get eInvoiceCertificate =>
      _pick('Certificate Reference', 'مرجع الشهادة');
  String get eInvoiceEndpoint => _pick('API Endpoint', 'عنوان الخدمة');
  String get backupPath => _pick('Backup Folder', 'مجلد النسخ الاحتياطي');
  String get autoBackup => _pick('Automatic Backup', 'نسخ احتياطي تلقائي');
  String get backupIntervalDays =>
      _pick('Backup Interval (days)', 'فترة النسخ الاحتياطي (أيام)');
  String get notificationLowStock =>
      _pick('Low stock notifications', 'إشعارات المخزون المنخفض');
  String get notificationOverdue =>
      _pick('Overdue invoice notifications', 'إشعارات الفواتير المتأخرة');
  String get notificationExpiry =>
      _pick('Expiry notifications', 'إشعارات انتهاء الصلاحية');
  String get notificationDailySummary =>
      _pick('Daily summary', 'الملخص اليومي');
  String get printerPaperSize => _pick('Paper Size', 'حجم الورق');
  String get printerCopies => _pick('Copies', 'عدد النسخ');
  String get printerAutoPrint =>
      _pick('Auto print after sale', 'طباعة تلقائية بعد البيع');
  String get importHint => _pick(
    'Import contacts or products from a UTF-8 CSV file. The first row must be headers.',
    'استورد العملاء أو المنتجات من ملف CSV بترميز UTF-8. يجب أن يحتوي الصف الأول على العناوين.',
  );
  String get importType => _pick('Import Type', 'نوع البيانات');
  String get chooseFile => _pick('Choose CSV File', 'اختر ملف CSV');
  String get importRun => _pick('Import', 'استيراد');
  String get importSuccess =>
      _pick('Rows imported successfully', 'تم استيراد الصفوف بنجاح');
  String get exportHint => _pick(
    'Export business data as CSV files stored in the application documents folder.',
    'صدّر بيانات الأعمال كملفات CSV في مجلد مستندات التطبيق.',
  );
  String get exportContacts =>
      _pick('Export Contacts CSV', 'تصدير العملاء CSV');
  String get exportProducts =>
      _pick('Export Products CSV', 'تصدير المنتجات CSV');
  String get exportStock => _pick('Export Stock CSV', 'تصدير المخزون CSV');
  String get exportDone => _pick('Export completed', 'تم التصدير بنجاح');
  String get apiServerUrl => _pick('Backend URL', 'رابط الخادم');
  String get apiAnonKey => _pick('Anon Key', 'المفتاح العام');
  String get apiSaveConfig => _pick('Save Integration', 'حفظ التكامل');
  String get apiConfigSaved => _pick(
    'Integration settings saved securely on device',
    'تم حفظ إعدادات التكامل بأمان على الجهاز',
  );
  String get apiSyncNow => _pick('Sync Now', 'مزامنة الآن');
  String get apiNote => _pick(
    'Secrets are stored only in the device secure storage and are never written to source code.',
    'تُحفظ المفاتيح في التخزين الآمن للجهاز فقط ولا تُكتب في الشيفرة المصدرية.',
  );
  String get importRequiredType =>
      _pick('Select an import type first', 'اختر نوع الاستيراد أولًا');
  String get fileReadError =>
      _pick('Could not read the selected file', 'تعذرت قراءة الملف المحدد');
  String get printPreview => _pick('Print Preview', 'معاينة الطباعة');
  String get noVersionInfo =>
      _pick('Could not load release notes', 'تعذر تحميل ملاحظات الإصدار');
  String get checkUpdateAgain =>
      _pick('Check for Updates', 'التحقق من التحديثات');
  String get currentReleaseNotes => _pick('Release Notes', 'ملاحظات الإصدار');
  String get supportEmail => _pick('support@muss.app', 'support@muss.app');
  String get supportIntro => _pick(
    'Technical support and troubleshooting',
    'الدعم الفني وحل المشكلات',
  );
  String get systemDiagnostics => _pick('System Diagnostics', 'تشخيص النظام');
  String get databaseTables => _pick('Database Tables', 'جداول قاعدة البيانات');
  String get pendingSyncEvents =>
      _pick('Pending Sync Events', 'أحداث المزامنة المعلقة');
  String get connectivityStatus => _pick('Connectivity', 'حالة الاتصال');
  String get rolePermissions => _pick('Role Permissions', 'صلاحيات الدور');
  String get systemRoles => _pick('System Roles', 'الأدوار النظامية');
  String get customRoles => _pick('Custom Roles', 'الأدوار المخصصة');
  String get addRole => _pick('Add Role', 'إضافة دور');
  String get roleName => _pick('Role Name', 'اسم الدور');
  String get selectAll => _pick('Select All', 'تحديد الكل');
  String get clearAll => _pick('Clear All', 'مسح الكل');
  String get noActivity =>
      _pick('No activity recorded yet', 'لا يوجد نشاط مسجل بعد');
  String get noLoginHistory => _pick(
    'No login attempts recorded yet',
    'لا توجد محاولات تسجيل دخول مسجلة',
  );
  String get success => _pick('Success', 'ناجح');
  String get failedLogin => _pick('Failed', 'فاشل');
  String get device => _pick('Device', 'الجهاز');
  String get branchSales => _pick('Sales', 'المبيعات');
  String get branchPurchases => _pick('Purchases', 'المشتريات');
  String get branchExpenses => _pick('Expenses', 'المصروفات');
  String get branchProfit => _pick('Net Profit', 'صافي الربح');
  String get branchInvoices => _pick('Invoices', 'الفواتير');
  String get performanceNote => _pick(
    'Calculated from posted journals and documents for each branch',
    'تُحتسب من القيود المرحلة والمستندات لكل فرع',
  );
  String get selectAccountRequired => _pick('Select an account', 'اختر حسابًا');
  String get selectWarehouseRequired =>
      _pick('Select a warehouse', 'اختر مستودعًا');
  String get selectProductRequired => _pick('Select a product', 'اختر منتجًا');
  String get currentQuantity => _pick('Current Quantity', 'الكمية الحالية');
  String get adjustmentPosted =>
      _pick('Stock adjustment posted', 'تم ترحيل تسوية المخزون');
  String get stockCountSaved => _pick(
    'Stock count saved and difference adjusted',
    'تم حفظ الجرد وتسوية الفرق',
  );
  String get noDifference =>
      _pick('No difference to adjust', 'لا يوجد فرق للتسوية');
  String get transferWorkflowSaved =>
      _pick('Stock transfer posted', 'تم ترحيل تحويل المخزون');
  String get referenceNumber => _pick('Reference Number', 'رقم المرجع');
  String get value => _pick('Value', 'القيمة');
  String get noExpiryLots =>
      _pick('No expiry-tracked stock yet', 'لا توجد كميات متتبعة الصلاحية بعد');
  String get expired => _pick('Expired', 'منتهي الصلاحية');
  String get expiringSoon => _pick('Expiring Soon', 'قارب على الانتهاء');
  String get valid => _pick('Valid', 'ساري');
  String get productsWithoutBarcode =>
      _pick('Products without barcode', 'منتجات بدون باركود');
  String get saveBarcode => _pick('Save Barcode', 'حفظ الباركود');
  String get barcodeSaved => _pick('Barcode saved', 'تم حفظ الباركود');
  String get noProducts => _pick('No products yet', 'لا توجد منتجات بعد');
  String get openCustomer => _pick('Customer', 'العميل');
  String get openSupplier => _pick('Supplier', 'المورد');
  String get createdBy => _pick('Created By', 'أنشئ بواسطة');
  String get profit => _pick('Profit', 'الربح');
  String get margin => _pick('Margin', 'الهامش');
  String get contactStatementNote => _pick(
    'Balances are computed from posted ledgers',
    'تُحتسب الأرصدة من القيود المرحلة',
  );
  String get customReportNote => _pick(
    'Build a report by choosing a report type and filters above',
    'أنشئ تقريرًا باختيار نوع التقرير وعوامل التصفية أعلاه',
  );
  String get notAvailable => _pick('Not available', 'غير متاح');
  String get sessionClosedHint => _pick(
    'Count the cash drawer and close the session to reconcile expected cash.',
    'عدّ النقد في الصندوق وأغلق الجلسة لمطابقة النقد المتوقع.',
  );

  // Extended modules, workflows, statements and settings.
  String get allWarehouses => _pick('All Warehouses', 'كل المستودعات');
  String get allPeriods => _pick('All Periods', 'كل الفترات');
  String get unitCost => _pick('Unit Cost', 'تكلفة الوحدة');
  String get totalCost => _pick('Total Cost', 'التكلفة الإجمالية');
  String get stockValue => _pick('Stock Value', 'قيمة المخزون');
  String get movementType => _pick('Movement Type', 'نوع الحركة');
  String get inbound => _pick('Inbound', 'إدخال');
  String get outbound => _pick('Outbound', 'إخراج');
  String get supplierStatements =>
      _pick('Supplier Statements', 'كشوف حساب الموردين');
  String get selectCustomer => _pick('Select Customer', 'اختر العميل');
  String get selectSupplier => _pick('Select Supplier', 'اختر المورد');
  String get runningBalance => _pick('Running Balance', 'الرصيد التراكمي');
  String get noStatementData =>
      _pick('No transactions for this contact', 'لا توجد حركات لهذه الجهة');
  String get deviceInfo => _pick('Device Info', 'معلومات الجهاز');
  String get roleSaved => _pick('Role saved', 'تم حفظ الدور');
  String get copyDiagnostics => _pick('Copy Diagnostics', 'نسخ التشخيص');
  String get diagnosticsCopied =>
      _pick('Diagnostics copied to clipboard', 'تم نسخ التشخيص إلى الحافظة');
  String get databaseIntegrity =>
      _pick('Database Integrity', 'سلامة قاعدة البيانات');
  String get integrityOk =>
      _pick('Database integrity check passed', 'فحص سلامة قاعدة البيانات ناجح');
  String get openFullSettings =>
      _pick('Open Full Settings', 'فتح الإعدادات الكاملة');
  String get sortBy => _pick('Sort by', 'ترتيب حسب');
  String get reportCategory => _pick('Report Category', 'فئة التقرير');
  String get allReports => _pick('All Reports', 'كل التقارير');
  String get defaultLabel => _pick('Default', 'افتراضي');
  String get postOpeningBalances =>
      _pick('Post Opening Balances', 'ترحيل الأرصدة الافتتاحية');
  String get openingBalanceSaved =>
      _pick('Opening balance saved', 'تم حفظ الرصيد الافتتاحي');
  String get openingBalancesPosted => _pick(
    'Opening balances posted to the ledger',
    'تم ترحيل الأرصدة الافتتاحية إلى الدفتر',
  );
  String get retainedEarningsNote => _pick(
    'Revenue and expense accounts are closed to retained earnings.',
    'تُقفل حسابات الإيرادات والمصروفات في الأرباح المحتجزة.',
  );
  String get stockOut => _pick('Stock Out', 'إخراج مخزون');
  String get importLabel => _pick('Import', 'استيراد');
  String get exportLabel => _pick('Export', 'تصدير');
  String get releaseDate => _pick('Release Date', 'تاريخ الإصدار');
  String get changelog => _pick('Changelog', 'سجل التغييرات');
  String get permissionsUpdated =>
      _pick('Permissions updated', 'تم تحديث الصلاحيات');
  String get settingsCategorySaved =>
      _pick('Settings saved locally', 'تم حفظ الإعدادات محليًا');
  String get backupHint => _pick(
    'Use the full settings screen to export or restore a complete encrypted backup.',
    'استخدم شاشة الإعدادات الكاملة لتصدير أو استعادة نسخة احتياطية كاملة.',
  );
  String get integrationHint => _pick(
    'Cloud sync is optional. All data remains local and fully functional offline.',
    'المزامنة السحابية اختيارية. جميع البيانات محلية وتعمل دون اتصال.',
  );
  String get appearanceHint => _pick(
    'Choose light, dark or system theme and accent color.',
    'اختر المظهر الفاتح أو الداكن أو حسب النظام ولون الواجهة.',
  );
  String get themeSaved =>
      _pick('Theme preference applied', 'تم تطبيق تفضيل المظهر');
  String get localeSaved =>
      _pick('Language preference applied', 'تم تطبيق تفضيل اللغة');
  String get fieldName => _pick('Field Name', 'اسم الحقل');
  String get fieldOptions =>
      _pick('Options (comma separated)', 'الخيارات (مفصولة بفواصل)');
  String get defaultCurrency => _pick('Default Currency', 'العملة الافتراضية');
  String get defaultBranchLabel => _pick('Default Branch', 'الفرع الافتراضي');
  String get defaultWarehouseLabel =>
      _pick('Default Warehouse', 'المستودع الافتراضي');
  String get lowStockThresholdLabel =>
      _pick('Low Stock Threshold', 'حد المخزون المنخفض');
  String get allowNegative =>
      _pick('Allow negative stock', 'السماح بالمخزون السالب');
  String get autoPost =>
      _pick('Auto-post documents', 'ترحيل المستندات تلقائيًا');
  String get enableFeature => _pick('Enabled', 'مفعّل');
  String get defaultTaxLabel =>
      _pick('Default Tax Rate (%)', 'نسبة الضريبة الافتراضية (%)');
  String get paymentTermsLabel =>
      _pick('Default Payment Terms (days)', 'شروط الدفع الافتراضية (أيام)');
  String get creditLimitLabel =>
      _pick('Default Credit Limit', 'الحد الائتماني الافتراضي');
  String get dueDaysLabel => _pick('Invoice Due Days', 'أيام استحقاق الفاتورة');
  String get posDefaultCustomer =>
      _pick('Default POS Customer', 'عميل نقطة البيع الافتراضي');
  String get posAutoPrint =>
      _pick('Print receipt after sale', 'طباعة الإيصال بعد البيع');
  String get payrollDay => _pick('Payroll Day of Month', 'يوم صرف الرواتب');
  String get annualLeaveDays =>
      _pick('Annual Leave Days', 'أيام الإجازة السنوية');
  String get workingHours =>
      _pick('Working Hours per Day', 'ساعات العمل اليومية');
  String get eInvoiceNote => _pick(
    'Configure electronic invoicing endpoint and environment. Keep certificates secure.',
    'اضبط رابط الفوترة الإلكترونية والبيئة. احفظ الشهادات بأمان.',
  );
  String get printerNote => _pick(
    'Configure receipt and report printing preferences used across the app.',
    'اضبط تفضيلات طباعة الإيصالات والتقارير المستخدمة في التطبيق.',
  );
  String get notificationsNote => _pick(
    'Choose which in-app alerts and summaries are shown on the dashboard.',
    'اختر التنبيهات والملخصات التي تظهر في لوحة التحكم.',
  );
  String get securityNote2 => _pick(
    'All data is stored locally in SQLite. Role-based access control is enforced on routes and actions.',
    'تُحفظ جميع البيانات محليًا في SQLite. يُفرض التحكم بالوصول حسب الأدوار على المسارات والإجراءات.',
  );
  String get importDone => _pick('Import completed', 'تم الاستيراد');
  String get exportDoneMsg => _pick('Export completed', 'تم التصدير');
  String get backupNow => _pick('Backup Now', 'نسخ احتياطي الآن');
  String get restoreNow => _pick('Restore Backup', 'استعادة نسخة احتياطية');
  String get syncStatus => _pick('Sync Status', 'حالة المزامنة');
  String get noData => _pick('No data', 'لا توجد بيانات');
  String get viewStatement => _pick('View Statement', 'عرض الكشف');
  String get issueDate => _pick('Issue Date', 'تاريخ الإصدار');
  String get validity => _pick('Valid Until', 'صالح حتى');
  String get convertToInvoice =>
      _pick('Convert to Invoice', 'تحويل إلى فاتورة');
  String get documentConverted =>
      _pick('Document converted', 'تم تحويل المستند');
  String get card => _pick('Card', 'بطاقة');
  String get other => _pick('Other', 'أخرى');
  String get today => _pick('Today', 'اليوم');
  String get yesterday => _pick('Yesterday', 'أمس');
  String get customerBalance => _pick('Customer Balance', 'رصيد العميل');
  String get supplierBalance => _pick('Supplier Balance', 'رصيد المورد');
  String get stockQuantity => _pick('Stock Quantity', 'كمية المخزون');
  String get lowStockOnly => _pick('Low stock only', 'المخزون المنخفض فقط');
  String get expiryHorizon =>
      _pick('Expiry Horizon (days)', 'أفق انتهاء الصلاحية (أيام)');
  String get printed => _pick('Printed', 'مطبوع');
  String get saveAndPost => _pick('Save & Post', 'حفظ وترحيل');
  String get noFinancialPeriods =>
      _pick('No financial periods configured', 'لا توجد فترات مالية');
  String get addFinancialPeriod =>
      _pick('Add Financial Period', 'إضافة فترة مالية');
  String get periodName => _pick('Period Name', 'اسم الفترة');
  String get periodStart => _pick('Start Date', 'تاريخ البداية');
  String get periodEnd => _pick('End Date', 'تاريخ النهاية');
  String get periodCreated =>
      _pick('Financial period created', 'تم إنشاء الفترة المالية');
  String get periodReopened =>
      _pick('Financial period reopened', 'تم إعادة فتح الفترة المالية');
  String get confirmClosePeriod => _pick(
    'Close this financial period for new postings?',
    'هل تريد إغلاق هذه الفترة المالية أمام الترحيلات الجديدة؟',
  );
  String get confirmReopenPeriod => _pick(
    'Reopen this financial period?',
    'هل تريد إعادة فتح هذه الفترة المالية؟',
  );
  String get closePeriodSuccess =>
      _pick('Financial period closed', 'تم إغلاق الفترة المالية');
  String get attendanceStatus => _pick('Attendance Status', 'حالة الحضور');
  String get present => _pick('Present', 'حاضر');
  String get absent => _pick('Absent', 'غائب');
  String get late => _pick('Late', 'متأخر');
  String get onLeave => _pick('On Leave', 'في إجازة');
  String get pendingApproval => _pick('Pending Approval', 'بانتظار الموافقة');
  String get rejected => _pick('Rejected', 'مرفوض');
  String get approveLeave => _pick('Approve', 'موافقة');
  String get rejectLeave => _pick('Reject', 'رفض');
  String get leaveApproved =>
      _pick('Leave request approved', 'تمت الموافقة على طلب الإجازة');
  String get leaveRejected =>
      _pick('Leave request rejected', 'تم رفض طلب الإجازة');
  String get annual => _pick('Annual', 'سنوية');
  String get sick => _pick('Sick', 'مرضية');
  String get unpaid => _pick('Unpaid', 'بدون راتب');
  String get activeContract => _pick('Active', 'نشط');
  String get endedContract => _pick('Ended', 'منتهي');
  String get openRoles => _pick('Open Roles', 'الأدوار المتاحة');
  String get roleNameRequired =>
      _pick('Role name is required', 'اسم الدور مطلوب');
  String get clearFilters => _pick('Clear Filters', 'مسح التصفية');
  String get noReportsMatch =>
      _pick('No reports match the search', 'لا توجد تقارير تطابق البحث');
  String get printReport => _pick('Print', 'طباعة');
  String get salesReportTitle => _pick('Sales Report', 'تقرير المبيعات');
  String get purchaseReportTitle => _pick('Purchase Report', 'تقرير المشتريات');
  String get customerBalancesReport =>
      _pick('Customer Balances', 'أرصدة العملاء');
  String get supplierBalancesReport =>
      _pick('Supplier Balances', 'أرصدة الموردين');
  String get inventoryValuationReport =>
      _pick('Inventory Valuation', 'تقييم المخزون');
  String get lowStockReport =>
      _pick('Low Stock Report', 'تقرير المخزون المنخفض');
  String get stockMovementsReport => _pick('Stock Movements', 'حركات المخزون');
  String get hrReportTitle =>
      _pick('HR & Payroll Report', 'تقرير الموارد البشرية والرواتب');
  String get customReportTitle => _pick('Custom Report', 'تقرير مخصص');
  String get profitAndLossReport => _pick('Profit & Loss', 'الأرباح والخسائر');
  String get balanceSheetReport => _pick('Balance Sheet', 'الميزانية العمومية');
  String get cashFlowReport => _pick('Cash Flow', 'التدفقات النقدية');
  String get taxReportTitle => _pick('Tax Report', 'تقرير الضرائب');
  String get attendanceSummary => _pick('Attendance Summary', 'ملخص الحضور');
  String get loansSummary =>
      _pick('Employee Loans & Advances', 'سلف وعهد الموظفين');
  String get payrollSummary => _pick('Payroll Summary', 'ملخص الرواتب');
  String get noPayrollData =>
      _pick('No payroll records yet', 'لا توجد سجلات رواتب بعد');
  String get moreActions => _pick('More Actions', 'إجراءات أخرى');
  String get lineCount => _pick('Lines', 'الأسطر');
  String get documentDetails => _pick('Document Details', 'تفاصيل المستند');
  String get activityDetails => _pick('Activity Details', 'تفاصيل النشاط');
  String get entityType => _pick('Entity Type', 'نوع الكيان');
  String get entityId => _pick('Entity ID', 'معرف الكيان');
  String get time => _pick('Time', 'الوقت');
  String get open => _pick('Open', 'فتح');
  String get sessionInfo => _pick('Session Info', 'معلومات الجلسة');
  String get cashExpectedNote => _pick(
    'Expected cash = opening balance + POS receipts linked to the session.',
    'النقد المتوقع = الرصيد الافتتاحي + المقبوضات المرتبطة بالجلسة.',
  );
  String get stockAdjustmentHint => _pick(
    'Positive quantity increases stock, negative decreases it. A balanced journal is posted automatically.',
    'الكمية الموجبة تزيد المخزون والسالبة تنقصه. يُرحّل قيد متوازن تلقائيًا.',
  );
  String get stockTransferHint => _pick(
    'Moves stock at average cost without changing total inventory value.',
    'ينقل المخزون بمتوسط التكلفة دون تغيير إجمالي قيمة المخزون.',
  );
  String get stockCountHint => _pick(
    'Enter the counted quantity; any difference is posted as an adjustment.',
    'أدخل الكمية المجرودة؛ يُرحّل أي فرق كتسوية مخزون.',
  );
  String get goodsReceiptHint => _pick(
    'Receives stock into the warehouse at the given unit cost.',
    'يستلم المخزون إلى المستودع بتكلفة الوحدة المحددة.',
  );
  String get openingBalanceHint => _pick(
    'Stage debit or credit balances per account, then post them as one balanced opening journal.',
    'أدخل الأرصدة المدينة أو الدائنة لكل حساب ثم رحّلها كقيد افتتاحي متوازن.',
  );
  String get openingBalanceUnbalanced => _pick(
    'Total debits must equal total credits before posting.',
    'يجب أن يتساوى مجموع المدين مع مجموع الدائن قبل الترحيل.',
  );
  String get transferHint => _pick(
    'Transfers funds between two cash or bank accounts with a balanced journal.',
    'ينقل الأموال بين حسابي نقدية أو بنك بقيد متوازن.',
  );
  String get cashAccountType => _pick('Account Type', 'نوع الحساب');
  String get cashbox => _pick('Cashbox', 'صندوق النقدية');
  String get bankAccount => _pick('Bank Account', 'حساب بنكي');
  String get accountNumberLabel => _pick('Account Number', 'رقم الحساب');
  String get defaultCashAccount =>
      _pick('Default Cash Account', 'حساب النقدية الافتراضي');
  String get cashAccountSaved =>
      _pick('Cash account saved', 'تم حفظ حساب النقدية');
  String get defaultPrinter => _pick('Default Printer', 'الطابعة الافتراضية');
  String get paperSize => _pick('Paper Size', 'حجم الورق');
  String get copies => _pick('Copies', 'عدد النسخ');
  String get autoPrint => _pick('Auto Print', 'طباعة تلقائية');
  String get dailySummary => _pick('Daily Summary', 'الملخص اليومي');
  String get overdueNotif => _pick('Overdue Invoices', 'الفواتير المتأخرة');
  String get expiryNotif => _pick('Expiry Alerts', 'تنبيهات الصلاحية');
  String get lowStockNotif =>
      _pick('Low Stock Alerts', 'تنبيهات المخزون المنخفض');
  String get dateFormatLabel => _pick('Date Format', 'تنسيق التاريخ');
  String get numberLocaleLabel => _pick('Number Locale', 'لغة الأرقام');
  String get decimalPlacesLabel => _pick('Decimal Places', 'المنازل العشرية');
  String get timezoneLabel => _pick('Timezone', 'المنطقة الزمنية');
  String get accentColor => _pick('Accent Color', 'لون الواجهة');
  String get lightTheme => _pick('Light', 'فاتح');
  String get darkTheme => _pick('Dark', 'داكن');
  String get systemTheme => _pick('System', 'النظام');
  String get appLanguage => _pick('Application Language', 'لغة التطبيق');
  String get companyDetails => _pick('Company Details', 'بيانات المنشأة');
  String get defaultSettings => _pick('Defaults', 'الإعدادات الافتراضية');
  String get moduleSettings => _pick('Module Settings', 'إعدادات الوحدة');
  String get stockSettings => _pick('Stock Settings', 'إعدادات المخزون');
  String get invoiceSettings => _pick('Invoice Settings', 'إعدادات الفواتير');
  String get receiptSettings => _pick('Receipt Settings', 'إعدادات الإيصالات');
  String get accountingOptions =>
      _pick('Accounting Options', 'خيارات المحاسبة');
  String get hrOptions => _pick('HR Options', 'خيارات الموارد البشرية');
  String get taxOptions => _pick('Tax Options', 'خيارات الضريبة');
  String get integrationStatus => _pick('Integration Status', 'حالة التكامل');
  String get configured => _pick('Configured', 'مُعد');
  String get notConfiguredLabel => _pick('Not Configured', 'غير مُعد');
  String get backupStatus => _pick('Backup Status', 'حالة النسخ الاحتياطي');
  String get lastBackup => _pick('Last Backup', 'آخر نسخة احتياطية');
  String get never => _pick('Never', 'أبدًا');
  String get availableBalance => _pick('Available Balance', 'الرصيد المتاح');
  String get selectPeriod => _pick('Select Period', 'اختر الفترة');
  String get noOpenPeriod =>
      _pick('No open financial period', 'لا توجد فترة مالية مفتوحة');
  String get periodClosed => _pick('Closed', 'مغلق');
  String get periodOpen => _pick('Open', 'مفتوح');
  String get closePeriodLabel => _pick('Close Period', 'إغلاق الفترة');
  String get documentNumber => _pick('Document Number', 'رقم المستند');
  String get documentDate => _pick('Document Date', 'تاريخ المستند');
  String get amountDue => _pick('Amount Due', 'المبلغ المستحق');
  String get overdue => _pick('Overdue', 'متأخر');
  String get paidStatus => _pick('Paid', 'مدفوع');
  String get partiallyPaid => _pick('Partially Paid', 'مدفوع جزئيًا');
  String get invoiceStatus => _pick('Invoice Status', 'حالة الفاتورة');
  String get applyFilters => _pick('Apply Filters', 'تطبيق التصفية');
  String get refreshData => _pick('Refresh', 'تحديث');
  String get noMovements =>
      _pick('No stock movements yet', 'لا توجد حركات مخزون بعد');
  String get noTransfers => _pick('No transfers yet', 'لا توجد تحويلات بعد');
  String get noAdjustments =>
      _pick('No stock adjustments yet', 'لا توجد تسويات مخزون بعد');
  String get noCounts => _pick('No stock counts yet', 'لا توجد عمليات جرد بعد');
  String get noReceipts =>
      _pick('No goods receipts yet', 'لا توجد سندات استلام بعد');
  String get noSessions =>
      _pick('No POS sessions yet', 'لا توجد جلسات نقطة بيع بعد');
  String get noDevices =>
      _pick('No POS devices yet', 'لا توجد أجهزة نقطة بيع بعد');
  String get noPayments =>
      _pick('No payments recorded yet', 'لا توجد مدفوعات مسجلة بعد');
  String get noOpeningBalances =>
      _pick('No opening balances staged', 'لا توجد أرصدة افتتاحية');
  String get noRoles => _pick('No custom roles yet', 'لا توجد أدوار مخصصة بعد');
  String get noTemplates =>
      _pick('No templates saved yet', 'لا توجد قوالب محفوظة بعد');
  String get addTemplate => _pick('Add Template', 'إضافة قالب');
  String get templateName => _pick('Template Name', 'اسم القالب');
  String get templateContent => _pick('Template Content', 'محتوى القالب');
  String get defaultTemplateLabel =>
      _pick('Default Template', 'القالب الافتراضي');
  String get templatesHint => _pick(
    'Reusable content templates by category, stored locally.',
    'قوالب محتوى قابلة لإعادة الاستخدام حسب الفئة ومحفوظة محليًا.',
  );
  String get openDocumentTemplates =>
      _pick('Open Document Templates', 'فتح قوالب المستندات');
  String get supportContactHint => _pick(
    'For help, contact the support team or review diagnostics below.',
    'للمساعدة تواصل مع فريق الدعم أو راجع التشخيص أدناه.',
  );
  String get diagnosticsHint => _pick(
    'Share diagnostics with support if you encounter an issue.',
    'شارك التشخيص مع الدعم عند مواجهة مشكلة.',
  );
  String get databaseVersion =>
      _pick('Database Version', 'إصدار قاعدة البيانات');
  String get appVersionLabel => _pick('App Version', 'إصدار التطبيق');
  String get platformLabel => _pick('Platform', 'المنصة');
  String get recordsCount => _pick('Records', 'السجلات');
  String get copy => _pick('Copy', 'نسخ');
  String get copied => _pick('Copied', 'تم النسخ');
  String get checkIntegrity => _pick('Check Integrity', 'فحص السلامة');
  String get aboutMuss => _pick('About MUSS', 'عن MUSS');
  String get aboutText => _pick(
    'MUSS is a complete offline-first accounting and business management system with double-entry accounting, inventory, POS, HR, and bilingual support.',
    'MUSS نظام محاسبي متكامل لإدارة الأعمال يعمل دون اتصال مع محاسبة القيد المزدوج والمخزون ونقطة البيع والموارد البشرية ودعم اللغتين.',
  );
  String get releaseHistory => _pick('Release History', 'سجل الإصدارات');
  String get newInVersion => _pick('What is new', 'الجديد في الإصدار');
  String get noReleaseNotes => _pick(
    'No release notes available for this version.',
    'لا توجد ملاحظات إصدار لهذا الإصدار.',
  );
  String get retryConnection => _pick('Retry', 'إعادة المحاولة');
  String get emailSupport => _pick('Email Support', 'البريد الإلكتروني للدعم');
  String get website => _pick('Website', 'الموقع الإلكتروني');
  String get documentation => _pick('Documentation', 'الدليل');
  String get createdSuccessfully =>
      _pick('Created successfully', 'تم الإنشاء بنجاح');
  String get updatedSuccessfully =>
      _pick('Updated successfully', 'تم التحديث بنجاح');
  String get selectDateRange => _pick('Select date range', 'حدد الفترة');
  String get allTime => _pick('All Time', 'كل الفترات');
  String get net => _pick('Net', 'الصافي');
  String get paidAmount => _pick('Paid Amount', 'المبلغ المدفوع');
  String get remainingAmount => _pick('Remaining', 'المتبقي');
  String get dateFrom => _pick('From Date', 'من تاريخ');
  String get dateTo => _pick('To Date', 'إلى تاريخ');
  String get searchCustomer => _pick('Search customer', 'بحث عن عميل');
  String get searchSupplier => _pick('Search supplier', 'بحث عن مورد');
  String get unknown => _pick('Unknown', 'غير معروف');
  String get yesConfirm => _pick('Yes', 'نعم');
  String get noCancel => _pick('No', 'لا');

  String get allowances => _pick('Allowances', 'البدلات');
  String get deductions => _pick('Deductions', 'الاستقطاعات');
  String get number => _pick('Number', 'الرقم');
  String get variants => _pick('Product Variants', 'متغيرات المنتجات');
  String get adjustment => _pick('Adjustment', 'تسوية');

  String get receipts => _pick('Receipts', 'المقبوضات');

  String get posMenu => _pick('POS', 'نقطة البيع');

  String get supplierPayments => _pick('Supplier Payments', 'مدفوعات الموردين');
}
