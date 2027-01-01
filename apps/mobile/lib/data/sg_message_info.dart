// @summary Message info models for P07A-S05 (MSG-13, SCR-033): per-member delivery and read times, a compact timeline and the 50 member list limit above which only counts show.
// SG:MSG-13 — message info lists a compact timeline and per-person times for groups up to 50 members and degrades to counts above 50.
// SG:SCR-033 — sheet model for delivery and read details.
import 'sg_conversation_signals.dart' show SgReceiptLabel;

/// Groups with more members than this show counts only, with no per-person
/// list. SG:MSG-13
const int sgMessageInfoMemberLimit = 50;

/// One member delivery and read record for a message. SG:MSG-13
class SgMemberReceipt {
  const SgMemberReceipt({
    required this.memberId,
    this.deliveredAtMs,
    this.readAtMs,
  });

  final String memberId;
  final int? deliveredAtMs;
  final int? readAtMs;
}

/// One row of the compact message info timeline. SG:MSG-13 SCR-033
class SgInfoEvent {
  const SgInfoEvent({required this.label, required this.atMs});
  final SgReceiptLabel label;
  final int atMs;
}

/// Delivery and read details for one outgoing message. SG:MSG-13
class SgMessageInfo {
  const SgMessageInfo({
    required this.messageId,
    required this.sentAtMs,
    required this.deliveredAtMs,
    required this.readAtMs,
    required this.totalMembers,
    required this.deliveredCount,
    required this.readCount,
    required this.listVisible,
    required this.members,
    required this.timeline,
  });

  final String messageId;
  final int sentAtMs;
  final int? deliveredAtMs;
  final int? readAtMs;
  final int totalMembers;
  final int deliveredCount;
  final int readCount;

  /// True when the per-person list is shown (50 members or fewer). SG:MSG-13
  final bool listVisible;
  final List<SgMemberReceipt> members;
  final List<SgInfoEvent> timeline;

  bool get isEmpty => totalMembers == 0 && deliveredCount == 0 && readCount == 0;

  static SgMessageInfo empty(String messageId) => SgMessageInfo(
    messageId: messageId,
    sentAtMs: 0,
    deliveredAtMs: null,
    readAtMs: null,
    totalMembers: 0,
    deliveredCount: 0,
    readCount: 0,
    listVisible: true,
    members: const <SgMemberReceipt>[],
    timeline: const <SgInfoEvent>[],
  );
}

/// True when the member list must degrade to counts. SG:MSG-13
bool sgMessageInfoCountsOnly(int totalMembers) =>
    totalMembers > sgMessageInfoMemberLimit;

/// Builds message info from the stored timeline stamps and per-member
/// receipts. Above 50 members the list is hidden and counts remain. SG:MSG-13
SgMessageInfo sgBuildMessageInfo({
  required String messageId,
  required int sentAtMs,
  int? deliveredAtMs,
  int? readAtMs,
  required List<SgMemberReceipt> members,
  required int totalMembers,
}) {
  final sorted = List<SgMemberReceipt>.of(members)
    ..sort((a, b) => a.memberId.compareTo(b.memberId));
  final listVisible = !sgMessageInfoCountsOnly(totalMembers);
  var deliveredCount = 0;
  var readCount = 0;
  int? firstDelivered;
  int? firstRead;
  for (final member in sorted) {
    final delivered = member.deliveredAtMs;
    if (delivered != null) {
      deliveredCount++;
      if (firstDelivered == null || delivered < firstDelivered) {
        firstDelivered = delivered;
      }
    }
    final read = member.readAtMs;
    if (read != null) {
      readCount++;
      if (firstRead == null || read < firstRead) firstRead = read;
    }
  }
  if (sorted.isEmpty) {
    if (deliveredAtMs != null) deliveredCount = 1;
    if (readAtMs != null) readCount = 1;
  }
  final timeline = <SgInfoEvent>[
    if (sentAtMs > 0) SgInfoEvent(label: SgReceiptLabel.sent, atMs: sentAtMs),
  ];
  int? earliest(int? a, int? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a < b ? a : b;
  }

  final firstDeliveredAt = earliest(firstDelivered, deliveredAtMs);
  if (firstDeliveredAt != null && firstDeliveredAt >= sentAtMs) {
    timeline.add(
      SgInfoEvent(label: SgReceiptLabel.delivered, atMs: firstDeliveredAt),
    );
  }
  final firstReadAt = earliest(firstRead, readAtMs);
  if (firstReadAt != null && firstReadAt >= sentAtMs) {
    timeline.add(SgInfoEvent(label: SgReceiptLabel.read, atMs: firstReadAt));
  }
  return SgMessageInfo(
    messageId: messageId,
    sentAtMs: sentAtMs,
    deliveredAtMs: deliveredAtMs,
    readAtMs: readAtMs,
    totalMembers: totalMembers,
    deliveredCount: deliveredCount,
    readCount: readCount,
    listVisible: listVisible,
    members: listVisible
        ? List<SgMemberReceipt>.unmodifiable(sorted)
        : const <SgMemberReceipt>[],
    timeline: List<SgInfoEvent>.unmodifiable(timeline),
  );
}
