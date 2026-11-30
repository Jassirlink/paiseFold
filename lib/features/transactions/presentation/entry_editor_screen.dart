import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/fold_theme.dart';
import '../../../core/utils/ledger_date.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/fold_widgets.dart';
import '../domain/ledger_entry.dart';
import 'entry_editor_cubit.dart';
import 'transaction_tile.dart';

enum EntryChange { added, edited, deleted }

typedef EditorResult = ({EntryChange change, LedgerDate date});

class EntryEditorScreen extends StatefulWidget {
  const EntryEditorScreen({super.key, this.existing});

  final LedgerEntry? existing;

  @override
  State<EntryEditorScreen> createState() => _EntryEditorScreenState();
}

class _EntryEditorScreenState extends State<EntryEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late EntryKind _kind;
  late LedgerDate _date;
  String? _categoryId;
  PaymentMethod? _payment;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _amount = TextEditingController(
      text: existing == null ? '' : amountForInput(existing.amountPaise),
    );
    _note = TextEditingController(text: existing?.note);
    _kind = existing?.kind ?? EntryKind.expense;
    _date = existing?.date ?? LedgerDate.fromDateTime(DateTime.now());
    _categoryId = existing?.category.id;
    _payment = existing?.paymentMethod;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    try {
      parseAmountPaise(value ?? '');
      return null;
    } on FormatException catch (error) {
      return error.message;
    }
  }

  Future<void> _save() async {
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      await WidgetsBinding.instance.endOfFrame;
      final first = invalid.first;
      if (mounted && first.mounted) {
        await Scrollable.ensureVisible(
          first.context,
          alignment: 0.12,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
        );
      }
      return;
    }
    FocusScope.of(context).unfocus();
    final draft = EntryDraft(
      kind: _kind,
      amountPaise: parseAmountPaise(_amount.text),
      categoryId: _categoryId!,
      date: _date,
      note: _note.text,
      paymentMethod: _payment,
    );
    final existing = widget.existing;
    final saved = await context.read<EntryEditorCubit>().save(
      draft,
      existingId: existing?.id,
    );
    if (saved && mounted) {
      Navigator.of(context).pop<EditorResult>((
        change: existing == null ? EntryChange.added : EntryChange.edited,
        date: draft.date,
      ));
    }
  }

  Future<void> _delete(LedgerEntry existing) async {
    FocusScope.of(context).unfocus();
    final colors = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Delete transaction?'),
        content: Text(
          '${existing.category.name} · ${formatInr(existing.amountPaise)}\n'
          'This entry will be permanently removed from your ledger.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await context.read<EntryEditorCubit>().delete(existing.id);
    if (deleted && mounted) {
      Navigator.of(
        context,
      ).pop<EditorResult>((change: EntryChange.deleted, date: existing.date));
    }
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final date = await showDatePicker(
      context: context,
      initialDate: _date.toCalendarDate(),
      firstDate: DateTime(LedgerDate.minYear),
      lastDate: DateTime(LedgerDate.maxYear, 12, 31),
      initialEntryMode: MediaQuery.textScalerOf(context).scale(14) > 22
          ? DatePickerEntryMode.input
          : DatePickerEntryMode.calendar,
      helpText: 'Transaction date',
    );
    if (date != null && mounted) {
      setState(() => _date = LedgerDate.fromDateTime(date));
    }
  }

  Future<T?> _choose<T extends Object>(String label, List<Widget> choices) {
    FocusScope.of(context).unfocus();
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.65,
        ),
        child: SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 12),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Semantics(
                  header: true,
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              ...choices,
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickCategory(
    List<LedgerCategory> categories,
    FormFieldState<String> field,
  ) async {
    final navigator = Navigator.of(context);
    final choice = await _choose<String>('Choose a category', [
      for (final category in categories)
        ListTile(
          leading: CategoryIcon(category, size: 39),
          title: Text(category.name),
          selected: _categoryId == category.id,
          trailing: _categoryId == category.id
              ? const Icon(Icons.check_rounded)
              : null,
          onTap: () => navigator.pop(category.id),
        ),
    ]);
    if (choice != null && mounted && field.mounted) {
      field.didChange(choice);
      setState(() => _categoryId = choice);
    }
  }

  Future<void> _pickPayment() async {
    final navigator = Navigator.of(context);
    final choice = await _choose<String>('Payment method', [
      for (final (key, label) in [
        const ('', 'Unspecified'),
        for (final method in PaymentMethod.values) (method.key, method.label),
      ])
        ListTile(
          title: Text(label),
          selected: key == (_payment?.key ?? ''),
          trailing: key == (_payment?.key ?? '')
              ? const Icon(Icons.check_rounded)
              : null,
          onTap: () => navigator.pop(key),
        ),
    ]);
    if (choice != null && mounted) {
      setState(
        () => _payment = choice.isEmpty ? null : PaymentMethod.fromKey(choice),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final existing = widget.existing;
    final cubit = context.read<EntryEditorCubit>();
    return BlocBuilder<EntryEditorCubit, EntryEditorState>(
      builder: (context, state) {
        final ready = state.phase == EditorPhase.ready;
        final categories = state.categories
            .where((category) => category.kind == _kind)
            .toList();
        final selected = categories
            .where((category) => category.id == _categoryId)
            .firstOrNull;
        return PopScope(
          canPop: !state.isBusy,
          child: Scaffold(
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: 'Back',
                              onPressed: state.isBusy
                                  ? null
                                  : () => Navigator.maybePop(context),
                              icon: const Icon(Icons.arrow_back_rounded),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  existing == null
                                      ? 'New transaction'
                                      : 'Edit transaction',
                                  style: theme.textTheme.titleLarge,
                                ),
                              ),
                            ),
                            if (existing != null)
                              IconButton(
                                tooltip: 'Delete transaction',
                                onPressed: ready
                                    ? () => _delete(existing)
                                    : null,
                                color: colors.error,
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                          child: Form(
                            key: _form,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _EntryType(
                                  kind: _kind,
                                  onChanged: state.isBusy
                                      ? null
                                      : (kind) {
                                          setState(() {
                                            _kind = kind;
                                            _categoryId = null;
                                          });
                                        },
                                ),
                                const SizedBox(height: 14),
                                FoldPanel(
                                  child: TextFormField(
                                    key: const Key('entry-amount'),
                                    controller: _amount,
                                    autofocus: existing == null,
                                    readOnly: state.isBusy,
                                    validator: _validateAmount,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    textInputAction: TextInputAction.done,
                                    style: foldWeight(
                                      theme.textTheme.headlineMedium!,
                                      800,
                                    ).copyWith(fontSize: 39, height: 1.12),
                                    decoration: InputDecoration(
                                      labelText: 'Amount',
                                      labelStyle: theme.textTheme.titleLarge,
                                      floatingLabelBehavior:
                                          FloatingLabelBehavior.always,
                                      prefixIcon: Padding(
                                        padding:
                                            const EdgeInsetsDirectional.only(
                                              end: 8,
                                            ),
                                        child: ExcludeSemantics(
                                          child: Text(
                                            '₹',
                                            style: theme
                                                .textTheme
                                                .headlineMedium
                                                ?.copyWith(
                                                  color: colors.primary,
                                                ),
                                          ),
                                        ),
                                      ),
                                      prefixIconConstraints:
                                          const BoxConstraints(
                                            minWidth: 0,
                                            minHeight: 0,
                                          ),
                                      hintText: '0.00',
                                      hintStyle: TextStyle(
                                        color: colors.onSurfaceVariant,
                                      ),
                                      filled: false,
                                      contentPadding: const EdgeInsets.only(
                                        top: 14,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      errorBorder: InputBorder.none,
                                      focusedErrorBorder: InputBorder.none,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                if (state.phase == EditorPhase.loading)
                                  const LedgerLoading(
                                    label: 'Loading categories',
                                  )
                                else if (state.phase == EditorPhase.loadFailed)
                                  LedgerMessage(
                                    title: 'Categories unavailable',
                                    message: 'PaisaFold couldn’t load the category list.',
                                    actionLabel: 'Try again',
                                    onAction: cubit.loadCategories,
                                  )
                                else
                                  FormField<String>(
                                    key: ValueKey(_kind),
                                    initialValue: _categoryId,
                                    autovalidateMode:
                                        AutovalidateMode.onUserInteraction,
                                    validator: (value) => value == null
                                        ? 'Choose a category.'
                                        : null,
                                    builder: (field) => _PickerField(
                                      label: 'Category',
                                      value:
                                          selected?.name ?? 'Select a category',
                                      icon: Icons.sell_outlined,
                                      error: field.errorText,
                                      onTap: ready
                                          ? () =>
                                                _pickCategory(categories, field)
                                          : null,
                                    ),
                                  ),
                                const SizedBox(height: 12),
                                _PickerField(
                                  label: 'Date',
                                  value: dateLabel(_date),
                                  icon: Icons.calendar_today_outlined,
                                  onTap: state.isBusy ? null : _pickDate,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _note,
                                  readOnly: state.isBusy,
                                  minLines: 1,
                                  maxLines: 3,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    labelText: 'Note (optional)',
                                    alignLabelWithHint: true,
                                  ),
                                  validator: (note) =>
                                      (note?.trim().runes.length ?? 0) >
                                          maxNoteLength
                                      ? 'Use $maxNoteLength characters or fewer.'
                                      : null,
                                ),
                                const SizedBox(height: 12),
                                _PickerField(
                                  label: 'Payment method (optional)',
                                  value: _payment?.label ?? 'Unspecified',
                                  icon: Icons.payments_outlined,
                                  onTap: state.isBusy ? null : _pickPayment,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (state.error != null) ...[
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  state.error!,
                                  style: TextStyle(color: colors.error),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            FilledButton(
                              onPressed: ready ? _save : null,
                              child: Text(switch (state.phase) {
                                EditorPhase.saving => 'Saving…',
                                EditorPhase.deleting => 'Deleting…',
                                _ =>
                                  existing == null
                                      ? 'Save transaction'
                                      : 'Save changes',
                              }, textAlign: TextAlign.center),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EntryType extends StatelessWidget {
  const _EntryType({required this.kind, required this.onChanged});

  final EntryKind kind;
  final ValueChanged<EntryKind>? onChanged;

  @override
  Widget build(BuildContext context) {
    final vertical = MediaQuery.textScalerOf(context).scale(14) > 20;
    return SegmentedButton<EntryKind>(
      direction: vertical ? Axis.vertical : Axis.horizontal,
      segments: const [
        ButtonSegment(
          value: EntryKind.expense,
          icon: Icon(Icons.north_east_rounded),
          label: Text('Expense'),
        ),
        ButtonSegment(
          value: EntryKind.income,
          icon: Icon(Icons.south_west_rounded),
          label: Text('Income'),
        ),
      ],
      selected: {kind},
      showSelectedIcon: false,
      onSelectionChanged: onChanged == null
          ? null
          : (values) => onChanged!(values.single),
      style: const ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(48, 48)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
      ),
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
    this.error,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: '$label, $value${error == null ? '' : ', $error'}',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              border: Border.all(
                color: error == null ? colors.outlineVariant : colors.error,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(icon, color: colors.onSurfaceVariant, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(value, style: theme.textTheme.bodyLarge),
                        if (error != null)
                          Text(
                            error!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.error,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right_rounded, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
