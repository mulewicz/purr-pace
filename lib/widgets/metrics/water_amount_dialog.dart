import 'package:material_ui/material_ui.dart';
import '../../models/health/local_health_state.dart';

int? parseWaterAmountMl(String raw) {
  final amount = int.tryParse(raw.trim());
  return amount == null || amount <= 0 || amount > maxExactHealthInteger
      ? null
      : amount;
}

Future<int?> showWaterAmountDialog(BuildContext context) => showDialog<int>(
      context: context,
      builder: (_) => const _WaterAmountDialog(),
    );

class _WaterAmountDialog extends StatefulWidget {
  const _WaterAmountDialog();
  @override
  State<_WaterAmountDialog> createState() => _WaterAmountDialogState();
}

class _WaterAmountDialogState extends State<_WaterAmountDialog> {
  final _form = GlobalKey<FormState>();
  final _controller = TextEditingController();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Add water'),
        content: Form(
            key: _form,
            child: TextFormField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'Amount in ml', suffixText: 'ml'),
              validator: (raw) => parseWaterAmountMl(raw ?? '') == null
                  ? 'Enter a positive whole amount in ml'
                  : null,
            )),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () {
                if (_form.currentState!.validate()) {
                  Navigator.pop(context, parseWaterAmountMl(_controller.text));
                }
              },
              child: const Text('Add')),
        ],
      );
}
