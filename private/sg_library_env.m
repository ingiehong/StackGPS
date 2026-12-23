function [name, value] = sg_library_env(var, old, lib, haslib, drop)
% SG_LIBRARY_ENV  Library search path with which elastix is started.
%
%   [name, value] = sg_library_env(var, old, lib, haslib, drop)
%   var     'LD_LIBRARY_PATH' (Linux) or 'DYLD_LIBRARY_PATH' (macOS)
%   old     its value in MATLAB or Octave (getenv)
%   lib     the lib folder of the elastix download (<elastix>/lib, next to
%           bin; see sg_library_dir); haslib: whether to use it (false for
%           system-wide installations and when it holds no elastix library)
%   drop    this folder and the folders in it are left out (MATLAB:
%           matlabroot; MATLAB puts its own libraries first, which can be
%           older than the ones elastix was built with); '' = none
%   name    the variable to set for elastix (env name=value), or '' to
%           start it with the environment unchanged
%   value   lib (if haslib) and then the other folders of old; '' with
%           a name: remove the variable (env -u name)
%
% On macOS, System Integrity Protection removes the DYLD_* variables when
% a protected program such as /bin/sh is started (Apple's documentation;
% not tested here), so those of MATLAB would not reach elastix anyway:
% there only the lib folder is given.

if strcmp(var, 'DYLD_LIBRARY_PATH')
    name = '';
    value = '';
    if haslib
        name = var;
        value = lib;
    end
    return
end
parts = regexp(old, ':', 'split');
parts = parts(~cellfun(@isempty, parts));
if ~isempty(drop)
    drop = regexprep(drop, '/+$', '');
    parts = parts(~(strcmp(parts, drop) | strncmp(parts, [drop '/'], numel(drop) + 1)));
end
if haslib
    parts = [{lib} parts(~strcmp(parts, lib))];
end
value = strjoin(parts, ':');
name = var;
if strcmp(value, old)
    name = '';                      % nothing to change
    value = '';
end
