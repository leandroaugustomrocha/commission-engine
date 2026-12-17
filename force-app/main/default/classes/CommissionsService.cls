public with sharing class CommissionsService {
  public static void calculateForOpportunities(Set<Id> opportunityIds) {
    service().calculateForOpportunities(opportunityIds);
  }

  public static void reverseForOpportunities(Set<Id> opportunityIds) {
    service().reverseForOpportunities(opportunityIds);
  }

  public static CommissionSimulation simulate(
    Id sellerId,
    Decimal amount,
    Date closeDate
  ) {
    return service().simulate(sellerId, amount, closeDate);
  }

  private static ICommissionsService service() {
    return (ICommissionsService) Application.Service.newInstance(
      ICommissionsService.class
    );
  }

  public class CommissionsServiceException extends Exception {
  }
}
