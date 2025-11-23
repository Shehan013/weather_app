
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
          '''Temperature: $temp°C
Windspeed: $windspeed km/h
Weathercode: $weathercode''';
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
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _indexController,
                decoration: const InputDecoration(
                  labelText: 'Enter Student Index (e.g., 224120V)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _getWeather,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Get Weather'),
              ),
              const SizedBox(height: 24),
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (_errorMessage.isNotEmpty)
                Center(
                  child: Text(
                    _errorMessage,
                    style: const TextStyle(color: Colors.red, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                )
              else if (_weatherData.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Student Index: $_studentIndex'),
                    Text('Coordinates: $_coordinates'),
                    const SizedBox(height: 8),
                    Text(
                      'Request URL: $_requestUrl',
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Weather Update',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _weatherData,
                            style: const TextStyle(fontSize: 16, height: 1.5),
                          ),
                          const SizedBox(height: 16),
                          Align(
                            alignment: Alignment.bottomRight,
                            child: Text(
                              'Last Update: $_lastUpdateTime ${_isCached ? '(cached)' : ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
