@IsTest
private class PayoutServiceImplTest {
  private static final Date START_DATE = Date.newInstance(2026, 7, 1);
  private static final Date END_DATE = Date.newInstance(2026, 7, 31);

  private static fflib_ApexMocks mocks = new fflib_ApexMocks();
  private static fflib_ISObjectUnitOfWork uowMock = (fflib_ISObjectUnitOfWork) mocks.mock(
    fflib_ISObjectUnitOfWork.class
  );
  private static IPayoutBatchesSelector batchSelectorMock = (IPayoutBatchesSelector) mocks.mock(
    IPayoutBatchesSelector.class
  );
  private static ICommissionsSelector commissionSelectorMock = (ICommissionsSelector) mocks.mock(
    ICommissionsSelector.class
  );

  private static Id batchId = fflib_IDGenerator.generate(
    Payout_Batch__c.SObjectType
  );

  // ---------- prepare ----------

  @IsTest
  static void prepare_draftWithCommissionsAndReversal_bindsAllAndTotals() {
    // Arrange: 100 + 50 - 50 = 100
    List<Commission__c> entries = new List<Commission__c>{
      entry(100),
      entry(50),
      entry(-50)
    };
    stub(batch(PayoutBatches.STATUS_DRAFT), entries);

    // Act
    PayoutService.prepare(batchId);

    // Assert
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 3))
      .registerDirty(
        fflib_Match.sObjectWith(
          new Map<SObjectField, Object>{
            Commission__c.Payout_Batch__c => batchId
          }
        )
      );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1))
      .registerDirty(
        fflib_Match.sObjectWith(
          new Map<SObjectField, Object>{
            Payout_Batch__c.Id => batchId,
            Payout_Batch__c.Total_Amount__c => 100,
            Payout_Batch__c.Status__c => 'Pending Approval'
          }
        )
      );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
  }

  @IsTest
  static void prepare_draftWithoutEntries_pendingApprovalWithZeroTotal() {
    // Arrange
    stub(batch(PayoutBatches.STATUS_DRAFT), new List<Commission__c>());

    // Act
    PayoutService.prepare(batchId);

    // Assert
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1))
      .registerDirty(
        fflib_Match.sObjectWith(
          new Map<SObjectField, Object>{
            Payout_Batch__c.Total_Amount__c => 0,
            Payout_Batch__c.Status__c => 'Pending Approval'
          }
        )
      );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
  }

  @IsTest
  static void prepare_batchNotDraft_throwsAndNeverCommits() {
    // Arrange
    stub(
      batch(PayoutBatches.STATUS_APPROVED),
      new List<Commission__c>{ entry(100) }
    );

    // Act
    String message = failureOf('prepare');

    // Assert
    Assert.areEqual(
      'O lote PAY-0001 está com status Approved; esta ação exige status Draft.',
      message,
      'Friendly message expected'
    );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .registerDirty(fflib_Match.anySObject());
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .commitWork();
  }

  @IsTest
  static void prepare_nullBatchId_throwsWithoutQuerying() {
    // Arrange
    stub(null, new List<Commission__c>());

    // Act
    String message;
    try {
      PayoutService.prepare(null);
    } catch (PayoutService.PayoutServiceException e) {
      message = e.getMessage();
    }

    // Assert
    Assert.areEqual(
      'Lote de pagamento não encontrado.',
      message,
      'Null Id must be reported'
    );
    ((IPayoutBatchesSelector) mocks.verify(batchSelectorMock, mocks.never()))
      .selectById((Set<Id>) fflib_Match.anyObject());
  }

  @IsTest
  static void prepare_batchNotFound_throws() {
    // Arrange
    stub(null, new List<Commission__c>());

    // Act
    String message = failureOf('prepare');

    // Assert
    Assert.areEqual(
      'Lote de pagamento não encontrado.',
      message,
      'Missing batch must be reported'
    );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .commitWork();
  }

  // ---------- approve ----------

  @IsTest
  static void approve_pendingApproval_approvesBatchAndEntries() {
    // Arrange
    stub(
      batch(PayoutBatches.STATUS_PENDING_APPROVAL),
      new List<Commission__c>{ entry(100), entry(-20) }
    );

    // Act
    PayoutService.approve(batchId);

    // Assert
    assertAdvancedTo('Approved', 2);
  }

  @IsTest
  static void approve_batchStillDraft_throwsAndNeverCommits() {
    // Arrange
    stub(batch(PayoutBatches.STATUS_DRAFT), new List<Commission__c>());

    // Act
    String message = failureOf('approve');

    // Assert
    Assert.isTrue(
      message.endsWith('esta ação exige status Pending Approval.'),
      message
    );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .commitWork();
  }

  // ---------- markPaid ----------

  @IsTest
  static void markPaid_approved_paysBatchAndEntries() {
    // Arrange
    stub(
      batch(PayoutBatches.STATUS_APPROVED),
      new List<Commission__c>{ entry(100), entry(50), entry(-50) }
    );

    // Act
    PayoutService.markPaid(batchId);

    // Assert
    assertAdvancedTo('Paid', 3);
  }

  @IsTest
  static void markPaid_batchNotApproved_throwsAndNeverCommits() {
    // Arrange
    stub(
      batch(PayoutBatches.STATUS_PENDING_APPROVAL),
      new List<Commission__c>()
    );

    // Act
    String message = failureOf('markPaid');

    // Assert
    Assert.isTrue(
      message.endsWith('esta ação exige status Approved.'),
      message
    );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .commitWork();
  }

  // ---------- getSummary ----------

  @IsTest
  static void getSummary_pendingBatch_returnsStatusTotalCountAndNextAction() {
    // Arrange
    Payout_Batch__c pending = batch(PayoutBatches.STATUS_PENDING_APPROVAL);
    pending.Total_Amount__c = 100;
    stub(pending, new List<Commission__c>{ entry(100), entry(50), entry(-50) });

    // Act
    PayoutBatchSummary summary = PayoutService.getSummary(batchId);

    // Assert
    Assert.areEqual('Pending Approval', summary.status, 'status');
    Assert.areEqual(100, summary.totalAmount, 'totalAmount');
    Assert.areEqual(3, summary.commissionCount, 'commissionCount');
    Assert.areEqual('approve', summary.nextAction, 'nextAction');
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .commitWork();
  }

  @IsTest
  static void getSummary_draftWithoutTotal_zeroTotalAndPrepare() {
    // Arrange
    stub(batch(PayoutBatches.STATUS_DRAFT), new List<Commission__c>());

    // Act
    PayoutBatchSummary summary = PayoutService.getSummary(batchId);

    // Assert
    Assert.areEqual(0, summary.totalAmount, 'A new batch has no total yet');
    Assert.areEqual(0, summary.commissionCount, 'commissionCount');
    Assert.areEqual('prepare', summary.nextAction, 'nextAction');
  }

  @IsTest
  static void getSummary_exportedBatch_noNextAction() {
    // Arrange
    stub(batch(PayoutBatches.STATUS_EXPORTED), new List<Commission__c>());

    // Act
    PayoutBatchSummary summary = PayoutService.getSummary(batchId);

    // Assert
    Assert.isNull(summary.nextAction, 'An exported batch offers no action');
  }

  @IsTest
  static void getSummary_batchNotFound_throws() {
    // Arrange
    stub(null, new List<Commission__c>());

    // Act
    String message;
    try {
      PayoutService.getSummary(batchId);
    } catch (PayoutService.PayoutServiceException e) {
      message = e.getMessage();
    }

    // Assert
    Assert.areEqual('Lote de pagamento não encontrado.', message, 'message');
  }

  // ---------- runAction ----------

  @IsTest
  static void runAction_prepare_preparesDraftBatch() {
    // Arrange
    stub(
      batch(PayoutBatches.STATUS_DRAFT),
      new List<Commission__c>{ entry(10) }
    );

    // Act
    PayoutService.runAction(batchId, 'prepare');

    // Assert
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1))
      .registerDirty(
        fflib_Match.sObjectWith(
          new Map<SObjectField, Object>{
            Payout_Batch__c.Total_Amount__c => 10,
            Payout_Batch__c.Status__c => 'Pending Approval'
          }
        )
      );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
  }

  @IsTest
  static void runAction_approve_approvesPendingBatch() {
    // Arrange
    stub(
      batch(PayoutBatches.STATUS_PENDING_APPROVAL),
      new List<Commission__c>{ entry(10) }
    );

    // Act
    PayoutService.runAction(batchId, 'approve');

    // Assert
    assertAdvancedTo('Approved', 1);
  }

  @IsTest
  static void runAction_markPaid_paysApprovedBatch() {
    // Arrange
    stub(
      batch(PayoutBatches.STATUS_APPROVED),
      new List<Commission__c>{ entry(10) }
    );

    // Act
    PayoutService.runAction(batchId, 'markPaid');

    // Assert
    assertAdvancedTo('Paid', 1);
  }

  @IsTest
  static void runAction_unknownAction_throwsAndNeverCommits() {
    // Arrange
    stub(batch(PayoutBatches.STATUS_DRAFT), new List<Commission__c>());

    // Act
    String message;
    try {
      PayoutService.runAction(batchId, 'archive');
    } catch (PayoutService.PayoutServiceException e) {
      message = e.getMessage();
    }

    // Assert
    Assert.areEqual('Ação desconhecida: archive.', message, 'message');
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .registerDirty(fflib_Match.anySObject());
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, mocks.never()))
      .commitWork();
  }

  // ---------- export ----------

  @IsTest
  static void export_batchNotPaid_throwsWithoutQueueing() {
    // Arrange
    stub(batch(PayoutBatches.STATUS_APPROVED), new List<Commission__c>());

    // Act
    String message;
    try {
      PayoutService.export(batchId);
    } catch (PayoutService.PayoutServiceException e) {
      message = e.getMessage();
    }

    // Assert
    Assert.areEqual(
      'O lote PAY-0001 está com status Approved; esta ação exige status Paid.',
      message,
      'Only a Paid batch can be sent to the ERP'
    );
    Assert.areEqual(0, Limits.getQueueableJobs(), 'No job may be queued');
  }

  @IsTest
  static void runAction_exportOnExportedBatch_throwsWithoutQueueing() {
    // Arrange
    stub(batch(PayoutBatches.STATUS_EXPORTED), new List<Commission__c>());

    // Act
    String message;
    try {
      PayoutService.runAction(batchId, 'export');
    } catch (PayoutService.PayoutServiceException e) {
      message = e.getMessage();
    }

    // Assert
    Assert.isTrue(
      message?.endsWith('esta ação exige status Paid.'),
      'runAction must route export to the Paid check: ' + message
    );
    Assert.areEqual(0, Limits.getQueueableJobs(), 'No job may be queued');
  }

  // ---------- helpers ----------

  private static void assertAdvancedTo(String status, Integer entryCount) {
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, entryCount))
      .registerDirty(
        fflib_Match.sObjectWith(
          new Map<SObjectField, Object>{ Commission__c.Status__c => status }
        )
      );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1))
      .registerDirty(
        fflib_Match.sObjectWith(
          new Map<SObjectField, Object>{
            Payout_Batch__c.Id => batchId,
            Payout_Batch__c.Status__c => status
          }
        )
      );
    ((fflib_ISObjectUnitOfWork) mocks.verify(uowMock, 1)).commitWork();
  }

  private static String failureOf(String action) {
    try {
      if (action == 'prepare') {
        PayoutService.prepare(batchId);
      } else if (action == 'approve') {
        PayoutService.approve(batchId);
      } else {
        PayoutService.markPaid(batchId);
      }
    } catch (PayoutService.PayoutServiceException e) {
      return e.getMessage();
    }
    Assert.fail('Expected a PayoutServiceException from ' + action);
    return null;
  }

  // batch null = not found
  private static void stub(Payout_Batch__c batch, List<Commission__c> entries) {
    mocks.startStubbing();
    mocks.when(batchSelectorMock.sObjectType())
      .thenReturn(Payout_Batch__c.SObjectType);
    mocks.when(commissionSelectorMock.sObjectType())
      .thenReturn(Commission__c.SObjectType);
    mocks.when(batchSelectorMock.selectById(new Set<Id>{ batchId }))
      .thenReturn(
        batch == null
          ? new List<Payout_Batch__c>()
          : new List<Payout_Batch__c>{ batch }
      );
    mocks.when(
        commissionSelectorMock.selectUnbatchedCalculatedByPeriod(
          START_DATE,
          END_DATE
        )
      )
      .thenReturn(entries);
    mocks.when(
        commissionSelectorMock.selectByPayoutBatchIds(new Set<Id>{ batchId })
      )
      .thenReturn(entries);
    mocks.stopStubbing();

    Application.UnitOfWork.setMock(uowMock);
    Application.Selector.setMock(batchSelectorMock);
    Application.Selector.setMock(commissionSelectorMock);
  }

  private static Payout_Batch__c batch(String status) {
    // Name is an auto number (read-only), so it is set through deserialization
    return (Payout_Batch__c) fflib_ApexMocksUtils.setReadOnlyFields(
      new Payout_Batch__c(
        Id = batchId,
        Status__c = status,
        Period_Start__c = START_DATE,
        Period_End__c = END_DATE
      ),
      Payout_Batch__c.class,
      new Map<SObjectField, Object>{ Payout_Batch__c.Name => 'PAY-0001' }
    );
  }

  private static Commission__c entry(Decimal amount) {
    return new Commission__c(
      Id = fflib_IDGenerator.generate(Commission__c.SObjectType),
      Amount__c = amount,
      Type__c = amount < 0 ? 'Reversal' : 'Commission',
      Status__c = 'Calculated'
    );
  }
}
