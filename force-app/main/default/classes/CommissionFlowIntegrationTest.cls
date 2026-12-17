@IsTest
private class CommissionFlowIntegrationTest {
    @IsTest
    static void insertClosedWon_assignedSellerWithRule_createsCalculatedCommission() {
        // Arrange
        Commission_Plan__c plan = new Commission_Plan__c(Name = 'Plan', Active__c = true);
        insert plan;
        insert new Commission_Rule__c(Commission_Plan__c = plan.Id, Min_Amount__c = 0, Rate__c = 5);
        insert new Plan_Assignment__c(
            Commission_Plan__c = plan.Id,
            Seller__c = UserInfo.getUserId(),
            Start_Date__c = Date.today().addMonths(-1)
        );

        // Act
        Test.startTest();
        insert new Opportunity(Name = 'Won deal', StageName = 'Closed Won', CloseDate = Date.today(), Amount = 1000);
        Test.stopTest();

        // Assert
        List<Commission__c> commissions = [SELECT Amount__c, Seller__c, OwnerId, Status__c FROM Commission__c];
        Assert.areEqual(1, commissions.size(), 'Exactly one commission expected');
        Assert.areEqual(50, commissions[0].Amount__c, '5% of 1000');
        Assert.areEqual(UserInfo.getUserId(), commissions[0].Seller__c, 'Seller must be the opportunity owner');
        Assert.areEqual(UserInfo.getUserId(), commissions[0].OwnerId, 'Owner must be the seller');
        Assert.areEqual('Calculated', commissions[0].Status__c, 'New commissions start as Calculated');
    }

    @IsTest
    static void winReopenWinAgain_ledgerHoldsCommissionReversalAndNewCommission() {
        // Arrange
        setupPlanForCurrentUser();
        Opportunity opp = new Opportunity(Name = 'Deal', StageName = 'Closed Won', CloseDate = Date.today(), Amount = 1000);
        insert opp;

        // Act
        Test.startTest();
        opp.StageName = 'Prospecting';
        update opp;
        opp.StageName = 'Closed Won';
        opp.Amount = 2000;
        update opp;
        Test.stopTest();

        // Assert
        List<Commission__c> entries = [
            SELECT Id, Amount__c, Type__c, Reversal_Of__c FROM Commission__c WHERE Opportunity__c = :opp.Id ORDER BY Name
        ];
        Assert.areEqual(3, entries.size(), 'Commission, reversal and new commission expected');
        Assert.areEqual(50, entries[0].Amount__c, 'First win: 5% of 1000');
        Assert.areEqual(-50, entries[1].Amount__c, 'Reopen: reversal of the first commission');
        Assert.areEqual(entries[0].Id, entries[1].Reversal_Of__c, 'Reversal must point to the first commission');
        Assert.areEqual(100, entries[2].Amount__c, 'Second win: 5% of 2000');

        Decimal balance = 0;
        Set<Id> reversed = new Set<Id>();
        for (Commission__c entry : entries) {
            balance += entry.Amount__c;
            reversed.add(entry.Reversal_Of__c);
        }
        Assert.areEqual(100, balance, 'Ledger balance is the sum of every entry');

        Integer active = 0;
        for (Commission__c entry : entries) {
            if (entry.Type__c == 'Commission' && !reversed.contains(entry.Id)) {
                active++;
            }
        }
        Assert.areEqual(1, active, 'Exactly one commission must remain active');
    }

    private static void setupPlanForCurrentUser() {
        Commission_Plan__c plan = new Commission_Plan__c(Name = 'Plan', Active__c = true);
        insert plan;
        insert new Commission_Rule__c(Commission_Plan__c = plan.Id, Min_Amount__c = 0, Rate__c = 5);
        insert new Plan_Assignment__c(
            Commission_Plan__c = plan.Id,
            Seller__c = UserInfo.getUserId(),
            Start_Date__c = Date.today().addMonths(-1)
        );
    }
}
