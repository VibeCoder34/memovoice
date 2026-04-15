import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_keys.dart';
import '../config/constants.dart';
import '../services/local_storage_service.dart';

class WhisperService {
  static const _endpoint =
      'https://api.openai.com/v1/audio/transcriptions';

  Future<String> transcribeAudio(File audioFile) async {
    if (ApiKeys.openAiApiKey.isEmpty) {
      throw Exception('OpenAI API key is not configured (OPENAI_API_KEY).');
    }

    final request = http.MultipartRequest('POST', Uri.parse(_endpoint));
    request.headers['Authorization'] = 'Bearer ${ApiKeys.openAiApiKey}';
    request.fields['model'] = 'whisper-1';

    final lang = LocalStorageService()
            .getSetting(AppConstants.settingWhisperLanguage)
            ?.trim() ??
        AppConstants.whisperLanguage;
    if (lang.isNotEmpty) request.fields['language'] = lang;

    request.files.add(
      await http.MultipartFile.fromPath('file', audioFile.path),
    );

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();

    if (streamed.statusCode == 200) {
      final data = jsonDecode(body) as Map<String, dynamic>;
      return data['text'] as String? ?? '';
    } else {
      final error = _parseError(body);
      throw Exception('Whisper API error ${streamed.statusCode}: $error');
    }
  }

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
