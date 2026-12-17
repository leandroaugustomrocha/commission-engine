@IsTest
private class CommissionsTest {
    private static final Integer RECORD_COUNT = 200;
    private static final Id SELLER = fflib_IDGenerator.generate(User.SObjectType);

    @IsTest
    static void onValidate_insertWithoutSeller_errorOnEverySeller() {
        List<Commission__c> records = commissions(50);
        for (Commission__c c : records) {
            c.Seller__c = null;
        }

        assertErrorsOnInsert(records, Commission__c.Seller__c);
    }

    @IsTest
    static void onValidate_insertValidCommissionsAndReversals_noErrors() {
        List<Commission__c> records = commissions(50);
        records.addAll(reversals(-50));

        assertErrorsOnInsert(records, null);
    }

    @IsTest
    static void onValidate_updateRemovingSeller_errorOnEverySeller() {
        List<Commission__c> records = commissions(50);
        Map<Id, SObject> existing = new Map<Id, SObject>();
        for (Commission__c commission : records) {
            commission.Id = fflib_IDGenerator.generate(Commission__c.SObjectType);
            existing.put(commission.Id, commission.clone(true));
            commission.Seller__c = null;
        }
        fflib_SObjectDomain.Test.Database.onUpdate(records, existing);
        fflib_SObjectDomain.triggerHandler(Commissions.class);

        assertErrors(Commission__c.Seller__c);
    }

    @IsTest
    static void onValidate_insertWithoutType_errorOnType() {
        List<Commission__c> records = commissions(50);
        for (Commission__c c : records) {
            c.Type__c = null;
        }

        assertErrorsOnInsert(records, Commission__c.Type__c);
    }

    @IsTest
    static void onValidate_insertReversalWithoutOriginal_errorOnReversalOf() {
        List<Commission__c> records = reversals(-50);
        for (Commission__c c : records) {
            c.Reversal_Of__c = null;
        }

        assertErrorsOnInsert(records, Commission__c.Reversal_Of__c);
    }

    @IsTest
    static void onValidate_insertReversalWithPositiveAmount_errorOnAmount() {
        assertErrorsOnInsert(reversals(50), Commission__c.Amount__c);
    }

    @IsTest
    static void onValidate_insertCommissionPointingToOriginal_errorOnReversalOf() {
        List<Commission__c> records = commissions(50);
        for (Commission__c c : records) {
            c.Reversal_Of__c = fflib_IDGenerator.generate(Commission__c.SObjectType);
        }

        assertErrorsOnInsert(records, Commission__c.Reversal_Of__c);
    }

    @IsTest
    static void onValidate_insertCommissionWithZeroAmount_errorOnAmount() {
        assertErrorsOnInsert(commissions(0), Commission__c.Amount__c);
    }

    @IsTest
    static void onValidate_updateCommissionToNegativeAmount_errorOnAmount() {
        List<Commission__c> records = commissions(-10);
        Map<Id, SObject> existing = new Map<Id, SObject>();
        for (Commission__c commission : records) {
            commission.Id = fflib_IDGenerator.generate(Commission__c.SObjectType);
            Commission__c old = commission.clone(true);
            old.Amount__c = 50;
            existing.put(commission.Id, old);
        }
        fflib_SObjectDomain.Test.Database.onUpdate(records, existing);
        fflib_SObjectDomain.triggerHandler(Commissions.class);

        assertErrors(Commission__c.Amount__c);
    }

    @IsTest
    static void newInstance_records_returnsCommissionsDomain() {
        Assert.isInstanceOfType(
            Commissions.newInstance(new List<Commission__c>{ new Commission__c() }),
            Commissions.class,
            'Application.Domain must build a Commissions domain'
        );
    }

    private static List<Commission__c> commissions(Decimal amount) {
        List<Commission__c> records = new List<Commission__c>();
        for (Integer i = 0; i < RECORD_COUNT; i++) {
            records.add(new Commission__c(Seller__c = SELLER, Type__c = Commissions.TYPE_COMMISSION, Amount__c = amount));
        }
        return records;
    }

    private static List<Commission__c> reversals(Decimal amount) {
        List<Commission__c> records = new List<Commission__c>();
        for (Integer i = 0; i < RECORD_COUNT; i++) {
            records.add(new Commission__c(
                Seller__c = SELLER,
                Type__c = Commissions.TYPE_REVERSAL,
                Amount__c = amount,
                Reversal_Of__c = fflib_IDGenerator.generate(Commission__c.SObjectType)
            ));
        }
        return records;
    }

    private static void assertErrorsOnInsert(List<Commission__c> records, SObjectField expectedField) {
        fflib_SObjectDomain.Test.Database.onInsert(records);
        fflib_SObjectDomain.triggerHandler(Commissions.class);
        assertErrors(expectedField);
    }

    // expectedField null = no errors; otherwise exactly one error per record, all on that field
    private static void assertErrors(SObjectField expectedField) {
        List<fflib_SObjectDomain.Error> errors = fflib_SObjectDomain.Errors.getAll();
        Assert.areEqual(expectedField == null ? 0 : RECORD_COUNT, errors.size(), 'Unexpected number of errors');
        for (fflib_SObjectDomain.Error e : errors) {
            Assert.areEqual(expectedField, ((fflib_SObjectDomain.FieldError) e).field, 'Error on wrong field');
        }
    }
}
