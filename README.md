![StackGPS screenshot](GUI/StackGPS_screenshot.jpg)
# StackGPS v1.3 #
### Ingie Hong @ Johns Hopkins Medical Institute, 2017 ###

For the rigid registration of 2D or 3D image stacks and visualization of the results.
Particularly useful when trying to keep a microscopic sample in identical 
orientation across multiple days, as in *in vivo* two-photon imaging.
A reference image (either 2D or 3D z-stack) taken on the first day will allow 
accurate registration of subsequent day images, and guide the movement/rotation
required for alignment of the sample.

Sister hardware designs for rodent head fixation rigs are available: [Go^2-stages on Github](https://github.com/ingiehong/Gogo-stages)

**Installation**: 

0. Works on Windows 10/11, Matlab 2017-2023 and R2026b (the December 2026 changes were tested in R2026b). No toolboxes are needed: the Image Processing Toolbox is used when installed, and TIF files are read without Java. Installation should take less than 20 minutes.
1. Install elastix (https://github.com/SuperElastix/elastix/releases; 4.9.0 and 5.3.1 tested, 5.x is faster)
	(add elastix.exe folder to PATH in Windows System Properties -> Environment Variables panel, and check accessibility to elastix.exe and transformix.exe at command prompt; restart MATLAB afterwards)
2. Install elastix wrapper (https://github.com/rcasero/gerardus but please use fork https://github.com/ingiehong/gerardus.git for sustained compatibility)
	(add matlab/ElastixToolbox and matlab/FileFormatToolbox to MATLAB path. MATLAB without Java, such as R2026b, needs the fork's December 2026 ElastixToolbox and FileFormatToolbox fixes, with which elastix results are read without Java)
3. Install StackGPS (download and add folder and GUI subfolder to MATLAB path)
4. If you need Scanimage TIF support, download scim_openTif.m and parseHeader.m from the 3.8 release or make scanimage.util.opentif available from later versions (https://docs.scanimage.org/About/Download%2BScanImage.html).
5. For image file formats other than TIF, download OME BIO-FORMATS Matlab toolbox (https://www.openmicroscopy.org/bio-formats/) and add to MATLAB path.
	(Bio-Formats runs on Java. MATLAB R2026b and later do not include Java: install the "MATLAB Support for OpenJDK" add-on or another OpenJDK, e.g. Eclipse Temurin 21, and select it with jenv. bfmatlab 9 needs Java 11 or newer; with a MATLAB that runs Java 8, use bfmatlab 8.x. ImageJ and OME TIFF files need no Bio-Formats. With Java and bfmatlab, OME-TIFFs are read through Bio-Formats, which reads a file whose unit is not an OME unit symbol (e.g. um instead of µm) as a plain TIFF: then check the pixel size and channels that StackGPS reports, or read the file without bfmatlab on the path.)
6. The GUI is a GUIDE app. It runs in R2026b (tested), but the GUIDE editor was removed in R2025a: to change its layout, use an earlier release or the GUIDE to App Designer Migration Tool.
7. GNU Octave (11) runs the command-line functions, not the GUI. The image package is optional and does not change the registration (when it is loaded, highpassfilt2 and the comparison plots use its imgaussfilt and imshowpair); the statistics package is not needed. Octave reads the pixel size stored in ImageJ and OME TIFF files but cannot store one (save_tif warns and writes plain 8- or 16-bit pages, without pixel size, channels or frames). Its imread reads only unsigned 8- and 16-bit TIFF data correctly: 32- and 64-bit float, 32-bit integer and signed 16-bit TIFFs arrive as unsigned 16-bit values, and signed 8-bit TIFFs as unsigned 8-bit values (scaled, clipped or wrapped). With Java and bfmatlab, OME-TIFFs of these types are read correctly through Bio-Formats.

**Getting Started**:

0. Run stackGPS (without any arguments this function loads the GUI but it also can be used as the main command prompt function)
1. Set options including voxel size (um; read from ImageJ or OME metadata when the files store it: check it, as a wrong pixel size distorts the measured tilt. If only one file stores it, the boxes of the other image that were not typed get the same values at Register; if neither does, enter the pixel sizes of both images) and high-pass filtering
2. Load fixed image and moving image to register
3. Press register button to initiate registration (Results should be visible in GUI like above and in text in command line)
4. Physically apply resulting shift recommendations and acquire another moving image. Go to 2 and repeat registration.

- Alternative command-line workflow
1. Use demo_startGPS.m script to quickly start aligning images.
2. compare3D allows easy visualization of the 3D alignment.
3. When a reference image is already loaded, use the demo_continueGPS.m script to load just a moving image.
4. For batch registration of multiple moving images to one fixed image, start with the demo_stackGPS_batch.m script.
        
**App pseudocode**:

1. Open moving target image (2D or 3D Moving)
2. Open reference Z-stack (2D or 3D Fixed)
3. Run elastix (rigid registration mode) to either: 
  a.register 2D moving image on to each slice of the 2D or 3D fixed reference image.
  b.register 3D moving image to the 3D fixed reference image.
4. Check validity of registration and visualize registration.
5. Present parameters for adjustment of microscope/sample position.

**Later features to work on**:

1. Automatic positioning for Scanimage/Prariescan
2. Tilt adjustment (3D to 3D fitting) (done in v1.1)
3. Multi-resolution image adaptation (done in v1.1)
4. Plots for fit
5. Automatic image header reading - for dimension/channel/XYZ spacing information etc. (done in v1.3 through OME)
6. Option to use a subvolume of the reference image.
7. Support for multi-channel image registration (done in v1.2)
8. Create GUI (done in v1.3) 

**Updates**:

Unreleased (December 2026)
-Runs on MATLAB R2026b without toolboxes or Java (with the matching gerardus fixes) and in GNU Octave
-Float registration output: 16-bit values of 32768 and more no longer wrap
-Pixel size read from ImageJ and OME TIFF metadata; resolution vectors are [rows(Y) cols(X) slices(Z)]; if only one image has a pixel size, the other image gets it (in the GUI, only the boxes that were not typed)
-OME-TIFF read without Java; Bio-Formats planes located with getIndex; ScanImage frames per slice averaged
-Channel selection on dimension 5 ([1 2] and 0 work); batch mode repaired; apply_transformation for all channels
-2D->3D: best slice by normalized cross-correlation, with sub-slice depth
-Console reports the optical-axis tilt and the goniometer settings that remove it
-GUI: error messages; results cleared when the images or pixel sizes change; X/Y pixel-size boxes mapped to columns/rows
-3D parameters: anisotropic image pyramid (faster and more accurate on the demo data)

v1.3
-Added GUI
-Added image file compatibility through OME BIO-FORMATS

v1.2 
-Added batch registration mode
-Added demo scripts and more documentation.

v1.1
-Added 3D-to-3D registration
-Added save_tif.m for simple tif saving.
-Fixed bug with Elastix parameter file location
-Optimized Elastix parameters
