import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/services/weather/weather_forecast_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _forecast() => {
      'daily': {
        'time': ['2026-10-29'],
        'temperature_2m_max': [15.5],
        'precipitation_probability_max': [20],
        'wind_speed_10m_max': [12],
        'uv_index_max': [2],
        'weather_code': [1],
      }
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('weather parser handles a valid forecast', () {
    final day =
        WeatherForecastService.parseForecast(jsonEncode(_forecast())).single;
    expect(day.temperature, 16);
    expect(day.date, DateTime(2026, 10, 29));
  });
  for (final malformed in [
    'null',
    '{}',
    '{broken',
    jsonEncode({
      'daily': {
        'time': ['2026-10-29']
      }
    })
  ]) {
    test('weather parser reports malformed response $malformed', () {
      expect(() => WeatherForecastService.parseForecast(malformed),
          throwsA(isA<WeatherForecastException>()));
    });
  }
  test('weather parser rejects mismatched daily arrays', () {
    final payload = _forecast();
    (payload['daily'] as Map<String, dynamic>)['uv_index_max'] = <num>[];
    expect(() => WeatherForecastService.parseForecast(jsonEncode(payload)),
        throwsA(isA<WeatherForecastException>()));
  });
}
