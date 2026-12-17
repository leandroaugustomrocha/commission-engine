public interface ICommissionsSelector extends fflib_ISObjectSelector {
    List<Commission__c> selectByOpportunityIds(Set<Id> opportunityIds);
}
