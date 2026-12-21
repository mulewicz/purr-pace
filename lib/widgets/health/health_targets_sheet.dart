import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/health/local_health_state.dart';
import '../../providers/health/health_provider.dart';

Future<void> showHealthTargetsSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _HealthTargetsForm(),
    );

class _HealthTargetsForm extends StatefulWidget {
  const _HealthTargetsForm();
  @override
  State<_HealthTargetsForm> createState() => _HealthTargetsFormState();
}

class _HealthTargetsFormState extends State<_HealthTargetsForm> {
  final _form = GlobalKey<FormState>();
  final _steps = TextEditingController();
  final _calories = TextEditingController();
  final _water = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final health = context.read<HealthProvider>();
    await health.ready;
    if (!mounted) return;
    _steps.text = health.data.stepsGoal.toString();
    _calories.text = health.data.caloriesGoal.toString();
    _water.text = health.data.waterGoal.toString();
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _steps.dispose();
    _calories.dispose();
    _water.dispose();
    super.dispose();
  }

  String? _validateInteger(String? raw) {
    final value = int.tryParse(raw?.trim() ?? '');
    return value == null || value <= 0 || value > maxExactHealthInteger
        ? 'Enter a positive whole number'
        : null;
  }

  double? _parseWater(String? raw) =>
      double.tryParse((raw ?? '').trim().replaceAll(',', '.'));
  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final health = context.read<HealthProvider>();
    setState(() {
      _saving = true;
      _error = null;
    });
    health.updateDailyGoals(
        steps: int.parse(_steps.text.trim()),
        calories: int.parse(_calories.text.trim()),
        waterLitres: _parseWater(_water.text)!);
    try {
      if (health.storageError != null) {
        await health.retryLocalSave();
      } else {
        await health.flush();
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Could not save your targets. Your changes are kept here. Try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : Form(
                    key: _form,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Daily targets',
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 16),
                        TextFormField(
                            controller: _steps,
                            decoration: const InputDecoration(
                                labelText: 'Steps per day'),
                            keyboardType: TextInputType.number,
                            validator: _validateInteger,
                            enabled: !_saving),
                        const SizedBox(height: 12),
                        TextFormField(
                            controller: _calories,
                            decoration: const InputDecoration(
                                labelText: 'Active calories per day',
                                suffixText: 'kcal'),
                            keyboardType: TextInputType.number,
                            validator: _validateInteger,
                            enabled: !_saving),
                        const SizedBox(height: 12),
                        TextFormField(
                            controller: _water,
                            decoration: const InputDecoration(
                                labelText: 'Water per day', suffixText: 'L'),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            enabled: !_saving,
                            validator: (raw) {
                              final value = _parseWater(raw);
                              return value == null ||
                                      !value.isFinite ||
                                      value <= 0
                                  ? 'Enter a positive amount'
                                  : null;
                            }),
                        if (_error != null)
                          Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(_error!,
                                  style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error))),
                        const SizedBox(height: 20),
                        FilledButton(
                            onPressed: _saving ? null : _save,
                            child: Text(_saving ? 'Saving…' : 'Save targets')),
                      ],
                    ))),
      );
}
