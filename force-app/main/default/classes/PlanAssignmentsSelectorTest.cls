@IsTest
private class PlanAssignmentsSelectorTest {
    @TestSetup
    static void setup() {
        Commission_Plan__c activePlan = new Commission_Plan__c(Name = 'Active', Active__c = true);
        Commission_Plan__c inactivePlan = new Commission_Plan__c(Name = 'Inactive', Active__c = false);
        insert new List<Commission_Plan__c>{ activePlan, inactivePlan };

        List<Plan_Assignment__c> assignments = new List<Plan_Assignment__c>();
        for (Integer i = 0; i < 200; i++) {
            assignments.add(new Plan_Assignment__c(
                Commission_Plan__c = Math.mod(i, 2) == 0 ? activePlan.Id : inactivePlan.Id,
                Seller__c = UserInfo.getUserId(),
                Start_Date__c = Date.newInstance(2026, 1, 1),
                End_Date__c = Date.newInstance(2026, 12, 31)
            ));
        }
        insert assignments;
    }

    @IsTest
    static void selectBySellerIds_mixedPlans_returnsOnlyActivePlanAssignments() {
        Id activePlanId = [SELECT Id FROM Commission_Plan__c WHERE Active__c = true].Id;

        Test.startTest();
        List<Plan_Assignment__c> result = PlanAssignmentsSelector.newInstance()
            .selectBySellerIds(new Set<Id>{ UserInfo.getUserId() });
        Test.stopTest();

        Assert.areEqual(100, result.size(), 'Expected only the 100 assignments on the active plan');
        for (Plan_Assignment__c assignment : result) {
            Assert.areEqual(activePlanId, assignment.Commission_Plan__c, 'Only active plan assignments expected');
            // Throws SObjectException if the selector did not query these fields
            Assert.areEqual(Date.newInstance(2026, 1, 1), assignment.Start_Date__c, 'Start_Date__c should be queried');
            Assert.areEqual(Date.newInstance(2026, 12, 31), assignment.End_Date__c, 'End_Date__c should be queried');
        }
    }

    @IsTest
    static void selectBySellerIds_otherSeller_returnsEmpty() {
        Test.startTest();
        List<Plan_Assignment__c> result = PlanAssignmentsSelector.newInstance()
            .selectBySellerIds(new Set<Id>{ fflib_IDGenerator.generate(User.SObjectType) });
        Test.stopTest();

        Assert.isTrue(result.isEmpty(), 'Seller without assignments must return empty list');
    }
}
