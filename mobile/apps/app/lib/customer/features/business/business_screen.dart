import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../state.dart';

/// The business side: its own basket, details and large quantities.
class BusinessScreen extends ConsumerWidget {
  const BusinessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final guest = ref.watch(userIdProvider).value == null;
    final business = ref.watch(businessProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.forBusiness)),
      body: PageBody(
        actions: [
          ActionButton(
            label: l.businessStart,
            onPressed: () {
              ref.read(orderKindProvider.notifier).choose(OrderKind.business);
              context.go('/basket');
            },
          ),
          if (guest)
            ActionButton(
              label: l.signInTitle,
              outlined: true,
              onPressed: () => context.push('/sign-in'),
            ),
        ],
        children: [
          Text(
            business.value?.name ?? l.businessTitle,
            style: context.text.headlineSmall,
          ),
          for (final line in [l.businessB1, l.businessB2, l.businessB3])
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                const Icon(Icons.check_circle_rounded, color: Brand.blue),
                Expanded(child: Text(line, style: context.text.bodyLarge)),
              ],
            ),
          if (!guest)
            Loaded(
              value: business,
              retry: () => ref.invalidate(businessProvider),
              data: (_) => const BusinessForm(announce: true),
            ),
        ],
      ),
    );
  }
}

/// Asked once for each account. Booked orders keep the details they had.
class BusinessForm extends ConsumerStatefulWidget {
  const BusinessForm({this.announce = false, super.key});

  /// Says that it was saved. While booking, the next step already shows that,
  /// and a message would cover its button.
  final bool announce;
  @override
  ConsumerState<BusinessForm> createState() => _BusinessFormState();
}

class _BusinessFormState extends ConsumerState<BusinessForm> {
  final _form = GlobalKey<FormState>();
  late final Business? _saved = ref.read(businessProvider).value;
  late final _name = TextEditingController(text: _saved?.name);
  late final _cr = TextEditingController(text: _saved?.crNumber);
  late final _vat = TextEditingController(text: _saved?.vatNumber);

  @override
  void dispose() {
    _name.dispose();
    _cr.dispose();
    _vat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final l = context.tr;
    final messenger = ScaffoldMessenger.of(context);
    final vat = digitsOnly(_vat.text);
    await ref
        .read(customerRepositoryProvider)
        .saveBusiness(
          name: _name.text.trim(),
          crNumber: digitsOnly(_cr.text),
          vatNumber: vat.isEmpty ? null : vat,
        );
    if (widget.announce) {
      messenger.showSnackBar(SnackBar(content: Text(l.businessSaved)));
    }
    if (mounted) ref.invalidate(businessProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    Widget number(
      TextEditingController controller,
      String label,
      RegExp allowed,
      String problem,
    ) => TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      textDirection: TextDirection.ltr,
      maxLength: 20,
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        errorMaxLines: 3,
      ),
      validator: (v) => allowed.hasMatch(digitsOnly(v ?? '')) ? null : problem,
    );
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text(l.businessDetails, style: context.text.titleLarge),
          Text(l.businessDetailsHint, style: context.text.bodyLarge),
          TextFormField(
            controller: _name,
            maxLength: 160,
            autofillHints: const [AutofillHints.organizationName],
            decoration: InputDecoration(
              labelText: l.businessName,
              counterText: '',
            ),
            validator: (v) =>
                (v ?? '').trim().length < 2 ? l.eBusinessName : null,
          ),
          number(_cr, l.businessCr, RegExp(r'^\d{10}$'), l.eCr),
          number(_vat, l.businessVat, RegExp(r'^(3\d{13}3)?$'), l.eVat),
          ActionButton(label: l.saveBusiness, onPressed: _save),
        ],
      ),
    );
  }
}
