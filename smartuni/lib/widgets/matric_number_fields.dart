import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_text_styles.dart';
import '../utils/matric_utils.dart';

class MatricNumberFields extends StatefulWidget {
  const MatricNumberFields({
    super.key,
    this.initialMatric,
    required this.onChanged,
  });

  final String? initialMatric;
  final void Function(String matric, String level) onChanged;

  @override
  State<MatricNumberFields> createState() => _MatricNumberFieldsState();
}

class _MatricNumberFieldsState extends State<MatricNumberFields> {
  late String _programme;
  late String _entryYear;
  final TextEditingController _personalIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final parsed = MatricUtils.parse(widget.initialMatric);
    _programme = parsed?.programme ?? 'ug';
    _entryYear = parsed?.entryYear ?? MatricUtils.entryYearOptions().first;
    _personalIdController.text = parsed?.personalId ?? '';
    _personalIdController.addListener(_notifyParent);
    WidgetsBinding.instance.addPostFrameCallback((_) => _notifyParent());
  }

  @override
  void dispose() {
    _personalIdController.dispose();
    super.dispose();
  }

  void _notifyParent() {
    final personalId = _personalIdController.text.trim();
    if (!MatricUtils.isValidPersonalId(personalId)) return;
    final matric = MatricUtils.build(
      programme: _programme,
      entryYear: _entryYear,
      personalId: personalId,
    );
    final level = MatricUtils.calculateLevelFromEntryYear(_entryYear);
    widget.onChanged(matric, level);
  }

  String get _previewMatric {
    final personalId = _personalIdController.text.trim();
    if (!MatricUtils.isValidPersonalId(personalId)) {
      return 'lcu/$_programme/$_entryYear/-----';
    }
    return MatricUtils.build(
      programme: _programme,
      entryYear: _entryYear,
      personalId: personalId,
    );
  }

  String get _previewLevel =>
      MatricUtils.formatLevelDisplay(
        MatricUtils.calculateLevelFromEntryYear(_entryYear),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Matric number', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Text(
            _previewMatric,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Prefix'),
                child: Text(MatricUtils.prefix.toUpperCase()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _programme,
                decoration: const InputDecoration(labelText: 'Programme'),
                items: MatricUtils.programmes
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text(item.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _programme = value);
                  _notifyParent();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: _entryYear,
          decoration: const InputDecoration(labelText: 'Year of entry'),
          isExpanded: true,
          items: MatricUtils.entryYearOptions()
              .map(
                (year) => DropdownMenuItem(
                  value: year,
                  child: Text('20$year'),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() => _entryYear = value);
            _notifyParent();
          },
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _personalIdController,
          keyboardType: TextInputType.number,
          maxLength: 5,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'Personal ID (5 digits)',
            counterText: '',
            hintText: '23494',
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Level (auto): $_previewLevel',
          style: AppTextStyles.caption,
        ),
      ],
    );
  }
}
