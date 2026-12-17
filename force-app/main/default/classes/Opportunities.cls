public inherited sharing class Opportunities extends fflib_SObjectDomain implements IOpportunities {
    public static IOpportunities newInstance(List<Opportunity> records) {
        return (IOpportunities) Application.Domain.newInstance(records);
    }

    public Opportunities(List<Opportunity> records) {
        super(records);
    }

    public override void onAfterInsert() {
        calculateCommissions(getNewlyWonIds(null));
    }

    public override void onAfterUpdate(Map<Id, SObject> existingRecords) {
        Set<Id> noLongerWon = getNoLongerWonIds(existingRecords);
        if (!noLongerWon.isEmpty()) {
            CommissionsService.reverseForOpportunities(noLongerWon);
        }
        calculateCommissions(getNewlyWonIds(existingRecords));
    }

    private static void calculateCommissions(Set<Id> ids) {
        if (!ids.isEmpty()) {
            CommissionsService.calculateForOpportunities(ids);
        }
    }

    public Set<Id> getNewlyWonIds(Map<Id, SObject> existingRecords) {
        Set<Id> ids = new Set<Id>();
        for (Opportunity opp : (List<Opportunity>) Records) {
            Opportunity old = existingRecords == null ? null : (Opportunity) existingRecords.get(opp.Id);
            if (opp.IsWon && (old == null || !old.IsWon)) {
                ids.add(opp.Id);
            }
        }
        return ids;
    }

    // Was won and no longer is: reopened or moved to Closed Lost
    public Set<Id> getNoLongerWonIds(Map<Id, SObject> existingRecords) {
        Set<Id> ids = new Set<Id>();
        for (Opportunity opp : (List<Opportunity>) Records) {
            Opportunity old = (Opportunity) existingRecords.get(opp.Id);
            if (!opp.IsWon && old != null && old.IsWon) {
                ids.add(opp.Id);
            }
        }
        return ids;
    }

    public class Constructor implements fflib_SObjectDomain.IConstructable {
        public fflib_SObjectDomain construct(List<SObject> records) {
            return new Opportunities(records);
        }
    }
}
