function visualize_tranformation(registered_image, fixed_res)
% Visualize transformed image
%     registered_image: 3D transformed image. If multichannel, first
%     channel will be visualized.
%     fixed_res: voxel size [rows(Y) cols(X) slices(Z)] of the image
%     (default 1 1 1); the three views are drawn to scale.
%
% Ingie Hong, Johns Hopkins Medical Institute, 2016
if ndims(registered_image)>3
    registered_image=registered_image(:,:,:,1,1);
end
if nargin < 2 || isempty(fixed_res)
    fixed_res = [1 1 1];
end
fixed_res = double(fixed_res(:)');
fixed_res(end+1:3) = 1;

clims = color_limits(registered_image);
%figure
hf = figure('Name','Registration results','units','normalized','outerposition',[0.35 0.1 0.45 0.85]);

% Draw image volume in correct voxel size from 3 directions
% First, calculate some ratios.
% Physical extent of the volume along Y (rows), X (columns) and Z (slices);
% the same scale (axes_size, figure units per unit length) is used for all
% views: top view X by Y, side view Z by Y (right of it), front view X by Z
% (below it).
margin = 0.09;
ylength = fixed_res(1)*size(registered_image,1);
xlength = fixed_res(2)*size(registered_image,2);
zlength = fixed_res(3)*size(registered_image,3);
axes_size = (1-3*margin)/(zlength + max(xlength, ylength));

% Divide figure into subplots
% (GNU Octave: set() instead of dot notation on graphics handles)
ax = axes('Parent', hf, 'Position', [ margin 2*margin+axes_size*zlength axes_size*xlength axes_size*ylength]);
imagesc(squeeze(mean(registered_image, 3)), clims)
title('Top view')
xlabel('X-axis - Pixels')
set(ax, 'YAxisLocation', 'right');
ylabel('Y-axis - Pixels')
%daspect([fixed_res(2) fixed_res(1) 1])

ax = axes('Parent', hf, 'Position', [ 2*margin+axes_size*xlength 2*margin+axes_size*zlength axes_size*zlength axes_size*ylength]);
imagesc(squeeze(mean(registered_image, 2)), clims)
title('Side view')
set(ax, 'YAxisLocation', 'right');
ylabel('Y-axis - Pixels')
xlabel('Z-axis - Pixels')
%daspect([fixed_res(2) fixed_res(3) 1])


axes('Parent', hf, 'Position', [ margin margin axes_size*xlength axes_size*zlength]);
imagesc(squeeze(mean(registered_image, 1))', clims) % Note the transpose
title('Front view')
xlabel('X-axis - Pixels')
ylabel('Z-axis - Pixels')
% Set colormap to magma for high contrast
try
    s = load(fullfile(fileparts(mfilename('fullpath')), 'cmap.mat'));
    set(hf, 'Colormap', s.cmap);
catch
    set(hf, 'Colormap', gray(256));  % cmap.mat (StackGPS folder) not found
end
%daspect([fixed_res(3) fixed_res(1) 1])

% Legend box right of the front view
box_size = max(0.01, [1-axes_size*xlength-3*margin axes_size*zlength]);
ax = axes('Parent', hf, 'Position', [ 1.5*margin+axes_size*xlength margin box_size]);
text(0.1,0.5,['* Mean Intensity Projections (MIP) ' char(10) '  of the registered moving image' char(10) '  volume from each 3D direction'])
set(ax, 'Visible', 'off')
end

function clims = color_limits(img)
% 10th and 90th percentile of the intensities (ignoring NaN), widened to the
% full range when they coincide (e.g. sparse images), as imagesc needs
% increasing limits.
v = img(:);
v = v(~isnan(v));
if isempty(v)
    clims = [0 1];
    return
end
if exist('prctile', 'file')
    clims = double([prctile(v,10) prctile(v,90)]);
else
    v = sort(v);
    n = numel(v);
    clims = double([v(max(1, round(0.1*n))) v(max(1, round(0.9*n)))]);
end
if ~(clims(2) > clims(1))
    clims = double([min(v) max(v)]);
end
if ~(clims(2) > clims(1))
    clims = clims(1) + [-0.5 0.5];
end
end
