import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app/app_routes.dart';
import '../../providers/settings/calendar_settings_provider.dart';
import '../../providers/calendar/calendar_data_provider.dart';
import '../../providers/settings/feature_settings_provider.dart';
import '../../providers/account/auth_provider.dart';
import '../../providers/account/profile_provider.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';

class OnboardingWizardScreen extends StatefulWidget {
  const OnboardingWizardScreen({super.key});

  @override
  State<OnboardingWizardScreen> createState() => _OnboardingWizardScreenState();
}

class _OnboardingWizardScreenState extends State<OnboardingWizardScreen> {
  static const _stepTitles = [
    'Personal data',
    'Health goals',
    'Activity level',
    'Health modules',
    'Calendar',
    'Your setup',
  ];

  final _personalFormKey = GlobalKey<FormState>();
  final _pageController = PageController();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  int _currentStep = 0;
  final Set<String> _goals = {};
  String? _activityLevel;
  final Set<String> _modules = {'Steps', 'Heart rate'};
  final Set<CalendarKind> _calendars = {CalendarKind.sport};
  String? _avatar;
  String? _selectionError;
  bool _isSaving = false;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  bool _validateCurrentStep() {
    var valid = true;
    var message = '';

    switch (_currentStep) {
      case 0:
        valid = _personalFormKey.currentState?.validate() ?? false;
      case 1:
        valid = _goals.isNotEmpty;
        message = 'Choose at least one health goal.';
      case 2:
        valid = _activityLevel != null;
        message = 'Choose your current activity level.';
      case 3:
        valid = _modules.isNotEmpty;
        message = 'Enable at least one health module.';
      case 4:
        valid = _calendars.isNotEmpty;
        message = 'Choose at least one calendar preference.';
      case 5:
        valid = _avatar != null;
        message = 'Choose an avatar to continue.';
    }

    setState(() => _selectionError = valid ? null : message);
    return valid;
  }

  void _next() {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    if (!_validateCurrentStep()) return;

    if (_currentStep == _stepTitles.length - 1) {
      _completeOnboarding();
      return;
    }

    setState(() {
      _currentStep++;
      _selectionError = null;
    });
    _pageController.animateToPage(
      _currentStep,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _back() {
    if (_isSaving) return;
    if (_currentStep == 0) {
      Navigator.maybePop(context);
      return;
    }

    setState(() {
      _currentStep--;
      _selectionError = null;
    });
    _pageController.animateToPage(
      _currentStep,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _completeOnboarding() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final name = _nameController.text;
    final age = int.parse(_ageController.text);
    final height = int.parse(_heightController.text);
    final weight = int.parse(_weightController.text);
    final avatar = _avatar!;
    final activityLevel = _activityLevel!;
    final goals = _goals.toList();
    final calendars = Set<CalendarKind>.of(_calendars);
    final features = context.read<FeatureSettingsProvider>();
    final calendarSettings = context.read<CalendarSettingsProvider>();
    final profile = context.read<ProfileProvider>();
    final calendarData = context.read<CalendarDataProvider>();
    final auth = context.read<AuthProvider>();

    try {
      await Future.wait([
        features.setPeriodTrackerEnabled(_modules.contains('Cycle tracking')),
        features.setSleepEnabled(_modules.contains('Sleep')),
        features.setWorkoutHistoryEnabled(_modules.contains('Workouts')),
        features.setInsightsEnabled(_modules.contains('Health insights')),
        for (final kind in CalendarKind.values)
          calendarSettings.setEnabled(kind, calendars.contains(kind)),
      ]);

      await profile.saveOnboardingProfile(
        name: name,
        email: auth.email ?? '',
        age: age,
        heightCm: height,
        weightKg: weight,
        healthGoals: goals,
        activityLevel: activityLevel,
      );
      await profile.selectAvatar(avatar);
      if (calendars.contains(CalendarKind.weather)) {
        await calendarData.refreshWeather();
      }
      await auth.completeSetup();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.home,
        (_) => false,
      );
    } catch (_) {
      if (mounted) {
        setState(
            () => _selectionError = 'Could not save your setup. Try again.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _toggleValue<T>(Set<T> values, T value) {
    setState(() {
      values.contains(value) ? values.remove(value) : values.add(value);
      _selectionError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_currentStep + 1) / _stepTitles.length;

    return AppPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 22, 0),
            child: Row(
              children: [
                Material(
                  color: context.appCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                    side: BorderSide(color: context.appLine),
                  ),
                  child: InkWell(
                    onTap: _back,
                    borderRadius: BorderRadius.circular(13),
                    child: const SizedBox(
                      width: 42,
                      height: 42,
                      child: Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color:
                        context.isDarkMode ? AppColors.yellow : AppColors.ink,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'STEP ${_currentStep + 1} OF ${_stepTitles.length}',
                    style: TextStyle(
                      color: context.isDarkMode ? AppColors.ink : Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 13, 24, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: context.appLine,
                valueColor: const AlwaysStoppedAnimation(AppColors.yellow),
              ),
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _personalStep(),
                _goalsStep(),
                _activityStep(),
                _modulesStep(),
                _calendarStep(),
                _setupStep(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
            child: Column(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: _selectionError == null
                      ? const SizedBox(height: 0)
                      : Padding(
                          key: ValueKey(_selectionError),
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline_rounded,
                                  color: AppColors.deepRed, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _selectionError!,
                                  style: const TextStyle(
                                    color: AppColors.deepRed,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                PrimaryButton(
                  label: _currentStep == _stepTitles.length - 1
                      ? 'Finish setup'
                      : 'Continue',
                  onPressed: _next,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepShell({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color tint,
    required List<Widget> children,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: tint, size: 28),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          ...children,
        ],
      ),
    );
  }

  Widget _personalStep() {
    final email = context.select((AuthProvider auth) => auth.email);
    return Form(
      key: _personalFormKey,
      child: _stepShell(
        title: 'Let’s get to know you',
        subtitle: 'We use this information to personalize your daily targets.',
        icon: Icons.person_outline_rounded,
        tint: AppColors.cyan,
        children: [
          TextFormField(
            key: const ValueKey('onboarding_name'),
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon:
                  Icon(Icons.person_outline_rounded, color: AppColors.muted),
            ),
            validator: (value) => value == null || value.trim().length < 2
                ? 'Enter your name'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: ValueKey(email),
            initialValue: email,
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'Email address',
              prefixIcon:
                  Icon(Icons.mail_outline_rounded, color: AppColors.muted),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: _ageController,
                  label: 'Age',
                  suffix: 'years',
                  icon: Icons.cake_outlined,
                  min: 13,
                  max: 120,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _numberField(
                  controller: _heightController,
                  label: 'Height',
                  suffix: 'cm',
                  icon: Icons.height_rounded,
                  min: 100,
                  max: 250,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _numberField(
            controller: _weightController,
            label: 'Weight',
            suffix: 'kg',
            icon: Icons.monitor_weight_outlined,
            min: 30,
            max: 350,
          ),
        ],
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required String suffix,
    required IconData icon,
    required int min,
    required int max,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        prefixIcon: Icon(icon, color: AppColors.muted),
      ),
      validator: (value) {
        final number = int.tryParse(value ?? '');
        return number == null || number < min || number > max
            ? 'Enter $min–$max'
            : null;
      },
    );
  }

  Widget _goalsStep() {
    const options = [
      (
        'Move more',
        'Build a more active day',
        Icons.directions_walk_rounded,
        AppColors.green
      ),
      (
        'Lose weight',
        'Create sustainable habits',
        Icons.monitor_weight_outlined,
        AppColors.yellow
      ),
      (
        'Sleep better',
        'Improve rest and recovery',
        Icons.bedtime_outlined,
        AppColors.blue
      ),
      (
        'Reduce stress',
        'Support everyday wellbeing',
        Icons.self_improvement_rounded,
        AppColors.cyan
      ),
      (
        'Track my health',
        'Understand important trends',
        Icons.monitor_heart_outlined,
        AppColors.red
      ),
    ];
    return _stepShell(
      title: 'What brings you here?',
      subtitle: 'Select one or more goals. You can change these later.',
      icon: Icons.flag_outlined,
      tint: AppColors.yellow,
      children: [
        for (final option in options)
          _SelectionCard(
            title: option.$1,
            subtitle: option.$2,
            icon: option.$3,
            tint: option.$4,
            selected: _goals.contains(option.$1),
            onTap: () => _toggleValue(_goals, option.$1),
          ),
      ],
    );
  }

  Widget _activityStep() {
    const options = [
      (
        'Mostly seated',
        'Little exercise during the week',
        Icons.chair_outlined
      ),
      (
        'Lightly active',
        'Exercise 1–2 days per week',
        Icons.directions_walk_rounded
      ),
      ('Active', 'Exercise 3–4 days per week', Icons.directions_run_rounded),
      (
        'Very active',
        'Exercise 5+ days per week',
        Icons.fitness_center_rounded
      ),
    ];
    return _stepShell(
      title: 'How active are you?',
      subtitle: 'Choose the option that best describes a typical week.',
      icon: Icons.directions_run_rounded,
      tint: AppColors.green,
      children: [
        for (final option in options)
          _SelectionCard(
            title: option.$1,
            subtitle: option.$2,
            icon: option.$3,
            tint: AppColors.green,
            selected: _activityLevel == option.$1,
            onTap: () => setState(() {
              _activityLevel = option.$1;
              _selectionError = null;
            }),
          ),
      ],
    );
  }

  Widget _modulesStep() {
    const options = [
      (
        'Steps',
        'Daily movement and distance',
        Icons.directions_walk_rounded,
        AppColors.green
      ),
      (
        'Heart rate',
        'Pulse and cardiovascular trends',
        Icons.favorite_outline_rounded,
        AppColors.red
      ),
      (
        'Sleep',
        'Duration, quality and recovery',
        Icons.bedtime_outlined,
        AppColors.blue
      ),
      (
        'Workouts',
        'Activities and workout history',
        Icons.fitness_center_rounded,
        AppColors.yellow
      ),
      (
        'Cycle tracking',
        'Cycle dates and symptoms',
        Icons.calendar_month_outlined,
        AppColors.pink
      ),
      (
        'Health insights',
        'Personalized health summaries',
        Icons.auto_awesome_outlined,
        AppColors.cyan
      ),
    ];
    return _stepShell(
      title: 'Choose your modules',
      subtitle: 'Your home screen will focus on what matters to you.',
      icon: Icons.dashboard_customize_outlined,
      tint: AppColors.red,
      children: [
        for (final option in options)
          _SelectionCard(
            title: option.$1,
            subtitle: option.$2,
            icon: option.$3,
            tint: option.$4,
            selected: _modules.contains(option.$1),
            onTap: () => _toggleValue(_modules, option.$1),
          ),
      ],
    );
  }

  Widget _calendarStep() {
    return _stepShell(
      title: 'Plan around your life',
      subtitle: 'Choose which calendars should appear in your health planner.',
      icon: Icons.calendar_month_outlined,
      tint: AppColors.blue,
      children: [
        for (final kind in CalendarKind.values)
          _SelectionCard(
            title: kind.title,
            subtitle: _calendarDescription(kind),
            icon: kind.icon,
            tint: kind.color,
            selected: _calendars.contains(kind),
            onTap: () => _toggleValue(_calendars, kind),
          ),
      ],
    );
  }

  String _calendarDescription(CalendarKind kind) {
    switch (kind) {
      case CalendarKind.work:
        return 'Balance health habits with busy days';
      case CalendarKind.period:
        return 'See cycle events in your planner';
      case CalendarKind.sport:
        return 'Schedule workouts and recovery';
      case CalendarKind.weather:
        return 'Plan outdoor activities by forecast';
    }
  }

  Widget _setupStep() {
    return _stepShell(
      title: 'Make it yours',
      subtitle: 'Choose an avatar for your profile.',
      icon: Icons.auto_awesome_outlined,
      tint: AppColors.cyan,
      children: [
        Text('Choose an avatar',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 8,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemBuilder: (context, index) {
            final avatar = ProfileProvider.avatars[index];
            final selected = _avatar == avatar;
            return Semantics(
              label: 'Avatar ${index + 1}',
              selected: selected,
              button: true,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: InkWell(
                      onTap: () => setState(() {
                        _avatar = avatar;
                        _selectionError = null;
                      }),
                      customBorder: const CircleBorder(),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.yellow.withValues(alpha: .18)
                              : context.appCard,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                selected ? AppColors.yellow : context.appLine,
                            width: selected ? 3 : 1,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x10000000),
                              blurRadius: 14,
                              offset: Offset(0, 7),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(avatar, fit: BoxFit.cover),
                        ),
                      ),
                    ),
                  ),
                  if (selected)
                    const Positioned(
                      right: -1,
                      bottom: -1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.ink,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox(
                          width: 23,
                          height: 23,
                          child: Icon(Icons.check_rounded,
                              color: AppColors.yellow, size: 15),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SelectionCard extends StatelessWidget {
  const _SelectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconColor = selected && tint == AppColors.ink ? Colors.white : tint;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: selected
                  ? (context.isDarkMode ? AppColors.inkSoft : AppColors.ink)
                  : context.appCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? (context.isDarkMode ? AppColors.yellow : AppColors.ink)
                    : context.appLine,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0C000000),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: .12)
                        : tint.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconColor, size: 23),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: selected ? Colors.white : context.appText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(subtitle,
                          style: TextStyle(
                            color: selected ? Colors.white60 : AppColors.muted,
                            fontSize: 12,
                          )),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.yellow : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: selected ? AppColors.yellow : context.appLine),
                  ),
                  child: selected
                      ? const Icon(Icons.check_rounded,
                          color: AppColors.ink, size: 16)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
