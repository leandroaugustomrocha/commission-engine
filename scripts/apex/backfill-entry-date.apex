// One-off: commissions created before Entry_Date__c existed get their creation date,
// so they can fall into a payout period. Safe to run again: it only touches empty dates.
List<Commission__c> entries = [SELECT Id, CreatedDate FROM Commission__c WHERE Entry_Date__c = null];
for (Commission__c entry : entries) {
    entry.Entry_Date__c = entry.CreatedDate.date();
}
update entries;
System.debug('Backfilled Entry_Date__c on ' + entries.size() + ' commission(s).');
