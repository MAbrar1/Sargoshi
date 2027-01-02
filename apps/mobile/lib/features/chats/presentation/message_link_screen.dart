// @summary Private message link screen at /m/{token}: resolves the token locally, opens the chat with a scroll-to highlight for members, and shows a graceful notice for people without access.
// SG:MSG-30 — message links open with a clear scroll-to highlight and show a graceful screen for people without access.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_message_structure_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_indicators.dart';
import '../application/sg_messaging_providers.dart';
import 'chat_list_widgets.dart';

class SgMessageLinkScreen extends ConsumerStatefulWidget {
  const SgMessageLinkScreen({super.key, required this.token, this.backend});

  final String token;

  /// Test seam. Production resolves through [sgStructureBackendProvider].
  final SgMessageStructureBackend? backend;

  @override
  ConsumerState<SgMessageLinkScreen> createState() =>
      _SgMessageLinkScreenState();
}

enum _LinkState { loading, opening, noAccess, error }

class _SgMessageLinkScreenState extends ConsumerState<SgMessageLinkScreen> {
  _LinkState _state = _LinkState.loading;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    unawaited(_resolve());
  }

  Future<void> _resolve() async {
    setState(() => _state = _LinkState.loading);
    try {
      final backend =
          widget.backend ?? await ref.read(sgStructureBackendProvider.future);
      if (backend == null) {
        if (mounted) setState(() => _state = _LinkState.noAccess);
        return;
      }
      final link = await backend.resolveMessageLink(widget.token);
      if (!mounted) return;
      if (link == null) {
        setState(() => _state = _LinkState.noAccess);
        return;
      }
      setState(() => _state = _LinkState.opening);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _navigated) return;
        _navigated = true;
        // A link to a side-thread reply opens the thread that holds it. SG:MSG-30
        final route = link.threadRootId == null
            ? '/chats/${link.chatId}?msg=${link.messageId}'
            : '/chats/${link.chatId}/thread/${link.threadRootId}';
        Navigator.of(context).pushReplacementNamed(route);
      });
    } on Object {
      if (mounted) setState(() => _state = _LinkState.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    Widget body;
    switch (_state) {
      case _LinkState.loading:
      case _LinkState.opening:
        body = Padding(
          key: const ValueKey('sg-message-link-loading'),
          padding: EdgeInsets.all(SgTokens.space[3]),
          child: Column(
            children: [
              const SgSkeleton(variant: SgSkeletonVariant.listRow),
              SizedBox(height: SgTokens.space[2]),
              SgBidiText(
                l10n.linkOpening,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
              ),
            ],
          ),
        );
      case _LinkState.noAccess:
        body = SgChatStatePanel(
          key: const ValueKey('sg-message-link-no-access'),
          icon: 'link',
          title: l10n.linkNoAccessTitle,
          body: l10n.linkNoAccessBody,
          actionLabel: l10n.linkOpenChats,
          actionKey: const ValueKey('sg-message-link-open-chats'),
          onAction: () => Navigator.of(context).pushReplacementNamed('/chats'),
        );
      case _LinkState.error:
        body = SgChatStatePanel(
          key: const ValueKey('sg-message-link-error'),
          icon: 'link',
          title: l10n.linkLoadError,
          actionLabel: l10n.linkRetry,
          actionKey: const ValueKey('sg-message-link-retry'),
          onAction: () => unawaited(_resolve()),
        );
    }
    return Scaffold(
      key: const ValueKey('sg-message-link-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(
          l10n.linkTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(child: body),
    );
  }
}
