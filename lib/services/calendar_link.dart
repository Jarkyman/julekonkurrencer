import 'dart:typed_data';

import 'package:html/parser.dart' as html;
import 'package:http/http.dart' as http;

Uri? parseCalendarLink(String? link) {
  final trimmed = link?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;

  final parsed = Uri.tryParse(trimmed);
  final uri = parsed?.hasScheme == true
      ? parsed
      : Uri.tryParse('https://$trimmed');
  return uri != null && uri.host.isNotEmpty ? uri : null;
}

typedef CalendarLinkDetails = ({String? title, String? description});

Future<CalendarLinkDetails> readCalendarLinkDetails(
  Uri uri, {
  http.Client? client,
}) async {
  const empty = (title: null, description: null);
  if (uri.scheme != 'https' && uri.scheme != 'http') return empty;

  final activeClient = client ?? http.Client();
  try {
    return await _readDetails(
      activeClient,
      uri,
    ).timeout(const Duration(seconds: 4));
  } catch (_) {
    return empty;
  } finally {
    if (client == null) activeClient.close();
  }
}

Future<CalendarLinkDetails> _readDetails(http.Client client, Uri uri) async {
  final response = await client.send(http.Request('GET', uri));
  final contentType = response.headers['content-type'];
  final mimeType = contentType?.split(';').first.trim().toLowerCase();
  if (response.statusCode != 200 ||
      (mimeType != null &&
          mimeType != 'text/html' &&
          mimeType != 'application/xhtml+xml')) {
    return (title: null, description: null);
  }

  const byteLimit = 64 * 1024;
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in response.stream) {
    final remaining = byteLimit - bytes.length;
    bytes.add(chunk.length <= remaining ? chunk : chunk.sublist(0, remaining));
    if (bytes.length == byteLimit) break;
  }

  final encoding = RegExp(
    r'charset\s*=\s*"?([\w-]+)',
    caseSensitive: false,
  ).firstMatch(contentType ?? '')?.group(1);
  final head = html.parse(bytes.takeBytes(), encoding: encoding).head;
  final title =
      _nonEmpty(
        head?.querySelector('meta[property="og:title"]')?.attributes['content'],
      ) ??
      _nonEmpty(head?.querySelector('title')?.text);
  final description =
      _nonEmpty(
        head
            ?.querySelector('meta[property="og:description"]')
            ?.attributes['content'],
      ) ??
      _nonEmpty(
        head?.querySelector('meta[name="description"]')?.attributes['content'],
      );
  return (title: title, description: description);
}

String? _nonEmpty(String? value) {
  final text = value?.trim();
  return text == null || text.isEmpty ? null : text;
}
