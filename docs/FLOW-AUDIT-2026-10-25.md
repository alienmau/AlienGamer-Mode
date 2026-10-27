# Revisión de flujos — 2026-10-25

## Alcance y método

Revisión solicitada tras el error «No se pudo abrir el editor de pantallas» al desactivar, guardar, reabrir y activar una pantalla. Se revisaron transiciones de estado, guardado, ventanas anidadas, inicio/cierre del editor, modo sólo móvil, HTTPS, temporizador, audio, reportes y recuperación web. Se usó la skill `aliengamer-mode-maintainer`.

Las pruebas modifican fixtures bajo `build/tests`, no la distribución personal. Las de navegador usan Edge sin ventana con respuestas sintéticas; las de audio silencian la reproducción. La prueba instalada de HTTPS es de sólo lectura y se lanza desde el contexto interactivo normal, porque el contexto de herramientas veía una configuración anterior. No se ejecutó desinstalación, corte de alimentación, desconexión física ni cierre de HWiNFO/Rainmeter del usuario.

## Error reproducido y corrección

El watchdog confundía una ventana que acababa de cerrarse al guardar con un editor que nunca había iniciado. Después de 12 segundos desde el lanzamiento, un `MainWindowHandle` igual a cero provocaba una terminación forzada justo antes de que el proceso concluyera correctamente. El registro real conserva un guardado válido seguido del watchdog y un código de salida −1.

Se conserva si la ventana se mostró y se añade una señal de disponibilidad del editor identificada por PID. El watchdog sigue recuperando un hijo que realmente no abrió ventana; ya no termina un editor que está cerrándose normalmente. La señal sólo se limpia si corresponde al nombre y directorio esperados. La primera versión de esta corrección ya se aplicó y el agente se reanudó sin reiniciar sensores/puente ni restaurar a cero el temporizador.

La revisión posterior encontró otra espera sin límite al finalizar el proceso y vaciar su salida de error. Se sustituyó por esperas de hasta 2 segundos por intento; si falta completar el cierre se conserva el proceso para revisarlo en el siguiente ciclo. Un fallo de cierre no debe bloquear indefinidamente la bandeja. El resultado de despliegue de este refinamiento se registra separadamente; pasar pruebas de código no prueba que un agente ya abierto lo haya cargado.

## Matriz ejecutada

Todas las suites de esta tabla terminaron correctamente en Windows PowerShell 5.1 o Node del sistema. Son 32 suites distintas, más una comprobación instalada HTTPS; algunas contienen múltiples escenarios.

| Flujo | Suites | Resultado y límite |
| --- | --- | --- |
| Apagar/guardar/reabrir/activar una vista; cancelación y errores | Test-EditorLifecycle, Test-EditorToggleCycle, Test-EnfoqueEditor | Editor real con fixtures; señales parciales/PID ajeno, limpieza restringida, aplicación una sola vez, cierre atascado y espera acotada. No altera pantallas reales. |
| Sólo móvil, ambos y ninguna salida | Test-MobileOnly, Test-OutputDestination | Permite móvil sin escritorio, rechaza ninguna salida, conserva identidad HTTPS. |
| Fondo/configuración reciente y actualización | Test-LayoutSavePreservation, Test-MobilePreferencePreservation, Test-InstallerDataRetention | Fondo térmico/personalizado, cambios externos, datos/certificados/audio conservados y fallo de lectura. No reproduce el mensaje original del fondo ni sustituye una actualización completa. |
| QR y asistente HTTPS anidados | Test-MobileDialog, Test-MobileHttpsWizard, Test-MobileDashboard | Consentimiento, preparar/confirmar/activar, cerrar y volver a la ventana padre; QR visible en fixture. |
| Temporizador y alarmas | Test-SharedTimer, Test-TimerAlarm, Test-TimerAlarmUI, Test-MobileSessionTimer | Conflictos/concurrencia, pausa/finalización, modos de audio, salida desconectada, Probar/Detener y modo sólo móvil. |
| Tema y selector de color | Test-DesktopTheme, Test-ColorSpectrum | ES/EN, cancelar/aplicar, teclado y escalado simulado. |
| Inicio oculto y accesos antiguos | Test-HiddenProcesses, Test-ShortcutMigration | Sin consola, GUI visible, errores/códigos de salida conservados, migración idempotente sin tocar accesos ajenos. |
| Reportes y comprobación general | Test-EventIntelligence, Test-AlienGamerMode | HTML/Excel con datos sintéticos, privacidad y marcas; análisis general de fuentes/configuración. No es una grabación de partida real. |
| Red, memoria y permisos | Test-HttpSecurity, Test-InstallationSecurity, Test-SensorCache, Test-HWiNFOMemorySafety, Test-BridgeSecurity | CSP, Host, deadline, recuperación tras petición lenta, caché por segundo, límites/mutex/handles, modelo de ACL. Puente fixture sólo loopback. |
| Móvil en navegador | Test-MobileScript, Test-MobileTimerColor, Test-MobileTimerStartup, Test-MobileTimerAudio, Test-MobileLayout, Test-MobileSecurity (.cjs) | Ocho tamaños de pantalla, giro, edición persistente, tarjetas sin solapamiento, fullscreen/wake lock simulados, colores, audio MP3, timeout y recuperación de red, bloqueo de inyección. No sustituye teléfonos físicos. |

## Verificación instalada de sólo lectura

`build/flow-audit-desktop-https-20261025.json`: HTTPS responde, CSP activa, fuente real HWiNFO, 24 procesadores lógicos, audio predeterminado de 257462 bytes y rechazo de token incorrecto. Certificados anteriores a la actualización; no se regeneró confianza. No se publicó el enlace secreto ni se modificó el temporizador.

## Riesgos que siguen abiertos

1. Rutas heredadas de cierre: `Stop-Bridge`, `Test-MonitorActive` y el estado del grabador aún confían en PID; algunos cierres de agente, fallback y desinstalador usan nombre de HWiNFO/Rainmeter. Es necesario unificar comprobaciones de identidad/propiedad antes de cambiar su política de cierre, manteniendo recuperación con timeout. No se valida este punto matando procesos del usuario.
2. Transiciones durante inicio/aplicación y cierre simultáneo: añadir pruebas de reentrada y fallos parciales de arranque. Las pruebas actuales del editor no certifican todas las combinaciones del programa completo.
3. Instalación limpia y actualización completa con usuario estándar; retirada/reinstalación y cambio de red/certificado en dispositivos físicos.
4. Sesión real prolongada de sensores, memoria, recursos, grabación y alarma. Las pruebas cortas no prueban ausencia de fugas de Windows/drivers.
5. Mensaje original del fondo aún sin reproducción exacta; iOS/tabletas físicos y ventiladores sin RPM siguen pendientes.

## Entrega

El refinamiento de cierre acotado quedó instalado tras reenviar y aceptar UAC: `build/editor-lifecycle-bounded-apply.json`. El agente se reanudó correctamente mediante el contexto normal, con preferencias intactas y sin reiniciar sensores/puente: `build/editor-bounded-agent-resume-20261025.json`.

Cambios locales, pruebas y documentación listos para revisión. La versión pública y su instalador 1.9.0 no se reconstruyeron ni reemplazaron. Distinguir siempre código probado, archivos instalados y proceso que efectivamente cargó el parche.
