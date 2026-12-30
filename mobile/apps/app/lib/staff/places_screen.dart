import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../customer/features/map/map_picker.dart';
import 'common.dart';
import 'form.dart';
import 'state.dart';

const _weekdaysAr = [
  'الأحد',
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
];
const _weekdaysEn = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

/// Branches, served areas and pickup times. Owner only.
class PlacesScreen extends ConsumerWidget {
  const PlacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final ar = context.isArabic;
    final actions = ref.read(staffActionsProvider.notifier);

    Widget toggle(String table, String id, {required bool active}) => Row(
      spacing: 10,
      children: [
        Pill(active ? l.placesOn : l.placesOff),
        Expanded(
          child: ActionButton(
            label: active ? l.placesTurnOff : l.placesTurnOn,
            outlined: true,
            onPressed: () =>
                actions.saveSetting(table, {'id': id, 'active': !active}),
          ),
        ),
      ],
    );

    return StaffPage(
      title: l.placesTitle,
      body: Loaded(
        value: ref.watch(placesProvider),
        retry: () => ref.invalidate(placesProvider),
        data: (data) => PageBody(
          onRefresh: () => ref.refresh(placesProvider.future),
          children: [
            for (final branch in data.branches) ...[
              Heading(context.name(branch.name)),
              toggle('branches', branch.id, active: branch.active),
              Text(l.placesZones, style: context.text.titleMedium),
              for (final area in data.areas.where(
                (a) => a.branchId == branch.id,
              ))
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      Text(
                        context.name(area.name),
                        style: context.text.titleMedium,
                      ),
                      Text(
                        area.zone.radiusMetres == null
                            ? l.placesNoArea
                            : l.placesReach(
                                '${area.zone.radiusMetres! / 1000}',
                              ),
                      ),
                      TextButton(
                        onPressed: () =>
                            unawaited(push(context, _AreaScreen(area.zone))),
                        child: Text(l.placesSetArea),
                      ),
                      toggle('zones', area.id, active: area.active),
                    ],
                  ),
                ),
              ActionButton(
                label: l.placesNewZone,
                outlined: true,
                onPressed: () => showForm(
                  context,
                  title: l.placesNewZone,
                  fields: nameFields(l),
                  save: (v) => actions.saveSetting('zones', {
                    ...v,
                    'branch_id': branch.id,
                    'active': true,
                  }, add: true),
                ),
              ),
              Text(l.placesSlots, style: context.text.titleMedium),
              for (final slot in data.slots.where(
                (s) => s.branchId == branch.id,
              ))
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      Text(
                        '${(ar ? _weekdaysAr : _weekdaysEn)[slot.weekday]} · ${Fmt.slot(slot.startsAt, slot.endsAt, arabic: ar)}',
                        style: context.text.titleMedium,
                      ),
                      Text('${l.placesCapacity}: ${slot.capacity}'),
                      toggle('time_slots', slot.id, active: slot.active),
                    ],
                  ),
                ),
              ActionButton(
                label: l.placesNewSlot,
                outlined: true,
                onPressed: () => push(context, _SlotScreen(branch.id)),
              ),
              const Divider(),
            ],
            ActionButton(
              label: l.placesNewBranch,
              onPressed: () => showForm(
                context,
                title: l.placesNewBranch,
                fields: nameFields(l),
                save: (v) => actions.saveSetting('branches', {
                  ...v,
                  'active': true,
                }, add: true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotScreen extends ConsumerStatefulWidget {
  const _SlotScreen(this.branchId);
  final String branchId;
  @override
  ConsumerState<_SlotScreen> createState() => _SlotScreenState();
}

class _SlotScreenState extends ConsumerState<_SlotScreen> {
  int _weekday = 0;
  TimeOfDay _from = const TimeOfDay(hour: 17, minute: 0);
  TimeOfDay _to = const TimeOfDay(hour: 19, minute: 0);
  String _capacity = '20';

  String _clock(TimeOfDay t) =>
      '${'${t.hour}'.padLeft(2, '0')}:${'${t.minute}'.padLeft(2, '0')}';

  Future<void> _pick(TimeOfDay current, ValueChanged<TimeOfDay> set) async {
    final time = await showTimePicker(context: context, initialTime: current);
    if (time != null && mounted) setState(() => set(time));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final names = context.isArabic ? _weekdaysAr : _weekdaysEn;
    return StaffPage(
      title: l.placesNewSlot,
      body: PageBody(
        actions: [
          ActionButton(
            label: l.commonAdd,
            onPressed: () async {
              final capacity = int.tryParse(digitsOnly(_capacity));
              if (capacity == null) throw const AppError('invalid_input');
              await ref.read(staffActionsProvider.notifier).saveSetting(
                'time_slots',
                {
                  'branch_id': widget.branchId,
                  'weekday': _weekday,
                  'starts_at': _clock(_from),
                  'ends_at': _clock(_to),
                  'capacity': capacity,
                  'active': true,
                },
                add: true,
              );
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
        children: [
          Heading(l.placesWeekday),
          Choices(
            values: const [0, 1, 2, 3, 4, 5, 6],
            label: (d) => names[d],
            selected: (d) => d == _weekday,
            onSelect: (d) => setState(() => _weekday = d),
          ),
          OutlinedButton(
            onPressed: () => _pick(_from, (t) => _from = t),
            child: Text('${l.placesFrom}: ${_clock(_from)}'),
          ),
          OutlinedButton(
            onPressed: () => _pick(_to, (t) => _to = t),
            child: Text('${l.placesTo}: ${_clock(_to)}'),
          ),
          TextFormField(
            initialValue: _capacity,
            keyboardType: TextInputType.number,
            onChanged: (v) => _capacity = v,
            decoration: InputDecoration(labelText: l.placesCapacity),
          ),
        ],
      ),
    );
  }
}

/// A served area is a circle: its middle on the map, and how far it reaches.
class _AreaScreen extends ConsumerStatefulWidget {
  const _AreaScreen(this.zone);
  final Zone zone;
  @override
  ConsumerState<_AreaScreen> createState() => _AreaScreenState();
}

class _AreaScreenState extends ConsumerState<_AreaScreen> {
  late GeoPoint? _pin = widget.zone.centre;
  late String _km = '${(widget.zone.radiusMetres ?? 5000) / 1000}';

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    return StaffPage(
      title: l.placesSetArea,
      body: PageBody(
        actions: [
          ActionButton(
            label: l.commonSave,
            onPressed: () async {
              final km = double.tryParse(
                normaliseDigits(_km.trim()).replaceAll('٫', '.'),
              );
              final metres = km == null ? 0 : (km * 1000).round();
              if (_pin == null || metres < 100 || metres > 100000) {
                throw const AppError('bad_area');
              }
              await ref.read(staffActionsProvider.notifier).saveSetting(
                'zones',
                {
                  'id': widget.zone.id,
                  'latitude': _pin!.latitude,
                  'longitude': _pin!.longitude,
                  'radius_m': metres,
                },
              );
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
        children: [
          MapPicker(
            zones: [widget.zone],
            value: _pin,
            onChanged: (p) => _pin = p,
          ),
          TextFormField(
            initialValue: _km,
            textDirection: TextDirection.ltr,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (v) => _km = v,
            decoration: InputDecoration(labelText: l.placesRadius),
          ),
        ],
      ),
    );
  }
}
