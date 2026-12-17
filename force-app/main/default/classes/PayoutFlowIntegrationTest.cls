@IsTest
private class PayoutFlowIntegrationTest {
  @IsTest
  static void prepareApproveMarkPaid_periodEntriesOnly_allPaidWithCorrectTotal() {
    // Arrange
    Date startDate = Date.newInstance(2026, 7, 1);
    Date endDate = Date.newInstance(2026, 7, 31);
    Opportunity opp = new Opportunity(
      Name = 'Deal',
      StageName = 'Prospecting',
      CloseDate = startDate,
      Amount = 1000
    );
    insert opp;

    Commission__c first = entry(opp.Id, 100, startDate, null);
    Commission__c second = entry(opp.Id, 50, endDate, null);
    Commission__c outside = entry(opp.Id, 70, endDate.addDays(1), null);
    insert new List<Commission__c>{ first, second, outside };
    Commission__c reversal = entry(
      opp.Id,
      -50,
      Date.newInstance(2026, 7, 15),
      second.Id
    );
    insert reversal;

    Payout_Batch__c batch = new Payout_Batch__c(
      Status__c = 'Draft',
      Period_Start__c = startDate,
      Period_End__c = endDate
    );
    insert batch;

    // Act
    Test.startTest();
    PayoutService.prepare(batch.Id);
    Payout_Batch__c prepared = [
      SELECT Status__c, Total_Amount__c
      FROM Payout_Batch__c
      WHERE Id = :batch.Id
    ];
    PayoutService.approve(batch.Id);
    PayoutService.markPaid(batch.Id);
    Test.stopTest();

    // Assert
    Assert.areEqual(
      'Pending Approval',
      prepared.Status__c,
      'prepare moves the batch to Pending Approval'
    );
    Assert.areEqual(100, prepared.Total_Amount__c, '100 + 50 - 50');

    Payout_Batch__c paid = [
      SELECT Status__c, Total_Amount__c
      FROM Payout_Batch__c
      WHERE Id = :batch.Id
    ];
    Assert.areEqual('Paid', paid.Status__c, 'Batch status');
    Assert.areEqual(100, paid.Total_Amount__c, 'Total is kept');

    Map<Id, Commission__c> entries = new Map<Id, Commission__c>(
      [
        SELECT Id, Payout_Batch__c, Status__c
        FROM Commission__c
        WHERE Opportunity__c = :opp.Id
      ]
    );
    for (Id inPeriod : new List<Id>{ first.Id, second.Id, reversal.Id }) {
      Assert.areEqual(
        batch.Id,
        entries.get(inPeriod).Payout_Batch__c,
        'Period entries belong to the batch'
      );
      Assert.areEqual(
        'Paid',
        entries.get(inPeriod).Status__c,
        'Period entries are Paid'
      );
    }
    Assert.isNull(
      entries.get(outside.Id).Payout_Batch__c,
      'Entry after the period stays out of the batch'
    );
    Assert.areEqual(
      'Calculated',
      entries.get(outside.Id).Status__c,
      'Entry after the period is untouched'
    );
  }

  @IsTest
  static void approve_draftBatch_rejectedWithFriendlyMessage() {
    Payout_Batch__c batch = new Payout_Batch__c(
      Status__c = 'Draft',
      Period_Start__c = Date.newInstance(2026, 7, 1),
      Period_End__c = Date.newInstance(2026, 7, 31)
    );
    insert batch;

    String message;
    Test.startTest();
    try {
      PayoutService.approve(batch.Id);
    } catch (PayoutService.PayoutServiceException e) {
      message = e.getMessage();
    }
    Test.stopTest();

    Assert.isNotNull(message, 'Approving a Draft batch must fail');
    Assert.areEqual(
      'Draft',
      [SELECT Status__c FROM Payout_Batch__c WHERE Id = :batch.Id].Status__c,
      'Status unchanged'
    );
  }

  private static Commission__c entry(
    Id opportunityId,
    Decimal amount,
    Date entryDate,
    Id reversalOf
  ) {
    return new Commission__c(
      Opportunity__c = opportunityId,
      Seller__c = UserInfo.getUserId(),
      Type__c = reversalOf == null ? 'Commission' : 'Reversal',
      Reversal_Of__c = reversalOf,
      Amount__c = amount,
      Status__c = 'Calculated',
      Entry_Date__c = entryDate
    );
  }
}
