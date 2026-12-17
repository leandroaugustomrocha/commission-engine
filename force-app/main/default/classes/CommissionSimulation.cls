// Result of a commission simulation, returned to the LWC. Nothing is saved.
public class CommissionSimulation {
  @AuraEnabled
  public Boolean hasCommission;
  @AuraEnabled
  public Decimal amount;
  @AuraEnabled
  public Decimal rate;
  @AuraEnabled
  public Decimal minAmount;
  @AuraEnabled
  public Decimal maxAmount;
  @AuraEnabled
  public String message;
}
