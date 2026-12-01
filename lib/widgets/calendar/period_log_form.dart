import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/calendar_data_provider.dart';
import '../common.dart';
import '../storage_retry_notice.dart';
import 'calendar_form_fields.dart';
import 'calendar_presentation.dart';
import 'calendar_sheet.dart';

Future<void> showCalendarPeriodLogForm(BuildContext context, DateTime date,
        {PeriodLog? existing}) =>
    showCalendarSheet(
      context,
      title: 'Cycle log',
      subtitle: 'Log how you feel for ${calendarWeekdayDate(date)}.',
      builder: (_) => _PeriodLogForm(date: date, existing: existing),
    );

class _PeriodLogForm extends StatefulWidget {
  const _PeriodLogForm({required this.date, this.existing});
  final DateTime date;
  final PeriodLog? existing;
  @override
  State<_PeriodLogForm> createState() => _PeriodLogFormState();
}

class _PeriodLogFormState extends State<_PeriodLogForm> {
  final saveAction = FormStorageAction();
  static const symptoms = [
    'Headache',
    'Bloating',
    'Fatigue',
    'Tenderness',
    'Acne'
  ];
  static const moods = ['Happy', 'Calm', 'Low', 'Irritable'];
  static const flows = ['None', 'Light', 'Medium', 'Heavy'];
  late final selectedSymptoms = {...?widget.existing?.symptoms};
  late final notes = TextEditingController(text: widget.existing?.notes ?? '');
  late String mood = widget.existing?.mood ?? 'Calm';
  late String flow = widget.existing?.flow ?? 'None';
  late double cramps = widget.existing?.cramps.toDouble() ?? 1;
  late double energy = widget.existing?.energy.toDouble() ?? 3;
  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final date = widget.date;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CalendarFieldLabel('Symptoms'),
        Wrap(
            spacing: 7,
            runSpacing: 7,
            children: symptoms
                .map((symptom) => FilterChip(
                    label: Text(symptom),
                    selected: selectedSymptoms.contains(symptom),
                    onSelected: (value) => setState(() => value
                        ? selectedSymptoms.add(symptom)
                        : selectedSymptoms.remove(symptom))))
                .toList()),
        const SizedBox(height: 17),
        const CalendarFieldLabel('Mood'),
        Wrap(
            spacing: 7,
            children: moods
                .map((value) => ChoiceChip(
                    label: Text(value),
                    selected: mood == value,
                    onSelected: (_) => setState(() => mood = value)))
                .toList()),
        const SizedBox(height: 17),
        const CalendarFieldLabel('Flow'),
        Wrap(
            spacing: 7,
            children: flows
                .map((value) => ChoiceChip(
                    label: Text(value),
                    selected: flow == value,
                    onSelected: (_) => setState(() => flow = value)))
                .toList()),
        const SizedBox(height: 15),
        CalendarSliderField(
            label: 'Cramps',
            value: cramps,
            onChanged: (value) => setState(() => cramps = value)),
        CalendarSliderField(
            label: 'Energy',
            value: energy,
            onChanged: (value) => setState(() => energy = value)),
        TextField(
            controller: notes,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Notes (optional)')),
        const SizedBox(height: 20),
        PrimaryButton(
            label: 'Save cycle log',
            onPressed: () async {
              final saved = await saveAction.run(
                  context,
                  () => context.read<CalendarDataProvider>().savePeriodLog(
                      PeriodLog(
                          date: calendarDateOnly(date),
                          symptoms: selectedSymptoms.toList(),
                          mood: mood,
                          cramps: cramps.round(),
                          flow: flow,
                          energy: energy.round(),
                          notes: notes.text.trim())));
              if (!saved) return;
              if (context.mounted) closeCalendarSheet(context);
            }),
      ],
    );
  }
}
