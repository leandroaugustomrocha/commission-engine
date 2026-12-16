@IsTest
private class PlanAssignmentsTest {
    private static final Integer RECORD_COUNT = 200;

    @IsTest
    static void onValidate_insertWithoutSeller_errorOnEverySeller() {
        fflib_SObjectDomain.Test.Database.onInsert(build(null));
        fflib_SObjectDomain.triggerHandler(PlanAssignments.class);

        assertSellerErrors(RECORD_COUNT);
    }

    @IsTest
    static void onValidate_insertWithSeller_noErrors() {
        fflib_SObjectDomain.Test.Database.onInsert(build(fflib_IDGenerator.generate(User.SObjectType)));
        fflib_SObjectDomain.triggerHandler(PlanAssignments.class);

        assertSellerErrors(0);
    }

    @IsTest
    static void onValidate_updateRemovingSeller_errorOnEverySeller() {
        Id sellerId = fflib_IDGenerator.generate(User.SObjectType);
        List<Plan_Assignment__c> records = build(null);
        Map<Id, SObject> existing = new Map<Id, SObject>();
        for (Plan_Assignment__c assignment : records) {
            assignment.Id = fflib_IDGenerator.generate(Plan_Assignment__c.SObjectType);
            existing.put(assignment.Id, new Plan_Assignment__c(Id = assignment.Id, Seller__c = sellerId));
        }
        fflib_SObjectDomain.Test.Database.onUpdate(records, existing);
        fflib_SObjectDomain.triggerHandler(PlanAssignments.class);

        assertSellerErrors(RECORD_COUNT);
    }

    @IsTest
    static void newInstance_records_returnsPlanAssignmentsDomain() {
        Assert.isInstanceOfType(
            PlanAssignments.newInstance(new List<Plan_Assignment__c>{ new Plan_Assignment__c() }),
            PlanAssignments.class,
            'Application.Domain must build a PlanAssignments domain'
        );
    }

    private static List<Plan_Assignment__c> build(Id sellerId) {
        List<Plan_Assignment__c> records = new List<Plan_Assignment__c>();
        for (Integer i = 0; i < RECORD_COUNT; i++) {
            records.add(new Plan_Assignment__c(Seller__c = sellerId));
        }
        return records;
    }

    private static void assertSellerErrors(Integer expected) {
        List<fflib_SObjectDomain.Error> errors = fflib_SObjectDomain.Errors.getAll();
        Assert.areEqual(expected, errors.size(), 'Unexpected number of errors');
        for (fflib_SObjectDomain.Error e : errors) {
            Assert.areEqual(Plan_Assignment__c.Seller__c, ((fflib_SObjectDomain.FieldError) e).field, 'Error on wrong field');
        }
    }
}
