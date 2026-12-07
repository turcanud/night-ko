import 'package:material_ui/material_ui.dart';

Future<int?> showReminderDialog(BuildContext context, int initialMinutes) {
  final controller = TextEditingController(text: '$initialMinutes');
  final formKey = GlobalKey<FormState>();
  return showDialog<int>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Early card reminder'),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Minutes before card segment',
            suffixText: 'minutes',
            helperText: '0–180 minutes. This is not an exact fight start time.',
          ),
          validator: (value) {
            final minutes = int.tryParse(value ?? '');
            if (minutes == null) return 'Enter a whole number';
            if (minutes < 0 || minutes > 180) return 'Use a value from 0 to 180';
            return null;
          },
          onFieldSubmitted: (_) {
            if (formKey.currentState!.validate()) Navigator.pop(context, int.parse(controller.text));
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (formKey.currentState!.validate()) Navigator.pop(context, int.parse(controller.text));
          },
          child: const Text('Save'),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}
