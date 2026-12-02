import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../services/realtime_service.dart';
import 'brand.dart';
import 'ui.dart';

/// Controlador para recargar una [PaginatedList] desde fuera (tras crear/editar).
class PaginatedListController {
  VoidCallback? _reload;
  void reload() => _reload?.call();
}

/// Lista paginada con scroll infinito, "deslizar para recargar", estados vacíos/error
/// y recarga automática con los eventos de tiempo real.
class PaginatedList<T> extends StatefulWidget {
  const PaginatedList({
    super.key,
    required this.fetch,
    required this.itemBuilder,
    this.controller,
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyText = 'No hay registros.',
    this.header,
    this.onPageLoaded,
    this.syncOn = const {'tick', 'pedido', 'reserva', 'producto'},
    this.gridMaxExtent,
    this.gridAspectRatio = 0.72,
  });

  /// Si se indica, los elementos se muestran en grilla (p. ej. tarjetas con foto).
  final double? gridMaxExtent;
  final double gridAspectRatio;

  final Future<PageResult<T>> Function(int page) fetch;
  final Widget Function(BuildContext, T) itemBuilder;
  final PaginatedListController? controller;
  final IconData emptyIcon;
  final String emptyText;
  final Widget? header;
  final void Function(PageResult<T> page)? onPageLoaded;
  final Set<String> syncOn;

  @override
  State<PaginatedList<T>> createState() => _PaginatedListState<T>();
}

class _PaginatedListState<T> extends State<PaginatedList<T>> {
  final _items = <T>[];
  final _scroll = ScrollController();
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;
  StreamSubscription? _sync;

  /// Cambia en cada recarga completa: las respuestas de cargas anteriores se descartan
  /// (evita duplicados cuando una recarga manual coincide con un evento en tiempo real).
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    widget.controller?._reload = _recargar;
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _cargarMas();
    });
    _sync = context.read<RealtimeService>().events.where((e) => widget.syncOn.contains(e.tipo)).listen((_) => _recargar(silencioso: true));
    _recargar();
  }

  @override
  void didUpdateWidget(covariant PaginatedList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    widget.controller?._reload = _recargar;
  }

  @override
  void dispose() {
    _sync?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _recargar({bool silencioso = false}) async {
    if (!silencioso) {
      _gen++;
      setState(() {
        _loading = false;
        _items.clear();
        _page = 0;
        _hasMore = true;
        _error = null;
      });
      await _cargarMas();
      return;
    }
    // Refresco silencioso: vuelve a pedir las páginas ya cargadas sin limpiar la pantalla.
    if (_loading) return;
    final gen = _gen;
    try {
      final paginas = _page < 1 ? 1 : _page;
      final nuevos = <T>[];
      PageResult<T>? ultima;
      for (var p = 1; p <= paginas; p++) {
        ultima = await widget.fetch(p);
        nuevos.addAll(ultima.items);
        if (!ultima.hasMore) break;
      }
      if (!mounted || ultima == null || gen != _gen) return;
      widget.onPageLoaded?.call(ultima);
      setState(() {
        _items
          ..clear()
          ..addAll(nuevos);
        _hasMore = ultima!.hasMore;
        _error = null;
      });
    } catch (_) {
      // Si falla un refresco en segundo plano se conserva lo que había.
    }
  }

  Future<void> _cargarMas() async {
    if (_loading || !_hasMore) return;
    final gen = _gen;
    setState(() => _loading = true);
    try {
      final r = await widget.fetch(_page + 1);
      if (!mounted || gen != _gen) return;
      widget.onPageLoaded?.call(r);
      setState(() {
        _page = r.currentPage;
        _hasMore = r.hasMore;
        _items.addAll(r.items);
      });
    } catch (e) {
      if (mounted && gen == _gen) setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted && gen == _gen) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_error != null && _items.isEmpty) {
      body = ListView(children: [
        if (widget.header != null) widget.header!,
        SizedBox(height: 400, child: ErrorView(mensaje: _error!, onRetry: _recargar)),
      ]);
    } else if (_items.isEmpty && _loading) {
      body = ListView(children: [
        if (widget.header != null) widget.header!,
        const SizedBox(height: 300, child: Center(child: CircularProgressIndicator())),
      ]);
    } else if (_items.isEmpty) {
      body = ListView(children: [
        if (widget.header != null) widget.header!,
        SizedBox(height: 400, child: EmptyState(icono: widget.emptyIcon, texto: widget.emptyText)),
      ]);
    } else if (widget.gridMaxExtent != null) {
      body = CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (widget.header != null) SliverToBoxAdapter(child: widget.header!),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: widget.gridMaxExtent!,
                childAspectRatio: widget.gridAspectRatio,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => EntradaAnimada(key: ValueKey(_items[i]), index: i, child: widget.itemBuilder(ctx, _items[i])),
                childCount: _items.length,
              ),
            ),
          ),
          if (_hasMore) const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))),
        ],
      );
    } else {
      final offset = widget.header != null ? 1 : 0;
      body = ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 88),
        itemCount: _items.length + offset + (_hasMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (offset == 1 && i == 0) return widget.header!;
          final idx = i - offset;
          if (idx >= _items.length) {
            return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
          }
          return EntradaAnimada(key: ValueKey(_items[idx]), index: idx, child: widget.itemBuilder(ctx, _items[idx]));
        },
      );
    }
    return RefreshIndicator(onRefresh: () => _recargar(), child: body);
  }
}
