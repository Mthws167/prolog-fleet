import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tokens.dart';

typedef PickedFile = ({Uint8List bytes, String name});

/// Acesso a arquivos do aparelho (escolher e salvar). Fica atrás de um provider para que os testes
/// substituam o seletor nativo, que um teste automatizado não consegue operar.
abstract class FileGateway {
  Future<PickedFile?> pick(List<String> extensions);
  Future<void> save(Uint8List bytes, String fileName);
}

class DeviceFileGateway implements FileGateway {
  @override
  Future<PickedFile?> pick(List<String> extensions) async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: extensions);
    if (file == null) return null;
    return (bytes: await file.readAsBytes(), name: file.name);
  }

  /// Na Web, dispara o download do navegador.
  @override
  Future<void> save(Uint8List bytes, String fileName) async {
    final dot = fileName.lastIndexOf('.');
    final name = dot > 0 ? fileName.substring(0, dot) : fileName;
    final ext = dot > 0 ? fileName.substring(dot + 1) : '';
    await FileSaver.instance.saveFile(name: name, bytes: bytes, fileExtension: ext);
  }
}

final fileGatewayProvider = Provider<FileGateway>((ref) => DeviceFileGateway());

/// Escolhe um arquivo validando extensão e tamanho antes do envio (como o FileDropzone do React).
/// A API valida o tipo de novo pelo conteúdo (magic bytes).
Future<PickedFile?> pickFile(
  FileGateway gateway, {
  required List<String> extensions,
  required int maxSizeMb,
  required void Function(String) onReject,
}) async {
  final file = await gateway.pick(extensions);
  if (file == null) return null;
  final name = file.name.toLowerCase();
  final extension = name.contains('.') ? name.split('.').last : '';
  if (!extensions.contains(extension)) {
    onReject('Tipo de arquivo não permitido. Aceitos: ${extensions.map((e) => '.$e').join(', ')}');
    return null;
  }
  if (file.bytes.length > maxSizeMb * 1024 * 1024) {
    onReject('Arquivo maior que $maxSizeMb MB');
    return null;
  }
  return file;
}

class UploadButton extends StatelessWidget {
  const UploadButton({super.key, required this.label, required this.hint, required this.onPressed, this.busy = false});

  final String label;
  final String hint;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: busy ? null : onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(AppSpace.s4),
        side: const BorderSide(color: AppColors.blue300, style: BorderStyle.solid),
      ),
      child: Column(
        children: [
          busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.upload_file),
          const SizedBox(height: AppSpace.s1),
          Text(busy ? 'Enviando...' : label),
          Text(hint, style: const TextStyle(fontSize: 12, color: AppColors.textSubtle, fontWeight: FontWeight.w400)),
        ],
      ),
    );
  }
}
