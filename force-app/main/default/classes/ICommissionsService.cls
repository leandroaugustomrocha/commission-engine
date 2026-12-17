public interface ICommissionsService {
  void calculateForOpportunities(Set<Id> opportunityIds);
  void reverseForOpportunities(Set<Id> opportunityIds);
  CommissionSimulation simulate(Id sellerId, Decimal amount, Date closeDate);
}
