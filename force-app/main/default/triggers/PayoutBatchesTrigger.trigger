trigger PayoutBatchesTrigger on Payout_Batch__c(after insert, after update) {
  fflib_SObjectDomain.triggerHandler(PayoutBatches.class);
}
