@IsTest
private class ErpPayoutClientImplTest {
  private static final String BODY = '{"batch":"PAY-0004"}';

  private class ErpMock implements HttpCalloutMock {
    private final Integer statusCode;
    private final String responseBody;
    private final Boolean fail;
    public HttpRequest received;

    ErpMock(Integer statusCode, String responseBody, Boolean fail) {
      this.statusCode = statusCode;
      this.responseBody = responseBody;
      this.fail = fail;
    }

    public HttpResponse respond(HttpRequest request) {
      received = request;
      if (fail) {
        throw new CalloutException('Read timed out');
      }
      HttpResponse response = new HttpResponse();
      response.setStatusCode(statusCode);
      response.setBody(responseBody);
      return response;
    }
  }

  @IsTest
  static void send_200WithEchoedId_successWithThatReference() {
    // Arrange
    ErpMock mock = new ErpMock(200, '{"json":{"id":"ERP-123"}}', false);
    Test.setMock(HttpCalloutMock.class, mock);

    // Act
    ErpResponse response = client().send(BODY);

    // Assert
    Assert.isTrue(response.success, 'success');
    Assert.areEqual(200, response.statusCode, 'statusCode');
    Assert.areEqual('ERP-123', response.reference, 'reference from json.id');
    Assert.areEqual('POST', mock.received.getMethod(), 'method');
    Assert.areEqual(
      'callout:ERP_API/post',
      mock.received.getEndpoint(),
      'endpoint'
    );
    Assert.areEqual(
      'application/json',
      mock.received.getHeader('Content-Type'),
      'Content-Type'
    );
    Assert.areEqual(BODY, mock.received.getBody(), 'body');
  }

  @IsTest
  static void send_200WithoutId_successWithGeneratedReference() {
    // Arrange: httpbin echoes our payload, which has no id
    Test.setMock(
      HttpCalloutMock.class,
      new ErpMock(200, '{"json":' + BODY + '}', false)
    );

    // Act
    ErpResponse response = client().send(BODY);

    // Assert
    Assert.isTrue(response.success, 'success');
    Assert.isTrue(
      response.reference.startsWith('HTTPBIN-'),
      'Generated reference: ' + response.reference
    );
  }

  @IsTest
  static void send_200WithPlainTextBody_successWithGeneratedReference() {
    // Arrange
    Test.setMock(HttpCalloutMock.class, new ErpMock(200, 'OK', false));

    // Act
    ErpResponse response = client().send(BODY);

    // Assert
    Assert.isTrue(response.success, 'success');
    Assert.isTrue(
      response.reference.startsWith('HTTPBIN-'),
      'Generated reference: ' + response.reference
    );
  }

  @IsTest
  static void send_500_failureWithoutReference() {
    // Arrange
    Test.setMock(
      HttpCalloutMock.class,
      new ErpMock(500, 'Internal Server Error', false)
    );

    // Act
    ErpResponse response = client().send(BODY);

    // Assert
    Assert.isFalse(response.success, 'success');
    Assert.areEqual(500, response.statusCode, 'statusCode');
    Assert.areEqual('Internal Server Error', response.body, 'body');
    Assert.isNull(response.reference, 'No reference on failure');
  }

  @IsTest
  static void send_noAnswer_failureWithErrorMessage() {
    // Arrange
    Test.setMock(HttpCalloutMock.class, new ErpMock(null, null, true));

    // Act
    ErpResponse response = client().send(BODY);

    // Assert
    Assert.isFalse(response.success, 'success');
    Assert.isNull(response.statusCode, 'No status without an answer');
    Assert.areEqual('Read timed out', response.body, 'Error message is kept');
  }

  // Through the factory, so the registration in Application is covered too
  private static IErpPayoutClient client() {
    return (IErpPayoutClient) Application.Service.newInstance(
      IErpPayoutClient.class
    );
  }
}
