import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Copa dorada de Retro Restaurant con una entrada animada (escala + brillo).
class RetroLogo extends StatefulWidget {
  const RetroLogo({super.key, this.size = 96, this.conTexto = true, this.latido = false});
  final double size;
  final bool conTexto;

  /// Repite un pulso suave (para la pantalla de carga).
  final bool latido;

  @override
  State<RetroLogo> createState() => _RetroLogoState();
}

class _RetroLogoState extends State<RetroLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    widget.latido ? _c.repeat(reverse: true) : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entrada = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.scale(
          scale: widget.latido ? 0.94 + 0.06 * _c.value : 0.6 + 0.4 * entrada.value,
          child: Opacity(opacity: widget.latido ? 1 : _c.value.clamp(0, 1), child: child),
        ),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RetroColors.gradienteNoche,
            border: Border.all(color: RetroColors.gold.withValues(alpha: 0.6), width: 1.5),
            boxShadow: [BoxShadow(color: RetroColors.gold.withValues(alpha: 0.28), blurRadius: 28, spreadRadius: 2)],
          ),
          padding: EdgeInsets.all(widget.size * 0.2),
          child: Image.asset('assets/branding/copa.png'),
        ),
      ),
      if (widget.conTexto) ...[
        const SizedBox(height: 14),
        FadeTransition(
          opacity: CurvedAnimation(parent: _c, curve: const Interval(0.35, 1)),
          child: Column(children: [
            Text('RETRO', style: Theme.of(context).textTheme.headlineMedium?.copyWith(letterSpacing: 6)),
            ShaderMask(
              shaderCallback: (r) => RetroColors.gradienteOro.createShader(r),
              child: const Text('R E S T A U R A N T', style: TextStyle(color: Colors.white, letterSpacing: 3, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ],
    ]);
  }
}

/// Foto de producto con caché, brillo mientras carga y aparición suave.
class FotoProducto extends StatelessWidget {
  const FotoProducto({super.key, required this.url, this.width, this.height, this.radius = 0, this.icono = Icons.restaurant});
  final String? url;
  final double? width;
  final double? height;
  final double radius;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget vacio() => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(gradient: RetroColors.gradienteNoche, borderRadius: BorderRadius.circular(radius)),
          child: Icon(icono, color: RetroColors.gold.withValues(alpha: 0.7), size: (height ?? 64) * 0.35),
        );

    if (url == null || url!.isEmpty) return vacio();

    // En la versión web las fotos vienen de otro origen (sin CORS): se usa <img> como respaldo.
    if (kIsWeb) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.network(
          url!,
          width: width,
          height: height,
          fit: BoxFit.cover,
          webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
          loadingBuilder: (_, child, progreso) =>
              progreso == null ? child : _Brillo(width: width, height: height, color: cs.surfaceContainerHigh),
          errorBuilder: (_, _, _) => vacio(),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CachedNetworkImage(
        imageUrl: url!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 450),
        placeholder: (_, _) => _Brillo(width: width, height: height, color: cs.surfaceContainerHigh),
        errorWidget: (_, _, _) => vacio(),
      ),
    );
  }
}

class _Brillo extends StatefulWidget {
  const _Brillo({this.width, this.height, required this.color});
  final double? width;
  final double? height;
  final Color color;

  @override
  State<_Brillo> createState() => _BrilloState();
}

class _BrilloState extends State<_Brillo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-1.5 + 3 * _c.value, 0),
            end: Alignment(-0.5 + 3 * _c.value, 0),
            colors: [widget.color, RetroColors.gold.withValues(alpha: 0.18), widget.color],
          ),
        ),
      ),
    );
  }
}

/// Aparición escalonada (desvanecido + deslizamiento) para elementos de listas y grillas.
class EntradaAnimada extends StatefulWidget {
  const EntradaAnimada({super.key, required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  State<EntradaAnimada> createState() => _EntradaAnimadaState();
}

class _EntradaAnimadaState extends State<EntradaAnimada> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));

  @override
  void initState() {
    super.initState();
    final retraso = Duration(milliseconds: 45 * (widget.index % 12));
    Future.delayed(retraso, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curva = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curva,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(curva),
        child: widget.child,
      ),
    );
  }
}

/// Número que "salta" cada vez que cambia (contadores, totales, carrito).
class ContadorAnimado extends StatelessWidget {
  const ContadorAnimado(this.texto, {super.key, this.style});
  final String texto;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, anim) => ScaleTransition(
        scale: Tween(begin: 0.5, end: 1.0).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutBack)),
        child: FadeTransition(opacity: anim, child: child),
      ),
      child: Text(texto, key: ValueKey(texto), style: style),
    );
  }
}

/// Fondo con degradado nocturno y un halo dorado (login, encabezados).
class FondoRetro extends StatelessWidget {
  const FondoRetro({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: RetroColors.gradienteNoche),
      child: Stack(children: [
        Positioned(
          top: -120,
          right: -80,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [RetroColors.gold.withValues(alpha: 0.22), Colors.transparent]),
            ),
          ),
        ),
        child,
      ]),
    );
  }
}
