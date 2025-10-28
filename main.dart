import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const BmiApp());
}

class BmiApp extends StatelessWidget {
  const BmiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BMI Calculator',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
      ),
      home: const BmiHomePage(),
    );
  }
}

enum UnitSystem { metric, imperial }

class BmiHomePage extends StatefulWidget {
  const BmiHomePage({super.key});

  @override
  State<BmiHomePage> createState() => _BmiHomePageState();
}

class _BmiHomePageState extends State<BmiHomePage> {
  final _formKey = GlobalKey<FormState>();
  UnitSystem _unit = UnitSystem.metric;

  // Metric controllers
  final TextEditingController _heightCmController = TextEditingController();
  final TextEditingController _weightKgController = TextEditingController();

  // Imperial controllers
  final TextEditingController _heightFtController = TextEditingController();
  final TextEditingController _heightInController = TextEditingController();
  final TextEditingController _weightLbsController = TextEditingController();

  double? _bmi;
  String? _category;
  String? _advice;

  List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList('bmi_history') ?? [];
    setState(() {
      _history = data.map((s) => Map<String, dynamic>.from(jsonDecode(s))).toList();
    });
  }

  Future<void> _saveToHistory(Map<String, dynamic> record) async {
    final prefs = await SharedPreferences.getInstance();
    _history.insert(0, record);
    // keep max 20 entries
    if (_history.length > 20) _history = _history.sublist(0, 20);
    final encoded = _history.map((m) => jsonEncode(m)).toList();
    await prefs.setStringList('bmi_history', encoded);
    setState(() {});
  }

  void _calculate() {
    if (!_formKey.currentState!.validate()) return;

    double bmi;
    double heightMeters;
    double weightKg;

    if (_unit == UnitSystem.metric) {
      final hCm = double.parse(_heightCmController.text.trim());
      final wKg = double.parse(_weightKgController.text.trim());
      heightMeters = hCm / 100.0;
      weightKg = wKg;
    } else {
      final ft = double.parse(_heightFtController.text.trim());
      final inch = double.parse(_heightInController.text.trim());
      final lbs = double.parse(_weightLbsController.text.trim());
      final totalInches = ft * 12 + inch;
      heightMeters = totalInches * 0.0254;
      weightKg = lbs * 0.45359237;
    }

    bmi = weightKg / (heightMeters * heightMeters);

    final cat = _bmiCategory(bmi);
    final advice = _bmiAdvice(cat);

    setState(() {
      _bmi = double.parse(bmi.toStringAsFixed(2));
      _category = cat;
      _advice = advice;
    });

    final record = {
      'datetime': DateTime.now().toIso8601String(),
      'bmi': _bmi,
      'category': _category,
      'unit': _unit == UnitSystem.metric ? 'metric' : 'imperial',
      'height_m': double.parse(heightMeters.toStringAsFixed(3)),
      'weight_kg': double.parse(weightKg.toStringAsFixed(2)),
    };
    _saveToHistory(record);
  }

  String _bmiCategory(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal weight';
    if (bmi < 30) return 'Overweight';
    return 'Obesity';
  }

  String _bmiAdvice(String category) {
    switch (category) {
      case 'Underweight':
        return 'Consider a balanced diet and consult a nutritionist.';
      case 'Normal weight':
        return 'Maintain your healthy lifestyle!';
      case 'Overweight':
        return 'Consider regular exercise and dietary adjustments.';
      case 'Obesity':
        return 'Consult a healthcare professional for personalised advice.';
      default:
        return '';
    }
  }

  void _clearFields() {
    _heightCmController.clear();
    _weightKgController.clear();
    _heightFtController.clear();
    _heightInController.clear();
    _weightLbsController.clear();
    setState(() {
      _bmi = null;
      _category = null;
      _advice = null;
    });
  }

  void _clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('bmi_history');
    setState(() {
      _history.clear();
    });
  }

  Widget _metricForm() {
    return Column(
      children: [
        TextFormField(
          controller: _heightCmController,
          keyboardType: TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Height (cm)'),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Enter height in cm';
            final parsed = double.tryParse(v);
            if (parsed == null || parsed <= 0) return 'Invalid height';
            return null;
          },
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _weightKgController,
          keyboardType: TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Weight (kg)'),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Enter weight in kg';
            final parsed = double.tryParse(v);
            if (parsed == null || parsed <= 0) return 'Invalid weight';
            return null;
          },
        ),
      ],
    );
  }

  Widget _imperialForm() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _heightFtController,
                keyboardType: TextInputType.numberWithOptions(decimal: false),
                decoration: const InputDecoration(labelText: 'Height (ft)'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter feet';
                  final parsed = double.tryParse(v);
                  if (parsed == null || parsed < 0) return 'Invalid feet';
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _heightInController,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Height (in)'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter inches';
                  final parsed = double.tryParse(v);
                  if (parsed == null || parsed < 0) return 'Invalid inches';
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _weightLbsController,
          keyboardType: TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Weight (lbs)'),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Enter weight in lbs';
            final parsed = double.tryParse(v);
            if (parsed == null || parsed <= 0) return 'Invalid weight';
            return null;
          },
        ),
      ],
    );
  }

  Widget _resultCard() {
    if (_bmi == null) {
      return const SizedBox.shrink();
    }
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('BMI: ${_bmi!.toStringAsFixed(2)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Category: $_category', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text(_advice ?? '', style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _historyList() {
    if (_history.isEmpty) {
      return const Center(child: Text('No history yet'));
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _history.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final h = _history[i];
        final dt = DateTime.parse(h['datetime'] as String);
        return ListTile(
          title: Text('BMI ${h['bmi'].toString()} — ${h['category']}'),
          subtitle: Text('${dt.toLocal().toString().split('.').first} • ${h['unit']}'),
          trailing: Text('w: ${h['weight_kg']}kg'),
        );
      },
    );
  }

  @override
  void dispose() {
    _heightCmController.dispose();
    _weightKgController.dispose();
    _heightFtController.dispose();
    _heightInController.dispose();
    _weightLbsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // responsive layout constraints
    final isWide = MediaQuery.of(context).size.width > 700;

    final formCard = Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // unit selector
              Row(
                children: [
                  const Text('Units:'),
                  const SizedBox(width: 12),
                  ChoiceChip(
                    label: const Text('Metric (cm/kg)'),
                    selected: _unit == UnitSystem.metric,
                    onSelected: (v) {
                      setState(() {
                        _unit = UnitSystem.metric;
                        _clearFields();
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Imperial (ft/in, lbs)'),
                    selected: _unit == UnitSystem.imperial,
                    onSelected: (v) {
                      setState(() {
                        _unit = UnitSystem.imperial;
                        _clearFields();
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_unit == UnitSystem.metric) _metricForm() else _imperialForm(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: _calculate,
                      child: const Text('Calculate BMI'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Clear',
                    onPressed: _clearFields,
                    icon: const Icon(Icons.clear),
                  ),
                ],
              ),
              _resultCard(),
            ],
          ),
        ),
      ),
    );

    final historyCard = Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                TextButton(
                  onPressed: _clearHistory,
                  child: const Text('Clear'),
                )
              ],
            ),
            const SizedBox(height: 6),
            _historyList(),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('BMI Calculator')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: isWide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: formCard),
                  const SizedBox(width: 16),
                  Expanded(flex: 1, child: historyCard),
                ],
              )
            : Column(
                children: [
                  formCard,
                  const SizedBox(height: 12),
                  historyCard,
                ],
              ),
      ),
    );
  }
}
