public interface IOpportunitiesSelector extends fflib_ISObjectSelector {
    List<Opportunity> selectById(Set<Id> ids);
    List<Opportunity> selectWonById(Set<Id> ids);
}
