function [ registered_image, moving_image, fixed_image, transformation, fit, movingFileName, fixedFileName, t, info ] = stackGPS( moving_image, fixed_image, moving_res, fixed_res, channels, use_highpassfilt, bVerbose)
% Load two image files, (2D->2D, pseudo2D->3D, or 3D to 3D) and align them using rigid
% transformation. Output X,Y,Z,rotational offsets to aid physical adjustment of specimen to same position.
%
%   stackGPS            (no inputs, no outputs) opens the StackGPS GUI
%                       (MATLAB only: GNU Octave stops with stackGPS:noGUI)
%
%   [registered_image, moving_image, fixed_image, transformation, fit, ...
%       movingFileName, fixedFileName, t, info] = stackGPS(moving_image, ...
%       fixed_image, moving_res, fixed_res, channels, use_highpassfilt, bVerbose)
%
% Inputs (all optional, [] = default):
%   moving_image and fixed_image are image-containing matrices: Y-X (2D
%       frame), Y-X-Z, Y-X-Z-C or Y-X-Z-1-C (scimat order). Empty or omitted:
%       a dialog asks for a TIFF file. A 2D moving frame is searched for
%       slice by slice in the fixed stack (findposition2D); a moving stack
%       is registered to the fixed stack in 3D (findposition3D).
%   moving_res and fixed_res are vectors with the physical voxel size
%       [rows(Y) cols(X) slices(Z)], ex) [389/512 389/512 1] (um); a 4th
%       element (1) is added. Default: the pixel size stored in an ImageJ
%       or OME TIFF chosen in the dialog, otherwise 1 in each dimension.
%       If only one of the two is known (given or stored in its file), it
%       is used for both images, with the warning
%       stackGPS:pixelSizeAssumed, so that micrometres and pixels are not
%       mixed.
%   channels is the specific channel set to be used for registration:
%       1, 2, ... or a vector, ex) [1 2] for two channels (multichannel
%       registration); 0 = all channels. Default 1. A channel the image
%       does not have is an error (stackGPS:channel; for a file chosen in
%       the dialog, tiffclassreader:channel).
%   use_highpassfilt is a boolean flag (true/false) for use of
%       highpassfiltering during registration (default false): both images
%       are filtered with highpassfilt3 (sigma 50 pixels, 5 slices) before
%       the registration, files and arrays alike, so pass unfiltered images.
%   bVerbose: true shows the elastix output (default false). Where
%       StackGPS finds elastix, its number of threads and its temporary
%       files: environment variables STACKGPS_ELASTIX_PATH,
%       STACKGPS_ELASTIX_THREADS, STACKGPS_TMPDIR, STACKGPS_KEEP_TEMP
%       (docs/elastix.md).
%
% Outputs:
%   registered_image: the unfiltered moving image (selected channels)
%       resampled with the transformation found, on the grid of the fixed
%       image; single. For a 2D frame: the frame on the best slice.
%   moving_image, fixed_image: the images as read, channels selected, not
%       high-pass filtered.
%   transformation: 3D: elastix Euler parameters [rx ry rz tx ty tz]
%       (radians; units of res), mapping fixed to moving coordinates.
%       2D: [theta tx ty] (radians, pixels) of the best slice.
%   fit: final value of the elastix metric.
%   movingFileName, fixedFileName: files chosen in the dialogs ('' for
%       arrays).
%   t: elastix transform struct of the 3D registration ([] for a 2D
%       frame), for apply_transformation, which resamples other images
%       (e.g. other channels) of the moving stack in the same way. It is
%       in physical units: give apply_transformation the pixel size of
%       the moving stack.
%   info: 3D: rotation_matrix, optical_axis_tilt_deg, center_of_rotation.
%       2D: best slice, sub-slice depth, shift in pixels and units, NCC per
%       slice and the transform struct of the best slice (see findposition2D).
%
% Ingie Hong, Johns Hopkins Medical Institute, 2016


%selectTIFs % Select two tifs, first a moving image, and a reference fixed image

if nargin < 1 && nargout == 0 && exist('OCTAVE_VERSION', 'builtin')
    error('stackGPS:noGUI', ['The StackGPS GUI (a GUIDE app) needs MATLAB. In GNU Octave, give ' ...
        'stackGPS the images (help stackGPS) or use stackGPS_batch; called with an output ' ...
        '(registered = stackGPS();), stackGPS asks for the TIFF files in dialogs.']);
end

% Suppress errors related to Scanimage tif files
libtiff_warning = 'MATLAB:imagesci:tiffmexutils:libtiffWarning';
libtiff_state = warning('query', libtiff_warning);
warning('off', libtiff_warning);

if nargin < 1 && nargout ==0
    stackGPS_GUI; % If no arguments are supplied, load StackGPS GUI and stop.
    return
end
% For a function call, restore the warning state on exit (also after an error)
restore_libtiff_warning = onCleanup(@() warning(libtiff_state));

if nargin < 1, moving_image = []; end
if nargin < 2, fixed_image = []; end
if nargin < 3, moving_res = []; end
if nargin < 4, fixed_res = []; end

if nargin < 5 || isempty(channels)
    channels=1; % Default to channel 1
end

if nargin < 6 || isempty(use_highpassfilt)
    use_highpassfilt=false; % Default to not using highpassfiltering
end

if nargin < 7 || isempty(bVerbose)
    bVerbose=false;
end

PathName='';
movingFileName='';
fixedFileName='';

% GUI interface for selection of 2 tif files.
if isempty(moving_image)
    [movingFileName, PathName] = uigetfile(sg_tif_filter(),'Select the current moving image');

    if ~isequal(movingFileName,0)
        [moving_image, file_res] = tiffclassreader(fullfile(PathName,movingFileName),channels);
        if isempty(moving_res) && ~isempty(file_res)
            moving_res = file_res;
            disp(['Using the pixel size stored in the moving image file: ' num2str(moving_res(1:3)) ...
                ' (rows, columns, slices).'])
        end
    else
        error('No moving file.');
    end

else
    moving_image = select_channels(moving_image, channels, 'moving');
    disp('Proceeding with provided moving image.')
end
if use_highpassfilt
    disp('Highpass filtering to allow registration based on local features...')
    moving_filtered = highpassfilt3(moving_image,50);  % highpass filtering to allow registration based on local features
else
    moving_filtered = moving_image;
end

if isempty(fixed_image)

    [fixedFileName, PathName] = uigetfile(sg_tif_filter(),'Select the reference fixed image', [PathName movingFileName] );

    if ~isequal(fixedFileName,0)
        [fixed_image, file_res] = tiffclassreader(fullfile(PathName,fixedFileName),channels);
        if isempty(fixed_res) && ~isempty(file_res)
            fixed_res = file_res;
            disp(['Using the pixel size stored in the fixed image file: ' num2str(fixed_res(1:3)) ...
                ' (rows, columns, slices).'])
        end
    else
        error('No target fixed image file.');
    end

else
    fixed_image = select_channels(fixed_image, channels, 'fixed');
    disp('Proceeding with provided fixed image. ')
end
if use_highpassfilt
    disp('Highpass filtering to allow registration based on local features...')
    fixed_filtered = highpassfilt3(fixed_image,50);   % highpass filtering to allow registration based on local features
else
    fixed_filtered = fixed_image;
end
%disp('Done loading images')

% Only one pixel size known, e.g. a reference saved with its calibration and
% a new stack without one: 1x1x1 for the other image would register um
% against pixels. Assume the same pixel size for both.
if isempty(moving_res) && ~isempty(fixed_res)
    moving_res = fixed_res;
    warning('stackGPS:pixelSizeAssumed', ['No pixel size for the moving image: using that of ' ...
        'the fixed image, %s (rows, columns, slices). Give moving_res if they differ.'], ...
        num2str(fixed_res(1:min(3, end))));
elseif isempty(fixed_res) && ~isempty(moving_res)
    fixed_res = moving_res;
    warning('stackGPS:pixelSizeAssumed', ['No pixel size for the fixed image: using that of ' ...
        'the moving image, %s (rows, columns, slices). Give fixed_res if they differ.'], ...
        num2str(moving_res(1:min(3, end))));
end
% check for RESOLUTION info, if absent set as default
if isempty(moving_res)
    moving_res = [1 1 1 1];
    disp('No resolution information for moving image provided, using 1x1x1 pixels.')
end
if isempty(fixed_res)
    fixed_res = [1 1 1 1];
    disp('No resolution information for fixed image provided, using 1x1x1 pixels.')
end
% [rows cols slices frames]: the 4th element for multichannel (5-D) images
moving_res = double(moving_res(:)');
fixed_res = double(fixed_res(:)');
moving_res(end+1:4) = 1;
fixed_res(end+1:4) = 1;

if size(moving_filtered, 3) > 1
    % Register 3D->3D to find best matching transformation and visualize
    [registered_image, transformation, fit, t] = findposition3D( moving_filtered, fixed_filtered, moving_res, fixed_res, bVerbose);
    if use_highpassfilt
        % The registration ran on the filtered images: resample the
        % unfiltered moving image with the transformation found.
        registered_image = transform_channels(t, moving_image, moving_res);
    end
    try
        visualize_tranformation(registered_image, fixed_res);
    catch err
        warning('stackGPS:visualize', 'Could not show the registration result (%s).', err.message);
    end
    verbalize_tranformation(transformation);
    R = euler_zxy(transformation(1:3));
    info = struct('rotation_matrix', R, ...
        'optical_axis_tilt_deg', acosd(min(1, max(-1, R(3,3)))), ...
        'center_of_rotation', t.CenterOfRotationPoint);
else
    % 2D frame: find best matching slice and transformation and visualize.
    % The 2D search uses one channel.
    if size(moving_filtered, 5) > 1 || size(fixed_filtered, 5) > 1
        disp('2D search: using the first of the selected channels.')
    end
    [registered_image, transformation, fit, ~, info] = findposition2D( moving_filtered(:,:,1,1,1), fixed_filtered(:,:,:,1,1), bVerbose, fixed_res);
    if use_highpassfilt && ~isempty(info.t)
        % resample the unfiltered frame with the transform of the best slice
        t2 = info.t;
        t2.ResultImagePixelType = 'float';
        t2.ResultImageFormat = 'mha';   % one result file (private/sg_transformix)
        registered_image = sg_transformix(t2, moving_image(:,:,1,1,1));
    end
    t=[];
end

end

function im = select_channels(im, channels, which_image)
% Channel selection for Y-X-Z-C (4-D) and scimat Y-X-Z-T-C (5-D) arrays.
% One channel -> Y-X-Z; several (or 0 = all) -> Y-X-Z-1-C, the layout reg3D's
% multi-channel path expects.
if ndims(im) == 4
    im = permute(im, [1 2 3 5 4]);           % Y-X-Z-C -> Y-X-Z-1-C
end
if isequal(channels, 0)
    return                                   % all channels
end
nc = size(im, 5);
if ~isnumeric(channels) || any(channels(:) < 1) || any(channels(:) > nc) || any(channels(:) ~= round(channels(:)))
    error('stackGPS:channel', ['Channel %s does not exist: the %s image has %d channel(s) ' ...
        '(use 1 to %d, or 0 for all).'], mat2str(channels(:)'), which_image, nc, nc);
end
im = im(:, :, :, 1, channels);
end

function registered_image = transform_channels(t, img, res)
% Resample every channel of img (Y-X-Z or Y-X-Z-1-C) with the elastix
% transform t, as single (float output: no clipping or wrapping of 16-bit
% data). One channel at a time (private/sg_transformix, sg_image).
t.ResultImagePixelType = 'float';
t.ResultImageFormat = 'mha';
registered_image = [];
for ch = 1:size(img, 5)
    reg = sg_transformix(t, sg_image(img(:, :, :, 1, ch), res(1:3)));
    registered_image = cat(5, registered_image, reg.data);
end
end

function R = euler_zxy(p)
% elastix/ITK EulerTransform (ComputeZYX false): R = Rz * Rx * Ry
cx = cos(p(1)); sx = sin(p(1)); cy = cos(p(2)); sy = sin(p(2)); cz = cos(p(3)); sz = sin(p(3));
Rx = [1 0 0; 0 cx -sx; 0 sx cx];
Ry = [cy 0 sy; 0 1 0; -sy 0 cy];
Rz = [cz -sz 0; sz cz 0; 0 0 1];
R = Rz * Rx * Ry;
end
