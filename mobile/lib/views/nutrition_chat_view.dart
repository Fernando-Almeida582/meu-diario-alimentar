import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../controllers/nutrition_controller.dart';
import '../controllers/protein_controller.dart';
import '../models/nutrition.dart';
import '../models/protein.dart';
import 'record_editor.dart';

class NutritionChatView extends StatefulWidget {
  const NutritionChatView({
    super.key,
    required this.diary,
    required this.ai,
    required this.signOut,
  });
  final ProteinController diary;
  final NutritionController ai;
  final Future<void> Function() signOut;

  @override
  State<NutritionChatView> createState() => _NutritionChatViewState();
}

class _NutritionChatViewState extends State<NutritionChatView> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  String? _description;
  late final _entries = widget.diary.recentEntries();
  NutritionReply? _draft;
  String? _draftId;
  String? _error;
  bool _estimating = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _estimate() async {
    final description = _input.text.trim();
    if (_estimating || _draft != null || description.isEmpty) return;
    setState(() {
      _description = description;
      _error = null;
      _estimating = true;
    });
    _scrollDown();
    try {
      final result = await widget.ai.estimate(description, DateTime.now());
      if (!mounted) return;
      setState(() {
        final estimate = result.estimate;
        if (estimate == null) {
          _error = result.message;
        } else {
          _draftId = widget.diary.newEntryId();
          _draft = estimate;
          _input.clear();
        }
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Não consegui calcular agora. Tente novamente ou registre manualmente.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _estimating = false);
        _scrollDown();
      }
    }
  }

  void _clear() {
    _description = null;
    _input.clear();
    _draft = null;
    _draftId = null;
    _error = null;
  }

  Future<void> _edit({required bool estimate}) async {
    final draft = estimate ? _draft : null;
    final id = _draftId;
    final original = _description;
    await showDialog<void>(
      context: context,
      builder: (_) => RecordEditor(
        title: draft == null ? 'Registro manual' : 'Revisar e salvar',
        initialFood: draft?.food,
        initialDay: draft?.day,
        nutrition: draft?.nutrition,
        isEntry: true,
        onSave: (food, nutrition, day) async {
          await widget.diary.saveEntry(
            id: draft == null ? null : id,
            food: food,
            nutrition: nutrition,
            day: day,
            message: draft == null ? null : original,
            estimateNote: draft?.message,
          );
          if (mounted) {
            setState(_clear);
            _scrollDown();
          }
        },
      ),
    );
  }

  Widget _bubble(String text, {bool user = false}) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        margin: EdgeInsets.only(
          left: user ? 30 : 0,
          right: user ? 0 : 30,
          bottom: 8,
        ),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: user ? colors.primaryContainer : colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(text),
      ),
    );
  }

  String _values(Nutrition values) => [
    for (final nutrient in Nutrient.values)
      if (values[nutrient] case final double value)
        '${nutrient.label}: ${nutrient.format(value)}',
  ].join('\n');

  Widget _result(
    String title,
    DateTime day,
    Nutrition values,
    String? note, {
    bool draft = false,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            Text(DateFormat('dd/MM/yyyy').format(day)),
            const SizedBox(height: 8),
            Text(_values(values)),
            if (note != null) ...[
              const SizedBox(height: 8),
              Text('Estimativa de IA. $note'),
            ],
            if (draft)
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: () => _edit(estimate: true),
                    child: const Text('Revisar e salvar'),
                  ),
                  TextButton(
                    onPressed: () => setState(_clear),
                    child: const Text('Descartar'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meu Diário Alimentar'),
        actions: [
          IconButton(
            tooltip: 'Registrar manualmente',
            onPressed: draft != null || _estimating
                ? null
                : () => _edit(estimate: false),
            icon: const Icon(Icons.edit_note),
          ),
          IconButton(
            tooltip: 'Sair da conta',
            onPressed: () async {
              try {
                await widget.signOut();
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Não foi possível sair.')),
                  );
                }
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              Expanded(
                child: StreamBuilder<List<ProteinEntry>>(
                  stream: _entries,
                  builder: (context, snapshot) => ListView(
                    controller: _scroll,
                    reverse: true,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: <Widget>[
                      _bubble(
                        'Descreva o alimento e a porção. Por exemplo, hoje comi 200 g de pão francês.',
                      ),
                      if (snapshot.hasError)
                        const Text(
                          'Não foi possível carregar os registros recentes.',
                        ),
                      for (final entry
                          in (snapshot.data ?? const <ProteinEntry>[])
                              .reversed) ...[
                        if (entry.message case final message?)
                          _bubble(message, user: true),
                        _result(
                          entry.food.isEmpty
                              ? 'Registro alimentar'
                              : entry.food,
                          DateTime.parse(entry.day),
                          entry.nutrition,
                          entry.estimateNote,
                        ),
                      ],
                      if (_description case final description?)
                        _bubble(description, user: true),
                      if (draft != null)
                        _result(
                          draft.food,
                          draft.day,
                          draft.nutrition,
                          draft.message,
                          draft: true,
                        ),
                      if (_estimating)
                        Semantics(
                          liveRegion: true,
                          child: _bubble('Calculando a estimativa…'),
                        ),
                      if (_error case final error?)
                        Semantics(liveRegion: true, child: _bubble(error)),
                    ].reversed.toList(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        maxLength: 900,
                        minLines: 1,
                        maxLines: 4,
                        enabled: draft == null && !_estimating,
                        decoration: const InputDecoration(
                          labelText: 'Descreva o que comeu',
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Estimar com Gemini',
                      onPressed: draft == null && !_estimating
                          ? _estimate
                          : null,
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
