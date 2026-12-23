function [w, cleanup] = sg_workdir(s)
% SG_WORKDIR  New temporary folder for one elastix or transformix run.
%
%   [w, cleanup] = sg_workdir(s) makes a folder named stackgps_<unique> in
%   s.tmpdir (see sg_settings). The folder is always a new one: elastix
%   runs in it (sg_run), so a folder of that name that someone else made
%   first is not used. It is deleted with its contents when the object
%   cleanup is cleared, i.e. when the calling function returns or stops
%   with an error, unless s.keep_temp is true: then its location is
%   printed. If it cannot be removed at once (e.g. a file that a virus
%   scanner still has open), removal is tried again for about 2.5 s; then
%   a warning (stackGPS:tempFolder) names it. A MATLAB that is interrupted
%   or killed during a registration can leave such a folder behind; the
%   prefix makes it easy to find.
%
%   On Windows the path of the folder may have at most 229 characters:
%   elastix writes files such as out\TransformParameters.0.txt (29
%   characters) in it, and Windows programs such as elastix cannot use
%   paths of more than 259 characters. A longer one is refused before
%   anything is written, with the length that STACKGPS_TMPDIR may have.

w = '';
made = false;
for attempt = 1:20
    [~, u] = fileparts(tempname);       % e.g. tp<uuid> (MATLAB), oct-<random> (Octave)
    w = fullfile(s.tmpdir, ['stackgps_' u]);
    if attempt == 1
        check_length(w, u);
    end
    if exist(w, 'file') ~= 0
        continue
    end
    [ok, msg] = mkdir(w);
    if ~ok
        error('stackGPS:tempFolder', 'Cannot make the temporary folder %s: %s', w, strtrim(msg));
    end
    if isempty(msg)                     % new (else made by someone else since the check)
        made = true;
        break
    end
end
if ~made
    error('stackGPS:tempFolder', 'Cannot make a new temporary folder in %s.', s.tmpdir);
end
cleanup = onCleanup(@() remove_workdir(w, s.keep_temp));
end

function check_length(w, u)
% Windows: elastix writes files such as out\TransformParameters.0.txt (29
% characters) in w, and Windows programs that do not opt in to longer
% paths, such as elastix, cannot use paths of more than 259 characters
% (MAX_PATH): so w may have at most 229 (measured: 229 works, 230 does not)
if ~ispc
    return
end
n = utf16_length(w);
if n > 229
    error('stackGPS:tempFolder', ['The temporary folder %s would have a path of %d ' ...
        'characters. elastix writes files such as out\\TransformParameters.0.txt in it, and ' ...
        'Windows programs such as elastix cannot use paths of more than 259 characters: set ' ...
        'STACKGPS_TMPDIR to a folder whose path has at most %d characters.'], w, n, ...
        229 - numel('\stackgps_') - utf16_length(u));
end
end

function n = utf16_length(p)
% the length of p in UTF-16 units, as Windows counts it (a char of GNU
% Octave is a byte of UTF-8)
if exist('OCTAVE_VERSION', 'builtin')
    b = double(p);
    n = sum(b < 128 | b >= 192) + sum(b >= 240);
else
    n = numel(p);
end
end

function remove_workdir(w, keep)
if exist(w, 'dir') ~= 7
    return                              % gone already, e.g. removed by someone else
end
if keep
    fprintf('StackGPS: temporary files kept in %s\n', w);
    return
end
if exist('OCTAVE_VERSION', 'builtin')
    % interactive Octave sessions would ask before removing a folder tree
    confirm_recursive_rmdir(false, 'local');
end
[ok, msg] = rmdir(w, 's');
% keep its first line: MATLAB names the files still open when the attempt
% removed something else, else it says 'No directories were removed.';
% the file named first may be released during the retries below while
% another one stays open
msg = strtok(msg, sprintf('\r\n'));
for k = 1:4
    if ok || exist(w, 'dir') ~= 7
        break
    end
    % e.g. a file that a virus scanner or a network share still has open
    % (Windows): try again after a pause (a loop, as pause('off') makes
    % pause return at once)
    t = tic;
    while toc(t) < 0.25 * k
        pause(0.05);
    end
    ok = rmdir(w, 's');
end
if ~ok && exist(w, 'dir') == 7
    warning('stackGPS:tempFolder', 'Could not remove the temporary folder %s (%s).', w, msg);
end
end
