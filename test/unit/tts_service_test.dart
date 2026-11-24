import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/services/tts_service.dart';

void main() {
  group('TtsService.cleanTextForSpeech', () {
    test('strips markdown images, links, formatting, and hints', () {
      const raw =
          '**Mitokondria** menghasilkan _energi_ ([ATP](https://example.com)) ![diagram](img/atp.png)\n--hint--Organel sel';
      expect(
        TtsService.cleanTextForSpeech(raw),
        'Mitokondria menghasilkan energi (ATP)',
      );
    });

    test('unwraps simple {{cloze}} and Anki {{c1::answer::hint}} syntax', () {
      expect(
        TtsService.cleanTextForSpeech('Ibu kota Indonesia adalah {{Jakarta}}.'),
        'Ibu kota Indonesia adalah Jakarta.',
      );
      expect(
        TtsService.cleanTextForSpeech(
          'Ibu kota Indonesia adalah {{c1::Jakarta::ibu kota}}.',
        ),
        'Ibu kota Indonesia adalah Jakarta.',
      );
    });
  });

  group('TtsService.detectLanguage', () {
    test('detects Indonesian flashcard text as id-ID', () {
      expect(
        TtsService.detectLanguage(
          'Apakah fungsi utama mitokondria di dalam sel?',
        ),
        'id-ID',
      );
      expect(
        TtsService.detectLanguage('Ibukota negara Indonesia adalah Jakarta.'),
        'id-ID',
      );
    });

    test('detects English flashcard text as en-US', () {
      expect(
        TtsService.detectLanguage('What is the main function of mitochondria?'),
        'en-US',
      );
      expect(
        TtsService.detectLanguage(
          'Photosynthesis converts sunlight into chemical energy for plants.',
        ),
        'en-US',
      );
    });

    test('detects Japanese and Arabic scripts accurately', () {
      expect(TtsService.detectLanguage('東京は日本の首都です'), 'ja-JP');
      expect(TtsService.detectLanguage('السلام عليكم'), 'ar-SA');
    });
  });
}
