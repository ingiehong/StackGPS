function out = sg_run(prog, args, s, outdir, prefix, workdir)
% SG_RUN  Run elastix or transformix and stop with a clear error if it fails.
%
%   out = sg_run(prog, args, s, outdir, prefix, workdir)
%   prog     'elastix' or 'transformix'
%   args     cell array of arguments, unquoted (sg_command_line quotes them);
%            -threads s.threads is added when set (see sg_settings)
%   s        settings from sg_settings; with s.verbose the output of the
%            program is shown as it comes (in MATLAB also returned; GNU
%            Octave returns '' then, so that sg_failure_hint gets no
%            output to look at), otherwise it is returned in out
%   outdir   the -out folder, where the program writes <prog>.log
%   prefix   start of the error message, e.g. 'Registration failed', or ''
%   workdir  the temporary folder of this run (sg_workdir), in which the
%            program is started; '' = the current folder of MATLAB or Octave
%
% The program runs in workdir, a new folder that StackGPS made for it, and
% the arguments that are files or folders in workdir are given by their
% names relative to it (e.g. out, fixed_0.mha). So:
%   - No program library can be planted for it. A program whose library
%     search path has empty entries looks for libraries in its current
%     folder: the RUNPATH of the official elastix 5.3.1 Linux build has
%     such entries, so a libm.so.6 in MATLAB's current folder (e.g. a
%     downloaded data folder) would be loaded into elastix.
%   - elastix sees no special characters of the temporary folder's path:
%     with a % in it, its MetaImage (.mhd) result was broken (Linux), and
%     elastix 4.9.0 could not use an -out folder whose path had a space
%     (Linux) or, on Windows, letters outside the ANSI code page.
% On Windows, a \\server\share temporary folder cannot be the current
% folder of cmd.exe: then, and for a \\?\ one, the program runs in the
% current folder of MATLAB or Octave, with full paths, and none of the
% above applies.
%
% The error message gives the exit status and the end of <prog>.log (the
% lines that report the error), or of the program's output if there is no
% log, and hints for exit codes that mean the program could not start
% (sg_failure_hint). Bytes that are not valid UTF-8 (elastix 4.9.0 writes
% paths in the Windows code page), on which GNU Octave's regexp fails, and
% control characters become '?' there; MATLAB reads the log as UTF-8.
%
% The program is the one in s.exe_dir (STACKGPS_ELASTIX_PATH) or else the
% first one found in the folders of the PATH (elastix.exe on Windows; on
% Linux and macOS, as in a shell, only a file that may be executed by the
% user running MATLAB or Octave, except that a file that all may execute
% is taken without a test, also on a file system mounted noexec).
%
% The command line goes to the system shell: cmd.exe on Windows. On Linux
% and macOS, GNU Octave uses /bin/sh; MATLAB uses MATLAB_SHELL, else
% SHELL, else /bin/sh (see sg_command_line for the shells that were
% tested). There the program is started through env when LD_LIBRARY_PATH
% (macOS: DYLD_LIBRARY_PATH) must be changed for it: the lib folder of an
% elastix download first (sg_library_dir), and on Linux in MATLAB without
% the folders of MATLAB itself, whose libraries (e.g. an older libstdc++)
% would otherwise be loaded instead of the ones elastix was built with.

if nargin < 6
    workdir = '';
end
exe = find_program(prog, s.exe_dir);
if ~isempty(s.threads)
    args = [args(:)' {'-threads', sprintf('%d', s.threads)}];
end
[startdir, args] = start_folder(workdir, args);
libpath = '';
if ispc
    cmd = sg_command_line(exe, args, 'cmd', '', '', startdir);
else
    [envname, envvalue, libpath] = library_path(exe);
    cmd = sg_command_line(exe, args, 'posix', envname, envvalue, startdir);
end
if exist('OCTAVE_VERSION', 'builtin')
    % Octave's system() returns standard output only
    if ispc
        cmd = [cmd ' 2>&1'];                % the command is in parentheses
    else
        cmd = ['{ ' cmd '; } 2>&1'];        % GNU Octave runs /bin/sh
    end
end
if ~s.verbose
    [status, out] = system(cmd);
elseif exist('OCTAVE_VERSION', 'builtin')
    status = system(cmd);                   % shown as it comes; not returned
    out = '';
else
    [status, out] = system(cmd, '-echo');   % shown as it comes, and returned
end
if status ~= 0
    error(['stackGPS:' prog 'Failed'], '%s', ...
        failure_message(prog, exe, status, out, outdir, prefix, s, startdir, libpath));
end
end

function [startdir, args] = start_folder(workdir, args)
% the folder to start the program in, and args with the files and folders
% in it relative to it; '' and args unchanged without workdir, or for a
% \\server\share or \\?\ workdir on Windows
startdir = '';
if isempty(workdir) || (ispc && ~isempty(regexp(workdir, '^[\\/][\\/]', 'once')))
    return
end
if ispc
    seps = '\/';
else
    seps = '/';
end
startdir = workdir;
base = workdir;
while numel(base) > 1 && any(base(end) == seps)
    base(end) = [];
end
n = numel(base);
for k = 1:numel(args)
    a = args{k};
    if ischar(a) && numel(a) > n + 1 && strncmp(a, base, n) && any(a(n + 1) == seps)
        r = a(n + 2:end);
        while ~isempty(r) && any(r(1) == seps)
            r(1) = [];                      % <workdir>//x is <workdir>/x
        end
        if ~isempty(r)
            args{k} = r;
        end
    end
end
end

function exe = find_program(prog, exe_dir)
if ispc
    name = [prog '.exe'];
else
    name = prog;
end
if ~isempty(exe_dir)
    if exist(exe_dir, 'dir') ~= 7
        error(['stackGPS:' prog 'NotFound'], ['STACKGPS_ELASTIX_PATH must be a folder, the one ' ...
            'with %s or an elastix folder with bin/%s; there is no folder %s.'], name, name, exe_dir);
    end
    candidates = {fullfile(exe_dir, name), fullfile(exe_dir, 'bin', name)};
    for k = 1:numel(candidates)
        if exist(candidates{k}, 'file') == 2
            exe = candidates{k};
            return
        end
    end
    error(['stackGPS:' prog 'NotFound'], ['%s was not found in %s or its bin subfolder ' ...
        '(STACKGPS_ELASTIX_PATH).'], name, exe_dir);
end
folders = regexp(getenv('PATH'), pathsep, 'split');
skipped = '';
for k = 1:numel(folders)
    d = folders{k};
    if ispc
        d = strtrim(strrep(d, '"', ''));    % "C:\Program Files\elastix" in the PATH;
    end                                     % on Linux and macOS " and spaces are allowed
    f = fullfile(d, name);
    if is_absolute(d) && exist(f, 'file') == 2
        if ispc || is_executable(f)
            exe = f;
            return
        elseif isempty(skipped)
            skipped = f;
        end
    end
end
msg = sprintf(['%s was not found. Set STACKGPS_ELASTIX_PATH to the elastix folder, e.g. ' ...
    'setenv(''STACKGPS_ELASTIX_PATH'', ''%s''), or add the folder of elastix and transformix ' ...
    'to the PATH (see the StackGPS README).'], name, example_folder());
if ~isempty(skipped)
    msg = sprintf(['%s %s is on the PATH but not executable. Make it executable with: ' ...
        'chmod +x %s'], msg, skipped, shell_quote(skipped));
end
error(['stackGPS:' prog 'NotFound'], '%s', msg);
end

function tf = is_absolute(d)
if ispc
    tf = ~isempty(regexp(d, '^([A-Za-z]:[\\/]|\\\\)', 'once'));
else
    tf = strncmp(d, '/', 1);
end
end

function tf = is_executable(f)
% whether the user may execute f, as a shell decides it (test -x). A file
% that its owner, its group and others may all execute is taken without
% asking (on a file system mounted noexec, or with an ACL that denies it,
% it then fails with status 126); for any other file test -x decides, e.g.
% for 0654 (the group may execute it, the owner may not) or 4744 (the x of
% the owner is hidden behind the s in the mode that fileattrib reads)
if all(execute_bits(f))
    tf = true;
else
    [status, ~] = system(sg_command_line('test', {'-x', f}, 'posix'));
    tf = status == 0;
end
end

function bits = execute_bits(f)
% the execute permissions of f for its owner, its group and others
bits = false(1, 3);
if exist('OCTAVE_VERSION', 'builtin')
    [st, err] = stat(f);                % Octave's fileattrib reads f as a pattern
    if err == 0
        bits = bitand(st.mode, [64 8 1]) ~= 0;
    end
    return
end
[ok, a] = fileattrib(f);
if ok && isstruct(a)
    names = {'UserExecute', 'GroupExecute', 'OtherExecute'};
    for k = 1:numel(names)
        bits(k) = isfield(a, names{k}) && isequal(a.(names{k}), true);
    end
end
end

function q = shell_quote(p)
% p in single quotes for a POSIX shell, as in a command to copy
q = ['''' strrep(p, '''', '''\''''') ''''];
end

function d = example_folder()
if ispc
    d = 'C:\elastix-5.3.1';
elseif ismac
    d = '/Applications/elastix-5.3.1';
else
    d = '/opt/elastix-5.3.1';
end
end

function [name, value, libpath] = library_path(exe)
% Library search path for the program (Linux and macOS): see sg_library_dir
% and sg_library_env. libpath is the one the program gets.
lib = sg_library_dir(exe);
if ismac
    var = 'DYLD_LIBRARY_PATH';
else
    var = 'LD_LIBRARY_PATH';
end
drop = '';
if ~exist('OCTAVE_VERSION', 'builtin')
    drop = matlabroot;
end
old = getenv(var);
[name, value] = sg_library_env(var, old, lib, ~isempty(lib), drop);
libpath = value;
if isempty(name)
    libpath = old;
end
end

function msg = failure_message(prog, exe, status, out, outdir, prefix, s, startdir, libpath)
nl = sprintf('\n');
msg = sprintf('%s exited with status %d.', prog, status);
if ~isempty(prefix)
    msg = [prefix ': ' msg];
end
logfile = fullfile(outdir, [prog '.log']);
lines = {};
if exist(logfile, 'file') == 2
    lines = log_lines(message_text(logfile, true));
    source = [prog '.log'];
end
if isempty(lines) && ~isempty(out)
    lines = log_lines(message_text(out, false));
    source = 'its output';
end
if ~isempty(lines)
    msg = [msg ' From ' source ':' nl '  ' strjoin(lines, [nl '  '])];
end
hint = sg_failure_hint(status, out, exe, '', libpath, outdir);
if ~isempty(hint)
    msg = [msg nl hint];
end
if ~isempty(startdir) && exist(startdir, 'dir') ~= 7
    msg = [msg nl 'Its temporary folder no longer exists: ' startdir];
end
msg = [msg nl 'Program: ' exe];
if ~s.keep_temp
    msg = [msg nl 'To keep its files for a look: setenv(''STACKGPS_KEEP_TEMP'', ''1'').'];
end
end

function txt = message_text(src, isfile)
% the end (64 KiB) of a log file or of the program's output as text for the
% error message: control characters other than tab and line ends (also
% DEL and U+0080 to U+009F) become '?', and so does every byte that is not
% part of valid UTF-8 (GNU Octave's regexp fails on such text). MATLAB
% decodes the log as UTF-8; its output src is text already.
isoctave = exist('OCTAVE_VERSION', 'builtin') ~= 0;
if isfile
    fid = fopen(src, 'r');
    if fid < 0
        txt = '';
        return
    end
    fseek(fid, 0, 'eof');
    fseek(fid, max(0, ftell(fid) - 65536), 'bof');
    b = valid_utf8(double(fread(fid, Inf, '*uint8')'));
    fclose(fid);
else
    b = double(src(max(1, end - 65535):end));
    if isoctave
        b = valid_utf8(b);                  % Octave: the bytes of the output
    end
end
b(b < 32 & b ~= 9 & b ~= 10 & b ~= 13) = 63;
if isfile || isoctave
    % UTF-8 bytes: DEL, and U+0080 to U+009F (C2 80 to C2 9F) as one '?'
    b(b == 127) = 63;
    c1 = find(b(1:end - 1) == 194 & b(2:end) >= 128 & b(2:end) <= 159);
    b(c1) = 63;
    b(c1 + 1) = [];
else
    b(b >= 127 & b <= 159) = 63;            % MATLAB's output: characters
end
if isfile && ~isoctave
    txt = native2unicode(uint8(b), 'UTF-8');
else
    txt = char(b);
end
end

function b = valid_utf8(b)
% the bytes b (doubles), as a row, with each byte that is not part of a
% valid UTF-8 sequence (a stray, overlong or surrogate one) replaced by '?'
% (63). A byte is part of one if it is ASCII, or a lead byte followed by
% the continuation bytes it needs, or one of these; leads are never
% continuation bytes, so the sequences can be found all at once.
b = b(:).';
ok = b < 128;
if all(ok)
    return
end
p = [b 0 0 0];                              % 0 continues no sequence
lead = find(b >= 194 & b <= 244);
c = b(lead);
m = 1 + (c >= 224) + (c >= 240);            % number of continuation bytes
lo = 128 + 32 * (c == 224) + 16 * (c == 240);   % range of the first one:
hi = 191 - 32 * (c == 237) - 48 * (c == 244);   % no overlong or surrogate
first = p(lead + 1);                            % form, nothing above 10FFFF
good = first >= lo & first <= hi & ...
    (m < 2 | (p(lead + 2) >= 128 & p(lead + 2) <= 191)) & ...
    (m < 3 | (p(lead + 3) >= 128 & p(lead + 3) <= 191));
lead = lead(good);
m = m(good);
ok([lead, lead + 1, lead(m >= 2) + 2, lead(m >= 3) + 3]) = true;
b(~ok) = 63;
end

function lines = log_lines(txt)
% the end of an elastix/transformix log: of its last 30 lines those that
% report the error, else the last 10 lines
all_lines = strtrim(regexp(txt, '\r\n|\n|\r', 'split'));
all_lines = all_lines(~cellfun(@isempty, all_lines));
last = all_lines(max(1, end - 29):end);
keep = cellfun(@(l) ~isempty(regexpi(l, 'error|exception|^description', 'once')), last) & ...
    ~strncmp(last, '(', 1) & ~strncmp(last, '//', 2);  % not the parameter file copy
lines = last(keep);
if isempty(lines)
    lines = last(max(1, end - 9):end);
end
end
