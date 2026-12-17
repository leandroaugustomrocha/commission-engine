public with sharing class PayoutService {
  public static void prepare(Id batchId) {
    service().prepare(batchId);
  }

  public static void approve(Id batchId) {
    service().approve(batchId);
  }

  public static void markPaid(Id batchId) {
    service().markPaid(batchId);
  }

  private static IPayoutService service() {
    return (IPayoutService) Application.Service.newInstance(
      IPayoutService.class
    );
  }

  public class PayoutServiceException extends Exception {
  }
}
