classdef AnalizadorAcusticoMVC < matlab.apps.AppBase

    properties (Access = public)
        UIFigure          matlab.ui.Figure
        PanelControles    matlab.ui.container.Panel
        FrecuenciaLabel   matlab.ui.control.Label
        FrecuenciaSlider  matlab.ui.control.Slider
        FsLabel           matlab.ui.control.Label
        FsEditField       matlab.ui.control.NumericEditField
        SenalLabel        matlab.ui.control.Label
        SenalDropDown     matlab.ui.control.DropDown
        EscalaLabel       matlab.ui.control.Label
        EscalaDropDown    matlab.ui.control.DropDown
        ProcesarButton    matlab.ui.control.Button
        EstadoLabel       matlab.ui.control.Label
        TabGroup          matlab.ui.container.TabGroup
        TabTiempo         matlab.ui.container.Tab
        TabFrecuencia     matlab.ui.container.Tab
        TiempoUIAxes      matlab.ui.control.UIAxes
        EspectroUIAxes    matlab.ui.control.UIAxes
    end

    properties (Access = private)
        VectorTiempo        double         
        SenalGenerada       double         
        VectorFrecuencias   double          
        MagnitudEspectro    double         
        FrecuenciaMuestreo  double = 10000  
        ContadorFFT         double = 0     
    end

    methods (Access = private)
        function [t, y] = sintetizarSenal(~, frecuencia, tipoOnda, fs, duracion)

            nMuestras = round(fs * duracion);
            t = (0:nMuestras - 1) / fs;

            switch tipoOnda
                case 'Senoidal'
                    y = sin(2 * pi * frecuencia * t);
                case 'Cuadrada'
                    y = sign(sin(2 * pi * frecuencia * t));
                otherwise
                    error('Analizador:TipoInvalido', ...
                          'Tipo de onda "%s" no soportado por el modelo.', tipoOnda);
            end
        end

        function [f, mag] = calcularEspectroFFT(app)

            y = app.SenalGenerada;
            fs = app.FrecuenciaMuestreo;
            N = length(y);

            if N == 0
                error('Analizador:SenalVacia', ...
                      'No existe una señal almacenada para calcular la FFT.');
            end

            Y = fft(y);
            P2 = abs(Y / N);
            mitad = floor(N / 2);
            mag = P2(1:mitad + 1);
            if length(mag) > 2
                mag(2:end - 1) = 2 * mag(2:end - 1);
            end
            f = fs * (0:mitad) / N;
        end
    end

    methods (Access = private)
        function redibujarEspectro(app)

            if isempty(app.VectorFrecuencias) || isempty(app.MagnitudEspectro)
                return;
            end

            escala = app.EscalaDropDown.Value;
            cla(app.EspectroUIAxes);

            if strcmp(escala, 'Semilogarítmica')
                magSegura = max(app.MagnitudEspectro, 1e-12);
                semilogy(app.EspectroUIAxes, app.VectorFrecuencias, magSegura, ...
                         'LineWidth', 1.4, 'Color', [0.85 0.33 0.10]);
                app.EspectroUIAxes.YScale = 'log';
                ylabel(app.EspectroUIAxes, 'Magnitud Normalizada (Escala Log)');
            else
                plot(app.EspectroUIAxes, app.VectorFrecuencias, app.MagnitudEspectro, ...
                     'LineWidth', 1.4, 'Color', [0.00 0.45 0.74]);
                app.EspectroUIAxes.YScale = 'linear';
                ylabel(app.EspectroUIAxes, 'Magnitud Normalizada');
            end

            fMaxVista = min(app.FrecuenciaMuestreo / 2, max(200, app.FrecuenciaSlider.Value * 10));
            xlim(app.EspectroUIAxes, [0, fMaxVista]);
            xlabel(app.EspectroUIAxes, 'Frecuencia (Hz)');
            title(app.EspectroUIAxes, ...
                  sprintf('Espectro Unilateral FFT (%s) — Cálculos FFT: %d', ...
                          escala, app.ContadorFFT));
            grid(app.EspectroUIAxes, 'on');
        end

        function ProcesarButtonPushed(app, ~)
            dlg = [];
            try
                freq = app.FrecuenciaSlider.Value;
                fs = app.FsEditField.Value;
                tipo = app.SenalDropDown.Value;

                if isempty(fs) || isnan(fs) || ~isfinite(fs) || fs <= 0
                    error('Analizador:FsInvalida', ...
                          'La frecuencia de muestreo (fs) debe ser un número finito mayor a 0 Hz.');
                end

                if freq <= 0
                    error('Analizador:FrecuenciaInvalida', ...
                          'La frecuencia de la señal debe ser estrictamente positiva.');
                end

                if fs <= 2 * freq
                    error('Analizador:NyquistViolado', ...
                          ['Violación del Criterio de Nyquist: fs (%.2f Hz) debe ser ' ...
                           'estrictamente mayor que 2 * f_señal (%.2f Hz) para evitar aliasing.'], ...
                          fs, 2 * freq);
                end

                dlg = uiprogressdlg(app.UIFigure, ...
                    'Title', 'Procesamiento Acústico MVC', ...
                    'Message', 'Sintetizando señal en memoria RAM...', ...
                    'Cancelable', 'on');

                dlg.Value = 0.35;
                if dlg.CancelRequested
                    close(dlg);
                    return;
                end

                app.FrecuenciaMuestreo = fs;
                [app.VectorTiempo, app.SenalGenerada] = ...
                    app.sintetizarSenal(freq, tipo, fs, 1.0);
                pause(0.1);

                dlg.Value = 0.70;
                dlg.Message = 'Calculando Transformada Rápida de Fourier (FFT)...';
                if dlg.CancelRequested
                    close(dlg);
                    return;
                end

                [app.VectorFrecuencias, app.MagnitudEspectro] = app.calcularEspectroFFT();
                app.ContadorFFT = app.ContadorFFT + 1;
                pause(0.1);

                dlg.Value = 1.0;
                close(dlg);

                nMostrar = min(length(app.VectorTiempo), max(200, round(fs * (5 / freq))));
                nMostrar = min(nMostrar, length(app.VectorTiempo));
                plot(app.TiempoUIAxes, ...
                     app.VectorTiempo(1:nMostrar), app.SenalGenerada(1:nMostrar), ...
                     'LineWidth', 1.5, 'Color', [0 0.65 0.98]);
                title(app.TiempoUIAxes, ...
                      sprintf('Señal %s a %.1f Hz (fs = %.0f Hz)', tipo, freq, fs));
                xlabel(app.TiempoUIAxes, 'Tiempo (s)');
                ylabel(app.TiempoUIAxes, 'Amplitud');
                grid(app.TiempoUIAxes, 'on');

                app.redibujarEspectro();

                app.EstadoLabel.Text = sprintf( ...
                    'Estado: OK | N = %d muestras | Ejecuciones FFT: %d', ...
                    length(app.SenalGenerada), app.ContadorFFT);

            catch ME
                if ~isempty(dlg) && isvalid(dlg)
                    close(dlg);
                end
                uialert(app.UIFigure, ME.message, ...
                        'Error de Validación / Ejecución', 'Icon', 'error');
            end
        end

        function EscalaDropDownValueChanged(app, ~)
            app.redibujarEspectro();
            app.EstadoLabel.Text = sprintf( ...
                'Escala cambiada desde caché RAM | Ejecuciones FFT (invariante): %d', ...
                app.ContadorFFT);
        end
    end

    methods (Access = private)
        function createComponents(app)
            app.UIFigure = uifigure( ...
                'Name', 'Actividad 1: Analizador Acústico MVC (MATLAB)', ...
                'Position', [100 100 780 560]);

            app.PanelControles = uipanel(app.UIFigure, ...
                'Title', 'Parámetros de Control y Adquisición', ...
                'Position', [20 390 740 150]);

            app.FrecuenciaLabel = uilabel(app.PanelControles, ...
                'Text', 'Frecuencia Señal (Hz):', 'Position', [20 95 140 22]);
            app.FrecuenciaSlider = uislider(app.PanelControles, ...
                'Position', [25 75 210 3], 'Limits', [10 2000], 'Value', 100);

            app.FsLabel = uilabel(app.PanelControles, ...
                'Text', 'Frecuencia Muestreo fs (Hz):', 'Position', [265 95 170 22]);
            app.FsEditField = uieditfield(app.PanelControles, 'numeric', ...
                'Position', [265 65 150 28], 'Value', 10000);

            app.SenalLabel = uilabel(app.PanelControles, ...
                'Text', 'Tipo de Onda:', 'Position', [445 95 110 22]);
            app.SenalDropDown = uidropdown(app.PanelControles, ...
                'Position', [445 65 130 28], ...
                'Items', {'Senoidal', 'Cuadrada', 'Invalida'});

            app.EscalaLabel = uilabel(app.PanelControles, ...
                'Text', 'Escala Espectro:', 'Position', [595 95 120 22]);
            app.EscalaDropDown = uidropdown(app.PanelControles, ...
                'Position', [595 65 130 28], ...
                'Items', {'Lineal', 'Semilogarítmica'}, ...
                'ValueChangedFcn', createCallbackFcn(app, @EscalaDropDownValueChanged, true));

            app.ProcesarButton = uibutton(app.PanelControles, 'push', ...
                'Text', 'Sintetizar y Analizar FFT', ...
                'Position', [20 15 190 32], ...
                'ButtonPushedFcn', createCallbackFcn(app, @ProcesarButtonPushed, true));

            app.EstadoLabel = uilabel(app.PanelControles, ...
                'Text', 'Estado: Listo | Ejecuciones FFT: 0', ...
                'Position', [230 20 490 22]);

            app.TabGroup = uitabgroup(app.UIFigure, 'Position', [20 20 740 355]);
            app.TabTiempo = uitab(app.TabGroup, 'Title', 'Dominio del Tiempo');
            app.TabFrecuencia = uitab(app.TabGroup, 'Title', 'Dominio de la Frecuencia (FFT)');

            app.TiempoUIAxes = uiaxes(app.TabTiempo, 'Position', [25 20 685 290]);
            title(app.TiempoUIAxes, 'Señal en el Dominio del Tiempo');
            xlabel(app.TiempoUIAxes, 'Tiempo (s)');
            ylabel(app.TiempoUIAxes, 'Amplitud');

            app.EspectroUIAxes = uiaxes(app.TabFrecuencia, 'Position', [25 20 685 290]);
            title(app.EspectroUIAxes, 'Espectro Unilateral de Frecuencia');
            xlabel(app.EspectroUIAxes, 'Frecuencia (Hz)');
            ylabel(app.EspectroUIAxes, 'Magnitud Normalizada');
        end
    end

    methods (Access = public)
        function app = AnalizadorAcusticoMVC
            createComponents(app);
        end
    end
end