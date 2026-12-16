import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Input styling shared by every text field and dropdown, per theme.
InputDecoration appFieldDecoration(
  BuildContext context, {
  String? hint,
  Widget? suffixIcon,
}) {
  final t = context.t;
  final nb = t.isNotebook;
  final radius = BorderRadius.circular(nb ? t.radiusButton : 6);
  OutlineInputBorder border(Color color, double width) =>
      OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: color, width: width));

  return InputDecoration(
    hintText: hint,
    hintStyle: nb ? t.body.copyWith(color: t.muted) : null,
    filled: true,
    fillColor: t.surface,
    contentPadding: nb
        ? const EdgeInsets.symmetric(horizontal: 16, vertical: 16)
        : const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    border: border(nb ? t.fieldBorder : t.ink, 1.5),
    enabledBorder: border(nb ? t.fieldBorder : t.ink, nb ? 1 : 1.5),
    focusedBorder: border(nb ? t.accent : t.link, 2),
    errorBorder: border(nb ? t.error : t.accent, nb ? 1 : 1.5),
    focusedErrorBorder: border(nb ? t.error : t.accent, 2),
    errorStyle: nb ? t.caption.copyWith(color: t.error) : null,
    suffixIcon: suffixIcon,
  );
}

/// A labeled text field that follows the active theme.
class BugleTextField extends StatefulWidget {
  const BugleTextField({
    required this.controller,
    required this.label,
    this.hint,
    this.helperText,
    this.validator,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.minLines,
    this.maxLines = 1,
    this.inputStyle,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? helperText;
  final String? Function(String?)? validator;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final int? minLines;
  final int maxLines;

  /// Overrides the text style typed into the field (e.g. a large title).
  final TextStyle? inputStyle;

  @override
  State<BugleTextField> createState() => _BugleTextFieldState();
}

/// Holds the visibility state for an obscured field.
class _BugleTextFieldState extends State<BugleTextField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.obscure;
  }

  Widget _label(BuildContext context) {
    final t = context.t;
    if (!t.isNotebook) {
      return Text(
        widget.label.toUpperCase(),
        style: t.eyebrow.copyWith(color: t.ink),
      );
    }
    // Notebook: ALL-CAPS labels are small section labels (editor); anything
    // else is a plain form label (login).
    final caps = widget.label == widget.label.toUpperCase();
    return Text(
      widget.label,
      style: caps
          ? t.eyebrow.copyWith(
              color: t.muted,
              fontSize: 13,
              letterSpacing: 0.06 * 13,
            )
          : t.body.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final helperText = widget.helperText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(context),
        const SizedBox(height: 8),
        TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          obscureText: widget.obscure && _obscureText,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          onFieldSubmitted: widget.onSubmitted,
          maxLines: widget.obscure ? 1 : widget.maxLines,
          minLines: widget.obscure ? null : widget.minLines,
          style: widget.inputStyle ?? (t.isNotebook ? t.body : null),
          decoration: appFieldDecoration(
            context,
            hint: widget.hint,
            suffixIcon: widget.obscure
                ? IconButton(
                    onPressed: () => setState(() => _obscureText = !_obscureText),
                    icon: Icon(
                      _obscureText ? Icons.visibility_off : Icons.visibility,
                    ),
                    tooltip: _obscureText ? 'Show password' : 'Hide password',
                  )
                : null,
          ),
        ),
        if (helperText != null) ...[
          const SizedBox(height: 8),
          Text(helperText, style: t.caption),
        ],
      ],
    );
  }
}
