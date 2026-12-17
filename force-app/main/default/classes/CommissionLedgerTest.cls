@IsTest
private class CommissionLedgerTest {
  private static final Integer RECORD_COUNT = 200;
  private static final Id SELLER = fflib_IDGenerator.generate(User.SObjectType);
  private static final Date ENTRY_DATE = Date.newInstance(2026, 7, 31);
  private static final Id RULE = fflib_IDGenerator.generate(
    Commission_Rule__c.SObjectType
  );

  @IsTest
  static void ledger_activeCommissions_reportedAndReversed() {
    List<Commission__c> commissions = commissions(
      newOpportunityIds(RECORD_COUNT)
    );
    Set<Id> oppIds = opportunityIds(commissions);
    CommissionLedger ledger = new CommissionLedger(commissions);

    Assert.areEqual(
      oppIds,
      ledger.opportunitiesWithActiveCommission(),
      'Every opportunity has an active commission'
    );

    List<Commission__c> reversals = ledger.buildReversals(oppIds, ENTRY_DATE);
    Assert.areEqual(
      RECORD_COUNT,
      reversals.size(),
      'One reversal per active commission'
    );
    for (Integer i = 0; i < RECORD_COUNT; i++) {
      Commission__c original = commissions[i];
      Commission__c reversal = reversals[i];
      Assert.areEqual(original.Id, reversal.Reversal_Of__c, 'Reversal_Of__c');
      Assert.areEqual(
        original.Opportunity__c,
        reversal.Opportunity__c,
        'Opportunity__c'
      );
      Assert.areEqual(SELLER, reversal.Seller__c, 'Seller__c');
      Assert.areEqual(SELLER, reversal.OwnerId, 'OwnerId');
      Assert.areEqual(RULE, reversal.Commission_Rule__c, 'Commission_Rule__c');
      Assert.areEqual(5, reversal.Rate__c, 'Rate__c');
      Assert.areEqual(-1000, reversal.Base_Amount__c, 'Base_Amount__c');
      Assert.areEqual(-50, reversal.Amount__c, 'Amount__c');
      Assert.areEqual('Reversal', reversal.Type__c, 'Type__c');
      Assert.areEqual('Calculated', reversal.Status__c, 'Status__c');
      Assert.areEqual(
        ENTRY_DATE,
        reversal.Entry_Date__c,
        'Entry_Date__c is the date passed in'
      );
    }
  }

  @IsTest
  static void ledger_alreadyReversed_notActiveAndNoNewReversal() {
    List<Commission__c> entries = commissions(newOpportunityIds(RECORD_COUNT));
    entries.addAll(
      new CommissionLedger(entries)
        .buildReversals(opportunityIds(entries), ENTRY_DATE)
    );
    CommissionLedger ledger = new CommissionLedger(entries);

    Assert.isTrue(
      ledger.opportunitiesWithActiveCommission().isEmpty(),
      'Reversed commissions are not active'
    );
    Assert.isTrue(
      ledger.buildReversals(opportunityIds(entries), ENTRY_DATE).isEmpty(),
      'A reversed commission must not be reversed again'
    );
  }

  @IsTest
  static void ledger_opportunityWithoutCommission_nothing() {
    CommissionLedger ledger = new CommissionLedger(new List<Commission__c>());
    Set<Id> oppIds = newOpportunityIds(RECORD_COUNT);

    Assert.isTrue(
      ledger.opportunitiesWithActiveCommission().isEmpty(),
      'No commissions, no active opportunities'
    );
    Assert.isTrue(
      ledger.buildReversals(oppIds, ENTRY_DATE).isEmpty(),
      'No commissions, no reversals'
    );
  }

  @IsTest
  static void ledger_mixedOpportunities_onlyActiveOnesInRequestedSet() {
    // Quarter 1: active; quarter 2: reversed; quarter 3: active but not requested; quarter 4: no commission
    List<Id> oppIds = new List<Id>(newOpportunityIds(RECORD_COUNT));
    Integer quarter = RECORD_COUNT / 4;
    List<Commission__c> active = commissions(slice(oppIds, 0, quarter));
    List<Commission__c> reversed = commissions(
      slice(oppIds, quarter, 2 * quarter)
    );
    List<Commission__c> notRequested = commissions(
      slice(oppIds, 2 * quarter, 3 * quarter)
    );

    List<Commission__c> entries = new List<Commission__c>();
    entries.addAll(active);
    entries.addAll(reversed);
    entries.addAll(notRequested);
    entries.addAll(
      new CommissionLedger(reversed)
        .buildReversals(opportunityIds(reversed), ENTRY_DATE)
    );
    CommissionLedger ledger = new CommissionLedger(entries);

    Set<Id> expectedActive = opportunityIds(active);
    expectedActive.addAll(opportunityIds(notRequested));
    Assert.areEqual(
      expectedActive,
      ledger.opportunitiesWithActiveCommission(),
      'Active = quarters 1 and 3'
    );

    Set<Id> requested = new Set<Id>(oppIds);
    requested.removeAll(opportunityIds(notRequested));
    Set<Id> reversedOriginals = new Set<Id>();
    for (
      Commission__c reversal : ledger.buildReversals(requested, ENTRY_DATE)
    ) {
      reversedOriginals.add(reversal.Reversal_Of__c);
    }
    Assert.areEqual(
      new Map<Id, Commission__c>(active).keySet(),
      reversedOriginals,
      'Only active commissions of requested opportunities are reversed'
    );
  }

  private static List<Commission__c> commissions(Set<Id> oppIds) {
    List<Commission__c> records = new List<Commission__c>();
    for (Id oppId : oppIds) {
      records.add(
        new Commission__c(
          Id = fflib_IDGenerator.generate(Commission__c.SObjectType),
          Opportunity__c = oppId,
          Seller__c = SELLER,
          OwnerId = SELLER,
          Commission_Rule__c = RULE,
          Rate__c = 5,
          Base_Amount__c = 1000,
          Amount__c = 50,
          Type__c = 'Commission',
          Status__c = 'Paid'
        )
      );
    }
    return records;
  }

  private static Set<Id> newOpportunityIds(Integer count) {
    Set<Id> ids = new Set<Id>();
    for (Integer i = 0; i < count; i++) {
      ids.add(fflib_IDGenerator.generate(Opportunity.SObjectType));
    }
    return ids;
  }

  private static Set<Id> opportunityIds(List<Commission__c> records) {
    Set<Id> ids = new Set<Id>();
    for (Commission__c c : records) {
      ids.add(c.Opportunity__c);
    }
    return ids;
  }

  private static Set<Id> slice(
    List<Id> ids,
    Integer fromIndex,
    Integer toIndex
  ) {
    Set<Id> result = new Set<Id>();
    for (Integer i = fromIndex; i < toIndex; i++) {
      result.add(ids[i]);
    }
    return result;
  }
}
