import 'package:intl/intl.dart';

enum Nutrient {
  energy('kcal', 'Calorias', 'kcal'),
  protein('grams', 'Proteínas', 'g'),
  carbs('carbs', 'Carboidratos', 'g'),
  fat('fat', 'Gorduras', 'g');

  const Nutrient(this.key, this.label, this.unit);
  final String key;
  final String label;
  final String unit;

  String format(double amount) =>
      '${NumberFormat('#,##0.##', 'pt_BR').format(amount)} $unit';
}

class Nutrition {
  Nutrition(Map<Nutrient, double> values) : _values = Map.unmodifiable(values);

  factory Nutrition.fromMap(Map<String, dynamic> data) => Nutrition({
    for (final nutrient in Nutrient.values)
      if (data[nutrient.key] case final num amount) nutrient: amount.toDouble(),
  });

  final Map<Nutrient, double> _values;
  double? operator [](Nutrient nutrient) => _values[nutrient];
  bool get isEmpty => _values.isEmpty;

  Map<String, double> toMap() => {
    for (final entry in _values.entries) entry.key.key: entry.value,
  };
}
