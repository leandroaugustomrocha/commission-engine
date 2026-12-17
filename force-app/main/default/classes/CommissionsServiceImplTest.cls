@IsTest
private class CommissionsServiceImplTest {
    private static final Date CLOSE_DATE = Date.newInstance(2026, 6, 15);

    private static fflib_ApexMocks mocks = new fflib_ApexMocks();
    private static fflib_ISObjectUnitOfWork uowMock = (fflib_ISObjectUnitOfWork) mocks.mock(fflib_ISObjectUnitOfWork.class);
    private static IOpportunitiesSelector oppSelectorMock = (IOpportunitiesSelector) mocks.mock(IOpportunitiesSelector.class);
    private static IPlanAssignmentsSelector assignmentSelectorMock = (IPlanAssignmentsSelector) mocks.mock(IPlanAssignmentsSelector.class);
    private static ICommissionRulesSelector ruleSelectorMock = (ICommissionRulesSelector) mocks.mock(ICommissionRulesSelector.class);

    private static Id sellerId = fflib_IDGenerator.generate(User.SObjectType);
    private static Id planId = fflib_IDGenerator.generate(Commission_Plan__c.SObjectType);

    @IsTest
    static void calculateForOpportunities_wonInBand_registersCalculatedCommission() {
        // Arrange
        List<Opportunity> opps = buildOpportunities(1);
        Set<Id> oppIds = new Map<Id, Opportunity>(opps).keySet();
        stub(opps, new List<Plan_Assignment__c>{ assignment() }, new Set<Id>{ planId }, new List<Commission_Rule__c>{ rule() });

        // Act
        CommissionsService.calculateForOpportunities(oppIds);

        // Assert
        ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).registerNew(
            fflib_Match.sObjectWith(new Map<SObjectField, Object>{
                Commission__c.Opportunity__c => opps[0].Id,
                Commission__c.Seller__c => sellerId,
                Commission__c.Amount__c => 50.00,
                Commission__c.Status__c => 'Calculated'
            })
        );
        ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
    }

    @IsTest
    static void calculateForOpportunities_sellerWithoutAssignment_registersNothing() {
        // Arrange
        List<Opportunity> opps = buildOpportunities(1);
        stub(opps, new List<Plan_Assignment__c>(), new Set<Id>(), new List<Commission_Rule__c>());

        // Act
        CommissionsService.calculateForOpportunities(new Map<Id, Opportunity>(opps).keySet());

        // Assert
        ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never())).registerNew(fflib_Match.anySObject());
        ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
    }

    @IsTest
    static void calculateForOpportunities_emptySet_queriesNothing() {
        // Arrange
        stub(new List<Opportunity>(), new List<Plan_Assignment__c>(), new Set<Id>(), new List<Commission_Rule__c>());

        // Act
        CommissionsService.calculateForOpportunities(new Set<Id>());

        // Assert
        ((IOpportunitiesSelector) mocks.verify(oppSelectorMock, mocks.never()))
            .selectWonById((Set<Id>) fflib_Match.anyObject());
        ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never())).commitWork();
    }

    @IsTest
    static void calculateForOpportunities_bulkInBand_registersOnePerOpportunity() {
        // Arrange
        List<Opportunity> opps = buildOpportunities(200);
        stub(opps, new List<Plan_Assignment__c>{ assignment() }, new Set<Id>{ planId }, new List<Commission_Rule__c>{ rule() });

        // Act
        CommissionsService.calculateForOpportunities(new Map<Id, Opportunity>(opps).keySet());

        // Assert
        ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 200)).registerNew(fflib_Match.anySObject());
        ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
    }

    private static void stub(
        List<Opportunity> opps,
        List<Plan_Assignment__c> assignments,
        Set<Id> planIds,
        List<Commission_Rule__c> rules
    ) {
        mocks.startStubbing();
        mocks.when(oppSelectorMock.sObjectType()).thenReturn(Opportunity.SObjectType);
        mocks.when(assignmentSelectorMock.sObjectType()).thenReturn(Plan_Assignment__c.SObjectType);
        mocks.when(ruleSelectorMock.sObjectType()).thenReturn(Commission_Rule__c.SObjectType);
        mocks.when(oppSelectorMock.selectWonById(new Map<Id, Opportunity>(opps).keySet())).thenReturn(opps);
        mocks.when(assignmentSelectorMock.selectBySellerIds(opps.isEmpty() ? new Set<Id>() : new Set<Id>{ sellerId }))
            .thenReturn(assignments);
        mocks.when(ruleSelectorMock.selectByPlanIds(planIds)).thenReturn(rules);
        mocks.stopStubbing();

        Application.UnitOfWork.setMock(uowMock);
        Application.Selector.setMock(oppSelectorMock);
        Application.Selector.setMock(assignmentSelectorMock);
        Application.Selector.setMock(ruleSelectorMock);
    }

    private static List<Opportunity> buildOpportunities(Integer count) {
        List<Opportunity> opps = new List<Opportunity>();
        for (Integer i = 0; i < count; i++) {
            opps.add(new Opportunity(
                Id = fflib_IDGenerator.generate(Opportunity.SObjectType),
                Amount = 1000,
                OwnerId = sellerId,
                CloseDate = CLOSE_DATE
            ));
        }
        return opps;
    }

    private static Plan_Assignment__c assignment() {
        return new Plan_Assignment__c(
            Id = fflib_IDGenerator.generate(Plan_Assignment__c.SObjectType),
            Seller__c = sellerId,
            Commission_Plan__c = planId,
            Start_Date__c = CLOSE_DATE.addMonths(-1)
        );
    }

    private static Commission_Rule__c rule() {
        return new Commission_Rule__c(
            Id = fflib_IDGenerator.generate(Commission_Rule__c.SObjectType),
            Commission_Plan__c = planId,
            Min_Amount__c = 0,
            Rate__c = 5
        );
    }
}
