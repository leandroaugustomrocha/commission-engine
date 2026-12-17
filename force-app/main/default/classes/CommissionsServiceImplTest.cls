@IsTest
private class CommissionsServiceImplTest {
  private static final Date CLOSE_DATE = Date.newInstance(2026, 6, 15);

  private static fflib_ApexMocks mocks = new fflib_ApexMocks();
  private static fflib_ISObjectUnitOfWork uowMock = (fflib_ISObjectUnitOfWork) mocks.mock(
    fflib_ISObjectUnitOfWork.class
  );
  private static IOpportunitiesSelector oppSelectorMock = (IOpportunitiesSelector) mocks.mock(
    IOpportunitiesSelector.class
  );
  private static IPlanAssignmentsSelector assignmentSelectorMock = (IPlanAssignmentsSelector) mocks.mock(
    IPlanAssignmentsSelector.class
  );
  private static ICommissionRulesSelector ruleSelectorMock = (ICommissionRulesSelector) mocks.mock(
    ICommissionRulesSelector.class
  );
  private static ICommissionsSelector commissionSelectorMock = (ICommissionsSelector) mocks.mock(
    ICommissionsSelector.class
  );

  private static Id sellerId = fflib_IDGenerator.generate(User.SObjectType);
  private static Id planId = fflib_IDGenerator.generate(
    Commission_Plan__c.SObjectType
  );

  // ---------- calculateForOpportunities ----------

  @IsTest
  static void calculateForOpportunities_wonInBand_registersCalculatedCommission() {
    // Arrange
    List<Opportunity> opps = buildOpportunities(1);
    stub(
      opps,
      new List<Commission__c>(),
      inBandAssignments(),
      new Set<Id>{ planId },
      inBandRules()
    );

    // Act
    CommissionsService.calculateForOpportunities(idsOf(opps));

    // Assert
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1))
      .registerNew(
        fflib_Match.sObjectWith(
          new Map<SObjectField, Object>{
            Commission__c.Opportunity__c => opps[0].Id,
            Commission__c.Seller__c => sellerId,
            Commission__c.Amount__c => 50.00,
            Commission__c.Type__c => 'Commission',
            Commission__c.Status__c => 'Calculated'
          }
        )
      );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
  }

  @IsTest
  static void calculateForOpportunities_sellerWithoutAssignment_registersNothing() {
    // Arrange
    List<Opportunity> opps = buildOpportunities(1);
    stub(
      opps,
      new List<Commission__c>(),
      new List<Plan_Assignment__c>(),
      new Set<Id>(),
      new List<Commission_Rule__c>()
    );

    // Act
    CommissionsService.calculateForOpportunities(idsOf(opps));

    // Assert
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .registerNew(fflib_Match.anySObject());
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
  }

  @IsTest
  static void calculateForOpportunities_emptySet_queriesNothing() {
    // Arrange
    stub(
      new List<Opportunity>(),
      new List<Commission__c>(),
      new List<Plan_Assignment__c>(),
      new Set<Id>(),
      new List<Commission_Rule__c>()
    );

    // Act
    CommissionsService.calculateForOpportunities(new Set<Id>());

    // Assert
    ((IOpportunitiesSelector) mocks.verify(oppSelectorMock, mocks.never()))
      .selectWonById((Set<Id>) fflib_Match.anyObject());
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .commitWork();
  }

  @IsTest
  static void calculateForOpportunities_bulkInBand_registersOnePerOpportunity() {
    // Arrange
    List<Opportunity> opps = buildOpportunities(200);
    stub(
      opps,
      new List<Commission__c>(),
      inBandAssignments(),
      new Set<Id>{ planId },
      inBandRules()
    );

    // Act
    CommissionsService.calculateForOpportunities(idsOf(opps));

    // Assert
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 200))
      .registerNew(fflib_Match.anySObject());
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
  }

  @IsTest
  static void calculateForOpportunities_activeCommissionExists_registersNothing() {
    // Arrange
    List<Opportunity> opps = buildOpportunities(1);
    Commission__c active = commission(opps[0].Id);
    stub(
      opps,
      new List<Commission__c>{ active },
      inBandAssignments(),
      new Set<Id>{ planId },
      inBandRules()
    );

    // Act
    CommissionsService.calculateForOpportunities(idsOf(opps));

    // Assert
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .registerNew(fflib_Match.anySObject());
    ((IOpportunitiesSelector) mocks.verify(oppSelectorMock, mocks.never()))
      .selectWonById((Set<Id>) fflib_Match.anyObject());
  }

  @IsTest
  static void calculateForOpportunities_previousCommissionReversed_registersNewCommission() {
    // Arrange: won, reopened (reversed), won again
    List<Opportunity> opps = buildOpportunities(1);
    Commission__c original = commission(opps[0].Id);
    stub(
      opps,
      new List<Commission__c>{ original, reversalOf(original) },
      inBandAssignments(),
      new Set<Id>{ planId },
      inBandRules()
    );

    // Act
    CommissionsService.calculateForOpportunities(idsOf(opps));

    // Assert
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1))
      .registerNew(
        fflib_Match.sObjectWith(
          new Map<SObjectField, Object>{
            Commission__c.Opportunity__c => opps[0].Id,
            Commission__c.Amount__c => 50.00,
            Commission__c.Type__c => 'Commission'
          }
        )
      );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
  }

  // ---------- reverseForOpportunities ----------

  @IsTest
  static void reverseForOpportunities_activeCommission_registersNegativeReversal() {
    // Arrange
    List<Opportunity> opps = buildOpportunities(1);
    Commission__c active = commission(opps[0].Id);
    stub(
      opps,
      new List<Commission__c>{ active },
      inBandAssignments(),
      new Set<Id>{ planId },
      inBandRules()
    );

    // Act
    CommissionsService.reverseForOpportunities(idsOf(opps));

    // Assert
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1))
      .registerNew(
        fflib_Match.sObjectWith(
          new Map<SObjectField, Object>{
            Commission__c.Opportunity__c => opps[0].Id,
            Commission__c.Amount__c => -50.00,
            Commission__c.Type__c => 'Reversal',
            Commission__c.Entry_Date__c => Date.today(),
            Commission__c.Reversal_Of__c => active.Id
          }
        )
      );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
  }

  @IsTest
  static void reverseForOpportunities_alreadyReversed_registersNothing() {
    // Arrange
    List<Opportunity> opps = buildOpportunities(1);
    Commission__c original = commission(opps[0].Id);
    stub(
      opps,
      new List<Commission__c>{ original, reversalOf(original) },
      inBandAssignments(),
      new Set<Id>{ planId },
      inBandRules()
    );

    // Act
    CommissionsService.reverseForOpportunities(idsOf(opps));

    // Assert
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .registerNew(fflib_Match.anySObject());
  }

  @IsTest
  static void reverseForOpportunities_emptySet_queriesNothing() {
    // Arrange
    stub(
      new List<Opportunity>(),
      new List<Commission__c>(),
      new List<Plan_Assignment__c>(),
      new Set<Id>(),
      new List<Commission_Rule__c>()
    );

    // Act
    CommissionsService.reverseForOpportunities(new Set<Id>());

    // Assert
    ((ICommissionsSelector) mocks.verify(commissionSelectorMock, mocks.never()))
      .selectByOpportunityIds((Set<Id>) fflib_Match.anyObject());
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .commitWork();
  }

  // ---------- simulate ----------

  @IsTest
  static void simulate_amountInBand_returnsCommissionAndBandWithoutSaving() {
    // Arrange
    stubSimulation(inBandAssignments(), new Set<Id>{ planId }, inBandRules());

    // Act
    CommissionSimulation result = CommissionsService.simulate(
      sellerId,
      1000,
      CLOSE_DATE
    );

    // Assert
    Assert.isTrue(result.hasCommission, 'hasCommission');
    Assert.areEqual(50.00, result.amount, 'amount: 5% of 1000');
    Assert.areEqual(5, result.rate, 'rate');
    Assert.areEqual(0, result.minAmount, 'minAmount of the band used');
    Assert.isNull(result.maxAmount, 'maxAmount of the open band');
    Assert.isNull(result.message, 'No message when there is a commission');
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .registerNew(fflib_Match.anySObject());
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .commitWork();
  }

  @IsTest
  static void simulate_sellerWithoutAssignment_explainsNoPlan() {
    // Arrange
    stubSimulation(
      new List<Plan_Assignment__c>(),
      new Set<Id>(),
      new List<Commission_Rule__c>()
    );

    // Act
    CommissionSimulation result = CommissionsService.simulate(
      sellerId,
      1000,
      CLOSE_DATE
    );

    // Assert
    Assert.isFalse(result.hasCommission, 'hasCommission');
    Assert.areEqual(
      'Você não tem plano de comissão vigente nessa data.',
      result.message,
      'message'
    );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .commitWork();
  }

  @IsTest
  static void simulate_amountBelowFirstBand_explainsOutOfBands() {
    // Arrange
    List<Commission_Rule__c> rules = inBandRules();
    rules[0].Min_Amount__c = 5000;
    stubSimulation(inBandAssignments(), new Set<Id>{ planId }, rules);

    // Act
    CommissionSimulation result = CommissionsService.simulate(
      sellerId,
      1000,
      CLOSE_DATE
    );

    // Assert
    Assert.isFalse(result.hasCommission, 'hasCommission');
    Assert.areEqual(
      'Esse valor não gera comissão nas faixas do seu plano.',
      result.message,
      'message'
    );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .commitWork();
  }

  @IsTest
  static void simulate_invalidAmount_throwsServiceException() {
    // Arrange
    stubSimulation(inBandAssignments(), new Set<Id>{ planId }, inBandRules());

    // Act
    String message;
    try {
      CommissionsService.simulate(sellerId, 0, CLOSE_DATE);
    } catch (CommissionsService.CommissionsServiceException e) {
      message = e.getMessage();
    }

    // Assert
    Assert.areEqual(
      'Informe um valor maior que zero.',
      message,
      'Zero amount must be rejected'
    );
    ((IPlanAssignmentsSelector) mocks.verify(
        assignmentSelectorMock,
        mocks.never()
      ))
      .selectBySellerIds((Set<Id>) fflib_Match.anyObject());
  }

  @IsTest
  static void simulate_missingCloseDate_throwsServiceException() {
    // Arrange
    stubSimulation(inBandAssignments(), new Set<Id>{ planId }, inBandRules());

    // Act
    String message;
    try {
      CommissionsService.simulate(sellerId, 1000, null);
    } catch (CommissionsService.CommissionsServiceException e) {
      message = e.getMessage();
    }

    // Assert
    Assert.areEqual(
      'Informe a data de fechamento.',
      message,
      'Missing close date must be rejected'
    );
  }

  // ---------- helpers ----------

  private static void stubSimulation(
    List<Plan_Assignment__c> assignments,
    Set<Id> planIds,
    List<Commission_Rule__c> rules
  ) {
    mocks.startStubbing();
    mocks.when(assignmentSelectorMock.sObjectType())
      .thenReturn(Plan_Assignment__c.SObjectType);
    mocks.when(ruleSelectorMock.sObjectType())
      .thenReturn(Commission_Rule__c.SObjectType);
    mocks.when(
        assignmentSelectorMock.selectBySellerIds(new Set<Id>{ sellerId })
      )
      .thenReturn(assignments);
    mocks.when(ruleSelectorMock.selectByPlanIds(planIds)).thenReturn(rules);
    mocks.stopStubbing();

    Application.UnitOfWork.setMock(uowMock);
    Application.Selector.setMock(assignmentSelectorMock);
    Application.Selector.setMock(ruleSelectorMock);
  }

  private static void stub(
    List<Opportunity> opps,
    List<Commission__c> existing,
    List<Plan_Assignment__c> assignments,
    Set<Id> planIds,
    List<Commission_Rule__c> rules
  ) {
    Set<Id> oppIds = idsOf(opps);
    mocks.startStubbing();
    mocks.when(oppSelectorMock.sObjectType())
      .thenReturn(Opportunity.SObjectType);
    mocks.when(assignmentSelectorMock.sObjectType())
      .thenReturn(Plan_Assignment__c.SObjectType);
    mocks.when(ruleSelectorMock.sObjectType())
      .thenReturn(Commission_Rule__c.SObjectType);
    mocks.when(commissionSelectorMock.sObjectType())
      .thenReturn(Commission__c.SObjectType);
    mocks.when(commissionSelectorMock.selectByOpportunityIds(oppIds))
      .thenReturn(existing);
    mocks.when(oppSelectorMock.selectWonById(oppIds)).thenReturn(opps);
    mocks.when(
        assignmentSelectorMock.selectBySellerIds(
          opps.isEmpty() ? new Set<Id>() : new Set<Id>{ sellerId }
        )
      )
      .thenReturn(assignments);
    mocks.when(ruleSelectorMock.selectByPlanIds(planIds)).thenReturn(rules);
    mocks.stopStubbing();

    Application.UnitOfWork.setMock(uowMock);
    Application.Selector.setMock(oppSelectorMock);
    Application.Selector.setMock(assignmentSelectorMock);
    Application.Selector.setMock(ruleSelectorMock);
    Application.Selector.setMock(commissionSelectorMock);
  }

  private static Set<Id> idsOf(List<Opportunity> opps) {
    return new Map<Id, Opportunity>(opps).keySet();
  }

  private static List<Opportunity> buildOpportunities(Integer count) {
    List<Opportunity> opps = new List<Opportunity>();
    for (Integer i = 0; i < count; i++) {
      opps.add(
        new Opportunity(
          Id = fflib_IDGenerator.generate(Opportunity.SObjectType),
          Amount = 1000,
          OwnerId = sellerId,
          CloseDate = CLOSE_DATE
        )
      );
    }
    return opps;
  }

  private static List<Plan_Assignment__c> inBandAssignments() {
    return new List<Plan_Assignment__c>{
      new Plan_Assignment__c(
        Id = fflib_IDGenerator.generate(Plan_Assignment__c.SObjectType),
        Seller__c = sellerId,
        Commission_Plan__c = planId,
        Start_Date__c = CLOSE_DATE.addMonths(-1)
      )
    };
  }

  private static List<Commission_Rule__c> inBandRules() {
    return new List<Commission_Rule__c>{
      new Commission_Rule__c(
        Id = fflib_IDGenerator.generate(Commission_Rule__c.SObjectType),
        Commission_Plan__c = planId,
        Min_Amount__c = 0,
        Rate__c = 5
      )
    };
  }

  private static Commission__c commission(Id oppId) {
    return new Commission__c(
      Id = fflib_IDGenerator.generate(Commission__c.SObjectType),
      Opportunity__c = oppId,
      Seller__c = sellerId,
      OwnerId = sellerId,
      Base_Amount__c = 1000,
      Rate__c = 5,
      Amount__c = 50,
      Type__c = 'Commission',
      Status__c = 'Calculated'
    );
  }

  private static Commission__c reversalOf(Commission__c original) {
    return new Commission__c(
      Id = fflib_IDGenerator.generate(Commission__c.SObjectType),
      Opportunity__c = original.Opportunity__c,
      Seller__c = sellerId,
      Amount__c = -original.Amount__c,
      Type__c = 'Reversal',
      Reversal_Of__c = original.Id
    );
  }
}
