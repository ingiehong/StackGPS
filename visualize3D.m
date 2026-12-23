function visualize3D(img1, img2, ignore, channel)
% Shows alignment of two images in a z_axis movie format
% img1 = fixed image (e.g. fixed_image, an output of stackGPS)
% img2 = registered moving image (e.g. registered_image of stackGPS)
% ignore = percentage of brightest and darkest pixels to ignore to enhance
% image contrast
% channel = channel to show (index into dimension 5, default 1). 0, a
% vector of channels (e.g. the CHANNELS given to stackGPS, whose result
% holds the selected channels in that order) or a channel the images do not
% have: the first channel is shown.
%
% img1 and img2 may be Y-X-Z or Y-X-Z-1-C arrays of any numeric class
% (e.g. the single result of stackGPS). A single 2D frame (2D->3D result)
% is shown against every slice.
%
% i.e. one can run:
% visualize3D(fixed_image, registered_image)
%
% Ingie Hong, Johns Hopkins Medical Institute, 2018

if nargin < 2 || isempty(img2)
    img2=img1; % Default to just displaying img1
end

if nargin < 3 || isempty(ignore)
    ignore=0.5; % Default to ignoring 0.5% of histogram
end

if nargin < 4 || isempty(channel) || ~isscalar(channel)
    channel = 1; % Default to first channel if no input, or first of several
else
    if channel == 0
        channel = 1; % Default to first channel if all ch
    end
    if channel > size(img1,5) || channel > size(img2,5)
        channel = 1; % If designated channel not present, default to first channel
    end
end

[py,px,pz,~,~] = size(img1);
if size(img2,3) == 1 && pz > 1
    img2 = repmat(img2, [1 1 pz 1 1]);
end

% Enhance contrast based on value 'ignore(%)' of the middle slice, in
% single precision (any input class, including float results)
img1 = stretch_contrast(img1(:,:,:,1,channel), round(pz/2), ignore);
img2 = stretch_contrast(img2(:,:,:,1,channel), round(pz/2), ignore);

warning('off','images:initSize:adjustingMag')
% imshowpair needs the Image Processing Toolbox; without it, draw the same
% green/magenta overlay (each frame scaled to [0 1] on its own).
use_toolbox = exist('imshowpair', 'file') == 2;
figure;
for i = 1:pz
    if use_toolbox
        im=imshowpair(img1(:,:,i),img2(:,:,i),'falsecolor','Scaling','independent');
    else
        a = scale01(img1(:,:,i));
        b = scale01(img2(:,:,i));
        image(cat(3, b, a, b));          % R = moving, G = fixed, B = moving
        axis off
    end
    title(['Green - Fixed image, Magenta - Registered moving image  Frame: ' num2str(i) ' of ' num2str(pz)])
    % Alternative (slower) method to enhance contrast
    %im.CData = (im.CData - prctile(im.CData(:), 1)) * (255 / (prctile(im.CData(:), 99) - prctile(im.CData(:), 1)));
    axis image;
    pause(0.1)
end
end

function img = stretch_contrast(img, z, ignore)
mid = double(img(:,:,z));
lo = percentile(mid(:), ignore);
hi = percentile(mid(:), 100-ignore);
img = min(max((single(img) - lo) / max(hi - lo, eps), 0), 1);
end

function q = percentile(v, p)
% prctile (Statistics Toolbox in older MATLAB releases), else nearest rank
v = v(~isnan(v));
if isempty(v)
    q = 0;
elseif exist('prctile', 'file')
    q = prctile(v, p);
else
    v = sort(v);
    q = v(min(numel(v), max(1, round(p / 100 * numel(v)))));
end
end

function x = scale01(x)
x = double(x);
x = (x - min(x(:))) / max(max(x(:)) - min(x(:)), eps);
end
