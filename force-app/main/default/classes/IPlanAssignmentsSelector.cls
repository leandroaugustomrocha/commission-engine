public interface IPlanAssignmentsSelector extends fflib_ISObjectSelector {
    List<Plan_Assignment__c> selectBySellerIds(Set<Id> sellerIds);
}
