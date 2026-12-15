import '../../../app/configuration/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/validation/field_limits.dart';
import 'ai_flashcard_generator.dart';
import 'ai_models.dart';
import 'heuristic_flashcard_generator.dart';
import 'pending_document_bytes.dart';

/// Narrow upload surface so the pipeline does not depend on Dio types.
abstract interface class DocumentUploadExtractor {
  Future<ExtractedDocumentText> extractUpload({
    required DocumentExtractionRequest request,
    required List<int> pdfBytes,
  });
}

/// Points in the pipeline the interface can truthfully report. Each is
/// emitted when the pipeline actually reaches it; nothing is estimated.
enum GenerationStage {
  /// Text is being read from pasted notes or a plain-text import.
  readingNotes,

  /// A PDF is being sent for text extraction.
  extractingPdf,

  /// The configured generator has been called.
  generating,

  /// The configured generator failed and the on-device drafter took over.
  fallingBackOnDevice,
}

typedef GenerationStageListener = void Function(GenerationStage stage);

/// Coordinates extract → generate → validated drafts.
final class GenerationPipeline {
  GenerationPipeline({
    required AiFlashcardGenerator generator,
    required HeuristicAiFlashcardGenerator fallbackGenerator,
    required PendingDocumentBytesStore pendingBytes,
    required AppConfig config,
    DocumentUploadExtractor? uploader,
  }) : _generator = generator,
       _fallbackGenerator = fallbackGenerator,
       _pendingBytes = pendingBytes,
       _config = config,
       _uploader = uploader;

  final AiFlashcardGenerator _generator;
  final HeuristicAiFlashcardGenerator _fallbackGenerator;
  final PendingDocumentBytesStore _pendingBytes;
  final AppConfig _config;
  final DocumentUploadExtractor? _uploader;

  Future<GeneratedFlashcardValidationResult> generateFromNotes({
    required String documentImportId,
    required String notes,
    required int desiredCount,
    required GenerationDifficulty difficulty,
    required QuestionStyle questionStyle,
    GenerationStageListener? onStage,
  }) {
    onStage?.call(GenerationStage.readingNotes);
    final sections = chunkNotes(notes);
    if (sections.isEmpty) {
      throw const ValidationException(
        message: 'Paste some notes before generating cards.',
      );
    }
    return _generate(
      FlashcardGenerationRequest(
        documentImportId: documentImportId,
        sections: sections,
        desiredCount: desiredCount.clamp(1, _config.maxGeneratedCards),
        difficulty: difficulty,
        questionStyle: questionStyle,
      ),
      onStage,
    );
  }

  Future<GeneratedFlashcardValidationResult> generateFromImport({
    required DocumentImport document,
    required int desiredCount,
    required GenerationDifficulty difficulty,
    required QuestionStyle questionStyle,
    GenerationStageListener? onStage,
  }) async {
    final bytes = _pendingBytes.peek(document.id);
    if (bytes == null) {
      throw const DocumentException(
        message: 'This PDF is no longer available for generation. Choose it again, or paste notes.',
      );
    }
    final uploader = _uploader;
    if (uploader == null) {
      throw const DocumentException(
        message: 'Connect the Flashhh API to extract text from PDFs, or paste notes instead.',
      );
    }

    onStage?.call(GenerationStage.extractingPdf);
    final extracted = await uploader.extractUpload(
      request: DocumentExtractionRequest(
        documentImportId: document.id,
        fileName: document.fileName,
        byteSize: document.byteSize,
      ),
      pdfBytes: bytes,
    );

    return _generate(
      FlashcardGenerationRequest(
        documentImportId: document.id,
        sections: extracted.sections,
        desiredCount: desiredCount.clamp(1, _config.maxGeneratedCards),
        difficulty: difficulty,
        questionStyle: questionStyle,
      ),
      onStage,
    );
  }

  /// True when generation runs entirely on this device.
  bool get generatesOnDevice => identical(_generator, _fallbackGenerator);

  Future<GeneratedFlashcardValidationResult> _generate(
    FlashcardGenerationRequest request,
    GenerationStageListener? onStage,
  ) async {
    onStage?.call(GenerationStage.generating);
    try {
      return await _generator.generate(request);
    } on AppException {
      if (identical(_generator, _fallbackGenerator)) {
        rethrow;
      }
      onStage?.call(GenerationStage.fallingBackOnDevice);
      return _fallbackGenerator.generate(request);
    } catch (_) {
      onStage?.call(GenerationStage.fallingBackOnDevice);
      return _fallbackGenerator.generate(request);
    }
  }
}

int defaultDesiredCount(AppConfig config) =>
    config.maxGeneratedCards.clamp(1, FieldLimits.pageSize);
