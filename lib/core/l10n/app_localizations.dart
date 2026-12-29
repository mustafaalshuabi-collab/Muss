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
  String get appUpdates => isArabic ? 'تحديثات التطبيق' : 'App Updates';
  String get currentVersion =>
      isArabic ? 'الإصدار الحالي' : 'Current version';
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
  String get remindMeLater =>
      isArabic ? 'ذكّرني لاحقًا' : 'Remind Me Later';
  String get restartAndInstall =>
      isArabic ? 'إعادة التشغيل والتثبيت' : 'Restart & Install';
  String get installUpdate =>
      isArabic ? 'تثبيت التحديث' : 'Install Update';
  String get openInstallSettings => isArabic
      ? 'فتح إعدادات السماح بالتثبيت'
      : 'Open Install Settings';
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
  String get cancelDownload =>
      isArabic ? 'إلغاء التنزيل' : 'Cancel Download';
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
}
