public inherited sharing class Commissions extends fflib_SObjectDomain implements ICommissions {
    public static ICommissions newInstance(List<Commission__c> records) {
        return (ICommissions) Application.Domain.newInstance(records);
    }

    public Commissions(List<Commission__c> records) {
        super(records);
    }

    public override void onValidate() {
        validate();
    }

    public override void onValidate(Map<Id, SObject> existingRecords) {
        validate();
    }

    private void validate() {
        for (Commission__c commission : (List<Commission__c>) Records) {
            if (commission.Seller__c == null) {
                commission.addError(Commission__c.Seller__c,
                    error('Seller is required.', commission, Commission__c.Seller__c));
            }
        }
    }

    public class Constructor implements fflib_SObjectDomain.IConstructable {
        public fflib_SObjectDomain construct(List<SObject> records) {
            return new Commissions(records);
        }
    }
}
