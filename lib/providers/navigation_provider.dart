import 'package:flutter/material.dart';

class NavigationProvider with ChangeNotifier {
  int _mainIndex = 0;
  int _activitySubIndex = 0;
  int _planningSubIndex = 0;

  int get mainIndex => _mainIndex;
  int get activitySubIndex => _activitySubIndex;
  int get planningSubIndex => _planningSubIndex;

  void setMainIndex(int index) {
    _mainIndex = index;
    notifyListeners();
  }

  void setActivityTab(int subIndex) {
    _mainIndex = 1; // 1 is Activity tab
    _activitySubIndex = subIndex;
    notifyListeners();
  }

  void setPlanningTab(int subIndex) {
    _mainIndex = 3; // 3 is Planning tab
    _planningSubIndex = subIndex; // 0: Overview, 1: Bills, 2: Goals, 3: Net Worth
    notifyListeners();
  }
}
