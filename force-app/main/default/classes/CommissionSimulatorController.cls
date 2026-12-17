public with sharing class CommissionSimulatorController {
  // Not cacheable: the result depends on plans and rules that can change at any time
  @AuraEnabled
  public static CommissionSimulation simulate(Decimal amount, Date closeDate) {
    try {
      return CommissionsService.simulate(
        UserInfo.getUserId(),
        amount,
        closeDate
      );
    } catch (Exception e) {
      AuraHandledException auraError = new AuraHandledException(e.getMessage());
      auraError.setMessage(e.getMessage());
      throw auraError;
    }
  }
}
