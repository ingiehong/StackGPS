function s = sg_image(im, res, origin)
% SG_IMAGE  Image with its voxel size, for sg_elastix and sg_transformix.
%
%   s = sg_image(im, res) keeps the array im (Y-X, Y-X-Z or Y-X-Z-1-C)
%   together with its voxel size res = [rows(Y) cols(X) slices(Z) ...]
%   (missing elements are 1). The centre of the first voxel lies at 0, or
%   at origin (optional, same order as res).
%
%   s.data      im, unchanged (class and size)
%   s.axis(k)   for k = 1..min(4, ndims(im)) (column vector): .size,
%               .spacing (voxel size) and .min (origin - spacing/2, the
%               edge of the first voxel)
%   s.rotmat    identity: the image axes are the coordinate axes
%
% The struct layout is kept for compatibility with StackGPS's public
% output: it is the layout of the "scimat" images that StackGPS used with
% the gerardus toolbox, which apply_transformation still returns
% (transformed_image), so code that reads .data and .axis still works.

res = double(res(:)');
res(end+1:4) = 1;
if nargin < 3 || isempty(origin)
    origin = zeros(1, 4);
end
origin = double(origin(:)');
origin(end+1:4) = 0;
n = min(4, ndims(im));
c = cell(n, 1);
s.data = im;
s.axis = struct('size', c, 'spacing', c, 'min', c);
for k = 1:n
    s.axis(k).size = size(im, k);
    s.axis(k).spacing = res(k);
    s.axis(k).min = origin(k) - res(k) / 2;
end
if size(im, 3) == 1
    s.rotmat = eye(2);
else
    s.rotmat = eye(3);
end
