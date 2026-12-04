# Historial de cambios

## 1.9.5 — 2026-12-04

[Notas ES/EN · Release notes](docs/RELEASE-1.9.5.md)

- Rainmeter muestra «Lím. potencia» en el anillo de temperatura de CPU o GPU mientras ese componente reporta un límite de potencia.
- Rainmeter shows “Power limit” in the CPU or GPU temperature ring while that component reports an active power limit.
- En «Procesadores / carga», Rainmeter resalta en ámbar los anillos de los núcleos que reportan un límite de potencia.
- In the processor load panel, Rainmeter highlights cores that report an active power limit with an amber glow.
- El cierre valida la identidad y propiedad de los procesos, conserva las aplicaciones compartidas y da prioridad a la salida cooperativa del puente y del host de sensores.
- Shutdown verifies process identity and ownership, preserves shared applications, and prioritizes graceful exit for the bridge and sensor host.
- El instalador comprueba la memoria compartida de HWiNFO antes de modificar la instalación anterior. También se corrige el arranque del host elevado de sensores.
- Setup checks HWiNFO shared memory before modifying the previous installation and fixes elevated sensor-host startup.

## 1.9.4 — 2026-11-30

[Notas ES/EN · Release notes](docs/RELEASE-1.9.4.md)

- Al volver a abrir AlienGamer, un aviso permite revisar y guardar el diagnóstico local si la sesión anterior terminó sin registrar un cierre normal.
- On next launch, AlienGamer can show a reviewable local diagnostic report if the previous session did not record a normal shutdown.

## 1.9.3 — 2026-11-29

[Notas ES/EN · Release notes](docs/RELEASE-1.9.3.md)

- En Rainmeter, las unidades `%` y `°C` se muestran en tamaño reducido junto al número.
- Rainmeter displays percent and Celsius units in a smaller size alongside the reading.
- Ajusta el tamaño y centrado de los indicadores circulares. Las temperaturas muestran enteros y los colores usan la precisión original. RAM y VRAM conservan la capacidad dentro del anillo y su nombre en el lateral.
- Refines gauge size and centering. Temperature labels use whole degrees while color thresholds use the original reading. RAM and VRAM show capacity in the ring and the name in the side tab.
- Incluye las cuatro bandas térmicas de 1.9.2 para CPU, Core Max, GPU y SSD/NVMe. / Includes the four temperature bands from 1.9.2 for CPU, Core Max, GPU and SSD/NVMe.
- «Acerca de y soporte» en la bandeja, en español e inglés. Permite revisar y guardar un diagnóstico local con campos definidos y abrir los formularios públicos de GitHub manualmente.
- Bilingual About and support in the tray with a reviewable local diagnostic text file and explicit links to the public GitHub forms.
- Ante un fallo de conexión, el móvil conserva y atenúa la última lectura de sensores y muestra hace cuánto llegó. Los colores se restablecen al recibir datos válidos.
- After a connection failure, the mobile dashboard keeps and dims the last sensor readings and shows how long ago they arrived. Colors return once valid data arrives.

## 1.9.2 — 2026-11-29 · Compilación local / Local build

- Cuatro bandas térmicas en móvil y Rainmeter, con umbrales en °C para CPU/Core Max, GPU y SSD/NVMe. El fondo térmico usa la misma escala para CPU/GPU. [Notas ES/EN](docs/RELEASE-1.9.2.md)
- Four temperature bands on mobile and Rainmeter with component-specific Celsius thresholds. The desktop thermal background uses the same CPU/GPU bands.

## 1.9.1 — 2026-10-26

- Corrige el falso error del editor al desactivar/guardar/reabrir/activar una pantalla: el watchdog sólo actúa si el editor nunca abrió ventana. Señal de disponibilidad por PID, limpieza restringida, aplicación única y esperas de cierre acotadas. Reanudación de mantenimiento conserva el temporizador. Auditoría ampliada de 32 suites y HTTPS instalado: [flujos y pendientes](docs/FLOW-AUDIT-2026-10-25.md). Integrado en el instalador 1.9.1.
- Fixes the display editor's false startup failure during off/save/reopen/on cycles. Startup-only watchdog, PID-matched readiness, scoped cleanup, exactly-once apply and bounded shutdown waits; maintenance resumes preserve the timer. Expanded workflow regression checks pass; process-ownership shutdown paths and clean-machine/long-session tests remain open. Included in the 1.9.1 installer.
- Corrige la recuperación tras mantenimiento que arrancaba el puente en el contexto de herramientas y leía una copia anterior de AppData, distinta de la configuración del usuario. El reinicio se realiza ahora con token interactivo limitado del usuario; se verifican QR real, HTTPS y coincidencia de enlace/configuración desde ese contexto. No cambia certificados ni preferencias. Prueba `Test-DesktopRecovery.ps1`; detalle y rectificación de la validación anterior en el registro de mantenimiento.
- Guardado de distribución sobre la configuración más reciente: conserva cambios externos de hardware/idioma además de HTTPS/móvil. Regresión de fondo dinámico → personalizado en modo sólo móvil y combinado. El error original del usuario sigue sin reproducción exacta.
- Una muestra de sensores compartida por segundo, independiente de la animación a 10 FPS; `/health` no consulta HWiNFO. Copia de respuesta independiente y timestamp de muestra conservado. A/B sintético: 139 lecturas/139 solicitudes frente a 19/140 en unos 20 s; no es benchmark de partida.
- Libera correctamente un mutex abandonado y valida secciones de memoria compartida antes de reservar buffers. Fixture local: 500 lecturas + 50 errores, delta de handles 0; no demuestra ausencia de fuga en un uso prolongado real.
- Endurecimiento HTTP: plazo total de solicitud, allowlist Host, CSP con hashes de scripts y permiso `blob:` sólo para audio local. Consultas móviles sin solapamiento, timeout y recuperación de red. Playwright verifica bloqueo de script inyectado y reproducción MP3 personalizado con la política real.
- Protección de permisos: Administradores/SYSTEM modifican código; usuarios normales leen/ejecutan. Parche de siete archivos y ACL aplicado y verificado en la instalación local con UAC; sólo se reinició el puente. QR/certificados/configuración conservados. Comprobación HTTPS real y observación de recursos de 180 s; instalación limpia y prueba prolongada siguen pendientes. Integrado en la publicación 1.9.1.
- Layout saves preserve current non-layout settings. Shared one-second sensor snapshots avoid per-client HWiNFO inventory scans; liveness does not read sensors. Added abandoned-mutex/bounds checks, HTTP/CSP/Host/deadline hardening, local custom-audio compatibility and non-overlapping mobile polling. Seven files and ACL protection were deployed locally with UAC consent and verified over real HTTPS; included in the 1.9.1 installer. See [maintenance evidence](docs/MAINTENANCE-2026-10-24.md) and [security review](security_best_practices_report.md).

## 1.9.0 — 2026-10-11

- Agrupa tiempo, destino de alarma, presets/MP3 propio y Probar/Detener bajo el mismo botón Configurar del temporizador móvil. Panel con desplazamiento interno para pantallas pequeñas; sonido local accesible en sólo lectura sin habilitar cambios de tiempo o salida compartida. Cerrar ajustes detiene la prueba.
- Mobile timer uses one Configure button for time, shared alarm output, preset/custom MP3 and Test/Stop. Internally scrolling panel supports small screens; read-only clients retain local sound settings without gaining timer/shared-output permissions. Closing settings stops preview.

- La prueba de sonido alterna Probar/Detener en PC y móvil, vuelve a Probar al terminar y se detiene automáticamente al guardar/cerrar (PC), guardar el tiempo o salir de la página (móvil). Sólo detiene el proceso de prueba de esa ventana, no las alarmas reales. Corrige la ruta vacía de `Probar en PC` al conservar la raíz de la aplicación fuera del callback del botón.
- Sound preview toggles Test/Stop on PC and mobile, resets on completion and stops on save/close (PC), timer save or page exit (mobile). Stops only the dialog's own preview worker, not real alarms. Fixes the empty-path PC preview error by capturing the application root before the UI callback runs.

- Destino compartido de alarma: Sólo móvil (predeterminado), Sólo PC o Ambos. PC sigue la salida actual de Windows al sonar o permite fijar una salida avanzada; dispositivo desconectado vuelve a Windows con aviso. Sonido en PC incluso sin skins de escritorio; cuatro presets/MP3 propio y prueba sin guardar. Cambiar sólo audio no reinicia la sesión; cambio de duración en curso pide confirmación. El cambio de destino por web conserva HTTPS, permiso explícito, origen y revisión; no transmite rutas ni dispositivos de PC.
- Shared alarm output: Mobile only (default), PC only or Both. PC follows Windows' current output at playback or uses an advanced pinned device; missing devices fall back with a tray notice. PC alarms work without desktop skins; four presets/custom MP3 and non-saving preview. Audio-only changes preserve countdown; active duration changes require confirmation. Web output changes remain protected by HTTPS, explicit permission, origin and revision, without exposing PC paths/device IDs. Tests: `Test-TimerAlarm.ps1`, `Test-TimerAlarmUI.ps1`, `Test-MobileTimerAudio.cjs`.

- Alarma del temporizador móvil: cuatro MP3 incluidos (Sonido 4 predeterminado), MP3 propio de hasta 10 MB guardado sólo en ese navegador, selección y prueba independientes de permisos de control del temporizador. Aviso único al pasar de en curso a finalizado; requiere permitir audio y mantener la página abierta. Audio proporcionado por el autor desde Pixabay bajo su Content License, separado de MIT. Pruebas: `tests/Test-MobileTimerAudio.cjs`.
- Mobile timer alarm: four bundled MP3 presets (Sound 4 default), a custom MP3 up to 10 MB stored only in that browser, independent audio selection/preview in read-only mode, and a one-shot completion alert. Requires browser audio permission and an open page. Owner-supplied Pixabay audio retains its Content License, separate from MIT.

- Selector de color de luciérnagas con barra horizontal arcoíris, vista previa y brillo, sin introducir valores RGB. Permite arrastrar o usar flechas del teclado; Aplicar confirma y Cancelar conserva el color anterior. Pruebas ES/EN: `tests/Test-ColorSpectrum.ps1`.
- Firefly color picker replaces RGB inputs with a horizontal rainbow, live preview and brightness slider. Supports dragging and arrow keys; Apply confirms and Cancel preserves the previous color. ES/EN tests: `tests/Test-ColorSpectrum.ps1`.

- Instalación con destinos Pantallas del equipo, Sólo celular/tablet o Ambos; abre el QR al finalizar los modos móviles y no exige seleccionar monitor físico en modo sólo móvil. Configurar hardware administra únicamente GPU y almacenamiento; las pantallas quedan en su editor. Herramientas → Editar archivo de configuración muestra advertencia y respalda antes de abrir Bloc de notas.
- Setup offers Desktop displays, Phone/tablet only or Both; mobile modes open QR setup after installation, and mobile-only does not require a physical display selection. Hardware configuration handles GPU/storage only. Tools → Edit configuration file warns and backs up before opening Notepad.

- Permite usar exclusivamente el monitor móvil, sin una vista de escritorio activa. El editor valida pantalla física **o** móvil, genera el perfil de sensores sin crear skins y no inicia Rainmeter en un arranque sólo móvil. Conserva HTTPS, permisos y temporizador compartido. Mantiene el rechazo cuando todas las salidas están desactivadas.
- Allows mobile-only monitoring with no active desktop view. Layout validation accepts desktop **or** mobile output; sensor profiles do not require skins or Rainmeter startup. Preserves HTTPS, permissions and the shared timer; rejects configurations with no enabled output.
- Pruebas / Tests: `tests/Test-MobileOnly.ps1` cubre guardado con estado móvil reciente, arranque sin skin, reutilización del perfil, manifiesto vacío sin fallback heredado y validación de salida desactivada / covers latest mobile-state saving, skin-free startup, profile reuse, an empty manifest without legacy fallback and no-output rejection.

## 1.8.0 — 2026-10-10

- HTTPS local opcional con asistente guiado, identidad conservada al actualizar y resumen «HTTPS activo · Ver conexión».
- Screen Wake Lock nativo con HTTPS confiable cuando el navegador lo admite; guía CA/no Wi-Fi y ejemplos de confianza correcta/incorrecta.
- Temporizador único PC/móvil con control autorizado explícitamente en PC y protegido por HTTPS, origen y revisión. Iconos SVG accesibles de 44 px; colores ámbar/rojo y GAME OVER fijo.
- Corrige consola PowerShell de accesos antiguos, errores del asistente, preferencias móviles sobrescritas, contexto/rutas del puente y pantalla móvil atascada en «Conectando…».
- [Notas detalladas ES/EN, límites y capturas](docs/RELEASE-1.8.0.md) · [Guía HTTPS](docs/MOBILE-HTTPS-GUIDE.md).

## 1.7.0 — 2026-10-07

- Incorpora **Enfoque de pantallas**, tema oscuro neutro con acento naranja: tarjetas redondeadas de pantallas físicas y acceso móvil arriba, vista previa centrada, opciones Módulos/Fondo/Diseño debajo y acciones persistentes al pie. Mantiene la asignación física y las preferencias existentes.
- Organiza Módulos/Fondo/Diseño en un panel lateral vertical, con estado activo gris elevado, texto fuerte y márgenes internos/de contenido. Valida la distribución de tarjetas con dos y cinco monitores simulados; las pantallas adicionales se presentan en filas dentro de la misma sección.
- Sustituye los arranques residentes de PowerShell por un lanzador gráfico y procesos con `CreateNoWindow`, incluyendo agente, bridge, editor y grabadores. Pruebas aisladas confirman ausencia de consola y conservación de errores/códigos de salida; pendiente comprobar el arranque instalado en el equipo del usuario.
- Homologa menú de clic derecho y submenús, temporizador, configuración de hardware, QR, selector RGB, progreso y avisos de error/grabación. Usa un tema compartido sin nuevas dependencias; mantiene accesos de teclado y colores del sistema en contraste alto. Documentación y pruebas: [Estudio](docs/DESKTOP-STUDIO.md).
- Anota para una siguiente etapa el módulo de ventiladores con giro proporcional a RPM reales y flujo de aire decorativo; requiere validar disponibilidad de sensores antes de implementar: [próximas mejoras](docs/ROADMAP.md).

- Corrige el bloqueo de instalación por `LiteralPath` nulo: la comprobación y la acción de la tarea HWiNFO usan la ruta `hwinfoPath` definida por el instalador.

- Corrige la selección de pantallas tras un corte de energía o cambio de topología: la vista sigue el identificador físico del monitor, no el número `DISPLAY1/DISPLAY2`. Si el monitor asignado desaparece, no se mueve al otro; el editor permite reasignarlo de forma explícita.
- Vuelve a detectar pantallas al aplicar y conserva el manifiesto anterior si falla la reconstrucción.
- Corrige el inicio de sensores rechazado con `0x800702E4`: la tarea elevada usa un host nativo GUI que inicia HWiNFO y atiende la señal de cierre, sin PowerShell residente ni ventana vacía de Windows Terminal.
- Documenta el host y añade pruebas de la definición de tarea, del subsistema GUI y del ciclo real de sensores: [arranque de sensores](docs/SENSOR-HOST.md).
- Simplifica el acceso móvil: activación y renovación de QR automáticas, estado visible del servidor, copia con confirmación y aplicación de módulos independiente. Corrige la codificación del formulario para Windows PowerShell 5.1.
- Agrupa el acceso **Celular o tablet** como tarjeta en la sección superior de pantallas del nuevo editor; deja el panel inferior exclusivamente para opciones del diseño seleccionado.
- Rediseña la vista móvil siguiendo la referencia del usuario: encabezado compacto, **Expandir/Salir**, reloj matricial, anillos SVG separados para RAM/VRAM/CPU/GPU, alertas, temperaturas agrupadas con color real y luciérnagas decorativas visibles.
- Añade edición móvil: ordenamiento por arrastre/flechas, visibilidad por tarjeta y tres tamaños: **Mínimo**, **Normal** y **Extendido**. Distribución masonry de alturas naturales, columnas responsivas y Extendido como separador de fila completa; recalcula al rotar/cambiar contenido, sin alturas fijas ni dependencia de CSS experimental. Agrupa FPS y tiempo de cuadro en un módulo de 2 columnas normales y conserva alertas independiente, también de 2 columnas. Migra preferencias al formato compartido v4. Pruebas en ocho resoluciones verifican tamaños, apilado sin huecos de fila y sin solapamientos.
- Aplica tarjetas glassmorphism translúcidas con desenfoque y títulos centrados. Añade color de luciérnagas configurable desde el móvil y persistente por navegador; no modifica colores de sensores ni el skin de escritorio.
- Añade **Mantener pantalla encendida** exclusivamente con permiso nativo concedido: deshabilita y explica HTTP local o navegador sin API, refleja rechazo/liberación y recupera la solicitud al volver a primer plano. Retira el vídeo tras el reporte del Samsung S26 Ultra. HTTPS local aún no está implementado; no exige certificados manuales ni promete compatibilidad universal. Pruebas verifican el control y permisos, no el bloqueo físico.
- El temporizador muestra `00 h 00 m 00 s` sin configuración, recupera la duración elegida al iniciar otra sesión y deja **GAME OVER** fijo cuando termina.
- Añade acceso móvil optativo desde **Pantallas y distribución → Celular / tablet (QR)**. La página responsiva muestra sensores cada segundo, selecciona módulos, acepta orientación vertical u horizontal y ofrece entrar/salir de pantalla completa sin apagar la laptop.
- El servicio móvil se enlaza únicamente a una IP privada de la red local, exige un código QR secreto, ofrece sólo lecturas, permite renovar el QR y limita la regla de firewall al puerto 27844 y a la subred local. No usa la nube.
- El modo pantalla completa depende del navegador y requiere un toque; la barra del navegador puede persistir si el dispositivo no admite esta API.
- Muestra una advertencia en la bandeja al detectar el paso de corriente a batería y registra el cambio; no pretende predecir un apagón ni evitar la pérdida de Internet.

## 1.6.5 — en validación local

- Suaviza el avance del aro entre lecturas de segundos con una respuesta amortiguada, sin retrocesos perceptibles durante la cuenta.
- Transiciona los colores del aro y las ondas durante 0,3 segundos en los umbrales verde/ámbar/rojo.
- Da al pulso de **INICIAR TIMER** y **GAME OVER** más posiciones intermedias y una leve curva elástica, manteniendo un ciclo de un segundo.

## 1.6.4 — en validación local

- Acerca los números auxiliares al valor central a aproximadamente la mitad de la distancia anterior y reduce su tipografía tres puntos.
- Reduce los tres controles circulares un 10 %, centra el símbolo de tiempo extra y suaviza su visibilidad: 40 % de transparencia en reposo, opacidad completa al pasar el puntero y tres segundos de permanencia antes de atenuarse.
- Ajusta los rangos del aro: verde hasta 70 %, ámbar hasta 85 % y rojo intenso del 85 % al final.
- Una instalación nueva respalda y reinicia los estados del temporizador. El botón Play permanece inactivo hasta definir una duración; en posteriores cargas de la skin se muestra **INICIAR TIMER**, conservando la duración y el incremento elegidos pero no la sesión anterior.

## 1.6.3 — en validación local

- Duplica la densidad del aro a 160 barras finas y mueve la onda con una fase angular continua para evitar pausas perceptibles.
- Acelera el pulso de **INICIAR / TIMER** y **GAME / OVER** a un ciclo de un segundo: medio segundo de acercamiento y medio de alejamiento.
- Reduce la separación entre líneas; **INICIAR** y **OVER** llevan mayor peso visual, mientras **TIMER** y **GAME** mantienen peso normal.

## 1.6.2 — en validación local

- Suaviza la transición de horas, minutos y segundos: el valor nuevo rueda desde arriba y crece mientras el anterior desciende; solo el grupo que cambia destella y los demás permanecen más tenues.
- Aumenta el aro a 80 barras separadas aproximadamente 2 px, con ondas de amplitud variable calculadas en cada cuadro.
- Muestra **INICIAR / TIMER** en reposo y **GAME / OVER** al terminar, ambos centrados en dos líneas con un pulso de zoom suave y margen respecto del aro.

## 1.6.1 — en validación local

- Corrige la apertura del selector del temporizador y los acentos del formulario.
- Añade incrementos extra configurables (hasta tres), controles circulares con ondas al pasar el puntero y transición giratoria independiente en horas, minutos y segundos.
- Densifica las barras luminosas del aro y coloca h, m y s junto a los dígitos.
- Selecciona la VRAM de la GPU elegida cuando también hay una integrada con sensores homónimos.
- Evita lanzar consolas PowerShell hijas durante la preparación del monitor.

## 1.6.0 — en validación local

- Añade un temporizador de sesión opcional por pantalla, que se puede mostrar, mover y redimensionar desde **Pantallas y distribución**.
- El centro abre un selector de horas, minutos y segundos. Dos controles circulares permiten iniciar/pausar/reiniciar y finalizar sin saturar el módulo.
- El aro se llena según el tiempo consumido. Sus ondas y brillo pasan de verde a naranja y rojo en los tramos 0–33 %, 33–66 % y 66–100 %. Los números muestran horas, minutos y segundos con valores adyacentes tenues y un destello suave al cambiar. Al llegar a cero, **GAME OVER** pulsa en rojo hasta reiniciar o finalizar.
- La cuenta usa hora real y guarda su estado por pantalla para sobrevivir a recargas de Rainmeter.
- La tarea elevada de HWiNFO se inicia mediante un lanzador sin consola visible. OFF espera el cierre real y dispone de limpieza de respaldo si quedan Rainmeter, HWiNFO o el puente activos.
- **Detener monitor** y OFF mantienen el agente de bandeja disponible; **Cerrar AlienGamer Mode** también retira el agente.

## 1.5.9 — 22 de septiembre de 2026

- Corrige los aros grises duplicados que podían aparecer sobre RAM, uso del sistema y temperaturas después de instalar 1.5.8.
- Conserva la eliminación del semicírculo residual de la esquina superior izquierda sin activar los contornos auxiliares de Rainmeter.
- Añade una prueba de regresión que impide que `BG2Style` o cualquiera de sus siete bloques auxiliares vuelva a convertirse en un medidor visible.

## 1.5.8 — 21 de septiembre de 2026

- Corregida la ruta de recursos compartidos de Rainmeter en vistas multidisplay; vuelven a funcionar los arcos animados, el reloj matricial y el fondo de luciérnagas.
- La compilación ahora valida que `RingAnimator.lua`, `MatrixClock.lua`, `BackgroundAnimator.lua` y `ParticleGlow.png` existan en el `@Resources` raíz antes de activar la skin.
- Los cambios exclusivos de distribución, fondo o idioma reutilizan el perfil HWiNFO previamente validado, evitando repetir el análisis completo de sensores.
- El tiempo medido de reconstrucción visual se redujo de 23–38 segundos a aproximadamente 1.6 segundos en el equipo de validación.
- Mientras se aplica una distribución se muestra un aviso bilingüe y visible sobre cada pantalla configurada.
- Eliminado un medidor de estilo que Rainmeter dibujaba como un semicírculo gris residual en la esquina superior izquierda.
- Incorporada una exportación verificable del editor para mantener actualizadas las capturas de documentación.

## 1.5.7 — 21 de septiembre de 2026

- Cada instalación inicia desde la configuración oficial limpia, con el diseño completo y todos los módulos visibles.
- Respalda el JSON anterior en `AlienGamerModeLegacyBackup` y conserva intactas las grabaciones y los reportes.
- Elimina perfiles, skins generadas, manifiestos y trazas obsoletas antes de crear la nueva distribución.
- Separa la aplicación crítica de la notificación de bandeja para que una notificación ausente no convierta un guardado válido en error.
- Valida el código de salida de la reconstrucción y registra cada etapa en `agent-diagnostic.log`.
- Al fallar, identifica la etapa exacta en lugar de mostrar solamente una expresión nula.

## 1.5.6 — 20 de septiembre de 2026

- Corrige la excepción que aparecía después de **Guardar y aplicar**, incluso al cambiar únicamente el fondo a dinámico térmico.
- Protege el ciclo del agente que detecta el cierre del editor, reconstruye las skins y actualiza la bandeja; un fallo ya no puede escapar como cuadro genérico de .NET.
- Añade captura global de excepciones de la interfaz y una traza por etapas en `%LOCALAPPDATA%\AlienGamerMode\layout-editor.trace.log`.
- Genera el símbolo de redimensionado en tiempo de ejecución para evitar `â†˜` y otros caracteres corruptos en Windows PowerShell 5.1.
- Valida el guardado usando una copia exacta de una configuración personalizada existente y otra con fondo térmico.

## 1.5.5 — 20 de septiembre de 2026

- Corrige el fallo posterior a **Guardar y aplicar** causado al intentar escribir el error original en una consola no disponible.
- Sustituye la salida de consola por un registro UTF-8 fiable en `%LOCALAPPDATA%\AlienGamerMode\layout-editor.error.log`.
- Deshabilita **Guardar y aplicar** mientras exista una distribución inválida e identifica la pantalla y los módulos en conflicto.
- Verifica el evento real del botón de guardado, la escritura de la configuración y el cierre correcto del formulario.

## 1.5.4 — 20 de septiembre de 2026

- Corrige el error de guardado que restauraba internamente los tamaños base y producía falsos solapamientos o expresiones nulas.
- Conserva correctamente el estado **Personalizado** y las dimensiones elegidas al mover o redimensionar cualquier módulo.
- Recalcula el diseño completo para que rendimiento y procesadores no se crucen en pantallas 2048×1280.
- Oculta los controles OFF/grabación en los diseños **Esencial horizontal** y **Esencial vertical**.
- Centra el encabezado fijo en el diseño vertical y distribuye RAM, VRAM, uso y temperaturas dentro del alto disponible.
- Amplía y estabiliza el control de redimensionado para no perder el arrastre al salir del tirador.
- Retira el menú global **Fondo** de la bandeja; cada pantalla administra su fondo desde **Pantallas y distribución...**.
- Añade validaciones automáticas de límites, margen y solapamiento para 2048×1280, 2560×1440 y 1080×1920.

## 1.5.3 — 20 de septiembre de 2026

- Rediseña **Pantallas y distribución...** con una previsualización basada en la proporción y resolución reales de cada monitor.
- Permite mover y redimensionar libremente los módulos opcionales, sin rejilla fija y con escala proporcional.
- Impide que los módulos se solapen, salgan de la pantalla o pierdan el margen mínimo de separación.
- Mantiene el encabezado siempre visible, fijo en la esquina superior izquierda y fuera de la lista de módulos opcionales.
- Aplica los diseños predefinidos inmediatamente en la previsualización; la skin real sólo cambia con **Guardar y aplicar**.
- Añade por pantalla los controles manuales de cantidad, velocidad, tamaño y color del fondo; el modo térmico conserva parámetros automáticos.
- Retira el menú rápido **Módulos visibles**, ambiguo al configurar varias pantallas, y deja el editor como fuente única de distribución.
- Corrige la excepción de .NET causada por expresiones nulas y encapsula las acciones del editor para presentar errores controlados.
- Centraliza los textos del editor en archivos UTF-8 de idioma para conservar correctamente acentos y caracteres en español.

## 1.5.2 — 20 de septiembre de 2026

- Corrige el editor **Pantallas y distribución...** que podía ejecutarse oculto al intentar esconder la consola de PowerShell.
- Oculta únicamente la consola auxiliar y mantiene visible, centrada y operativa la ventana gráfica del editor.
- Libera automáticamente la opción del menú si el editor no llega a publicar una ventana, evitando que quede deshabilitada después de usar **OFF** y volver a activar el monitor.
- Después de cualquier instalación, abre el editor tras iniciar el monitor para elegir o confirmar módulos, pantallas y posiciones.
- Conserva sin cambios las distribuciones creadas previamente por cualquier versión 1.5.
- Solicita el cierre cooperativo del agente anterior antes de actualizar archivos, reduciendo procesos residuales durante la instalación.

## 1.5.1 — 20 de septiembre de 2026

- Corrige la actualización desde esquema 2: una instalación 1.4 inicia con una distribución multidisplay limpia y coherente, sin mezclar `features` antiguos con visibilidad por pantalla.
- Conserva idioma, monitor, GPU, SSD y ajustes compatibles, pero restablece únicamente reloj, procesadores, rendimiento y modo compacto para que el usuario los configure bajo el nuevo esquema.
- El agente también detecta y repara configuraciones 1.4 que hayan sobrevivido a una instalación 1.5.0 incompleta.
- El estado del menú **Módulos visibles** se obtiene de la primera vista habilitada, que es la misma fuente usada para dibujar la skin.
- **Pantallas y distribución...** se abre en un proceso no bloqueante; la bandeja continúa respondiendo y aplica los cambios al cerrar el editor.
- Los errores del editor quedan en `layout-editor.error.log` y se presentan de forma visible en lugar de dejar un proceso congelado sin explicación.

## 1.5.0 — 20 de septiembre de 2026

### Nuevas funciones

- Añade **Pantallas y distribución...**, un editor visual para activar varias pantallas locales y arrastrar cada módulo a una posición independiente.
- Permite mostrar u ocultar encabezado, reloj, controles, RAM, VRAM, uso CPU/GPU, temperaturas, FPS/alertas y procesadores por cada pantalla.
- Incorpora diseños predefinidos completo horizontal, esencial horizontal, esencial vertical, sólo rendimiento y sólo temperaturas.
- Permite activar el fondo y elegir modo personalizado o térmico de manera independiente por pantalla.

### Arquitectura y persistencia

- Genera una configuración Rainmeter aislada en `AlienGamerMode\\Views\\<vista>` por cada pantalla habilitada.
- Todas las vistas comparten una sola instancia validada de HWiNFO, el puente local, el búfer previo y la grabación; no se duplican consultas de sensores.
- Guarda posiciones, visibilidad, pantalla física, lienzo, preset y fondo en el nuevo esquema de configuración 3.
- Migra la pantalla elegida y las preferencias existentes de versiones anteriores sin exigir reinstalación limpia.

### Correcciones

- El pixel shift OLED conserva los desplazamientos personalizados de cada módulo en lugar de restablecerlos periódicamente.
- Grabar y marcar incidente identifican la vista Rainmeter que originó la acción y sincronizan el estado en todas las pantallas.
- Los cambios de idioma, fondo y módulos reconstruyen todas las vistas activas sin reiniciar el puente de sensores.

## 1.4.0 — 19 de septiembre de 2026

### Nuevas funciones

- Genera automáticamente un reporte visual HTML al finalizar cada grabación, junto al libro de Excel y al CSV de datos brutos.
- El reporte funciona sin conexión, es responsivo, imprimible y puede abrirse en cualquier navegador moderno sin instalar componentes adicionales.
- Incluye resumen ejecutivo, puntuación de estabilidad, métricas principales, cronologías independientes de FPS y *frame time*, temperaturas, uso del sistema, incidentes y contexto técnico.
- Conserva las etiquetas de incidentes y ofrece enlaces relativos al Excel y CSV complementarios.

### Mejoras

- Separa FPS y *frame time* en gráficas con escalas propias para evitar comparaciones visuales engañosas.
- Protege identificadores del equipo en el reporte visual cuando se activa el asistente de privacidad.
- Completa la presentación en español e inglés y corrige acentos en clasificaciones, evidencias e interpretaciones.
- Mantiene el HTML y CSV disponibles incluso si Excel no está instalado o falla la creación del libro.

### Correcciones incluidas

- Corrige el error de conversión de fechas al finalizar grabaciones sin incidentes o con datos pendientes de una versión anterior.
- Evita consolas de PowerShell visibles durante el arranque, OFF y las acciones de la skin.
- OFF aplica un cierre de respaldo si el agente no responde y detiene Rainmeter, HWiNFO, el puente y el búfer sin acumular ventanas vacías.

## 1.3.5 — 19 de septiembre de 2026

- Ejecuta el agente permanente mediante Windows Script Host, sin una consola de PowerShell visible que pueda cerrarse accidentalmente.
- Los accesos directos, el inicio con Windows y el primer arranque posterior a la instalación usan el mismo lanzador silencioso.
- OFF y Grabar ya no crean ventanas de PowerShell desde la skin.
- Reduce de 45 a 3 segundos la espera máxima de OFF y añade una limpieza independiente si el agente no responde.
- El cierre de respaldo detiene la skin, el puente, el búfer, Rainmeter, HWiNFO y su tarea elevada, y corrige el estado persistente.
- OFF cierra Rainmeter incluso si una ejecución anterior dejó obsoleto el indicador interno de propiedad.

## 1.3.4 — 18 de septiembre de 2026

- Valida y descarta de forma segura las fechas vacías o inválidas del búfer previo de eventos.
- Al actualizar, detiene cualquier proceso de grabación o búfer que aún conserve una versión anterior del código en memoria.
- Conserva el CSV de una grabación interrumpida y elimina únicamente sus archivos temporales de control.
- Evita que una actualización finalice una captura con código obsoleto y muestre nuevamente el error de conversión `DateTime`.

## 1.3.3 — 18 de septiembre de 2026

- Corrige la generación del reporte cuando una grabación termina sin incidentes marcados.
- Las listas de incidentes vacías y las fechas inválidas se omiten de forma segura, sin perder la captura CSV.
- Mantiene intactos los datos pendientes si Excel no puede completar el reporte.

## 1.3.2 — 18 de septiembre de 2026

- Identifica cada pantalla por su identidad física PnP, no solamente por nombres inestables como `DISPLAY1` o `DISPLAY11`.
- Reafirma discretamente la posición de la skin para que un juego abierto previamente no la desplace al monitor principal.
- Añade **Configurar equipo y pantalla...** a la bandeja para cambiar monitor, GPU y almacenamiento sin reinstalar.
- Separa por completo los modos de fondo: los controles de luciérnagas solo están disponibles en **Personalizado**; **Dinámico térmico** usa límites propios.
- El modo térmico reduce progresivamente cantidad y velocidad cuando la GPU supera el umbral de protección o empeora el *frame time*.
- Conserva transiciones suaves al entrar o salir de protección para evitar cambios visuales bruscos.

## 1.3.1 — 17 de septiembre de 2026

- Añade el submenú persistente **Fondo** con los modos **Desactivado**, **Personalizado** y **Dinámico térmico**.
- El modo térmico toma el color del estado global más exigente entre CPU, núcleo máximo y GPU; una alerta de *thermal throttling* fuerza el estado crítico.
- La cantidad de luciérnagas responde a la fluidez y estabilidad reciente de *frame time*, combinadas con la actividad real de CPU/GPU.
- La velocidad responde a la actividad del equipo y respeta como límite la calibración elegida por el usuario.
- Incorpora transiciones diferenciadas de subida y bajada para evitar cambios bruscos de densidad, velocidad y color.
- Mantiene validación de sensores: si FPS, temperatura o carga no existen, usa únicamente lecturas válidas y una actividad visual segura.
- Conserva el modo personalizado, los límites de 8–48 partículas, la protección OLED y el funcionamiento local sin captura de audio.

## 1.3.0 — 17 de septiembre de 2026

- Añade **Event Intelligence** con un búfer circular de 60 segundos previo al inicio de la grabación.
- Permite marcar uno o varios incidentes durante la captura y analiza una ventana temporal alrededor de cada marca.
- Incorpora una puntuación de estabilidad de 0 a 100 basada en percentiles de *frame time*, picos, variación, muestras inválidas y alertas térmicas o de potencia.
- El reporte incluye interpretación y recomendación preliminares con evidencia y una advertencia expresa: no constituyen un diagnóstico concluyente.
- Añade hojas de incidentes, comparación con la sesión anterior, datos brutos y privacidad; también puede guardar un CSV bruto junto al libro.
- Agrega un asistente de privacidad que puede ocultar identificadores del equipo y PID antes de compartir el reporte.
- Añade **Modo compacto FPS**, que deja únicamente FPS, *frame time* y alertas, centrados en cualquier resolución.
- Conserva las mejoras 1.2.0 de interfaz español/inglés y el cierre coordinado del botón **OFF**.

## 1.2.0 — 15 de septiembre de 2026

- Añade español (`es-MX`) e inglés (`en-US`) mediante recursos de traducción centralizados.
- Permite elegir el idioma desde el diálogo inicial de Inno Setup y conserva la selección en la configuración del usuario.
- Incorpora **Idioma / Language** en el menú de bandeja para cambiar la skin y el agente sin reiniciar HWiNFO ni el puente de sensores.
- Traduce los textos del monitor, estados de frame time, ayudas, botones, menús, configurador de luciérnagas, avisos principales y diálogos de grabación.
- Mantiene español como idioma predeterminado y permite agregar idiomas futuros sin duplicar la lógica del monitor.
- Añade documentación principal en inglés.

## 1.1.1 — 15 de septiembre de 2026

- Corrige el botón **OFF** de la skin para que ejecute el mismo cierre coordinado que **Detener monitor** en el icono de bandeja.
- Añade un canal local persistente como respaldo cuando Rainmeter y el agente se ejecutan con niveles de permisos distintos.
- El apagado desde la skin detiene el puente, finaliza HWiNFO y Rainmeter cuando fueron iniciados por AlienGamer Mode, actualiza el estado y sincroniza el menú de bandeja.
- Mantiene el evento rápido existente y agrega confirmación de que el agente procesó la solicitud.

## 1.1.0 — 11 de septiembre de 2026

- Añade el submenú persistente **Módulos visibles** para mostrar u ocultar procesadores, el bloque flotante de FPS y alertas, y el reloj.
- Los tres módulos permanecen activos por defecto en instalaciones nuevas; ocultarlos no excluye sus datos de las grabaciones técnicas.
- Evita que una solicitud cancelada durante el refresco de Rainmeter cierre el puente y deje sensores en cero o `N/D`.
- Muestra progreso al aplicar módulos, oculta inmediatamente y reutiliza el perfil validado para reducir la espera.
- Incorpora el reloj a **Módulos visibles** y conserva su selección entre sesiones.
- Cambia las alarmas críticas de uso y temperatura a un pulso sólido entre rojo base y rojo intenso, incluyendo la temperatura del almacenamiento.

- Sustituye ondas, malla y trazadores por partículas radiales ascendentes.
- Cada luciérnaga varía en tamaño, profundidad, velocidad, deriva, pulso y altura de desaparición.
- Elimina por completo el análisis y la reacción al audio.
- Agrega a la bandeja activación independiente y un panel con controles de cantidad, velocidad, tamaño y color.
- Distribuye el recorrido: 70% puede cubrir hasta el 75% de la altura y 30% completa el 100% hasta el borde superior.
- Convierte el tamaño máximo anterior en la nueva referencia base de 100%, ajustable entre 70% y 160%.
- Aumenta la transparencia de los contenedores para integrar visualmente el fondo.
- Define límites seguros de 8 a 48 partículas y conserva el escalado responsivo y la protección OLED.

- Contenedores de cristal ahumado semitransparente y contraste controlado.
- Parámetros nuevos incorporados automáticamente a configuraciones anteriores.

## 1.0.9 — Primera versión pública

- Detección adaptable de hardware, monitor, GPU y almacenamiento.
- Skin responsiva para diferentes resoluciones y escalas DPI.
- RAM, VRAM, CPU, GPU, temperaturas, FPS, *frame time* y carga por núcleo.
- Procesadores dinámicos: sensores ausentes se ocultan sin crear valores falsos.
- Validación de identidad, fuente, unidad, rango y coherencia de sensores.
- Indicadores de límite térmico y de potencia.
- Reloj digital tipo matriz.
- Transiciones suavizadas, pulsos críticos y protección para pantallas OLED.
- Grabación de eventos con reporte técnico en Excel.
- Agente de bandeja con controles sincronizados.
- Instalador gráfico y reparación automatizada de HWiNFO Shared Memory.
