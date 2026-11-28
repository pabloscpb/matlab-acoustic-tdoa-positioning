2D Acoustic Positioning with Gold Codes and TDOA (MATLAB)

Estimates the 2D coordinates of a stereo microphone pair using acoustic Time Difference of Arrival (TDOA) and CDMA-style Gold spreading sequences:
- Spreading and pulse shaping: Generates 1023-chip GPS-like Gold codes oversampled by Nss samples/chip and shaped with a root-raised-cosine (RRC) filter.
- Baseband correlation and peak tracking: Downconverts stereo WAV recordings (left/right channels) to complex baseband, performs valid cross-correlation, matches periodic correlation peaks across receivers, and applies parabolic interpolation for sub-sample delay accuracy.
- 2D TDOA triangulation: Computes angles of arrival (AoA) from two known transmitter baselines and reconstructs receiver positions (R1, R2) with correlation and geometry plots.

Requirements:
- MATLAB (Signal Processing / Communications Toolbox for rcosdesign, with rectangular pulse fallback)
- Helper functions: genera_codigos_GPS.m and interpolacion_parabolica.m
- Stereo WAV recordings (grabacion1.wav, grabacion3.wav) sampled at 44.1 kHz
