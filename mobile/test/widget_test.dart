import 'package:registro_proteina/controllers/nutrition_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:registro_proteina/main.dart';
import 'package:registro_proteina/models/protein.dart';
import 'package:registro_proteina/models/nutrition.dart';
import 'package:registro_proteina/views/record_editor.dart';

void main() {
  test('Calcula limites de períodos nas viradas de mês e ano', () {
    final sunday = DateTime(2026, 1, 4);
    expect(Period.week.bounds(sunday), (
      start: '2025-12-29',
      end: '2026-01-05',
    ));
    expect(Period.month.bounds(DateTime(2024, 2, 29)), (
      start: '2024-02-01',
      end: '2024-03-01',
    ));
    expect(Period.day.bounds(DateTime(2026, 12, 31)), (
      start: '2026-12-31',
      end: '2027-01-01',
    ));
  });

  test('A semana inclui domingo e vira na segunda-feira', () {
    expect(Period.week.bounds(DateTime(2026, 11, 15, 23, 59)), (
      start: '2026-11-09',
      end: '2026-11-16',
    ));
    expect(Period.week.bounds(DateTime(2026, 11, 16)), (
      start: '2026-11-16',
      end: '2026-11-23',
    ));
  });

  test(
    'O intervalo personalizado inclui o último dia e aceita um único dia',
    () {
      expect(
        Period.custom.bounds(
          DateTime(2026, 12, 30),
          through: DateTime(2027, 1, 2),
        ),
        (start: '2026-12-30', end: '2027-01-03'),
      );
      final day = DateTime(2026, 11, 12);
      expect(Period.custom.bounds(day, through: day), (
        start: '2026-11-12',
        end: '2026-11-13',
      ));
      expect(
        () => Period.custom.bounds(day, through: DateTime(2026, 11, 11)),
        throwsArgumentError,
      );
    },
  );

  test('Interpreta a resposta do Gemini e rejeita valores inválidos', () {
    final controller = const NutritionController();
    final today = DateTime(2026, 11, 12);
    const json =
        '{"food":"Pão","day":"2026-11-12","message":"Porção de teste",'
        '"nutrients":{"caloriesKcal":500,"proteinGrams":16,"carbohydrateGrams":100,"fatGrams":4}}';
    final estimate = controller.parseResponse(json, today).estimate!;
    expect(estimate.nutrition[Nutrient.energy], 500);
    expect(estimate.nutrition[Nutrient.carbs], 100);
    expect(estimate.day, today);
    expect(
      () => controller.parseResponse(json.replaceFirst('500', '-500'), today),
      throwsFormatException,
    );
    expect(
      () => controller.parseResponse(
        json.replaceFirst('2026-11-12', '2026-11-13'),
        today,
      ),
      throwsFormatException,
    );
  });

  testWidgets('Informa quando o Firebase ainda precisa ser configurado', (
    tester,
  ) async {
    await tester.pumpWidget(const ProteinApp());
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Configure a conexão com o Firebase'),
      findsOneWidget,
    );
  });

  testWidgets('Valida os gramas e aceita vírgula decimal', (tester) async {
    double? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => RecordEditor(
                  title: 'Meta diária',
                  onSave: (_, grams, _) async =>
                      saved = grams[Nutrient.protein],
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Proteínas (g)'),
      '0',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Informe um valor'), findsOneWidget);
    expect(saved, isNull);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Proteínas (g)'),
      '12,5',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(saved, 12.5);
    expect(find.byType(RecordEditor), findsNothing);
  });

  testWidgets('Salva um registro com o nome do alimento em branco', (
    tester,
  ) async {
    (String, double)? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: RecordEditor(
          title: 'Registrar consumo',
          isEntry: true,
          onSave: (food, grams, _) async =>
              saved = (food, grams[Nutrient.protein]!),
        ),
      ),
    );
    expect(find.text('Alimento (opcional)'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Proteínas (g)'),
      '12,5',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(saved, ('', 12.5));
  });
}
