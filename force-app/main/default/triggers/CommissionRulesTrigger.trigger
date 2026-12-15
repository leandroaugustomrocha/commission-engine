trigger CommissionRulesTrigger on Commission_Rule__c (after insert, after update) {
    fflib_SObjectDomain.triggerHandler(CommissionRules.class);
}
