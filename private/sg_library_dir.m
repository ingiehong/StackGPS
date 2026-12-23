function lib = sg_library_dir(exe)
% SG_LIBRARY_DIR  The lib folder of an elastix download, or ''.
%
%   lib = sg_library_dir(exe) is <root>/lib when the program exe lies in
%   <root>/bin and <root>/lib holds the ANN library of elastix (a file
%   named *ANNlib*, e.g. libelx-ANNlib.so in 5.3.1, libANNlib-4.9.so.1 in
%   4.9.0), which is the layout of the elastix downloads for Linux and
%   macOS. Otherwise, e.g. for elastix.exe on Windows (DLLs next to it) or
%   for a system-wide installation (/usr/bin, /usr/local/bin,
%   /opt/homebrew/bin, ...), whose libraries the system finds itself,
%   lib is ''. sg_run puts lib first on LD_LIBRARY_PATH (macOS:
%   DYLD_LIBRARY_PATH) for the program: the Linux 4.9.0 build needs it
%   (the 5.3.1 build finds its lib folder itself, through its RUNPATH;
%   the macOS builds were not tested). A program found through a folder
%   written as <root>/bin/. or <root>/bin/ (e.g. on the PATH) counts as
%   one in <root>/bin.

lib = '';
while ~isempty(strfind(exe, '/./'))     %#ok<STREMP> (contains: not in GNU Octave)
    exe = strrep(exe, '/./', '/');
end
while ~isempty(strfind(exe, '//'))      %#ok<STREMP>
    exe = strrep(exe, '//', '/');
end
[bindir, name] = fileparts(exe);
[root, binname, binext] = fileparts(bindir);
if isempty(name) || ~strcmp(binname, 'bin') || ~isempty(binext)     % not bin.d
    return
end
system_roots = {'', '/', '/usr', '/usr/local', '/opt/homebrew', '/opt/local', ...
    '/home/linuxbrew/.linuxbrew'};
if any(strcmp(regexprep(root, '(?<=.)/+$', ''), system_roots))
    return
end
d = fullfile(root, 'lib');
if exist(d, 'dir') == 7 && ~isempty(dir(fullfile(d, '*ANNlib*')))
    lib = d;
end
