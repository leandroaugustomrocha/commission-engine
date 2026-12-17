@IsTest
private class CommissionsSelectorTest {
  @TestSetup
  static void setup() {
    Opportunity oppA = new Opportunity(
      Name = 'A',
      StageName = 'Prospecting',
      CloseDate = Date.today(),
      Amount = 1000
    );
    Opportunity oppB = new Opportunity(
      Name = 'B',
      StageName = 'Prospecting',
      CloseDate = Date.today(),
      Amount = 1000
    );
    insert new List<Opportunity>{ oppA, oppB };

    List<Commission__c> commissions = new List<Commission__c>();
    for (Integer i = 0; i < 200; i++) {
      commissions.add(commission(oppA.Id, 50));
    }
    commissions.add(commission(oppB.Id, 70));
    insert commissions;

    Commission__c reversal = commission(oppA.Id, -50);
    reversal.Type__c = 'Reversal';
    reversal.Reversal_Of__c = commissions[0].Id;
    insert reversal;
  }

  @IsTest
  static void selectByOpportunityIds_oppA_returnsOnlyOppAEntriesWithLedgerFields() {
    Id oppAId = [SELECT Id FROM Opportunity WHERE Name = 'A'].Id;

    Test.startTest();
    List<Commission__c> result = CommissionsSelector.newInstance()
      .selectByOpportunityIds(new Set<Id>{ oppAId });
    Test.stopTest();

    Assert.areEqual(
      201,
      result.size(),
      'Expected the 200 commissions and 1 reversal of opportunity A'
    );
    Integer reversals = 0;
    for (Commission__c c : result) {
      Assert.areEqual(
        oppAId,
        c.Opportunity__c,
        'Only opportunity A entries expected'
      );
      Assert.areEqual(
        UserInfo.getUserId(),
        c.Seller__c,
        'Seller__c should be queried'
      );
      Assert.isNotNull(c.Type__c, 'Type__c should be queried');
      if (c.Type__c == 'Reversal') {
        reversals++;
        Assert.isNotNull(c.Reversal_Of__c, 'Reversal_Of__c should be queried');
        Assert.areEqual(-50, c.Amount__c, 'Amount__c should be queried');
      }
    }
    Assert.areEqual(1, reversals, 'Exactly one reversal expected');
  }

  @IsTest
  static void selectUnbatchedCalculatedByPeriod_july_returnsOnlyCalculatedUnbatchedInPeriod() {
    // Setup entries have no Entry_Date__c, so they never fall in a period
    Id oppBId = [SELECT Id FROM Opportunity WHERE Name = 'B'].Id;
    Date startDate = Date.newInstance(2026, 7, 1);
    Date endDate = Date.newInstance(2026, 7, 31);
    Payout_Batch__c batch = new Payout_Batch__c(
      Status__c = 'Draft',
      Period_Start__c = startDate,
      Period_End__c = endDate
    );
    insert batch;

    List<Commission__c> expected = new List<Commission__c>();
    for (Integer i = 0; i < 200; i++) {
      // Spread over the whole period, both boundaries included
      expected.add(
        dated(oppBId, startDate.addDays(Math.mod(i, 31)), 'Calculated', null)
      );
    }
    List<Commission__c> excluded = new List<Commission__c>{
      dated(oppBId, startDate.addDays(-1), 'Calculated', null),
      dated(oppBId, endDate.addDays(1), 'Calculated', null),
      dated(oppBId, startDate, 'Approved', null),
      dated(oppBId, startDate, 'Calculated', batch.Id)
    };
    List<Commission__c> all = new List<Commission__c>(expected);
    all.addAll(excluded);
    insert all;

    Test.startTest();
    List<Commission__c> result = CommissionsSelector.newInstance()
      .selectUnbatchedCalculatedByPeriod(startDate, endDate);
    Test.stopTest();

    Assert.areEqual(
      new Map<Id, Commission__c>(expected).keySet(),
      new Map<Id, Commission__c>(result).keySet(),
      'Only Calculated, unbatched entries dated inside the period'
    );
    for (Commission__c c : result) {
      Assert.isNotNull(c.Entry_Date__c, 'Entry_Date__c should be queried');
      Assert.isNotNull(c.Amount__c, 'Amount__c should be queried');
    }
  }

  @IsTest
  static void selectByPayoutBatchIds_oneBatch_returnsOnlyItsEntries() {
    Id oppBId = [SELECT Id FROM Opportunity WHERE Name = 'B'].Id;
    Date startDate = Date.newInstance(2026, 7, 1);
    Payout_Batch__c batchX = new Payout_Batch__c(
      Status__c = 'Draft',
      Period_Start__c = startDate,
      Period_End__c = startDate
    );
    Payout_Batch__c batchY = new Payout_Batch__c(
      Status__c = 'Draft',
      Period_Start__c = startDate,
      Period_End__c = startDate
    );
    insert new List<Payout_Batch__c>{ batchX, batchY };

    List<Commission__c> inX = new List<Commission__c>();
    for (Integer i = 0; i < 200; i++) {
      inX.add(dated(oppBId, startDate, 'Calculated', batchX.Id));
    }
    List<Commission__c> all = new List<Commission__c>(inX);
    all.add(dated(oppBId, startDate, 'Calculated', batchY.Id));
    insert all;

    Test.startTest();
    List<Commission__c> result = CommissionsSelector.newInstance()
      .selectByPayoutBatchIds(new Set<Id>{ batchX.Id });
    Test.stopTest();

    Assert.areEqual(
      new Map<Id, Commission__c>(inX).keySet(),
      new Map<Id, Commission__c>(result).keySet(),
      'Only entries of batch X'
    );
    Assert.areEqual(
      batchX.Id,
      result[0].Payout_Batch__c,
      'Payout_Batch__c should be queried'
    );
  }

  private static Commission__c dated(
    Id opportunityId,
    Date entryDate,
    String status,
    Id batchId
  ) {
    Commission__c c = commission(opportunityId, 50);
    c.Entry_Date__c = entryDate;
    c.Status__c = status;
    c.Payout_Batch__c = batchId;
    return c;
  }

  private static Commission__c commission(Id opportunityId, Decimal amount) {
    return new Commission__c(
      Opportunity__c = opportunityId,
      Seller__c = UserInfo.getUserId(),
      Type__c = 'Commission',
      Amount__c = amount,
      Base_Amount__c = 1000,
      Rate__c = 5
    );
  }
}
