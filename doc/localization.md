# Localizing Simplex messages in an app

Simplex is a reusable package, so it does not own an app's locale or generated
ARB files. It keeps English fallback messages and lets the consuming app map
every `SimplexMessageKey` to its generated localization strings.

Backend error messages are preserved as provided. The resolver is used only
when Simplex needs its own fallback copy. Simplex text-field labels, hints,
helper text, and validation callbacks are already supplied by the app; pass
localized values to those APIs.

## 1. Enable localization in the consuming app

In the app's `pubspec.yaml`, add Flutter's localization package if it is not
already present, and enable code generation:

```yaml
dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.14.0
  flutter_localizations:
    sdk: flutter
  intl: any

flutter:
  generate: true
```

Create `l10n.yaml` in the app root:

```yaml
arb-dir: lib/l10n/arb
template-arb-file: app_en.arb
output-dir: lib/l10n/generated
output-localization-file: app_localizations.dart
output-class: AppLocalizations
```

Do not set `synthetic-package`. Generated localization output should be
imported from the app's source directory.

Use Flutter 3.50.2 or newer with `material_ui`. Flutter 3.50.2 updated
`gen-l10n` to generate delegates for the standalone Material package; rerun
`flutter gen-l10n` after changing these dependencies. See Flutter's
[Material localization migration notes](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui#apps-that-use-gen-l10n).

## 2. Add the full English message catalog

Create `lib/l10n/arb/app_en.arb` in the app. These keys cover every
`SimplexMessageKey` and preserve Simplex's current English defaults:

```json
{
  "simplexServerError": "Server Error",
  "@simplexServerError": { "description": "Fallback for an unspecified server failure." },
  "simplexUnexpectedError": "UnExpected Error Occurred!",
  "@simplexUnexpectedError": { "description": "Fallback for an unexpected error while executing or parsing a REST request." },
  "simplexGenericError": "An error occurred",
  "@simplexGenericError": { "description": "Generic fallback for a GraphQL error without a message." },
  "simplexTimeoutError": "Time out Error",
  "@simplexTimeoutError": { "description": "Fallback for a request timeout." },
  "simplexServerException": "Server Exception",
  "@simplexServerException": { "description": "Fallback for a server response without an error message." },
  "simplexBadCertificate": "Bad Certificate",
  "@simplexBadCertificate": { "description": "Fallback for a TLS certificate error without a message." },
  "simplexRequestCancelled": "Request Cancelled",
  "@simplexRequestCancelled": { "description": "Fallback for a cancelled request without a message." },
  "simplexUnknownError": "Unknown Error",
  "@simplexUnknownError": { "description": "Fallback for an unknown request error without a message." },
  "simplexUnauthorizedAccess": "Unauthorized access.",
  "@simplexUnauthorizedAccess": { "description": "Fallback for a forbidden AppError without a message." },
  "simplexUnauthenticatedAccess": "Unauthenticated access.",
  "@simplexUnauthenticatedAccess": { "description": "Fallback for an unauthenticated AppError without a message." },
  "simplexNoInternetConnection": "No internet connection.",
  "@simplexNoInternetConnection": { "description": "Fallback for a network error." },
  "simplexLoginCancelled": "Login cancelled",
  "@simplexLoginCancelled": { "description": "Message for a cancelled social sign-in flow." },
  "simplexUnauthenticated": "Un-Authenticated",
  "@simplexUnauthenticated": { "description": "Fallback message emitted for an unauthenticated auth event." },
  "simplexSessionExpired": "Session Expired",
  "@simplexSessionExpired": { "description": "Fallback message emitted for an expired session auth event." },
  "simplexForbidden": "Forbidden",
  "@simplexForbidden": { "description": "Fallback message emitted for a forbidden auth event." }
}
```

For another language, create a matching `app_<locale>.arb` file with the same
keys and translated values. For example, a Nepali app can add
`app_ne.arb`. Flutter's generated `lookupAppLocalizations` selects the
translation for the active locale and falls back to the template locale when
the app has no translation for that locale.

## 3. Configure every Simplex message key

Use one app-owned locale value for both `MaterialApp.locale` and the Simplex
resolver. Since the resolver is called when a fallback is needed, it always
reads the latest locale value; no reconfiguration is needed after a locale
change.

```dart
import 'package:flutter/material.dart';
import 'package:simplex_flutter/simplex_localizations.dart';

import 'l10n/generated/app_localizations.dart';

final ValueNotifier<Locale> appLocale =
    ValueNotifier<Locale>(const Locale('en'));
final GlobalKey<NavigatorState> appNavigatorKey =
    GlobalKey<NavigatorState>();

void configureSimplexMessages() {
  SimplexMessages.configure(
    (SimplexMessageKey key) {
      final BuildContext? context = appNavigatorKey.currentContext;
      if (context == null) return null;

      final AppLocalizations? strings = AppLocalizations.of(context);
      if (strings == null) return null;

      return switch (key) {
        SimplexMessageKey.serverError => strings.simplexServerError,
        SimplexMessageKey.unexpectedError => strings.simplexUnexpectedError,
        SimplexMessageKey.genericError => strings.simplexGenericError,
        SimplexMessageKey.timeoutError => strings.simplexTimeoutError,
        SimplexMessageKey.serverException => strings.simplexServerException,
        SimplexMessageKey.badCertificate => strings.simplexBadCertificate,
        SimplexMessageKey.requestCancelled => strings.simplexRequestCancelled,
        SimplexMessageKey.unknownError => strings.simplexUnknownError,
        SimplexMessageKey.unauthorizedAccess =>
          strings.simplexUnauthorizedAccess,
        SimplexMessageKey.unauthenticatedAccess =>
          strings.simplexUnauthenticatedAccess,
        SimplexMessageKey.noInternetConnection =>
          strings.simplexNoInternetConnection,
        SimplexMessageKey.loginCancelled => strings.simplexLoginCancelled,
        SimplexMessageKey.unauthenticated => strings.simplexUnauthenticated,
        SimplexMessageKey.sessionExpired => strings.simplexSessionExpired,
        SimplexMessageKey.forbidden => strings.simplexForbidden,
      };
    },
    onResolverError: (Object error, StackTrace stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'simplex localization',
          context: ErrorDescription('while resolving a Simplex message'),
        ),
      );
    },
  );
}

Widget buildLocalizedApp(Widget home) {
  return ValueListenableBuilder<Locale>(
    valueListenable: appLocale,
    builder: (BuildContext context, Locale locale, Widget? child) {
      return MaterialApp(
        navigatorKey: appNavigatorKey,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: child,
      );
    },
    child: home,
  );
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureSimplexMessages();
  runApp(buildLocalizedApp(const AppHome()));
}

void changeLocale(Locale locale) {
  appLocale.value = locale;
}
```

Call `configureSimplexMessages()` once before the app starts. Update the same
`appLocale` notifier when the user changes language; `MaterialApp` rebuilds and
Simplex uses the updated locale on the next fallback lookup. If the app does
not configure a resolver, Simplex uses its built-in English defaults. A
resolver error is reported to the supplied `onResolverError` handler and the
English default is used so localization cannot replace the original API
failure. The resolver is static per Dart isolate, so configure one active
locale source for each app isolate. Call `SimplexMessages.reset()` to remove
the resolver. In an existing app, wire the resolver to its current locale state
and reuse its navigator key instead of introducing a second app-wide locale or
navigator key.

## 4. Localize UI copy and validation

Simplex does not choose user-specific field labels or validation rules. Use the
app's generated strings where each widget or validator is built:

```dart
final AppLocalizations strings = AppLocalizations.of(context)!;

SimplexFormField(
  labelText: strings.emailAddress,
  hintText: strings.emailHint,
  validator: (String? value) =>
      value == null || value.isEmpty ? strings.emailRequired : null,
)
```

This keeps feature-specific copy in the app's localization catalog while
Simplex supplies localized defaults for its own fallback errors.
