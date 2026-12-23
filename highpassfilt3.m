function filtered_images = highpassfilt3(raw_image,sigma)
% Highpass-filters 3d images by subtracting a gaussian filtered image
%
% raw_image: 3d image (Y-X-Z), or Y-X-Z-1-C (each channel filtered on its own)
% sigma: gaussian filter kernel width (sigma/10 along z)
%
% Each channel is shifted so that its minimum is 0. The result is int16 for
% integer input when every value fits (always the case when max - min of
% each channel is below 2^14: the result can reach twice that range),
% otherwise single, so bright 16-bit data are not clipped.
%
% imgaussfilt3 belongs to the Image Processing Toolbox. Without it the same
% filter runs in base MATLAB (gauss_blur below).
%
% Ingie Hong, Johns Hopkins Medical Institute, 2016

use_toolbox = exist('imgaussfilt3', 'file') == 2;
sz = size(raw_image);
sz(end+1:5) = 1;
filtered_images = zeros(sz, 'single');
for i=1:size(raw_image,5)
    if use_toolbox
        smoothed_image = imgaussfilt3(raw_image(:,:,:,:,i),[sigma sigma sigma/10]);
    else
        smoothed_image = gauss_blur(raw_image(:,:,:,:,i),[sigma sigma sigma/10]);
    end
    % Difference in double: exact for integer data of any range. The blur
    % is rounded to the class of the input, as imgaussfilt3 returns it.
    filtered_image = double(raw_image(:,:,:,:,i)) - double(smoothed_image);
    filtered_images(:,:,:,:,i) = filtered_image - min(filtered_image(:));
end
if isinteger(raw_image) && ~isempty(filtered_images) && max(filtered_images(:)) <= 32767
    filtered_images = int16(filtered_images);   % integer values: exact
end
end

function B = gauss_blur(A, sigma)
% Separable Gaussian smoothing, as imgaussfilt3(A, sigma) with its defaults
% (filter size 2*ceil(2*sigma)+1, 'replicate' padding); output in A's class.
% Computed in double precision: in single, rounding to the integer class
% can differ by one count from a double-precision filter.
B = double(A);
for d = 1:numel(sigma)
    n = size(B, d);
    if n == 1 || sigma(d) <= 0, continue; end
    r = ceil(2 * sigma(d));
    k = exp(-(-r:r).^2 / (2 * sigma(d)^2));
    shape = ones(1, 3);
    shape(d) = numel(k);
    idx = repmat({':'}, 1, max(ndims(B), d));
    idx{d} = [ones(1, r), 1:n, n * ones(1, r)];     % replicate the borders
    B = convn(B(idx{:}), reshape(k / sum(k), shape), 'valid');
end
B = cast(B, class(A));
end
