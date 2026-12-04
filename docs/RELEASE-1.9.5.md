# AlienGamer Mode 1.9.5 · Límites de potencia y cierre seguro / Power limits and safe shutdown

2026-12-04

## Español

- «Procesadores / carga» muestra un aura ámbar en los núcleos que reportan un límite de potencia. La tarjeta usa la lectura individual de HWiNFO cuando puede asociarla al núcleo de forma inequívoca.
- La leyenda «Lím. potencia» de los anillos de temperatura de CPU y GPU usa texto de 9 puntos.
- El apagado, la instalación y la desinstalación validan la identidad de los procesos que pueden cerrar. Rainmeter desactiva las vistas de AlienGamer y puede seguir alojando otras skins. Las instancias de HWiNFO abiertas por el usuario se conservan.
- El puente y el host de sensores intentan un cierre cooperativo con tiempo de espera. Si ese plazo se agota, el fallback se reserva a los procesos propios verificados. Una grabación que esté finalizando conserva su flujo de guardado.

- El asistente verifica la memoria compartida de HWiNFO antes de modificar la instalación anterior. Se corrigió el arranque del host elevado de sensores.

Se verificaron la desinstalación con datos conservados y la reinstalación en un equipo con HWiNFO y Rainmeter. También se comprobaron las lecturas reales y el acceso móvil HTTPS. La actualización desde 1.9.4 y los casos de error se probaron con integraciones simuladas.

## English

- The processor load panel adds an amber glow when HWiNFO reports an active power limit for a core it can match unambiguously.
- The “Power limit” captions in the CPU and GPU temperature rings use 9-point text.
- Shutdown, setup and uninstall verify the identity of processes they can close. Rainmeter unloads AlienGamer views and can keep hosting other skins. User-started HWiNFO instances are preserved.
- The bridge and sensor host try a bounded graceful shutdown. Forced fallback is limited to verified owned processes. Recordings that are finalizing retain their save workflow.

- Setup checks HWiNFO shared memory before modifying the previous installation. This release also fixes elevated sensor-host startup.

Uninstall with data retained and reinstall were verified on a PC running HWiNFO and Rainmeter, including live sensor readings and HTTPS mobile access. Upgrade from 1.9.4 and failure cases were tested with simulated Windows integrations.

## SHA-256

`35CD4D5726E298F21E745FBDDD3AD4DB6F3EBD5B78E0CCBF917727435A8946C7`
