@IsTest
private class PayoutBatchesSelectorTest {
  @IsTest
  static void selectById_oneOfTwo_returnsItWithAllFields() {
    Date startDate = Date.newInstance(2026, 7, 1);
    Date endDate = Date.newInstance(2026, 7, 31);
    Payout_Batch__c wanted = new Payout_Batch__c(
      Status__c = 'Draft',
      Period_Start__c = startDate,
      Period_End__c = endDate,
      Total_Amount__c = 123.45
    );
    Payout_Batch__c other = new Payout_Batch__c(
      Status__c = 'Draft',
      Period_Start__c = startDate,
      Period_End__c = endDate
    );
    insert new List<Payout_Batch__c>{ wanted, other };

    Test.startTest();
    List<Payout_Batch__c> result = PayoutBatchesSelector.newInstance()
      .selectById(new Set<Id>{ wanted.Id });
    Test.stopTest();

    Assert.areEqual(1, result.size(), 'Only the requested batch');
    Payout_Batch__c batch = result[0];
    Assert.areEqual(wanted.Id, batch.Id, 'Id');
    Assert.isTrue(
      batch.Name.startsWith('PAY-'),
      'Name should be queried (auto number)'
    );
    Assert.areEqual(startDate, batch.Period_Start__c, 'Period_Start__c');
    Assert.areEqual(endDate, batch.Period_End__c, 'Period_End__c');
    Assert.areEqual('Draft', batch.Status__c, 'Status__c');
    Assert.areEqual(123.45, batch.Total_Amount__c, 'Total_Amount__c');
  }
}
