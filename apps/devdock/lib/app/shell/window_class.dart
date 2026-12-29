/// Layout class for the available width, per docs/UI.md.
enum WindowClass {
  compact,
  medium,
  expanded;

  factory WindowClass.of(double width) => switch (width) {
    < 600 => compact,
    < 960 => medium,
    _ => expanded,
  };
}
