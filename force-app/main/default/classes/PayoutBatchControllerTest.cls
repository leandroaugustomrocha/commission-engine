@IsTest
private class PayoutBatchControllerTest {
  private static fflib_ApexMocks mocks = new fflib_ApexMocks();
  private static IPayoutService serviceMock = (IPayoutService) mocks.mock(
    IPayoutService.class
  );
  private static Id batchId = fflib_IDGenerator.generate(
    Payout_Batch__c.SObjectType
  );

  @IsTest
  static void getSummary_validBatch_returnsServiceSummary() {
    // Arrange
    PayoutBatchSummary expected = new PayoutBatchSummary();
    expected.status = 'Draft';
    expected.nextAction = 'prepare';
    mocks.startStubbing();
    mocks.when(serviceMock.getSummary(batchId)).thenReturn(expected);
    mocks.stopStubbing();
    Application.Service.setMock(IPayoutService.class, serviceMock);

    // Act
    PayoutBatchSummary result = PayoutBatchController.getSummary(batchId);

    // Assert
    Assert.areEqual(
      expected,
      result,
      'Controller must return the service result'
    );
  }

  @IsTest
  static void getSummary_serviceThrows_rethrowsAuraHandledException() {
    // Arrange
    mocks.startStubbing();
    mocks.when(serviceMock.getSummary(batchId))
      .thenThrow(
        new PayoutService.PayoutServiceException(
          'Lote de pagamento não encontrado.'
        )
      );
    mocks.stopStubbing();
    Application.Service.setMock(IPayoutService.class, serviceMock);

    // Act
    AuraHandledException caught;
    try {
      PayoutBatchController.getSummary(batchId);
    } catch (AuraHandledException e) {
      caught = e;
    }

    // Assert
    Assert.areEqual(
      'Lote de pagamento não encontrado.',
      caught?.getMessage(),
      'Service message must reach the LWC'
    );
  }

  @IsTest
  static void runAction_validAction_delegatesToService() {
    // Arrange
    Application.Service.setMock(IPayoutService.class, serviceMock);

    // Act
    PayoutBatchController.runAction(batchId, 'approve');

    // Assert
    ((IPayoutService) mocks.verify(serviceMock, 1))
      .runAction(batchId, 'approve');
  }

  @IsTest
  static void runAction_serviceThrows_rethrowsAuraHandledException() {
    // Arrange
    mocks.startStubbing();
    ((IPayoutService) mocks.doThrowWhen(
        new PayoutService.PayoutServiceException('Ação desconhecida: x.'),
        serviceMock
      ))
      .runAction(batchId, 'x');
    mocks.stopStubbing();
    Application.Service.setMock(IPayoutService.class, serviceMock);

    // Act
    AuraHandledException caught;
    try {
      PayoutBatchController.runAction(batchId, 'x');
    } catch (AuraHandledException e) {
      caught = e;
    }

    // Assert
    Assert.areEqual(
      'Ação desconhecida: x.',
      caught?.getMessage(),
      'Service message must reach the LWC'
    );
  }
}
