# Instalador 1.9.1 para pruebas — 2026-10-26

Generado a petición del usuario con los cambios locales de mantenimiento y cierre del editor. No publicado. El instalador público 1.9.0 se conserva sin cambios.

Actualización del registro, 2026-10-26: tras la autorización de publicación se recompiló con las notas/README definitivos y se publicó 1.9.1 en GitHub, seguido de los tres foros. El estado inicial anterior describe el primer paquete de pruebas; el hash definitivo y enlaces están en [FORUMS-1.9.1.md](FORUMS-1.9.1.md). La instalación completa en máquina limpia sigue pendiente.

Incluye editor con disponibilidad por PID, watchdog de arranque y esperas acotadas; guardado conservando configuración reciente; caché de sensores; límites de memoria compartida; protección HTTP/CSP y recuperación de solicitudes móviles; permisos de código protegidos en la instalación.

Compilación: `installer/Build-Installer.ps1`, resultado `build/installer/AlienGamerMode-Setup-1.9.1.exe`. Registro: `build/installer-build-1.9.1.log`; hash y comprobación de versión/payload: `build/installer/verification-1.9.1.json`. La compilación no equivale a una instalación limpia completada: ésa es la prueba pendiente del usuario.

`Test-InstallerDataRetention.ps1` volvió a pasar antes de compilar: el código real de limpieza conserva identidad TLS/certificado público, preferencias de alarma/MP3, grabaciones y reportes en una fixture aislada.

Reinstalar conservando los datos de usuario mantiene la CA local, por lo que el móvil que ya confía en ella no debería requerir reinstalar el certificado. Borrar también los datos/identidad para una instalación totalmente nueva crea otra CA y exige instalar su certificado en el móvil. Una renovación del certificado de servidor por cambio de IP conserva la CA; no confundir renovación con una nueva autoridad. No borrar manualmente datos para una simple actualización.

Pendientes heredados y límites de validación: [auditoría de flujos](FLOW-AUDIT-2026-10-25.md). Esta compilación no declara resueltos todos los puntos abiertos ni sustituye las pruebas físicas/prolongadas.
