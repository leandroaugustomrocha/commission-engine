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

    public static final String TYPE_COMMISSION = 'Commission';
    public static final String TYPE_REVERSAL = 'Reversal';

    private void validate() {
        for (Commission__c commission : (List<Commission__c>) Records) {
            if (commission.Seller__c == null) {
                fail(commission, Commission__c.Seller__c, 'Seller is required.');
            }
            Boolean isReversal = commission.Type__c == TYPE_REVERSAL;
            if (commission.Type__c == null) {
                fail(commission, Commission__c.Type__c, 'Type is required.');
            } else if (isReversal && commission.Reversal_Of__c == null) {
                fail(commission, Commission__c.Reversal_Of__c, 'A reversal must point to the commission it reverses.');
            } else if (!isReversal && commission.Reversal_Of__c != null) {
                fail(commission, Commission__c.Reversal_Of__c, 'Only a reversal can point to another commission.');
            }
            if (commission.Type__c != null && !hasValidSign(commission.Type__c, commission.Amount__c)) {
                fail(commission, Commission__c.Amount__c,
                    isReversal ? 'A reversal amount must be negative.' : 'A commission amount must be positive.');
            }
        }
    }

    private static Boolean hasValidSign(String type, Decimal amount) {
        return amount != null && (type == TYPE_REVERSAL ? amount < 0 : amount > 0);
    }

    private void fail(Commission__c commission, SObjectField field, String message) {
        commission.addError(field, error(message, commission, field));
    }

    public class Constructor implements fflib_SObjectDomain.IConstructable {
        public fflib_SObjectDomain construct(List<SObject> records) {
            return new Commissions(records);
        }
    }
}
