// Sends a Paid batch to the ERP outside the user's transaction, so the screen does not wait for the ERP
public with sharing class PayoutExportJob implements Queueable, Database.AllowsCallouts {
  private static final Integer BODY_LENGTH = 32768;
  private final Id batchId;

  public PayoutExportJob(Id batchId) {
    this.batchId = batchId;
  }

  public void execute(QueueableContext context) {
    List<Payout_Batch__c> batches = PayoutBatchesSelector.newInstance()
      .selectById(new Set<Id>{ batchId });
    // A second click queues a second job; only a batch still Paid is sent, so the ERP never gets it twice
    if (
      batches.isEmpty() || batches[0].Status__c != PayoutBatches.STATUS_PAID
    ) {
      return;
    }
    Payout_Batch__c batch = batches[0];
    String body = PayoutExportPayload.build(
      batch,
      CommissionsSelector.newInstance()
        .selectByPayoutBatchIds(new Set<Id>{ batch.Id })
    );
    ErpResponse response = ((IErpPayoutClient) Application.Service.newInstance(
        IErpPayoutClient.class
      ))
      .send(body);

    // DML only after the callout: Apex does not allow a callout after uncommitted work
    fflib_ISObjectUnitOfWork uow = Application.UnitOfWork.newInstance();
    uow.registerNew(
      new Integration_Log__c(
        Payout_Batch__c = batch.Id,
        Endpoint__c = ErpPayoutClientImpl.ENDPOINT,
        Request_Body__c = body.left(BODY_LENGTH),
        Response_Body__c = response.body?.left(BODY_LENGTH),
        Status_Code__c = response.statusCode,
        Success__c = response.success == true
      )
    );
    if (response.success == true) {
      uow.registerDirty(
        new Payout_Batch__c(
          Id = batch.Id,
          Status__c = PayoutBatches.STATUS_EXPORTED,
          ERP_Reference__c = response.reference
        )
      );
    }
    uow.commitWork();
  }
}
