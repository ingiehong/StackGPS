function cmd = sg_command_line(exe, args, style, envname, envvalue, startdir)
% SG_COMMAND_LINE  Command line that runs the program exe with arguments.
%
%   cmd = sg_command_line(exe, args, style) quotes the program path exe
%   and every argument in the cell array args, so that paths may contain
%   spaces and characters such as & ( ) ' ; $
%
%   style 'cmd' (Windows; MATLAB and Octave run cmd.exe): every word in
%       double quotes, backslashes at the end of a word doubled (else the
%       last one would escape the closing quote). Words with " (not
%       allowed in Windows file names), % (cmd.exe expands %NAME% even
%       inside quotes) or ! (expanded as !NAME! when delayed expansion is
%       switched on in the registry) are refused. Only the folder of
%       elastix and the temporary folder reach this command line (the
%       parameter file is copied into the temporary folder), so the error
%       names these two. The command is put in parentheses, so that it
%       does not start with a quote, which cmd /c could strip.
%   style 'posix' (Linux and macOS): every word in single quotes, a '
%       written as '\''. Tested with sh (dash), bash and busybox sh;
%       zsh, ksh, csh and tcsh are untested. fish treats \ in single
%       quotes differently: with fish as login shell, MATLAB users set
%       MATLAB_SHELL=/bin/sh (GNU Octave always uses /bin/sh).
%
%   cmd = sg_command_line(exe, args, 'posix', envname, envvalue) starts the
%   program through env with the variable envname set to envvalue, e.g.
%   LD_LIBRARY_PATH (env is a program, so this does not depend on how a
%   shell sets variables); with an empty envvalue the variable is removed
%   (env -u). With an empty envname the environment is not changed.
%
%   cmd = sg_command_line(exe, args, style, envname, envvalue, startdir)
%   first changes to the folder startdir (a full path), and the program
%   runs there, only if that worked: cd 'startdir' && ... (posix),
%   (cd /d "startdir" && ...) (cmd; envname and envvalue are not used, pass
%   ''). cmd.exe cannot change to a \\server\share folder. A POSIX shell
%   reads a .. in startdir as "remove the folder before it" (cd -L), while
%   MATLAB and Octave made the folder through the system, for which .. is
%   the folder above the one a symbolic link points to. So for a startdir
%   with .. in it the command is cd -P 'startdir' (as the system does it),
%   except for csh and tcsh, which have no cd -P and whose cd does that
%   already (a MATLAB_SHELL or SHELL whose name has csh in it, e.g. tcsh,
%   bsd-csh or tcsh-6.24).

if nargin < 4
    envname = '';
end
if nargin < 5
    envvalue = '';
end
if nargin < 6
    startdir = '';
end
words = [{exe} args(:)'];
switch style
    case 'cmd'
        for k = 1:numel(words)
            w = words{k};
            check_cmd_word(w);
            last = find(w ~= '\', 1, 'last');
            if isempty(last)
                last = 0;
            end
            words{k} = ['"' w repmat('\', 1, numel(w) - last) '"'];
        end
        cmd = strjoin(words, ' ');
        if ~isempty(startdir)
            % cd reads its argument itself: a final backslash needs no doubling
            check_cmd_word(startdir);
            cmd = ['cd /d "' startdir '" && ' cmd];
        end
        cmd = ['(' cmd ')'];
    case 'posix'
        for k = 1:numel(words)
            words{k} = posix_quote(words{k});
        end
        cmd = strjoin(words, ' ');
        if ~isempty(envname)
            if isempty(envvalue)
                cmd = ['env -u ' envname ' ' cmd];
            else
                cmd = ['env ' envname '=' posix_quote(envvalue) ' ' cmd];
            end
        end
        if ~isempty(startdir)
            change = 'cd ';
            if any(strcmp(regexp(startdir, '/', 'split'), '..')) && ~csh_shell()
                change = 'cd -P ';
            end
            cmd = [change posix_quote(startdir) ' && ' cmd];
        end
    otherwise
        error('stackGPS:commandLine', 'Unknown shell style %s.', style);
end
end

function check_cmd_word(w)
if any(w == '"') || any(w == '%') || any(w == '!')
    error('stackGPS:commandLine', ['Cannot pass %s to elastix through cmd.exe: ' ...
        'it contains %%, " or !. Use folders without these characters: move ' ...
        'elastix (STACKGPS_ELASTIX_PATH or the PATH) or, for the temporary ' ...
        'files, set STACKGPS_TMPDIR to another folder.'], w);
end
end

function q = posix_quote(w)
q = ['''' strrep(w, '''', '''\''''') ''''];
end

function tf = csh_shell()
% whether the shell that runs the command is csh or tcsh: MATLAB uses
% MATLAB_SHELL, else SHELL, else /bin/sh; GNU Octave always uses /bin/sh
tf = false;
if exist('OCTAVE_VERSION', 'builtin')
    return
end
sh = strtrim(getenv('MATLAB_SHELL'));
if isempty(sh)
    sh = strtrim(getenv('SHELL'));
end
tf = ~isempty(regexp(sh, '(^|/)[^/]*csh[^/]*$', 'once'));
end
