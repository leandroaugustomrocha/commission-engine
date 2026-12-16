public inherited sharing class CommissionRulesSelector extends fflib_SObjectSelector implements ICommissionRulesSelector {
    public static ICommissionRulesSelector newInstance() {
        return (ICommissionRulesSelector) Application.Selector.newInstance(Commission_Rule__c.SObjectType);
    }

    public override List<Schema.SObjectField> getSObjectFieldList() {
        return new List<Schema.SObjectField>{
            Commission_Rule__c.Id,
            Commission_Rule__c.Commission_Plan__c,
            Commission_Rule__c.Calculation_Base__c,
            Commission_Rule__c.Min_Amount__c,
            Commission_Rule__c.Max_Amount__c,
            Commission_Rule__c.Rate__c
        };
    }

    public override Schema.SObjectType getSObjectType() {
        return Commission_Rule__c.SObjectType;
    }

    public override String getOrderBy() {
        return 'Min_Amount__c';
    }

    public List<Commission_Rule__c> selectByPlanIds(Set<Id> planIds) {
        return (List<Commission_Rule__c>) Database.query(
            newQueryFactory().setCondition('Commission_Plan__c IN :planIds').toSOQL()
        );
    }
}
