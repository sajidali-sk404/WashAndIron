import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'form.dart';
import 'state.dart';

/// "9" or "9.50" to halalas, without floating point. Null when not a price.
int? parseMoney(String text) {
  final m = RegExp(r'^(\d{1,5})(?:[.٫](\d{1,2}))?$')
      .firstMatch(normaliseDigits(text.trim()));
  if (m == null) return null;
  return int.parse(m[1]!) * 100 + int.parse((m[2] ?? '').padRight(2, '0'));
}

String moneyInput(int halalas) => halalas % 100 == 0
    ? '${halalas ~/ 100}'
    : '${halalas ~/ 100}.${(halalas % 100).toString().padLeft(2, '0')}';

/// Everyone on the staff may read prices. Only the owner changes them.
class PricesScreen extends ConsumerStatefulWidget {
  const PricesScreen({required this.canEdit, super.key});
  final bool canEdit;
  @override
  ConsumerState<PricesScreen> createState() => _PricesScreenState();
}

class _PricesScreenState extends ConsumerState<PricesScreen> {
  /// Only what was typed, so fresh data from the server shows through.
  final _draft = <(String, String), String>{};
  String? _fee;
  int _version = 0;

  bool get _changed => _draft.isNotEmpty;

  Future<void> _publish(PriceSettings data, {required bool later}) async {
    // Fresh, in case the delivery charge was saved a moment ago.
    final current = (await ref.read(priceSettingsProvider.future)).current;
    final prices = <(String, String), int>{...?current?.prices};
    for (final e in _draft.entries) {
      if (e.value.trim().isEmpty) {
        prices.remove(e.key);
        continue;
      }
      final price = parseMoney(e.value);
      if (price == null || price == 0) throw const AppError('bad_price');
      prices[e.key] = price;
    }
    if (!mounted) return;
    DateTime? from;
    if (later) {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final day = await showDatePicker(
        context: context,
        initialDate: tomorrow,
        firstDate: tomorrow,
        lastDate: tomorrow.add(const Duration(days: 365)),
      );
      if (day == null) return;
      // Midnight in Riyadh.
      from = DateTime.utc(day.year, day.month, day.day, -3);
    }
    if (!mounted) return;
    final l = context.tr;
    final sure = await confirmDialog(
      context,
      title: l.settingsPublish,
      message: l.settingsPublishAsk,
      confirm: l.settingsPublish,
      cancel: l.commonCancel,
    );
    if (!sure) return;
    await ref
        .read(staffActionsProvider.notifier)
        .publishPrices(
          deliveryFee: current?.deliveryFee ?? 0,
          prices: prices,
          from: from,
        );
    if (!mounted) return;
    showMessage(context, later ? l.settingsScheduled : l.settingsPublished);
    _discard();
  }

  void _discard() => setState(() {
    _draft.clear();
    _version++;
  });

  /// The delivery charge alone: item prices stay as they are now.
  Future<void> _saveFee() async {
    final fee = parseMoney(_fee ?? '');
    if (fee == null) throw const AppError('bad_price');
    final current = (await ref.read(priceSettingsProvider.future)).current;
    await ref
        .read(staffActionsProvider.notifier)
        .publishPrices(deliveryFee: fee, prices: {...?current?.prices});
    if (!mounted) return;
    showMessage(context, context.tr.settingsFeeSaved);
    setState(() {
      _fee = null;
      _version++;
    });
  }

  Widget _field(
    String key,
    String label,
    String value,
    ValueChanged<String> set,
  ) => TextFormField(
    key: ValueKey('$key-$_version-$value'),
    initialValue: value,
    enabled: widget.canEdit,
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    onChanged: set,
    decoration: InputDecoration(labelText: label),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final catalogue = ref.watch(catalogueProvider).value;
    return StaffPage(
      title: l.settingsTitle,
      body: Loaded(
        value: ref.watch(priceSettingsProvider),
        retry: () => ref.invalidate(priceSettingsProvider),
        data: (data) {
          final current = data.current;
          final services = [
            for (final s in data.services)
              if (s.active) s,
          ];
          final items = [
            for (final i in data.items)
              if (widget.canEdit || i.active) i,
          ];
          return PageBody(
            onRefresh: () => ref.refresh(priceSettingsProvider.future),
            actions: [
              if (widget.canEdit && _changed) ...[
                ActionButton(
                  label: '${l.settingsPublish} · ${l.settingsNow}',
                  onPressed: () => _publish(data, later: false),
                ),
                Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: ActionButton(
                        label: l.settingsLater,
                        outlined: true,
                        onPressed: () => _publish(data, later: true),
                      ),
                    ),
                    Expanded(
                      child: ActionButton(
                        label: l.settingsDiscard,
                        outlined: true,
                        onPressed: _discard,
                      ),
                    ),
                  ],
                ),
              ],
            ],
            children: [
              Text(widget.canEdit ? l.settingsText : l.settingsViewOnly),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    Heading(l.settingsFeeTitle),
                    Text(l.settingsFeeHint, style: context.text.bodySmall),
                    _field(
                      'fee',
                      l.settingsFeeTitle,
                      moneyInput(current?.deliveryFee ?? 0),
                      (v) => setState(() => _fee = v),
                    ),
                    if (widget.canEdit)
                      ActionButton(
                        label: l.settingsFeeSave,
                        onPressed: _fee == null ? null : _saveFee,
                      ),
                  ],
                ),
              ),
              for (final item in items)
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      Row(
                        spacing: 10,
                        children: [
                          if (catalogue?.itemType(item.id) case final type?)
                            GarmentTile(item: type, size: 48),
                          Expanded(child: Heading(context.name(item.name))),
                          if (!item.active) Pill(l.settingsHidden),
                          if (widget.canEdit)
                            IconButton(
                              tooltip: l.commonEdit,
                              onPressed: () => unawaited(
                                push(context, _ItemScreen(item.id)),
                              ),
                              icon: const Icon(Icons.edit_rounded),
                            ),
                        ],
                      ),
                      Row(
                        spacing: 8,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final s in services)
                            Expanded(
                              child: _field(
                                '${s.id}-${item.id}',
                                context.name(s.name),
                                switch (current?.prices[(s.id, item.id)]) {
                                  final p? => moneyInput(p),
                                  null => '',
                                },
                                (v) =>
                                    setState(() => _draft[(s.id, item.id)] = v),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (widget.canEdit) ...[
                ActionButton(
                  label: l.settingsNewItem,
                  outlined: true,
                  onPressed: () => showForm(
                    context,
                    title: l.settingsNewItem,
                    fields: nameFields(l),
                    save: (v) => ref
                        .read(staffActionsProvider.notifier)
                        .saveSetting('item_types', {
                          ...v,
                          'sort_order': data.items.length + 1,
                          'active': true,
                        }, add: true),
                  ),
                ),
                Text(l.settingsNewItemHint, style: context.text.bodySmall),
                Heading(l.settingsHistory),
                for (final list in data.lists)
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.settingsBy(
                            list.publisher?.isNotEmpty ?? false
                                ? list.publisher!
                                : l.dashSystem,
                            Fmt.moment(list.from, arabic: context.isArabic),
                          ),
                        ),
                        if (list.id == current?.id) Pill(l.settingsCurrent),
                        if (list.from.isAfter(DateTime.now()))
                          Pill(l.settingsUpcoming),
                      ],
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ItemScreen extends ConsumerWidget {
  const _ItemScreen(this.id);
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final actions = ref.read(staffActionsProvider.notifier);
    final catalogue = ref.watch(catalogueProvider).value;
    return StaffPage(
      title: l.commonEdit,
      body: Loaded(
        value: ref.watch(priceSettingsProvider),
        retry: () => ref.invalidate(priceSettingsProvider),
        data: (data) {
          final item = data.items.firstWhere((i) => i.id == id);
          Future<void> save(Json values) =>
              actions.saveSetting('item_types', {'id': id, ...values});
          return PageBody(
            children: [
              Heading(context.name(item.name)),
              if (catalogue?.itemType(id) case final type?)
                Center(child: GarmentTile(item: type, size: 140)),
              ActionButton(
                label: l.settingsImage,
                icon: Icons.image_rounded,
                onPressed: () async {
                  final picture = await ref.read(cataloguePictureProvider)();
                  if (picture != null) {
                    await actions.catalogueImage(id, picture);
                  }
                },
              ),
              if (item.imagePath != null)
                ActionButton(
                  label: l.settingsUndoImage,
                  outlined: true,
                  onPressed: () => save({'image_path': null}),
                ),
              ActionButton(
                label: item.active ? l.settingsHide : l.settingsShow,
                outlined: true,
                onPressed: () => save({'active': !item.active}),
              ),
              ActionButton(
                label: l.commonEdit,
                outlined: true,
                onPressed: () => showForm(
                  context,
                  title: l.commonEdit,
                  fields: [
                    ...nameFields(l, item.name),
                    FieldSpec(
                      'sort_order',
                      l.settingsOrder,
                      initial: '${item.sortOrder}',
                      number: true,
                    ),
                  ],
                  save: save,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
