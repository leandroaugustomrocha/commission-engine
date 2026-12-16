@IsTest
private class PlanAssignmentsTriggerTest {
    @IsTest
    static void insert_withAndWithoutSeller_onlyMissingSellerRejected() {
        Commission_Plan__c plan = new Commission_Plan__c(Name = 'Plan');
        insert plan;

        List<Plan_Assignment__c> assignments = new List<Plan_Assignment__c>{
            new Plan_Assignment__c(Commission_Plan__c = plan.Id, Seller__c = UserInfo.getUserId()),
            new Plan_Assignment__c(Commission_Plan__c = plan.Id)
        };

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(assignments, false);
        Test.stopTest();

        Assert.isTrue(results[0].isSuccess(), 'Assignment with seller must be saved');
        Assert.isFalse(results[1].isSuccess(), 'Assignment without seller must be rejected by the trigger');
        Assert.areEqual('Seller is required.', results[1].getErrors()[0].getMessage(), 'Domain validation message expected');
    }
}
