function [transformed_image, target_image] = apply_transformation( target_FileName, target_channel, target_res, t, target_image)
% Function to transform other images with the transformation discovered with
% registration
%
% target_FileName is the source image filename, for use of loading and also
% saving with '_transformed.tif' postfix (next to the file; with target_image
% and an empty file name '', image_transformed.tif in the current folder)
% target_channel: channel(s) to read from the file, 1, 2, ... or a vector;
%   0 = all channels; default 1. Only used when the image is read from
%   the file.
% target_res: voxel size [rows(Y) cols(X) slices(Z)] of the target image
% t: transformation struct of a 3D registration (8th output of stackGPS)
% target_image (optional): the image itself (Y-X-Z or Y-X-Z-1-C), used as
%   given instead of reading the file
%
% transformed_image: image struct, .data single (Y-X-Z or Y-X-Z-1-C) on the
%   grid of the fixed image, .axis(k).size/.spacing/.min and .rotmat (the
%   scimat layout of earlier versions, see private/sg_image). The file is
%   saved as uint16 (values rounded and clipped to 0..65535) with the
%   pixel size of the fixed image.
% target_image: the image that was transformed (as read from the file, or
%   as given).
%
% ex) [transformed_image, target_image] = apply_transformation(fullfile(sg.movingPathName,sg.movingFileName), 2, sg.moving_res, sg.t);
%
% Ingie Hong, Johns Hopkins Medical Institute, 2018

if nargin < 4 || isempty(t) || ~isstruct(t)
    error('apply_transformation:noTransform', ...
        'No transformation given: register in 3D first (stackGPS returns it as its 8th output).');
end
if ~isfield(t, 'Spacing') || numel(t.Spacing) < 3
    error('apply_transformation:transform2D', ...
        'This is not a 3D transformation (a 2D search does not give one): apply_transformation needs the result of a 3D registration.');
end
if nargin < 2 || isempty(target_channel)
    target_channel = 1;
end

if nargin < 5 || isempty(target_image)
    target_image = tiffclassreader( target_FileName, target_channel);
else
    disp('Using image provided...')
end
target_res = double(target_res(:)');
target_res(end+1:3) = 1;

% Float output: 16-bit values >= 2^15 would wrap with "short"
t.ResultImagePixelType = 'float';
t.ResultImageFormat = 'mha';
% One channel at a time, with transformix (private/sg_transformix)
for ch = 1:size(target_image, 5)
    reg = sg_transformix( t, sg_image(target_image(:, :, :, 1, ch), target_res(1:3)));
    if ch == 1
        transformed_image = reg;
    else
        transformed_image.data(:, :, :, 1, ch) = reg.data;
    end
end
disp([ 'Original image dynamic range = ' num2str( double([ min(target_image(:)) max(target_image(:))]) ) ]);
disp([ 'Transformed image dynamic range = ' num2str( double([ min(transformed_image.data(:)) max(transformed_image.data(:))]) ) ]);

[filepath,name] = fileparts(target_FileName);
if isempty(name)
    name = 'image';     % no file name given with the image
end
outputFileName = fullfile(filepath, [name '_transformed.tif']);
% the result lies on the grid of the fixed image: elastix spacing is x-y-z
fixed_grid_res = [t.Spacing(2) t.Spacing(1) t.Spacing(3)];
save_tif(uint16(transformed_image.data), outputFileName, fixed_grid_res)   % uint16() rounds and clips
disp(['Done transforming target image. Results saved as ' outputFileName])
