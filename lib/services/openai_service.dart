import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_keys.dart';
import '../config/constants.dart';
import '../models/note_processing_result.dart';

class OpenAIService {
  static const _endpoint = 'https://api.openai.com/v1/chat/completions';

  Future<NoteProcessingResult> processTranscript(
    String transcript,
    bool smartMode,
  ) async {
    if (ApiKeys.openAiApiKey.isEmpty) {
      throw Exception('OpenAI API key is not configured (OPENAI_API_KEY).');
    }

    final model = smartMode
        ? AppConstants.smartModeModel
        : AppConstants.quickModeModel;
    final prompt = smartMode
        ? _buildSmartPrompt(transcript)
        : _buildQuickPrompt(transcript);

    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {
        'Authorization': 'Bearer ${ApiKeys.openAiApiKey}',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': model,
        'messages': [
          {'role': 'user', 'content': prompt},
        ],
        'temperature': 0.7,
        'response_format': {'type': 'json_object'},
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final content =
          (data['choices'] as List).first['message']['content'] as String;
      final parsed = jsonDecode(content) as Map<String, dynamic>;
      return NoteProcessingResult.fromJson(parsed);
    } else {
      final error = _parseError(response.body);
      throw Exception('OpenAI API error ${response.statusCode}: $error');
    }
  }

  String _buildQuickPrompt(String transcript) => '''
You are a note processing assistant. Extract the following from the transcript.

Transcript: "$transcript"

Return ONLY valid JSON (no markdown, no extra text):
{
  "summary": "1-line summary in original language (max 100 chars)",
  "category": "WORK | PERSONAL | IDEAS",
  "tags": ["#tag1", "#tag2", "#tag3"],
  "language": "tr | en"
}

Rules:
- Summary should be concise and actionable
- Category: pick the single most relevant one
- Tags: specific keywords from the transcript
- Detect language automatically
''';

  String _buildSmartPrompt(String transcript) => '''
You are an intelligent note processing assistant. Extract ALL information from the transcript.

Transcript: "$transcript"

Return ONLY valid JSON (no markdown, no extra text):
{
  "summary": "1-line summary in original language (max 100 chars)",
  "category": "WORK | PERSONAL | IDEAS",
  "tags": ["#tag1", "#tag2"],
  "language": "tr | en",
  "actions": [
    {
      "type": "calendar_event | todo | priority | share | reminder | folder",
      "date": "ISO8601 date or null",
      "time": "HH:MM (24-hour) or null",
      "title": "event or item title or null",
      "level": "high | normal | low (for priority type only) or null",
      "recipient": "name or email (for share type only) or null",
      "platform": "whatsapp | email | telegram (for share type only) or null",
      "days_before": null
    }
  ]
}

Rules:
- Parse time references: "next Monday 10am" → date: "next Monday", time: "10:00"
- Parse Turkish dates: "Pazartesi", "Cumartesi" → convert to next occurrence in ISO8601
- Parse importance: "önemli", "urgent", "critical" → type "priority" with level "high"
- Parse share targets: "Maria'ya gönder", "email John" → type "share" with recipient/platform
- Parse todos: "yapması lazım", "todo", "remember to" → type "todo"
- Parse calendar: meeting times, appointments → type "calendar_event"
- Return empty array [] if no commands detected
''';

  String _parseError(String body) {
    try {
      final data = jsonDecode(body) as Map<String, dynamic>;
      return (data['error'] as Map<String, dynamic>?)?['message'] as String? ??
          body;
    } catch (_) {
      return body;
    }
  }
}
