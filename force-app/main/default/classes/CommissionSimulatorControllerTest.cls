@IsTest
private class CommissionSimulatorControllerTest {
  private static final Date CLOSE_DATE = Date.newInstance(2026, 6, 15);

  @IsTest
  static void simulate_validInput_delegatesWithCurrentUser() {
    // Arrange
    fflib_ApexMocks mocks = new fflib_ApexMocks();
    ICommissionsService serviceMock = (ICommissionsService) mocks.mock(
      ICommissionsService.class
    );
    CommissionSimulation expected = new CommissionSimulation();
    expected.hasCommission = true;
    expected.amount = 50;
    mocks.startStubbing();
    mocks.when(serviceMock.simulate(UserInfo.getUserId(), 1000, CLOSE_DATE))
      .thenReturn(expected);
    mocks.stopStubbing();
    Application.Service.setMock(ICommissionsService.class, serviceMock);

    // Act
    CommissionSimulation result = CommissionSimulatorController.simulate(
      1000,
      CLOSE_DATE
    );

    // Assert
    Assert.areEqual(
      expected,
      result,
      'Controller must return the service result'
    );
    ((ICommissionsService) mocks.verify(serviceMock, 1))
      .simulate(UserInfo.getUserId(), 1000, CLOSE_DATE);
  }

  @IsTest
  static void simulate_serviceThrows_rethrowsAuraHandledException() {
    // Arrange
    fflib_ApexMocks mocks = new fflib_ApexMocks();
    ICommissionsService serviceMock = (ICommissionsService) mocks.mock(
      ICommissionsService.class
    );
    mocks.startStubbing();
    mocks.when(serviceMock.simulate(UserInfo.getUserId(), 0, CLOSE_DATE))
      .thenThrow(
        new CommissionsService.CommissionsServiceException(
          'Informe um valor maior que zero.'
        )
      );
    mocks.stopStubbing();
    Application.Service.setMock(ICommissionsService.class, serviceMock);

    // Act
    AuraHandledException caught;
    try {
      CommissionSimulatorController.simulate(0, CLOSE_DATE);
    } catch (AuraHandledException e) {
      caught = e;
    }

    // Assert
    Assert.isNotNull(
      caught,
      'Service errors must reach the LWC as AuraHandledException'
    );
    Assert.areEqual(
      'Informe um valor maior que zero.',
      caught.getMessage(),
      'Message must be kept'
    );
  }
}
