# What StackGPS v1.4 was tested with

[Back to the README](../README.md)

StackGPS is written for MATLAB R2017a to R2026b and GNU Octave, on Windows, Linux and macOS, and runs elastix the same way on every system.

| | MATLAB R2026b | GNU Octave 11.3 |
| --- | --- | --- |
| Windows 11 | elastix 4.9.0 and 5.3.1; the GUI with 5.3.1 | elastix 4.9.0 and 5.3.1 |
| Ubuntu 22.04 (WSL 2) | not tested | elastix 4.9.0 and 5.3.1 |
| macOS | not tested | not tested |

- The tests used synthetic demo stacks (1° and 15° tilt), which are not in this repository.
- Also not tested: MATLAB releases before R2026b, and images from a microscope.
- Of these two elastix versions, only 4.9.0 starts on Ubuntu 20.04 ([elastix on Linux](elastix.md#linux)).

## Results

- **Windows 11:** the results equal those of the last code that still used [gerardus](gerardus.md) (December 2026).
- **Ubuntu 22.04:** when the TIFF files are read as 16-bit ([8-bit builds of Octave](octave.md#8-bit-builds-of-octave)), the 3D results equal those on Windows to about 1e-15. The 2D results differ by up to 2 slices and 1°, as they can with another number of threads.

## Toolboxes and Java

No toolboxes are needed. The Image Processing Toolbox is used when installed. TIF files are read without Java.

## The GUI in new MATLAB releases

The GUI is a GUIDE app. It runs in R2026b on Windows (tested: Open, Register in 3D and 2D, Movie, Save, Transform, Switch, error dialogs). The GUIDE editor was removed in R2025a: to change the layout, use an earlier release or the GUIDE to App Designer Migration Tool.
