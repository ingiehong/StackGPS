![StackGPS screenshot](GUI/StackGPS_screenshot.jpg)
# StackGPS v1.4 #
### Ingie Hong @ Johns Hopkins Medical Institute, 2017 ###

For the rigid registration of 2D or 3D image stacks and visualization of the results.
Particularly useful when trying to keep a microscopic sample in identical 
orientation across multiple days, as in *in vivo* two-photon imaging.
A reference image (either 2D or 3D z-stack) taken on the first day will allow 
accurate registration of subsequent day images, and guide the movement/rotation
required for alignment of the sample.

Sister hardware designs for rodent head fixation rigs are available: [Go^2-stages on Github](https://github.com/ingiehong/Gogo-stages)

**Installation**: 

0. StackGPS is written for MATLAB R2017a to R2026b on Windows, Linux and macOS, and needs no toolboxes. In MATLAB, version 1.4 was tested only with R2026b on Windows 11 ([what was tested](docs/tested.md)). Installation should take less than 20 minutes.
1. Install elastix: download version 5.3.1 for your system (https://github.com/SuperElastix/elastix/releases) and unzip it, e.g. to `C:\elastix-5.3.1` ([details for Windows, Linux and macOS](docs/elastix.md); Intel Macs and Linux older than Ubuntu 22.04 need another version)
2. Install StackGPS (download and add folder and GUI subfolder to MATLAB path)
3. Tell StackGPS where elastix is, e.g. `setenv('STACKGPS_ELASTIX_PATH', 'C:\elastix-5.3.1')` in MATLAB (add this line to startup.m to keep the setting), or [use the PATH](docs/elastix.md#how-stackgps-finds-elastix)
4. Only for ScanImage TIF files, multi-file OME-TIFFs or formats other than TIF: add a reader ([image formats](docs/image-formats.md))

StackGPS also runs in [GNU Octave](docs/octave.md), without the GUI. The [gerardus](docs/gerardus.md) toolbox is no longer needed.

**Getting Started**:

0. Run stackGPS (without any arguments this function loads the GUI, in MATLAB only (GNU Octave stops with stackGPS:noGUI), but it also can be used as the main command prompt function: help stackGPS)
1. Set options including voxel size (um; read from ImageJ or OME metadata when the files store it: check it, as a wrong pixel size distorts the measured tilt. If only one file stores it, the boxes of the other image that were not typed get the same values at Register; if neither does, enter the pixel sizes of both images), the channels to register (Channel box: 1, [1 2], or 0 for all) and high-pass filtering (Open loads every channel; both settings apply at Register, and saved results are not filtered)
2. Load fixed image and moving image to register (acquire the moving stack with the pixel size, image size and number of slices of the reference: the shift is measured between the first voxels of the two stacks, so a stack of another extent centred on the same spot reports about half the difference in extent as a shift)
3. Press register button to initiate registration (Results should be visible in GUI like above and in text in command line: the shift in um and the Euler angles, or for a 2D frame the shift, angle and depth; the command window also gives the optical-axis tilt and the goniometer settings that remove it)
4. Turn the goniometers by the settings in the command window, not by the Euler angles of the GUI (dialling those leaves a tilt: about 1.5° for a 15° offset). The settings assume that the goniometer that rotates about image Y is mounted below the other and that the dials turn in the positive direction: check the direction of each goniometer once (turn it by +2°, register and compare). For another layout, give it in a struct, e.g. verbalize_tranformation(sg.transformation, struct('lower', 'x', 'sign_y', -1)) (help goniometer_settings). Then correct the shift, acquire another moving image, go to 2 and repeat registration until the tilt is below 1°; the in-plane rotation cannot be removed with the goniometers.

- Alternative command-line workflow
1. Use demo_startGPS.m script to quickly start aligning images. The demo scripts set pixel sizes (389/512 um in demo_startGPS.m and demo_continueGPS.m, 389/3/1024 um in demo_stackGPS_batch.m) that override those stored in the files: change them, or set moving_res and fixed_res to [] to read them.
2. compare3D allows easy visualization of the 3D alignment.
3. When a reference image is already loaded, use the demo_continueGPS.m script to load just a moving image.
4. For batch registration of multiple moving images to one fixed image, start with the demo_stackGPS_batch.m script; the registered stacks, the fixed stack and stackGPS_batch_log.csv go to a Registered folder next to the moving files.
5. apply_transformation resamples other files or channels with the transform t of a 3D registration.
        
**App pseudocode**:

1. Open moving target image (2D or 3D Moving)
2. Open reference Z-stack (2D or 3D Fixed)
3. Run elastix (rigid registration mode) to either: 
   - a. register 2D moving image on to each slice of the 2D or 3D fixed reference image, and pick the slice with the highest normalized cross-correlation.
   - b. register 3D moving image to the 3D fixed reference image.
4. Check validity of registration and visualize registration.
5. Present parameters for adjustment of microscope/sample position (shift, Euler angles, optical-axis tilt and goniometer settings).

**Later features to work on**:

1. Automatic positioning for Scanimage/Prariescan
2. Tilt adjustment (3D to 3D fitting) (done in v1.1; goniometer settings in v1.4)
3. Multi-resolution image adaptation (done in v1.1; anisotropic image pyramid in v1.4)
4. Plots for fit (2D: the NCC of each slice; 3D: not yet)
5. Automatic image header reading - for dimension/channel/XYZ spacing information etc. (done in v1.3 through OME; ImageJ and OME TIFF without Java in v1.4; not for ScanImage files)
6. Option to use a subvolume of the reference image.
7. Support for multi-channel image registration (done in v1.2; channel selection repaired in v1.4)
8. Create GUI (done in v1.3) 

**Updates**:

v1.4 (December 2026)
- Runs on MATLAB R2026b without toolboxes or Java (plain image views without the Image Processing Toolbox), and in GNU Octave 11 (command-line functions; the GUI needs MATLAB)
- No elastix wrapper toolbox (gerardus) needed: StackGPS runs elastix and transformix itself (private/sg_*.m), the same way on Windows, Linux and macOS, with the same results as through the gerardus fork; elastix is found through STACKGPS_ELASTIX_PATH or the PATH, STACKGPS_ELASTIX_THREADS sets its number of threads, STACKGPS_TMPDIR and STACKGPS_KEEP_TEMP its temporary folder
- elastix runs in a new temporary folder and gets its files by their names there: no library in the current folder of MATLAB can be loaded into elastix (the Linux build of 5.3.1 looks for libraries in its current folder; earlier versions of StackGPS were affected too), the temporary folder may have letters outside the Windows ANSI code page with elastix 4.9.0, and on Linux a % or, with 4.9.0, a space (on Windows still no %, ! or ")
- Errors of elastix give its exit status, the end of its log and a hint (missing DLL or library, build for another processor, Rosetta 2, no execute permission or a noexec file system, too old glibc, an older libstdc++ or parts of another glibc found through LD_LIBRARY_PATH, the lib folder of elastix, the loader's configuration, an RPATH or LD_PRELOAD, a result folder that is missing or that elastix 4.9.0 cannot use, a letter of a `\\server\share` or `\\?\` temporary folder that reaches elastix 4.9.0 as a double quote, macOS quarantine; in GNU Octave with verbose output, only the hints that need no output of elastix); on Windows, a temporary folder whose path is too long for elastix is reported before elastix starts
- Float registration output: 16-bit values of 32768 and more no longer wrap (and bright moving images are no longer divided by 3, which gave only multiples of 3); high-pass filtering no longer clips them
- 3D: anisotropic image pyramid for single-channel registration (faster and more accurate on the demo data); fit is the final metric of the finest level (it was that of the coarsest)
- 2D->3D: best slice by normalized cross-correlation, with sub-slice depth and the shift in um; the printed angle has the GUI's sign (it was printed with the opposite sign); warning for non-square pixels; Cancel keeps the best slice so far
- Pixel size read from ImageJ and OME TIFF metadata; resolution vectors are [rows(Y) cols(X) slices(Z)] (3 elements are enough); if only one image has a pixel size, the other image gets it (in the GUI, only the boxes that were not typed)
- TIFF reading keeps the class of the file (it was converted to uint16) and reads non-square images, ImageJ hyperstack channels, OME-TIFF without Java, Bio-Formats planes by getIndex, ScanImage files with several frames per slice (averaged) and frames at one z position without a time step (as a z-stack)
- save_tif writes calibrated ImageJ hyperstacks (pixel size, channels) and BigTIFF above 4 GB; save_tif(img) works again
- Channel selection on dimension 5 ([1 2] and 0 work); stackGPS returns the images unfiltered, the unfiltered moving image registered (single) and a 9th output, info (3D: tilt and rotation matrix; 2D: best slice, depth, NCC per slice); images given as arrays are high-pass filtered too; a failing plot only warns
- Batch mode repaired: registered stacks with the fixed image's pixel size, stackGPS_batch_log.csv and a summary table, in a Registered folder; apply_transformation resamples all channels of 3D results with target_channel 0, as the GUI's Transform does (`<name>_transformed.tif`, with the pixel size of the fixed image); demo_continueGPS asks for the fixed image when none is loaded
- Console reports the optical-axis tilt and the goniometer settings that remove it (goniometer_settings.m); visualize_tranformation no longer swaps X and Y
- GUI: Open loads every channel and lists the Bio-Formats file types; the Channel box (0 = all) and high-pass filtering apply at Register; error messages; results cleared when the images or pixel sizes change; X/Y pixel-size boxes mapped to columns/rows; 3D shift with 2 decimals, 2D shift and depth in um and the angle in degrees; Correct XYZ disabled (not implemented)
- GNU Octave: the file dialogs list .tif and .tiff files
- Tested on Windows 11 (MATLAB R2026b, GNU Octave 11.3) and Ubuntu 22.04 (GNU Octave 11.3): see [what was tested](docs/tested.md)

v1.3
- Added GUI
- Added image file compatibility through OME BIO-FORMATS

v1.2 
- Added batch registration mode
- Added demo scripts and more documentation.

v1.1
- Added 3D-to-3D registration
- Added save_tif.m for simple tif saving.
- Fixed bug with Elastix parameter file location
- Optimized Elastix parameters
