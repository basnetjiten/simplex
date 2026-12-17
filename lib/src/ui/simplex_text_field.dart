/*
 * @Author: Jiten Basnet
 * @Date: 17/12/2026
 */

/// @docImport 'simplex_form_field.dart';
library;

import 'dart:ui' show BoxHeightStyle, BoxWidthStyle;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import 'outlined_input_border.dart';

/// Defines where a text field's label appears.
///
/// [infieldTop] is the default style for [SimplexTextField].
enum AppFieldLabelStyle {
  /// **OFTA** (Out-Field Top-Aligned): a static label above the field.
  externalTop,

  /// **IFTA** (In-Field Top-Aligned): a floating label inside the field with
  /// an unbroken border.
  infieldTop,

  /// **NTCH** (Notched Outline Border): a standard floating, notched label.
  notchedBorder,

  /// **HINT** (Hint-Only): the label is used as a disappearing hint.
  hintOnly;

  /// The standard UX abbreviation for this label style.
  String get shortCode => switch (this) {
    externalTop => 'OFTA',
    infieldTop => 'IFTA',
    notchedBorder => 'NTCH',
    hintOnly => 'HINT',
  };

  /// Whether the label renders outside and above the field.
  bool get isExternal => this == externalTop;

  /// Whether the label floats inside the field.
  bool get isInfield => this == infieldTop;

  /// Whether the label uses the standard outline cutout.
  bool get hasBorderNotch => this == notchedBorder;

  /// Whether the label is only a disappearing hint.
  bool get isHintOnly => this == hintOnly;
}

/// A customizable Material [TextField] with Simplex defaults.
///
/// Labels support OFTA ([AppFieldLabelStyle.externalTop]), IFTA
/// ([AppFieldLabelStyle.infieldTop]), NTCH
/// ([AppFieldLabelStyle.notchedBorder]), and HINT
/// ([AppFieldLabelStyle.hintOnly]). IFTA is the default. Supply
/// [inputDecoration] for any additional Material decoration options; the
/// label placement and the explicit Simplex options are resolved on top of it.
///
/// This is a plain `TextField`, so it does not participate in a `Form` or
/// provide validation. Use `SimplexFormField` for those features.
class SimplexTextField extends StatelessWidget {
  const SimplexTextField({
    super.key,
    this.groupId = EditableText,
    this.controller,
    this.focusNode,
    this.undoController,
    this.inputDecoration,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.textCapitalization,
    this.sentenceCapitalization = false,
    this.wordCapitalization = false,
    this.characterCapitalization = false,
    this.style,
    this.strutStyle,
    this.textAlign = TextAlign.start,
    this.textAlignVertical,
    this.textDirection,
    this.readOnly = false,
    @Deprecated('Use contextMenuBuilder instead.') this.toolbarOptions,
    this.showCursor,
    this.autofocus = false,
    this.statesController,
    this.obscuringCharacter = '•',
    this.obscureText = false,
    this.autocorrect = false,
    this.smartDashesType,
    this.smartQuotesType,
    this.enableSuggestions = false,
    this.maxLines = 1,
    this.minLines,
    this.expands = false,
    this.maxLength,
    this.maxLengthEnforcement,
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.onAppPrivateCommand,
    this.inputFormatters,
    this.enabled,
    this.ignorePointers,
    this.cursorWidth = 2.0,
    this.cursorHeight,
    this.cursorRadius,
    this.cursorOpacityAnimates,
    this.cursorColor,
    this.cursorErrorColor,
    this.selectionHeightStyle,
    this.selectionWidthStyle,
    this.keyboardAppearance,
    this.scrollPadding = const EdgeInsets.all(20),
    this.dragStartBehavior = DragStartBehavior.start,
    this.enableInteractiveSelection,
    this.selectAllOnFocus,
    this.selectionControls,
    this.onTap,
    this.onTapAlwaysCalled = false,
    this.onTapOutside,
    this.onTapUpOutside,
    this.mouseCursor,
    this.buildCounter,
    this.scrollController,
    this.scrollPhysics,
    this.autofillHints = const <String>[],
    this.contentInsertionConfiguration,
    this.clipBehavior = Clip.hardEdge,
    this.restorationId,
    @Deprecated('Use stylusHandwritingEnabled instead.')
    this.scribbleEnabled = true,
    this.stylusHandwritingEnabled =
        EditableText.defaultStylusHandwritingEnabled,
    this.enableIMEPersonalizedLearning = true,
    this.enableInlinePrediction,
    this.contextMenuBuilder = _defaultContextMenuBuilder,
    this.canRequestFocus = true,
    this.spellCheckConfiguration,
    this.magnifierConfiguration,
    this.hintLocales,
    this.prefixIcon,
    this.prefixIconConstraints,
    this.suffixIcon,
    this.hintText,
    this.hint,
    this.errorText,
    this.helperText,
    this.labelText,
    this.label,
    this.labelStyle = AppFieldLabelStyle.infieldTop,
    this.labelTextStyle,
    this.floatingLabelStyle,
    this.floatingLabelBehavior,
    this.externalLabelPadding = const EdgeInsets.only(bottom: 4),
    this.hintStyle,
    this.contentPadding,
    this.filled,
    this.fillColor,
    this.focusColor,
    this.hoverColor,
    this.border,
    this.enabledBorder,
    this.focusedBorder,
    this.disabledBorder,
    this.errorBorder,
    this.focusedErrorBorder,
    this.borderRadius = 4,
    this.disableBorder = false,
    this.showCounterText = false,
    this.errorMaxLines,
    this.errorFontSize,
    this.alignLabelWithHint,
    this.onSuffixPressed,
    this.passwordIcon,
    this.passwordObscureIcon,
    this.passwordIconSize,
    this.obscureColor,
    this.nonObscureColor,
    this.autoFocus,
    this.onTapOutsideUnfocus = true,
  });

  /// The [EditableText] group used for selection and undo history.
  final Object groupId;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final UndoHistoryController? undoController;
  final InputDecoration? inputDecoration;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization? textCapitalization;
  final bool sentenceCapitalization;
  final bool wordCapitalization;
  final bool characterCapitalization;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign textAlign;
  final TextAlignVertical? textAlignVertical;
  final TextDirection? textDirection;
  final bool readOnly;

  /// Deprecated Flutter compatibility option. Prefer [contextMenuBuilder].
  @Deprecated('Use contextMenuBuilder instead.')
  final ToolbarOptions? toolbarOptions;

  final bool? showCursor;
  final bool autofocus;
  final WidgetStatesController? statesController;
  final String obscuringCharacter;
  final bool obscureText;
  final bool? autocorrect;
  final SmartDashesType? smartDashesType;
  final SmartQuotesType? smartQuotesType;
  final bool enableSuggestions;
  final int? maxLines;
  final int? minLines;
  final bool expands;
  final int? maxLength;
  final MaxLengthEnforcement? maxLengthEnforcement;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;
  final AppPrivateCommandCallback? onAppPrivateCommand;
  final List<TextInputFormatter>? inputFormatters;
  final bool? enabled;
  final bool? ignorePointers;
  final double cursorWidth;
  final double? cursorHeight;
  final Radius? cursorRadius;
  final bool? cursorOpacityAnimates;
  final Color? cursorColor;
  final Color? cursorErrorColor;
  final BoxHeightStyle? selectionHeightStyle;
  final BoxWidthStyle? selectionWidthStyle;
  final Brightness? keyboardAppearance;
  final EdgeInsets scrollPadding;
  final DragStartBehavior dragStartBehavior;
  final bool? enableInteractiveSelection;
  final bool? selectAllOnFocus;
  final TextSelectionControls? selectionControls;
  final GestureTapCallback? onTap;
  final bool onTapAlwaysCalled;
  final TapRegionCallback? onTapOutside;
  final TapRegionUpCallback? onTapUpOutside;
  final MouseCursor? mouseCursor;
  final InputCounterWidgetBuilder? buildCounter;
  final ScrollController? scrollController;
  final ScrollPhysics? scrollPhysics;
  final Iterable<String>? autofillHints;
  final ContentInsertionConfiguration? contentInsertionConfiguration;
  final Clip clipBehavior;
  final String? restorationId;

  /// Deprecated Flutter compatibility option. Prefer [stylusHandwritingEnabled].
  @Deprecated('Use stylusHandwritingEnabled instead.')
  final bool scribbleEnabled;

  final bool stylusHandwritingEnabled;
  final bool enableIMEPersonalizedLearning;
  final bool? enableInlinePrediction;
  final EditableTextContextMenuBuilder contextMenuBuilder;
  final bool canRequestFocus;
  final SpellCheckConfiguration? spellCheckConfiguration;
  final TextMagnifierConfiguration? magnifierConfiguration;
  final List<Locale>? hintLocales;

  /// A leading icon in the input container.
  final Widget? prefixIcon;

  /// Constraints for [prefixIcon].
  final BoxConstraints? prefixIconConstraints;

  /// A trailing icon, or the icon shown inside the password visibility button.
  final Widget? suffixIcon;
  final String? hintText;
  final Widget? hint;
  final String? errorText;
  final String? helperText;
  final String? labelText;
  final Widget? label;

  /// The label placement. Defaults to IFTA.
  final AppFieldLabelStyle labelStyle;

  /// Typography for the field label, independent of [labelStyle].
  final TextStyle? labelTextStyle;
  final TextStyle? floatingLabelStyle;

  /// Overrides the label-style default when supplied.
  final FloatingLabelBehavior? floatingLabelBehavior;

  /// Space below an OFTA label.
  final EdgeInsetsGeometry externalLabelPadding;
  final TextStyle? hintStyle;
  final EdgeInsetsGeometry? contentPadding;
  final bool? filled;
  final Color? fillColor;
  final Color? focusColor;
  final Color? hoverColor;
  final InputBorder? border;
  final InputBorder? enabledBorder;
  final InputBorder? focusedBorder;
  final InputBorder? disabledBorder;
  final InputBorder? errorBorder;
  final InputBorder? focusedErrorBorder;

  /// Corner radius used by the default field borders.
  final double borderRadius;

  /// Removes all borders while retaining the decoration and its fill.
  final bool disableBorder;

  /// Shows the character counter; the default hides it.
  final bool showCounterText;
  final int? errorMaxLines;
  final double? errorFontSize;
  final bool? alignLabelWithHint;
  final VoidCallback? onSuffixPressed;
  final IconData? passwordIcon;
  final IconData? passwordObscureIcon;
  final double? passwordIconSize;
  final Color? obscureColor;
  final Color? nonObscureColor;

  /// Alias for [autofocus], matching `SimplexFormField`.
  final bool? autoFocus;

  /// Whether the field unfocuses when the user taps outside it.
  final bool onTapOutsideUnfocus;

  @override
  Widget build(BuildContext context) {
    final InputDecoration sourceDecoration =
        inputDecoration ?? const InputDecoration();
    final InputDecoration decoration = _resolveDecoration(sourceDecoration);
    final Widget field = TextField(
      groupId: groupId,
      controller: controller,
      focusNode: focusNode,
      undoController: undoController,
      decoration: decoration,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: _resolvedTextCapitalization,
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textAlignVertical: textAlignVertical,
      textDirection: textDirection,
      readOnly: readOnly,
      // ignore: deprecated_member_use
      toolbarOptions: toolbarOptions,
      showCursor: showCursor,
      autofocus: autoFocus ?? autofocus,
      statesController: statesController,
      obscuringCharacter: obscuringCharacter,
      obscureText: obscureText,
      autocorrect: autocorrect,
      smartDashesType: smartDashesType,
      smartQuotesType: smartQuotesType,
      enableSuggestions: enableSuggestions,
      maxLines: expands ? null : maxLines,
      minLines: minLines,
      expands: expands,
      maxLength: maxLength,
      maxLengthEnforcement: maxLengthEnforcement,
      onChanged: onChanged,
      onEditingComplete:
          onEditingComplete ?? () => FocusScope.of(context).unfocus(),
      onSubmitted: onSubmitted,
      onAppPrivateCommand: onAppPrivateCommand,
      inputFormatters: inputFormatters,
      enabled: enabled,
      ignorePointers: ignorePointers,
      cursorWidth: cursorWidth,
      cursorHeight: cursorHeight ?? 16,
      cursorRadius: cursorRadius,
      cursorOpacityAnimates: cursorOpacityAnimates,
      cursorColor: cursorColor,
      cursorErrorColor: cursorErrorColor,
      selectionHeightStyle: selectionHeightStyle,
      selectionWidthStyle: selectionWidthStyle,
      keyboardAppearance: keyboardAppearance,
      scrollPadding: scrollPadding,
      dragStartBehavior: dragStartBehavior,
      enableInteractiveSelection: enableInteractiveSelection,
      selectAllOnFocus: selectAllOnFocus,
      selectionControls: selectionControls,
      onTap: onTap,
      onTapAlwaysCalled: onTapAlwaysCalled,
      onTapOutside: onTapOutside ?? _handleTapOutside(context),
      onTapUpOutside: onTapUpOutside,
      mouseCursor: mouseCursor,
      buildCounter: buildCounter,
      scrollController: scrollController,
      scrollPhysics: scrollPhysics,
      autofillHints: autofillHints,
      contentInsertionConfiguration: contentInsertionConfiguration,
      clipBehavior: clipBehavior,
      restorationId: restorationId,
      // ignore: deprecated_member_use
      scribbleEnabled: scribbleEnabled,
      stylusHandwritingEnabled: stylusHandwritingEnabled,
      enableIMEPersonalizedLearning: enableIMEPersonalizedLearning,
      enableInlinePrediction: enableInlinePrediction,
      contextMenuBuilder: contextMenuBuilder,
      canRequestFocus: canRequestFocus,
      spellCheckConfiguration: spellCheckConfiguration,
      magnifierConfiguration: magnifierConfiguration,
      hintLocales: hintLocales,
    );

    if (!labelStyle.isExternal) {
      return field;
    }

    final Widget? externalLabel = _externalLabel(context, sourceDecoration);
    if (externalLabel == null) {
      return field;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(padding: externalLabelPadding, child: externalLabel),
        field,
      ],
    );
  }

  TextCapitalization get _resolvedTextCapitalization {
    if (textCapitalization != null) return textCapitalization!;
    if (sentenceCapitalization) return TextCapitalization.sentences;
    if (wordCapitalization) return TextCapitalization.words;
    if (characterCapitalization) return TextCapitalization.characters;
    return TextCapitalization.none;
  }

  TapRegionCallback? _handleTapOutside(BuildContext context) {
    if (onTapOutsideUnfocus) {
      return (PointerDownEvent _) => FocusScope.of(context).unfocus();
    }
    return (PointerDownEvent _) {};
  }

  Widget _passwordSuffixIcon(Widget? decorationSuffixIcon) => IconButton(
    onPressed: onSuffixPressed,
    iconSize: passwordIconSize,
    icon:
        suffixIcon ??
        decorationSuffixIcon ??
        Icon(
          obscureText
              ? passwordObscureIcon ?? Icons.visibility_off
              : passwordIcon ?? Icons.visibility,
        ),
    color: obscureText
        ? obscureColor ?? Colors.black
        : nonObscureColor ?? Colors.black,
  );

  Widget? _externalLabel(
    BuildContext context,
    InputDecoration sourceDecoration,
  ) {
    final Widget? labelWidget = label ?? sourceDecoration.label;
    if (labelWidget != null) return labelWidget;

    final String? resolvedLabelText = labelText ?? sourceDecoration.labelText;
    if (resolvedLabelText == null || resolvedLabelText.isEmpty) return null;

    return Text(
      resolvedLabelText,
      style:
          labelTextStyle ??
          sourceDecoration.labelStyle ??
          Theme.of(context).textTheme.bodyMedium,
    );
  }

  InputDecoration _resolveDecoration(InputDecoration source) {
    final Widget? sourceLabel = label ?? source.label;
    final String? sourceLabelText = labelText ?? source.labelText;
    final Widget? sourceHint = hint ?? source.hint;
    final String? sourceHintText = hintText ?? source.hintText;

    final Widget? inDecorationLabel = switch (labelStyle) {
      AppFieldLabelStyle.infieldTop ||
      AppFieldLabelStyle.notchedBorder => sourceLabel,
      AppFieldLabelStyle.externalTop || AppFieldLabelStyle.hintOnly => null,
    };
    final String? inDecorationLabelText = switch (labelStyle) {
      AppFieldLabelStyle.infieldTop || AppFieldLabelStyle.notchedBorder =>
        inDecorationLabel == null ? sourceLabelText : null,
      AppFieldLabelStyle.externalTop || AppFieldLabelStyle.hintOnly => null,
    };

    final Widget? effectiveHint =
        labelStyle.isHintOnly && sourceHint == null && sourceHintText == null
        ? sourceLabel
        : sourceHint;
    final String? effectiveHintText = effectiveHint != null
        ? null
        : sourceHintText ?? (labelStyle.isHintOnly ? sourceLabelText : null);

    final InputBorder styleBorder = _defaultBorder;
    final InputBorder resolvedBorder = border ?? source.border ?? styleBorder;

    InputBorder? resolveStateBorder(InputBorder? override, InputBorder? base) {
      if (disableBorder) return InputBorder.none;
      return override ?? base;
    }

    final bool decorationFilled = filled ?? source.filled ?? true;
    final String? decorationCounterText =
        showCounterText || source.counter != null || source.counterText != null
        ? source.counterText
        : '';

    return InputDecoration(
      icon: source.icon,
      iconColor: source.iconColor,
      label: inDecorationLabel,
      labelText: inDecorationLabelText,
      labelStyle: labelTextStyle ?? source.labelStyle,
      floatingLabelStyle: floatingLabelStyle ?? source.floatingLabelStyle,
      helper: source.helper,
      helperText:
          helperText ??
          source.helperText ??
          (source.helper == null ? '' : null),
      helperStyle: source.helperStyle,
      helperMaxLines: source.helperMaxLines,
      hintText: effectiveHintText,
      hint: effectiveHint,
      hintStyle: hintStyle ?? source.hintStyle,
      hintTextDirection: source.hintTextDirection,
      hintMaxLines: source.hintMaxLines,
      hintFadeDuration: source.hintFadeDuration,
      // Keep this deprecated compatibility property when copying a caller's
      // complete InputDecoration.
      // ignore: deprecated_member_use
      maintainHintHeight: source.maintainHintHeight,
      maintainHintSize: source.maintainHintSize,
      maintainLabelSize: source.maintainLabelSize,
      error: source.error,
      errorText: errorText ?? source.errorText,
      errorStyle: errorFontSize == null
          ? source.errorStyle
          : (source.errorStyle ?? const TextStyle()).copyWith(
              fontSize: errorFontSize,
            ),
      errorMaxLines: errorMaxLines ?? source.errorMaxLines ?? 2,
      floatingLabelBehavior:
          floatingLabelBehavior ??
          source.floatingLabelBehavior ??
          _defaultFloatingLabelBehavior,
      floatingLabelAlignment: source.floatingLabelAlignment,
      isCollapsed: source.isCollapsed,
      isDense: source.isDense,
      contentPadding: contentPadding ?? source.contentPadding,
      prefixIcon: prefixIcon ?? source.prefixIcon,
      prefixIconConstraints:
          prefixIconConstraints ?? source.prefixIconConstraints,
      prefix: source.prefix,
      prefixText: source.prefixText,
      prefixStyle: source.prefixStyle,
      prefixIconColor: source.prefixIconColor,
      suffixIcon: _isPasswordField
          ? _passwordSuffixIcon(source.suffixIcon)
          : suffixIcon ?? source.suffixIcon,
      suffix: source.suffix,
      suffixText: source.suffixText,
      suffixStyle: source.suffixStyle,
      suffixIconColor: source.suffixIconColor,
      suffixIconConstraints: source.suffixIconConstraints,
      counter: source.counter,
      counterText: decorationCounterText,
      counterStyle: source.counterStyle,
      filled: decorationFilled,
      fillColor: fillColor ?? source.fillColor,
      focusColor: focusColor ?? source.focusColor,
      hoverColor: hoverColor ?? source.hoverColor,
      errorBorder: resolveStateBorder(errorBorder, source.errorBorder),
      focusedBorder: resolveStateBorder(focusedBorder, source.focusedBorder),
      focusedErrorBorder: resolveStateBorder(
        focusedErrorBorder,
        source.focusedErrorBorder,
      ),
      disabledBorder: resolveStateBorder(disabledBorder, source.disabledBorder),
      enabledBorder: resolveStateBorder(enabledBorder, source.enabledBorder),
      border: disableBorder ? InputBorder.none : resolvedBorder,
      enabled: source.enabled,
      semanticCounterText: source.semanticCounterText,
      alignLabelWithHint:
          alignLabelWithHint ?? source.alignLabelWithHint ?? false,
      constraints: source.constraints,
      visualDensity: source.visualDensity,
    );
  }

  InputBorder get _defaultBorder {
    final BorderRadius radius = BorderRadius.circular(borderRadius);
    if (labelStyle.isInfield) {
      return OutlinedInputBorder(borderRadius: radius);
    }
    return OutlineInputBorder(
      borderRadius: radius,
      gapPadding: labelStyle.hasBorderNotch ? 4 : 0,
    );
  }

  FloatingLabelBehavior get _defaultFloatingLabelBehavior =>
      switch (labelStyle) {
        AppFieldLabelStyle.infieldTop ||
        AppFieldLabelStyle.notchedBorder => FloatingLabelBehavior.auto,
        AppFieldLabelStyle.externalTop ||
        AppFieldLabelStyle.hintOnly => FloatingLabelBehavior.never,
      };

  bool get _isPasswordField =>
      obscureText || keyboardType == TextInputType.visiblePassword;
}

Widget _defaultContextMenuBuilder(
  BuildContext context,
  EditableTextState editableTextState,
) {
  if (SystemContextMenu.isSupportedByField(editableTextState)) {
    return SystemContextMenu.editableText(editableTextState: editableTextState);
  }
  return AdaptiveTextSelectionToolbar.editableText(
    editableTextState: editableTextState,
  );
}
