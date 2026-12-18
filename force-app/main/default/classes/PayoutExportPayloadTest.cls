@IsTest
private class PayoutExportPayloadTest {
  private static final Id SELLER_A = fflib_IDGenerator.generate(
    User.SObjectType
  );
  private static final Id SELLER_B = fflib_IDGenerator.generate(
    User.SObjectType
  );

  @IsTest
  static void build_twoSellersWithReversal_oneNetLinePerSeller() {
    // Arrange: A = 100 + 125 - 50 = 175, B = 100
    List<Commission__c> entries = new List<Commission__c>{
      entry(SELLER_A, 100),
      entry(SELLER_B, 100),
      entry(SELLER_A, 125),
      entry(SELLER_A, -50)
    };

    // Act
    String payload = PayoutExportPayload.build(batch(), entries);

    // Assert
    Assert.areEqual(
      '{"batch":"PAY-0004","periodStart":"2026-12-01","periodEnd":"2026-12-31","total":275.00,' +
        '"lines":[{"sellerId":"' +
        SELLER_A +
        '","amount":175.00},{"sellerId":"' +
        SELLER_B +
        '","amount":100.00}]}',
      payload,
      'Payload format'
    );
  }

  @IsTest
  static void build_200Entries_totalMatchesSumOfLines() {
    // Arrange: 100 entries of 10 per seller, one 5 reversal for A
    List<Commission__c> entries = new List<Commission__c>();
    for (Integer i = 0; i < 199; i++) {
      entries.add(entry(Math.mod(i, 2) == 0 ? SELLER_A : SELLER_B, 10));
    }
    entries.add(entry(SELLER_A, -5));

    // Act
    Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(
      PayoutExportPayload.build(batch(), entries)
    );

    // Assert: A = 100 x 10 - 5 = 995, B = 99 x 10 = 990
    Map<String, Decimal> amountBySeller = new Map<String, Decimal>();
    for (Object line : (List<Object>) payload.get('lines')) {
      Map<String, Object> fields = (Map<String, Object>) line;
      amountBySeller.put(
        (String) fields.get('sellerId'),
        (Decimal) fields.get('amount')
      );
    }
    Assert.areEqual(2, amountBySeller.size(), 'One line per seller');
    Assert.areEqual(995, amountBySeller.get(SELLER_A), 'Reversal subtracts');
    Assert.areEqual(990, amountBySeller.get(SELLER_B), 'Seller B');
    Assert.areEqual(1985, (Decimal) payload.get('total'), 'Total');
  }

  @IsTest
  static void build_noCommissions_emptyLinesAndZeroTotal() {
    // Act
    Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(
      PayoutExportPayload.build(batch(), new List<Commission__c>())
    );

    // Assert
    Assert.areEqual('PAY-0004', payload.get('batch'), 'batch');
    Assert.areEqual(0, (Decimal) payload.get('total'), 'total');
    Assert.isTrue(((List<Object>) payload.get('lines')).isEmpty(), 'lines');
  }

  private static Payout_Batch__c batch() {
    return (Payout_Batch__c) fflib_ApexMocksUtils.setReadOnlyFields(
      new Payout_Batch__c(
        Period_Start__c = Date.newInstance(2026, 12, 1),
        Period_End__c = Date.newInstance(2026, 12, 31)
      ),
      Payout_Batch__c.class,
      new Map<SObjectField, Object>{ Payout_Batch__c.Name => 'PAY-0004' }
    );
  }

  private static Commission__c entry(Id sellerId, Decimal amount) {
    return new Commission__c(Seller__c = sellerId, Amount__c = amount);
  }
}
