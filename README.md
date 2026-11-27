# Taller-MVC

**Extensión Arquitectónica y Gestión de Estado bajo el Patrón Modelo-Vista-Controlador (MVC)**

* **Institución:** Universidad Politécnica de Pachuca (UPP)
* **Programa:** Maestría en Tecnologías de la Información y Comunicaciones
* **Asignatura:** Programación Avanzada
* **Catedrático:** Dr. Carlos Roberto Domínguez Mayorga
* **Autores:** Jorge Ruiz Díaz, Xóchitl Elvira Guadalupe Brito González
* **Fecha:** 26 de noviembre de 2026

---

## 1. Descripción General

Este repositorio contiene la evolución de los prototipos demostrativos de cómputo científico hacia herramientas analíticas completas en tres lenguajes de programación (**MATLAB**, **Python** y **Julia**), aplicando separación estricta mediante el patrón **Modelo-Vista-Controlador (MVC)**, persistencia eficiente en memoria RAM y programación defensiva ante anomalías físicas o numéricas:

1. **MATLAB (`01_MATLAB`):** Sintetizador y analizador espectral acústico en App Designer (`AnalizadorAcusticoMVC.m`) con bóveda de estado privada (`Access = private`), pestañas `UITabGroup` para dominio del tiempo y frecuencia (FFT), y validación del criterio de Nyquist ($f_s > 2 \cdot f_{\text{señal}}$).
2. **Python — Vertiente A (`02_PYTHON`):** Simulador de oscilador subamortiguado y espacio de fases en escritorio (`interfaz_tkinter.py` + `modelo_numerico.py`) con sincronización bidireccional (`tk.DoubleVar`), subgráficos simultáneos en `FigureCanvasTkAgg` y control físico ($0 \le \zeta < 1.0$, $f \le 50\text{ Hz}$).
3. **Python — Vertiente B (`02_PYTHON`):** Dashboard web reactivo de compresión espectral mediante Descomposición en Valores Singulares (`interfaz_streamlit.py` + `modelo_numerico.py`), con anclaje de factores $(U, \Sigma, V^T)$ en `st.session_state` y auditoría de ejecuciones.
4. **Julia (`03_JULIA`):** Implementación equivalente de los tres núcleos numéricos (`herramientas_mvc.jl`) con tipado estático (`Float64`), estructuras mutables de caché en RAM (`BovedaAcustica` y `CacheSVD`) y validación defensiva.

---

## 2. Arquitectura de Archivos en Git

El proyecto mantiene una separación física obligatoria entre la lógica matemática (Modelo) y las capas de presentación (Vista/Controlador):

```text
Taller-MVC/
├── 01_MATLAB/
│   └── AnalizadorAcusticoMVC.m       # Clase App Designer con bloques Access = private documentados
├── 02_PYTHON/
│   ├── modelo_numerico.py           # Modelo puro (NumPy): sin importaciones de tkinter ni streamlit
│   ├── interfaz_tkinter.py          # Vista/Controlador de escritorio (equiv. interfaz_app.py)
│   └── interfaz_streamlit.py        # Vista/Controlador web reactivo (equiv. interfaz_app.py)
├── 03_JULIA/
│   ├── herramientas_mvc.jl          # Módulo HerramientasMVC (FFT, Oscilador y SVD con caché)
│   ├── Project.toml                 # Dependencias del entorno Julia
│   ├── Manifest.toml                # Resolución exacta de paquetes
│   ├── julia_oscilador_fase.png     # Salida gráfica: respuesta temporal y retrato de fase
│   └── julia_svd_decaimiento.png    # Salida gráfica: decaimiento de valores singulares
├── evidencias/                      # Capturas de validación defensiva y pruebas de estrés
└── README.md