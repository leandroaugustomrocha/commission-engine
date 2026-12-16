public inherited sharing class PlanAssignmentsSelector extends fflib_SObjectSelector implements IPlanAssignmentsSelector {
    public static IPlanAssignmentsSelector newInstance() {
        return (IPlanAssignmentsSelector) Application.Selector.newInstance(Plan_Assignment__c.SObjectType);
    }

    public override List<Schema.SObjectField> getSObjectFieldList() {
        return new List<Schema.SObjectField>{
            Plan_Assignment__c.Id,
            Plan_Assignment__c.Seller__c,
            Plan_Assignment__c.Commission_Plan__c,
            Plan_Assignment__c.Start_Date__c,
            Plan_Assignment__c.End_Date__c
        };
    }

    public override Schema.SObjectType getSObjectType() {
        return Plan_Assignment__c.SObjectType;
    }

    public List<Plan_Assignment__c> selectBySellerIds(Set<Id> sellerIds) {
        return (List<Plan_Assignment__c>) Database.query(
            newQueryFactory()
                .setCondition('Seller__c IN :sellerIds AND Commission_Plan__r.Active__c = true')
                .toSOQL()
        );
    }
}
