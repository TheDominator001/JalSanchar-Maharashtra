import 'package:flutter/material.dart';
import 'package:jal_sanchar/app/theme/app_theme.dart';

import '../../../../core/l10n/strings.dart';

/// Shared confirmation, reason and message helpers for admin screens.
abstract final class AdminDialogs {
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tx('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result == true;
  }

  /// Asks for a text reason. Returns null when cancelled.
  static Future<String?> askText(
    BuildContext context, {
    required String title,
    required String label,
    required String action,
    String? initialValue,
    int minLength = 5,
    int maxLength = 500,
    bool optional = false,
  }) {
    return showDialog<String>(
      context: context,
      builder: (context) => _TextDialog(
        title: title,
        label: label,
        action: action,
        initialValue: initialValue,
        minLength: optional ? 0 : minLength,
        maxLength: maxLength,
      ),
    );
  }

  static void showMessage(
    BuildContext context,
    String message, {
    bool success = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? AppTheme.green : null,
      ),
    );
  }

  /// Turns an exception into a message suitable for a snackbar.
  static String describe(Object error) {
    if (error is StateError) return error.message;
    if (error is ArgumentError) return error.message.toString();
    return error.toString().replaceFirst('Exception: ', '');
  }
}

class _TextDialog extends StatefulWidget {
  final String title;
  final String label;
  final String action;
  final String? initialValue;
  final int minLength;
  final int maxLength;

  const _TextDialog({
    required this.title,
    required this.label,
    required this.action,
    required this.initialValue,
    required this.minLength,
    required this.maxLength,
  });

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue ?? '',
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.length < widget.minLength) {
      setState(() => _error = 'Enter at least ${widget.minLength} characters.');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        maxLength: widget.maxLength,
        minLines: 2,
        maxLines: 5,
        decoration: InputDecoration(
          labelText: widget.label,
          errorText: _error,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tx('Cancel')),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}
