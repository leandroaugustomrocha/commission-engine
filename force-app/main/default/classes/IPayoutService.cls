public interface IPayoutService {
  void prepare(Id batchId);
  void approve(Id batchId);
  void markPaid(Id batchId);
  PayoutBatchSummary getSummary(Id batchId);
  void runAction(Id batchId, String action);
}
