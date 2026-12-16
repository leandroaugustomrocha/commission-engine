trigger PlanAssignmentsTrigger on Plan_Assignment__c (after insert, after update) {
    fflib_SObjectDomain.triggerHandler(PlanAssignments.class);
}
