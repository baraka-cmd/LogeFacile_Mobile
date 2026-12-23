import 'package:flutter/widgets.dart';

/// Shared observer used by screens that need to refresh when they become
/// visible again after another route is popped.
final RouteObserver<ModalRoute<dynamic>> logeFacileRouteObserver =
    RouteObserver<ModalRoute<dynamic>>();
