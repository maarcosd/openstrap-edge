// The developer prompt override: sent in place of the built-in prompt, and
// blank or an unedited copy of the default means the built-in one.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openstrap_edge/coach/coach_config.dart';
import 'package:openstrap_edge/coach/coach_engine.dart';
import 'package:openstrap_edge/coach/coach_prompt.dart';
import 'package:openstrap_edge/data/local_repository.dart';
import 'package:openstrap_edge/state/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo extends LocalRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.ensureLoaded();
  });

  test('blank or default means the built-in prompt', () {
    expect(coachSystemPrompt(), kCoachSystemPrompt);
    setCoachSystemPrompt('   ');
    expect(coachSystemPrompt(), kCoachSystemPrompt);
    setCoachSystemPrompt('Be brief.');
    expect(coachSystemPrompt(), 'Be brief.');
    setCoachSystemPrompt('$kCoachSystemPrompt\n');
    expect(Prefs.getString(kCoachPromptPref, 'unset'), '',
        reason: 'an unedited default is not stored, so updates reach it');
  });

  test('the coach sends the override as its system prompt', () async {
    setCoachSystemPrompt('You are a test coach.');
    Map<String, dynamic>? sent;
    final client = MockClient((request) async {
      sent = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
          jsonEncode({
            'choices': [
              {'message': {'role': 'assistant', 'content': 'ok'}},
            ],
          }),
          200);
    });
    final config = CoachConfig();
    await config.save(api: CoachApi.chatCompletions, model: 'm');
    addTearDown(config.dispose);
    final engine = CoachEngine(config: config, api: _FakeRepo(), client: client);
    addTearDown(engine.dispose);
    await engine.send('hi',
        onItem: (_) {}, onStatus: (_) {}, confirm: (_) async => false);
    final system = (sent!['messages'] as List).first as Map;
    expect(system['role'], 'system');
    expect(system['content'], startsWith('You are a test coach.\n\nToday is '));
  });
}
