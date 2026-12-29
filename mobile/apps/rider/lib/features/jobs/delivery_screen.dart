import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../state.dart';
import 'jobs_screen.dart';

class DeliveryScreen extends ConsumerWidget {
  const DeliveryScreen(this.orderId, {super.key});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(orderProvider(orderId));
    // Loaded side by side, so the screen does not fill in step by step.
    final due = ref.watch(amountDueProvider(orderId));
    ref.watch(jobsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Text(context.tr.delivery),
            if (value.value != null)
              Flexible(child: Ltr(value.value!.order.number)),
          ],
        ),
      ),
      body: Loaded(
        value: value,
        retry: () => ref.invalidate(orderProvider(orderId)),
        data: (d) => Loaded(
          value: due,
          retry: () => ref.invalidate(amountDueProvider(orderId)),
          data: (due) => _Delivery(d, due),
        ),
      ),
    );
  }
}

class _Delivery extends ConsumerStatefulWidget {
  const _Delivery(this.detail, this.due);
  final OrderDetail detail;
  final int due;
  @override
  ConsumerState<_Delivery> createState() => _DeliveryState();
}

class _DeliveryState extends ConsumerState<_Delivery> {
  final _code = TextEditingController();

  /// Kept across retries, so the cash is recorded once.
  var _paymentId = newId();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _cash() async {
    try {
      await ref
          .read(riderRepositoryProvider)
          .recordCash(_paymentId, widget.detail.order.id);
    } on AppError catch (error) {
      if (error.code != 'nothing_due') rethrow;
    }
    _paymentId = newId();
    ref.invalidate(amountDueProvider(widget.detail.order.id));
  }

  Future<void> _complete() async {
    setState(() => _error = null);
    final l = context.tr;
    try {
      await ref
          .read(riderRepositoryProvider)
          .completeDelivery(widget.detail.order.id, _code.text);
    } on AppError catch (error) {
      if (!mounted) return;
      setState(() => _error = errorText(l, error.code));
      if (error.code == 'payment_required') {
        ref.invalidate(amountDueProvider(widget.detail.order.id));
      }
      return;
    }
    ref.invalidate(jobsProvider);
    if (!mounted) return;
    showMessage(context, l.deliveryDone);
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final o = widget.detail.order;
    final job = ref
        .watch(jobsProvider)
        .value
        ?.where((j) => j.order.id == o.id && j.kind == JobKind.delivery)
        .firstOrNull;
    final out = o.status == OrderStatus.outForDelivery;
    final collect = widget.due > 0;
    return PageBody(
      onRefresh: () async {
        ref.invalidate(amountDueProvider(o.id));
        ref.invalidate(orderProvider(o.id));
        await ref.read(orderProvider(o.id).future);
      },
      actions: [
        if (o.status == OrderStatus.ready)
          ActionButton(
            label: l.startDelivery,
            onPressed: () async {
              try {
                await ref.read(riderRepositoryProvider).setOut(o.id);
              } finally {
                ref.invalidate(orderProvider(o.id));
              }
            },
          )
        else if (out && collect)
          ActionButton(label: l.cashReceived, onPressed: _cash)
        else if (out)
          ActionButton(
            label: l.completeDelivery,
            onPressed: digitsOnly(_code.text).length == 6 ? _complete : null,
          ),
      ],
      children: [
        if (o.status == OrderStatus.processing)
          EmptyState(
            message: l.notReadyYet,
            icon: Icons.local_laundry_service_outlined,
          ),
        if (out)
          Panel(
            color: collect ? Brand.lime : Brand.white,
            child: Text(
              collect
                  ? l.collectCash(context.money(widget.due))
                  : l.nothingToCollect,
              style: context.text.titleLarge,
            ),
          ),
        if (out && !collect)
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            maxLength: 6,
            style: context.text.headlineMedium?.copyWith(letterSpacing: 8),
            onChanged: (_) => setState(() => _error = null),
            decoration: InputDecoration(
              labelText: l.customerCode,
              errorText: _error,
              counterText: '',
            ),
          )
        else if (_error != null)
          Text(
            _error!,
            style: context.text.titleMedium?.copyWith(color: Brand.error),
          ),
        if (job != null) JobCard(job),
      ],
    );
  }
}
