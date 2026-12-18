public inherited sharing class PayoutServiceImpl implements IPayoutService {
  // Binds every Calculated, unbatched entry of the period (commissions and reversals) and totals them
  public void prepare(Id batchId) {
    Payout_Batch__c batch = batchIn(batchId, PayoutBatches.STATUS_DRAFT);
    fflib_ISObjectUnitOfWork uow = Application.UnitOfWork.newInstance();

    Decimal total = 0;
    for (
      Commission__c entry : CommissionsSelector.newInstance()
        .selectUnbatchedCalculatedByPeriod(
          batch.Period_Start__c,
          batch.Period_End__c
        )
    ) {
      total += entry.Amount__c ?? 0;
      uow.registerDirty(
        new Commission__c(Id = entry.Id, Payout_Batch__c = batch.Id)
      );
    }
    uow.registerDirty(
      new Payout_Batch__c(
        Id = batch.Id,
        Total_Amount__c = total,
        Status__c = PayoutBatches.STATUS_PENDING_APPROVAL
      )
    );
    uow.commitWork();
  }

  public void approve(Id batchId) {
    advance(
      batchIn(batchId, PayoutBatches.STATUS_PENDING_APPROVAL),
      PayoutBatches.STATUS_APPROVED
    );
  }

  public void markPaid(Id batchId) {
    advance(
      batchIn(batchId, PayoutBatches.STATUS_APPROVED),
      PayoutBatches.STATUS_PAID
    );
  }

  // Queues the ERP call; the job moves the batch to Exported when the ERP accepts it
  public void export(Id batchId) {
    batchIn(batchId, PayoutBatches.STATUS_PAID);
    System.enqueueJob(new PayoutExportJob(batchId));
  }

  // Read only: what the payout screen shows and which action it offers
  public PayoutBatchSummary getSummary(Id batchId) {
    Payout_Batch__c batch = batchById(batchId);
    PayoutBatchSummary summary = new PayoutBatchSummary();
    summary.status = batch.Status__c;
    summary.totalAmount = batch.Total_Amount__c ?? 0;
    summary.commissionCount = CommissionsSelector.newInstance()
      .selectByPayoutBatchIds(new Set<Id>{ batch.Id })
      .size();
    summary.nextAction = PayoutBatches.nextAction(batch.Status__c);
    return summary;
  }

  public void runAction(Id batchId, String action) {
    switch on action {
      when 'prepare' {
        prepare(batchId);
      }
      when 'approve' {
        approve(batchId);
      }
      when 'markPaid' {
        markPaid(batchId);
      }
      when 'export' {
        export(batchId);
      }
      when else {
        throw new PayoutService.PayoutServiceException(
          'Ação desconhecida: ' + action + '.'
        );
      }
    }
  }

  // Batch and its entries move to the same status in one commit
  private static void advance(Payout_Batch__c batch, String newStatus) {
    fflib_ISObjectUnitOfWork uow = Application.UnitOfWork.newInstance();
    for (
      Commission__c entry : CommissionsSelector.newInstance()
        .selectByPayoutBatchIds(new Set<Id>{ batch.Id })
    ) {
      uow.registerDirty(
        new Commission__c(Id = entry.Id, Status__c = newStatus)
      );
    }
    uow.registerDirty(
      new Payout_Batch__c(Id = batch.Id, Status__c = newStatus)
    );
    uow.commitWork();
  }

  // Friendly check before any DML; the PayoutBatches domain enforces the same order as the last line of defense
  private static Payout_Batch__c batchIn(Id batchId, String requiredStatus) {
    Payout_Batch__c batch = batchById(batchId);
    if (batch.Status__c != requiredStatus) {
      throw new PayoutService.PayoutServiceException(
        'O lote ' +
          batch.Name +
          ' está com status ' +
          batch.Status__c +
          '; esta ação exige status ' +
          requiredStatus +
          '.'
      );
    }
    return batch;
  }

  private static Payout_Batch__c batchById(Id batchId) {
    List<Payout_Batch__c> batches = batchId == null
      ? new List<Payout_Batch__c>()
      : PayoutBatchesSelector.newInstance().selectById(new Set<Id>{ batchId });
    if (batches.isEmpty()) {
      throw new PayoutService.PayoutServiceException(
        'Lote de pagamento não encontrado.'
      );
    }
    return batches[0];
  }
}
