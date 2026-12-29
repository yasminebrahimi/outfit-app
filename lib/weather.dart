import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Today's weather from Open-Meteo. Free API = non-commercial only: switch to a paid plan before launch.
/// The phone asks Open-Meteo directly
/// with the city she picked; only the temperature and "rain" go on to our API.
class City {
  const City({required this.name, required this.lat, required this.lon, this.country});
  final String name;
  final double lat;
  final double lon;
  final String? country;

  Map<String, dynamic> toJson() => {'name': name, 'lat': lat, 'lon': lon, 'country': country};
  factory City.fromJson(Map<String, dynamic> j) => City(
        name: j['name'] as String,
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
        country: j['country'] as String?,
      );
}

class Weather {
  const Weather({required this.temp, required this.high, required this.low, required this.code, required this.rain});
  final double temp; // now, °C
  final double high;
  final double low;
  final int code; // WMO weather code
  final bool rain; // rain or snow expected today

  String get label => switch (code) {
        0 => 'Clear',
        1 || 2 => 'Partly cloudy',
        3 => 'Cloudy',
        45 || 48 => 'Fog',
        >= 51 && <= 67 || >= 80 && <= 82 => 'Rain',
        >= 71 && <= 77 || 85 || 86 => 'Snow',
        >= 95 => 'Thunder',
        _ => 'Cloudy',
      };

  /// One short line for the outfit card.
  String get advice {
    if (code >= 71 && code <= 77 || code == 85 || code == 86) return 'Snowy · warm layers';
    if (rain) return 'Rain today · take a jacket';
    if (temp < 0) return 'Freezing · bundle up';
    if (temp < 10) return 'Cold · layers';
    if (temp < 15) return 'Cool · a light jacket';
    if (temp < 22) return 'Mild';
    return 'Warm · keep it light';
  }
}

final _open = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));

Future<List<City>> searchCities(String q) async {
  if (q.trim().length < 2) return const [];
  final r = await _open.get('https://geocoding-api.open-meteo.com/v1/search',
      queryParameters: {'name': q.trim(), 'count': 6, 'language': 'en', 'format': 'json'});
  final list = (r.data['results'] as List?) ?? const [];
  return [
    for (final c in list.cast<Map>())
      City(
        name: c['name'] as String,
        lat: (c['latitude'] as num).toDouble(),
        lon: (c['longitude'] as num).toDouble(),
        country: c['country'] as String?,
      ),
  ];
}

Future<Weather> fetchWeather(City c) async {
  final r = await _open.get('https://api.open-meteo.com/v1/forecast', queryParameters: {
    'latitude': c.lat,
    'longitude': c.lon,
    'current': 'temperature_2m,weather_code',
    'daily': 'temperature_2m_max,temperature_2m_min,precipitation_probability_max,weather_code',
    'timezone': 'auto',
    'forecast_days': 1,
  });
  final cur = r.data['current'] as Map;
  final d = r.data['daily'] as Map;
  final dayCode = ((d['weather_code'] as List).first as num).toInt();
  final rainChance = ((d['precipitation_probability_max'] as List).first as num?)?.toInt() ?? 0;
  return Weather(
    temp: (cur['temperature_2m'] as num).toDouble(),
    high: ((d['temperature_2m_max'] as List).first as num).toDouble(),
    low: ((d['temperature_2m_min'] as List).first as num).toDouble(),
    code: (cur['weather_code'] as num).toInt(),
    rain: rainChance >= 50 || (dayCode >= 51 && dayCode <= 67) || (dayCode >= 80 && dayCode <= 82),
  );
}

/// The city she picked, kept on the phone.
class CityNotifier extends AsyncNotifier<City?> {
  static const _key = 'weather_city';
  final _store = const FlutterSecureStorage();

  @override
  Future<City?> build() async {
    final raw = await _store.read(key: _key);
    return raw == null ? null : City.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> set(City? c) async {
    if (c == null) {
      await _store.delete(key: _key);
    } else {
      await _store.write(key: _key, value: jsonEncode(c.toJson()));
    }
    state = AsyncData(c);
  }
}

final cityProvider = AsyncNotifierProvider<CityNotifier, City?>(CityNotifier.new);

/// null = no city yet, or the weather couldn't be loaded (the outfit still works without it).
final weatherProvider = FutureProvider.autoDispose<Weather?>((ref) async {
  final city = await ref.watch(cityProvider.future);
  if (city == null) return null;
  try {
    return await fetchWeather(city);
  } catch (_) {
    return null;
  }
});
