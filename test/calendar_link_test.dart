import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:julekonkurrencer/services/calendar_link.dart';

void main() {
  test(
    'Reads a page name and short-description source from HTML metadata',
    () async {
      final uri = parseCalendarLink('example.org/jul')!;
      final client = MockClient((request) async {
        expect(request.url, uri);
        return http.Response.bytes(
          utf8.encode('''
<!doctype html><head>
<title>Julekalender</title>
<meta property="og:title" content="Årets julekalender">
<meta name="description" content="Åbn dagens låge &amp; deltag.">
</head>
'''),
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      });
      addTearDown(client.close);

      final details = await readCalendarLinkDetails(uri, client: client);
      expect(details.title, 'Årets julekalender');
      expect(details.description, 'Åbn dagens låge & deltag.');
    },
  );
}
