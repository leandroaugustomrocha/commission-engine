public interface IOpportunities extends fflib_ISObjectDomain {
    Set<Id> getNewlyWonIds(Map<Id, SObject> existingRecords);
}
