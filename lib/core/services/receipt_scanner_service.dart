import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../models/categoria_model.dart';
import '../../models/receipt_scan_result.dart';
import 'receipt_category_classifier.dart';
import 'receipt_ocr_service.dart';
import 'receipt_parser.dart';

enum ReceiptImageSource { camera, gallery }

/// Orquestra captura de imagem, OCR, parsing e classificação de categoria.
class ReceiptScannerService {
  final ImagePicker _imagePicker;
  final ReceiptOcrService _ocrService;
  final ReceiptParser _parser;
  final ReceiptCategoryClassifier _classifier;

  ReceiptScannerService({
    ImagePicker? imagePicker,
    ReceiptOcrService? ocrService,
    ReceiptParser? parser,
    ReceiptCategoryClassifier? classifier,
  })  : _imagePicker = imagePicker ?? ImagePicker(),
        _ocrService = ocrService ?? ReceiptOcrService(),
        _parser = parser ?? ReceiptParser(),
        _classifier = classifier ?? ReceiptCategoryClassifier();

  Future<File?> capturarImagem(ReceiptImageSource source) async {
    if (source == ReceiptImageSource.camera) {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        throw ReceiptScannerException(
          'Permissão da câmera negada. Habilite nas configurações do dispositivo.',
          tipo: ReceiptScannerErrorType.permissaoNegada,
        );
      }
    }

    final picked = await _imagePicker.pickImage(
      source: source == ReceiptImageSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: 85,
    );

    if (picked == null) return null;
    return File(picked.path);
  }

  Future<ReceiptScanResult> processarImagem(
    File imageFile, {
    required List<CategoriaModel> categorias,
  }) async {
    final texto = await _ocrService.extrairTexto(imageFile);

    if (texto.trim().isEmpty) {
      throw ReceiptScannerException(
        'Não foi possível ler texto na imagem. Tente outra foto com melhor iluminação.',
        tipo: ReceiptScannerErrorType.textoIlegivel,
      );
    }

    final parsed = _parser.parse(texto);
    final categoria = _classifier.classificar(
      categorias: categorias,
      estabelecimento: parsed.estabelecimento,
      textoBruto: parsed.textoBruto,
    );

    return parsed.copyWith(
      categoriaIdSugerida: categoria?.id,
      categoriaNomeSugerida: categoria?.nome,
    );
  }

  Future<ReceiptScanResult?> escanear({
    required ReceiptImageSource source,
    required List<CategoriaModel> categorias,
  }) async {
    final image = await capturarImagem(source);
    if (image == null) return null;
    return processarImagem(image, categorias: categorias);
  }

  Future<void> dispose() => _ocrService.dispose();
}

enum ReceiptScannerErrorType {
  permissaoNegada,
  textoIlegivel,
  generico,
}

class ReceiptScannerException implements Exception {
  final String message;
  final ReceiptScannerErrorType tipo;

  const ReceiptScannerException(
    this.message, {
    this.tipo = ReceiptScannerErrorType.generico,
  });

  @override
  String toString() => message;
}
