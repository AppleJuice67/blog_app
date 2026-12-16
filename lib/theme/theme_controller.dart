import 'package:flutter/foundation.dart';

import 'app_theme.dart';

/// Holds the active theme. Persistence is added in the selector step.
class ThemeController extends ChangeNotifier {
  ThemeController({AppThemeId initial = AppThemeId.notebook}) : _id = initial;

  AppThemeId _id;

  AppThemeId get id => _id;
  AppTheme get theme => AppTheme.of(_id);

  void select(AppThemeId id) {
    if (id == _id) return;
    _id = id;
    notifyListeners();
  }
}
