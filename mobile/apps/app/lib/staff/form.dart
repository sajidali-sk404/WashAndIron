import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';

class FieldSpec {
  const FieldSpec(
    this.key,
    this.label, {
    this.initial = '',
    this.number = false,
    this.ltr = false,
  });
  final String key;
  final String label;
  final String initial;

  /// Sent as a whole number; either set of digits may be typed.
  final bool number;
  final bool ltr;
}

List<FieldSpec> nameFields(AppLocalizations l, [LocalText? name]) => [
  FieldSpec('name_ar', l.settingsNameAr, initial: name?.ar ?? ''),
  FieldSpec('name_en', l.settingsNameEn, initial: name?.en ?? '', ltr: true),
];

/// A page of text fields. It stays open when saving is refused.
Future<void> showForm(
  BuildContext context, {
  required String title,
  required List<FieldSpec> fields,
  required Future<void> Function(Json values) save,
}) => push(context, _FormScreen(title, fields, save));

class _FormScreen extends StatefulWidget {
  const _FormScreen(this.title, this.fields, this.save);
  final String title;
  final List<FieldSpec> fields;
  final Future<void> Function(Json) save;
  @override
  State<_FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<_FormScreen> {
  late final _values = {for (final f in widget.fields) f.key: f.initial};

  Future<void> _save() async {
    final out = <String, dynamic>{};
    for (final f in widget.fields) {
      final text = _values[f.key]!.trim();
      if (text.isEmpty) throw const AppError('invalid_input');
      out[f.key] = f.number
          ? int.tryParse(normaliseDigits(text)) ??
                (throw const AppError('invalid_input'))
          : text;
    }
    await widget.save(out);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => StaffPage(
    title: widget.title,
    body: PageBody(
      actions: [ActionButton(label: context.tr.commonSave, onPressed: _save)],
      children: [
        for (final f in widget.fields)
          TextFormField(
            initialValue: f.initial,
            textDirection: f.ltr || f.number ? TextDirection.ltr : null,
            keyboardType: f.number ? TextInputType.number : null,
            onChanged: (v) => _values[f.key] = v,
            decoration: InputDecoration(labelText: f.label),
          ),
      ],
    ),
  );
}
