// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/server.dart';
import 'package:public_web/components/boarding_picker.dart' as _boarding_picker;
import 'package:public_web/components/opening_hours_table.dart'
    as _opening_hours_table;
import 'package:public_web/components/site_header.dart' as _site_header;
import 'package:public_web/pages/offer_page.dart' as _offer_page;
import 'package:public_web/pages/offers_page.dart' as _offers_page;
import 'package:public_web/pages/privacy_page.dart' as _privacy_page;
import 'package:public_web/app.dart' as _app;

/// Default [ServerOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.server.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultServerOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ServerOptions get defaultServerOptions => ServerOptions(
  clientId: 'main.client.dart.js',
  clients: {
    _boarding_picker.BoardingPicker:
        ClientTarget<_boarding_picker.BoardingPicker>(
          'boarding_picker',
          params: __boarding_pickerBoardingPicker,
        ),
  },
  styles: () => [
    ..._app.App.styles,
    ..._boarding_picker.BoardingPicker.styles,
    ..._opening_hours_table.OpeningHoursTable.styles,
    ..._site_header.SiteHeader.styles,
    ..._offer_page.OfferPage.styles,
    ..._offers_page.OffersPage.styles,
    ..._privacy_page.PrivacyPage.styles,
  ],
);

Map<String, Object?> __boarding_pickerBoardingPicker(
  _boarding_picker.BoardingPicker c,
) => {'serverAddress': c.serverAddress, 'openingHoursJson': c.openingHoursJson};
