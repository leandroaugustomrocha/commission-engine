public interface IPayoutService {
  void prepare(Id batchId);
  void approve(Id batchId);
  void markPaid(Id batchId);
}
