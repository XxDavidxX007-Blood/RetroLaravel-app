# Retro Restaurant · App móvil (Flutter)

App móvil del sistema de restaurante. Consume la API REST v1 del proyecto Laravel
(`../Retro-Laravel/sistema_restaurante`, rama `feature/api-movil`).

## Qué incluye

**Clientes**
- Registro e inicio de sesión (token Sanctum guardado en almacenamiento seguro: Keystore / Keychain).
- Menú con búsqueda y categorías, carrito con notas por plato.
- Pedido en mesa, a domicilio o para llevar.
- Mis pedidos y domicilios, con detalle y cancelación mientras estén *Pendiente*.
- Reservas: crear, modificar y eliminar.
- Notificaciones con contador de no leídas.
- Perfil y cierre de sesión.

**Personal (Administrador y Empleado)**
- Dashboard con métricas en vivo (solo admin).
- Pedidos y domicilios: filtros por estado, búsqueda, cambio de estado, cancelación con reintegro de stock y registro de domicilios telefónicos.
- Reservas con resumen del día y sincronización del estado de las mesas.
- Inventario: entradas/salidas, historial, stock bajo, creación y edición.
- Menú, usuarios y reportes (solo admin).

**Sincronización**
- Tiempo real con Laravel Reverb (canales privados `usuarios.{id}` y `restaurante.staff`).
- Si Reverb no está configurado o se cae, la app consulta el servidor cada 15 segundos.

## Estructura

```
lib/
  core/       config (URL de la API), api_client, token_storage, formatos
  models/     User, Producto, Pedido, Reserva, Notificacion, Reporte…
  services/   auth, cliente, admin y realtime (Reverb + polling)
  state/      AuthProvider (sesión y rol), CartProvider (carrito)
  widgets/    lista paginada con recarga automática, chips de estado, diálogos
  screens/    auth/, cliente/, admin/, comun/
```

## Cómo correrla

1. Levanta el backend (desde `Retro-Laravel/sistema_restaurante`):

   ```bash
   php artisan serve --host=0.0.0.0 --port=8000
   ```

   Opcional, para tiempo real:

   ```bash
   php artisan reverb:start --host=0.0.0.0 --port=8080
   ```

2. Instala dependencias y ejecuta la app:

   ```bash
   flutter pub get
   ```

   Emulador de Android (10.0.2.2 es el PC visto desde el emulador; es el valor por defecto):

   ```bash
   flutter run
   ```

   Celular físico en la misma red WiFi (usa la IP de tu PC) y con tiempo real:

   ```bash
   flutter run --dart-define=API_BASE_URL=http://192.168.1.50:8000/api/v1 --dart-define=REVERB_APP_KEY=tu_clave --dart-define=REVERB_PORT=8080
   ```

   La URL y la clave de Reverb también se pueden cambiar dentro de la app, en el ícono
   **Servidor** de la pantalla de login (o en *Perfil → Servidor*), sin recompilar.

3. Usuarios de prueba (creados por los seeders, contraseña `password123`):
   `tovar@gmail.com` (Administrador), `keiner@gmail.com` (Empleado), `alicia@gmail.com` (Cliente).

## Pruebas y análisis

```bash
flutter analyze
```

```bash
flutter test
```

> **Ojo:** la carpeta de usuario contiene `$` (`/home/angel_abril$/…`) y `flutter test` falla al
> compilar por un error del propio Flutter con ese carácter en la ruta. Para correr las pruebas,
> copia el proyecto a una ruta sin `$` (por ejemplo `/tmp/retro_app`) y ejecútalas allí.
> `flutter run` y `flutter build` no tienen este problema.
