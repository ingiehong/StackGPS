# Image formats

[Back to the README](../README.md)

TIF files, including ImageJ and OME TIFF, are read without Java and without Bio-Formats. These need a reader: ScanImage TIF files, OME-TIFFs that are split over several files, and all other formats.

## ScanImage TIF

Add ScanImage's own reader to the MATLAB path (https://docs.scanimage.org/About/Download%2BScanImage.html):

- for files of ScanImage 3.x: scim_openTif.m and parseHeader.m from the 3.8 release
- for files of ScanImage 2016 and later: scanimage.util.opentif from one of these later versions

Files of the versions in between (e.g. ScanImage 4) may not be recognized (not tested). They are then read as a plain TIF, every page as a slice of one channel: save one channel with one page per slice as a new TIF first.

StackGPS averages the frames of each slice (tested only with generated files). It does not read the pixel size of ScanImage files: enter it.

## Other formats and multi-file OME-TIFF, through Bio-Formats

Download the OME Bio-Formats MATLAB toolbox (bfmatlab, https://www.openmicroscopy.org/bio-formats/) and add it to the MATLAB path. Bio-Formats runs on Java:

- MATLAB R2026b and later do not include Java. Install the "MATLAB Support for OpenJDK" add-on or another OpenJDK, e.g. Eclipse Temurin 21, and select it with jenv.
- bfmatlab 9 needs Java 11 or newer. With a MATLAB that runs Java 8, use bfmatlab 8.x.

## OME-TIFF when Bio-Formats is installed

With Java and bfmatlab, OME-TIFFs are read through Bio-Formats, which reads a file whose unit is not an OME unit symbol (e.g. um instead of µm) as a plain TIFF. Then check the pixel size and channels that StackGPS reports, or read the file without bfmatlab on the path.
