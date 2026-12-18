public with sharing class PayoutBatchController {
  @AuraEnabled(cacheable=true)
  public static PayoutBatchSummary getSummary(Id batchId) {
    try {
      return PayoutService.getSummary(batchId);
    } catch (Exception e) {
      throw auraError(e);
    }
  }

  @AuraEnabled
  public static void runAction(Id batchId, String action) {
    try {
      PayoutService.runAction(batchId, action);
    } catch (Exception e) {
      throw auraError(e);
    }
  }

  private static AuraHandledException auraError(Exception e) {
    AuraHandledException auraError = new AuraHandledException(e.getMessage());
    auraError.setMessage(e.getMessage());
    return auraError;
  }
}
