import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class WeatherForecastDay {
  const WeatherForecastDay({
    required this.date,
    required this.temperature,
    required this.precipitation,
    required this.windKph,
    required this.uv,
    required this.weatherCode,
  });

  final DateTime date;
  final int temperature;
  final int precipitation;
  final int windKph;
  final int uv;
  final int weatherCode;
}

class WeatherForecastService {
  WeatherForecastService({http.Client? client})
      : _client = client ?? http.Client(),
        _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;

  void dispose() {
    if (_ownsClient) _client.close();
  }

  Future<List<WeatherForecastDay>> fetchLocalForecast() async {
    final position = await _currentPosition();
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': position.latitude.toString(),
      'longitude': position.longitude.toString(),
      'daily':
          'weather_code,temperature_2m_max,precipitation_probability_max,wind_speed_10m_max,uv_index_max',
      'timezone': 'auto',
      'forecast_days': '16',
    });
    final response =
        await _client.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw const WeatherForecastException(
          'The weather service is unavailable.');
    }

    return parseForecast(response.body);
  }

  /// Validates remote data before indexing its parallel daily arrays.
  static List<WeatherForecastDay> parseForecast(String body) {
    try {
      final payload = jsonDecode(body) as Map<String, dynamic>;
      final daily = payload['daily'] as Map<String, dynamic>;
      final dates = List<String>.from(daily['time'] as List);
      final fields = [
        'temperature_2m_max',
        'precipitation_probability_max',
        'wind_speed_10m_max',
        'uv_index_max',
        'weather_code',
      ];
      final values = <String, List<num>>{};
      for (final field in fields) {
        final items = List<num>.from(daily[field] as List);
        if (items.length != dates.length ||
            items.any((item) => !item.isFinite)) {
          throw const FormatException('Invalid daily forecast');
        }
        values[field] = items;
      }
      return List.generate(
          dates.length,
          (index) => WeatherForecastDay(
                date: DateTime.parse(dates[index]),
                temperature: values['temperature_2m_max']![index].round(),
                precipitation:
                    values['precipitation_probability_max']![index].round(),
                windKph: values['wind_speed_10m_max']![index].round(),
                uv: values['uv_index_max']![index].round(),
                weatherCode: values['weather_code']![index].toInt(),
              ));
    } on FormatException {
      throw const WeatherForecastException(
          'The weather service returned an invalid forecast.');
    } on TypeError {
      throw const WeatherForecastException(
          'The weather service returned an incomplete forecast.');
    }
  }

  Future<Position> _currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const WeatherForecastException(
          'Turn on Location Services to load local weather.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const WeatherForecastException(
          'Allow location access to load local weather.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const WeatherForecastException(
          'Allow location access for Health Tracker in Settings to load local weather.');
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }
}

class WeatherForecastException implements Exception {
  const WeatherForecastException(this.message);

  final String message;

  @override
  String toString() => message;
}
