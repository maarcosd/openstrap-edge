// Photos on a coach turn: sent as image parts on the turn they belong to, in
// each wire format, outside the health-data size ceiling, and dropped from
// the history once the turn is over.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openstrap_edge/coach/coach_config.dart';
import 'package:openstrap_edge/coach/coach_engine.dart';
import 'package:openstrap_edge/coach/coach_messages.dart';
import 'package:openstrap_edge/data/local_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo extends LocalRepository {}

/// A JPEG-signed blob of [n] bytes (the engine sniffs, it doesn't decode).
Uint8List _jpeg(int n) =>
    Uint8List(n)..setAll(0, [0xFF, 0xD8, 0xFF, 0xE0]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<(CoachEngine, List<Map<String, dynamic>>)> rig(CoachApi api) async {
    final sent = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      sent.add(jsonDecode(request.body) as Map<String, dynamic>);
      return http.Response(
        jsonEncode(api == CoachApi.responses
            ? {
                'status': 'completed',
                'output': [
                  {
                    'type': 'message',
                    'status': 'completed',
                    'content': [
                      {'type': 'output_text', 'text': 'A bowl of oats.'},
                    ],
                  },
                ],
              }
            : {
                'choices': [
                  {
                    'message': {'role': 'assistant', 'content': 'A bowl of oats.'},
                  },
                ],
              }),
        200,
      );
    });
    final config = CoachConfig();
    await config.save(api: api, model: 'vision-model');
    addTearDown(config.dispose);
    final engine = CoachEngine(config: config, api: _FakeRepo(), client: client);
    addTearDown(engine.dispose);
    return (engine, sent);
  }

  Future<void> send(CoachEngine e, String text, [List<Uint8List> images = const []]) =>
      e.send(text,
          images: images,
          onItem: (_) {},
          onStatus: (_) {},
          confirm: (_) async => false);

  test('chat completions: image_url parts on the turn, stubbed after it',
      () async {
    final (engine, sent) = await rig(CoachApi.chatCompletions);
    // Bigger than kMaxRequestBytes on its own: photos sit outside that ceiling.
    final photo = _jpeg(500 * 1024);
    await send(engine, 'What is this?', [photo]);

    final user = (sent.single['messages'] as List)
        .lastWhere((m) => m['role'] == 'user') as Map;
    expect(user['content'], [
      {'type': 'text', 'text': 'What is this?'},
      {
        'type': 'image_url',
        'image_url': {'url': 'data:image/jpeg;base64,${base64Encode(photo)}'},
      },
    ]);

    // The transcript keeps the photo; the history no longer carries it.
    expect(engine.transcript.first.images!.single, photo);
    expect(jsonEncode(engine.debugHistory), isNot(contains('data:image/')));

    await send(engine, 'And how many calories?');
    expect(jsonEncode(sent.last), isNot(contains('data:image/')));
    expect(jsonEncode(sent.last), contains('no longer available'));
  });

  test('responses: input_text and input_image parts', () async {
    final (engine, sent) = await rig(CoachApi.responses);
    final photo = _jpeg(64);
    await send(engine, '', [photo]);
    final user = (sent.single['input'] as List)
        .lastWhere((m) => m['role'] == 'user') as Map;
    expect(user['content'], [
      {
        'type': 'input_image',
        'image_url': 'data:image/jpeg;base64,${base64Encode(photo)}',
      },
    ]);
  });

  test('messages: base64 image blocks', () {
    final photo = _jpeg(64);
    final body = CoachMessages.request({
      'model': 'm',
      'messages': [
        {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': 'What is this?'},
            {
              'type': 'image_url',
              'image_url': {'url': 'data:image/jpeg;base64,${base64Encode(photo)}'},
            },
          ],
        },
      ],
    });
    expect((body['messages'] as List).single['content'], [
      {'type': 'text', 'text': 'What is this?'},
      {
        'type': 'image',
        'source': {
          'type': 'base64',
          'media_type': 'image/jpeg',
          'data': base64Encode(photo),
        },
      },
    ]);
  });

  test('refuses too many, too large, or unknown-format photos', () async {
    final (engine, sent) = await rig(CoachApi.chatCompletions);
    for (final images in [
      List.generate(CoachEngine.kMaxImages + 1, (_) => _jpeg(8)),
      [_jpeg(CoachEngine.kMaxImageBytes + 1)],
      [Uint8List.fromList(utf8.encode('not an image'))],
    ]) {
      await expectLater(send(engine, 'x', images), throwsA(isA<CoachException>()));
    }
    expect(sent, isEmpty);
  });

  test('photos survive a transcript round trip', () {
    final photo = _jpeg(32);
    final back = CoachItem.fromJson(
        jsonDecode(jsonEncode(CoachItem.user('hi', images: [photo]).toJson()))
            as Map<String, dynamic>);
    expect(back.images!.single, photo);
    expect(back.text, 'hi');
  });

  test('sniffs the formats providers accept', () {
    Uint8List b(List<int> head) => Uint8List(16)..setAll(0, head);
    expect(CoachEngine.imageMimeOf(b([0x89, 0x50, 0x4E, 0x47])), 'image/png');
    expect(CoachEngine.imageMimeOf(b([0x47, 0x49, 0x46, 0x38])), 'image/gif');
    expect(
        CoachEngine.imageMimeOf(
            b([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50])),
        'image/webp');
    expect(CoachEngine.imageMimeOf(b([0, 0, 0, 0x18, 0x66, 0x74, 0x79, 0x70])),
        isNull,
        reason: 'HEIC is not accepted by every provider');
  });
}
