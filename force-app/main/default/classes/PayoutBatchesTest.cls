@IsTest
private class PayoutBatchesTest {
  private static final Integer RECORD_COUNT = 200;
  private static final Date START_DATE = Date.newInstance(2026, 7, 1);
  private static final Date END_DATE = Date.newInstance(2026, 7, 31);

  // ---------- insert ----------

  @IsTest
  static void onValidate_insertDraftWithPeriod_noErrors() {
    assertErrorsOnInsert(
      batches(PayoutBatches.STATUS_DRAFT, START_DATE, END_DATE),
      null
    );
  }

  @IsTest
  static void onValidate_insertWithoutPeriodStart_errorOnPeriodStart() {
    assertErrorsOnInsert(
      batches(PayoutBatches.STATUS_DRAFT, null, END_DATE),
      Payout_Batch__c.Period_Start__c
    );
  }

  @IsTest
  static void onValidate_insertWithoutPeriodEnd_errorOnPeriodEnd() {
    assertErrorsOnInsert(
      batches(PayoutBatches.STATUS_DRAFT, START_DATE, null),
      Payout_Batch__c.Period_End__c
    );
  }

  @IsTest
  static void onValidate_insertStartAfterEnd_errorOnPeriodEnd() {
    assertErrorsOnInsert(
      batches(PayoutBatches.STATUS_DRAFT, END_DATE, START_DATE),
      Payout_Batch__c.Period_End__c
    );
  }

  @IsTest
  static void onValidate_insertNotDraft_errorOnStatus() {
    assertErrorsOnInsert(
      batches(PayoutBatches.STATUS_APPROVED, START_DATE, END_DATE),
      Payout_Batch__c.Status__c
    );
  }

  // ---------- valid transitions ----------

  @IsTest
  static void onValidate_draftToPendingApproval_noErrors() {
    assertTransition(
      PayoutBatches.STATUS_DRAFT,
      PayoutBatches.STATUS_PENDING_APPROVAL,
      null
    );
  }

  @IsTest
  static void onValidate_pendingApprovalToApproved_noErrors() {
    assertTransition(
      PayoutBatches.STATUS_PENDING_APPROVAL,
      PayoutBatches.STATUS_APPROVED,
      null
    );
  }

  @IsTest
  static void onValidate_approvedToPaid_noErrors() {
    assertTransition(
      PayoutBatches.STATUS_APPROVED,
      PayoutBatches.STATUS_PAID,
      null
    );
  }

  @IsTest
  static void onValidate_paidToExported_noErrors() {
    assertTransition(
      PayoutBatches.STATUS_PAID,
      PayoutBatches.STATUS_EXPORTED,
      null
    );
  }

  @IsTest
  static void onValidate_statusUnchanged_noErrors() {
    assertTransition(
      PayoutBatches.STATUS_APPROVED,
      PayoutBatches.STATUS_APPROVED,
      null
    );
  }

  // ---------- invalid transitions ----------

  @IsTest
  static void onValidate_draftToPaid_errorOnStatus() {
    assertTransition(
      PayoutBatches.STATUS_DRAFT,
      PayoutBatches.STATUS_PAID,
      Payout_Batch__c.Status__c
    );
  }

  @IsTest
  static void onValidate_paidToDraft_errorOnStatus() {
    assertTransition(
      PayoutBatches.STATUS_PAID,
      PayoutBatches.STATUS_DRAFT,
      Payout_Batch__c.Status__c
    );
  }

  @IsTest
  static void onValidate_approvedToDraft_errorOnStatus() {
    assertTransition(
      PayoutBatches.STATUS_APPROVED,
      PayoutBatches.STATUS_DRAFT,
      Payout_Batch__c.Status__c
    );
  }

  @IsTest
  static void onValidate_exportedToPaid_errorOnStatus() {
    assertTransition(
      PayoutBatches.STATUS_EXPORTED,
      PayoutBatches.STATUS_PAID,
      Payout_Batch__c.Status__c
    );
  }

  // ---------- period changes ----------

  @IsTest
  static void onValidate_periodChangeInDraft_noErrors() {
    assertPeriodChange(PayoutBatches.STATUS_DRAFT, null);
  }

  @IsTest
  static void onValidate_periodChangeOutsideDraft_errorOnPeriodStart() {
    assertPeriodChange(
      PayoutBatches.STATUS_PENDING_APPROVAL,
      Payout_Batch__c.Period_Start__c
    );
  }

  // ---------- fields written by a status step ----------

  @IsTest
  static void onValidate_totalChangeWithDraftToPendingApproval_noErrors() {
    assertFieldChange(
      PayoutBatches.STATUS_DRAFT,
      PayoutBatches.STATUS_PENDING_APPROVAL,
      Payout_Batch__c.Total_Amount__c,
      100,
      null
    );
  }

  @IsTest
  static void onValidate_totalChangeWithoutStatusChange_errorOnTotal() {
    assertFieldChange(
      PayoutBatches.STATUS_DRAFT,
      PayoutBatches.STATUS_DRAFT,
      Payout_Batch__c.Total_Amount__c,
      100,
      Payout_Batch__c.Total_Amount__c
    );
  }

  @IsTest
  static void onValidate_totalChangeWithPendingApprovalToApproved_errorOnTotal() {
    assertFieldChange(
      PayoutBatches.STATUS_PENDING_APPROVAL,
      PayoutBatches.STATUS_APPROVED,
      Payout_Batch__c.Total_Amount__c,
      100,
      Payout_Batch__c.Total_Amount__c
    );
  }

  @IsTest
  static void onValidate_erpReferenceChangeWithPaidToExported_noErrors() {
    assertFieldChange(
      PayoutBatches.STATUS_PAID,
      PayoutBatches.STATUS_EXPORTED,
      Payout_Batch__c.ERP_Reference__c,
      'ERP-1',
      null
    );
  }

  @IsTest
  static void onValidate_erpReferenceChangeWithoutStatusChange_errorOnErpReference() {
    assertFieldChange(
      PayoutBatches.STATUS_EXPORTED,
      PayoutBatches.STATUS_EXPORTED,
      Payout_Batch__c.ERP_Reference__c,
      'ERP-2',
      Payout_Batch__c.ERP_Reference__c
    );
  }

  @IsTest
  static void onValidate_erpReferenceChangeWithApprovedToPaid_errorOnErpReference() {
    assertFieldChange(
      PayoutBatches.STATUS_APPROVED,
      PayoutBatches.STATUS_PAID,
      Payout_Batch__c.ERP_Reference__c,
      'ERP-1',
      Payout_Batch__c.ERP_Reference__c
    );
  }

  @IsTest
  static void nextAction_everyStatus_returnsServiceActionOrNull() {
    Map<String, String> expected = new Map<String, String>{
      PayoutBatches.STATUS_DRAFT => 'prepare',
      PayoutBatches.STATUS_PENDING_APPROVAL => 'approve',
      PayoutBatches.STATUS_APPROVED => 'markPaid',
      PayoutBatches.STATUS_PAID => 'export',
      PayoutBatches.STATUS_EXPORTED => null,
      'Unknown' => null
    };
    for (String status : expected.keySet()) {
      Assert.areEqual(
        expected.get(status),
        PayoutBatches.nextAction(status),
        'Next action for ' + status
      );
    }
    Assert.isNull(PayoutBatches.nextAction(null), 'Next action for null');
  }

  @IsTest
  static void newInstance_records_returnsPayoutBatchesDomain() {
    Assert.isInstanceOfType(
      PayoutBatches.newInstance(
        new List<Payout_Batch__c>{ new Payout_Batch__c() }
      ),
      PayoutBatches.class,
      'Application.Domain must build a PayoutBatches domain'
    );
  }

  // ---------- helpers ----------

  private static void assertTransition(
    String fromStatus,
    String toStatus,
    SObjectField expectedField
  ) {
    List<Payout_Batch__c> records = batches(toStatus, START_DATE, END_DATE);
    fflib_SObjectDomain.Test.Database.onUpdate(
      records,
      existing(records, fromStatus, START_DATE)
    );
    fflib_SObjectDomain.triggerHandler(PayoutBatches.class);
    assertErrors(expectedField);
  }

  // The field goes from empty to newValue together with the fromStatus -> toStatus change
  private static void assertFieldChange(
    String fromStatus,
    String toStatus,
    SObjectField field,
    Object newValue,
    SObjectField expectedField
  ) {
    List<Payout_Batch__c> records = batches(toStatus, START_DATE, END_DATE);
    Map<Id, SObject> existing = existing(records, fromStatus, START_DATE);
    for (Payout_Batch__c batch : records) {
      batch.put(field, newValue);
    }
    fflib_SObjectDomain.Test.Database.onUpdate(records, existing);
    fflib_SObjectDomain.triggerHandler(PayoutBatches.class);
    assertErrors(expectedField);
  }

  private static void assertPeriodChange(
    String status,
    SObjectField expectedField
  ) {
    List<Payout_Batch__c> records = batches(status, START_DATE, END_DATE);
    fflib_SObjectDomain.Test.Database.onUpdate(
      records,
      existing(records, status, START_DATE.addMonths(-1))
    );
    fflib_SObjectDomain.triggerHandler(PayoutBatches.class);
    assertErrors(expectedField);
  }

  private static Map<Id, SObject> existing(
    List<Payout_Batch__c> records,
    String oldStatus,
    Date oldStart
  ) {
    Map<Id, SObject> existing = new Map<Id, SObject>();
    for (Payout_Batch__c batch : records) {
      batch.Id = fflib_IDGenerator.generate(Payout_Batch__c.SObjectType);
      Payout_Batch__c old = batch.clone(true);
      old.Status__c = oldStatus;
      old.Period_Start__c = oldStart;
      existing.put(batch.Id, old);
    }
    return existing;
  }

  private static List<Payout_Batch__c> batches(
    String status,
    Date startDate,
    Date endDate
  ) {
    List<Payout_Batch__c> records = new List<Payout_Batch__c>();
    for (Integer i = 0; i < RECORD_COUNT; i++) {
      records.add(
        new Payout_Batch__c(
          Status__c = status,
          Period_Start__c = startDate,
          Period_End__c = endDate
        )
      );
    }
    return records;
  }

  private static void assertErrorsOnInsert(
    List<Payout_Batch__c> records,
    SObjectField expectedField
  ) {
    fflib_SObjectDomain.Test.Database.onInsert(records);
    fflib_SObjectDomain.triggerHandler(PayoutBatches.class);
    assertErrors(expectedField);
  }

  // expectedField null = no errors; otherwise exactly one error per record, all on that field
  private static void assertErrors(SObjectField expectedField) {
    List<fflib_SObjectDomain.Error> errors = fflib_SObjectDomain.Errors.getAll();
    Assert.areEqual(
      expectedField == null ? 0 : RECORD_COUNT,
      errors.size(),
      'Unexpected number of errors'
    );
    for (fflib_SObjectDomain.Error e : errors) {
      Assert.areEqual(
        expectedField,
        ((fflib_SObjectDomain.FieldError) e).field,
        'Error on wrong field'
      );
    }
  }
}
