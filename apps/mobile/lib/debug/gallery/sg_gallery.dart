// @summary Debug-only component gallery: every Sargoshi shared component in all themes, LTR and RTL, and 100 to 200% text. Not imported by the release app entry point.
// SG:ENG-08 — debug component gallery showing all components, all 11 themes, both directions and text scale up to 2.0.
import 'package:material_ui/material_ui.dart';

import '../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../core/theme/sg_theme.dart';
import '../../shared/sg_bidi_text.dart';
import '../../shared/sg_buttons.dart';
import '../../shared/sg_chips.dart';
import '../../shared/sg_error_boundary.dart';
import '../../shared/sg_feedback.dart';
import '../../shared/sg_icon.dart';
import '../../shared/sg_identity.dart';
import '../../shared/sg_indicators.dart';
import '../../shared/sg_inputs.dart';
import '../../shared/sg_logo.dart';
import '../../shared/sg_messaging.dart';

/// Interactive debug gallery app. Run with:
/// `flutter run -t lib/debug/gallery/sg_gallery_main.dart` in debug builds only.
class SgGallery extends StatefulWidget {
  const SgGallery({
    super.key,
    this.initialThemeId = 'dusk',
    this.initialAccentId = 'dawn',
    this.initialRtl = false,
    this.initialTextScale = 1,
  });

  final String initialThemeId;
  final String initialAccentId;
  final bool initialRtl;
  final double initialTextScale;

  @override
  State<SgGallery> createState() => _SgGalleryState();
}

class _SgGalleryState extends State<SgGallery> {
  late String _themeId;
  late String _accentId;
  late bool _rtl;
  late double _textScale;

  @override
  void initState() {
    super.initState();
    _themeId = widget.initialThemeId;
    _accentId = widget.initialAccentId;
    _rtl = widget.initialRtl;
    _textScale = widget.initialTextScale;
  }

  void _selectTheme(String themeId) {
    setState(() => _themeId = themeId);
  }

  void _selectDirection(bool rtl) {
    setState(() => _rtl = rtl);
  }

  void _selectScale(double scale) {
    setState(() => _textScale = scale);
  }

  @override
  Widget build(BuildContext context) {
    final resolved = SgThemeData.resolve(
      themeId: _themeId,
      accentId: _accentId,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: resolved.themeData,
      themeAnimationDuration: SgTokens.motion.standard,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(_textScale)),
        child: child ?? const SizedBox.shrink(),
      ),
      home: Directionality(
        textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          key: const ValueKey('sg-gallery-scaffold'),
          backgroundColor: resolved.tokenTheme.bg,
          body: SafeArea(
            child: SingleChildScrollView(
              key: const ValueKey('sg-gallery-scroll'),
              padding: EdgeInsets.all(SgTokens.space[3]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Builder(builder: _galleryToolbar),
                  SizedBox(height: SgTokens.space[3]),
                  const SgGalleryContent(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _galleryToolbar(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final direction = Directionality.of(context);
    return SgCard(
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SgBidiText(
            'Component gallery',
            style: textTheme.titleMedium?.copyWith(
              color: theme.text,
              fontWeight: FontWeight.w600,
            ),
            direction: direction,
          ),
          SizedBox(height: SgTokens.space[0]),
          SgBidiText(
            'Theme (${SgTokens.themes.length})',
            style: textTheme.labelLarge?.copyWith(color: theme.text2),
            direction: direction,
          ),
          SizedBox(height: SgTokens.space[0]),
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[0],
            children: [
              for (final entry in SgTokens.themes.entries)
                SgChip(
                  key: ValueKey('sg-gallery-theme-${entry.key}'),
                  label: entry.value.name,
                  selected: entry.key == _themeId,
                  onSelected: (_) => _selectTheme(entry.key),
                ),
            ],
          ),
          SizedBox(height: SgTokens.space[2]),
          SgSegmentedControl<bool>(
            key: const ValueKey('sg-gallery-direction'),
            options: const [
              SgSegment(value: false, label: 'LTR'),
              SgSegment(value: true, label: 'RTL'),
            ],
            value: _rtl,
            onChanged: _selectDirection,
          ),
          SizedBox(height: SgTokens.space[1]),
          SgSegmentedControl<double>(
            key: const ValueKey('sg-gallery-scale'),
            options: const [
              SgSegment(value: 1.0, label: '100%'),
              SgSegment(value: 1.5, label: '150%'),
              SgSegment(value: 2.0, label: '200%'),
            ],
            value: _textScale,
            onChanged: _selectScale,
          ),
        ],
      ),
    );
  }
}

/// The scrollable gallery content with every component and working demo callbacks.
class SgGalleryContent extends StatefulWidget {
  const SgGalleryContent({super.key});

  @override
  State<SgGalleryContent> createState() => _SgGalleryContentState();
}

class _SgGalleryContentState extends State<SgGalleryContent> {
  String _lastAction = 'ready';
  bool _chipSelected = true;
  String _quality = 'medium';
  bool _togglePreviews = false;
  bool _toggleReceipts = true;
  bool _toggleVault = true;
  double _sliderVolume = 0.4;
  double _sliderQuality = 2;
  bool _checkRemember = false;
  bool _checkWifi = true;
  String _radioTheme = 'dark';
  String _chosenReaction = '❤️';
  int _navIndex = 0;

  void _act(String action) {
    setState(() => _lastAction = action);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: SgTokens.component.bubbleMaxWidth,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SgBidiText(
              'Last action: $_lastAction',
              key: const ValueKey('sg-gallery-last-action'),
              style: textTheme.bodySmall?.copyWith(color: theme.text2),
              direction: Directionality.of(context),
            ),
            _controlsSection(context),
            _chatSection(context),
            _feedbackSection(context),
            SizedBox(height: SgTokens.space[4]),
          ],
        ),
      ),
    );
  }

  Widget _section(BuildContext context, String title, Widget child) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(top: SgTokens.space[4]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SgBidiText(
            title,
            style: textTheme.titleSmall?.copyWith(
              color: theme.text,
              fontWeight: FontWeight.w600,
            ),
            direction: Directionality.of(context),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgCard(padding: EdgeInsets.all(SgTokens.space[3]), child: child),
        ],
      ),
    );
  }

  Widget _gap(double value) => SizedBox(height: value);

  Widget _controlsSection(BuildContext context) {
    return _section(
      context,
      'Controls — CMP-01 to CMP-11',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[1],
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SgPrimaryButton(
                label: 'Save',
                icon: 'paper-plane-tilt',
                onPressed: () => _act('Primary save'),
              ),
              SgPrimaryButton(
                label: 'Add to Vault',
                variant: SgPrimaryButtonVariant.vault,
                icon: 'lock-key',
                onPressed: () => _act('Primary Vault'),
              ),
              SgTonalButton(
                label: 'Retry',
                onPressed: () => _act('Tonal retry'),
              ),
              SgTonalButton(
                label: 'Delete',
                variant: SgTonalButtonVariant.danger,
                onPressed: () => _act('Tonal delete'),
              ),
              SgGhostButton(
                label: 'Cancel',
                onPressed: () => _act('Ghost cancel'),
              ),
              SgIconButton(
                icon: 'magnifying-glass',
                semanticLabel: 'Search',
                onPressed: () => _act('Icon search'),
              ),
              SgIconButton(
                icon: 'microphone',
                variant: SgIconButtonVariant.filled,
                semanticLabel: 'Record',
                onPressed: () => _act('Icon record'),
              ),
              SgIconButton(
                icon: 'microphone',
                variant: SgIconButtonVariant.toggle,
                selected: true,
                semanticLabel: 'Microphone on',
                onPressed: () => _act('Icon toggle'),
              ),
              SgFab(
                semanticLabel: 'Compose',
                onPressed: () => _act('FAB compose'),
              ),
              SgFab(
                icon: 'lock-key',
                variant: SgFabVariant.vault,
                semanticLabel: 'Add to Vault',
                onPressed: () => _act('FAB Vault'),
              ),
              SgFab(label: 'Compose', onPressed: () => _act('FAB extended')),
            ],
          ),
          _gap(SgTokens.space[2]),
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[0],
            children: [
              SgChip(
                label: 'Unread',
                selected: _chipSelected,
                onSelected: (value) => setState(() {
                  _chipSelected = value;
                  _lastAction = 'Chip unread $value';
                }),
              ),
              SgChip(
                label: 'Pinned',
                onSelected: (value) => _act('Chip pinned $value'),
              ),
              SgChip(
                label: 'Assistant',
                variant: SgChipVariant.assist,
                icon: 'sparkle',
                onPressed: () => _act('Chip assistant'),
              ),
              SgChip(
                label: 'Tag',
                variant: SgChipVariant.input,
                onDeleted: () => _act('Chip tag deleted'),
              ),
              SgChip(
                label: 'Suggestion',
                variant: SgChipVariant.suggestion,
                onPressed: () => _act('Chip suggestion'),
              ),
              SgChip(
                label: 'Vault filter',
                selected: true,
                inVault: true,
                onSelected: (value) => _act('Chip Vault $value'),
              ),
            ],
          ),
          _gap(SgTokens.space[2]),
          SgSegmentedControl<String>(
            options: const [
              SgSegment(value: 'low', label: 'Low'),
              SgSegment(value: 'medium', label: 'Medium'),
              SgSegment(value: 'high', label: 'High'),
            ],
            value: _quality,
            onChanged: (value) => setState(() {
              _quality = value;
              _lastAction = 'Quality $value';
            }),
          ),
          _gap(SgTokens.space[2]),
          SgTextField(
            hintText: 'Display name',
            helperText: 'Shown to contacts',
            semanticLabel: 'Display name',
            onChanged: (value) => _act('Name: $value'),
          ),
          _gap(SgTokens.space[1]),
          SgTextField(
            variant: SgTextFieldVariant.search,
            hintText: 'Search messages',
            semanticLabel: 'Search',
            onChanged: (value) => _act('Search: $value'),
          ),
          _gap(SgTokens.space[1]),
          SgTextField(
            variant: SgTextFieldVariant.pin,
            hintText: 'PIN',
            maxLength: 6,
            semanticLabel: 'PIN code',
            onChanged: (value) => _act('PIN digits: ${value.length}'),
          ),
          _gap(SgTokens.space[1]),
          SgTextField(
            variant: SgTextFieldVariant.passphrase,
            hintText: 'Passphrase',
            semanticLabel: 'Passphrase',
            visibilityToggleLabel: 'Show password',
            onChanged: (value) => _act('Passphrase length: ${value.length}'),
          ),
          _gap(SgTokens.space[1]),
          SgTextField(
            hintText: 'Email',
            errorText: 'Enter a valid email',
            semanticLabel: 'Email',
            onChanged: (value) => _act('Email: $value'),
          ),
          _gap(SgTokens.space[2]),
          SgToggle(
            value: _togglePreviews,
            explanation: 'Show previews in chats',
            onChanged: (value) => setState(() {
              _togglePreviews = value;
              _lastAction = 'Previews $value';
            }),
          ),
          _gap(SgTokens.space[1]),
          SgToggle(
            value: _toggleReceipts,
            explanation: 'Send read receipts',
            onChanged: (value) => setState(() {
              _toggleReceipts = value;
              _lastAction = 'Read receipts $value';
            }),
          ),
          _gap(SgTokens.space[1]),
          SgToggle(
            value: _toggleVault,
            variant: SgToggleVariant.vault,
            explanation: 'Lock this chat',
            onChanged: (value) => setState(() {
              _toggleVault = value;
              _lastAction = 'Vault lock $value';
            }),
          ),
          _gap(SgTokens.space[2]),
          SgSlider(
            value: _sliderVolume,
            semanticLabel: 'Volume',
            valueLabel: _sliderVolume.toStringAsFixed(1),
            onChanged: (value) => setState(() {
              _sliderVolume = value;
              _lastAction = 'Volume ${value.toStringAsFixed(2)}';
            }),
          ),
          _gap(SgTokens.space[1]),
          SgSlider(
            value: _sliderQuality,
            max: 4,
            divisions: 4,
            variant: SgSliderVariant.stepped,
            semanticLabel: 'Quality',
            onChanged: (value) => setState(() {
              _sliderQuality = value;
              _lastAction = 'Slider quality ${value.round()}';
            }),
          ),
          _gap(SgTokens.space[2]),
          SgCheckbox(
            value: _checkRemember,
            label: 'Remember me',
            onChanged: (value) => setState(() {
              _checkRemember = value;
              _lastAction = 'Remember me $value';
            }),
          ),
          _gap(SgTokens.space[1]),
          SgCheckbox(
            value: _checkWifi,
            label: 'Back up over Wi-Fi only',
            onChanged: (value) => setState(() {
              _checkWifi = value;
              _lastAction = 'Wi-Fi backup $value';
            }),
          ),
          _gap(SgTokens.space[1]),
          SgRadio<String>(
            value: 'light',
            groupValue: _radioTheme,
            label: 'Light theme',
            onChanged: (value) => setState(() {
              _radioTheme = value;
              _lastAction = 'Theme radio $value';
            }),
          ),
          _gap(SgTokens.space[1]),
          SgRadio<String>(
            value: 'dark',
            groupValue: _radioTheme,
            label: 'Dark theme',
            onChanged: (value) => setState(() {
              _radioTheme = value;
              _lastAction = 'Theme radio $value';
            }),
          ),
        ],
      ),
    );
  }

  Widget _chatSection(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final destinations = [
      SgNavigationDestination(icon: 'chat-circle-dots', label: 'Chats'),
      SgNavigationDestination(icon: 'aperture', label: 'Moments'),
      SgNavigationDestination(icon: 'phone', label: 'Calls'),
      SgNavigationDestination(icon: 'user-circle', label: 'You'),
    ];
    return _section(
      context,
      'Identity and chat — CMP-12 to CMP-22',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[1],
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final size in SgTokens.component.avatarSizes)
                SgAvatar(name: 'Sara Ali', size: size),
              SgAvatar(
                name: 'Sara Ali',
                size: SgTokens.component.avatarSizes.last,
                shape: SgAvatarShape.roundedSquare,
              ),
            ],
          ),
          _gap(SgTokens.space[2]),
          Wrap(
            spacing: SgTokens.space[2],
            runSpacing: SgTokens.space[1],
            crossAxisAlignment: WrapCrossAlignment.center,
            children: const [
              SgBadge(count: 3),
              SgBadge(count: 120, maxCount: 99),
              SgBadge(variant: SgBadgeVariant.dot, semanticLabel: 'Unread'),
            ],
          ),
          _gap(SgTokens.space[2]),
          SgListTile(
            title: 'Chats',
            leadingIcon: 'chat-circle-dots',
            trailing: const SgBadge(count: 3),
            onTap: () => _act('Tile chats'),
          ),
          SgListTile(
            title: 'Sara Ali',
            subtitle: 'Sent the photos',
            variant: SgListTileVariant.twoLine,
            leading: SgAvatar(name: 'Sara Ali', size: 38),
            trailing: const SgBadge(count: 2),
            onTap: () => _act('Tile chat'),
          ),
          SgListTile(
            title: 'Backup ready',
            subtitle: 'Last checked 10:42',
            supportingText: 'Tap to see details',
            variant: SgListTileVariant.threeLine,
            leadingIcon: 'cloud-check',
            trailing: const SgBadge(count: 1),
            onTap: () => _act('Tile backup'),
          ),
          _gap(SgTokens.space[2]),
          SgCard(
            padding: EdgeInsets.all(SgTokens.space[3]),
            onTap: () => _act('Surface card'),
            child: SgBidiText(
              'Backup is ready',
              style: textTheme.bodyMedium,
              direction: Directionality.of(context),
            ),
          ),
          _gap(SgTokens.space[1]),
          SgCard(
            variant: SgCardVariant.outlined,
            padding: EdgeInsets.all(SgTokens.space[3]),
            child: SgBidiText(
              'Outlined card',
              style: textTheme.bodyMedium,
              direction: Directionality.of(context),
            ),
          ),
          _gap(SgTokens.space[1]),
          SgCard(
            variant: SgCardVariant.alert,
            severity: SgCardSeverity.warning,
            padding: EdgeInsets.all(SgTokens.space[3]),
            child: SgBidiText(
              'Check this device',
              style: textTheme.bodyMedium,
              direction: Directionality.of(context),
            ),
          ),
          _gap(SgTokens.space[3]),
          SgChatBubble(
            kind: SgChatBubbleKind.incoming,
            text: 'Hello there',
            time: '10:42',
          ),
          _gap(SgTokens.space[1]),
          SgChatBubble(
            kind: SgChatBubbleKind.outgoing,
            text: 'Hello back',
            time: '10:43',
          ),
          _gap(SgTokens.space[1]),
          SgChatBubble(
            kind: SgChatBubbleKind.whisper,
            text: 'Only for a moment',
            time: '10:44',
            whisperLabel: 'Whisper',
          ),
          _gap(SgTokens.space[1]),
          SgChatBubble(
            kind: SgChatBubbleKind.system,
            text: 'Messages are end-to-end encrypted',
            time: '10:45',
          ),
          _gap(SgTokens.space[2]),
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[1],
            children: const [
              SgRuleBadge(icon: 'shield-check', label: 'Visible to both sides'),
              SgRuleBadge(icon: 'eye-slash', label: 'Disappears after reading'),
            ],
          ),
          _gap(SgTokens.space[2]),
          SgReactionBar(
            emojis: const ['👍', '❤️', '😂', '😮'],
            chosenEmoji: _chosenReaction,
            onReact: (emoji) => _act('React $emoji'),
            onChoose: (emoji) => setState(() {
              _chosenReaction = emoji;
              _lastAction = 'Chose $emoji';
            }),
          ),
          _gap(SgTokens.space[1]),
          SgReactionBar(
            variant: SgReactionBarVariant.full,
            emojis: const ['👍', '❤️', '😂', '😮', '😢'],
            chosenEmoji: _chosenReaction,
            onReact: (emoji) => _act('Full react $emoji'),
          ),
          _gap(SgTokens.space[3]),
          SgComposer(
            hintText: 'Write a message',
            sendLabel: 'Send message',
            attachLabel: 'Attach a file',
            onAttach: () => _act('Attach'),
            onSend: (text) => _act('Send: $text'),
            quickActions: [
              SgComposerQuickAction(
                id: 'attach',
                icon: 'paperclip',
                semanticLabel: 'Attach',
                onPressed: () => _act('Quick attach'),
              ),
              SgComposerQuickAction(
                id: 'camera',
                icon: 'camera',
                semanticLabel: 'Camera',
                onPressed: () => _act('Quick camera'),
              ),
              SgComposerQuickAction(
                id: 'photos',
                icon: 'image',
                semanticLabel: 'Photos',
                onPressed: () => _act('Quick photos'),
              ),
            ],
            onQuickActionsReordered: (actions) =>
                _act('Quick order ${actions.map((a) => a.id).join(',')}'),
          ),
          _gap(SgTokens.space[1]),
          SgComposer(
            variant: SgComposerVariant.voice,
            hintText: 'Hold to record',
            sendLabel: 'Send voice note',
            recordLabel: 'Record voice note',
            recording: false,
            onRecord: () => _act('Record voice'),
            onSend: (text) => _act('Send voice: $text'),
          ),
          _gap(SgTokens.space[1]),
          SgComposer(
            variant: SgComposerVariant.edit,
            hintText: 'Edit message',
            sendLabel: 'Save edit',
            contextLabel: 'Editing',
            contextText: 'Original message',
            cancelLabel: 'Cancel edit',
            onCancel: () => _act('Cancel edit'),
            onSend: (text) => _act('Save edit: $text'),
          ),
          _gap(SgTokens.space[1]),
          SgComposer(
            variant: SgComposerVariant.reply,
            hintText: 'Reply',
            sendLabel: 'Send reply',
            contextLabel: 'Replying to',
            contextText: 'Original message',
            cancelLabel: 'Cancel reply',
            onCancel: () => _act('Cancel reply'),
            onSend: (text) => _act('Send reply: $text'),
          ),
          _gap(SgTokens.space[3]),
          SgTopAppBar(
            title: 'Chats',
            subtitle: '12 unread',
            leadingAction: SgTopBarAction(
              icon: 'chat-circle-dots',
              semanticLabel: 'Menu',
              onPressed: () => _act('Top bar menu'),
            ),
            actions: [
              SgTopBarAction(
                icon: 'magnifying-glass',
                semanticLabel: 'Search',
                onPressed: () => _act('Top bar search'),
              ),
              SgTopBarAction(
                icon: 'gear',
                semanticLabel: 'Settings',
                onPressed: () => _act('Top bar settings'),
              ),
            ],
          ),
          _gap(SgTokens.space[1]),
          SgTopAppBar(
            variant: SgTopAppBarVariant.large,
            title: 'Moments',
            leadingAction: SgTopBarAction(
              icon: 'aperture',
              semanticLabel: 'Moments',
              onPressed: () => _act('Large bar'),
            ),
          ),
          _gap(SgTokens.space[1]),
          SgTopAppBar(
            variant: SgTopAppBarVariant.vault,
            title: 'Vault',
            subtitle: 'Private',
            actions: [
              SgTopBarAction(
                icon: 'lock-key',
                semanticLabel: 'Lock Vault',
                onPressed: () => _act('Lock Vault'),
              ),
            ],
          ),
          _gap(SgTokens.space[1]),
          SgTopAppBar(
            variant: SgTopAppBarVariant.search,
            searchHintText: 'Search messages',
            searchSemanticLabel: 'Search messages',
            onSearchChanged: (value) => _act('Search messages: $value'),
          ),
          _gap(SgTokens.space[3]),
          SgBottomNavigation(
            destinations: destinations,
            currentIndex: _navIndex,
            onSelected: (index) => setState(() {
              _navIndex = index;
              _lastAction = 'Bottom nav $index';
            }),
          ),
          _gap(SgTokens.space[2]),
          Wrap(
            spacing: SgTokens.space[2],
            runSpacing: SgTokens.space[1],
            crossAxisAlignment: WrapCrossAlignment.start,
            children: [
              SgNavigationRail(
                destinations: destinations,
                currentIndex: _navIndex,
                onSelected: (index) => setState(() {
                  _navIndex = index;
                  _lastAction = 'Rail nav $index';
                }),
              ),
              SgNavigationRail(
                destinations: destinations,
                currentIndex: _navIndex,
                expanded: true,
                onSelected: (index) => setState(() {
                  _navIndex = index;
                  _lastAction = 'Expanded rail nav $index';
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _feedbackSection(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final direction = Directionality.of(context);
    return _section(
      context,
      'Feedback and indicators — CMP-23 to CMP-32, CMP-43',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SgBottomSheet(
            variant: SgBottomSheetVariant.standard,
            title: 'Move to Vault',
            closeLabel: 'Close',
            onClose: () => _act('Close sheet'),
            child: SgBidiText(
              'Choose a private folder for this chat.',
              style: textTheme.bodyMedium,
              direction: direction,
            ),
          ),
          _gap(SgTokens.space[2]),
          SgDialog(
            title: 'Delete this chat?',
            message: 'Messages in this chat will be removed from this device.',
            confirmLabel: 'Delete',
            cancelLabel: 'Cancel',
            onConfirm: () => _act('Dialog confirm'),
            onCancel: () => _act('Dialog cancel'),
          ),
          _gap(SgTokens.space[2]),
          SgSnackbar(
            message: 'Message deleted',
            undoLabel: 'Undo',
            onUndo: () => _act('Snackbar undo'),
          ),
          _gap(SgTokens.space[2]),
          SgBanner(
            message: 'Info banner stays until you act on it.',
            actionLabel: 'See options',
            onAction: () => _act('Info banner action'),
          ),
          _gap(SgTokens.space[1]),
          SgBanner(
            variant: SgBannerVariant.warning,
            message:
                'Backup is older than 7 days. Back up now to keep chats safe.',
            actionLabel: 'Back up now',
            onAction: () => _act('Warning banner action'),
          ),
          _gap(SgTokens.space[2]),
          for (final level in SgAlertLevel.values) ...[
            SgAlertCard(
              level: level,
              title: 'Alert ${level.name}',
              message: 'Action text for ${level.name}',
              actionLabel: 'Open',
              onAction: () => _act('Alert ${level.name}'),
            ),
            _gap(SgTokens.space[1]),
          ],
          SgAlertCard(
            level: SgAlertLevel.critical,
            title: 'Wrong PIN',
            message: 'Try again later or reset from your recovery kit.',
            tall: true,
          ),
          _gap(SgTokens.space[2]),
          Center(
            child: SgPinPad(
              backspaceLabel: 'Delete digit',
              biometricLabel: 'Use fingerprint',
              onDigit: (digit) => _act('PIN digit $digit'),
              onBackspace: () => _act('PIN backspace'),
              onBiometric: () => _act('PIN biometric'),
            ),
          ),
          _gap(SgTokens.space[2]),
          Wrap(
            spacing: SgTokens.space[3],
            runSpacing: SgTokens.space[2],
            alignment: WrapAlignment.center,
            children: [
              SgStatRing(value: 0.72, label: 'Storage', valueLabel: '72%'),
              SgStatRing(
                value: 0.3,
                label: 'Readiness',
                valueLabel: '30%',
                size: SgTokens.component.statRingSmall,
                strokeWidth: SgTokens.component.statRingStrokeMin,
              ),
            ],
          ),
          _gap(SgTokens.space[2]),
          SgProgress(value: 0.6, semanticLabel: 'Linear progress'),
          _gap(SgTokens.space[2]),
          Center(
            child: SgProgress(
              value: 0.5,
              variant: SgProgressVariant.ring,
              thickness: SgTokens.component.progressThick,
              semanticLabel: 'Ring progress',
            ),
          ),
          _gap(SgTokens.space[2]),
          SgProgress(
            value: 0.35,
            variant: SgProgressVariant.segmented,
            semanticLabel: 'Segmented progress',
          ),
          _gap(SgTokens.space[3]),
          const SgSkeleton(animate: false),
          _gap(SgTokens.space[1]),
          const SizedBox(
            width: 96,
            child: SgSkeleton(
              variant: SgSkeletonVariant.gridCell,
              animate: false,
            ),
          ),
          _gap(SgTokens.space[1]),
          const SgSkeleton(variant: SgSkeletonVariant.card, animate: false),
          _gap(SgTokens.space[3]),
          SgEmptyState(
            variant: SgEmptyStateVariant.chat,
            title: 'No chats yet',
            message: 'Start a private chat with someone you trust.',
            actionLabel: 'Start a chat',
            onAction: () => _act('Empty chat action'),
          ),
          _gap(SgTokens.space[2]),
          SgEmptyState(
            variant: SgEmptyStateVariant.vault,
            title: 'Vault is empty',
            message: 'Lock photos and files in your private Vault.',
          ),
          _gap(SgTokens.space[2]),
          SgEmptyState(
            variant: SgEmptyStateVariant.backup,
            title: 'No backup yet',
            message: 'Back up your chats to restore them on a new phone.',
            actionLabel: 'Back up now',
            onAction: () => _act('Empty backup action'),
          ),
          _gap(SgTokens.space[3]),
          SgErrorBoundaryCard(
            title: 'Something went wrong',
            message: 'This part could not load. Your other data is safe.',
            retryLabel: 'Retry',
            reportLabel: 'Report',
            onRetry: () => _act('Error card retry'),
            onReport: () => _act('Error card report'),
          ),
          _gap(SgTokens.space[2]),
          SgErrorBoundaryCard(
            variant: SgErrorCardVariant.fullScreen,
            title: 'Something went wrong',
            message: 'This screen could not load. Your data is safe.',
            retryLabel: 'Retry',
            reportLabel: 'Report',
            onRetry: () => _act('Full screen retry'),
            onReport: () => _act('Full screen report'),
          ),
          _gap(SgTokens.space[3]),
          Wrap(
            spacing: SgTokens.space[2],
            runSpacing: SgTokens.space[2],
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SgLogo(size: SgTokens.space[7]),
              const SgLogo(size: 24),
              SgIcon('chat-circle-dots', size: SgTokens.space[5]),
              SgIcon('chat-circle-dots', size: SgTokens.space[5], active: true),
              SgIcon(
                'chat-circle-dots',
                size: SgTokens.component.emptyIconDefault,
                style: SgIconStyle.duotone,
              ),
              SgBidiText(
                'Sara Ali sent 3 messages at 10:42',
                style: textTheme.bodyMedium,
                direction: direction,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
