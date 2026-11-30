# AlienGamer Mode 1.9.2 · Escala térmica / Temperature bands

2026-11-29 · Compilación local / Local build

## Español

El panel móvil y los anillos de Rainmeter comparten cuatro colores y usan umbrales en grados Celsius específicos para CPU, Core Max, GPU dedicada y SSD/NVMe. El fondo térmico de escritorio usa los mismos cortes para CPU/Core Max y GPU, con prioridad para una alerta térmica activa de HWiNFO.

| Componente | Azul | Verde | Naranja | Rojo |
| --- | --- | --- | --- | --- |
| CPU / Core Max | <56 °C | 56 a <83 °C | 83 a <93 °C | ≥93 °C |
| GPU dedicada | <51 °C | 51 a <76 °C | 76 a <84 °C | ≥84 °C |
| SSD / NVMe | <41 °C | 41 a <56 °C | 56 a <70 °C | ≥70 °C |

Los cortes se comparan con la lectura antes de redondearla para mostrarla. Las lecturas ausentes se indican en gris como N/D. Estas bandas son referencias visuales. Los límites efectivos dependen del modelo y el throttling se informa mediante las alertas de HWiNFO.

## English

The mobile dashboard and Rainmeter rings share four temperature colors. CPU and Core Max change bands at 56, 83 and 93 °C, discrete GPU at 51, 76 and 84 °C, and SSD/NVMe at 41, 56 and 70 °C. The desktop thermal background follows the CPU and GPU bands and gives priority to active HWiNFO thermal alerts. Missing readings appear in gray as N/A. The bands provide visual guidance, and actual limits vary by hardware.

## Instalador / Installer

- [AlienGamerMode-Setup-1.9.2.exe](../build/installer/AlienGamerMode-Setup-1.9.2.exe) · 12 250 069 bytes · 1.9.2.0
- [SHA-256](../build/installer/AlienGamerMode-Setup-1.9.2.sha256.txt)
- Pruebas con datos sintéticos aprobadas para cortes de color, skin generada, sólo móvil, dashboard/QR y retención de datos. / Synthetic checks passed for band boundaries, generated skin, mobile-only mode, dashboard/QR and data retention.
- Instalación local comprobada con lecturas reales de HWiNFO y servicio móvil HTTPS. Pendiente de inspección visual en teléfono físico. / Local installation checked with live HWiNFO readings and the HTTPS mobile service. Visual confirmation on a physical phone is pending.
