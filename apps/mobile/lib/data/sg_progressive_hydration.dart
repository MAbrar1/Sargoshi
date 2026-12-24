// @summary Progressive chat-list hydration PRF-03: reads chats in small pages from the encrypted database after the cached shell paints and emits each page as soon as it is ready.
// SG:PRF-03 — the chat list hydrates progressively in pages instead of blocking the first frame.
import 'sg_database.dart';
import 'sg_database_runtime.dart';

/// Default page size for progressive chat-list hydration.
const int sgChatHydrationPageSize = 20;

/// Reads chats in pages ordered by last update, newest first.
class SgProgressiveChatHydrator {
  SgProgressiveChatHydrator({
    required this.runtime,
    this.pageSize = sgChatHydrationPageSize,
  }) : assert(pageSize > 0);

  final SgDatabaseRuntime runtime;
  final int pageSize;

  /// Emits successive non-empty pages. The first page arrives as soon as the
  /// runtime is ready; later pages continue without blocking the UI.
  Stream<List<Chat>> hydrate() async* {
    final db = await runtime.database();
    var offset = 0;
    while (true) {
      final page = await db.chatsPage(limit: pageSize, offset: offset);
      if (page.isEmpty) return;
      yield page;
      if (page.length < pageSize) return;
      offset += page.length;
    }
  }
}
