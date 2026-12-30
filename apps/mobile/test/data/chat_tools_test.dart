// @summary Data tests for P07A-S04 message tools: rich text parsing and markup, quoting, contact cards, forward rules, search folding, query expressions, highlight ranges and snippets.
// SG:MSG-04 SG:MSG-10 SG:MSG-14 SG:MSG-19 SG:MSG-20 SG:STE-06
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_message_tools.dart';

import '../support/sg_test_support.dart';

void main() {
  test('MSG-20 rich parser handles bold, italic, mono, strike, spoiler and quote', () {
    final blocks = sgParseRichText(
      '**bold** *it* `mono` ~~gone~~ ||secret||\n> quoted **b**\nplain',
    );
    expect(blocks, hasLength(3));
    expect(blocks[0].quote, isFalse);
    final styles = <String, Set<SgInlineStyle>>{
      for (final span in blocks[0].spans) span.text: span.styles,
    };
    expect(styles['bold'], contains(SgInlineStyle.bold));
    expect(styles['it'], contains(SgInlineStyle.italic));
    expect(styles['mono'], contains(SgInlineStyle.monospace));
    expect(styles['gone'], contains(SgInlineStyle.strikethrough));
    expect(styles['secret'], contains(SgInlineStyle.spoiler));
    expect(blocks[1].quote, isTrue);
    expect(blocks[1].spans.first.text, 'quoted ');
    expect(
      blocks[1].spans.firstWhere((span) => span.text == 'b').styles,
      contains(SgInlineStyle.bold),
    );
    expect(blocks[2].spans.single.text, 'plain');
    // Unclosed markers stay literal and markup is off when disabled.
    final literal = sgParseRichText('**open');
    expect(literal.single.spans.single.text, '**open');
    final plain = sgParseRichText('**bold**', enabled: false);
    expect(plain.single.spans.single.text, '**bold**');
    expect(plain.single.spans.single.styles, isEmpty);
    expect(sgParseRichText('').single.spans.first.text, '');
  });

  test('MSG-20 clean plain export strips markup and keeps line breaks', () {
    expect(
      sgPlainTextOf('**bold** and *it*\n> quote\n`code`'),
      'bold and it\nquote\ncode',
    );
    expect(sgPlainTextOf('**bold**', enabled: false), '**bold**');
  });

  test('MSG-20 apply markup wraps, unwraps and quotes selections', () {
    final bold = sgApplyMarkup('hello world', 0, 5, SgMarkupCommand.bold);
    expect(bold.text, '**hello** world');
    expect(bold.selectionStart, 2);
    expect(bold.selectionEnd, 7);
    final unbold = sgApplyMarkup(bold.text, 2, 7, SgMarkupCommand.bold);
    expect(unbold.text, 'hello world');
    final empty = sgApplyMarkup('ab', 1, 1, SgMarkupCommand.italic);
    expect(empty.text, 'a**b');
    expect(empty.selectionStart, 2);
    final reversed = sgApplyMarkup('hello', 4, 1, SgMarkupCommand.monospace);
    expect(reversed.text, 'h`ell`o');
    final quoted = sgApplyMarkup('one\ntwo', 0, 7, SgMarkupCommand.quote);
    expect(quoted.text, '> one\n> two');
    final unquoted = sgApplyMarkup(quoted.text, 0, quoted.text.length, SgMarkupCommand.quote);
    expect(unquoted.text, 'one\ntwo');
    final spoiler = sgApplyMarkup('x', 0, 1, SgMarkupCommand.spoiler);
    expect(spoiler.text, '||x||');
  });

  test('MSG-14 MSG-19 quote context and contact card encode and validate', () {
    const quote = SgQuoteContext(
      chatId: 'c1',
      messageId: 'm1',
      text: '  quoted  ',
    );
    final decoded = SgQuoteContext.fromJson(quote.toJson())!;
    expect(decoded.text, 'quoted');
    expect(SgQuoteContext.fromJson(<String, Object?>{'chat_id': '', 'message_id': 'm', 'text': 'x'}), isNull);
    expect(SgQuoteContext.fromJson('bad'), isNull);

    const card = SgContactCard(
      username: 'sara_k',
      displayName: 'Sara',
      bio: 'Hello',
      showBio: false,
    );
    final json = card.toJson();
    expect(json['username'], 'sara_k');
    expect(json['display_name'], 'Sara');
    expect(json.containsKey('bio'), isFalse);
    expect(card.qrPayload, 'https://sargoshi.app/u/sara_k');
    expect(card.isValid, isTrue);
    final round = SgContactCard.decode(card.encode())!;
    expect(round.showDisplayName, isTrue);
    expect(round.showBio, isFalse);
    expect(round.bio, isNull);
    final noName = SgContactCard.decode(
      const SgContactCard(username: 'a.b', showDisplayName: false).encode(),
    )!;
    expect(noName.displayName, isNull);
    expect(noName.showUsername, isTrue);
    expect(SgContactCard.decode('not json'), isNull);
    expect(SgContactCard.decode('{"username":"../etc"}'), isNull);
    expect(const SgContactCard(username: 'a/b').isValid, isFalse);
    expect(const SgContactCard(username: '').isValid, isFalse);
  });

  test('MSG-04 forward rules check empty, blocked and recipient limit', () {
    final empty = sgCheckForwardRules(
      targetChatIds: const <String>[],
      blockedChatIds: const <String>{},
      maxRecipients: 5,
    );
    expect(empty.allowed, isFalse);
    expect(empty.reason, SgForwardBlockReason.noTargets);
    final blocked = sgCheckForwardRules(
      targetChatIds: const <String>['a', 'b', 'a'],
      blockedChatIds: const <String>{'b'},
      maxRecipients: 5,
    );
    expect(blocked.allowed, isFalse);
    expect(blocked.reason, SgForwardBlockReason.blockedTarget);
    expect(blocked.blockedTargets, <String>['b']);
    final tooMany = sgCheckForwardRules(
      targetChatIds: const <String>['a', 'b', 'c'],
      blockedChatIds: const <String>{},
      maxRecipients: 2,
    );
    expect(tooMany.allowed, isFalse);
    expect(tooMany.reason, SgForwardBlockReason.tooManyRecipients);
    final ok = sgCheckForwardRules(
      targetChatIds: const <String>['a', 'a', 'b'],
      blockedChatIds: const <String>{},
      maxRecipients: 2,
    );
    expect(ok.allowed, isTrue);
  });

  test('MSG-10 folding, query terms and match expression handle Urdu and cross-script', () {
    expect(sgFoldSearchText('SALAM'), 'salam');
    expect(sgFoldSearchText('سَلام'), 'سلام');
    expect(sgFoldSearchText('كتاب'), sgFoldSearchText('کتاب'));
    expect(sgFoldSearchText('٢٠٢٦'), '2026');
    final terms = sgSearchQueryTerms('salam');
    expect(terms.first, '"salam"*');
    expect(terms, contains('"سلام"*'));
    expect(sgSearchQueryTerms('sala').first, '"sala"*');
    expect(sgSearchQueryTerms('salam'), contains('"السلام"*'));
    expect(sgSearchQueryTerms('السلام'), contains('"سلام"*'));
    final expression = sgSearchMatchExpression('سلام')!;
    expect(expression, contains('"سلام"*'));
    expect(expression, contains('"salam"*'));
    expect(sgSearchMatchExpression('   '), isNull);
    expect(sgSearchQueryTerms('two words', prefixLast: false), <String>['"two"', '"words"']);
  });

  test('MSG-10 highlight ranges and snippets match folded text with original offsets', () {
    final body = 'السلام علیکم sara_k how are you';
    final ranges = sgHighlightRanges(body, 'salam');
    expect(ranges, isNotEmpty);
    final first = ranges.first;
    expect(body.substring(first.$1, first.$2), 'سلام');
    final urduRanges = sgHighlightRanges('میں کتاب پڑھتا ہوں', 'kitab');
    expect(urduRanges, isNotEmpty);
    expect(
      'میں کتاب پڑھتا ہوں'.substring(urduRanges.first.$1, urduRanges.first.$2),
      'کتاب',
    );
    expect(sgHighlightRanges('abc', '   '), isEmpty);
    final long = '${'x ' * 200}needle ${'y ' * 200}';
    final longRanges = sgHighlightRanges(long, 'needle');
    final snippet = sgSearchSnippet(long, longRanges);
    expect(snippet, contains('needle'));
    expect(snippet.length, lessThanOrEqualTo(140));
  });

  test('STE-06 rich text setting reads and writes through the bridge', () async {
    final bridge = RecordingPlatformBridge();
    await sgWriteRichTextEnabled(bridge, false);
    expect(await sgReadRichTextEnabled(bridge), isFalse);
    await sgWriteRichTextEnabled(bridge, true);
    expect(await sgReadRichTextEnabled(bridge), isTrue);
    expect(await sgReadRichTextEnabled(null), isTrue);
  });
}
