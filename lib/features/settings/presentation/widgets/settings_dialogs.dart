import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Asks for a new name. Returns the trimmed name, or null when cancelled.
Future<String?> showEditNameDialog(BuildContext context, String current) {
  return showDialog<String>(
    context: context,
    useRootNavigator: true,
    builder: (_) => _EditNameDialog(current: current),
  );
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.current});

  final String current;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final _controller = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _valid => _controller.text.trim().isNotEmpty;

  void _save() {
    if (_valid) Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Your name'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _save(),
        decoration: const InputDecoration(
          hintText: 'e.g. Ana',
          fillColor: AppColors.navButton,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _valid ? _save : null, child: const Text('Save')),
      ],
    );
  }
}

/// Confirms "Sign out". Returns true when the user confirms.
Future<bool> confirmSignOut(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Sign out?'),
      content: const Text(
        'HapagPlan clears your data from this phone. Sign in again with '
        'the same Google account to use it.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Confirms "Reset app data". Returns true when the user confirms.
Future<bool> confirmResetAppData(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      icon: const Icon(Icons.warning_amber_rounded, color: AppColors.danger),
      title: const Text('Reset app data?'),
      content: const Text(
        'This clears your profile, diet and allergies, meal plan, grocery '
        'list, favourites and chat. You’ll set up HapagPlan again. This '
        'can’t be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Reset'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
