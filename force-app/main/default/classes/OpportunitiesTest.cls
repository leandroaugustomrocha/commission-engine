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
