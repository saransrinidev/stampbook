import 'package:flutter/material.dart';

import '../theme/palette.dart';

class MemoryDialog extends StatefulWidget {
  const MemoryDialog({
    super.key,
    required this.locationName,
    required this.background,
    required this.foreground,
    required this.muted,
    required this.border,
    this.initialText = '',
    this.title = 'WRITE THIS MEMORY',
    this.confirmLabel = 'SAVE MEMORY',
    this.hintText = 'What made this place memorable?',
  });

  final String locationName;
  final Color background;
  final Color foreground;
  final Color muted;
  final Color border;
  final String initialText;
  final String title;
  final String confirmLabel;
  final String hintText;

  @override
  State<MemoryDialog> createState() => _MemoryDialogState();
}

class _MemoryDialogState extends State<MemoryDialog> {
  late final TextEditingController _input;

  @override
  void initState() {
    super.initState();
    _input = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: widget.background,
      title: Text(widget.title, style: TextStyle(color: widget.foreground)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.locationName,
            style: const TextStyle(color: Palette.orange),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _input,
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            maxLength: 280,
            style: TextStyle(color: widget.foreground),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: TextStyle(color: widget.muted),
              border: OutlineInputBorder(
                borderSide: BorderSide(color: widget.border),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, null),
          child: const Text('CANCEL'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _input.text.trim()),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
