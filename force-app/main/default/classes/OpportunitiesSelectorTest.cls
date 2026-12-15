@IsTest
private class OpportunitiesSelectorTest {
    @TestSetup
    static void setup() {
        List<Opportunity> opps = new List<Opportunity>();
        for (Integer i = 0; i < 200; i++) {
            Boolean won = i < 100;
            opps.add(new Opportunity(
                Name = (won ? 'Won ' : 'Open ') + i,
                StageName = won ? 'Closed Won' : 'Prospecting',
                CloseDate = Date.today(),
                Amount = 1000
            ));
        }
        insert opps;
    }

    private static Set<Id> allIds() {
        return new Map<Id, Opportunity>([SELECT Id FROM Opportunity]).keySet();
    }

    @IsTest
    static void selectWonById_mixedOpportunities_returnsOnlyWon() {
        Set<Id> ids = allIds();

        Test.startTest();
        List<Opportunity> result = OpportunitiesSelector.newInstance().selectWonById(ids);
        Test.stopTest();

        Assert.areEqual(100, result.size(), 'Expected exactly the 100 won opportunities');
        for (Opportunity opp : result) {
            Assert.isTrue(opp.IsWon, 'Only won opportunities expected');
        }
    }

    @IsTest
    static void selectById_emptySet_returnsEmptyList() {
        Test.startTest();
        List<Opportunity> result = OpportunitiesSelector.newInstance().selectById(new Set<Id>());
        Test.stopTest();

        Assert.isTrue(result.isEmpty(), 'Empty id set must return empty list');
    }

    @IsTest
    static void selectById_allIds_returnsRecordsWithQueriedFields() {
        Set<Id> ids = allIds();

        Test.startTest();
        List<Opportunity> result = OpportunitiesSelector.newInstance().selectById(ids);
        Test.stopTest();

        Assert.areEqual(200, result.size(), 'Expected all 200 opportunities');
        for (Opportunity opp : result) {
            // Throws SObjectException if the selector did not query these fields
            Assert.areEqual(1000, opp.Amount, 'Amount should be queried');
            Assert.isNotNull(opp.OwnerId, 'OwnerId should be queried');
        }
    }
}
