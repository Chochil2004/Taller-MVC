"""
interfaz_streamlit.py
Actividad 3: Explorador interactivo de compresión espectral SVD con Streamlit.
Usa st.session_state para evitar recalcular la SVD al variar el rango k.
"""

import matplotlib.pyplot as plt
import streamlit as st

from modelo_numerico import (
    calcular_metricas_svd,
    calcular_svd_matriz,
    reconstruir_svd_truncada,
)

st.set_page_config(
    page_title="Actividad 3: Compresión Espectral SVD (MVC)",
    layout="wide",
)

st.title("Explorador Interactivo de Compresión Espectral (SVD)")
st.caption(
    "Arquitectura MVC con persistencia en st.session_state: el deslizador de rango k "
    "reconstruye A_k sin volver a ejecutar la descomposición SVD."
)

# --- Inicialización de bóveda de estado en RAM ---
if "svd_ejecuciones" not in st.session_state:
    st.session_state.svd_ejecuciones = 0
if "svd_n_actual" not in st.session_state:
    st.session_state.svd_n_actual = None

# --- Controles en barra lateral ---
st.sidebar.header("Parámetros de Matriz y Truncamiento")
n = st.sidebar.selectbox(
    "Dimensión de la matriz densa (n × n):",
    options=[100, 200, 300, 400, 500],
    index=2,
)

# --- Cálculo de alto costo anclado únicamente al cambio de dimensión n ---
if st.session_state.svd_n_actual != n:
    with st.spinner(f"Calculando SVD completa para matriz {n}×{n}..."):
        A, U, S, Vt = calcular_svd_matriz(n)
        st.session_state.A = A
        st.session_state.U = U
        st.session_state.S = S
        st.session_state.Vt = Vt
        st.session_state.svd_n_actual = n
        st.session_state.svd_ejecuciones += 1

# --- Reactividad secundaria sin recálculo de SVD ---
k_max = max(2, n // 10)
k = st.sidebar.slider(
    "Rango de truncamiento (k):",
    min_value=1,
    max_value=k_max,
    value=min(10, k_max),
    step=1,
)

# Reconstrucción ligera desde st.session_state
A_k = reconstruir_svd_truncada(
    st.session_state.U,
    st.session_state.S,
    st.session_state.Vt,
    k,
)
error_rel, reduccion_mem = calcular_metricas_svd(st.session_state.A, A_k, n, k)

# --- Métricas Ejecutivas de Ingeniería (3 columnas) ---
col1, col2, col3 = st.columns(3)
col1.metric(
    label="Error Relativo (Norma de Frobenius)",
    value=f"{error_rel:.4%}",
)
col2.metric(
    label="Reducción de Memoria RAM",
    value=f"{reduccion_mem:.2f}%",
)
col3.metric(
    label="Ejecuciones de calcular_svd_matriz",
    value=f"{st.session_state.svd_ejecuciones}",
    help="Debe permanecer invariante al mover el deslizador k.",
)

# --- Renderizado Visual: Curva de decaimiento de valores singulares ---
fig, ax = plt.subplots(figsize=(9, 4.2))
indices = range(1, len(st.session_state.S) + 1)
ax.semilogy(indices, st.session_state.S, color="#0072B2", linewidth=1.8, label="Valores singulares σᵢ")
ax.axvline(
    x=k,
    color="#D55E00",
    linestyle="--",
    linewidth=1.8,
    label=f"Corte seleccionado (k = {k})",
)
ax.set_title(f"Decaimiento de Valores Singulares (Matriz {n}×{n})")
ax.set_xlabel("Índice singular i")
ax.set_ylabel("Magnitud σᵢ (Escala logarítmica)")
ax.grid(True, which="both", alpha=0.3)
ax.legend()
fig.tight_layout()

st.pyplot(fig)
plt.close(fig)
