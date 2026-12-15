trigger OpportunitiesTrigger on Opportunity (after insert, after update) {
    fflib_SObjectDomain.triggerHandler(Opportunities.class);
}
