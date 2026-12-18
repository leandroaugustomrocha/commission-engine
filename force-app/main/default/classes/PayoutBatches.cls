public inherited sharing class PayoutBatches extends fflib_SObjectDomain implements IPayoutBatches {
  public static final String STATUS_DRAFT = 'Draft';
  public static final String STATUS_PENDING_APPROVAL = 'Pending Approval';
  public static final String STATUS_APPROVED = 'Approved';
  public static final String STATUS_PAID = 'Paid';
  public static final String STATUS_EXPORTED = 'Exported';

  // The only allowed status change from each status (forward only)
  private static final Map<String, String> NEXT_STATUS = new Map<String, String>{
    STATUS_DRAFT => STATUS_PENDING_APPROVAL,
    STATUS_PENDING_APPROVAL => STATUS_APPROVED,
    STATUS_APPROVED => STATUS_PAID,
    STATUS_PAID => STATUS_EXPORTED
  };

  // PayoutService action that moves a batch out of each status
  private static final Map<String, String> NEXT_ACTION = new Map<String, String>{
    STATUS_DRAFT => 'prepare',
    STATUS_PENDING_APPROVAL => 'approve',
    STATUS_APPROVED => 'markPaid',
    STATUS_PAID => 'export'
  };

  public static IPayoutBatches newInstance(List<Payout_Batch__c> records) {
    return (IPayoutBatches) Application.Domain.newInstance(records);
  }

  public PayoutBatches(List<Payout_Batch__c> records) {
    super(records);
  }

  public static Boolean isAllowedTransition(
    String fromStatus,
    String toStatus
  ) {
    return fromStatus != null && NEXT_STATUS.get(fromStatus) == toStatus;
  }

  // Null when the batch has no further action (Exported or unknown)
  public static String nextAction(String status) {
    return NEXT_ACTION.get(status);
  }

  public override void onValidate() {
    for (Payout_Batch__c batch : (List<Payout_Batch__c>) Records) {
      validatePeriod(batch);
      if (batch.Status__c != STATUS_DRAFT) {
        fail(
          batch,
          Payout_Batch__c.Status__c,
          'A payout batch must start as Draft.'
        );
      }
    }
  }

  public override void onValidate(Map<Id, SObject> existingRecords) {
    for (Payout_Batch__c batch : (List<Payout_Batch__c>) Records) {
      Payout_Batch__c old = (Payout_Batch__c) existingRecords.get(batch.Id);
      validatePeriod(batch);
      if (
        batch.Status__c != old.Status__c &&
        !isAllowedTransition(old.Status__c, batch.Status__c)
      ) {
        fail(
          batch,
          Payout_Batch__c.Status__c,
          'Status cannot change from ' +
            old.Status__c +
            ' to ' +
            batch.Status__c +
            '.'
        );
      }
      Boolean periodChanged =
        batch.Period_Start__c != old.Period_Start__c ||
        batch.Period_End__c != old.Period_End__c;
      if (periodChanged && old.Status__c != STATUS_DRAFT) {
        fail(
          batch,
          Payout_Batch__c.Period_Start__c,
          'The period can only change while the batch is Draft.'
        );
      }
      // Each field is written only by its own status step (prepare and ERP export)
      if (
        batch.Total_Amount__c != old.Total_Amount__c &&
        !isStep(old, batch, STATUS_DRAFT, STATUS_PENDING_APPROVAL)
      ) {
        fail(
          batch,
          Payout_Batch__c.Total_Amount__c,
          'Total Amount can only change when the batch moves from Draft to Pending Approval.'
        );
      }
      if (
        batch.ERP_Reference__c != old.ERP_Reference__c &&
        !isStep(old, batch, STATUS_PAID, STATUS_EXPORTED)
      ) {
        fail(
          batch,
          Payout_Batch__c.ERP_Reference__c,
          'ERP Reference can only change when the batch moves from Paid to Exported.'
        );
      }
    }
  }

  private static Boolean isStep(
    Payout_Batch__c old,
    Payout_Batch__c batch,
    String fromStatus,
    String toStatus
  ) {
    return old.Status__c == fromStatus && batch.Status__c == toStatus;
  }

  private void validatePeriod(Payout_Batch__c batch) {
    if (batch.Period_Start__c == null) {
      fail(batch, Payout_Batch__c.Period_Start__c, 'Period Start is required.');
    }
    if (batch.Period_End__c == null) {
      fail(batch, Payout_Batch__c.Period_End__c, 'Period End is required.');
    }
    if (
      batch.Period_Start__c != null &&
      batch.Period_End__c != null &&
      batch.Period_Start__c > batch.Period_End__c
    ) {
      fail(
        batch,
        Payout_Batch__c.Period_End__c,
        'Period End must be on or after Period Start.'
      );
    }
  }

  private void fail(Payout_Batch__c batch, SObjectField field, String message) {
    batch.addError(field, error(message, batch, field));
  }

  public class Constructor implements fflib_SObjectDomain.IConstructable {
    public fflib_SObjectDomain construct(List<SObject> records) {
      return new PayoutBatches(records);
    }
  }
}
