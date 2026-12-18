// Builds the JSON sent to the ERP for a payout batch. Pure: no SOQL, DML or callout.
public inherited sharing class PayoutExportPayload {
  // One line per seller with the net of their entries (reversals are negative, so they subtract)
  public static String build(
    Payout_Batch__c batch,
    List<Commission__c> commissions
  ) {
    Map<Id, Decimal> amountBySeller = new Map<Id, Decimal>();
    Decimal total = 0;
    for (Commission__c entry : commissions) {
      Decimal amount = entry.Amount__c ?? 0;
      amountBySeller.put(
        entry.Seller__c,
        (amountBySeller.get(entry.Seller__c) ?? 0) + amount
      );
      total += amount;
    }

    JSONGenerator json = JSON.createGenerator(false);
    json.writeStartObject();
    json.writeStringField('batch', batch.Name);
    json.writeStringField('periodStart', String.valueOf(batch.Period_Start__c));
    json.writeStringField('periodEnd', String.valueOf(batch.Period_End__c));
    json.writeNumberField('total', total.setScale(2));
    json.writeFieldName('lines');
    json.writeStartArray();
    for (Id sellerId : amountBySeller.keySet()) {
      json.writeStartObject();
      json.writeStringField('sellerId', sellerId);
      json.writeNumberField('amount', amountBySeller.get(sellerId).setScale(2));
      json.writeEndObject();
    }
    json.writeEndArray();
    json.writeEndObject();
    return json.getAsString();
  }
}
