module HerramientasMVC

       using FFTW
       using LinearAlgebra
       using Random
       using Printf
       using Plots

       mutable struct BovedaAcustica
           t::Vector{Float64}
           y::Vector{Float64}
           f::Vector{Float64}
           mag::Vector{Float64}
           fs::Float64
           ejecuciones_fft::Int
       end

       BovedaAcustica() = BovedaAcustica(Float64[], Float64[], Float64[], Float64[], 10000.0, 0)

       function sintetizar_y_analizar!(boveda::BovedaAcustica, freq::Float64, fs::Float64; duracion::Float64=1.0)
           if fs <= 0.0 || freq <= 0.0
               error("Validación fallida: fs y freq deben ser estrictamente positivas.")
           end
           if fs <= 2.0 * freq
               error("Violación del Criterio de Nyquist: fs ($fs Hz) <= 2*f ($(2*freq) Hz).")
           end

           N = round(Int, fs * duracion)
           boveda.t = collect(0:N-1) ./ fs
           boveda.y = sin.(2π .* freq .* boveda.t)
           boveda.fs = fs

           Y = fft(boveda.y)
           P2 = abs.(Y ./ N)
           mitad = div(N, 2)
           mag = P2[1:mitad+1]
           if length(mag) > 2
               mag[2:end-1] .*= 2.0
           end
           boveda.f = fs .* (0:mitad) ./ N
           boveda.mag = mag
           boveda.ejecuciones_fft += 1
           return boveda
       end

       function evaluar_amortiguamiento(f_hz::Float64, zeta::Float64; x0::Float64=1.0, v0::Float64=0.0, t_max::Float64=5.0, n::Int=2000)
           if !(0.0 <= zeta < 1.0)
               error("Dominio físico inválido: zeta ($zeta) debe cumplir 0 <= zeta < 1.0.")
           end
           if !(0.0 < f_hz <= 50.0)
               error("Dominio físico inválido: f ($f_hz Hz) debe cumplir 0 < f <= 50 Hz.")
           end

           wn = 2π * f_hz
           wd = wn * sqrt(1.0 - zeta^2)
           t = range(0.0, t_max, length=n) |> collect

           A = x0
           B = (v0 + zeta * wn * x0) / wd
           env = exp.(-zeta .* wn .* t)
           x = env .* (A .* cos.(wd .* t) .+ B .* sin.(wd .* t))
           v = env .* ((-zeta * wn * A + wd * B) .* cos.(wd .* t) .+ (-zeta * wn * B - wd * A) .* sin.(wd .* t))
           return t, x, v
       end

       mutable struct CacheSVD
           n_actual::Int
           A::Matrix{Float64}
           U::Matrix{Float64}
           S::Vector{Float64}
           Vt::Matrix{Float64}
           ejecuciones_svd::Int
       end

       CacheSVD() = CacheSVD(0, zeros(0, 0), zeros(0, 0), Float64[], zeros(0, 0), 0)

       function obtener_svd!(cache::CacheSVD, n::Int; semilla::Int=42)
           if cache.n_actual != n
               rng = MersenneTwister(semilla)
               r = max(10, div(n, 15))
               pesos = exp.(range(log(100.0), log(0.5), length=r))
               A = (randn(rng, n, r) .* pesos') * randn(rng, r, n) .+ 0.05 .* randn(rng, n, n)
               F = svd(A)
               cache.n_actual = n
               cache.A = A
               cache.U = F.U
               cache.S = F.S
               cache.Vt = Matrix(F.Vt)
               cache.ejecuciones_svd += 1
           end
           return cache
       end

       function evaluar_truncamiento(cache::CacheSVD, k::Int)
           A_k = (cache.U[:, 1:k] .* cache.S[1:k]') * cache.Vt[1:k, :]
           err_rel = norm(cache.A - A_k) / norm(cache.A)
           n = cache.n_actual
           ahorro_mem = (1.0 - (k * (2 * n + 1)) / (n^2)) * 100.0
           return err_rel, ahorro_mem
       end

       function ejecutar_demos()
           println("=== 1. Prueba Acústica FFT (Julia) ===")
           bov = BovedaAcustica()
           sintetizar_y_analizar!(bov, 100.0, 10000.0)
           @printf("FFT ejecutada (%d vez). Pico espectral en %.1f Hz.\n",
                   bov.ejecuciones_fft, bov.f[argmax(bov.mag)])

           try
               sintetizar_y_analizar!(bov, 1000.0, 1500.0)
           catch e
               println("Alerta defensiva capturada -> ", e.msg)
           end

           println("\n=== 2. Prueba Oscilador y Espacio de Fases (Julia) ===")
           t, x, v = evaluar_amortiguamiento(2.0, 0.15; x0=1.0, v0=2.0)
           p1 = plot(t, x, title="Respuesta Temporal x(t)", xlabel="t (s)", ylabel="x(t)", legend=false)
           p2 = plot(x, v, title="Retrato de Fase", xlabel="x(t)", ylabel="v(t)", legend=false, color=:orangered)
           savefig(plot(p1, p2, layout=(1, 2), size=(900, 400)), "julia_oscilador_fase.png")

           println("\n=== 3. Prueba Compresión SVD con Caché (Julia) ===")
           cache = CacheSVD()
           obtener_svd!(cache, 300)
           for k in [5, 10, 15, 20, 25, 30]
               err, mem = evaluar_truncamiento(cache, k)
               @printf("k=%2d | Error Frobenius=%.4f%% | Ahorro RAM=%.2f%% | Ejecuciones SVD=%d\n",
                       k, err * 100, mem, cache.ejecuciones_svd)
           end

           p3 = plot(1:length(cache.S), cache.S, yscale=:log10, lw=2,
                     title="Decaimiento de Valores Singulares (Julia, n=300)",
                     xlabel="Índice i", ylabel="σᵢ (log)", label="σᵢ")
           vline!(p3, [15], linestyle=:dash, lw=2, color=:red, label="Corte k=15")
           savefig(p3, "julia_svd_decaimiento.png")
           println("\nGráficas guardadas: julia_oscilador_fase.png y julia_svd_decaimiento.png")
       end

       end
Main.HerramientasMVC