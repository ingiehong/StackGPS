function y = sg_transformix(t, x, opts)
% SG_TRANSFORMIX  Resample an image with an elastix transform (transformix).
%
%   y = sg_transformix(t, x, opts)
%   t     transform struct from sg_elastix. Every field is written to the
%         transformix parameter file as it is (sg_param_write); e.g. set
%         t.ResultImagePixelType = 'float' for a single result.
%         t.ResultImageFormat must be 'mha' or 'mhd'.
%   x     image struct from sg_image, or a plain array (voxel size 1, as
%         for a 2D frame registered in pixels); Y-X, Y-X-Z or Y-X-Z-1-C
%         (each channel is resampled on its own)
%   opts  settings, see sg_settings
%   y     like x (image struct or plain array), on the grid of the
%         transform (t.Size, t.Spacing, t.Origin: the fixed image of the
%         registration), with t.DefaultPixelValue outside the image

if nargin < 3
    opts = struct();
end
s = sg_settings(opts);
[X, spacing, origin] = sg_image_geometry(x, 'input');
fmt = 'mhd';
if isfield(t, 'ResultImageFormat') && ischar(t.ResultImageFormat)
    fmt = t.ResultImageFormat;
end
if ~any(strcmpi(fmt, {'mha', 'mhd'}))
    error('stackGPS:resultFormat', ['StackGPS reads MetaImage results only: ResultImageFormat ' ...
        'must be mha or mhd, not %s.'], fmt);
end

[w, cleanup] = sg_workdir(s); %#ok<ASGLU> deletes w when this function ends
tfile = fullfile(w, 'TransformParameters.txt');
sg_param_write(tfile, t);
for c = 1:size(X, 5)
    in = fullfile(w, sprintf('input_%d.mha', c - 1));
    outdir = fullfile(w, sprintf('out_%d', c - 1));
    make_folder(outdir);
    sg_mha_write(in, X(:, :, :, 1, c), spacing, origin);
    sg_run('transformix', {'-tp', tfile, '-in', in, '-out', outdir}, s, outdir, '', w);
    result = fullfile(outdir, ['result.' fmt]);
    if exist(result, 'file') ~= 2
        error('stackGPS:noResult', 'transformix wrote no result image (result.%s).', fmt);
    end
    [d, info] = sg_mha_read(result);
    if c == 1
        data = d;
    else
        data = cat(5, data, d);
    end
end
if isstruct(x)
    xyz = [2 1 3];
    n = numel(info.spacing);
    y = sg_image(data, info.spacing(xyz(1:n)), info.origin(xyz(1:n)));
else
    y = data;
end
end

function make_folder(d)
[ok, msg] = mkdir(d);
if ~ok
    error('stackGPS:tempFolder', 'Cannot make the temporary folder %s: %s', d, strtrim(msg));
end
end
