import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'brand.dart';

/// Foto elegida por el usuario (bytes listos para subir).
class FotoElegida {
  FotoElegida(this.bytes, this.nombre);
  final Uint8List bytes;
  final String nombre;
}

/// Pregunta cámara o galería y devuelve la foto comprimida (máx. 1280 px).
Future<FotoElegida?> elegirFoto(BuildContext context) async {
  final origen = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Tomar foto'), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
        ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Elegir de la galería'), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
      ]),
    ),
  );
  if (origen == null) return null;

  final archivo = await ImagePicker().pickImage(source: origen, maxWidth: 1280, maxHeight: 1280, imageQuality: 85);
  if (archivo == null) return null;
  return FotoElegida(await archivo.readAsBytes(), archivo.name);
}

/// Recuadro de foto editable: muestra la actual (URL) o la nueva elegida, con botón de cámara.
class SelectorFoto extends StatelessWidget {
  const SelectorFoto({super.key, required this.urlActual, required this.nueva, required this.onElegida, this.height = 200});
  final String? urlActual;
  final FotoElegida? nueva;
  final ValueChanged<FotoElegida> onElegida;
  final double height;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final f = await elegirFoto(context);
        if (f != null) onElegida(f);
      },
      child: Stack(children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: SizedBox(
            key: ValueKey(nueva?.nombre ?? urlActual),
            height: height,
            width: double.infinity,
            child: nueva != null
                ? ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.memory(nueva!.bytes, fit: BoxFit.cover))
                : FotoProducto(url: urlActual, height: height, radius: 18, icono: Icons.add_a_photo_outlined),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: FloatingActionButton.small(
            heroTag: null,
            backgroundColor: RetroColors.gold,
            onPressed: () async {
              final f = await elegirFoto(context);
              if (f != null) onElegida(f);
            },
            child: const Icon(Icons.photo_camera),
          ),
        ),
      ]),
    );
  }
}
