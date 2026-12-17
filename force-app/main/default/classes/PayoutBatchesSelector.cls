public inherited sharing class PayoutBatchesSelector extends fflib_SObjectSelector implements IPayoutBatchesSelector {
  public static IPayoutBatchesSelector newInstance() {
    return (IPayoutBatchesSelector) Application.Selector.newInstance(
      Payout_Batch__c.SObjectType
    );
  }

  public override List<Schema.SObjectField> getSObjectFieldList() {
    return new List<Schema.SObjectField>{
      Payout_Batch__c.Id,
      Payout_Batch__c.Name,
      Payout_Batch__c.Period_Start__c,
      Payout_Batch__c.Period_End__c,
      Payout_Batch__c.Status__c,
      Payout_Batch__c.Total_Amount__c
    };
  }

  public override Schema.SObjectType getSObjectType() {
    return Payout_Batch__c.SObjectType;
  }

  public List<Payout_Batch__c> selectById(Set<Id> ids) {
    return (List<Payout_Batch__c>) selectSObjectsById(ids);
  }
}
