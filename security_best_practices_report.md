# Revisión de seguridad — AlienGamer Mode

Fecha de revisión: 2026-10-24, America/Mexico_City. Base publicada: 1.9.0. El parche de siete archivos y las ACL se **desplegaron y verificaron en la instalación local con consentimiento UAC** en la segunda fase; no se ha publicado otro instalador. Los cambios del instalador permanecen en código fuente hasta validar una instalación completa.

## Resumen ejecutivo

Se revisaron el frontend HTML/CSS/JavaScript nativo, límites HTTP/TLS, lector HWiNFO, orquestación PowerShell, hosts C# y flujo del instalador. La skill `security-best-practices` proporciona reglas concretas para JavaScript; PowerShell/C# se revisaron manualmente con la arquitectura del proyecto y pruebas de regresión. No es una certificación ni una prueba de que todo el código carezca de fallos.

Se corrigieron plazos de solicitudes, validación Host, CSP, consultas móviles solapadas, límites de memoria compartida y propiedad del mutex abandonado. Se aplicó protección de permisos a la instalación actual. Quedan pendientes instalación limpia/actualización completa y revisión de rutas heredadas de cierre de procesos. No se encontró ni se ejecutó una cadena de explotación de privilegios.

## Dependencias y Node

- Node de sistema: `C:\Program Files\nodejs\node.exe`, **24.22.1**; npm **11.19.1**. Ya era la LTS de seguridad vigente comprobada, por lo que no se reinstaló ni se afirmó una actualización inexistente.
- [Aviso oficial del 21 de octubre](https://nodejs.org/en/blog/vulnerability/october-2026-security-releases) y [versión 24.22.1](https://nodejs.org/en/blog/release/v24.22.1). Esta versión incorpora las correcciones de DNS/TLS/Brotli/HTTP indicadas por Node. Las pruebas del proyecto usaron el Node de sistema.
- Copia administrada por las herramientas en `.cache/codex-runtimes/.../node/bin/node.exe`: **24.19.0**. Es anterior a ese parche; no se reemplazó manualmente un componente compartido en uso. Su mantenimiento queda separado del código de AlienGamer.
- AlienGamer **no distribuye ni necesita un servidor Node**: el servicio es PowerShell/.NET; Node/Playwright son herramientas de desarrollo. No hay `package.json`/lockfile del producto al que aplicar `npm audit`; no se presenta un falso «0 vulnerabilidades» de npm.
- No se instalaron scanners o skills de terceros desconocidos. Se usaron las skills disponibles de mantenimiento, seguridad y Playwright.

## Hallazgos corregidos en código local

### S-01 · Media · Plazo global de lectura HTTP

- Ubicación: `src/AlienGamer.TimerHttp.psm1:1`, `Read-AGHttpRequest`.
- Evidencia anterior: cada `ReadByte` podía recibir progreso antes de un timeout individual; faltaba un límite agregado de lectura. El puente atiende conexiones secuencialmente.
- Impacto: un cliente de la LAN podría retrasar otros clientes con solicitudes incompletas. No necesita conocer el QR para ocupar una conexión.
- Corrección: presupuesto monotónico total de 3 s, aplicado a cabeceras y cuerpo y al timeout restante de streams compatibles. Se mantienen límites de 8192 bytes de cabeceras/1024 de cuerpo y rechazo de duplicados/chunked.
- Verificación: `Test-HttpSecurity.ps1` con stream lento; `Test-BridgeSecurity.ps1` con socket lento y recuperación del servidor.
- Límite: no elimina toda denegación de servicio por múltiples conexiones, ni constituye rate limiting o un servidor multicliente. La negociación TLS y disponibilidad prolongada requieren más pruebas.

### S-02 · Media, defensa en profundidad · Scripts inline amplios

- Ubicación: `src/AlienGamerBridge.ps1`, `Send-Response`; política en `src/AlienGamer.HttpSecurity.psm1:1`.
- Evidencia anterior: `script-src 'self' 'unsafe-inline'` permitía scripts inline no distinguidos del script legítimo.
- No se demostró un XSS previo: las inserciones HTML del dashboard inspeccionadas se generan con constantes/definiciones internas; los valores de sensores usan texto. No se etiqueta como ejecución remota confirmada.
- Corrección: hashes SHA-256 del contenido exacto de los scripts suministrados; normalización de saltos de línea HTML/Windows. Se conserva CSS inline por las posiciones dinámicas. `object-src 'none'`, `form-action 'self'`, base y frames restringidos.
- Verificación: Playwright carga la respuesta con la política real, funciona el dashboard y un script añadido sin hash no se ejecuta. Valores con markup no crean elementos HTML.

### S-03 · Baja, defensa en profundidad · Host sin validar

- Ubicación: `src/AlienGamer.HttpSecurity.psm1:17`; validación tras leer la solicitud en `src/AlienGamerBridge.ps1`.
- Evidencia anterior: no había comparación explícita de `Host` con el listener.
- Impacto potencial: reducir barreras frente a accesos de origen inesperado/DNS rebinding, especialmente en HTTP. No se ejecutó una explotación de navegador.
- Corrección: IP/puerto exactos para LAN, 127.0.0.1 o localhost con puerto correcto para loopback. No se modifica CORS ni se desactiva validación TLS.
- Verificación: hosts normales aceptados y host ajeno rechazado por el puente real aislado.

### S-04 · Media, disponibilidad local · Memoria compartida y mutex

- Ubicación: `src/AlienGamer.HWiNFO.psm1:23` y `:54`.
- Evidencia: al recibir `AbandonedMutexException`, WaitOne ya concede propiedad, pero la bandera anterior no se actualizaba. También faltaba comprobar el final de cada sección contra la capacidad antes de reservar buffers de registros.
- Corrección: registrar y liberar esa propiedad en `finally`; verificar offsets/tamaños/cantidades con aritmética decimal para evitar overflow y rechazar secciones fuera del mapa.
- Verificación: `Test-HWiNFOMemorySafety.ps1` copia el lector real cambiando **sólo nombres de mapa/mutex a GUID locales de prueba**; 500 lecturas, 50 metadatos inválidos, delta de handles 0 después de calentar éxito/error, y mutex abandonado liberado.
- Límite: no prueba memoria o estabilidad del driver externo ni compatibilidad con todos los inventarios HWiNFO.

## Correcciones funcionales relacionadas

- `src/mobile/index.html:235`: una sola consulta activa, aborto a 5 s y recuperación; evita acumular fetches cuando falla la red. Playwright verifica atasco y recuperación.
- CSP permite `blob:` **sólo para media**, necesario para MP3 propio guardado localmente; no habilita scripts blob, archivos de PC ni medios externos. La prueba usa audio real silenciado y confirma Probar/Detener.
- `src/AlienGamerBridge.ps1:43`: caché acotada a una muestra por segundo, timestamp de adquisición y respuesta independiente; no comparte campos móviles privados con el grabador/escritorio. `/health` deja de consultar inventario.
- `src/Show-AlienGamerLayoutEditor.ps1:500`: guarda sólo sus vistas sobre la configuración actual del disco; no restaura hardware/idioma/móvil antiguos. No se afirma que reproduzca el error de fondo original.

## Despliegue local y validación pendiente de instalación completa

### S-05 · Media, endurecimiento · Escritura en directorios de programa

- Observación de sólo lectura: `C:\ProgramData\AlienGamerMode` y carpetas App/assets heredan permiso Write para Usuarios. **El archivo AlienGamerSensorHost.exe no concedía escritura a Usuarios y su propietario era Administradores.** No se ha demostrado sustitución del ejecutable ni escalada de privilegios; no se comunica como una vulnerabilidad alta confirmada.
- Riesgo: permitir crear archivos en directorios de una aplicación con tarea elevada aumenta la superficie de carga de archivos auxiliares y manipulación de futuras actualizaciones.
- Preparado: `src/AlienGamer.InstallationSecurity.psm1:1`/`:15`, llamado en `installer/Install-AlienGamerMode.ps1:302`/`:313`, crea ACL protegidas con propietario Administradores, control total Administradores/SYSTEM y lectura/ejecución Usuarios. Rechaza reparse points. Los datos editables siguen en LocalAppData.
- Verificación unitaria: `Test-InstallationSecurity.ps1` comprueba las ACL construidas y la integración antes de registrar la tarea sin cambiar permisos reales. En una segunda fase, `installer/Update-Maintenance.ps1` se ejecutó con consentimiento UAC y verificó todas las ACL del árbol instalado; los siete archivos coinciden por hash con el código fuente. Se respaldaron archivos/ACL previos. Falta instalación completa, usuario estándar y máquina limpia.

## Pendientes de seguridad/robustez

### S-06 · Media, integridad de ciclo de vida · PID y cierres por nombre

- Ubicaciones: `src/Stop-AlienGamerMode.ps1:27`, `:42`/`:43`; `src/Uninstall-AlienGamerMode.ps1:25`; rutas equivalentes de agente/instalador.
- Evidencia: hay fallback que detiene un PID leído de archivo, o procesos HWiNFO/Rainmeter por nombre, sin verificar siempre identidad/instancia/propiedad.
- Impacto: PID obsoleto/manipulado o proceso externo podría ser detenido; no es una toma remota del equipo demostrada. El host nativo ya evita apropiarse de HWiNFO preexistente, pero algunas rutas heredadas no conservan esa distinción.
- Próxima corrección: seguimiento de procesos iniciados por AlienGamer y verificación PID+identidad+inicio; cierre cooperativo con timeout y terminación forzada sólo del proceso propio. No retirar el fallback a ciegas. Se difiere la prueba instalada porque el usuario está jugando.

### S-07 · Baja, defensa adicional · Servicio secuencial y registros

El límite agregado acota solicitudes lentas, pero no garantiza disponibilidad bajo carga deliberada. Revisar presupuesto de handshake, límite de concurrencia/tasa y rotación de logs antes de exposición más amplia. No abrir el servicio a Internet.

## Límites de la auditoría

**Rectificación posterior del contexto de aceptación:** el usuario reportó fallo de QR pese a las pruebas anteriores. Se detectó que el puente lanzado desde herramientas leía una copia antigua de configuración distinta de la sesión normal. Se recuperó con una tarea interactiva limitada, sin elevar el servicio ni cambiar permisos/red/confianza; el editor instalado y HTTPS se verificaron desde ese contexto y el QR/enlace resultaron visibles. No se consideran las comprobaciones previas desde herramientas una prueba extremo a extremo de la sesión del usuario. Procedimiento y evidencia: sección «Incidencia posterior» de `docs/MAINTENANCE-2026-10-24.md`.

Primera fase: sólo fixtures y auditoría, sin alterar la instalación. Segunda fase autorizada: siete archivos/ACL aplicados con UAC y reinicio únicamente del puente; no se reiniciaron juego, agente, HWiNFO, Rainmeter ni Windows. No se cambiaron credenciales, se instalaron raíces de confianza o se abrió un puerto LAN nuevo. HTTPS real se comprobó con pin del certificado esperado y validación de nombre, sin instalar confianza o ignorar avisos del navegador; el QR y la CA existentes se conservaron. Una medición real de 180 s es preliminar, no una prueba de ausencia de fugas. No hubo reinstalación completa, análisis del driver o auditoría binaria de dependencias externas. No se puede garantizar que todo esté programado correctamente o que no existan otras vulnerabilidades. Resultados y límites actualizados en `docs/MAINTENANCE-2026-10-24.md`.
