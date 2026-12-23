function save_tif(img, outputFileName, res)
% Save multi-frame TIFFs (ImageJ hyperstack layout)
%
%   save_tif(img)                       writes img_stack.tif
%   save_tif(img, outputFileName)
%   save_tif(img, outputFileName, res)  also stores the pixel size
%
%   img: Y-X (2D), Y-X-Z, or Y-X-Z-T-C (scimat order, e.g. Y-X-Z-1-C for
%       several channels). All pages are written, in ImageJ hyperstack
%       order: channel fastest, then slice, then frame.
%   res (optional): voxel size [rows(Y) cols(X) slices(Z) ...] in um
%
% In MATLAB the first page carries an ImageJ description (images,
% channels, slices, frames; hyperstack=true for several channels or
% frames; unit=micron and spacing=res(3) when res is given) and, when res
% is given, XResolution = 1/res(2) and YResolution = 1/res(1) pixels per um
% with ResolutionUnit None, as ImageJ writes them. ImageJ/Fiji and
% tiffclassreader then open the file with its channels and pixel size.
% GNU Octave's imwrite cannot write these tags: there the pages are saved
% without them (warning save_tif:metadata when channels, frames or a pixel
% size are dropped), and only as 8- or 16-bit pages (other classes are
% saved as uint16, warning save_tif:class); a GNU Octave whose
% GraphicsMagick is limited to 8 bits writes 8-bit pages only (16-bit data
% scaled to 0-255). Octave also stores outputFileName as given (e.g. a
% full path) in the file (TIFF tag DocumentName). An existing file is
% replaced. In MATLAB, more than 4 GB of pixel data are written as a
% BigTIFF.
%
% Ingie Hong, Johns Hopkins Medical Institute, 2016

if nargin < 2 || isempty(outputFileName)
    outputFileName = 'img_stack.tif';
end
if nargin < 3
    res = [];
end
res = double(res(:)');

sz = size(img);
sz(end+1:5) = 1;
nz = sz(3); nt = sz(4); nc = sz(5);
% pages in ImageJ order: channel fastest, then slice (Z), then frame (T)
pages = reshape(permute(img, [1 2 5 3 4]), sz(1), sz(2), nc*nz*nt);
if islogical(pages)
    pages = uint8(pages);       % 0/1 as 8-bit pages
end

if exist(outputFileName, 'file')==2
  delete(outputFileName);
end

if exist('OCTAVE_VERSION', 'builtin') ~= 0
    if nc > 1 || nt > 1 || ~isempty(res)
        warning('save_tif:metadata', ['GNU Octave cannot write the ImageJ tags: %s is saved as %d ' ...
            'plain page(s), without pixel size and channel/frame layout.'], outputFileName, size(pages, 3));
    end
    if ~isa(pages, 'uint8') && ~isa(pages, 'uint16')
        warning('save_tif:class', ['GNU Octave writes 8- and 16-bit TIFF pages only: the %s data ' ...
            'are saved as uint16 (rounded, clipped to 0..65535).'], class(pages));
        pages = uint16(pages);
    end
    % all pages in one call (rows x cols x 1 x pages): appended pages
    % would be written as RGB
    imwrite(reshape(pages, size(pages, 1), size(pages, 2), 1, size(pages, 3)), outputFileName, 'Compression', 'none');
else
    write_pages(pages, outputFileName, imagej_description(nc, nz, nt, res), res);
end
end

function desc = imagej_description(nc, nz, nt, res)
% ImageJ hyperstack description (what ImageJ writes into the first page)
desc = sprintf('ImageJ=1.11a\nimages=%d\nchannels=%d\nslices=%d\nframes=%d\n', nc*nz*nt, nc, nz, nt);
if nc > 1 || nt > 1
    desc = [desc sprintf('hyperstack=true\n')];
end
if ~isempty(res)
    desc = [desc sprintf('unit=micron\n')];
    if numel(res) >= 3
        desc = [desc sprintf('spacing=%.10g\n', res(3))];
    end
end
desc = [desc sprintf('loop=false\n')];
end

function write_pages(pages, outputFileName, desc, res)
% MATLAB's Tiff class (libtiff) sets every tag, including ResolutionUnit,
% and writes all pages through one open file.
switch class(pages)
    case {'uint8', 'uint16', 'uint32'}
        tag.SampleFormat = Tiff.SampleFormat.UInt;
    case {'int8', 'int16', 'int32'}
        tag.SampleFormat = Tiff.SampleFormat.Int;
    case {'single', 'double'}
        tag.SampleFormat = Tiff.SampleFormat.IEEEFP;
    otherwise
        error('save_tif:class', 'save_tif cannot write %s images.', class(pages));
end
bits = struct('uint8', 8, 'int8', 8, 'uint16', 16, 'int16', 16, 'uint32', 32, 'int32', 32, 'single', 32, 'double', 64);
tag.BitsPerSample = bits.(class(pages));
tag.ImageLength = size(pages, 1);
tag.ImageWidth = size(pages, 2);
tag.Photometric = Tiff.Photometric.MinIsBlack;
tag.SamplesPerPixel = 1;
tag.PlanarConfiguration = Tiff.PlanarConfiguration.Chunky;
tag.Compression = Tiff.Compression.None;
tag.RowsPerStrip = size(pages, 1);
if numel(res) >= 2
    tag.XResolution = 1 / res(2);
    tag.YResolution = 1 / res(1);
    tag.ResolutionUnit = Tiff.ResolutionUnit.None;
end

mode = 'w';
if numel(pages) * tag.BitsPerSample / 8 > 4e9
    mode = 'w8';                % BigTIFF beyond the 4 GB of a classic TIFF
end
tf = Tiff(outputFileName, mode);
try
    for K=1:size(pages, 3)
        if K > 1
            tf.writeDirectory();
        end
        page_tag = tag;
        if K == 1
            page_tag.ImageDescription = desc;
        end
        tf.setTag(page_tag);
        tf.write(pages(:, :, K));
    end
catch err
    tf.close();
    rethrow(err);
end
tf.close();
end
