import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../state.dart';
import '../business/business_screen.dart';

class BookingScreen extends ConsumerWidget {
  const BookingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booking = ref.watch(bookingProvider);
    final notifier = ref.read(bookingProvider.notifier);
    // The first business order needs the business details once.
    if (ref.watch(orderKindProvider) == OrderKind.business) {
      final business = ref.watch(businessProvider);
      if (business.value == null) {
        return Scaffold(
          appBar: AppBar(title: Text(context.tr.businessDetails)),
          body: Loaded(
            value: business,
            retry: () => ref.invalidate(businessProvider),
            data: (_) => const PageBody(children: [BusinessForm()]),
          ),
        );
      }
    }
    return PopScope(
      canPop: booking.step == BookingStep.address,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) {
          notifier.goTo(BookingStep.values[booking.step.index - 1]);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr.bookOrder),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: ExcludeSemantics(
                child: Row(
                  spacing: 6,
                  children: [
                    for (final s in BookingStep.values)
                      Expanded(
                        child: Container(
                          height: 6,
                          decoration: ShapeDecoration(
                            shape: const StadiumBorder(),
                            color: s.index <= booking.step.index
                                ? Brand.lime
                                : const Color(0x55FFFFFF),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: switch (booking.step) {
          BookingStep.address => const _AddressStep(),
          BookingStep.time => const _TimeStep(),
          BookingStep.review => const _ReviewStep(),
        },
      ),
    );
  }
}

class _AddressStep extends ConsumerWidget {
  const _AddressStep();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final chosen = ref.watch(bookingProvider).address;
    final notifier = ref.read(bookingProvider.notifier);
    return Loaded(
      value: ref.watch(addressesProvider),
      retry: () => ref.invalidate(addressesProvider),
      data: (list) => PageBody(
        actions: [
          ActionButton(
            label: l.addAddress,
            outlined: list.isNotEmpty,
            icon: Icons.add_location_alt_outlined,
            onPressed: () async {
              final added = await context.push<Address>('/address');
              if (added != null) notifier.chooseAddress(added);
            },
          ),
        ],
        children: [
          Text(l.whereTitle, style: context.text.headlineSmall),
          if (list.isEmpty)
            EmptyState(message: l.noAddresses, icon: Icons.home_outlined),
          for (final a in list)
            ChoicePanel(
              selected: a.id == chosen?.id,
              onTap: () => notifier.chooseAddress(a),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (a.label != null)
                    Text(a.label!, style: context.text.titleMedium),
                  Text(a.line, style: context.text.bodyLarge),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The customer types the day and time. The open periods are the branch's
/// pickup hours; the server checks them again.
class _TimeStep extends ConsumerStatefulWidget {
  const _TimeStep();
  @override
  ConsumerState<_TimeStep> createState() => _TimeStepState();
}

class _TimeStepState extends ConsumerState<_TimeStep> {
  late String? _date = ref.read(bookingProvider).slot?.date;
  late String? _time = ref.read(bookingProvider).time;

  static int _minutes(String clock) =>
      int.parse(clock.substring(0, 2)) * 60 + int.parse(clock.substring(3, 5));

  static PickupSlot? _within(List<PickupSlot> day, String? time) {
    if (time == null) return null;
    final at = _minutes(time);
    return day
        .where(
          (s) =>
              at >= _minutes(s.startsAt) &&
              (_minutes(s.endsAt) <= _minutes(s.startsAt) ||
                  at <= _minutes(s.endsAt)),
        )
        .firstOrNull;
  }

  Future<void> _pickDate(Set<String> open) async {
    final days = [for (final d in open) DateTime.parse(d)]..sort();
    final current = _date != null && open.contains(_date)
        ? DateTime.parse(_date!)
        : days.first;
    final day = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: days.first,
      lastDate: days.last,
      selectableDayPredicate: (d) =>
          open.contains(d.toIso8601String().substring(0, 10)),
    );
    if (day != null && mounted) {
      setState(() => _date = day.toIso8601String().substring(0, 10));
    }
  }

  Future<void> _pickTime(List<PickupSlot> day) async {
    final from = _time ?? day.first.startsAt;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _minutes(from) ~/ 60,
        minute: _minutes(from) % 60,
      ),
    );
    if (time != null && mounted) {
      setState(
        () => _time =
            '${'${time.hour}'.padLeft(2, '0')}:'
            '${'${time.minute}'.padLeft(2, '0')}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final ar = context.isArabic;
    final zone = ref.watch(bookingProvider).address!.zoneId;
    return Loaded(
      value: ref.watch(slotsProvider(zone)),
      retry: () => ref.invalidate(slotsProvider(zone)),
      data: (slots) {
        final open = {for (final s in slots) s.date};
        final day = [
          for (final s in slots)
            if (s.date == _date) s,
        ];
        final slot = _within(day, _time);
        return PageBody(
          onRefresh: () => ref.refresh(slotsProvider(zone).future),
          actions: [
            if (slots.isNotEmpty)
              ActionButton(
                label: l.continueAction,
                onPressed: slot == null
                    ? null
                    : () => ref
                          .read(bookingProvider.notifier)
                          .chooseTime(slot, _time!),
              ),
          ],
          children: [
            Text(l.whenTitle, style: context.text.headlineSmall),
            if (slots.isEmpty)
              EmptyState(message: l.noSlots, icon: Icons.event_busy_rounded)
            else ...[
              OutlinedButton.icon(
                key: const Key('pick-date'),
                onPressed: () => _pickDate(open),
                icon: const Icon(Icons.calendar_today_rounded),
                label: Text(
                  day.isEmpty
                      ? l.pickDate
                      : Fmt.date(DateTime.parse(_date!), arabic: ar),
                ),
              ),
              if (day.isNotEmpty) ...[
                OutlinedButton.icon(
                  key: const Key('pick-time'),
                  onPressed: () => _pickTime(day),
                  icon: const Icon(Icons.schedule_rounded),
                  label: Text(
                    _time == null ? l.pickTime : Fmt.clock(_time!, arabic: ar),
                  ),
                ),
                Text(
                  l.openHours(
                    day
                        .map((s) => Fmt.slot(s.startsAt, s.endsAt, arabic: ar))
                        .join(ar ? '، ' : ', '),
                  ),
                ),
                if (_time != null && slot == null)
                  Text(
                    l.outsideHours,
                    style: const TextStyle(color: Brand.error),
                  ),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _ReviewStep extends ConsumerStatefulWidget {
  const _ReviewStep();
  @override
  ConsumerState<_ReviewStep> createState() => _ReviewStepState();
}

class _ReviewStepState extends ConsumerState<_ReviewStep> {
  late final _notes = TextEditingController(
    text: ref.read(bookingProvider).notes,
  );

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = context.tr;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      final id = await ref.read(bookingProvider.notifier).submit();
      router.go('/orders');
      unawaited(router.push('/order/$id'));
      messenger.showSnackBar(SnackBar(content: Text(l.bookedTitle)));
    } on AppError catch (error) {
      if (error.code == 'profile_incomplete') {
        unawaited(router.push('/sign-in?next=book'));
        return;
      }
      // The step may have changed, so the message cannot depend on this widget.
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(errorText(l, error.code))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final ar = context.isArabic;
    final booking = ref.watch(bookingProvider);
    final notifier = ref.read(bookingProvider.notifier);
    final basket = ref.watch(basketProvider);
    return Loaded(
      value: ref.watch(catalogueProvider),
      retry: () => ref.invalidate(catalogueProvider),
      data: (c) {
        Widget editable(String title, String value, BookingStep step) => Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.text.bodySmall),
                  Text(value, style: context.text.titleMedium),
                ],
              ),
            ),
            TextButton(
              onPressed: () => notifier.goTo(step),
              child: Text(l.change),
            ),
          ],
        );
        final slot = booking.slot!;
        return PageBody(
          actions: [
            ValueRow(
              l.estimatedTotal,
              context.money(basket.total(c)),
              strong: true,
            ),
            ActionButton(
              label: l.confirmBooking,
              onPressed: basket.isEmpty ? null : _submit,
            ),
          ],
          children: [
            Text(l.reviewTitle, style: context.text.headlineSmall),
            Panel(
              child: Column(
                spacing: 8,
                children: [
                  editable(
                    l.address,
                    booking.address!.line,
                    BookingStep.address,
                  ),
                  editable(
                    l.pickupTime,
                    '${Fmt.date(DateTime.parse(slot.date), arabic: ar)}\n'
                    '${Fmt.clock(booking.time!, arabic: ar)}',
                    BookingStep.time,
                  ),
                ],
              ),
            ),
            Panel(
              child: Column(
                children: [
                  ValueRow(
                    l.service,
                    c.service(basket.serviceId!)?.name.of(arabic: ar) ?? '',
                  ),
                  for (final e in basket.quantities.entries)
                    ValueRow(
                      '${c.itemType(e.key)?.name.of(arabic: ar)} × ${e.value}',
                      context.money(
                        (c.price(basket.serviceId!, e.key) ?? 0) * e.value,
                      ),
                    ),
                  ValueRow(l.deliveryFee, context.money(c.deliveryFee)),
                ],
              ),
            ),
            Text(l.howToPay, style: context.text.titleLarge),
            Panel(
              child: Row(
                spacing: 12,
                children: [
                  const Icon(Icons.credit_card_rounded, color: Brand.blue),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.payOnline, style: context.text.titleMedium),
                        Text(l.payOnlineHint, style: context.text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            TextField(
              controller: _notes,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              onChanged: notifier.setNotes,
              decoration: InputDecoration(
                labelText: l.noteForRider,
                counterText: '',
              ),
            ),
            Text(
              '${l.includesVat}. ${l.estimateNote}',
              style: context.text.bodySmall,
            ),
          ],
        );
      },
    );
  }
}
