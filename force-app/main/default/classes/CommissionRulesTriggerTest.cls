@IsTest
private class CommissionRulesTriggerTest {
    @IsTest
    static void insert_validAndInvalidRules_onlyInvalidRejected() {
        Commission_Plan__c plan = new Commission_Plan__c(Name = 'Plan');
        insert plan;

        List<Commission_Rule__c> rules = new List<Commission_Rule__c>{
            new Commission_Rule__c(Commission_Plan__c = plan.Id, Min_Amount__c = 0, Max_Amount__c = 1000, Rate__c = 5),
            new Commission_Rule__c(Commission_Plan__c = plan.Id, Min_Amount__c = 1000, Max_Amount__c = 0, Rate__c = 5)
        };

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(rules, false);
        Test.stopTest();

        Assert.isTrue(results[0].isSuccess(), 'Valid rule must be saved');
        Assert.isFalse(results[1].isSuccess(), 'Invalid rule must be rejected by the trigger');
        Assert.areEqual(
            'Min Amount must be less than or equal to Max Amount.',
            results[1].getErrors()[0].getMessage(),
            'Domain validation message expected'
        );
    }
}
