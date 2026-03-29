import 'package:flutter/material.dart';

enum AppLang { en, ur }

class AppLangController extends ChangeNotifier {
  AppLang _lang = AppLang.en;

  AppLang get lang => _lang;

  bool get isUrdu => _lang == AppLang.ur;

  TextDirection get direction =>
      _lang == AppLang.ur ? TextDirection.rtl : TextDirection.ltr;

  void setLang(AppLang newLang) {
    if (_lang == newLang) return;
    _lang = newLang;
    notifyListeners();
  }
}

class AppLangScope extends InheritedNotifier<AppLangController> {
  const AppLangScope({
    super.key,
    required AppLangController controller,
    required Widget child,
  }) : super(notifier: controller, child: child);

  static AppLangController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppLangScope>();

    if (scope == null) {
      throw Exception(
          'AppLangScope not found. Wrap your app with AppLangScope.');
    }

    return scope.notifier!;
  }
}

String t(BuildContext context, String key) {
  final lang = AppLangScope.of(context).lang;
  return _translations[key]?[lang] ?? key;
}

const Map<String, Map<AppLang, String>> _translations = {
  // HOME
  'home': {
    AppLang.en: 'Home',
    AppLang.ur: 'ہوم',
  },

  'logout': {
    AppLang.en: 'Logout',
    AppLang.ur: 'لاگ آؤٹ',
  },

  'tagline': {
    AppLang.en: 'Learn • Practice • Evaluate',
    AppLang.ur: 'سیکھیں • پریکٹس کریں • ٹیسٹ دیں',
  },

  // MODULES
  'learning_module': {
    AppLang.en: 'Learning Module',
    AppLang.ur: 'سیکھنے کا ماڈیول',
  },

  'evaluation_module': {
    AppLang.en: 'Evaluation Module',
    AppLang.ur: 'ٹیسٹ ماڈیول',
  },

  'progress': {
    AppLang.en: 'Progress',
    AppLang.ur: 'پروگریس',
  },

  'profile_management': {
    AppLang.en: 'Profile Management',
    AppLang.ur: 'پروفائل مینجمنٹ',
  },

  // LANGUAGE SWITCH
  'english': {
    AppLang.en: 'EN',
    AppLang.ur: 'EN',
  },

  'urdu': {
    AppLang.en: 'UR',
    AppLang.ur: 'UR',
  },

  // RESUME TEST DIALOG
  'resume_test_title': {
    AppLang.en: 'Resume Test?',
    AppLang.ur: 'ٹیسٹ دوبارہ شروع کریں؟',
  },

  'grade': {
    AppLang.en: 'Grade',
    AppLang.ur: 'گریڈ',
  },

  'test': {
    AppLang.en: 'Test',
    AppLang.ur: 'ٹیسٹ',
  },

  'sign': {
    AppLang.en: 'Sign',
    AppLang.ur: 'اشارہ',
  },

  'time_left': {
    AppLang.en: 'Time left',
    AppLang.ur: 'باقی وقت',
  },

  'resume': {
    AppLang.en: 'Resume',
    AppLang.ur: 'جاری رکھیں',
  },

  'no': {
    AppLang.en: 'No',
    AppLang.ur: 'نہیں',
  },

  // LOGIN PAGE
  'email': {
    AppLang.en: 'Email',
    AppLang.ur: 'ای میل',
  },

  'password': {
    AppLang.en: 'Password',
    AppLang.ur: 'پاس ورڈ',
  },

  'login': {
    AppLang.en: 'Login',
    AppLang.ur: 'لاگ ان',
  },

  'signup': {
    AppLang.en: 'Sign Up',
    AppLang.ur: 'اکاؤنٹ بنائیں',
  },

  'forgot_password': {
    AppLang.en: 'Forgot Password?',
    AppLang.ur: 'پاس ورڈ بھول گئے؟',
  },

  'no_account': {
    AppLang.en: 'No account?',
    AppLang.ur: 'اکاؤنٹ نہیں ہے؟',
  },
};