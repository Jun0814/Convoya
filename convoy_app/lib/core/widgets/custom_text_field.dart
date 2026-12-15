import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:convoy_app/core/widgets/dismiss_keyboard.dart';

class CustomTextField extends StatefulWidget {
  const CustomTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.obscureText = false,
    this.onToggleObscure,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.prefixIcon,
    this.prefixText,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.maxLines = 1,
    this.maxLength,
    this.onChanged,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool obscureText;
  final VoidCallback? onToggleObscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final IconData? prefixIcon;
  final String? prefixText;
  final TextCapitalization textCapitalization;
  final bool autocorrect;
  final int maxLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    if (_focus.hasFocus) {
      dismissKeyboard();
    }
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      focusNode: _focus,
      onTapOutside: (_) => dismissKeyboard(),
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      validator: widget.validator,
      textCapitalization: widget.textCapitalization,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.autocorrect,
      maxLines: widget.maxLines,
      maxLength: widget.maxLength,
      onChanged: widget.onChanged,
      inputFormatters: widget.inputFormatters,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        prefixIcon: widget.prefixIcon == null ? null : Icon(widget.prefixIcon),
        prefixText: widget.prefixText,
        suffixIcon: widget.onToggleObscure == null
            ? null
            : IconButton(
                onPressed: widget.onToggleObscure,
                icon: Icon(
                  widget.obscureText
                      ? CupertinoIcons.eye
                      : CupertinoIcons.eye_slash,
                ),
              ),
      ),
    );
  }
}
