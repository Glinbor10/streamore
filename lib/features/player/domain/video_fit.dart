/// How the video viewport is fitted to the screen.
enum VideoFitMode {
  /// Fill the screen and crop the edges when the aspect ratios differ.
  fill,

  /// Show the whole frame, with black bars when the aspect ratios differ.
  fit,
}
