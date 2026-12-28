import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/logger/data/log_redactor.dart';

void main() {
  const mask = LogRedactor.mask;

  test('masks bearer tokens', () {
    expect(
      LogRedactor.redact('Authorization: Bearer abc.DEF-123_x='),
      isNot(contains('abc.DEF')),
    );
  });

  test('masks JWT-looking strings anywhere', () {
    const jwt =
        'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.dozjgNryP4J3jVmNHl0w5N_XgL0n3I9PlFUP0THsR8U';
    final out = LogRedactor.redact('session $jwt done');
    expect(out, isNot(contains('eyJ')));
    expect(out, contains(mask));
  });

  test('masks key=value secrets in query strings / form bodies', () {
    final out = LogRedactor.redact(
      'https://x.io/login?user=bob&password=hunter2&token=t0k&refresh_token=r',
    );
    expect(out, contains('user=bob'));
    expect(out, isNot(contains('hunter2')));
    expect(out, isNot(contains('t0k')));
    expect(out, contains('password=$mask'));
    expect(out, contains('refresh_token=$mask'));
  });

  test('masks JSON secret fields', () {
    final out = LogRedactor.redact(
      '{"email":"a@b.c","password":"hunter2","accessToken":"xyz"}',
    );
    expect(out, contains('"email":"a@b.c"'));
    expect(out, isNot(contains('hunter2')));
    expect(out, isNot(contains('xyz')));
  });

  test('leaves ordinary text alone', () {
    const text = 'Loaded 12 todos from /api/todos in 30 ms';
    expect(LogRedactor.redact(text), text);
  });

  test('ReDoS: huge JWT-like input finishes quickly and is truncated', () {
    final input = 'eyJ' * 40000;
    final sw = Stopwatch()..start();
    final out = LogRedactor.redact(input);
    sw.stop();
    expect(sw.elapsedMilliseconds, lessThan(50));
    expect(out.length, lessThanOrEqualTo(LogRedactor.maxLength + 32));
    expect(out, endsWith(LogRedactor.truncationMarker));
  });

  test('ReDoS: long key-like runs stay fast', () {
    final sw = Stopwatch()..start();
    LogRedactor.redact('a' * 20000);
    LogRedactor.redact('token ' * 3000);
    LogRedactor.redact('Bearer ${'a' * 20000}');
    sw.stop();
    expect(sw.elapsedMilliseconds, lessThan(200));
  });

  group('previously leaked shapes', () {
    final cases = <String, String>{
      'prefixed key': 'user_password=hunter2',
      'camelCase key': 'clientSecret: hunter2',
      'dashed header key': 'x-auth-token: hunter2',
      'json number': '{"pin":123456}',
      'json bool': '{"token":true}',
      'json null-ish': '{"secret":null}',
      'json single quote': "{'password': 'hunter2'}",
      'escaped quotes': r'{\"password\":\"hunter2\"}',
      'quoted kv': 'password="hunter2 two"',
      'single quoted kv': "password='hunter2 two'",
      'url userinfo': 'https://bob:hunter2@host.io/x',
      'url userinfo token only': 'https://hunter2@host.io/x',
      'auth header': 'Authorization: Bearer hunter2',
      'basic header': 'Authorization: Basic hunter2',
      'cookie header': 'Cookie: a=hunter2; b=other',
      'session id': 'session_id=hunter2',
      'sessionID camel': 'sessionID=hunter2',
      'oauth code param': 'https://x.io/cb?code=hunter2&state=1',
      'map toString': '{user: bob, password: hunter2}',
      'bare bearer token': 'sent Bearer abc123def456ghi789',
      'signature': 'signature=hunter2',
    };
    for (final MapEntry(key: name, value: input) in cases.entries) {
      test(name, () {
        final out = LogRedactor.redact(input);
        expect(out, isNot(contains('hunter2')));
        expect(out, isNot(contains('abc123def456ghi789')));
        expect(out, contains(mask));
      });
    }

    test('cookie redaction covers every cookie pair', () {
      expect(
        LogRedactor.redact('Cookie: a=1; b=other'),
        isNot(contains('other')),
      );
    });

    test('escaped and quoted values keep their quoting', () {
      expect(
        LogRedactor.redact(r'{\"password\":\"x\",\"user\":\"bob\"}'),
        r'{\"password\":\"<redacted>\",\"user\":\"bob\"}',
      );
      expect(
        LogRedactor.redact('{"pin":1234,"a":1}'),
        '{"pin":<redacted>,"a":1}',
      );
    });
  });

  group('prose and unrelated words are preserved', () {
    const texts = [
      'basic information about bearer of news',
      'Basic Information',
      'the bearer of bad tidings',
      'decode the keycode and unpin it',
      'status code: 200 for /api/todos',
      'tokenizer=fast skipped',
      'Loaded 12 todos from /api/todos in 30 ms',
      'time 12:30 elapsed',
    ];
    for (final text in texts) {
      test(text, () => expect(LogRedactor.redact(text), text));
    }
  });

  test('unrelated keys next to secrets are untouched', () {
    expect(
      LogRedactor.redact('note: password=hunter2 user=bob'),
      'note: password=$mask user=bob',
    );
  });

  test('redactHeaders masks auth and cookie headers case-insensitively', () {
    final out = LogRedactor.redactHeaders({
      'authorization': 'Bearer x',
      'Cookie': 'sid=1',
      'Set-Cookie': 'sid=2',
      'Accept': 'application/json',
    });
    expect(out['authorization'], mask);
    expect(out['Cookie'], mask);
    expect(out['Set-Cookie'], mask);
    expect(out['Accept'], 'application/json');
  });

  test('redactHeaders masks custom secret-looking headers', () {
    final out = LogRedactor.redactHeaders({'X-Auth-Token': 'abc'});
    expect(out['X-Auth-Token'], mask);
  });
}
