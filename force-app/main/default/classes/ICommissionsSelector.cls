public interface ICommissionsSelector extends fflib_ISObjectSelector {
  List<Commission__c> selectByOpportunityIds(Set<Id> opportunityIds);
  List<Commission__c> selectUnbatchedCalculatedByPeriod(
    Date startDate,
    Date endDate
  );
  List<Commission__c> selectByPayoutBatchIds(Set<Id> batchIds);
}
