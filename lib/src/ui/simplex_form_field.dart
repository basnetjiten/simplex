/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// A [TextFormField] with the package's defaults: a filled field, no counter,
/// and the keyboard dismissed when the user taps outside or finishes editing.
///
/// With `keyboardType: TextInputType.visiblePassword` the suffix becomes a
/// show/hide toggle: [onSuffixPressed] flips [obscureText], and
/// [passwordIcon] / [passwordObscureIcon] / [passwordIconSize] style it.
class SimplexFormField extends StatelessWidget {
  const SimplexFormField({
    super.key,
    this.prefixIcon,
    this.hintText,
    this.errorText,
    this.keyboardType,
    this.maxLines,
    this.minLines,
    this.onChanged,
    this.suffixIcon,
    this.inputAction,
    this.onFieldSubmitted,
    this.readonly = false,
    this.focusedBorder,
    this.disabledBorder,
    this.onTap,
    this.focusNode,
    this.controller,
    this.validator,
    this.obscureText = false,
    this.onEditingComplete,
    this.style,
    this.textAlign,
    this.contentPadding,
    this.fillColor,
    this.autoFocus = false,
    this.maxLength,
    this.onSuffixPressed,
    this.initialValue,
    this.inputFormatters,
    this.showCounterText = false,
    this.autoValidateMode = AutovalidateMode.onUserInteraction,
    this.disableBorder = false,
    this.hintStyle,
    this.cursorColor,
    this.border,
    this.errorMaxLines,
    this.errorFontSize,
    this.sentenceCapitalization = false,
    this.autoCorrect = false,
    this.wordCapitalization = false,
    this.characterCapitalization = false,
    this.inputDecoration,
    this.obscureColor,
    this.nonObscureColor,
    this.passwordIcon,
    this.passwordObscureIcon,
    this.passwordIconSize,
    this.labelStyle,
    this.label,
    this.labelText,
    this.cursorHeight,
    this.borderRadius,
    this.alignVertical,
    this.prefixIconConstraints,
    this.onTapOutside,
    this.alignLabelWithHint = false,
    this.enableSuggestions = false,
  });

  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final String? hintText;
  final String? errorText;
  final bool showCounterText;
  final bool enableSuggestions;
  final int? maxLines;
  final int? minLines;
  final TextInputType? keyboardType;
  final TextInputAction? inputAction;
  final void Function(String)? onChanged;
  final bool readonly;
  final bool alignLabelWithHint;
  final InputBorder? border;
  final InputBorder? focusedBorder;
  final InputBorder? disabledBorder;
  final Function()? onTap;
  final void Function(PointerDownEvent data)? onTapOutside;
  final Function(String)? onFieldSubmitted;
  final FocusNode? focusNode;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final bool obscureText;
  final Function()? onEditingComplete;
  final TextStyle? style;
  final TextStyle? hintStyle;
  final TextAlign? textAlign;
  final EdgeInsetsGeometry? contentPadding;
  final Function()? onSuffixPressed;
  final Color? fillColor;
  final int? maxLength;
  final AutovalidateMode? autoValidateMode;
  final List<TextInputFormatter>? inputFormatters;
  final bool disableBorder;
  final Color? cursorColor;
  final double? cursorHeight;
  final int? errorMaxLines;
  final double? errorFontSize;
  final double? passwordIconSize;
  final double? borderRadius;
  final bool autoFocus;
  final bool sentenceCapitalization;
  final bool wordCapitalization;
  final bool characterCapitalization;
  final String? initialValue;
  final Color? obscureColor;
  final Color? nonObscureColor;
  final InputDecoration? inputDecoration;
  final IconData? passwordIcon;
  final IconData? passwordObscureIcon;
  final TextStyle? labelStyle;
  final Widget? label;
  final String? labelText;
  final TextAlignVertical? alignVertical;
  final BoxConstraints? prefixIconConstraints;
  final bool autoCorrect;

  @override
  Widget build(BuildContext context) => TextFormField(
    autocorrect: autoCorrect,
    textAlignVertical: alignVertical,
    textCapitalization: getTextCapitalization(
      sentenceCapitalization: sentenceCapitalization,
      wordCapitalization: wordCapitalization,
      characterCapitalization: characterCapitalization,
    ),
    onTapOutside:
        onTapOutside ??
        (PointerDownEvent _) => FocusScope.of(context).unfocus(),
    cursorColor: cursorColor,
    enableSuggestions: enableSuggestions,
    cursorHeight: cursorHeight ?? 16.0,
    initialValue: initialValue,
    inputFormatters: inputFormatters,
    textAlign: textAlign ?? TextAlign.start,
    autofocus: autoFocus,
    obscureText: obscureText,
    controller: controller,
    focusNode: focusNode,
    onTap: onTap,
    readOnly: readonly,
    style: style,
    // TextFormField refuses an obscured field with more than one line, and a
    // password field should not change height when its text is revealed.
    maxLines:
        maxLines ??
        (obscureText || keyboardType == TextInputType.visiblePassword
            ? 1
            : null),
    minLines: minLines,
    keyboardType: keyboardType,
    textInputAction: inputAction ?? TextInputAction.next,
    onChanged: onChanged,
    validator: validator,
    autovalidateMode: autoValidateMode,
    maxLength: maxLength,
    onEditingComplete:
        onEditingComplete ?? () => FocusScope.of(context).unfocus(),
    decoration:
        inputDecoration ??
        InputDecoration(
          floatingLabelBehavior: FloatingLabelBehavior.auto,
          counterText: showCounterText ? null : '',
          contentPadding: contentPadding,
          helperText: '',
          labelStyle: labelStyle,
          label: label,
          labelText: labelText,
          alignLabelWithHint: alignLabelWithHint,
          prefixIcon: prefixIcon,
          prefixIconConstraints: prefixIconConstraints,
          border: border,
          focusedBorder: disableBorder ? InputBorder.none : focusedBorder,
          enabledBorder: disableBorder ? InputBorder.none : focusedBorder,
          filled: true,
          fillColor: fillColor,
          hintText: hintText,
          hintStyle: hintStyle,
          errorMaxLines: errorMaxLines ?? 2,
          errorStyle: errorFontSize == null
              ? null
              : TextStyle(fontSize: errorFontSize),
          errorText: errorText,
          suffixIcon: keyboardType == TextInputType.visiblePassword
              ? IconButton(
                  onPressed: onSuffixPressed,
                  iconSize: passwordIconSize,
                  icon:
                      suffixIcon ??
                      Icon(
                        obscureText
                            ? passwordObscureIcon ?? Icons.visibility_off
                            : passwordIcon ?? Icons.visibility,
                      ),
                  color: !obscureText
                      ? obscureColor ?? Colors.black
                      : nonObscureColor ?? Colors.black,
                )
              : suffixIcon,
          disabledBorder: disabledBorder,
        ),
  );

  TextCapitalization getTextCapitalization({
    required bool sentenceCapitalization,
    required bool wordCapitalization,
    required bool characterCapitalization,
  }) {
    if (sentenceCapitalization) {
      return TextCapitalization.sentences;
    } else if (wordCapitalization) {
      return TextCapitalization.words;
    } else if (characterCapitalization) {
      return TextCapitalization.characters;
    } else {
      return TextCapitalization.none;
    }
  }
}
