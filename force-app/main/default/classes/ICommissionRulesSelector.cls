public interface ICommissionRulesSelector extends fflib_ISObjectSelector {
    List<Commission_Rule__c> selectByPlanIds(Set<Id> planIds);
}
