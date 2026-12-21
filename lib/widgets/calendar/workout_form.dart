import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/calendar/calendar_data_provider.dart';
import '../common.dart';
import '../shared/storage_retry_notice.dart';
import 'calendar_form_fields.dart';
import 'calendar_presentation.dart';
import 'calendar_sheet.dart';

Future<void> showCalendarWorkoutForm(
        BuildContext context, DateTime initialDate) =>
    showCalendarSheet(
      context,
      title: 'Log workout',
      subtitle: 'Build your training history one activity at a time.',
      builder: (_) => _WorkoutForm(
          initialDate: initialDate.isAfter(DateTime.now())
              ? calendarDateOnly(DateTime.now())
              : initialDate),
    );

class _WorkoutForm extends StatefulWidget {
  const _WorkoutForm({required this.initialDate});
  final DateTime initialDate;
  @override
  State<_WorkoutForm> createState() => _WorkoutFormState();
}

class _WorkoutFormState extends State<_WorkoutForm> {
  final saveAction = FormStorageAction();
  final formKey = GlobalKey<FormState>();
  final duration = TextEditingController(text: '30');
  final distance = TextEditingController(text: '0');
  final calories = TextEditingController(text: '200');
  final notes = TextEditingController();
  late DateTime date = widget.initialDate;
  String type = 'Running';
  String intensity = 'Moderate';
  static const types = ['Running', 'Cycling', 'Gym', 'Walking', 'Yoga'];
  static const intensities = ['Easy', 'Moderate', 'High'];
  @override
  void dispose() {
    duration.dispose();
    distance.dispose();
    calories.dispose();
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        children: [
          CalendarDateButton(
              label: 'Date',
              value: calendarWeekdayDate(date),
              onTap: () async {
                final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(date.year < 2020 ? date.year : 2020),
                    lastDate: DateTime.now());
                if (picked != null && mounted) setState(() => date = picked);
              }),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
              initialValue: type,
              decoration: const InputDecoration(labelText: 'Activity'),
              items: types
                  .map((value) =>
                      DropdownMenuItem(value: value, child: Text(value)))
                  .toList(),
              onChanged: (value) => setState(() => type = value!)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: CalendarNumericField(
                    controller: duration, label: 'Minutes', allowZero: false)),
            const SizedBox(width: 10),
            Expanded(
                child: CalendarNumericField(
                    controller: distance,
                    label: 'Distance km',
                    decimals: true)),
            const SizedBox(width: 10),
            Expanded(
                child: CalendarNumericField(
                    controller: calories, label: 'Calories')),
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
              initialValue: intensity,
              decoration: const InputDecoration(labelText: 'Intensity'),
              items: intensities
                  .map((value) =>
                      DropdownMenuItem(value: value, child: Text(value)))
                  .toList(),
              onChanged: (value) => setState(() => intensity = value!)),
          const SizedBox(height: 12),
          TextField(
              controller: notes,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Notes (optional)')),
          const SizedBox(height: 20),
          PrimaryButton(
              label: 'Save workout',
              onPressed: () async {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final saved = await saveAction.run(
                    context,
                    () => context
                        .read<CalendarDataProvider>()
                        .addWorkout(WorkoutCalendarEvent(
                          id: DateTime.now().microsecondsSinceEpoch.toString(),
                          date: calendarDateOnly(date),
                          type: type,
                          durationMinutes: int.parse(duration.text),
                          distanceKm: double.parse(distance.text),
                          calories: int.parse(calories.text),
                          intensity: intensity,
                          notes: notes.text.trim(),
                        )));
                if (!saved) return;
                if (context.mounted) closeCalendarSheet(context);
              }),
        ],
      ),
    );
  }
}
