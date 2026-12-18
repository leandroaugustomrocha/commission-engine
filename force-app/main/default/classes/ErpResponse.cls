// Outcome of one call to the ERP
public class ErpResponse {
  // Null when no answer arrived (timeout, connection error)
  public Integer statusCode;
  // Response body, or the error message when no answer arrived
  public String body;
  // True for a 2xx status code
  public Boolean success;
  // ERP code of the payout; set only on success
  public String reference;
}
