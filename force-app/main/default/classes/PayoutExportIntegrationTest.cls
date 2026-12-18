@IsTest
private class PayoutExportIntegrationTest {
  private class HttpbinMock implements HttpCalloutMock {
    public HttpResponse respond(HttpRequest request) {
      HttpResponse response = new HttpResponse();
      response.setStatusCode(200);
      // httpbin echoes the posted JSON under "json"
      response.setBody('{"json":' + request.getBody() + '}');
      return response;
    }
  }

  @IsTest
  static void export_paidBatchErpAccepts_batchExportedWithOneSuccessLog() {
    // Arrange: a Paid batch with two commissions, reached through the real flow
    Date startDate = Date.newInstance(2026, 12, 1);
    Opportunity opp = new Opportunity(
      Name = 'Deal',
      StageName = 'Prospecting',
      CloseDate = startDate,
      Amount = 1000
    );
    insert opp;
    insert new List<Commission__c>{ entry(opp.Id, 175), entry(opp.Id, 100) };
    Payout_Batch__c batch = new Payout_Batch__c(
      Status__c = 'Draft',
      Period_Start__c = startDate,
      Period_End__c = Date.newInstance(2026, 12, 31)
    );
    insert batch;
    PayoutService.prepare(batch.Id);
    PayoutService.approve(batch.Id);
    PayoutService.markPaid(batch.Id);
    Test.setMock(HttpCalloutMock.class, new HttpbinMock());

    // Act
    Test.startTest();
    PayoutService.export(batch.Id);
    Assert.areEqual(
      'Paid',
      [SELECT Status__c FROM Payout_Batch__c WHERE Id = :batch.Id].Status__c,
      'The click only queues the job'
    );
    Test.stopTest();

    // Assert
    Payout_Batch__c exported = [
      SELECT Name, Status__c, ERP_Reference__c
      FROM Payout_Batch__c
      WHERE Id = :batch.Id
    ];
    Assert.areEqual('Exported', exported.Status__c, 'Batch status');
    Assert.isTrue(
      exported.ERP_Reference__c.startsWith('HTTPBIN-'),
      'ERP reference is kept: ' + exported.ERP_Reference__c
    );
    List<Integration_Log__c> logs = [
      SELECT Success__c, Status_Code__c, Request_Body__c
      FROM Integration_Log__c
      WHERE Payout_Batch__c = :batch.Id
    ];
    Assert.areEqual(1, logs.size(), 'One log per call');
    Assert.isTrue(logs[0].Success__c, 'Success__c');
    Assert.areEqual(200, logs[0].Status_Code__c, 'Status_Code__c');
    Map<String, Object> sent = (Map<String, Object>) JSON.deserializeUntyped(
      logs[0].Request_Body__c
    );
    Assert.areEqual(exported.Name, sent.get('batch'), 'Batch name sent');
    Assert.areEqual(275, (Decimal) sent.get('total'), 'Total sent');
  }

  private static Commission__c entry(Id opportunityId, Decimal amount) {
    return new Commission__c(
      Opportunity__c = opportunityId,
      Seller__c = UserInfo.getUserId(),
      Type__c = 'Commission',
      Amount__c = amount,
      Status__c = 'Calculated',
      Entry_Date__c = Date.newInstance(2026, 12, 15)
    );
  }
}
