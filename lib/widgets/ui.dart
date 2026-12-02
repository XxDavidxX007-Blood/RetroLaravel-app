import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../screens/auth/server_config_screen.dart';

void mostrarMensaje(BuildContext context, String mensaje, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor:
            error ? Theme.of(context).colorScheme.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

String mensajeDeError(Object e) =>
    e is ApiException ? e.displayMessage : 'Ocurrió un error inesperado.';

/// Ejecuta una acción mostrando el mensaje de la API.
/// Devuelve true si la acción terminó correctamente.
Future<bool> ejecutar(
  BuildContext context,
  Future<String?> Function() accion,
) async {
  try {
    final msg = await accion();
    if (context.mounted && msg != null && msg.isNotEmpty) {
      mostrarMensaje(context, msg);
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      mostrarMensaje(context, mensajeDeError(e), error: true);
    }
    return false;
  }
}

Future<bool> confirmar(
  BuildContext context,
  String titulo,
  String mensaje, {
  String accion = 'Confirmar',
  bool peligro = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Theme.of(ctx).colorScheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: RetroColors.gold.withValues(alpha: 0.22),
        ),
      ),
      title: Text(
        titulo,
        style: Theme.of(ctx).textTheme.titleLarge,
      ),
      content: Text(
        mensaje,
        style: Theme.of(ctx).textTheme.bodyMedium,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: peligro
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error,
                  foregroundColor: Colors.white,
                )
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(accion),
        ),
      ],
    ),
  );

  return r ?? false;
}

/// Chip visual para estados de pedidos, reservas, inventario y usuarios.
class EstadoChip extends StatelessWidget {
  const EstadoChip(this.estado, {super.key});

  final String? estado;

  @override
  Widget build(BuildContext context) {
    final original = estado ?? '—';
    final e = original.toLowerCase();

    final Color color = switch (e) {
      _ when e.contains('pendiente') =>
        const Color(0xFFE7A84B),
      _ when e.contains('prepara') =>
        const Color(0xFF78A9DC),
      _ when e.contains('listo') ||
          e.contains('confirmada') ||
          e.contains('confirmado') =>
        const Color(0xFF65B9A3),
      _ when e.contains('entregado') ||
          e.contains('completada') ||
          e.contains('completado') ||
          (e.contains('activo') && !e.contains('inactivo')) =>
        const Color(0xFF78B985),
      _ when e.contains('con_stock') =>
        const Color(0xFF78B985),
      _ when e.contains('stock_bajo') =>
        const Color(0xFFE7A84B),
      _ when e.contains('cancel') ||
          e.contains('sin_stock') ||
          e.contains('inactivo') ||
          e.contains('no asisti') =>
        const Color(0xFFE17D78),
      _ => const Color(0xFFAAA39A),
    };

    final texto = switch (e) {
      'con_stock' => 'Con stock',
      'stock_bajo' => 'Stock bajo',
      'sin_stock' => 'Sin stock',
      _ => original,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: color.withValues(alpha: 0.28),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            texto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 11,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icono,
    required this.texto,
    this.accion,
  });

  final IconData icono;
  final String texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: RetroColors.gold.withValues(alpha: 0.09),
                shape: BoxShape.circle,
                border: Border.all(
                  color: RetroColors.gold.withValues(alpha: 0.18),
                ),
              ),
              child: Icon(
                icono,
                size: 38,
                color: RetroColors.goldLight,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: cs.onSurface.withValues(alpha: 0.78),
                    fontWeight: FontWeight.w500,
                  ),
            ),
            if (accion != null) ...[
              const SizedBox(height: 20),
              accion!,
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorView extends StatefulWidget {
  const ErrorView({
    super.key,
    required this.mensaje,
    required this.onRetry,
    this.mostrarAccionesRed = true,
  });

  final String mensaje;
  final VoidCallback onRetry;
  final bool mostrarAccionesRed;

  @override
  State<ErrorView> createState() => _ErrorViewState();
}

class _ErrorViewState extends State<ErrorView> {
  bool _buscando = false;

  T? _leerOpcional<T>() {
    try {
      return context.read<T>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _buscarServidor() async {
    final api = _leerOpcional<ApiClient>();
    final config = _leerOpcional<AppConfig>();
    if (api == null) return;

    setState(() => _buscando = true);
    final ok = await api.descubrirServidor();
    if (!mounted) return;
    setState(() => _buscando = false);

    final servidor = config?.servidorLegible ?? '';
    mostrarMensaje(
      context,
      ok
          ? 'Servidor encontrado en $servidor.'
          : 'No se encontró ningún servidor en la red local${servidor.isNotEmpty ? ' (actual: $servidor)' : ''}.',
      error: !ok,
    );
    if (ok) widget.onRetry();
  }

  Future<void> _cambiarIp() async {
    final api = _leerOpcional<ApiClient>();
    final config = _leerOpcional<AppConfig>();
    final anterior = config?.baseUrl;

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ServerConfigScreen()),
    );
    if (!mounted) return;
    if (config?.baseUrl != anterior || api?.enLinea.value == true) {
      widget.onRetry();
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = _leerOpcional<ApiClient>();
    final config = _leerOpcional<AppConfig>();
    final servidor = config?.servidorLegible;
    final texto = (servidor != null && servidor.isNotEmpty && !widget.mensaje.contains(servidor))
        ? '${widget.mensaje}\n\nServidor actual: $servidor'
        : widget.mensaje;

    return EmptyState(
      icono: Icons.cloud_off_rounded,
      texto: texto,
      accion: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: _buscando ? null : widget.onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Reintentar'),
          ),
          if (widget.mostrarAccionesRed && api != null) ...[
            FilledButton.tonalIcon(
              onPressed: _buscando ? null : _buscarServidor,
              icon: _buscando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.travel_explore),
              label: Text(_buscando ? 'Buscando…' : 'Buscar servidor'),
            ),
            OutlinedButton.icon(
              onPressed: _buscando ? null : _cambiarIp,
              icon: const Icon(Icons.settings_ethernet),
              label: const Text('Cambiar IP'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tarjeta reutilizable de métricas.
/// Mantiene la misma API para no modificar las pantallas que ya la utilizan.
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.titulo,
    required this.valor,
    required this.icono,
    this.color,
  });

  final String titulo;
  final String valor;
  final IconData icono;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? RetroColors.gold;
    final scheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final alturaLimitada =
            constraints.maxHeight.isFinite && constraints.maxHeight < 112;
        final formatoVertical =
            !alturaLimitada && constraints.maxWidth < 220;

        final iconoWidget = Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: c.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: c.withValues(alpha: 0.20),
            ),
          ),
          child: Icon(
            icono,
            color: c,
            size: 21,
          ),
        );

        final valorWidget = FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            valor,
            maxLines: 1,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: formatoVertical ? 23 : 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: scheme.onSurface,
                ),
          ),
        );

        final tituloWidget = Text(
          titulo,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10.5,
                height: 1.25,
                color: scheme.onSurface.withValues(alpha: 0.62),
                fontWeight: FontWeight.w600,
              ),
        );

        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            padding: EdgeInsets.all(formatoVertical ? 13 : 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  scheme.surfaceContainer,
                  scheme.surfaceContainerLow,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: formatoVertical
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          iconoWidget,
                          const Spacer(),
                          Icon(
                            Icons.north_east_rounded,
                            size: 15,
                            color: c.withValues(alpha: 0.65),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          valorWidget,
                          const SizedBox(height: 4),
                          tituloWidget,
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      iconoWidget,
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            valorWidget,
                            const SizedBox(height: 4),
                            tituloWidget,
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
