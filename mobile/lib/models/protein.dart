import 'nutrition.dart';

enum Period {
  day('Dia', 'Meta diária'),
  week('Semana', 'Meta semanal'),
  month('Mês', 'Meta mensal'),
  custom('Período', 'Meta do período');

  const Period(this.label, this.goalLabel);
  final String label;
  final String goalLabel;

  ({String start, String end}) bounds(DateTime now, {DateTime? through}) {
    final day = DateTime(now.year, now.month, now.day);
    if (this == Period.custom &&
        (through == null || dayKey(through).compareTo(dayKey(day)) < 0)) {
      throw ArgumentError('Informe a data final do período.');
    }
    final (start, end) = switch (this) {
      Period.day => (day, DateTime(day.year, day.month, day.day + 1)),
      Period.week => (
        DateTime(day.year, day.month, day.day - day.weekday + 1),
        DateTime(day.year, day.month, day.day - day.weekday + 8),
      ),
      Period.custom => (
        day,
        DateTime(through!.year, through.month, through.day + 1),
      ),
      Period.month => (
        DateTime(day.year, day.month),
        DateTime(day.year, day.month + 1),
      ),
    };
    return (start: dayKey(start), end: dayKey(end));
  }
}

String dayKey(DateTime day) =>
    '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

class ProteinEntry {
  const ProteinEntry({
    required this.id,
    required this.food,
    required this.nutrition,
    this.message,
    this.estimateNote,
    required this.day,
  });

  final String id;
  final String food;
  final Nutrition nutrition;
  final String? message;
  final String? estimateNote;
  final String day;
}
