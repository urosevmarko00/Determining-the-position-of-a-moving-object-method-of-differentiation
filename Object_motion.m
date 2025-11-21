classdef Object_motion < matlab.apps.AppBase

    % Properties that correspond to app components
    properties (Access = public)
        UIFigure                    matlab.ui.Figure
        ZatvoriButton               matlab.ui.control.Button
        Label                       matlab.ui.control.Label
        ThresholdEditField          matlab.ui.control.NumericEditField
        ThresholdEditFieldLabel     matlab.ui.control.Label
        ZavrsnifrejmEditField       matlab.ui.control.NumericEditField
        ZavrsnifrejmEditFieldLabel  matlab.ui.control.Label
        PocetnifrejmEditField       matlab.ui.control.NumericEditField
        PocetnifrejmEditFieldLabel  matlab.ui.control.Label
        ObradasnimkaButton          matlab.ui.control.Button
        PustisnimakButton           matlab.ui.control.Button
        UcitajsnimakButton          matlab.ui.control.Button
        UIAxes                      matlab.ui.control.UIAxes
    end

    
    properties (Access = private)
        positions % Description
        frames % Description
        video % Description
    end


    % Callbacks that handle component events
    methods (Access = private)

        % Button pushed function: UcitajsnimakButton
        function UcitajsnimakButtonPushed(app, event)
            [file, path] = uigetfile('*.*', 'Selektuj video');
            if ~ischar(file)
                msgbox('ERROR');
                return;
            end
            location = fullfile(path,file);
            app.video = VideoReader(location);
            app.frames = cell(1,app.video.NumFrames);
            for i = 1:numel(app.frames)
                app.frames{i} = read(app.video,i);
            end
            msgbox("Video uspešno učitan")
        end

        % Button pushed function: PustisnimakButton
        function PustisnimakButtonPushed(app, event)
            for i=1:numel(app.frames)
                frame = app.frames{i};
                imshow(frame, 'Parent',app.UIAxes);
                pause(0.05);
            end
                
        end

        % Button pushed function: ObradasnimkaButton
        function ObradasnimkaButtonPushed(app, event)
            if(app.PocetnifrejmEditField.Value > app.ZavrsnifrejmEditField.Value)
                msgbox('Poslednji frejm ne moze biti manji od pocetnog');
                return;
            end

            if(app.ThresholdEditField.Value <= 0)
                msgbox('Threshold mora biti veci od 0');
                return;
            end
            
            % Inicijalizacija za praćenje objekta
            objectPosition = []; % Pozicija objekta (x, y)
            objectDetected = false; % Da li je objekat detektovan
            
            % Određivanje početnog i krajnjeg frejma za analizu
            startFrame = app.PocetnifrejmEditField.Value; % Primer: početni frejm za analizu
            endFrame = app.ZavrsnifrejmEditField.Value;   % Primer: krajnji frejm za analizu

            frame = app.frames{startFrame};

            imshow(frame), title('Odabir regiona');
            region = round(getPosition(imrect)); % Korisnik bira region
            close

            % Postavljanje brojača za frejmove
            frameCount = 0;

            % Definisanje praga za binarizaciju
            threshold = app.ThresholdEditField.Value;

            app.positions = zeros(endFrame - startFrame + 1, 2); % Inicijalizacija niza pozicija
            %video.CurrentTime = startFrame / video.FrameRate; % Postavljanje početnog vremena

            for j = startFrame:endFrame
                % Čitanje trenutnog frejma
                frame = app.frames{j};
                
                % Povećanje brojača
                frameCount = frameCount + 1;
                % Konvertovanje u grayscale
                grayFrame = rgb2gray(frame);
                
                % Prva iteracija - postavljanje početnog frejma kao referentnog
                if frameCount == 1
                    referenceFrame = grayFrame;
                    continue; % Preskačemo prvu iteraciju jer nemamo šta da uporedimo
                end
                
                % Izračunavanje razlike između trenutnog frejma i referentnog
                grayFrame=imsharpen(grayFrame,'Radius',2, 'Amount',1);
                referenceFrame=imsharpen(referenceFrame,'Radius',2, 'Amount',1);
                differenceFrame = abs(double(grayFrame) - double(referenceFrame));
                
                %postavljanje referentnog frejma za sledeću iteraciju
                referenceFrame = grayFrame;

                % Binarizacija razlike
                binaryFrame = differenceFrame > threshold;
                
                % Detekcija kontura
                contourImage = bwconncomp(binaryFrame);
                stats = regionprops(contourImage, 'basic');
                
                % Iteracija kroz detektovane konture
                for i = 1:length(stats)
                    % Prikaz samo kontura odgovarajuće veličine
                    if stats(i).BoundingBox(3) * stats(i).BoundingBox(4) > 100 % Prag za veličinu objekta
                        % Centar konture
                        x = round(stats(i).BoundingBox(1) + stats(i).BoundingBox(3) / 2);
                        y = round(stats(i).BoundingBox(2) + stats(i).BoundingBox(4) / 2);
                        
                        % Ako je centar u zoni interesa (na primer, određeni region)
                        if x > region(1) && x < region(1) + region(3) && y > region(2) && y < region(2) + region(4)
                            objectPosition = [x, y];
                            objectDetected(j-startFrame+1) = true;
                            app.positions(j-startFrame+1,:) = stats(i).Centroid;
                        else
                            objectDetected(j-startFrame+1) = false;
                        end
                    end
                end
                
            end


            msgbox('Obrada je zavrsena');
            pause(2);
            close;

            % Predstavljanje pozicija na videu
            app.video.CurrentTime = startFrame / app.video.FrameRate; % Resetujemo vreme videa
            for i = startFrame:endFrame
                frame = app.frames{i};
                frame = insertShape(frame,"rectangle",region,"LineWidth",2,"color", 'blue');
                position = app.positions(i - startFrame+1, :);
                frame = insertMarker(frame, position, "circle" , 'color', 'red', 'size', 10);
                if objectDetected(i-startFrame+1)
                    % Prikazivanje pozicije objekta
                    app.Label.Text = (['Frame: ', num2str(i), ', Object Position: (', num2str(objectPosition(1)), ', ', num2str(objectPosition(2)), ')']);
                else
                    app.Label.Text = (['Frame: ', num2str(i), ', Object Not Detected']);
                end
                imshow(frame,'Parent',app.UIAxes);
                drawnow;
                pause(0.05);
            end

        end

        % Button pushed function: ZatvoriButton
        function ZatvoriButtonPushed(app, event)
            delete(app)
        end
    end

    % Component initialization
    methods (Access = private)

        % Create UIFigure and components
        function createComponents(app)

            % Create UIFigure and hide until all components are created
            app.UIFigure = uifigure('Visible', 'off');
            app.UIFigure.Position = [100 100 861 589];
            app.UIFigure.Name = 'MATLAB App';

            % Create UIAxes
            app.UIAxes = uiaxes(app.UIFigure);
            zlabel(app.UIAxes, 'Z')
            app.UIAxes.XTick = [];
            app.UIAxes.YTick = [];
            app.UIAxes.Box = 'on';
            app.UIAxes.Position = [313 173 514 384];

            % Create UcitajsnimakButton
            app.UcitajsnimakButton = uibutton(app.UIFigure, 'push');
            app.UcitajsnimakButton.ButtonPushedFcn = createCallbackFcn(app, @UcitajsnimakButtonPushed, true);
            app.UcitajsnimakButton.Position = [72 513 129 33];
            app.UcitajsnimakButton.Text = 'Ucitaj snimak';

            % Create PustisnimakButton
            app.PustisnimakButton = uibutton(app.UIFigure, 'push');
            app.PustisnimakButton.ButtonPushedFcn = createCallbackFcn(app, @PustisnimakButtonPushed, true);
            app.PustisnimakButton.Position = [73 458 129 33];
            app.PustisnimakButton.Text = 'Pusti snimak';

            % Create ObradasnimkaButton
            app.ObradasnimkaButton = uibutton(app.UIFigure, 'push');
            app.ObradasnimkaButton.ButtonPushedFcn = createCallbackFcn(app, @ObradasnimkaButtonPushed, true);
            app.ObradasnimkaButton.Position = [76 256 129 33];
            app.ObradasnimkaButton.Text = 'Obrada snimka';

            % Create PocetnifrejmEditFieldLabel
            app.PocetnifrejmEditFieldLabel = uilabel(app.UIFigure);
            app.PocetnifrejmEditFieldLabel.HorizontalAlignment = 'right';
            app.PocetnifrejmEditFieldLabel.Position = [53 362 78 22];
            app.PocetnifrejmEditFieldLabel.Text = 'Pocetni frejm:';

            % Create PocetnifrejmEditField
            app.PocetnifrejmEditField = uieditfield(app.UIFigure, 'numeric');
            app.PocetnifrejmEditField.Limits = [1 Inf];
            app.PocetnifrejmEditField.RoundFractionalValues = 'on';
            app.PocetnifrejmEditField.Position = [146 362 104 22];
            app.PocetnifrejmEditField.Value = 100;

            % Create ZavrsnifrejmEditFieldLabel
            app.ZavrsnifrejmEditFieldLabel = uilabel(app.UIFigure);
            app.ZavrsnifrejmEditFieldLabel.HorizontalAlignment = 'right';
            app.ZavrsnifrejmEditFieldLabel.Position = [57 321 78 22];
            app.ZavrsnifrejmEditFieldLabel.Text = 'Zavrsni frejm:';

            % Create ZavrsnifrejmEditField
            app.ZavrsnifrejmEditField = uieditfield(app.UIFigure, 'numeric');
            app.ZavrsnifrejmEditField.Limits = [1 Inf];
            app.ZavrsnifrejmEditField.RoundFractionalValues = 'on';
            app.ZavrsnifrejmEditField.Position = [146 321 104 22];
            app.ZavrsnifrejmEditField.Value = 200;

            % Create ThresholdEditFieldLabel
            app.ThresholdEditFieldLabel = uilabel(app.UIFigure);
            app.ThresholdEditFieldLabel.HorizontalAlignment = 'right';
            app.ThresholdEditFieldLabel.Position = [70 404 62 22];
            app.ThresholdEditFieldLabel.Text = 'Threshold:';

            % Create ThresholdEditField
            app.ThresholdEditField = uieditfield(app.UIFigure, 'numeric');
            app.ThresholdEditField.Limits = [10 150];
            app.ThresholdEditField.RoundFractionalValues = 'on';
            app.ThresholdEditField.Position = [147 404 100 22];
            app.ThresholdEditField.Value = 80;

            % Create Label
            app.Label = uilabel(app.UIFigure);
            app.Label.Position = [419 556 284 22];
            app.Label.Text = '';

            % Create ZatvoriButton
            app.ZatvoriButton = uibutton(app.UIFigure, 'push');
            app.ZatvoriButton.ButtonPushedFcn = createCallbackFcn(app, @ZatvoriButtonPushed, true);
            app.ZatvoriButton.Position = [699 30 129 33];
            app.ZatvoriButton.Text = 'Zatvori';

            % Show the figure after all components are created
            app.UIFigure.Visible = 'on';
        end
    end

    % App creation and deletion
    methods (Access = public)

        % Construct app
        function app = Object_motion

            % Create UIFigure and components
            createComponents(app)

            % Register the app with App Designer
            registerApp(app, app.UIFigure)

            if nargout == 0
                clear app
            end
        end

        % Code that executes before app deletion
        function delete(app)

            % Delete UIFigure when app is deleted
            delete(app.UIFigure)
        end
    end
end