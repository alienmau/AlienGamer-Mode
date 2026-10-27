# Registro de revisión — 2026-10-24

## Alcance y estado de entrega

Revisión autorizada de pendientes, seguridad, estructura, muestreo y memoria. Fecha local de referencia: America/Mexico_City. Publicación anterior: **1.9.0**. La primera fase fue de código/pruebas aisladas. En la segunda fase autorizada, **se aplicaron siete archivos y protección de permisos a la instalación local con consentimiento UAC**; se verificaron hashes, HTTPS y datos reales. No se generó/reemplazó el instalador, no se cambió su checksum y no se publicó en GitHub/foros. Véase la evidencia de despliegue al final.

Mientras el usuario juega en ASUS, no se cambia la topología, configuración activa, audio del sistema, procesos del juego/HWiNFO/Rainmeter/AlienGamer, ACL instaladas ni reglas de firewall. Las pruebas usan carpetas únicas bajo `build/tests`; los puentes usan loopback y sensores simulados. Los procesos cerrados por las pruebas son exclusivamente sus workers propios. Las pruebas de audio son silenciadas; los certificados de prueba no se agregan a Root y se eliminan únicamente por sus huellas de fixture.

## Cambios y evidencia

### Guardado del fondo y configuración

Se reprodujo una pérdida de cambios recientes de hardware/idioma: el editor guardaba su snapshot inicial y sólo mezclaba el estado móvil reciente. `Test-LayoutSavePreservation.ps1` falló antes del cambio con «Layout save overwrote newer non-layout configuration» y pasó después. El editor ahora guarda sus `displayViews` sobre la configuración más reciente del disco; un fallo de lectura/JSON aborta sin sustituir el archivo.

Se probaron dinámico → personalizado, color, sólo móvil/ambos y conservación de token/HTTPS. **No se reprodujo el mensaje exacto que había reportado el usuario**; no se declara aquel error concreto resuelto. La combinación de escrituras realmente simultáneas entre distintos diálogos sigue requiriendo revisión adicional.

### Frecuencia de sensores: no confundir animación y adquisición

- Skin: `Update=100` ms, animación a 10 FPS. El WebParser principal usa `UpdateRate=10`: solicitud base cada segundo; las submedidas reutilizan su respuesta.
- Grabador y prebuffer: intervalo predeterminado de 1000 ms. Móvil: polling cada segundo.
- Problema confirmado: cada petición al puente ejecutaba `Get-HWiNFOInventory`, sumando lectores por pantalla, móvil y grabador; `/health` también lo ejecutaba.
- Cambio: snapshot único del puente, máximo una adquisición por segundo, timestamp de muestra conservado y diccionario independiente por respuesta. El temporizador/permiso/RAM móvil se agregan fuera de esa muestra. `/health` informa vida del puente sin leer sensores.
- La consulta del estado del servicio móvil ya tenía un límite de 3 s en `Update-MobileListener`; no se la confundió con el bucle de espera de 40 ms.

### Comparación antes/después aislada

`Test-SensorSampling.ps1`, Windows PowerShell 5.1, dos procesos separados, 3 s de calentamiento y ~20 s por fase. La fuente HWiNFO se sustituye por un contador/inventario mínimo simulado; no hay driver, memoria real de HWiNFO ni carga de juego reproducida. HTTP loopback, intento de petición cada 100 ms más su tiempo de respuesta.

| Medida | Antes | Después |
|---|---:|---:|
| Duración medida | 20,12 s | 20,12 s |
| Peticiones atendidas | 139 | 140 |
| Lecturas de inventario | 139 | 19 |
| Private Bytes al inicio | 152,62 MB | 134,49 MB |
| Private Bytes al final | 86,93 MB | 86,97 MB |
| Cambio de handles | −1 | −1 |
| Cambio de hilos | −1 | −1 |
| CPU acumulada del worker | 0,891 s | 0,703 s |

La reducción de lecturas confirma que se comparte el muestreo. Los valores de CPU/memoria corresponden **sólo a esta fixture y duración**, sensibles al JIT/GC; no son un porcentaje de mejora durante partidas ni una prueba de ausencia de fuga. No se midieron aquí pool del kernel, latencia de sensores reales o consumo del driver.

Evidencia cruda local: `build/tests/sensor-sampling-25187037683b4b2d86ab1dc48dc03a10/summary.json` y CSV por fase. Copia del código anterior al caché: `build/tests/sensor-baseline-820f46f5613d4675887753d2eeddffee`. No publicar archivos de medición real sin revisarlos.

### Recursos del lector de memoria compartida

`Test-HWiNFOMemorySafety.ps1` usa el código real del lector reemplazando sólo nombres de mapa/mutex por GUID locales. Se añadieron comprobaciones del final de cada sección antes de reservar buffers y se corrigió la propiedad concedida por `AbandonedMutexException` para liberarla en `finally`.

Resultado: 500 lecturas válidas + 50 errores por metadatos inválidos, **delta de handles 0** tras calentar las rutas normal/error. Verifica además liberación del mutex abandonado. Una primera medición sin calentar excepciones añadió cinco handles de inicialización; se corrigió la metodología antes de concluir. No hubo cambio de umbral para esconder crecimiento. Esto no prueba el comportamiento del kernel/driver ni de todos los inventarios reales.

### Seguridad y red

Informe completo, severidades, ubicaciones y límites: [auditoría](../security_best_practices_report.md).

- Node de sistema ya era **24.22.1**, LTS de seguridad verificada con fuentes oficiales. No se necesitó reinstalarlo. Todas las pruebas Node de esta revisión usaron esa copia.
- La copia administrada por herramientas era 24.19.0; no se sobrescribió un runtime compartido en uso. No forma parte del instalador/producto AlienGamer.
- HTTP: deadline total, Host restringido, CSP por hashes, `blob:` únicamente para media propia. No se debilitan TLS, origen, token o permisos del temporizador.
- MP3 personalizado probado con la política CSP real, no sólo en un servidor de prueba sin cabeceras.
- Polling móvil con una sola petición activa, aborto a 5 s y recuperación al volver la respuesta.
- Permisos del programa: política protegida preparada para Administradores/SYSTEM y lectura/ejecución de Usuarios. El ejecutable elevado observado era de sólo lectura para Usuarios y propiedad de Administradores; las carpetas permitían crear archivos. No se afirma una escalada de privilegios demostrada. Falta integración elevada antes de distribuir esta modificación.

### Instalación/actualización

`Test-InstallerDataRetention.ps1` ejecuta bloques reales de limpieza del instalador **sólo en archivos fixture** con raíces/objetivos validados. Conserva identidad/certificado público ficticio, preferencias y MP3 de alarma, grabaciones/reportes; elimina generados y respalda el timer antes de reiniciarlo. `Test-OutputDestination` comprueba los tres modos y controles ES/EN. No equivale a ejecutar un instalador completo ni a validar permisos con elevación.

El SHA-256 del instalador 1.9.0 existente sigue siendo `941F914AA8211241D90502A6F677614349A1FEFC796E704A84B60CD7FF59126A`.

## Pruebas registradas

Windows PowerShell 5.1: `Test-LayoutSavePreservation`, `Test-MobileOnly`, `Test-MobilePreferencePreservation`, `Test-OutputDestination`, `Test-InstallerDataRetention`, `Test-SharedTimer`, `Test-TimerAlarm`, `Test-MobileTls` y `-CertificateTest`, `Test-HiddenProcesses`, `Test-ShortcutMigration`, `Test-RuntimeMeasurement`, `Test-AlienGamerMode`, `Test-MobileDashboard` (sin Live), `Test-HttpSecurity`, `Test-BridgeSecurity`, `Test-SensorCache`, `Test-SensorSampling`, `Test-HWiNFOMemorySafety`, `Test-InstallationSecurity`.

Node de sistema 24.22.1/Playwright/Edge headless: `Test-MobileScript`, `Test-MobileTimerColor`, `Test-MobileTimerStartup`, `Test-MobileTimerAudio`, `Test-MobileLayout` (ocho tamaños/orientaciones) y `Test-MobileSecurity`.

No se ejecuta un `npm audit` ficticio: el producto no contiene manifiesto npm. No se instalaron herramientas nuevas.

## Medición real preparada, no realizada

`tests/Measure-AlienGamerRuntime.ps1` observa procesos existentes sin arrancarlos ni consultar sensores: Working Set, Private Bytes, handles, hilos, CPU normalizada y pool paginado/no paginado cuando está disponible. Guarda sólo roles/PID/métricas, nunca líneas de comandos o QR. Su test usa exclusivamente el proceso de prueba.

La ejecución de reconocimiento no encontró procesos activos AlienGamer/HWiNFO/Rainmeter visibles a esa sesión; no se iniciaron. Falta hacer una medición prolongada, idealmente A/B y con contexto de Windows/driver. La herramienta admite duración e intervalo configurables; los datos quedan bajo `build/measurements`.

## Pendientes de entrega y validación

1. Revisar PID/propiedad en rutas de cierre y desinstalación antes de cambiar su fallback.
2. Aplicar/probar permisos con elevación; instalar/actualizar en entorno limpio y comprobar usuario estándar. Sólo fuera de la partida.
3. Prueba real prolongada de memoria/pools/sensores; no declarar «sin fugas» por una prueba corta.
4. Reproducir error original del fondo y validar escritura simultánea de configuración entre ventanas.
5. iOS/iPad/tablets/navegadores físicos, alarmas y wake lock; las emulaciones no sustituyen hardware real.
6. Ventiladores animados únicamente tras disponer de RPM reales.
7. Mantenimiento del runtime Node administrado por herramientas, separado del sistema/producto.
8. Tras validar lo anterior, generar una versión nueva y publicarla sólo cuando el usuario lo solicite; nunca reemplazar silenciosamente el EXE publicado.

## Reversión y protección del trabajo

En la primera fase no había cambios instalados. Tras la segunda fase, el parche instalado tiene respaldo de archivos y ACL previos descrito abajo. El código queda como diff local sobre el repositorio; las fixtures y mediciones están separadas en `build`. Se conservaron los archivos ajenos que ya estaban sin seguimiento. Los hosts generados por pruebas no se desplegaron.

## Segunda fase: despliegue autorizado y medición real

El usuario confirmó disponibilidad y aceptó el aviso de Windows. `installer/Update-Maintenance.ps1` se ejecutó elevado: respaldo de siete archivos, respaldo de ACL, identificación del puente por script instalado y hora de creación (con tolerancia de 1 ms por precisión CIM), sustitución, comprobación de hashes y protección/verificación de permisos. La reversión contempla archivos nuevos/anteriores y ACL si se produce error.

- Resultado: `build/maintenance-apply-20261024.json`, `updated=true`, `permissionsProtected=true`.
- Copia de archivos: `C:\ProgramData\AlienGamerMode\UIBackups\maintenance-20261024-212835-294afbd0`.
- ACL previas: `build/maintenance-apply-20261024.json.acl-before.json`; información local, no publicar sin revisión.
- Archivos: lector HWiNFO, TimerHttp, Bridge, editor de distribución, HTML móvil y módulos HttpSecurity/InstallationSecurity. Todos los hashes instalados coinciden con `src`.
- Se reinició **sólo el puente**, en el contexto normal del usuario. Agente, host de sensores, HWiNFO y Rainmeter conservaron sus procesos. No hubo reinicio de Windows ni cambio de pantallas/audio/configuración.
- `/health` y `/v2/status` responden; fuente real HWiNFO, 24 procesadores lógicos y cinco lecturas principales disponibles.
- Inventario real leído una vez como diagnóstico: 673 indicadores, 162,29 ms en esa lectura; 0 indicadores RPM. No es una medición repetida de latencia.
- `Test-InstalledMobileReadOnly.ps1`: página HTTPS y CSP activas, datos/temporizador, MP3 predeterminado de 257462 bytes y rechazo 404 de token inválido. Usa pin del certificado registrado y valida nombre; no altera confianza de Windows/navegador ni modifica el temporizador.
- QR coincide con el token guardado. Configuración sin reescritura (fecha anterior al parche). CA y certificado de servidor fueron emitidos antes del día de actualización: no se regeneraron. El archivo de metadata TLS sí se vuelve a escribir al arrancar el puente, lo que **no** significa cambio de CA/certificado.
- Sampler mejorado para identificar invocaciones reales `-File`, incluyendo parámetros entrecomillados; excluye shells `-Command` que sólo mencionen nombres de scripts. Su prueba de fixture vuelve a pasar.

### Observación real antes/después

Archivos locales: `build/measurements/live-before-20261024` (30,29 s) y `build/measurements/live-after-20261024` (180,30 s; 37 muestras). No son un A/B de carga controlada: duraciones distintas y reinicio/calentamiento del puente; no se deduce una mejora porcentual de CPU.

Después: memoria privada del agente 184,09 → 184,09 MB; HWiNFO 140,39 → 140,39 MB. Puente 113,88 → 117,24 MB, pero en toda la ventana osciló entre 97,75 y 133,80 MB, con 17 descensos observados; handles −41 e hilos −6. Rainmeter 72,08 → 78,89 MB privados, handles −38 e hilos −8. No es crecimiento monotónico de recursos del puente ni prueba suficiente para excluir una fuga prolongada.

CPU media normalizada al total de procesadores: puente 0,363%, agente 0,241%, HWiNFO 0,203%, Rainmeter 2,652%. Son observaciones de esa ventana, no benchmark de juego. Pool paginado del sistema 823709696 → 859037696 bytes y no paginado 807428096 → 811888640 bytes: son métricas de **todo Windows**, no se atribuyen al puente sin un A/B/control de drivers. Sigue pendiente una prueba de larga duración y diagnóstico de kernel si hay crecimiento sostenido.

### Lo que todavía falta tras aplicar el parche

El parche y las ACL de esta instalación ya están aplicados; no confundirlos con la instalación limpia/actualización completa aún pendiente. Permanecen: propiedad/PID en rutas heredadas de cierre, prueba prolongada real, reproducción del error original del fondo, otros dispositivos físicos, RPM disponibles y mantenimiento de Node administrado por herramientas. El EXE público 1.9.0 conserva su SHA-256 anterior.

## Incidencia posterior: QR no responde — causa, corrección y rectificación

El usuario reportó que su ventana seguía en «Iniciando… / El servicio no responde». El puente y las pruebas desde herramientas respondían, pero eso **no verificaba el contexto de su ventana real**. Se rectifica la conclusión anterior de funcionamiento extremo a extremo: aquellas pruebas sólo validaron la vista de archivos del proceso de herramientas.

Evidencia de dos contextos, sin publicar tokens:

- Herramientas/puente reiniciado manualmente: configuración visible con fecha 2026-10-10 15:10:27 y endpoint coincidente con esa copia anterior.
- Proceso lanzado mediante Task Scheduler con el token interactivo normal y limitado del usuario: configuración actual con fecha 2026-10-24 21:50:42; el endpoint del puente anterior **no coincidía**. Los hashes del token eran distintos. El archivo visible desde herramientas coincidía con una copia antigua en LocalCache del paquete; no se afirma un mecanismo interno concreto de Windows más allá de la diferencia observada.
- Por tanto, las lecturas y mediciones del puente anterior eran reales, pero usaban el perfil/configuración de ese contexto anterior; no son una validación de la configuración actual del usuario ni un A/B representativo de su monitor móvil.

Corrección aplicada, sin UAC adicional ni cambios de preferencias/certificados:

1. Se detuvo únicamente el puente identificado por PID, script instalado y hora de creación, con rechazo de un PID ajeno/reutilizado.
2. `Restart-UserMobileBridge.ps1` lo arrancó desde una tarea temporal con `LogonType=3`, `RunLevel=0` y sin trigger de inicio, usando la configuración y perfil del usuario real.
3. Se comprobó que el nuevo puente publicara el enlace correspondiente al token **actual** y respondiera a salud. No se copió la configuración antigua ni se regeneró el QR/certificado.
4. Desde la misma sesión normal se abrió el editor instalado con su probe de sólo lectura: **qrVisible=true y urlPresent=true**, mensaje «Escanea desde un dispositivo en el mismo router…», sin guardar o activar/desactivar. Se cerró únicamente la ventana de ese probe.
5. Comprobación HTTPS de sólo lectura desde el contexto normal: página/CSP, datos reales, estado del temporizador, MP3 predeterminado y rechazo de token inválido correctos.

Prevención: `Invoke-DesktopMobileRecovery.ps1` centraliza Inspect/Restart/VerifyHttps/VerifyQr, rechaza ejecución elevada y resultados antiguos, usa exclusivamente acciones/script conocidos y limpia sólo sus tareas terminadas. `Update-Maintenance.ps1` exige explícitamente recuperación desde este lanzador: no se debe iniciar el puente directamente desde herramientas y usar después esa misma vista como única prueba de aceptación.

Nueva prueba: `Test-DesktopRecovery.ps1` pasa con endpoint actual coincidente, rechazo de evidencia obsoleta, token limitado y guardas de identidad del proceso. Se corrigió también el stub faltante `Update-SaveAvailability` de `Test-MobileExistingEndpoint.ps1`; no se usa ese test de contexto de herramientas como prueba de aceptación instalada.

Evidencia local (sin capturas que publiquen QR secretos): `build/user-task-mobile-state.json` (mismatch previo), `build/user-context-mobile-recovery.json`, `build/desktop-user-qr-proof.json`, `build/verified-desktop-mobile-state.json`, `build/verified-desktop-https.json` y `build/verified-desktop-qr-final.json`. Los JSON con hashes de acceso son diagnósticos locales y no se suben al repositorio. Las tareas temporales de diagnóstico/recuperación/verificación terminadas se eliminaron sin detener otros procesos.

No se generó ni publicó otro instalador. Sigue pendiente la confirmación visual del usuario al volver a abrir su ventana y una prueba prolongada con la configuración correcta.

## Continuación 2026-10-25: ciclo del editor y auditoría de acciones

La captura posterior «No se pudo abrir el editor de pantallas» se investigó desde el contexto normal del usuario. `build/editor-failure-desktop-20261024.json` registra guardado correcto y, milisegundos después, terminación por el watchdog: la ventana ya se había cerrado, pero el proceso aún no había salido. El agente confundía ese intervalo con un fallo de arranque. La prueba de regresión falló con el código anterior y pasa con la señal de ventana mostrada/disponibilidad por PID.

`installer/Update-EditorLifecycle.ps1` aplicó agente y editor con respaldo `C:\ProgramData\AlienGamerMode\UIBackups\editor-lifecycle-404571a2f0a043209479e424d1579281`; resultado `build/editor-lifecycle-apply.json`. Después `Restart-UserAgent.ps1`, mediante acción `ResumeAgent` del lanzador de contexto normal, verificó preferencias intactas, agente vivo y reanudación sin restablecer temporizador. Resultado `build/editor-agent-resume.json`; no reinició HWiNFO, host de sensores, Rainmeter ni puente.

La revisión ampliada detectó también una espera sin límite en la finalización del editor. El refinamiento usa esperas acotadas conservando la referencia al proceso para el siguiente ciclo. Se solicitó UAC para desplegarlo por separado; no darlo por instalado mientras no exista resultado válido `build/editor-lifecycle-bounded-apply.json` y reanudación del agente posterior. La corrección inicial anterior sí quedó instalada.

Confirmación posterior (2026-10-25): se reenvió el aviso a petición del usuario y Windows autorizó el cambio. `build/editor-lifecycle-bounded-apply.json` confirma `updated=true`, respaldo `C:\ProgramData\AlienGamerMode\UIBackups\editor-lifecycle-80899fa68fef41b99dce8c6c32503122`. `build/editor-bounded-agent-resume-20261025.json` confirma agente reanudado, preferencias intactas y sensores/puente sin reiniciar. El refinamiento de esperas acotadas ya está instalado y cargado en el agente.

Pasaron 32 suites distintas de regresión y una comprobación HTTPS real de sólo lectura en el contexto del usuario. Cobertura, escenarios, límites y prioridades pendientes en [FLOW-AUDIT-2026-10-25.md](FLOW-AUDIT-2026-10-25.md). No se ejecutaron cierres por nombre de procesos externos para validarlos; las rutas heredadas de propiedad/PID siguen pendientes. No se generó ni publicó otro instalador.
