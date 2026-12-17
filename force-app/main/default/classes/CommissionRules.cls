public inherited sharing class CommissionRules extends fflib_SObjectDomain implements ICommissionRules {
    public static ICommissionRules newInstance(List<Commission_Rule__c> records) {
        return (ICommissionRules) Application.Domain.newInstance(records);
    }

    public CommissionRules(List<Commission_Rule__c> records) {
        super(records);
    }

    public override void onValidate() {
        validate();
    }

    public override void onValidate(Map<Id, SObject> existingRecords) {
        validate();
    }

    private void validate() {
        for (Commission_Rule__c rule : (List<Commission_Rule__c>) Records) {
            if (rule.Min_Amount__c != null && rule.Max_Amount__c != null && rule.Min_Amount__c > rule.Max_Amount__c) {
                rule.addError(Commission_Rule__c.Min_Amount__c,
                    error('Min Amount must be less than or equal to Max Amount.', rule, Commission_Rule__c.Min_Amount__c));
            }
            if (rule.Rate__c == null) {
                rule.addError(Commission_Rule__c.Rate__c,
                    error('Rate is required.', rule, Commission_Rule__c.Rate__c));
            } else if (rule.Rate__c < 0 || rule.Rate__c > 100) {
                rule.addError(Commission_Rule__c.Rate__c,
                    error('Rate must be between 0 and 100.', rule, Commission_Rule__c.Rate__c));
            }
        }
    }

    public class Constructor implements fflib_SObjectDomain.IConstructable {
        public fflib_SObjectDomain construct(List<SObject> records) {
            return new CommissionRules(records);
        }
    }
}
