trigger CommissionsTrigger on Commission__c (after insert, after update) {
    fflib_SObjectDomain.triggerHandler(Commissions.class);
}
