# gerardus

[Back to the README](../README.md)

StackGPS v1.4 does not need gerardus, or any other MATLAB wrapper toolbox for elastix: it runs the elastix and transformix programs itself.

- **Updating from an earlier version:** earlier versions used gerardus. It may stay on the MATLAB path; StackGPS does not use it. You still need elastix: a version 4.9.0 that is already on the PATH keeps working. To change to 5.3.1, set STACKGPS_ELASTIX_PATH ([how StackGPS finds elastix](elastix.md#how-stackgps-finds-elastix)); on the PATH, the first elastix found is used.
- **Results:** in the tests on Windows 11, v1.4 gave the same results as the last code that still used gerardus (December 2026, with the gerardus fork, a modified copy: https://github.com/ingiehong/gerardus); see [what was tested](tested.md). Results can differ from those of v1.3, because v1.4 also changes the registration itself: see the Updates in the [README](../README.md).
- **Using an earlier version of StackGPS:** follow the README of that version.
