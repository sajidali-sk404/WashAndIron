import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../state.dart';
import '../map/map_picker.dart';

/// Adds an address and returns it to the page that opened it. First the pin on
/// the map, then the details a rider needs at the door.
class AddressFormScreen extends ConsumerStatefulWidget {
  const AddressFormScreen({super.key});
  @override
  ConsumerState<AddressFormScreen> createState() => _AddressFormState();
}

class _AddressFormState extends ConsumerState<AddressFormScreen> {
  final _form = GlobalKey<FormState>();
  // Kept across retries, so saving twice makes one address.
  final _id = newId();
  final _label = TextEditingController();
  final _district = TextEditingController();
  final _street = TextEditingController();
  final _building = TextEditingController();
  final _notes = TextEditingController();
  String? _zone;
  GeoPoint? _pin;
  PinInfo? _place;

  @override
  void dispose() {
    for (final c in [_label, _district, _street, _building, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _confirmPin(Catalogue c) async {
    final info = await ref
        .read(customerRepositoryProvider)
        .describePin(_pin!, arabic: context.isArabic);
    // Areas the owner has not drawn on the map are chosen by name.
    if (info.zoneId == null && c.zones.every((z) => z.centre != null)) {
      throw const AppError('outside_area');
    }
    if (!mounted) return;
    _zone = info.zoneId;
    _district.text = info.district;
    _street.text = info.street;
    setState(() => _place = info);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    String? optional(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final address = Address(
      id: _id,
      zoneId: _zone!,
      label: optional(_label),
      district: _district.text.trim(),
      street: _street.text.trim(),
      building: optional(_building),
      notes: optional(_notes),
      point: _pin,
    );
    await ref.read(customerRepositoryProvider).addAddress(address);
    ref.invalidate(addressesProvider);
    if (mounted) context.pop(address);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    TextFormField field(
      TextEditingController c,
      String label,
      int max, {
      bool required = false,
      int lines = 1,
    }) => TextFormField(
      controller: c,
      maxLength: max,
      minLines: lines,
      maxLines: lines,
      textInputAction: lines == 1 ? TextInputAction.next : null,
      decoration: InputDecoration(labelText: label, counterText: ''),
      validator: required
          ? (v) => (v ?? '').trim().isEmpty ? l.requiredField : null
          : null,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.addAddress)),
      body: Loaded(
        value: ref.watch(catalogueProvider),
        retry: () => ref.invalidate(catalogueProvider),
        data: (c) {
          final place = _place;
          if (place == null) {
            return PageBody(
              actions: [
                ActionButton(
                  label: l.confirmPlace,
                  onPressed: _pin == null ? null : () => _confirmPin(c),
                ),
              ],
              children: [
                Text(l.mapTitle, style: context.text.headlineSmall),
                MapPicker(
                  zones: c.zones,
                  value: _pin,
                  onChanged: (p) => setState(() => _pin = p),
                ),
              ],
            );
          }
          final zone = c.zones.where((z) => z.id == place.zoneId).firstOrNull;
          final unmapped = c.zones.where((z) => z.centre == null);
          return Form(
            key: _form,
            // A plain column keeps every field alive for validation.
            child: PageBody(
              actions: [ActionButton(label: l.saveAddress, onPressed: _save)],
              children: [
                Column(
                  spacing: 14,
                  children: [
                    Panel(
                      color: Brand.lime,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              [
                                l.placeSet,
                                ?zone?.name.of(arabic: context.isArabic),
                              ].join(': '),
                              style: context.text.titleMedium,
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _place = null),
                            child: Text(l.change),
                          ),
                        ],
                      ),
                    ),
                    if (zone == null)
                      DropdownButtonFormField<String>(
                        initialValue: _zone,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l.area),
                        items: [
                          for (final z in unmapped)
                            DropdownMenuItem(
                              value: z.id,
                              child: Text(z.name.of(arabic: context.isArabic)),
                            ),
                        ],
                        onChanged: (v) => _zone = v,
                        validator: (v) => v == null ? l.requiredField : null,
                      ),
                    field(_district, l.district, 120, required: true),
                    field(_street, l.street, 200, required: true),
                    field(_building, l.building, 60),
                    field(_label, l.label, 60),
                    field(_notes, l.addressNotes, 500, lines: 3),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
