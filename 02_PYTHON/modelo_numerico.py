"""
modelo_numerico.py
Módulo puro del Modelo (patrón MVC).
No contiene importaciones de Tkinter, Streamlit ni componentes gráficos.
"""

import numpy as np


def evaluar_amortiguamiento(
    frecuencia_hz: float,
    zeta: float,
    x0: float = 1.0,
    v0: float = 0.0,
    t_max: float = 5.0,
    n_puntos: int = 2000,
) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """
    Evalúa la respuesta temporal x(t) y la velocidad v(t) = dx/dt de un
    oscilador armónico en régimen estrictamente subamortiguado (0 <= zeta < 1).

    Retorna:
        t (np.ndarray): Vector de tiempo (s).
        x (np.ndarray): Desplazamiento x(t).
        v (np.ndarray): Velocidad v(t).
    """
    if not (0.0 <= zeta < 1.0):
        raise ValueError(
            f"El factor de amortiguamiento zeta={zeta:.3f} está fuera del "
            "régimen subamortiguado (0 <= zeta < 1.0)."
        )
    if not (0.0 < frecuencia_hz <= 50.0):
        raise ValueError(
            f"La frecuencia natural f={frecuencia_hz:.2f} Hz debe estar en (0, 50] Hz."
        )

    wn = 2.0 * np.pi * frecuencia_hz
    wd = wn * np.sqrt(1.0 - zeta**2)
    t = np.linspace(0.0, t_max, n_puntos)

    # Constantes de integración para x(0) = x0 y x'(0) = v0
    A = x0
    B = (v0 + zeta * wn * x0) / wd

    env = np.exp(-zeta * wn * t)
    cos_t = np.cos(wd * t)
    sin_t = np.sin(wd * t)

    # Desplazamiento x(t)
    x = env * (A * cos_t + B * sin_t)

    # Velocidad analítica v(t) = dx/dt
    v = env * (
        (-zeta * wn * A + wd * B) * cos_t
        + (-zeta * wn * B - wd * A) * sin_t
    )

    return t, x, v


def calcular_svd_matriz(
    n: int, semilla: int = 42
) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    """
    Genera una matriz densa n x n con decaimiento espectral realista
    y calcula su Descomposición en Valores Singulares (SVD) reducida.

    Retorna:
        A (np.ndarray): Matriz original n x n.
        U (np.ndarray): Vectores singulares izquierdos.
        S (np.ndarray): Valores singulares ordenados descendentemente.
        Vt (np.ndarray): Vectores singulares derechos transpuestos.
    """
    if n < 20:
        raise ValueError("La dimensión n debe ser al menos 20.")

    rng = np.random.default_rng(semilla)
    rango_base = max(10, n // 15)
    base_izq = rng.standard_normal((n, rango_base))
    base_der = rng.standard_normal((rango_base, n))
    pesos = np.geomspace(100.0, 0.5, rango_base)
    A = (base_izq * pesos) @ base_der + 0.05 * rng.standard_normal((n, n))

    U, S, Vt = np.linalg.svd(A, full_matrices=False)
    return A, U, S, Vt


def reconstruir_svd_truncada(
    U: np.ndarray, S: np.ndarray, Vt: np.ndarray, k: int
) -> np.ndarray:
    """Reconstruye la aproximación de rango k: A_k = U[:, :k] * S[:k] @ Vt[:k, :]."""
    return (U[:, :k] * S[:k]) @ Vt[:k, :]


def calcular_metricas_svd(
    A: np.ndarray, A_k: np.ndarray, n: int, k: int
) -> tuple[float, float]:
    """
    Calcula:
        - error_rel: ||A - A_k||_F / ||A||_F
        - reduccion_mem_pct: porcentaje de ahorro de memoria respecto a n^2
    """
    norma_A = np.linalg.norm(A, ord="fro")
    error_rel = float(np.linalg.norm(A - A_k, ord="fro") / norma_A)
    elementos_originales = n * n
    elementos_comprimidos = k * (2 * n + 1)
    reduccion_mem_pct = (1.0 - elementos_comprimidos / elementos_originales) * 100.0
    return error_rel, float(reduccion_mem_pct)
