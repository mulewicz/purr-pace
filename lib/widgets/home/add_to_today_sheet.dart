import '../shared/storage_retry_notice.dart';
import '../metrics/water_amount_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/calendar/calendar_data_provider.dart';
import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';
import '../common.dart';

void showAddToTodaySheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: const _AddToTodaySheet(),
    ),
  );
}

enum _AddToTodayKind { picker, water, workout, symptoms }

class _AddToTodaySheet extends StatefulWidget {
  const _AddToTodaySheet();

  @override
  State<_AddToTodaySheet> createState() => _AddToTodaySheetState();
}

class _AddToTodaySheetState extends State<_AddToTodaySheet> {
  _AddToTodayKind _kind = _AddToTodayKind.picker;

  @override
  Widget build(BuildContext context) => Container(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .84),
        decoration: BoxDecoration(
          color: context.appCard,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                        color: context.appLine,
                        borderRadius: BorderRadius.circular(99))),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (_kind != _AddToTodayKind.picker)
                    IconButton(
                      onPressed: () =>
                          setState(() => _kind = _AddToTodayKind.picker),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  if (_kind == _AddToTodayKind.picker) const SizedBox(width: 8),
                  Expanded(
                    child: Text(_title,
                        style: Theme.of(context).textTheme.titleLarge),
                  ),
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded)),
                ],
              ),
              const SizedBox(height: 5),
              Text(_subtitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 22),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: switch (_kind) {
                  _AddToTodayKind.picker => _AddPicker(
                      key: const ValueKey('picker'),
                      onWater: () =>
                          setState(() => _kind = _AddToTodayKind.water),
                      onWorkout: () =>
                          setState(() => _kind = _AddToTodayKind.workout),
                      onSymptoms: () =>
                          setState(() => _kind = _AddToTodayKind.symptoms),
                    ),
                  _AddToTodayKind.water =>
                    const _QuickWaterForm(key: ValueKey('water')),
                  _AddToTodayKind.workout =>
                    const _QuickWorkoutForm(key: ValueKey('workout')),
                  _AddToTodayKind.symptoms =>
                    const _QuickSymptomsForm(key: ValueKey('symptoms')),
                },
              ),
            ],
          ),
        ),
      );

  String get _title => switch (_kind) {
        _AddToTodayKind.picker => 'Add to today',
        _AddToTodayKind.water => 'Add water',
        _AddToTodayKind.workout => 'Log workout',
        _AddToTodayKind.symptoms => 'Log symptoms',
      };

  String get _subtitle => switch (_kind) {
        _AddToTodayKind.picker => 'A quick update takes just a few seconds.',
        _AddToTodayKind.water =>
          'Choose an amount for your hydration timeline.',
        _AddToTodayKind.workout =>
          'Add a completed activity to Sport calendar.',
        _AddToTodayKind.symptoms => 'A small cycle check-in for today.',
      };
}

class _AddPicker extends StatelessWidget {
  const _AddPicker({
    super.key,
    required this.onWater,
    required this.onWorkout,
    required this.onSymptoms,
  });

  final VoidCallback onWater;
  final VoidCallback onWorkout;
  final VoidCallback onSymptoms;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          _AddChoice(
              icon: Icons.water_drop_rounded,
              tint: AppColors.cyan,
              title: 'Water',
              subtitle: 'Add a glass to your hydration goal',
              onTap: onWater),
          const SizedBox(height: 11),
          _AddChoice(
              icon: Icons.directions_run_rounded,
              tint: AppColors.green,
              title: 'Workout',
              subtitle: 'Log an activity in Sport calendar',
              onTap: onWorkout),
          const SizedBox(height: 11),
          _AddChoice(
              icon: Icons.favorite_rounded,
              tint: AppColors.pink,
              title: 'Symptoms',
              subtitle: 'Track mood, flow and how you feel',
              onTap: onSymptoms),
        ],
      );
}

class _AddChoice extends StatelessWidget {
  const _AddChoice({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: tint.withValues(alpha: .11),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                    color: tint.withValues(alpha: .18), shape: BoxShape.circle),
                child: Icon(icon, color: tint, size: 24),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Text(subtitle,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 11)),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: tint, size: 20),
            ],
          ),
        ),
      );
}

class _QuickWaterForm extends StatefulWidget {
  const _QuickWaterForm({super.key});

  @override
  State<_QuickWaterForm> createState() => _QuickWaterFormState();
}

class _QuickWaterFormState extends State<_QuickWaterForm> {
  final _controller = TextEditingController(text: '250');
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Row(
            children: [
              for (final amount in [250, 500])
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: amount == 250 ? 10 : 0),
                    child: OutlinedButton(
                      onPressed: () =>
                          setState(() => _controller.text = '$amount'),
                      child: Text('+$amount ml'),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
                labelText: 'Custom amount',
                suffixText: 'ml',
                errorText: _error),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Add water',
            onPressed: () {
              final amount = parseWaterAmountMl(_controller.text);
              if (amount == null) {
                setState(() => _error = 'Enter a positive whole amount in ml');
                return;
              }
              context.read<HealthProvider>().addWater(amount / 1000);
              Navigator.pop(context);
            },
          ),
        ],
      );
}

class _QuickWorkoutForm extends StatefulWidget {
  const _QuickWorkoutForm({super.key});

  @override
  State<_QuickWorkoutForm> createState() => _QuickWorkoutFormState();
}

class _QuickWorkoutFormState extends State<_QuickWorkoutForm> {
  final _saveAction = FormStorageAction();
  String _type = 'Running';
  int _minutes = 30;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Activity'),
            items: const ['Running', 'Gym', 'Cycling', 'Walking', 'Yoga']
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (value) => setState(() => _type = value!),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text('Duration',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              IconButton(
                  onPressed: _minutes <= 10
                      ? null
                      : () => setState(() => _minutes -= 5),
                  icon: const Icon(Icons.remove_circle_outline_rounded)),
              Text('$_minutes min',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              IconButton(
                  onPressed: () => setState(() => _minutes += 5),
                  icon: const Icon(Icons.add_circle_outline_rounded)),
            ],
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Save workout',
            onPressed: () async {
              final calories = _type == 'Walking'
                  ? 120
                  : _type == 'Yoga'
                      ? 100
                      : 240;
              final saved = await _saveAction.run(
                  context,
                  () => context
                      .read<CalendarDataProvider>()
                      .addWorkout(WorkoutCalendarEvent(
                        id: 'quick-${DateTime.now().microsecondsSinceEpoch}',
                        date: DateTime.now(),
                        type: _type,
                        durationMinutes: _minutes,
                        distanceKm: _type == 'Running' ? 4.2 : 0,
                        calories: calories,
                        intensity: 'Moderate',
                        notes: 'Logged from Add to today.',
                      )));
              if (!saved) return;
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      );
}

class _QuickSymptomsForm extends StatefulWidget {
  const _QuickSymptomsForm({super.key});

  @override
  State<_QuickSymptomsForm> createState() => _QuickSymptomsFormState();
}

class _QuickSymptomsFormState extends State<_QuickSymptomsForm> {
  final _saveAction = FormStorageAction();
  String _mood = 'Okay';
  String _flow = 'None';
  double _cramps = 0;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Mood', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            children: ['Great', 'Okay', 'Low']
                .map((item) => ChoiceChip(
                    label: Text(item),
                    selected: _mood == item,
                    onSelected: (_) => setState(() => _mood = item)))
                .toList(),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _flow,
            decoration: const InputDecoration(labelText: 'Flow'),
            items: const ['None', 'Light', 'Medium', 'Heavy']
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (value) => setState(() => _flow = value!),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text('Cramps',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              Expanded(
                child: Slider(
                  value: _cramps,
                  min: 0,
                  max: 5,
                  divisions: 5,
                  activeColor: AppColors.pink,
                  onChanged: (value) => setState(() => _cramps = value),
                ),
              ),
              Text('${_cramps.round()}/5'),
            ],
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Save symptoms',
            onPressed: () async {
              final saved = await _saveAction.run(
                  context,
                  () => context
                      .read<CalendarDataProvider>()
                      .savePeriodLog(PeriodLog(
                        date: DateTime.now(),
                        symptoms: const [],
                        mood: _mood,
                        cramps: _cramps.round(),
                        flow: _flow,
                        energy: 3,
                        notes: 'Logged from Add to today.',
                      )));
              if (!saved) return;
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      );
}
