import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/account/profile_provider.dart';
import '../../app/theme.dart';
import '../common.dart';
import '../shared/storage_retry_notice.dart';
import 'settings_sheet.dart';

void showSettingsAvatarPicker(BuildContext context) {
  final saveAction = FormStorageAction();
  showSettingsSheet(
    context,
    title: 'Choose your avatar',
    subtitle: 'Pick the one that feels most like you.',
    builder: (_) => Consumer<ProfileProvider>(
      builder: (context, profile, _) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: ProfileProvider.avatars.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemBuilder: (context, index) {
          final avatar = ProfileProvider.avatars[index];
          final selected = profile.selectedAvatar == avatar;
          return Semantics(
              label: 'Avatar ${index + 1}',
              selected: selected,
              button: true,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () async {
                  final saved = await saveAction.run(
                      context, () => profile.selectAvatar(avatar));
                  if (!saved) return;
                  if (context.mounted) closeSettingsSheet(context);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppColors.yellow : Colors.transparent,
                    border: Border.all(
                      color: selected ? AppColors.yellow : context.appLine,
                    ),
                  ),
                  child:
                      ClipOval(child: Image.asset(avatar, fit: BoxFit.cover)),
                ),
              ));
        },
      ),
    ),
  );
}

Future<void> showSettingsHealthGoals(BuildContext context) async {
  final saveAction = FormStorageAction();
  const options = [
    'Move more',
    'Lose weight',
    'Sleep better',
    'Reduce stress',
    'Track my health',
  ];
  final profile = context.read<ProfileProvider>();
  final loaded = await runStorageAction(context, () => profile.ready);
  if (!loaded || !context.mounted) return;
  final selected = profile.healthGoals.toSet();

  await showSettingsSheet(
    context,
    title: 'Health goals',
    subtitle: 'Select one or more priorities for your health plan.',
    builder: (_) => StatefulBuilder(
      builder: (context, setSheetState) => Column(
        children: [
          SettingsSheetGroup(
            children: [
              for (final goal in options)
                CheckboxListTile(
                  value: selected.contains(goal),
                  title: Text(goal),
                  activeColor: AppColors.ink,
                  checkColor: AppColors.yellow,
                  controlAffinity: ListTileControlAffinity.trailing,
                  onChanged: (value) => setSheetState(() {
                    value == true ? selected.add(goal) : selected.remove(goal);
                  }),
                ),
            ],
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Save goals',
            onPressed: () async {
              if (selected.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Choose at least one goal.')),
                );
                return;
              }
              final saved = await saveAction.run(
                  context, () => profile.updateHealthGoals(selected.toList()));
              if (!saved) return;
              if (context.mounted) closeSettingsSheet(context);
            },
          ),
        ],
      ),
    ),
  );
}
