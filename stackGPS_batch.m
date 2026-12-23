function [registered_image, moving_image, fixed_image, transformation, fit, movingFileName, fixedFileName, t, info] = stackGPS_batch( moving_image, fixed_image, moving_res, fixed_res, channels, use_highpassfilt, outdir)
% Load multiple image files, (3D to 3D) and align them using rigid
% transformation. Output X,Y,Z,rotational offsets to aid physical adjustment of specimen to same position.
%
%   moving_image is a cell array of image-containing matrices ([] to pick files)
%   fixed_image is an image-containing matrix ([] to pick a file)
%   moving_res and fixed_res are vectors with the physical voxel size
%       [rows(Y) cols(X) slices(Z)], ex) [389/512 389/512 1]. Default: the
%       pixel size stored in the files chosen in the dialogs (ImageJ or
%       OME metadata). A file without one gets the pixel size of the other
%       image (warning stackGPS:pixelSizeAssumed, see stackGPS); 1.0 in each
%       dimension is used only when neither image has one.
%   channels is the specific channel set to be used for registration:
%       1, 2, ... or a vector, ex) [1 2] for two channels; default all (0)
%   use_highpassfilt is a boolean flag (true/false) for use of
%       highpassfiltering during registration (done by stackGPS; pass
%       unfiltered images).
%   outdir (optional) is the folder for the registered stacks and
%       stackGPS_batch_log.csv. Default: a 'Registered' folder next to the
%       moving files picked in the dialog. When the moving images are
%       passed in moving_image, nothing is written unless outdir is given.
%
%   Each moving stack is registered by stackGPS. TRANSFORMATION has one row
%   per moving stack (elastix order: theta_x theta_y theta_z in radians,
%   then t_x t_y t_z in units of RES), FIT one value per stack, and
%   REGISTERED_IMAGE (single), MOVING_IMAGE (channels selected),
%   MOVINGFILENAME, T and INFO are cell arrays with one element per stack
%   (see stackGPS). The saved stacks are the unfiltered
%   moving images resampled onto the fixed grid, in the class of the input
%   (float input is saved as uint16), as ImageJ hyperstacks with the pixel
%   size of the fixed image (if only the moving files store one, the pixel
%   size that stackGPS assumed for the fixed image); the fixed image is saved
%   next to them (as fixed_<name> when a moving stack has the same file name,
%   fixed_fixed_<name> when one is also named fixed_<name>, and so on).
%
% Ingie Hong, Johns Hopkins Medical Institute, 2016

% Suppress errors related to Scanimage tif files (restored on exit)
libtiff_warning = 'MATLAB:imagesci:tiffmexutils:libtiffWarning';
libtiff_state = warning('query', libtiff_warning);
warning('off', libtiff_warning);
restore_libtiff_warning = onCleanup(@() warning(libtiff_state));

if nargin < 3, moving_res = []; end
if nargin < 4, fixed_res = []; end
if nargin < 5 || isempty(channels)
    channels=0; % Default to All channels
end
if nargin < 6 || isempty(use_highpassfilt)
    use_highpassfilt=false; % Default to not using highpassfiltering
end
if nargin < 7
    outdir='';
end

% GUI interface for selection of multiple tif files.
PathName='';
fixed_file_res = [];
moving_file_res = {};
if nargin < 2 || isempty(fixed_image)
    [fixedFileName, PathName] = uigetfile(sg_tif_filter(),'Select the reference fixed image');
    if isequal(fixedFileName,0)
        error('No target fixed image file.');
    end
    [fixed_image, fixed_file_res] = tiffclassreader(fullfile(PathName,fixedFileName),channels);
    if isempty(fixed_res) && ~isempty(fixed_file_res)
        fixed_res = fixed_file_res;
        disp(['Using the pixel size stored in the fixed image file: ' num2str(fixed_res(1:3)) ...
            ' (rows, columns, slices).'])
    end
else
    fixed_image = select_channels(fixed_image, channels, 'fixed');
    fixedFileName = 'fixed.tif';
    disp('Proceeding with provided fixed image.')
end

if nargin < 1 || isempty(moving_image)
    [movingFileName, movingPathName] = uigetfile(sg_tif_filter(),'Select the multiple moving images', PathName, 'MultiSelect', 'on');
    if isequal(movingFileName,0)
        error('No moving files.');
    end
    if ~iscell(movingFileName), movingFileName={movingFileName}; end
    moving_image = cell(1, numel(movingFileName));
    moving_file_res = cell(1, numel(movingFileName));
    for i=1:numel(movingFileName)
        [moving_image{i}, moving_file_res{i}] = tiffclassreader(fullfile(movingPathName,movingFileName{i}),channels);
    end
    if isempty(outdir)
        outdir = fullfile(movingPathName, 'Registered');
    end
else
    if ~iscell(moving_image), moving_image = {moving_image}; end
    for i=1:numel(moving_image)
        moving_image{i} = select_channels(moving_image{i}, channels, sprintf('moving (%d)', i));
    end
    movingFileName = arrayfun(@(i) sprintf('moving_%02d.tif', i), 1:numel(moving_image), 'UniformOutput', false);
    disp('Proceeding with provided moving images.')
end
disp('Done loading images')

n = numel(moving_image);
registered_image = cell(1, n);
transformation = nan(n, 6);
fit = nan(n, 1);
t = cell(1, n);
info = cell(1, n);
grid_res = cell(1, n);    % pixel size of the fixed grid in each registration
for i=1:n
    fprintf('\n=== %s (%d of %d) ===\n', movingFileName{i}, i, n);
    if size(moving_image{i}, 3) < 2
        error('For batch registration, both fixed and moving images must be 3D or 3D+channels (%s).', movingFileName{i});
    end
    res_i = moving_res;
    if isempty(res_i) && numel(moving_file_res) >= i && ~isempty(moving_file_res{i})
        res_i = moving_file_res{i};     % pixel size stored in this moving file
        fprintf('Using the pixel size stored in %s: %s (rows, columns, slices).\n', ...
            movingFileName{i}, num2str(res_i(1:3)));
    end
    % stackGPS uses the moving pixel size for the fixed image if that has none
    grid_res{i} = fixed_res;
    if isempty(grid_res{i}), grid_res{i} = res_i; end
    % Channels were selected above, so stackGPS gets 0 (= use what is there).
    [registered_image{i}, ~, ~, tr, fit(i), ~, ~, t{i}, info{i}] = stackGPS( moving_image{i}, fixed_image, res_i, fixed_res, 0, use_highpassfilt, false);
    transformation(i, :) = tr(:)';
    drawnow;
end

if ~isempty(outdir)
    if ~exist(outdir, 'dir'), mkdir(outdir); end
    % the registered stacks lie on the grid of the fixed image
    save_res = fixed_res;
    if isempty(save_res)
        save_res = fixed_file_res;   % pixel size stored in the fixed file, if any
    end
    for i=1:n
        if isinteger(moving_image{i})
            cls = class(moving_image{i});
        else
            cls = 'uint16';
        end
        res_out = save_res;
        if isempty(res_out)
            res_out = grid_res{i};   % assumed from the moving file (or none)
        end
        save_tif(cast(registered_image{i}, cls), fullfile(outdir, movingFileName{i}), res_out); % Save the moving images
    end
    if isempty(save_res) && ~isempty(grid_res{1}) && all(cellfun(@(r) isequal(r, grid_res{1}), grid_res))
        save_res = grid_res{1};      % the same assumed pixel size in every registration
    end
    fixed_out = fixedFileName;
    while any(strcmpi(fixed_out, movingFileName))
        % a moving stack has the file name of the fixed image (e.g. picked
        % from another folder), or the prefixed name: keep its registered result
        fixed_out = ['fixed_' fixed_out]; %#ok<AGROW>
    end
    if ~strcmp(fixed_out, fixedFileName)
        fprintf('A moving stack is also named %s: the fixed image is saved as %s.\n', fixedFileName, fixed_out);
    end
    save_tif(fixed_image, fullfile(outdir, fixed_out), save_res); % Save the fixed image
    write_log(fullfile(outdir, 'stackGPS_batch_log.csv'), movingFileName, fixedFileName, transformation, fit, info);
    fprintf('Registered stacks and stackGPS_batch_log.csv written to %s\n', outdir);
end

% Summary, in the GUI's convention (translation +t, rotation -theta)
fprintf('\n%-28s %8s %8s %8s %9s %9s %9s %7s\n', 'moving stack', 'rot X', 'rot Y', 'rot Z', 'X', 'Y', 'Z', 'tilt');
for i=1:n
    fprintf('%-28s %8.2f %8.2f %8.2f %9.2f %9.2f %9.2f %7.2f\n', movingFileName{i}, ...
        -transformation(i, 1:3) * 180 / pi, transformation(i, 4:6), info{i}.optical_axis_tilt_deg);
end

end

function im = select_channels(im, channels, which_image)
% As in stackGPS: Y-X-Z-C or Y-X-Z-T-C in, Y-X-Z (one channel) or Y-X-Z-1-C out.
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

function write_log(fname, movingFileName, fixedFileName, transformation, fit, info)
fid = fopen(fname, 'w');
if fid < 0
    warning('Could not write %s', fname);
    return
end
c = onCleanup(@() fclose(fid));
fprintf(fid, 'moving,fixed,rot_x_deg,rot_y_deg,rot_z_deg,t_x,t_y,t_z,optical_axis_tilt_deg,fit\n');
for i=1:numel(movingFileName)
    fprintf(fid, '%s,%s,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.6g\n', movingFileName{i}, fixedFileName, ...
        -transformation(i, 1:3) * 180 / pi, transformation(i, 4:6), info{i}.optical_axis_tilt_deg, fit(i));
end
end
