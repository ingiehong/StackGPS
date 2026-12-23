function s = sg_settings(opts)
% SG_SETTINGS  Settings for running elastix and transformix.
%
%   s = sg_settings(opts) returns the defaults below, with the fields of
%   the struct opts (optional) in their place. The defaults can be changed
%   for a MATLAB or Octave session with environment variables, e.g.
%   setenv('STACKGPS_ELASTIX_THREADS', '4'), also in startup.m or
%   ~/.octaverc. They are read at every registration.
%
%   verbose    false    show the output of elastix and transformix
%   exe_dir    ''       folder of elastix and transformix, or an elastix
%                       folder with a bin subfolder (the Linux and macOS
%                       downloads); '' = search the folders of the PATH.
%                       Variable: STACKGPS_ELASTIX_PATH
%   threads    []       number of threads (-threads N); [] = elastix's
%                       default, all logical processors. Results can
%                       differ slightly with the number of threads.
%                       Variable: STACKGPS_ELASTIX_THREADS
%   keep_temp  false    keep the temporary folders (the images given to
%                       elastix, its logs and results); their location is
%                       printed. Variable: STACKGPS_KEEP_TEMP=1
%   tmpdir     tempdir  folder in which the temporary folders are made.
%                       Variable: STACKGPS_TMPDIR
%
% exe_dir and tmpdir may start with ~ for the home folder ('~' or '~/...',
% on Windows also '~\...'; not '~user'): HOME, on Windows HOME or else
% USERPROFILE (in Octave: tilde_expand). Relative folders are taken from
% the current folder; on Windows, a folder such as C:folder (relative to
% the current folder of drive C:) only when C: is the drive of the current
% folder. Both are made absolute here, before they are checked, because
% the shell that runs elastix does not expand ~ in the quoted paths it is
% given.

if nargin < 1 || isempty(opts)
    opts = struct();
end
s.verbose = false;
s.exe_dir = strtrim(getenv('STACKGPS_ELASTIX_PATH'));
s.threads = [];
v = strtrim(getenv('STACKGPS_ELASTIX_THREADS'));
if ~isempty(v)
    s.threads = str2double(v);
end
v = strtrim(getenv('STACKGPS_KEEP_TEMP'));
s.keep_temp = ~isempty(v) && ~any(strcmpi(v, {'0', 'false', 'no', 'off'}));
s.tmpdir = strtrim(getenv('STACKGPS_TMPDIR'));
if isempty(s.tmpdir)
    s.tmpdir = tempdir;
end

names = fieldnames(opts);
for k = 1:numel(names)
    if ~isfield(s, names{k})
        error('stackGPS:elastixOption', 'Unknown elastix option ''%s''.', names{k});
    end
    s.(names{k}) = opts.(names{k});
end

s.verbose = ~isempty(s.verbose) && s.verbose(1) ~= 0;
s.keep_temp = ~isempty(s.keep_temp) && s.keep_temp(1) ~= 0;
s.exe_dir = absolute_folder(s.exe_dir, 'STACKGPS_ELASTIX_PATH');
s.tmpdir = absolute_folder(s.tmpdir, 'STACKGPS_TMPDIR');
t = s.threads;
if ~isempty(t) && ~(isnumeric(t) && isscalar(t) && isreal(t) && isfinite(t) && t >= 1 && t == round(t))
    error('stackGPS:elastixThreads', ['The number of elastix threads (STACKGPS_ELASTIX_THREADS) ' ...
        'must be a positive integer.']);
end
if exist(s.tmpdir, 'dir') ~= 7
    error('stackGPS:tempFolder', 'The folder for temporary files does not exist: %s (STACKGPS_TMPDIR).', s.tmpdir);
end
end

function d = absolute_folder(d, what)
% d with a leading ~ expanded and, if relative, put after the current folder
if ~ischar(d)
    return
end
if ispc
    seps = '\/';
    d = strtrim(strrep(d, '"', ''));    % "C:\a b" as copied from Explorer; " is not
else                                    % allowed in Windows file names
    seps = '/';
end
if isempty(d)
    return
end
if d(1) == '~' && (numel(d) == 1 || any(d(2) == seps))
    if exist('OCTAVE_VERSION', 'builtin')
        d = tilde_expand(d);
    else
        h = getenv('HOME');
        if ispc && isempty(h)
            h = getenv('USERPROFILE');
        end
        while numel(h) > 1 && any(h(end) == seps)
            h(end) = [];
        end
        if ~isempty(h)
            d = [h d(2:end)];
        end
    end
end
if ispc
    if ~isempty(regexp(d, '^([A-Za-z]:[\\/]|[\\/][\\/])', 'once'))
        return                      % C:\... or \\server\share\...
    elseif any(d(1) == seps)
        % \folder: on the drive (or \\server\share) of the current folder
        d = [regexp(pwd, '^([A-Za-z]:|[\\/][\\/][^\\/]+[\\/][^\\/]+)', 'match', 'once') d];
        return
    elseif ~isempty(regexp(d, '^[A-Za-z]:', 'once'))
        % C:folder: relative to the current folder of drive C:, which is
        % known here only for the drive of the current folder
        here = pwd;
        if strncmpi(here, d, 2)
            d = fullfile(here, d(3:end));
            return
        end
        error('stackGPS:folder', ['%s (%s) is relative to the current folder of drive %s, ' ...
            'which StackGPS cannot tell: give the full path, e.g. %s\\%s.'], d, what, d(1:2), ...
            d(1:2), d(3:end));
    end
elseif d(1) == '/'
    return
end
d = fullfile(pwd, d);
end
