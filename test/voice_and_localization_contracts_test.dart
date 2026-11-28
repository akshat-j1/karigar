import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/localization/language_capabilities.dart';
import 'package:karigar/src/features/backend/voice/local_voice_assistant.dart';
import 'package:karigar/src/features/backend/voice/wispr_speech_stub.dart';

void main() {
  group('Voice levels, safety guardrails, and Wispr stub', () {
    test('defaults keep hands-free and TTS opt-in with manual fallback', () {
      const config = VoiceSessionConfig();
      expect(config.capabilityLevel, VoiceCapabilityLevel.basicCommand);
      expect(config.handsFreeEnabled, isFalse);
      expect(config.speakResponses, isFalse);
      expect(config.maxFailuresBeforeManual, 2);
      expect(config.maxRecordingDuration, const Duration(seconds: 25));
    });

    test(
      'enforces spoken price/quantity bounds and confirmation requirement',
      () {
        expect(SpokenAmountGuardrail.isValidPriceInr(1), isTrue);
        expect(SpokenAmountGuardrail.isValidPriceInr(0), isFalse);
        expect(SpokenAmountGuardrail.isValidPriceInr(10000001), isFalse);
        expect(SpokenAmountGuardrail.isValidQuantity(0), isTrue);
        expect(SpokenAmountGuardrail.isValidQuantity(100001), isFalse);

        expect(SellerIntent.createProduct.isMutating, isTrue);
        expect(SellerIntent.updateProductPrice.isMutating, isTrue);
        expect(SellerIntent.recordPayment.isMutating, isTrue);
        expect(SellerIntent.todayOrders.isMutating, isFalse);
        expect(
          SpokenAmountGuardrail.requiresExplicitConfirmation(
            SellerIntent.recordPurchase,
          ),
          isTrue,
        );
      },
    );

    test(
      'LocalVoiceAssistant requires confirmation for mutating commands',
      () async {
        const assistant = LocalVoiceAssistant();
        final response = await assistant.processCommand(
          const VoiceCommand(
            rawText: 'नया उत्पाद जोड़ना है',
            scope: VoiceScope.seller,
            languageCode: 'hi',
            currentScreen: 'seller_home',
          ),
        );
        expect(response.requiresConfirmation, isTrue);
        expect(response.status, VoiceSessionState.confirming);
        expect(response.action, VoiceActionType.requestConfirmation);
        expect(response.confirmation, isNotNull);
        expect(response.isTranscriptEditable, isTrue);
        expect(response.isSimulated, isTrue);

        final rejected = await assistant.submitConfirmation(
          pendingActionId: response.confirmation!.pendingActionId,
          confirmed: false,
        );
        expect(rejected.status, VoiceSessionState.cancelled);
      },
    );

    test(
      'WisprSpeechServiceStub stays honestly disabled without fabricating text',
      () async {
        const stub = WisprSpeechServiceStub();
        final status = await stub.providerStatus();
        expect(status.providerId, SpeechProviderId.wispr);
        expect(status.isConfigured, isFalse);
        expect(status.isAvailable, isFalse);
        expect(
          () => stub.transcribeAudio(
            audioBytes: const [1, 2, 3],
            mimeType: 'audio/mp4',
            languageCode: 'hi-IN',
          ),
          throwsStateError,
        );
      },
    );
  });

  group('Photography quality contract and Marathi Beta registry', () {
    test('PhotoQualityReport flags lighting, size, and blur thresholds', () {
      final good = PhotoQualityReport.evaluate(
        width: 1080,
        height: 1080,
        brightness: 130,
        contrast: 45,
        sharpness: 180,
      );
      expect(good.isAcceptable, isTrue);
      expect(good.score, 100);

      final poor = PhotoQualityReport.evaluate(
        width: 480,
        height: 480,
        brightness: 30,
        contrast: 12,
        sharpness: 40,
      );
      expect(poor.isAcceptable, isFalse);
      expect(
        poor.issues,
        containsAll([
          PhotoIssue.tooSmall,
          PhotoIssue.tooDark,
          PhotoIssue.flat,
          PhotoIssue.blurry,
        ]),
      );
    });

    test(
      'LanguageCapabilities tracks Marathi Beta registry metadata cleanly',
      () {
        final mr = LanguageCapabilities.registryEntry('mr-IN');
        expect(mr, isNotNull);
        expect(mr!.code, 'mr');
        expect(mr.bcp47Tag, 'mr-IN');
        expect(mr.scriptFamily, ScriptFamily.devanagari);
        expect(mr.isBeta, isTrue);
        expect(mr.isSelectableInUi, isTrue);
        expect(
          LanguageCapabilities.resolveSupportedLocale('mr'),
          const Locale('mr'),
        );
        expect(
          LanguageCapabilities.resolveSupportedLocale('kn'),
          const Locale('en'),
        );
      },
    );
  });
}
