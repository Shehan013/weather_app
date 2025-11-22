
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const WeatherApp(),
    );
  }
}

class WeatherApp extends StatefulWidget {
  const WeatherApp({super.key});

  @override
  State<WeatherApp> createState() => _WeatherAppState();
}

class _WeatherAppState extends State<WeatherApp> {
  final TextEditingController _indexController = TextEditingController();
  String _studentIndex = '';
  String _coordinates = '';
  String _requestUrl = '';
  String _weatherData = '';
  String _lastUpdateTime = '';
  bool _isLoading = false;
  String _errorMessage = '';
  bool _isCached = false;

  @override
  void initState() {
    super.initState();
    _loadCachedData();
  }

  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _studentIndex = prefs.getString('studentIndex') ?? '';
      _coordinates = prefs.getString('coordinates') ?? '';
      _requestUrl = prefs.getString('requestUrl') ?? '';
      _weatherData = prefs.getString('weatherData') ?? '';
      _lastUpdateTime = prefs.getString('lastUpdateTime') ?? '';
      if (_weatherData.isNotEmpty) {
        _isCached = true;
      }
    });
  }

  Future<void> _saveDataToCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('studentIndex', _studentIndex);
    await prefs.setString('coordinates', _coordinates);
    await prefs.setString('requestUrl', _requestUrl);
    await prefs.setString('weatherData', _weatherData);
    await prefs.setString('lastUpdateTime', _lastUpdateTime);
  }

  void _getWeather() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _isCached = false;
    });

    try {
      final index = _indexController.text;
      if (index.isEmpty) {
        throw 'Student Index cannot be empty';
      }
      else if (index.length != 7) {
        throw 'Invalid Student Index';
      }

      final firstTwo = int.parse(index.substring(0, 2));
      final nextTwo = int.parse(index.substring(2, 4));
      final lat = 5 + (firstTwo / 10.0);
      final lon = 79 + (nextTwo / 10.0);

      setState(() {
        _studentIndex = index;
        _coordinates = 'Lat: $lat, Lon: $lon';
      });

      final url =
          'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current_weather=true';
      setState(() {
        _requestUrl = url;
      });

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final weather = data['current_weather'];
        final temp = weather['temperature'];
        final windspeed = weather['windspeed'];
        final weathercode = weather['weathercode'];
        setState(() {
          _weatherData =
          'Temperature: $temp°C\nWindspeed: $windspeed km/h\nWeathercode: $weathercode';
          _lastUpdateTime = DateTime.now().toString();
          _saveDataToCache();
        });
      } else {
        throw 'Failed to fetch weather data';
      }
    } catch (e) {
      setState(() {
        if (e is String) {
          _errorMessage = e;
        } else {
          _errorMessage = 'An error occurred. Please check your network connection.';
        }
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather App'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _indexController,
              decoration: const InputDecoration(
                labelText: 'Enter Student Index (e.g., 224120V)',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _getWeather,
              child: const Text('Get Weather'),
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_errorMessage.isNotEmpty)
                Text(
                  _errorMessage,
                  style: const TextStyle(color: Colors.red),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Student Index: $_studentIndex'),
                    Text('Coordinates: $_coordinates'),
                    const SizedBox(height: 8),
                    Text(
                      _requestUrl,
                      style: const TextStyle(fontSize: 10),
                    ),
                    const SizedBox(height: 8),
                    Text('Last Update: $_lastUpdateTime ${_isCached ? '(cached)' : ''}'),
                    const SizedBox(height: 16),
                    Text(_weatherData),
                  ],
                ),
          ],
        ),
      ),
    );
  }
}
