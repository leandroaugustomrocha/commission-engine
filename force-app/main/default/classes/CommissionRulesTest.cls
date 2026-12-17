@IsTest
private class CommissionRulesTest {
    @IsTest
    static void onValidate_insertMinGreaterThanMax_errorOnMinAmount() {
        fflib_SObjectDomain.Test.Database.onInsert(new List<Commission_Rule__c>{
            new Commission_Rule__c(Min_Amount__c = 500, Max_Amount__c = 100, Rate__c = 5)
        });
        fflib_SObjectDomain.triggerHandler(CommissionRules.class);

        assertSingleError(Commission_Rule__c.Min_Amount__c);
    }

    @IsTest
    static void onValidate_insertRateAboveRange_errorOnRate() {
        fflib_SObjectDomain.Test.Database.onInsert(new List<Commission_Rule__c>{
            new Commission_Rule__c(Rate__c = 101)
        });
        fflib_SObjectDomain.triggerHandler(CommissionRules.class);

        assertSingleError(Commission_Rule__c.Rate__c);
    }

    @IsTest
    static void onValidate_insertValidRules_noErrors() {
        fflib_SObjectDomain.Test.Database.onInsert(new List<Commission_Rule__c>{
            new Commission_Rule__c(Min_Amount__c = 100, Max_Amount__c = 100, Rate__c = 0),
            new Commission_Rule__c(Min_Amount__c = 100, Rate__c = 100),
            new Commission_Rule__c(Rate__c = 5)
        });
        fflib_SObjectDomain.triggerHandler(CommissionRules.class);

        Assert.isTrue(fflib_SObjectDomain.Errors.getAll().isEmpty(), 'Valid rules must not raise errors');
    }

    @IsTest
    static void onValidate_updateRateBelowRange_errorOnRate() {
        Id ruleId = fflib_IDGenerator.generate(Commission_Rule__c.SObjectType);
        fflib_SObjectDomain.Test.Database.onUpdate(
            new List<Commission_Rule__c>{ new Commission_Rule__c(Id = ruleId, Rate__c = -1) },
            new Map<Id, SObject>{ ruleId => new Commission_Rule__c(Id = ruleId, Rate__c = 5) }
        );
        fflib_SObjectDomain.triggerHandler(CommissionRules.class);

        assertSingleError(Commission_Rule__c.Rate__c);
    }

    @IsTest
    static void onValidate_insertWithoutRate_errorOnRate() {
        fflib_SObjectDomain.Test.Database.onInsert(new List<Commission_Rule__c>{
            new Commission_Rule__c(Min_Amount__c = 0, Max_Amount__c = 1000)
        });
        fflib_SObjectDomain.triggerHandler(CommissionRules.class);

        assertSingleError(Commission_Rule__c.Rate__c);
    }

    @IsTest
    static void onValidate_updateRemovingRate_errorOnRate() {
        Id ruleId = fflib_IDGenerator.generate(Commission_Rule__c.SObjectType);
        fflib_SObjectDomain.Test.Database.onUpdate(
            new List<Commission_Rule__c>{ new Commission_Rule__c(Id = ruleId) },
            new Map<Id, SObject>{ ruleId => new Commission_Rule__c(Id = ruleId, Rate__c = 5) }
        );
        fflib_SObjectDomain.triggerHandler(CommissionRules.class);

        assertSingleError(Commission_Rule__c.Rate__c);
    }

    private static void assertSingleError(SObjectField field) {
        List<fflib_SObjectDomain.Error> errors = fflib_SObjectDomain.Errors.getAll();
        Assert.areEqual(1, errors.size(), 'Expected exactly one error');
        Assert.areEqual(field, ((fflib_SObjectDomain.FieldError) errors[0]).field, 'Error on wrong field');
    }

    @IsTest
    static void newInstance_records_returnsCommissionRulesDomain() {
        Assert.isInstanceOfType(
            CommissionRules.newInstance(new List<Commission_Rule__c>{ new Commission_Rule__c() }),
            CommissionRules.class,
            'Application.Domain must build a CommissionRules domain'
        );
    }
}
