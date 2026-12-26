enum MusicLayout {
  none,
  standard,
  timed;

  bool get supported => this != MusicLayout.none;
}
