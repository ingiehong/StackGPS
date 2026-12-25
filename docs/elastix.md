# elastix for StackGPS

[Back to the README](../README.md)

elastix is the open-source program that calculates the registration; transformix, which comes with it, applies the result to an image. StackGPS runs both itself. Versions 4.9.0 and 5.3.1 were tested; 5.3.1 was several times faster on the [demo data](tested.md) with elastix's default number of threads. Downloads: https://github.com/SuperElastix/elastix/releases

- Install it: [Windows](#windows), [Linux](#linux), [macOS](#macos)
- [How StackGPS finds elastix](#how-stackgps-finds-elastix)
- [Number of threads](#number-of-threads)
- [Temporary files](#temporary-files)
- [Folder names on Windows](#folder-names-on-windows)
- [The shell on Linux and macOS](#the-shell-on-linux-and-macos)

## Windows

1. Unzip `elastix-5.3.1-windows.zip` (x64), e.g. to `C:\elastix-5.3.1`. Keep elastix.exe, transformix.exe and their DLLs together.
2. If elastix does not start (missing DLL), install the Microsoft Visual C++ Redistributable (x64).

If the elastix folder or the temporary folder has unusual characters in its path, or a very long path, see [Folder names on Windows](#folder-names-on-windows).

## Linux

1. Unzip `elastix-5.3.1-ubuntu.zip`, e.g. to `~/elastix-5.3.1` (folders bin and lib).
2. If unzip lost the execute permission: `chmod +x ~/elastix-5.3.1/bin/elastix ~/elastix-5.3.1/bin/transformix`

**On an older Linux**, 5.3.1 stops with a GLIBC_2.35 or GLIBCXX error: it is built on Ubuntu 22.04 for x86_64 and needs glibc 2.35 or newer (Ubuntu 22.04 or newer). Then use one of these:

- `elastix-4.9.0-linux.tar.bz2` (it starts on Ubuntu 20.04)
- `elastix-5.1.0-linux.zip` (built on Ubuntu 20.04; not tested)
- the elastix package of your distribution (Debian, and Ubuntu 22.04 or newer; amd64; not tested)

**Libraries:**

- For an elastix folder as in the downloads (bin, and next to it a lib folder with the elastix ANN library), StackGPS puts the lib folder first on LD_LIBRARY_PATH when it starts elastix (4.9.0 needs this; 5.3.1 finds its lib folder itself). For an elastix installed with the system (e.g. /usr/bin/elastix) it does not add a folder.
- In MATLAB, StackGPS also leaves MATLAB's own library folders out of LD_LIBRARY_PATH for elastix: their libraries can be older than the ones elastix was built with.
- An older libstdc++ in a folder on LD_LIBRARY_PATH, e.g. that of an activated conda environment, also stops elastix with a GLIBCXX or CXXABI error (the error message of StackGPS says where that library is). Start MATLAB or Octave without that folder on LD_LIBRARY_PATH.

## macOS

Not tested: no Mac was available.

1. Unzip `elastix-5.3.1-macos.zip`, e.g. to `/Applications/elastix-5.3.1` (folders bin and lib). This build is for Apple silicon (arm64) only. On an Intel Mac use `elastix-5.2.0-mac.zip` (x86_64). There is no 4.9.0 build for macOS.
2. macOS may block downloaded programs that are not notarized. Remove the quarantine flag with `xattr -dr com.apple.quarantine /Applications/elastix-5.3.1`, or allow elastix under System Settings > Privacy & Security after a first attempt.
3. If unzip lost the execute permission: `chmod +x /Applications/elastix-5.3.1/bin/elastix /Applications/elastix-5.3.1/bin/transformix`

An Intel build on Apple silicon needs Rosetta 2: `softwareupdate --install-rosetta`

When the elastix folder has the folders bin and lib, StackGPS sets DYLD_LIBRARY_PATH to that lib folder in the command that starts elastix, for a build that needs it. According to Apple, macOS removes this variable when it starts a protected program such as /bin/sh, so a DYLD_LIBRARY_PATH set in MATLAB would not reach elastix.

## How StackGPS finds elastix

1. **STACKGPS_ELASTIX_PATH**, if this environment variable is set: the folder of elastix and transformix, or an elastix folder with a bin subfolder. In MATLAB, for example, `setenv('STACKGPS_ELASTIX_PATH', 'C:\elastix-5.3.1')`; put the line in startup.m to keep the setting. The path may start with `~` for your home folder (`~/elastix-5.3.1`). A relative folder is taken from the current folder (on Windows, a folder such as `D:elastix` only if D: is the drive of the current folder).
2. **The PATH** otherwise. Its absolute folders are searched in their order: on Windows for elastix.exe; on Linux and macOS, as in a shell, only for files that you may execute, except that a file that everyone may execute is taken even on a file system mounted noexec.

To use the PATH on Windows, add the elastix folder to PATH in System Properties -> Environment Variables and restart MATLAB; check with `elastix --version` at a command prompt. On Linux and macOS, add the bin folder of elastix (e.g. `$HOME/elastix-5.3.1/bin`), not the folder above it; MATLAB started from the desktop or Dock may not see the PATH of your shell. STACKGPS_ELASTIX_PATH works in every case.

## Number of threads

elastix uses all logical processors. `setenv('STACKGPS_ELASTIX_THREADS', '4')` runs it with -threads 4 (unset: elastix's default).

Results can differ slightly with the number of threads and between the Windows and Linux builds of elastix (for a 2D frame, even the best slice: up to 2 slices on the [demo data](tested.md)).

## Temporary files

The images for elastix, a copy of the parameter file and the results go to a new folder named `stackgps_<unique>` in tempdir, and are deleted afterwards.

- **Another place:** set STACKGPS_TMPDIR to a folder. It may also start with `~`.
- **Keep the files:** `setenv('STACKGPS_KEEP_TEMP', '1')` keeps them and prints where they are.
- **After an interruption:** if MATLAB is interrupted (Ctrl-C) or closed during a registration, such a folder can stay behind and elastix can go on running until it has finished. Delete the folder when elastix has stopped.
- **How elastix uses the folder:** it runs in that folder and gets the files there by their names (except with a `\\server\share` or `\\?\` folder [on Windows](#folder-names-on-windows)). So no library in the current folder of MATLAB can be loaded into elastix, and on Linux and macOS the path of the folder may have spaces, `%` and other special characters. (Earlier versions gave elastix full paths: a `%` spoiled the result images, and elastix 4.9.0 stopped at a space.)

## Folder names on Windows

Only two folders reach elastix: its own and the temporary folder. StackGPS writes the images and a copy of the parameter file into the temporary folder, so the names of the folders they come from do not matter here.

- **`%`, `!` or `"`** must not be in the path of either folder: StackGPS starts elastix through cmd.exe, which cannot be given such names. Move elastix (STACKGPS_ELASTIX_PATH or the PATH), or set STACKGPS_TMPDIR to another folder.
- **Long paths:** the path of tempdir or STACKGPS_TMPDIR may have at most 181 characters in MATLAB ([209 in GNU Octave](octave.md#folder-names-and-the-shell)), because Windows programs such as elastix cannot use paths of more than 259 characters. When it is longer, StackGPS stops with a message before it starts elastix.
- **Letters outside the Windows ANSI code page** (e.g. Korean letters on a Western European Windows) concern elastix 4.9.0, which cannot open files whose path has them. StackGPS gives it only the names of the files in its temporary folder, so both folders may have such letters (tested), except a `\\server\share` or `\\?\` temporary folder, whose files elastix gets by their full paths.
- **Letters that Windows turns into a double quote** for elastix (e.g. U+FF02, U+2033 or U+02BA) must not be in the path of the elastix 4.9.0 folder; 5.3.1 is not affected. elastix 4.9.0 then gets none or only some of its arguments, and the error says only that elastix wrote no TransformParameters.0.txt (or transformix no result image) or that an option is missing.
- **`\\server\share`** as STACKGPS_TMPDIR: cmd.exe cannot use such a folder as its current folder, so elastix runs in the current folder of MATLAB or Octave and gets the full paths of its files.
- **`\\?\`** as STACKGPS_TMPDIR: MATLAB can use it, and elastix then gets full paths too. GNU Octave [cannot use one with a drive letter](octave.md#folder-names-and-the-shell).

## The shell on Linux and macOS

MATLAB starts elastix through the shell named in MATLAB_SHELL, else in SHELL (your login shell), else /bin/sh. If your login shell is fish, csh or tcsh, start MATLAB with MATLAB_SHELL=/bin/sh, e.g. `env MATLAB_SHELL=/bin/sh matlab`.

The command lines were tested with sh (dash), bash and busybox sh, and the Linux tests ran in GNU Octave, which always uses /bin/sh. MATLAB on Linux and macOS, and so its use of SHELL (e.g. zsh, the login shell of macOS), was not tested.
