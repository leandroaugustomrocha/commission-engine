@IsTest
private class CommissionsTest {
    private static final Integer RECORD_COUNT = 200;

    @IsTest
    static void onValidate_insertWithoutSeller_errorOnEverySeller() {
        fflib_SObjectDomain.Test.Database.onInsert(build(null));
        fflib_SObjectDomain.triggerHandler(Commissions.class);

        assertSellerErrors(RECORD_COUNT);
    }

    @IsTest
    static void onValidate_insertWithSeller_noErrors() {
        fflib_SObjectDomain.Test.Database.onInsert(build(fflib_IDGenerator.generate(User.SObjectType)));
        fflib_SObjectDomain.triggerHandler(Commissions.class);

        assertSellerErrors(0);
    }

    @IsTest
    static void onValidate_updateRemovingSeller_errorOnEverySeller() {
        Id sellerId = fflib_IDGenerator.generate(User.SObjectType);
        List<Commission__c> records = build(null);
        Map<Id, SObject> existing = new Map<Id, SObject>();
        for (Commission__c commission : records) {
            commission.Id = fflib_IDGenerator.generate(Commission__c.SObjectType);
            existing.put(commission.Id, new Commission__c(Id = commission.Id, Seller__c = sellerId));
        }
        fflib_SObjectDomain.Test.Database.onUpdate(records, existing);
        fflib_SObjectDomain.triggerHandler(Commissions.class);

        assertSellerErrors(RECORD_COUNT);
    }

    @IsTest
    static void newInstance_records_returnsCommissionsDomain() {
        Assert.isInstanceOfType(
            Commissions.newInstance(new List<Commission__c>{ new Commission__c() }),
            Commissions.class,
            'Application.Domain must build a Commissions domain'
        );
    }

    private static List<Commission__c> build(Id sellerId) {
        List<Commission__c> records = new List<Commission__c>();
        for (Integer i = 0; i < RECORD_COUNT; i++) {
            records.add(new Commission__c(Seller__c = sellerId));
        }
        return records;
    }

    private static void assertSellerErrors(Integer expected) {
        List<fflib_SObjectDomain.Error> errors = fflib_SObjectDomain.Errors.getAll();
        Assert.areEqual(expected, errors.size(), 'Unexpected number of errors');
        for (fflib_SObjectDomain.Error e : errors) {
            Assert.areEqual(Commission__c.Seller__c, ((fflib_SObjectDomain.FieldError) e).field, 'Error on wrong field');
        }
    }
}
