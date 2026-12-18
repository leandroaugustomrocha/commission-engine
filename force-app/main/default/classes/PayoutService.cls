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

  public static void export(Id batchId) {
    service().export(batchId);
  }

  public static PayoutBatchSummary getSummary(Id batchId) {
    return service().getSummary(batchId);
  }

  public static void runAction(Id batchId, String action) {
    service().runAction(batchId, action);
  }

  private static IPayoutService service() {
    return (IPayoutService) Application.Service.newInstance(
      IPayoutService.class
    );
  }

  public class PayoutServiceException extends Exception {
  }
}
