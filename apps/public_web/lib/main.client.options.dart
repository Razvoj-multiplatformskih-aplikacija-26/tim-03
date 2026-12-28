// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/client.dart';

import 'package:public_web/components/boarding_picker.dart'
    deferred as _boarding_picker;

/// Default [ClientOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.client.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultClientOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ClientOptions get defaultClientOptions => ClientOptions(
  clients: {
    'boarding_picker': ClientLoader(
      (p) => _boarding_picker.BoardingPicker(
        serverAddress: p['serverAddress'] as String,
        openingHoursJson: p['openingHoursJson'] as String,
      ),
      loader: _boarding_picker.loadLibrary,
    ),
  },
);
