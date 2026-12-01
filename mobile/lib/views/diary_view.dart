import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../controllers/protein_controller.dart';
import '../models/protein.dart';
import '../models/nutrition.dart';
import 'record_editor.dart';

class DiaryView extends StatefulWidget {
  const DiaryView({super.key, required this.controller, required this.signOut});
  final ProteinController controller;
  final Future<void> Function() signOut;

  @override
  State<DiaryView> createState() => _DiaryViewState();
}

class _DiaryViewState extends State<DiaryView> with WidgetsBindingObserver {
  Period _period = Period.day;
  late String _today;
  DateTime? _selectedDate;
  DateTimeRange? _range;
  late Stream<List<ProteinEntry>> _entries;
  late final Stream<Map<String, Nutrition>> _goals = widget.controller
      .watchGoals();
  Timer? _midnight;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final now = DateTime.now();
    _today = dayKey(now);
    _refreshEntries();
    _scheduleMidnight(now);
  }

  void _scheduleMidnight(DateTime now) {
    _midnight?.cancel();
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(nextDay.difference(now), _refreshDate);
  }

  void _refreshDate() {
    final now = DateTime.now();
    if (_today != dayKey(now)) {
      setState(() {
        _today = dayKey(now);
        if (_period != Period.custom) _refreshEntries();
      });
    }
    _scheduleMidnight(now);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshDate();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível concluir a ação.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _selectDate(DateTime? date) {
    setState(() {
      _selectedDate = date;
      _refreshEntries();
    });
  }

  Future<void> _choosePeriodDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      helpText: 'Escolher data para consultar',
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (mounted && selected != null) _selectDate(selected);
  }

  ({String start, String end}) get _bounds => _period == Period.custom
      ? _period.bounds(_range!.start, through: _range!.end)
      : _period.bounds(_selectedDate ?? DateTime.now());

  String get _goalId {
    if (_period != Period.custom) return _period.name;
    return 'range_${dayKey(_range!.start)}_${dayKey(_range!.end)}';
  }

  void _refreshEntries() {
    _entries = widget.controller.entries(_bounds);
  }

  Future<void> _chooseRange() async {
    final range = await showDateRangePicker(
      context: context,
      helpText: 'Escolher início e fim',
      saveText: 'Aplicar',
      initialDateRange: _range,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
    );
    if (!mounted || range == null) return;
    setState(() {
      _range = range;
      _period = Period.custom;
      _refreshEntries();
    });
  }

  void _selectPeriod(Period period) {
    if (period == Period.custom && _range == null) {
      _chooseRange();
      return;
    }
    setState(() {
      _period = period;
      _refreshEntries();
    });
  }

  String _periodDates() {
    final bounds = _bounds;
    final format = DateFormat('dd/MM/yyyy');
    final first = format.format(DateTime.parse(bounds.start));
    if (_period == Period.day) return first;
    final end = DateTime.parse(bounds.end);
    final last = DateTime(end.year, end.month, end.day - 1);
    return '$first a ${format.format(last)}';
  }

  Future<void> _editGoal(Nutrition? goal) async {
    final period = _period;
    final goalId = _goalId;
    await showDialog<void>(
      context: context,
      builder: (_) => RecordEditor(
        title: period.goalLabel,
        nutrition: goal,
        onSave: (_, value, _) => widget.controller.setGoal(goalId, value),
        onRemove: goal == null
            ? null
            : () => widget.controller.setGoal(goalId, Nutrition({})),
      ),
    );
  }

  Future<void> _editEntry([ProteinEntry? entry]) async {
    final range = _period == Period.custom ? _range : null;
    final now = DateTime.now();
    final initialDay = range == null
        ? _selectedDate
        : (range.end.isBefore(now) ? range.end : now);
    await showDialog<void>(
      context: context,
      builder: (_) => RecordEditor(
        title: entry == null ? 'Registrar consumo' : 'Editar registro',
        nutrition: entry?.nutrition,
        isEntry: true,
        initialDay: initialDay,
        entry: entry,
        onSave: (food, nutrition, day) => widget.controller.saveEntry(
          food: food,
          nutrition: nutrition,
          day: day,
          editing: entry != null,
          id: entry?.id,
        ),
      ),
    );
  }

  Future<void> _delete(ProteinEntry entry) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir registro?'),
        content: Text(_entryTitle(entry)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (mounted && confirm == true) {
      await _run(() => widget.controller.deleteEntry(entry.id));
    }
  }

  String _entryTitle(ProteinEntry entry) =>
      entry.food.isEmpty ? 'Registro alimentar' : entry.food;

  Widget _summary(
    List<ProteinEntry> entries,
    Nutrition? goals,
    bool goalsReady,
  ) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Consumo no período', style: theme.textTheme.titleLarge),
            for (final nutrient in Nutrient.values) ...[
              const SizedBox(height: 14),
              _metric(nutrient, entries, goals?[nutrient]),
            ],
            if (entries.any(
              (entry) => Nutrient.values.any(
                (nutrient) => entry.nutrition[nutrient] == null,
              ),
            ))
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Os totais incluem os valores informados. Alguns registros têm dados parciais.',
                ),
              ),
            if (goalsReady)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _busy ? null : () => _editGoal(goals),
                  icon: const Icon(Icons.flag_outlined),
                  label: Text(goals == null ? 'Definir metas' : 'Editar metas'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _metric(Nutrient nutrient, List<ProteinEntry> entries, double? goal) {
    final values = entries
        .map((entry) => entry.nutrition[nutrient])
        .whereType<double>();
    final total =
        values.fold<int>(0, (sum, value) => sum + (value * 100).round()) / 100;
    final theme = Theme.of(context);
    final hasValue = entries.isEmpty || values.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(nutrient.label, style: theme.textTheme.titleSmall),
        Text(
          hasValue ? nutrient.format(total) : 'Sem dados',
          style: theme.textTheme.headlineSmall,
        ),
        if (goal != null) ...[
          const SizedBox(height: 4),
          if (hasValue)
            LinearProgressIndicator(
              value: (total / goal).clamp(0.0, 1.0),
              minHeight: 9,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: const Color(0xff477e6d),
              color: const Color(0xff002b1f),
              semanticsLabel: 'Progresso de ${nutrient.label}',
            ),
          Text('Meta: ${nutrient.format(goal)}'),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Painel nutricional'),
      actions: [
        IconButton(
          tooltip: 'Sair da conta',
          onPressed: _busy ? null : () => _run(widget.signOut),
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: StreamBuilder<Map<String, Nutrition>>(
            stream: _goals,
            builder: (context, goals) => StreamBuilder<List<ProteinEntry>>(
              key: ValueKey((_period, _bounds)),
              stream: _entries,
              builder: (context, entries) {
                final records = entries.data;
                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      sliver: SliverList.list(
                        children: [
                          SegmentedButton<Period>(
                            segments: [
                              for (final period in Period.values)
                                ButtonSegment(
                                  value: period,
                                  label: Text(period.label),
                                ),
                            ],
                            selected: {_period},
                            showSelectedIcon: false,
                            style: SegmentedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                            ),
                            onSelectionChanged: (values) =>
                                _selectPeriod(values.single),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _period == Period.custom
                                ? _chooseRange
                                : _choosePeriodDate,
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text(_periodDates()),
                          ),
                          if (_period != Period.custom && _selectedDate != null)
                            TextButton(
                              onPressed: () => _selectDate(null),
                              child: const Text('Voltar para hoje'),
                            ),
                          const SizedBox(height: 16),
                          if (records != null)
                            _summary(
                              records,
                              goals.data?[_goalId],
                              goals.hasData,
                            ),
                          if (goals.hasError)
                            const Text('Não foi possível carregar suas metas.'),
                          if (entries.hasError)
                            const Text(
                              'Não foi possível carregar seus registros.',
                            )
                          else if (records == null)
                            const LinearProgressIndicator(),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed:
                                _busy ||
                                    (_period == Period.custom &&
                                        _range!.start.isAfter(DateTime.now()))
                                ? null
                                : () => _editEntry(),
                            icon: const Icon(Icons.add),
                            label: const Text('Registrar manualmente'),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Registros',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (records != null && records.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                'Nenhum consumo registrado neste período.',
                              ),
                            ),
                          if (_busy) const LinearProgressIndicator(),
                        ],
                      ),
                    ),
                    if (records != null)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        sliver: SliverList.builder(
                          itemCount: records.length,
                          itemBuilder: (context, index) {
                            final entry = records[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                title: Text(_entryTitle(entry)),
                                subtitle: Text(
                                  [
                                    DateFormat(
                                      'dd/MM/yyyy',
                                    ).format(DateTime.parse(entry.day)),
                                    for (final nutrient in Nutrient.values)
                                      if (entry.nutrition[nutrient]
                                          case final double value)
                                        '${nutrient.label}: ${nutrient.format(value)}',
                                  ].join(' · '),
                                ),
                                onTap: _busy ? null : () => _editEntry(entry),
                                trailing: PopupMenuButton<String>(
                                  tooltip: 'Opções do registro',
                                  enabled: !_busy,
                                  onSelected: (value) => value == 'edit'
                                      ? _editEntry(entry)
                                      : _delete(entry),
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Editar'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Excluir'),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
