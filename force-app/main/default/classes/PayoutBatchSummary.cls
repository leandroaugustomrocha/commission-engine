// Payout batch state shown by the payoutBatchActions LWC. Nothing is saved.
public class PayoutBatchSummary {
  @AuraEnabled
  public String status;
  @AuraEnabled
  public Decimal totalAmount;
  @AuraEnabled
  public Integer commissionCount;
  @AuraEnabled
  public String nextAction;
}
