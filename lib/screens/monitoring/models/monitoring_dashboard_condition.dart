enum MonitoringDashboardCondition {
  noPlant,

  hasPlantsNoDiagnosis,

  singleDiagnosis,

  multipleDiagnosis,
}

MonitoringDashboardCondition resolveDashboardCondition(
  int plantCount,
  int examinationCount,
) {
  if (plantCount <= 0) {
    return MonitoringDashboardCondition.noPlant;
  }
  if (examinationCount <= 0) {
    return MonitoringDashboardCondition.hasPlantsNoDiagnosis;
  }
  if (examinationCount == 1) {
    return MonitoringDashboardCondition.singleDiagnosis;
  }
  return MonitoringDashboardCondition.multipleDiagnosis;
}
