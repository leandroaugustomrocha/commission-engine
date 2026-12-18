public inherited sharing class ErpPayoutClientImpl implements IErpPayoutClient {
  public static final String ENDPOINT = 'callout:ERP_API/post';
  private static final Integer TIMEOUT_MS = 20000;
  private static final Integer REFERENCE_LENGTH = 50;

  public ErpResponse send(String jsonBody) {
    HttpRequest request = new HttpRequest();
    request.setEndpoint(ENDPOINT);
    request.setMethod('POST');
    request.setHeader('Content-Type', 'application/json');
    request.setTimeout(TIMEOUT_MS);
    request.setBody(jsonBody);

    ErpResponse result = new ErpResponse();
    try {
      HttpResponse response = new Http().send(request);
      result.statusCode = response.getStatusCode();
      result.body = response.getBody();
      result.success = result.statusCode >= 200 && result.statusCode < 300;
    } catch (CalloutException e) {
      // No answer: reported as a failure so the job logs it and the batch stays Paid
      result.success = false;
      result.body = e.getMessage();
    }
    if (result.success) {
      result.reference = referenceFrom(result.body).left(REFERENCE_LENGTH);
    }
    return result;
  }

  // httpbin echoes the posted JSON under "json"; a real ERP would return its own id there
  private static String referenceFrom(String body) {
    try {
      Object echoed = ((Map<String, Object>) JSON.deserializeUntyped(body))
        .get('json');
      if (echoed instanceof Map<String, Object>) {
        Object id = ((Map<String, Object>) echoed).get('id');
        if (id != null) {
          return String.valueOf(id);
        }
      }
    } catch (Exception e) {
      // Body is not a JSON object: fall back to a generated reference
    }
    return 'HTTPBIN-' + System.now().getTime();
  }
}
