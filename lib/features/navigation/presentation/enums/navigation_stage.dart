enum NavigationStage {
  search,
  pick,
  preview,
  guiding;

  bool get showsMap => this != search;
}
