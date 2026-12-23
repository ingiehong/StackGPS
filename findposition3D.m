function [registered_image, transformation, fit, t] = findposition3D( moving_image, fixed_image, moving_res, fixed_res, bVerbose)
% findposition3D() : matches moving_image (3D) to fixed_image (3D)
% with rigid registration and finds best fit & transformation.
%
%   moving_image, fixed_image: Y-X-Z (one channel) or Y-X-Z-1-C arrays
%   moving_res, fixed_res: voxel size [rows(Y) cols(X) slices(Z) 1]; a
%       3-element vector is padded with 1
%   bVerbose (optional): show the elastix output
%
%   registered_image is single: the parameter files ask elastix for a
%   "float" result, so 16-bit data keep their full range (no scaling).
%   transformation: elastix Euler parameters [rx ry rz tx ty tz] (radians;
%   units of the voxel size), mapping fixed to moving coordinates; fit: the
%   final elastix metric value (last iteration of the finest level); t: the
%   elastix transform struct, for apply_transformation.
%
% Ingie Hong, Johns Hopkins Medical Institute, 2016

if nargin < 5
    bVerbose = [];
end

% voxel size [rows cols slices frames] (frames: 1)
moving_res = double(moving_res(:)');
fixed_res = double(fixed_res(:)');
moving_res(end+1:4) = 1;
fixed_res(end+1:4) = 1;

% Images with their voxel size (private/sg_image) for elastix
moving_image = sg_image(moving_image, moving_res);
fixed_image = sg_image(fixed_image, fixed_res );

% Register with the elastix program (private/sg_elastix)
disp('3D Registration initiated...')
[transformation, fit, registered_image, t] = reg3D(fixed_image, moving_image, bVerbose);
