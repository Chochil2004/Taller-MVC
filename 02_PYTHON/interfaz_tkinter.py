"""
interfaz_tkinter.py
Actividad 2: Aplicación de escritorio MVC con Tkinter y Matplotlib.
Visualiza la respuesta temporal x(t) y el retrato de fase v(t) vs x(t).
"""

import tkinter as tk
from tkinter import ttk, messagebox
from matplotlib.figure import Figure
from matplotlib.backends.backend_tkagg import FigureCanvasTkAgg

from modelo_numerico import evaluar_amortiguamiento


class AplicacionOsciladorMVC:
    # Valores nominales centralizados
    NOMINAL_FREQ = 2.0
    NOMINAL_ZETA = 0.15
    NOMINAL_X0 = 1.0
    NOMINAL_V0 = 0.0

    def __init__(self, root: tk.Tk) -> None:
        self.root = root
        self.root.title("Actividad 2: Oscilador Subamortiguado y Espacio de Fases (MVC)")
        self.root.geometry("1040x600")

        # --- Variables observadoras (Sincronización bidireccional) ---
        self.var_frecuencia = tk.DoubleVar(value=self.NOMINAL_FREQ)
        self.var_zeta = tk.DoubleVar(value=self.NOMINAL_ZETA)
        self.var_x0 = tk.DoubleVar(value=self.NOMINAL_X0)
        self.var_velocidad_inicial = tk.DoubleVar(value=self.NOMINAL_V0)

        self._construir_vista()
        self.actualizar_graficas()

    def _construir_vista(self) -> None:
        marco_controles = ttk.LabelFrame(
            self.root, text="Parámetros del Sistema Dinámico", padding=10
        )
        marco_controles.grid(row=0, column=0, sticky="ew", padx=10, pady=8)

        # Fila 0: Entradas numéricas vinculadas a DoubleVar
        ttk.Label(marco_controles, text="Frecuencia natural f (Hz) [<=50]:").grid(
            row=0, column=0, padx=5, pady=4, sticky="w"
        )
        ttk.Entry(marco_controles, textvariable=self.var_frecuencia, width=10).grid(
            row=0, column=1, padx=5, pady=4
        )

        ttk.Label(marco_controles, text="Amortiguamiento ζ [0 <= ζ < 1]:").grid(
            row=0, column=2, padx=5, pady=4, sticky="w"
        )
        ttk.Entry(marco_controles, textvariable=self.var_zeta, width=10).grid(
            row=0, column=3, padx=5, pady=4
        )

        ttk.Label(marco_controles, text="Posición inicial x₀ (m):").grid(
            row=0, column=4, padx=5, pady=4, sticky="w"
        )
        ttk.Entry(marco_controles, textvariable=self.var_x0, width=10).grid(
            row=0, column=5, padx=5, pady=4
        )

        ttk.Label(marco_controles, text="Velocidad inicial v₀ (m/s):").grid(
            row=0, column=6, padx=5, pady=4, sticky="w"
        )
        ttk.Entry(
            marco_controles, textvariable=self.var_velocidad_inicial, width=10
        ).grid(row=0, column=7, padx=5, pady=4)

        # Fila 1: Botones de control
        ttk.Button(
            marco_controles, text="Simular Sistema", command=self.actualizar_graficas
        ).grid(row=1, column=0, columnspan=2, padx=5, pady=8, sticky="ew")

        ttk.Button(
            marco_controles,
            text="Restablecer Valores Nominales",
            command=self.restablecer_nominales,
        ).grid(row=1, column=2, columnspan=2, padx=5, pady=8, sticky="ew")

        # --- Lienzo multi-gráfica FigureCanvasTkAgg ---
        self.figura = Figure(figsize=(10, 4.6), dpi=100)
        self.ax_tiempo = self.figura.add_subplot(121)
        self.ax_fase = self.figura.add_subplot(122)

        self.canvas = FigureCanvasTkAgg(self.figura, master=self.root)
        self.canvas.get_tk_widget().grid(row=1, column=0, sticky="nsew", padx=10, pady=6)

        self.root.columnconfigure(0, weight=1)
        self.root.rowconfigure(1, weight=1)

    def restablecer_nominales(self) -> None:
        """Restaura parámetros exclusivamente usando .set() sobre las DoubleVar."""
        self.var_frecuencia.set(self.NOMINAL_FREQ)
        self.var_zeta.set(self.NOMINAL_ZETA)
        self.var_x0.set(self.NOMINAL_X0)
        self.var_velocidad_inicial.set(self.NOMINAL_V0)
        self.actualizar_graficas()

    def actualizar_graficas(self) -> None:
        try:
            f = float(self.var_frecuencia.get())
            zeta = float(self.var_zeta.get())
            x0 = float(self.var_x0.get())
            v0 = float(self.var_velocidad_inicial.get())

            # Control de dominio físico antes de invocar al modelo
            if zeta < 0.0 or zeta >= 1.0:
                messagebox.showwarning(
                    "Régimen Físico No Permitido",
                    f"El factor ζ = {zeta} corresponde a un sistema "
                    "críticamente amortiguado, sobreamortiguado o inestable.\n"
                    "Ingrese un valor en el intervalo 0 <= ζ < 1.0.",
                )
                return

            if f <= 0.0 or f > 50.0:
                messagebox.showwarning(
                    "Frecuencia Fuera de Rango",
                    f"La frecuencia f = {f} Hz excede el límite permitido.\n"
                    "Ingrese un valor en el intervalo 0 < f <= 50 Hz.",
                )
                return

            # Invocación al Modelo puro
            t, x, v = evaluar_amortiguamiento(frecuencia_hz=f, zeta=zeta, x0=x0, v0=v0)

            # Subgráfico 1: Respuesta temporal x(t)
            self.ax_tiempo.clear()
            self.ax_tiempo.plot(t, x, color="#0072B2", linewidth=1.6)
            self.ax_tiempo.set_title(f"Respuesta Temporal (f={f} Hz, ζ={zeta})")
            self.ax_tiempo.set_xlabel("Tiempo t (s)")
            self.ax_tiempo.set_ylabel("Desplazamiento x(t)")
            self.ax_tiempo.grid(True, alpha=0.35)

            # Subgráfico 2: Retrato de fase v(t) vs x(t)
            self.ax_fase.clear()
            self.ax_fase.plot(x, v, color="#D55E00", linewidth=1.4)
            self.ax_fase.scatter([x[0]], [v[0]], color="green", zorder=5, label="Inicio (x₀, v₀)")
            self.ax_fase.set_title("Retrato de Fase (Espacio de Fases)")
            self.ax_fase.set_xlabel("Desplazamiento x(t)")
            self.ax_fase.set_ylabel("Velocidad v(t) = dx/dt")
            self.ax_fase.legend(loc="best")
            self.ax_fase.grid(True, alpha=0.35)

            self.figura.tight_layout()
            self.canvas.draw()

        except (tk.TclError, ValueError) as exc:
            messagebox.showwarning(
                "Error de Entrada Numérica",
                f"Verifique que todos los campos contengan números válidos.\nDetalle: {exc}",
            )


if __name__ == "__main__":
    ventana = tk.Tk()
    app = AplicacionOsciladorMVC(ventana)
    ventana.mainloop()
