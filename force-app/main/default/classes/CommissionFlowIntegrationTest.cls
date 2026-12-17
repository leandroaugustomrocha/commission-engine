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
}
