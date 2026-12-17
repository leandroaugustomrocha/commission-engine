public interface IPayoutBatchesSelector extends fflib_ISObjectSelector {
  List<Payout_Batch__c> selectById(Set<Id> ids);
}
