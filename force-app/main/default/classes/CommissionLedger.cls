// Append-only view over the commission entries of some opportunities. No SOQL, no DML.
public inherited sharing class CommissionLedger {
  private final List<Commission__c> activeCommissions = new List<Commission__c>();

  public CommissionLedger(List<Commission__c> existingCommissions) {
    Set<Id> reversedIds = new Set<Id>();
    for (Commission__c entry : existingCommissions) {
      if (entry.Type__c == Commissions.TYPE_REVERSAL) {
        reversedIds.add(entry.Reversal_Of__c);
      }
    }
    for (Commission__c entry : existingCommissions) {
      if (
        entry.Type__c == Commissions.TYPE_COMMISSION &&
        !reversedIds.contains(entry.Id)
      ) {
        activeCommissions.add(entry);
      }
    }
  }

  public Set<Id> opportunitiesWithActiveCommission() {
    Set<Id> ids = new Set<Id>();
    for (Commission__c commission : activeCommissions) {
      ids.add(commission.Opportunity__c);
    }
    return ids;
  }

  // entryDate is a parameter so callers (and tests) decide the accounting date
  public List<Commission__c> buildReversals(
    Set<Id> opportunityIds,
    Date entryDate
  ) {
    List<Commission__c> reversals = new List<Commission__c>();
    for (Commission__c original : activeCommissions) {
      if (!opportunityIds.contains(original.Opportunity__c)) {
        continue;
      }
      reversals.add(
        new Commission__c(
          Opportunity__c = original.Opportunity__c,
          Seller__c = original.Seller__c,
          OwnerId = original.OwnerId,
          Commission_Rule__c = original.Commission_Rule__c,
          Rate__c = original.Rate__c,
          Base_Amount__c = original.Base_Amount__c == null
            ? null
            : -original.Base_Amount__c,
          Amount__c = -original.Amount__c,
          Type__c = 'Reversal',
          Entry_Date__c = entryDate,
          Status__c = 'Calculated',
          Reversal_Of__c = original.Id
        )
      );
    }
    return reversals;
  }
}
