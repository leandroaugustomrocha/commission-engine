public interface ICommissionsService {
    void calculateForOpportunities(Set<Id> opportunityIds);
    void reverseForOpportunities(Set<Id> opportunityIds);
}
