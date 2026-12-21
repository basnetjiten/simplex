# Form field label styles

This guide defines the shared names, abbreviations, visual behavior, and Flutter mapping for field labels. Use these terms when discussing or implementing label placement in Simplex.

## Standard mapping

| Code | UX name | `AppFieldLabelStyle` | Behavior |
| --- | --- | --- | --- |
| OFTA | Out-Field Top-Aligned | `externalTop` | A persistent label sits above the input container. |
| IFTA | In-Field Top-Aligned | `infieldTop` | A floating label stays inside the field; its outline remains unbroken. |
| NTCH | Notched Outline Border | `notchedBorder` | A standard floating label uses the outline's top notch. |
| HINT | Hint-Only (Disappearing) | `hintOnly` | The label acts as a hint and disappears after text entry. |

The enum and current implementation are in [`lib/src/ui/simplex_text_field.dart`](../lib/src/ui/simplex_text_field.dart). `SimplexTextField` is exported through [`simplex_ui.dart`](../lib/simplex_ui.dart).

## Visual patterns

### OFTA — `externalTop`

```text
Label Text *
┌──────────────────────────────────────┐
│ Hint text...                         │
└──────────────────────────────────────┘
```

Use OFTA for long forms, fields with complex validation, and layouts that need a persistent label. `SimplexTextField` renders the supplied label above the field and keeps the hint inside the input decoration.

### IFTA — `infieldTop`

```text
┌──────────────────────────────────────┐
│ Label Text                           │
│ Entered Value                        │
└──────────────────────────────────────┘
```

Use IFTA for compact forms and mobile data entry where a clean, unbroken border is desired. The label floats inside the field when it is focused or contains text.

### NTCH — `notchedBorder`

```text
┌─ Label Text ─────────────────────────┐
│ Entered Value                        │
└──────────────────────────────────────┘
```

Use NTCH when the conventional Material outlined-field notch is desired.

### HINT — `hintOnly`

```text
┌──────────────────────────────────────┐
│ Search or filter...                  │
└──────────────────────────────────────┘
```

Use HINT for search bars and focused, single-purpose inputs. Avoid it in multi-field data-entry forms because the field context is no longer visible after text is entered.

## Using `SimplexTextField`

IFTA is the default. Set `labelStyle` to select another placement:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:simplex_flutter/simplex_ui.dart';

SimplexTextField(
  labelText: 'Email address',
  hintText: 'name@example.com',
  keyboardType: TextInputType.emailAddress,
  // This is the default; the other options are externalTop, notchedBorder,
  // and hintOnly.
  labelStyle: AppFieldLabelStyle.infieldTop,
)
```

| Style | External label | Decoration label | Hint fallback | Floating behavior | Default border |
| --- | --- | --- | --- | --- | --- |
| `externalTop` (OFTA) | Shown above the field | None | `hintText` | `never` | Outline with no gap |
| `infieldTop` (IFTA) | None | `label` or `labelText` | `hintText` | `auto` | Simplex unbroken outline |
| `notchedBorder` (NTCH) | None | `label` or `labelText` | `hintText` | `auto` | Outline with the standard 4-pixel gap |
| `hintOnly` (HINT) | None | None | `hint` / `hintText`, then `label` / `labelText` | `never` | Outline with no gap |

Explicit `labelStyle`, `floatingLabelBehavior`, label, hint, and border properties take precedence over their corresponding `inputDecoration` values. Fields that need Flutter `Form` integration or validation should use `SimplexFormField`.

## Naming conventions for new field widgets

For a new widget that supports these label modes, use `AppFieldLabelStyle` for the enum type and `labelStyle` for the widget property. The default is component-specific: `SimplexTextField` defaults to IFTA, so keep that default when matching its compact text-field behavior. A shared theme default should be named `defaultLabelStyle` only when the theme actually owns that setting.

The current `SimplexFormField.labelStyle` is a `TextStyle?`, not an `AppFieldLabelStyle`. Do not pass the enum to that property; it is a separate validated-field API and does not currently implement these four placement modes.
