/// Clean bilingual dictionary (Arabic & English) for Bawabet Al-Basrah Mobile.
class AppStrings {
  final bool isAr;
  const AppStrings(this.isAr);

  String get appName => isAr ? 'بوابة البصرة' : 'Bawabet Al-Basrah';
  String get username => isAr ? 'اسم المستخدم' : 'Username';
  String get password => isAr ? 'كلمة المرور' : 'Password';
  String get signIn => isAr ? 'تسجيل الدخول' : 'Sign In';
  String get enterUsername => isAr ? 'يرجى إدخال اسم المستخدم' : 'Please enter username';
  String get enterPassword => isAr ? 'يرجى إدخال كلمة المرور' : 'Please enter password';

  // Account & Settings Sheet
  String get accountAndPrefs => isAr ? 'الحساب والتفضيلات' : 'Account & Preferences';
  String get darkMode => isAr ? 'الوضع الداكن' : 'Dark Mode';
  String get language => isAr ? 'اللغة' : 'Language';
  String get installApp => isAr ? 'تثبيت التطبيق على الهاتف' : 'Install App';
  String get logout => isAr ? 'تسجيل الخروج' : 'Sign Out';
  String get logoutConfirm => isAr ? 'هل تريد تسجيل الخروج من حسابك؟' : 'Sign out of your account?';
  String get cancel => isAr ? 'إلغاء' : 'Cancel';
  String get confirmLogout => isAr ? 'خروج' : 'Sign Out';

  // Notifications
  String get notifications => isAr ? 'الإشعارات' : 'Notifications';
  String get noNotifications => isAr ? 'لا توجد إشعارات جديدة' : 'No new notifications';
}
