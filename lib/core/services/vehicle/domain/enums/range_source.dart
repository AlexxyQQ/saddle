enum RangeSource {
  cluster,
  fuelLog,
  clusterEconomy,
  profile;

  bool get isEstimated => this != RangeSource.cluster;

  bool outranks({required RangeSource other}) => index < other.index;
}
