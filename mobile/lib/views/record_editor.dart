import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/protein.dart';
import '../models/nutrition.dart';

class RecordEditor extends StatefulWidget {
  const RecordEditor({
    super.key,
    required this.title,
    this.nutrition,
    this.initialFood,
    required this.onSave,
    this.isEntry = false,
    this.entry,
    this.initialDay,
    this.onRemove,
  });

  final String title;
  final Nutrition? nutrition;
  final String? initialFood;
  final bool isEntry;
  final ProteinEntry? entry;
  final DateTime? initialDay;
  final Future<void> Function(String food, Nutrition nutrition, DateTime day)
  onSave;
  final Future<void> Function()? onRemove;

  @override
  State<RecordEditor> createState() => _RecordEditorState();
}

class _RecordEditorState extends State<RecordEditor> {
  final _form = GlobalKey<FormState>();
  late final _food = TextEditingController(
    text: widget.entry?.food ?? widget.initialFood,
  );
  late final _amounts = {
    for (final nutrient in Nutrient.values)
      nutrient: TextEditingController(
        text: widget.nutrition?[nutrient]
            ?.toString()
            .replaceFirst(RegExp(r'\.0$'), '')
            .replaceAll('.', ','),
      ),
  };
  late DateTime _day = widget.entry == null
      ? widget.initialDay ?? DateTime.now()
      : DateTime.parse(widget.entry!.day);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _food.dispose();
    for (final amount in _amounts.values) {
      amount.dispose();
    }
    super.dispose();
  }

  double? _parseAmount(String? input) {
    final value = input?.trim() ?? '';
    if (!RegExp(r'^\d+([,.]\d{1,2})?$').hasMatch(value)) return null;
    final grams = double.tryParse(value.replaceAll(',', '.'));
    return grams != null &&
            grams >= (widget.isEntry ? 0 : 0.01) &&
            grams <= 1000000
        ? grams
        : null;
  }

  Future<void> _save(Future<void> Function() action) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Não foi possível salvar a alteração. Tente novamente.';
        });
      }
    }
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(1900),
      lastDate: _day.isAfter(now) ? _day : now,
    );
    if (mounted && day != null) setState(() => _day = day);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.isEntry) ...[
              TextFormField(
                controller: _food,
                enabled: !_saving,
                maxLength: 100,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Alimento (opcional)',
                  hintText: 'Ex.: Iogurte',
                ),
              ),
              const SizedBox(height: 8),
            ],
            for (final nutrient in Nutrient.values) ...[
              TextFormField(
                controller: _amounts[nutrient],
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: '${nutrient.label} (${nutrient.unit})',
                ),
                validator: (value) =>
                    (value ?? '').trim().isNotEmpty &&
                        _parseAmount(value) == null
                    ? 'Informe um valor válido, com até duas casas decimais.'
                    : null,
              ),
              const SizedBox(height: 8),
            ],
            if (widget.isEntry) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _saving ? null : _chooseDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text('Data: ${DateFormat('dd/MM/yyyy').format(_day)}'),
              ),
            ],
            if (_error case final message?) ...[
              const SizedBox(height: 12),
              Semantics(liveRegion: true, child: Text(message)),
            ],
            if (_saving) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
      actions: [
        if (widget.onRemove case final remove?)
          TextButton(
            onPressed: _saving ? null : () => _save(remove),
            child: const Text('Remover meta'),
          ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving
              ? null
              : () {
                  if (!_form.currentState!.validate()) return;
                  final nutrition = Nutrition({
                    for (final entry in _amounts.entries)
                      if (_parseAmount(entry.value.text)
                          case final double value)
                        entry.key: value,
                  });
                  if (widget.isEntry && nutrition.isEmpty) {
                    setState(
                      () => _error = 'Informe pelo menos um valor nutricional.',
                    );
                    return;
                  }
                  _save(
                    () => widget.onSave(_food.text.trim(), nutrition, _day),
                  );
                },
          child: const Text('Salvar'),
        ),
      ],
    ),
  );
}
