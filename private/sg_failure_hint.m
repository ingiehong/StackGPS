function hint = sg_failure_hint(status, out, exe, os, libpath, outdir)
% SG_FAILURE_HINT  Advice for a program that failed to start, or ''.
%
%   hint = sg_failure_hint(status, out, exe, os, libpath, outdir) looks at
%   the exit status and the output out of the command that ran exe
%   (elastix or transformix) and returns a hint for the usual reasons why
%   a program does not start. os is 'windows', 'mac' or 'linux' (default:
%   this computer). libpath is the LD_LIBRARY_PATH (macOS:
%   DYLD_LIBRARY_PATH) the program was started with (default: the one of
%   MATLAB or Octave). outdir is the -out folder that StackGPS made for
%   the results (default: ''). out may hold bytes that are not valid UTF-8
%   (GNU Octave): it is searched as ASCII text, and a path that a hint
%   takes from it keeps its own letters only where they are valid text.
%
%   All systems: elastix reports that the folder for its results does not
%   exist. elastix 4.9 says so for a folder whose path has a space (Linux,
%   macOS) or, on Windows, letters outside the ANSI code page, which
%   Windows passes to it as '?' (a character that Windows paths cannot
%   have) or as a similar ASCII letter (e.g. l for l with stroke); sg_run
%   gives elastix the full path of that folder only for a \\server\share
%   or \\?\ temporary folder (Windows), else its name. Otherwise, if outdir
%   still exists, elastix could not use it (on Windows, with letters above
%   127 in a full path, elastix 4.9 may have got another letter of the code
%   page for one, e.g. the micro sign for the Greek mu, or none for two
%   double-quote letters), and if not, it was removed.
%   The hint names outdir, else the folder that elastix names. Windows:
%   elastix reports a missing option (No CommandLine option) and outdir, a
%   \\server\share or \\?\ folder, has a letter that Windows turns into a
%   double quote for elastix 4.9 (e.g. U+FF02 or U+2033); 0xC0000135
%   (a DLL is missing), 0xC000007B (wrong processor type). Linux and
%   macOS, in this order: a build for another processor ("Exec format
%   error", "Bad CPU type in executable", or the text of an ELF header,
%   which a shell prints when it reads such a program as a script); status
%   126 (not executable); the loader's message that a library lacks a
%   GLIBC, GLIBCXX, CXXABI or GCC version (a library in /lib or /usr/lib:
%   the build needs a newer Linux; one in the lib folder next to the
%   program (sg_library_dir): it does not belong there; one in a folder of
%   libpath: it came from LD_LIBRARY_PATH; else from the loader's
%   configuration, an RPATH or RUNPATH, or LD_PRELOAD); a GLIBC_PRIVATE
%   error of the loader that names a library, or at status 127 any other
%   mention of GLIBC_PRIVATE or an inconsistency that the loader detected
%   (parts of two glibc versions mixed); a missing shared library; status
%   127; macOS 137/9 (stopped by the system, e.g. quarantine).

if nargin < 4 || isempty(os)
    if ispc
        os = 'windows';
    elseif ismac
        os = 'mac';
    else
        os = 'linux';
    end
end
if strcmp(os, 'mac')
    libvar = 'DYLD_LIBRARY_PATH';
else
    libvar = 'LD_LIBRARY_PATH';
end
if nargin < 5
    libpath = getenv(libvar);
end
if nargin < 6
    outdir = '';
end
hint = '';
if ~ischar(out)
    out = '';
end
txt = as_text(out);
ltxt = lower(txt);
if ~isempty(strfind(ltxt, 'output directory')) && ~isempty(strfind(ltxt, 'does not exist'))
    % ERROR: the output directory "<folder>" does not exist. Only a '?' of
    % out itself (not one put in txt above, nor the one of a \\?\ path)
    % marks a letter that was lost; out is compared as bytes (GNU Octave's
    % regexp fails on text with bytes that are not valid UTF-8)
    [folder, ext] = regexpi(txt, 'output directory "([^"\r\n]*)"', 'tokens', 'tokenExtents', 'once');
    lost = false;
    if isempty(folder)
        folder = '';
    else
        folder = folder{1};
        seg = out(ext(1):ext(2));
        if strncmp(seg, '\\?\', 4)
            seg = seg(5:end);
        end
        lost = any(seg == '?');
    end
    % a folder that exists, given to elastix by its full path: on Windows a
    % letter outside the ANSI code page may have become a similar ASCII one,
    % which the folder that elastix names has in place of a letter of outdir
    there = ~isempty(outdir) && exist(outdir, 'dir') == 7;
    full = ~isempty(regexp(folder, '^([A-Za-z]:|[\\/][\\/])', 'once'));
    similar = there && full && any(double(outdir) > 127) && ...
        ~strcmpi(ascii_letters(folder), ascii_letters(outdir));
    shown = folder;
    if ~isempty(outdir)
        shown = outdir;                     % with its own letters
    end
    if strcmp(os, 'windows') && (lost || similar)
        hint = sprintf(['elastix could not use the folder for its results (%s). elastix 4.9 ' ...
            'cannot use a folder whose path has letters outside the Windows ANSI code page ' ...
            '(StackGPS gives it full paths only for a \\\\server\\share or \\\\?\\ temporary ' ...
            'folder): set STACKGPS_TMPDIR to a folder without such letters, e.g. a local one, ' ...
            'or use elastix 5.3.1.'], shown);
    elseif ~strcmp(os, 'windows') && any(folder == ' ')
        hint = sprintf(['elastix could not use the folder for its results (%s). elastix 4.9 ' ...
            'cannot use a folder whose path has a space: set STACKGPS_TMPDIR to a folder ' ...
            'without spaces, or use elastix 5.3.1.'], shown);
    elseif there
        hint = sprintf(['elastix could not use the folder for its results (%s), although it ' ...
            'exists.'], shown);
        if strcmp(os, 'windows') && full && any(double(outdir) > 127)
            % a letter outside the code page may have become another letter of
            % it (e.g. the micro sign for the Greek mu), or two of them double
            % quotes that the command line drops: ascii_letters cannot see that
            hint = [hint ' elastix 4.9 may have got another letter, or none, for a letter of ' ...
                'its path that is not in the Windows ANSI code page (e.g. the micro sign for the ' ...
                'Greek mu, nothing for a pair of U+2033): then set STACKGPS_TMPDIR to a folder ' ...
                'without such letters, e.g. a local one, or use elastix 5.3.1.'];
        end
    elseif isempty(shown)
        hint = ['elastix found no folder for its results. StackGPS makes that folder before ' ...
            'it starts elastix: it may have been removed in the meantime.'];
    else
        hint = sprintf(['elastix found no folder for its results (%s). StackGPS makes that ' ...
            'folder before it starts elastix: it may have been removed in the meantime.'], shown);
    end
    return
end
if strcmp(os, 'windows') && ~isempty(regexp(txt, 'No CommandLine option', 'once')) && ...
        numel(outdir) > 1 && any(outdir(1) == '\/') && any(outdir(2) == '\/') && ...
        quote_letter(outdir)
    % elastix 4.9 got a broken command line: a letter of the folder, which
    % it gets by its full path, became a double quote (e.g. U+FF02, U+2033)
    hint = sprintf(['elastix did not get the command line that StackGPS gave it: the folder for ' ...
        'its results (%s) has a letter that Windows turns into a double quote for elastix 4.9 ' ...
        '(e.g. U+FF02 or U+2033; StackGPS gives it full paths only for a \\\\server\\share or ' ...
        '\\\\?\\ temporary folder): set STACKGPS_TMPDIR to a folder without such letters, e.g. ' ...
        'a local one, or use elastix 5.3.1.'], outdir);
    return
end
if strcmp(os, 'windows')
    if status == -1073741515 || status == 3221225781       % 0xC0000135
        hint = ['A DLL that elastix needs was not found: keep the DLLs of the elastix download ' ...
            'next to the program and install the Microsoft Visual C++ Redistributable (x64).'];
    elseif status == -1073741701 || status == 3221225595   % 0xC000007B
        hint = 'The program or one of its DLLs is for another processor type (e.g. 32-bit).';
    end
    return
end
% the loader: <program>: <library>: version `GLIBCXX_3.4.30' not found (required by ...)
[glibc, gx] = regexp(txt, ['([^:\r\n]+): version [`'']' ...
    '((?:GLIBC|GLIBCXX|CXXABI|GCC)_[0-9.]+)[`''] not found'], 'tokens', 'tokenExtents', 'once');
if ~isempty(glibc)
    glibc{1} = strtrim(glibc{1});
    glibc{3} = own_letters(out, glibc{1}, gx(1, :));    % for the hint
end
% <library>: version `GLIBC_PRIVATE' not found (required by <library>);
% <program>: symbol lookup error: <library>: undefined symbol: <name>,
% version GLIBC_PRIVATE; <program>: relocation error: <library>: symbol
% <name> version GLIBC_PRIVATE not defined in file <library> ...; or, at
% status 127, another error of the loader about GLIBC_PRIVATE, or a check
% of its own that failed (Inconsistency detected by ld.so: ...)
[mixed, mx] = regexp(txt, ['([^:\r\n]+): version [`'']GLIBC_PRIVATE[`''] not found ' ...
    '\(required by ([^)\r\n]+)\)'], 'tokens', 'tokenExtents', 'once');
named = {'', ''};                       % the libraries, for the hint
if ~isempty(mixed)
    mixed = strtrim(mixed);
    named = {own_letters(out, mixed{1}, mx(1, :)), own_letters(out, mixed{2}, mx(2, :))};
else
    [lib, lx] = regexp(txt, ['(?:symbol lookup|relocation) error: ([^:\r\n]+): ' ...
        '[^\r\n]*GLIBC_PRIVATE'], 'tokens', 'tokenExtents', 'once');
    if ~isempty(lib)
        mixed = {'', strtrim(lib{1})};
        named = {'', own_letters(out, mixed{2}, lx(1, :))};
    elseif status == 127 && ~isempty(strfind(txt, 'GLIBC_PRIVATE'))
        mixed = {'', ''};
    elseif status == 127 && ~isempty(regexp(txt, 'Inconsistency detected by ld\.so', 'once'))
        mixed = {'', '', 'ld.so'};
    end
end
if ~isempty(regexp(ltxt, 'exec format error|bad cpu type|cannot execute binary file', 'once')) || ...
        ~isempty(strfind(out, [char(127) 'ELF']))
    if strcmp(os, 'mac')
        hint = ['The program is built for another processor type. The macOS build of elastix ' ...
            '5.3.1 (elastix-5.3.1-macos.zip) is for Apple silicon only: on an Intel Mac use ' ...
            'elastix-5.2.0-mac.zip. On Apple silicon, an Intel build such as 5.2.0 needs ' ...
            'Rosetta 2 (softwareupdate --install-rosetta).'];
    else
        hint = ['The program is built for another processor type: use the elastix build for ' ...
            'this computer (uname -m shows its type; the elastix Linux downloads are x86_64).'];
    end
elseif status == 126
    hint = sprintf(['The program could not be started: make it executable with chmod +x %s (if ' ...
        'it is, its file system may be mounted noexec: move elastix to another one).'], ...
        shell_quote(exe));
    if strcmp(os, 'mac')
        hint = [hint ' Downloaded programs may also need: xattr -dr com.apple.quarantine <elastix folder>.'];
    end
elseif ~isempty(glibc)
    % the folders as txt has them (letters above 126 as '?'), to compare; if
    % glibc{3} has the letters of the library's path, also the folder itself
    % (with '?', /home/<e-acute>/lib and /home/<u-umlaut>/lib look alike)
    own = sg_library_dir(exe);              % the lib folder that sg_run puts first, or ''
    lettered = ~strcmp(glibc{3}, glibc{1});
    if ~isempty(regexp(glibc{1}, '^/(usr/)?lib', 'once'))
        hint = sprintf(['This elastix build needs %s, which %s of this Linux does not have: the ' ...
            'build needs a newer Linux (the 5.3.1 Linux build needs glibc 2.35, Ubuntu 22.04 or ' ...
            'newer). Use an older build (elastix-5.1.0-linux.zip, built on Ubuntu 20.04, or ' ...
            '4.9.0) or the elastix package of your distribution.'], glibc{2}, glibc{3});
    elseif ~isempty(own) && on_path(fileparts(glibc{1}), as_text(own)) && ...
            (~lettered || on_path(fileparts(glibc{3}), own))
        hint = sprintf(['This elastix needs %s, which %s does not have. That library is in the ' ...
            'lib folder next to the program, which StackGPS puts first on %s for it, but the ' ...
            'elastix downloads have no such library there: remove it from that folder, or use an ' ...
            'elastix build made for this Linux.'], glibc{2}, glibc{3}, libvar);
    elseif on_path(fileparts(glibc{1}), as_text(libpath)) && ...
            (~lettered || on_path(fileparts(glibc{3}), libpath))
        hint = sprintf(['This elastix needs %s, which %s does not have. That library is not the ' ...
            'one of the system: it was found through %s. Remove its folder (e.g. the lib folder ' ...
            'of a conda environment) from %s before starting MATLAB or Octave.'], ...
            glibc{2}, glibc{3}, libvar, libvar);
    else
        hint = sprintf(['This elastix needs %s, which %s does not have. That library is not the ' ...
            'one of the system (in /lib or /usr/lib), and its folder is not on %s: the loader ' ...
            'found it through its configuration (/etc/ld.so.conf, e.g. /usr/local/lib), an RPATH ' ...
            'or RUNPATH, or LD_PRELOAD. Update or remove that library, or use an elastix build or ' ...
            'package made for this Linux.'], glibc{2}, glibc{3}, libvar);
    end
elseif ~isempty(mixed)
    if ~isempty(mixed{1})
        lead = sprintf(['%s lacks GLIBC_PRIVATE, which %s needs: the two come from different ' ...
            'versions of the C library (glibc)'], named{1}, named{2});
    elseif ~isempty(mixed{2})
        other = 'the C library (libc.so.6) or the loader (ld.so) loaded with it';
        if ~isempty(regexp(mixed{2}, '(^|/)libc\.so', 'once'))
            other = 'the loader (ld.so) loaded with it';
        end
        lead = sprintf(['The loader reports a GLIBC_PRIVATE error for %s: it and %s come from ' ...
            'different versions of the C library (glibc)'], named{2}, other);
    elseif numel(mixed) > 2
        lead = ['The loader stopped at one of its own checks (Inconsistency detected by ld.so): ' ...
            'parts of two different versions of the C library (glibc) were probably loaded'];
    else
        lead = ['The loader reports a GLIBC_PRIVATE error: parts of two different versions of ' ...
            'the C library (glibc) were loaded'];
    end
    hint = sprintf(['%s. A copy of (parts of) glibc from another Linux was found through %s (or ' ...
        'the lib folder of elastix), LD_PRELOAD or an RPATH: remove that copy, or start MATLAB ' ...
        'or Octave without it on %s and LD_PRELOAD.'], lead, libvar, libvar);
elseif ~isempty(strfind(ltxt, 'shared librar')) || ~isempty(strfind(ltxt, 'library not loaded'))
    name = regexp(txt, '(shared libraries|Library not loaded): *([^:\s]+)', 'tokens', 'once');
    if isempty(name)
        name = '';
    else
        name = [' (' name{2} ')'];
    end
    hint = sprintf(['A library that the program needs was not found%s. The elastix downloads ' ...
        'keep it in the lib folder next to bin: keep the programs in bin, with lib next to ' ...
        'it (StackGPS then puts lib on %s), or install the missing library.'], name, libvar);
elseif status == 127
    hint = ['The program or one of its libraries could not be loaded. The libraries of the elastix ' ...
        'download belong in its lib folder, next to bin.'];
elseif strcmp(os, 'mac') && (status == 137 || status == 9)
    hint = ['macOS stopped the program: if it was downloaded, allow it with xattr -dr ' ...
        'com.apple.quarantine <elastix folder> (or System Settings > Privacy & Security).'];
end
end

function tf = on_path(d, p)
% whether the folder d is one of the folders of the search path p (a:b:c)
noslash = @(x) regexprep(x, '(?<=.)/+$', '');
parts = regexp(p, ':', 'split');
tf = ~isempty(d) && any(strcmp(noslash(d), cellfun(noslash, parts, 'UniformOutput', false)));
end

function t = as_text(s)
% s as ASCII text: each other character (in GNU Octave each byte above 126)
% and each control character other than tab and line ends becomes '?'
b = double(s);
b(b > 126 | (b < 32 & b ~= 9 & b ~= 10 & b ~= 13)) = 63;     % '?'
t = char(b);
end

function s = ascii_letters(p)
% the path p with \ for /, without \\?\ at its start or separators at its
% end, and only its ASCII characters other than '?': equal for outdir and
% the folder that elastix names unless a letter became an ASCII one there
p = strrep(p, '/', '\');
if strncmp(p, '\\?\', 4)
    p = p(5:end);
end
p = p(double(p) < 128 & p ~= '?');
s = regexprep(p, '\\+$', '');
end

function p = own_letters(out, p, ext)
% the path p, which txt has at ext, with its own letters from out where
% they are valid text (GNU Octave's regexp fails on bytes that are not
% valid UTF-8); else p as it is, with '?' for its letters above 126
q = strtrim(out(ext(1):ext(2)));
b = double(q);
c1 = b >= 128 & b <= 159;                   % U+0080 to U+009F (C1 controls)
if exist('OCTAVE_VERSION', 'builtin')
    c1 = [false, b(1:end - 1) == 194 & c1(2:end)];  % GNU Octave: their UTF-8, C2 80 to C2 9F
end
if ~strcmp(q, p) && ~any(b < 32 | b == 127 | c1)
    try
        regexp(q, '^', 'once');
        p = q;
    catch
    end
end
end

function tf = quote_letter(p)
% whether p has a letter that the best fit of a Windows ANSI code page turns
% into a double quote (measured for the code pages 874 and 1250 to 1258,
% none for 932, 936, 949 and 950: U+02BA, U+030E, U+201E, U+201F, U+2033,
% U+2036, U+301D, U+301E, U+FF02); GNU Octave: their UTF-8 bytes
u = [698 782 8222 8223 8243 8246 12317 12318 65282];
if exist('OCTAVE_VERSION', 'builtin')
    q = {char([202 186]), char([204 142]), char([226 128 158]), char([226 128 159]), ...
        char([226 128 179]), char([226 128 182]), char([227 128 157]), char([227 128 158]), ...
        char([239 188 130])};
else
    q = num2cell(char(u));
end
tf = false;
for k = 1:numel(q)
    tf = tf || ~isempty(strfind(p, q{k}));
end
end

function q = shell_quote(p)
% p in single quotes for a POSIX shell, as in a command to copy
q = ['''' strrep(p, '''', '''\''''') ''''];
end
