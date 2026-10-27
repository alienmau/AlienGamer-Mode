# Publicación 1.9.1 — 2026-10-26

Estado: **publicado y verificado en GitHub y los tres hilos** el 2026-10-26, hora de México. Primero se publicó GitHub y después una respuesta por hilo existente; no se crearon hilos duplicados.

## Registro de publicación verificado

- GitHub, Latest: https://github.com/alienmau/AlienGamer-Mode/releases/tag/v1.9.1
- Código de la versión: `975d1b32fd9d9f4a12fe5174187d71938b5fdc96`.
- Rainmeter, inglés: https://forum.rainmeter.net/viewtopic.php?p=246582#p246582 — respuesta visible con ocho mejoras, descarga, guía HTTPS e imágenes.
- HWiNFO, inglés: https://www.hwinfo.com/forum/posts/53498/ — respuesta #9; contenido e imágenes verificados tras envío.
- Reddit r/PC_Gamer, español: https://www.reddit.com/r/PC_Gamer/comments/1we2ksb/comment/19rpptmvwmapw/ — comentario verificado al abrir su enlace permanente; contador de comentarios pasó de seis a siete. Enlaces a capturas.
- Comprobantes locales: `build/rainmeter-1.9.1-published.png`, `build/hwinfo-1.9.1-published.png`, `build/reddit-1.9.1-published.png`. No se suben capturas de sesión al repositorio.

## Instalador publicado

- `AlienGamerMode-Setup-1.9.1.exe`, versión de producto `1.9.1.0`, **12244750 bytes**.
- SHA-256: `9DE74F86A0F6A29B1126918158A7CE8A818F417513B676878B55F01D0EED225C`.
- EXE y archivo `.sha256.txt` subidos. El digest proporcionado por GitHub coincide con el SHA-256 local; `draft=false` y Latest verificados por API pública.
- Paquete recompilado con README ES/EN actualizados y notas definitivas; conserva código/interfaz de mantenimiento. Las imágenes de `release-1.9.0` se reutilizan explícitamente como interfaz vigente sin rediseño nuevo.
- `Test-AlienGamerMode.ps1` volvió a pasar tras actualizar la comprobación de versión de 1.9.0 a 1.9.1.
- El primer publicador bajo Windows PowerShell 5.1 quedó detenido en consultas previas a la subida. Se terminó exclusivamente ese proceso identificado y se reintentó idempotentemente con PowerShell 7; se verificaron los activos y publicación. No se reemplazaron activos publicados anteriores.
- Siguen pendientes la instalación íntegra en máquina limpia, revisión de cierres heredados y prueba prolongada; se declaran en las notas y avisos.

## Texto inglés — Rainmeter y HWiNFO

AlienGamer Mode 1.9.1 — mobile dashboard stability and security update

I'm the project author. This maintenance release improves the phone/tablet dashboard and display configuration. Keep your game on your main screen and check available PC sensors on a device on the same LAN, including mobile-only setups.

Eight main improvements:
1. Fixes a false display-editor startup error after disabling a display, saving, reopening and enabling it. Readiness is tracked correctly; close waits are bounded and saves apply once.
2. Fixes maintenance recovery using an older configuration context: recovery now uses and verifies the desktop user's current settings/QR, without regenerating certificates.
3. Layout saves preserve newer hardware, language and mobile/HTTPS settings. Custom/thermal backgrounds are covered in mobile-only and combined regression cases.
4. Shares one sensor snapshot per second between requests; health checks no longer read the HWiNFO inventory. A short synthetic test changed 139 reads/139 requests to 19 reads/140 requests; no new gaming performance benchmark is claimed.
5. Validates shared-memory section bounds and correctly releases abandoned mutex ownership.
6. Hardens Host checks, total request deadlines and the script content policy while retaining custom local MP3 support.
7. Prevents overlapping mobile requests and recovers after stalled connections/timeouts.
8. Protects installed code with administrator/SYSTEM write access and standard-user read/execute permissions.

Updating while retaining the same user's data and HTTPS authority should not require reinstalling the phone's CA. Deleting the HTTPS identity does require installing the new certificate. Follow the guide, verify the fingerprint and require “Connection is secure”; never bypass red warnings.

32 regression suites passed, plus a read-only installed HTTPS check. A complete clean-machine install, prolonged resource measurements, legacy process-ownership shutdown review and additional physical devices remain open. The interface is unchanged; screenshots use test readings without private QR links.

Installer, SHA-256 and detailed English/Spanish notes:
https://github.com/alienmau/AlienGamer-Mode/releases/tag/v1.9.1

HTTPS guide:
https://github.com/alienmau/AlienGamer-Mode/blob/v1.9.1/docs/MOBILE-HTTPS-GUIDE.md

Mobile dashboard (test data):
https://raw.githubusercontent.com/alienmau/AlienGamer-Mode/v1.9.1/docs/images/release-1.9.0/mobile-landscape.png

Display editor (test data):
https://raw.githubusercontent.com/alienmau/AlienGamer-Mode/v1.9.1/docs/images/release-1.9.0/display-editor.png

## Texto español — Reddit r/PC_Gamer

AlienGamer Mode 1.9.1: actualización de estabilidad y seguridad. Soy el autor.

Si sólo tienes un monitor, puedes seguir jugando en tu pantalla principal y consultar el estado de tu PC desde un celular o tablet en la misma red local. Esta entrega refuerza ese modo móvil y la configuración de pantallas.

Incluye ocho grupos de mejoras: corrige el falso error al guardar/reactivar pantallas; recupera el servicio móvil con la configuración correcta del usuario; conserva ajustes recientes al guardar; comparte las lecturas de sensores por segundo; mejora los límites y liberación de recursos de memoria compartida; refuerza las solicitudes y protección web; evita consultas móviles acumuladas y recupera la conexión; protege los archivos instalados con permisos de administrador.

En una prueba sintética corta se pasó de 139 lecturas/139 solicitudes a 19 lecturas/140 solicitudes. No es un benchmark de FPS ni una promesa de consumo durante juegos.

Si actualizas conservando tus datos y la misma autoridad HTTPS, no deberías reinstalar el certificado del celular. Si borras la identidad HTTPS para empezar totalmente desde cero, sí debes instalar el nuevo. Verifica la huella e instala como CA, no Wi-Fi; Chrome debe indicar “La conexión es segura”. No ignores avisos rojos.

Pasaron 32 suites de pruebas y una comprobación HTTPS instalada. Aún falta la instalación completa en máquina limpia, pruebas prolongadas y otras revisiones de cierre/dispositivos. Se conserva el diseño actual, el temporizador compartido y las alarmas PC/móvil.

Descarga, SHA-256 y notas detalladas ES/EN:
https://github.com/alienmau/AlienGamer-Mode/releases/tag/v1.9.1

Guía HTTPS:
https://github.com/alienmau/AlienGamer-Mode/blob/v1.9.1/docs/MOBILE-HTTPS-GUIDE.md

Vista móvil y editor (interfaces implementadas con datos de prueba, sin QR privados):
https://raw.githubusercontent.com/alienmau/AlienGamer-Mode/v1.9.1/docs/images/release-1.9.0/mobile-landscape.png
https://raw.githubusercontent.com/alienmau/AlienGamer-Mode/v1.9.1/docs/images/release-1.9.0/display-editor.png
