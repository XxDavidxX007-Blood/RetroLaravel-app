import 'dart:io';

/// Devuelve IPs vecinas (/24) de las interfaces IPv4 locales activas
/// para poder encontrar el servidor aunque su IP DHCP haya cambiado.
Future<List<String>> ipsSubredLocal() async {
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
      includeLinkLocal: false,
    );

    bool esInterfazIgnorable(String nombre) {
      final n = nombre.toLowerCase();
      return n.startsWith('rmnet') ||
          n.startsWith('ccmni') ||
          n.startsWith('pdp') ||
          n.startsWith('tun') ||
          n.startsWith('tap') ||
          n.startsWith('wg') ||
          n.startsWith('ppp') ||
          n.startsWith('dummy');
    }

    int prioridadInterfaz(String nombre, String ip) {
      final n = nombre.toLowerCase();
      final esWifiOLan = n.startsWith('wlan') ||
          n.startsWith('wlp') ||
          n.startsWith('wifi') ||
          n.startsWith('ap') ||
          n.startsWith('eth') ||
          n.startsWith('en') ||
          n.startsWith('rndis') ||
          n.startsWith('usb');
      if (esWifiOLan && ip.startsWith('192.168.')) return 0;
      if (esWifiOLan) return 1;
      if (ip.startsWith('192.168.')) return 2;
      return 3;
    }

    bool esPrivadaLan(List<String> partes) {
      final a = int.tryParse(partes[0]) ?? -1;
      final b = int.tryParse(partes[1]) ?? -1;
      if (a == 192 && b == 168) return true;
      if (a == 10) return true;
      if (a == 172 && b >= 16 && b <= 31) return true;
      return false;
    }

    final candidatas = <({int prioridad, String prefijo, String propia})>[];
    final vistos = <String>{};

    for (final iface in interfaces) {
      if (esInterfazIgnorable(iface.name)) continue;
      for (final addr in iface.addresses) {
        final partes = addr.address.split('.');
        if (partes.length != 4 || !esPrivadaLan(partes)) continue;
        final prefijo = '${partes[0]}.${partes[1]}.${partes[2]}';
        if (!vistos.add(prefijo)) continue;
        candidatas.add((
          prioridad: prioridadInterfaz(iface.name, addr.address),
          prefijo: prefijo,
          propia: addr.address,
        ));
      }
    }

    candidatas.sort((a, b) => a.prioridad.compareTo(b.prioridad));

    final ips = <String>[];
    for (final subred in candidatas.take(4)) {
      for (var i = 1; i <= 254; i++) {
        final ip = '${subred.prefijo}.$i';
        if (ip != subred.propia) ips.add(ip);
      }
    }

    return ips;
  } catch (_) {
    return const [];
  }
}

/// Traduce errores de socket a una causa legible para el usuario.
String? describirErrorRed(Object error) {
  if (error is SocketException) {
    final msg = error.message.toLowerCase();
    final osMsg = (error.osError?.message ?? '').toLowerCase();
    final texto = '$msg $osMsg';

    if (texto.contains('connection refused') || texto.contains('rechaz')) {
      return 'conexión rechazada: el servidor está apagado, usa otro puerto o el firewall lo bloquea';
    }
    if (texto.contains('no route to host') || texto.contains('network is unreachable')) {
      return 'sin ruta en la red Wi-Fi';
    }
    if (texto.contains('timed out')) {
      return 'tiempo de espera agotado';
    }
    if (texto.contains('failed host lookup')) {
      return 'no se pudo resolver la dirección';
    }
    if (error.message.isNotEmpty) return error.message;
  }
  return null;
}
