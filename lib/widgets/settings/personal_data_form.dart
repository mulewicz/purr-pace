import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/account/profile_provider.dart';
import '../common.dart';
import '../shared/storage_retry_notice.dart';
import 'settings_sheet.dart';

Future<void> showSettingsPersonalData(BuildContext context) async {
  final profile = context.read<ProfileProvider>();
  final loaded = await runStorageAction(context, () => profile.ready);
  if (!loaded || !context.mounted) return;
  await showSettingsSheet(
    context,
    title: 'Personal data',
    subtitle: 'Keep your information accurate for personalized targets.',
    builder: (_) => const _PersonalDataForm(),
  );
}

class _PersonalDataForm extends StatefulWidget {
  const _PersonalDataForm();
  @override
  State<_PersonalDataForm> createState() => _PersonalDataFormState();
}

class _PersonalDataFormState extends State<_PersonalDataForm> {
  final saveAction = FormStorageAction();
  final formKey = GlobalKey<FormState>();
  late final profile = context.read<ProfileProvider>();
  late final name = TextEditingController(text: profile.displayName);
  late final email = TextEditingController(text: profile.email);
  late final age = TextEditingController(text: profile.age?.toString() ?? '');
  late final height =
      TextEditingController(text: profile.heightCm?.toString() ?? '');
  late final weight =
      TextEditingController(text: profile.weightKg?.toString() ?? '');
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    age.dispose();
    height.dispose();
    weight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: formKey,
        child: Column(
          children: [
            TextFormField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (value) =>
                  (value?.trim().length ?? 0) < 2 ? 'Enter your name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email address'),
              validator: (value) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                      .hasMatch(value?.trim() ?? '')
                  ? null
                  : 'Enter a valid email address',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: _SheetNumberField(controller: age, label: 'Age')),
                const SizedBox(width: 10),
                Expanded(
                    child:
                        _SheetNumberField(controller: height, label: 'Height')),
                const SizedBox(width: 10),
                Expanded(
                  child: _SheetNumberField(controller: weight, label: 'Weight'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Save changes',
              onPressed: () async {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final saved = await saveAction.run(
                    context,
                    () => profile.updatePersonalData(
                          name: name.text,
                          email: email.text,
                          age: int.parse(age.text),
                          heightCm: int.parse(height.text),
                          weightKg: int.parse(weight.text),
                        ));
                if (!saved) return;
                if (context.mounted) closeSettingsSheet(context);
              },
            ),
          ],
        ),
      );
}

class _SheetNumberField extends StatelessWidget {
  const _SheetNumberField({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final number = int.tryParse(value ?? '');
        return number == null || number <= 0 ? 'Required' : null;
      },
    );
  }
}
