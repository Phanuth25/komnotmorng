import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:komnotmorng2/data/local_storage.dart';

/// Put on every screen that needs a logged-in user.
class AuthGuard extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    if (LocalStorage.isLoggedIn) return null; // allowed
    return const RouteSettings(name: '/LoginScreen'); // not allowed
  }
}
