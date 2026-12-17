@IsTest
private class CommissionsSelectorTest {
    @TestSetup
    static void setup() {
        Opportunity oppA = new Opportunity(Name = 'A', StageName = 'Prospecting', CloseDate = Date.today(), Amount = 1000);
        Opportunity oppB = new Opportunity(Name = 'B', StageName = 'Prospecting', CloseDate = Date.today(), Amount = 1000);
        insert new List<Opportunity>{ oppA, oppB };

        List<Commission__c> commissions = new List<Commission__c>();
        for (Integer i = 0; i < 200; i++) {
            commissions.add(commission(oppA.Id, 50));
        }
        commissions.add(commission(oppB.Id, 70));
        insert commissions;

        Commission__c reversal = commission(oppA.Id, -50);
        reversal.Type__c = 'Reversal';
        reversal.Reversal_Of__c = commissions[0].Id;
        insert reversal;
    }

    @IsTest
    static void selectByOpportunityIds_oppA_returnsOnlyOppAEntriesWithLedgerFields() {
        Id oppAId = [SELECT Id FROM Opportunity WHERE Name = 'A'].Id;

        Test.startTest();
        List<Commission__c> result = CommissionsSelector.newInstance().selectByOpportunityIds(new Set<Id>{ oppAId });
        Test.stopTest();

        Assert.areEqual(201, result.size(), 'Expected the 200 commissions and 1 reversal of opportunity A');
        Integer reversals = 0;
        for (Commission__c c : result) {
            Assert.areEqual(oppAId, c.Opportunity__c, 'Only opportunity A entries expected');
            Assert.areEqual(UserInfo.getUserId(), c.Seller__c, 'Seller__c should be queried');
            Assert.isNotNull(c.Type__c, 'Type__c should be queried');
            if (c.Type__c == 'Reversal') {
                reversals++;
                Assert.isNotNull(c.Reversal_Of__c, 'Reversal_Of__c should be queried');
                Assert.areEqual(-50, c.Amount__c, 'Amount__c should be queried');
            }
        }
        Assert.areEqual(1, reversals, 'Exactly one reversal expected');
    }

    private static Commission__c commission(Id opportunityId, Decimal amount) {
        return new Commission__c(
            Opportunity__c = opportunityId,
            Seller__c = UserInfo.getUserId(),
            Type__c = 'Commission',
            Amount__c = amount,
            Base_Amount__c = 1000,
            Rate__c = 5
        );
    }
}
