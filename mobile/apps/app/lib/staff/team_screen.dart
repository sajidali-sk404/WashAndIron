import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'state.dart';

const _roles = [
  StaffRole.rider,
  StaffRole.laundryStaff,
  StaffRole.dispatcher,
  StaffRole.branchManager,
  StaffRole.owner,
];

/// Staff accounts. Owner only.
class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final me = ref.watch(userIdProvider).value;
    final actions = ref.read(staffActionsProvider.notifier);
    return StaffPage(
      title: l.staffTitle,
      body: Loaded(
        value: ref.watch(teamProvider),
        retry: () => ref.invalidate(teamProvider),
        data: (team) => PageBody(
          onRefresh: () => ref.refresh(teamProvider.future),
          actions: [
            FilledButton(
              onPressed: () =>
                  unawaited(push(context, _MemberScreen(team.branches))),
              child: Text(l.staffAdd),
            ),
          ],
          children: [
            Text(l.staffText),
            for (final m in team.members)
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    Text(m.name ?? '', style: context.text.titleMedium),
                    if (m.phone case final phone?) Ltr(phone),
                    Text(
                      '${roleName(l, m.role)} · ${m.branch == null ? l.staffAllBranches : context.name(m.branch)}',
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Pill(
                        m.userId == me
                            ? l.staffYou
                            : m.active
                            ? l.staffActive
                            : l.staffInactive,
                      ),
                    ),
                    if (m.userId != me) ...[
                      TextButton(
                        onPressed: () => unawaited(
                          push(
                            context,
                            _MemberScreen(team.branches, member: m),
                          ),
                        ),
                        child: Text(l.staffChange),
                      ),
                      ActionButton(
                        label: m.active ? l.staffSwitchOff : l.staffSwitchOn,
                        outlined: true,
                        danger: m.active,
                        onPressed: () async {
                          if (m.active &&
                              !await confirmDialog(
                                context,
                                title: l.staffSwitchOff,
                                message: m.name,
                                confirm: l.staffSwitchOff,
                                cancel: l.commonCancel,
                              )) {
                            return;
                          }
                          await actions.updateStaff(
                            m.userId,
                            active: !m.active,
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A new account, or another role or branch for [member].
class _MemberScreen extends ConsumerStatefulWidget {
  const _MemberScreen(this.branches, {this.member});
  final Map<String, LocalText> branches;
  final StaffMember? member;
  @override
  ConsumerState<_MemberScreen> createState() => _MemberScreenState();
}

class _MemberScreenState extends ConsumerState<_MemberScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  late StaffRole _role = widget.member?.role ?? StaffRole.rider;
  late String? _branch =
      widget.member?.branchId ?? widget.branches.keys.firstOrNull;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final actions = ref.read(staffActionsProvider.notifier);
    if (widget.member case final m?) {
      await actions.updateStaff(m.userId, role: _role, branchId: _branch);
    } else {
      final phone = parseSaudiMobile(_phone.text);
      if (phone == null) throw const AppError('bad_phone');
      if (_name.text.trim().isEmpty) throw const AppError('bad_name');
      await actions.createStaff(
        phone: phone,
        name: _name.text.trim(),
        role: _role,
        branchId: _branch,
      );
      if (mounted) showMessage(context, context.tr.staffCreated);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    return StaffPage(
      title: widget.member == null ? l.staffAdd : l.staffChange,
      body: PageBody(
        actions: [
          ActionButton(
            label: widget.member == null ? l.staffCreate : l.commonSave,
            onPressed: _save,
          ),
        ],
        children: [
          if (widget.member == null) ...[
            TextField(
              controller: _name,
              maxLength: 120,
              decoration: InputDecoration(labelText: l.name, counterText: ''),
            ),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(labelText: l.mobileNumber),
            ),
          ] else
            Heading(widget.member!.name ?? ''),
          Heading(l.staffRole),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in _roles)
                ChoiceChip(
                  label: Text(roleName(l, r)),
                  selected: _role == r,
                  onSelected: (_) => setState(() => _role = r),
                ),
            ],
          ),
          Heading(l.staffBranch),
          if (_role == StaffRole.owner)
            Text(l.staffAllBranches)
          else
            Choices(
              values: [...widget.branches.keys],
              label: (id) => context.name(widget.branches[id]),
              selected: (id) => id == _branch,
              onSelect: (id) => setState(() => _branch = id),
            ),
        ],
      ),
    );
  }
}
