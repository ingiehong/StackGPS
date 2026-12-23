function [imageStack, pixel_size] = tiffclassreader(fname, channels)
% Fast and simple TIF reader for Scanimage or Bruker(Prarie View) 2P tif/tiff images/stacks
% For other microscopy image formats, the reader uses Open Microscopy
% BIO-FORMATS toolbox to import data.
%
% fname : full filename of image. ex) '2p_image_file.tif';
% channels: if set as 0 then all channels are returned, otherwise channels
%           defined are returned ex) [1 2]. Default: channel 1 (a message says so
%           when the file has several channels). Channels the file lacks raise the
%           error 'tiffclassreader:channel'.
%
% imageStack : rows x columns x slices for one channel and rows x columns x slices
%              x 1 x channels for several (scimat Y-X-Z-T-C order), in the class of the
%              file. Only the first time point and the first series are returned; a file
%              with several time points, a single z position and no time step is read as a
%              z-stack (its time points as slices).
% pixel_size : [rows(Y) columns(X) slices(Z) 1] in um, or [] if the file holds none
%              (always [] for ScanImage files: their pixel size is not read).
%
% File types:
%  - OME-TIFF (*.ome.tif/.ome.tiff/.ome.btf/.ome.tf2/.ome.tf8, or OME-XML in the
%    ImageDescription): Bio-Formats when Java and bfmatlab are available, otherwise
%    read without Java from the OME-XML header.
%  - ScanImage TIFFs: ScanImage's own reader must be on the path (scim_openTif for
%    ScanImage 3.x, scanimage.util.opentif for files with the header of ScanImage 2016 and
%    later in the Software tag).
%  - Other TIFFs (*.tif/.tiff/.btf/.tf2/.tf8; plain stacks, ImageJ stacks and
%    hyperstacks): read page by page; ImageJ channels, slices, frames and pixel size
%    come from the ImageDescription and the X/YResolution tags.
%  - Other formats (Zeiss *.czi, Bruker/Prairie *.xml, ...): Bio-Formats, which needs a
%    Java runtime and bfmatlab (https://www.openmicroscopy.org/bio-formats/downloads/).
% GNU Octave's imfinfo (GraphicsMagick) leaves ImageDescription empty and returns the TIFF
% ImageDescription as Comment, which is used instead. A GNU Octave whose GraphicsMagick is
% limited to 8 bits (it warns: your version of GraphicsMagick limits images to 8 bits per
% pixel), e.g. Octave 11.3 from conda-forge on Linux, reads 16-bit TIFFs as uint8 (0-255).
%
% Ingie Hong, Johns Hopkins Medical Institute, 2016-2019

fname = char(fname);
[~, ~, ext] = fileparts(fname);
ext = lower(strrep(ext, '.', ''));

byDefault = nargin < 2 || isempty(channels);
if byDefault
    channels = 1;      % default: first channel (reported only if the file has several)
end
channels = channels(:)';
pixel_size = [];

switch ext
    case {'tif', 'tiff', 'btf', 'tf2', 'tf8'}

        info = imfinfo(fname);
        desc = tag_text(info(1), 'ImageDescription');
        sw = tag_text(info(1), 'Software');
        isOme = ~isempty(regexpi(fname, '\.ome\.(tif|tiff|tf2|tf8|btf)$', 'once')) || ...
            ~isempty(regexp(desc, '<(\w+:)?OME[\s>]', 'once'));

        if isOme && bioformats_ready(fname, false)
            disp('Using OME-TIFF reader (Bio-Formats)...')
            [imageStack, pixel_size] = read_bioformats(fname, channels, byDefault);

        elseif isOme && ~isempty(regexp(desc, '<(\w+:)?Pixels\s', 'once'))
            disp('Using OME-TIFF reader (no Java: OME-XML header + imread)...')
            [imageStack, pixel_size] = read_ome_tiff(fname, info, desc, channels, byDefault);

        elseif ~isempty(regexp(desc, '(^|[\r\n])\s*state\.', 'once'))
            % ScanImage 3.x header: lines 'state.xxx=...' (the word 'state' alone is not enough)
            imageStack = read_scanimage3(fname, desc, channels, byDefault);

        elseif ~isempty(strfind(sw, 'SI.VERSION_MAJOR')) %#ok<STREMP> (GNU Octave has no contains)
            % ScanImage 2016 and later keep their header ('SI.xxx = ...') in the Software tag
            imageStack = read_scanimage(fname, channels, byDefault);

        else
            if isOme
                warn_ome_fallback(fname, desc);
            end
            disp('Using generic tif reader...')
            [imageStack, pixel_size] = read_generic(fname, info, desc, channels, byDefault);
        end

    otherwise     % Zeiss (*.czi), Bruker/Prairie (*.xml), etc.
        if exist(fname, 'file') ~= 2
            error('tiffclassreader:fileNotFound', 'File not found: %s', fname);
        end
        bioformats_ready(fname, true);
        disp('Using Bio-Formats reader...')
        [imageStack, pixel_size] = read_bioformats(fname, channels, byDefault);
end

end

% ---------------------------------------------------------------- plain and ImageJ TIFF
function [imageStack, pixel_size] = read_generic(fname, info, desc, channels, byDefault)
% ImageJ stores the pages of a hyperstack channel fastest, then slice, then frame, and
% gives their numbers as "channels=", "slices=" and "frames=" lines of the description.
% A plain TIFF has none of them: one channel, every page a slice.
n = numel(info);
nc = ij_number(desc, 'channels', 1);
nt = ij_number(desc, 'frames', 1);
nz = ij_number(desc, 'slices', n / (nc * nt));
d = [nc nz nt];
if nc * nz * nt ~= n || any(d < 1 | d ~= round(d))
    warning('tiffclassreader:layout', ['The ImageJ description of %s gives %g channel(s) x %g slice(s) ' ...
        'x %g frame(s), but the file has %d page(s): all pages are read as the slices of one channel.'], ...
        fname, nc, nz, nt, n);
    nc = 1; nz = n; nt = 1;
end
if nt > 1 && nz == 1 && isempty(ij_value(desc, 'finterval')) && isempty(ij_value(desc, 'fps'))
    report_time_as_z(nt);      % frames of a single z position, no time step: a z-stack
    nz = nt;
elseif nt > 1
    fprintf('%d time points in the file: using the first.\n', nt);
end
channels = check_channels(channels, nc, fname, byDefault);
pages = reshape(1:nc * nz, nc, nz)';       % slices x channels of the first time point
imageStack = read_pages(fname, info, pages(:, channels));
pixel_size = imagej_pixel_size(desc, info(1), nz);
end

function px = imagej_pixel_size(desc, info1, nz)
% ImageJ calibration: XResolution/YResolution in pixels per "unit=" (the unit of the
% description applies whatever ResolutionUnit says, as in ImageJ), "spacing=" is the
% z step, "yunit="/"zunit=" override the unit for y and z. [] without "unit=".
px = [];
unit = ij_value(desc, 'unit');
if isempty(unit)
    return
end
xres = tag_number(info1, 'XResolution');
yres = tag_number(info1, 'YResolution');
if ~(yres > 0)
    yres = xres;
end
fx = um_per_unit(unit);
fy = fx;
fz = fx;
if ~isempty(ij_value(desc, 'yunit')), fy = um_per_unit(ij_value(desc, 'yunit')); end
if ~isempty(ij_value(desc, 'zunit')), fz = um_per_unit(ij_value(desc, 'zunit')); end
px = finish_pixel_size([fy / yres, fx / xres, fz * ij_number(desc, 'spacing', NaN)], nz);
end

function v = ij_value(desc, key)
% value of the ImageJ description line "key=value" ('' if absent)
v = '';
tok = regexp(desc, ['(?:^|[\r\n])' key '=([^\r\n]*)'], 'tokens', 'once');
if ~isempty(tok)
    v = strtrim(tok{1});
end
end

function v = ij_number(desc, key, default)
v = str2double(ij_value(desc, key));
if isnan(v)
    v = default;
end
end

% ---------------------------------------------------------------- OME-TIFF without Java
function [imageStack, pixel_size] = read_ome_tiff(fname, info, desc, channels, byDefault)
% Sizes, plane order and pixel size come from the Pixels element of the OME-XML in the
% first ImageDescription; its TiffData elements map the (z, c, t) planes to TIFF pages.
nImages = numel(regexp(desc, '<(\w+:)?Image[\s>]'));
if nImages > 1
    fprintf('%d images (series) in the file: using the first.\n', nImages);
end
px = regexp(desc, '<(?:\w+:)?Pixels\s[^>]*>', 'match', 'once');                 % start tag
body = px;                                     % element with its TiffData (unless self-closing)
if ~isempty(px) && px(end - 1) ~= '/'
    body = regexp(desc, '<(?:\w+:)?Pixels\s[\s\S]*?</(?:\w+:)?Pixels>', 'match', 'once');
    if isempty(body), body = px; end
end
S = struct('X', NaN, 'Y', NaN, 'Z', NaN, 'C', NaN, 'T', NaN);
for ax = 'XYZCT'
    S.(ax) = str2double(xml_attr(px, ['Size' ax]));
end
order = xml_attr(px, 'DimensionOrder');                 % e.g. 'XYCZT' (C fastest after X, Y)
sz = [S.X S.Y S.Z S.C S.T];
if any(isnan(sz) | sz < 1 | sz ~= round(sz)) || numel(order) ~= 5 || ~strcmp(order(1:2), 'XY') || ...
        ~isequal(sort(order(3:5)), 'CTZ')
    error('tiffclassreader:omeXml', ['The OME-XML of %s gives no valid SizeX/Y/Z/C/T and DimensionOrder; ' ...
        'reading it needs Bio-Formats (Java runtime + bfmatlab).'], fname);
end
spp = regexp(body, '\sSamplesPerPixel\s*=\s*["''](\d+)["'']', 'tokens');
if any(cellfun(@(t) str2double(t{1}), spp) > 1)
    error('tiffclassreader:rgb', '%s stores RGB pixels; convert it to separate channels first.', fname);
end
np = S.Z * S.C * S.T;
ifd = NaN(1, np);                                      % 0-based TIFF page of every plane
[~, me, mext] = fileparts(fname);
ownUuid = xml_attr(regexp(desc, '<(?:\w+:)?OME(?=[\s>])[^>]*>', 'match', 'once'), 'UUID');
td = regexp(body, '<(?:\w+:)?TiffData(?=[\s/>])[^>]*>(?:\s*<(?:\w+:)?UUID[^>]*>[^<]*</(?:\w+:)?UUID>)?', 'match');
if isempty(td)
    ifd = 0:np - 1;
end
for k = 1:numel(td)
    head = regexp(td{k}, '<(?:\w+:)?TiffData(?=[\s/>])[^>]*>', 'match', 'once');
    file = xml_attr(regexp(td{k}, '<(?:\w+:)?UUID[^>]*>', 'match', 'once'), 'FileName');
    uuid = regexp(td{k}, '<(?:\w+:)?UUID[^>]*>([^<]*)<', 'tokens', 'once');
    if ~isempty(file) && ~strcmpi(file, [me mext]) && (isempty(uuid) || ~strcmp(strtrim(uuid{1}), ownUuid))
        error('tiffclassreader:omeMultiFile', ['%s is part of a multi-file OME-TIFF (planes in %s); ' ...
            'reading it needs Bio-Formats (Java runtime + bfmatlab).'], fname, file);
    end
    i0 = number(xml_attr(head, 'IFD'), 0);
    p0 = plane_index(order, S, number(xml_attr(head, 'FirstZ'), 0), number(xml_attr(head, 'FirstC'), 0), ...
        number(xml_attr(head, 'FirstT'), 0));
    cnt = number(xml_attr(head, 'PlaneCount'), NaN);
    if isnan(cnt)                  % OME-TIFF default: 1 plane if IFD is given, otherwise all
        if isempty(xml_attr(head, 'IFD')), cnt = np - p0; else, cnt = 1; end
    end
    cnt = max(0, min(cnt, np - p0));
    ifd(p0 + (1:cnt)) = i0 + (0:cnt - 1);
end
timeAsZ = S.Z == 1 && S.T > 1 && isempty(xml_attr(px, 'TimeIncrement')) && ...
    isempty(regexp(body, '<(?:\w+:)?Plane(?=\s)[^>]*\sDeltaT\s*=', 'once'));     % no time step
if timeAsZ
    report_time_as_z(S.T);     % time points of a single z position: a z-stack
elseif S.T > 1
    fprintf('%d time points in the file: using the first.\n', S.T);
end
channels = check_channels(channels, S.C, fname, byDefault);
nRead = S.Z;
if timeAsZ, nRead = S.T; end
pages = zeros(nRead, numel(channels));
for ci = 1:numel(channels)
    if timeAsZ
        planes = plane_index(order, S, 0, channels(ci) - 1, (0:S.T - 1)');
    else
        planes = plane_index(order, S, (0:S.Z - 1)', channels(ci) - 1, 0);
    end
    pages(:, ci) = ifd(planes + 1)' + 1;
end
if any(isnan(pages(:))) || any(pages(:) > numel(info))
    error('tiffclassreader:omeTiffData', 'Could not map every OME plane of %s to a TIFF page.', fname);
end
imageStack = read_pages(fname, info, pages);
pixel_size = finish_pixel_size([ome_um(px, 'Y') ome_um(px, 'X') ome_um(px, 'Z')], nRead);
end

function i = plane_index(order, S, z, c, t)
% 0-based plane number of (z, c, t) in the OME DimensionOrder ORDER, e.g. 'XYZCT'
v = struct('Z', z, 'C', c, 'T', t);
d = order(3:5);
i = v.(d(1)) + S.(d(1)) * (v.(d(2)) + S.(d(2)) * v.(d(3)));
end

function v = xml_attr(tag, key)
% value of the attribute KEY in the XML start tag TAG ('' if absent), in any position
v = '';
tok = regexp(tag, ['\s' key '\s*=\s*(["''])(.*?)\1'], 'tokens', 'once');
if ~isempty(tok)
    v = tok{2};
end
end

function v = number(s, default)
v = str2double(s);
if isnan(v)
    v = default;
end
end

function v = ome_um(px, ax)
% PhysicalSize<ax> of the Pixels start tag in um (OME default unit: um); NaN if absent
v = str2double(xml_attr(px, ['PhysicalSize' ax]));
u = xml_attr(px, ['PhysicalSize' ax 'Unit']);
if ~isempty(u)
    v = v * um_per_unit(u);
end
end

function warn_ome_fallback(fname, desc)
if isempty(regexp(desc, '<(\w+:)?OME[\s>]', 'once'))
    why = 'the first ImageDescription holds no OME-XML';
else
    why = 'the OME-XML has no Pixels element; the metadata may be in a companion file';
end
warning('tiffclassreader:omeNoXml', ['%s looks like an OME-TIFF, but its OME-XML cannot be used (%s) ' ...
    'and Bio-Formats (Java + bfmatlab) is not available. It is read as a plain TIFF: several channels or ' ...
    'time points stay interleaved along z, and there is no pixel size.'], fname, why);
end

% ---------------------------------------------------------------- ScanImage
function imageStack = read_scanimage3(fname, desc, channels, byDefault)
% scim_openTif returns M x N x C x K, K = frames x slices (frame fastest). The frames of a
% slice are averaged, so that every slice gives one plane.
need_scanimage(fname, 'scim_openTif', 'ScanImage 3', 'scim_openTif.m and parseHeader.m of ScanImage 3.8');
disp('Using Scanimage 3.X tif reader...')
[~, A] = scim_openTif(fname);
sz = size(A); sz(end + 1:4) = 1;
nS = sz(4);
tok = regexp(desc, 'state\.acq\.numberOfZSlices=(\d+)', 'tokens', 'once');
if ~isempty(tok) && str2double(tok{1}) >= 1
    nS = str2double(tok{1});
end
F = sz(4) / nS;
if F > 1 && F == round(F)
    fprintf('%d frames per slice: averaged.\n', F);
    A = mean(reshape(A, sz(1), sz(2), sz(3), F, nS), 4, 'native');
elseif F ~= round(F)
    fprintf('%d frames are not a multiple of %d slices: every frame is used as a slice.\n', sz(4), nS);
end
imageStack = channels_last(reshape(A, sz(1), sz(2), sz(3), []), channels, fname, byDefault);
end

function imageStack = read_scanimage(fname, channels, byDefault)
% scanimage.util.opentif returns M x N x C x F x S x V (channels, frames per slice,
% slices, volumes). The frames of a slice are averaged and the first volume is used.
need_scanimage(fname, 'scanimage.util.opentif', 'ScanImage 2016+', ...
    'scanimage.util.opentif of ScanImage 2016 or later');
disp('Using Scanimage 4/5/2016/2017/2018 tif reader...')
[~, A] = scanimage.util.opentif(fname);
sz = size(A); sz(end + 1:6) = 1;
if sz(6) > 1
    fprintf('%d volumes: using the first.\n', sz(6));
    A = A(:, :, :, :, :, 1);
end
if sz(4) > 1
    fprintf('%d frames per slice: averaged.\n', sz(4));
    A = mean(A, 4, 'native');
end
imageStack = channels_last(reshape(A, sz(1), sz(2), sz(3), sz(5)), channels, fname, byDefault);
end

function need_scanimage(fname, fun, what, files)
% ScanImage's readers are not part of StackGPS. which() also finds package functions
% (exist() does not).
if isempty(which(fun))
    error('tiffclassreader:noScanImage', ['%s is a %s file: reading it needs %s on the MATLAB ' ...
        'path (https://docs.scanimage.org).'], fname, what, files);
end
end

function imageStack = channels_last(A, channels, fname, byDefault)
% M x N x C x S -> scimat M x N x S (one channel) or M x N x S x 1 x C
channels = check_channels(channels, size(A, 3), fname, byDefault);
imageStack = permute(A(:, :, channels, :), [1 2 4 5 3]);
end

% ---------------------------------------------------------------- Bio-Formats
function [imageStack, pixel_size] = read_bioformats(fname, channels, byDefault)
% Only the requested planes of the first series and time point are read (not the whole
% file, as bfopen does), each located with getIndex in the file's own plane order.
persistent loggingSet
if isempty(loggingSet) && ~isempty(which('bfInitLogging'))
    bfInitLogging('WARN');           % bfGetReader alone leaves Bio-Formats logging at DEBUG level
    loggingSet = true;
end
r = bfGetReader(fname);
cleaner = onCleanup(@() r.close());     % closes the file also when an error stops the reading
if r.getSeriesCount() > 1
    fprintf('%d series (positions/tiles) in the file: using the first.\n', r.getSeriesCount());
end
r.setSeries(0);
if r.getRGBChannelCount() > 1
    error('tiffclassreader:rgb', '%s stores RGB pixels; convert it to separate channels first.', fname);
end
m = r.getMetadataStore();
nz = double(r.getSizeZ());
nt = double(r.getSizeT());
timeAsZ = nz == 1 && nt > 1 && ~bf_time_step(m);
if timeAsZ
    report_time_as_z(nt);      % time points of a single z position: a z-stack
    nz = nt;
elseif nt > 1
    fprintf('%d time points in the file: using the first.\n', nt);
end
channels = check_channels(channels, r.getSizeC(), fname, byDefault);
for ci = 1:numel(channels)
    for z = 1:nz
        if timeAsZ
            index = r.getIndex(0, channels(ci) - 1, z - 1);
        else
            index = r.getIndex(z - 1, channels(ci) - 1, 0);
        end
        plane = bf_plane(r, index + 1);
        if ci == 1 && z == 1         % class of the data: 'float' -> single, 'bit' -> uint8
            imageStack = zeros(size(plane, 1), size(plane, 2), nz, 1, numel(channels), class(plane));
        end
        imageStack(:, :, z, 1, ci) = plane;
    end
end
pixel_size = finish_pixel_size([phys_um(m.getPixelsPhysicalSizeY(0)) phys_um(m.getPixelsPhysicalSizeX(0)) ...
    phys_um(m.getPixelsPhysicalSizeZ(0))], nz);
end

function yes = bf_time_step(m)
% true if the metadata record a time step (Pixels TimeIncrement or a Plane DeltaT): a time series
yes = false;
try
    yes = ~isempty(m.getPixelsTimeIncrement(0));
    for p = 0:double(m.getPlaneCount(0)) - 1
        if yes, break, end
        yes = ~isempty(m.getPlaneDeltaT(0, p));
    end
catch
end
end

function I = bf_plane(r, i)
% Plane number i (1-based) of the current series. In GNU Octave, bfGetPlane's argument
% check (isa(r, 'loci.formats.IFormatReader')) rejects the reader, so the conversion that
% bfGetPlane does for Octave is done here.
if ~exist('OCTAVE_VERSION', 'builtin')
    I = bfGetPlane(r, i);
    return
end
t = r.getPixelType();
I = javaMethod('makeDataArray', 'loci.common.DataTools', r.openBytes(i - 1), ...
    javaMethod('getBytesPerPixel', 'loci.formats.FormatTools', t), ...
    javaMethod('isFloatingPoint', 'loci.formats.FormatTools', t), r.isLittleEndian());
if ~javaMethod('isSigned', 'loci.formats.FormatTools', t)
    switch class(I)
        case 'int8', I = typecast(I(:), 'uint8');
        case 'int16', I = typecast(I(:), 'uint16');
        case 'int32', I = typecast(I(:), 'uint32');
    end
end
I = reshape(I, r.getSizeX(), r.getSizeY()).';
end

function v = phys_um(q)
% ome.units Length of the metadata store ([] when the file has none) -> um; NaN if missing
% or not a length (e.g. pixel units)
v = NaN;
if isempty(q)
    return
end
try
    v = double(q.value(ome.units.UNITS.MICROMETER).doubleValue());
catch
    try                              % unit by its symbol (also where ome.units is not callable)
        x = q.value();
        if ~isnumeric(x), x = x.doubleValue(); end
        v = double(x) * um_per_unit(char(q.unit().getSymbol()));
    catch
        v = NaN;
    end
end
end

function ok = bioformats_ready(fname, required)
% True if Bio-Formats can be used: a Java runtime and bfmatlab whose Java library loads.
% With REQUIRED, an error that explains the setup is raised instead of returning false.
hasJava = usejava('jvm');
hasToolbox = ~isempty(which('bfGetReader'));
ok = hasJava && hasToolbox;
if ok && ~isempty(which('bfCheckJavaPath'))
    try
        ok = bfCheckJavaPath();      % false if bioformats_package.jar does not load with this Java
    catch
        ok = false;
    end
end
if ok || ~required
    return
end
tiff = ' Alternatively save the stack as TIFF (Fiji: File > Save As > Tiff...).';
if ~hasJava
    if exist('OCTAVE_VERSION', 'builtin')
        error('tiffclassreader:noJava', ['%s needs Bio-Formats, which needs a Java runtime, and GNU Octave ' ...
            'found none. Install a 64-bit Java runtime and set JAVA_HOME to its folder before starting ' ...
            'Octave; then add the bfmatlab folder (https://www.openmicroscopy.org/bio-formats/downloads/) ' ...
            'to the path. bfmatlab 9 needs Java 11 or newer.%s'], fname, tiff);
    end
    error('tiffclassreader:noJava', ['%s needs Bio-Formats, which needs a Java runtime, and this MATLAB ' ...
        'session has none. Install a 64-bit Java runtime (e.g. Eclipse Temurin 21 JRE, ' ...
        'https://adoptium.net), point MATLAB at it with jenv(''<JRE folder>'') and restart MATLAB, ' ...
        'or start MATLAB with the environment variable MATLAB_JAVA set to that folder; then add the ' ...
        'bfmatlab folder (https://www.openmicroscopy.org/bio-formats/downloads/) to the path. bfmatlab 9 ' ...
        'needs Java 11 or newer; with Java 8, use bfmatlab 8.x.%s'], fname, tiff);
end
jv = '';
try
    jv = [' (this one runs Java ' char(javaMethod('getProperty', 'java.lang.System', 'java.version')) ')'];
catch
end
if hasToolbox
    what = 'the Java library of bfmatlab (bioformats_package.jar) does not load';
else
    what = 'the Bio-Formats toolbox for MATLAB (bfmatlab) is not on the path';
end
error('tiffclassreader:noBioFormats', ['%s needs Bio-Formats, but %s. Download bfmatlab.zip from ' ...
    'https://www.openmicroscopy.org/bio-formats/downloads/, unzip it and add its folder to the path. ' ...
    'bfmatlab 9 needs Java 11 or newer%s; with Java 8, use bfmatlab 8.x.%s'], ...
    fname, what, jv, tiff);
end

% ---------------------------------------------------------------- shared helpers
function report_time_as_z(nt)
% StackGPS reads z-stacks. Bio-Formats opens a plain multi-page TIFF as a time series
% (SizeZ 1, SizeT = pages) without a time step, so a z-stack opened in Fiji with the
% Bio-Formats importer, or exported with Bio-Formats, can carry its slices as time points.
% Time points of a single z position without a time step are therefore read as the slices
% of the stack; a recorded time step (ImageJ finterval/fps, OME TimeIncrement/DeltaT) marks a
% real time series, of which the first time point is used.
fprintf(['%d time points at a single z position: they are read as the z-slices of ' ...
    'the stack.\n'], nt);
end

function channels = check_channels(channels, nc, fname, byDefault)
% 0 = all channels. A channel the file lacks is an error, not silently channel 1.
if isequal(channels, 0)
    channels = 1:nc;
end
if isempty(channels) || ~isnumeric(channels) || any(channels < 1 | channels > nc | channels ~= round(channels))
    try
        what = mat2str(channels);
    catch
        what = ['of class ' class(channels)];
    end
    error('tiffclassreader:channel', 'Channel(s) %s requested, but %s has %d channel(s).', what, fname, nc);
end
if byDefault && nc > 1
    disp('Multicolor (or timelapse) image detected. Using first color only.')
end
end

function A = read_pages(fname, info, pages)
% TIFF pages PAGES (slices x channels, 1-based) -> rows x columns x slices x 1 x channels
% (rows x columns x slices for one channel), in the class of the first page
first = imread(fname, pages(1), 'Info', info);
if size(first, 3) > 1
    disp('Widefield RGB images are converted into grayscale..')
end
first = to_gray(first);
A = zeros(size(first, 1), size(first, 2), size(pages, 1), 1, size(pages, 2), class(first));
A(:, :, 1) = first;
for k = 2:numel(pages)               % k runs over slices, then channels, like A(:, :, k)
    A(:, :, k) = to_gray(imread(fname, pages(k), 'Info', info));
end
end

function px = finish_pixel_size(yxz, nz)
% [Y X Z] in um (NaN where the file has no value) -> [Y X Z 1]; [] without an X/Y size.
% A missing X or Y is taken from the other one, a missing Z step is 1.
px = [];
yxz(~(yxz > 0 & yxz < Inf)) = NaN;
if all(isnan(yxz(1:2)))
    disp('The file holds no pixel size. Please enter it in the settings.')
    return
end
if isnan(yxz(1)), yxz(1) = yxz(2); end
if isnan(yxz(2)), yxz(2) = yxz(1); end
if isnan(yxz(3))
    yxz(3) = 1;
    if nz > 1
        disp('The file holds no z step: using 1. Please update the settings if not correct.')
    end
end
px = [yxz 1];
fprintf(['The metadata suggests a pixel size of %g (rows, Y) %g (columns, X) %g (slices, Z) um. ' ...
    'Please update the settings if not correct.\n'], px(1), px(2), px(3));
end

function f = um_per_unit(u)
% Micrometres per length unit as ImageJ ("unit=") or OME-XML (PhysicalSize*Unit) write it;
% NaN for other units. The micro sign may come in any encoding or as an escape (\u00B5m).
u = lower(strtrim(u));
names = {'um', 'micron', 'microns', 'micrometer', 'micrometre', 'micrometers', 'micrometres', ...
    'nm', 'nanometer', 'nanometre', 'mm', 'millimeter', 'millimetre', 'cm', 'm', 'pm', 'in', 'inch', 'angstrom'};
factor = [1 1 1 1 1 1 1 1e-3 1e-3 1e-3 1e3 1e3 1e3 1e4 1e6 1e-6 25400 25400 1e-4];
k = find(strcmp(u, names), 1);
if ~isempty(k)
    f = factor(k);
elseif any(strcmp(u, {'&#197;', '&#xc5;', '&#229;', '&#xe5;', '&#8491;', '&#x212b;', ...
            '\u00c5', '\u00e5', '\u212b'})) || ...
        (~exist('OCTAVE_VERSION', 'builtin') && any(double(u) == 197 | double(u) == 229)) || ...
        any(double(u(1:end - 1)) == 195 & ismember(double(u(2:end)), [133 165])) || ...
        ~isempty(strfind(u, char([226 132 171]))) || ~isempty(strfind(u, 'ngstr')) %#ok<STREMP>
    % Angstrom sign (U+00C5 or U+212B, also as an XML character reference or an escape such
    % as \u00C5) or word. GNU Octave's text is UTF-8 (C3 85 / C3 A5, E2 84 AB), where a lone
    % byte C5 or E5 starts another character. (strfind: GNU Octave has no contains)
    f = 1e-4;
elseif numel(u) > 1 && u(end) == 'm' && (any(double(u(1:end - 1)) > 127) || ...
        any(strcmp(u(1:end - 1), {'\u00b5', '\u03bc', '&#181;', '&#xb5;', '&#956;', '&#x3bc;'})))
    f = 1;                           % micro sign or Greek mu, then 'm'
else
    f = NaN;
end
end

function s = tag_text(info1, tag)
s = '';
if isfield(info1, tag) && ischar(info1.(tag))
    s = info1.(tag);
end
if isempty(s) && strcmp(tag, 'ImageDescription') && exist('OCTAVE_VERSION', 'builtin') && ...
        isfield(info1, 'Comment') && ischar(info1.Comment)
    % GNU Octave: the TIFF ImageDescription is in Comment (ImageDescription stays empty)
    s = info1.Comment;
end
if exist('OCTAVE_VERSION', 'builtin') && any(double(s) > 127)
    s = octave_utf8(s);
end
end

function s = octave_utf8(s)
% GNU Octave's regexp stops with an error on text that is not valid UTF-8, e.g. a Latin-1
% micro or degree sign that other software wrote into the description (MATLAB reads such
% bytes as U+FFFD). Such text is converted from Latin-1.
try
    regexp(s, '.', 'once');
catch
    s = native2unicode(uint8(s), 'ISO-8859-1');
end
end

function v = tag_number(info1, tag)
v = NaN;
if isfield(info1, tag) && isnumeric(info1.(tag)) && ~isempty(info1.(tag))
    v = double(info1.(tag)(1));
end
end

function g = to_gray(im)
% RGB(A) -> grayscale, keeping the class of the input; 1-bit pages -> uint8
if size(im, 3) > 2
    g = rgb2gray(im(:, :, 1:3));
elseif size(im, 3) == 2
    g = im(:, :, 1);                 % gray + alpha
elseif islogical(im)
    g = uint8(im);
else
    g = im;
end
end
