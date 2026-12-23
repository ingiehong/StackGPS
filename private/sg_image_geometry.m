function [data, spacing, origin] = sg_image_geometry(x, what)
% SG_IMAGE_GEOMETRY  Array, voxel size and origin of an image input.
%
%   [data, spacing, origin] = sg_image_geometry(x, what): x is an image
%   struct from sg_image or a plain numeric array, which has voxel size 1
%   and its first voxel at 0 (2D frames are registered in pixels).
%   spacing and origin (centre of the first voxel) are 1 x 3, in the order
%   rows(Y) cols(X) slices(Z). what names the image in error messages.

spacing = [1 1 1];
origin = [0 0 0];
if isstruct(x)
    if ~isscalar(x) || ~isfield(x, 'data') || ~isfield(x, 'axis')
        error('stackGPS:image', 'The %s image must be an array or a struct with the fields data and axis.', what);
    end
    data = x.data;
    for k = 1:min(3, numel(x.axis))
        spacing(k) = double(x.axis(k).spacing);
        origin(k) = double(x.axis(k).min) + spacing(k) / 2;
    end
    if isfield(x, 'rotmat') && ~isempty(x.rotmat) && ~isequal(x.rotmat, eye(size(x.rotmat, 1)))
        error('stackGPS:image', 'The %s image is rotated (rotmat): StackGPS takes axis-aligned images only.', what);
    end
else
    data = x;
end
if ~(isnumeric(data) || islogical(data)) || ~isreal(data) || isempty(data)
    error('stackGPS:image', 'The %s image must be a real, non-empty numeric array.', what);
end
if size(data, 4) > 1
    error('stackGPS:image', 'The %s image has %d frames (dimension 4): give one frame at a time.', ...
        what, size(data, 4));
end
if any(~isfinite(spacing)) || any(spacing <= 0) || any(~isfinite(origin))
    error('stackGPS:image', 'The voxel size of the %s image must be positive: %s.', what, mat2str(spacing));
end
