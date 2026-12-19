// @summary SgPaneScaffold: adaptive list, detail and info panes for all five window classes, foldable postures and compact navigation.
// SG:ENG-06 — pane count, rail/bottom navigation, readable width and tabletop/book posture come from window class and hinge data.
// SG:NET-01 — lite profile isolates the list pane repaint for the fast list path.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/sg_theme.dart';
import 'sg_lite_ui.dart';
import 'sg_posture.dart';
import 'sg_window_class.dart';

enum SgPaneKind { list, detail, info }

enum SgPaneLayoutMode { single, twoPane, threePane, tabletopSplit }

class SgPaneScaffold extends ConsumerWidget {
  const SgPaneScaffold({
    super.key,
    required this.list,
    this.detail,
    this.info,
    this.selected = SgPaneKind.list,
    this.navigation,
  });

  final Widget list;
  final Widget? detail;
  final Widget? info;
  final SgPaneKind selected;
  final Widget? navigation;

  static SgPaneLayoutMode resolveLayout({
    required SgWindowClass windowClass,
    required SgFoldPosture posture,
    required bool hasDetail,
    required bool hasInfo,
    required double textScale,
  }) {
    // Blueprint 6.6: at 200% text the layout reflows to one column.
    if (textScale >= 2.0) return SgPaneLayoutMode.single;
    if (windowClass == SgWindowClass.compact) return SgPaneLayoutMode.single;
    if (!hasDetail) return SgPaneLayoutMode.single;
    if (posture == SgFoldPosture.tabletop) {
      return SgPaneLayoutMode.tabletopSplit;
    }
    if (windowClass == SgWindowClass.expanded ||
        windowClass == SgWindowClass.large ||
        windowClass == SgWindowClass.extraLarge) {
      return hasInfo ? SgPaneLayoutMode.threePane : SgPaneLayoutMode.twoPane;
    }
    return SgPaneLayoutMode.twoPane;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final windowClass = windowClassForWidth(size.width);
    final posture = detectFoldPosture(
      size: size,
      displayFeatures: media.displayFeatures,
    );
    final textScale = media.textScaler.scale(100) / 100;
    final theme = SgTheme.of(context);
    final profile = ref.watch(sgLiteUiProfileProvider);
    final spec = SgAdaptiveSpec.of(windowClass);
    final hasDetail = detail != null;
    final hasInfo = info != null;
    final layout = resolveLayout(
      windowClass: windowClass,
      posture: posture,
      hasDetail: hasDetail,
      hasInfo: hasInfo,
      textScale: textScale,
    );

    Widget content;
    switch (layout) {
      case SgPaneLayoutMode.single:
        final active = switch (selected) {
          SgPaneKind.detail when hasDetail => detail!,
          SgPaneKind.info when hasInfo => info!,
          _ => list,
        };
        final activeKey = switch (selected) {
          SgPaneKind.detail when hasDetail => const Key('sg-pane-detail'),
          SgPaneKind.info when hasInfo => const Key('sg-pane-info'),
          _ => const Key('sg-pane-list'),
        };
        content = _pane(
          key: activeKey,
          color: theme.bg,
          line: theme.line,
          child: active,
          fastRepaint: profile.fastListPath,
        );
      case SgPaneLayoutMode.twoPane:
        content = Row(
          children: [
            SizedBox(
              width: spec.listPaneWidth ?? SgAdaptiveSpec.list,
              child: _pane(
                key: const Key('sg-pane-list'),
                color: theme.s1,
                line: theme.line,
                child: list,
                fastRepaint: profile.fastListPath,
              ),
            ),
            Expanded(
              child: _readableDetail(
                maxWidth: spec.maxContentWidth,
                child: _pane(
                  key: const Key('sg-pane-detail'),
                  color: theme.bg,
                  line: theme.line,
                  startDivider: true,
                  child: detail!,
                ),
              ),
            ),
          ],
        );
      case SgPaneLayoutMode.threePane:
        content = Row(
          children: [
            SizedBox(
              width: spec.listPaneWidth ?? SgAdaptiveSpec.list,
              child: _pane(
                key: const Key('sg-pane-list'),
                color: theme.s1,
                line: theme.line,
                child: list,
                fastRepaint: profile.fastListPath,
              ),
            ),
            Expanded(
              child: _readableDetail(
                maxWidth: spec.maxContentWidth,
                child: _pane(
                  key: const Key('sg-pane-detail'),
                  color: theme.bg,
                  line: theme.line,
                  startDivider: true,
                  child: detail!,
                ),
              ),
            ),
            if (hasInfo)
              SizedBox(
                width: spec.infoPaneWidth ?? SgAdaptiveSpec.inspector,
                child: _pane(
                  key: const Key('sg-pane-info'),
                  color: theme.s1,
                  line: theme.line,
                  startDivider: true,
                  child: info!,
                ),
              ),
          ],
        );
      case SgPaneLayoutMode.tabletopSplit:
        content = Column(
          children: [
            Expanded(
              flex: 3,
              child: _pane(
                key: const Key('sg-pane-detail'),
                color: theme.bg,
                line: theme.line,
                child: detail!,
              ),
            ),
            Expanded(
              flex: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: theme.line)),
                ),
                child: _pane(
                  key: const Key('sg-pane-list'),
                  color: theme.s1,
                  line: theme.line,
                  child: list,
                  fastRepaint: profile.fastListPath,
                ),
              ),
            ),
          ],
        );
    }

    final useBottomBar = spec.navigation == SgNavigationStyle.bottomBar;
    if (useBottomBar) {
      return Scaffold(
        key: const Key('sg-pane-scaffold'),
        backgroundColor: theme.bg,
        body: SafeArea(bottom: navigation == null, child: content),
        bottomNavigationBar: navigation,
      );
    }
    return Scaffold(
      key: const Key('sg-pane-scaffold'),
      backgroundColor: theme.bg,
      body: SafeArea(
        child: Row(
          children: [
            if (navigation != null)
              SizedBox(
                width: spec.railWidth ?? SgAdaptiveSpec.rail,
                child: DecoratedBox(
                  key: const Key('sg-nav-rail'),
                  decoration: BoxDecoration(
                    color: theme.s1,
                    border: BorderDirectional(
                      end: BorderSide(color: theme.line),
                    ),
                  ),
                  child: navigation,
                ),
              ),
            Expanded(child: content),
          ],
        ),
      ),
    );
  }

  Widget _readableDetail({required double? maxWidth, required Widget child}) {
    if (maxWidth == null) return child;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: child,
        ),
      ),
    );
  }

  Widget _pane({
    required Key key,
    required Color color,
    required Color line,
    required Widget child,
    bool startDivider = false,
    bool fastRepaint = false,
  }) {
    final body = fastRepaint ? RepaintBoundary(child: child) : child;
    return Container(
      key: key,
      decoration: BoxDecoration(
        color: color,
        border: startDivider
            ? BorderDirectional(start: BorderSide(color: line))
            : null,
      ),
      child: body,
    );
  }
}
