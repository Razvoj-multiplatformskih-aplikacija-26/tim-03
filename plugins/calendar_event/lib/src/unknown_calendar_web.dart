import 'package:flutter_web_plugins/flutter_web_plugins.dart';

import 'device_calendar.dart';

/// The web registers plugins through a registrar, so it gets its own entry point to [UnknownCalendar].
final class UnknownCalendarWeb {
  static void registerWith(Registrar registrar) => UnknownCalendar.registerWith();
}
