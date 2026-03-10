import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class PdfShareService {
  /// Downloads PDF from [pdfUrl] (presigned MinIO URL) to a temp file
  /// then opens the native share sheet.
  /// [fileName] e.g. "Devis-2025-001.pdf"
  static Future<void> shareFromUrl(
    BuildContext context, {
    required String pdfUrl,
    required String fileName,
  }) async {
    final box = context.findRenderObject() as RenderBox?;
    try {
      // Download to temp file
      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}/$fileName';
      final file = File(filePath);

      final dio = Dio();
      await dio.download(pdfUrl, filePath);

      // Share
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf')],
        subject: fileName.replaceAll('.pdf', ''),
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (e) {
      rethrow;
    }
  }
}
