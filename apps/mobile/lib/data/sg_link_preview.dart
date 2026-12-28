// @summary Link previews generated on the sender phone MSG-08: five second fetch budget, tracker stripping, offline cache and collapsed unsafe cards.
// SG:MSG-08 — previews fetch on the sender phone with a 5 second budget, cache offline, strip trackers and mark unsafe links.
// SG:STB-08 — link previews follow the Link previews setting; Off skips fetch and cache reads.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import 'sg_database.dart';

/// Fetch budget for one preview. SG:MSG-08
const Duration sgLinkPreviewBudget = Duration(seconds: 5);

/// Preview cache lifetime for offline use. SG:MSG-08
const int sgLinkPreviewCacheMs = 7 * 24 * 60 * 60 * 1000;

/// Tracking query parameters stripped before fetching and caching. SG:MSG-08
const Set<String> sgTrackingParams = <String>{
  'utm_source',
  'utm_medium',
  'utm_campaign',
  'utm_term',
  'utm_content',
  'fbclid',
  'gclid',
  'igshid',
  'mc_cid',
  'mc_eid',
  'twclid',
};

/// One cached or freshly fetched preview. SG:MSG-08
class SgLinkPreview {
  const SgLinkPreview({
    required this.url,
    required this.title,
    required this.description,
    required this.safe,
    this.imageUrl,
    this.fromCache = false,
  });

  final String url;
  final String title;
  final String description;
  final bool safe;
  final String? imageUrl;
  final bool fromCache;

  String get host {
    final uri = Uri.tryParse(url);
    return uri?.host ?? '';
  }
}

/// Extracts the first http/https link from message text. SG:MSG-08
String? sgFirstLink(String text) {
  final match = RegExp(r'https?://[^\s]+').firstMatch(text);
  if (match == null) return null;
  var link = match.group(0)!;
  while (link.isNotEmpty && '.,;:!?)]}'.contains(link[link.length - 1])) {
    link = link.substring(0, link.length - 1);
  }
  return link.isEmpty ? null : link;
}

/// Removes tracking query parameters and the fragment, keeping other params
/// sorted for a stable cache key. SG:MSG-08
String sgStripTrackingParams(String raw) {
  final uri = Uri.tryParse(raw);
  if (uri == null) return raw;
  final kept = uri.queryParameters.entries
      .where((entry) => !sgTrackingParams.contains(entry.key.toLowerCase()))
      .toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  final replaced = uri.replace(
    queryParameters: kept.isEmpty
        ? null
        : <String, String>{for (final entry in kept) entry.key: entry.value},
  );
  return replaced.removeFragment().toString();
}

/// Safe links use https and a public host. Links to localhost, IP literals or
/// non-default schemes are unsafe and show a collapsed card. SG:MSG-08
bool sgLinkIsSafe(String raw) {
  final uri = Uri.tryParse(raw);
  if (uri == null || uri.scheme != 'https') return false;
  final host = uri.host.toLowerCase();
  if (host.isEmpty || host == 'localhost' || host.endsWith('.local')) {
    return false;
  }
  if (host.startsWith('[') || RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(host)) {
    return false;
  }
  return true;
}

/// Fetcher contract so tests can inject a deterministic body while production
/// uses the real HTTP client. SG:MSG-08
abstract interface class SgLinkPreviewFetcher {
  Future<SgLinkPreview> fetch(String url);
}

/// Real HTTP fetcher with the five second budget. SG:MSG-08
class SgHttpLinkPreviewFetcher implements SgLinkPreviewFetcher {
  SgHttpLinkPreviewFetcher({
    this.timeout = sgLinkPreviewBudget,
    HttpClient Function()? clientFactory,
  }) : _clientFactory = clientFactory ?? HttpClient.new;

  final Duration timeout;
  final HttpClient Function() _clientFactory;

  @override
  Future<SgLinkPreview> fetch(String url) async {
    final safe = sgLinkIsSafe(url);
    if (!safe) {
      return SgLinkPreview(
        url: url,
        title: Uri.tryParse(url)?.host ?? '',
        description: '',
        safe: false,
      );
    }
    final client = _clientFactory();
    try {
      final request = await client.getUrl(Uri.parse(url)).timeout(timeout);
      request.headers.set(HttpHeaders.userAgentHeader, 'SargoshiLinkPreview/1');
      final response = await request.close().timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('Preview fetch failed: ${response.statusCode}');
      }
      final buffer = StringBuffer();
      await for (final chunk in response.timeout(timeout)) {
        buffer.write(utf8.decode(chunk, allowMalformed: true));
        if (buffer.length > 64 * 1024) break;
      }
      final html = buffer.toString();
      return sgParseLinkPreviewHtml(url, html);
    } finally {
      client.close(force: true);
    }
  }
}

/// Parses title, description and image from HTML. SG:MSG-08
SgLinkPreview sgParseLinkPreviewHtml(String url, String html) {
  String? meta(String property) {
    final pattern = RegExp(
      '<meta[^>]+(?:property|name)=["\\\']${RegExp.escape(property)}["\\\'][^>]*>',
      caseSensitive: false,
    );
    final tag = pattern.firstMatch(html)?.group(0);
    if (tag == null) return null;
    final content = RegExp(
      'content=["\\\']([^"\\\']*)["\\\']',
      caseSensitive: false,
    ).firstMatch(tag);
    return content?.group(1);
  }

  String decode(String value) => value
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  final titleTag = RegExp(
    '<title[^>]*>([^<]*)</title>',
    caseSensitive: false,
  ).firstMatch(html)?.group(1);
  final ogTitle = meta('og:title');
  final description = meta('og:description') ?? meta('description');
  final image = meta('og:image');
  var title = decode(ogTitle ?? titleTag ?? '');
  if (title.isEmpty) title = Uri.tryParse(url)?.host ?? '';
  return SgLinkPreview(
    url: url,
    title: title,
    description: decode(description ?? ''),
    imageUrl: image,
    safe: true,
  );
}

/// Sender-phone link preview service with offline cache. SG:MSG-08
class SgLinkPreviewService {
  SgLinkPreviewService({
    required this.openDatabase,
    SgLinkPreviewFetcher? fetcher,
    int Function()? clockMs,
  }) : fetcher = fetcher ?? SgHttpLinkPreviewFetcher(),
       clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Future<SgDatabase> Function() openDatabase;
  final SgLinkPreviewFetcher fetcher;
  final int Function() clockMs;

  /// Returns the preview for the first link in [text], using the offline cache
  /// first and fetching within the five second budget when missing. SG:MSG-08
  Future<SgLinkPreview?> previewFor(String text, {bool enabled = true}) async {
    if (!enabled) return null;
    final raw = sgFirstLink(text);
    if (raw == null) return null;
    final url = sgStripTrackingParams(raw);
    final key = url;
    final db = await openDatabase();
    final nowMs = clockMs();
    final cached =
        await (db.select(db.linkPreviews)..where((t) => t.urlKey.equals(key)))
            .getSingleOrNull();
    if (cached != null && cached.expiresAtMs > nowMs) {
      return SgLinkPreview(
        url: cached.url,
        title: cached.title,
        description: cached.description,
        imageUrl: cached.imageUrl,
        safe: cached.safe,
        fromCache: true,
      );
    }
    try {
      final fetched = await fetcher.fetch(url);
      await db
          .into(db.linkPreviews)
          .insertOnConflictUpdate(
            LinkPreviewsCompanion.insert(
              urlKey: key,
              url: fetched.url,
              title: fetched.title,
              description: fetched.description,
              imageUrl: Value(fetched.imageUrl),
              safe: Value(fetched.safe),
              fetchedAtMs: nowMs,
              expiresAtMs: nowMs + sgLinkPreviewCacheMs,
            ),
          );
      return fetched;
    } on Object {
      // Offline or failed fetch: any stale cache entry still shows.
      if (cached != null) {
        return SgLinkPreview(
          url: cached.url,
          title: cached.title,
          description: cached.description,
          imageUrl: cached.imageUrl,
          safe: cached.safe,
          fromCache: true,
        );
      }
      return null;
    }
  }
}
