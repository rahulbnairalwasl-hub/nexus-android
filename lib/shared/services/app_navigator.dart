import 'package:flutter/material.dart';

class AppNavigator {
  AppNavigator._();

  static final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();

  static NavigatorState? get state => key.currentState;

  static Future<T?> push<T>(Route<T> route) {
    final nav = state;
    if (nav == null) return Future<T?>.value(null);
    return nav.push(route);
  }

  static void pop<T extends Object?>([T? result]) {
    state?.pop(result);
  }
}

