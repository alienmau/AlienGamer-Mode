# AlienGamer Mode 1.9.3 · Monitor térmico y soporte / Thermal dashboard and support

2026-11-29

Cambios acumulados desde la versión pública 1.9.1. / Changes since the public 1.9.1 release.

## Español

- Rainmeter centra el conjunto de número, unidad y nombre en los anillos principales. El texto es más compacto, con `%` y `°C` más pequeños que el número. Las temperaturas se muestran en grados enteros y los colores usan la lectura original. En rejillas de núcleos densas, el nombre va debajo del anillo.
- Los anillos de memoria muestran el porcentaje y la capacidad usada frente al total. RAM y VRAM se identifican en las pestañas laterales.
- «Acerca de y soporte» en la bandeja permite revisar y guardar un diagnóstico local como texto. Los enlaces abren el repositorio o un formulario de GitHub. Compartir el archivo es una acción manual.
- Cuando el móvil pierde conexión, conserva y atenúa la última lectura, muestra su antigüedad y recupera los colores al recibir datos.
- Móvil y Rainmeter comparten cuatro bandas térmicas para CPU, Core Max, GPU y SSD/NVMe. Las lecturas ausentes se muestran como N/D. El fondo térmico de escritorio usa los mismos cortes de CPU y GPU. Las alertas activas proceden de HWiNFO.

Para actualizar, ejecuta el instalador y elige tu salida habitual (escritorio, móvil o ambas). El asistente respalda y restablece el diseño de escritorio y la sesión del temporizador. Conserva la configuración móvil, la identidad HTTPS, las preferencias de alarma, las grabaciones y los reportes de la misma cuenta.

## English

- Rainmeter centers values, units and labels inside the main gauges. The whole group is more compact and the percent and Celsius units stay smaller than the reading. Temperatures are shown in whole degrees and colors use the original reading. Dense core grids keep the labels below the rings.
- Memory rings show the percentage and used versus total capacity. RAM and VRAM are named in the side tabs.
- About and support in the tray previews and saves a local diagnostic text file. GitHub links open the repository or a form. Sharing the file is a manual action.
- The mobile dashboard retains and dims its last reading on connection failure, shows its age and restores the colors when readings resume.
- Mobile and Rainmeter share four temperature bands for CPU, Core Max, GPU and SSD/NVMe. Missing readings show as N/A. The desktop thermal background follows the CPU and GPU thresholds. Active thermal alerts come from HWiNFO.

To upgrade, run setup and choose your usual output (desktop, mobile or both). Setup backs up and resets the desktop layout and timer session. It retains mobile settings, the HTTPS identity, alarm preferences, recordings and reports for the same account.

## Archivos / Files

- [Instalador / Installer 1.9.3](https://github.com/alienmau/AlienGamer-Mode/releases/download/v1.9.3/AlienGamerMode-Setup-1.9.3.exe)
- [SHA-256](https://github.com/alienmau/AlienGamer-Mode/releases/download/v1.9.3/AlienGamerMode-Setup-1.9.3.sha256.txt)

Pruebas locales aprobadas para soporte, retención de datos, sólo móvil, recuperación de lecturas y escala térmica de la skin generada. / Local checks passed for support, data retention, mobile-only mode, reading recovery and thermal bands in the generated skin.

El autor validó los indicadores de Rainmeter con sensores reales sobre una instalación local. La instalación completa en un segundo equipo y la reconexión en dispositivos móviles adicionales siguen pendientes. / The author validated the Rainmeter gauges with real sensors on a local installation. A full installation on a second PC and reconnection checks on additional mobile devices remain pending.
