public inherited sharing class CommissionsSelector extends fflib_SObjectSelector implements ICommissionsSelector {
  public static ICommissionsSelector newInstance() {
    return (ICommissionsSelector) Application.Selector.newInstance(
      Commission__c.SObjectType
    );
  }

  public override List<Schema.SObjectField> getSObjectFieldList() {
    return new List<Schema.SObjectField>{
      Commission__c.Id,
      Commission__c.Opportunity__c,
      Commission__c.Seller__c,
      Commission__c.OwnerId,
      Commission__c.Commission_Rule__c,
      Commission__c.Base_Amount__c,
      Commission__c.Rate__c,
      Commission__c.Amount__c,
      Commission__c.Status__c,
      Commission__c.Type__c,
      Commission__c.Reversal_Of__c,
      Commission__c.Entry_Date__c,
      Commission__c.Payout_Batch__c
    };
  }

  public override Schema.SObjectType getSObjectType() {
    return Commission__c.SObjectType;
  }

  public List<Commission__c> selectByOpportunityIds(Set<Id> opportunityIds) {
    return (List<Commission__c>) Database.query(
      newQueryFactory()
        .setCondition('Opportunity__c IN :opportunityIds')
        .toSOQL()
    );
  }

  // Calculated entries not yet in a batch whose accounting date falls in the period (inclusive)
  public List<Commission__c> selectUnbatchedCalculatedByPeriod(
    Date startDate,
    Date endDate
  ) {
    return (List<Commission__c>) Database.query(
      newQueryFactory()
        .setCondition(
          'Status__c = \'Calculated\' AND Payout_Batch__c = null' +
          ' AND Entry_Date__c >= :startDate AND Entry_Date__c <= :endDate'
        )
        .toSOQL()
    );
  }

  public List<Commission__c> selectByPayoutBatchIds(Set<Id> batchIds) {
    return (List<Commission__c>) Database.query(
      newQueryFactory().setCondition('Payout_Batch__c IN :batchIds').toSOQL()
    );
  }
}
