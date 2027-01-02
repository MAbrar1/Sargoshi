// @summary Reusable audience picker CMP-41: Lists and People tabs, 56-high multi-select rows and Done, shared by the status picker and audience list members.
// SG:CMP-41 — audience picker sheet with Lists and People tabs, multi-select and Done.
// SG:ORG-16 — named audience lists reused by Status, Moments, Broadcast, last seen and calls.
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_spaces_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_pressable.dart';
import 'spaces_widgets.dart';

/// Opens the reusable audience picker and returns the selection, or null when
/// dismissed without Done. SG:CMP-41
Future<SgAudienceSelection?> showSgAudiencePicker(
  BuildContext context, {
  required List<SgAudienceList> lists,
  required List<String> people,
  SgAudienceSelection initial = const SgAudienceSelection(),
  bool enableLists = true,
}) {
  return showSgBottomSheet<SgAudienceSelection>(
    context,
    builder: (_) => SgAudiencePickerSheet(
      lists: lists,
      people: people,
      initial: initial,
      enableLists: enableLists,
    ),
  );
}

enum _SgAudienceTab { lists, people }

class SgAudiencePickerSheet extends StatefulWidget {
  const SgAudiencePickerSheet({
    super.key,
    required this.lists,
    required this.people,
    required this.initial,
    this.enableLists = true,
  });

  final List<SgAudienceList> lists;
  final List<String> people;
  final SgAudienceSelection initial;
  final bool enableLists;

  @override
  State<SgAudiencePickerSheet> createState() => _SgAudiencePickerSheetState();
}

class _SgAudiencePickerSheetState extends State<SgAudiencePickerSheet> {
  late Set<String> _listIds = Set<String>.of(widget.initial.listIds);
  late Set<String> _people = Set<String>.of(widget.initial.people);
  _SgAudienceTab _tab = _SgAudienceTab.lists;

  void _toggleList(String id) {
    setState(() {
      if (!_listIds.remove(id)) _listIds.add(id);
    });
  }

  void _togglePerson(String username) {
    setState(() {
      if (!_people.remove(username)) _people.add(username);
    });
  }

  void _clear() {
    setState(() {
      _listIds = <String>{};
      _people = <String>{};
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final showTabs = widget.enableLists;
    final activeTab = showTabs ? _tab : _SgAudienceTab.people;
    return SgBottomSheet(
      key: const ValueKey('sg-audience-picker'),
      title: l10n.audiencePickerTitle,
      onClose: () => Navigator.of(context).pop(),
      closeLabel: l10n.spaceCancel,
      semanticLabel: l10n.audiencePickerTitle,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(SgTokens.space[3]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showTabs) ...<Widget>[
              SgSegmentedControl<_SgAudienceTab>(
                key: const ValueKey('sg-audience-picker-tabs'),
                semanticLabel: l10n.audiencePickerTitle,
                value: _tab,
                onChanged: (value) => setState(() {
                  _tab = value;
                }),
                options: <SgSegment<_SgAudienceTab>>[
                  SgSegment<_SgAudienceTab>(
                    value: _SgAudienceTab.lists,
                    label: l10n.audiencePickerLists,
                  ),
                  SgSegment<_SgAudienceTab>(
                    value: _SgAudienceTab.people,
                    label: l10n.audiencePickerPeople,
                  ),
                ],
              ),
              SizedBox(height: SgTokens.space[2]),
            ],
            if (activeTab == _SgAudienceTab.lists)
              if (widget.lists.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: SgTokens.space[4]),
                  child: SgBidiText(
                    l10n.audiencePickerListsEmpty,
                    key: const ValueKey('sg-audience-picker-lists-empty'),
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: theme.text2),
                    direction: Directionality.of(context),
                  ),
                )
              else
                for (final list in widget.lists)
                  _PickerRow(
                    key: ValueKey('sg-audience-picker-list-${list.id}'),
                    label: list.name,
                    subtitle: l10n.audienceMembersCount(list.members.length),
                    leading: SgSpaceColorDot(colorId: list.color, size: 16),
                    selected: _listIds.contains(list.id),
                    onTap: () => _toggleList(list.id),
                  )
            else if (widget.people.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: SgTokens.space[4]),
                child: SgBidiText(
                  l10n.audiencePickerPeopleEmpty,
                  key: const ValueKey('sg-audience-picker-people-empty'),
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: theme.text2),
                  direction: Directionality.of(context),
                ),
              )
            else
              for (final username in widget.people)
                _PickerRow(
                  key: ValueKey('sg-audience-picker-person-$username'),
                  label: username,
                  leading: SgIcon(
                    'user-circle',
                    size: SgTokens.space[5],
                    color: theme.accentFill,
                  ),
                  selected: _people.contains(username),
                  onTap: () => _togglePerson(username),
                ),
            SizedBox(height: SgTokens.space[3]),
            Row(
              children: [
                Expanded(
                  child: SgGhostButton(
                    key: const ValueKey('sg-audience-picker-clear'),
                    label: l10n.audiencePickerClear,
                    onPressed: _clear,
                  ),
                ),
                SizedBox(width: SgTokens.space[2]),
                Expanded(
                  child: SgPrimaryButton(
                    key: const ValueKey('sg-audience-picker-done'),
                    label: l10n.audiencePickerDone,
                    icon: 'seal-check',
                    onPressed: () => Navigator.of(context).pop(
                      SgAudienceSelection(listIds: _listIds, people: _people),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    super.key,
    required this.label,
    this.subtitle,
    required this.leading,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String? subtitle;
  final Widget leading;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: SgTokens.space[1]),
      child: SgPressable(
        onTap: onTap,
        minHeight: SgTokens.target.comfortable,
        semanticLabel: label,
        semanticChecked: selected,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        builder: (context, state) => Container(
          constraints: BoxConstraints(
            minHeight: SgTokens.target.comfortable,
          ),
          decoration: BoxDecoration(
            color: state == SgPressableState.pressed ? theme.s2 : theme.s1,
            borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
            border: Border.all(color: theme.line),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: SgTokens.space[2],
            vertical: SgTokens.space[1],
          ),
          child: Row(
            children: [
              leading,
              SizedBox(width: SgTokens.space[2]),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SgBidiText(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: theme.text),
                      direction: Directionality.of(context),
                    ),
                    if (subtitle != null)
                      SgBidiText(
                        subtitle!,
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: theme.text2),
                        direction: Directionality.of(context),
                      ),
                  ],
                ),
              ),
              SgIcon(
                selected ? 'seal-check' : 'circle-dashed',
                size: SgTokens.space[5],
                color: selected ? theme.accentFill : theme.text2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
