import 'package:flutter/material.dart';

/// Global navigator key — allows showing dialogs/overlays from anywhere
/// in the app, even from widgets that sit above the Navigator in the tree
/// (e.g. SessionTimeoutWrapper placed in MaterialApp.builder).
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
