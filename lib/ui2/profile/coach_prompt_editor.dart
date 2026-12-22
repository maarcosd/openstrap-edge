// Developer: edit the coach's system prompt on the device, to try a wording
// against a real model without a rebuild. Saved as an override of the
// built-in prompt (coach/coach_prompt.dart); the next coach turn uses it.
//
// Fork-local, English only: not in the .arb files.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../coach/coach_prompt.dart';
import '../ui2.dart';

class CoachPromptEditor extends StatefulWidget {
  const CoachPromptEditor({super.key});

  @override
  State<CoachPromptEditor> createState() => _CoachPromptEditorState();
}

class _CoachPromptEditorState extends State<CoachPromptEditor> {
  final _text = TextEditingController(text: coachSystemPrompt());

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _isDefault => _text.text.trim() == kCoachSystemPrompt.trim();

  void _save() {
    setCoachSystemPrompt(_text.text);
    // Blank saves as the default; show what the coach will actually use.
    if (_text.text.trim().isEmpty) _text.text = kCoachSystemPrompt;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(_isDefault
          ? 'Using the built-in prompt.'
          : 'Saved. The coach uses it from its next reply.'),
    ));
    setState(() {});
  }

  void _reset() => setState(() => _text.text = kCoachSystemPrompt);

  @override
  Widget build(BuildContext c) {
    final p = P.of(c);
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: S.x4),
            child: NavBar('Coach prompt',
                sub: _isDefault ? 'Built-in' : 'Edited'),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: S.x4),
              child: Container(
                padding: const EdgeInsets.all(S.x3),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: R.rMd,
                  border: Border.all(color: p.line),
                ),
                child: TextField(
                  controller: _text,
                  expands: true,
                  maxLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  keyboardType: TextInputType.multiline,
                  onChanged: (_) => setState(() {}),
                  style: F.cap.copyWith(color: p.ink, height: 1.4),
                  cursorColor: p.on(C.purple),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(S.x4, S.x2, S.x4, 0),
            child: Text(
              'Sent at the top of every coach turn, followed by today’s '
              'date. Apple’s on-device model uses its own short prompt and '
              'ignores this one.',
              style: F.cap.copyWith(color: p.ink3),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(S.x4),
            child: Row(children: [
              Expanded(
                child: BigButton('Reset',
                    icon: LucideIcons.rotateCcw,
                    color: C.purple,
                    soft: true,
                    onTap: _isDefault ? null : _reset),
              ),
              const SizedBox(width: S.x3),
              Expanded(
                child: BigButton('Save',
                    icon: LucideIcons.check,
                    color: C.purple,
                    onTap: _save),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
