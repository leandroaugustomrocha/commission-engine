public inherited sharing class PlanAssignments extends fflib_SObjectDomain implements IPlanAssignments {
    public static IPlanAssignments newInstance(List<Plan_Assignment__c> records) {
        return (IPlanAssignments) Application.Domain.newInstance(records);
    }

    public PlanAssignments(List<Plan_Assignment__c> records) {
        super(records);
    }

    public override void onValidate() {
        validate();
    }

    public override void onValidate(Map<Id, SObject> existingRecords) {
        validate();
    }

    private void validate() {
        for (Plan_Assignment__c assignment : (List<Plan_Assignment__c>) Records) {
            if (assignment.Seller__c == null) {
                assignment.addError(Plan_Assignment__c.Seller__c,
                    error('Seller is required.', assignment, Plan_Assignment__c.Seller__c));
            }
        }
    }

    public class Constructor implements fflib_SObjectDomain.IConstructable {
        public fflib_SObjectDomain construct(List<SObject> records) {
            return new PlanAssignments(records);
        }
    }
}
