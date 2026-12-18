@IsTest
private class PayoutExportJobTest {
  private static fflib_ApexMocks mocks = new fflib_ApexMocks();
  private static fflib_ISObjectUnitOfWork uowMock = (fflib_ISObjectUnitOfWork) mocks.mock(
    fflib_ISObjectUnitOfWork.class
  );
  private static IPayoutBatchesSelector batchSelectorMock = (IPayoutBatchesSelector) mocks.mock(
    IPayoutBatchesSelector.class
  );
  private static ICommissionsSelector commissionSelectorMock = (ICommissionsSelector) mocks.mock(
    ICommissionsSelector.class
  );
  private static IErpPayoutClient clientMock = (IErpPayoutClient) mocks.mock(
    IErpPayoutClient.class
  );

  private static Id batchId = fflib_IDGenerator.generate(
    Payout_Batch__c.SObjectType
  );

  @IsTest
  static void execute_erpAccepts_logsSuccessAndExportsBatch() {
    // Arrange
    Payout_Batch__c batch = batch(PayoutBatches.STATUS_PAID);
    List<Commission__c> entries = entries(200);
    stub(batch, entries, response(200, true, 'ERP-1'));
    String expectedBody = PayoutExportPayload.build(batch, entries);

    // Act
    new PayoutExportJob(batchId).execute(null);

    // Assert
    ((IErpPayoutClient) mocks.verify(clientMock, 1)).send(expectedBody);
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1))
      .registerNew(
        fflib_Match.sObjectWith(
          new Map<SObjectField, Object>{
            Integration_Log__c.Payout_Batch__c => batchId,
            Integration_Log__c.Endpoint__c => 'callout:ERP_API/post',
            Integration_Log__c.Request_Body__c => expectedBody,
            Integration_Log__c.Response_Body__c => 'ok',
            Integration_Log__c.Status_Code__c => 200,
            Integration_Log__c.Success__c => true
          }
        )
      );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1))
      .registerDirty(
        fflib_Match.sObjectWith(
          new Map<SObjectField, Object>{
            Payout_Batch__c.Id => batchId,
            Payout_Batch__c.Status__c => 'Exported',
            Payout_Batch__c.ERP_Reference__c => 'ERP-1'
          }
        )
      );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
  }

  @IsTest
  static void execute_erpFails_logsFailureAndKeepsBatchPaid() {
    // Arrange
    stub(
      batch(PayoutBatches.STATUS_PAID),
      entries(3),
      response(500, false, null)
    );

    // Act
    new PayoutExportJob(batchId).execute(null);

    // Assert
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1))
      .registerNew(
        fflib_Match.sObjectWith(
          new Map<SObjectField, Object>{
            Integration_Log__c.Payout_Batch__c => batchId,
            Integration_Log__c.Status_Code__c => 500,
            Integration_Log__c.Success__c => false
          }
        )
      );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .registerDirty(fflib_Match.anySObject());
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
  }

  @IsTest
  static void execute_batchNoLongerPaid_sendsNothing() {
    // Arrange: a second job for a batch the first job already exported
    stub(
      batch(PayoutBatches.STATUS_EXPORTED),
      entries(3),
      response(200, true, 'ERP-1')
    );

    // Act
    new PayoutExportJob(batchId).execute(null);

    // Assert
    ((IErpPayoutClient) mocks.verify(clientMock, mocks.never()))
      .send(fflib_Match.anyString());
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .commitWork();
  }

  private static void stub(
    Payout_Batch__c batch,
    List<Commission__c> entries,
    ErpResponse erpResponse
  ) {
    mocks.startStubbing();
    mocks.when(batchSelectorMock.sObjectType())
      .thenReturn(Payout_Batch__c.SObjectType);
    mocks.when(commissionSelectorMock.sObjectType())
      .thenReturn(Commission__c.SObjectType);
    mocks.when(batchSelectorMock.selectById(new Set<Id>{ batchId }))
      .thenReturn(new List<Payout_Batch__c>{ batch });
    mocks.when(
        commissionSelectorMock.selectByPayoutBatchIds(new Set<Id>{ batchId })
      )
      .thenReturn(entries);
    mocks.when(clientMock.send(fflib_Match.anyString()))
      .thenReturn(erpResponse);
    mocks.stopStubbing();

    Application.UnitOfWork.setMock(uowMock);
    Application.Selector.setMock(batchSelectorMock);
    Application.Selector.setMock(commissionSelectorMock);
    Application.Service.setMock(IErpPayoutClient.class, clientMock);
  }

  private static Payout_Batch__c batch(String status) {
    return (Payout_Batch__c) fflib_ApexMocksUtils.setReadOnlyFields(
      new Payout_Batch__c(
        Id = batchId,
        Status__c = status,
        Period_Start__c = Date.newInstance(2026, 12, 1),
        Period_End__c = Date.newInstance(2026, 12, 31)
      ),
      Payout_Batch__c.class,
      new Map<SObjectField, Object>{ Payout_Batch__c.Name => 'PAY-0004' }
    );
  }

  private static List<Commission__c> entries(Integer count) {
    List<Commission__c> entries = new List<Commission__c>();
    for (Integer i = 0; i < count; i++) {
      entries.add(
        new Commission__c(
          Id = fflib_IDGenerator.generate(Commission__c.SObjectType),
          Seller__c = UserInfo.getUserId(),
          Amount__c = 10,
          Payout_Batch__c = batchId
        )
      );
    }
    return entries;
  }

  private static ErpResponse response(
    Integer statusCode,
    Boolean success,
    String reference
  ) {
    ErpResponse response = new ErpResponse();
    response.statusCode = statusCode;
    response.success = success;
    response.reference = reference;
    response.body = success ? 'ok' : 'error';
    return response;
  }
}
