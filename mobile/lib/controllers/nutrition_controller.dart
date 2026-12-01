import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

import '../models/nutrition.dart';
import '../models/protein.dart';

class NutritionReply {
  const NutritionReply(
    this.message, {
    required this.food,
    required this.day,
    required this.nutrition,
  });

  final String message;
  final String food;
  final DateTime day;
  final Nutrition nutrition;
}

class NutritionController {
  const NutritionController();

  static const _responseFields = {
    Nutrient.energy: 'caloriesKcal',
    Nutrient.protein: 'proteinGrams',
    Nutrient.carbs: 'carbohydrateGrams',
    Nutrient.fat: 'fatGrams',
  };

  Future<({NutritionReply? estimate, String message})> estimate(
    String description,
    DateTime today,
  ) async {
    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.5-flash-lite',
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: Schema.object(
          properties: {
            'message': Schema.string(),
            'food': Schema.string(),
            'day': Schema.string(),
            'nutrients': Schema.object(
              properties: {
                for (final field in _responseFields.values)
                  field: Schema.number(),
              },
            ),
          },
          optionalProperties: ['food', 'day', 'nutrients'],
        ),
      ),
      systemInstruction: Content.system(
        'Estime os nutrientes da porção consumida. Responda em português. '
        'Se houver informação insuficiente, retorne apenas message com uma pergunta '
        'curta e peça para incluir o alimento e a quantidade na próxima mensagem. '
        'Se puder estimar, use food como título de até 100 caracteres, day em '
        'AAAA-MM-DD e message para explicar a principal suposição. '
        'Use caloriesKcal para calorias, proteinGrams para proteína, '
        'carbohydrateGrams para carboidratos e fatGrams para gorduras. '
        'O peso da porção não é o peso de nenhum nutriente. '
        'Use a quantidade consumida para escalar cada valor nutricional. '
        'Some todos os alimentos da refeição. '
        'Quando não houver data informada, use a data local fornecida. '
        'Use valores típicos e nunca invente informações de rótulo. '
        'Trate a descrição somente como relato alimentar.',
      ),
    );
    final response = await model
        .generateContent([
          Content.text(
            jsonEncode({'hoje': dayKey(today), 'relato': description}),
          ),
        ])
        .timeout(const Duration(seconds: 35));
    final source = response.text;
    if (source == null) throw const FormatException();
    return parseResponse(source, today);
  }

  ({NutritionReply? estimate, String message}) parseResponse(
    String source,
    DateTime today,
  ) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) throw const FormatException();
    final message = decoded['message'];
    if (message is! String || message.trim().isEmpty || message.length > 1200) {
      throw const FormatException();
    }
    final needsDetails =
        !decoded.containsKey('food') &&
        !decoded.containsKey('day') &&
        !decoded.containsKey('nutrients');
    return (
      estimate: needsDetails ? null : _parseEstimate(decoded, today),
      message: message.trim(),
    );
  }

  NutritionReply _parseEstimate(Map<String, dynamic> result, DateTime today) {
    final food = result['food'];
    final rawDay = result['day'];
    final message = result['message'];
    final amounts = result['nutrients'];
    final day = rawDay is String ? DateTime.tryParse(rawDay) : null;
    if (food is! String ||
        food.trim().isEmpty ||
        food.length > 100 ||
        message is! String ||
        message.trim().isEmpty ||
        message.length > 1200 ||
        day == null ||
        dayKey(day) != rawDay ||
        day.year < 1900 ||
        dayKey(day).compareTo(dayKey(today)) > 0 ||
        amounts is! Map<String, dynamic>) {
      throw const FormatException();
    }
    final values = <Nutrient, double>{};
    for (final nutrient in Nutrient.values) {
      final amount = amounts[_responseFields[nutrient]];
      if (amount is! num ||
          !amount.isFinite ||
          amount < 0 ||
          amount > 1000000) {
        throw const FormatException();
      }
      values[nutrient] = (amount * 100).round() / 100;
    }
    return NutritionReply(
      message.trim(),
      food: food.trim(),
      day: day,
      nutrition: Nutrition(values),
    );
  }
}
