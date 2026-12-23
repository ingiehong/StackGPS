function varargout = stackGPS_GUI(varargin)
% STACKGPS_GUI MATLAB code for stackGPS_GUI.fig
%      STACKGPS_GUI, by itself, creates a new STACKGPS_GUI or raises the existing
%      singleton*.
%
%      H = STACKGPS_GUI returns the handle to a new STACKGPS_GUI or the handle to
%      the existing singleton*.
%
%      STACKGPS_GUI('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in STACKGPS_GUI.M with the given input arguments.
%
%      STACKGPS_GUI('Property','Value',...) creates a new STACKGPS_GUI or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before stackGPS_GUI_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to stackGPS_GUI_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help stackGPS_GUI

% Last Modified by GUIDE v2.5 04-Mar-2019 15:33:08

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @stackGPS_GUI_OpeningFcn, ...
                   'gui_OutputFcn',  @stackGPS_GUI_OutputFcn, ...
                   'gui_LayoutFcn',  [] , ...
                   'gui_Callback',   []);
if nargin && ischar(varargin{1})
    gui_State.gui_Callback = str2func(varargin{1});
end

if nargout
    [varargout{1:nargout}] = gui_mainfcn(gui_State, varargin{:});
else
    gui_mainfcn(gui_State, varargin{:});
end
% End initialization code - DO NOT EDIT

% --- Executes during object creation, after setting all properties.
function figure1_CreateFcn(hObject, eventdata, handles)
% hObject    handle to figure1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Save useful variables in workspace variable sg

%disp('Creating main GUI...')

% --- Executes just before stackGPS_GUI is made visible.
function stackGPS_GUI_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to stackGPS_GUI (see VARARGIN)

% Choose default command line output for stackGPS_GUI
handles.output = hObject;

% Update handles structure
guidata(hObject, handles);

%disp('Opening main GUI...')
evalin('base','global sg;');
%assignin('base', 'sg', [])

% Typing stackGPS again while the window is open runs this function again
% (GUIDE singleton). Keep the loaded images and results then; initialise only
% a new window, or one whose state is gone (e.g. after 'clear global sg').
if isappdata(hObject, 'StackGPSInitialized') && state_belongs_to(handles)
    return
end

if ~isappdata(hObject, 'StackGPSInitialized')
    % Values such as 0.7598 or -12.03 fit the numeric boxes at 7 points
    % (at 8 points web figures, i.e. R2025a and later, clip them).
    set([handles.edit1 handles.edit2 handles.edit3 handles.edit4 handles.edit5 handles.edit6 ...
        handles.edit13 handles.edit14 handles.edit15 handles.edit16 handles.edit17 handles.edit18], ...
        'FontSize', 7);
    set(handles.pushbutton3, 'Enable', 'off', 'TooltipString', 'Not implemented yet');
    % Tooltips that the .fig holds from an older version (the GUIDE editor,
    % which would change them there, was removed in R2025a)
    set(handles.checkbox1, 'TooltipString', ['High-pass filter both images at Register, to ' ...
        'register on finer spatial features (saved and transformed images are not filtered)']);
    set(handles.pushbutton1, 'TooltipString', ['Open the fixed (reference) image: all its ' ...
        'channels, and its pixel size if the file stores one']);
    set(handles.pushbutton2, 'TooltipString', ['Open the moving image: all its channels, and ' ...
        'its pixel size if the file stores one']);
    set(handles.edit7, 'TooltipString', ['Channels to register: 0 for all, or channel numbers ' ...
        'such as 1 or 1 2 (used at Register; Open loads all channels)']);
    set(handles.pushbutton6, 'TooltipString', ['Resample all channels of the moving file with ' ...
        'the last 3D registration; saved as <name>_transformed.tif next to that file']);

    % Move window to left top corner
    movegui(handles.figure1, 'northwest')

    % Set StackGPS icon
    set_window_icon(hObject);
    setappdata(hObject, 'StackGPSInitialized', true);
end

% Default settings, no images, no results
initialize_state(handles);
% UIWAIT makes stackGPS_GUI wait for user response (see UIRESUME)
% uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = stackGPS_GUI_OutputFcn(hObject, eventdata, handles)
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.output;



function edit1_Callback(hObject, eventdata, handles)
% hObject    handle to edit1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit1 as text
%        str2double(get(hObject,'String')) returns contents of edit1 as a double

% Shared callback of the pixel-size boxes (edit1-6), the Channel box (edit7)
% and the High-pass check box (checkbox1): checks the new value and copies it
% into sg. The pixel-size boxes are labelled X Y Z, while resolution vectors
% are [rows(Y) cols(X) slices(Z) 1]: X box = res(2), Y box = res(1),
% Z box = res(3). Only the edited value is copied, so the full-precision
% pixel size read from a file is kept for the other boxes.
global sg
% the text as typed: if the state was cleared (clear global sg, clear all),
% ensure_state puts the default values back into the pixel-size boxes
typed_str = get(hObject, 'String');
ensure_state(handles);
tag = get(hObject, 'Tag');
box = find(strcmp(tag, {'edit1', 'edit2', 'edit3', 'edit4', 'edit5', 'edit6'}), 1);
if ~isempty(box)
    k = [2 1 3 2 1 3];                   % X Y Z (fixed), X Y Z (moving) -> index into res
    if box <= 3
        old = sg.fixed_res(k(box));
    else
        old = sg.moving_res(k(box));
    end
    [v, str, ok] = parse_pixel_size(typed_str);
    if ~ok
        errordlg('Pixel sizes must be positive numbers in micrometres (um), for example 0.76.', 'StackGPS');
        v = old;
        str = pixel_size_text(old);
    elseif v > 100
        warndlg(['A pixel size of ' str ' um is unusually large. The pixel-size boxes take micrometres (um).'], 'StackGPS');
    end
    set(hObject, 'String', str);
    if ok                                % typed: kept at Register (see pushbutton4)
        roles = {'moving', 'fixed'};
        role = roles{1 + (box <= 3)};
        if ~strcmp(res_source(role), 'file')
            sg.res_from.(role) = 'typed';    % a file pixel size stays the source of the other boxes
        end
        typed = res_typed(role);
        typed(k(box)) = true;            % this box, as [rows(Y) cols(X) slices(Z)]
        sg.res_typed.(role) = typed;
    end
    if box <= 3
        sg.fixed_res(k(box)) = v;
    else
        sg.moving_res(k(box)) = v;
    end
    if ~isequaln(v, old) && (~isempty(sg.t) || ~isempty(sg.registered_image))
        % the last registration used the old pixel size: Transform and Save
        % would combine its result with the new one
        clear_results(handles);
        disp('The pixel size changed: the last registration was cleared. Click Register again.')
    end
elseif strcmp(tag, 'edit7')
    [ch, ok] = parse_channels(typed_str);
    if ok
        sg.channels = ch;
    else
        errordlg('Channel: enter 0 for all channels, or one or more channel numbers such as 1 or 1 2.', 'StackGPS');
    end
    set(hObject, 'String', channels_text(sg.channels));
elseif strcmp(tag, 'checkbox1')
    sg.use_highpassfilt = get(hObject, 'Value');
end



% --- Executes during object creation, after setting all properties.
function edit1_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in pushbutton1.
function pushbutton1_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

global sg
ensure_state(handles);
% GUI interface for selection of fixed image file.

[fileName, pathName] = uigetfile(image_file_filter(), 'Select the reference fixed image', sg.fixedPathName);

if ~isequal(fileName,0)
    % All channels are loaded; stackGPS selects sg.channels at Register, so the
    % Channel box can still be changed after loading.
    try
        [img, pixel_size] = tiffclassreader(fullfile(pathName, fileName), 0);
    catch ME
        disp(['Could not open ' fileName ': ' ME.message])
        errordlg(sprintf('Could not open %s:\n%s', fileName, ME.message), 'StackGPS');
        return
    end
    sg.fixed_image = img;
    sg.fixedFileName = fileName;
    sg.fixedPathName = pathName;
    sg.fixed_res = use_file_pixel_size(handles, 'fixed', pixel_size, sg.fixed_res);
    set(handles.edit11, 'String', sg.fixedFileName);
    disp('Done loading target fixed image.')
else
    disp('No target fixed image file selected.');
    sg.fixed_image = [];
    sg.fixedFileName = '';
    set(handles.edit11, 'String', '');
end
show_image_label(handles, 'fixed');
clear_results(handles);                  % results belong to the images they came from

if isempty(sg.movingPathName)
    sg.movingPathName = sg.fixedPathName;
end


% --- Executes on button press in pushbutton2.
function pushbutton2_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton2 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

global sg
ensure_state(handles);
% GUI interface for selection of moving image file.

[fileName, pathName] = uigetfile(image_file_filter(), 'Select the current moving image', sg.movingPathName);

if ~isequal(fileName,0)
    % All channels are loaded; stackGPS selects sg.channels at Register.
    try
        [img, pixel_size] = tiffclassreader(fullfile(pathName, fileName), 0);
    catch ME
        disp(['Could not open ' fileName ': ' ME.message])
        errordlg(sprintf('Could not open %s:\n%s', fileName, ME.message), 'StackGPS');
        return
    end
    sg.moving_image = img;
    sg.movingFileName = fileName;
    sg.movingPathName = pathName;
    sg.moving_res = use_file_pixel_size(handles, 'moving', pixel_size, sg.moving_res);
    set(handles.edit12, 'String', sg.movingFileName);
    disp('Done loading moving image.')
else
    disp('No moving image file selected.');
    sg.moving_image = [];
    sg.movingFileName = '';
    set(handles.edit12, 'String', '');
end
show_image_label(handles, 'moving');
clear_results(handles);                  % results belong to the images they came from

if isempty(sg.fixedPathName)
    sg.fixedPathName = sg.movingPathName;
end

% --- Executes during object creation, after setting all properties.
function axes1_CreateFcn(hObject, eventdata, handles)
% hObject    handle to axes1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: place code in OpeningFcn to populate axes1

% Draw background and generate transparent text labels
% (the two image labels are tagged so that the callbacks can find them)

axes(hObject);
bakTag = get(gca, 'Tag');
h=imshow('BG.png');
set(h, 'AlphaData', 1);
text1 = text(110,200,'Fixed Image','backgroundcolor','none','FontSize',8,'parent',gca,'Tag','fixedLabel');
text2 = text(110,400,'Moving Image','backgroundcolor','none','FontSize',8,'parent',gca,'Tag','movingLabel');
text(60,650,'          Pixel Size (Fixed)          Channel             Pixel Size (Moving)','backgroundcolor','none','FontSize',8,'parent',gca)
text(60,700,'      X             Y             Z           (0=all)              X            Y             Z             ','backgroundcolor','none','FontSize',8,'parent',gca)

text(60,1100,'              Linear Offset                                         Euler Angle Offset  ','backgroundcolor','none','FontSize',8,'parent',gca)
text(60,1150,'      X             Y             Z                                   X            Y             Z             ','backgroundcolor','none','FontSize',8,'parent',gca)

hold on
plot([200 1600], [980 980], 'k')
text(60,980,'Results','backgroundcolor','none','FontSize',8,'parent',gca)
set(gca, 'Tag', bakTag);




function edit11_Callback(hObject, eventdata, handles)
% hObject    handle to edit11 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit11 as text
%        str2double(get(hObject,'String')) returns contents of edit11 as a double


% --- Executes during object creation, after setting all properties.
function edit11_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit11 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function edit12_Callback(hObject, eventdata, handles)
% hObject    handle to edit12 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit12 as text
%        str2double(get(hObject,'String')) returns contents of edit12 as a double


% --- Executes during object creation, after setting all properties.
function edit12_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit12 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function edit13_Callback(hObject, eventdata, handles)
% hObject    handle to edit13 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit13 as text
%        str2double(get(hObject,'String')) returns contents of edit13 as a double


% --- Executes during object creation, after setting all properties.
function edit13_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit13 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in pushbutton3.
function pushbutton3_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton3 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

disp('Currently disabled.')

% --- Executes on button press in pushbutton4.
function pushbutton4_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton4 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
global sg
ensure_state(handles);
if isappdata(handles.figure1, 'StackGPSBusy')
    return                               % a registration is already running
end
if isempty(sg.moving_image) || isempty(sg.fixed_image)
    errordlg('Open a fixed and a moving image first.', 'StackGPS');
    return
end
% A pixel size read from one file while the boxes of the other image still
% hold the defaults (its file has none, e.g. a ScanImage or plain TIFF): 0.1266
% um against the real pixel size mixes two scales, and the registration fails
% or is wrong. Use the pixel size from the file for both, as stackGPS does with
% its file dialogs; a typed pixel size is kept.
assume_one_pixel_size(handles);
res = [sg.fixed_res(1:3) sg.moving_res(1:3)];
if ~all(isfinite(res) & res > 0)
    errordlg('Enter the pixel sizes (um) of both stacks.', 'StackGPS');
    return
end
msg = check_channels(sg.fixed_image, sg.moving_image, sg.channels);
if ~isempty(msg)
    errordlg(msg, 'StackGPS');
    return
end

disp('Starting registration (this may take several minutes depending on image size)...')
% The buttons and the setting boxes stay off until Register returns (also
% after an error): a second Register, an Open or Switch, or a new pixel size
% or channel during the registration, would mix up the images, the settings
% and the results.
buttons = [handles.pushbutton1 handles.pushbutton2 handles.pushbutton4 handles.pushbutton5 ...
    handles.pushbutton6 handles.pushbutton7 handles.pushbutton8 handles.edit1 handles.edit2 ...
    handles.edit3 handles.edit4 handles.edit5 handles.edit6 handles.edit7 handles.checkbox1 ...
    handles.checkbox2];
set(buttons, 'Enable', 'off');
setappdata(handles.figure1, 'StackGPSBusy', true);
busy = onCleanup(@() end_busy(handles.figure1, buttons)); %#ok<NASGU>
clear_results(handles);
drawnow
channels = sg.channels;
try
    [registered_image, ~, ~, transformation, fit, ~, ~, t, info] = stackGPS( sg.moving_image, sg.fixed_image, sg.moving_res, sg.fixed_res, channels, sg.use_highpassfilt, get(handles.checkbox2, 'Value'));
catch ME
    fprintf(2, '%s\n', getReport(ME, 'extended', 'hyperlinks', 'off'));
    if ishandle(handles.figure1)
        clear_results(handles);
    end
    msg = ME.message;
    if ~strncmpi(msg, 'Registration failed', 19)   % sg_elastix may already say so
        msg = ['Registration failed: ' msg];
    end
    errordlg(msg, 'StackGPS');
    return
end
if ~ishandle(handles.figure1) || ~state_belongs_to(handles)
    return                               % the window was closed or reset during the registration
end
sg.registered_image = registered_image;
sg.transformation = transformation;
sg.fit = fit;
sg.t = t;
sg.info = info;
sg.registered_channels = channels;       % Movie compares the fixed image in these channels
if length(sg.transformation)==6
    % 3D->3D: translation (um, 0.01) and the rotation to apply (deg, 0.1)
    set(handles.edit13, 'String', num2str(round(100*sg.transformation(4))/100));
    set(handles.edit14, 'String', num2str(round(100*sg.transformation(5))/100));
    set(handles.edit15, 'String', num2str(round(100*sg.transformation(6))/100));
    set(handles.edit16, 'String', num2str(round(-10*sg.transformation(1)*360/pi/2)/10));
    set(handles.edit17, 'String', num2str(round(-10*sg.transformation(2)*360/pi/2)/10));
    set(handles.edit18, 'String', num2str(round(-10*sg.transformation(3)*360/pi/2)/10));
    set(handles.edit15, 'TooltipString', '');
elseif length(sg.transformation)==3
    % 2D->3D: in-plane shift (um), in-plane rotation, and in the Z box the
    % depth of the frame in the reference (fixed) stack, from its first slice
    set(handles.edit13, 'String', num2str(sg.info.translation_um(1),3));
    set(handles.edit14, 'String', num2str(sg.info.translation_um(2),3));
    set(handles.edit15, 'String', num2str(sg.info.z_um,3));
    set(handles.edit16, 'String', '');
    set(handles.edit17, 'String', '');
    set(handles.edit18, 'String', num2str(sg.info.angle_deg,2));
    set(handles.edit15, 'TooltipString', 'Depth of the 2D frame in the reference stack (um from its first slice)');
    fprintf(['The Z box shows the depth of the 2D frame in the reference stack: %.2f um ' ...
        'from its first slice (best slice %d).\n'], sg.info.z_um, sg.info.best_slice);
    if isfield(sg.info, 'cancelled') && sg.info.cancelled
        warndlg(['The 2D search was cancelled: the result is the best match among the slices ' ...
            'searched so far and may be wrong.'], 'StackGPS');
    end
end
disp('Done!')


% --- Executes on button press in pushbutton5.
function pushbutton5_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton5 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

global sg
ensure_state(handles);
if isempty(sg.fixed_image) || isempty(sg.registered_image)
    errordlg('Images not found. Please load images and register first.','No Image Error');
    return
end
disp('Starting movie visualization...')
% sg.fixed_image holds every channel of its file, the registered image only the
% channels used for the registration (in that order): show the first of those.
fixed_channel = 1;
if ~isempty(sg.registered_channels) && ~isequal(sg.registered_channels, 0)
    fixed_channel = sg.registered_channels(1);
end
try
    visualize3D(sg.fixed_image(:,:,:,:,fixed_channel), sg.registered_image(:,:,:,:,1), 0.5, 1)
catch ME
    fprintf(2, '%s\n', getReport(ME, 'extended', 'hyperlinks', 'off'));
    errordlg(['Movie Visualization failed: ' ME.message], 'StackGPS');
    return
end
disp('Done!')

% --- Executes on button press in pushbutton6.
function pushbutton6_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton6 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

global sg
ensure_state(handles);
if isempty(sg.t) || length(sg.transformation) ~= 6
    errordlg('Transform needs a 3D-to-3D registration: register two stacks first.', 'StackGPS');
    return
end
disp('Applying found transformation to current moving image...')
try
    % every channel of the moving file, resampled into the fixed image's grid
    apply_transformation(fullfile(sg.movingPathName, sg.movingFileName), 0, sg.moving_res, sg.t);
catch ME
    fprintf(2, '%s\n', getReport(ME, 'extended', 'hyperlinks', 'off'));
    errordlg(['Transform failed: ' ME.message], 'StackGPS');
    return
end
disp('Done!')

% --- Executes on button press in pushbutton7.
function pushbutton7_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton7 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

global sg
ensure_state(handles);
if isempty(sg.registered_image)
    errordlg('Nothing to save: register first.', 'StackGPS');
    return
end
disp('Saving registered moving image...')
[~,name,~] = fileparts(sg.movingFileName);
outputFileName = fullfile(sg.movingPathName, [name '_registered.tif']);
try
    % the registered image lies in the fixed image's grid
    save_tif(uint16(sg.registered_image), outputFileName, sg.fixed_res);
catch ME
    fprintf(2, '%s\n', getReport(ME, 'extended', 'hyperlinks', 'off'));
    errordlg(['Saving failed: ' ME.message], 'StackGPS');
    return
end
disp(['Saved ' outputFileName])
disp('Done!')


% --- Executes on button press in pushbutton8.
function pushbutton8_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton8 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

global sg
ensure_state(handles);
temp.image = sg.moving_image;
sg.moving_image = sg.fixed_image;
sg.fixed_image = temp.image;

temp.res = sg.moving_res;
sg.moving_res = sg.fixed_res;
sg.fixed_res = temp.res;
sg.res_from = struct('fixed', res_source('moving'), 'moving', res_source('fixed'));
sg.res_typed = struct('fixed', res_typed('moving'), 'moving', res_typed('fixed'));

show_pixel_size(handles, 'fixed', sg.fixed_res);
show_pixel_size(handles, 'moving', sg.moving_res);

temp.PathName = sg.movingPathName;
sg.movingPathName = sg.fixedPathName;
sg.fixedPathName = temp.PathName;

temp.FileName = sg.movingFileName;
sg.movingFileName = sg.fixedFileName;
sg.fixedFileName = temp.FileName;

set(handles.edit12, 'String', sg.movingFileName);
set(handles.edit11, 'String', sg.fixedFileName);
show_image_label(handles, 'fixed');
show_image_label(handles, 'moving');

% The results were computed in the other direction.
clear_results(handles);

% --- Executes on button press in checkbox2.
function checkbox2_Callback(hObject, eventdata, handles)
% hObject    handle to checkbox2 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of checkbox2


% ----------------------------------------------------------------------------
% Helper functions (not callbacks)

function initialize_state(handles)
% Puts the global sg, and what the window shows, into the state of a newly
% opened GUI: default pixel sizes, no images, no results.
global sg
%% Some defaults
set(handles.edit1,'String', '0.1266');
set(handles.edit2,'String', '0.1266');
set(handles.edit4,'String', '0.1266');
set(handles.edit5,'String', '0.1266');
set(handles.edit3,'String', '1');
set(handles.edit6,'String', '1');
%set(handles.edit7,'String', '2');

%% Initialize some settings
sg = struct();
sg.moving_image=[];
sg.fixed_image=[];
sg.moving_res = read_pixel_size(handles, 'moving');
sg.fixed_res = read_pixel_size(handles, 'fixed');
% Where the values in the pixel-size boxes come from: 'default' (the values
% above), 'file' (read from the image file, also when some of its boxes are
% typed afterwards) or 'typed' (the file held none); res_typed: which boxes
% were typed, as [rows(Y) cols(X) slices(Z)]. See pushbutton4.
sg.res_from = struct('fixed', 'default', 'moving', 'default');
sg.res_typed = struct('fixed', false(1, 3), 'moving', false(1, 3));
[sg.channels, ok] = parse_channels(get(handles.edit7, 'String'));
if ~ok
    sg.channels = 0;
end
set(handles.edit7, 'String', channels_text(sg.channels));
sg.use_highpassfilt = get(handles.checkbox1, 'Value');
sg.movingPathName='';
sg.fixedPathName='';
sg.movingFileName='';
sg.fixedFileName='';
sg.handles = handles;

% The window shows the same: no file names, no image sizes, no results
set([handles.edit11 handles.edit12], 'String', '');
show_image_label(handles, 'fixed');
show_image_label(handles, 'moving');
clear_results(handles);


function tf = state_belongs_to(handles)
% True if the global sg holds the state of this window.
global sg
tf = isstruct(sg) && isfield(sg, 'handles') && isfield(sg.handles, 'figure1') && ...
    isequal(sg.handles.figure1, handles.figure1);


function ensure_state(handles)
% The callbacks work on the global sg. If it no longer holds this window's
% state (e.g. after 'clear global sg' or 'clear all'), start from a new state.
if ~state_belongs_to(handles)
    disp('The StackGPS settings were cleared from memory: the window has been reset.')
    initialize_state(handles);
end


function clear_results(handles)
% Forgets the last registration and empties the result boxes. Called whenever
% the images change, so that Movie, Transform and Save never use old results.
global sg
sg.registered_image = [];
sg.transformation = [];
sg.fit = [];
sg.t = [];
sg.info = [];
sg.registered_channels = [];
set([handles.edit13 handles.edit14 handles.edit15 handles.edit16 handles.edit17 handles.edit18], 'String', '');
set(handles.edit15, 'TooltipString', '');


function end_busy(fig, buttons)
% Runs when Register returns, also after an error: buttons on again, unless
% the window has been closed meanwhile.
if ishandle(fig) && isappdata(fig, 'StackGPSBusy')
    rmappdata(fig, 'StackGPSBusy');
end
buttons = buttons(ishandle(buttons));
if ~isempty(buttons)
    set(buttons, 'Enable', 'on');
end


function msg = check_channels(fixed_image, moving_image, channels)
% Empty if the channels to register exist in both images, else the reason.
% The images are Y-X-Z (one channel) or Y-X-Z-1-C. Two stacks are registered
% with all selected channels, so channel 0 (all) needs the same number of
% channels in both; a 2D frame is searched for with the first selected channel.
nf = size(fixed_image, 5);
nm = size(moving_image, 5);
msg = '';
if isequal(channels, 0)
    if nf ~= nm && size(moving_image, 3) > 1
        msg = sprintf(['The fixed image has %d channel(s) and the moving image %d: enter the ' ...
            'channel(s) to register in the Channel box.'], nf, nm);
    end
elseif any(channels > min(nf, nm))
    msg = sprintf('Channel %s does not exist: the fixed image has %d channel(s) and the moving image %d.', ...
        channels_text(channels(channels > min(nf, nm))), nf, nm);
end


function [v, str, ok] = parse_pixel_size(str)
% Pixel size (um) as typed into a box. A decimal comma counts as a decimal
% point (str2double('0,76') would give 76). An empty box gives NaN: not set.
str = strtrim(strrep(str, ',', '.'));
if isempty(str)
    v = NaN;
    ok = true;
else
    v = str2double(str);
    ok = isreal(v) && isfinite(v) && v > 0;   % str2double also reads '1+2i'
end


function str = pixel_size_text(v)
% A pixel size as shown in a box: 4 significant digits fit the box.
if isfinite(v)
    str = num2str(v, 4);
else
    str = '';
end


function b = pixel_size_boxes(handles, which)
% The X, Y and Z pixel-size boxes of the fixed or the moving image.
if strcmp(which, 'fixed')
    b = [handles.edit1 handles.edit2 handles.edit3];
else
    b = [handles.edit4 handles.edit5 handles.edit6];
end


function res = read_pixel_size(handles, which)
% [rows(Y) cols(X) slices(Z) 1] in um from the X, Y and Z boxes of the fixed or
% the moving image; NaN for an empty or invalid box.
b = pixel_size_boxes(handles, which);
xyz = nan(1, 3);
for i = 1:3
    [v, ~, ok] = parse_pixel_size(get(b(i), 'String'));
    if ok
        xyz(i) = v;
    end
end
res = [xyz([2 1 3]) 1];


function show_pixel_size(handles, which, res)
% Shows res = [rows(Y) cols(X) slices(Z) ...] (um) in the X, Y and Z boxes of
% the fixed or the moving image.
b = pixel_size_boxes(handles, which);
xyz = res([2 1 3]);
for i = 1:3
    set(b(i), 'String', pixel_size_text(xyz(i)));
end


function res = use_file_pixel_size(handles, which, pixel_size, res)
% If the file holds a pixel size ([rows(Y) cols(X) slices(Z) ...] um), returns
% and shows it; otherwise keeps res, the values in the boxes (at Register, the
% pixel size of the other image if only that one came from its file and these
% boxes still hold the defaults: see assume_one_pixel_size).
global sg
px = double(pixel_size(:)');
if numel(px) >= 3 && all(isfinite(px(1:3))) && all(px(1:3) > 0)
    res = [px(1:3) 1];
    show_pixel_size(handles, which, res);
    sg.res_from.(which) = 'file';
    sg.res_typed.(which) = false(1, 3);
elseif all(isfinite(res(1:3)))
    fprintf('The file holds no pixel size: using the boxes (X %s, Y %s, Z %s um).\n', ...
        pixel_size_text(res(2)), pixel_size_text(res(1)), pixel_size_text(res(3)));
else
    disp('The file holds no pixel size: enter it in the pixel-size boxes (um).')
end


function s = res_source(which)
% Where the pixel size of the fixed or the moving image came from: 'default',
% 'file' or 'typed' (see initialize_state).
global sg
s = 'default';
if isfield(sg, 'res_from') && isfield(sg.res_from, which)
    s = sg.res_from.(which);
end


function t = res_typed(which)
% Which pixel-size boxes of the fixed or the moving image were typed, as
% [rows(Y) cols(X) slices(Z)] (see edit1_Callback).
global sg
t = false(1, 3);
if isfield(sg, 'res_typed') && isfield(sg.res_typed, which)
    t = sg.res_typed.(which);
end


function assume_one_pixel_size(handles)
% Register: if the pixel size of one image was read from its file and the
% file of the other holds none, the boxes of the other image that were not
% typed (they still hold the defaults) get the values of the first image
% (shown in its boxes, with the warning stackGPS:pixelSizeAssumed). Typed
% values are kept, in both images: typing one Z step does not leave X and Y
% of the other image at the defaults.
global sg
if ~all(isfinite([sg.fixed_res(1:3) sg.moving_res(1:3)]))
    return                               % an emptied box: Register stops with its error dialog
end
roles = {'fixed', 'moving'};
for i = 1:2
    j = 3 - i;                           % the other image
    ri = sg.([roles{i} '_res']);
    rj = sg.([roles{j} '_res']);
    free = ~res_typed(roles{j});         % its boxes not typed, [rows(Y) cols(X) slices(Z)]
    if strcmp(res_source(roles{i}), 'file') && ~strcmp(res_source(roles{j}), 'file') && ...
            ~isequal(ri(free), rj(free))
        rj(free) = ri(free);
        sg.([roles{j} '_res']) = rj;
        show_pixel_size(handles, roles{j}, rj);
        if all(free)
            warning('stackGPS:pixelSizeAssumed', ['The %s file holds no pixel size: using that ' ...
                'of the %s image (X %s, Y %s, Z %s um). Enter the %s pixel size in its boxes ' ...
                'and register again if they differ.'], roles{j}, roles{i}, pixel_size_text(ri(2)), ...
                pixel_size_text(ri(1)), pixel_size_text(ri(3)), roles{j});
        else
            warning('stackGPS:pixelSizeAssumed', ['The %s file holds no pixel size: its boxes ' ...
                'not typed take the values of the %s image (now X %s, Y %s, Z %s um). Enter ' ...
                'the %s pixel size in all its boxes and register again if they differ.'], ...
                roles{j}, roles{i}, pixel_size_text(rj(2)), pixel_size_text(rj(1)), ...
                pixel_size_text(rj(3)), roles{j});
        end
        return
    end
end


function [ch, ok] = parse_channels(str)
% Channel box: 0 (all channels) or one or more channel numbers, separated by
% spaces or commas, e.g. '1', '1 2' or '[1,2]'. The text is not evaluated.
s = strtrim(regexprep(str, '[\[\],;]', ' '));
ch = [];
ok = ~isempty(regexp(s, '^\d+(\s+\d+)*$', 'once'));
if ok
    ch = sscanf(s, '%d')';
    ok = isequal(ch, 0) || (all(ch >= 1) && numel(unique(ch)) == numel(ch));
end
if ~ok
    ch = [];
end


function str = channels_text(ch)
% Channel numbers as shown in the Channel box, e.g. '1 2'.
str = strtrim(sprintf('%d ', ch));


function filter = image_file_filter()
% File types offered by the Open buttons. TIFF files are read directly (with
% Java and bfmatlab, OME-TIFFs go through Bio-Formats); the other formats go
% through Bio-Formats (bfmatlab), which needs Java.
filter = {'*.tif;*.tiff;*.btf;*.czi;*.lsm;*.nd2;*.lif;*.oib;*.oif;*.ims;*.xml', 'Microscopy images'; ...
    '*.*', 'All files'};


function show_image_label(handles, which)
% Writes the image size and channel count of the loaded image next to
% 'Fixed Image' or 'Moving Image' (texts drawn on axes1 by axes1_CreateFcn).
global sg
if strcmp(which, 'fixed')
    tag = 'fixedLabel'; index = 8; txt = 'Fixed Image'; pad = '     '; img = sg.fixed_image;
else
    tag = 'movingLabel'; index = 7; txt = 'Moving Image'; pad = '  '; img = sg.moving_image;
end
if ~isempty(img)
    txt = [txt pad '(' image_size_text(img) ')'];
end
if ~ishandle(handles.axes1)
    return
end
h = findobj(handles.axes1, 'Tag', tag);
if isempty(h)
    % labels drawn without tags: axes1_CreateFcn draws the fixed label 8th
    % and the moving label 7th from the top of the Children list
    kids = get(handles.axes1, 'Children');
    if numel(kids) >= index
        h = kids(index);
    end
end
if ~isempty(h)
    set(h(1), 'String', txt);
end


function txt = image_size_text(img)
% 'Dimensions: rows x columns x slices, channels' of a Y-X-Z(-T-C) image.
sz = [size(img) 1 1 1];
txt = sprintf('Dimensions: %d x %d x %d', sz(1), sz(2), sz(3));
if sz(4) > 1
    txt = sprintf('%s, %d time points', txt, sz(4));
end
if sz(5) == 1
    txt = [txt ', 1 channel'];
else
    txt = sprintf('%s, %d channels', txt, sz(5));
end


function set_window_icon(fig)
% StackGPS window icon. Figures have an Icon property from R2025a on; older
% releases set the icon through the JavaFrame (Java figures only).
iconFile = fullfile(fileparts(mfilename('fullpath')), 'ICON.png');
if ~exist(iconFile, 'file')
    iconFile = which('ICON.png');        % this file is used outside StackGPS/GUI
end
if isempty(iconFile)
    disp('Failed to load window icon.')
    return
end
try
    set(fig, 'Icon', iconFile);
catch
    ws = warning;
    try
        warning('off', 'MATLAB:HandleGraphics:ObsoletedProperty:JavaFrame');
        warning('off', 'MATLAB:ui:javaframe:PropertyToBeRemoved');
        javaFrame = get(fig, 'JavaFrame');
        javaFrame.setFigureIcon(javax.swing.ImageIcon(iconFile));
    catch
        disp('Failed to load window icon.')
    end
    warning(ws);
end
