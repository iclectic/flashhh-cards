import 'package:flashhh_cards/app/configuration/app_config.dart';
import 'package:flashhh_cards/core/errors/app_exception.dart';
import 'package:flashhh_cards/features/ai_generation/domain/ai_flashcard_generator.dart';
import 'package:flashhh_cards/features/ai_generation/domain/ai_models.dart';
import 'package:flashhh_cards/features/ai_generation/domain/generation_pipeline.dart';
import 'package:flashhh_cards/features/ai_generation/domain/heuristic_flashcard_generator.dart';
import 'package:flashhh_cards/features/ai_generation/domain/pending_document_bytes.dart';
import 'package:flutter_test/flutter_test.dart';

const _notes =
    'A cache stores the results of expensive work so it can be reused. '
    'A cache hit returns a stored value without recomputation. '
    'A cache miss loads data from the source of truth. '
    'TTL policies expire entries after a fixed duration.';

final _config = AppConfig(
  environment: AppEnvironment.development,
  apiBaseUrl: Uri.parse('https://api.flashhh.app'),
  maxUploadBytes: 1000000,
  maxGeneratedCards: 10,
);

final class _FailingGenerator implements AiFlashcardGenerator {
  @override
  Future<GeneratedFlashcardValidationResult> generate(
    FlashcardGenerationRequest request,
  ) async {
    throw const NetworkException(message: 'offline');
  }
}

final class _FakeUploader implements DocumentUploadExtractor {
  @override
  Future<ExtractedDocumentText> extractUpload({
    required DocumentExtractionRequest request,
    required List<int> pdfBytes,
  }) async {
    return const ExtractedDocumentText(
      characterCount: _notes.length,
      sections: [TextSection(reference: 'p1', text: _notes)],
      usedOcr: false,
    );
  }
}

GenerationPipeline _pipeline({
  AiFlashcardGenerator? generator,
  PendingDocumentBytesStore? bytes,
  DocumentUploadExtractor? uploader,
}) {
  final heuristic = HeuristicAiFlashcardGenerator(maxCards: 10);
  return GenerationPipeline(
    generator: generator ?? heuristic,
    fallbackGenerator: heuristic,
    pendingBytes: bytes ?? InMemoryPendingDocumentBytesStore(),
    config: _config,
    uploader: uploader,
  );
}

void main() {
  test(
    'notes on an on-device generator report reading then generating',
    () async {
      final stages = <GenerationStage>[];
      final pipeline = _pipeline();
      final result = await pipeline.generateFromNotes(
        documentImportId: 'i1',
        notes: _notes,
        desiredCount: 4,
        difficulty: GenerationDifficulty.intermediate,
        questionStyle: QuestionStyle.mixed,
        onStage: stages.add,
      );
      expect(pipeline.generatesOnDevice, isTrue);
      expect(stages, [
        GenerationStage.readingNotes,
        GenerationStage.generating,
      ]);
      expect(result.accepted, isNotEmpty);
    },
  );

  test('a failing remote generator reports the on-device fallback', () async {
    final stages = <GenerationStage>[];
    final pipeline = _pipeline(generator: _FailingGenerator());
    final result = await pipeline.generateFromNotes(
      documentImportId: 'i1',
      notes: _notes,
      desiredCount: 4,
      difficulty: GenerationDifficulty.intermediate,
      questionStyle: QuestionStyle.mixed,
      onStage: stages.add,
    );
    expect(pipeline.generatesOnDevice, isFalse);
    expect(stages, [
      GenerationStage.readingNotes,
      GenerationStage.generating,
      GenerationStage.fallingBackOnDevice,
    ]);
    expect(result.accepted, isNotEmpty);
  });

  test('a PDF reports extraction before generation', () async {
    final stages = <GenerationStage>[];
    final bytes = InMemoryPendingDocumentBytesStore()..put('i2', [1, 2, 3]);
    final pipeline = _pipeline(bytes: bytes, uploader: _FakeUploader());
    await pipeline.generateFromImport(
      document: DocumentImport(
        id: 'i2',
        fileName: 'notes.pdf',
        byteSize: 3,
        status: DocumentImportStatus.selected,
        createdAt: DateTime.utc(2026, 6, 1),
        updatedAt: DateTime.utc(2026, 6, 1),
      ),
      desiredCount: 4,
      difficulty: GenerationDifficulty.intermediate,
      questionStyle: QuestionStyle.mixed,
      onStage: stages.add,
    );
    expect(stages, [GenerationStage.extractingPdf, GenerationStage.generating]);
  });

  test('empty notes fail before any stage beyond reading', () async {
    final stages = <GenerationStage>[];
    expect(
      () => _pipeline().generateFromNotes(
        documentImportId: 'i1',
        notes: '   ',
        desiredCount: 4,
        difficulty: GenerationDifficulty.intermediate,
        questionStyle: QuestionStyle.mixed,
        onStage: stages.add,
      ),
      throwsA(isA<ValidationException>()),
    );
    expect(stages, isNot(contains(GenerationStage.generating)));
  });
}
