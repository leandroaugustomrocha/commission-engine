@IsTest
private class OpportunitiesTest {
    private static final Integer RECORD_COUNT = 200;

    @IsTest
    static void getNewlyWonIds_openToWon_includesAll() {
        Assert.areEqual(RECORD_COUNT, newlyWonOnUpdate(false, true).size(), 'Open -> won must be included');
    }

    @IsTest
    static void getNewlyWonIds_wonToWon_excludesAll() {
        Assert.isTrue(newlyWonOnUpdate(true, true).isEmpty(), 'Already won must not be included');
    }

    @IsTest
    static void getNewlyWonIds_openToOpen_excludesAll() {
        Assert.isTrue(newlyWonOnUpdate(false, false).isEmpty(), 'Still open must not be included');
    }

    @IsTest
    static void getNewlyWonIds_insertWon_includesAll() {
        List<Opportunity> opps = build(newIds(), true);
        Set<Id> result = Opportunities.newInstance(opps).getNewlyWonIds(null);
        Assert.areEqual(new Map<Id, Opportunity>(opps).keySet(), result, 'Inserted won must be included');
    }

    @IsTest
    static void getNewlyWonIds_insertOpen_excludesAll() {
        Set<Id> result = Opportunities.newInstance(build(newIds(), false)).getNewlyWonIds(null);
        Assert.isTrue(result.isEmpty(), 'Inserted open must not be included');
    }

    @IsTest
    static void onAfterUpdate_someNewlyWon_calculatesOnlyNewlyWon() {
        // Arrange: first half goes open -> won, second half was already won
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        ICommissionsService serviceMock = mockService(mocks);
        List<Id> ids = newIds();
        List<Opportunity> records = build(ids, true);
        Map<Id, SObject> existing = new Map<Id, SObject>();
        Set<Id> expected = new Set<Id>();
        for (Integer i = 0; i < RECORD_COUNT; i++) {
            Boolean wasWon = i >= RECORD_COUNT / 2;
            existing.put(ids[i], build(new List<Id>{ ids[i] }, wasWon)[0]);
            if (!wasWon) {
                expected.add(ids[i]);
            }
        }

        // Act
        fflib_SObjectDomain.Test.Database.onUpdate(records, existing);
        fflib_SObjectDomain.triggerHandler(Opportunities.class);

        // Assert
        ((ICommissionsService) mocks.verify(serviceMock, 1)).calculateForOpportunities(expected);
    }

    @IsTest
    static void onAfterUpdate_noneNewlyWon_neverCalculates() {
        // Arrange
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        ICommissionsService serviceMock = mockService(mocks);
        List<Id> ids = newIds();

        // Act
        fflib_SObjectDomain.Test.Database.onUpdate(build(ids, false), new Map<Id, SObject>(build(ids, false)));
        fflib_SObjectDomain.triggerHandler(Opportunities.class);

        // Assert
        ((ICommissionsService) mocks.verify(serviceMock, mocks.never()))
            .calculateForOpportunities((Set<Id>) fflib_Match.anyObject());
    }

    @IsTest
    static void onAfterInsert_won_calculatesAllIds() {
        // Arrange
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        ICommissionsService serviceMock = mockService(mocks);
        List<Opportunity> records = build(newIds(), true);

        // Act
        fflib_SObjectDomain.Test.Database.onInsert(records);
        fflib_SObjectDomain.triggerHandler(Opportunities.class);

        // Assert
        ((ICommissionsService) mocks.verify(serviceMock, 1))
            .calculateForOpportunities(new Map<Id, Opportunity>(records).keySet());
    }

    @IsTest
    static void onAfterInsert_open_neverCalculates() {
        // Arrange
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        ICommissionsService serviceMock = mockService(mocks);

        // Act
        fflib_SObjectDomain.Test.Database.onInsert(build(newIds(), false));
        fflib_SObjectDomain.triggerHandler(Opportunities.class);

        // Assert
        ((ICommissionsService) mocks.verify(serviceMock, mocks.never()))
            .calculateForOpportunities((Set<Id>) fflib_Match.anyObject());
    }

    @IsTest
    static void getNoLongerWonIds_wonToOpen_includesAll() {
        Assert.areEqual(RECORD_COUNT, noLongerWonOnUpdate(true, false).size(), 'Won -> not won must be included');
    }

    @IsTest
    static void getNoLongerWonIds_wonToWon_excludesAll() {
        Assert.isTrue(noLongerWonOnUpdate(true, true).isEmpty(), 'Still won must not be included');
    }

    @IsTest
    static void getNoLongerWonIds_openToOpen_excludesAll() {
        Assert.isTrue(noLongerWonOnUpdate(false, false).isEmpty(), 'Never won must not be included');
    }

    @IsTest
    static void onAfterUpdate_someNoLongerWon_reversesOnlyThose() {
        // Arrange: first half goes won -> open, second half stays won
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        ICommissionsService serviceMock = mockService(mocks);
        List<Id> ids = newIds();
        List<Opportunity> records = new List<Opportunity>();
        Set<Id> expected = new Set<Id>();
        for (Integer i = 0; i < RECORD_COUNT; i++) {
            Boolean stillWon = i >= RECORD_COUNT / 2;
            records.add(build(new List<Id>{ ids[i] }, stillWon)[0]);
            if (!stillWon) {
                expected.add(ids[i]);
            }
        }

        // Act
        fflib_SObjectDomain.Test.Database.onUpdate(records, new Map<Id, SObject>(build(ids, true)));
        fflib_SObjectDomain.triggerHandler(Opportunities.class);

        // Assert
        ((ICommissionsService) mocks.verify(serviceMock, 1)).reverseForOpportunities(expected);
        ((ICommissionsService) mocks.verify(serviceMock, mocks.never()))
            .calculateForOpportunities((Set<Id>) fflib_Match.anyObject());
    }

    @IsTest
    static void onAfterUpdate_noneNoLongerWon_neverReverses() {
        // Arrange
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        ICommissionsService serviceMock = mockService(mocks);
        List<Id> ids = newIds();

        // Act
        fflib_SObjectDomain.Test.Database.onUpdate(build(ids, true), new Map<Id, SObject>(build(ids, true)));
        fflib_SObjectDomain.triggerHandler(Opportunities.class);

        // Assert
        ((ICommissionsService) mocks.verify(serviceMock, mocks.never()))
            .reverseForOpportunities((Set<Id>) fflib_Match.anyObject());
    }

    private static Set<Id> noLongerWonOnUpdate(Boolean wasWon, Boolean isWon) {
        List<Id> ids = newIds();
        Map<Id, SObject> existing = new Map<Id, SObject>(build(ids, wasWon));
        return Opportunities.newInstance(build(ids, isWon)).getNoLongerWonIds(existing);
    }

    private static ICommissionsService mockService(fflib_ApexMocks mocks) {
        ICommissionsService serviceMock = (ICommissionsService) mocks.mock(ICommissionsService.class);
        Application.Service.setMock(ICommissionsService.class, serviceMock);
        return serviceMock;
    }

    private static Set<Id> newlyWonOnUpdate(Boolean wasWon, Boolean isWon) {
        List<Id> ids = newIds();
        Map<Id, SObject> existing = new Map<Id, SObject>(build(ids, wasWon));
        return Opportunities.newInstance(build(ids, isWon)).getNewlyWonIds(existing);
    }

    private static List<Id> newIds() {
        List<Id> ids = new List<Id>();
        for (Integer i = 0; i < RECORD_COUNT; i++) {
            ids.add(fflib_IDGenerator.generate(Opportunity.SObjectType));
        }
        return ids;
    }

    private static List<Opportunity> build(List<Id> ids, Boolean isWon) {
        List<Opportunity> opps = new List<Opportunity>();
        for (Id oppId : ids) {
            // IsWon is read-only, so it can only be set through deserialization
            opps.add((Opportunity) fflib_ApexMocksUtils.setReadOnlyFields(
                new Opportunity(Id = oppId), Opportunity.class,
                new Map<SObjectField, Object>{ Opportunity.IsWon => isWon }
            ));
        }
        return opps;
    }
}
