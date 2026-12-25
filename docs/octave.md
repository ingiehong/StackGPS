# StackGPS in GNU Octave

[Back to the README](../README.md)

GNU Octave (11) runs the command-line functions of StackGPS, not the GUI. Octave 11.3 was tested on Windows 11 and Ubuntu 22.04 ([what was tested](tested.md)).

## Installation

1. Install elastix for your system: [elastix for StackGPS](elastix.md).
2. Download StackGPS and add its folder to the Octave path.
3. Tell StackGPS where elastix is, e.g. `setenv('STACKGPS_ELASTIX_PATH', 'C:\elastix-5.3.1')`. Put the line in `~/.octaverc` to keep the setting.
4. Check that Octave reads your 16-bit TIFF files as 16-bit: `class(imread('stack.tif'))` must be uint16 ([why](#8-bit-builds-of-octave)).

The image package is optional and does not change the registration (when it is loaded, highpassfilt2 and the comparison plots use its imgaussfilt and imshowpair). The statistics package is not needed.

`stackGPS` without any arguments opens the GUI, so in Octave it stops with stackGPS:noGUI. `help stackGPS` shows how to call it with images.

## 8-bit builds of Octave

Some Octave builds (e.g. Octave 11.3 from conda-forge on Linux) use a GraphicsMagick limited to 8 bits (Octave warns: your version of GraphicsMagick limits images to 8 bits per pixel). They read 16-bit TIFFs as 8-bit values and save_tif writes 8-bit pages, which changes the registration. If the check in step 4 gives uint8, use another Octave build, one whose GraphicsMagick was built with a quantum depth of 16 bits.

## Image files

- Octave reads the pixel size stored in ImageJ and OME TIFF files but cannot store one: save_tif warns and writes plain 8- or 16-bit pages, without pixel size, channels or frames.
- Octave's imread reads only unsigned 8- and 16-bit TIFF data correctly. 32- and 64-bit float, 32-bit integer and signed 16-bit TIFFs arrive as unsigned 16-bit values, and signed 8-bit TIFFs as unsigned 8-bit values (scaled, clipped or wrapped). With Java and bfmatlab, OME-TIFFs of these types are read correctly through Bio-Formats.
- [Bio-Formats](image-formats.md#other-formats-and-multi-file-ome-tiff-through-bio-formats) in Octave: install a 64-bit Java runtime (11 or newer for bfmatlab 9), set JAVA_HOME to its folder before you start Octave, and add the bfmatlab folder to the Octave path.
- TIFF files written by Octave store the file name they were saved under (e.g. a full path) in the TIFF tag DocumentName.

## Display, messages and exit

- Without a display (DISPLAY not set, e.g. over ssh), Octave exits at the first figure or waitbar of StackGPS (Can't open display).
- With verbose output (bVerbose of stackGPS), Octave does not pass the output of elastix on to StackGPS, so errors of elastix come with fewer hints. If elastix fails, run it again without verbose output.
- Octave 11.3 can crash when it exits after a waitbar was shown, after StackGPS has finished. On Linux that is exit status 139, a segmentation fault; on Windows exit code -1073741819, i.e. 0xC0000005, which Git Bash shows as 139.

## Folder names and the shell

- **Linux:** Octave handles only folder names in UTF-8, which current Linux systems use. If the elastix folder, the temporary folder, a folder on LD_LIBRARY_PATH or, when STACKGPS_ELASTIX_PATH is not set, any folder of the PATH has a name with other bytes (e.g. Latin-1), Octave stops with an invalid UTF-8 error.
- **Windows, long paths:** the path of tempdir or STACKGPS_TMPDIR may have at most 209 characters in Octave.
- **Windows, `\\?\`:** Octave cannot use a STACKGPS_TMPDIR that starts with `\\?\` and a drive letter (its fullfile turns `\\?\C:\` into `\\?C:\`, so the temporary folder cannot be made). Give it the folder without `\\?\`.
- **Linux and macOS:** Octave always starts elastix through /bin/sh.

Everything else about folders and temporary files is the same as in MATLAB: [elastix for StackGPS](elastix.md).
