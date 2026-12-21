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
%
% Ingie Hong, Johns Hopkins Medical Institute, 2016

if nargin < 5
    bVerbose = [];
end

% scimat needs [rows cols slices frames] for multichannel (5-D) images
moving_res = double(moving_res(:)');
fixed_res = double(fixed_res(:)');
moving_res(end+1:4) = 1;
fixed_res(end+1:4) = 1;

% Convert images to scimat format for Elastix
moving_image = scimat_im2scimat(moving_image, moving_res);
fixed_image = scimat_im2scimat(fixed_image, fixed_res );

% Execute registration through Elastix wrapper from Oxford
disp('3D Registration initiated...')
[transformation, fit, registered_image, t] = reg3D(fixed_image, moving_image, bVerbose);
