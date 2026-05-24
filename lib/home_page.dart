import 'package:flutter/material.dart';

import 'gemini_service.dart';
import 'weather_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController cityController = TextEditingController();

  String? cityName;
  double? temperature;
  String? condition;
  String? humidity;
  String? windSpeed;
  String advice = '';

  bool isLoading = false;
  bool isAdviceLoading = false;

  @override
  void dispose() {
    cityController.dispose();
    super.dispose();
  }

  Future<void> fetchWeather() async {
    final query = cityController.text.trim();
    if (query.isEmpty) {
      _showMessage('Enter a city name first.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      isLoading = true;
      isAdviceLoading = false;
      advice = '';
    });

    try {
      final data = await WeatherService.getWeather(query);
      final current = data['current'] as Map<String, dynamic>;
      final location = data['location'] as Map<String, dynamic>;
      final city = location['name'] as String? ?? query;
      final temp = (current['temp_c'] as num?)?.toDouble() ?? 0;
      final weatherCondition =
          (current['condition'] as Map<String, dynamic>)['text'] as String? ??
              'Unknown';
      final hum = current['humidity'].toString();
      final wind = current['wind_kph'].toString();

      if (!mounted) {
        return;
      }

      setState(() {
        cityName = city;
        temperature = temp;
        condition = weatherCondition;
        humidity = '$hum %';
        windSpeed = '$wind kph';
        isLoading = false;
        isAdviceLoading = true;
      });

      final aiAdvice = await GeminiService.getWeatherAdvice(
        weatherCondition,
        temp,
        city,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        advice = aiAdvice;
        isAdviceLoading = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        isAdviceLoading = false;
      });

      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  IconData _resolveWeatherIcon(String? text) {
    final value = (text ?? '').toLowerCase();
    if (value.contains('sun') || value.contains('clear')) {
      return Icons.light_mode_rounded;
    }
    if (value.contains('rain') || value.contains('drizzle')) {
      return Icons.waterfall_chart_rounded;
    }
    if (value.contains('storm') || value.contains('thunder')) {
      return Icons.bolt_rounded;
    }
    if (value.contains('snow') || value.contains('ice')) {
      return Icons.ac_unit_rounded;
    }
    return Icons.cloud_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final hasWeather = cityName != null && condition != null && temperature != null;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF07111F),
              Color(0xFF0D1830),
              Color(0xFF060B16),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Midnight Weather',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'A neon telemetry dashboard for the same weather + Gemini workflow.',
                style: TextStyle(
                  color: Color(0xFF8EA6C9),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              _RadarPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.radar_rounded, color: Color(0xFF5BF0FF)),
                        SizedBox(width: 10),
                        Text(
                          'Radar lookup',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: cityController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => fetchWeather(),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Scan a city',
                        hintStyle: const TextStyle(color: Color(0xFF7E93B1)),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: Color(0xFF5BF0FF),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF091A2E),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: Color(0xFF153556)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: Color(0xFF153556)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: isLoading ? null : fetchWeather,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF5BF0FF),
                          foregroundColor: const Color(0xFF041019),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        icon: const Icon(Icons.track_changes_rounded),
                        label: const Text('Track conditions'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (isLoading)
                const _RadarPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinearProgressIndicator(
                        minHeight: 8,
                        borderRadius: BorderRadius.all(Radius.circular(999)),
                        color: Color(0xFF5BF0FF),
                        backgroundColor: Color(0xFF12304E),
                      ),
                      SizedBox(height: 14),
                      Text(
                        'Refreshing the radar feed...',
                        style: TextStyle(color: Color(0xFF9EB6D8)),
                      ),
                    ],
                  ),
                ),
              if (!isLoading && !hasWeather)
                const _RadarPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'System note',
                        style: TextStyle(
                          color: Color(0xFF5BF0FF),
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'This design uses high-contrast panels, cyan telemetry accents, and a more technical information hierarchy.',
                        style: TextStyle(
                          color: Color(0xFF9EB6D8),
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              if (hasWeather) ...[
                _RadarPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cityName!,
                                  style: const TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: [
                                    _TelemetryChip(
                                      label: condition!,
                                      icon: Icons.cloud_queue_rounded,
                                    ),
                                    _TelemetryChip(
                                      label: 'Live feed',
                                      icon: Icons.graphic_eq_rounded,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 74,
                            height: 74,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFF5BF0FF),
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              _resolveWeatherIcon(condition),
                              size: 36,
                              color: const Color(0xFF5BF0FF),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '${temperature!.round()}°C',
                        style: const TextStyle(
                          fontSize: 64,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _TelemetryCard(
                              icon: Icons.water_drop_rounded,
                              label: 'Humidity',
                              value: humidity!,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _TelemetryCard(
                              icon: Icons.air_rounded,
                              label: 'Wind',
                              value: windSpeed!,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _RadarPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.memory_rounded, color: Color(0xFF8A7CFF)),
                          SizedBox(width: 10),
                          Text(
                            'AI terminal',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF07101C),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF182A44)),
                        ),
                        child: isAdviceLoading
                            ? const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  LinearProgressIndicator(
                                    minHeight: 8,
                                    borderRadius: BorderRadius.all(Radius.circular(999)),
                                    color: Color(0xFF8A7CFF),
                                    backgroundColor: Color(0xFF12304E),
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'Gemini is synthesizing a field note...',
                                    style: TextStyle(color: Color(0xFF9EB6D8)),
                                  ),
                                ],
                              )
                            : Text(
                                advice,
                                style: const TextStyle(
                                  color: Color(0xFFB5C6E0),
                                  height: 1.55,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RadarPanel extends StatelessWidget {
  const _RadarPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xCC0B1627),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF14304F)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 24,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _TelemetryChip extends StatelessWidget {
  const _TelemetryChip({
    required this.label,
    required this.icon,
  });

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0E2139),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF1E4162)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF5BF0FF)),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFD3E0F5),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _TelemetryCard extends StatelessWidget {
  const _TelemetryCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1B30),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF173251)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF5BF0FF)),
          const SizedBox(height: 14),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8EA6C9),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
