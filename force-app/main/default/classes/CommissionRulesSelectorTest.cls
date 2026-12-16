@IsTest
private class CommissionRulesSelectorTest {
    @TestSetup
    static void setup() {
        Commission_Plan__c planA = new Commission_Plan__c(Name = 'Plan A', Active__c = true);
        Commission_Plan__c planB = new Commission_Plan__c(Name = 'Plan B', Active__c = true);
        insert new List<Commission_Plan__c>{ planA, planB };

        List<Commission_Rule__c> rules = new List<Commission_Rule__c>();
        // Inserted with descending Min_Amount__c so the ordering assertion is meaningful
        for (Integer i = 0; i < 200; i++) {
            Decimal minAmount = (199 - i) * 10;
            rules.add(new Commission_Rule__c(
                Commission_Plan__c = planA.Id,
                Min_Amount__c = minAmount,
                Max_Amount__c = minAmount + 10,
                Rate__c = 5
            ));
        }
        rules.add(new Commission_Rule__c(Commission_Plan__c = planB.Id, Min_Amount__c = 0, Rate__c = 5));
        insert rules;
    }

    @IsTest
    static void selectByPlanIds_planA_returnsOnlyPlanARulesOrderedByMin() {
        Id planAId = [SELECT Id FROM Commission_Plan__c WHERE Name = 'Plan A'].Id;

        Test.startTest();
        List<Commission_Rule__c> result = CommissionRulesSelector.newInstance().selectByPlanIds(new Set<Id>{ planAId });
        Test.stopTest();

        Assert.areEqual(200, result.size(), 'Expected only the 200 Plan A rules');
        for (Integer i = 0; i < result.size(); i++) {
            Assert.areEqual(planAId, result[i].Commission_Plan__c, 'Only Plan A rules expected');
            Assert.areEqual(i * 10, result[i].Min_Amount__c, 'Rules must be ordered by Min_Amount__c ascending');
            Assert.areEqual(5, result[i].Rate__c, 'Rate__c should be queried');
        }
    }
}
